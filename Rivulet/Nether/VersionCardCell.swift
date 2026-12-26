// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

/// A card of the Versions row on a movie's page: the resolution, and beside it what tells this file from the others.
/// Select plays it. The check marks the one Play starts.
final class VersionCardCell: UICollectionViewCell {
    static let reuseID = "VersionCardCell"
    static let width = MediaRowMetrics.gridWidth(columns: 3)
    /// Kept free above and below the card, so the row rests and lands where a row of trailers does.
    static let reserve = MediaRowMetrics.focusGrowth / 2
    private static let lineHeight: CGFloat = 27

    /// Tall enough for the card with the most lines; a lone line of text still leaves a card of some height.
    static func height(for cards: [VersionCard]) -> CGFloat {
        let lines = cards.map { $0.text(withResolution: $0.resolution == nil).details.count }.max() ?? 0
        return 64 + CGFloat(max(lines, 2)) * lineHeight + 2 * reserve
    }

    private let card = UIView()
    private let picture = UIView()
    private let resolution = UILabel()
    private let check = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))
    private let title = UILabel()
    private let details = UILabel()
    private var textLeading: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        card.backgroundColor = UIColor(white: 1, alpha: 0.09)
        card.layer.cornerRadius = 16
        card.layer.cornerCurve = .continuous
        card.clipsToBounds = true
        picture.backgroundColor = UIColor(white: 1, alpha: 0.08)

        resolution.font = .systemFont(ofSize: 34, weight: .bold)
        resolution.textColor = .white
        resolution.textAlignment = .center
        resolution.adjustsFontSizeToFitWidth = true
        resolution.minimumScaleFactor = 0.6

        title.font = .systemFont(ofSize: 25, weight: .semibold)
        title.textColor = .white
        details.font = .systemFont(ofSize: 21, weight: .medium)
        details.textColor = UIColor.white.withAlphaComponent(0.6)
        details.numberOfLines = 0

        check.tintColor = .white
        check.contentMode = .scaleAspectFit
        check.setContentHuggingPriority(.required, for: .horizontal)
        check.setContentCompressionResistancePriority(.required, for: .horizontal)
        check.preferredSymbolConfiguration = .init(pointSize: 21, weight: .semibold)

        let head = UIStackView(arrangedSubviews: [title, check, UIView()])
        head.spacing = 10
        head.alignment = .center
        let text = UIStackView(arrangedSubviews: [head, details])
        text.axis = .vertical
        text.spacing = 4

        for view in [card, picture, resolution, text] { view.translatesAutoresizingMaskIntoConstraints = false }
        contentView.addSubview(card)
        card.addSubview(picture)
        picture.addSubview(resolution)
        card.addSubview(text)
        textLeading = text.leadingAnchor.constraint(equalTo: card.leadingAnchor)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Self.reserve),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Self.reserve),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            picture.topAnchor.constraint(equalTo: card.topAnchor),
            picture.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            picture.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            picture.widthAnchor.constraint(equalToConstant: Self.pictureWidth),
            resolution.centerYAnchor.constraint(equalTo: picture.centerYAnchor),
            resolution.leadingAnchor.constraint(equalTo: picture.leadingAnchor, constant: 10),
            resolution.trailingAnchor.constraint(equalTo: picture.trailingAnchor, constant: -10),
            text.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            textLeading,
            text.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("VersionCardCell is not Storyboard-backed") }

    private static let pictureWidth: CGFloat = 136

    func configure(_ version: VersionCard) {
        let text = version.text(withResolution: version.resolution == nil)
        resolution.text = version.resolution
        picture.isHidden = version.resolution == nil
        textLeading.constant = version.resolution == nil ? 20 : Self.pictureWidth + 20
        title.text = text.title
        check.isHidden = !version.isDefault

        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = Self.lineHeight
        paragraph.maximumLineHeight = Self.lineHeight
        // Each detail keeps to its own line; a long file name loses its middle.
        paragraph.lineBreakMode = .byTruncatingMiddle
        details.attributedText = NSAttributedString(string: text.details.joined(separator: "\n"),
                                                    attributes: [.paragraphStyle: paragraph])
        details.isHidden = text.details.isEmpty

        accessibilityLabel = ([version.resolution, text.title] + text.details).compactMap { $0 }.joined(separator: ", ")
        accessibilityHint = version.isDefault ? String(localized: "Plays by default") : String(localized: "Plays this version")
    }

    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        super.didUpdateFocus(in: context, with: coordinator)
        let focused = context.nextFocusedView === self
        coordinator.addCoordinatedAnimations { [card] in
            card.backgroundColor = UIColor(white: 1, alpha: focused ? 0.25 : 0.09)
            card.transform = focused ? CGAffineTransform(scaleX: 1.05, y: 1.05) : .identity
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        card.transform = .identity
        card.backgroundColor = UIColor(white: 1, alpha: 0.09)
    }
}
