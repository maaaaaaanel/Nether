// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation
import Synchronization

/// The audio and subtitle a Jellyfin or Emby title plays, as the server's own stream numbers. Those servers have no request
/// that saves a pick: they remember the numbers in the playback reports, and forget the pick when a report has none.
nonisolated enum ReportedTracks {
    nonisolated struct Tracks: Equatable, Sendable {
        var audio: Int?
        /// -1 is off.
        var subtitle: Int?
        /// A pick no report has carried yet.
        var isUnsent = false
    }

    private static let playing = Mutex<[String: Tracks]>([:])

    static func key(_ item: MediaItemRef, source: String?) -> String {
        "\(item.providerID)/\(item.itemID)/\(source ?? "")"
    }

    /// A stream opened: the numbers it was asked for, else the server's own choice. A pick not reported yet stays.
    static func opened(_ key: String, audio: Int?, subtitle: Int?, defaultAudio: Int?, defaultSubtitle: Int?) {
        playing.withLock { playing in
            let waiting = playing[key].flatMap { $0.isUnsent ? $0 : nil }
            playing[key] = Tracks(audio: audio ?? waiting?.audio ?? defaultAudio,
                                  subtitle: subtitle ?? waiting?.subtitle ?? defaultSubtitle ?? -1,
                                  isUnsent: waiting != nil)
        }
    }

    static func picked(_ key: String, audio: Int) {
        playing.withLock { $0[key, default: Tracks()].audio = audio; $0[key]?.isUnsent = true }
    }

    static func picked(_ key: String, subtitle: Int) {
        playing.withLock { $0[key, default: Tracks()].subtitle = subtitle; $0[key]?.isUnsent = true }
    }

    /// What a report carries: nothing while the app picks tracks by its own rules.
    static func current(_ key: String?) -> Tracks? {
        guard let key, ServerTracks.follows else { return nil }
        return playing.withLock { $0[key] }
    }

    /// The server took a report with these tracks. A pick made since then still waits.
    static func sent(_ key: String?, _ tracks: Tracks?) {
        guard let key, let tracks, tracks.isUnsent else { return }
        playing.withLock { if $0[key] == tracks { $0[key]?.isUnsent = false } }
    }
}
