// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

// The words of the labels at the top of Home.

nonisolated extension HeroAward {
    /// "2027 Nominee", the badge's first line.
    var headline: String {
        won ? String(localized: "\(String(year)) Winner") : String(localized: "\(String(year)) Nominee")
    }

    /// "2027 Oscar Nominee", for a narrow screen. The award's name comes second.
    var line: String {
        won ? String(localized: "\(String(year)) \(event.title) Winner") : String(localized: "\(String(year)) \(event.title) Nominee")
    }
}

nonisolated extension HeroAward.Event {
    var title: String {
        switch self {
        case .oscar: String(localized: "Oscar")
        case .emmy: "Emmy"
        case .goldenPalm: String(localized: "Palme d'Or")
        case .goldenLion: String(localized: "Golden Lion")
        case .goldenBear: String(localized: "Golden Bear")
        case .goldenGlobe: String(localized: "Golden Globe")
        case .bafta: "BAFTA"
        case .actorsGuild: String(localized: "SAG Award")
        case .criticsChoice: String(localized: "Critics Choice Award")
        }
    }
}

nonisolated extension HeroAward.Category {
    var title: String {
        switch self {
        case .picture: String(localized: "Best Picture")
        case .dramaSeries: String(localized: "Best Drama Series")
        case .comedySeries: String(localized: "Best Comedy Series")
        case .limitedSeries: String(localized: "Best Limited Series")
        case .televisionMovie: String(localized: "Best Television Movie")
        case .animatedFilm: String(localized: "Best Animated Film")
        case .animatedSeries: String(localized: "Best Animated Series")
        case .internationalFilm: String(localized: "Best International Film")
        case .documentary: String(localized: "Best Documentary")
        case .director: String(localized: "Best Director")
        case .actor: String(localized: "Best Actor")
        case .actress: String(localized: "Best Actress")
        case .supportingActor: String(localized: "Best Supporting Actor")
        case .supportingActress: String(localized: "Best Supporting Actress")
        case .cast: String(localized: "Best Cast")
        case .screenplay: String(localized: "Best Screenplay")
        case .score: String(localized: "Best Score")
        case .song: String(localized: "Best Song")
        case .cinematography: String(localized: "Best Cinematography")
        case .visualEffects: String(localized: "Best Visual Effects")
        case .editing: String(localized: "Best Editing")
        case .sound: String(localized: "Best Sound")
        case .productionDesign: String(localized: "Best Production Design")
        case .costumes: String(localized: "Best Costume Design")
        case .makeup: String(localized: "Best Makeup and Hair")
        }
    }
}

nonisolated extension HeroEpisodes.Label {
    var title: String {
        switch self {
        case .today: String(localized: "New Episode Today")
        case .tomorrow: String(localized: "New Episode Tomorrow")
        case .weekly(let date): String(localized: "New Episode Every \(date.formatted(.dateTime.weekday(.wide)))")
        case .weekday(let date): String(localized: "New Episode on \(date.formatted(.dateTime.weekday(.wide)))")
        case .day(let date): String(localized: "New Episode on \(date.formatted(.dateTime.month(.wide).day()))")
        case .allAvailable: String(localized: "All Episodes Available")
        }
    }
}
