// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Shows and hides any sidebar row but Home by its `SidebarArrangement` key, for Settings > Sidebar and the row's own menu.
@MainActor
enum SidebarRowVisibility {
    /// Rows whose switch Rivulet keeps outside the profile's hidden list, with their defaults.
    private static let flags: [String: (key: String, fallback: Bool)] = [
        SidebarArrangement.discover: ("showDiscoverTab", true),
        SidebarArrangement.watchlist: ("showWatchlistTab", true),
        SidebarArrangement.favorites: ("showFavoritesTab", false),
        SidebarArrangement.watchTogether: ("showWatchTogetherTab", true),
    ]

    static func isVisible(_ key: String) -> Bool {
        if SidebarRows.fixed.contains(key) { return true }
        if let flag = flags[key] { return SettingsStore.bool(flag.key, default: flag.fallback) }
        if isPlaylists(key) { return LibrarySettingsManager.shared.isPlaylistsRowVisible(key) }
        return LibrarySettingsManager.shared.isLibraryVisible(key)
    }

    /// `playlistKeys`: every server's Playlists key, which `setPlaylistsRow` needs.
    static func set(_ key: String, visible: Bool, playlistKeys: [String]) {
        guard !SidebarRows.fixed.contains(key) else { return }
        let settings = LibrarySettingsManager.shared
        if let flag = flags[key] {
            SettingsStore.setBool(flag.key, visible)
        } else if isPlaylists(key) {
            settings.setPlaylistsRow(key, visible: visible, allKeys: playlistKeys)
        } else if visible {
            settings.showLibrary(key)
        } else {
            settings.hideLibrary(key)
        }
    }

    private static func isPlaylists(_ key: String) -> Bool {
        SidebarArrangement.isAppRow(key) && SidebarArrangement.server(ofKey: key) != nil
    }
}

/// Leaves a page that is not in the sidebar: Home when there is only Live TV, and Search or Live TV when
/// their row is hidden while they are open. A modifier of its own to keep `TVSidebarView`'s chain compilable.
struct HiddenRowRedirect: ViewModifier {
    @Binding var selectedTab: SidebarTab
    let startTab: SidebarTab
    let hiddenKeys: Set<String>

    func body(content: Content) -> some View {
        content
            .onChange(of: startTab, initial: true) { _, start in
                if selectedTab == .home, start != .home { leaveHome(for: start) }
            }
            .onChange(of: selectedTab) { _, tab in
                if tab == .home, startTab != .home { leaveHome(for: startTab) }
            }
            .onChange(of: hiddenKeys) { old, new in
                let hidden = new.subtracting(old)
                switch selectedTab {
                case .search where hidden.contains(SidebarArrangement.search): selectedTab = startTab
                case .liveTV(let source):
                    let key = source.map(SidebarArrangement.liveTV(source:)) ?? SidebarArrangement.liveTV
                    if hidden.contains(key) { selectedTab = startTab }
                default: break
                }
            }
    }

    /// Home, now off screen, may never report that it is ready, which the launch splash waits for.
    private func leaveHome(for tab: SidebarTab) {
        selectedTab = tab
        PlexDataStore.shared.isHomeContentReady = true
        PlexDataStore.shared.isHomeHeroReady = true
    }
}
