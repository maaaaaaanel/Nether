// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The line under a title at the top of Home, the same in every app: "Movie · Action · Comedy · 2026".
/// The age rating follows it as a badge.
enum HeroInfo {
    /// A season's or episode's slide is its show's, so it has no year. An episode says which one it is instead of its genres.
    static func line(for item: MediaItem, genres: Int = 2) -> String? {
        let type = Self.type(of: item.kind)
        guard item.kind == .episode else {
            return line(type: type, genres: Array((item.genres ?? []).prefix(genres)), year: item.kind == .season ? nil : item.year)
        }
        var parts = [type].compactMap { $0 }
        if let season = item.seasonNumber, let episode = item.episodeNumber {
            parts.append(String(localized: "S\(season), E\(episode)"))
        }
        if item.seriesTitle != nil { parts.append(item.title) }
        return parts.joined(separator: " · ")
    }

    static func type(of kind: MediaKind) -> String? {
        switch kind {
        case .movie: String(localized: "Movie")
        case .show, .season, .episode: String(localized: "TV Show")
        default: nil
        }
    }

    static func line(type: String?, genres: [String], year: Int?) -> String? {
        var parts = genres
        if let type { parts.insert(type, at: 0) }
        if let year { parts.append(String(year)) }
        parts.removeAll(where: \.isEmpty)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
