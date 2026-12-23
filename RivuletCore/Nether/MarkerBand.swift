// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import CoreGraphics

/// An intro, credits or commercial stretch, tinted on the progress bar. The colors are the same on every device.
struct MarkerBand {
    let start: Double
    let end: Double
    let color: CGColor

    static func bands(_ markers: [PlexMarker], duration: Double) -> [MarkerBand] {
        guard duration > 0 else { return [] }
        return markers.compactMap { marker in
            let start = max(0, marker.startTimeSeconds), end = min(duration, marker.endTimeSeconds)
            return end > start ? MarkerBand(start: start, end: end, color: color(for: marker)) : nil
        }
    }

    static func color(for marker: PlexMarker) -> CGColor {
        if marker.isIntro {
            CGColor(srgbRed: 0.58, green: 0.72, blue: 1.0, alpha: 0.5)
        } else if marker.isCredits {
            CGColor(srgbRed: 0.78, green: 0.66, blue: 1.0, alpha: 0.5)
        } else {
            CGColor(srgbRed: 1.0, green: 0.86, blue: 0.52, alpha: 0.5)
        }
    }
}
