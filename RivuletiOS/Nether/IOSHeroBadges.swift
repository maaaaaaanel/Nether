// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The label above a title's logo: news about its episodes or, where the full badge has no room, its award.
struct IOSHeroLabel: View {
    let label: HeroBadges.Badges.Single

    var body: some View {
        HStack(spacing: 5) {
            switch label {
            case .award(let award):
                Image(systemName: "laurel.leading")
                Text(verbatim: award.line)
                Image(systemName: "laurel.trailing")
            case .episodes(let episodes):
                Text(verbatim: episodes.title)
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .shadow(color: .black.opacity(0.6), radius: 5)
        .accessibilityElement(children: .combine)
    }
}

/// An iPad's award badge, as on Apple TV (`HeroAwardView`): three lines between two laurel branches.
struct IOSHeroAwardBadge: View {
    let award: HeroAward

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "laurel.leading").font(.system(size: 46))
            VStack(spacing: 1) {
                Text(verbatim: award.headline).font(.footnote.weight(.medium))
                Text(verbatim: award.event.title).font(.headline.bold())
                if let category = award.category { Text(verbatim: category.title).font(.footnote.weight(.medium)) }
            }
            .multilineTextAlignment(.center)
            Image(systemName: "laurel.trailing").font(.system(size: 46))
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .fixedSize()
        .shadow(color: .black.opacity(0.6), radius: 6)
        .accessibilityElement(children: .combine)
    }
}

/// Account > Home: which labels the top of Home has. The same settings as on Apple TV.
struct IOSHeroBadgeSettings: View {
    @AppStorage(HeroBadgeSettings.awardsKey) private var awards = HeroBadgeSettings.Awards.all.rawValue
    @AppStorage(HeroBadgeSettings.newEpisodesKey) private var newEpisodes = true
    @AppStorage(HeroBadgeSettings.allEpisodesKey) private var allEpisodes = true

    var body: some View {
        Section {
            Picker("Award Badges", selection: $awards) {
                ForEach(HeroBadgeSettings.Awards.allCases, id: \.rawValue) { Text(verbatim: $0.title).tag($0.rawValue) }
            }
            Toggle("New Episode Dates", isOn: $newEpisodes)
            Toggle("All Episodes Available", isOn: $allEpisodes)
        } header: {
            Text("Hero Labels")
        } footer: {
            Text("Shown with a title at the top of Home: its biggest award, when its next episode airs, and whether your server has every episode of a finished season. Awards come from IMDb, and air dates from TVmaze.")
        }
    }
}
