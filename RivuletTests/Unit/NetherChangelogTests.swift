// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class NetherChangelogTests: XCTestCase {
    func test_whatsNewShowsEverythingAfterTheLastOneSeen() {
        XCTAssertEqual(NetherChangelog.unseen(since: NetherChangelog.current), [])
        XCTAssertEqual(NetherChangelog.unseen(since: ""), [NetherChangelog.current])
        XCTAssertEqual(NetherChangelog.unseen(since: "1.4.2 (147)"), [NetherChangelog.current])
        let versions = NetherChangelog.entries.map(\.version)
        XCTAssertEqual(NetherChangelog.unseen(since: versions[versions.count - 1]), Array(versions.dropLast().prefix(5)))
    }

    func test_versionsAreUniqueAndNewestFirst() {
        let numbers = NetherChangelog.entries.compactMap { Int($0.version.dropFirst("Nether ".count)) }
        XCTAssertEqual(numbers, Array((1...NetherChangelog.entries.count).reversed()))
    }

    func test_rivuletsEntriesAreNamed() {
        XCTAssertEqual(NetherChangelog.title("Nether 2"), "Nether 2")
        XCTAssertEqual(NetherChangelog.title("1.4.2 (147)"), "Rivulet 1.4.2 (147)")
    }
}
