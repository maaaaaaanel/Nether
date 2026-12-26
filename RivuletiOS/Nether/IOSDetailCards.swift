// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// A picture with the text on it: the picture's lower part fades into a blurred, darkened copy of itself, as on Apple's
/// TV app. `picture` is drawn twice, once in focus at 16:9 and once filling the card.
private struct IOSBlurredCard<Picture: View, Content: View>: View {
    let width: CGFloat
    let height: CGFloat
    /// Where on the card the sharp picture starts and ends to fade.
    let fade: ClosedRange<CGFloat>
    @ViewBuilder let picture: (CGFloat) -> Picture
    @ViewBuilder let content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let still = width * 9 / 16
        ZStack(alignment: .top) {
            picture(height * 16 / 9)
                .frame(width: width, height: height)
                .blur(radius: 24, opaque: true)
                .overlay(.black.opacity(0.45))
            picture(width)
                .frame(width: width, height: still)
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0),
                                           .init(color: .black, location: min(0.85, fade.lowerBound * height / still)),
                                           .init(color: .clear, location: min(1, fade.upperBound * height / still))],
                                   startPoint: .top, endPoint: .bottom)
                }
            content()
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
                .frame(width: width, height: height, alignment: .bottomLeading)
        }
        .frame(width: width, height: height)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .contentShape(shape)
        .tileHover(cornerRadius: 14)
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
    /// Observed, so a change in Settings reaches a page that is open.
    @AppStorage(SelectAction.Place.showPageEpisode.rawValue) private var tapChoice = ""
    /// What the number, the title, three lines and the last row take, at any text size.
    @ScaledMetric(relativeTo: .caption) private var textHeight: CGFloat = 108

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
                // Beside the button, not in it: a menu inside a button's label never opens.
                Menu {
                    IOSPlexItemMenu(item: episode, showsDetails: true, place: place)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("More")
            }
    }

    private var card: some View {
        // Apple's card is 0.89 as tall as it is wide (measured on its iPhone app); larger text makes it taller.
        let height = max(width * 0.89, width * 0.4 + textHeight)
        // The picture gives way where the text starts.
        let textTop = (height - textHeight) / height
        return IOSBlurredCard(width: width, height: height, fade: (textTop - 0.12)...(textTop + 0.03)) {
            IOSItemArtwork(item: episode, kind: .thumb, width: $0, aspectRatio: 16 / 9)
        } content: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    if isNextUp { Text("Up Next").foregroundStyle(.white) }
                    if isNextUp, number != nil { Text(verbatim: "·") }
                    if let number { Text(verbatim: number) }
                }
                .textCase(.uppercase)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
                Text(verbatim: episode.displayTitle).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(verbatim: episode.overview ?? "")
                    .font(.caption)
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
                    if let length { Text(verbatim: length).font(.caption.weight(.medium)) }
                }
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 6)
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

    var body: some View {
        IOSBlurredCard(width: width, height: width * 0.66, fade: 0.45...0.8) { size in
            IOSPlexImage(url: browse.imageURL(extra.thumbnailURL, providerID: extra.providerID,
                                              width: Int(size * displayScale), height: Int(size * displayScale * 9 / 16)))
        } content: {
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
