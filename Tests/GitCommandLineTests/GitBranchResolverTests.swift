import ExecutorCore
import XCTest
@testable import GitCommandLine

private final class GitCommandExecutableMock: GitCommandExecutable, @unchecked Sendable {
    var returnValue = ""
    var throwableError: Error?
    var closure: (([String], AbsolutePath?, Bool) throws -> String)?
    private(set) var receivedArguments: [[String]] = []

    func execute(_ arguments: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        receivedArguments.append(arguments)
        if let throwableError {
            throw throwableError
        }
        if let closure {
            return try closure(arguments, currentDirectory, verbose)
        }
        return returnValue
    }
}

final class GitBranchResolverTests: XCTestCase {
    private var processInfo = ProcessInfoProviderMock()

    override func setUp() {
        super.setUp()
        processInfo = ProcessInfoProviderMock()
    }

    private func makeSUT(executor: any GitCommandExecutable) -> any GitBranchResolver {
        GitBranchResolverDefault(
            environment: GitCommandLine.Factory.makeEnvironmentVariables(
                processInfoProvider: processInfo,
                gitRemoteProvider: GitRemoteProviderMock(remoteOriginURLReturnValue: nil)
            ),
            gitCommandExecutable: executor
        )
    }

    func test_given_env_current_branch_when_currentBranch_then_uses_env_and_skips_git() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_COMMIT_REF_NAME"] = "feature/x"
        let mock = GitCommandExecutableMock()
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.currentBranch(currentDirectory: nil, verbose: false), "feature/x")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }

    func test_given_no_env_when_currentBranch_then_falls_back_to_git() {
        processInfo["GITLAB_CI"] = "true"
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            XCTAssertEqual(arguments, ["rev-parse", "--abbrev-ref", "HEAD"])
            return "local-branch\n"
        }
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.currentBranch(currentDirectory: nil, verbose: false), "local-branch")
    }

    func test_given_no_env_when_defaultBranch_then_git_origin_head_stripped_of_prefix() {
        processInfo["GITLAB_CI"] = "true"
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            arguments == ["rev-parse", "--abbrev-ref", "origin/HEAD"] ? "origin/main\n" : ""
        }
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.defaultBranch(currentDirectory: nil, verbose: false), "main")
    }

    func test_given_git_failure_when_defaultBranch_then_falls_back_to_main() {
        processInfo["GITLAB_CI"] = "true"
        let mock = GitCommandExecutableMock()
        mock.throwableError = GitCommandExecutableError.notFoundGitBinary
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.defaultBranch(currentDirectory: nil, verbose: false), "main")
    }

    func test_given_env_target_branch_when_targetBranch_then_uses_env() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_MERGE_REQUEST_TARGET_BRANCH_NAME"] = "develop"
        let mock = GitCommandExecutableMock()
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.targetBranch(currentDirectory: nil, verbose: false), "develop")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }

    func test_given_no_target_but_env_default_when_targetBranch_then_falls_back_to_default() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_DEFAULT_BRANCH"] = "main"
        let mock = GitCommandExecutableMock()
        let sut = makeSUT(executor: mock)

        XCTAssertEqual(sut.targetBranch(currentDirectory: nil, verbose: false), "main")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }
}
