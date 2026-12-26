// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

nonisolated extension MediaRating {
    /// Drawn before the score at the top of a page and under About, on every device; nil where the source's name has to do.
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

nonisolated extension CriticReview.Verdict {
    /// Drawn before a critic's name, on every device.
    var emoji: String { self == .fresh ? "🍅" : "🤢" }
}
