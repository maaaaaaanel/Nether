// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AppIntents

/// A short press of the remote's Siri button while the app is open: tvOS asks what to search for and hands the words
/// here, and the Search page shows the results. tvOS never tells an app about the button itself.
struct SearchNetherIntent: ShowInAppSearchResultsIntent {
    static var title: LocalizedStringResource = "Search"
    static var searchScopes: [StringSearchScope] = [.general, .movies, .tv]

    @Parameter var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult {
        DeepLinkHandler.shared.search(for: criteria.term)
        return .result()
    }
}
