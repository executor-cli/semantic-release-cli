import CascadeKit
import FileSystemKit
import Testing
@testable import CheckCI

private struct CommitTitleServicesMock: CommitTitle.Services {
    func lastCommitTitle(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        "feat: mock"
    }
}

struct CheckCIPluginTests {
    @Test
    func checkCommitTitle_usesTheOverriddenServiceAndFormatter() throws {
        let formatter = FormatterMock()

        try withDependencies {
            $0.commitTitleService = CommitTitleServicesMock()
            $0.checkCIFormatter = formatter
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }

        #expect(formatter.successMessageCalled)
    }
}
