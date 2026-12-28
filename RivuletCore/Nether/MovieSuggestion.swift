// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Nether: the movie offered when a movie ends. The next one of its collection, or else one the server calls similar.
/// Always from the same server, never one that was watched, and it never starts by itself.
nonisolated enum MovieSuggestion {
    static let storageKey = "suggestMovieAtEnd"

    static var isOn: Bool { UserDefaults.standard.object(forKey: storageKey) as? Bool ?? true }

    /// Why this movie is offered, which is also the card's heading.
    nonisolated enum Reason: Sendable, Equatable {
        case collection, similar

        var heading: String {
            switch self {
            case .collection: String(localized: "Next in Collection")
            case .similar: String(localized: "You Might Also Like")
            }
        }
    }

    nonisolated struct Pick<Item: Sendable>: Sendable {
        let item: Item
        let reason: Reason
    }

    /// What the choice reads of a title, whichever server it is from.
    nonisolated struct Facts: Equatable, Sendable {
        let id: String
        var isMovie = true
        var isWatched = false
        var title = ""
        var year: Int?
        /// "2021-10-22", when the server gave the day.
        var day: String?
        /// The same on every edition of a movie, which Plex keeps as titles of their own.
        var guid: String?

        func isSameMovie(as other: Facts) -> Bool {
            if id == other.id { return true }
            if let guid, guid == other.guid { return true }
            return year != nil && year == other.year && title.caseInsensitiveCompare(other.title) == .orderedSame
        }

        /// By day when both have one, else by year. False when it cannot be told.
        func isReleased(after other: Facts) -> Bool {
            if let day, let otherDay = other.day { return day > otherDay }
            guard let year, let otherYear = other.year else { return false }
            return year > otherYear
        }
    }

    /// The earliest unwatched movie of the collection released after `current`, else the first unwatched similar one.
    static func pick<Item: Sendable>(after current: Facts, collection: [Item], similar: [Item],
                                     facts: (Item) -> Facts) -> Pick<Item>? {
        func isOffered(_ title: Facts) -> Bool {
            title.isMovie && !title.isWatched && !title.isSameMovie(as: current)
        }
        var next: Item?
        for item in collection {
            let title = facts(item)
            guard isOffered(title), title.isReleased(after: current) else { continue }
            if let best = next, !facts(best).isReleased(after: title) { continue }
            next = item
        }
        if let next { return Pick(item: next, reason: .collection) }
        return similar.first { isOffered(facts($0)) }.map { Pick(item: $0, reason: .similar) }
    }

    // MARK: - Asking the server

    /// Plex: the collection and the similar titles come in one answer, the one a movie's page reads.
    @MainActor
    static func onPlex(after movie: PlexMetadata, serverURL: String, token: String) async -> Pick<PlexMetadata>? {
        guard let key = movie.ratingKey,
              let hubs = try? await PlaybackReportTimeout.run(operation: { @MainActor in
                  // More than a page shows: the next movie of a long collection may stand far down.
                  try await PlexNetworkManager.shared.getRelatedItems(
                      serverURL: serverURL, authToken: token, ratingKey: key, limit: 50)
              }) else { return nil }
        let split = PlexProvider.splitRelated(hubs: hubs, currentRatingKey: key, kind: .movie)
        // Similar titles before those that only share an actor or a director.
        let similar = PlexProvider.similarItems(hubs: hubs, currentRatingKey: key) + split.related
        return pick(after: facts(movie), collection: split.members, similar: similar, facts: facts)
    }

    /// Any other server. Jellyfin has no collection here, because Rivulet does not read its collections.
    @MainActor
    static func onProvider(after movie: MediaItem, provider: any MediaProvider) async -> Pick<MediaItem>? {
        guard let related = try? await PlaybackReportTimeout.run(operation: { @MainActor in
            try await provider.related(for: movie.ref, kind: .movie)
        }) else { return nil }
        return pick(after: facts(movie), collection: related.collection?.members ?? [], similar: related.items, facts: facts)
    }

    static func facts(_ movie: PlexMetadata) -> Facts {
        Facts(id: movie.ratingKey ?? "", isMovie: movie.type == "movie", isWatched: (movie.viewCount ?? 0) > 0,
              title: movie.title ?? "", year: movie.year, day: movie.originallyAvailableAt, guid: movie.guid)
    }

    static func facts(_ movie: MediaItem) -> Facts {
        Facts(id: movie.ref.itemID, isMovie: movie.kind == .movie, isWatched: movie.userState.isPlayed,
              title: movie.title, year: movie.year, day: movie.releaseDate,
              guid: movie.externalIDs?["plex"] ?? movie.externalIDs?["imdb"])
    }
}
