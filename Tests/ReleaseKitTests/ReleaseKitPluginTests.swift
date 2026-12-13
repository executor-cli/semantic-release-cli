import CascadeKit
import GitCommandLine
import Testing
@testable import ReleaseKit

private final class ChangeLogAuthorizedUseCaseSpy: ChangeLogAuthorizedUseCase, @unchecked Sendable {
    private(set) var receivedTypes: [CommitType] = []

    func canAddCommit(type: CommitType) -> Bool {
        receivedTypes.append(type)
        return true
    }
}

struct ReleaseKitPluginTests {
    @Test
    func changeLogService_usesTheOverriddenUseCase() throws {
        let spy = ChangeLogAuthorizedUseCaseSpy()
        let commit = GitCommit(
            message: "feat: add",
            type: .feat,
            hash: "abc123",
            shortHash: "abc",
            date: "2024-01-01"
        )

        _ = try withDependencies {
            $0.changeLogAuthorizedUseCase = spy
        } operation: {
            try ChangeLogServiceDefault().createChangeLog(from: [commit], tag: "1.0.0", previousTag: nil)
        }

        #expect(spy.receivedTypes == [.feat])
    }
}
