import CascadeKit
import Testing
@testable import ReleaseKit

private struct AccessTokenUseCaseMock: AccessTokenUseCase {
    let token: String?

    func getAccessToken() -> String? {
        token
    }
}

struct ReleaseKitPluginTests {
    @Test
    func makeAccessTokenUseCase_resolvesThroughCascadeKitWithTheCallerValues() {
        withDependencies {
            $0.accessTokenUseCase = { accessToken, environmentAccessToken in
                AccessTokenUseCaseMock(token: "\(accessToken ?? "")-\(environmentAccessToken ?? "")")
            }
        } operation: {
            let sut = ReleaseKitFactory.makeAccessTokenUseCase(
                accessToken: "explicit",
                environmentAccessToken: "environment"
            )

            #expect(sut is AccessTokenUseCaseMock)
            #expect(sut.getAccessToken() == "explicit-environment")
        }
    }
}
