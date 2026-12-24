// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

/// Nether's language, chosen in the Apple TV's Settings > Apps > Nether (`Settings.bundle`). tvOS has no language
/// choice per app like the one iOS shows by itself. A running app can't change its language, so a change asks to restart.
enum AppLanguage {
    private static let key = "nether.language"
    /// The choice the system was last told about.
    private static let appliedKey = "nether.language.applied"
    private static let system = "system"
    /// What the system reads an app's language from, before anything in the app does.
    private static let systemKey = "AppleLanguages"

    private static var needsRestart = false
    private static weak var alert: UIAlertController?

    private static var choice: String { UserDefaults.standard.string(forKey: key) ?? system }
    private static var applied: String { UserDefaults.standard.string(forKey: appliedKey) ?? system }

    /// Call first thing at launch, before anything reads a text.
    static func start() {
        let before = applied
        if apply() {
            // Normally this launch already has the new language. If the system had read the old one by now, restart.
            let shown = Bundle.main.preferredLocalizations.first
            needsRestart = choice == system ? shown == before : shown != choice
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                if apply() { needsRestart = true }
                askToRestart()
            }
        }
    }

    /// True when the choice differs from the one the system had.
    private static func apply() -> Bool {
        let choice = choice
        guard choice != applied else { return false }
        if choice == system {
            UserDefaults.standard.removeObject(forKey: systemKey)
        } else {
            UserDefaults.standard.set([choice], forKey: systemKey)
        }
        UserDefaults.standard.set(choice, forKey: appliedKey)
        return true
    }

    private static func askToRestart(attempts: Int = 20) {
        guard needsRestart, alert == nil else { return }
        guard let top = LiveProgramMenu.topViewController(), top.viewIfLoaded?.window != nil else {
            // At launch there may be no screen yet.
            guard attempts > 0 else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                askToRestart(attempts: attempts - 1)
            }
            return
        }
        let alert = UIAlertController(title: text("Language Changed"),
                                      message: text("Nether has to restart to use the new language. Open it again after it closes."),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: text("Close Nether"), style: .default) { _ in
            HouseholdDefaults.flush()
            UserDefaults.standard.synchronize()
            exit(0)
        })
        self.alert = alert
        top.present(alert, animated: true)
    }

    /// In the new language, though the rest of the app still shows the old one.
    private static func text(_ key: String) -> String {
        let bundle = Bundle.main.path(forResource: choice, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }
}
