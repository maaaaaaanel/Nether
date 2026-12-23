import SwiftUI

struct SettingsView: View {
    private let report = EngineReport.current

    var body: some View {
        List {
            Section("Player Engine") {
                if let version = report.engineVersion {
                    LabeledContent("AetherEngine", value: version)
                    ForEach(report.components) { component in
                        LabeledContent(component.id, value: component.isBuiltIn ? "Built In" : "Not Included")
                    }
                    if let failure = report.failure {
                        Label(failure, systemImage: "exclamationmark.triangle")
                    }
                } else {
                    Label("This preview shows the interface only and cannot play video.", systemImage: "eye")
                }
            }
            Section("About") {
                LabeledContent("Version", value: appVersion)
                LabeledContent("Build Type", value: BuildFeatures.isPersonalBuild ? "Personal" : "App Store")
                NavigationLink("Acknowledgements") {
                    AcknowledgementsView()
                }
            }
        }
        #if os(iOS)
        .navigationTitle("Settings")
        #endif
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}
