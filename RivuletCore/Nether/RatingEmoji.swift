// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

nonisolated extension MediaRating {
    /// Drawn before the score at the top of a page, on every device; nil shows the source's name instead.
    var emoji: String? {
        switch source {
        case .rottenTomatoes: value >= 6 ? "🍅" : "🤢"
        case .rottenTomatoesAudience: "🍿"
        // Jellyfin and Emby's community rating: a star, as their own apps draw it.
        case .unknown: "⭐"
        default: nil
        }
    }
}
