/// How this installation introduces itself to plex.tv and to Plex servers.
public struct ClientIdentity: Hashable, Sendable {
    /// Stable for one installation. Plex lists devices by it.
    public var clientIdentifier: String
    public var product: String
    public var version: String
    /// "tvOS", "iOS" or "iPadOS".
    public var platform: String
    public var platformVersion: String
    public var deviceName: String

    public init(
        clientIdentifier: String,
        product: String = "Nether",
        version: String,
        platform: String,
        platformVersion: String,
        deviceName: String
    ) {
        self.clientIdentifier = clientIdentifier
        self.product = product
        self.version = version
        self.platform = platform
        self.platformVersion = platformVersion
        self.deviceName = deviceName
    }

    /// Request headers. The token travels as a header, never in a URL, because URLs get logged.
    public func headers(token: AccessToken? = nil) -> [String: String] {
        var headers = [
            "Accept": "application/json",
            "X-Plex-Client-Identifier": clientIdentifier,
            "X-Plex-Product": product,
            "X-Plex-Version": version,
            "X-Plex-Platform": platform,
            "X-Plex-Platform-Version": platformVersion,
            "X-Plex-Device-Name": deviceName,
        ]
        headers["X-Plex-Token"] = token?.rawValue
        return headers
    }
}
