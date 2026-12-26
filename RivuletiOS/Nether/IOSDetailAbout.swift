// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The About row: what the title is about, every score it has, and what critics wrote.
struct IOSAboutRow: View {
    let item: MediaItem
    let detail: MediaItemDetail?
    @State private var width: CGFloat = 0
    @State private var opened: Opened?

    private struct Opened: Identifiable {
        let title: String
        let subtitle: String?
        let text: String
        var id: String { title + text }
    }

    private var genres: String? { (detail?.genres.nilIfEmpty ?? item.genres)?.joined(separator: ", ") }

    var body: some View {
        let ratings = detail?.ratings ?? [], reviews = detail?.reviews ?? []
        let overview = item.overview ?? ""
        if !overview.isEmpty || !ratings.isEmpty || !reviews.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                IOSPlexShelfHeader(title: String(localized: "About")).padding(.horizontal, IOSShelfGeometry.leading)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 10) {
                        if !overview.isEmpty {
                            Button { opened = Opened(title: item.showTitle, subtitle: genres, text: overview) } label: {
                                synopsis(overview).frame(width: min(max(0, width - 2 * IOSShelfGeometry.leading) * 0.94, 400))
                            }
                            .buttonStyle(.plain)
                        }
                        if !ratings.isEmpty { scores(ratings).frame(width: 240) }
                        ForEach(reviews, id: \.self) { review in
                            Button { opened = Opened(title: review.byline ?? String(localized: "Critic Reviews"), subtitle: nil, text: review.excerpt) } label: {
                                critic(review).frame(width: 280)
                            }
                            .buttonStyle(.plain)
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
            .sheet(item: $opened) { IOSTextSheet(title: $0.title, subtitle: $0.subtitle, text: $0.text) }
        }
    }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(alignment: .leading, spacing: 8, content: content)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 130, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.11), in: shape)
            .contentShape(shape)
            .tileHover(cornerRadius: 14)
    }

    private func synopsis(_ overview: String) -> some View {
        card {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.showTitle).font(.headline).lineLimit(1)
                if let genres, !genres.isEmpty {
                    Text(verbatim: genres).textCase(.uppercase).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            if let tagline = detail?.tagline, !tagline.isEmpty {
                Text(verbatim: tagline).font(.subheadline.italic()).foregroundStyle(.secondary).lineLimit(2)
            }
            Text(verbatim: overview).font(.subheadline).foregroundStyle(.secondary).lineLimit(5).multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func scores(_ ratings: [MediaRating]) -> some View {
        card {
            Text("Ratings").font(.headline)
            ForEach(ratings, id: \.source) { rating in
                HStack(spacing: 8) {
                    Text(verbatim: rating.name).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Text(verbatim: [rating.emoji, rating.badgeText + (rating.scale ?? "")].compactMap { $0 }.joined(separator: " "))
                        .fontWeight(.semibold)
                        .fixedSize()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Server text, shown as it is.
    private func critic(_ review: CriticReview) -> some View {
        card {
            HStack(spacing: 6) {
                if let verdict = review.verdict {
                    Text(verbatim: verdict == .fresh ? "🍅" : "🤢").accessibilityLabel(Text(verbatim: verdict.label))
                }
                Text(verbatim: review.byline ?? "").font(.subheadline.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading)
            }
            Text(verbatim: review.excerpt).font(.subheadline).foregroundStyle(.secondary).lineLimit(5).multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
    }
}

/// What the title is and what its file holds, in three parts: side by side on an iPad, under each other on an iPhone.
struct IOSDetailInformation: View {
    let item: MediaItem
    let detail: MediaItemDetail?
    /// The file the page's tags are about.
    let source: MediaSource?
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// With iPhone Duo's fold down its middle, two columns instead of three so none sits on it.
    @State private var crossesFold = false

    private typealias Row = (label: String, value: String)

    private func language(_ code: String?) -> String? {
        code.flatMap { $0.isEmpty ? nil : LanguageLabel.display($0) }
    }

    private func rows(_ all: [(String, String?)]) -> [Row] {
        all.compactMap { label, value in
            guard let value, !value.isEmpty else { return nil }
            return (label, value)
        }
    }

    private var information: [Row] {
        rows([
            (String(localized: "Studio"), detail?.studios.joined(separator: ", ")),
            (String(localized: "Released"), item.releaseText),
            (String(localized: "Runtime"), item.runtimeText),
            (String(localized: "Genre"), (detail?.genres.nilIfEmpty ?? item.genres)?.joined(separator: ", ")),
            (String(localized: "Rated"), detail?.contentRating ?? item.contentRating),
            (String(localized: "Region of Origin"), detail?.regionOfOrigin),
            (String(localized: "Video"), source?.videoText),
            (String(localized: "Aspect Ratio"), source?.aspectRatioLabel)
        ])
    }

    private var languages: [Row] {
        rows([
            (String(localized: "Original Audio"), language(source?.audioTracks.first?.language)),
            (String(localized: "Audio"), AudioLanguageSummary.text(source?.audioTracks ?? [], name: { LanguageLabel.display($0) })),
            (String(localized: "Subtitles"), source?.subtitleLanguagesText(name: language))
        ])
    }

    var body: some View {
        let columns = sizeClass != .regular ? 1 : crossesFold ? 2 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 24, alignment: .topLeading), count: columns),
                  alignment: .leading, spacing: 28) {
            part("Information", information) { row in
                Text(verbatim: row.label).font(.subheadline)
            }
            part("Languages", languages) { row in
                Text(verbatim: row.label).font(.subheadline)
            }
            // Subtitles for the deaf and audio description, when the file has them.
            part("Accessibility", (source?.accessibilityRows ?? []).map { (label: $0.0, value: $0.1) }) { row in
                Text(verbatim: row.label).plexPill()
            }
        }
        .onGeometryChange(for: Bool.self) { $0.duoFoldDividesMiddle() } action: { crossesFold = $0 }
    }

    @ViewBuilder
    private func part(_ title: LocalizedStringKey, _ rows: [Row], label: @escaping (Row) -> some View) -> some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                ForEach(rows, id: \.label) { row in
                    VStack(alignment: .leading, spacing: 2) {
                        label(row)
                        Text(verbatim: row.value).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}
