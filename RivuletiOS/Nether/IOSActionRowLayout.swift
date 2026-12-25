// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// A page's main button beside its round buttons. When those leave less room than the main button's shortest label needs,
/// the main button takes a line of its own above them, so it is never cut off, in any language or text size.
struct IOSActionRowLayout: Layout {
    enum Role { case main, circles, shortestMain }

    struct RoleKey: LayoutValueKey {
        static let defaultValue = Role.circles
    }

    /// Accessibility text sizes always use two lines.
    var alwaysStacks = false
    private let spacing: CGFloat = 12

    private struct Plan {
        var size = CGSize.zero
        var main: CGRect?
        var circles = CGRect.zero
    }

    private func plan(_ proposal: ProposedViewSize, _ subviews: Subviews) -> Plan {
        func first(_ role: Role) -> LayoutSubview? { subviews.first { $0[RoleKey.self] == role } }
        let circles = first(.circles)?.sizeThatFits(.unspecified) ?? .zero
        guard let main = first(.main) else {
            return Plan(size: circles, main: nil, circles: CGRect(origin: .zero, size: circles))
        }
        let gap = circles.width > 0 ? spacing : 0
        let ideal = main.sizeThatFits(.unspecified).width + gap + circles.width
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? ideal
        let room = width - gap - circles.width
        let needed = first(.shortestMain)?.sizeThatFits(.unspecified).width ?? 0

        if !alwaysStacks, room >= needed {
            let height = main.sizeThatFits(ProposedViewSize(width: room, height: nil)).height
            let total = max(height, circles.height)
            return Plan(size: CGSize(width: width, height: total),
                        main: CGRect(x: 0, y: (total - height) / 2, width: room, height: height),
                        circles: CGRect(x: room + gap, y: (total - circles.height) / 2, width: circles.width, height: circles.height))
        }
        let height = main.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        let top = circles.height > 0 ? height + spacing : height
        return Plan(size: CGSize(width: width, height: top + circles.height),
                    main: CGRect(x: 0, y: 0, width: width, height: height),
                    circles: CGRect(x: (width - circles.width) / 2, y: top, width: circles.width, height: circles.height))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        plan(proposal, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = plan(ProposedViewSize(width: bounds.width, height: nil), subviews)
        for subview in subviews {
            // The measuring copy is hidden; it only needs a place.
            let frame = switch subview[RoleKey.self] {
            case .main, .shortestMain: plan.main ?? .zero
            case .circles: plan.circles
            }
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(frame.size))
        }
    }
}
