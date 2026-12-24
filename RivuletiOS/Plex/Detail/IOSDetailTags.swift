// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// `DetailTags` on one line where it fits, else the picture above the sound and subtitles. The movie's edition
/// comes first, as it is named in Plex. As on Apple TV, the picture and the edition are filled, the rest outlined.
struct IOSDetailTags: View {
    let edition: String?
    let tags: DetailTags?
    let centered: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                if !picture.isEmpty { row(picture, filled: true) }
                if !tracks.isEmpty { row(tracks, filled: false) }
            }
            VStack(alignment: centered ? .center : .leading, spacing: 6) {
                if !picture.isEmpty { row(picture, filled: true) }
                if !tracks.isEmpty { row(tracks, filled: false) }
            }
        }
        .lineLimit(1)
    }

    private var picture: [String] { [edition].compactMap { $0 } + (tags?.picture ?? []) }
    private var tracks: [String] { tags?.tracks ?? [] }

    private func row(_ texts: [String], filled: Bool) -> some View {
        HStack(spacing: 6) {
            ForEach(texts, id: \.self) { tag($0, filled: filled) }
        }
    }

    @ViewBuilder private func tag(_ text: String, filled: Bool) -> some View {
        if filled {
            Text(verbatim: text)
                .font(.caption.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.white.opacity(0.8), in: .rect(cornerRadius: 4))
        } else {
            Text(verbatim: text).plexPill().foregroundStyle(.white.opacity(0.8))
        }
    }
}
