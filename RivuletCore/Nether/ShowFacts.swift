// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

extension MediaItem {
    /// The show an episode or season belongs to.
    var showRef: MediaItemRef? {
        let ref: MediaItemRef? = switch kind {
        case .episode: grandparentRef
        case .season: parentRef
        default: nil
        }
        return ref?.itemID.isEmpty == false ? ref : nil
    }
}

extension MediaItemDetail {
    /// An episode's or season's detail with what servers keep on its show only: studio, genres, region of origin, and the
    /// age rating when it has none of its own. What the title says itself always wins.
    func filled(from show: MediaItemDetail?) -> MediaItemDetail {
        guard let show, item.kind == .episode || item.kind == .season else { return self }
        var filled = self
        if studios.isEmpty { filled.studios = show.studios }
        if genres.isEmpty { filled.genres = show.genres }
        if regionOfOrigin?.isEmpty != false { filled.regionOfOrigin = show.regionOfOrigin }
        if contentRating?.isEmpty != false { filled.contentRating = show.contentRating }
        return filled
    }
}
