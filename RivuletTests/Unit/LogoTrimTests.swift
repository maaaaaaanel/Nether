// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

@MainActor
final class LogoTrimTests: XCTestCase {
    private func logo(_ size: CGSize, drawn: CGRect) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(drawn)
        }
    }

    func test_cutsTheMarginAndNothingElse() throws {
        let image = logo(CGSize(width: 800, height: 310), drawn: CGRect(x: 100, y: 120, width: 600, height: 90))
        let rect = try XCTUnwrap(LogoTrim.visibleRect(of: XCTUnwrap(image.cgImage)))
        XCTAssertTrue(rect.contains(CGRect(x: 100, y: 120, width: 600, height: 90)))
        XCTAssertLessThan(rect.width, 620)
        XCTAssertLessThan(rect.height, 110)
    }

    func test_leavesALogoWithoutMargin() {
        let image = logo(CGSize(width: 600, height: 90), drawn: CGRect(x: 0, y: 0, width: 600, height: 90))
        XCTAssertTrue(image.trimmedLogo === image)
    }

    /// A wide logo's view is as tall as the logo, not as tall as its box.
    func test_viewIsAsTallAsTheLogo() {
        let view = HeroLogoView(frame: .zero)
        view.image = logo(CGSize(width: 840, height: 200), drawn: CGRect(x: 0, y: 0, width: 840, height: 200))
        XCTAssertEqual(view.intrinsicContentSize.width, 420, accuracy: 0.5)
        XCTAssertEqual(view.intrinsicContentSize.height, 100, accuracy: 0.5)
    }
}
