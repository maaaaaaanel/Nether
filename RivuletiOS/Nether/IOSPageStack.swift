// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

extension EnvironmentValues {
    /// Adds a title's page to the stack around it, as tapping its poster does. `IOSPageStack` sets it.
    @Entry var openPage: (IOSPlexDetailRoute) -> Void = { _ in }
}

/// A tab's stack of pages. Every page is in its path, whether a link or a menu opened it. Rivulet's menus showed theirs
/// from a separate state (`navigationDestination(item:)`), and a page opened from there went under it.
///
/// A page in it that opens others does so by value or with `openPage`. `NavigationLink { … }` and
/// `navigationDestination(item:)` are not in the path, so only for a page from which no title can be opened.
struct IOSPageStack<Root: View>: View {
    /// Nil keeps the path here.
    var path: Binding<NavigationPath>?
    @ViewBuilder let root: () -> Root
    @State private var ownPath = NavigationPath()

    var body: some View {
        let pages = path ?? $ownPath
        NavigationStack(path: pages) { root().iosPlexDestinations() }
            .environment(\.openPage) { pages.wrappedValue.append($0) }
    }
}
