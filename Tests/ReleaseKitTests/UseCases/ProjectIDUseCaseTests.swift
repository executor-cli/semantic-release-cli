import Testing
@testable import ReleaseKit

@Suite("ProjectIDUseCase")
struct ProjectIDUseCaseTests {
    // MARK: - explicit project ID wins

    @Test("explicit non-empty project ID returned directly")
    func explicitProjectIDReturned() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: "explicit-id",
            environmentProjectID: nil
        )
        #expect(sut.getProjectID() == "explicit-id")
    }

    @Test("explicit project ID wins over environment project ID")
    func explicitProjectIDWinsOverEnvironment() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: "explicit-id",
            environmentProjectID: "env-id"
        )
        #expect(sut.getProjectID() == "explicit-id")
    }

    // MARK: - fallback to environment project ID

    @Test("falls back to environment project ID when explicit is nil")
    func fallbackToEnvironmentIDWhenExplicitNil() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: nil,
            environmentProjectID: "env-id"
        )
        #expect(sut.getProjectID() == "env-id")
    }

    @Test("falls back to environment project ID when explicit is empty string")
    func fallbackToEnvironmentIDWhenExplicitEmpty() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: "",
            environmentProjectID: "env-id"
        )
        #expect(sut.getProjectID() == "env-id")
    }

    // MARK: - nil cases

    @Test("returns nil when both project IDs are nil")
    func returnsNilWhenBothNil() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: nil,
            environmentProjectID: nil
        )
        #expect(sut.getProjectID() == nil)
    }

    @Test("returns nil when both project IDs are empty strings")
    func returnsNilWhenBothEmpty() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: "",
            environmentProjectID: ""
        )
        #expect(sut.getProjectID() == nil)
    }

    @Test("returns nil when explicit is nil and environment is empty string")
    func returnsNilWhenExplicitNilAndEnvironmentEmpty() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: nil,
            environmentProjectID: ""
        )
        #expect(sut.getProjectID() == nil)
    }

    // MARK: - numeric project IDs (GitLab uses integer IDs)

    @Test("numeric project ID string is returned as-is")
    func numericProjectIDReturned() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: "66511609",
            environmentProjectID: nil
        )
        #expect(sut.getProjectID() == "66511609")
    }

    @Test("numeric environment project ID returned when explicit absent")
    func numericEnvironmentIDReturnedWhenExplicitAbsent() {
        let sut = ReleaseKitFactory.makeProjectIDUseCase(
            projectID: nil,
            environmentProjectID: "66511609"
        )
        #expect(sut.getProjectID() == "66511609")
    }
}
