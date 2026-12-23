// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import CoreGraphics

/// The line that draws the launch splash's N along its middle: up, across, up.
/// Written by `Scripts/nether/brand.py`, which also draws the art and its arrival map. An N has no strands
/// that fan out like Rivulet's R, so `fan` only repeats the line's end.
enum LaunchSplashStroke {
    /// The points are traced on the 772x658 art, top-left origin.
    static let artSize = CGSize(width: 772, height: 658)

    static let line: [CGPoint] = [
        CGPoint(x: 169, y: 543), CGPoint(x: 169, y: 491), CGPoint(x: 169, y: 439), CGPoint(x: 169, y: 383),
        CGPoint(x: 169, y: 331), CGPoint(x: 169, y: 275), CGPoint(x: 169, y: 223), CGPoint(x: 181, y: 173),
        CGPoint(x: 231, y: 176), CGPoint(x: 271, y: 216), CGPoint(x: 308, y: 252), CGPoint(x: 348, y: 292),
        CGPoint(x: 385, y: 328), CGPoint(x: 422, y: 365), CGPoint(x: 462, y: 404), CGPoint(x: 499, y: 440),
        CGPoint(x: 539, y: 480), CGPoint(x: 588, y: 486), CGPoint(x: 603, y: 438), CGPoint(x: 603, y: 386),
        CGPoint(x: 603, y: 330), CGPoint(x: 603, y: 278), CGPoint(x: 603, y: 222), CGPoint(x: 603, y: 170),
        CGPoint(x: 603, y: 115),
    ]
    /// How wide the ribbon is along `line`, in art px, from the point each width starts at: the map
    /// gives each stretch the art within half its width.
    static let widths: [(from: Int, width: CGFloat)] = [(0, 162)]
    /// The down-left fan, reached once the line passes point `fanFrom`.
    static let fan: [CGPoint] = [
        CGPoint(x: 603, y: 170), CGPoint(x: 603, y: 115),
    ]
    static let fanFrom = 23
    static let fanWidth: CGFloat = 142

    /// A dense polyline with its length so far at each point, so a point along it is a plain distance.
    struct Polyline {
        private(set) var points: [CGPoint] = []
        private(set) var lengths: [CGFloat] = []
        var length: CGFloat { lengths.last ?? 0 }

        mutating func append(_ point: CGPoint) {
            let step = points.last.map { hypot(point.x - $0.x, point.y - $0.y) } ?? 0
            points.append(point)
            lengths.append((lengths.last ?? 0) + step)
        }

        func point(at distance: CGFloat) -> CGPoint {
            guard let first = points.first else { return .zero }
            guard distance > 0 else { return first }
            guard distance < length else { return points[points.count - 1] }
            var low = 0, high = lengths.count - 1
            while high - low > 1 {
                let mid = (low + high) / 2
                if lengths[mid] < distance { low = mid } else { high = mid }
            }
            let span = lengths[high] - lengths[low]
            let fraction = span > 0 ? (distance - lengths[low]) / span : 0
            return CGPoint(x: points[low].x + (points[high].x - points[low].x) * fraction,
                           y: points[low].y + (points[high].y - points[low].y) * fraction)
        }

        func path() -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: points)
            return path
        }
    }

    /// `points` (art px) as a smooth Catmull-Rom curve, scaled into `size`, sampled densely. `anchors`
    /// gives the distance along it at which each of `points` lands.
    static func polyline(_ points: [CGPoint], in size: CGSize) -> (Polyline, anchors: [CGFloat]) {
        let p = points.map { CGPoint(x: $0.x / artSize.width * size.width, y: $0.y / artSize.height * size.height) }
        var line = Polyline()
        var anchors: [CGFloat] = [0]
        line.append(p[0])
        for i in 0..<(p.count - 1) {
            let p0 = p[max(i - 1, 0)], p1 = p[i], p2 = p[i + 1], p3 = p[min(i + 2, p.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            for step in 1...20 {
                let t = CGFloat(step) / 20, u = 1 - t
                let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
                line.append(CGPoint(x: a * p1.x + b * c1.x + c * c2.x + d * p2.x,
                                    y: a * p1.y + b * c1.y + c * c2.y + d * p2.y))
            }
            anchors.append(line.length)
        }
        return (line, anchors)
    }
}
