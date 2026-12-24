// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class UpNextCardTests: XCTestCase {
    private func opening(_ duration: TimeInterval = 2700, credits: TimeInterval? = nil, atCredits: Bool = true,
                         countdown: Int = 5) -> TimeInterval? {
        UpNextCard.opening(duration: duration, creditsStart: credits, opensAtCredits: atCredits, countdown: countdown)
    }

    func test_opening() {
        XCTAssertEqual(opening(credits: 2600), 2600)
        XCTAssertEqual(opening(), 2695, "No marker: one countdown before the end")
        XCTAssertEqual(opening(credits: 2600, atCredits: false), 2695, "Credits set to play out")
        XCTAssertEqual(opening(countdown: 0), 2700)
        XCTAssertEqual(opening(100, countdown: 20), 85, "Never before 85% of a short video")
        XCTAssertNil(opening(45))
    }

    func test_countdownRunsOnceAndEnds() {
        var card = UpNextCard()
        card.follow(2694, opening: 2695, ended: false, countdown: 2)
        XCTAssertFalse(card.isShown)
        card.follow(2695, opening: 2695, ended: false, countdown: 2)
        XCTAssertTrue(card.isShown)
        XCTAssertFalse(card.countDown())
        card.follow(2696, opening: 2695, ended: true, countdown: 2)
        XCTAssertEqual(card.remaining, 1, "Reaching the end does not start it again")
        XCTAssertTrue(card.countDown())
        XCTAssertFalse(card.countDown())
    }

    func test_dismissalHoldsUntilWellBack() {
        var card = UpNextCard()
        card.follow(2600, opening: 2600, ended: false, countdown: 5)
        card.dismiss()
        XCTAssertTrue(card.isOpen)
        XCTAssertFalse(card.isShown)
        XCTAssertNil(card.remaining)
        card.follow(2595, opening: 2600, ended: false, countdown: 5)
        card.follow(2601, opening: 2600, ended: false, countdown: 5)
        XCTAssertFalse(card.isShown)
        card.follow(2500, opening: 2600, ended: false, countdown: 5)
        card.follow(2601, opening: 2600, ended: false, countdown: 5)
        XCTAssertTrue(card.isShown)
        XCTAssertEqual(card.remaining, 5)
    }

    func test_countdownOffWaits() {
        var card = UpNextCard()
        card.follow(2700, opening: 2700, ended: true, countdown: 0)
        XCTAssertTrue(card.isShown)
        XCTAssertNil(card.remaining)
    }

    /// Going to Picture in Picture during the credits moves the opening later.
    func test_laterOpeningClosesIt() {
        var card = UpNextCard()
        card.follow(2600, opening: 2600, ended: false, countdown: 5)
        card.follow(2601, opening: 2695, ended: false, countdown: 5)
        XCTAssertFalse(card.isOpen)
        XCTAssertNil(card.remaining)
    }
}
