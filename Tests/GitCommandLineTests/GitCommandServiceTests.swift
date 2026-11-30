import CommandLineKitCompat
import ExecutorCore
import XCTest
@testable import GitCommandLine

private final class GitCommandExecutableMock: GitCommandExecutable, @unchecked Sendable {
    var executeCurrentDirectoryVerboseThrowableError: Error?
    var executeCurrentDirectoryVerboseCallsCount = 0
    var executeCurrentDirectoryVerboseCalled: Bool {
        executeCurrentDirectoryVerboseCallsCount > 0
    }

    var executeCurrentDirectoryVerboseReceivedArguments: (
        arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )?
    var executeCurrentDirectoryVerboseReceivedInvocations: [(
        arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )] = []
    var executeCurrentDirectoryVerboseReturnValue: String!
    var executeCurrentDirectoryVerboseClosure: (([String], AbsolutePath?, Bool) throws -> String)?

    func execute(
        _ arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        if let error = executeCurrentDirectoryVerboseThrowableError {
            throw error
        }
        executeCurrentDirectoryVerboseCallsCount += 1
        executeCurrentDirectoryVerboseReceivedArguments = (
            arguments: arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        executeCurrentDirectoryVerboseReceivedInvocations.append((
            arguments: arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        ))
        return try executeCurrentDirectoryVerboseClosure
            .map { try $0(arguments, currentDirectory, verbose) } ?? executeCurrentDirectoryVerboseReturnValue
    }
}

enum GitCommandServiceTestError: Error {
    case gitExecutionFailed
}

final class GitCommandServiceTests: XCTestCase {
    // MARK: - getLastTag Tests

