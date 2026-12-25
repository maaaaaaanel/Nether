// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AetherEngine
import Foundation

/// Every AetherEngine load option Nether lets you change, and what each one does.
///
/// Rivulet builds its `LoadOptions` as always; `EngineOptions.apply` runs last and changes only what was picked
/// here. A new engine option needs one entry below and one line in `Scripts/nether/engine_options.json`, and the
/// settings screen picks it up. CI fails while the engine has an option that file does not list.
struct EngineOption: Identifiable {
    struct Choice: Identifiable {
        let id: String
        let title: String
        let apply: (inout LoadOptions) -> Void

        init(id: String, title: String, apply: @escaping (inout LoadOptions) -> Void) {
            self.id = id
            self.title = Nether.text(title)
            self.apply = apply
        }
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

    /// Takes the English texts and keeps them in the app's language.
    init(id: String, title: String, detail: String, loads: Loads = .videos, initial: String? = nil, experimental: Bool = false,
         choices: [Choice]) {
        self.id = id
        self.title = Nether.text(title)
        self.detail = Nether.text(detail)
        self.loads = loads
        self.initial = initial
        self.experimental = experimental
        self.choices = choices
    }
}

enum EngineOptions {
    struct Group: Identifiable {
        let id: String
        let options: [EngineOption]
        var title: String { Nether.text(id) }
    }

    /// Empty, so it can never be one of the engine's own names.
    static let automatic = ""

    static func key(_ id: String) -> String { "nether.engine.\(id)" }

    static func value(_ option: EngineOption) -> String {
        let saved = UserDefaults.standard.string(forKey: key(option.id))
        // A choice an engine update removed counts as not chosen.
        if let saved, saved == automatic || option.choices.contains(where: { $0.id == saved }) { return saved }
        return option.initial ?? automatic
    }

    static func title(of value: String, in option: EngineOption) -> String {
        option.choices.first { $0.id == value }?.title ?? String(localized: "Automatic")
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
                found.append(String(localized: "A sound adjustment or Stereo with Subwoofer is on. Those need the sound decoded here, so nothing is passed through."))
            }
            if chosen("dualLayerRoute") == DualLayerRoute.avPlayerOutput.rawValue {
                found.append(String(localized: "Dual Layer Route is AVPlayer Output. AVPlayer plays the sound of those films itself, so it is not passed through."))
            }
            if ![automatic, "off"].contains(chosen("objectAudioRendering")) {
                found.append(String(localized: "Passthrough comes before Height Channels: a format sent to the receiver is not rendered here."))
            }
        }
        if !passesAudioThrough, let notice = AudioSettings.notice { found.append(String(localized: "Height Channels: \(notice)")) }
        if chosen("audioBitstreamDTSHDHighBitRate") == "on", chosen("passthrough.dtsHD") != "on" {
            found.append(String(localized: "DTS-HD High Bit Rate does nothing until DTS-HD passthrough is on."))
        }
        if chosen("audioBitstreamDecodesDTSX") == "on", chosen("passthrough.dtsHD") != "on", chosen("passthrough.dts") != "on" {
            found.append(String(localized: "Decode DTS:X does nothing until a DTS passthrough is on."))
        }
        if chosen("rendersDTSXObjectAudio") == "on", [automatic, "off"].contains(chosen("objectAudioRendering")) {
            found.append(String(localized: "DTS:X Heights does nothing while Height Channels is off."))
        }
        if chosen("lineArt.mode") != automatic || chosen("lineArt.size") != automatic, chosen("upscaleScaler") != "lineArt" {
            found.append(String(localized: "The Line Art settings only apply when Upscaler is Line Art."))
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
        names: [String: String] = [:], experimental: Bool = false
    ) -> EngineOption where Value.RawValue == String {
        EngineOption(id: id, title: title, detail: detail, experimental: experimental, choices: Value.allCases.map { value in
            .init(id: value.rawValue, title: names[value.rawValue] ?? value.rawValue) { $0[keyPath: path] = value }
        })
    }

