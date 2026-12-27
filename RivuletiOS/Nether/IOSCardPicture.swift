// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

/// A card's still as on Apple's TV app: sharp at the top, then more and more out of focus and darker behind the text.
/// Below the still its last line goes on to the card's bottom edge. The numbers were fitted to a screenshot of Apple's
/// app beside Nether's with the same still, where they come within a few of 255 levels of it.
///
/// The picture is made once and kept, so a row that scrolls blurs nothing.
struct IOSCardPicture: View {
    let url: URL?
    let size: CGSize
    /// What the card's text takes at the bottom. The blur and the shade are placed by it.
    let textHeight: CGFloat
    var shade: Shade = IOSCardPicture.textShade
    @Environment(\.displayScale) private var displayScale
    @State private var loaded: (key: String, image: UIImage)?

    /// How dark, by the distance from the text's top: 0 there, 1 at the card's bottom.
    typealias Shade = [(at: CGFloat, black: Double)]
    static let textShade: Shade = [
        (-0.23, 0), (-0.14, 0.16), (-0.02, 0.26), (0.14, 0.26), (0.3, 0.29), (0.45, 0.35), (1, 0.36),
    ]
    /// Continue Watching's, for its one line of text (`continueTextHeight`): it starts far above it and ends darker. Read off
    /// the plain yellow and white of two of Apple's cards.
    static let continueShade: Shade = [
        (-2.33, 0), (-1.6, 0.05), (-0.93, 0.127), (-0.4, 0.215), (0.133, 0.32), (0.667, 0.44), (1, 0.51),
    ]
    static let continueTextHeight: CGFloat = 30

    var body: some View {
        let layout = IOSCardBlur.Layout(size: size, textHeight: textHeight, scale: displayScale)
        let key = url.map { IOSCardBlur.key($0, layout) }
        let image = key.flatMap { IOSCardBlur.cached($0) ?? (loaded?.key == $0 ? loaded?.image : nil) }
        Rectangle()
            .fill(.quaternary)
            .overlay {
                if let image { Image(uiImage: image).resizable().transition(.opacity) }
            }
            .overlay {
                LinearGradient(stops: shade.map { stop in
                    let y = size.height + (stop.at - 1) * textHeight
                    return Gradient.Stop(color: .black.opacity(stop.black), location: min(1, max(0, y / max(1, size.height))))
                }, startPoint: .top, endPoint: .bottom)
            }
            .frame(width: size.width, height: size.height)
            .accessibilityHidden(true)
            .task(id: key) {
                guard let url, let key else { return }
                // Held here too: the cache may drop it while the card is on screen.
                if let cached = IOSCardBlur.cached(key) { return loaded = (key, cached) }
                guard let still = await IOSArtworkCache.shared.image(for: url), !Task.isCancelled,
                      let made = await IOSCardBlur.image(from: still, key: key, layout: layout), !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.2)) { loaded = (key, made) }
            }
    }
}

/// Draws and keeps the pictures of `IOSCardPicture`.
nonisolated enum IOSCardBlur {
    struct Layout: Sendable {
        let size: CGSize
        let textHeight: CGFloat
        let scale: CGFloat
    }

    /// The blur's strength in points, and where it is reached, measured as `IOSCardPicture.textShade` is. It starts at `start`.
    private static let levels: [(sigma: CGFloat, at: CGFloat)] = [(3, -0.12), (7, 0.12), (14, 0.45), (28, 0.73), (40, 0.95)]
    private static let start: CGFloat = -0.36

    /// Without color management, so colors mix as they do on Apple's card.
    nonisolated(unsafe) private static let context = CIContext(options: [.workingColorSpace: NSNull()])
    nonisolated(unsafe) private static let made: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()

    static func key(_ url: URL, _ layout: Layout) -> String {
        "\(Int(layout.size.width * layout.scale))x\(Int(layout.size.height * layout.scale))/\(Int(layout.textHeight * layout.scale))|\(url.absoluteString)"
    }

    static func cached(_ key: String) -> UIImage? { made.object(forKey: key as NSString) }

    static func clear() { made.removeAllObjects() }

    static func image(from still: UIImage, key: String, layout: Layout) async -> UIImage? {
        guard let source = still.cgImage else { return nil }
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let drawn = draw(source, layout) else { return nil }
            let image = UIImage(cgImage: drawn, scale: layout.scale, orientation: .up)
            made.setObject(image, forKey: key as NSString, cost: drawn.width * drawn.height * 4)
            return image
        }.value
    }

    /// Core Image counts upwards from the bottom edge.
    private static func draw(_ source: CGImage, _ layout: Layout) -> CGImage? {
        let scale = layout.scale
        let width = (layout.size.width * scale).rounded(), height = (layout.size.height * scale).rounded()
        guard width > 0, height > 0, source.width > 0, source.height > 0 else { return nil }
        let card = CGRect(x: 0, y: 0, width: width, height: height)

        // The still fills 16:9 at the top. Two pixels too wide, so its edge pixels are whole ones: they are repeated below.
        let stillHeight = min(height, (width * 9 / 16).rounded())
        let area = CGRect(x: 0, y: height - stillHeight, width: width, height: stillHeight)
        let fill = max((width + 2) / CGFloat(source.width), (stillHeight + 2) / CGFloat(source.height))
        let still = CIImage(cgImage: source)
            .transformed(by: CGAffineTransform(scaleX: fill, y: fill))
            .transformed(by: CGAffineTransform(translationX: area.midX - CGFloat(source.width) * fill / 2,
                                               y: area.midY - CGFloat(source.height) * fill / 2))
            .cropped(to: area)
            .clampedToExtent()

        func y(_ place: CGFloat) -> CGFloat { (1 - place) * layout.textHeight * scale }
        var result = still.cropped(to: card)
        var from = start
        for level in levels {
            let ramp = CIFilter.linearGradient()
            ramp.point0 = CGPoint(x: 0, y: y(from))
            ramp.color0 = CIColor(red: 1, green: 1, blue: 1, alpha: 0)
            ramp.point1 = CGPoint(x: 0, y: y(level.at))
            ramp.color1 = CIColor(red: 1, green: 1, blue: 1, alpha: 1)
            let blend = CIFilter.blendWithAlphaMask()
            blend.inputImage = still.applyingGaussianBlur(sigma: Double(level.sigma * scale)).cropped(to: card)
            blend.backgroundImage = result
            blend.maskImage = ramp.outputImage?.cropped(to: card)
            guard let output = blend.outputImage else { return nil }
            result = output
            from = level.at
        }
        return context.createCGImage(result, from: card, format: .RGBA8,
                                     colorSpace: source.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB))
    }
}
