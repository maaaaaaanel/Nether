// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

@MainActor
final class SubtitleSDHTests: XCTestCase {
    /// A file whose SDH track is marked by its title alone (issue 50).
    private func streams() throws -> [PlexStream] {
        try JSONDecoder().decode([PlexStream].self, from: Data("""
        [{"id":11,"streamType":3,"index":2,"codec":"srt","language":"English","languageCode":"eng","displayTitle":"English (SRT)","default":true},
         {"id":12,"streamType":3,"index":3,"codec":"srt","language":"English","languageCode":"eng","displayTitle":"English (SRT)","title":"SDH"},
         {"id":13,"streamType":3,"index":4,"codec":"srt","language":"Español","languageCode":"spa","displayTitle":"Español (SRT)","title":"Latin American"},
         {"id":14,"streamType":2,"index":1,"codec":"ac3","displayTitle":"English","title":"Hearing impaired"}]
        """.utf8))
    }

    func test_titles() {
        for title in ["SDH", "English (SDH)", "English [sdh]", "eng_SDH", "Hearing Impaired", "for the hard of hearing"] {
            XCTAssertTrue(SubtitleSDH.isNamed(title), title)
        }
        for title in ["", "English", "Latin American", "SDHC", "Non-SDH", "English (non SDH)", "Forced", "CC"] {
            XCTAssertFalse(SubtitleSDH.isNamed(title), title)
        }
    }

    func test_theTitleMarksTheStream_onlyForSubtitles() throws {
        XCTAssertEqual(try streams().map(\.isSDH), [false, true, false, false])
    }

    /// Both lists agree, so a pick without an exact counterpart still finds its own stream.
    func test_aPickIsSavedOnTheSDHStream() throws {
        let server = try streams().filter(\.isSubtitle).map { MediaTrack(from: $0) }
        let picked = MediaTrack(id: 9, name: "SDH", language: "eng", languageCode: "eng", codec: "subrip",
                                isHearingImpaired: SubtitleSDH.isSDH(marked: false, titles: "SDH"))
        XCTAssertEqual(ServerTracks.streamID(forSubtitle: 9, engine: [picked], server: server), 12)
    }

    func test_turningSubtitlesOn_keepsPlainAndSDHApart() throws {
        let tracks = try streams().filter(\.isSubtitle).map { MediaTrack(from: $0) }
        func on(_ sdh: Bool) -> Int? {
            TrackIntentResolver.resolveSubtitle(
                intent: .track(language: "eng", forced: false, hearingImpaired: sdh, codec: "srt"), in: tracks)?.id
        }
        XCTAssertEqual(on(false), 11)
        XCTAssertEqual(on(true), 12)
    }

    func test_theNameSaysSDHOnce() {
        XCTAssertEqual(MediaTrack(id: 1, name: "English (SDH)", isHearingImpaired: true).displayName, "English (SDH)")
    }
}
