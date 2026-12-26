// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Audio and subtitles as the media server has them for each title: the streams it selects play, no subtitle selected is
/// off, and a pick here is saved there. Plex keeps a selection for every title. Jellyfin and Emby work theirs out from the
/// user's settings there and the last pick (`ReportedTracks`). Rivulet instead applies one saved language rule to every title.
enum ServerTracks {
    /// The name is from when it covered Plex alone, kept so the choice made then stays.
    nonisolated static let key = "followPlexSubtitles"

    nonisolated static var follows: Bool {
        get { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    /// The stream the server has selected for this title, else off.
    static func selection(in streams: [PlexStream]) -> SubtitlePick {
        SubtitlePick(streams.first { $0.isSubtitle && $0.selected == true }?.id)
    }

    /// The player's track for the server's selection. When the file changed since the server scanned it and the stream has no exact
    /// counterpart, the nearest track of the same language and kind.
    static func track(for selection: SubtitlePick, streams: [PlexStream], in tracks: [MediaTrack],
                      isPlexList: Bool) -> MediaTrack? {
        guard let id = selection.trackID, let stream = streams.first(where: { $0.id == id }) else { return nil }
        if isPlexList { return tracks.first { $0.id == id } }
        let server = streams.filter(\.isSubtitle).map { MediaTrack(from: $0) }
        return TrackMerge.engineTrack(forServer: id, engine: tracks, server: server)
            ?? TrackIntentResolver.resolveSubtitle(intent: SubtitleIntent(from: MediaTrack(from: stream)), in: tracks)
    }

    /// `media` with the streams a fresh read lists, matched by version and part. A detail page can have been open since
    /// before the subtitle was changed elsewhere.
    static func refreshed(_ media: [PlexMedia], from fresh: [PlexMedia]) -> [PlexMedia] {
        media.map { version in
            guard let newParts = fresh.first(where: { $0.id == version.id })?.Part else { return version }
            var version = version
            version.Part = version.Part?.map { part in
                guard let streams = newParts.first(where: { $0.id == part.id })?.Stream, !streams.isEmpty else { return part }
                var part = part
                part.Stream = streams
                return part
            }
            return version
        }
    }

    // MARK: - Turning subtitles back on

    /// The last subtitle shown while following the server, for a title that opens with none.
    static var lastSubtitle: SubtitleIntent? {
        get { UserDefaults.standard.data(forKey: "netherLastSubtitle").flatMap { try? JSONDecoder().decode(SubtitleIntent.self, from: $0) } }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "netherLastSubtitle") }
    }

    /// The menu's On: the track this title showed last, else one like the last shown anywhere, else the device's language.
    /// Rivulet's saved language stays out of it: it is from before the server was followed.
    static func trackToTurnOn(last: MediaTrack?, in tracks: [MediaTrack]) -> MediaTrack? {
        if let last, let same = tracks.first(where: { $0.id == last.id && $0.name == last.name && $0.languageCode == last.languageCode }) {
            return same
        }
        let device = SubtitleIntent.track(language: TrackLanguage.device, forced: false, hearingImpaired: false, codec: nil)
        for intent in [last.map { SubtitleIntent(from: $0) }, lastSubtitle, device].compactMap({ $0 }) {
            if let track = TrackIntentResolver.resolveSubtitle(intent: intent, in: tracks) { return track }
        }
        return nil
    }

    // MARK: - Saving a pick

    /// The server's stream for a subtitle of the player. `TrackMerge` answers nothing when the two lists differ, such as a subtitle
    /// file the player could not register, and the pick was lost. The stream of the same language, kind and name is meant then.
    /// `engine` is the player's own list, before the server's labels are merged into it.
    static func streamID(forSubtitle id: Int, engine: [MediaTrack], server: [MediaTrack]) -> Int? {
        if let exact = TrackMerge.serverID(forEngine: id, engine: engine, server: server) { return exact }
        guard let track = engine.first(where: { $0.id == id }) else { return nil }
        let alike = server.filter {
            ($0.subtitleKey != nil) == track.isExternal
                && TrackLanguage.matches($0.languageCode ?? $0.language, track.languageCode ?? track.language)
                && $0.isForced == track.isForced && $0.isHearingImpaired == track.isHearingImpaired
        }
        let match = alike.first { $0.name == track.name } ?? alike.first { TrackCodec.matches($0.codec, track.codec) } ?? alike.first
        DiagLog.notice(.playback, "[tracks] subtitle #\(id) has no exact stream on the server, nearest: \(match == nil ? "none" : "found")")
        return match?.id
    }

    /// Runs a save again once when the server did not take it.
    private static func persist(_ what: String, _ save: () async -> Bool) async {
        if await save() { return }
        DiagLog.notice(.playback, "[tracks] saving the \(what) failed, trying again")
        try? await Task.sleep(for: .seconds(2))
        if await !save() { DiagLog.notice(.playback, "[tracks] saving the \(what) failed twice") }
    }

    private static var lastSave: Task<Void, Never>?

    /// Saves a pick on the server, after any earlier one, so the last pick stands.
    static func save(_ pick: SubtitlePick, partID: Int, serverURL: String, token: String) {
        let previous = lastSave
        lastSave = Task {
            await previous?.value
            await persist("subtitle") {
                await PlexNetworkManager.shared.setSelectedSubtitleStream(
                    serverURL: serverURL, authToken: token, partId: partID, subtitleStreamID: pick.plexStreamID)
            }
        }
    }

    /// The same for a title that plays through its provider: Jellyfin, Emby, or another Plex server of the account.
    static func save(_ picks: TrackPicks, on playback: ProviderPlayback) {
        let previous = lastSave
        let provider = playback.provider, item = playback.item.ref, source = playback.stream.source.id
        lastSave = Task {
            await previous?.value
            if let audio = picks.audio {
                try? await provider.setSelectedAudioTrack(String(audio), source: source, of: item)
            }
            if let subtitle = picks.subtitle {
                try? await provider.setSelectedSubtitleTrack(subtitle.trackID.map(String.init), source: source, of: item)
            }
        }
    }

    static func saveAudio(_ streamID: Int, partID: Int, serverURL: String, token: String) {
        let previous = lastSave
        lastSave = Task {
            await previous?.value
            await persist("audio") {
                await PlexNetworkManager.shared.setSelectedAudioStream(
                    serverURL: serverURL, authToken: token, partId: partID, audioStreamID: streamID)
            }
        }
    }

    /// Waits for a pick still being saved, so a title opened again right away reads it.
    static func finishSaving() async {
        await lastSave?.value
    }
}