    private static func values<Value>(
        _ id: String, _ title: String, _ path: WritableKeyPath<LoadOptions, Value>, _ detail: String,
        _ choices: [(String, Value)], loads: EngineOption.Loads = .videos, experimental: Bool = false
    ) -> EngineOption {
        EngineOption(id: id, title: title, detail: detail, loads: loads, experimental: experimental, choices: choices.map { title, value in
            .init(id: title, title: title) { $0[keyPath: path] = value }
        })
    }

    // MARK: - The options

    static let groups: [Group] = {
        var groups = [
            Group(id: "Dolby Vision and HDR", options: dolbyVisionAndHDR),
            Group(id: "Spatial and lossless audio", options: spatialAudio),
            Group(id: "Sound", options: sound),
            Group(id: "Picture", options: PlexAPI.platform == "tvOS" ? picture + [upscaleYieldsToAtmos] : picture),
            Group(id: "Playback", options: playback),
            Group(id: "Network", options: network),
            Group(id: "Live TV", options: live),
            Group(id: "Diagnostics", options: diagnostics),
        ]
        if PlexAPI.platform == "tvOS" { groups.insert(Group(id: "Receiver passthrough", options: passthrough), at: 2) }
        return groups
    }()

    private static let dolbyVisionAndHDR: [EngineOption] = [
        cases("dualLayerRoute", "Dual Layer Route", \.dualLayerRoute,
              "How both layers of a Profile 7 FEL film are combined, when Dolby Vision is set to Dual Layer. Software Host is the engine's normal route. AVPlayer Output keeps Apple's player for the sound, but its developer has only run it on a Mac.",
              names: ["softwareHost": "Software Host", "avPlayerOutput": "AVPlayer Output"], experimental: true),
        cases("hdr10PlusHandling", "HDR10+", \.hdr10PlusHandling,
              "Keep the scene-by-scene brightness data of HDR10+ films, or strip it and play plain HDR10.",
              names: ["keep": "Keep", "strip": "Strip"]),
        toggle("forceDolbyVisionOnNonDVDisplay", "Dolby Vision on Other TVs", \.forceDolbyVisionOnNonDVDisplay,
               "Has Apple's decoder apply Dolby Vision even when the TV does not support it. Leave this off on a Dolby Vision TV.", experimental: true),
        toggle("preferHDR10PlusOverForcedDolbyVision", "Prefer HDR10+ over That", \.preferHDR10PlusOverForcedDolbyVision,
               "With Dolby Vision on Other TVs on, films that also carry HDR10+ use HDR10+."),
        values("untaggedVideoColor", "Untagged Video", \.untaggedVideoColor,
               "What to assume when a file does not say how its colours are stored. Change this only for a file that looks washed out.",
               [("SDR", .standard), ("HDR10", .hdr10), ("HLG", .hlg)]),
        values("videoProcessing", "HDR10 Tone Mapping", \.videoProcessing,
               "Fits HDR10 films brighter than your TV to the peak brightness you pick, on the device instead of in the TV. Such films then play on the software route.",
               [("Off", nil)] + [600, 800, 1000, 1500, 2000].map { ("\($0) nits", VideoProcessingOptions(targetPeakNits: Double($0))) },
               experimental: true),
        toggle("attemptsHDRMasterOnUnprovenPanel", "Try HDR When Unsure", \.attemptsHDRMasterOnUnprovenPanel,
               "Offers HDR to a display that has not confirmed it is in HDR mode yet."),
        toggle("panelPresentsDolbyVision", "Treat This Display as Dolby Vision", \.panelPresentsDolbyVision,
               "Tells the engine the screen shows Dolby Vision even when the system does not say so. Only for testing.", experimental: true),
    ]

    private static let spatialAudio: [EngineOption] = [
        EngineOption(id: "objectAudioRendering", title: "Height Channels",
                     detail: "Renders TrueHD Atmos and DTS:X with their height channels for the speakers you have, instead of a flat 7.1. Pick the layout closest to your speakers. Best Fit sends lossless PCM, or Apple's APAC over AirPlay; the other two force one of them.",
                     choices: heightChoices),
        toggle("rendersDTSXObjectAudio", "DTS:X Heights", \.rendersDTSXObjectAudio,
               "Whether Height Channels covers DTS:X as well as TrueHD Atmos. Off plays DTS:X as lossless 7.1."),
        cases("audioBridgeMode", "Decoded Audio", \.audioBridgeMode,
              "How sound Apple's player cannot take directly, such as TrueHD and DTS-HD, is handed to it. Lossless needs a system that accepts multichannel PCM. Surround uses Dolby Digital Plus, which more devices accept as surround.",
              names: ["lossless": "Lossless", "surroundCompat": "Surround"]),
        toggle("confirmAtmos", "Confirm Atmos", \.confirmAtmos,
               "Reads a little of each Dolby Digital Plus track to check it really carries Atmos, so its label is right."),
    ]

