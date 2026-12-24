// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// `AudioSettings` in Account > Playback.
struct IOSAudioSettings: View {
    @State private var revision = 0

    var body: some View {
        let _ = revision
        Section {
            Picker("Audio Output", selection: binding({ AudioSettings.output }, AudioSettings.setOutput)) {
                ForEach(AudioSettings.Output.choices) { Text($0.title).tag($0) }
            }
            if AudioSettings.playsHeight {
                Picker("Height Speakers", selection: binding({ AudioSettings.layout }, AudioSettings.setLayout)) {
                    ForEach(AudioSettings.layouts, id: \.self) { Text($0).tag($0) }
                }
                Toggle("DTS:X Height Channels", isOn: binding({ AudioSettings.playsDTSXHeight }, { AudioSettings.playsDTSXHeight = $0 }))
            }
        } header: {
            Text("Sound")
        } footer: {
            Text(AudioSettings.detail(forRow: "audio_output") ?? "")
        }
        ForEach(AudioSettings.adjustments, id: \.self) { id in
            Section {
                Picker(AudioSettings.title(id), selection: binding({ AudioSettings.strength(id) }, { AudioSettings.setStrength($0, id) })) {
                    ForEach(AudioSettings.strengths(id), id: \.self) { Text(AudioSettings.strengthTitle($0, id)).tag($0) }
                }
            } footer: {
                Text(AudioSettings.option(id)?.detail ?? "")
            }
        }
    }

    private func binding<Value>(_ get: @escaping () -> Value, _ set: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(get: get, set: { set($0); revision += 1 })
    }
}
