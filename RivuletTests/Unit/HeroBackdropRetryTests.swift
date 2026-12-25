// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

@MainActor
final class HeroBackdropRetryTests: XCTestCase {
    func test_pausesGrow_thenGiveUp() {
        let pauses = (0..<20).compactMap { HeroBackdropRetry.pause(afterFailures: $0) }
        XCTAssertEqual(pauses, pauses.sorted())
        XCTAssertNil(HeroBackdropRetry.pause(afterFailures: 20))
    }

    /// The same picture asked for again after a failure is loaded again, not taken as shown.
    func test_failedPicture_canBeAskedForAgain() async {
        let backdrop = HeroBackdropView()
        let url = URL(string: "http://127.0.0.1:9/again.jpg")
        for _ in 0..<2 {
            let failed = expectation(description: "failed")
            backdrop.onLoadFailed = { failed.fulfill() }
            backdrop.setBackdrop(url: url)
            await fulfillment(of: [failed], timeout: 45)
            XCTAssertFalse(backdrop.showsBackdrop)
        }
    }
}
