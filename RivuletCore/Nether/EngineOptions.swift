// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AetherEngine
import Foundation

/// Every AetherEngine load option Nether lets you change, and what each one does.
///
/// Rivulet builds its `LoadOptions` as always; `EngineOptions.apply` runs last and changes only what was picked
/// here. A new engine option needs one entry below and one line in `Scripts/nether/engine_options.json`, and the
/// settings screen picks it up. CI fails while the engine has an option that file does not list.
///
/// This menu is mostly for testing, so it is English in every language and never goes through a translation. Names are the
/// engine's property names in words, and descriptions its authors' own (`PlayerState.swift`), shortened.
struct EngineOption: Identifiable {
    struct Choice: Identifiable {
        let id: String
        let title: String
        let apply: (inout LoadOptions) -> Void
    }

    enum Loads { case all, videos, live }

    let id: String
    let title: String
    let detail: String
    var loads: Loads = .videos
    /// Nether's own pick until you choose something; nil leaves the app's value alone.
    var initial: String?
    var experimental = false
    let choices: [Choice]
}

enum EngineOptions {
    struct Group: Identifiable {
        let id: String
        let options: [EngineOption]
        var title: String { id }
    }

    /// Empty, so it can never be one of the engine's own names.
    static let automatic = ""

    /// The engine calls some of its own choices Automatic, so leaving an option alone has another name.
    static let defaultTitle = "Default"

    static func key(_ id: String) -> String { "nether.engine.\(id)" }

    static func value(_ option: EngineOption) -> String {
        let saved = UserDefaults.standard.string(forKey: key(option.id))
        // A choice an engine update removed counts as not chosen.
        if let saved, saved == automatic || option.choices.contains(where: { $0.id == saved }) { return saved }
        return option.initial ?? automatic
    }

    static func title(of value: String, in option: EngineOption) -> String {
        option.choices.first { $0.id == value }?.title ?? defaultTitle
    }

    /// Call right before a load, after the app has set everything it wants.
    static func apply(to options: inout LoadOptions) {
        for option in groups.flatMap(\.options) {
            switch option.loads {
            case .all: break
            case .videos: if options.isLive { continue }
            case .live: if !options.isLive { continue }
            }
            let value = value(option)
            option.choices.first { $0.id == value }?.apply(&options)
        }
        // Last, because it depends on what was picked above.
        options.convertsHDR10PlusToDolbyVision = !options.isLive && HDR10PlusSetting.converts(
            isOn: HDR10PlusSetting.isOn, passesAudioThrough: !options.audioBitstreamPassthroughCodecs.isEmpty,
            processesVideo: options.videoProcessing != nil)
    }

    static func reset() {
        for option in groups.flatMap(\.options) { UserDefaults.standard.removeObject(forKey: key(option.id)) }
    }

    /// Whether any codec may go to the receiver undecoded. The app must then leave the audio session alone:
    /// setting its category, mode or sample rate turns the stream into white noise (AetherEngine, formats.md).
    nonisolated static var passesAudioThrough: Bool {
        passthroughIDs.contains { UserDefaults.standard.string(forKey: "nether.engine.\($0)") == "on" }
    }

    /// TrueHD, and DTS-HD over eight channels, need a clock setting Apple does not document. The engine compiles it only
    /// with its `BitstreamMediaClock` trait, which Nether leaves off, and decodes or uses stereo without it.
    nonisolated static let sendsEightChannels = AetherEngine.OptionalComponent.bitstreamMediaClock.isBuiltIn

    nonisolated static let passthroughCodecs = BitstreamCodec.allCases.filter { $0 != .trueHD || sendsEightChannels }

    nonisolated private static let passthroughIDs = passthroughCodecs.map { "passthrough.\($0.rawValue)" }

