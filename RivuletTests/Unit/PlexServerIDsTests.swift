// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class PlexServerIDsTests: XCTestCase {
    private let machine = String(repeating: "ab12", count: 10)
    private let old = "plex:af63dc4c8601ec8c"
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: "PlexServerIDsTests")
        defaults.removePersistentDomain(forName: "PlexServerIDsTests")
    }

    override func tearDown() { defaults.removePersistentDomain(forName: "PlexServerIDsTests") }

    func test_standIn_isNeverAMachineIDOrAnotherServer() {
        XCTAssertTrue(PlexServerIDs.isStandIn(old))
        XCTAssertFalse(PlexServerIDs.isStandIn("plex:" + machine))
        XCTAssertFalse(PlexServerIDs.isStandIn("jellyfin:af63dc4c8601ec8c"))
        XCTAssertFalse(PlexServerIDs.isStandIn(old + "/1"))
    }

    func test_heroPins_moveToTheMachineID_onceEach() throws {
        let real = "plex:" + machine
        func pin(_ provider: String, _ id: String) -> HomePlaylistPins.Pin {
            .init(providerID: provider, playlistID: id, title: id, isCollection: true)
        }
        defaults.set(try JSONEncoder().encode([pin(old, "1"), pin("plex:1f63dc4c8601ec8", "2"), pin(real, "1"), pin("jellyfin:x", "1")]),
                     forKey: "heroPlaylistPins_user_7")
        XCTAssertTrue(PlexServerIDs.adopt(machineID: machine, defaults: defaults))
        let data = try XCTUnwrap(defaults.data(forKey: "heroPlaylistPins_user_7"))
        let pins = try JSONDecoder().decode([HomePlaylistPins.Pin].self, from: data)
        XCTAssertEqual(pins.map(\.id), ["\(real)/1", "\(real)/2", "jellyfin:x/1"])
        XCTAssertEqual(pins.first?.isCollection, true)
        XCTAssertFalse(PlexServerIDs.adopt(machineID: machine, defaults: defaults), "nothing left to change")
    }

    func test_lists_textsAndNames_move() {
        defaults.set(["\(old)/1", "plex:\(machine)/1", "jellyfin:x/2"], forKey: "sidebarLibraryOrder")
        defaults.set("library:\(old)|3", forKey: "iosSecondTab")
        defaults.set("{}", forKey: "photoLibraryQuery.\(old).4")
        defaults.set(["\(old):5"], forKey: "liveTVFavoriteChannelIds")
        XCTAssertTrue(PlexServerIDs.adopt(machineID: machine, defaults: defaults))
        XCTAssertEqual(defaults.stringArray(forKey: "sidebarLibraryOrder"), ["plex:\(machine)/1", "jellyfin:x/2"])
        XCTAssertEqual(defaults.string(forKey: "iosSecondTab"), "library:plex:\(machine)|3")
        XCTAssertEqual(defaults.string(forKey: "photoLibraryQuery.plex:\(machine).4"), "{}")
        XCTAssertNil(defaults.object(forKey: "photoLibraryQuery.\(old).4"))
        XCTAssertEqual(defaults.stringArray(forKey: "liveTVFavoriteChannelIds"), ["\(old):5"], "Live TV keeps its own ids")
    }
}
