// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What a movie's or show's page says about the file itself. Apple TV shows these in its bottom columns and Info pop-up,
/// iPhone and iPad in the Information and Accessibility sections. One place, so they can't come to differ.
extension MediaSource {
    /// "4K · HEVC".
    var videoText: String? {
        let ranges = rangeBadges.map { badge in
            switch badge {
            case "DV": "Dolby Vision"
            case "HDR": "HDR10"
            default: badge
            }
        }
        let codec = videoTracks.first.flatMap { VersionPicker.codecName($0.codec) }
        let parts = [resolutionBadge].compactMap { $0 } + ranges + [codec].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "English, English (SDH), Portuguese", each once, in the file's order.
    func subtitleLanguagesText(name: (String?) -> String?) -> String? {
        var seen = Set<String>()
        let names = subtitleTracks.compactMap { track -> String? in
            guard let language = name(track.language) else { return nil }
            return track.isHearingImpaired ? "\(language) (SDH)" : language
        }.filter { seen.insert($0).inserted }
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }

    var hasSDH: Bool { subtitleTracks.contains { $0.isHearingImpaired } }

    /// Servers have no flag for it, so it is read from the track's title.
    var hasAudioDescription: Bool {
        audioTracks.contains { ($0.title ?? $0.extendedTitle ?? "").localizedCaseInsensitiveContains("descri") }
    }

    /// The Accessibility section: what the file has, and what that is.
    var accessibilityRows: [(String, String)] {
        var rows: [(String, String)] = []
        if hasSDH {
            rows.append(("SDH", String(localized: "Subtitles for the deaf and hard of hearing (SDH) refer to subtitles in the original language with the addition of relevant non-dialogue information.")))
        }
        if hasAudioDescription {
            rows.append(("AD", String(localized: "Audio descriptions (AD) refer to a narration track describing what is happening on screen, to provide context for those who are blind or have low vision.")))
        }
        return rows
    }
}
