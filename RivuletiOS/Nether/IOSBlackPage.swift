// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// A page that is black in light mode too, as Home is in Apple's TV app. Its texts, controls and top bar are the dark
/// mode ones, or they would be dark on black. Pages opened from it follow the device.
struct IOSBlackPage: ViewModifier {
    let isOn: Bool
    @Environment(\.colorScheme) private var deviceScheme

    func body(content: Content) -> some View {
        content
            .background { if isOn { Color.black.ignoresSafeArea() } }
            .environment(\.colorScheme, isOn ? .dark : deviceScheme)
            .toolbarColorScheme(isOn ? .dark : nil, for: .navigationBar)
    }
}
