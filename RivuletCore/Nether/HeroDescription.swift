// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The text under a title at the top of Home: its tagline, or else its description. The label shows as many lines as
/// it has room for and ends in "…". It is never cut at a full stop: "Dr. Grace wakes up" came out as "Dr.".
nonisolated enum HeroDescription {
    static func text(tagline: String?, summary: String?) -> String? {
        for text in [tagline, summary] {
            let line = (text ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if !line.isEmpty { return line }
        }
        return nil
    }
}