    private static let heightChoices: [EngineOption.Choice] = {
        var choices = [EngineOption.Choice(id: "off", title: "Off") { $0.objectAudioRendering = .off }]
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "render.\(layout.rawValue)", title: String(localized: "\(layout.rawValue), Best Fit")) { $0.objectAudioRendering = .render(layout) })
        }
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "lpcm.\(layout.rawValue)", title: String(localized: "\(layout.rawValue), Lossless PCM")) { $0.objectAudioRendering = .lpcm(layout) })
        }
        for layout in SpatialSpeakerLayout.allCases {
            choices.append(.init(id: "apac.\(layout.rawValue)", title: String(localized: "\(layout.rawValue), APAC")) { $0.objectAudioRendering = .apac(layout) })
        }
        return choices
    }()

    private static let sound: [EngineOption] = [
        values("shaping.binaural", "Headphone Surround", \.audioShaping.binaural,
               "Turns surround and height channels into stereo you hear around you on any headphones.",
               [("On", true), ("Off", false)], loads: .all),
        values("shaping.compressor", "Night Mode", \.audioShaping.compressor,
               "Brings quiet speech up and loud scenes down.",
               [("Off", nil), ("Light", AudioShaping.Compressor(thresholdDB: -24, ratio: 2, makeupGainDB: 5)), ("Full", AudioShaping.Compressor.night)], loads: .all),
        values("shaping.dialogue", "Dialogue Boost", \.audioShaping.dialogueGainDB,
               "Raises voices above the rest of the sound.",
               [("Off", 0), ("3 dB", 3), ("6 dB", 6), ("9 dB", 9), ("12 dB", 12)], loads: .all),
        values("shaping.loudness", "Raise Quiet Films", \.audioShaping.loudnessTargetLUFS,
               "Lifts films that are quieter than this overall. It never turns a loud one down.",
               [("Off", nil), ("Broadcast, -24 LUFS", -24), ("Louder, -20 LUFS", -20), ("Loudest, -16 LUFS", -16)], loads: .all),
        values("shaping.channels", "Most Channels", \.audioShaping.maxChannels,
               "Folds sound with more channels down to this many.",
               [("Off", nil), ("Stereo", 2), ("5.1", 6)], loads: .all),
    ]

    /// Apple TV only: no other device hands undecoded audio to a receiver.
    private static let passthrough: [EngineOption] = passthroughCodecs.map { codec in
        let names: [String: (String, String)] = [
            "ac3": ("Dolby Digital", "Sends Dolby Digital to the receiver undecoded."),
            "eac3": ("Dolby Digital Plus", "Sends Dolby Digital Plus, with or without Atmos, to the receiver undecoded."),
            "dts": ("DTS", "Sends DTS undecoded. DTS-HD and DTS:X go as their plain DTS core unless DTS-HD is on too."),
            "dtsHD": ("DTS-HD and DTS:X", "Sends DTS-HD whole. Loud parts can drop to plain DTS."),
            "trueHD": ("TrueHD", "Sends TrueHD, with its Atmos, whole. Needs eight channels at 192 kHz all the way to the receiver, which many TVs do not pass on."),
        ]
        let (title, detail) = names[codec.rawValue] ?? (codec.rawValue, "Sends this format to the receiver undecoded.")
        return EngineOption(id: "passthrough.\(codec.rawValue)", title: title, detail: Nether.text(detail) + " "
                                + String(localized: "Turn the volume down first: a receiver that does not recognise it plays loud white noise or nothing. Needs HDMI, normal speed, and Continuous Audio Connection off in the Apple TV's audio settings."),
                            experimental: true, choices: [
            .init(id: "on", title: "On") {
                $0.audioBitstreamPassthroughCodecs.insert(codec)
                if codec == .trueHD { $0.audioBitstreamMediaClock = true }
            },
            .init(id: "off", title: "Off") { $0.audioBitstreamPassthroughCodecs.remove(codec) },
        ])
    } + [
        toggle("audioBitstreamDecodesDTSX", "Decode DTS:X", \.audioBitstreamDecodesDTSX,
               "Decodes DTS:X here instead of sending it. For receivers whose sound cuts out, because many parts of DTS:X only fit as plain DTS.", experimental: true),
    ] + (sendsEightChannels ? [
        EngineOption(id: "audioBitstreamDTSHDHighBitRate", title: "DTS-HD High Bit Rate",
                     detail: "Sends DTS-HD over eight channels, which has room for its loudest parts. Some receivers play it as noise.",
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
        "upscaleYieldsToAtmos", "Atmos before Upscaling", \.upscaleYieldsToAtmos,
        "Upscaling can cost a video its Dolby Digital Plus Atmos. On keeps the Atmos and does not upscale that video.")

    private static let picture: [EngineOption] = [
        toggle("upscalesFullHDVideo", "Upscale 1080p", \.upscalesFullHDVideo,
               "Scales SDR 1080p video to your screen in the engine instead of the TV. Turn on Upscale SD and 720p in Playback for smaller video."),
        values("upscaleScaler", "Upscaler", \.upscaleScaler,
               "Automatic picks by size. Line Art is Anime4K, for animation. Lanczos is a sharp classic scaler. Applies where upscaling is on.",
               [("Engine's Choice", .automatic), ("Line Art", .lineArt), ("Lanczos", .lanczos)]),
        EngineOption(id: "lineArt.mode", title: "Line Art Mode",
                     detail: "What Anime4K does before it scales: restore lines, restore them softly, remove noise, or only scale.",
                     choices: LineArtSettings.Mode.allCases.map { mode in
                         let names = ["restore": "Restore", "restoreSoft": "Soft Restore", "denoise": "Denoise", "upscaleOnly": "Only Scale"]
                         return .init(id: mode.rawValue, title: names[mode.rawValue] ?? mode.rawValue) { $0.lineArt.mode = mode }
                     }),
        EngineOption(id: "lineArt.size", title: "Line Art Quality",
                     detail: "Larger looks better and costs more. The engine steps down by itself when the device cannot keep up.",
                     choices: LineArtSettings.Size.allCases.map { size in
                         .init(id: "\(size)", title: "\(size)".capitalized) { $0.lineArt.size = size }
                     }),
        EngineOption(id: "ewaLanczos", title: "EWA Lanczos",
                     detail: "A round version of the Lanczos scaler with fewer jagged edges, in three strengths.",
                     choices: [.init(id: "off", title: "Off") { $0.ewaLanczos = nil }]
                         + EWALanczosSettings.Filter.allCases.map { filter in
                             let names = ["ewaLanczos": "Normal", "ewaLanczosSharp": "Sharp", "ewaLanczos4Sharpest": "Sharpest"]
                             return .init(id: filter.rawValue, title: names[filter.rawValue] ?? filter.rawValue) {
                                 $0.ewaLanczos = EWALanczosSettings(filter: filter)
                             }
                         }),
        EngineOption(id: "ewaLanczos.antiringing", title: "EWA Antiringing",
                     detail: "Removes the halos a sharp scaler leaves around edges. Only applies with EWA Lanczos on.",
                     choices: [("Off", Float(0)), ("Half", 0.5), ("Full", 1)].map { title, value in
                         .init(id: title, title: title) { $0.ewaLanczos?.antiringing = value }
                     }),
        EngineOption(id: "ewaLanczos.sigmoid", title: "EWA Sigmoid",
                     detail: "Scales in a softer light curve, which also reduces halos. Only applies with EWA Lanczos on.",
                     choices: [("On", true), ("Off", false)].map { title, value in
                         .init(id: title, title: title) { $0.ewaLanczos?.sigmoid = value }
                     }),
        toggle("declaresDetectedPictureArea", "Detect Black Bars", \.declaresDetectedPictureArea,
               "Looks for black bars that are part of the picture and tells the system about them. Adds up to three seconds to the start."),
        values("deinterlaceMode", "Deinterlacer", \.deinterlaceMode,
               "For interlaced video. Automatic uses the graphics chip and falls back to software.",
               [("Engine's Choice", .auto), ("Software", .software)], loads: .all),
        values("deinterlaceFieldRate", "Deinterlaced Frame Rate", \.deinterlaceFieldRate,
               "Smooth shows every field, 50 or 60 pictures a second. Film shows half as many.",
               [("Smooth", .field), ("Film", .frame)], loads: .all),
        toggle("deinterlaceDecomb", "Decomb", \.deinterlaceDecomb,
               "Leaves parts of an interlaced picture alone where both fields come from the same moment, which keeps them sharper.", loads: .all),
        values("inverseTelecine", "Inverse Telecine", \.inverseTelecine,
               "Recovers the original 24 pictures a second of films stored for television. Automatic decides from a sample.",
               [("Engine's Choice", .auto), ("Off", .off), ("Always", .force)], loads: .all),
    ]

    private static let playback: [EngineOption] = [
        cases("preferredDecodePath", "Player", \.preferredDecodePath,
              "Engine's Choice uses Apple's player where it can. Software always uses the engine's own.",
              names: ["automatic": "Engine's Choice", "software": "Software"]),
        toggle("softwarePathHardwareDecode", "Hardware Decoding in Software Player", \.softwarePathHardwareDecode,
               "Lets the engine's own player decode H.264 and HEVC on the video chip."),
        toggle("escalatesToSoftwarePath", "Fall Back to Software Player", \.escalatesToSoftwarePath,
               "When Apple's player refuses a file, tries the engine's own before giving up. Off shows the error, which helps when testing."),
        toggle("vodStartsPromptly", "Quick Start", \.vodStartsPromptly,
               "Starts and seeks as soon as enough is loaded, instead of waiting for Apple's player to feel sure."),
        values("vodSegmentDuration", "Segment Length", \.vodSegmentDuration,
               "How the engine slices video for Apple's player. Shorter can start and seek faster, and costs more work.",
               [("1 Second", 1), ("2 Seconds", 2), ("4 Seconds", 4)]),
        toggle("progressiveSegmentDelivery", "Progressive Segments", \.progressiveSegmentDelivery,
               "Hands each slice over while it is still being written."),
        values("forwardBufferSegments", "Segments Ahead", \.forwardBufferSegments,
               "How far the engine works ahead of what you see. More survives a slow network and uses more storage.",
               [("10", 10), ("20", 20), ("40", 40), ("80", 80)]),
        toggle("retainsSessionCacheAfterStop", "Keep Cache After Stopping", \.retainsSessionCacheAfterStop,
               "Keeps what was loaded for a moment, so going back into the same film is quicker."),
        cases("softwarePacketCacheStorage", "Software Player Cache", \.softwarePacketCacheStorage,
              "Where the engine's own player keeps what it has loaded.",
              names: ["automatic": "Engine's Choice", "disk": "Disk", "memory": "Memory"]),
        toggle("generatesBackgroundScrubPreviews", "Prepare Scrub Previews", \.generatesBackgroundScrubPreviews,
               "Makes preview pictures for seeking while the film plays."),
        toggle("recognizesBitmapSubtitleText", "Read Picture Subtitles", \.recognizesBitmapSubtitleText,
               "Reads the text in subtitles stored as pictures, such as Blu-ray ones."),
        toggle("transcodesVideoForAirPlayReceiver", "Convert Video for AirPlay", \.transcodesVideoForAirPlayReceiver,
               "iPhone and iPad: converts video an AirPlay screen cannot play. The quality drops."),
    ]

    private static let network: [EngineOption] = [
        toggle("sharesSourceBytes", "Share Downloaded Data", \.sharesSourceBytes,
               "Lets every part of the engine reuse what was already fetched, so nothing is downloaded twice. Uses more memory."),
        values("sourceByteStoreMemoryBytes", "Memory for Shared Data", \.sourceByteStoreMemoryBytes,
               "How much Share Downloaded Data may keep. The engine's own choice is 64 MB here.",
               [("32 MB", 32 << 20), ("64 MB", 64 << 20), ("128 MB", 128 << 20), ("256 MB", 256 << 20)]),
        values("sourceTailPrefetchBytes", "Read the End of the File First", \.sourceTailPrefetchBytes,
               "How much of the end of the file is fetched along with its start. Some files keep their index there.",
               [("64 KB", 64 << 10), ("512 KB", 512 << 10), ("4 MB", 4 << 20)]),
        toggle("heldSourceConnection", "One Long Connection", \.heldSourceConnection,
               "Keeps one connection to the server open instead of asking again every few megabytes."),
        values("maxConcurrentSourceRequests", "Connections at Once", \.maxConcurrentSourceRequests,
               "The most requests the engine may have open to your server.", [("1", 1), ("2", 2), ("4", 4), ("8", 8)]),
        toggle("boundsResumedHeadFetch", "Smaller First Request When Resuming", \.boundsResumedHeadFetch,
               "Reads less of the start of the file when you continue where you left off."),
        toggle("skipsContainerAttachments", "Skip Fonts in the File", \.skipsContainerAttachments,
               "Never loads the fonts an MKV carries for its styled subtitles. They then show in a standard font."),
        toggle("readsContainerAttachmentsAtOpen", "Load Fonts First", \.readsContainerAttachmentsAtOpen,
               "Loads those fonts before the first picture, so the first subtitle already has the right one."),
        toggle("readsContainerAttachmentsAtFirstFrame", "Load Fonts at the First Picture", \.readsContainerAttachmentsAtFirstFrame,
               "Loads those fonts as soon as the picture is up, instead of once playback is steady."),
    ]

    private static let live: [EngineOption] = [
        values("liveJoinProfile", "Channel Start", \.liveJoinProfile,
               "Fast starts a channel within seconds. Safe waits for a full buffer.", [("Fast", .fastZap), ("Safe", .standard)], loads: .live),
        values("dvrWindowSeconds", "Rewind Window", \.dvrWindowSeconds,
               "How far back a channel can be rewound. Uses storage while you watch.",
               [("10 Minutes", 600), ("30 Minutes", 1800), ("1 Hour", 3600), ("2 Hours", 7200), ("4 Hours", 14400)], loads: .live),
        values("liveEdgeCushionSeconds", "Distance from Live", \.liveEdgeCushionSeconds,
               "Playing further behind survives a weaker connection.",
               [("5 Seconds", 5), ("10 Seconds", 10), ("20 Seconds", 20), ("30 Seconds", 30)], loads: .live),
        values("liveRebufferResumeSeconds", "Resume After Stalling", \.liveRebufferResumeSeconds,
               "How much has to be loaded again before a stalled channel continues.",
               [("1 Second", 1), ("3 Seconds", 3), ("6 Seconds", 6)], loads: .live),
        toggle("rejoinsLiveEdgeAfterStall", "Catch Up After Stalling", \.rejoinsLiveEdgeAfterStall,
               "Jumps back to live after a stall when rewinding is not available.", loads: .live),
        values("liveBlockingReload", "Low-Latency Playlists", \.liveBlockingReload,
               "Lets the player wait for the next part of a channel instead of asking again and again.",
               [("On", true), ("Off", false)], loads: .live),
    ]

    private static let diagnostics: [EngineOption] = [
        toggle("nativeVideoFrameDiagnostics", "Frame Diagnostics", \.nativeVideoFrameDiagnostics,
               "Logs gaps between decoded pictures in SDR video played by Apple's player.", loads: .all),
        toggle("nativeVideoFrameRecovery", "Frame Recovery", \.nativeVideoFrameRecovery,
               "Tries to repair SDR video whose picture freezes while the sound goes on.", loads: .all, experimental: true),
        toggle("omitCriteriaColorExtensions", "Leave Colour to the Player", \.omitCriteriaColorExtensions,
               "Does not tell the TV the film's colour format when switching modes. Only for testing."),
        toggle("keepDvh1TagWithoutDV", "Always Label Dolby Vision", \.keepDvh1TagWithoutDV,
               "Labels Dolby Vision video as such on every display. Only for testing."),
    ]
}
