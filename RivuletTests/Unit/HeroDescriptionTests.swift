// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class HeroDescriptionTests: XCTestCase {
    func testDescriptionIsNotCutAtAnAbbreviation() {
        let summary = "Dr. Ryland Grace wakes up alone. He remembers nothing."
        XCTAssertEqual(HeroDescription.text(summary), summary)
    }

    func testParagraphsBecomeOneAndNothingStaysNothing() {
        XCTAssertEqual(HeroDescription.text("One.\n\nTwo."), "One. Two.")
        XCTAssertNil(HeroDescription.text(nil))
    }
}
