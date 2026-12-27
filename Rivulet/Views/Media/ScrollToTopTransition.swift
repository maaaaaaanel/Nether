// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit

@MainActor
enum ScrollToTopTransition {
    /// Settle layout and focus first, then draw the scroll on presentation layers.
    /// Animating the offset itself lets the focus engine land on a passing row.
    static func perform(in scrollView: UIScrollView, updates: () -> Void, completion: @escaping () -> Void = {}) {
        let distance = min(scrollView.contentOffset.y + scrollView.adjustedContentInset.top, scrollView.bounds.height)
        let snapshot = distance > 1 && !UIAccessibility.isReduceMotionEnabled
            ? scrollView.snapshotView(afterScreenUpdates: false) : nil
        updates()
        guard let snapshot, let container = scrollView.superview else { completion(); return }
        snapshot.frame = scrollView.frame
        container.insertSubview(snapshot, aboveSubview: scrollView)
        // Nether: both are see-through, so each part of the page may be in one of them only: the page down to its
        // bottom edge, the picture below that. Rows that reach past the edge showed twice, as did all of a short return.
        let below = CALayer()
        below.backgroundColor = UIColor.black.cgColor
        below.frame = CGRect(x: 0, y: snapshot.bounds.height - distance, width: snapshot.bounds.width, height: distance)
        snapshot.layer.mask = below
        // Only the bottom is cut: focused tiles may grow past the other edges.
        let above = CALayer()
        above.backgroundColor = UIColor.black.cgColor
        above.frame = CGRect(x: scrollView.bounds.minX - 500, y: scrollView.bounds.minY - 500,
                             width: scrollView.bounds.width + 1000, height: scrollView.bounds.height + 500)
        if scrollView.layer.mask == nil { scrollView.layer.mask = above }
        CATransaction.begin()
        CATransaction.setCompletionBlock {
            snapshot.removeFromSuperview()
            if scrollView.layer.mask === above { scrollView.layer.mask = nil }
            completion()
        }
        for (layer, from, to) in [(scrollView.layer, -distance, 0), (snapshot.layer, 0, distance)] {
            let slide = CABasicAnimation(keyPath: "transform.translation.y")
            slide.fromValue = from
            slide.toValue = to
            slide.duration = 0.35
            slide.timingFunction = CAMediaTimingFunction(controlPoints: 0.33, 1, 0.68, 1)
            layer.add(slide, forKey: "returnToTop")
        }
        snapshot.layer.transform = CATransform3DMakeTranslation(0, distance, 0)
        CATransaction.commit()
    }
}
