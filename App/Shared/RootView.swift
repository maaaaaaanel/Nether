import PlexKit
import SwiftUI

enum AppTab: String, Hashable {
    case home
    case library
    case settings
}

/// The app's top level. `.sidebarAdaptable` is the system's own answer per device: a tab bar that can
/// become a sidebar on Apple TV, a sidebar on an iPad on its side, tabs on iPhone.
struct RootView: View {
    let options: LaunchOptions
    @State private var selection: AppTab

    init(options: LaunchOptions) {
        self.options = options
        _selection = State(initialValue: options.initialTab)
    }

    var body: some View {
        #if os(iOS)
        GeometryReader { proxy in
            tabs.defaultAdaptableTabBarPlacement(isWide(proxy) ? .sidebar : .tabBar)
        }
        #else
        tabs
        #endif
    }

    #if os(iOS)
    /// An upright iPad has no room beside a sidebar, so an open one would cover the content. The sidebar button
    /// in the tab bar still opens it. The safe area counts as height because the keyboard is part of it.
    private func isWide(_ proxy: GeometryProxy) -> Bool {
        let insets = proxy.safeAreaInsets
        return proxy.size.width + insets.leading + insets.trailing > proxy.size.height + insets.top + insets.bottom
    }
    #endif

    private var tabs: some View {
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
    }

    private var movies: [MediaSummary] { options.usesSampleData ? SampleCatalog.movies : [] }
    private var shows: [MediaSummary] { options.usesSampleData ? SampleCatalog.shows : [] }
}
