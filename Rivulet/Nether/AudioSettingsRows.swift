// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import UIKit

/// The Apple TV rows for `AudioSettings`. Their descriptions come from `AudioSettings.detail(forRow:)`.
extension AudioSettings {
    static var rows: [SettingsRowItem] {
        let output: [SettingsRowItem] = [
            .header("Sound"),
            SettingsRowItem(id: "audio_output", title: "Audio Output",
                            kind: .navigationValue(.audioOutputPicker, value: { AudioSettings.output.title })),
            SettingsRowItem(id: "audio_layout", title: "Height Speakers",
                            kind: .navigationValue(.heightSpeakersPicker, value: { layout }), isEnabled: { playsHeight }),
            SettingsRowItem(id: "audio_dtsx", title: "DTS:X Height Channels",
                            kind: .toggle(get: { playsDTSXHeight }, set: { playsDTSXHeight = $0 }), isEnabled: { playsHeight }),
            SettingsRowItem(id: "audio_formats", title: "Passthrough Formats", kind: .navigation(.passthroughFormats),
                            isEnabled: { AudioSettings.output == .passthrough }),
        ]
        return output + adjustments.map { id in
            SettingsRowItem(id: "audio_option_\(id)", verbatim: title(id),
                            kind: .cycle(value: { strengthTitle(strength(id), id) }, next: { nextStrength(id) }))
        }
    }

    static var outputPicker: [SettingsRowItem] {
        Output.choices.map { choice in
            SettingsRowItem(id: "audio_output_\(choice.rawValue)", verbatim: choice.title,
                            kind: .option(isSelected: { output == choice }, select: { setOutput(choice) }))
        }
    }

    static var layoutPicker: [SettingsRowItem] {
        layouts.map { choice in
            SettingsRowItem(id: "audio_layout_\(choice)", verbatim: choice,
                            kind: .option(isSelected: { layout == choice }, select: { setLayout(choice) }))
        }
    }

    static var formatRows: [SettingsRowItem] {
        formats.map { id in
            SettingsRowItem(id: "audio_option_\(id)", verbatim: title(id),
                            kind: .toggle(get: { isOn(format: id) }, set: { setFormat(id, on: $0) }))
        } + (EngineOptions.sendsEightChannels ? [] : [
            // Possible in principle, so it is shown, but greyed out: `EngineOptions.sendsEightChannels` says why.
            SettingsRowItem(id: "audio_no_truehd", verbatim: "TrueHD",
                            kind: .info(value: { String(localized: "Not Available") }), isEnabled: { false }),
        ])
    }
}
