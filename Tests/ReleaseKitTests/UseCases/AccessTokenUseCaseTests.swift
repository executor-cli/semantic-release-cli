import Testing
@testable import ReleaseKit

@Suite("AccessTokenUseCase")
struct AccessTokenUseCaseTests {
    // MARK: - explicit token wins

    @Test("explicit non-empty token returned directly")
    func explicitTokenReturned() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: "explicit-token",
            environmentAccessToken: nil
        )
        #expect(sut.getAccessToken() == "explicit-token")
    }

    @Test("explicit token wins over environment token")
    func explicitTokenWinsOverEnvironment() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: "explicit-token",
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "explicit-token")
    }

    // MARK: - fallback to environment token

    @Test("falls back to environment token when explicit is nil")
    func fallbackToEnvironmentTokenWhenExplicitNil() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: nil,
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "env-token")
    }

    @Test("falls back to environment token when explicit is empty string")
    func fallbackToEnvironmentTokenWhenExplicitEmpty() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: "",
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "env-token")
    }

    // MARK: - nil cases

    @Test("returns nil when both tokens are nil")
    func returnsNilWhenBothNil() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: nil,
            environmentAccessToken: nil
        )
        #expect(sut.getAccessToken() == nil)
    }

    @Test("returns nil when both tokens are empty strings")
    func returnsNilWhenBothEmpty() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: "",
            environmentAccessToken: ""
        )
        #expect(sut.getAccessToken() == nil)
    }

    @Test("returns nil when explicit is nil and environment is empty string")
    func returnsNilWhenExplicitNilAndEnvironmentEmpty() {
        let sut = ReleaseKitFactory.makeAccessTokenUseCase(
            accessToken: nil,
            environmentAccessToken: ""
        )
        #expect(sut.getAccessToken() == nil)
    }
}
