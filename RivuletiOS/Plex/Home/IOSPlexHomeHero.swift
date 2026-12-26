// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Edge-to-edge paging hero. Advances every 7 s; a swipe restarts the wait.
/// Only the artwork pages, with a parallax lag like the tvOS detail carousel; the title
/// crossfades and the buttons stay put. Nether: the artwork darkens toward a black
/// page, as in Apple's TV app.
struct IOSPlexHomeHero: View {
    let items: [MediaItem]
    /// Screen size including the areas under the bars.
    let size: CGSize
    /// Side safe-area insets the artwork runs under, such as iPhone Duo's side bars.
    var bleed = EdgeInsets()
    @Binding var selection: MediaItemRef?
    /// A page's artwork is on screen.
    var onPageShown: ((MediaItemRef) -> Void)?
    @Environment(\.heroCopies) private var copies
    /// iPhone Duo's fold runs down the middle, so the dots sit at the leading margin.
    @State private var dotsLeading = false
    /// Video plays only while the hero is on screen and its page is at rest.
    @State private var onScreen = false
    @State private var inView = true
    @State private var isPaging = false
    /// Its version menu was opened: rotation stays off until the page changes or the hero leaves the screen.
    @State private var holdsPage = false

    /// Share of the page travel the artwork lags behind, as in `PreviewCarouselLayout`.
    private static let parallax: CGFloat = 0.3
    private static let secondsPerPage = 7.0

    private var isWide: Bool { IOSHeroLayout.isWide(size) }
    /// It moves on by itself.
    private var isRotating: Bool { onScreen && inView && !holdsPage }
    private var pageWidth: CGFloat { Self.pageWidth(size.width, bleed: bleed) }
    private var heroHeight: CGFloat { max(Self.height(for: size), 300) }
    private var current: MediaItem? { items.first { $0.id == selection } ?? items.first }

    static func height(for size: CGSize) -> CGFloat { IOSHeroLayout.height(for: size) }

    /// One artwork page: the content width plus the side insets it bleeds under.
    static func pageWidth(_ width: CGFloat, bleed: EdgeInsets) -> CGFloat {
        width + bleed.leading + bleed.trailing
    }

    var body: some View {
        if let current {
            ZStack(alignment: isWide ? .bottomLeading : .bottom) {
                // Full bleed, so no neighbouring page shows under a side bar.
                Group {
                    artworkPager
                    IOSThemeVideoBackdrop(item: current.ref, isActive: onScreen && inView && !isPaging)
                        .allowsHitTesting(false)
                    IOSHeroScrim(isWide: isWide, width: pageWidth)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea(edges: .horizontal)
                IOSPlexHeroControls(item: current, isWide: isWide, holdsPage: $holdsPage)
                if items.count > 1 {
                    pageDots
                }
            }
            .frame(height: heroHeight)
            .onAppear { onScreen = true }
            .onDisappear {
                onScreen = false
                holdsPage = false
            }
            .onChange(of: selection) { holdsPage = false }
            // Nether: the labels of all titles, one by one, so they are there when their page comes.
            .task(id: items.map(\.id)) {
                for item in items where !Task.isCancelled {
                    guard let owner = HeroBadges.owner(of: item) else { continue }
                    _ = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow)
                }
            }
            .onScrollVisibilityChange(threshold: 0.3) { inView = $0 }
            .environment(\.colorScheme, .dark)
            // Keyed on the items too, so a refresh that drops the shown page restarts the rotation.
            .task(id: items.map { "\($0.ref.providerID)|\($0.ref.itemID)" } + ["\(selection?.providerID ?? "")|\(selection?.itemID ?? "")", "\(isRotating)"]) {
                if selection == nil || !items.contains(where: { $0.id == selection }) {
                    selection = items.first?.id
                }
                guard isRotating else { return }
                try? await Task.sleep(for: .seconds(Self.secondsPerPage))
                guard !Task.isCancelled, items.count > 1,
                      let index = items.firstIndex(where: { $0.id == selection }) else { return }
                withAnimation(.easeInOut(duration: 0.6)) {
                    selection = items[(index + 1) % items.count].id
                }
            }
        }
    }