    /// Choices that cancel each other out, in plain words.
    static func conflicts() -> [String] {
        func chosen(_ id: String) -> String {
            groups.flatMap(\.options).first { $0.id == id }.map(value) ?? automatic
        }
        var found: [String] = []
        if passesAudioThrough {
            if StereoWithSubwoofer.isOn() || ["shaping.binaural", "shaping.compressor", "shaping.dialogue", "shaping.loudness", "shaping.channels"]
                .contains(where: { ![automatic, "Off"].contains(chosen($0)) }) {
                found.append("Audio Shaping or Stereo with Subwoofer is on. Active shaping needs PCM, so nothing is passed through.")
            }
            if chosen("dualLayerRoute") == DualLayerRoute.avPlayerOutput.rawValue {
                found.append("Dual Layer Route is AVPlayer Output. AVPlayer plays the audio of those films itself, so it is not passed through.")
            }
            if ![automatic, "off"].contains(chosen("objectAudioRendering")) {
                found.append("Passthrough comes before Object Audio Rendering: a codec sent to the receiver is not rendered here.")
            }
        }
        if !passesAudioThrough, AudioSettings.playsHeight {
            let blockers = AudioSettings.heightBlockerIDs.compactMap { AudioSettings.option($0)?.title }
                + (StereoWithSubwoofer.isOn() ? ["Stereo with Subwoofer"] : [])
            if !blockers.isEmpty { found.append("Object Audio Rendering is off while this is on: \(blockers.joined(separator: ", ")).") }
        }
        if chosen("audioBitstreamDTSHDHighBitRate") == "on", chosen("passthrough.dtsHD") != "on" {
            found.append("DTS-HD High Bit Rate does nothing until DTS-HD passthrough is on.")
        }
        if chosen("audioBitstreamDecodesDTSX") == "on", chosen("passthrough.dtsHD") != "on", chosen("passthrough.dts") != "on" {
            found.append("Decode DTS:X does nothing until a DTS passthrough is on.")
        }
        if chosen("rendersDTSXObjectAudio") == "on", [automatic, "off"].contains(chosen("objectAudioRendering")) {
            found.append("Render DTS:X Object Audio does nothing while Object Audio Rendering is off.")
        }
        if chosen("audioBitstreamIgnoresDialnorm") == "on", chosen("passthrough.ac3") != "on", chosen("passthrough.eac3") != "on" {
            found.append("Ignore Dialnorm does nothing until Dolby Digital or Dolby Digital Plus passthrough is on.")
        }
        if HDR10PlusSetting.isOn {
            var blockers = passesAudioThrough ? ["Audio Bitstream Passthrough"] : []
            if ![automatic, "Off"].contains(chosen("videoProcessing")) { blockers.append("Video Processing") }
            if chosen("preferredDecodePath") == DecodePath.software.rawValue { blockers.append("Preferred Decode Path: Software") }
            if chosen("hdr10PlusHandling") == HDR10PlusHandling.strip.rawValue { blockers.append("HDR10+ Handling: Strip") }
            if !blockers.isEmpty { found.append("HDR10+ as Dolby Vision, in Playback, does nothing while this is on: \(blockers.joined(separator: ", ")).") }
        }
        if chosen("lineArt.mode") != automatic || chosen("lineArt.size") != automatic, chosen("upscaleScaler") != "Line Art" {
            found.append("Line Art Mode and Size are ignored unless Upscale Scaler is Line Art.")
        }
        return found
    }

    // MARK: - Builders

    private static func toggle(_ id: String, _ title: String, _ path: WritableKeyPath<LoadOptions, Bool>, _ detail: String,
                               loads: EngineOption.Loads = .videos, initial: String? = nil, experimental: Bool = false) -> EngineOption {
        EngineOption(id: id, title: title, detail: detail, loads: loads, initial: initial, experimental: experimental, choices: [
            .init(id: "on", title: "On") { $0[keyPath: path] = true },
            .init(id: "off", title: "Off") { $0[keyPath: path] = false },
        ])
    }

    /// Lists the engine's own cases, so one a new version adds shows up by itself, under its raw name until named here.
    private static func cases<Value: RawRepresentable & CaseIterable>(
        _ id: String, _ title: String, _ path: WritableKeyPath<LoadOptions, Value>, _ detail: String,
        names: [String: String] = [:], loads: EngineOption.Loads = .videos, experimental: Bool = false
    ) -> EngineOption where Value.RawValue == String {
        EngineOption(id: id, title: title, detail: detail, loads: loads, experimental: experimental, choices: Value.allCases.map { value in
            .init(id: value.rawValue, title: names[value.rawValue] ?? value.rawValue) { $0[keyPath: path] = value }
        })
    }

    /// The first text of a choice is what is stored, so it never changes. `names` has those that are shown differently.
    private static func values<Value>(
        _ id: String, _ title: String, _ path: WritableKeyPath<LoadOptions, Value>, _ detail: String,
        _ choices: [(String, Value)], names: [String: String] = [:], loads: EngineOption.Loads = .videos, experimental: Bool = false
    ) -> EngineOption {
        EngineOption(id: id, title: title, detail: detail, loads: loads, experimental: experimental, choices: choices.map { stored, value in
            .init(id: stored, title: names[stored] ?? stored) { $0[keyPath: path] = value }
        })
    }

    // MARK: - The options

    static let groups: [Group] = {
        var groups = [
            Group(id: "Dolby Vision and HDR", options: dolbyVisionAndHDR),
            Group(id: "Object Audio and Bridge", options: spatialAudio),
            Group(id: "Audio Shaping", options: sound),
            Group(id: "Upscaling and Deinterlacing", options: PlexAPI.platform == "tvOS" ? picture + [upscaleYieldsToAtmos] : picture),
            Group(id: "Playback", options: playback),
            Group(id: "Source and Network", options: network),
            Group(id: "Live", options: live),
            Group(id: "Diagnostics", options: diagnostics),
        ]
        if PlexAPI.platform == "tvOS" { groups.insert(Group(id: "Audio Bitstream Passthrough", options: passthrough), at: 2) }
        return groups
    }()

