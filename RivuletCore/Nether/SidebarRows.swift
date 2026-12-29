// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Every sidebar row on iPhone and iPad, not only the libraries, can be moved and hidden, as on Apple TV.
/// The rows use `SidebarArrangement`'s keys in the profile's own library lists (`SidebarLibraryOrder`,
/// `SidebarLibraryVisibility`), so sync and profile switches already cover them.
enum SidebarRows {
    /// The tab after Home, whichever page it shows.
    static let second = "#second"
    static let library = "#library"
    static let downloads = "#downloads"
    /// The main rows, which are also the iPhone's tabs, in their original order.
    static let main = [SidebarArrangement.home, second, library, SidebarArrangement.liveTV, SidebarArrangement.search]
    /// Never hidden, on Apple TV too for Home: the owner's choice, after a hidden Home kept the iPhone app from opening.
    /// A list saved while it could be hidden still names it, so ask `isSidebarRowShown`, never the list.
    static let fixed: Set<String> = [SidebarArrangement.home, library, downloads]

    /// `natural` as `order` arranges it. A row `order` does not name goes below every row that naturally comes before it.
    static func ordered<Row>(_ natural: [Row], by order: [String], key: (Row) -> String) -> [Row] {
        let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        var result = natural.filter { rank[key($0)] != nil }.sorted { rank[key($0)]! < rank[key($1)]! }
        var before: Set<String> = []
        for row in natural {
            if rank[key(row)] == nil {
                let after = result.lastIndex { before.contains(key($0)) }
                result.insert(row, at: after.map { $0 + 1 } ?? 0)
            }
            before.insert(key(row))
        }
        return result
    }

    /// The iPhone's tabs in the user's order. Search is always last: the system puts it at the trailing end by itself.
    static func tabs(by order: [String]) -> [String] {
        ordered(main.filter { $0 != SidebarArrangement.search }, by: order, key: { $0 }) + [SidebarArrangement.search]
    }

    /// `order` with `keys` in their new sequence, in the places they already held. The rest does not move.
    static func rearranged(_ keys: [String], in order: [String]) -> [String] {
        let moved = Set(keys)
        var next = keys[...]
        return order.map { moved.contains($0) ? next.popFirst() ?? $0 : $0 } + next
    }
}

extension BrowseStore {
    func isSidebarRowShown(_ key: String) -> Bool {
        SidebarRows.fixed.contains(key) || !hiddenSidebarLibraries.contains(key)
    }

    func setSidebarRow(_ key: String, shown: Bool) {
        if shown { hiddenSidebarLibraries.remove(key) } else { hiddenSidebarLibraries.insert(key) }
        SidebarLibraryVisibility.save(hiddenSidebarLibraries)
    }

    func setSidebarOrder(_ keys: [String]) {
        libraryOrder = SidebarRows.rearranged(keys, in: libraryOrder)
        SidebarLibraryOrder.save(libraryOrder)
    }

    func resetSidebarRows() {
        hiddenSidebarLibraries = []
        libraryOrder = []
        SidebarLibraryVisibility.save([])
        SidebarLibraryOrder.save([])
    }
}
