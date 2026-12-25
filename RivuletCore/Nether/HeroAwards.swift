// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// An award a title won or was nominated for, as the badge at the top of Home shows it.
nonisolated struct HeroAward: Codable, Equatable, Sendable {
    /// The awards that count, the most telling first. Smaller prizes would put a badge on nearly every film.
    enum Event: String, Codable, CaseIterable, Sendable {
        case oscar, emmy, goldenPalm, goldenLion, goldenBear, goldenGlobe, bafta, actorsGuild, criticsChoice

        /// Its file in https://github.com/Kometa-Team/IMDb-Awards, named after IMDb's event.
        var file: String {
            switch self {
            case .oscar: "ev0000003"
            case .emmy: "ev0000223"
            case .goldenPalm: "ev0000147"
            case .goldenLion: "ev0000681"
            case .goldenBear: "ev0000091"
            case .goldenGlobe: "ev0000292"
            case .bafta: "ev0000123"
            case .actorsGuild: "ev0000598"
            case .criticsChoice: "ev0000133"
            }
        }

        /// The prizes that count in that file. A festival gives dozens; only its main one has a badge.
        fileprivate var prizes: Set<String> {
            switch self {
            case .oscar: ["oscar"]
            case .emmy: ["primetime emmy"]
            case .goldenPalm: ["palme d'or"]
            case .goldenLion: ["golden lion"]
            case .goldenBear: ["golden berlin bear"]
            case .goldenGlobe: ["golden globe"]
            case .bafta: ["bafta film award", "bafta tv award"]
            case .actorsGuild: ["actor"]
            case .criticsChoice: ["critics choice award"]
            }
        }

        var isFestival: Bool { [.goldenPalm, .goldenLion, .goldenBear].contains(self) }
    }

    /// What it was for, the most telling first. The files word each differently for every event and year.
    enum Category: String, Codable, CaseIterable, Sendable {
        case picture, dramaSeries, comedySeries, limitedSeries, televisionMovie, animatedFilm, animatedSeries
        case internationalFilm, documentary, director, actor, actress, supportingActor, supportingActress, cast
        case screenplay, score, song, cinematography, visualEffects, editing, sound, productionDesign, costumes, makeup
    }

    let event: Event
    let year: Int
    let won: Bool
    /// Nil for one of the many small categories: the badge then leaves it out.
    let category: Category?

    /// A win before a nomination, then the bigger award, then the bigger category, then the newer one.
    func outranks(_ other: HeroAward) -> Bool { rank.lexicographicallyPrecedes(other.rank) }

    private var rank: [Int] {
        [won ? 0 : 1, Event.allCases.firstIndex(of: event) ?? 0,
         category.flatMap(Category.allCases.firstIndex(of:)) ?? Category.allCases.count, -year]
    }

    /// The best of a title's awards. A win and a nomination are kept apart, as nominations can be turned off.
    struct Best: Codable, Equatable, Sendable {
        var win: HeroAward?
        var nomination: HeroAward?

        mutating func add(_ award: HeroAward) {
            if award.won {
                if win.map(award.outranks) ?? true { win = award }
            } else if nomination.map(award.outranks) ?? true {
                nomination = award
            }
        }

        mutating func add(_ other: Best) {
            [other.win, other.nomination].compactMap { $0 }.forEach { add($0) }
        }
    }

    // MARK: - Reading a file

    /// Reads one event's file into the best award of each IMDb ID. The files are YAML in one fixed layout, four levels by
    /// indentation: year, prize, category, then "nominee: [tt1, tt2]" and "winner: [tt1]". Lines in another shape are skipped.
    static func read(_ text: String, event: Event) -> [String: Best] {
        let prizes = event.prizes
        var found: [String: Best] = [:]
        var year = 0, counts = false, skipsCategory = false
        var category: Category?
        for line in text.utf8.split(separator: UInt8(ascii: "\n")) {
            let indent = line.prefix { $0 == UInt8(ascii: " ") }.count
            switch indent {
            case 0:
                year = Int(String(decoding: line.drop { !isDigit($0) }.prefix(while: isDigit), as: UTF8.self)) ?? 0
                counts = false
            case 2:
                counts = year > 1900 && prizes.contains(name(line))
            case 4 where counts:
                let raw = name(line)
                category = event.isFestival ? nil : Category(raw)
                // A festival's main prize for short films is another one.
                skipsCategory = event.isFestival && ["short", "immersive", "vr", "honorary", "spéciale"].contains { raw.contains($0) }
            case 6 where counts && !skipsCategory:
                let entry = line.dropFirst(6)
                let won = entry.starts(with: "winner:".utf8)
                guard won || entry.starts(with: "nominee:".utf8) else { continue }
                let award = HeroAward(event: event, year: year, won: won, category: category)
                for id in entry.split(whereSeparator: { !isDigit($0) && $0 != UInt8(ascii: "t") }) where id.starts(with: "tt".utf8) {
                    found[String(decoding: id, as: UTF8.self), default: Best()].add(award)
                }
            default: break
            }
        }
        return found
    }

    private static func isDigit(_ byte: UInt8) -> Bool { byte >= 48 && byte <= 57 }

    /// "  'best film':  # note" is "best film".
    private static func name(_ line: Substring.UTF8View.SubSequence) -> String {
        var text = String(decoding: line, as: UTF8.self).trimmingCharacters(in: .whitespaces)
        if let comment = text.range(of: ":  #") ?? text.range(of: ": #") { text = String(text[..<comment.lowerBound]) }
        if text.hasSuffix(":") { text.removeLast() }
        if text.count > 1, let quote = text.first, quote == "'" || quote == "\"", text.last == quote {
            text = String(text.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
        }
        return text.lowercased()
    }
}

nonisolated extension HeroAward.Category {
    /// The category behind one of the files' many wordings; nil for a small one.
    init?(_ raw: String) {
        func has(_ words: String...) -> Bool { words.contains { raw.contains($0) } }
        let isFilm = !has("series", "television", "program", "special", "tv")
        let found: Self? = switch true {
        case has("short", "stunt", "young", "guest", "casting", "game", "debut", "commercial", "reality", "host"): nil
        case ["best motion picture of the year", "best picture", "best film", "best motion picture - drama",
              "best motion picture - musical or comedy", "best film from any source"].contains(raw): .picture
        case ["outstanding drama series", "best drama series", "best television series - drama"].contains(raw): .dramaSeries
        case ["outstanding comedy series", "best comedy series", "best television series - musical or comedy"].contains(raw): .comedySeries
        case has("actress", "female actor") && has("supporting"): .supportingActress
        case has("actress", "female actor"): .actress
        case has("actor") && has("supporting"): .supportingActor
        case has("actor"): .actor
        case has("performance by an ensemble", "performance by a cast", "acting ensemble"): .cast
        case has("limited series", "miniseries", "limited or anthology series")
            && !has("directing", "director", "writing", "music", "sound", "editing", "cinemat", "costume", "design", "makeup", "hair", "effects"):
            .limitedSeries
        case raw == "outstanding television movie" || raw == "outstanding made for television movie" || raw == "best movie made for television":
            .televisionMovie
        case isFilm && has("animated"): .animatedFilm
        case raw == "best animated series" || raw == "outstanding animated program": .animatedSeries
        case isFilm && has("international feature", "foreign language", "non-english", "not in the english"): .internationalFilm
        case isFilm && has("documentary"): .documentary
        case has("art direct", "music direct"): nil
        case has("directing", "director"): .director
        case has("screenplay", "writing"): .screenplay
        case has("song", "lyrics"): .song
        case has("score"): .score
        case has("cinematography"): .cinematography
        case has("visual effects"): .visualEffects
        case has("sound"): .sound
        case has("editing"): .editing
        case has("production design"): .productionDesign
        case has("costume"): .costumes
        case has("makeup", "make up", "hair"): .makeup
        default: nil
        }
        guard let found else { return nil }
        self = found
    }
}
