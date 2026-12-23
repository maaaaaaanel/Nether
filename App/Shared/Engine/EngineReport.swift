import Foundation

#if !NETHER_NO_ENGINE
import PlayerEngine
import Synchronization
#endif

/// What the linked player engine says about itself. Shown in Settings and checked by CI, which is how we
/// know that the package traits really are compiled in.
struct EngineReport: Codable, Sendable {
    struct Component: Codable, Identifiable, Sendable {
        var id: String
        var isBuiltIn: Bool
    }

    /// Nil in the Apple TV preview app, which has no engine.
    var engineVersion: String?
    var components: [Component] = []
    /// The engine's own line naming the FFmpeg that answered. It starts with "ERROR" when it is the wrong one.
    var ffmpeg: String?
    /// Set when the engine could not start.
    var failure: String?
    var isPersonalBuild = BuildFeatures.isPersonalBuild

    @MainActor static let current = make()

    func writeToCaches() {
        let url = URL.cachesDirectory.appending(path: "engine-report.json")
        do {
            try JSONEncoder().encode(self).write(to: url, options: .atomic)
        } catch {
            print("Could not write the engine report: \(error)")
        }
    }

    #if NETHER_NO_ENGINE
    @MainActor private static func make() -> EngineReport { EngineReport() }
    #else
    @MainActor private static func make() -> EngineReport {
        var report = EngineReport(
            engineVersion: AetherEngine.version,
            components: AetherEngine.OptionalComponent.allCases.map {
                Component(id: $0.traitName, isBuiltIn: $0.isBuiltIn)
            }
        )

        // The first engine in a process logs which FFmpeg it reached, so listen before creating it.
        let log = LineLog()
        // @Sendable keeps the closure off the main actor: the engine calls it from its own threads.
        EngineLog.handler = { @Sendable line in log.append(line) }
        defer { EngineLog.handler = nil }
        do {
            _ = try AetherEngine()
        } catch {
            report.failure = String(describing: error)
        }
        report.ffmpeg = log.firstLine(containing: "libavcodec")
        return report
    }
    #endif
}

#if !NETHER_NO_ENGINE
/// The engine logs from any thread.
private final class LineLog: Sendable {
    private let lines = Mutex<[String]>([])

    func append(_ line: String) {
        lines.withLock { $0.append(line) }
    }

    func firstLine(containing text: String) -> String? {
        lines.withLock { lines in lines.first { $0.contains(text) } }
    }
}
#endif
