// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// `DetailTags` on one line where it fits, else the picture above the sound and subtitles. The movie's edition
/// comes first, as it is named in Plex.
struct IOSDetailTags: View {
    let edition: String?
    let tags: DetailTags?
    let centered: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(picture + tracks)
            VStack(alignment: centered ? .center : .leading, spacing: 6) {
                if !picture.isEmpty { row(picture) }
                if !tracks.isEmpty { row(tracks) }
            }
        }
        .foregroundStyle(.white.opacity(0.8))
        .lineLimit(1)
    }

    private var picture: [String] { [edition].compactMap { $0 } + (tags?.picture ?? []) }
    private var tracks: [String] { tags?.tracks ?? [] }

    private func row(_ texts: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(texts, id: \.self) { Text(verbatim: $0).plexPill() }
        }
    }
}
