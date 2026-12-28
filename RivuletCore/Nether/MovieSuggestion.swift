// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Nether: the movie offered when a movie ends. The next one of its series, or else one the server calls similar.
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
        var originalTitle: String?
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

    /// One collection the movie is in, and what the server listed of it.
    nonisolated struct Group<Item: Sendable>: Sendable {
        let name: String
        let members: [Item]
    }

    /// The earliest unwatched movie released after `current` in a collection that is a series, else the first unwatched
    /// similar one. Of several series the smallest comes first, as "The Dark Knight" is closer than "Batman".
    static func pick<Item: Sendable>(after current: Facts, collections: [Group<Item>], similar: [Item],
                                     facts: (Item) -> Facts) -> Pick<Item>? {
        func isOffered(_ title: Facts) -> Bool {
            title.isMovie && !title.isWatched && !title.isSameMovie(as: current)
        }
        let series = collections
            .filter { isSeries(name: $0.name, members: $0.members.map(facts), current: current) }
            .sorted { $0.members.count < $1.members.count }
        for group in series {
            var next: Item?
            for item in group.members {
                let title = facts(item)
                guard isOffered(title), title.isReleased(after: current) else { continue }
                if let best = next, !facts(best).isReleased(after: title) { continue }
                next = item
            }
            if let next { return Pick(item: next, reason: .collection) }
        }
        return similar.first { isOffered(facts($0)) }.map { Pick(item: $0, reason: .similar) }
    }

    // MARK: - Series or list

    /// Whether a collection is a series, such as Dune, and not a list, such as Oscar nominees or trending movies. No
    /// server says which, and the names are in any language, so the titles decide: at least half of them, and two, share
    /// a word with this movie's title, or hold the collection's name. In doubt it is a list, and a similar movie is
    /// offered: a series whose titles have nothing in common, such as James Bond, is missed on purpose.
    static func isSeries(name: String, members: [Facts], current: Facts) -> Bool {
        let titles = [words(of: current)] + members.filter { $0.isMovie && !$0.isSameMovie(as: current) }.map(words(of:))
        let needed = max(2, (titles.count + 1) / 2)
        let nameWords = words(in: name)
        if !nameWords.isEmpty, titles.filter({ nameWords.isSubset(of: $0) }).count >= needed { return true }
        return titles[0].contains { word in titles.filter { $0.contains(word) }.count >= needed }
    }

    private static func words(of title: Facts) -> Set<String> {
        words(in: title.title).union(title.originalTitle.map(words(in:)) ?? [])
    }

    /// The words that tell a title from others, without accents. Numbers and `commonWords` do not.
    private static func words(in text: String) -> Set<String> {
        let plain = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).lowercased()
        return Set(plain.split { !$0.isLetter && !$0.isNumber }.map(String.init)
            .filter { $0.contains(where: \.isLetter) && !commonWords.contains($0) })
    }

    /// English and Portuguese words that say nothing about which series it is.
    private static let commonWords: Set<String> = Set("""
        a an and at by for from in is it its my no of on or s t the to vs with you your
        ao aos as com da das de do dos e em entre na nas no nos o os para pela pelo por que se sem seu sua um uma
        i ii iii iv v vi vii viii ix x one two three four five first last new dois duas tres quatro primeiro ultimo novo nova
        best movie movies film films cinema melhor melhores filme filmes
        collection saga trilogy series part chapter episode volume vol
        colecao coleccao trilogia serie parte capitulo episodio
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    // MARK: - Asking the server

    /// Plex. Its related list names one collection at most, so the movie is asked which ones it is in, and each is read.
    @MainActor
    static func onPlex(after movie: PlexMetadata, serverURL: String, token: String) async -> Pick<PlexMetadata>? {
        guard let key = movie.ratingKey else { return nil }
        // Apart, so that slow collections still leave a similar movie.
        async let related = try? PlaybackReportTimeout.run(operation: { @MainActor in
            try await PlexNetworkManager.shared.getRelatedItems(serverURL: serverURL, authToken: token, ratingKey: key)
        })
        async let read = try? PlaybackReportTimeout.run(operation: { @MainActor in
            let full = try await PlexNetworkManager.shared.getFullMetadata(serverURL: serverURL, authToken: token, ratingKey: key)
            return (full, await collections(of: full, serverURL: serverURL, token: token))
        })
        let hubs = await related ?? []
        let found = await read
        // Similar titles before those that only share an actor or a director.
        let similar = PlexProvider.similarItems(hubs: hubs, currentRatingKey: key)
            + PlexProvider.splitRelated(hubs: hubs, currentRatingKey: key, kind: .movie).related
        return pick(after: facts(found?.0 ?? movie), collections: found?.1 ?? [], similar: similar, facts: facts)
    }

    /// Every collection of the movie, up to 100 titles of each: a list may be far longer, a series is not. One that fails
    /// is left out.
    @MainActor
    private static func collections(of movie: PlexMetadata, serverURL: String, token: String) async -> [Group<PlexMetadata>] {
        guard let section = movie.librarySectionID else { return [] }
        return await BoundedFanOut.map(movie.Collection ?? []) { @MainActor tag -> Group<PlexMetadata>? in
            guard let id = tag.idString else { return nil }
            // The address Plex itself gives for a collection on a movie's page.
            let page = try? await PlexNetworkManager.shared.getHubItems(
                serverURL: serverURL, authToken: token,
                hubKey: "/library/sections/\(section)/all?type=1&tagId=\(id)&sort=originallyAvailableAt", count: 100)
            return page.map { Group(name: tag.tag ?? "", members: $0.items) }
        }.compactMap { $0 }
    }

    /// Any other server. Jellyfin has no collection here, because Rivulet does not read its collections. Emby answers with
    /// the movie's first one only.
    @MainActor
    static func onProvider(after movie: MediaItem, provider: any MediaProvider) async -> Pick<MediaItem>? {
        // The account's other Plex servers.
        if let plex = provider as? PlexProvider {
            let pick = await onPlex(after: ProviderPlaybackMetadata.listing(item: movie),
                                    serverURL: plex.serverURL, token: plex.authToken)
            return pick.map {
                Pick(item: PlexMediaMapper.item($0.item, providerID: plex.id, serverURL: plex.serverURL, authToken: plex.authToken),
                     reason: $0.reason)
            }
        }
        guard let related = try? await PlaybackReportTimeout.run(operation: { @MainActor in
            try await provider.related(for: movie.ref, kind: .movie)
        }) else { return nil }
        let collections = related.collection.map { [Group(name: $0.title, members: $0.members)] } ?? []
        return pick(after: facts(movie), collections: collections, similar: related.items, facts: facts)
    }

    static func facts(_ movie: PlexMetadata) -> Facts {
        Facts(id: movie.ratingKey ?? "", isMovie: movie.type == "movie", isWatched: (movie.viewCount ?? 0) > 0,
              title: movie.title ?? "", originalTitle: movie.originalTitle, year: movie.year, day: movie.originallyAvailableAt, guid: movie.guid)
    }

    static func facts(_ movie: MediaItem) -> Facts {
        Facts(id: movie.ref.itemID, isMovie: movie.kind == .movie, isWatched: movie.userState.isPlayed,
              title: movie.title, year: movie.year, day: movie.releaseDate,
              guid: movie.externalIDs?["plex"] ?? movie.externalIDs?["imdb"])
    }
}
