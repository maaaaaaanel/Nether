// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

extension EngineOptionsView {
    static func present(on controller: UIViewController) {
        let host = UIHostingController(rootView: NavigationStack { EngineOptionsView() }.background(.regularMaterial))
        host.modalPresentationStyle = .overFullScreen
        controller.present(host, animated: true)
    }
}
