// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// The menu's own words. As strings they are shown as they are: SwiftUI would look up a translation for a literal.
private enum Words {
    static let title = "Engine Options"
    static let conflicts = "Check These"
    static let reset = "Reset Engine Options"
    static let footer = "Changes apply the next time you start something. Default leaves an option to Nether and the engine."
    static let experimental = "Experimental"
}

/// The settings screen for `EngineOptions`, the same on Apple TV, iPhone and iPad. English in every language.
struct EngineOptionsView: View {
    @State private var revision = 0

    var body: some View {
        let _ = revision
        let conflicts = EngineOptions.conflicts()
        List {
            if !conflicts.isEmpty {
                Section(Words.conflicts) {
                    ForEach(conflicts, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
                }
            }
            ForEach(EngineOptions.groups) { group in
                Section(group.title) {
                    ForEach(group.options) { option in
                        NavigationLink {
                            EngineOptionPage(option: option) { revision += 1 }
                        } label: {
                            LabeledContent(option.title, value: EngineOptions.title(of: EngineOptions.value(option), in: option))
                        }
                    }
                }
            }
            Section {
                Button(Words.reset, role: .destructive) {
                    EngineOptions.reset()
                    revision += 1
                }
            } footer: {
                Text(Words.footer)
            }
        }
        .navigationTitle(Words.title)
    }
}

private struct EngineOptionPage: View {
    let option: EngineOption
    let changed: () -> Void
    @State private var value: String

    init(option: EngineOption, changed: @escaping () -> Void) {
        self.option = option
        self.changed = changed
        _value = State(initialValue: EngineOptions.value(option))
    }

    var body: some View {
        List {
            Section {
                row(EngineOptions.automatic, EngineOptions.defaultTitle)
                ForEach(option.choices) { row($0.id, $0.title) }
            } header: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(option.detail)
                    if option.experimental { Label(Words.experimental, systemImage: "flask") }
                }
                .textCase(nil)
                .padding(.bottom, 12)
            }
        }
        .navigationTitle(option.title)
    }

    private func row(_ id: String, _ title: String) -> some View {
        Button {
            UserDefaults.standard.set(id, forKey: EngineOptions.key(option.id))
            value = id
            changed()
        } label: {
            HStack {
                Text(title)
                Spacer()
                if value == id { Image(systemName: "checkmark") }
            }
        }
        .foregroundStyle(.primary)
        .accessibilityAddTraits(value == id ? .isSelected : [])
    }
}
