// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Apple TV's preview card has no episodes: an episode's page is a page of its own, so in the card its show stands for it.
enum ShowCards {
    /// The rows of `items` that get a card: one for each title, since several episodes of a show share its card. The
    /// tapped one always has its own.
    static func rows(_ items: [MediaItem], tapped: Int) -> [Int] {
        guard items.indices.contains(tapped) else { return [] }
        let title: (MediaItem) -> MediaItemRef = { $0.showRef ?? $0.ref }
        var seen: Set<MediaItemRef> = [title(items[tapped])]
        return items.indices.filter { $0 == tapped || seen.insert(title(items[$0])).inserted }
    }

    /// `items` with each episode and season swapped for its show. The tapped one's show is waited for. The nearest others
    /// have a moment to arrive, and the rest are what the episode says of its show: the card reads the details itself.
    @MainActor
    static func shows(for items: [MediaItem], tapped: Int, neighbours: Int) async -> [MediaItem] {
        let found = Found()
        var tappedRead: Task<Void, Never>?
        var asked = 0
        for (index, item) in items.enumerated() where abs(index - tapped) <= neighbours {
            guard let ref = item.showRef, let provider = MediaProviderRegistry.shared.provider(for: ref.providerID) else { continue }
            asked += 1
            let read = Task { @MainActor in
                let show = try? await provider.fullDetail(for: ref).item
                found.shows[index] = show
                found.answers += 1
            }
            if index == tapped { tappedRead = read }
        }
        let deadline = ContinuousClock.now + .seconds(1.5)
        await tappedRead?.value
        while found.answers < asked, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(30))
        }
        return items.enumerated().map { found.shows[$0] ?? $1.showStub ?? $1 }
    }

    @MainActor
    private final class Found {
        var shows: [Int: MediaItem] = [:]
        var answers = 0
    }
}
