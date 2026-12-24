// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Nether: how long an automatic skip of an intro, recap or commercial waits, so there is time to stop it.
enum SkipCountdown: Int, CaseIterable, CustomStringConvertible {
    case none = 0
    case threeSeconds = 3
    case fiveSeconds = 5
    case tenSeconds = 10

    static let storageKey = "skipCountdown"

    /// 5 seconds when unset, as Rivulet's Apple TV player always had.
    static var current: SkipCountdown {
        (UserDefaults.standard.object(forKey: storageKey) as? Int).flatMap(SkipCountdown.init(rawValue:)) ?? .fiveSeconds
    }

    var description: String {
        self == .none ? String(localized: "None") : String(localized: "\(rawValue) seconds")
    }
}
