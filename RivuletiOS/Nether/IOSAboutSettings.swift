// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Account > About, a page as on Apple TV.
struct IOSAboutSettingsView: View {
    @AppStorage(EasterEggs.key) private var easterEggs = true
    @State private var yearInReview: YearInReviewSession?

    var body: some View {
        Form {
            LabeledContent("Version", value: IOSChangelog.currentVersion)
            NavigationLink("Changelog") { IOSChangelogView() }
            // Home's Year in Review, also after it was removed from Home.
            if easterEggs, let latest = YearInReviewStore.latest {
                Button("Year in Review") { yearInReview = latest }
            }
            NavigationLink("Licenses") { IOSLicensesView() }
        }
        .navigationTitle("About")
        .fullScreenCover(item: $yearInReview) { session in
            YearInReviewPages(session: session) { IOSPlexImage(url: $0) }
        }
    }
}
