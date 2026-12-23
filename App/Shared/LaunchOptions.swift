import Foundation

/// Command-line switches used by CI for screenshots and checks. A normal launch passes none of them.
struct LaunchOptions {
    /// Show invented titles instead of a server's library.
    var usesSampleData = false
    /// Write `engine-report.json` to the app's Caches folder once the app is on screen.
    var writesEngineReport = false
    /// The tab to open first.
    var initialTab = AppTab.home

    static let current = LaunchOptions(arguments: ProcessInfo.processInfo.arguments)

    init(arguments: [String]) {
        usesSampleData = arguments.contains("--sample-data")
        writesEngineReport = arguments.contains("--write-engine-report")
        if let flag = arguments.firstIndex(of: "--tab"), arguments.indices.contains(flag + 1),
            let tab = AppTab(rawValue: arguments[flag + 1])
        {
            initialTab = tab
        }
    }
}
