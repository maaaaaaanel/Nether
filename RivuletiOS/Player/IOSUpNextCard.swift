// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Nether: what the end of a title offers.
struct IOSPlayerUpNext {
    let item: PlexMetadata
    let imageURL: URL?
    /// Seconds until it plays by itself; nil waits for a tap.
    let remaining: Int?
    let total: Int
    /// Why a movie is offered after a movie; nil for an episode or a playlist's next title.
    let suggestion: MovieSuggestion.Reason?
    let play: () -> Void
    let dismiss: () -> Void

    static func title(for item: PlexMetadata) -> String {
        item.type == "episode" ? String(localized: "Next Episode") : String(localized: "Next")
    }

    /// For the capsule, where the card does not fit.
    var shortTitle: String {
        if let suggestion { return suggestion.heading }
        guard let remaining else { return Self.title(for: item) }
        return item.type == "episode"
            ? String(localized: "Next Episode in \(remaining)") : String(localized: "Next in \(remaining)")
    }

    var heading: String {
        suggestion?.heading ?? remaining.map { String(localized: "Up Next in \($0)") } ?? String(localized: "Up Next")
    }

    /// "S2, E5 · 45 min"; a playlist's movie has its year.
    var detail: String {
        let minutes = (item.duration ?? 0) / 60000
        return [item.episodeCode ?? item.year.map(String.init), minutes > 0 ? String(localized: "\(minutes) min") : nil]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

/// The next episode over the credits, as the Apple TV player's card, sized for a hand-held screen.
/// A tap plays it; the X leaves the credits alone.
struct IOSUpNextCard: View {
    let upNext: IOSPlayerUpNext
    let isLarge: Bool

    private var imageSize: CGSize { isLarge ? CGSize(width: 176, height: 99) : CGSize(width: 128, height: 72) }

    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            Button(action: upNext.play) {
                HStack(spacing: 12) {
                    IOSPlexImage(url: upNext.imageURL)
                        .frame(width: imageSize.width, height: imageSize.height)
                        .overlay { playMark }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(upNext.heading)
                            .font(.footnote.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                        Text(upNext.item.displayTitle)
                            .font(isLarge ? .title3.weight(.semibold) : .headline)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        if !upNext.detail.isEmpty {
                            Text(upNext.detail)
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(upNext.suggestion?.heading ?? IOSPlayerUpNext.title(for: upNext.item)), \(upNext.item.displayTitle)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, upNext.play)

            Button(action: upNext.dismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cancel")
        }
        .padding(.leading, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: isLarge ? 460 : 370)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Play, inside the ring that runs out with the countdown.
    private var playMark: some View {
        Image(systemName: "play.fill")
            .font(.callout)
            .frame(width: 40, height: 40)
            .background(.black.opacity(0.5), in: .circle)
            .overlay {
                if let remaining = upNext.remaining, upNext.total > 0 {
                    Circle()
                        .trim(from: 0, to: CGFloat(remaining) / CGFloat(upNext.total))
                        .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: remaining)
                }
            }
    }
}
