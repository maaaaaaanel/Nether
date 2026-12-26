// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Combine
import UIKit

/// The one label above the logo of a movie's or show's page: news about its episodes, or its award. The switches in
/// Appearance decide, as on Home (`HeroBadges`).
@MainActor
final class DetailHeroLabel {
    let view = HeroLabelView()
    private var owner: (ref: MediaItemRef, isShow: Bool)?
    private var task: Task<Void, Never>?
    private var settings = HeroBadgeSettings.snapshot
    private var observer: AnyCancellable?

    init() {
        view.isHidden = true
        observer = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, self.settings != HeroBadgeSettings.snapshot else { return }
                self.settings = HeroBadgeSettings.snapshot
                self.load()
            }
    }

    func show(_ item: MediaItem?) {
        owner = item.flatMap { $0.isMetadataOnly ? nil : HeroBadges.owner(of: $0) }
        load()
    }

    private func load() {
        task?.cancel()
        guard let owner else { return render(nil) }
        let known = HeroBadges.shared.known(owner.ref)
        render(known)
        task = Task { [weak self] in
            let found = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow)
            guard !Task.isCancelled, let self, self.owner?.ref == owner.ref, found != known else { return }
            self.render(found)
            guard !self.view.isHidden else { return }
            self.view.alpha = 0
            UIView.animate(withDuration: 0.35) { self.view.alpha = 1 }
        }
    }

    private func render(_ badges: HeroBadges.Badges?) {
        let text: String? = switch badges?.single {
        case .award(let award): award.line
        case .episodes(let episodes): episodes.title
        case nil: nil
        }
        view.alpha = 1
        view.text = text
        view.isHidden = text == nil
    }
}
