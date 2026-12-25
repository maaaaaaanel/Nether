// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What TVmaze says about a show's episodes, cut down to what the labels at the top of Home need.
nonisolated struct HeroEpisodes: Codable, Equatable, Sendable {
    struct Airing: Codable, Equatable, Sendable {
        let date: Date
        /// A streaming show often has a day but no time: `date` is then the start of that day here.
        let hasTime: Bool
        /// Its season has begun: an earlier episode has aired.
        let isRunning: Bool
        /// The last of its season, or of the whole show.
        let finale: Finale?
    }

    enum Finale: String, Codable, Sendable { case season, series }

    /// Episodes still to come, soonest first.
    let next: [Airing]
    /// Aired episodes by season, without specials; nil while the newest season is still running.
    let finished: [Int: Int]?

    enum Label: Equatable, Sendable {
        /// `finale` is nil for an ordinary episode.
        case next(When, finale: Finale?)
        case allAvailable
    }

    enum When: Equatable, Sendable {
        case today, tomorrow
        /// One a week, always on this day, as Apple's TV app says it.
        case weekly(Date)
        /// Within a week, so its weekday is enough.
        case weekday(Date)
        /// Within two weeks.
        case day(Date)
    }

    /// When the next episode airs, if that is soon. It is when it airs, not when the media server has it.
    func upcoming(now: Date, calendar: Calendar = .current) -> Label? {
        let today = calendar.startOfDay(for: now)
        guard let first = next.firstIndex(where: { $0.hasTime ? $0.date > now : $0.date >= today }) else { return nil }
        let airing = next[first], day = calendar.startOfDay(for: airing.date)
        guard let days = calendar.dateComponents([.day], from: today, to: day).day else { return nil }
        // Two episodes on one day are one piece of news, and the finale is the bigger one.
        let finale = next[first...].last { calendar.isDate($0.date, inSameDayAs: day) }?.finale
        let following = next[first...].map { calendar.startOfDay(for: $0.date) }.first { $0 > day }
        // Only while a season is running: before its first episode there is no "every week" yet.
        let isWeekly = airing.isRunning && finale == nil && following == calendar.date(byAdding: .day, value: 7, to: day)
        let when: When? = switch days {
        case 0: .today
        case 1: .tomorrow
        case 2...7 where isWeekly: .weekly(airing.date)
        case 2...6: .weekday(airing.date)
        case 7...14: .day(airing.date)
        default: nil
        }
        return when.map { .next($0, finale: finale) }
    }

    /// Every aired episode of every season is on the server. `owned` counts its episodes by season.
    func isComplete(owned: [Int: Int]) -> Bool {
        guard let finished, !finished.isEmpty else { return false }
        return finished.allSatisfy { owned[$0.key, default: 0] >= $0.value }
    }

    // MARK: - TVmaze's answer to /shows/<id>?embed[]=episodes&embed[]=seasons

    struct Answer: Decodable {
        struct Episode: Decodable {
            let season: Int
            let type: String?
            let airdate: String?
            let airtime: String?
            let airstamp: String?
        }
        struct Season: Decodable {
            let number: Int
            let episodeOrder: Int?
        }
        struct Embedded: Decodable {
            let episodes: [Episode]
            let seasons: [Season]?
        }
        let status: String?
        let _embedded: Embedded
    }

    /// Without a known number of episodes, a season counts as over after this long without a new one.
    private static let quietDays = 14

    init(_ answer: Answer, now: Date, calendar: Calendar = .current) {
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.calendar = Calendar(identifier: .gregorian)
        day.timeZone = calendar.timeZone
        day.dateFormat = "yyyy-MM-dd"
        let stamp = ISO8601DateFormatter()
        let today = calendar.startOfDay(for: now)

        var coming: [(season: Int, date: Date, hasTime: Bool)] = [], undated: Set<Int> = [], aired: [Int: Int] = [:], last = Date.distantPast
        let regular = answer._embedded.episodes.filter { $0.type == nil || $0.type == "regular" }
        for episode in regular {
            let hasTime = !(episode.airtime ?? "").isEmpty
            guard let date = hasTime ? episode.airstamp.flatMap(stamp.date) : episode.airdate.flatMap(day.date) else {
                undated.insert(episode.season)
                continue
            }
            if hasTime ? date > now : date >= today {
                coming.append((episode.season, date, hasTime))
            } else {
                aired[episode.season, default: 0] += 1
                last = max(last, date)
            }
        }
        coming.sort { $0.date < $1.date }

        // A finale is only called one when TVmaze knows how many episodes the season has and lists them all with a date.
        // One that comes out on the same day as the season's first episode is no news of its own.
        let seasons = answer._embedded.seasons ?? []
        let listed = Dictionary(grouping: regular, by: \.season).mapValues(\.count)
        let newestSeason = max(seasons.map(\.number).max() ?? 0, listed.keys.max() ?? 0)
        func finale(_ season: Int, isLast: Bool) -> Finale? {
            guard isLast, aired[season] != nil, !undated.contains(season),
                  let planned = seasons.first(where: { $0.number == season })?.episodeOrder, planned > 1,
                  listed[season, default: 0] >= planned else { return nil }
            return answer.status == "Ended" && season == newestSeason ? .series : .season
        }
        next = coming.enumerated().prefix(20).map { index, episode in
            Airing(date: episode.date, hasTime: episode.hasTime, isRunning: aired[episode.season] != nil,
                   finale: finale(episode.season, isLast: !coming[(index + 1)...].contains { $0.season == episode.season }))
        }

        let newest = aired.keys.max()
        let planned = seasons.first { $0.number == newest }?.episodeOrder
        let isOver: Bool = if answer.status == "Ended" { true }
            else if let newest, let planned { aired[newest, default: 0] >= planned }
            else { now.timeIntervalSince(last) > Double(Self.quietDays) * 86400 }
        finished = coming.isEmpty && undated.isEmpty && isOver && newest != nil ? aired : nil
    }
}
