// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What TVmaze says about a show's episodes, cut down to what the labels at the top of Home need.
nonisolated struct HeroEpisodes: Codable, Equatable, Sendable {
    struct Airing: Codable, Equatable, Sendable {
        let date: Date
        /// A streaming show often has a day but no time: `date` is then the start of that day here.
        let hasTime: Bool
    }

    /// Episodes still to come, soonest first.
    let next: [Airing]
    /// Aired episodes by season, without specials; nil while the newest season is still running.
    let finished: [Int: Int]?

    enum Label: Equatable, Sendable {
        case today, tomorrow
        /// One a week, always on this day, as Apple's TV app says it.
        case weekly(Date)
        /// Within a week, so its weekday is enough.
        case weekday(Date)
        /// Within two weeks.
        case day(Date)
        case allAvailable
    }

    /// When the next episode airs, if that is soon. It is when it airs, not when the media server has it.
    func upcoming(now: Date, calendar: Calendar = .current) -> Label? {
        let today = calendar.startOfDay(for: now)
        guard let airing = next.first(where: { $0.hasTime ? $0.date > now : $0.date >= today }),
              let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: airing.date)).day else { return nil }
        let day = calendar.startOfDay(for: airing.date)
        let following = next.map { calendar.startOfDay(for: $0.date) }.first { $0 > day }
        if (2...7).contains(days), following == calendar.date(byAdding: .day, value: 7, to: day) { return .weekly(airing.date) }
        return switch days {
        case 0: .today
        case 1: .tomorrow
        case 2...6: .weekday(airing.date)
        case 7...14: .day(airing.date)
        default: nil
        }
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

        var coming: [Airing] = [], aired: [Int: Int] = [:], last = Date.distantPast, unscheduled = false
        let regular = answer._embedded.episodes.filter { $0.type == nil || $0.type == "regular" }
        for episode in regular {
            let hasTime = !(episode.airtime ?? "").isEmpty
            guard let date = hasTime ? episode.airstamp.flatMap(stamp.date) : episode.airdate.flatMap(day.date) else {
                unscheduled = true
                continue
            }
            if hasTime ? date > now : date >= today {
                coming.append(Airing(date: date, hasTime: hasTime))
            } else {
                aired[episode.season, default: 0] += 1
                last = max(last, date)
            }
        }
        next = Array(coming.sorted { $0.date < $1.date }.prefix(20))

        let newest = aired.keys.max()
        let planned = answer._embedded.seasons?.first { $0.number == newest }?.episodeOrder
        let isOver: Bool = if answer.status == "Ended" { true }
            else if let newest, let planned { aired[newest, default: 0] >= planned }
            else { now.timeIntervalSince(last) > Double(Self.quietDays) * 86400 }
        finished = coming.isEmpty && !unscheduled && isOver && newest != nil ? aired : nil
    }
}
