// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// All of a show's episodes in one row, as in Apple's TV app: scrolling on from a season's last episode reaches the next
/// season, and the name above the row follows. The name also opens the list of seasons, which goes straight to one.
struct IOSEpisodesRow: View {
    let show: ShowEpisodes
    /// The episode the server says comes next.
    let next: MediaItem?
    let place: EpisodeMenuPlace
    /// The season named above the row.
    @Binding var season: MediaItemRef?
    /// The episode the row rests on.
    @State private var position: MediaItemRef?
    /// Only a finger changes the season's name. A picked season that is too short to reach the leading edge, such as
    /// Specials at the end of the row, would otherwise get the name of the one before it.
    @State private var isScrolledByHand = false

    init(show: ShowEpisodes, next: MediaItem?, place: EpisodeMenuPlace, season: Binding<MediaItemRef?>) {
        self.show = show
        self.next = next
        self.place = place
        _season = season
        _position = State(initialValue: show.start(of: season.wrappedValue, next: next))
    }

    private var upNext: MediaItemRef? { show.upNext(next: next) }

    var body: some View {
        let upNext = upNext
        VStack(alignment: .leading, spacing: 14) {
            header.padding(.horizontal, IOSShelfGeometry.leading)
            IOSShelfRow(kind: .landscape, items: show.episodes, position: $position, swipesFreely: true) {
                EmptyView()
            } tile: { episode, width in
                IOSEpisodeCard(episode: episode, isNextUp: episode.id == upNext, width: width, place: place)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { isScrolledByHand = true }
            }
        }
        .onChange(of: position) {
            guard isScrolledByHand, let shown = show.season(of: position), shown != season else { return }
            season = shown
        }
        // An episode was watched: on to the one after it, unless the row is in another season.
        .onChange(of: upNext) { old, new in
            guard let new else { return }
            let target = show.season(of: new)
            if target == season || show.season(of: old) == season { go(to: target) }
        }
    }

    private func go(to target: MediaItemRef?) {
        isScrolledByHand = false
        season = target
        position = show.start(of: target, next: next)
    }

    @ViewBuilder private var header: some View {
        let title = show.seasons.first { $0.ref == season }?.seasonLabel ?? String(localized: "Episodes")
        if show.seasons.count > 1 {
            Menu {
                Picker("Season", selection: Binding(get: { season }, set: { go(to: $0) })) {
                    ForEach(show.seasons) { Text($0.seasonLabel).tag(Optional($0.ref)) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(title).font(.title3.bold())
                    Image(systemName: "chevron.up.chevron.down").font(.footnote.bold()).foregroundStyle(Color.white.opacity(0.55))
                }
                // White as in Apple's TV app. `.primary` in a menu's label is the app's tint.
                .foregroundStyle(Color.white)
            }
            .accessibilityLabel("Season, \(title)")
        } else {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
        }
    }
}
