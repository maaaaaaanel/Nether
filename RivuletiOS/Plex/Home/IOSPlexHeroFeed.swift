// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// A hero carousel over a stack of rows: Home, a library's Recommended page, and Discover.
/// The caller applies `iosPlexHeroChrome` with the same `heroItems` so the bar steps aside for the hero.
struct IOSPlexHeroFeed<Below: View>: View {
    let rows: [MediaHub]
    let heroItems: [MediaItem]
    var banners: [BrowseStore.FailedServer] = []
    let refresh: () async -> Void
    /// The hero's own lists (trending, watchlist) have arrived, so its first page will not change.
    var heroSettled = true
    /// Home's Year in Review card, under Continue Watching.
    var showsYearInReview = false
    /// Nether: the page's name over the hero of an upright iPhone, as in Apple's TV app. It leaves as the page scrolls.
    var heroTitle: String?
    /// Under the hub rows: Discover's own rows, which aren't hubs.
    @ViewBuilder let below: Below
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale
    @Environment(\.pageMargin) private var pageMargin
    @Environment(\.launchHeroReady) private var launchHeroReady
    /// Nether: the bar's scroll edge shade is off only until the page scrolls. Rivulet kept it off until the hero was nearly
    /// gone, which is most of a screen with Nether's taller one.
    @State private var isAtTop = true
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    @State private var heroSelection: MediaItemRef?
    /// Hero pages drawn so far, until the launch splash has been told.
    @State private var shownHeroPages: Set<MediaItemRef> = []
    @State private var toldLaunch = false
    @State private var openYearInReview: YearInReviewSession?
    @State private var yearInReviewOnHome: YearInReviewSession?

