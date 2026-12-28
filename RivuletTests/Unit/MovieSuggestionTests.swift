// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class MovieSuggestionTests: XCTestCase {
    private typealias Facts = MovieSuggestion.Facts

    private let dune = Facts(id: "1", title: "Dune", year: 2021, day: "2021-10-22", guid: "plex://1")
    private let second = Facts(id: "2", title: "Dune: Part Two", year: 2024, day: "2024-03-01")
    private let third = Facts(id: "3", title: "Dune: Part Three", year: 2026)

    private func pick(_ current: MovieSuggestion.Facts, collection: [MovieSuggestion.Facts] = [],
                      similar: [MovieSuggestion.Facts] = []) -> MovieSuggestion.Pick<MovieSuggestion.Facts>? {
        MovieSuggestion.pick(after: current, collection: collection, similar: similar, facts: { $0 })
    }

    func testNextOfTheCollectionByReleaseInAnyOrder() {
        let found = pick(dune, collection: [third, second], similar: [Facts(id: "9", title: "Arrival", year: 2016)])
        XCTAssertEqual(found?.item, second)
        XCTAssertEqual(found?.reason, .collection)
    }

    func testWatchedMoviesAreSkipped() {
        var watched = second
        watched.isWatched = true
        XCTAssertEqual(pick(dune, collection: [watched, third])?.item, third)
    }

    func testLastOfTheCollectionOffersASimilarMovie() {
        let show = Facts(id: "7", isMovie: false, title: "Foundation", year: 2021)
        let arrival = Facts(id: "9", title: "Arrival", year: 2016)
        let found = pick(third, collection: [dune, second], similar: [show, arrival])
        XCTAssertEqual(found?.item, arrival)
        XCTAssertEqual(found?.reason, .similar)
    }

    func testAnotherEditionIsTheSameMovie() {
        let edition = Facts(id: "5", title: "Dune (IMAX)", year: 2021, day: "2021-11-01", guid: "plex://1")
        let copy = Facts(id: "6", title: "dune", year: 2021)
        XCTAssertNil(pick(dune, collection: [edition], similar: [edition, copy]))
    }

    func testNothingToOffer() {
        XCTAssertNil(pick(dune))
    }
}
