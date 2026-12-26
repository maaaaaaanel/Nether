// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What a movie's or show's page says about the file itself. Apple TV shows these in its bottom columns and Info pop-up,
/// iPhone and iPad in the Information and Accessibility sections. One place, so they can't come to differ.
extension MediaSource {
    /// "4K · HEVC".
    var videoText: String? {
        let parts = [resolutionBadge, videoTracks.first.flatMap { VersionPicker.codecName($0.codec) }].compactMap { $0 }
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
}
