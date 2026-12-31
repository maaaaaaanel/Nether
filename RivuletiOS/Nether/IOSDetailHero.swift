// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The top of a title's page, as in Apple's TV app. A tall screen has the title and the buttons in the middle and the
/// description, facts and tags under them; a wide one has all of it at the leading edge, and the cast at the other.
struct IOSDetailHero: View {
    let item: MediaItem
    let detail: MediaItemDetail?
    /// `detail` with what only the title's show knows, for the window behind More.
    let information: MediaItemDetail?
    let playTarget: MediaItem?
    let isLoading: Bool
    /// The file the tags are about.
    let source: MediaSource?
    /// Screen size including the area under the navigation bar.
    let size: CGSize
    @EnvironmentObject private var browse: BrowseStore
    @State private var onScreen = false
    @State private var inView = true
    @State private var showsText = false
    @State private var badges = HeroBadges.Badges()
    /// Read only to notice a change in Settings.
    @AppStorage(HeroBadgeSettings.awardsKey) private var awardsSetting = ""
    @AppStorage(HeroBadgeSettings.newEpisodesKey) private var newEpisodes = true
    @AppStorage(HeroBadgeSettings.allEpisodesKey) private var allEpisodes = true

    private var isWide: Bool { IOSHeroLayout.isWide(size) }
    /// An iPhone on its side has no room for the text over the picture.
    private var isRoomy: Bool { isWide && size.height >= 600 }
    private var height: CGFloat { max(IOSHeroLayout.height(for: size), 300) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: isWide ? .bottomLeading : .bottom) {
                backdrop
                VStack(alignment: isWide ? .leading : .center, spacing: 10) {
                    title
                    if isRoomy {
                        description.frame(maxWidth: 460, alignment: .leading)
                        facts
                        tags(short: false)
                    }
                    IOSDetailButtons(item: item, playTarget: playTarget, isLoading: isLoading).padding(.top, 4)
                }
                .frame(maxWidth: isWide ? 560 : .infinity, alignment: isWide ? .leading : .center)
                .padding(.horizontal, IOSShelfGeometry.leading)
                .padding(.bottom, isRoomy ? 20 : 2)
                if isRoomy {
                    IOSDetailCredits(detail: detail)
                        .frame(maxWidth: 260, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, IOSShelfGeometry.leading)
                        .padding(.bottom, 24)
                }
            }
            .frame(height: height)
            if !isRoomy {
                VStack(alignment: .leading, spacing: 10) {
                    description.padding(.horizontal, IOSShelfGeometry.leading)
                    facts.padding(.horizontal, IOSShelfGeometry.leading)
                    tags(short: true)
                }
            }
        }
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false }
        .onScrollVisibilityChange(threshold: 0.3) { inView = $0 }
        .task(id: "\(item.ref.providerID)|\(item.ref.itemID)|\(awardsSetting)|\(newEpisodes)|\(allEpisodes)") {
            guard let owner = HeroBadges.owner(of: item) else { return }
            let found = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow)
            if !Task.isCancelled { withAnimation(.easeInOut(duration: 0.35)) { badges = found } }
        }
        .sheet(isPresented: $showsText) {
            // Never the tagline: it is the show's, and the description here is often an episode's.
            IOSDetailMoreSheet(subject: summary?.episode ?? item, title: item.showTitle, text: summaryText,
                               detail: information, source: source) {
                facts
            } tags: {
                // The window's margin, not the page's, which is wider on iPad.
                tags(short: !isRoomy, margin: IOSShelfGeometry.besideTitle)
                    .padding(.horizontal, isRoomy ? IOSShelfGeometry.besideTitle : 0)
            }
            // A roomy screen shows the whole window at once.
            .presentationDetents(isRoomy ? [.large] : [.medium, .large])
        }
    }

    // MARK: - Picture

    private var backdrop: some View {
        ZStack {
            IOSHeroArtwork(item: item, isWide: isWide, pageWidth: size.width, heroHeight: height)
            IOSThemeVideoBackdrop(item: item.ref, isActive: onScreen && inView, playsThemeMusic: true)
            IOSHeroScrim(isWide: isWide, width: size.width)
            // The page under it is black, so a wide picture ends in black too.
            if isWide {
                LinearGradient(stops: [.init(color: .clear, location: 0.4),
                                       .init(color: .black.opacity(0.6), location: 0.75),
                                       .init(color: .black, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .frame(width: size.width, height: height)
        .clipped()
        .backgroundExtensionEffect()
        .allowsHitTesting(false)
    }

    // MARK: - Title

    @ViewBuilder private var title: some View {
        let label = badges.single ?? HeroBadges.owner(of: item).flatMap { HeroBadges.shared.known($0.ref)?.single }
        if let label { IOSHeroLabel(label: label) }
        IOSPlexResolvedLogo(
            item: item,
            fallbackTitle: item.showTitle,
            maxWidth: isWide ? 300 : 310,
            maxHeight: isRoomy ? 96 : 80,
            fallbackFont: .largeTitle.bold(),
            alignment: isWide ? .bottomLeading : .bottom,
            textAlignment: isWide ? .leading : .center,
            hugsLogo: true
        )
        Text(verbatim: typeLine)
            .font(.subheadline)
            .foregroundStyle(.white)
            .multilineTextAlignment(isWide ? .leading : .center)
            .lineLimit(2)
    }

    /// "Movie · Sci-Fi · Action", a season's "TV Show · Season 2", an episode's "TV Show · S4, E10 · Being Alive", and the
    /// server when there are several.
    private var typeLine: String {
        let line = switch item.kind {
        case .movie, .show:
            HeroInfo.line(type: HeroInfo.type(of: item.kind),
                          genres: Array((detail?.genres.nilIfEmpty ?? item.genres ?? []).prefix(2)), year: nil)
        case .season: HeroInfo.line(type: HeroInfo.type(of: .season), genres: [item.seasonLabel], year: nil)
        default: HeroInfo.line(for: item)
        }
        return [line, browse.labels.badge(providerID: item.ref.providerID)].compactMap { $0 }.joined(separator: " · ")
    }

    // MARK: - Text

    /// On a show's page this is the episode Play starts, once there is one to go on with.
    private var summary: (prefix: String?, body: String, episode: MediaItem?)? {
        if let target = playTarget, let text = EpisodePicker.episodeDescription(for: target, overview: nil, on: item.kind) {
            return (text.prefix, text.body, target)
        }
        guard let overview = item.overview, !overview.isEmpty else { return nil }
        return (nil, overview, nil)
    }

    @ViewBuilder private var description: some View {
        if summary != nil { IOSShortText(text: summaryText) { showsText = true } }
    }

    private var summaryText: AttributedString {
        AttributedString(boldPrefix: summary?.prefix.map { $0 + " " } ?? "", summary?.body ?? "")
    }

    /// "2024 · 2h 46m 🍅 92% [M/12]", about the same title as the description above it.
    private var facts: some View {
        let about = summary?.episode ?? item
        let date = item.kind == .episode ? item.releaseDate.flatMap(ReleaseText.longDate) : about.year.map(String.init)
        let text = [date, about.runtimeText].compactMap { $0 }.joined(separator: " · ")
        return HStack(spacing: 8) {
            if !text.isEmpty { Text(verbatim: text) }
            // An episode has none, as on Apple TV.
            if item.kind != .episode, let score = MediaRating.detailRating(in: detail?.ratings ?? []) {
                Text(verbatim: "\(score.emoji ?? score.name) \(score.badgeText)")
                    .accessibilityLabel(Text(verbatim: "\(score.name) \(score.badgeText)"))
            }
            if let rating = detail?.contentRating ?? item.contentRating, !rating.isEmpty { Text(verbatim: rating).plexPill() }
        }
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.8))
        .lineLimit(1)
    }

    @ViewBuilder private func tags(short: Bool, margin: CGFloat = IOSShelfGeometry.leading) -> some View {
        let edition = MediaItem.shortEdition(detail?.item.editionTitle ?? item.editionTitle)
        if edition != nil || source != nil {
            IOSDetailTags(edition: edition, tags: source.map(DetailTags.init), short: short, margin: margin)
        }
    }
}

// MARK: - Buttons

/// Play, and beside it whether the title has been watched.
private struct IOSDetailButtons: View {
    let item: MediaItem
    let playTarget: MediaItem?
    let isLoading: Bool
    @Environment(\.plexActions) private var actions
    /// What the button shows until the server has answered.
    @State private var pending: Bool?
    @State private var asksAboutShow = false
    /// Seerr's state for a title not in the library; nil otherwise or when Seerr is off.
    @State private var request: SeerrRequestModel?

    private var isWatched: Bool { pending ?? item.countsAsWatched }

    var body: some View {
        HStack(spacing: 12) {
            // Play shows only where `IOSPlaybackGate` allows it. A title on no server has nothing to play.
            if IOSPlaybackGate.canPlay(item.ref) {
                playButton
            } else if item.isMetadataOnly {
                // Request in Play's place, for a title a Seerr server can add.
                if let request { IOSSeerrRequestButton(model: request).fixedSize() }
                IOSHeroWatchlistButton(item: item)
            }
            if !item.isMetadataOnly { watchedButton }
        }
        .controlSize(.large)
        .onChange(of: item.countsAsWatched) { pending = nil }
        .task(id: item.ref) { await loadSeerr() }
        .onReceive(NotificationCenter.default.publisher(for: SeerrSettings.didChangeNotification)) { _ in
            Task { await loadSeerr() }
        }
        // The server refused, or did not answer.
        .task(id: pending) {
            guard pending != nil else { return }
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { pending = nil }
        }
        .confirmationDialog(Text(verbatim: item.showTitle), isPresented: $asksAboutShow, titleVisibility: .visible) {
            ForEach(prompt.choices, id: \.title) { choice in
                Button { set(choice.markWatched) } label: { Text(verbatim: choice.title) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let message = prompt.message { Text(verbatim: message) }
        }
    }

    private func loadSeerr() async {
        guard let model = SeerrRequestModel(item: item) else { request = nil; return }
        request = model
        await model.load()
    }

    private var prompt: ShowWatchPrompt { ShowWatchPrompt(progress: item.childProgress) }

    private func set(_ watched: Bool) {
        pending = watched == item.countsAsWatched ? nil : watched
        actions.setWatched(item, watched)
    }

    @ViewBuilder private var watchedButton: some View {
        let button = Button {
            // A show is many episodes, so it asks first.
            if item.kind == .show { asksAboutShow = true } else { set(!isWatched) }
        } label: {
            Image(systemName: "checkmark").fontWeight(.semibold).frame(width: 22, height: 22)
                .foregroundStyle(isWatched ? .black : .white)
        }
        .buttonBorderShape(.circle)
        .accessibilityLabel(isWatched ? LocalizedStringKey("Mark as Unwatched") : LocalizedStringKey("Mark as Watched"))
        if isWatched { button.buttonStyle(.glassProminent).tint(.white) } else { button.buttonStyle(.glass) }
    }

    private var playButton: some View {
        Button {
            if let playTarget { actions.play(playTarget) }
        } label: {
            // Drops the bar, then the time left, before it would truncate.
            ViewThatFits(in: .horizontal) {
                playLabel(bar: true, timeLeft: true)
                playLabel(bar: false, timeLeft: true)
                playLabel(bar: false, timeLeft: false)
            }
            .lineLimit(1)
            .frame(minWidth: 118)
            .foregroundStyle(.black)
        }
        .buttonStyle(.glassProminent)
        .tint(.white)
        .disabled(playTarget == nil)
        .opacity(playTarget == nil && isLoading ? 0.6 : 1)
    }

    private func playLabel(bar: Bool, timeLeft: Bool) -> some View {
        HStack(spacing: 8) {
            if let playTarget, actions.preparingID == playTarget.ref.actionKey {
                ProgressView().tint(.black)
            } else {
                Image(systemName: "play.fill")
            }
            if let target = playTarget {
                // On a show it names the episode, as on Apple TV.
                Text(verbatim: EpisodePicker.playTitle(for: target, on: item.kind)).fontWeight(.semibold)
                if target.isInProgress {
                    if bar, let fraction = target.progressBarFraction {
                        Capsule().fill(.black.opacity(0.25)).frame(width: 36, height: 4)
                            .overlay(alignment: .leading) { Capsule().fill(.black).frame(width: 36 * fraction) }
                            .accessibilityHidden(true)
                    }
                    if timeLeft, let left = target.timeLeftText {
                        Text(verbatim: bar ? left : "\u{00B7} \(left)").font(.subheadline)
                    }
                }
            } else {
                Text("Play").fontWeight(.semibold)
            }
        }
    }
}

// MARK: - Text

/// Two lines of a text, with More when it goes on.
private struct IOSShortText: View {
    let text: AttributedString
    let onMore: () -> Void
    @State private var isCut = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Text(text)
                .lineLimit(2)
                .background {
                    // The whole text, unseen: when it doesn't fit in the two lines, the other view is chosen.
                    ViewThatFits(in: .vertical) {
                        Text(text).hidden()
                        Color.clear.onAppear { isCut = true }.onDisappear { isCut = false }
                    }
                    .accessibilityHidden(true)
                }
            if isCut {
                Button(action: onMore) {
                    Text("More")
                        .textCase(.uppercase)
                        .font(.caption2.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.18), in: .capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.75))
        .contentShape(Rectangle())
        .onTapGesture { if isCut { onMore() } }
    }
}

/// A whole description or review, from the About row.
struct IOSTextSheet: View {
    let title: String
    var subtitle: String?
    let text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let subtitle, !subtitle.isEmpty { Text(verbatim: subtitle).font(.subheadline).foregroundStyle(.secondary) }
                    Text(verbatim: text).font(.body).textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }
}

/// "Starring …" and, for a movie, "Director …", at the trailing edge of a wide page.
private struct IOSDetailCredits: View {
    let detail: MediaItemDetail?

    var body: some View {
        let cast = (detail?.cast ?? []).map(\.name).filter { !$0.isEmpty }.prefix(3).joined(separator: ", ")
        let directors = detail?.item.kind == .movie
            ? (detail?.directors ?? []).map(\.name).filter { !$0.isEmpty }.prefix(2).joined(separator: ", ") : ""
        VStack(alignment: .leading, spacing: 2) {
            if !cast.isEmpty { line(String(localized: "Starring "), cast) }
            if !directors.isEmpty { line(String(localized: "Director") + " ", directors) }
        }
        .font(.subheadline)
        .lineLimit(2)
        .allowsHitTesting(false)
    }

    private func line(_ label: String, _ names: String) -> some View {
        var text = AttributedString(label)
        text.foregroundColor = Color.white.opacity(0.6)
        return Text(text + AttributedString(names)).foregroundStyle(.white)
    }
}
