import Foundation
import Testing
@testable import ReleaseKit

@Suite("APIURLUseCase")
struct APIURLUseCaseTests {
    private let gitlabAPIURL = URL(string: "https://gitlab.com/api/v4")!
    private let githubAPIURL = URL(string: "https://api.github.com")!

    // MARK: - explicit URL wins

    @Test("explicit URL returned directly")
    func explicitURLReturned() {
        let sut = ReleaseKitFactory.makeAPIURLUseCase(
            apiURL: gitlabAPIURL,
            environmentAPIValue: nil
        )
        #expect(sut.getAPIURL() == gitlabAPIURL)
    }

    @Test("explicit URL wins over environment URL")
    func explicitURLWinsOverEnvironment() {
        let sut = ReleaseKitFactory.makeAPIURLUseCase(
            apiURL: gitlabAPIURL,
            environmentAPIValue: "https://api.github.com"
        )
        #expect(sut.getAPIURL() == gitlabAPIURL)
    }

    // MARK: - fallback to environment URL

    @Test("falls back to environment URL when explicit is nil")
    func fallbackToEnvironmentURLWhenExplicitNil() {
        let sut = ReleaseKitFactory.makeAPIURLUseCase(
            apiURL: nil,
            environmentAPIValue: "https://api.github.com"
        )
        #expect(sut.getAPIURL() == githubAPIURL)
    }

    @Test("environment URL string is converted to URL")
    func environmentURLStringConvertedToURL() {
        let sut = ReleaseKitFactory.makeAPIURLUseCase(
            apiURL: nil,
            environmentAPIValue: "https://gitlab.com/api/v4"
        )
        #expect(sut.getAPIURL() == gitlabAPIURL)
    }

    // MARK: - nil cases

    @Test("returns nil when both explicit and environment are nil")
    func returnsNilWhenBothNil() {
        let sut = ReleaseKitFactory.makeAPIURLUseCase(
            apiURL: nil,
            environmentAPIValue: nil
        )
        #expect(sut.getAPIURL() == nil)
    }
}
