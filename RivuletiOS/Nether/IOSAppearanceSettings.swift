// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Account > Appearance: the same page as on Apple TV, with its groups in the same order. In place of Rivulet's
/// Home, Sidebar, Library and App Icon entries.
struct IOSAppearanceSettingsView: View {
    @State private var appIcon = AppIcon.current
    /// `MediaRating.detailSource`, the same choice as on Apple TV.
    @AppStorage(MediaRating.detailSourceKey) private var scoreSource = MediaRating.Source.rottenTomatoes.rawValue
    @AppStorage(ThemeMusic.key) private var themeMusic = false
    @AppStorage(LiveLayout.storageKey) private var liveLayout = LiveLayout.browse.rawValue
    @AppStorage(EasterEggs.key) private var easterEggs = true

    var body: some View {
        Form {
            Section {
                NavigationLink { IOSSidebarSettingsView() } label: {
                    if IOSSidebarSettingsView.isPad { Text("Sidebar") } else { Text("Tabs") }
                }
                IOSSecondTabPicker()
                Picker("App Icon", selection: Binding(get: { appIcon }, set: { appIcon = $0; $0.apply() })) {
                    ForEach(AppIcon.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.navigationLink)
            } footer: {
                Text("Second Tab is the tab next to Home: your Watchlist or any of your libraries.")
            }

            IOSSelectActionSettings()

            Section {
                NavigationLink("Rows") { IOSHomeRowsSettingsView() }
                NavigationLink("Hero") { IOSHomeHeroSettingsView() }
                IOSHeroBadgeSettings()
            } header: {
                Text("Home")
            } footer: {
                Text("Award Badges, New Episode Dates and All Episodes Available are labels at the top of Home and of a title's page. The last one means your server has every episode of a finished season. Awards come from IMDb, and air dates from TVmaze.")
            }

            IOSLibrarySettingsView()

            Section {
                Picker("Rating", selection: $scoreSource) {
                    ForEach(MediaRating.Source.allCases.filter { $0 != .unknown }, id: \.rawValue) {
                        Text(verbatim: $0.name).tag($0.rawValue)
                    }
                }
            } header: {
                Text("Details")
            } footer: {
                Text("The rating at the top of a movie or show's page. Rotten Tomatoes is shown when a title doesn't have the one you choose.")
            }

            Section {
                Toggle("Theme Music", isOn: $themeMusic)
            } footer: {
                Text("Plays a show's theme song quietly on its details.")
            }

            // On the Live TV page too, as on Apple TV.
            Section("Live TV") {
                Picker("Default Layout", selection: $liveLayout) {
                    ForEach(LiveLayout.allCases, id: \.self) { Text($0.title).tag($0.rawValue) }
                }
            }

            Section {
                Toggle("Easter Eggs", isOn: $easterEggs)
            } header: {
                Text("Extras")
            } footer: {
                Text("Seasonal surprises on Home, like Year in Review in December.")
            }
        }
        .navigationTitle("Appearance")
    }
}
