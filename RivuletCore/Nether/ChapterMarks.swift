// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Where the player's progress bar is cut so each chapter reads as its own section.
enum ChapterMarks {
    nonisolated static let key = "showChapterMarks"

    /// Chapter starts as fractions of the title. None when switched off, or for a file with a single chapter.
    static func cuts(_ chapters: [PlexChapter], duration: TimeInterval) -> [Double] {
        guard duration > 0, SettingsStore.bool(key, default: true) else { return [] }
        return chapters.compactMap { $0.startTimeOffset.map { Double($0) / 1000 / duration } }
            .filter { $0 > 0.002 && $0 < 0.998 }
            .sorted()
    }
}
