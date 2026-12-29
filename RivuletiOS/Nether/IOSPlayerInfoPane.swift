// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The player's Info sheet for a movie or episode: what Apple TV's Info card shows, with Start from Beginning.
/// Drawn again only when its content changes, for the reason in `IOSPlayerDetailsPane`: the tags follow the tracks and
/// what the engine finds in the file.
struct IOSPlayerInfoPane: View, Equatable {
    struct Content: Equatable {
        var posterURL: URL?
        var title: String
        var subtitle: String?
        /// "15", "Drama", "45 min".
        var facts: [String]
        var tags: DetailTags?
        var summary: String?
    }

    let content: () -> Content
    let startFromBeginning: () -> Void
    @State private var shown: Content?
    @Environment(\.dismiss) private var dismiss

    /// The closures read the same session and player for as long as the sheet is open.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { true }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let shown { page(shown) }
            }
            .navigationTitle("Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
        .presentationDetents([.medium, .large])
        // The tags are drawn for a dark page.
        .preferredColorScheme(.dark)
        .onAppear(perform: refresh)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                refresh()
            }
        }
    }

    private func refresh() {
        let now = content()
        if now != shown { shown = now }
    }

    private func page(_ content: Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                IOSPlexImage(url: content.posterURL)
                    .frame(width: 100, height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: content.title).font(.title3.bold())
                    if let subtitle = content.subtitle, !subtitle.isEmpty {
                        Text(verbatim: subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                    if !content.facts.isEmpty {
                        Text(verbatim: content.facts.joined(separator: " · "))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let tags = content.tags {
                // Always the line that scrolls: the sheet is narrow on an iPad too.
                IOSDetailTags(edition: nil, tags: tags, short: true, margin: 0)
            }
            Button {
                startFromBeginning()
                dismiss()
            } label: {
                Label("Start from Beginning", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            if let summary = content.summary, !summary.isEmpty {
                Text(verbatim: summary).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
