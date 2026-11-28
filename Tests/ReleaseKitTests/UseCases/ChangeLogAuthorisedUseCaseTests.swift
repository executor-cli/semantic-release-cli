import GitCommandLine
import Testing
@testable import ReleaseKit

@Suite("ChangeLogAuthorisedUseCase")
struct ChangeLogAuthorisedUseCaseTests {
    private let sut = ChangeLogAuthorizedUseCaseDefault()

    // MARK: - allowed types (included in changelog)

    @Test(
        "allowed commit types can be added to changelog",
        arguments: [CommitType.feat, .fix, .breaking, .revert, .perf]
    )
    func allowedTypesCanAddCommit(type: CommitType) {
        #expect(sut.canAddCommit(type: type) == true)
    }

    // MARK: - blocked types (excluded from changelog)

    @Test(
        "blocked commit types cannot be added to changelog",
        arguments: [CommitType.docs, .test, .style, .build, .ci, .chore, .other, .refactor]
    )
    func blockedTypesCannotAddCommit(type: CommitType) {
        #expect(sut.canAddCommit(type: type) == false)
    }

    // MARK: - exhaustiveness guard

    @Test("every CommitType is explicitly classified as allowed or blocked")
    func allCommitTypesClassified() {
        let allowed: Set<CommitType> = [.feat, .fix, .breaking, .revert, .perf]
        let blocked: Set<CommitType> = [.docs, .test, .style, .build, .ci, .chore, .other, .refactor]
        let allCases = Set(CommitType.allCases)
        #expect(
            allCases == allowed.union(blocked),
            "A CommitType case is missing from the test classification"
        )
    }
}
