// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The iPad sidebar's own pages under Library, for the sidebar itself and for Account > Sidebar.
extension IOSLibrarySelection {
    var rowKey: String {
        switch self {
        case .downloads: SidebarRows.downloads
        case .favorites: SidebarArrangement.favorites
        case .watchlist: SidebarArrangement.watchlist
        case .library(let library), .music(let library): SidebarLibraryVisibility.key(for: library)
        case .playlists(let providerID): SidebarArrangement.playlists(server: providerID)
        }
    }

    var icon: String {
        switch self {
        case .downloads: "arrow.down.circle"
        case .favorites: "heart"
        case .watchlist: "bookmark"
        case .library(let library): library.iosIcon
        case .music: "music.note"
        case .playlists: "list.and.film"
        }
    }

    func title(_ labels: ServerLabels) -> String {
        switch self {
        case .downloads: String(localized: "Downloads")
        case .favorites: String(localized: "Favorites")
        case .watchlist: String(localized: "Watchlist")
        case .library(let library), .music(let library): labels.title(library.title, providerID: library.providerID)
        case .playlists(let providerID): labels.title(String(localized: "Playlists"), providerID: providerID)
        }
    }

    /// Every page, before hiding and ordering.
    static func pages(video: [MediaLibrary], music: [MediaLibrary], playlistServers: [String],
                      favorites: Bool, watchlist: Bool) -> [IOSLibrarySelection] {
        var pages: [IOSLibrarySelection] = [.downloads]
        if favorites { pages.append(.favorites) }
        if watchlist { pages.append(.watchlist) }
        pages += video.map { .library($0) }
        pages += music.map { .music($0) }
        pages += playlistServers.map { .playlists(providerID: $0) }
        return pages
    }
}

/// Account > Sidebar on iPad, Account > Tabs on iPhone: which rows show and in what order, as Apple TV's
/// Settings > Sidebar. The root applies a new order when Account closes. The pages under Library only hide here:
/// the sidebar's own Edit moves them.
struct IOSSidebarSettingsView: View {
    @EnvironmentObject private var browse: BrowseStore
    @EnvironmentObject private var plex: PlexSession
    @ObservedObject private var liveTV = LiveTVDataStore.shared
    @ObservedObject private var music = MusicLibraries.shared
    @AppStorage(IOSLibrarySettingsView.showPlaylistsKey) private var showPlaylists = true
    @AppStorage("showFavoritesTab") private var showFavorites = false
    @AppStorage(IOSSecondTab.key) private var secondTab = IOSSecondTab.watchlist
    @AppStorage(IOSSecondTab.titleKey) private var secondTabTitle = ""
    /// What the sidebar's own Edit changed.
    @AppStorage(Self.customizationKey) private var tabCustomization = TabViewCustomization()
    @State private var confirmingReset = false

    static let customizationKey = "iosTabCustomization"

    static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private var mainRows: [String] {
        SidebarRows.ordered(SidebarRows.main, by: browse.libraryOrder, key: { $0 }).filter { key in
            if key == SidebarArrangement.liveTV { return !liveTV.sources.isEmpty }
            if key == SidebarRows.second { return plex.isSignedIn || !secondTabTitle.isEmpty }
            return true
        }
    }

    private var pages: [IOSLibrarySelection] {
        IOSLibrarySelection.pages(
            video: (browse.libraries + browse.photoLibraries).sidebarOrder(servers: browse.providerOrder),
            music: music.libraries,
            playlistServers: showPlaylists ? browse.providerOrder.filter { browse.playlists[$0] != nil } : [],
            favorites: browse.offersFavorites, watchlist: plex.isSignedIn)
    }

    var body: some View {
        let mainRows = self.mainRows
        let pages = self.pages
        List {
            Section {
                ForEach(mainRows, id: \.self) { key in
                    row(key, title: title(ofMain: key), icon: icon(ofMain: key))
                }
                .onMove { move(mainRows, from: $0, to: $1) }
            } footer: {
                if Self.isPad {
                    Text("Check a row to show it and drag to move it. A new order appears when you close settings. Library always stays.")
                } else {
                    Text("Check a tab to show it and drag to move it. A new order appears when you close settings. Library always stays. Edit in the Library tab arranges its libraries.")
                }
            }
            if Self.isPad {
                Section {
                    ForEach(pages, id: \.self) { page in
                        row(page.rowKey, title: page.title(browse.labels), icon: page.icon)
                    }
                } header: {
                    Text("Library")
                } footer: {
                    Text("To move these, tap Edit in the sidebar itself. A library hidden here also leaves Home.")
                }
            }
            Section {
                Button("Reset", role: .destructive) { confirmingReset = true }
            }
        }
        .environment(\.editMode, .constant(.active))
        .navigationTitle(Self.isPad ? Text("Sidebar") : Text("Tabs"))
        .confirmationDialog("Reset the Sidebar?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                browse.resetSidebarRows()
                showFavorites = false
                tabCustomization = TabViewCustomization()
            }
        } message: {
            Text("Every row comes back in the original order, hidden libraries included.")
        }
    }

    @ViewBuilder
    private func row(_ key: String, title: String, icon: String) -> some View {
        if SidebarRows.fixed.contains(key) {
            Label(title, systemImage: icon)
        } else {
            // Favorites keep the switch they share with Account > Library and Apple TV.
            let isFavorites = key == SidebarArrangement.favorites
            let shown = isFavorites ? showFavorites && browse.isSidebarRowShown(key) : browse.isSidebarRowShown(key)
            IOSEditableRow(isOn: shown, toggle: {
                if isFavorites { showFavorites = !shown }
                browse.setSidebarRow(key, shown: !shown || isFavorites)
            }) {
                Label(title, systemImage: icon)
            }
        }
    }

    private func move(_ keys: [String], from: IndexSet, to: Int) {
        var moved = keys
        moved.move(fromOffsets: from, toOffset: to)
        browse.setSidebarOrder(moved)
    }

    private var secondIsLibrary: Bool { secondTab != IOSSecondTab.watchlist && secondTab != IOSSecondTab.discover }

    private func title(ofMain key: String) -> String {
        switch key {
        case SidebarArrangement.home: String(localized: "Home")
        case SidebarRows.library: String(localized: "Library")
        case SidebarArrangement.liveTV: String(localized: "Live TV")
        case SidebarArrangement.search: String(localized: "Search")
        default: secondIsLibrary && !secondTabTitle.isEmpty ? secondTabTitle : String(localized: "Watchlist")
        }
    }

    private func icon(ofMain key: String) -> String {
        switch key {
        case SidebarArrangement.home: "house"
        case SidebarRows.library: "rectangle.stack"
        case SidebarArrangement.liveTV: "play.tv"
        case SidebarArrangement.search: "magnifyingglass"
        default: secondIsLibrary ? "film.stack" : "bookmark"
        }
    }
}
