// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Combine
import UIKit

/// iPhone: the player opens sideways, whatever the rotation lock says, and leaving it turns the screen back. Its
/// rotate button stands it upright until it closes. iPad has room either way up, so nothing here acts on it.
///
/// While the player comes or goes the app allows only the way it should end up, so UIKit turns the screen
/// as part of that same transition. Afterwards every way is allowed again and the rotation lock decides.
@MainActor
final class IOSPlayerRotation: ObservableObject {
    static let shared = IOSPlayerRotation()

    /// Whether this device's player turns at all.
    static let turnsPlayer = UIDevice.current.userInterfaceIdiom == .phone
    /// What Info.plist allows.
    private static let everyWay: UIInterfaceOrientationMask = turnsPlayer ? .allButUpsideDown : .all

    /// The rotate button's choice, for this player only.
    @Published private(set) var isUpright = false
    /// The app delegate's answer.
    private(set) var allowed = IOSPlayerRotation.everyWay
    /// How the screen stood before the player, kept until it stands that way again.
    private var before: UIInterfaceOrientationMask?
    private var isShown = false

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.becameActive() }
        }
    }

    /// The player is about to come up.
    func playerWillShow() {
        guard Self.turnsPlayer, !isShown else { return }
        isShown = true
        isUpright = false
        if before == nil {
            before = scenes.first?.effectiveGeometry.interfaceOrientation.isLandscape == true ? .landscape : .portrait
        }
        allowed = .landscape
    }

    /// The player is coming up: turns the screen where the presentation itself did not.
    func playerAppeared() {
        guard isShown else { return }
        turn()
    }

    func toggleUpright() {
        guard isShown else { return }
        isUpright.toggle()
        allowed = isUpright ? .portrait : .landscape
        turn()
    }

    /// The player is about to leave, closed or into Picture in Picture.
    func playerWillHide() {
        guard isShown else { return }
        isShown = false
        allowed = before ?? .portrait
        turn()
    }

    /// The player is gone.
    func playerDismissed() {
        // Leaving the app starts Picture in Picture, and the screen can't turn until the app is back.
        guard UIApplication.shared.applicationState == .active else { return }
        release()
    }

    private func becameActive() {
        guard !isShown, before != nil else { return }
        turn()
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            release()
        }
    }

    private func release() {
        guard !isShown, before != nil else { return }
        before = nil
        allowed = Self.everyWay
        update()
    }

    private var scenes: [UIWindowScene] {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.session.role == .windowApplication }
    }

    private func turn() {
        update()
        for scene in scenes {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: allowed)) { error in
                print("[Rotation] The screen did not turn: \(error.localizedDescription)")
            }
        }
    }

    /// Makes UIKit ask again what is allowed, for the page and everything over it.
    private func update() {
        for window in scenes.flatMap(\.windows) {
            var controller = window.rootViewController
            while let current = controller {
                current.setNeedsUpdateOfSupportedInterfaceOrientations()
                controller = current.presentedViewController
            }
        }
    }
}
