// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The iPad sidebar's own pages under Library, in the order and with the names it shows.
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

/// Account > Appearance > Tabs, on iPhone only: which tabs show, in what order, and what the one after Home opens. The
/// root applies a new order when Account closes. The iPad has its sidebar's own Edit instead.
struct IOSSidebarSettingsView: View {
    @EnvironmentObject private var browse: BrowseStore
    @EnvironmentObject private var plex: PlexSession
    @ObservedObject private var liveTV = LiveTVDataStore.shared
    @AppStorage("showFavoritesTab") private var showFavorites = false
    @AppStorage(IOSSecondTab.key) private var secondTab = IOSSecondTab.watchlist
    @AppStorage(IOSSecondTab.titleKey) private var secondTabTitle = ""
    @State private var confirmingReset = false

    static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    /// The tabs that move: every one but Search.
    private var movableTabs: [String] {
        SidebarRows.tabs(by: browse.libraryOrder).filter { key in
            if key == SidebarArrangement.search { return false }
            if key == SidebarArrangement.liveTV { return !liveTV.sources.isEmpty }
            if key == SidebarRows.second { return plex.isSignedIn || !secondTabTitle.isEmpty }
            return true
        }
    }

    var body: some View {
        let tabs = movableTabs
        List {
            Section {
                ForEach(tabs, id: \.self) { row($0) }
                    .onMove { move(tabs, from: $0, to: $1) }
                // Outside the rows that move, so nothing can be dropped below it either.
                row(SidebarArrangement.search)
            } footer: {
                Text("Check a tab to show it and drag to move it. A new order appears when you close settings. Home and Library always stay, and Search is always on the right. Edit in the Library tab arranges its libraries.")
            }
            Section {
                IOSSecondTabPicker().pickerStyle(.menu)
            } footer: {
                Text("A tab for your Watchlist or one of your libraries.")
            }
            Section {
                Button("Reset", role: .destructive) { confirmingReset = true }
            }
        }
        .environment(\.editMode, .constant(.active))
        .navigationTitle("Tabs")
        .confirmationDialog("Reset the Tabs?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                browse.resetSidebarRows()
                showFavorites = false
            }
        } message: {
            Text("Every row comes back in the original order, hidden libraries included.")
        }
    }

    @ViewBuilder
    private func row(_ key: String) -> some View {
        if SidebarRows.fixed.contains(key) {
            Label(title(of: key), systemImage: icon(of: key))
        } else {
            let shown = browse.isSidebarRowShown(key)
            IOSEditableRow(isOn: shown, toggle: { browse.setSidebarRow(key, shown: !shown) }) {
                Label(title(of: key), systemImage: icon(of: key))
            }
        }
    }

    private func move(_ keys: [String], from: IndexSet, to: Int) {
        var moved = keys
        moved.move(fromOffsets: from, toOffset: to)
        browse.setSidebarOrder(moved)
    }

    private var secondIsLibrary: Bool { secondTab != IOSSecondTab.watchlist && secondTab != IOSSecondTab.discover }

    private func title(of key: String) -> String {
        switch key {
        case SidebarArrangement.home: String(localized: "Home")
        case SidebarRows.library: String(localized: "Library")
        case SidebarArrangement.liveTV: String(localized: "Live TV")
        case SidebarArrangement.search: String(localized: "Search")
        default: secondIsLibrary && !secondTabTitle.isEmpty ? secondTabTitle : String(localized: "Watchlist")
        }
    }

    private func icon(of key: String) -> String {
        switch key {
        case SidebarArrangement.home: "house"
        case SidebarRows.library: "rectangle.stack"
        case SidebarArrangement.liveTV: "play.tv"
        case SidebarArrangement.search: "magnifyingglass"
        default: secondIsLibrary ? "film.stack" : "bookmark"
        }
    }
}
