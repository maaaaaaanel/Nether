// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The small dark label above a title's logo, as in Apple's TV app: news about its episodes or, where the full badge has no room, its award.
struct IOSHeroLabel: View {
    let label: HeroBadges.Badges.Single

    private var text: String {
        switch label {
        case .award(let award): award.line
        case .episodes(let episodes): episodes.title
        }
    }

    /// Measured on Apple's TV app.
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        Text(verbatim: text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(.black.opacity(0.41), in: shape)
            .overlay(shape.strokeBorder(.white.opacity(0.18), lineWidth: 1))
    }
}

/// An iPad's award badge, as on Apple TV (`HeroAwardView`): three lines between two laurel branches.
struct IOSHeroAwardBadge: View {
    let award: HeroAward

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "laurel.leading").font(.system(size: 46))
            VStack(spacing: 1) {
                Text(verbatim: award.headline).font(.caption.weight(.medium))
                Text(verbatim: award.event.title).font(.title3.weight(.medium))
                if let category = award.category { Text(verbatim: category.title).font(.caption.weight(.medium)) }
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
