// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// iPad: tells a tap on the top bar's Library item from one on a library pinned beside it. Library stands for its
/// whole section and selects the page used last there. When that page is pinned too, both taps ask for the same tab,
/// so only where the finger was says which one it is.
/// It also takes the tab bar back to the page that was open, because Library only opens its menu.
@MainActor
enum IOSLibraryItemTap {
    private static weak var window: UIWindow?
    private static var point = CGPoint.zero
    private static var at = Date.distantPast
    /// The tab that was open when the finger came down.
    private static weak var openTab: UITab?

    /// Whether the tap being handled now was on the Library item. False without a touch (a keyboard, VoiceOver).
    static var isCurrent: Bool {
        guard let window, Date.now.timeIntervalSince(at) < 2,
              let section = tabBarController(in: window.rootViewController)?.tabs.lazy.compactMap({ $0 as? UITabGroup }).first
        else { return false }
        let frame: CGRect? = section.frame(in: window)
        if frame?.contains(point) == true { return true }
        // Without the section's own place, a finger beside every pinned page was on it.
        let pinned = section.children.compactMap { page -> CGRect? in page.frame(in: window) }.filter { !$0.isEmpty }
        return (frame?.isEmpty ?? true) && !pinned.isEmpty && !pinned.contains { $0.contains(point) }
    }

    /// The tab view keeps its page when a tap is refused. Should the tab bar have moved to Library anyway, this undoes it.
    static func keepOpenTab() {
        Task { @MainActor in
            guard let window, let openTab, Date.now.timeIntervalSince(at) < 2,
                  let tabs = tabBarController(in: window.rootViewController), tabs.selectedTab !== openTab else { return }
            tabs.selectedTab = openTab
        }
    }

    private static func tabBarController(in controller: UIViewController?) -> UITabBarController? {
        guard let controller else { return nil }
        if let tabs = controller as? UITabBarController { return tabs }
        for child in controller.children {
            if let tabs = tabBarController(in: child) { return tabs }
        }
        return nil
    }

    /// Notes where a touch began and fails at once, so it never takes one from anything.
    private final class Recognizer: UIGestureRecognizer {
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            if let touch = touches.first, let window = touch.window {
                IOSLibraryItemTap.window = window
                IOSLibraryItemTap.point = touch.location(in: window)
                IOSLibraryItemTap.at = .now
                IOSLibraryItemTap.openTab = tabBarController(in: window.rootViewController)?.selectedTab
            }
            state = .failed
        }
    }

    /// Goes behind the tab view, to watch its window.
    struct Watcher: UIViewRepresentable {
        final class WindowView: UIView {
            private weak var watched: UIWindow?

            override func didMoveToWindow() {
                super.didMoveToWindow()
                guard let window, window !== watched else { return }
                watched = window
                let recognizer = Recognizer()
                recognizer.cancelsTouchesInView = false
                recognizer.delaysTouchesEnded = false
                window.addGestureRecognizer(recognizer)
            }
        }

        func makeUIView(context: Context) -> WindowView {
            let view = WindowView()
            view.isUserInteractionEnabled = false
            return view
        }

        func updateUIView(_ view: WindowView, context: Context) {}
    }
}
