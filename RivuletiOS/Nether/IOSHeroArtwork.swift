// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// How tall Home's hero is and which picture it shows, measured on Apple's TV app (iOS 27). A wide screen shows the wide
/// picture whole. A tall one shows Plex's square picture, which fades to black under the title.
enum IOSHeroLayout {
    static func isWide(_ size: CGSize) -> Bool { size.width > size.height }

    /// `size` is the whole screen, bars included.
    static func height(for size: CGSize) -> CGFloat {
        isWide(size) ? min(size.width * 9 / 16, size.height * 0.83) : min(size.height * 0.71, size.width * 1.56)
    }

    /// The picture's part of a tall hero. A wide picture stays lower, or little of its width would be left.
    static func pictureHeight(square: Bool, pageWidth: CGFloat, heroHeight: CGFloat) -> CGFloat {
        min(heroHeight, pageWidth * (square ? 1.25 : 1))
    }

    /// The width a wide picture is asked for: what covers its part of the hero, within reason.
    static func wideWidth(isWide: Bool, pageWidth: CGFloat, heroHeight: CGFloat) -> CGFloat {
        guard !isWide else { return pageWidth }
        let height = pictureHeight(square: false, pageWidth: pageWidth, heroHeight: heroHeight)
        return max(pageWidth, min(height * 16 / 9, 640))
    }

    /// The square picture at the size a page draws it, once `BrowseStore` knows it.
    static func squareURL(_ browse: BrowseStore, item: MediaItem, pageWidth: CGFloat, heroHeight: CGFloat, scale: CGFloat) -> URL? {
        guard let url = browse.heroBackdrops(for: item)?.square else { return nil }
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
    /// Home's rows can name an old picture, so the server is asked before a wide one shows, for a moment at most.
    var asksFirst = false
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale
    /// The server was asked, so the absence of a square picture is an answer.
    @State private var asked = false
    @State private var waited = false
    /// Redraws the page when a refresh finds another picture.
    @State private var found: HeroBackdrops?

    var body: some View {
        let known = found ?? browse.heroBackdrops(for: item)
        ZStack(alignment: .top) {
            Color.black
            if isWide {
                if !asksFirst || known != nil || asked || waited { widePicture(known?.wide).frame(height: heroHeight) }
            } else if let url = IOSHeroLayout.squareURL(browse, item: item, pageWidth: pageWidth, heroHeight: heroHeight,
                                                        scale: displayScale) {
                fading(IOSPlexImage(url: url, retries: true), square: true)
            } else if asked {
                fading(widePicture(known?.wide), square: false)
            }
        }
        .task(id: browse.heroRefreshes) {
            let answer = await browse.findHeroBackdrops(for: item)
            guard !Task.isCancelled else { return }
            if let answer { found = answer }
            asked = true
        }
        .task {
            guard asksFirst else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { waited = true }
        }
    }

    private func widePicture(_ picture: URL?) -> some View {
        IOSItemArtwork(item: item, kind: .backdrop,
                       width: IOSHeroLayout.wideWidth(isWide: isWide, pageWidth: pageWidth, heroHeight: heroHeight),
                       aspectRatio: 16 / 9, swapsTitledBackdrop: true, picture: picture)
    }

    /// A picture that ends before `IOSHeroScrim` is black fades out by itself, or its edge would show.
    private func fading(_ picture: some View, square: Bool) -> some View {
        let height = IOSHeroLayout.pictureHeight(square: square, pageWidth: pageWidth, heroHeight: heroHeight)
        return picture
            .frame(height: height)
            .overlay {
                if height < heroHeight * IOSHeroScrim.blackFrom {
                    LinearGradient(stops: [.init(color: .clear, location: 0.65),
                                           .init(color: .black.opacity(0.55), location: 0.85),
                                           .init(color: .black, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
    }
}

/// The shade over the picture, or over its theme video. On a wide screen it stays light, about half dark at the bottom
/// edge, with a darker corner under the text. On a tall one it turns black below the logo.
struct IOSHeroScrim: View {
    static let blackFrom: CGFloat = 0.82
    let isWide: Bool
    let width: CGFloat

    var body: some View {
        if isWide {
            ZStack {
                LinearGradient(stops: [.init(color: .clear, location: 0.58),
                                       .init(color: .black.opacity(0.17), location: 0.71),
                                       .init(color: .black.opacity(0.43), location: 0.87),
                                       .init(color: .black.opacity(0.47), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [.black.opacity(0.6), .black.opacity(0.4), .clear], center: .bottomLeading,
                               startRadius: 0, endRadius: width * 0.5)
            }
        } else {
            LinearGradient(stops: [.init(color: .clear, location: 0.6),
                                   .init(color: .black.opacity(0.5), location: 0.71),
                                   .init(color: .black, location: Self.blackFrom)],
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
