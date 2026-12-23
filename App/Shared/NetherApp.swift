import SwiftUI

@main
struct NetherApp: App {
    private let options = LaunchOptions.current
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(options: options)
        }
        // Written only once the app is on screen, so CI can tell that from merely running.
        .onChange(of: scenePhase, initial: true) {
            if options.writesEngineReport, scenePhase == .active {
                EngineReport.current.writeToCaches()
            }
        }
    }
}
