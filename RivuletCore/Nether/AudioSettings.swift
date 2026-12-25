// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AetherEngine
import Foundation

/// The everyday sound settings in Playback. Each one writes the Engine Options underneath it, so both screens always
/// show the same thing and nothing is stored twice. The texts are its own: plain and translated, where Engine Options is
/// English and in the engine authors' words.
enum AudioSettings {

    // MARK: - Audio Output

    enum Output: String, CaseIterable, Identifiable {
        case lossless, height, surround, passthrough

        var id: String { rawValue }

        /// Only Apple TV can send undecoded sound to a receiver.
        static var choices: [Output] { PlexAPI.platform == "tvOS" ? allCases : [.lossless, .height, .surround] }

        var title: String {
            switch self {
            case .lossless: String(localized: "Lossless")
            case .height: String(localized: "Lossless with Height")
            case .surround: String(localized: "Dolby Surround")
            case .passthrough: String(localized: "Passthrough")
            }
        }

        var detail: String {
            switch self {
            case .lossless:
                String(localized: "Plays TrueHD, DTS-HD and DTS at full quality, up to 7.1, without height channels. Needs a receiver or sound bar that takes multichannel PCM, usually over HDMI or eARC.")
            case .height:
                String(localized: "Lossless, plus the height channels of TrueHD Atmos and DTS:X. Your receiver shows Atmos for both. Best for a Dolby Atmos system.")
            case .surround:
                String(localized: "Converts sound that can't play directly to Dolby Digital Plus 5.1. For TVs and sound bars without eARC, where Lossless would only be stereo.")
            case .passthrough:
                String(localized: "Experimental. Sends sound to the receiver undecoded. Turn the volume down first: some setups, often through a TV, play loud white noise. Needs Continuous Audio Connection off.")
            }
        }
    }

    static var output: Output {
        if EngineOptions.passesAudioThrough { return .passthrough }
        if playsHeight { return .height }
        return stored("audioBridgeMode") == AudioBridgeMode.surroundCompat.rawValue ? .surround : .lossless
    }

    static func setOutput(_ output: Output) {
        if output == .passthrough {
            let saved = UserDefaults.standard.stringArray(forKey: formatsKey) ?? []
            // TrueHD can be saved from a build that could send it.
            let usable = saved.filter { id in EngineOptions.passthroughCodecs.contains { $0.rawValue == id } }
            let formats = usable.isEmpty ? BitstreamCodec.compressed.map(\.rawValue) : usable
            for codec in BitstreamCodec.allCases { store(formats.contains(codec.rawValue) ? "on" : nil, "passthrough.\(codec.rawValue)") }
        } else {
            for codec in BitstreamCodec.allCases { store(nil, "passthrough.\(codec.rawValue)") }
        }
        store(output == .surround ? AudioBridgeMode.surroundCompat.rawValue : nil, "audioBridgeMode")
        switch output {
        case .height: if !playsHeight { store("render.\(layout)", heightID) }
        case .lossless, .surround: store(nil, heightID)
        // Formats that are not passed through keep their heights if those were on.
        case .passthrough: break
        }
    }

    // MARK: - Height speakers

    static let layouts = SpatialSpeakerLayout.allCases.map(\.rawValue)

    static var playsHeight: Bool { ![EngineOptions.automatic, "off"].contains(stored(heightID)) }

    static var layout: String {
        layouts.first { stored(heightID).hasSuffix(".\($0)") }
            ?? UserDefaults.standard.string(forKey: layoutKey).flatMap { layouts.contains($0) ? $0 : nil }
            ?? SpatialSpeakerLayout.l714.rawValue
    }

    static func setLayout(_ layout: String) {
        UserDefaults.standard.set(layout, forKey: layoutKey)
        guard playsHeight else { return }
        // Engine Options can force PCM or APAC ("lpcm.7.1.4"); that stays.
        let form = stored(heightID).split(separator: ".").first.map(String.init) ?? "render"
        store("\(form).\(layout)", heightID)
    }

    static var playsDTSXHeight: Bool {
        get { stored("rendersDTSXObjectAudio") != "off" }
        set { store(newValue ? nil : "off", "rendersDTSXObjectAudio") }
    }

