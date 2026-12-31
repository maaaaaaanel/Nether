// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Tab bar on iPhone, sidebar on iPad (with each video library listed under Library).
struct IOSRootView: View {
    @EnvironmentObject private var plex: PlexSession
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// This window's tab. A new window, or a launch after the app was closed, opens the tab used last.
    @SceneStorage("iosSelectedTab") private var sceneTab: String?
    @AppStorage("iosLastTab") private var lastTab = "home"
    private var selectedTab: String {
        get { sceneTab ?? lastTab }
        nonmutating set {
            if newValue != selectedTab { leftTab = (selectedTab, .now) }
            sceneTab = newValue
            lastTab = newValue
        }
    }
    /// The tab last switched away from, and when.
    @State private var leftTab: (tab: String, at: Date)?
    /// The tab after Home: Discover, or the library picked in Account > Library.
    @AppStorage(IOSSecondTab.key) private var secondTab = IOSSecondTab.watchlist
    @AppStorage(IOSSecondTab.titleKey) private var secondTabStoredTitle = ""
    @AppStorage(IOSSecondTab.iconKey) private var secondTabStoredIcon = ""
    /// The Library tab's open library or list, reopened at the next launch.
    @AppStorage(Self.lastLibraryKey) private var lastLibrary = ""
    /// `lastLibrary` as found at launch, until it opens or the libraries load without it.
    @State private var pendingLibrary: String?
    @ObservedObject private var playback = IOSPlaybackController.shared
    @ObservedObject private var musicNow = IOSMusicNowState.shared
    @ObservedObject private var musicStore = MusicLibraries.shared
    /// Music libraries Settings > Library has not hidden.
    private var musicLibraries: [MediaLibrary] { browse.shownMusic(musicStore.libraries) }
    @Namespace private var musicZoom
    @State private var showingNowPlaying = false
    @State private var showingAccount = false
    /// Nether: picked in Settings > Downloads, played once that sheet is gone.
    @State private var pickedDownload: DownloadRecord?
    @State private var showingWhatsNew = false
    @State private var whatsNewVersions: [String] = []
    @ObservedObject private var profiles = PlexUserProfileManager.shared
    @State private var choosingProfile = false
    @AppStorage("lastSeenBuild") private var lastSeenBuild = ""
    @AppStorage(IOSLibrarySettingsView.showPlaylistsKey) private var showPlaylists = true
    /// The iPad sidebar's own tab customization: a library dragged into the top bar stays there.
    @AppStorage("iosTabCustomization") private var tabCustomization = TabViewCustomization()
    @ObservedObject private var liveTV = LiveTVDataStore.shared
    /// The first-run welcome stands in for the tabs until Start Watching; signing out of everything clears it.
    @AppStorage(SetupSources.completeKey) private var setupComplete = SetupSources.hasAnySource
    @AppStorage("showFavoritesTab") private var showFavorites = false
    @State private var backgroundedAt: Date?
    /// Home's pushed pages, so a `rivulet://` link can open one.
    @State private var homePath = NavigationPath()
    /// The Library tab's selection, column and detail path, so "Go to Downloads" can open it from any tab.
    @State private var librarySelection: IOSLibrarySelection?
    @State private var libraryColumn = NavigationSplitViewColumn.sidebar
    @State private var libraryPath = NavigationPath()
    /// Each sidebar library tab's pushed pages, by tab value, so they can follow the
    /// library into the Library tab when the window narrows and the tab goes away.
    @State private var sidebarPaths: [String: NavigationPath] = [:]
    /// Where the tab view shows its tabs, as the tabs' content reports it (only content can
    /// read it): the iPad sidebar or the top bar. Nil until the first report.
    @State private var tabBarPlacement: TabBarPlacement?
    /// The library menu on the top bar's Library item.
    @State private var showingLibraryMenu = false
    @State private var tabViewReported = false
    /// Nether: the row order the tab view was built with (`applyRowOrder`), and the count that rebuilds it.
    @State private var rowOrder = SidebarLibraryOrder.stored()
    @State private var tabGeneration = 0
    @Namespace private var homeZoom
    @Namespace private var discoverZoom
    @Namespace private var libraryZoom
    @Namespace private var sidebarZoom
    @Namespace private var searchZoom
    /// The app's one gate: a window opened after launch finds it finished and shows no splash.
    @ObservedObject private var splashGate: LaunchSplashGate
    /// The splash's exit has played; launch sheets wait for it.
    @State private var splashGone: Bool
    /// What's New found at launch, held until the splash has gone.
    @State private var whatsNewPending = false

    init(splashGate: LaunchSplashGate) {
        self.splashGate = splashGate
        _splashGone = State(initialValue: splashGate.isFinished)
        _pendingLibrary = State(initialValue: UserDefaults.standard.string(forKey: Self.lastLibraryKey).flatMap { $0.isEmpty ? nil : $0 })
    }

    private static let lastLibraryKey = "iosLastLibrary"

