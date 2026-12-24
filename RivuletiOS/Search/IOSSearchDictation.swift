// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AVFAudio
import Combine
import Speech
import SwiftUI

/// Search by voice on iPad and iPhone. Apple's microphone never showed in this app's search field, though
/// `searchDictationBehavior` asked for it, so this listens itself and writes what it hears into the search.
/// It stops after a short silence.
@MainActor
final class IOSSearchDictation: ObservableObject {
    enum Problem: Identifiable {
        case notAllowed, unavailable

        var id: Self { self }
    }

    /// The language last picked; empty is the first keyboard's.
    static let languageKey = "netherSearchLanguage"

    @Published private(set) var isListening = false
    @Published var problem: Problem?

    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognition: SFSpeechRecognitionTask?
    /// Kept while it listens, or its answers stop.
    private var recognizer: SFSpeechRecognizer?
    private var silence: Task<Void, Never>?
    private var isStarting = false
    /// Counts every start and stop, so a late answer from an earlier one is ignored.
    private var generation = 0
    /// The app's own audio setup, put back afterwards.
    private var savedAudio: (category: AVAudioSession.Category, mode: AVAudioSession.Mode,
                             policy: AVAudioSession.RouteSharingPolicy, options: AVAudioSession.CategoryOptions)?

    /// The languages of the person's keyboards, then of the device, that speech can be recognised in.
    static func languages() -> [Locale] {
        let supported = SFSpeechRecognizer.supportedLocales().map { $0.identifier(.bcp47) }
        var seen = Set<String>()
        return (UITextInputMode.activeInputModes.compactMap(\.primaryLanguage) + Locale.preferredLanguages)
            .map { Locale(identifier: $0) }
            .compactMap { locale in
                guard let code = locale.language.languageCode?.identifier else { return nil }
                let exact = locale.identifier(.bcp47)
                // "pt" or "en-PT" has no recogniser of its own; any of that language does.
                guard let match = supported.contains(exact) ? exact
                    : supported.sorted().first(where: { $0 == code || $0.hasPrefix(code + "-") }),
                    seen.insert(code).inserted else { return nil }
                return Locale(identifier: match)
            }
    }

    static func name(of language: Locale) -> String {
        Locale.current.localizedString(forIdentifier: language.identifier) ?? language.identifier
    }

    func toggle(hear: @escaping (String) -> Void) {
        if isListening { stop() } else { start(hear: hear) }
    }

    private func start(hear: @escaping (String) -> Void) {
        guard !isStarting else { return }
        isStarting = true
        generation += 1
        let current = generation
        Task {
            defer { isStarting = false }
            guard await Self.isAllowed() else {
                if current == generation { problem = .notAllowed }
                return
            }
            // The page may have closed while iOS asked for permission.
            guard current == generation else { return }
            do {
                try listen(generation: current, hear: hear)
            } catch {
                print("[Dictation] Could not listen: \(error.localizedDescription)")
                stop()
                problem = .unavailable
            }
        }
    }

    func stop() {
        generation += 1
        silence?.cancel()
        silence = nil
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        engine = nil
        request?.endAudio()
        request = nil
        recognition?.cancel()
        recognition = nil
        recognizer = nil
        if let savedAudio {
            let session = AVAudioSession.sharedInstance()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(savedAudio.category, mode: savedAudio.mode, policy: savedAudio.policy,
                                     options: savedAudio.options)
        }
        savedAudio = nil
        isListening = false
    }

    private struct NoSpeech: LocalizedError {
        var errorDescription: String? { "no recogniser or microphone" }
    }

    private func listen(generation current: Int, hear: @escaping (String) -> Void) throws {
        let languages = Self.languages()
        let picked = UserDefaults.standard.string(forKey: Self.languageKey)
        guard let language = languages.first(where: { $0.identifier == picked }) ?? languages.first,
              let recognizer = SFSpeechRecognizer(locale: language), recognizer.isAvailable else { throw NoSpeech() }

        // Music would be heard as words.
        if MusicQueue.shared.playbackState == .playing { MusicQueue.shared.pause() }
        let session = AVAudioSession.sharedInstance()
        savedAudio = (session.category, session.mode, session.routeSharingPolicy, session.categoryOptions)
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .search
        request.addsPunctuation = false
        let engine = AVAudioEngine()
        // A format without a sample rate means there is no microphone, and a tap on it would crash.
        guard engine.inputNode.outputFormat(forBus: 0).sampleRate > 0 else { throw NoSpeech() }
        self.request = request
        self.engine = engine
        self.recognizer = recognizer
        Self.feed(request, from: engine.inputNode)
        engine.prepare()
        try engine.start()

        recognition = Self.recognise(request, with: recognizer) { [weak self] text, isDone in
            guard let self, current == generation else { return }
            if let text, !text.isEmpty {
                hear(text)
                stopAfterSilence(.seconds(1.8))
            }
            if isDone { stop() }
        }
        isListening = true
        stopAfterSilence(.seconds(7))
    }

    private func stopAfterSilence(_ wait: Duration) {
        silence?.cancel()
        silence = Task { [weak self] in
            try? await Task.sleep(for: wait)
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    // MARK: - Off the main thread. The system calls these closures on its own threads.

    private nonisolated static func isAllowed() async -> Bool {
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        guard speech else { return false }
        return await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
        }
    }

    private nonisolated static func feed(_ request: SFSpeechAudioBufferRecognitionRequest, from input: AVAudioInputNode) {
        input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in
            request.append(buffer)
        }
    }

    private nonisolated static func recognise(
        _ request: SFSpeechAudioBufferRecognitionRequest,
        with recognizer: SFSpeechRecognizer,
        answer: @escaping @MainActor @Sendable (_ text: String?, _ isDone: Bool) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let text = result?.bestTranscription.formattedString
            let isDone = error != nil || result?.isFinal == true
            Task { @MainActor in answer(text, isDone) }
        }
    }
}

/// The button above the results: tap to speak, hold to pick the language when there is more than one.
struct IOSSearchDictationButton: View {
    @ObservedObject var dictation: IOSSearchDictation
    let hear: (String) -> Void
    @AppStorage(IOSSearchDictation.languageKey) private var picked = ""
    @State private var languages: [Locale] = []
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button { dictation.toggle(hear: hear) } label: {
            Label(dictation.isListening ? "Listening…" : "Search by Voice",
                  systemImage: dictation.isListening ? "waveform" : "mic.fill")
                .font(.body.weight(.semibold))
                .symbolEffect(.variableColor.iterative, isActive: dictation.isListening)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .contextMenu {
            if languages.count > 1 {
                Picker("Language", selection: Binding(
                    get: { languages.contains { $0.identifier == picked } ? picked : languages[0].identifier },
                    set: { picked = $0 }
                )) {
                    ForEach(languages, id: \.identifier) {
                        Text(verbatim: IOSSearchDictation.name(of: $0)).tag($0.identifier)
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .onAppear { languages = IOSSearchDictation.languages() }
        .onDisappear { dictation.stop() }
        .alert(item: $dictation.problem) { problem in
            switch problem {
            case .notAllowed:
                Alert(title: Text("Microphone Is Off"),
                      message: Text("To search by voice, turn on Microphone and Speech Recognition for this app in Settings."),
                      primaryButton: .default(Text("Open Settings")) {
                          if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                      },
                      secondaryButton: .cancel())
            case .unavailable:
                Alert(title: Text("Couldn't Listen"), message: Text("Speech recognition isn't available right now. Try again in a moment."))
            }
        }
    }
}
