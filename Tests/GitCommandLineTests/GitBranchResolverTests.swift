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
    private let branchVars = [
        "GITLAB_CI", "GITHUB_ACTIONS",
        "CI_COMMIT_REF_NAME", "CI_MERGE_REQUEST_SOURCE_BRANCH_NAME",
        "CI_DEFAULT_BRANCH", "CI_MERGE_REQUEST_TARGET_BRANCH_NAME"
    ]

    override func setUp() {
        super.setUp()
        branchVars.forEach { unsetenv($0) }
    }

    override func tearDown() {
        branchVars.forEach { unsetenv($0) }
        super.tearDown()
    }

    func test_given_env_current_branch_when_currentBranch_then_uses_env_and_skips_git() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_COMMIT_REF_NAME", "feature/x", 1)
        let mock = GitCommandExecutableMock()
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.currentBranch(currentDirectory: nil, verbose: false), "feature/x")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }

    func test_given_no_env_when_currentBranch_then_falls_back_to_git() {
        setenv("GITLAB_CI", "true", 1)
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            XCTAssertEqual(arguments, ["rev-parse", "--abbrev-ref", "HEAD"])
            return "local-branch\n"
        }
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.currentBranch(currentDirectory: nil, verbose: false), "local-branch")
    }

    func test_given_no_env_when_defaultBranch_then_git_origin_head_stripped_of_prefix() {
        setenv("GITLAB_CI", "true", 1)
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            arguments == ["rev-parse", "--abbrev-ref", "origin/HEAD"] ? "origin/main\n" : ""
        }
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.defaultBranch(currentDirectory: nil, verbose: false), "main")
    }

    func test_given_git_failure_when_defaultBranch_then_falls_back_to_main() {
        setenv("GITLAB_CI", "true", 1)
        let mock = GitCommandExecutableMock()
        mock.throwableError = GitCommandExecutableError.notFoundGitBinary
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.defaultBranch(currentDirectory: nil, verbose: false), "main")
    }

    func test_given_env_target_branch_when_targetBranch_then_uses_env() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_MERGE_REQUEST_TARGET_BRANCH_NAME", "develop", 1)
        let mock = GitCommandExecutableMock()
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.targetBranch(currentDirectory: nil, verbose: false), "develop")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }

    func test_given_no_target_but_env_default_when_targetBranch_then_falls_back_to_default() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_DEFAULT_BRANCH", "main", 1)
        let mock = GitCommandExecutableMock()
        let sut = GitCommandLine.Factory.buildGitBranchResolver(executor: mock)

        XCTAssertEqual(sut.targetBranch(currentDirectory: nil, verbose: false), "main")
        XCTAssertTrue(mock.receivedArguments.isEmpty)
    }
}
