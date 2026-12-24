// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class DownloadListTests: XCTestCase {
    private func record(_ id: String, _ state: DownloadState, received: Int64 = 0, expected: Int64? = nil) -> DownloadRecord {
        var record = DownloadRecord(providerID: "plex:srv", itemID: id, quality: "original", state: state,
                                    item: DownloadFixtures.item(id), metadata: PlexMetadata(ratingKey: id))
        record.receivedBytes = received
        record.expectedBytes = expected
        return record
    }

    func testUnfinishedComeFirstWithProgress() {
        let list = DownloadList(videos: [record("1", .completed, received: 100, expected: 100),
                                         record("2", .downloading, received: 25, expected: 100),
                                         record("3", .failed(reason: "x"))], music: [])
        XCTAssertEqual(list.unfinished.count, 2)
        XCTAssertEqual(list.unfinished.first { $0.isRunning }?.progress, 0.25)
        XCTAssertNil(list.unfinished.first { $0.isFailed }?.progress)
        XCTAssertEqual(list.saved.map(\.id), ["movies"])
        XCTAssertEqual(list.saved[0].entries[0].bytes, 100)
    }

    func testAWaitingDownloadKeepsItsProgress() {
        let list = DownloadList(videos: [record("1", .waitingForNetwork, received: 50, expected: 100)], music: [])
        XCTAssertEqual(list.unfinished[0].progress, 0.5)
    }

    func testPausedCanBeResumed() {
        let entry = DownloadList(videos: [record("1", .pausedByUser)], music: []).unfinished[0]
        XCTAssertTrue(entry.isPaused)
        XCTAssertFalse(entry.isRunning || entry.isFailed)
    }
}
