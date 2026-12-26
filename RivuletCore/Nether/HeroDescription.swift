// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The text under a title at the top of Home: its description. Never the tagline, which servers often have only in
/// English. The label shows as many lines as it has room for and ends in "…". It is never cut at a full stop:
/// "Dr. Grace wakes up" came out as "Dr.".
nonisolated enum HeroDescription {
    static func text(_ summary: String?) -> String? {
        let line = (summary ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return line.isEmpty ? nil : line
    }
}
