// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

extension MediaItemDetail {
    /// The file a page's information is about: the title's own, or on a show or season the one of the episode Play starts.
    var shownSource: MediaSource? { primarySource ?? episodeSource }
}

extension EpisodePicker {
    /// The file of the episode Play starts on a show or season. Nil for other kinds, and when the server doesn't answer.
    static func playTargetSource(for item: MediaItem, provider: MediaProvider) async -> MediaSource? {
        guard item.kind == .show || item.kind == .season,
              let episode = await resolvePlayTarget(for: item, provider: provider) else { return nil }
        return (try? await provider.fullDetail(for: episode.ref))?.primarySource
    }
}
