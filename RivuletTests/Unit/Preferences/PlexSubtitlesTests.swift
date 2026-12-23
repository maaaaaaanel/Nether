// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class PlexSubtitlesTests: XCTestCase {

    private func streams(_ json: String) throws -> [PlexStream] {
        try JSONDecoder().decode([PlexStream].self, from: Data(json.utf8))
    }

    private func media(_ streams: String) throws -> [PlexMedia] {
        try JSONDecoder().decode([PlexMedia].self, from: Data("[{\"id\":1,\"Part\":[{\"id\":5,\"Stream\":\(streams)}]}]".utf8))
    }

    private let portuguese = #"""
        [{"id":11,"streamType":2,"index":1,"languageCode":"eng","selected":true},
         {"id":12,"streamType":3,"index":2,"languageCode":"eng","codec":"srt"},
         {"id":13,"streamType":3,"index":3,"languageCode":"por","codec":"srt","selected":true}]
        """#
    private let none = #"""
        [{"id":11,"streamType":2,"index":1,"languageCode":"eng","selected":true},
         {"id":12,"streamType":3,"index":2,"languageCode":"eng","codec":"srt","forced":true,"default":true}]
        """#

    func testTheServersSelectionWinsOverSavedRules() throws {
        let picks = TrackIntentResolver.startingPlexSelection(streams: try streams(portuguese), followsPlexSubtitles: true)
        XCTAssertEqual(picks.subtitle, .track(13))
    }

    @MainActor
    func testTheServersAudioWinsOverASavedLanguage() throws {
        let saved = TrackIntentStore.audioIntent
        defer { TrackIntentStore.audioIntent = saved }
        TrackIntentStore.audioIntent = AudioIntent(language: "eng")
        let list = try streams(#"""
            [{"id":11,"streamType":2,"index":1,"languageCode":"eng","default":true},
             {"id":12,"streamType":2,"index":2,"languageCode":"jpn","selected":true}]
            """#)
        XCTAssertEqual(TrackIntentResolver.startingPlexSelection(streams: list, followsPlexSubtitles: true).audio, 12)
        XCTAssertEqual(TrackIntentResolver.startingPlexSelection(streams: list, followsPlexSubtitles: false).audio, 11)
    }

    func testNoneSelectedIsOff() throws {
        let list = try streams(none)
        XCTAssertEqual(PlexSubtitles.selection(in: list), .off)
        XCTAssertNil(PlexSubtitles.track(for: .off, streams: list, in: list.map { MediaTrack(from: $0) }, isPlexList: true))
    }

    func testTheSelectionMapsOntoTheEnginesTrack() throws {
        let engine = [MediaTrack(id: 2, name: "a", languageCode: "eng", codec: "srt", streamIndex: 2),
                      MediaTrack(id: 3, name: "b", languageCode: "por", codec: "srt", streamIndex: 3)]
        XCTAssertEqual(PlexSubtitles.track(for: .track(13), streams: try streams(portuguese), in: engine, isPlexList: false)?.id, 3)
    }

    func testAFreshReadReplacesTheSelection() throws {
        let old = try media(portuguese)
        let result = PlexSubtitles.refreshed(old, from: try media(none))
        XCTAssertEqual(PlexSubtitles.selection(in: result.first?.Part?.first?.Stream ?? []), .off)
        let unread = PlexSubtitles.refreshed(old, from: [])
        XCTAssertEqual(PlexSubtitles.selection(in: unread.first?.Part?.first?.Stream ?? []), .track(13))
    }
}
