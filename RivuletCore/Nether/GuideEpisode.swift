// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// A guide file writes an episode its own way ("S02E05", "s2 e5"). Everywhere else it reads "S2, E5", so this does too.
enum GuideEpisode {
    /// The season and episode in the app's wording. Text that says anything else comes back as it was.
    nonisolated static func label(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let pattern = #/\s*[Ss](\d{1,4})[\s.,]*[Ee](\d{1,5})\s*/#
        guard let match = raw.wholeMatch(of: pattern),
              let season = Int(match.1), let episode = Int(match.2) else { return raw }
        return String(localized: "S\(season), E\(episode)")
    }
}
