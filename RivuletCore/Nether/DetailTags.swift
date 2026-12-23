// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The tags on a movie's or episode's page and on the player's Info card: its picture, and the sound and subtitles it
/// plays with.
struct DetailTags: Equatable {
    /// "4K", "Dolby Vision P7", "HDR10+".
    var picture: [String]
    /// "TrueHD 7.1 Atmos", "Subtitles: Dutch".
    var tracks: [String]

    var all: [String] { picture + tracks }

    init(_ source: MediaSource) {
        picture = [source.definitionBadge].compactMap { $0 } + Self.range(source.videoTracks.first)
        let audio = Self.audio(in: source.audioTracks)
        tracks = [audio?.qualityLabel, Self.subtitles(in: source.subtitleTracks, audio: audio)].compactMap { $0 }
    }

    /// What is playing now. The engine has read the file by then, so it can tell a full from a minimal enhancement layer.
    init(playing source: MediaSource, layer: DolbyVisionLayerType?, audio: MediaTrack?, subtitles: SubtitlePick,
         in subtitleTracks: [MediaTrack]) {
        picture = [source.definitionBadge].compactMap { $0 } + Self.range(source.videoTracks.first, layer: layer)
        let subtitleTag: String?
        if let id = subtitles.trackID {
            subtitleTag = subtitleTracks.first { $0.id == id }.map {
                Self.subtitleName($0.language ?? $0.name, forced: $0.isForced, hearingImpaired: $0.isHearingImpaired)
            }
        } else {
            subtitleTag = subtitleTracks.isEmpty ? String(localized: "No Subtitles") : String(localized: "Subtitles Off")
        }
        tracks = [audio?.audioFormat, subtitleTag].compactMap { $0 }
    }

    /// The Dolby Vision profile is what the server read from the file. It can't tell a full from a minimal enhancement
    /// layer (FEL or MEL), so that shows only in the player.
    static func range(_ video: VideoTrack?, layer: DolbyVisionLayerType? = nil) -> [String] {
        guard let video else { return [] }
        let plus = video.hasHDR10Plus ? ["HDR10+"] : []
        switch video.videoRange {
        case .dolbyVision(let profile):
            guard profile > 0 else { return ["Dolby Vision"] + plus }
            // Profile 8 names its base layer: 8.1 is HDR10, 8.2 SDR, 8.4 HLG.
            let base = profile == 8 ? video.dolbyVisionBase.flatMap { $0 > 0 ? ".\($0)" : nil } ?? "" : ""
            let enhancement = profile == 7 ? layer.map { $0 == .full ? " FEL" : " MEL" } ?? "" : ""
            return ["Dolby Vision P\(profile)\(base)\(enhancement)"] + plus
        case .hdr10Plus: return ["HDR10+"]
        case .hdr10: return plus.isEmpty ? ["HDR10"] : plus
        case .hlg: return ["HLG"]
        case .sdr: return []
        }
    }

    /// The track the player starts on, by the same rule as `TrackIntentResolver.startingPlexSelection`.
    static func audio(in tracks: [AudioTrack]) -> AudioTrack? {
        if PlexSubtitles.follows || TrackIntentStore.audioIntent == nil, let selected = tracks.first(where: \.isSelected) { return selected }
        let id = TrackIntentResolver.resolveAudio(intent: TrackIntentStore.effectiveAudioIntent,
                                                  in: tracks.map { MediaTrack(from: $0) })?.id
        return tracks.first { Int($0.id) == id } ?? tracks.first
    }

    static func subtitles(in tracks: [SubtitleTrack], audio: AudioTrack?) -> String? {
        guard !tracks.isEmpty else { return String(localized: "No Subtitles") }
        let playing: SubtitleTrack?
        if PlexSubtitles.follows {
            playing = tracks.first(where: \.isSelected)
        } else {
            let id = TrackIntentResolver.resolveSubtitle(intent: TrackIntentStore.effectiveSubtitleIntent,
                                                         in: tracks.map { MediaTrack(from: $0) }, audioLanguage: audio?.language)?.id
            playing = id.flatMap { id in tracks.first { Int($0.id) == id } }
        }
        guard let playing else { return String(localized: "Subtitles Off") }
        return subtitleName(playing.language ?? playing.title, forced: playing.isForced, hearingImpaired: playing.isHearingImpaired)
    }

    private static func subtitleName(_ language: String?, forced: Bool, hearingImpaired: Bool) -> String {
        let name = [language ?? String(localized: "Unknown Language"),
                    forced ? String(localized: "Forced") : nil,
                    hearingImpaired ? "SDH" : nil].compactMap { $0 }.joined(separator: " ")
        return String(localized: "Subtitles: \(name)")
    }
}