    var body: some View {
        let hero = !heroItems.isEmpty
        GeometryReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 30) {
                    if hero {
                        // The scroll view keeps the top safe area (so pull to refresh sits below the bar);
                        // only the hero reaches up under it.
                        IOSPlexHomeHero(items: heroItems, size: fullSize(proxy), bleed: proxy.safeAreaInsets,
                                        selection: $heroSelection,
                                        onPageShown: toldLaunch ? nil : { _ = shownHeroPages.insert($0) })
                            .padding(.top, -proxy.safeAreaInsets.top)
                            // Nether: the first row starts half as far below the picture as rows are apart, as in Apple's TV app.
                            .padding(.bottom, -15)
                    }
                    ForEach(banners) { IOSServerFailureBanner(failure: $0) }
                    if showsYearInReview, !rows.contains(where: { $0.id == browse.continueWatchingHub?.id }) {
                        yearInReviewCard
                    }
                    ForEach(rows) { hub in
                        if hub.id == FavoriteChannelsRow.identifier {
                            IOSFavoriteChannelsRow()
                        } else {
                            IOSPlexShelfView(hub: hub)
                        }
                        if showsYearInReview, hub.id == browse.continueWatchingHub?.id { yearInReviewCard }
                    }
                    below
                }
                .padding(.bottom, 24)
            }
            .onScrollGeometryChange(for: Bool.self) { scroll in
                scroll.contentOffset.y + scroll.contentInsets.top < 20
            } action: { _, top in withAnimation(.easeInOut(duration: 0.2)) { isAtTop = top } }
            .scrollEdgeEffectHidden(hero && isAtTop, for: .top)
            .refreshable { await refresh() }
            .task(id: hero ? heroItems.map { "\($0.ref.providerID)|\($0.ref.itemID)" } + ["\(heroPageWidth(proxy))|\(fullSize(proxy).height)"] : []) {
                if hero { await prefetchHero(width: heroPageWidth(proxy), size: fullSize(proxy)) }
            }
            // The launch splash leaves once the hero it reveals is drawn, not merely downloaded.
            .onChange(of: heroSettled && heroItems.first.map { shownHeroPages.contains($0.id) } == true, initial: true) { _, drawn in
                guard drawn, !toldLaunch else { return }
                toldLaunch = true
                launchHeroReady()
            }
            // Nether: no colored wash behind the rows. The page is black (`IOSBlackPage`), as in Apple's TV app on these devices.
        }
        .toolbar {
            if hero, isAtTop, widthClass == .compact, heightClass == .regular, let heroTitle {
                ToolbarItem(placement: .topBarLeading) {
                    Text(verbatim: heroTitle)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .fixedSize()
                        .accessibilityAddTraits(.isHeader)
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
        .loadsYearInReview(into: $yearInReviewOnHome, when: showsYearInReview)
        // The pages' full-screen backdrops are slow the first time; load them before they open.
        .task(id: yearInReviewOnHome?.id) {
            guard let art = yearInReviewOnHome?.artwork else { return }
            for url in art.backdrops + art.posters { _ = await IOSArtworkCache.shared.image(for: url) }
        }
        .fullScreenCover(item: $openYearInReview) { session in
            YearInReviewPages(session: session) { IOSPlexImage(url: $0) }
        }
    }

    private var yearInReviewCard: some View {
        YearInReviewCard(session: $yearInReviewOnHome, margin: pageMargin ?? IOSShelfGeometry.leading) { openYearInReview = $0 }
    }

    /// Warms the hero pages' logos and art at the size the hero requests.
    /// Continue Watching cards warm their own look-ahead as they appear.
    private func prefetchHero(width: CGFloat, size: CGSize) async {
        let isWide = IOSHeroLayout.isWide(size)
        let height = IOSHeroLayout.height(for: size)
        // Nether: which pictures the pages will show (`IOSHeroArtwork`).
        let browse = self.browse
        await withTaskGroup(of: Void.self) { group in
            for item in heroItems { group.addTask { _ = await browse.findHeroBackdrops(for: item) } }
        }
        let wideWidth = IOSHeroLayout.wideWidth(isWide: isWide, pageWidth: width, heroHeight: height)
        await browse.prefetchArtwork(heroItems.map { item in
            let square = isWide ? nil : IOSHeroLayout.squareURL(browse, item: item, pageWidth: width, heroHeight: height, scale: displayScale)
            return (item, square ?? IOSItemArtwork.url(browse, item: item, kind: .backdrop, width: wideWidth,
                                                       aspectRatio: 16 / 9, scale: displayScale,
                                                       picture: browse.heroBackdrops(for: item)?.wide))
        })
    }

    private func heroPageWidth(_ proxy: GeometryProxy) -> CGFloat {
        IOSPlexHomeHero.pageWidth(proxy.size.width, bleed: proxy.safeAreaInsets)
    }

    private func fullSize(_ proxy: GeometryProxy) -> CGSize {
        CGSize(width: proxy.size.width, height: proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom)
    }
}

extension IOSPlexHeroFeed where Below == EmptyView {
    init(rows: [MediaHub], heroItems: [MediaItem], banners: [BrowseStore.FailedServer] = [],
         refresh: @escaping () async -> Void, heroSettled: Bool = true, showsYearInReview: Bool = false, heroTitle: String? = nil) {
        self.init(rows: rows, heroItems: heroItems, banners: banners, refresh: refresh, heroSettled: heroSettled,
                  showsYearInReview: showsYearInReview, heroTitle: heroTitle, below: { EmptyView() })
    }
}

extension View {
    /// With a hero the title goes and the bar turns clear over the artwork.
    /// Nether: a page with a hero is black, and Home always is.
    func iosPlexHeroChrome(hero: Bool, title: String, alwaysBlack: Bool = false) -> some View {
        environment(\.pageMargin, hero ? nil : IOSShelfGeometry.besideTitle)
            .modifier(IOSBlackPage(isOn: hero || alwaysBlack))
            .navigationTitle(hero ? "" : title)
            .navigationBarTitleDisplayMode(hero ? .inline : .large)
            .toolbar(removing: hero ? .title : nil)
            .toolbarBackgroundVisibility(hero ? .hidden : .automatic, for: .navigationBar)
    }
}
