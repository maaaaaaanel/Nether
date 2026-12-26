// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Combine
import Foundation

/// The collections Settings offers for Home's hero, by library. A chosen one is stored with the hero's playlists
/// (`HomePlaylistPins`, `.hero`), marked as a collection, and `HomeHero.mix` keeps the hero at ten titles.
@MainActor
final class HeroCollections: ObservableObject {
    static let shared = HeroCollections()

    struct Group: Identifiable {
        let id: String
        let providerID: String
        let library: String
        let pins: [HomePlaylistPins.Pin]
    }

    @Published private(set) var groups: [Group] = []
    /// False until the servers have answered once.
    @Published private(set) var hasLoaded = false
    /// The ids of the chosen ones (`Pin.id`), published so a row redraws when it is switched.
    @Published private(set) var chosenIDs: Set<String> = []
    private var loadTask: Task<Void, Never>?
    private var changes: AnyCancellable?

    private init() {
        readChosen()
        changes = NotificationCenter.default.publisher(for: HomePlaylistPins.changedNotification)
            .sink { [weak self] _ in self?.readChosen() }
    }

    private func readChosen() { chosenIDs = Set(Self.chosen.map(\.id)) }

    /// Asks every server again. One that fails leaves its libraries out; what is chosen stays (`unlisted`).
    func load(from providers: [any MediaProvider]) async {
        // Another profile, or another device through iCloud, may have changed the choice.
        readChosen()
        loadTask?.cancel()
        let task = Task {
            var found: [Group] = []
            for provider in providers {
                let libraries = ((try? await provider.libraries()) ?? []).filter { HomeFeed.videoKinds.contains($0.kind) }
                let lists = await BoundedFanOut.map(libraries) { library -> (String, [MediaItem]) in
                    let items = (try? await provider.listedCollections(in: library)) ?? []
                    return (library.id, items)
                }
                // A box set can have members in several libraries.
                var seen: Set<String> = []
                for library in libraries {
                    let items = lists.first { $0.0 == library.id }?.1 ?? []
                    let pins = items.filter { seen.insert($0.ref.itemID).inserted }.map {
                        HomePlaylistPins.Pin(providerID: provider.id, playlistID: $0.ref.itemID, title: $0.title, isCollection: true)
                    }
                    if !pins.isEmpty {
                        found.append(Group(id: "\(provider.id)/\(library.id)", providerID: provider.id, library: library.title, pins: pins))
                    }
                }
            }
            guard !Task.isCancelled else { return }
            groups = found
            hasLoaded = true
        }
        loadTask = task
        await task.value
    }

    /// The collections the hero mixes in.
    static var chosen: [HomePlaylistPins.Pin] { HomePlaylistPins.pins(in: .hero).filter { $0.isCollection == true } }

    /// Chosen ones no server lists now, so they can still be switched off.
    var unlisted: [HomePlaylistPins.Pin] {
        let listed = Set(groups.flatMap { $0.pins.map(\.id) })
        return Self.chosen.filter { !listed.contains($0.id) }
    }

    static func isOn(_ pin: HomePlaylistPins.Pin) -> Bool {
        HomePlaylistPins.isPinned(MediaItemRef(providerID: pin.providerID, itemID: pin.playlistID), in: .hero)
    }

    static func set(_ pin: HomePlaylistPins.Pin, on: Bool) {
        if on {
            HomePlaylistPins.pin(pin, in: .hero)
        } else {
            HomePlaylistPins.unpin(MediaItemRef(providerID: pin.providerID, itemID: pin.playlistID), in: .hero)
        }
    }
}

extension PlexProvider {
    func listedCollections(in library: MediaLibrary) async throws -> [MediaItem] {
        try await plexCall {
            var found: [PlexMetadata] = []
            while true {
                let page = try await networkManager.getLibraryItemsWithTotal(
                    serverURL: serverURL, authToken: authToken, sectionId: library.id, start: found.count, size: 200,
                    sort: "titleSort", type: 18)
                found += page.items
                if page.items.isEmpty || found.count >= (page.totalSize ?? found.count) { break }
            }
            return found.map { PlexMediaMapper.item($0, providerID: id, serverURL: serverURL, authToken: authToken) }
        }
    }

    /// In the collection's own order. `children(of:)` answers nothing for a smart collection.
    func collectionItems(_ ref: MediaItemRef, limit: Int) async throws -> [MediaItem] {
        try await plexCall {
            try await networkManager.getHubItems(
                serverURL: serverURL, authToken: authToken, hubKey: "/library/collections/\(ref.itemID)/children",
                start: 0, count: limit
            ).items.map { PlexMediaMapper.item($0, providerID: id, serverURL: serverURL, authToken: authToken) }
        }
    }
}