    // MARK: - Passthrough formats

    static let formats = EngineOptions.passthroughCodecs.map { "passthrough.\($0.rawValue)" }
        + (EngineOptions.sendsEightChannels ? ["audioBitstreamDTSHDHighBitRate"] : [])

    static func isOn(format id: String) -> Bool { stored(id) == "on" }

    static func setFormat(_ id: String, on: Bool) {
        store(on ? "on" : nil, id)
        UserDefaults.standard.set(BitstreamCodec.allCases.map(\.rawValue).filter { isOn(format: "passthrough.\($0)") }, forKey: formatsKey)
    }

    // MARK: - Sound adjustments

    /// Engine Options with a short list of strengths, "Off" first.
    static let adjustments = ["shaping.compressor", "shaping.dialogue", "shaping.loudness", "shaping.binaural", "shaping.channels"]

    static func option(_ id: String) -> EngineOption? { EngineOptions.groups.flatMap(\.options).first { $0.id == id } }

    static func title(_ id: String) -> String {
        switch id {
        case "shaping.binaural": String(localized: "Headphone Surround")
        case "shaping.compressor": String(localized: "Night Mode")
        case "shaping.dialogue": String(localized: "Dialogue Boost")
        case "shaping.loudness": String(localized: "Raise Quiet Films")
        case "shaping.channels": String(localized: "Most Channels")
        case "passthrough.ac3": "Dolby Digital"
        case "passthrough.eac3": "Dolby Digital Plus"
        case "passthrough.dtsHD": String(localized: "DTS-HD and DTS:X")
        case "audioBitstreamDTSHDHighBitRate": String(localized: "DTS-HD High Bit Rate")
        default: option(id)?.title ?? id
        }
    }

    static func adjustmentDetail(_ id: String) -> String {
        switch id {
        case "shaping.binaural": String(localized: "Turns surround and height channels into stereo you hear around you on any headphones.")
        case "shaping.compressor": String(localized: "Brings quiet speech up and loud scenes down.")
        case "shaping.dialogue": String(localized: "Raises voices above the rest of the sound.")
        case "shaping.loudness": String(localized: "Lifts films that are quieter than this overall. It never turns a loud one down.")
        case "shaping.channels": String(localized: "Folds sound with more channels down to this many.")
        default: ""
        }
    }

    static func strengths(_ id: String) -> [String] {
        let choices = option(id)?.choices.map(\.id) ?? []
        return ["Off"] + choices.filter { $0 != "Off" }
    }

    static func strength(_ id: String) -> String {
        let value = stored(id)
        return value == EngineOptions.automatic ? "Off" : value
    }

    /// A strength in the app's language.
    static func strengthTitle(_ strength: String, _ id: String) -> String {
        switch strength {
        case "Off": String(localized: "Off")
        case "On": String(localized: "On")
        case "Light": String(localized: "Light")
        case "Full": String(localized: "Full")
        case "Stereo": String(localized: "Stereo")
        case "Broadcast, -24 LUFS": String(localized: "Broadcast, -24 LUFS")
        case "Louder, -20 LUFS": String(localized: "Louder, -20 LUFS")
        case "Loudest, -16 LUFS": String(localized: "Loudest, -16 LUFS")
        // "6 dB" and "5.1" are the same everywhere.
        default: strength
        }
    }

    /// Off clears the choice instead of forcing it, so Stereo with Subwoofer can still set its own channel limit.
    static func setStrength(_ value: String, _ id: String) { store(value == "Off" ? nil : value, id) }

    static func nextStrength(_ id: String) {
        let all = strengths(id)
        let index = all.firstIndex(of: strength(id)) ?? 0
        setStrength(all[(index + 1) % all.count], id)
    }

    private static var subwooferFold: [String] { StereoWithSubwoofer.isOn() ? [String(localized: "Stereo with Subwoofer")] : [] }

    /// The adjustments that are on. They work on decoded sound, so the engine then skips passthrough.
    static var activeAdjustments: [String] { adjustments.filter { strength($0) != "Off" }.map(title) + subwooferFold }

