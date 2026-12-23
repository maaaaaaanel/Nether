// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// `DetailTags` on one line where it fits, else the picture above the sound and subtitles.
struct IOSDetailTags: View {
    let tags: DetailTags
    let centered: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(tags.all)
            VStack(alignment: centered ? .center : .leading, spacing: 6) {
                if !tags.picture.isEmpty { row(tags.picture) }
                row(tags.tracks)
            }
        }
        .foregroundStyle(.white.opacity(0.8))
        .lineLimit(1)
    }

    private func row(_ texts: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(texts, id: \.self) { Text(verbatim: $0).plexPill() }
        }
    }
}
