// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

/// The "…" of a movie's or show's page: everything that has no button of its own. The same order as on iPhone and iPad
/// (`IOSPlexItemMenu`).
struct DetailPageMenu {
    let item: MediaItem
    let onWatchlist: Bool
    let isFavorite: Bool
    let toggleWatchlist: () -> Void
    let toggleFavorite: () -> Void
    let playFromBeginning: () -> Void
    /// Set when the page has versions to choose from here.
    let chooseVersion: (() -> Void)?

    @MainActor
    func present(from host: UIViewController, sourceFrame: CGRect) {
        guard host.presentedViewController == nil,
              let provider = MediaProviderRegistry.shared.provider(for: item.ref.providerID) else { return }
        Task { @MainActor [weak host] in
            let refresh = await provider.canRefreshMetadata()
            guard let host, host.presentedViewController == nil else { return }
            let sections = self.sections(provider: provider, canRefresh: refresh, host: host, sourceFrame: sourceFrame)
            // animated: false; the popup runs its own entrance from the button.
            host.present(TileMenuPopupViewController(sections: sections, sourceFrame: sourceFrame), animated: false)
        }
    }

    @MainActor
    private func sections(provider: any MediaProvider, canRefresh: Bool, host: UIViewController,
                          sourceFrame: CGRect) -> [[TileMenuAction]] {
        var lists: [TileMenuAction] = []
        // Jellyfin and Emby have no watchlist.
        if provider.supportsWatchlist {
            lists.append(onWatchlist
                ? TileMenuAction(title: "Remove from Watchlist", systemImage: "bookmark.slash", handler: toggleWatchlist)
                : TileMenuAction(title: "Add to Watchlist", systemImage: "plus", handler: toggleWatchlist))
        }
        if FavoritesFeed.canFavorite(item) {
            lists.append(isFavorite
                ? TileMenuAction(title: "Remove from Favorites", systemImage: "heart.slash", handler: toggleFavorite)
                : TileMenuAction(title: "Add to Favorites", systemImage: "heart", handler: toggleFavorite))
        }

        var plays: [TileMenuAction] = []
        if item.kind == .movie || item.kind == .episode {
            plays.append(TileMenuAction(title: "Watch from Beginning", systemImage: "arrow.counterclockwise",
                                        handler: playFromBeginning))
        }
        if item.kind == .show {
            let show = item
            plays.append(TileMenuAction(title: "Shuffle", systemImage: "shuffle") { [weak host] in
                if let host { ShufflePlayback.shuffle(show: show, from: host) }
            })
        }
        if let chooseVersion {
            plays.append(TileMenuAction(title: "Versions", systemImage: "square.stack", handler: chooseVersion))
        }
        if PlaylistMenus.canAdd(item, provider: provider) {
            let title = item
            plays.append(TileMenuAction(title: "Add to Playlist", systemImage: "text.badge.plus") { [weak host] in
                if let host { PlaylistMenus.presentAddToPlaylist(for: title, from: host, sourceFrame: sourceFrame) }
            })
        }

        var others: [TileMenuAction] = []
        // An episode's Watched acts on the episode alone; the whole show is marked on the page this opens.
        if item.kind == .episode, let show = item.grandparentRef, !show.itemID.isEmpty {
            others.append(TileMenuAction(title: "Go to Show", systemImage: "tv") { [weak host] in
                if let host { PreviewCarouselViewController.openShowDetail(show, from: host) }
            })
        }
        if canRefresh {
            let ref = item.ref
            others.append(TileMenuAction(title: "Refresh Metadata", systemImage: "arrow.clockwise") {
                Task { @MainActor in
                    try? await provider.refreshMetadata(ref)
                    NotificationCenter.default.post(name: .plexDataNeedsRefresh, object: nil)
                }
            })
        }
        return [lists, plays, others].filter { !$0.isEmpty }
    }
}
