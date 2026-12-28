// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Cast & Crew: actors, then directors.
struct IOSPlexCastRow: View {
    let item: MediaItem
    let detail: MediaItemDetail?
    @EnvironmentObject private var browse: BrowseStore
    @Environment(\.displayScale) private var displayScale

    private struct Person: Identifiable {
        let id: Int
        let name: String
        let role: String?
        let image: URL?
        let source: MediaPerson
    }

    private var people: [Person] {
        guard let detail else { return [] }
        let cast = detail.cast.prefix(20).map { (name: $0.name, role: $0.role, image: $0.imageURL, source: $0) }
        let directors = detail.directors.map { (name: $0.name, role: Optional(String(localized: "Director")), image: $0.imageURL, source: $0) }
        return (cast + directors).filter { !$0.name.isEmpty }.enumerated().map {
            Person(id: $0.offset, name: $0.element.name, role: $0.element.role, image: $0.element.image, source: $0.element.source)
        }
    }

    /// The person on this title's server, so their page reads the right one. A catalog title's
    /// cast stays serverless, so the selected server finds them by name.
    private func owned(_ person: MediaPerson) -> MediaPerson {
        var person = person
        if !item.isMetadataOnly { person.providerID = person.providerID ?? item.ref.providerID }
        return person
    }

    var body: some View {
        let people = self.people
        if !people.isEmpty {
            IOSShelfRow(kind: .person, items: people) {
                IOSPlexShelfHeader(title: String(localized: "Cast & Crew"))
            } tile: { person, width in
                let pixels = Int((width * displayScale).rounded(.up))
                NavigationLink(value: owned(person.source)) {
                    VStack(spacing: 6) {
                        IOSPlexImage(url: browse.imageURL(person.image, providerID: item.ref.providerID, width: pixels, height: pixels))
                            .overlay {
                                if person.image == nil {
                                    Image(systemName: "person.fill").font(.title).foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: width, height: width)
                            .clipShape(Circle())
                        Text(person.name).font(.caption.weight(.semibold)).lineLimit(2)
                        if let role = person.role {
                            Text(role).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .frame(width: width)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// The trailers, or the other extras, from the full detail; tapping one plays it (`IOSPlaybackGate`).
struct IOSPlexExtrasRow: View {
    let detail: MediaItemDetail?
    /// Nether: which of the two rows this is, as Related sits between them.
    let trailers: Bool
    @Environment(\.plexActions) private var actions
    @Environment(\.openURL) private var openURL
    /// The YouTube trailer awaiting its confirm.
    @State private var youTubeID: String?

    private var extras: [MediaItemDetail.Extra] {
        var rows = (detail?.orderedExtras ?? []).filter { IOSPlaybackGate.canPlay(MediaItemRef(providerID: $0.providerID, itemID: $0.id)) && ($0.providerID.hasPrefix("plex:") ? Int($0.id) != nil : true) }
        // A title with no trailer of its own gets its YouTube one (Jellyfin, Emby), on the title's artwork.
        if let detail, let id = detail.youTubeTrailerID {
            let art = detail.item.artwork
            rows.insert(MediaItemDetail.Extra(
                id: Self.youTubePrefix + id, title: ExtraSubtype.trailer.displayName,
                thumbnailURL: art.thumbnail ?? art.backdrop ?? art.poster, duration: nil, playbackKey: nil,
                providerID: detail.item.ref.providerID, subtype: .trailer), at: 0)
        }
        return rows
    }

    private static let youTubePrefix = "youtube:"

    private func tapped(_ extra: MediaItemDetail.Extra) {
        if extra.id.hasPrefix(Self.youTubePrefix) {
            youTubeID = String(extra.id.dropFirst(Self.youTubePrefix.count))
        } else {
            actions.playExtra(extra)
        }
    }

    /// The YouTube app, else the trailer on the web.
    private func openYouTube(_ videoID: String) {
        guard let app = YouTubeTrailer.appURL(videoID: videoID) else { return }
        openURL(app) { opened in
            if !opened, let web = YouTubeTrailer.webURL(videoID: videoID) { openURL(web) }
        }
    }

    var body: some View {
        row(trailers ? String(localized: "Trailers") : String(localized: "Extras"), extras.filter { $0.isTrailer == trailers })
            .confirmationDialog(String(localized: "Open in YouTube"), isPresented: Binding(
                get: { youTubeID != nil }, set: { if !$0 { youTubeID = nil } }), titleVisibility: .visible) {
                Button(String(localized: "Open in YouTube")) { youTubeID.map(openYouTube) }
                Button(String(localized: "Cancel"), role: .cancel) {}
            } message: {
                Text("This trailer plays in the YouTube app.")
            }
    }

    @ViewBuilder
    private func row(_ title: String, _ extras: [MediaItemDetail.Extra]) -> some View {
        if !extras.isEmpty {
            IOSShelfRow(kind: .landscape, items: extras, isCards: true) {
                IOSPlexShelfHeader(title: title)
            } tile: { extra, width in
                Button { tapped(extra) } label: { IOSExtraCard(extra: extra, length: extra.runtimeText, width: width) }
                    .buttonStyle(.plain)
            }
        }
    }
}

private extension MediaItemDetail.Extra {
    var runtimeText: String? {
        if id.hasPrefix("youtube:") { return "YouTube" }
        guard let duration, duration > 0 else { return nil }
        let minutes = Int(duration / 60)
        return minutes >= 60 ? String(localized: "\(minutes / 60)h \(minutes % 60)m") : String(localized: "\(minutes)m")
    }
}
