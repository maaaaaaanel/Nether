// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// One card of the Versions row on a movie's or episode's page: a file, and what tells it from the others.
struct VersionCard: Identifiable {
    let id: Int
    let option: VersionPicker.Option
    /// What Play starts.
    let isDefault: Bool
    /// "4K", "1080p".
    let resolution: String?
    /// The edition and the version's name; nil when the server gives neither.
    private let name: String?
    /// "Dolby Vision P8.1 · HDR10+".
    private let range: String?
    /// "TrueHD 7.1 Atmos · 84 GB".
    private let sound: String?
    /// The rest of a name written over several lines, the server, and the file name when two cards would read the same.
    private var more: [String]

    /// The cards for `subject`, the one Play starts first. Empty when there is no choice.
    static func all(for subject: MediaItemDetail, copies: [VersionPicker.Copy]) -> [VersionCard] {
        let primary = subject.primarySource?.id
        let options = VersionPicker.options(for: subject, copies: copies)
        let first = options.firstIndex { $0.copy == nil && $0.source.id == primary }
        let order = [first].compactMap { $0 } + options.indices.filter { $0 != first }
        let cards = order.enumerated().map { VersionCard(id: $0, option: options[$1], isDefault: $1 == first) }
        let texts = cards.map { $0.text(withResolution: true) }
        return zip(cards, texts).map { card, text in
            guard texts.filter({ $0 == text }).count > 1,
                  let file = VersionPicker.fileStem(card.option.source.fileName) else { return card }
            var card = card
            card.more.append(file)
            return card
        }
    }

    private init(id: Int, option: VersionPicker.Option, isDefault: Bool) {
        self.id = id
        self.option = option
        self.isDefault = isDefault
        let source = option.source
        let lines = VersionPicker.nameLines(source)
        func joined(_ parts: [String?]) -> String? {
            let parts = parts.compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
        name = joined([option.edition, lines.first])
        resolution = source.resolutionBadge
        range = joined(DetailTags.range(source.videoTracks.first)) ?? (source.videoTracks.isEmpty ? nil : "SDR")
        sound = joined([DetailTags.audio(in: source.audioTracks)?.qualityLabel, source.fileSize.map { VersionPicker.fileSize($0) }])
        more = Array(lines.dropFirst().prefix(2)) + [option.server].compactMap { $0 }
    }

    struct Text: Equatable {
        var title: String
        var details: [String]
    }

    /// Apple TV draws the resolution in the card's picture, so its text goes without.
    func text(withResolution: Bool) -> Text {
        let shown = withResolution ? resolution : nil
        let quality = [shown, range].compactMap { $0 }.joined(separator: " · ")
        var lines = name == nil ? [shown, range, sound] : [name, quality.isEmpty ? nil : quality, sound]
        lines.removeAll { $0 == nil }
        let texts = lines.compactMap { $0 } + more
        return Text(title: texts.first ?? String(localized: "Version"), details: Array(texts.dropFirst()))
    }
}
