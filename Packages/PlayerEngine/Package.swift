// swift-tools-version: 6.1

import PackageDescription

// Nether's only door to AetherEngine.
//
// AetherEngine's optional components are SwiftPM traits, set on the package dependency. Xcode 26.3's
// project format has no reliable place for them and XcodeGen cannot express them, so this small local
// package sets them and re-exports the engine (workaround 2 in AetherEngine's docs/installation.md).
//
// The version is exact on purpose. When it changes, also update App/Shared/Settings/Licences.swift, the
// licence texts and Package.resolved; Scripts/check_project.py fails until they agree.
var engineTraits: Set<Package.Dependency.Trait> = [
    "DualLayerDolbyVision",
    "TrueHDObjectAudio",
]

// Swift 6.2 (Xcode 26.3) rejects one line of AetherEngine's DTS:X code: "sending value of non-Sendable type"
// in SoftwareAudioProducerFactory.swift. Every release sampled from 7.48.0 to 7.85.0 has it. Xcode 27 builds, which are the
// official ones, include DTS:X; a build from Xcode 26.3 plays DTS:X without its height channels.
#if compiler(>=6.4)
engineTraits.insert("DTSXObjectAudio")
#endif

let package = Package(
    name: "PlayerEngine",
    platforms: [
        .iOS(.v18),
        .tvOS(.v18),
    ],
    products: [
        .library(name: "PlayerEngine", targets: ["PlayerEngine"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/superuser404notfound/AetherEngine",
            exact: "7.85.0",
            traits: engineTraits
        ),
    ],
    targets: [
        .target(
            name: "PlayerEngine",
            dependencies: [.product(name: "AetherEngine", package: "AetherEngine")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