    private var artworkPager: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                // Eager on purpose: a lazy stack blanked the outgoing page mid-scroll.
                HStack(spacing: 0) {
                    ForEach(items) { item in
                        // Pages take the pager's own width, so they always match its paging step.
                        IOSHeroArtwork(item: item, isWide: isWide, pageWidth: pageWidth, heroHeight: heroHeight, asksFirst: true)
                            .environment(\.onArtworkShown, onPageShown.map { report in { report(item.id) } })
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipped()
                            .visualEffect { content, proxy in
                                content.offset(x: -proxy.frame(in: .scrollView(axis: .horizontal)).minX * Self.parallax)
                            }
                            .containerRelativeFrame(.horizontal)
                            .frame(height: heroHeight)
                            .clipped()
                            // Nether: clipping hides the next page's artwork, which the parallax holds over this page's
                            // trailing side, but it still took the taps there.
                            .allowsHitTesting(false)
                            .overlay { pageLink(item) }
                            .id(item.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .scrollPosition(id: $selection)
            .onScrollPhaseChange { _, phase in isPaging = phase != .idle }
            // A title added or dropped ahead of the shown page keeps the old offset, under the wrong title; re-seat it.
            .onChange(of: items.map(\.id)) {
                if let selection { reader.scrollTo(selection, anchor: .leading) }
            }
            // A resize (rotation, opening or closing iPhone Duo) keeps the old offset; re-seat the shown page.
            .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.width } action: { _, _ in
                if let selection { reader.scrollTo(selection, anchor: .leading) }
            }
        }
        .accessibilityHidden(true)
    }

    /// Nether: a tap on the picture opens the title's page, as in Apple's TV app: an episode's or season's show, like
    /// Details. A swipe still pages.
    private func pageLink(_ item: MediaItem) -> some View {
        let target = copies[item.ref] ?? item
        return NavigationLink(value: IOSPlexDetailRoute(item: target.showStub ?? target, slidesIn: true)) {
            Color.clear.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var pageDots: some View {
        IOSHeroDots(items: items, current: current?.id, runs: isRotating, seconds: Self.secondsPerPage)
            .frame(maxWidth: .infinity, alignment: dotsLeading ? .leading : .center)
            .padding(.horizontal, IOSShelfGeometry.leading)
            .padding(.bottom, isWide ? 17 : 24)
        // Inactive folds count too, so the dots don't jump as the device folds.
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.duoFold(includeInactive: true).map { $0.height > $0.width } ?? false
        } action: { dotsLeading = $0 }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Title, metadata and buttons for the shown page. The buttons never move; the title
/// and metadata crossfade when the page changes.
private struct IOSPlexHeroControls: View {
    let item: MediaItem
    let isWide: Bool
    @Binding var holdsPage: Bool
    @Environment(\.plexActions) private var actions
    @Environment(\.heroCopies) private var copies
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass

    /// Nether: the labels found so far, by the movie or show they belong to.
    @State private var badges: [MediaItemRef: HeroBadges.Badges] = [:]
    /// Read only to notice a change in Settings.
    @AppStorage(HeroBadgeSettings.awardsKey) private var awardsSetting = ""
    @AppStorage(HeroBadgeSettings.newEpisodesKey) private var newEpisodes = true
    @AppStorage(HeroBadgeSettings.allEpisodesKey) private var allEpisodes = true

    private var isRoomy: Bool { widthClass == .regular && heightClass == .regular }
    private var shownBadges: HeroBadges.Badges {
        guard let ref = HeroBadges.owner(of: item)?.ref else { return .init() }
        return badges[ref] ?? HeroBadges.shared.known(ref) ?? .init()
    }
    /// An iPad on its side has room for the whole award badge at the right.
    private var bigAward: HeroAward? { isRoomy && isWide ? shownBadges.award : nil }
    private var label: HeroBadges.Badges.Single? {
        isRoomy && isWide ? shownBadges.episodes.map { .episodes($0) } : shownBadges.single
    }

    /// Nether: iPad only. An iPhone's hero has none, as in the Apple TV app.
    private var description: String? {
        guard isRoomy else { return nil }
        return HeroDescription.text(item.overview)
    }

    /// What Play and Details reach: your copy of a Discover title when a server has it.
    private var target: MediaItem { copies[item.ref] ?? item }
    /// Nether: Details of an episode opens its show, as on Apple TV (HANDOVER.md, "Show, season and episode pages").
    /// Rivulet opened the episode's page. A season already opens its show.
    private var detailTarget: MediaItem {
        target.kind == .episode && target.showRef != nil ? target.showStub ?? target : target
    }

    private func infoRow(genres: Int) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: HeroInfo.line(for: item, genres: genres) ?? " ").lineLimit(1)
            if let rating = item.contentRating, !rating.isEmpty { Text(verbatim: rating).plexPill().fixedSize() }
        }
    }

