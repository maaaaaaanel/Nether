// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

/// The first critic's words on the About card row of a movie's or show's page. Select opens the scores with every review.
final class CriticReviewsCard: UIView {
    private let mark = UIImageView()
    private let byline = UILabel()
    private let excerpt = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        let title = UILabel()
        title.text = String(localized: "Critic Reviews")
        title.font = .systemFont(ofSize: 23, weight: .semibold)
        title.textColor = UIColor.white.withAlphaComponent(0.55)
        title.numberOfLines = 1

        byline.font = .systemFont(ofSize: 25, weight: .bold)
        byline.textColor = .white
        byline.numberOfLines = 1
        mark.contentMode = .scaleAspectFit
        mark.preferredSymbolConfiguration = .init(pointSize: 21, weight: .semibold)
        mark.setContentHuggingPriority(.required, for: .horizontal)
        mark.setContentCompressionResistancePriority(.required, for: .horizontal)
        // The card sets the width, never the text: a long byline must not push past its edge.
        for label in [title, byline, excerpt] { label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) }
        byline.lineBreakMode = .byTruncatingTail
        let head = UIStackView(arrangedSubviews: [mark, byline])
        head.spacing = 8
        head.alignment = .center

        excerpt.font = .systemFont(ofSize: 23, weight: .medium)
        excerpt.textColor = UIColor.white.withAlphaComponent(0.85)
        excerpt.numberOfLines = 6
        excerpt.lineBreakMode = .byTruncatingTail

        let stack = UIStackView(arrangedSubviews: [title, head, excerpt])
        stack.axis = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(12, after: head)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("CriticReviewsCard is not Storyboard-backed") }

    func configure(_ review: CriticReview?) {
        mark.isHidden = review?.verdict == nil
        if let verdict = review?.verdict {
            mark.image = UIImage(systemName: verdict.symbol)
            mark.tintColor = verdict == .fresh ? .systemGreen : .systemRed
            mark.isAccessibilityElement = true
            mark.accessibilityLabel = verdict.label
        }
        byline.text = review?.byline
        byline.isHidden = review?.byline == nil
        excerpt.text = review?.excerpt
    }
}