    /// Those that also cost the height channels: fewer channels, or Headphone Surround together with another adjustment.
    /// The others work on the height speakers too (`AudioShaping.shapesBedInPlace`).
    static var heightBlockerIDs: [String] {
        let on = adjustments.filter { strength($0) != "Off" }
        if on.contains("shaping.binaural"), on.count > 1 { return on }
        return on.filter { $0 == "shaping.channels" }
    }

    /// Shown for Audio Output while an adjustment cancels it.
    static var notice: String? {
        if output == .passthrough {
            let active = activeAdjustments
            return active.isEmpty ? nil : String(localized: "Passthrough is off while this is on: \(active.joined(separator: ", ")).")
        }
        let blockers = heightBlockerIDs.map(title) + subwooferFold
        guard playsHeight, !blockers.isEmpty else { return nil }
        return String(localized: "Height channels are off while this is on: \(blockers.joined(separator: ", ")).")
    }

    // MARK: - Descriptions

    /// The text beside a settings row, by the row's id; nil for a row that is not one of these.
    static func detail(forRow id: String) -> String? {
        func rest(_ prefix: String) -> String? { id.hasPrefix(prefix) ? String(id.dropFirst(prefix.count)) : nil }
        if id == "audio_output" { return notice ?? output.detail }
        if let name = rest("audio_output_"), let output = Output(rawValue: name) { return output.detail }
        if id == "audio_layout" || rest("audio_layout_") != nil {
            return String(localized: "The speakers height channels are mixed for. If unsure, pick 7.1.4: a Dolby Atmos system fits it to its own speakers. DTS:X always uses 7.1.4 or 9.1.6.")
        }
        if id == "audio_dtsx" { return String(localized: "Plays the height channels of DTS:X as well as TrueHD Atmos. Off plays DTS:X as lossless 7.1.") }
        if id == "audio_formats" {
            return String(localized: "The formats your receiver gets undecoded. Turn off any it can't play. TrueHD is always decoded here, with its Atmos: Apple does not allow what sending it needs.")
        }
        guard let optionID = rest("audio_option_"), let option = option(optionID) else { return nil }
        if adjustments.contains(optionID) {
            let cost = switch optionID {
            case "shaping.channels": String(localized: "Turns off passthrough and height channels.")
            case "shaping.binaural": String(localized: "Turns off passthrough, and height channels if another adjustment is on too.")
            default: String(localized: "Turns off passthrough.")
            }
            return adjustmentDetail(optionID) + " " + cost
        }
        return formatDetails[optionID] ?? option.detail
    }

    private static let formatDetails: [String: String] = [
        "passthrough.ac3": String(localized: "Dolby Digital 5.1. Almost every receiver and sound bar plays it."),
        "passthrough.eac3": String(localized: "Dolby Digital Plus, with its Atmos if it has any. Needs 192 kHz to reach the receiver, which some TVs don't allow."),
        "passthrough.dts": String(localized: "DTS 5.1. DTS-HD and DTS:X also go as plain DTS unless DTS-HD is on. Many TVs and some sound bars can't play DTS."),
        "passthrough.dtsHD": String(localized: "DTS-HD and DTS:X whole. Loud moments can drop to plain DTS. Needs 192 kHz to reach the receiver."),
        "passthrough.trueHD": String(localized: "TrueHD with its Atmos. In most setups it only works with the Apple TV plugged straight into the receiver or sound bar."),
        "audioBitstreamDTSHDHighBitRate": String(localized: "Gives DTS-HD more room, so loud moments stay whole. Some receivers play it as loud noise."),
    ]

    // MARK: - Storage

    private static let heightID = "objectAudioRendering"
    private static let layoutKey = "nether.audio.layout"
    private static let formatsKey = "nether.audio.formats"

    private static func stored(_ id: String) -> String { option(id).map(EngineOptions.value) ?? EngineOptions.automatic }

    private static func store(_ value: String?, _ id: String) {
        if let value { UserDefaults.standard.set(value, forKey: EngineOptions.key(id)) } else {
            UserDefaults.standard.removeObject(forKey: EngineOptions.key(id))
        }
    }
}
