// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

nonisolated enum ReleaseText {
    /// "Released" on a movie's or show's page, the same on every device: the full date, or the year when the server has no more.
    static func text(date: String?, year: Int?) -> String? {
        date.flatMap(longDate) ?? year.map(String.init)
    }

    /// The server's day ("2020-01-31", or with a time after it) in long form. Read and written in the same time zone, so it
    /// can't turn into the day before.
    private static func longDate(_ day: String) -> String? {
        let parse = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day().dateSeparator(.dash)
        guard let date = try? Date(String(day.prefix(10)), strategy: parse) else { return nil }
        var long = Date.FormatStyle(date: .long, time: .omitted)
        long.timeZone = .gmt
        return date.formatted(long)
    }
}

nonisolated extension MediaItem {
    var releaseText: String? { ReleaseText.text(date: releaseDate, year: year) }
}
