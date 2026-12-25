// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// How tall Home's hero is and which picture it shows, after Apple's TV app. A wide screen shows the wide picture whole.
/// A tall one shows Plex's square picture, which fades to black under the title.
enum IOSHeroLayout {
    static func isWide(_ size: CGSize) -> Bool { size.width > size.height }

    static func height(for size: CGSize) -> CGFloat {
        isWide(size) ? min(size.width * 9 / 16, size.height * 0.82) : min(size.height * 0.68, size.width * 1.5)
    }

    /// The picture's part of a tall hero. A wide picture stays lower, or little of its width would be left.
    static func pictureHeight(square: Bool, pageWidth: CGFloat, heroHeight: CGFloat) -> CGFloat {
        min(heroHeight, pageWidth * (square ? 1.15 : 1))
    }

    /// The width a wide picture is asked for: what covers its part of the hero, within reason.
    static func wideWidth(isWide: Bool, pageWidth: CGFloat, heroHeight: CGFloat) -> CGFloat {
        guard !isWide else { return pageWidth }
        let height = pictureHeight(square: false, pageWidth: pageWidth, heroHeight: heroHeight)
        return max(pageWidth, min(height * 16 / 9, 640))
    }

    /// The square picture at the size a page draws it, once `BrowseStore` knows it.
    static func squareURL(_ browse: BrowseStore, item: MediaItem, pageWidth: CGFloat, heroHeight: CGFloat, scale: CGFloat) -> URL? {
        guard let url = browse.cachedSquareBackdropURL(for: item) else { return nil }
        let side = max(pageWidth, pictureHeight(square: true, pageWidth: pageWidth, heroHeight: heroHeight))
        let pixels = max(1, Int((side * scale / 120).rounded(.up))) * 120
        return browse.imageURL(url, providerID: item.ref.providerID, width: pixels, height: pixels)
    }
}

/// One page's picture.
struct IOSHeroArtwork: View {
    let item: MediaItem
    let isWide: Bool
    let pageWidth: CGFloat
    let heroHeight: CGFloat
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale
    /// The server was asked for a square picture, so its absence is an answer.
    @State private var askedForSquare = false

    var body: some View {
        ZStack(alignment: .top) {
            Color.black
            if isWide {
                widePicture.frame(height: heroHeight)
            } else if let url = IOSHeroLayout.squareURL(browse, item: item, pageWidth: pageWidth, heroHeight: heroHeight,
                                                        scale: displayScale) {
                fading(IOSPlexImage(url: url, retries: true), square: true)
            } else if askedForSquare {
                fading(widePicture, square: false)
            }
        }
        .task(id: isWide) {
            guard !isWide, !askedForSquare else { return }
            _ = await browse.squareBackdropURL(for: item)
            if !Task.isCancelled { askedForSquare = true }
        }
    }

    private var widePicture: some View {
        IOSItemArtwork(item: item, kind: .backdrop,
                       width: IOSHeroLayout.wideWidth(isWide: isWide, pageWidth: pageWidth, heroHeight: heroHeight),
                       aspectRatio: 16 / 9, swapsTitledBackdrop: true)
    }

    private func fading(_ picture: some View, square: Bool) -> some View {
        picture
            .frame(height: IOSHeroLayout.pictureHeight(square: square, pageWidth: pageWidth, heroHeight: heroHeight))
            .overlay {
                LinearGradient(stops: [.init(color: .clear, location: 0.55),
                                       .init(color: .black.opacity(0.6), location: 0.82),
                                       .init(color: .black, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
    }
}

/// The page dots. The shown page's is a small bar that fills until the next page comes.
struct IOSHeroDots: View {
    let items: [MediaItem]
    let current: MediaItemRef?
    /// The hero moves on by itself now: not while it is off screen or its version menu was opened.
    let runs: Bool
    let seconds: Double

    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { item in
                if item.id == current {
                    IOSHeroProgressDot(runs: runs, seconds: seconds)
                        // A new page, or a new start of the wait, fills it from the beginning.
                        .id("\(item.ref.providerID)|\(item.ref.itemID)|\(runs)")
                } else {
                    Circle().fill(.white.opacity(0.4)).frame(width: 7, height: 7)
                }
            }
        }
    }
}

private struct IOSHeroProgressDot: View {
    let runs: Bool
    let seconds: Double
    @State private var full = false

    var body: some View {
        Capsule()
            .fill(.white.opacity(0.4))
            .frame(width: 24, height: 7)
            .overlay(alignment: .leading) {
                Capsule().fill(.white).frame(width: full ? 24 : 7, height: 7)
            }
            .onAppear {
                guard runs else { return }
                withAnimation(.linear(duration: seconds)) { full = true }
            }
    }
}
