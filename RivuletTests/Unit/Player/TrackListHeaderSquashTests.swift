// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  TrackListHeaderSquashTests.swift
//  RivuletTests
//
//  An overflowing Subtitles panel scrolls its list instead of squashing the
//  header: the list's self-sizing height must not tie the header label's
//  compression resistance. Same tie as `InfoSheetOverflowTests`.
//

import XCTest
import UIKit
@testable import Rivulet

final class TrackListHeaderSquashTests: XCTestCase {

    func testHeaderKeepsItsHeightWhenTheListOverflowsTheCap() {
        let rows = [CardTrackListView.Row(title: "Off", subtitle: nil, trackId: nil, isSelected: true)]
            + (1...3).map {
                CardTrackListView.Row(title: "English \($0)", subtitle: "English • SRT",
                                      trackId: $0, isSelected: false)
            }
        let stepper = CardStepperConfig(title: "Delay", value: { "0 ms" }, onStep: { _ in })
        let list = CardTrackListView(header: "Subtitles", rows: rows,
                                     steppers: [stepper, stepper], onSelect: { _ in })

        // Capped, not fixed, like the panel (see InfoSheetOverflowTests).
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 480, height: 2000))
        list.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(list)
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: host.topAnchor),
            list.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            list.widthAnchor.constraint(equalToConstant: 480),
            list.heightAnchor.constraint(lessThanOrEqualToConstant: PlayerRailPanelView.fullContentHeight),
        ])
        host.layoutIfNeeded()

        guard let header = list.subviews.compactMap({ $0 as? UILabel }).first(where: { $0.text == "Subtitles" }),
              let scroll = list.subviews.compactMap({ $0 as? UIScrollView }).first
        else { return XCTFail("header label or scroll view missing") }

        XCTAssertGreaterThan(scroll.contentSize.height, scroll.bounds.height,
                             "fixture must overflow the cap or the test proves nothing")
        XCTAssertEqual(header.frame.height, header.intrinsicContentSize.height, accuracy: 0.5,
                       "header was squashed instead of the list scrolling")
    }
}

final class CardChoiceSubmenuScrollTests: XCTestCase {

    /// Issue #354: with many audio tracks the list is scrolled down when
    /// Enhance Dialogue is chosen. The short submenu then opened scrolled past
    /// its own end, so the card looked empty.
    func testOpeningAChoiceResetsTheScrollOffset() {
        let rows = (1...30).map {
            CardTrackListView.Row(title: "Track \($0)", subtitle: nil, trackId: $0, isSelected: false)
        }
        let choice = CardChoiceConfig(title: "Enhance Dialogue", options: ["Off", "Low", "High"],
                                      selected: { 0 }, onSelect: { _ in })
        let list = CardTrackListView(header: "Audio", rows: rows, choices: [choice], onSelect: { _ in })

        let host = UIView(frame: CGRect(x: 0, y: 0, width: 480, height: 2000))
        list.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(list)
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: host.topAnchor),
            list.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            list.widthAnchor.constraint(equalToConstant: 480),
            list.heightAnchor.constraint(lessThanOrEqualToConstant: PlayerRailPanelView.fullContentHeight),
        ])
        host.layoutIfNeeded()

        guard let scroll = list.subviews.compactMap({ $0 as? UIScrollView }).first,
              let stack = scroll.subviews.compactMap({ $0 as? UIStackView }).first,
              let choiceRow = stack.arrangedSubviews.last as? CardTrackRowButton
        else { return XCTFail("scroll view or choice row missing") }

        scroll.contentOffset = CGPoint(x: 0, y: scroll.contentSize.height - scroll.bounds.height)
        choiceRow.onTap?()
        host.layoutIfNeeded()

        XCTAssertEqual(scroll.contentOffset.y, 0, accuracy: 0.5)
    }

    /// Nether: tvOS saves the level after the menu is back, so `selected` still answers with the old one.
    func testAPickedOptionShowsBeforeTheSystemHasSavedIt() throws {
        let choice = CardChoiceConfig(title: "Enhance Dialogue", options: ["Off", "Enhance", "Isolate"],
                                      selected: { 0 }, onSelect: { _ in })
        let list = CardTrackListView(header: "Audio", rows: [], choices: [choice], onSelect: { _ in })
        let scroll = try XCTUnwrap(list.subviews.compactMap { $0 as? UIScrollView }.first)
        let stack = try XCTUnwrap(scroll.subviews.compactMap { $0 as? UIStackView }.first)
        func buttons() -> [CardTrackRowButton] { stack.arrangedSubviews.compactMap { $0 as? CardTrackRowButton } }

        buttons()[0].onTap?()
        buttons()[1].onTap?()
        XCTAssertEqual(buttons().map(\.row.subtitle), ["Enhance"])

        buttons()[0].onTap?()
        XCTAssertEqual(buttons().map(\.row.isSelected), [false, true, false])
    }
}
