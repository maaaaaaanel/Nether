// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The light line around a card, one pixel wide as Apple's.
struct IOSCardBorder: ViewModifier {
    @Environment(\.displayScale) private var displayScale

    func body(content: Content) -> some View {
        content.overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(.white.opacity(0.26), lineWidth: 1 / max(1, displayScale)))
    }
}

/// A picture with the text on it, as on Apple's TV app (`IOSCardPicture`).
private struct IOSBlurredCard<Content: View>: View {
    let url: URL?
    let width: CGFloat
    let height: CGFloat
    /// What the text takes, with the space under it.
    let textHeight: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        IOSCardPicture(url: url, size: CGSize(width: width, height: height), textHeight: textHeight)
            .overlay(alignment: .bottomLeading) {
                content()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                    .frame(width: width, height: height, alignment: .bottomLeading)
            }
            .clipShape(shape)
            .modifier(IOSCardBorder())
            .contentShape(shape)
            .tileHover(cornerRadius: 14)
    }
}

/// The "…" in the bottom corner of a card, with the menu a long press has. It goes beside the card's button, not in it: a
/// menu inside a button's label never opens.
struct IOSCardMenuButton: View {
    let item: MediaItem
    var place = EpisodeMenuPlace.elsewhere

    var body: some View {
        Menu {
            IOSPlexItemMenu(item: item, showsDetails: true, place: place)
        } label: {
            Image(systemName: "ellipsis")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 48, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("More")
    }
}

/// An episode in a show's row. Tapping it plays, or opens its page if Playback settings say so; the "…" and a long press
/// have the rest.
struct IOSEpisodeCard: View {
    let episode: MediaItem
    let isNextUp: Bool
    let width: CGFloat
    /// The page the card is on, for its menu.
    let place: EpisodeMenuPlace
    @Environment(\.plexActions) private var actions
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale
    /// Observed, so a change in Settings reaches a page that is open.
    @AppStorage(SelectAction.Place.showPageEpisode.rawValue) private var tapChoice = ""
    /// What the number, the title, three lines and the last row take, at any text size.
    @ScaledMetric(relativeTo: .footnote) private var textHeight: CGFloat = 121

    private var plays: Bool {
        SelectAction.Place.showPageEpisode.resolve(tapChoice) == .play && IOSPlaybackGate.canPlay(episode.ref)
    }
    private var number: String? { episode.episodeNumber.map { String(localized: "Episode \($0)") } }
    private var length: String? { episode.timeLeftText ?? episode.runtimeText }

    var body: some View {
        // A server the gate refuses opens the episode's page instead (`IOSPlaybackGate`).
        Button { plays ? actions.play(episode) : actions.open(episode) } label: { card }
            .buttonStyle(.plain)
            .plexContextMenu(episode, showsDetails: true, place: place)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel([isNextUp ? String(localized: "Up Next") : nil, number, episode.displayTitle, length]
                .compactMap { $0 }.joined(separator: ", "))
            .accessibilityValue(episode.watchStateDescription)
            .accessibilityHint(plays ? LocalizedStringKey("Plays the episode") : LocalizedStringKey("Opens the episode"))
            .overlay(alignment: .bottomTrailing) {
                IOSCardMenuButton(item: episode, place: place)
            }
    }

    private var card: some View {
        // Apple's card is 276 by 244.7 points on iPhone and 277.5 by 246.5 on iPad; larger text makes it taller.
        let height = max(width * 0.887, width * 0.4 + textHeight)
        let still = IOSItemArtwork.url(browse, item: episode, kind: .thumb, width: width, aspectRatio: 16 / 9, scale: displayScale)
        return IOSBlurredCard(url: still, width: width, height: height, textHeight: textHeight) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    if isNextUp { Text("Up Next").foregroundStyle(.white) }
                    if isNextUp, number != nil { Text(verbatim: "·") }
                    if let number { Text(verbatim: number) }
                }
                .textCase(.uppercase)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
                .padding(.bottom, 2)
                Text(verbatim: episode.displayTitle).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                Text(verbatim: episode.overview ?? "")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))
                    // Always three lines tall, so the titles of a row line up.
                    .lineLimit(3, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Image(systemName: episode.countsAsWatched ? "arrow.counterclockwise" : "play.fill").font(.caption2.weight(.semibold))
                    if let fraction = episode.progressBarFraction {
                        Capsule().fill(.white.opacity(0.3)).frame(width: 32, height: 4)
                            .overlay(alignment: .leading) { Capsule().fill(.white).frame(width: 32 * fraction) }
                    }
                    if let length { Text(verbatim: length).font(.footnote.weight(.medium)) }
                }
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 4)
                .padding(.trailing, 36)
            }
            .lineLimit(1)
        }
        .overlay { if actions.preparingID == episode.ref.actionKey { ProgressView().tint(.white) } }
    }
}

/// A trailer or extra: its title and length on its picture.
struct IOSExtraCard: View {
    let extra: MediaItemDetail.Extra
    let length: String?
    let width: CGFloat
    @Environment(\.plexActions) private var actions
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale
    /// The title, which can take two lines, and the length.
    @ScaledMetric(relativeTo: .subheadline) private var textHeight: CGFloat = 76

    var body: some View {
        let still = browse.imageURL(extra.thumbnailURL, providerID: extra.providerID,
                                    width: Int(width * displayScale), height: Int(width * displayScale * 9 / 16))
        IOSBlurredCard(url: still, width: width, height: width * 0.66, textHeight: textHeight) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: extra.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading).lineLimit(2)
                HStack(spacing: 5) {
                    Image(systemName: "play.fill").font(.caption2)
                    if let length { Text(verbatim: length).font(.caption.weight(.medium)) }
                }
                .foregroundStyle(.white.opacity(0.85))
            }
            .foregroundStyle(.white)
        }
        .overlay { if actions.preparingID == extra.id { ProgressView().tint(.white) } }
        .accessibilityElement(children: .combine)
    }
}
