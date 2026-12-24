// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What this fork leaves out, and its own texts.
enum Nether {
    /// Watch Together runs on Open Watch Party's relays, which Rivulet's author has permission to use. Nether does not.
    static let offersWatchTogether = false

    /// Discover and the trending hero show TMDB titles. Nether shows what is on your own servers.
    static let offersDiscover = false

    /// The translation of a text that is kept as a plain `String`, such as an engine option's name. The compiler does not
    /// find these, so `Scripts/nether/pt-PT.json` has to be kept complete by hand.
    nonisolated static func text(_ english: String) -> String {
        Bundle.main.localizedString(forKey: english, value: english, table: nil)
    }
}