    var body: some View {
        VStack(alignment: isWide ? .leading : .center, spacing: 10) {
            ZStack(alignment: isWide ? .bottomLeading : .bottom) {
                title
                    .id(item.id)
                    .transition(.opacity)
            }
            .animation(.easeInOut(duration: 0.35), value: item.id)
            // Swipes on the title reach the artwork pager underneath.
            .allowsHitTesting(false)

            HStack(spacing: 12) {
                // Play shows only where `IOSPlaybackGate` allows it.
                if IOSPlaybackGate.canPlay(target.ref) {
                    Button { actions.play(target) } label: {
                        Label(target.isInProgress ? "Resume" : "Play", systemImage: "play.fill")
                            .frame(minWidth: 118)
                            .foregroundStyle(.black)
                            .overlay { if actions.preparingID == target.ref.actionKey { ProgressView().tint(.black) } }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.white)
                } else if target.isMetadataOnly {
                    IOSHeroWatchlistButton(item: item)
                }
                NavigationLink(value: IOSPlexDetailRoute(item: detailTarget, slidesIn: true)) {
                    Label("Details", systemImage: "info.circle").labelStyle(.iconOnly).frame(width: 22, height: 22)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                if target.hasVersionChoice, IOSPlaybackGate.canPlay(target.ref) {
                    IOSHeroVersionMenu(item: target) { holdsPage = true }
                        .id(target.ref)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .controlSize(.large)
            .padding(.top, 4)
        }
        .frame(maxWidth: isWide ? .infinity : nil, alignment: .leading)
        .overlay(alignment: .bottomTrailing) {
            ZStack(alignment: .bottomTrailing) {
                if let bigAward { IOSHeroAwardBadge(award: bigAward).id(item.id).transition(.opacity) }
            }
            .animation(.easeInOut(duration: 0.35), value: item.id)
            // Level with the description, in from the edge, as in Apple's app.
            .padding(.bottom, 64)
            .padding(.trailing, 60)
            .allowsHitTesting(false)
        }
        .task(id: "\(item.ref.providerID)|\(item.ref.itemID)|\(awardsSetting)|\(newEpisodes)|\(allEpisodes)") {
            guard let owner = HeroBadges.owner(of: item) else { return }
            let found = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow)
            if !Task.isCancelled { withAnimation(.easeInOut(duration: 0.35)) { badges[owner.ref] = found } }
        }
        .padding(.horizontal, IOSShelfGeometry.leading)
        .padding(.bottom, isWide ? 41 : 56)
    }

    private var title: some View {
        VStack(alignment: isWide ? .leading : .center, spacing: 10) {
            if let label { IOSHeroLabel(label: label) }
            IOSPlexResolvedLogo(
                item: item,
                fallbackTitle: item.showTitle,
                maxWidth: isWide ? 270 : 310,
                maxHeight: isWide ? 84 : 80,
                fallbackFont: .largeTitle.bold(),
                alignment: isWide ? .bottomLeading : .bottom,
                textAlignment: isWide ? .leading : .center,
                hugsLogo: true
            )
            ViewThatFits(in: .horizontal) {
                infoRow(genres: 2)
                infoRow(genres: 1)
            }
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.85))
            if let description {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(isWide ? .leading : .center)
                    .lineLimit(2)
                    .frame(maxWidth: 400, alignment: isWide ? .leading : .center)
            }
        }
    }
}

extension EnvironmentValues {
    /// Discover: your copy of a hero title (TMDB's), which its Play and Details reach. Empty elsewhere.
    @Entry var heroCopies: [MediaItemRef: MediaItem] = [:]
}

/// A TMDB title's main button (Discover's hero): it has nothing to play, as on its page.
struct IOSHeroWatchlistButton: View {
    let item: MediaItem
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.plexActions) private var actions
    /// Redraws when the list changes, which is where a TMDB title's answer comes from.
    @ObservedObject private var watchlist = PlexWatchlistService.shared

    var body: some View {
        if browse.supportsWatchlist(item) {
            let onList = browse.isOnWatchlist(item)
            let label: LocalizedStringKey = onList ? "Remove from Watchlist" : "Add to Watchlist"
            Button { actions.setWatchlisted(item, !onList) } label: {
                Label("Watchlist", systemImage: onList ? "checkmark" : "plus")
            }
            .buttonStyle(.glassProminent)
            .accessibilityLabel(label)
        }
    }
}
