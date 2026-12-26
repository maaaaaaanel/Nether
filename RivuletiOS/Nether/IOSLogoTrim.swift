// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

extension UIImage {
    /// The logo without its transparent margin.
    var trimmedLogo: UIImage {
        LogoTrim.trimmed(self, pixels: cgImage) { UIImage(cgImage: $0, scale: scale, orientation: imageOrientation) }
    }
}
