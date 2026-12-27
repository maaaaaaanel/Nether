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
    @State private var seasons: [MediaItem] = []
    @State private var seasonKey: MediaItemRef?
    @State private var episodes: [MediaItem] = []
    @State private var episodesSeasonKey: MediaItemRef?
    /// The picked season's own extras, shown with the show's.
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

    /// A season opens its show, where the season picker shows one season. Nether: unless `opensSeason`, which Go to Season
    /// sets, asks for the season's own page.
    init(item: MediaItem, opensSeason: Bool = false) {
        self.item = opensSeason ? item : item.seasonShow ?? item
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
        .task(id: seasonKey) { await loadEpisodes() }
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
        // A catalog title (TMDB) has no seasons of its own to list.
        if isSeries, !item.isMetadataOnly {
            episodesSection(leading: leading)
        }
        IOSPlexExtrasRow(detail: detail?.adding(extras: seasonExtras))
        titles(String(localized: "Related"), related, route: related.count > 6 ? relatedRoute : nil)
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

    private var currentSeason: MediaItem? { seasons.first { $0.ref == seasonKey } }

    /// Highlighted only when there is something left to watch in this season.
    private var nextUpID: MediaItemRef? {
        if let next = detail?.nextEpisode, episodes.contains(where: { $0.id == next.id }) {
            return next.id
        }
        return (episodes.first(where: \.isInProgress) ?? episodes.first(where: { !$0.countsAsWatched }))?.id
    }

    private func episodesSection(leading: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            seasonPicker.padding(.horizontal, leading)
            if episodesSeasonKey != seasonKey {
                ProgressView().frame(maxWidth: .infinity).padding()
            } else {
                IOSShelfRow(kind: .landscape, items: episodes, initialID: nextUpID) {
                    EmptyView()
                } tile: { episode, width in
                    IOSEpisodeCard(episode: episode, isNextUp: episode.id == nextUpID, width: width,
                                   place: shown.kind == .season ? .season : .show)
                }
            }
        }
    }

    /// The season's name, which opens the list of seasons. Downloading one is in the top bar.
    @ViewBuilder
    private var seasonPicker: some View {
        let title = currentSeason?.seasonLabel ?? String(localized: "Episodes")
        if seasons.count > 1 {
            Menu {
                Picker("Season", selection: $seasonKey) {
                    ForEach(seasons) { Text($0.seasonLabel).tag(Optional($0.ref)) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(title).font(.title3.bold())
                    Image(systemName: "chevron.up.chevron.down").font(.footnote.bold()).foregroundStyle(Color.white.opacity(0.55))
                }
                // Nether: white as in Apple's TV app. `.primary` in a menu's label is the app's tint.
                .foregroundStyle(Color.white)
            }
            .accessibilityLabel("Season, \(title)")
        } else {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
        }
    }

    private var canDownload: Bool { browse.canDownload(item) }

    // MARK: - Play target

    /// Movies and episodes play themselves; a show plays On Deck, then the
    /// next episode of the loaded season.
    private var playTarget: MediaItem? {
        if shown.isPlayable { return shown }
        if shown.kind == .show, let next = detail?.nextEpisode { return next }
        guard episodesSeasonKey != nil else { return nil }
        return MediaItem.nextUp(in: episodes)
    }

    // MARK: - Loading

    private func load() async {
        do {
            // A title on no server, from a catalog (TMDB), is that catalog's detail alone, as on tvOS.
            if browse.provider(for: item.ref.providerID) == nil,
               let source = MetadataSourceRegistry.shared.source(for: item.ref.providerID) {
                // TMDB answers every failure, a cancelled request included, with "not found".
                guard let loaded = try? await source.itemDetail(item.ref) else {
                    if !Task.isCancelled { error = String(localized: "Try again in a moment.") }
                    return
                }
                detail = loaded
                error = nil
                loadedRevision = browse.watchStateRevision
                return
            }
            let provider = try browse.provider(for: item.ref)
            let loaded = try await provider.fullDetail(for: item.ref)
            detail = loaded
            error = nil
            switch loaded.item.kind {
            case .show:
                seasons = try await provider.children(of: loaded.item.ref).filter { $0.kind == .season }.sortedByNumber()
                let keep = seasons.contains { $0.ref == seasonKey }
                await selectSeason(keep ? seasonKey : initialSeasonKey(show: loaded))
            case .season:
                seasons = [loaded.item]
                await selectSeason(loaded.item.ref)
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

    private func loadShow() async {
        guard let ref = shown.showRef, show?.item.ref != ref else { return }
        let loaded = try? await browse.provider(for: ref).fullDetail(for: ref)
        if let loaded, shown.showRef == ref { show = loaded }
    }

    /// Selecting a new season loads it through `.task(id: seasonKey)`; the
    /// same season reloads here so watch state repaints.
    private func selectSeason(_ key: MediaItemRef?) async {
        if key == seasonKey {
            await loadEpisodes(force: true)
        } else {
            seasonKey = key
        }
    }

    /// The next episode's season, else the first season with unwatched
    /// episodes, else the first real season.
    private func initialSeasonKey(show: MediaItemDetail) -> MediaItemRef? {
        if let key = show.nextEpisode?.parentRef, seasons.contains(where: { $0.ref == key }) {
            return key
        }
        let real = seasons.filter { ($0.seasonNumber ?? 0) > 0 }
        return (real.first { !$0.countsAsWatched } ?? real.first ?? seasons.first)?.ref
    }

    private func loadEpisodes(force: Bool = false) async {
        guard let key = seasonKey, force || episodesSeasonKey != key,
              let season = seasons.first(where: { $0.ref == key }) else { return }
        do {
            let loaded = try await browse.provider(for: season.ref).children(of: season.ref).sortedByNumber()
            guard seasonKey == key else { return }
            // A deleted episode fades out of the list.
            let shrank = episodesSeasonKey == key && loaded.count < episodes.count
            withAnimation(shrank ? .default : nil) { episodes = loaded }
            episodesSeasonKey = key
        } catch let error where isCancellationError(error) {
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func loadSeasonExtras() async {
        seasonExtras = []
        guard shown.kind == .show, let key = seasonKey else { return }
        let loaded = try? await browse.provider(for: key).fullDetail(for: key).extras
        if seasonKey == key { seasonExtras = loaded ?? [] }
    }
}
