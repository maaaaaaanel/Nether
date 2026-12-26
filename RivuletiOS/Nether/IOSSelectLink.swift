// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// A title in a row, a grid or Search. A tap does what Appearance settings say for it (`SelectAction`); a long press has
/// the rest, with the title's page when the tap does not open it.
struct IOSSelectLink<Label: View>: View {
    private let item: MediaItem
    private let destination: MediaItem
    private let place: SelectAction.Place?
    private let scope: String
    private let label: Label
    /// Observed, so a change in Settings reaches the rows already on screen.
    @AppStorage private var stored: String
    @Environment(\.plexActions) private var actions

    /// `destination` is what the page shows when that is not `item` (Discover's own copy of a title).
    init(item: MediaItem, destination: MediaItem? = nil, isContinueWatching: Bool = false, scope: String = "",
         @ViewBuilder label: () -> Label) {
        self.item = item
        self.destination = destination ?? item
        self.scope = scope
        self.label = label()
        let place = SelectAction.Place(item, isContinueWatching: isContinueWatching)
        self.place = place
        _stored = AppStorage(wrappedValue: "", place?.rawValue ?? "selectOther")
    }

    /// A server the gate refuses opens the page instead (`IOSPlaybackGate`), and so does an episode without its show.
    private var action: SelectAction {
        switch place?.resolve(stored) {
        case .play where IOSPlaybackGate.canPlay(item.ref): .play
        case .show where item.showRef != nil: .show
        default: .page
        }
    }

    var body: some View {
        let action = self.action
        Group {
            if action == .play {
                Button { actions.play(item) } label: {
                    label
                        .contentShape(Rectangle())
                        .overlay { if actions.preparingID == item.ref.actionKey { ProgressView() } }
                }
                .buttonStyle(.plain)
            } else {
                let page = action == .show ? item.showStub ?? destination : destination
                NavigationLink(value: IOSPlexDetailRoute(item: page, scope: scope, source: item)) { label }
            }
        }
        .plexContextMenu(item, showsDetails: action != .page)
    }
}

/// Appearance settings: what a tap on an episode or a movie does.
struct IOSSelectActionSettings: View {
    var body: some View {
        Section {
            IOSSelectActionPicker("Episodes in Continue Watching", .continueWatchingEpisode)
            IOSSelectActionPicker("Movies in Continue Watching", .continueWatchingMovie)
            IOSSelectActionPicker("Episodes in Other Rows", .episode)
            IOSSelectActionPicker("Episodes on a Show's Page", .showPageEpisode)
        } header: {
            Text("When You Tap a Title")
        } footer: {
            Text("Play starts the title or resumes it. Other Rows includes libraries and Search. Touch and hold a title for the other choices.")
        }
    }
}

private struct IOSSelectActionPicker: View {
    let title: LocalizedStringKey
    let place: SelectAction.Place
    @AppStorage private var stored: String

    init(_ title: LocalizedStringKey, _ place: SelectAction.Place) {
        self.title = title
        self.place = place
        _stored = AppStorage(wrappedValue: "", place.rawValue)
    }

    var body: some View {
        Picker(title, selection: Binding(get: { place.resolve(stored) }, set: { stored = $0.rawValue })) {
            ForEach(place.choices, id: \.self) { Text(verbatim: $0.title(at: place)).tag($0) }
        }
    }
}
