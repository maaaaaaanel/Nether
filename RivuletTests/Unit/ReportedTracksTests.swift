// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class ReportedTracksTests: XCTestCase {
    private func freshKey() -> String { UUID().uuidString }

    override func setUp() { UserDefaults.standard.removeObject(forKey: ServerTracks.key) }
    override func tearDown() { UserDefaults.standard.removeObject(forKey: ServerTracks.key) }

    func testTheServersChoiceIsReportedAndNoSubtitleIsOff() {
        let key = freshKey()
        ReportedTracks.opened(key, audio: nil, subtitle: nil, defaultAudio: 1, defaultSubtitle: nil)
        XCTAssertEqual(ReportedTracks.current(key), .init(audio: 1, subtitle: -1))
    }

    func testAPickStaysThroughANewStreamUntilAReportCarriedIt() {
        let key = freshKey()
        ReportedTracks.opened(key, audio: nil, subtitle: nil, defaultAudio: 1, defaultSubtitle: 3)
        ReportedTracks.picked(key, subtitle: 4)
        ReportedTracks.opened(key, audio: nil, subtitle: nil, defaultAudio: 1, defaultSubtitle: 3)
        XCTAssertEqual(ReportedTracks.current(key), .init(audio: 1, subtitle: 4, isUnsent: true))

        ReportedTracks.sent(key, ReportedTracks.current(key))
        XCTAssertEqual(ReportedTracks.current(key), .init(audio: 1, subtitle: 4))
        ReportedTracks.opened(key, audio: nil, subtitle: nil, defaultAudio: 2, defaultSubtitle: 5)
        XCTAssertEqual(ReportedTracks.current(key), .init(audio: 2, subtitle: 5))
    }

    func testAPickMadeDuringAReportStillWaits() {
        let key = freshKey()
        ReportedTracks.picked(key, audio: 1)
        let sending = ReportedTracks.current(key)
        ReportedTracks.picked(key, audio: 2)
        ReportedTracks.sent(key, sending)
        XCTAssertEqual(ReportedTracks.current(key)?.isUnsent, true)
    }

    func testNothingIsReportedWithTheSettingOff() {
        let key = freshKey()
        ReportedTracks.picked(key, audio: 1)
        UserDefaults.standard.set(false, forKey: ServerTracks.key)
        XCTAssertNil(ReportedTracks.current(key))
    }
}
