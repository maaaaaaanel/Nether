/// A Plex access token that cannot end up in a log by accident.
///
/// Every way Swift turns a value into text (`print`, string interpolation, `dump`, `reflecting:`) gives
/// "<redacted>". The type is deliberately not `Codable`: the Keychain store reads `rawValue` explicitly.
public struct AccessToken: Hashable, Sendable {
    /// The secret itself. Use it only for the request header and the Keychain.
    public let rawValue: String

    /// Returns nil for an empty or whitespace-only string.
    public init?(_ rawValue: String) {
        guard rawValue.contains(where: { !$0.isWhitespace }) else { return nil }
        self.rawValue = rawValue
    }
}

extension AccessToken: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted>" }
    public var debugDescription: String { "<redacted>" }
    public var customMirror: Mirror { Mirror(self, children: [:]) }
}
