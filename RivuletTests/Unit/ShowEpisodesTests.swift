// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

/// The one row with a show's episodes on iPhone and iPad.
final class ShowEpisodesTests: XCTestCase {
    private func ref(_ id: String) -> MediaItemRef { MediaItemRef(providerID: "plex:a", itemID: id) }

    private func item(_ id: String, _ kind: MediaKind, parent: String?, number: Int? = nil, season: Int, watched: Bool = false) -> MediaItem {
        MediaItem(
            ref: ref(id), kind: kind, title: id, sortTitle: nil, overview: nil, year: nil, runtime: 1800,
            parentRef: parent.map(ref), grandparentRef: nil, episodeNumber: number, seasonNumber: season, childProgress: nil,
            userState: MediaUserState(isPlayed: watched, viewOffset: 0, isFavorite: false, lastViewedAt: nil),
            artwork: MediaArtwork(poster: nil, backdrop: nil, thumbnail: nil, logo: nil), parentArtwork: nil, grandparentArtwork: nil)
    }

    private func show(watched: Bool = false) -> ShowEpisodes {
        ShowEpisodes([item("s0e1", .episode, parent: "s0", number: 1, season: 0, watched: watched),
                      item("s1e2", .episode, parent: "s1", number: 2, season: 1, watched: true),
                      item("s1e1", .episode, parent: "s1", number: 1, season: 1, watched: true),
                      item("s1e1", .episode, parent: "s1", number: 1, season: 1, watched: true),
                      item("s2e1", .episode, parent: "elsewhere", number: 1, season: 2, watched: true),
                      item("s2e2", .episode, parent: "s2", number: 2, season: 2, watched: watched)],
                     seasons: [item("s0", .season, parent: "show", season: 0, watched: watched),
                               item("s1", .season, parent: "show", season: 1, watched: true),
                               item("s2", .season, parent: "show", season: 2, watched: watched),
                               item("s3", .season, parent: "show", season: 3)])
    }

    func test_seasonsFollowEachOther_specialsLast_eachEpisodeOnce() {
        XCTAssertEqual(show().episodes.map(\.ref.itemID), ["s1e1", "s1e2", "s2e1", "s2e2", "s0e1"])
        XCTAssertEqual(show().seasons.map(\.ref.itemID), ["s1", "s2", "s0"])
        XCTAssertEqual(show().season(of: ref("s2e1")), ref("s2"))
    }

    func test_opensOnTheEpisodeToGoOnWith() {
        XCTAssertEqual(show().firstSeason(next: nil), ref("s2"))
        XCTAssertEqual(show().start(of: ref("s2"), next: nil), ref("s2e2"))
        XCTAssertEqual(show().start(of: ref("s1"), next: nil), ref("s1e1"))
        XCTAssertEqual(show().upNext(next: nil), ref("s2e2"))
        let special = item("s0e1", .episode, parent: "s0", number: 1, season: 0)
        XCTAssertEqual(show().firstSeason(next: special), ref("s0"))
        XCTAssertEqual(show().upNext(next: special), ref("s0e1"))
    }

    func test_aWatchedShowStartsOver_andMarksNothing() {
        XCTAssertEqual(show(watched: true).playTarget(next: nil)?.ref, ref("s1e1"))
        XCTAssertNil(show(watched: true).upNext(next: nil))
    }
}
