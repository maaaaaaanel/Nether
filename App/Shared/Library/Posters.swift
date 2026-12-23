import PlexKit
import SwiftUI

enum PosterMetrics {
    #if os(tvOS)
    static let width: CGFloat = 250
    static let spacing: CGFloat = 48
    static let shelfSpacing: CGFloat = 56
    #else
    static let width: CGFloat = 130
    static let spacing: CGFloat = 16
    static let shelfSpacing: CGFloat = 28
    #endif
}

struct PosterShelf: View {
    let title: LocalizedStringKey
    let items: [MediaSummary]

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.title3.bold())
                .padding(.horizontal)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: PosterMetrics.spacing) {
                    ForEach(items) { item in
                        PosterLink(item: item)
                            .frame(width: PosterMetrics.width)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            // Lets a focused poster grow past the shelf's edge on Apple TV instead of being cut off.
            .scrollClipDisabled()
        }
    }
}

struct PosterLink: View {
    let item: MediaSummary

    var body: some View {
        NavigationLink {
            SampleDetailView(item: item)
        } label: {
            VStack(alignment: .leading) {
                PlaceholderPoster(item: item)
                    #if os(tvOS)
                    .hoverEffect(.highlight)
                    #endif
                Text(item.title)
                    .font(.caption)
                    .lineLimit(1)
                if let year = item.year {
                    Text(String(year))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        #if os(tvOS)
        .buttonStyle(.borderless)
        #else
        .buttonStyle(.plain)
        #endif
    }
}

/// Artwork made from system parts, for titles that have no poster.
struct PlaceholderPoster: View {
    let item: MediaSummary

    var body: some View {
        Rectangle()
            .fill(color.gradient)
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay {
                Image(systemName: item.kind == .movie ? "film" : "tv")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .clipShape(.rect(cornerRadius: 10))
            .accessibilityHidden(true)
    }

    private var color: Color {
        let palette: [Color] = [.indigo, .teal, .orange, .pink, .blue, .green, .purple, .brown]
        // Not hashValue: that changes on every launch.
        let seed = item.id.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return palette[seed % palette.count]
    }
}

/// Stands in for the detail page, which is part of milestone 2.
struct SampleDetailView: View {
    let item: MediaSummary

    var body: some View {
        ContentUnavailableView(item.title, systemImage: "film", description: Text(item.summary))
    }
}
