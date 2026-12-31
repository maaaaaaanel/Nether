// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// One id for a Plex server, in every session. Settings name a server by it: collections and playlists on Home, hidden
/// and moved libraries, the iPhone's second tab.
///
/// Rivulet used the server's machine id only right after signing in. From the next launch on it made up a stand-in from the
/// server's address, so whatever was saved under one no longer matched the other, and again when the address changed.
/// Nether uses the machine id always (`MediaProviderRegistry`). This turns the stand-ins already saved into it.
nonisolated enum PlexServerIDs {
    /// 64 bits in hex, without leading zeros. A machine id is 40 long, so the two are never mistaken for each other.
    private static let standIn = "plex:[0-9a-f]{13,16}(?![0-9A-Za-z])"

    static func isStandIn(_ id: String) -> Bool {
        id.range(of: "^" + standIn + "$", options: .regularExpression) != nil
    }

    /// The settings that hold a server's id, in their value or in their own name. Never Live TV's: its ids are its own.
    private static let families = [
        "homePlaylistPins", "heroPlaylistPins", "hiddenHomeRowIdentifiers", "homeRowOrder",
        "hiddenLibraryKeys", "hiddenSidebarLibraries", "sidebarLibraryOrder", "libraryOrder", "photoLibraryQuery.",
        "iosSecondTab", "iosLastLibrary", "iosLastTab", "iosTabCustomization", "recentSearchItems",
    ]

    /// Rewrites what is saved under a stand-in to `machineID`. True when anything changed.
    @discardableResult
    static func adopt(machineID: String, defaults: UserDefaults = .standard) -> Bool {
        guard !machineID.isEmpty else { return false }
        let id = "plex:" + NSRegularExpression.escapedTemplate(for: machineID)
        func replaced(_ text: String) -> String {
            text.replacingOccurrences(of: standIn, with: id, options: .regularExpression)
        }
        var changed = false
        for (key, value) in defaults.dictionaryRepresentation() where families.contains(where: key.hasPrefix) {
            let newKey = replaced(key)
            var newValue: Any?
            switch value {
            case let text as String:
                let new = replaced(text)
                if new != text { newValue = new }
            case let list as [String]:
                let new = list.map(replaced)
                if new != list { newValue = unique(new) { $0 } }
            case let data as Data:
                guard let text = String(data: data, encoding: .utf8) else { break }
                let new = replaced(text)
                if new != text { newValue = withoutRepeatedPins(Data(new.utf8)) }
            default:
                break
            }
            guard newKey != key || newValue != nil else { continue }
            if newKey != key {
                defaults.removeObject(forKey: key)
                // One already saved under the machine id is the newer choice.
                if defaults.object(forKey: newKey) != nil { continue }
            }
            defaults.set(newValue ?? value, forKey: newKey)
            changed = true
        }
        return changed
    }

    /// The same collection was often chosen again after it had come loose.
    private static func withoutRepeatedPins(_ data: Data) -> Data {
        guard let pins = try? JSONDecoder().decode([HomePlaylistPins.Pin].self, from: data) else { return data }
        return (try? JSONEncoder().encode(unique(pins, by: \.id))) ?? data
    }

    private static func unique<T>(_ values: [T], by key: (T) -> String) -> [T] {
        var seen: Set<String> = []
        return values.filter { seen.insert(key($0)).inserted }
    }
}
