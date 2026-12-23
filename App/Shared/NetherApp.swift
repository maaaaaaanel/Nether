import SwiftUI

@main
struct NetherApp: App {
    private let options = LaunchOptions.current

    init() {
        if options.writesEngineReport {
            EngineReport.current.writeToCaches()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(options: options)
        }
    }
}
