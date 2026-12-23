import Testing

@testable import PlexKit

@Suite struct AccessTokenTests {
    private let secret = "s3cret-value"

    @Test func neverPrintsItsValue() throws {
        let token = try #require(AccessToken(secret))
        var dumped = ""
        dump(token, to: &dumped)
        let holder: [String: AccessToken?] = ["token": token]

        let texts = ["\(token)", String(describing: token), String(reflecting: token), dumped, "\(holder)"]
        for text in texts {
            #expect(!text.contains(secret))
        }
        #expect(token.rawValue == secret)
    }

    @Test(arguments: ["", "  ", "\n"]) func rejectsBlankValues(_ value: String) {
        #expect(AccessToken(value) == nil)
    }
}

@Suite struct ClientIdentityTests {
    private let identity = ClientIdentity(
        clientIdentifier: "id-1", version: "0.1.0", platform: "tvOS", platformVersion: "26.2",
        deviceName: "Living Room"
    )

    @Test func headersWithoutToken() {
        let headers = identity.headers()
        #expect(headers["X-Plex-Client-Identifier"] == "id-1")
        #expect(headers["X-Plex-Product"] == "Nether")
        #expect(headers["X-Plex-Platform"] == "tvOS")
        #expect(headers["Accept"] == "application/json")
        #expect(headers["X-Plex-Token"] == nil)
    }

    @Test func headersCarryTheToken() {
        #expect(identity.headers(token: AccessToken("abc"))["X-Plex-Token"] == "abc")
    }
}

@Suite struct SampleCatalogTests {
    @Test func identifiersAreUnique() {
        let ids = (SampleCatalog.movies + SampleCatalog.shows).map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(SampleCatalog.movies.allSatisfy { $0.kind == .movie })
        #expect(SampleCatalog.shows.allSatisfy { $0.kind == .show })
    }
}
