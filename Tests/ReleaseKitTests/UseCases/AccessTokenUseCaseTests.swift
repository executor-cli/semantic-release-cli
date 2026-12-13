import Testing
@testable import ReleaseKit

@Suite("AccessTokenUseCase")
struct AccessTokenUseCaseTests {
    // MARK: - explicit token wins

    @Test("explicit non-empty token returned directly")
    func explicitTokenReturned() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: "explicit-token",
            environmentAccessToken: nil
        )
        #expect(sut.getAccessToken() == "explicit-token")
    }

    @Test("explicit token wins over environment token")
    func explicitTokenWinsOverEnvironment() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: "explicit-token",
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "explicit-token")
    }

    // MARK: - fallback to environment token

    @Test("falls back to environment token when explicit is nil")
    func fallbackToEnvironmentTokenWhenExplicitNil() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: nil,
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "env-token")
    }

    @Test("falls back to environment token when explicit is empty string")
    func fallbackToEnvironmentTokenWhenExplicitEmpty() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: "",
            environmentAccessToken: "env-token"
        )
        #expect(sut.getAccessToken() == "env-token")
    }

    // MARK: - nil cases

    @Test("returns nil when both tokens are nil")
    func returnsNilWhenBothNil() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: nil,
            environmentAccessToken: nil
        )
        #expect(sut.getAccessToken() == nil)
    }

    @Test("returns nil when both tokens are empty strings")
    func returnsNilWhenBothEmpty() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: "",
            environmentAccessToken: ""
        )
        #expect(sut.getAccessToken() == nil)
    }

    @Test("returns nil when explicit is nil and environment is empty string")
    func returnsNilWhenExplicitNilAndEnvironmentEmpty() {
        let sut = AccessTokenUseCaseDefault(
            accessToken: nil,
            environmentAccessToken: ""
        )
        #expect(sut.getAccessToken() == nil)
    }
}
