import PlexKit
import SwiftUI

enum AppTab: String, Hashable {
    case home
    case library
    case settings
}

/// The app's top level. `.sidebarAdaptable` is the system's own answer per device: a tab bar that can
/// become a sidebar on Apple TV, a sidebar on iPad, tabs on iPhone.
struct RootView: View {
    let options: LaunchOptions
    @State private var selection: AppTab

    init(options: LaunchOptions) {
        self.options = options
        _selection = State(initialValue: options.initialTab)
    }

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                NavigationStack {
                    HomeView(movies: movies, shows: shows)
                }
            }
            Tab("Library", systemImage: "rectangle.stack", value: AppTab.library) {
                NavigationStack {
                    LibraryView(items: movies + shows)
                }
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        #if os(iOS)
        .defaultAdaptableTabBarPlacement(.sidebar)
        #endif
    }

    private var movies: [MediaSummary] { options.usesSampleData ? SampleCatalog.movies : [] }
    private var shows: [MediaSummary] { options.usesSampleData ? SampleCatalog.shows : [] }
}
