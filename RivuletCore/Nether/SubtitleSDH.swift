// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Which subtitles are for the deaf and hard of hearing. Files have a mark for it that servers and the engine read, but many
/// say it only in the track's title. The server's list and the player's must both use this: a pick is saved by comparing them.
nonisolated enum SubtitleSDH {
    static func isSDH(marked: Bool, titles: String?...) -> Bool {
        marked || titles.contains { $0.map(isNamed) ?? false }
    }

    /// "SDH", "English (SDH)", "Hearing Impaired". "Non-SDH" says the opposite.
    static func isNamed(_ title: String) -> Bool {
        let pattern = #"(?<![\p{L}\p{N}])(?<!non[- ])SDH(?![\p{L}\p{N}])|hearing[- ]impaired|hard[- ]of[- ]hearing"#
        return title.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}

nonisolated extension PlexStream {
    var isSDH: Bool {
        isSubtitle && SubtitleSDH.isSDH(marked: hearingImpaired ?? false, titles: title, displayTitle, extendedDisplayTitle)
    }
}
