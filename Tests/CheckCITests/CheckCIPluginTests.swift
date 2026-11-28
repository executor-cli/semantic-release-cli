import CascadeKit
import ExecutorCore
import Testing
@testable import CheckCI

private struct CommitTitleServicesMock: CommitTitle.Services {
    func lastCommitTitle(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        "feat: mock"
    }
}

struct CheckCIPluginTests {
    @Test
    func commitTitleFactory_resolvesThroughCascadeKit() {
        withDependencies {
            $0.commitTitleService = { CommitTitleServicesMock() }
        } operation: {
            #expect(CommitTitle.Factory.defaultService() is CommitTitleServicesMock)
        }
    }

    @Test
    func formatterFactory_resolvesThroughCascadeKit() {
        withDependencies {
            $0.checkCIFormatter = { FormatterMock() }
        } operation: {
            #expect(CheckCIRunner.Factory.defaultFormatter() is FormatterMock)
        }
    }
}
