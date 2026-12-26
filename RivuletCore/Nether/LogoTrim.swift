// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import CoreGraphics
import Foundation

/// Cuts the empty edges off a title's logo. Many logo files have a transparent margin around the drawing, which on a page
/// looks like a gap between the logo and what is above, below or left of it.
enum LogoTrim {
    /// Results by the image they came from, for as long as that image lives. `NSNull` stands for "nothing to cut": the
    /// image itself there would keep itself alive.
    private static let known = NSMapTable<AnyObject, AnyObject>.weakToStrongObjects()

    static func trimmed<Image: AnyObject>(_ image: Image, pixels: CGImage?, make: (CGImage) -> Image) -> Image {
        if let found = known.object(forKey: image) { return found as? Image ?? image }
        let cut = pixels.flatMap { source in visibleRect(of: source).flatMap { source.cropping(to: $0) } }.map(make)
        guard let cut else {
            known.setObject(NSNull(), forKey: image)
            return image
        }
        known.setObject(cut, forKey: image)
        return cut
    }

    /// The part of the image with something in it, in its pixels. Nil when there is nothing to cut, or nothing in it.
    static func visibleRect(of image: CGImage) -> CGRect? {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: return nil
        default: break
        }
        // Read from a small copy, which is quick enough to do while drawing a page.
        let scale = min(1, 300 / CGFloat(max(image.width, image.height, 1)))
        let width = max(1, Int(CGFloat(image.width) * scale)), height = max(1, Int(CGFloat(image.height) * scale))
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return nil }
        let bytes = data.assumingMemoryBound(to: UInt8.self)

        // The first row in memory is the top one. Alpha this low is a stray pixel or the last of a shadow.
        var left = width, right = -1, top = height, bottom = -1
        for y in 0..<height {
            for x in 0..<width where bytes[(y * width + x) * 4 + 3] > 16 {
                left = min(left, x)
                right = max(right, x)
                top = min(top, y)
                bottom = max(bottom, y)
            }
        }
        guard right >= left, bottom >= top else { return nil }
        // One pixel of the small copy stays on each side, so no soft edge is cut.
        left = max(0, left - 1)
        top = max(0, top - 1)
        right = min(width - 1, right + 1)
        bottom = min(height - 1, bottom + 1)
        guard left > 0 || top > 0 || right < width - 1 || bottom < height - 1 else { return nil }
        let across = CGFloat(image.width) / CGFloat(width), down = CGFloat(image.height) / CGFloat(height)
        return CGRect(x: CGFloat(left) * across, y: CGFloat(top) * down,
                      width: CGFloat(right - left + 1) * across, height: CGFloat(bottom - top + 1) * down)
            .integral.intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
}
