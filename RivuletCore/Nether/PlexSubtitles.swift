// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Audio and subtitles as Plex has them for each title: the streams selected on the server play, no subtitle selected is
/// off, and a pick here is saved there. Rivulet instead applies one saved language rule to every title.
enum PlexSubtitles {
    nonisolated static let key = "followPlexSubtitles"

    static var follows: Bool {
        get { SettingsStore.bool(key, default: true) }
        set { SettingsStore.setBool(key, newValue) }
    }

    /// The stream Plex has selected for this title, else off.
    static func selection(in streams: [PlexStream]) -> SubtitlePick {
        SubtitlePick(streams.first { $0.isSubtitle && $0.selected == true }?.id)
    }

    /// The player's track for Plex's selection. When the file changed since Plex scanned it and the stream has no exact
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

    // MARK: - Saving a pick

    private static var lastSave: Task<Void, Never>?

    /// Saves a pick on the server, after any earlier one, so the last pick stands.
    static func save(_ pick: SubtitlePick, partID: Int, serverURL: String, token: String) {
        let previous = lastSave
        lastSave = Task {
            await previous?.value
            await PlexNetworkManager.shared.setSelectedSubtitleStream(
                serverURL: serverURL, authToken: token, partId: partID, subtitleStreamID: pick.plexStreamID)
        }
    }

    static func saveAudio(_ streamID: Int, partID: Int, serverURL: String, token: String) {
        let previous = lastSave
        lastSave = Task {
            await previous?.value
            await PlexNetworkManager.shared.setSelectedAudioStream(
                serverURL: serverURL, authToken: token, partId: partID, audioStreamID: streamID)
        }
    }

    /// Waits for a pick still being saved, so a title opened again right away reads it.
    static func finishSaving() async {
        await lastSave?.value
    }
}
