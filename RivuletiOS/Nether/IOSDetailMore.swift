// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// What More opens at the top of a title's page, as in Apple's TV app: the genres under the title, the whole description,
/// the page's facts and tags, then the information columns under each other.
struct IOSDetailMoreSheet<Facts: View, Tags: View>: View {
    /// What the description is about: the page's title, or on a show's page the episode Play starts. The release date and
    /// length below are its own.
    let subject: MediaItem
    let title: String
    let text: AttributedString
    /// With what the title's show knows, as in the page's own columns.
    let detail: MediaItemDetail?
    let source: MediaSource?
    @ViewBuilder let facts: () -> Facts
    /// Not padded: on an iPhone they scroll to the edges.
    @ViewBuilder let tags: () -> Tags
    @Environment(\.dismiss) private var dismiss

    private var genres: String? {
        (detail?.genres.nilIfEmpty ?? subject.genres)?.prefix(3).joined(separator: ", ")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(text).font(.body).textSelection(.enabled).padding(.horizontal, IOSShelfGeometry.besideTitle)
                    facts().padding(.horizontal, IOSShelfGeometry.besideTitle)
                    tags()
                    IOSDetailInformation(item: subject, detail: detail, source: source, isNarrow: true)
                        .padding(.horizontal, IOSShelfGeometry.besideTitle)
                        .padding(.top, 14)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 20)
            }
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(verbatim: title).font(.headline)
                        if let genres, !genres.isEmpty { Text(verbatim: genres).font(.subheadline).foregroundStyle(.secondary) }
                    }
                    .lineLimit(1)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }
}
