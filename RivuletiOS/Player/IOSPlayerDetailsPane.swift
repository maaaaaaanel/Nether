// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import SwiftUI

/// The player's Details sheet: the media facts, then the engine's live stats, read again each
/// second so the HDR and Dolby Vision rows settle while it is open.
///
/// Nether: drawn only when a row changes. The player's screen is drawn again on every tick of its clock, and took this
/// sheet with it: a `List` rebuilt many times a second under the finger. Plain rows instead of a `List`, because they
/// change height and come and go while the page scrolls, which a collection view can fail on.
struct IOSPlayerDetailsPane: View, Equatable {
    let sections: () -> [PlaybackDetails.Section]
    @State private var shown: [PlaybackDetails.Section] = []
    @Environment(\.dismiss) private var dismiss

    /// The closure reads the same session and player for as long as the sheet is open.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { true }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(shown, id: \.title) { IOSPlayerDetailsSection(section: $0) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear(perform: refresh)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                refresh()
            }
        }
    }

    private func refresh() {
        let now = sections()
        if now != shown { shown = now }
    }
}

/// One group of rows, as an inset list draws it.
private struct IOSPlayerDetailsSection: View {
    let section: PlaybackDetails.Section

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: section.title)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(section.rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().padding(.leading, 16) }
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        if let label = row.label {
                            Text(verbatim: label)
                            Spacer(minLength: 0)
                            Text(verbatim: row.value)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        } else {
                            Text(verbatim: row.value)
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .accessibilityElement(children: .combine)
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20, style: .continuous))
        }
    }
}
