import CascadeKit
import ExecutorCore
import Testing
@testable import GitCommandLine

private struct GitCommandExecutableMockError: Error {}

private struct GitCommandExecutableThrowingMock: GitCommandExecutable {
    func execute(_ arguments: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        throw GitCommandExecutableMockError()
    }
}

private struct GitCommandExecutableTagMock: GitCommandExecutable {
    func execute(_ arguments: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        "1.2.3\n1.2.2"
    }
}

struct GitCommandLinePluginTests {
    @Test
    func buildGitService_resolvesThroughCascadeKit() throws {
        let service = withDependencies {
            $0.gitService = { _ in
                GitCommandServiceDefault(
                    gitCommandExecutable: GitCommandExecutableTagMock(),
                    gitCommitUseCase: GitCommitUseCaseDefault()
                )
            }
        } operation: {
            GitCommandLine.Factory.buildGitService(executor: GitCommandExecutableThrowingMock())
        }

        #expect(try service.getLastTag(currentDirectory: nil, verbose: false) == "1.2.3")
    }

    @Test
    func buildGitService_withoutOverride_usesTheGivenExecutor() throws {
        let service = GitCommandLine.Factory.buildGitService(executor: GitCommandExecutableTagMock())

        #expect(try service.getLastTag(currentDirectory: nil, verbose: false) == "1.2.3")
    }
}
