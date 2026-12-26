// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// What selecting an episode or a movie does: play it, open its page, or open its show's page.
/// One choice for each `Place`, in Appearance settings on every device.
nonisolated enum SelectAction: String, CaseIterable, Sendable {
    case play, page, show

    /// Where the title is selected. The raw value is the settings key.
    nonisolated enum Place: String, CaseIterable, Sendable {
        case continueWatchingEpisode = "selectContinueWatchingEpisode"
        case continueWatchingMovie = "selectContinueWatchingMovie"
        /// Any other row, a grid, or Search.
        case episode = "selectEpisode"
        /// The list of episodes on a show's or season's page.
        case showPageEpisode = "selectShowPageEpisode"

        /// The place of a title in a row, a grid or Search. Nil for one that always opens its page.
        init?(_ item: MediaItem, isContinueWatching: Bool) {
            switch (item.kind, isContinueWatching) {
            case (.episode, true): self = .continueWatchingEpisode
            case (.show, true), (.season, true): return nil
            case (_, true): self = .continueWatchingMovie
            case (.episode, false): self = .episode
            default: return nil
            }
        }

        var choices: [SelectAction] {
            switch self {
            case .continueWatchingEpisode, .episode: [.play, .page, .show]
            case .continueWatchingMovie, .showPageEpisode: [.play, .page]
            }
        }

        /// What each app did before there was a choice.
        var standard: SelectAction {
            switch self {
            case .continueWatchingEpisode, .continueWatchingMovie: SelectAction.playsContinueWatching() ? .play : .page
            case .episode: .page
            case .showPageEpisode: .play
            }
        }

        /// The choice as it is stored, or the standard one when there is none that fits.
        func resolve(_ stored: String?) -> SelectAction {
            stored.flatMap(SelectAction.init(rawValue:)).flatMap { choices.contains($0) ? $0 : nil } ?? standard
        }

        var action: SelectAction {
            get { resolve(UserDefaults.standard.string(forKey: rawValue)) }
            nonmutating set { UserDefaults.standard.set(newValue.rawValue, forKey: rawValue) }
        }

        /// The choice after the current one, for a row that goes through them.
        var next: SelectAction {
            let index = choices.firstIndex(of: action) ?? 0
            return choices[(index + 1) % choices.count]
        }
    }

    /// Whether Continue Watching plays while nothing was chosen. Rivulet's Instant Resume on Apple TV, whose row these
    /// choices replace, so one turned off there stays off. The iPhone and iPad app sets its own at launch.
    nonisolated(unsafe) static var playsContinueWatching: @Sendable () -> Bool = {
        UserDefaults.standard.object(forKey: "continueWatchingInstantResume") as? Bool ?? true
    }

    func title(at place: Place) -> String {
        switch self {
        case .play: String(localized: "Play")
        case .page: place == .continueWatchingMovie ? String(localized: "Movie Page") : String(localized: "Episode Page")
        case .show: String(localized: "Show Page")
        }
    }
}
