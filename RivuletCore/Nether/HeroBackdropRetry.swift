// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// How long Home waits before it asks again for a hero picture that failed to load. Used on Apple TV, iPad and iPhone.
nonisolated enum HeroBackdropRetry {
    private static let pauses: [Double] = [1, 2, 4, 8, 15, 30, 60]

    /// Seconds to wait after `failures` earlier tries failed in a row; nil gives up, as for a title without a picture.
    static func pause(afterFailures failures: Int) -> Double? {
        pauses.indices.contains(failures) ? pauses[failures] : nil
    }
}
