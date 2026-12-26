// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Plays one of the title's files, or another copy's, instead of the best one.
struct IOSVersionMenu: View {
    let options: [VersionPicker.Option]
    let subject: MediaItem
    var onOpen: () -> Void = {}

    var body: some View {
        Menu {
            IOSVersionItems(options: options, subject: subject)
            // Runs as the menu opens. Its closing is never reported (measured on iOS 27.2).
            .onAppear(perform: onOpen)
        } label: {
            Image(systemName: "square.stack.3d.up").frame(width: 22, height: 22)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Version")
    }
}

/// One menu item per version.
struct IOSVersionItems: View {
    let options: [VersionPicker.Option]
    let subject: MediaItem
    @Environment(\.plexActions) private var actions

    var body: some View {
        ForEach(Array(zip(options.indices, VersionPicker.rows(for: options))), id: \.0) { index, row in
            Button { actions.play(options[index], shown: subject) } label: {
                // A menu draws a second Text as the item's gray subtitle.
                Text(verbatim: row.title)
                if !row.details.isEmpty { Text(verbatim: row.details.joined(separator: "\n")) }
            }
        }
    }
}

extension IOSPlexActions {
    /// Plays one version of `shown`, the movie or episode it was picked for.
    func play(_ option: VersionPicker.Option, shown: MediaItem) {
        switch VersionPicker.pick(option, playTarget: nil, shown: shown) {
        case .version(let id): playVersion(shown, id)
        case .item(let copy, let id):
            // The copy carries this page's resume point when that is further in.
            let offset = copy.userState.viewOffset
            playCopy(copy, id, offset > 0 ? offset : nil)
        }
    }
}

/// The hero's version menu, in place from the start so the buttons don't shift; usable once its files are read.
struct IOSHeroVersionMenu: View {
    let item: MediaItem
    let onOpen: () -> Void
    @State private var options: [VersionPicker.Option] = []

    var body: some View {
        IOSVersionMenu(options: options, subject: item, onOpen: onOpen)
            .disabled(options.isEmpty)
            .task { options = await VersionPicker.options(for: item) }
    }
}
