// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// iPad: tells a tap on the top bar's Library item from one on a library pinned beside it. Library stands for its
/// whole section and selects the page used last there. When that page is pinned too, both taps ask for the same tab,
/// so only where the finger was says which one it is.
@MainActor
enum IOSLibraryItemTap {
    private static weak var window: UIWindow?
    private static var point = CGPoint.zero
    private static var at = Date.distantPast

    /// Whether the tap being handled now was on the Library item. False without a touch (a keyboard, VoiceOver).
    static var isCurrent: Bool {
        guard let window, Date.now.timeIntervalSince(at) < 2,
              let section = tabBarController(in: window.rootViewController)?.tabs.lazy.compactMap({ $0 as? UITabGroup }).first
        else { return false }
        let frame: CGRect? = section.frame(in: window)
        return frame?.contains(point) ?? false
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
