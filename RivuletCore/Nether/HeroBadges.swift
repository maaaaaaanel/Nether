// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Finds the labels a title has at the top of Home: its best award, and when its next episode airs or that all of them
/// are on the server. The media server knows neither, so this is the one place where Nether asks somebody else:
///
/// - Awards: the files of https://github.com/Kometa-Team/IMDb-Awards, whole and every other day. Nobody learns which titles
///   are looked up, and none of the data is part of the app.
/// - Air dates: https://www.tvmaze.com/api, twice a day for each show at the top of Home, by its IMDb or TheTVDB ID.
///
/// Nothing is asked for a label that is turned off. Without an answer there is no label.
@MainActor
final class HeroBadges {
    static let shared = HeroBadges()

    struct Badges: Equatable {
        var award: HeroAward?
        var episodes: HeroEpisodes.Label?

        /// The one to show where there is room for one: news first, then the award.
        var single: Single? {
            if let episodes, episodes != .allAvailable { return .episodes(episodes) }
            if let award { return .award(award) }
            return episodes.map(Single.episodes)
        }

        enum Single: Equatable {
            case award(HeroAward), episodes(HeroEpisodes.Label)
        }
    }

    /// What is known of a title, whatever the settings say.
    private struct Facts {
        var awards: HeroAward.Best?
        var episodes: HeroEpisodes?
        var owned: [Int: Int] = [:]
        var askedForAwards = false
        var askedForEpisodes = false
        var expires: Date
    }

    private var facts: [MediaItemRef: Facts] = [:]
    private var running: [MediaItemRef: Task<Void, Never>] = [:]
    private let awards = HeroAwardFiles()
    private let airings = HeroAirings()

    /// The movie or show an item at the top of Home stands for, or nil when it has no labels.
    static func owner(of item: MediaItem) -> (ref: MediaItemRef, isShow: Bool)? {
        let ref: MediaItemRef? = switch item.kind {
        case .movie, .show: item.ref
        case .season: item.parentRef
        case .episode: item.grandparentRef
        default: nil
        }
        guard let ref, !ref.itemID.isEmpty else { return nil }
        return (ref, item.kind != .movie)
    }

    /// Forgets every answer (Settings, Clear All Cache). They are asked for again as titles come up.
    func clear() async {
        facts = [:]
        await awards.clear()
        await airings.clear()
    }

    /// What earlier questions found, so a label can be there from the first frame.
    func known(_ ref: MediaItemRef) -> Badges? {
        facts[ref].map(badges)
    }

    func badges(for ref: MediaItemRef, isShow: Bool) async -> Badges {
        if !isFresh(ref, isShow: isShow) {
            let task = running[ref] ?? Task {
                await look(up: ref, isShow: isShow)
                running[ref] = nil
            }
            running[ref] = task
            await task.value
        }
        return known(ref) ?? Badges()
    }

    private func isFresh(_ ref: MediaItemRef, isShow: Bool) -> Bool {
        guard let known = facts[ref], known.expires > Date() else { return false }
        return (known.askedForAwards || HeroBadgeSettings.awards == .off)
            && (known.askedForEpisodes || !isShow || !HeroBadgeSettings.episodes)
    }

    private func badges(_ facts: Facts) -> Badges {
        var found = Badges()
        switch HeroBadgeSettings.awards {
        case .all: found.award = facts.awards?.win ?? facts.awards?.nomination
        case .winners: found.award = facts.awards?.win
        case .off: break
        }
        if HeroBadgeSettings.newEpisodes { found.episodes = facts.episodes?.upcoming(now: Date()) }
        if HeroBadgeSettings.allEpisodes, facts.episodes?.isComplete(owned: facts.owned) == true { found.episodes = .allAvailable }
        return found
    }

