// swift-tools-version: 6.1

import PackageDescription

// Plex API code and models. No UIKit, SwiftUI or AVFoundation imports, so the tests run on Linux.
let package = Package(
    name: "PlexKit",
    platforms: [
        .iOS(.v18),
        .tvOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(name: "PlexKit", targets: ["PlexKit"]),
    ],
    targets: [
        .target(name: "PlexKit"),
        .testTarget(name: "PlexKitTests", dependencies: ["PlexKit"]),
    ],
    swiftLanguageModes: [.v6]
)
