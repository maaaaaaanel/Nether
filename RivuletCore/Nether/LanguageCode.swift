// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// "Portuguese", "Português (Brasil)", "por" or "pt" as "PT". Plex names a track's language, in the server's language or
/// its own; Jellyfin and Emby send a code.
nonisolated enum LanguageCode {
    static func short(_ raw: String) -> String? {
        let text = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard !text.isEmpty else { return nil }
        if text.count <= 3, text.allSatisfy({ $0.isASCII && $0.isLetter }) {
            return (Locale.LanguageCode(text).identifier(.alpha2) ?? text).uppercased()
        }
        let name = text.split(separator: "(").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? text
        return byName[name]
    }

    /// "English", "por" or "pt-BR" as the device's language writes it, with a capital: "Inglês", "Português (Brasil)".
    static func display(_ raw: String?, locale: Locale = .current) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        var name: String?
        if raw.contains("-") {
            name = locale.localizedString(forIdentifier: raw)
        } else if let code = short(raw)?.lowercased() {
            name = locale.localizedString(forLanguageCode: code)
            // A server's own note, such as the country, stays.
            if let note = raw.firstIndex(of: "("), let known = name { name = known + " " + raw[note...] }
        }
        let text = name ?? raw
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    /// Every two-letter language's name in English, in itself and in the device's language.
    private static let byName: [String: String] = {
        var names: [String: String] = [:]
        for code in Locale.LanguageCode.isoLanguageCodes.map(\.identifier) where code.count == 2 {
            for locale in [Locale(identifier: "en"), Locale(identifier: code), .current] {
                guard let name = locale.localizedString(forLanguageCode: code)?.lowercased(), names[name] == nil else { continue }
                names[name] = code.uppercased()
            }
        }
        return names
    }()
}
