// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// A movie's or show's backgrounds as its server names them now. A row's address for a season or episode can be older than
/// the show's, and Plex answers an old address with the resized copy it made back then.
nonisolated struct HeroBackdrops: Sendable, Equatable {
    /// Without a title, for a tall screen.
    var square: URL?
    var wide: URL?
}
