// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The page an episode's menu is held on. Its Go to entries leave out the page that is already open; Details is always there.
nonisolated enum EpisodeMenuPlace: Sendable {
    /// A show's page.
    case show
    /// A season's page.
    case season
    /// A row, a grid, a playlist or Search.
    case elsewhere

    var offersShow: Bool { self != .show }
    var offersSeason: Bool { self != .season }
}
