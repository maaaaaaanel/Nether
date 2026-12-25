// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class HeroInfoTests: XCTestCase {
    func testLineHasTypeGenresAndYear() {
        XCTAssertEqual(HeroInfo.line(type: "Movie", genres: ["Action", "Comedy"], year: 2026), "Movie · Action · Comedy · 2026")
    }

    func testMissingPartsLeaveNoGap() {
        XCTAssertEqual(HeroInfo.line(type: "TV Show", genres: [""], year: nil), "TV Show")
        XCTAssertNil(HeroInfo.line(type: nil, genres: [], year: nil))
    }
}
