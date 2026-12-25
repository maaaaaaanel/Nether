// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class HeroDescriptionTests: XCTestCase {
    func testDescriptionIsNotCutAtAnAbbreviation() {
        let summary = "Dr. Ryland Grace wakes up alone. He remembers nothing."
        XCTAssertEqual(HeroDescription.text(tagline: nil, summary: summary), summary)
    }

    func testTaglineComesFirst() {
        XCTAssertEqual(HeroDescription.text(tagline: "Believe.", summary: "A long story."), "Believe.")
        XCTAssertEqual(HeroDescription.text(tagline: " ", summary: "A long story."), "A long story.")
    }

    func testParagraphsBecomeOneAndNothingStaysNothing() {
        XCTAssertEqual(HeroDescription.text(tagline: nil, summary: "One.\n\nTwo."), "One. Two.")
        XCTAssertNil(HeroDescription.text(tagline: "", summary: nil))
    }
}
