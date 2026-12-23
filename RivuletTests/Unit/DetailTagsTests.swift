// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

@MainActor
final class DetailTagsTests: XCTestCase {
    private func video(_ range: VideoTrack.VideoRange, base: Int? = nil, plus: Bool = false) -> VideoTrack {
        VideoTrack(id: "1", codec: "hevc", profile: nil, level: nil, width: 3840, height: 2160, frameRate: nil, bitrate: nil,
                   videoRange: range, isDefault: true, scanType: nil, hasHDR10Plus: plus, dolbyVisionBase: base)
    }

    private func subtitle(_ id: String, _ language: String, forced: Bool = false, sdh: Bool = false, selected: Bool = false) -> SubtitleTrack {
        SubtitleTrack(id: id, index: 0, codec: "srt", language: language, title: nil, extendedTitle: nil, isDefault: false,
                      isForced: forced, isHearingImpaired: sdh, isEmbedded: true, externalURL: nil, isSelected: selected)
    }

    func test_range_namesTheProfile() {
        XCTAssertEqual(DetailTags.range(video(.dolbyVision(profile: 7), base: 6)), ["Dolby Vision P7"])
        XCTAssertEqual(DetailTags.range(video(.dolbyVision(profile: 8), base: 1, plus: true)), ["Dolby Vision P8.1", "HDR10+"])
        XCTAssertEqual(DetailTags.range(video(.dolbyVision(profile: 5), base: 0)), ["Dolby Vision P5"])
        XCTAssertEqual(DetailTags.range(video(.dolbyVision(profile: 0))), ["Dolby Vision"])
        XCTAssertEqual(DetailTags.range(video(.hdr10)), ["HDR10"])
        XCTAssertEqual(DetailTags.range(video(.sdr)), [])
        XCTAssertEqual(DetailTags.range(video(.dolbyVision(profile: 7), base: 6), layer: .full), ["Dolby Vision P7 FEL"])
    }

    func test_subtitles_followThePlexSelection() {
        let follows = PlexSubtitles.follows
        defer { PlexSubtitles.follows = follows }
        PlexSubtitles.follows = true
        let english = subtitle("1", "English", sdh: true)
        XCTAssertEqual(DetailTags.subtitles(in: [english, subtitle("2", "Dutch", selected: true)], audio: nil), "Subtitles: Dutch")
        XCTAssertEqual(DetailTags.subtitles(in: [subtitle("1", "English", sdh: true, selected: true)], audio: nil), "Subtitles: English SDH")
        XCTAssertEqual(DetailTags.subtitles(in: [english], audio: nil), "Subtitles Off")
        XCTAssertEqual(DetailTags.subtitles(in: [], audio: nil), "No Subtitles")
    }
}