    private func look(up ref: MediaItemRef, isShow: Bool) async {
        let wantsAwards = HeroBadgeSettings.awards != .off
        let wantsEpisodes = isShow && HeroBadgeSettings.episodes
        guard wantsAwards || wantsEpisodes, let provider = MediaProviderRegistry.shared.provider(for: ref.providerID) else { return }
        var found = Facts(askedForAwards: wantsAwards, askedForEpisodes: wantsEpisodes, expires: Date(timeIntervalSinceNow: 1800))
        // A server or site that did not answer is asked again soon, but not on every turn of the page.
        let soon = Date(timeIntervalSinceNow: 300)

        guard let ids = try? await provider.fullDetail(for: ref).externalIDs else {
            found.expires = soon
            facts[ref] = found
            return
        }
        if wantsAwards, let imdb = ids["imdb"] {
            let answer = await awards.best(imdb)
            found.awards = answer.best
            if !answer.isComplete { found.expires = soon }
        }
        if wantsEpisodes {
            switch await airings.episodes(imdb: ids["imdb"], tvdb: ids["tvdb"]) {
            case .found(let episodes):
                found.episodes = episodes
                if HeroBadgeSettings.allEpisodes, episodes.finished != nil {
                    if let owned = await Self.owned(ref, on: provider) { found.owned = owned } else { found.expires = soon }
                }
            case .unknown: break
            case .failed: found.expires = soon
            }
        }
        facts[ref] = found
    }

    /// The show's episodes on the server, counted by season.
    private static func owned(_ ref: MediaItemRef, on provider: any MediaProvider) async -> [Int: Int]? {
        guard let seasons = try? await provider.children(of: ref) else { return nil }
        var counts: [Int: Int] = [:]
        for season in seasons where season.kind == .season {
            // Some servers only say how many are unwatched. Then the episodes themselves are counted.
            guard let number = season.seasonNumber, let progress = season.childProgress, progress.unplayedOnly != true else {
                counts = [:]
                break
            }
            counts[number, default: 0] += progress.total
        }
        if !counts.isEmpty { return counts }
        guard let episodes = try? await provider.allEpisodes(of: ref) else { return nil }
        return episodes.reduce(into: [:]) { counts, episode in
            if let season = episode.seasonNumber { counts[season, default: 0] += 1 }
        }
    }
}

/// Fetches an address; nil means no usable answer, and `missing` that the site has nothing there.
nonisolated private enum HeroBadgeFetch {
    enum Answer { case data(Data), missing, failed }

    static func get(_ address: String) async -> Answer {
        guard let url = URL(string: address),
              let (data, response) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 30)),
              let status = (response as? HTTPURLResponse)?.statusCode else { return .failed }
        return switch status {
        case 200: .data(data)
        case 404: .missing
        default: .failed
        }
    }

    static let folder: URL = {
        let folder = URL.cachesDirectory.appending(path: "HeroBadges", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()
}

/// The awards, one small file per event in the caches folder.
private actor HeroAwardFiles {
    private static let maxAge: TimeInterval = 2 * 86400
    private var all: [String: HeroAward.Best] = [:]
    private var expires = Date.distantPast
    private var isComplete = false
    private var loading: Task<Void, Never>?

    func best(_ imdb: String) async -> (best: HeroAward.Best?, isComplete: Bool) {
        if expires < Date() {
            let task = loading ?? Task {
                await load()
                loading = nil
            }
            loading = task
            await task.value
        }
        return (all[imdb], isComplete)
    }

    func clear() {
        all = [:]
        expires = .distantPast
        for event in HeroAward.Event.allCases { try? FileManager.default.removeItem(at: Self.file(event)) }
    }

    private nonisolated static func file(_ event: HeroAward.Event) -> URL {
        HeroBadgeFetch.folder.appending(path: "awards-\(event.rawValue).json")
    }

    private func load() async {
        var merged: [String: HeroAward.Best] = [:]
        var gotAll = true
        await withTaskGroup(of: [String: HeroAward.Best]?.self) { group in
            for event in HeroAward.Event.allCases { group.addTask { await Self.event(event) } }
            for await titles in group {
                guard let titles else { gotAll = false; continue }
                for (id, best) in titles { merged[id, default: .init()].add(best) }
            }
        }
        all = merged
        isComplete = gotAll
        expires = Date(timeIntervalSinceNow: gotAll ? Self.maxAge / 4 : 300)
    }

    /// Nil only when it can't be reached and was never read before.
    private nonisolated static func event(_ event: HeroAward.Event) async -> [String: HeroAward.Best]? {
        let file = Self.file(event)
        let saved = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([String: HeroAward.Best].self, from: $0) }
        let written = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        if let saved, let written, Date().timeIntervalSince(written) < maxAge { return saved }
        let address = "https://raw.githubusercontent.com/Kometa-Team/IMDb-Awards/master/events/\(event.file).yml"
        guard case .data(let data) = await HeroBadgeFetch.get(address) else { return saved }
        let titles = HeroAward.read(String(decoding: data, as: UTF8.self), event: event)
        // An empty file is a mistake over there, not an award without winners.
        guard !titles.isEmpty else { return saved }
        try? JSONEncoder().encode(titles).write(to: file, options: .atomic)
        return titles
    }
}

