// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

extension UIImage {
    /// The logo without its transparent margin.
    var trimmedLogo: UIImage {
        LogoTrim.trimmed(self, pixels: cgImage) { UIImage(cgImage: $0, scale: scale, orientation: imageOrientation) }
    }
}

/// A title's logo at the top of Home or of its page. As large as the logo is drawn: a plain image view keeps its full height
/// for a wide logo, which then sits in the middle of it with a gap above and below.
final class HeroLogoView: UIImageView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentMode = .scaleAspectFit
        setContentHuggingPriority(.defaultHigh, for: .vertical)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("HeroLogoView is not Storyboard-backed") }

    override var image: UIImage? {
        get { super.image }
        set {
            super.image = newValue?.trimmedLogo
            invalidateIntrinsicContentSize()
        }
    }

    override var intrinsicContentSize: CGSize {
        guard let size = image?.size, size.width > 0, size.height > 0 else { return super.intrinsicContentSize }
        let scale = min(1, HeroSlideView.maxLogoWidth / size.width, HeroSlideView.maxLogoHeight / size.height)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }
}
