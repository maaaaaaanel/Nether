// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Settings > Playback > HDR10+ as Dolby Vision, for a TV that has Dolby Vision but no HDR10+. Off by default, as in the
/// engine. Per device and never synced, like the Dolby Vision setting: it depends on the TV. Applies from the next title.
///
/// Only Apple TV has the setting (owner, 2026-12-31): recent iPhones play HDR10+ on their own screen, where converting would only
/// lose its tone curves. Elsewhere it is never set, so it stays off.
///
/// `EngineOptions.apply` hands it to the engine (`convertsHDR10PlusToDolbyVision`), which does nothing on a screen without
/// Dolby Vision, for a film without HDR10+, for one that has Dolby Vision of its own, or in Live TV.
enum HDR10PlusSetting {
    static let key = "nether.hdr10PlusAsDolbyVision"

    static var isOn: Bool { UserDefaults.standard.bool(forKey: key) }

    /// The engine converts on its AVPlayer path only. Passthrough and Video Processing play on the other one, and by then
    /// the TV has already been switched to Dolby Vision. So the engine is not asked to convert with either of them.
    static func converts(isOn: Bool, passesAudioThrough: Bool, processesVideo: Bool) -> Bool {
        isOn && !passesAudioThrough && !processesVideo
    }

    /// The text beside the setting.
    static var detail: String {
        if isOn, EngineOptions.passesAudioThrough {
            return String(localized: "Off while Audio Output is Passthrough, as the two can't be combined. Choose another Audio Output to play HDR10+ films in Dolby Vision.")
        }
        return String(localized: "Plays HDR10+ films in Dolby Vision, with the brightness set for each scene. For screens with Dolby Vision but no HDR10+. Applies from the next title.")
    }
}
