// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The episodes of a show in one row, season after season, and which season each belongs to.
struct ShowEpisodes {
    /// Specials last, as everywhere else. A season without episodes is left out.
    let seasons: [MediaItem]
    let episodes: [MediaItem]
    private let seasonOf: [MediaItemRef: MediaItemRef]

    init(_ all: [MediaItem], seasons: [MediaItem]) {
        let ordered = SeasonOrder.specialsLast(seasons.sortedByNumber(), seasonNumber: \.seasonNumber)
        var groups: [MediaItemRef: [MediaItem]] = [:]
        var unplaced: [MediaItem] = []
        var seasonOf: [MediaItemRef: MediaItemRef] = [:]
        // A server can list an episode twice, and a row needs each once.
        var seen: Set<MediaItemRef> = []
        for episode in all where seen.insert(episode.ref).inserted {
            // By number when the server names a season that it doesn't list.
            let season = ordered.first { $0.ref == episode.parentRef }
                ?? ordered.first { $0.seasonNumber != nil && $0.seasonNumber == episode.seasonNumber }
            if let season {
                groups[season.ref, default: []].append(episode)
                seasonOf[episode.ref] = season.ref
            } else {
                unplaced.append(episode)
            }
        }
        self.seasons = ordered.filter { groups[$0.ref] != nil }
        self.episodes = ordered.flatMap { groups[$0.ref]?.sortedByNumber() ?? [] } + unplaced
        self.seasonOf = seasonOf
    }

    func season(of episode: MediaItemRef?) -> MediaItemRef? { episode.flatMap { seasonOf[$0] } }

    func episodes(in season: MediaItemRef?) -> [MediaItem] { episodes.filter { seasonOf[$0.ref] == season } }

    /// The season the page opens on: the next episode's, else the first with something left to watch, else the first.
    func firstSeason(next: MediaItem?) -> MediaItemRef? {
        if let season = season(of: next?.ref) { return season }
        let regular = seasons.filter { $0.seasonNumber != 0 }
        return (regular.first { !$0.countsAsWatched } ?? regular.first ?? seasons.first)?.ref
    }

    /// What Play starts: the next episode, which the server names, else the one to go on with in the first season.
    func playTarget(next: MediaItem?) -> MediaItem? {
        next ?? MediaItem.nextUp(in: episodes(in: firstSeason(next: nil)))
    }

    /// The episode marked Up Next. Nil when everything has been watched.
    func upNext(next: MediaItem?) -> MediaItemRef? {
        if let next, seasonOf[next.ref] != nil { return next.ref }
        return playTarget(next: nil).flatMap { $0.countsAsWatched ? nil : $0.ref }
    }

    /// Where the row goes for a season: the episode to go on with there, or its first when all are watched.
    func start(of season: MediaItemRef?, next: MediaItem?) -> MediaItemRef? {
        if let next, let season, seasonOf[next.ref] == season { return next.ref }
        return MediaItem.nextUp(in: episodes(in: season))?.ref
    }
}
