// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Observation
import SwiftUI

/// The files a title's page can play: its own, and its copies in other libraries and on other servers.
/// What is known stays on screen while it is read again, so the page doesn't jump.
@MainActor @Observable
final class IOSDetailVersions {
    /// The movie or episode the versions belong to; on a show's page, the episode Play starts.
    private(set) var subject: MediaItemDetail?
    private(set) var isFinding = false
    /// The file of a show's Play episode, for the tags. A show has none of its own.
    private(set) var episodeSource: MediaSource?
    private var copies: [VersionPicker.Copy] = []

    /// The server holds the versions back until it is asked (AIOStreams).
    var canFind: Bool { subject?.versionLoader != nil }
    var options: [VersionPicker.Option] {
        subject.map { canFind ? [] : VersionPicker.options(for: $0, copies: copies) } ?? []
    }
    var cards: [VersionCard] {
        subject.map { canFind ? [] : VersionCard.all(for: $0, copies: copies) } ?? []
    }

    /// The title's own files first, then the other libraries' and servers' copies.
    func load(_ detail: MediaItemDetail?, playTarget: MediaItem?, libraries: [MediaLibrary]) async {
        guard let detail else { return }
        let found = await TitleCopies.subject(of: detail, playTarget: playTarget)
        guard !Task.isCancelled else { return }
        if found?.item.ref != subject?.item.ref { copies = [] }
        subject = found
        if detail.item.kind == .show || detail.item.kind == .season, let source = found?.primarySource { episodeSource = source }
        guard let found else { return }
        let servers = TitleCopies.servers(for: detail.item, libraries: libraries)
        guard !servers.isEmpty else { return }
        let others = await TitleCopies.versions(of: found, on: servers)
        guard !Task.isCancelled else { return }
        copies = others.copies
    }

    func find() {
        guard let subject, !isFinding else { return }
        isFinding = true
        Task {
            let loaded = await VersionPicker.loadVersions(of: subject)
            isFinding = false
            if let loaded, self.subject?.item.ref == subject.item.ref { self.subject = loaded }
        }
    }
}

/// The Versions row under the top of a movie's or episode's page. Without a choice there is no row.
struct IOSVersionsRow: View {
    let versions: IOSDetailVersions
    @Environment(\.plexActions) private var actions
    @State private var width: CGFloat = 0

    private static let gap: CGFloat = 10

    /// Three across on an iPad, one and the start of the next on an iPhone.
    private var cardWidth: CGFloat {
        let content = width - 2 * IOSShelfGeometry.leading
        return width >= 700 ? (content - 2 * Self.gap) / 3 : min(content * 0.82, 360)
    }

    var body: some View {
        let cards = versions.cards
        if versions.canFind || !cards.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                IOSPlexShelfHeader(title: String(localized: "Versions")).padding(.horizontal, IOSShelfGeometry.leading)
                ScrollView(.horizontal) {
                    HStack(spacing: Self.gap) {
                        if versions.canFind {
                            Button { versions.find() } label: {
                                IOSVersionCard(symbol: "magnifyingglass", isBusy: versions.isFinding, isDefault: false,
                                               text: .init(title: String(localized: "Find Versions"), details: []))
                                    .frame(width: cardWidth)
                            }
                            .buttonStyle(.plain)
                            .disabled(versions.isFinding)
                        }
                        ForEach(cards) { card in
                            Button { if let subject = versions.subject { actions.play(card.option, shown: subject.item) } } label: {
                                IOSVersionCard(symbol: card.isDefault ? "checkmark" : "play.fill", isDefault: card.isDefault,
                                               text: card.text(withResolution: true))
                                    .frame(width: cardWidth)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Plays this version")
                        }
                    }
                    // Every card as tall as the tallest.
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollTargetLayout()
                }
                .contentMargins(.horizontal, IOSShelfGeometry.leading, for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        }
    }
}

private struct IOSVersionCard: View {
    let symbol: String
    var isBusy = false
    let isDefault: Bool
    let text: VersionCard.Text

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        HStack(spacing: 12) {
            Group {
                if isBusy { ProgressView() } else { Image(systemName: symbol).font(.headline) }
            }
            .frame(width: 44, height: 44)
            .background(.white.opacity(0.14), in: .rect(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(verbatim: text.title).font(.subheadline.weight(.semibold))
                    if isDefault {
                        HStack(spacing: 4) {
                            Text(verbatim: "·")
                            Text("Plays by default")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .layoutPriority(-1)
                    }
                }
                ForEach(text.details, id: \.self) { Text(verbatim: $0).font(.caption).foregroundStyle(.secondary) }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxHeight: .infinity)
        .background(.white.opacity(0.11), in: shape)
        .overlay { if isDefault { shape.strokeBorder(.white.opacity(0.6), lineWidth: 1) } }
        .contentShape(shape)
        .tileHover(cornerRadius: 14)
        .accessibilityElement(children: .combine)
    }
}

/// A show's versions, in the page's "…" menu: they are those of the episode Play starts.
struct IOSVersionSubmenu: View {
    let versions: IOSDetailVersions

    var body: some View {
        if versions.canFind {
            Button("Find Versions", systemImage: "square.stack.3d.up") { versions.find() }.disabled(versions.isFinding)
        } else if let subject = versions.subject, !versions.options.isEmpty {
            Menu("Versions", systemImage: "square.stack.3d.up") {
                IOSVersionItems(options: versions.options, subject: subject.item)
            }
        }
    }
}
