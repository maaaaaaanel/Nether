// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Combine
import XCTest
@testable import Rivulet

@MainActor
final class SiriSearchTests: XCTestCase {
    func test_searchWaitsForTheShell() {
        let handler = DeepLinkHandler()
        var requests = 0
        let sink = handler.searchRequests.sink { requests += 1 }
        handler.search(for: " Dune ")
        XCTAssertEqual(requests, 0)
        handler.isShellReady = true
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(handler.takeSearch(), "Dune")
        XCTAssertNil(handler.takeSearch(), "a search opens once")
        handler.isShellReady = true
        XCTAssertEqual(requests, 1)
        sink.cancel()
    }

    func test_signOutDropsIt() {
        let handler = DeepLinkHandler()
        handler.search(for: "Dune")
        handler.dropHeldLink()
        XCTAssertNil(handler.takeSearch())
    }
}