    func test_given_valid_tag_when_getLastTag_then_returns_tag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "v1.2.3"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastTag(currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(result, "v1.2.3")
        XCTAssertTrue(mockExecutable.executeCurrentDirectoryVerboseCalled)
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseCallsCount, 1)
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["tag", "--sort=-creatordate", "--merged", "HEAD"]
        )
    }

    // MARK: - getLastCommits Tests

    func test_given_valid_commits_when_getLastCommits_then_returns_parsed_commits() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue =
            "feat: Add feature\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15\u{1f}\u{1e}\n" +
            "fix: Fix bug\u{1f}def456abc123\u{1f}def456a\u{1f}2024-01-14\u{1f}\u{1e}"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastCommits(from: "v1.0.0", currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].message, "Add feature")
        XCTAssertEqual(result[0].type, .feat)
        XCTAssertEqual(result[0].hash, "abc123def456")
        XCTAssertEqual(result[0].shortHash, "abc123d")
        XCTAssertEqual(result[0].date, "2024-01-15")

        XCTAssertEqual(result[1].message, "Fix bug")
        XCTAssertEqual(result[1].type, .fix)
        XCTAssertEqual(result[1].hash, "def456abc123")
        XCTAssertEqual(result[1].shortHash, "def456a")
        XCTAssertEqual(result[1].date, "2024-01-14")
    }

    func test_given_multiline_body_and_semicolon_subject_when_getLastCommits_then_parses_both_records(
    ) throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue =
            "feat: x\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15\u{1f}Line one\n\nBREAKING CHANGE: y\n\u{1e}\n" +
            "feat: add a; b\u{1f}def456abc123\u{1f}def456a\u{1f}2024-01-14\u{1f}\u{1e}"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastCommits(from: "v1.0.0", currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].type, .breaking)
        XCTAssertEqual(result[0].message, "x")
        XCTAssertEqual(result[0].hash, "abc123def456")
        XCTAssertEqual(result[1].type, .feat)
        XCTAssertEqual(result[1].message, "add a; b")
        XCTAssertEqual(result[1].hash, "def456abc123")
        XCTAssertEqual(result[1].shortHash, "def456a")
        XCTAssertEqual(result[1].date, "2024-01-14")
    }

    func test_given_empty_result_when_getLastCommits_then_returns_empty_array() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastCommits(from: "v1.0.0", currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    func test_given_correct_format_string_when_getLastCommits_then_uses_correct_git_arguments() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        _ = try service.getLastCommits(from: "v2.0.0", currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["log", "v2.0.0..HEAD", "--pretty=format:%s%x1f%H%x1f%h%x1f%ad%x1f%b%x1e", "--date=short"]
        )
    }

    // MARK: - getHEADRef Tests

    func test_given_valid_repo_when_getHEADRef_then_returns_commit_hash() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "a1b2c3d4e5f6789012345678901234567890abcd"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getHEADRef(currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(result, "a1b2c3d4e5f6789012345678901234567890abcd")
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["rev-parse", "HEAD"]
        )
    }

    func test_given_valid_repo_with_verbose_when_getHEADRef_then_passes_verbose_flag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "a1b2c3d4e5f6789012345678901234567890abcd"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        _ = try service.getHEADRef(currentDirectory: nil, verbose: true)

        // THEN
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.verbose, true)
    }

    // MARK: - add Tests

    func test_given_file_path_when_add_then_executes_git_add() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let filePath = ["/path/to/file.txt"]

        // WHEN
        try service.add(paths: filePath, currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertTrue(mockExecutable.executeCurrentDirectoryVerboseCalled)
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["add", "--force", "--ignore-errors", "/path/to/file.txt"]
        )
    }

    func test_given_file_path_and_directory_when_add_then_passes_current_directory() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let filePath = ["/path/to/file.txt"]
        let currentDirectory = try AbsolutePath(validating: "/repo/path")

        // WHEN
        try service.add(paths: filePath, currentDirectory: currentDirectory, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.currentDirectory,
            currentDirectory
        )
    }

    func test_given_file_path_with_verbose_when_add_then_passes_verbose_flag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let filePath = ["/path/to/file.txt"]

        // WHEN
        try service.add(paths: filePath, currentDirectory: nil, verbose: true)

        // THEN
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.verbose, true)
    }

    // MARK: - commit Tests

    func test_given_commit_message_when_commit_then_executes_git_commit() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "[main abc123d] Test commit message"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let message = "feat: Add new feature"

        // WHEN
        try service.commit(message: message, currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertTrue(mockExecutable.executeCurrentDirectoryVerboseCalled)
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["commit", "-m", "feat: Add new feature"]
        )
    }

    func test_given_commit_message_and_directory_when_commit_then_passes_current_directory() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "[main abc123d] Test commit message"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let currentDirectory = try AbsolutePath(validating: "/repo/path")

        // WHEN
        try service.commit(message: "fix: Bug fix", currentDirectory: currentDirectory, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.currentDirectory,
            currentDirectory
        )
    }

    func test_given_commit_message_with_verbose_when_commit_then_passes_verbose_flag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "[main abc123d] Test commit message"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        try service.commit(message: "chore: Update dependencies", currentDirectory: nil, verbose: true)

        // THEN
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.verbose, true)
    }

    // MARK: - push Tests

    func test_given_repository_and_branch_when_push_then_executes_git_push() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "Everything up-to-date"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        try service.push(repository: "origin", branch: "main", currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertTrue(mockExecutable.executeCurrentDirectoryVerboseCalled)
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["push", "origin", "HEAD:main"]
        )
    }

    func test_given_repository_branch_and_directory_when_push_then_passes_current_directory() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "Everything up-to-date"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let currentDirectory = try AbsolutePath(validating: "/repo/path")

        // WHEN
        try service.push(
            repository: "origin",
            branch: "HEAD:feature/test",
            currentDirectory: currentDirectory,
            verbose: false
        )

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.currentDirectory,
            currentDirectory
        )
    }

    func test_given_repository_and_branch_with_verbose_when_push_then_passes_verbose_flag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "Everything up-to-date"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        try service.push(repository: "origin", branch: "develop", currentDirectory: nil, verbose: true)

        // THEN
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.verbose, true)
    }

    // MARK: - push rejection Tests

    func test_given_rejected_push_when_push_without_rebase_then_throws_non_fast_forward_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseClosure = { _, _, _ in
            throw Self.commandFailure(Self.nonFastForwardOutput)
        }
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: GitCommitUseCaseDefault()
        )

        // WHEN

        // THEN
        XCTAssertThrowsError(try service.push(
            repository: "origin",
            branch: "main",
            currentDirectory: nil,
            verbose: false
        )) { error in
            guard let error = error as? GitCommandServiceError else {
                XCTFail("The error is not \(GitCommandServiceError.self)")
                return
            }

            XCTAssertEqual(error.code, .pushRejectedNonFastForward)
            XCTAssertTrue(error.reason.contains("main"))
            XCTAssertTrue(error.reason.contains("non-fast-forward"))
            XCTAssertFalse(error.solutions.isEmpty)
        }
        // No recovery attempted: the push is the only command run.
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseCallsCount, 1)
    }

    func test_given_rejected_push_when_push_with_rebase_on_reject_then_fetches_rebases_and_retries() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseClosure = { arguments, _, _ in
            guard arguments.first == "push",
                  mockExecutable.executeCurrentDirectoryVerboseCallsCount == 1 else {
                return ""
            }

            throw Self.commandFailure(Self.nonFastForwardOutput)
        }
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: GitCommitUseCaseDefault()
        )

        // WHEN
        try service.push(
            repository: "origin",
            branch: "main",
            currentDirectory: nil,
            verbose: false,
            rebaseOnReject: true
        )

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedInvocations.map(\.arguments),
            [
                ["push", "origin", "HEAD:main"],
                ["fetch", "--no-tags", "origin", "+refs/heads/main:refs/remotes/origin/main"],
                ["rebase", "--autostash", "refs/remotes/origin/main"],
                ["push", "origin", "HEAD:main"]
            ]
        )
    }

    func test_given_failing_rebase_when_push_with_rebase_on_reject_then_aborts_and_throws() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseClosure = { arguments, _, _ in
            switch arguments.first {
            case "push":
                throw Self.commandFailure(Self.nonFastForwardOutput)
            case "rebase" where arguments.contains("--autostash"):
                throw Self.commandFailure("CONFLICT (content): Merge conflict in CHANGELOG.md")
            default:
                return ""
            }
        }
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: GitCommitUseCaseDefault()
        )

        // WHEN

        // THEN
        XCTAssertThrowsError(try service.push(
            repository: "origin",
            branch: "main",
            currentDirectory: nil,
            verbose: false,
            rebaseOnReject: true
        )) { error in
            guard let error = error as? GitCommandServiceError else {
                XCTFail("The error is not \(GitCommandServiceError.self)")
                return
            }

            XCTAssertEqual(error.code, .rebaseOnRemoteBranchFailed)
            XCTAssertTrue(error.reason.contains("CONFLICT"))
        }
        // The rebase is rolled back and the push is never retried.
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedInvocations.map(\.arguments).last,
            ["rebase", "--abort"]
        )
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedInvocations
                .count(where: { $0.arguments.first == "push" }),

            1
        )
    }

    func test_given_still_rejected_retry_when_push_with_rebase_on_reject_then_throws_non_fast_forward_error(
    ) throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseClosure = { arguments, _, _ in
            guard arguments.first == "push" else {
                return ""
            }

            throw Self.commandFailure(Self.nonFastForwardOutput)
        }
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: GitCommitUseCaseDefault()
        )

        // WHEN

        // THEN
        XCTAssertThrowsError(try service.push(
            repository: "origin",
            branch: "main",
            currentDirectory: nil,
            verbose: false,
            rebaseOnReject: true
        )) { error in
            XCTAssertEqual((error as? GitCommandServiceError)?.code, .pushRejectedNonFastForward)
        }
        // Retried exactly once — no loop.
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedInvocations
                .count(where: { $0.arguments.first == "push" }),

            2
        )
    }

    func test_given_unrelated_push_failure_when_push_with_rebase_on_reject_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseClosure = { _, _, _ in
            throw Self.commandFailure("fatal: Authentication failed for 'https://gitlab.com/group/repo.git/'")
        }
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: GitCommitUseCaseDefault()
        )

        // WHEN

        // THEN — an auth failure is not a rejection: no fetch, no rebase, error untouched
        XCTAssertThrowsError(try service.push(
            repository: "origin",
            branch: "main",
            currentDirectory: nil,
            verbose: false,
            rebaseOnReject: true
        )) { error in
            XCTAssertTrue(error is CommandError)
        }
        XCTAssertEqual(mockExecutable.executeCurrentDirectoryVerboseCallsCount, 1)
    }

    private static let nonFastForwardOutput = """
     ! [rejected]        HEAD -> main (non-fast-forward)
    error: failed to push some refs to 'https://gitlab.com/group/repo.git'
    hint: Updates were rejected because a pushed branch tip is behind its remote counterpart.
    """

    private static func commandFailure(_ stderr: String) -> CommandError {
        .nonZeroExit(CommandResult(exitCode: 1, stderr: Data(stderr.utf8)))
    }

    // MARK: - Error Cases Tests

    func test_given_empty_tag_result_when_getLastTag_then_returns_nil() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastTag(currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_nil_from_when_getLastCommits_then_uses_HEAD_only_args() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        _ = try service.getLastCommits(from: nil, currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.arguments,
            ["log", "HEAD", "--pretty=format:%s%x1f%H%x1f%h%x1f%ad%x1f%b%x1e", "--date=short"]
        )
    }

    func test_given_git_error_when_getLastTag_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN/THEN
        XCTAssertThrowsError(
            try service.getLastTag(
                currentDirectory: nil,
                verbose: false
            )
        ) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    func test_given_git_error_when_getLastCommits_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN/THEN
        XCTAssertThrowsError(
            try service.getLastCommits(from: "v1.0.0", currentDirectory: nil, verbose: false)
        ) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    func test_given_git_error_when_getHEADRef_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN/THEN
        XCTAssertThrowsError(try service.getHEADRef(currentDirectory: nil, verbose: false)) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    func test_given_git_error_when_add_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let filePath = ["/path/to/file.txt"]

        // WHEN/THEN
        XCTAssertThrowsError(try service.add(
            paths: filePath,
            currentDirectory: nil,
            verbose: false
        )) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    func test_given_git_error_when_commit_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN/THEN
        XCTAssertThrowsError(
            try service.commit(message: "Test commit", currentDirectory: nil, verbose: false)
        ) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    func test_given_git_error_when_push_then_propagates_error() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseThrowableError = GitCommandServiceTestError
            .gitExecutionFailed
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN/THEN
        XCTAssertThrowsError(
            try service.push(repository: "origin", branch: "main", currentDirectory: nil, verbose: false)
        ) { error in
            XCTAssertTrue(error is GitCommandServiceTestError)
        }
    }

    // MARK: - Multiple Tags Test

    func test_given_multiple_tags_when_getLastTag_then_returns_first_tag() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "v2.0.0\nv1.9.0\nv1.8.0"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )

        // WHEN
        let result = try service.getLastTag(currentDirectory: nil, verbose: false)

        // THEN
        XCTAssertEqual(result, "v2.0.0")
    }

    // MARK: - Integration-style Tests

    func test_given_custom_directory_when_getLastCommits_then_passes_directory_to_executable() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = ""
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let customDirectory = try AbsolutePath(validating: "/custom/repo/path")

        // WHEN
        _ = try service.getLastCommits(from: "v1.0.0", currentDirectory: customDirectory, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.currentDirectory,
            customDirectory
        )
    }

    func test_given_custom_directory_when_getLastTag_then_passes_directory_to_executable() throws {
        // GIVEN
        let mockExecutable = GitCommandExecutableMock()
        mockExecutable.executeCurrentDirectoryVerboseReturnValue = "v1.0.0"
        let useCase = GitCommitUseCaseDefault()
        let service = GitCommandServiceDefault(
            gitCommandExecutable: mockExecutable,
            gitCommitUseCase: useCase
        )
        let customDirectory = try AbsolutePath(validating: "/custom/repo/path")

        // WHEN
        _ = try service.getLastTag(currentDirectory: customDirectory, verbose: false)

        // THEN
        XCTAssertEqual(
            mockExecutable.executeCurrentDirectoryVerboseReceivedArguments?.currentDirectory,
            customDirectory
        )
    }
}