    var body: some View {
        ZStack {
            if setupComplete {
                sidebarSync(libraryObservers(launchChrome))
                    .background { if IOSSidebarSettingsView.isPad { IOSLibraryItemTap.Watcher() } }
            } else {
                IOSWelcomeView(onDone: startWatching)
                    .zIndex(1)
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
                    // Store the key, so connecting a source here can't flip the unset default.
                    // A new install sets up instead; What's New is for updates.
                    .onAppear {
                        setupComplete = false
                        lastSeenBuild = IOSChangelog.currentVersion
                        splashGate.landingIsUp()
                    }
            }
        }
        .onChange(of: SetupSources.hasAnySource) { _, has in
            if !has { setupComplete = false }
        }
        // Over the welcome, the tab bar, sidebar and bars too, until its exit has played.
        .overlay {
            if !splashGone {
                IOSLaunchSplash(finished: splashGate.isFinished) { splashGone = true }
                    .ignoresSafeArea()
            }
        }
    }

    private func startWatching() {
        // Live TV alone: open on it, not on a Home with nothing to show.
        if SetupSources.opensToLiveTV { selectedTab = "live-tv" }
        withAnimation(.easeInOut(duration: 0.5)) { setupComplete = true }
    }

    private var launchChrome: some View {
        TabView(selection: tabSelection) {
            // Nether: five fixed places filled in the profile's order. A new order rebuilds the tab view
            // (`tabGeneration`), because UIKit's tab bar crashes on tabs that change under it.
            mainTab(mainOrder[0])
            mainTab(mainOrder[1])
            mainTab(mainOrder[2])
            mainTab(mainOrder[3])
            mainTab(mainOrder[4])
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabViewCustomization($tabCustomization)
        // Nether: settings from the iPad sidebar too, as on Apple TV.
        .tabViewSidebarBottomBar {
            Button { showingAccount = true } label: {
                Label("Settings", systemImage: "gearshape")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .id(tabGeneration)
        // Large loads (a large channel list or guide); the full-screen player covers it.
        .overlay(alignment: .top) { LoadingPill() }
        .tabViewSearchActivation(.searchTabSelection)
        .tabBarMinimizeBehavior(.onScrollDown)
        .musicMiniPlayer(isEnabled: musicNow.track != nil, namespace: musicZoom) { showingNowPlaying = true }
        .sheet(isPresented: $showingNowPlaying) {
            IOSNowPlayingSheet()
                .navigationTransition(.zoom(sourceID: "nowPlaying", in: musicZoom))
        }
        .musicHost(showingNowPlaying: $showingNowPlaying)
        .environment(\.openAccount) { showingAccount = true }
        .environment(\.openDownloads, openDownloads)
        .sheet(isPresented: $showingAccount, onDismiss: accountClosed) {
            IOSAccountView()
                .iosSessionObjects(plex)
                .environment(\.playDownload) {
                    pickedDownload = $0
                    showingAccount = false
                }
        }
        // Captured, so the body reads it: otherwise the sheet can open with the old, empty list.
        .sheet(isPresented: $showingWhatsNew) { [whatsNewVersions] in IOSWhatsNewSheet(versions: whatsNewVersions) }
        .sheet(isPresented: $choosingProfile) { IOSProfilePickerSheet() }
        // Content is withheld until a profile is entered: ask who is watching,
        // and nothing of the locked profile's keeps playing.
        .onChange(of: profiles.needsProfileSelection, initial: true) { _, needed in
            if needed { playback.close() }
            choosingProfile = needed
        }
        // Only Home's hero is worth waiting for; another restored tab opens without it.
        .onChange(of: showsHome, initial: true) { _, home in
            if !home { splashGate.heroIsReady() }
        }
        .onChange(of: splashGone) { presentWhatsNewIfReady() }
        .onChange(of: splashGone, initial: true) { _, gone in if gone { IOSExtrasStage.playSeasonal() } }
        .iosPlaybackHost(playback)
        .modifier(IOSLinkHost(arrived: closeSheets, show: showLinked))
        .task { showWhatsNewIfUpdated() }
        #if DEBUG
        .task { await applyScreenshotState() }
        #endif
        .task {
            await plex.verifyConnection()
            // A launch that first had to enter the saved profile is signed in only now.
            showWhatsNewIfUpdated()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                backgroundedAt = .now
                // The app switcher snapshots at other widths, and a popover that lost its
                // tab bar item to one crashes when it is presented again.
                showingLibraryMenu = false
            case .active:
                // The one foreground trigger: re-test a connection left for a while, then refetch stale content.
                let longAway = backgroundedAt.map { Date.now.timeIntervalSince($0) > 5 * 60 } ?? false
                Task {
                    if longAway {
                        await plex.verifyConnection()
                        // The list may have loaded just now and found the profile locked.
                        if profiles.needsProfileSelection, profiles.hasLoadedProfiles { choosingProfile = true }
                    }
                    await browse.refreshIfStale()
                }
                // A dismissed picker leaves content locked; ask again on return.
                if profiles.needsProfileSelection, profiles.hasLoadedProfiles { choosingProfile = true }
                backgroundedAt = nil
            default:
                break
            }
        }
    }

    /// Nether: one main row by its key.
    @TabContentBuilder<String>
    private func mainTab(_ key: String) -> some TabContent<String> {
        switch key {
        case SidebarArrangement.home: homeTab
        case SidebarRows.second: secondPageTab
        case SidebarRows.library: librarySectionTabs
        case SidebarArrangement.liveTV: liveTVTab
        default: searchTab
        }
    }

    private var mainOrder: [String] { Self.mainRows(by: rowOrder) }

    /// The iPhone's tabs are arranged in settings. The iPad's stay as they are: its sidebar has its own Edit.
    private static func mainRows(by order: [String]) -> [String] {
        IOSSidebarSettingsView.isPad ? SidebarRows.main : SidebarRows.tabs(by: order)
    }

    /// The iPad has no tab after Home: its sidebar lists the Watchlist and every library, and Edit puts them in the top bar.
    private func isMainRowShown(_ key: String) -> Bool {
        IOSSidebarSettingsView.isPad ? key != SidebarRows.second : browse.isSidebarRowShown(key)
    }

    /// Takes up a new order once Account, whose sheet this tab view presents, has closed.
    /// `newProfile` also takes up the order of pages that have not loaded yet.
    private func applyRowOrder(newProfile: Bool = false) {
        guard newProfile || !showingAccount else { return }
        let main = Self.mainRows(by: browse.libraryOrder)
        // On iPhone the libraries are not tabs: their order alone rebuilds nothing.
        guard main != mainOrder || arranged(by: browse.libraryOrder) != shownArrangement
                || (newProfile && IOSSidebarSettingsView.isPad && browse.libraryOrder != rowOrder) else { return }
        // The sidebar's own Edit would win over the order the tabs are built in.
        tabCustomization[section: Self.librarySection].resetTabOrder()
        rowOrder = browse.libraryOrder
        tabViewReported = false
        tabGeneration += 1
    }

    private static let librarySection = "librarySection"

    private func arranged(by order: [String]) -> [IOSLibrarySelection] {
        SidebarRows.ordered(allSidebarPages, by: order, key: \.rowKey)
    }

    /// The Library section's pages as the sidebar shows them: as Edit left them, else as they were built.
    private var shownArrangement: [IOSLibrarySelection] {
        guard let order = tabCustomization[section: Self.librarySection].tabOrder else { return arranged(by: rowOrder) }
        return SidebarRows.ordered(allSidebarPages, by: order, key: tab(for:))
    }

    /// Keeps the sidebar's own Edit and the lists shared with the Library tab in step. The profile's lists in
    /// `browse` are what counts: Edit writes to them, and they are written back to the sidebar.
    private func sidebarSync(_ content: some View) -> some View {
        content
            .onChange(of: tabCustomization) { old, new in takeUpEdit(from: old, to: new) }
            .onChange(of: allSidebarPages, initial: true) { showHiddenPages() }
            .onChange(of: browse.hiddenSidebarLibraries) { showHiddenPages() }
            .onChange(of: showFavorites) { showHiddenPages() }
    }

    /// Only what changed counts: a page that has just loaded says nothing about what the user wants.
    private func takeUpEdit(from old: TabViewCustomization, to new: TabViewCustomization) {
        let pages = allSidebarPages
        guard !pages.isEmpty else { return }
        for page in pages {
            let id = tab(for: page)
            let hidden = new[tab: id].sidebarVisibility == .hidden
            guard hidden != (old[tab: id].sidebarVisibility == .hidden), hidden == isPageShown(page) else { continue }
            // Favorites keep the switch they share with Account > Library and Apple TV.
            if page == .favorites { showFavorites = !hidden }
            browse.setSidebarRow(page.rowKey, shown: !hidden || page == .favorites)
        }
        if old[section: Self.librarySection].tabOrder != new[section: Self.librarySection].tabOrder {
            let shown = shownArrangement
            if shown != arranged(by: browse.libraryOrder) { browse.setSidebarOrder(shown.map(\.rowKey)) }
        }
    }

    /// Hidden pages stay in the sidebar's Edit, unchecked, so they can come back there.
    private func showHiddenPages() {
        var customization = tabCustomization
        for page in allSidebarPages {
            let id = tab(for: page), shown = isPageShown(page)
            if (customization[tab: id].sidebarVisibility == .hidden) == shown {
                customization[tab: id].sidebarVisibility = shown ? .visible : .hidden
            }
        }
        if customization != tabCustomization { tabCustomization = customization }
    }

    private func isPageShown(_ page: IOSLibrarySelection) -> Bool {
        browse.isSidebarRowShown(page.rowKey) && (page != .favorites || showsFavorites)
    }

    /// Leaves Search when it was just hidden.
    private func leaveHiddenTab() {
        if selectedTab == "search", !isMainRowShown(SidebarArrangement.search) { selectedTab = "home" }
    }

    @TabContentBuilder<String>
    private var homeTab: some TabContent<String> {
        Tab("Home", systemImage: "house", value: "home") {
            tabStack(homeZoom, path: $homePath) {
                IOSPlexHomeView().environment(\.launchHeroReady) { splashGate.heroIsReady() }
            }
        }
        .customizationID("home")
        .customizationBehavior(.disabled, for: .sidebar, .tabBar)
    }

    @TabContentBuilder<String>
    private var secondPageTab: some TabContent<String> {
        // Hidden, never inserted: adding a tab after launch made SwiftUI share one
        // view controller between two UITabs and crash (RIVULET-38).
        Tab(secondTabTitle, systemImage: secondTabIcon, value: "discover") {
            tabStack(discoverZoom) { secondTabPage }
                .id(secondTab)
        }
        .customizationID("discover")
        .customizationBehavior(.disabled, for: .sidebar)
        .hidden(!showsSecondTab)
    }

    @TabContentBuilder<String>
    private var librarySectionTabs: some TabContent<String> {
        // iPhone flattens sections into the tab bar, so libraries live only in the iPad sidebar.
        TabSection("Library") {
            // First in the section, so the iPad top bar's Library opens the list, not the last page picked.
            Tab("Library", systemImage: "rectangle.stack", value: "library") {
                IOSPlexLibrarySplitView(selection: $librarySelection, column: $libraryColumn, path: $libraryPath)
                    // A server or profile switch drops the split: its pages hold the old one's items.
                    .id(browse.sessionGeneration)
                    .environment(\.plexZoomNamespace, libraryZoom)
                    .reportsTabBarPlacement($tabBarPlacement)
            }
            // The sidebar lists each library itself, so the list tab would repeat it.
            // On iPad at full width this tab hands its library to the library's own tab.
            .defaultVisibility(.hidden, for: .sidebar)
            .customizationID("library")
            .customizationBehavior(.disabled, for: .sidebar, .tabBar)
            sidebarLibraryTabs
        }
        .customizationID(Self.librarySection)
        // The top bar shows the whole section as one Library item, so the menu hangs from it.
        .popover(isPresented: $showingLibraryMenu) {
            IOSLibraryMenu(selection: librarySelection(forTab: selectedTab), pick: pickLibrary)
                .iosSessionObjects(plex)
        }
    }

    @TabContentBuilder<String>
    private var liveTVTab: some TabContent<String> {
        // Only with a source, as tvOS's sidebar: adding the first one is under Account > Live TV.
        Tab("Live TV", systemImage: "play.tv", value: "live-tv") {
            NavigationStack { IOSLiveTVView() }
                .reportsTabBarPlacement($tabBarPlacement)
        }
        .customizationID("live-tv")
        .customizationBehavior(.disabled, for: .sidebar)
        .hidden(!showsLiveTV)
    }

    @TabContentBuilder<String>
    private var searchTab: some TabContent<String> {
        Tab(value: "search", role: .search) {
            tabStack(searchZoom) { IOSPlexSearchView() }
        }
        .customizationID("search")
        .customizationBehavior(.disabled, for: .sidebar, .tabBar)
        .hidden(!isMainRowShown(SidebarArrangement.search))
    }

    /// What keeps the library tabs and the Library tab's selection in step with the libraries and the window.
    private func libraryObservers(_ content: some View) -> some View {
        content
        // Pins a new window to the tab it opened on, so another window's switches don't move it.
        .onAppear {
            if sceneTab == nil { sceneTab = lastTab }
            leaveHiddenTab()
        }
        .onChange(of: librariesSettled) { restoreLibrary() }
        // Keeps the stored id current when it was found by name.
        .onChange(of: secondLibrary) { _, library in if let library { secondTab = libraryTab(library) } }
        .onChange(of: librarySelection) { _, selection in
            if pendingLibrary == nil { lastLibrary = selection.map(tab(for:)) ?? "" }
        }
        // Stage Manager and Split View resize the window: at compact width the sidebar's
        // library tabs vanish, and the one in use folds into the Library tab. Back at
        // regular width it returns to its own tab.
        .onChange(of: showsSidebarLibraries) { _, sidebar in
            showingLibraryMenu = false
            if sidebar { placeLibraryTab() } else { foldSidebarTab() }
        }
        // Without Plex there is no Discover tab, at launch or after signing out: Home takes its place.
        .onChange(of: showsSecondTab, initial: true) { _, shows in
            if !shows, selectedTab == "discover" { selectedTab = "home" }
        }
        // Not at launch: sources from a server arrive after it, and the tab then comes back on its own.
        .onChange(of: showsLiveTV) { _, shows in
            if !shows, selectedTab == "live-tv" { selectedTab = "home" }
        }
        // The tab view's first report, the Library tab picked, or a library loaded.
        .onChange(of: tabBarPlacement) { placeLibraryTab() }
        .onChange(of: selectedTab) { placeLibraryTab() }
        .onChange(of: sidebarTabs) { placeLibraryTab() }
        .onChange(of: browse.isLoadingContent) { placeLibraryTab() }
        .onChange(of: browse.sessionGeneration) {
            applyRowOrder(newProfile: true)
            librarySelection = nil
            libraryColumn = .sidebar
            libraryPath = NavigationPath()
            sidebarPaths = [:]
            homePath = NavigationPath()
        }
        .onChange(of: browse.libraries) { _, libraries in
            if !libraries.isEmpty, !browse.isLoadingOtherServers { dropOrphanedLibraryTab() }
            dropMissingLibrarySelection()
            restoreLibrary()
        }
        .onChange(of: browse.photoLibraries) {
            dropMissingLibrarySelection()
            restoreLibrary()
        }
        .onChange(of: musicLibraries) {
            dropOrphanedLibraryTab()
            dropMissingLibrarySelection()
            restoreLibrary()
        }
        .onChange(of: browse.hiddenSidebarLibraries) {
            leaveHiddenTab()
            dropOrphanedLibraryTab()
            dropMissingLibrarySelection()
        }
        .onChange(of: browse.isLoadingOtherServers) { _, loading in
            if !loading, !browse.libraries.isEmpty { dropOrphanedLibraryTab() }
        }
        .onChange(of: playlistServers) { if !browse.isLoadingOtherServers { dropOrphanedLibraryTab() } }
        .onChange(of: showsFavorites) { if !browse.isLoadingOtherServers { dropOrphanedLibraryTab() } }
        .onChange(of: showsWatchlist) { dropOrphanedLibraryTab() }
    }

    /// The iPad sidebar's own tabs: Downloads, Favorites, Watchlist, each library, music library and playlist list.
    @TabContentBuilder<String>
    private var sidebarLibraryTabs: some TabContent<String> {
        // Not by a library's `id`: that is the server's own section number, so two servers collide and UIKit's sidebar throws.
        // Hidden pages too: the sidebar leaves those out itself (`showHiddenPages`).
        ForEach(arranged(by: rowOrder), id: \.self) { page in
            Tab(page.title(browse.labels), systemImage: page.icon, value: tab(for: page)) {
                sidebarStack(tab(for: page)) { sidebarPage(page) }
            }
            .defaultVisibility(.hidden, for: .tabBar)
            .customizationID(tab(for: page))
            // Downloads always stays, so there is always a page to open settings from.
            .customizationBehavior(page == .downloads ? .reorderable : .automatic, for: .sidebar)
        }
    }

    private func accountClosed() {
        applyRowOrder()
        guard let record = pickedDownload else { return }
        pickedDownload = nil
        playback.play(download: record)
    }

    /// Nether: the pages those tabs show, less the hidden ones.
    private var sidebarPages: [IOSLibrarySelection] { allSidebarPages.filter(isPageShown) }

    /// Every page under Library, hidden ones included, in the original order.
    private var allSidebarPages: [IOSLibrarySelection] {
        guard showsSidebarLibraries else { return [] }
        return IOSLibrarySelection.pages(
            video: (browse.libraries + browse.photoLibraries).sidebarOrder(servers: browse.providerOrder),
            music: musicStore.libraries, playlistServers: playlistServers,
            favorites: browse.offersFavorites, watchlist: showsWatchlist)
    }

    @ViewBuilder
    private func sidebarPage(_ page: IOSLibrarySelection) -> some View {
        switch page {
        case .downloads: IOSDownloadsView(showsAccount: true)
        case .favorites: IOSFavoritesView(showsAccount: true)
        case .watchlist: IOSWatchlistView(showsAccount: true)
        case .library(let library): IOSLibraryPage(library: library, showsAccount: true)
        case .music(let library): IOSMusicLibraryPage(library: library, showsAccount: true)
        case .playlists(let providerID): IOSPlexPlaylistsView(providerID: providerID, showsAccount: true)
        }
    }

    /// The selected tab, or Home while that one is hidden: selecting a hidden tab crashes UIKit,
    /// at launch too (RIVULET-FN). `selectedTab` keeps it, so a tab still loading comes back.
    private var shownTab: String {
        let hidden = selectedTab == "live-tv" && !showsLiveTV || selectedTab == "discover" && !showsSecondTab
            || selectedTab == "search" && !isMainRowShown(SidebarArrangement.search) // Nether: hides too
        return hidden ? "home" : selectedTab
    }

    /// The tab view's selection. Only a tap in the tab bar or sidebar writes through it; the
    /// root's own switches set `selectedTab`. Under the top bar, a tap on Library, from another
    /// tab or on Library itself, only opens the library menu (Nether: Rivulet also went to the page used last). That item is the whole section and
    /// selects whichever of its tabs was picked last, so any of them counts.
    private var tabSelection: Binding<String> {
        Binding(get: { shownTab }, set: { tab in
            // The tab view reports its starting selection once, unchanged, on first appearance.
            let startup = !tabViewReported && tab == shownTab
            tabViewReported = true
            // Home standing in for a hidden tab is not a pick.
            if startup, tab != selectedTab { return }
            // As the portrait sidebar closes on a pick, the tab view writes back the library just left,
            // then the new one again (#983). Neither is a tap.
            if let leftTab, Self.isSidebarTab(leftTab.tab), Self.isSidebarTab(selectedTab),
               tab == leftTab.tab || tab == selectedTab, Date.now.timeIntervalSince(leftTab.at) < 0.5 {
                return
            }
            // A library the user dragged into the top bar is its own item: it selects, no menu.
            // Nether: Library selects it as well when it was the page used last there.
            let ownItem = tabCustomization[tab: tab].tabBarVisibility == .visible && !IOSLibraryItemTap.isCurrent
            if !startup, !ownItem, tab == "library" || Self.isSidebarTab(tab), showsSidebarLibraries, tabBarPlacement == .topBar {
                showingLibraryMenu = true
                IOSLibraryItemTap.keepOpenTab()
                return
            }
            selectedTab = tab
        })
    }

    /// A pick in the library menu opens that page's own tab as it was left, as the sidebar does.
    private func pickLibrary(_ picked: IOSLibrarySelection) {
        showingLibraryMenu = false
        let tab = tab(for: picked)
        if sidebarTabs.contains(tab) {
            selectedTab = tab
            return
        }
        if picked != librarySelection { libraryPath = NavigationPath() }
        librarySelection = picked
        selectedTab = "library"
    }

    /// A library gone from the server or hidden in Settings leaves the selection.
    private func dropMissingLibrarySelection() {
        switch librarySelection {
        case .library(let library) where !browse.shownLibraries.contains(library),
             .music(let library) where !musicLibraries.contains(library):
            librarySelection = nil
            libraryPath = NavigationPath()
        default:
            break
        }
    }

    /// Home is on screen: its own tab, or a stored tab this window does not have (a tab from an
    /// older build, or a library not loaded yet), for which the tab view shows its first tab, Home.
    private var showsHome: Bool {
        shownTab == "home" || !(["library", "search"] + (showsSecondTab ? ["discover"] : [])
            + (showsLiveTV ? ["live-tv"] : []) + sidebarTabs).contains(selectedTab)
    }

    /// TMDB's rows, offered with Plex signed in, as on tvOS.
    private var showsDiscover: Bool { plex.isSignedIn }

    private var showsLiveTV: Bool { !liveTV.sources.isEmpty && isMainRowShown(SidebarArrangement.liveTV) }

    /// The library picked for the tab after Home, once loaded and not hidden.
    private var secondLibrary: MediaLibrary? {
        guard secondTab != IOSSecondTab.discover, secondTab != IOSSecondTab.watchlist else { return nil }
        let libraries = browse.shownLibraries + musicLibraries
        // The selected Plex server's id can be a hash of its URL, which changes with the URL:
        // the library's own id and name still find it.
        let libraryID = secondTab.split(separator: "|").last.map(String.init)
        return libraries.first { libraryTab($0) == secondTab }
            ?? libraries.first { $0.id == libraryID && browse.labels.title($0.title, providerID: $0.providerID) == secondTabStoredTitle }
    }

    /// The picked library has not loaded yet; once every server has answered without it, Discover returns.
    private var secondTabWaiting: Bool {
        secondTab != IOSSecondTab.discover && secondTab != IOSSecondTab.watchlist && secondLibrary == nil && !librariesSettled
    }

    private var showsSecondTab: Bool {
        isMainRowShown(SidebarRows.second) && (secondLibrary != nil || secondTabWaiting || showsDiscover)
    }

    /// The Watchlist picked for the tab, with Plex signed in; signed out, Discover's rule hides the tab.
    private var secondIsWatchlist: Bool { (secondTab == IOSSecondTab.watchlist || !Nether.offersDiscover) && plex.isSignedIn }

    private var secondTabTitle: String {
        if let library = secondLibrary { return browse.labels.title(library.title, providerID: library.providerID) }
        if secondTabWaiting, !secondTabStoredTitle.isEmpty { return secondTabStoredTitle }
        return secondIsWatchlist ? String(localized: "Watchlist") : String(localized: "Discover")
    }

    private var secondTabIcon: String {
        if let library = secondLibrary { return IOSSecondTab.icon(library, isMusic: musicLibraries.contains(library)) }
        if secondTabWaiting, !secondTabStoredIcon.isEmpty { return secondTabStoredIcon }
        return secondIsWatchlist ? "bookmark" : "sparkles"
    }

    @ViewBuilder
    private var secondTabPage: some View {
        if let library = secondLibrary {
            if musicLibraries.contains(library) {
                IOSMusicLibraryPage(library: library, showsAccount: true)
            } else {
                IOSLibraryPage(library: library, showsAccount: true)
            }
        } else if secondTabWaiting {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if secondIsWatchlist {
            IOSWatchlistView(showsAccount: true)
        } else {
            IOSDiscoverView()
        }
    }

    /// Every server, music included, has answered at least once.
    private var librariesSettled: Bool {
        browse.hasRefreshed && !browse.isLoadingContent && !browse.isLoadingOtherServers
            && (musicStore.hasLoaded || !browse.hasServers)
    }

    /// Reopens the Library tab's library from the last launch once it loads.
    private func restoreLibrary() {
        guard let pending = pendingLibrary else { return }
        if librarySelection == nil, let selection = librarySelection(forTab: pending) {
            librarySelection = selection
            libraryColumn = .detail
            pendingLibrary = nil
        } else if librarySelection != nil || librariesSettled {
            pendingLibrary = nil
        }
    }

    /// A sidebar library tab vanishes on a server without that library.
    private func dropOrphanedLibraryTab() {
        guard Self.isSidebarTab(selectedTab), !sidebarTabs.contains(selectedTab) else { return }
        selectedTab = "library"
    }

    /// On iPad at full width each library has its own tab, under the sidebar and the top bar
    /// alike: the sidebar selects it, and so does the menu of the top bar's Library. So the Library tab's library carries on in its own tab, and
    /// showing or hiding the sidebar changes no page. Compact width is `foldSidebarTab`'s.
    private func placeLibraryTab() {
        if showsSidebarLibraries { unfoldLibraryTab() }
    }

    /// The window narrowed: the sidebar tab's library, and the pages pushed over it,
    /// carry on in the Library tab's detail column.
    private func foldSidebarTab() {
        guard Self.isSidebarTab(selectedTab) else { return }
        guard let selection = librarySelection(forTab: selectedTab) else {
            selectedTab = "library"
            return
        }
        librarySelection = selection
        libraryColumn = .detail
        libraryPath = sidebarPaths.removeValue(forKey: selectedTab) ?? NavigationPath()
        selectedTab = "library"
    }

    /// iPad at full width: the Library tab's library, and the pages pushed over it,
    /// carry on in that library's own tab. With none picked (or one gone), the first
    /// library opens, as the split view picks it; with no library loaded yet, it waits, and
    /// a load that found none (offline, failed) leaves Downloads.
    private func unfoldLibraryTab() {
        guard selectedTab == "library" else { return }
        let picked = librarySelection.map(tab(for:)).flatMap { sidebarTabs.contains($0) ? $0 : nil }
        let settled = browse.hasRefreshed && !browse.isLoadingContent
        guard let target = picked ?? videoLibraries.first.map(libraryTab) ?? musicLibraries.first.map(libraryTab) ?? (settled ? "downloads" : nil) else { return }
        sidebarPaths[target] = picked != nil ? libraryPath : NavigationPath()
        libraryColumn = .sidebar
        libraryPath = NavigationPath()
        selectedTab = target
    }

    private static func isSidebarTab(_ tab: String) -> Bool {
        tab.hasPrefix("library:") || tab.hasPrefix("playlists:") || tab == "downloads" || tab == "favorites" || tab == "watchlist"
    }

    private func tab(for selection: IOSLibrarySelection) -> String {
        switch selection {
        case .downloads: "downloads"
        case .favorites: "favorites"
        case .watchlist: "watchlist"
        case .library(let library), .music(let library): libraryTab(library)
        case .playlists(let providerID): playlistsTab(providerID)
        }
    }

    private func librarySelection(forTab tab: String) -> IOSLibrarySelection? {
        if tab == "downloads" { return .downloads }
        if tab == "favorites", showsFavorites { return .favorites }
        if tab == "watchlist", showsWatchlist { return .watchlist }
        if let library = videoLibraries.first(where: { libraryTab($0) == tab }) { return .library(library) }
        if let library = musicLibraries.first(where: { libraryTab($0) == tab }) { return .music(library) }
        if let id = playlistServers.first(where: { playlistsTab($0) == tab }) { return .playlists(providerID: id) }
        return nil
    }

    /// Every sidebar library tab while they show.
    private var sidebarTabs: [String] {
        sidebarPages.map(tab(for:))
    }

    /// The Library list's Favorites row, which Account > Library turns on.
    private var showsFavorites: Bool { showFavorites && browse.offersFavorites }

    /// The Plex account's Watchlist, with Plex signed in.
    private var showsWatchlist: Bool { plex.isSignedIn }

    /// iPad only: a Plus/Max/Air iPhone is regular width in landscape, and tabs added
    /// there crashed UIKit's tab bar rebuild on rotation.
    private var showsSidebarLibraries: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .regular
    }

    /// Servers with video playlists, the selected one first.
    private var playlistServers: [String] {
        guard showPlaylists else { return [] }
        return browse.providerOrder.filter { browse.playlists[$0] != nil }
    }

    /// Movie, TV and photo libraries (music is `music`). Each server's together, the selected first.
    private var videoLibraries: [MediaLibrary] {
        browse.shownLibraries.sidebarOrder(servers: browse.providerOrder)
    }

    private func libraryTab(_ library: MediaLibrary) -> String { IOSSecondTab.id(library) }
    private func playlistsTab(_ providerID: String) -> String { "playlists:\(providerID)" }

    /// Once per build, at launch and only when signed in, so it never stacks on the sign-in sheet.
    private func showWhatsNewIfUpdated() {
        let current = NetherChangelog.current
        guard plex.isConfigured, current != lastSeenBuild else { return }
        whatsNewVersions = NetherChangelog.unseen(since: lastSeenBuild)
        lastSeenBuild = current
        whatsNewPending = !whatsNewVersions.isEmpty
        presentWhatsNewIfReady()
    }

    /// What's New slides up once the launch splash has gone, never over it.
    private func presentWhatsNewIfReady() {
        guard whatsNewPending, splashGone else { return }
        whatsNewPending = false
        showingWhatsNew = true
    }

    #if DEBUG
    /// Screenshot mode: switch tab, or open a demo library or title on the Library tab.
    private func applyScreenshotState() async {
        if let tab = IOSScreenshotMode.tab { selectedTab = tab }
        guard let title = IOSScreenshotMode.openTitle else { return }
        while browse.libraries.isEmpty { try? await Task.sleep(for: .milliseconds(200)) }
        if let library = browse.libraries.first(where: { $0.title == title }) {
            selectedTab = "library"
            librarySelection = .library(library)
            libraryColumn = .detail
            return
        }
        guard let item = try? await SearchResults.search(title, providers: browse.searchProviders).titles.first(where: { $0.title == title }) else { return }
        selectedTab = "library"
        libraryColumn = .detail
        // iPad's split view picks a library on appear and clears the path when it does, so pick first.
        if let library = browse.libraries.first(where: { $0.id == item.libraryID }) {
            librarySelection = .library(library)
            try? await Task.sleep(for: .seconds(2))
        }
        let path = NavigationPath([IOSPlexDetailRoute(item: item, scope: "")])
        // On iPad at full width, the library has moved to its own tab.
        if Self.isSidebarTab(selectedTab) { sidebarPaths[selectedTab] = path } else { libraryPath = path }
    }
    #endif

    /// The Downloads tab on iPad at full width, else Downloads in the Library tab.
    private func openDownloads() {
        if showsSidebarLibraries {
            selectedTab = "downloads"
        } else {
            librarySelection = .downloads
            libraryColumn = .detail
            libraryPath = NavigationPath()
            selectedTab = "library"
        }
    }

    private func closeSheets() {
        showingAccount = false
        showingNowPlaying = false
        showingWhatsNew = false
        showingLibraryMenu = false
    }

    /// A link's title opens on the Home tab, over the page there: a page swapped in at the same
    /// depth keeps the old one's state.
    private func showLinked(_ item: MediaItem) {
        selectedTab = "home"
        homePath.append(IOSPlexDetailRoute(item: item, scope: ""))
    }

    @ViewBuilder
    private func tabStack<Content: View>(
        _ namespace: Namespace.ID,
        path: Binding<NavigationPath>? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        IOSPageStack(path: path, root: content)
        // A server or profile switch pops every stack: open pages hold the old one's items.
        .id(browse.sessionGeneration)
        .environment(\.plexZoomNamespace, namespace)
        .reportsTabBarPlacement($tabBarPlacement)
    }

    /// A sidebar library tab's stack, its pages kept in `sidebarPaths` under the tab's value.
    private func sidebarStack<Content: View>(_ tab: String, @ViewBuilder content: @escaping () -> Content) -> some View {
        IOSPageStack(path: Binding(
            get: { sidebarPaths[tab] ?? NavigationPath() },
            set: { sidebarPaths[tab] = $0 }
        ), root: content)
        .id(browse.sessionGeneration)
        .environment(\.plexZoomNamespace, sidebarZoom)
        .reportsTabBarPlacement($tabBarPlacement)
    }
}

/// The tab after Home: Discover by default, or any library, picked in Account > Library.
enum IOSSecondTab {
    static let key = "iosSecondTab"
    /// The picked library's name and symbol, shown while it loads at launch.
    static let titleKey = "iosSecondTabTitle"
    static let iconKey = "iosSecondTabIcon"
    static let discover = "discover"
    static let watchlist = "watchlist"

    /// The library's tab value, the same as its iPad sidebar tab.
    static func id(_ library: MediaLibrary) -> String { "library:\(library.providerID)|\(library.id)" }

    static func icon(_ library: MediaLibrary, isMusic: Bool) -> String { isMusic ? "music.note" : library.iosIcon }
}

private extension View {
    /// Passes the tab view's tab bar placement up to the root, which sits outside the
    /// tab view where the value is never set. Every tab's content carries this, so the
    /// root hears the sidebar shown or hidden on whichever tab is in front.
    func reportsTabBarPlacement(_ placement: Binding<TabBarPlacement?>) -> some View {
        modifier(TabBarPlacementReporter(reported: placement))
    }
}

private struct TabBarPlacementReporter: ViewModifier {
    @Environment(\.tabBarPlacement) private var placement
    @Binding var reported: TabBarPlacement?

    func body(content: Content) -> some View {
        // Nil is an unknown placement, not a change: the last known one stands.
        content.onChange(of: placement, initial: true) { _, now in
            if let now, now != reported { reported = now }
        }
    }
}

#Preview {
    let session = PlexSession()
    IOSRootView(splashGate: LaunchSplashGate(browse: session.browse))
        .environmentObject(session)
        .environmentObject(session.browse)
        .environmentObject(DownloadCenter.shared)
}
