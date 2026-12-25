// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Combine
import UIKit

/// The labels of a slide at the top of Home: news about episodes above the logo, and the award at the right, as in Apple's
/// TV app. Both hero slides use it. The stack grows upward, so nothing below moves when a label arrives late.
@MainActor
final class HeroSlideBadges {
    private let episodeLabel = HeroLabelView()
    private let awardView = HeroAwardView()
    private var shown: (ref: MediaItemRef, isShow: Bool)?
    private var task: Task<Void, Never>?
    private var settings = HeroBadgeSettings.snapshot
    private var observer: AnyCancellable?

    init() {
        observer = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.settingsChanged() }
    }

    func install(in slide: UIView, stack: UIStackView) {
        episodeLabel.isHidden = true
        stack.insertArrangedSubview(episodeLabel, at: 0)

        awardView.translatesAutoresizingMaskIntoConstraints = false
        awardView.isHidden = true
        slide.addSubview(awardView)
        NSLayoutConstraint.activate([
            awardView.trailingAnchor.constraint(equalTo: slide.trailingAnchor),
            awardView.bottomAnchor.constraint(equalTo: slide.bottomAnchor),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: awardView.leadingAnchor, constant: -60)
        ])
    }

    /// Shows the labels of the slide's movie or show; nil clears them.
    func show(_ owner: (ref: MediaItemRef, isShow: Bool)?) {
        task?.cancel()
        shown = owner
        guard let owner else { return render(nil) }
        let known = HeroBadges.shared.known(owner.ref)
        render(known)
        task = Task { [weak self] in
            let found = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow)
            guard !Task.isCancelled, let self, self.shown?.ref == owner.ref, found != known else { return }
            self.render(found)
            for view in [self.episodeLabel, self.awardView] where !view.isHidden {
                view.alpha = 0
                UIView.animate(withDuration: 0.35) { view.alpha = 1 }
            }
        }
    }

    private func render(_ badges: HeroBadges.Badges?) {
        episodeLabel.alpha = 1
        awardView.alpha = 1
        episodeLabel.text = badges?.episodes?.title
        episodeLabel.isHidden = badges?.episodes == nil
        awardView.award = badges?.award
        awardView.isHidden = badges?.award == nil
    }

    private func settingsChanged() {
        guard settings != HeroBadgeSettings.snapshot else { return }
        settings = HeroBadgeSettings.snapshot
        show(shown)
    }

    /// The movie or show of a slide that comes from the selected Plex server.
    static func owner(of item: PlexMetadata?) -> (ref: MediaItemRef, isShow: Bool)? {
        guard let item, let server = MediaProviderRegistry.shared.plexProvider?.id else { return nil }
        let key: String? = switch item.type {
        case "movie", "show": item.ratingKey
        case "season": item.parentRatingKey
        case "episode": item.grandparentRatingKey
        default: nil
        }
        guard let key, !key.isEmpty else { return nil }
        return (MediaItemRef(providerID: server, itemID: key), item.type != "movie")
    }

    /// Asks for the labels of the slide that comes next.
    static func prepare(_ owner: (ref: MediaItemRef, isShow: Bool)?) {
        guard let owner else { return }
        Task { _ = await HeroBadges.shared.badges(for: owner.ref, isShow: owner.isShow) }
    }
}

/// Apple's small dark label above a logo. Its proportions are measured on Apple's TV app.
@MainActor
final class HeroLabelView: UIView {
    private let label = UILabel()

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .black.withAlphaComponent(0.41)
        layer.cornerRadius = 13
        layer.cornerCurve = .continuous
        layer.borderWidth = 1.5
        layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        label.font = .systemFont(ofSize: 23, weight: .semibold)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 13),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -13),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }
}

/// "2027 Nominee / Critics Choice Award / Best Picture" between two laurel branches. Drawn from the system's symbols and
/// text: no award's logo or statuette, which belong to their owners.
@MainActor
final class HeroAwardView: UIView {
    private let headline = UILabel(), title = UILabel(), category = UILabel()

    var award: HeroAward? {
        didSet {
            headline.text = award?.headline
            title.text = award?.event.title
            category.text = award?.category?.title
            category.isHidden = award?.category == nil
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        let fonts: [(UILabel, CGFloat, UIFont.Weight)] = [(headline, 23, .medium), (title, 37, .medium), (category, 23, .medium)]
        for (label, size, weight) in fonts {
            label.font = .systemFont(ofSize: size, weight: weight)
            label.textColor = .white
            label.textAlignment = .center
        }
        let texts = UIStackView(arrangedSubviews: [headline, title, category])
        texts.axis = .vertical
        texts.alignment = .center
        texts.spacing = 2
        let row = UIStackView(arrangedSubviews: [Self.laurel("laurel.leading"), texts, Self.laurel("laurel.trailing")])
        row.alignment = .center
        row.spacing = 14
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.6
        layer.shadowRadius = 8
        layer.shadowOffset = .zero
    }

    required init?(coder: NSCoder) { fatalError() }

    private static func laurel(_ name: String) -> UIImageView {
        let image = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 74, weight: .regular))
        let view = UIImageView(image: image)
        view.tintColor = .white
        view.setContentHuggingPriority(.required, for: .horizontal)
        view.setContentCompressionResistancePriority(.required, for: .horizontal)
        return view
    }
}
