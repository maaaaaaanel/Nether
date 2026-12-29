// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The player's subtitle delay, in seconds, kept for each title and channel. Apple TV reads it through
/// `SubtitleAdjustments`, iPhone and iPad directly. A cue shows when the video is at its own time plus the delay.
enum SubtitleDelay {
    /// One stepper press.
    static let step: Double = 0.1
    /// Largest delay either way. The engine keeps image subtitles this far behind and ahead.
    static let maximum: Double = 15

    private static let mapKey = "subtitleDelayByMedia"

    static func key(ratingKey: String?) -> String { "plex:\(ratingKey ?? "unknown")" }
    static func key(channelID: String) -> String { "live:\(channelID)" }

    /// 0 when never adjusted.
    static func saved(forKey key: String) -> Double {
        let map = UserDefaults.standard.dictionary(forKey: mapKey) as? [String: Double]
        return min(max(map?[key] ?? 0, -maximum), maximum)
    }

    /// 0 removes the entry, so the map only holds what was adjusted.
    static func save(_ value: Double, forKey key: String) {
        var map = (UserDefaults.standard.dictionary(forKey: mapKey) as? [String: Double]) ?? [:]
        if abs(value) < step / 2 {
            map.removeValue(forKey: key)
        } else {
            map[key] = value
        }
        UserDefaults.standard.set(map, forKey: mapKey)
    }

    /// One decimal, so repeated steps can't drift (0.30000000000000004), within the limits.
    static func rounded(_ value: Double) -> Double {
        min(max((value * 10).rounded() / 10, -maximum), maximum)
    }

    /// "0.0s", "+0.3s", "-1.2s".
    static func formatted(_ value: Double) -> String {
        if abs(value) < step / 2 { return "0.0s" }
        return String(format: "%+.1fs", value)
    }
}
