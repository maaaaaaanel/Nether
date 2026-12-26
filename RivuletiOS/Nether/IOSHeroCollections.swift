// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Account > Appearance > Hero: the way into the collections, with how many are on.
struct IOSHeroCollectionsLink: View {
    /// Redraws the count when a choice changes.
    @EnvironmentObject private var browse: BrowseStore

    var body: some View {
        let count = HeroCollections.chosen.count
        NavigationLink { IOSHeroCollectionsView() } label: {
            LabeledContent("Collections") { if count > 0 { Text(count, format: .number) } }
        }
    }
}

/// Every server's collections, by library, to check for the hero.
struct IOSHeroCollectionsView: View {
    @EnvironmentObject private var browse: BrowseStore
    @ObservedObject private var collections = HeroCollections.shared
    @State private var search = ""

    private func matches(_ pins: [HomePlaylistPins.Pin]) -> [HomePlaylistPins.Pin] {
        search.isEmpty ? pins : pins.filter { $0.title.localizedStandardContains(search) }
    }

    var body: some View {
        List {
            if !collections.hasLoaded {
                ProgressView().frame(maxWidth: .infinity)
            } else if collections.groups.isEmpty {
                Text("No collections found.").foregroundStyle(.secondary)
            }
            if collections.hasLoaded { rows(matches(collections.unlisted)) }
            ForEach(collections.groups) { group in
                let pins = matches(group.pins)
                if !pins.isEmpty {
                    Section { rows(pins) } header: { Text(verbatim: title(of: group)) }
                }
            }
        }
        .searchable(text: $search)
        .navigationTitle("Hero Collections")
        .task { await collections.load(from: browse.allProviders) }
    }

    private func title(of group: HeroCollections.Group) -> String {
        browse.labels.badge(providerID: group.providerID).map { "\(group.library) (\($0))" } ?? group.library
    }

    private func rows(_ pins: [HomePlaylistPins.Pin]) -> some View {
        ForEach(pins, id: \.id) { IOSHeroCollectionRow(pin: $0) }
    }
}

/// Watches the choice itself. The list above does not draw a library's rows again while its collections are the same.
private struct IOSHeroCollectionRow: View {
    let pin: HomePlaylistPins.Pin
    @ObservedObject private var collections = HeroCollections.shared

    var body: some View {
        let on = collections.chosenIDs.contains(pin.id)
        IOSEditableRow(isOn: on, toggle: { HeroCollections.set(pin, on: !on) }) { Text(verbatim: pin.title) }
    }
}
