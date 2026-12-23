/// Features that suit a personal build but would block, or need a licence for, an App Store release.
///
/// One switch controls them all: `NETHER_PERSONAL_FEATURES` in `Config/Nether.xcconfig`. Read these
/// properties instead of repeating `#if` around the app.
enum BuildFeatures {
    static var isPersonalBuild: Bool {
        #if NETHER_PERSONAL_FEATURES
        true
        #else
        false
        #endif
    }

    /// Profile 7 FEL composition evaluates steps covered by live Dolby patents, so AetherEngine advises
    /// against it in distributed apps.
    static var allowsDualLayerDolbyVision: Bool { isPersonalBuild }
}
