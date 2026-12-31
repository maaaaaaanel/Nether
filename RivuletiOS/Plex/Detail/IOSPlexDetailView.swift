// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Combine
import SwiftUI

/// Movie, show, season or episode page in the TV app's layout: full-bleed
/// art under a transparent bar, then its rows. Nether: the parts are in `RivuletiOS/Nether/IOSDetail*.swift`.
struct IOSPlexDetailView: View {
    let item: MediaItem
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.plexActions) private var actions

    @State private var detail: MediaItemDetail?
    /// Nether: an episode's show, which has the studio, genres and region the episode lacks.
    @State private var show: MediaItemDetail?
    /// Nether: the season the episode row is in. Its download and extras are the ones offered.
    @State private var seasonKey: MediaItemRef?
    /// Nether: the episodes of every season. Nil until they are loaded.
    @State private var episodes: ShowEpisodes?
    /// That season's own extras, shown with the show's.
    @State private var seasonExtras: [MediaItemDetail.Extra] = []
    @State private var related: [MediaItem] = []
    @State private var collection: CollectionRow?
    @State private var error: String?
    @State private var loadedRevision: Int?
    /// Nether: the title's files, here and on other servers.
    @State private var versions = IOSDetailVersions()
    /// Asked of the server for the page's title; nil until it answers.
    @State private var onWatchlist: Bool?

    /// Nether: not scrolled yet.
    @State private var isAtTop = true

    private var shown: MediaItem { detail?.item ?? item }

    /// A season opens its show, on that season. Nether: unless `opensSeason`, which Go to Season
    /// sets, asks for the season's own page.
    init(item: MediaItem, opensSeason: Bool = false) {
        self.item = opensSeason ? item : item.seasonShow ?? item
        _seasonKey = State(initialValue: item.kind == .season ? item.ref : nil)
    }
    private var isSeries: Bool { shown.kind == .show || shown.kind == .season }
    private var source: MediaSource? { detail?.primarySource ?? versions.episodeSource }

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: proxy.size.width, height: proxy.size.height + proxy.safeAreaInsets.top)
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    IOSDetailHero(
                        item: shown,
                        detail: detail,
                        information: detail?.filled(from: show),
                        playTarget: playTarget,
                        isLoading: detail == nil && error == nil,
                        source: source,
                        size: size
                    )
                    if detail == nil, let error {
                        IOSPlexErrorView(title: "Couldn't Load", message: error) { await load() }
                    } else {
                        sections(leading: IOSShelfGeometry.leading)
                    }
                }
                .padding(.bottom, 32)
            }
            .ignoresSafeArea(edges: .top)
            // Nether: no shade under the top bar until the page scrolls, as on Home. An iPhone drew it as a dark band while the page slid in.
            .onScrollGeometryChange(for: Bool.self) { scroll in
                scroll.contentOffset.y + scroll.contentInsets.top < 20
            } action: { _, top in withAnimation(.easeInOut(duration: 0.2)) { isAtTop = top } }
            .scrollEdgeEffectHidden(isAtTop, for: .top)
            .refreshable { await load() }
        }
        // Nether: black in both modes, as in Apple's TV app.
        .modifier(IOSBlackPage(isOn: true))
        .navigationTitle(shown.showTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .toolbar { toolbar }
        // Nether: tracks can have been changed in another app meanwhile.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task { await load() }
        }
        .task(id: browse.watchStateRevision) {
            guard loadedRevision != browse.watchStateRevision else { return }
            await load()
        }
        .task(id: seasonKey) { await loadSeasonExtras() }
        // The whole item: playing it changes its progress, and maybe its tracks.
        .task(id: [detail?.item, playTarget]) { await versions.load(detail, playTarget: playTarget, libraries: browse.libraries) }
        .task(id: shown.ref) { await loadWatchlistState() }
        .task(id: shown.showRef) { await loadShow() }
        .onReceive(PlexWatchlistService.shared.$watchlistItems.dropFirst()) { _ in
            Task { await loadWatchlistState() }
        }
    }

    private func loadWatchlistState() async {
        if let state = await browse.watchlistState(shown) { onWatchlist = state }
    }

    /// Download and the "…", which share one glass capsule.
    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        // Their actions need the title on a server.
        if !shown.isMetadataOnly {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if canDownload {
                    if shown.isPlayable {
                        IOSDownloadButton(item: shown)
                    } else if let season = currentSeason {
                        // A season is many files, so it takes a second tap.
                        Menu {
                            Section(season.seasonLabel) {
                                Button("Download Season", systemImage: "arrow.down.circle") { actions.download(season) }
                            }
                        } label: {
                            Image(systemName: "arrow.down")
                        }
                        .accessibilityLabel("Download")
                    }
                }
                Menu {
                    IOSPlexItemMenu(item: shown, isPage: true, onWatchlist: onWatchlist)
                    if isSeries, IOSPlaybackGate.canPlay(shown.ref) { IOSVersionSubmenu(versions: versions) }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("More")
            }
        }
    }

    @ViewBuilder
    private func sections(leading: CGFloat) -> some View {
        if let error {
            Label(error, systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, leading)
        }
        if !isSeries, IOSPlaybackGate.canPlay(shown.ref) { IOSVersionsRow(versions: versions) }
        // A title not in the library has no seasons to browse; Request lists them.
        if isSeries, !shown.isMetadataOnly {
            episodesSection
        }
        let withExtras = detail?.adding(extras: seasonExtras)
        IOSPlexExtrasRow(detail: withExtras, trailers: true)
        titles(String(localized: "Related"), related, route: related.count > 6 ? relatedRoute : nil)
        IOSPlexExtrasRow(detail: withExtras, trailers: false)
        IOSPlexCastRow(item: shown, detail: detail)
        if let collection { titles(collection.title, collection.members, route: route(to: collection)) }
        let facts = detail?.filled(from: show)
        IOSAboutRow(item: shown, detail: facts)
        IOSDetailInformation(item: shown, detail: facts, source: source).padding(.horizontal, leading)
    }

    @ViewBuilder
    private func titles(_ title: String, _ items: [MediaItem], route: IOSPlexHubRoute?) -> some View {
        if !items.isEmpty {
            IOSPlexRail(title: title, route: route, kind: .poster, items: items) { IOSPlexPosterCard(item: $0, width: $1) }
        }
    }

    /// All of the row on a page of its own.
    private var relatedRoute: IOSPlexHubRoute {
        IOSPlexHubRoute(hub: MediaHub(id: "related:\(shown.ref.itemID)", providerID: shown.ref.providerID,
                                      title: String(localized: "Related"), style: .shelf, items: related))
    }

    /// The whole collection, when the row has only a part of it. Only Plex says so.
    private func route(to row: CollectionRow) -> IOSPlexHubRoute? {
        guard let collection = row.collection else { return nil }
        return IOSPlexHubRoute(hub: MediaHub(id: "collection:\(collection.ref.itemID)", providerID: collection.ref.providerID,
                                             title: row.title, style: .shelf, items: row.members,
                                             pagingKey: "/library/collections/\(collection.ref.itemID)/children"))
    }

    // MARK: - Episodes

    private var currentSeason: MediaItem? { episodes?.seasons.first { $0.ref == seasonKey } }

    /// Nether: every season in one row (`IOSEpisodesRow`).
    @ViewBuilder
    private var episodesSection: some View {
        if let episodes {
            IOSEpisodesRow(show: episodes, next: detail?.nextEpisode, place: shown.kind == .season ? .season : .show, season: $seasonKey)
        } else if error == nil {
            ProgressView().frame(maxWidth: .infinity).padding()
        }
    }

    private var canDownload: Bool { browse.canDownload(item) }

    // MARK: - Play target

    /// Movies and episodes play themselves; a show plays On Deck, then the
    /// next episode of the season the page opens on, wherever the row is.
    private var playTarget: MediaItem? {
        if shown.isPlayable { return shown }
        if shown.kind == .show, let next = detail?.nextEpisode { return next }
        return episodes?.playTarget(next: nil)
    }

    // MARK: - Loading

    private func load() async {
        if item.isMetadataOnly { return await loadCatalogTitle() }
        do {
            let provider = try browse.provider(for: item.ref)
            let loaded = try await provider.fullDetail(for: item.ref)
            detail = loaded
            error = nil
            switch loaded.item.kind {
            case .show:
                async let all = provider.allEpisodes(of: loaded.item.ref)
                let seasons = try await provider.children(of: loaded.item.ref).filter { $0.kind == .season }
                setEpisodes(ShowEpisodes(try await all, seasons: seasons), next: loaded.nextEpisode)
            case .season:
                setEpisodes(ShowEpisodes(try await provider.children(of: loaded.item.ref), seasons: [loaded.item]), next: nil)
            default:
                break
            }
            loadedRevision = browse.watchStateRevision
            if related.isEmpty, loaded.item.kind == .movie || loaded.item.kind == .show {
                // Nether: the same rows as on Apple TV, the collection included.
                let found = try? await provider.related(for: loaded.item.ref, kind: loaded.item.kind)
                related = found?.items ?? []
                collection = found?.collection
            }
        } catch let error where isCancellationError(error) {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// A title not in the library (a Seerr result, a Watchlist pick) has no server: its page fills in
    /// as Plex Discover and Seerr each answer.
    private func loadCatalogTitle() async {
        for await page in CatalogTitlePage.updates(for: item, from: CatalogTitlePage(detail: detail, related: related)) {
            guard !Task.isCancelled else { return }
            if let found = page.detail { detail = found }
            related = page.related
        }
        guard !Task.isCancelled else { return }
        // The catalog answers every failure with "not found".
        guard detail != nil else {
            error = String(localized: "Try again in a moment.")
            return
        }
        error = nil
        loadedRevision = browse.watchStateRevision
    }

    private func loadShow() async {
        guard let ref = shown.showRef, show?.item.ref != ref else { return }
        let loaded = try? await browse.provider(for: ref).fullDetail(for: ref)
        if let loaded, shown.showRef == ref { show = loaded }
    }

    /// Nether: all seasons at once. The season on screen stays when the page is read again.
    private func setEpisodes(_ loaded: ShowEpisodes, next: MediaItem?) {
        if seasonKey == nil || !loaded.seasons.contains(where: { $0.ref == seasonKey }) { seasonKey = loaded.firstSeason(next: next) }
        // A deleted episode fades out of the list.
        let shrank = loaded.episodes.count < episodes?.episodes.count ?? 0
        withAnimation(shrank ? .default : nil) { episodes = loaded }
    }

    private func loadSeasonExtras() async {
        guard shown.kind == .show, let key = seasonKey else { return }
        // Nether: scrolling through seasons asks only for the one it stops in, and the row stays until the answer is there.
        try? await Task.sleep(for: .milliseconds(600))
        guard !Task.isCancelled else { return }
        let loaded = try? await browse.provider(for: key).fullDetail(for: key).extras
        if seasonKey == key { seasonExtras = loaded ?? [] }
    }
}
