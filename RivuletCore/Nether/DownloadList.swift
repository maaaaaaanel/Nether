// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// The downloads screen's rows: what is still downloading first, then what is saved. An album is one row.
struct DownloadList {
    struct Entry: Identifiable {
        let id: String
        let title: String
        /// The show and season, or the artist. Only rows without a heading that says so need it.
        let subtitle: String?
        /// One film or episode, or an album's songs in order.
        let records: [DownloadRecord]

        var isAlbum: Bool { records[0].isMusic }
        var isCompleted: Bool { records.allSatisfy { $0.state == .completed } }
        var isRunning: Bool { records.contains { !$0.state.isSettled } }
        var isPaused: Bool { !isRunning && records.contains { $0.state == .pausedByUser } }
        /// Nothing runs or waits to be resumed, and something failed.
        var isFailed: Bool { !isCompleted && !isRunning && !isPaused }

        /// Space used so far.
        var bytes: Int64 { records.reduce(0) { $0 + ($1.state == .completed ? $1.expectedBytes ?? $1.receivedBytes : $1.receivedBytes) } }

        /// 0 to 1. A failed one has no bar.
        var progress: Double? {
            guard !isCompleted, !isFailed else { return nil }
            return records.reduce(0) { $0 + Self.fraction($1) } / Double(records.count)
        }

        var statusText: String {
            let size = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
            if isAlbum {
                let done = records.filter { $0.state == .completed }.count
                if isCompleted { return String(localized: "\(records.count) songs") + " · " + size }
                if isPaused { return String(localized: "Paused") }
                if isRunning { return String(localized: "\(done) of \(records.count) songs") }
                return records.first { if case .failed = $0.state { true } else { false } }?.statusText ?? ""
            }
            // The converted size, such as "720x404", when the server made a smaller file.
            return isCompleted ? [records[0].outputLabel, size].compactMap { $0 }.joined(separator: " · ") : records[0].statusText
        }

        private static func fraction(_ record: DownloadRecord) -> Double {
            if record.state == .completed { return 1 }
            if case .failed = record.state { return 0 }
            if let progress = record.progress { return progress }
            guard let expected = record.expectedBytes, expected > 0 else { return 0 }
            return min(Double(record.receivedBytes) / Double(expected), 1)
        }
    }

    struct Shelf: Identifiable {
        let id: String
        let title: String
        let entries: [Entry]
    }

    /// In the order they were started.
    let unfinished: [Entry]
    /// Movies, each season, then music.
    let saved: [Shelf]

    var isEmpty: Bool { unfinished.isEmpty && saved.isEmpty }

    init(videos: [DownloadRecord], music: [DownloadRecord]) {
        let albums = Dictionary(grouping: music) { "\($0.providerID)|\($0.track?.albumRef?.itemID ?? $0.id)" }
            .map { Self.album(id: $0.key, $0.value) }
            .sorted { Self.isBefore($0.title, $1.title) }
        let videoEntries = videos.map { Self.video($0) }

        unfinished = (videoEntries + albums).filter { !$0.isCompleted }
            .sorted { $0.records[0].createdAt < $1.records[0].createdAt }

        let done = videoEntries.filter { $0.isCompleted }
        let movies = done.filter { $0.records[0].item.kind != .episode }.sorted { Self.isBefore($0.title, $1.title) }
        let episodes = Dictionary(grouping: done.filter { $0.records[0].item.kind == .episode }) { entry in
            let record = entry.records[0]
            return "\(record.providerID)|\(record.item.grandparentRef?.itemID ?? record.item.seriesTitle ?? "")|\(record.item.seasonNumber ?? 0)"
        }
        let seasons = episodes.map { id, entries in
            Shelf(id: id, title: entries[0].subtitle ?? entries[0].title,
                  entries: entries.sorted { ($0.records[0].item.episodeNumber ?? 0) < ($1.records[0].item.episodeNumber ?? 0) })
        }
        .sorted { lhs, rhs in
            let (left, right) = (lhs.entries[0].records[0].item, rhs.entries[0].records[0].item)
            let order = (left.seriesTitle ?? "").localizedStandardCompare(right.seriesTitle ?? "")
            return order == .orderedSame ? (left.seasonNumber ?? 0) < (right.seasonNumber ?? 0) : order == .orderedAscending
        }
        var shelves = [Shelf(id: "movies", title: String(localized: "Movies"), entries: movies)]
        shelves += seasons
        shelves.append(Shelf(id: "music", title: String(localized: "Music"), entries: albums.filter { $0.isCompleted }))
        saved = shelves.filter { !$0.entries.isEmpty }
    }

    private static func isBefore(_ lhs: String, _ rhs: String) -> Bool {
        lhs.localizedStandardCompare(rhs) == .orderedAscending
    }

    private static func video(_ record: DownloadRecord) -> Entry {
        let item = record.item
        guard item.kind == .episode else { return Entry(id: record.id, title: item.displayTitle, subtitle: nil, records: [record]) }
        let number = item.episodeNumber.map { String(localized: "E\($0)") }
        let season = item.seasonNumber.map { $0 == 0 ? String(localized: "Specials") : String(localized: "Season \($0)") }
        let show = [item.seriesTitle, season].compactMap { $0 }.joined(separator: " · ")
        return Entry(id: record.id, title: [number, item.displayTitle].compactMap { $0 }.joined(separator: " · "),
                     subtitle: show.isEmpty ? nil : show, records: [record])
    }

    private static func album(id: String, _ records: [DownloadRecord]) -> Entry {
        let songs = records.sorted {
            ($0.track?.discNumber ?? 0, $0.track?.trackNumber ?? 0) < ($1.track?.discNumber ?? 0, $1.track?.trackNumber ?? 0)
        }
        let first = songs[0].track
        return Entry(id: id, title: first?.albumTitle ?? first?.title ?? "", subtitle: first?.artistName, records: songs)
    }
}

extension DownloadCenter {
    func pause(_ entry: DownloadList.Entry) { entry.records.forEach { pause(recordID: $0.id) } }
    func resume(_ entry: DownloadList.Entry) { entry.records.forEach { resume(recordID: $0.id) } }
    func retry(_ entry: DownloadList.Entry) { entry.records.forEach { retry(recordID: $0.id) } }
    func delete(_ entry: DownloadList.Entry) { entry.records.forEach { delete(recordID: $0.id) } }
}
