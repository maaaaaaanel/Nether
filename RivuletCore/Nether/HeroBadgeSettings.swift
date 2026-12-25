// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The settings of the labels at the top of Home, the same three on every device. All are on until changed.
nonisolated enum HeroBadgeSettings {
    enum Awards: String, CaseIterable, Sendable {
        case all, winners, off

        var title: String {
            switch self {
            case .all: String(localized: "Winners and Nominees")
            case .winners: String(localized: "Winners Only")
            case .off: String(localized: "Off")
            }
        }

        var next: Awards {
            let all = Self.allCases
            return all[((all.firstIndex(of: self) ?? 0) + 1) % all.count]
        }
    }

    static let awardsKey = "heroAwards"
    static let newEpisodesKey = "heroNewEpisodes"
    static let allEpisodesKey = "heroAllEpisodes"

    static var awards: Awards {
        UserDefaults.standard.string(forKey: awardsKey).flatMap(Awards.init(rawValue:)) ?? .all
    }
    static var newEpisodes: Bool { UserDefaults.standard.object(forKey: newEpisodesKey) as? Bool ?? true }
    static var allEpisodes: Bool { UserDefaults.standard.object(forKey: allEpisodesKey) as? Bool ?? true }
    static var episodes: Bool { newEpisodes || allEpisodes }

    /// All three in one value, to notice a change.
    static var snapshot: String { "\(awards.rawValue) \(newEpisodes) \(allEpisodes)" }
}