    private static let dolbyVisionAndHDR: [EngineOption] = [
        cases("dualLayerRoute", "Dual Layer Route", \.dualLayerRoute,
              "Which route composes the Profile 7 FEL picture once Dolby Vision is set to Dual Layer. Software Host decodes both layers and presents the composed picture. With AVPlayer Output, AVPlayer decodes and times the base layer and the audio, and the engine composes the enhancement layer onto its frames; only the Mac has run it.",
              names: ["softwareHost": "Software Host", "avPlayerOutput": "AVPlayer Output"], experimental: true),
        cases("hdr10PlusHandling", "HDR10+ Handling", \.hdr10PlusHandling,
              "What playback does with HDR10+ in the video stream. Keep passes it through untouched. Strip removes it, so the stream presents as plain HDR10.",
              names: ["keep": "Keep", "strip": "Strip"]),
        toggle("forceDolbyVisionOnNonDVDisplay", "Force Dolby Vision on Non-DV Display", \.forceDolbyVisionOnNonDVDisplay,
               "On a display with no Dolby Vision of its own, serves a Profile 8.1 source the way a Profile 5 source is served. AVPlayer then applies the per-frame RPU to the pixels before they reach the panel, instead of handing it the static-metadata HDR10 base layer.",
               experimental: true),
        toggle("preferHDR10PlusOverForcedDolbyVision", "Prefer HDR10+ over Forced Dolby Vision", \.preferHDR10PlusOverForcedDolbyVision,
               "Lets a source's own HDR10+ (ST 2094-40) outrank the Force Dolby Vision on Non-DV Display route."),
        values("untaggedVideoColor", "Untagged Video Color", \.untaggedVideoColor,
               "What to show a video stream as when it carries no color description at all. Some IPTV and re-encoded files are HDR10 with every tag stripped; the engine plays those as BT.709, so the picture looks pale. Applies only when the stream is at least 10 bit.",
               [("SDR", .standard), ("HDR10", .hdr10), ("HLG", .hlg)], names: ["SDR": "Standard"]),
        values("videoProcessing", "Video Processing", \.videoProcessing,
               "Picture processing for HDR10 titles brighter than the display: a BT.2390 tone map to this target peak. A processed title plays on the software host, not AVPlayer. There it has no AVPlayer Picture in Picture, and an E-AC-3 Atmos track plays as its channel bed, without the objects.",
               [("Off", nil)] + [600, 800, 1000, 1500, 2000].map { ("\($0) nits", VideoProcessingOptions(targetPeakNits: Double($0))) },
               experimental: true),
        toggle("attemptsHDRMasterOnUnprovenPanel", "Attempt HDR Master on Unproven Panel", \.attemptsHDRMasterOnUnprovenPanel,
               "Serves the HDR master to an HDR-eligible display whose panel state is unproven, and lets AVFoundation's acceptance or refusal be the readout."),
        toggle("panelPresentsDolbyVision", "Panel Presents Dolby Vision", \.panelPresentsDolbyVision,
               "Host assertion that this display presents Dolby Vision. Not a capability the engine observed, but a claim the host makes about hardware it knows.",
               experimental: true),
    ]

    private static let spatialAudio: [EngineOption] = [
        EngineOption(id: "objectAudioRendering", title: "Object Audio Rendering",
                     detail: "TrueHD Atmos and DTS:X delivery. Off keeps Audio Bridge Mode's 7.1 channel decode. Render renders the objects and heights into the layout and delivers the bed as 24-bit PCM, or as Apple Positional Audio on an AirPlay route. APAC and LPCM force one form. The layout should match the speakers the receiver actually drives.",
                     choices: heightChoices),
        toggle("rendersDTSXObjectAudio", "Render DTS:X Object Audio", \.rendersDTSXObjectAudio,
               "Whether Object Audio Rendering applies to DTS:X. On renders TrueHD Atmos and DTS:X alike. Off keeps every DTS track on Audio Bridge Mode's 7.1 channel decode, while TrueHD Atmos still renders."),
        cases("audioBridgeMode", "Audio Bridge Mode", \.audioBridgeMode,
              "Bridge encoder for codecs that cannot stream-copy into fMP4, such as TrueHD, DTS and DTS-HD MA. Surround Compat is EAC3 at 128 kbps per channel: surround on every sink, lossy, downmixes 7.1 to 5.1. Lossless is FLAC up to 7.1: it needs a sink that takes multichannel LPCM, and legacy ARC routes silently downmix to stereo.",
              names: ["lossless": "Lossless", "surroundCompat": "Surround Compat"]),
        toggle("confirmAtmos", "Confirm Atmos", \.confirmAtmos,
               "Confirms E-AC-3 JOC (Dolby Atmos) on the audio tracks, for an honest badge instead of the pre-decode guess. Runs a bounded decode pass on a second handle to the source, once per E-AC-3 track, after the session is up."),
    ]

