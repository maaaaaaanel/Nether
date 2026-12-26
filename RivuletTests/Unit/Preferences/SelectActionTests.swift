// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class SelectActionTests: XCTestCase {
    private typealias Place = SelectAction.Place
    private let keys = SelectAction.Place.allCases.map(\.rawValue) + ["continueWatchingInstantResume"]
    private var saved: [String: Any] = [:]

    override func setUp() {
        super.setUp()
        for key in keys {
            saved[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() {
        for key in keys { UserDefaults.standard.set(saved[key], forKey: key) }
        super.tearDown()
    }

    func testNothingChangesUntilSomethingIsChosen() {
        XCTAssertEqual(Place.allCases.map(\.action), [.play, .play, .page, .play])
    }

    func testInstantResumeTurnedOffStaysOff() {
        UserDefaults.standard.set(false, forKey: "continueWatchingInstantResume")
        XCTAssertEqual(Place.continueWatchingEpisode.action, .page)
        XCTAssertEqual(Place.continueWatchingMovie.action, .page)
        Place.continueWatchingMovie.action = .play
        XCTAssertEqual(Place.continueWatchingMovie.action, .play)
        XCTAssertEqual(Place.continueWatchingEpisode.action, .page)
    }

    func testAChoiceThePlaceDoesNotHaveIsIgnored() {
        XCTAssertEqual(Place.showPageEpisode.resolve("show"), .play)
        XCTAssertEqual(Place.episode.resolve(""), .page)
    }

    func testNextGoesThroughAllChoices() {
        var seen: [SelectAction] = []
        for _ in Place.episode.choices {
            Place.episode.action = Place.episode.next
            seen.append(Place.episode.action)
        }
        XCTAssertEqual(seen, [.show, .play, .page])
    }

    func testAShowHasOneCardAndTheTappedTitleKeepsItsOwn() {
        func episode(_ id: String, of show: String) -> MediaItem {
            JellyfinFixtures.mediaItem(id, kind: .episode, grandparent: show)
        }
        let row = [episode("1", of: "a"), JellyfinFixtures.mediaItem("m", kind: .movie), episode("2", of: "a"), episode("3", of: "b")]
        XCTAssertEqual(ShowCards.rows(row, tapped: 2), [1, 2, 3])
        XCTAssertEqual(ShowCards.rows(row, tapped: 1), [0, 1, 3])
        XCTAssertEqual(ShowCards.rows(row, tapped: 9), [])
    }
}
