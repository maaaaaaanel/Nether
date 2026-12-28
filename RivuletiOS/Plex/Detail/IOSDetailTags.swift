// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// `DetailTags`. The movie's edition comes first, as it is named in Plex. As on Apple TV, the picture and the edition are
/// filled, the rest outlined. On an iPhone (`short`) they are smaller, always on one line, which scrolls when it is too
/// long, and the subtitles are a speech bubble with the language's code.
struct IOSDetailTags: View {
    let edition: String?
    let tags: DetailTags?
    let short: Bool
    /// The scrolling line's side margin. It scrolls to the edges, so whatever shows it cannot pad it.
    var margin = IOSShelfGeometry.leading

    private var picture: [String] { [edition].compactMap { $0 } + (tags?.picture ?? []) }

    var body: some View {
        if short {
            ScrollView(.horizontal) {
                HStack(spacing: 5) {
                    filled(picture)
                    if let sound = tags?.sound { outlined { Text(verbatim: sound) } }
                    if let language = tags?.shortSubtitles {
                        outlined {
                            HStack(spacing: 3) {
                                Image(systemName: "text.bubble")
                                Text(verbatim: language)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: tags?.subtitles ?? language))
                    }
                }
            }
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .lineLimit(1)
        } else {
            // On two lines where one is too short.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    filled(picture)
                    outlinedTracks
                }
                VStack(alignment: .leading, spacing: 6) {
                    if !picture.isEmpty { HStack(spacing: 6) { filled(picture) } }
                    HStack(spacing: 6) { outlinedTracks }
                }
            }
            .lineLimit(1)
        }
    }

    private var font: Font { short ? .caption2.bold() : .caption.bold() }

    private var outlinedTracks: some View {
        ForEach(tags?.tracks ?? [], id: \.self) { text in outlined { Text(verbatim: text) } }
    }

    private func filled(_ texts: [String]) -> some View {
        ForEach(texts, id: \.self) { text in
            Text(verbatim: text)
                .font(font)
                .foregroundStyle(.black)
                .padding(.horizontal, short ? 5 : 6)
                .padding(.vertical, 2)
                .background(.white.opacity(0.8), in: .rect(cornerRadius: 4))
        }
    }

    private func outlined(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .font(font)
            .foregroundStyle(.white.opacity(0.8))
            .padding(.horizontal, short ? 5 : 6)
            .padding(.vertical, 2)
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.5), lineWidth: 1))
    }
}