    private static let heightChoices: [EngineOption.Choice] = {
        var choices = [EngineOption.Choice(id: "off", title: "Off") { $0.objectAudioRendering = .off }]
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "render.\(layout.rawValue)", title: "Render \(layout.rawValue)") { $0.objectAudioRendering = .render(layout) })
        }
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "lpcm.\(layout.rawValue)", title: "LPCM \(layout.rawValue)") { $0.objectAudioRendering = .lpcm(layout) })
        }
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "apac.\(layout.rawValue)", title: "APAC \(layout.rawValue)") { $0.objectAudioRendering = .apac(layout) })
        }
        return choices
    }()

    /// Every shaping option costs this.
    private static let shapingCost = " Active shaping needs PCM, so the session trades bitstream passthrough for it."

    private static let sound: [EngineOption] = [
        values("shaping.binaural", "Binaural", \.audioShaping.binaural,
               "Renders a multichannel source to binaural stereo for headphones instead of folding it: every channel becomes a virtual speaker at its own direction." + shapingCost,
               [("On", true), ("Off", false)], loads: .all),
        values("shaping.compressor", "Compressor", \.audioShaping.compressor,
               "Dynamic-range compression. Night is the engine's night-mode setting: everything above -30 dBFS is compressed 4:1 and the result is lifted 10 dB. Light is Nether's own: 2:1 above -24 dBFS, lifted 5 dB." + shapingCost,
               [("Off", nil), ("Light", AudioShaping.Compressor(thresholdDB: -24, ratio: 2, makeupGainDB: 5)), ("Full", AudioShaping.Compressor.night)],
               names: ["Full": "Night"], loads: .all),
        values("shaping.dialogue", "Dialogue Gain", \.audioShaping.dialogueGainDB,
               "Gain on the dialogue, in dB. A front center channel is raised wherever it lands. A source without a center that plays as stereo gets the dialogue extracted from the mix." + shapingCost,
               [("Off", 0), ("3 dB", 3), ("6 dB", 6), ("9 dB", 9), ("12 dB", 12)], loads: .all),
        values("shaping.loudness", "Loudness Target", \.audioShaping.loudnessTargetLUFS,
               "Programme loudness to raise a quiet source to, in LUFS. The engine measures the source's integrated loudness over what it has played and raises it by the difference, by at most 18 dB." + shapingCost,
               [("Off", nil), ("Broadcast, -24 LUFS", -24), ("Louder, -20 LUFS", -20), ("Loudest, -16 LUFS", -16)],
               names: ["Broadcast, -24 LUFS": "-24 LUFS", "Louder, -20 LUFS": "-20 LUFS", "Loudest, -16 LUFS": "-16 LUFS"], loads: .all),
        values("shaping.channels", "Max Channels", \.audioShaping.maxChannels,
               "Upper bound on the channels the session outputs. A source with fewer channels is never upmixed." + shapingCost,
               [("Off", nil), ("Stereo", 2), ("5.1", 6)], names: ["Stereo": "2", "5.1": "6"], loads: .all),
    ]

    /// Apple TV only: no other device hands undecoded audio to a receiver.
    private static let passthrough: [EngineOption] = passthroughCodecs.map { codec in
        let names: [String: (String, String)] = [
            "ac3": ("Dolby Digital (AC-3)", ""),
            "eac3": ("Dolby Digital Plus (E-AC-3)", ""),
            "dts": ("DTS", "DTS as its core. A DTS-HD track goes as its core too unless DTS-HD is on. "),
            "dtsHD": ("DTS-HD", "DTS-HD MA / HRA, DTS:X included, whole. "),
            "trueHD": ("TrueHD", "TrueHD, Atmos included, whole. "),
        ]
        let (title, detail) = names[codec.rawValue] ?? (codec.rawValue, "")
        return EngineOption(id: "passthrough.\(codec.rawValue)", title: title,
                            detail: detail + "Goes to an HDMI receiver undecoded, wrapped into IEC 61937 bursts, so the receiver decodes the original format. Needs Continuous Audio Connection off in the tvOS settings. Turn the volume down first: a receiver that does not recognize the bursts plays them as loud noise.",
                            experimental: true, choices: [
            .init(id: "on", title: "On") {
                $0.audioBitstreamPassthroughCodecs.insert(codec)
                if codec == .trueHD { $0.audioBitstreamMediaClock = true }
            },
            .init(id: "off", title: "Off") { $0.audioBitstreamPassthroughCodecs.remove(codec) },
        ])
    } + [
        toggle("audioBitstreamDecodesDTSX", "Decode DTS:X", \.audioBitstreamDecodesDTSX,
               "A DTS:X track decodes instead of going out over the stereo transport, whole or as its core. Many DTS:X frames do not fit there and go as the core alone, so a receiver can keep switching between DTS-HD and DTS and drop out each time.", experimental: true),
        toggle("audioBitstreamIgnoresDialnorm", "Ignore Dialnorm", \.audioBitstreamIgnoresDialnorm,
               "Dolby Digital and Dolby Digital Plus tracks go to the receiver with a dialogue level (dialnorm) of -31, so it does not turn them down. Tracks then differ in loudness as they were mastered. A receiver may play an Atmos track without Atmos.", experimental: true),
    ] + (sendsEightChannels ? [
        EngineOption(id: "audioBitstreamDTSHDHighBitRate", title: "DTS-HD High Bit Rate",
                     detail: "DTS-HD goes over eight channels at 192 kHz (HDMI high bit rate) instead of stereo. The wider transport carries the DTS:X peaks that stereo has to send as their core. Some receivers played eight-channel bursts as noise.",
                     experimental: true, choices: [
            .init(id: "on", title: "On") {
                $0.audioBitstreamDTSHDHighBitRate = true
                $0.audioBitstreamMediaClock = true
            },
            .init(id: "off", title: "Off") { $0.audioBitstreamDTSHDHighBitRate = false },
        ]),
    ] : [])

    /// Apple TV only, like the engine's own option.
    private static let upscaleYieldsToAtmos = toggle(
        "upscaleYieldsToAtmos", "Upscale Yields to Atmos", \.upscaleYieldsToAtmos,
        "Leaves a title that starts on a Dolby Digital Plus track with Atmos (E-AC-3 JOC) on the native path instead of upscaling it, where the software path would drop the Atmos.")

    private static let picture: [EngineOption] = [
        toggle("upscalesFullHDVideo", "Upscale Full HD Video", \.upscalesFullHDVideo,
               "Upscales SDR 1080p sources to the display with Lanczos. An Apple TV scales such a picture to a 4K display bilinearly; Lanczos-3 keeps clearly more detail. Moves the session to the software host."),
        values("upscaleScaler", "Upscale Scaler", \.upscaleScaler,
               "Which scaler the upscale stage runs when Upscale SD and 720p in Playback is on. Automatic: VideoToolbox super resolution for SD, Lanczos for anything larger. Line Art: a 2x line-art network (Anime4K) made for animation; it suits drawn content only. Lanczos: Lanczos-3, no network.",
               [("Engine's Choice", .automatic), ("Line Art", .lineArt), ("Lanczos", .lanczos)], names: ["Engine's Choice": "Automatic"]),
        EngineOption(id: "lineArt.mode", title: "Line Art Mode",
                     detail: "Which Anime4K mode Line Art runs. Restore (mode A): for most 1080p anime and older 720p and SD anime. Restore Soft (mode B): gentler, for most 720p anime. Denoise (mode C): for clean sources, reduces noise. Upscale Only: keeps grain and texture as they are, the cheapest.",
                     choices: LineArtSettings.Mode.allCases.map { mode in
                         let names = ["restore": "Restore", "restoreSoft": "Restore Soft", "denoise": "Denoise", "upscaleOnly": "Upscale Only"]
                         return .init(id: mode.rawValue, title: names[mode.rawValue] ?? mode.rawValue) { $0.lineArt.mode = mode }
                     }),
        EngineOption(id: "lineArt.size", title: "Line Art Size",
                     detail: "Which Anime4K network size Line Art runs. Larger sizes cost about twice (Medium) and four times (Large) as much GPU time. A size the device cannot keep up with steps down by itself.",
                     choices: LineArtSettings.Size.allCases.map { size in
                         .init(id: "\(size)", title: "\(size)".capitalized) { $0.lineArt.size = size }
                     }),
        EngineOption(id: "ewaLanczos", title: "EWA Lanczos",
                     detail: "Runs a Lanczos plan as libplacebo's EWA Lanczos instead of the separable Lanczos-3: one radial (polar) pass per plane. Only for 1080p and 720p to 4K. Lanczos Sharp is libplacebo's high_quality upscaler, Lanczos 4 Sharpest is the slowest.",
                     choices: [.init(id: "off", title: "Off") { $0.ewaLanczos = nil }]
                         + EWALanczosSettings.Filter.allCases.map { filter in
                             let names = ["ewaLanczos": "Lanczos", "ewaLanczosSharp": "Lanczos Sharp", "ewaLanczos4Sharpest": "Lanczos 4 Sharpest"]
                             return .init(id: filter.rawValue, title: names[filter.rawValue] ?? filter.rawValue) {
                                 $0.ewaLanczos = EWALanczosSettings(filter: filter)
                             }
                         }),
        EngineOption(id: "ewaLanczos.antiringing", title: "EWA Lanczos Anti-Ringing",
                     detail: "Anti-ringing strength, 0 to 1: a soft clamp of each output to the range of the taps inside the kernel's first zero. No effect without EWA Lanczos.",
                     choices: ([("Off", "0", 0), ("Half", "0.5", 0.5), ("Full", "1", 1)] as [(String, String, Float)]).map { stored, title, value in
                         .init(id: stored, title: title) { $0.ewaLanczos?.antiringing = value }
                     }),
        EngineOption(id: "ewaLanczos.sigmoid", title: "EWA Lanczos Sigmoid",
                     detail: "Sigmoidizes the luma plane around the scaling, which softens the dark halos beside bright edges. No effect without EWA Lanczos.",
                     choices: [("On", true), ("Off", false)].map { title, value in
                         .init(id: title, title: title) { $0.ewaLanczos?.sigmoid = value }
                     }),
        toggle("declaresDetectedPictureArea", "Declare Detected Picture Area", \.declaresDetectedPictureArea,
               "Measures the picture area while loading and declares it. The engine samples keyframes spread over the film and declares the area only when the samples clearly agree. SDR on the native route only. Adds up to three seconds to the start."),
        values("deinterlaceMode", "Deinterlace Mode", \.deinterlaceMode,
               "Deinterlacer for the software-decode path. Auto tries the Metal/VideoToolbox hardware graph and falls back to software bwdif. Software forces the CPU path.",
               [("Engine's Choice", .auto), ("Software", .software)], names: ["Engine's Choice": "Auto"], loads: .all),
        values("deinterlaceFieldRate", "Deinterlace Field Rate", \.deinterlaceFieldRate,
               "Cadence of the hardware deinterlacer. Field doubles output to field rate (50/60 fps). Frame keeps frame rate. Ignored by the software fallback, which is always frame rate.",
               [("Smooth", .field), ("Film", .frame)], names: ["Smooth": "Field", "Film": "Frame"], loads: .all),
        toggle("deinterlaceDecomb", "Deinterlace Decomb", \.deinterlaceDecomb,
               "Adds a per-block check to the hardware deinterlacer that weaves a block's two fields back together where they come from one picture, so those keep their full vertical detail in motion. True interlace and the output rate do not change.", loads: .all),
        values("inverseTelecine", "Inverse Telecine", \.inverseTelecine,
               "Inverse telecine for hard-telecined film on the software path. Auto decides from a load-time sample, Off always deinterlaces, Force always matches fields. While it runs the output is 23.976 fps.",
               [("Engine's Choice", .auto), ("Off", .off), ("Always", .force)], names: ["Engine's Choice": "Auto", "Always": "Force"], loads: .all),
    ]

    private static let playback: [EngineOption] = [
        cases("preferredDecodePath", "Preferred Decode Path", \.preferredDecodePath,
              "Which decode path the session runs on. Automatic leaves the engine's own routing alone. Software serves the source through the software host (libavcodec / dav1d), whatever the routing concluded.",
              names: ["automatic": "Automatic", "software": "Software"]),
        toggle("softwarePathHardwareDecode", "Software Path Hardware Decode", \.softwarePathHardwareDecode,
               "H.264 and HEVC that play on the software path decode through VideoToolbox instead of on the CPU. A stream VideoToolbox refuses is decoded in software."),
        toggle("escalatesToSoftwarePath", "Escalate to Software Path", \.escalatesToSoftwarePath,
               "Whether a native session AVPlayer refuses on its merits may be rebuilt on the software path. Off declines that, and the failure surfaces as an error."),
        toggle("vodStartsPromptly", "VOD Starts Promptly", \.vodStartsPromptly,
               "Starts a native VOD session, and continues after a seek, as soon as the buffer ahead is deep enough and has filled faster than it plays, instead of waiting out AVPlayer's own estimate."),
        values("resumeSnapBackSeconds", "Resume Snap Back", \.resumeSnapBackSeconds,
               "Starts a native VOD resume at the keyframe that opens its segment, when that keyframe is at most this many seconds before the resume position. The first picture then shows at once. The cost is replaying up to this many seconds. By default a resume is exact.",
               [("2 Seconds", 2), ("5 Seconds", 5), ("10 Seconds", 10)]),
        values("vodSegmentDuration", "VOD Segment Duration", \.vodSegmentDuration,
               "How long the native loopback cuts a VOD segment. A start and a seek outside the buffer wait for whole segments, so on a high-bitrate source a shorter cut is a shorter wait. It costs more segments and more loopback requests.",
               [("1 Second", 1), ("2 Seconds", 2), ("4 Seconds", 4)]),
        toggle("progressiveSegmentDelivery", "Progressive Segment Delivery", \.progressiveSegmentDelivery,
               "Serves each VOD loopback segment while it is being written instead of after its cut, so AVPlayer can start on the first fragments of a segment rather than waiting for all of it."),
        values("forwardBufferSegments", "Forward Buffer Segments", \.forwardBufferSegments,
               "How far the producer may race ahead of the playhead, in segments of about 4 s. Larger values buffer more of the source up front (network-dropout robustness) at the cost of disk and ahead-of-time demux work: 4K HEVC runs about 10 MB per segment.",
               [("10", 10), ("20", 20), ("40", 40), ("80", 80)]),
        toggle("retainsSessionCacheAfterStop", "Retain Session Cache After Stop", \.retainsSessionCacheAfterStop,
               "Keeps the session's segment cache after a stop and reuses it when the same source loads again. Built for the viewer who leaves to a detail page and presses Resume."),
        cases("softwarePacketCacheStorage", "Software Packet Cache Storage", \.softwarePacketCacheStorage,
              "Compressed-packet storage for seekable software VOD. Automatic is purgeable memory on tvOS, disk elsewhere. Disk retains packets in temporary files. Memory is a bounded purgeable store; played history may be reclaimed.",
              names: ["automatic": "Automatic", "disk": "Disk", "memory": "Memory"]),
        toggle("generatesBackgroundScrubPreviews", "Generate Background Scrub Previews", \.generatesBackgroundScrubPreviews,
               "Pre-generates the sparse scrub-still ladder while the source is idle. Off avoids this optional side reader."),
        toggle("recognizesBitmapSubtitleText", "Recognize Bitmap Subtitle Text", \.recognizesBitmapSubtitleText,
               "Reads the text of bitmap subtitle cues (PGS / DVB / DVD, embedded and sidecar) and publishes it with the picture. Runs on-device with Vision."),
        cases("embeddedClosedCaptionPreference", "Embedded Closed Caption Preference", \.embeddedClosedCaptionPreference,
              "Which closed-caption format to read from captions embedded in the video. Prefer CEA-708 falls back to CEA-608 where 708 carries no text. Prefer CEA-608 does not decode 708. Both lists them as separate tracks.",
              names: ["prefer608": "Prefer CEA-608", "prefer708": "Prefer CEA-708", "both": "Both"], loads: .all),
        toggle("transcodesVideoForAirPlayReceiver", "Transcode Video for AirPlay Receiver", \.transcodesVideoForAirPlayReceiver,
               "iOS: lets a source an AirPlay video receiver cannot be handed as it is reach the receiver as a transcode. Its video is decoded here and encoded by the hardware encoder."),
    ]

    private static let network: [EngineOption] = [
        toggle("sharesSourceBytes", "Share Source Bytes", \.sharesSourceBytes,
               "Lets every reader of an HTTP(S) VOD source share the bytes the session has already fetched, so a byte range crosses the link once. The session keeps them in one in-memory store."),
        values("sourceByteStoreMemoryBytes", "Source Byte Store Memory", \.sourceByteStoreMemoryBytes,
               "The memory the Share Source Bytes store may hold. The engine's default is 64 MB on iOS and tvOS. No effect without Share Source Bytes.",
               [("32 MB", 32 << 20), ("64 MB", 64 << 20), ("128 MB", 128 << 20), ("256 MB", 256 << 20)]),
        values("sourceTailPrefetchBytes", "Source Tail Prefetch", \.sourceTailPrefetchBytes,
               "How many bytes of the source's tail are fetched beside its head when it opens. A Matroska file keeps its index (the Cues) behind the media; one larger than the prefetch is one more round trip. 512 KB covers a three-hour film with a keyframe every second.",
               [("64 KB", 64 << 10), ("512 KB", 512 << 10), ("4 MB", 4 << 20)]),
        toggle("heldSourceConnection", "Held Source Connection", \.heldSourceConnection,
               "Asks the source once and pulls it, instead of ending the connection and asking again every 8 to 16 MB. For an origin that punishes repeated requests rather than concurrency."),
        values("maxConcurrentSourceRequests", "Max Concurrent Source Requests", \.maxConcurrentSourceRequests,
               "Most requests the reader may have open against this source's origin at once, across every path it fetches on. 1 serializes everything. By default the engine counts but does not cap, and lowers the ceiling on its own if the origin answers 429, 503 or 509.",
               [("1", 1), ("2", 2), ("4", 4), ("8", 8)]),
        toggle("boundsResumedHeadFetch", "Bound Resumed Head Fetch", \.boundsResumedHeadFetch,
               "Asks for only the first 4 MB of the source, not 32 MB, when a VOD load starts at a resume position. A bounded request ends by itself and leaves its connection for the seek."),
        toggle("skipsContainerAttachments", "Skip Container Attachments", \.skipsContainerAttachments,
               "Never reads a Matroska source's attached files. Matroska carries the fonts of its ASS subtitles as attachments, tens of megabytes on anime releases."),
        toggle("readsContainerAttachmentsAtOpen", "Read Container Attachments at Open", \.readsContainerAttachmentsAtOpen,
               "Reads a Matroska source's attached files while it opens, before the first frame. By default a second reader fetches them once the first frame is up."),
        toggle("readsContainerAttachmentsAtFirstFrame", "Read Container Attachments at First Frame", \.readsContainerAttachmentsAtFirstFrame,
               "Starts the deferred read of a Matroska source's attached files as soon as the first frame is up. By default the second reader also waits until playback holds 15 s ahead, and gives up waiting after 10 s."),
    ]

    private static let live: [EngineOption] = [
        values("liveJoinProfile", "Live Join Profile", \.liveJoinProfile,
               "Live-join latency profile for loopback live sessions. Fast Zap cuts live segments at every keyframe past 0.5 s, and serves the first playlist once the window holds the holdback or two finalized segments. Standard uses a cut target of about 4 s, and the first playlist always waits for the full advertised holdback.",
               [("Fast", .fastZap), ("Safe", .standard)], names: ["Fast": "Fast Zap", "Safe": "Standard"], loads: .live),
        values("dvrWindowSeconds", "DVR Window", \.dvrWindowSeconds,
               "DVR rewind window. The engine retains roughly this much disk-backed, bounded by a quarter of the free space and at most 2 GB, so a long window on a high-bitrate channel holds less than it asks for.",
               [("10 Minutes", 600), ("30 Minutes", 1800), ("1 Hour", 3600), ("2 Hours", 7200), ("4 Hours", 14400)], loads: .live),
        values("liveEdgeCushionSeconds", "Live Edge Cushion", \.liveEdgeCushionSeconds,
               "How far behind the live edge a live session plays: the buffer a live viewer has against a link that is slower or less steady than the channel. Only ever moves the playhead further back. A cushion can only be bought by waiting.",
               [("5 Seconds", 5), ("10 Seconds", 10), ("20 Seconds", 20), ("30 Seconds", 30)], loads: .live),
        values("liveRebufferResumeSeconds", "Live Rebuffer Resume", \.liveRebufferResumeSeconds,
               "Seconds of buffer at which the engine itself ends a mid-stream rebuffer of a live session on the AVPlayer paths. By default AVPlayer decides.",
               [("1 Second", 1), ("3 Seconds", 3), ("6 Seconds", 6)], loads: .live),
        toggle("rejoinsLiveEdgeAfterStall", "Rejoin Live Edge After Stall", \.rejoinsLiveEdgeAfterStall,
               "Catches up to the playlist hold-back after a live-only loopback stall or outage. A DVR window always keeps its position.", loads: .live),
        values("liveBlockingReload", "Live Blocking Reload", \.liveBlockingReload,
               "LL-HLS blocking-reload (CAN-BLOCK-RELOAD) override for live loopback sessions. By default the engine decides, for some sources from the observed upstream arrival cadence. On and Off force it regardless.",
               [("On", true), ("Off", false)], loads: .live),
    ]

    private static let diagnostics: [EngineOption] = [
        toggle("nativeVideoFrameDiagnostics", "Native Video Frame Diagnostics", \.nativeVideoFrameDiagnostics,
               "Decoded-frame diagnostics for SDR native loopback playback. Reports output gaps, not physical display freezes.", loads: .all),
        toggle("nativeVideoFrameRecovery", "Native Video Frame Recovery", \.nativeVideoFrameRecovery,
               "Bounded repair of stalled SDR decoded output on native loopback playback. Output that shows only its keyframes counts as stalled too. Short gaps, Picture in Picture, background, external playback, pause and seeks never repair.", loads: .all, experimental: true),
        toggle("omitCriteriaColorExtensions", "Omit Criteria Color Extensions", \.omitCriteriaColorExtensions,
               "Diagnostic lever: omits BT.2020 / transfer / YCbCr matrix from AVDisplayCriteria, so AVPlayer re-reads color from the bitstream."),
        toggle("keepDvh1TagWithoutDV", "Keep dvh1 Tag Without DV", \.keepDvh1TagWithoutDV,
               "Diagnostic lever: forces dvh1 codec tags and the master playlist regardless of display capability."),
    ]
}
