// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Nether: when the next episode is offered and how its countdown runs, by the rules of the Apple TV player.
struct UpNextCard: Equatable {
    /// The playhead is in the part of the title where the next one is offered.
    private(set) var isOpen = false
    /// Closed by the viewer. Holds until the playhead goes well back.
    private(set) var isDismissed = false
    /// Seconds left before the next one starts by itself; nil when it waits.
    private(set) var remaining: Int?
    /// What `remaining` started at.
    private(set) var total = 0

    var isShown: Bool { isOpen && !isDismissed }

    /// Where the card opens: at the end credits, or one countdown before the end, so the next title starts as this one
    /// ends. The second is for a title without a credits marker, for credits set to play out, and for a player nobody
    /// is looking at. Nil for a very short title, which offers it only once it has ended.
    static func opening(duration: TimeInterval, creditsStart: TimeInterval?, opensAtCredits: Bool,
                        countdown: Int) -> TimeInterval? {
        guard duration > 60 else { return nil }
        if opensAtCredits, let creditsStart { return creditsStart }
        return max(duration - TimeInterval(countdown), duration * 0.85)
    }

    /// Follows the playhead. `countdown` 0 leaves the card waiting for a tap.
    mutating func follow(_ time: TimeInterval, opening: TimeInterval?, ended: Bool, countdown: Int) {
        if ended || opening.map({ time >= $0 }) == true {
            guard !isOpen else { return }
            isOpen = true
            guard !isDismissed, countdown > 0 else { return }
            remaining = countdown
            total = countdown
        } else {
            isOpen = false
            remaining = nil
            if time < (opening ?? .infinity) - 10 { isDismissed = false }
        }
    }

    /// One second of the countdown. True when it has run out.
    mutating func countDown() -> Bool {
        guard let left = remaining else { return false }
        remaining = left > 1 ? left - 1 : nil
        return left <= 1
    }

    mutating func dismiss() {
        isDismissed = true
        remaining = nil
    }
}
