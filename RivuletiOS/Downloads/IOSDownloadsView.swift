// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Nether: the downloads screen, the same one in Settings > Downloads and in the library. What is downloading with its
/// progress, then what is saved with its size. Renders from local records only, so it works with no server at all.
struct IOSDownloadsView: View {
    var showsAccount = false
    @EnvironmentObject private var downloads: DownloadCenter
    @Environment(\.playDownload) private var playDownload

    var body: some View {
        let list = DownloadList(videos: downloads.visibleRecords, music: downloads.visibleMusicRecords)
        List {
            Section {
                NavigationLink {
                    IOSDownloadSettingsView()
                } label: {
                    LabeledContent {
                        Text(verbatim: ByteCountFormatter.string(fromByteCount: downloads.storageUsed, countStyle: .file))
                    } label: {
                        Label("Quality and Storage", systemImage: "gearshape")
                    }
                }
            }
            if !list.unfinished.isEmpty {
                Section("Downloading") {
                    ForEach(list.unfinished) { row($0, showsSubtitle: true) }
                }
            }
            ForEach(list.saved) { shelf in
                Section(shelf.title) {
                    ForEach(shelf.entries) { row($0, showsSubtitle: $0.isAlbum) }
                }
            }
            if list.isEmpty {
                ContentUnavailableView(
                    "No Downloads",
                    systemImage: "arrow.down.circle",
                    description: Text("What you download appears here, ready to use offline.")
                )
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Downloads")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if showsAccount { IOSAccountToolbarItem() }
        }
    }

    private func row(_ entry: DownloadList.Entry, showsSubtitle: Bool) -> some View {
        HStack(spacing: 8) {
            Button { tapped(entry) } label: {
                IOSDownloadRow(entry: entry, showsSubtitle: showsSubtitle)
            }
            .buttonStyle(.plain)
            Menu {
                menu(entry)
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("More")
        }
        .swipeActions {
            deleteButton(entry)
            if entry.isPaused {
                Button("Resume", systemImage: "play.fill") { downloads.resume(entry) }.tint(.blue)
            } else if entry.isRunning {
                Button("Pause", systemImage: "pause.fill") { downloads.pause(entry) }.tint(.orange)
            }
        }
    }

    @ViewBuilder
    private func menu(_ entry: DownloadList.Entry) -> some View {
        if entry.isCompleted {
            Button("Play", systemImage: "play.fill") { play(entry) }
        } else if entry.isRunning {
            Button("Pause", systemImage: "pause.fill") { downloads.pause(entry) }
        } else if entry.isPaused {
            Button("Resume", systemImage: "play.fill") { downloads.resume(entry) }
        } else {
            Button("Retry Download", systemImage: "arrow.clockwise") { downloads.retry(entry) }
        }
        deleteButton(entry)
    }

    private func deleteButton(_ entry: DownloadList.Entry) -> some View {
        Button(entry.isRunning ? "Cancel Download" : "Delete", systemImage: "trash", role: .destructive) {
            downloads.delete(entry)
        }
    }

    private func tapped(_ entry: DownloadList.Entry) {
        if entry.isCompleted { play(entry) } else if entry.isPaused { downloads.resume(entry) } else if entry.isFailed { downloads.retry(entry) }
    }

    private func play(_ entry: DownloadList.Entry) {
        if entry.isAlbum {
            // The queue plays a saved song from its file; these copies carry the saved cover.
            let songs = Dictionary(downloads.downloadedMusic.tracks.map { ($0.ref, $0) }, uniquingKeysWith: { first, _ in first })
            MusicActions.play(tracks: entry.records.compactMap { $0.track.flatMap { songs[$0.ref] } })
        } else {
            // By record: its ratingKey may name another item on the current server.
            playDownload(entry.records[0])
        }
    }
}

private struct IOSDownloadRow: View {
    let entry: DownloadList.Entry
    let showsSubtitle: Bool
    @EnvironmentObject private var plex: PlexSession

    /// The saved poster; failing that, a Plex server's art by path, or another server's own image URL.
    private var posterURL: URL? {
        let record = entry.records.first { $0.posterFileName != nil } ?? entry.records[0]
        return record.posterFileName.map { DownloadTransfer.directory.appending(path: $0) }
            ?? (record.isPlex ? plex.artworkURL(for: record.metadata, kind: .poster, width: 180, height: 270) : record.item.artwork.poster)
    }

    var body: some View {
        HStack(spacing: 14) {
            IOSPlexImage(url: posterURL)
                .frame(width: 56, height: entry.isAlbum ? 56 : 84)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: entry.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)
                if showsSubtitle, let subtitle = entry.subtitle {
                    Text(verbatim: subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                HStack {
                    Text(verbatim: entry.statusText)
                        .foregroundStyle(entry.isFailed ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                        .lineLimit(3)
                    Spacer(minLength: 8)
                    if let progress = entry.progress {
                        Text(verbatim: "\(Int(progress * 100))%").foregroundStyle(.secondary)
                    }
                }
                .font(.subheadline.monospacedDigit())
                if let progress = entry.progress {
                    ProgressView(value: progress)
                }
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(entry.isCompleted ? "Plays"
            : entry.isFailed ? "Retries the download" : entry.isPaused ? "Resumes the download" : "")
    }
}

// MARK: - Detail button

/// The detail page's download circle: Download, a progress ring, or a filled arrow with Play and Remove.
struct IOSDownloadButton: View {
    let item: MediaItem
    @EnvironmentObject private var downloads: DownloadCenter
    @EnvironmentObject private var plex: PlexSession
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.plexActions) private var actions

    var body: some View {
        if let record = downloads.record(for: item.ref) {
            Menu {
                Section(record.statusText) {
                    switch record.state {
                    case .completed:
                        Button("Play", systemImage: "play.fill") { actions.play(item) }
                    case .failed:
                        Button("Retry Download", systemImage: "arrow.clockwise") { downloads.retry(recordID: record.id) }
                    default:
                        EmptyView()
                    }
                    Button(record.state.isSettled ? "Remove Download" : "Cancel Download",
                           systemImage: "trash", role: .destructive) {
                        downloads.delete(recordID: record.id)
                    }
                }
            } label: {
                icon(record).frame(width: 22, height: 22)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Download")
            .accessibilityValue([record.statusText, record.percentText].compactMap { $0 }.joined(separator: ", "))
        } else {
            Button { actions.download(item) } label: {
                Image(systemName: "arrow.down").frame(width: 22, height: 22)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .disabled(!browse.canDownload(item))
            .accessibilityLabel("Download")
        }
    }

    @ViewBuilder
    private func icon(_ record: DownloadRecord) -> some View {
        switch record.state {
        case .completed:
            // Not a checkmark: the watchlist button beside it uses one.
            Image(systemName: "arrow.down.circle.fill")
        case .failed:
            Image(systemName: "exclamationmark")
        default:
            // The App Store's ring: track, filled arc, stop square.
            ZStack {
                Circle().stroke(.secondary.opacity(0.4), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: record.progress ?? 0)
                    .stroke(.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                RoundedRectangle(cornerRadius: 1.5).frame(width: 7, height: 7)
            }
            .frame(width: 19, height: 19)
            .animation(.easeOut(duration: 0.3), value: record.progress)
        }
    }
}