/// TVmaze's answers, kept in one file in the caches folder.
private actor HeroAirings {
    enum Answer: Sendable { case found(HeroEpisodes), unknown, failed }

    private struct Saved: Codable {
        /// Nil when TVmaze does not know the show.
        var episodes: HeroEpisodes?
        var date: Date
    }

    private static let maxAge: TimeInterval = 12 * 3600
    private static let maxAgeUnknown: TimeInterval = 7 * 86400
    private static let file = HeroBadgeFetch.folder.appending(path: "episodes.json")
    private var saved: [String: Saved]?

    func episodes(imdb: String?, tvdb: String?) async -> Answer {
        guard let query = imdb.map({ "imdb=\($0)" }) ?? tvdb.map({ "thetvdb=\($0)" }) else { return .unknown }
        let known = load()[query]
        if let known, Date().timeIntervalSince(known.date) < (known.episodes == nil ? Self.maxAgeUnknown : Self.maxAge) {
            return known.episodes.map(Answer.found) ?? .unknown
        }
        switch await Self.ask(imdb: imdb, tvdb: tvdb) {
        case .found(let episodes):
            save(Saved(episodes: episodes, date: Date()), query)
            return .found(episodes)
        case .unknown:
            save(Saved(episodes: nil, date: Date()), query)
            return .unknown
        case .failed:
            return known?.episodes.map(Answer.found) ?? .failed
        }
    }

    private nonisolated static func ask(imdb: String?, tvdb: String?) async -> Answer {
        struct Show: Decodable { let id: Int }
        for query in [imdb.map { "imdb=\($0)" }, tvdb.map { "thetvdb=\($0)" }].compactMap({ $0 }) {
            switch await HeroBadgeFetch.get("https://api.tvmaze.com/lookup/shows?\(query)") {
            case .missing: continue
            case .failed: return .failed
            case .data(let data):
                guard let show = try? JSONDecoder().decode(Show.self, from: data),
                      case .data(let details) = await HeroBadgeFetch.get(
                        "https://api.tvmaze.com/shows/\(show.id)?embed%5B%5D=episodes&embed%5B%5D=seasons"),
                      let answer = try? JSONDecoder().decode(HeroEpisodes.Answer.self, from: details) else { return .failed }
                return .found(HeroEpisodes(answer, now: Date()))
            }
        }
        return .unknown
    }

    func clear() {
        saved = [:]
        try? FileManager.default.removeItem(at: Self.file)
    }

    private func load() -> [String: Saved] {
        if let saved { return saved }
        let read = (try? Data(contentsOf: Self.file)).flatMap { try? JSONDecoder().decode([String: Saved].self, from: $0) } ?? [:]
        saved = read
        return read
    }

    private func save(_ entry: Saved, _ query: String) {
        var all = load().filter { Date().timeIntervalSince($0.value.date) < Self.maxAgeUnknown }
        all[query] = entry
        saved = all
        try? JSONEncoder().encode(all).write(to: Self.file, options: .atomic)
    }
}
