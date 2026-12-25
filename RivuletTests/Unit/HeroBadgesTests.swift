// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class HeroBadgesTests: XCTestCase {
    private let file = """
    # Academy Awards
    '2027': {}  # https://www.imdb.com/event/ev0000003/2027/1/
    '2026':  # https://www.imdb.com/event/ev0000003/2026/1/
      oscar:
        best motion picture of the year:
          nominee: [tt0000001, tt0000002]
          winner: [tt0000001]
        best sound:
          nominee: [tt0000002]
          winner: [tt0000002]
      oscars fan favorite:
        best motion picture of the year:
          nominee: [tt0000003]
          winner: [tt0000003]
    """

    func test_award_winBeatsNomination_andSmallPrizesDoNotCount() {
        let titles = HeroAward.read(file, event: .oscar)
        XCTAssertEqual(titles["tt0000001"]?.win, HeroAward(event: .oscar, year: 2026, won: true, category: .picture))
        XCTAssertEqual(titles["tt0000002"]?.win?.category, .sound)
        XCTAssertEqual(titles["tt0000002"]?.nomination?.category, .picture)
        XCTAssertNil(titles["tt0000003"])
    }

    func test_award_biggerAwardBeatsNewerOne() {
        let oscar = HeroAward(event: .oscar, year: 1995, won: true, category: .picture)
        let critics = HeroAward(event: .criticsChoice, year: 2026, won: true, category: .picture)
        XCTAssertTrue(oscar.outranks(critics))
        XCTAssertFalse(critics.outranks(oscar))
    }

    private func episodes(_ json: String, now: String) throws -> (HeroEpisodes, Date, Calendar) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Lisbon"))
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: now))
        let answer = try JSONDecoder().decode(HeroEpisodes.Answer.self, from: Data(json.utf8))
        return (HeroEpisodes(answer, now: date, calendar: calendar), date, calendar)
    }

    func test_nextEpisode_withoutATimeCountsAllDay() throws {
        let (show, now, calendar) = try episodes("""
        {"status":"Running","_embedded":{"episodes":[
          {"season":1,"type":"regular","airdate":"2026-12-28","airtime":"","airstamp":"2026-12-28T00:00:00+00:00"}]}}
        """, now: "2026-12-28T20:00:00Z")
        XCTAssertEqual(show.upcoming(now: now, calendar: calendar), .today)
        XCTAssertFalse(show.isComplete(owned: [1: 1]))
    }

    func test_nextEpisode_saysEveryWeekOnlyWhileMoreFollow() throws {
        func airing(_ day: String) -> String { #"{"season":1,"type":"regular","airdate":"\#(day)","airtime":""}"# }
        func label(_ days: [String]) throws -> HeroEpisodes.Label? {
            let list = days.map(airing).joined(separator: ",")
            let (show, now, calendar) = try episodes(#"{"status":"Running","_embedded":{"episodes":[\#(list)]}}"#, now: "2026-12-25T12:00:00Z")
            return show.upcoming(now: now, calendar: calendar)
        }
        guard case .weekly = try label(["2026-12-30", "2027-01-06"]) else { return XCTFail("one a week") }
        guard case .weekday = try label(["2026-12-30"]) else { return XCTFail("the last one") }
        guard case .weekday = try label(["2026-12-30", "2027-01-20"]) else { return XCTFail("a break follows") }
        XCTAssertEqual(try label(["2026-12-26", "2027-01-02"]), .tomorrow)
    }

    func test_allEpisodes_needsEverySeason_andAFinishedOne() throws {
        let aired = #"{"season":1,"type":"regular","airdate":"2026-12-20","airtime":"21:00","airstamp":"2026-12-20T21:00:00+00:00"}"#
        func show(order: Int) throws -> HeroEpisodes {
            try episodes(#"{"status":"Running","_embedded":{"episodes":[\#(aired)],"seasons":[{"number":1,"episodeOrder":\#(order)}]}}"#,
                         now: "2026-12-25T12:00:00Z").0
        }
        XCTAssertTrue(try show(order: 1).isComplete(owned: [1: 1]))
        XCTAssertFalse(try show(order: 1).isComplete(owned: [:]))
        // More are planned, only without a date yet.
        XCTAssertFalse(try show(order: 8).isComplete(owned: [1: 1]))
    }
}
