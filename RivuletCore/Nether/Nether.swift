// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What this fork leaves out, and its own texts.
enum Nether {
    /// Watch Together runs on Open Watch Party's relays, which Rivulet's author has permission to use. Nether does not.
    static let offersWatchTogether = false

    /// Discover and the trending hero show TMDB titles. Nether shows what is on your own servers.
    static let offersDiscover = false

    /// A show's episodes that have not aired, from TMDB. A show's page lists what is on your server. Off, nothing is asked,
    /// Apple TV's row stays as it was, and the setting is gone. iPhone and iPad have no row for them: the page is our own.
    nonisolated static let listsUpcomingEpisodes = false
}
