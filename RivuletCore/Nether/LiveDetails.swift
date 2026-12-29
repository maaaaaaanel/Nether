// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Details for a Live TV channel, the same on every device. No server describes a channel's stream, so the video and
/// audio rows are what the engine read from it.
extension PlaybackDetails {
    /// The engine's reading of a stream. Each player's adapter fills it.
    struct LiveStream {
        struct Audio {
            var language: String?
            var codec: String
            var channels: Int
            /// Bits per second, 0 when the stream doesn't say.
            var bitrate: Int
            var isAtmos: Bool
        }

        var codec: String?
        var width = 0
        var height = 0
        var frameRate: Double?
        /// Bits per second, 0 when the stream doesn't say.
        var bitrate = 0
        var audio: [Audio] = []
    }

    /// No stream address: an IPTV one holds the sign-in.
    static func liveSections(channel: UnifiedChannel, route: String, stream: LiveStream?, host: Host = Host()) -> [Section] {
        let name = [channel.channelNumber.map { "\($0)" }, channel.name].compactMap { $0 }.joined(separator: " ")
        var sections = [Section(title: String(localized: "SOURCE"), rows: [
            Row(label: String(localized: "Channel"), value: name),
            Row(label: String(localized: "Provider"), value: channel.sourceType.displayName),
            Row(label: String(localized: "Route"), value: route),
        ])]
        guard let stream else { return sections }

        var video: [Row] = []
        if let codec = stream.codec, !codec.isEmpty {
            video.append(Row(label: String(localized: "Format"), value: codec.uppercased()))
        }
        if let profile = host.dvProfile, profile > 0 {
            video.append(Row(label: "Dolby Vision", value: String(localized: "Profile \(profile)")))
        } else if let hdr = host.hdr {
            video.append(Row(label: "HDR", value: hdr.title))
        }
        let color = [host.bitDepth.map { "\($0)-bit" }, host.colorMatrix].compactMap { $0 }
        if !color.isEmpty { video.append(Row(label: String(localized: "Color"), value: color.joined(separator: " · "))) }
        if stream.width > 0, stream.height > 0 {
            video.append(Row(label: String(localized: "Dimensions"), value: "\(stream.width) × \(stream.height)"))
        }
        if let rate = stream.frameRate, rate > 0 {
            video.append(Row(label: String(localized: "Frame Rate"), value: frameRateLabel(rate)))
        }
        if let upscale = host.upscale { video.append(Row(label: String(localized: "Upscaling"), value: upscale)) }
        if stream.bitrate > 0 {
            video.append(Row(label: String(localized: "Bitrate"), value: PlayerInfoFormat.bitrate(stream.bitrate)))
        }
        if !video.isEmpty { sections.append(Section(title: String(localized: "VIDEO"), rows: video)) }

        let audio = stream.audio.enumerated().map { index, track -> Row in
            let language = track.language.flatMap { $0.isEmpty || $0 == "und" ? nil : $0 }
            let format = track.codec.isEmpty ? nil : MediaTrack(
                id: index, name: "", codec: track.codec, channels: track.channels > 0 ? track.channels : nil,
                profile: track.isAtmos ? "atmos" : nil).audioFormat
            let value = [format, track.bitrate > 0 ? PlayerInfoFormat.bitrate(track.bitrate) : nil]
                .compactMap { $0 }.joined(separator: " · ")
            return Row(label: language.map { Locale.current.localizedString(forLanguageCode: $0) ?? $0 }
                           ?? String(localized: "Track \(index + 1)"),
                       value: value.isEmpty ? String(localized: "Unknown") : value)
        }
        if !audio.isEmpty { sections.append(Section(title: String(localized: "AUDIO"), rows: audio)) }
        return sections
    }
}
