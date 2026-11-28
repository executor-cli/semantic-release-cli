import ExecutorCore
import Foundation
import XCTest
@testable import GitCommandLine

// MARK: - Mocks

private final class GitCommandExecutableMock: GitCommandExecutable, @unchecked Sendable {
    var executeThrowableError: Error?
    var executeCallsCount = 0
    var executeReceivedInvocations: [(
        arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )] = []
    var executeReturnValue: String = ""

    func execute(
        _ arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        executeCallsCount += 1
        executeReceivedInvocations.append((arguments, currentDirectory, verbose))
        if let error = executeThrowableError {
            throw error
        }
        return executeReturnValue
    }
}

private final class PrinterMock: Printer, @unchecked Sendable {
    var printCallsCount = 0
    var printReceivedInvocations: [String] = []

    func print(_ string: String) {
        printCallsCount += 1
        printReceivedInvocations.append(string)
    }
}

// MARK: - Tests

final class GitCommandSetupServiceTests: XCTestCase {
    override func setUp() {
        super.setUp()
        // Clean up all environment variables before each test
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN")
        unsetenv("GITLAB_TOKEN_NAME")
        unsetenv("CI_SERVER_HOST")
        unsetenv("CI_PROJECT_PATH")
    }

    override func tearDown() {
        // Clean up all environment variables after each test
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN")
        unsetenv("GITLAB_TOKEN_NAME")
        unsetenv("CI_SERVER_HOST")
        unsetenv("CI_PROJECT_PATH")
        super.tearDown()
    }

    // MARK: - GitCommandSetupServiceDefault Tests - Error Cases

    func test_given_https_missing_job_token_when_setup_then_throws_error() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        // Set server host and project path, but not token
        setenv("CI_SERVER_HOST", "gitlab.example.com", 1)
        setenv("CI_PROJECT_PATH", "group/project", 1)
        unsetenv("GITLAB_TOKEN")

        defer {
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN & THEN
        XCTAssertThrowsError(
            try service.setup(
                currentDirectory: nil,
                repository: "origin",
                type: .https,
                verbose: false
            )
        ) { error in
            guard let gitError = error as? GitCommandServiceError,
                  gitError == .notFoundJobToken() else {
                XCTFail("Expected GitCommandServiceError.notFoundJobToken, got \(error)")
                return
            }
        }
    }

    func test_given_missing_server_host_when_setup_https_then_throws_error() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        // Set only job token and project path
        setenv("GITLAB_TOKEN", "test-token", 1)
        setenv("CI_PROJECT_PATH", "group/project", 1)
        unsetenv("CI_SERVER_HOST")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN & THEN
        XCTAssertThrowsError(
            try service.setup(
                currentDirectory: nil,
                repository: "origin",
                type: .https,
                verbose: false
            )
        ) { error in
            guard let gitError = error as? GitCommandServiceError,
                  gitError == .notFoundServerHost() else {
                XCTFail("Expected GitCommandServiceError.notFoundServerHost, got \(error)")
                return
            }
        }
    }

    func test_given_missing_server_host_when_setup_ssh_then_throws_error() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        // Set only project path
        setenv("CI_PROJECT_PATH", "group/project", 1)
        unsetenv("CI_SERVER_HOST")

        defer {
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN & THEN
        XCTAssertThrowsError(
            try service.setup(
                currentDirectory: nil,
                repository: "origin",
                type: .ssh,
                verbose: false
            )
        ) { error in
            guard let gitError = error as? GitCommandServiceError,
                  gitError == .notFoundServerHost() else {
                XCTFail("Expected GitCommandServiceError.notFoundServerHost, got \(error)")
                return
            }
        }
    }

    func test_given_missing_project_path_when_setup_then_throws_error() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        // Set job token and server host
        setenv("GITLAB_TOKEN", "test-token", 1)
        setenv("CI_SERVER_HOST", "gitlab.example.com", 1)
        unsetenv("CI_PROJECT_PATH")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
        }

        // WHEN & THEN
        XCTAssertThrowsError(
            try service.setup(
                currentDirectory: nil,
                repository: "origin",
                type: .https,
                verbose: false
            )
        ) { error in
            guard let gitError = error as? GitCommandServiceError,
                  gitError == .notFoundProjectPath() else {
                XCTFail("Expected GitCommandServiceError.notFoundProjectPath, got \(error)")
                return
            }
        }
    }

    // MARK: - GitCommandSetupServiceDefault Tests - HTTPS Type

    func test_given_https_type_when_setup_then_adds_remote_without_credential_helper() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "test-token-123", 1)
        setenv("CI_SERVER_HOST", "gitlab.example.com", 1)
        setenv("CI_PROJECT_PATH", "group/project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)

        // First: remote rm
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["remote", "rm", "origin"]
        )

        // Second: remote add with HTTPS URL
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "origin",
                "https://executor_semantic_release:test-token-123@gitlab.example.com/group/project.git"
            ]
        )
        XCTAssertEqual(printer.printCallsCount, 0)
    }

    func test_given_https_type_with_custom_token_name_when_setup_then_uses_custom_token_name() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "my-secret-token", 1)
        setenv("GITLAB_TOKEN_NAME", "my-custom-bot", 1)
        setenv("CI_SERVER_HOST", "gitlab.test.com", 1)
        setenv("CI_PROJECT_PATH", "my-group/my-project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("GITLAB_TOKEN_NAME")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)

        // Check the remote add URL uses custom token name
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "origin",
                "https://my-custom-bot:my-secret-token@gitlab.test.com/my-group/my-project.git"
            ]
        )
    }

    func test_given_https_type_and_verbose_when_setup_then_prints_all_operations() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = "git command output"

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "token-456", 1)
        setenv("CI_SERVER_HOST", "gitlab.test.com", 1)
        setenv("CI_PROJECT_PATH", "my-group/my-project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "upstream",
            type: .https,
            verbose: true
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        XCTAssertEqual(printer.printCallsCount, 3)

        // Print outputs for each command
        XCTAssertEqual(
            printer.printReceivedInvocations[0],
            "set remote url: https://executor_semantic_release:token-456@gitlab.test.com/my-group/my-project.git"
        )
        XCTAssertEqual(printer.printReceivedInvocations[1], "git command output") // remote rm
        XCTAssertEqual(printer.printReceivedInvocations[2], "git command output") // remote add
    }

    // MARK: - GitCommandSetupServiceDefault Tests - SSH Type

    func test_given_ssh_type_when_setup_then_uses_ssh_url() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("CI_SERVER_HOST", "gitlab.example.com", 1)
        setenv("CI_PROJECT_PATH", "group/project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN")

        defer {
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .ssh,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)

        // First: remote rm
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["remote", "rm", "origin"]
        )

        // Second: remote add with SSH URL
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "origin",
                "git@gitlab.example.com:group/project.git"
            ]
        )
    }

    func test_given_ssh_type_with_verbose_when_setup_then_prints_ssh_url() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = "git command output"

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("CI_SERVER_HOST", "gitlab.internal.com", 1)
        setenv("CI_PROJECT_PATH", "team/repo", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")

        defer {
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .ssh,
            verbose: true
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        XCTAssertEqual(printer.printCallsCount, 3)

        // Verify SSH URL is printed
        XCTAssertEqual(
            printer.printReceivedInvocations[0],
            "set remote url: git@gitlab.internal.com:team/repo.git"
        )
    }

    // MARK: - GitCommandSetupServiceDefault Tests - Git Author Config

    func test_given_git_author_email_when_setup_https_then_sets_user_email() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GIT_AUTHOR_EMAIL", "test@example.com", 1)
        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GIT_AUTHOR_EMAIL")
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 3)

        // First: git config user.email
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["config", "user.email", "test@example.com"]
        )

        // Second: remote rm
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            ["remote", "rm", "origin"]
        )

        // Third: remote add with HTTPS URL
        XCTAssertEqual(
            executable.executeReceivedInvocations[2].arguments,
            [
                "remote", "add", "origin",
                "https://executor_semantic_release:token@gitlab.com/project.git"
            ]
        )
    }

    func test_given_git_author_name_when_setup_then_sets_user_name() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GIT_AUTHOR_NAME", "Test User", 1)
        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GIT_AUTHOR_NAME")
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 3)

        // First: git config user.name
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["config", "user.name", "Test User"]
        )

        // Second: remote rm
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            ["remote", "rm", "origin"]
        )

        // Third: remote add
        XCTAssertEqual(
            executable.executeReceivedInvocations[2].arguments,
            [
                "remote", "add", "origin",
                "https://executor_semantic_release:token@gitlab.com/project.git"
            ]
        )
    }

    func test_given_both_git_author_vars_when_setup_then_sets_both() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GIT_AUTHOR_EMAIL", "dev@example.com", 1)
        setenv("GIT_AUTHOR_NAME", "Developer Name", 1)
        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GIT_AUTHOR_EMAIL")
            unsetenv("GIT_AUTHOR_NAME")
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 4)

        // First: git config user.email
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["config", "user.email", "dev@example.com"]
        )

        // Second: git config user.name
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            ["config", "user.name", "Developer Name"]
        )

        // Third: remote rm
        XCTAssertEqual(
            executable.executeReceivedInvocations[2].arguments,
            ["remote", "rm", "origin"]
        )

        // Fourth: remote add
        XCTAssertEqual(
            executable.executeReceivedInvocations[3].arguments,
            [
                "remote", "add", "origin",
                "https://executor_semantic_release:token@gitlab.com/project.git"
            ]
        )
    }

    func test_given_git_author_vars_and_verbose_when_setup_then_prints_results() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = "git command output"

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GIT_AUTHOR_EMAIL", "test@example.com", 1)
        setenv("GIT_AUTHOR_NAME", "Test User", 1)
        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GIT_AUTHOR_EMAIL")
            unsetenv("GIT_AUTHOR_NAME")
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: true
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 4)
        XCTAssertEqual(printer.printCallsCount, 5)

        // Git config outputs for email and name
        XCTAssertEqual(printer.printReceivedInvocations[0], "git command output")
        XCTAssertEqual(printer.printReceivedInvocations[1], "git command output")

        // URL message
        XCTAssertEqual(
            printer.printReceivedInvocations[2],
            "set remote url: https://executor_semantic_release:token@gitlab.com/project.git"
        )

        // Remote rm and add outputs
        XCTAssertEqual(printer.printReceivedInvocations[3], "git command output")
        XCTAssertEqual(printer.printReceivedInvocations[4], "git command output")
    }

    // MARK: - GitCommandSetupServiceDefault Tests - Additional Scenarios

    func test_given_current_directory_when_setup_then_passes_to_executable() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        let currentDirectory = try AbsolutePath(validating: "/tmp/test-repo")

        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: currentDirectory,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        // Verify all commands use the current directory
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].currentDirectory?.pathString,
            "/tmp/test-repo"
        )
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].currentDirectory?.pathString,
            "/tmp/test-repo"
        )
    }

    func test_given_custom_repository_when_setup_then_uses_custom_repository() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "upstream",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)

        // Verify remote rm uses custom repository
        XCTAssertEqual(
            executable.executeReceivedInvocations[0].arguments,
            ["remote", "rm", "upstream"]
        )

        // Verify remote add uses custom repository
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "upstream",
                "https://executor_semantic_release:token@gitlab.com/project.git"
            ]
        )
    }

    func test_given_git_executable_fails_when_setup_then_throws_error() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeThrowableError = NSError(domain: "test", code: 1)

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GIT_AUTHOR_EMAIL", "test@example.com", 1)
        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GIT_AUTHOR_EMAIL")
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN & THEN
        XCTAssertThrowsError(
            try service.setup(
                currentDirectory: nil,
                repository: "origin",
                type: .https,
                verbose: false
            )
        )
        // Should fail on the first git command (config user.email)
        XCTAssertEqual(executable.executeCallsCount, 1)
    }

    func test_given_complex_project_path_when_setup_https_then_constructs_correct_url() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "abc-123-def", 1)
        setenv("CI_SERVER_HOST", "gitlab.internal.company.com", 1)
        setenv("CI_PROJECT_PATH", "group/subgroup/project-name", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "origin",
                "https://executor_semantic_release:abc-123-def@gitlab.internal.company.com/group/subgroup/project-name.git"
            ]
        )
    }

    func test_given_complex_project_path_when_setup_ssh_then_constructs_correct_url() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("CI_SERVER_HOST", "gitlab.internal.company.com", 1)
        setenv("CI_PROJECT_PATH", "group/subgroup/project-name", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")

        defer {
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .ssh,
            verbose: false
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        XCTAssertEqual(
            executable.executeReceivedInvocations[1].arguments,
            [
                "remote", "add", "origin",
                "git@gitlab.internal.company.com:group/subgroup/project-name.git"
            ]
        )
    }

    func test_given_verbose_flag_when_setup_then_passes_verbose_to_executable() throws {
        // GIVEN
        let printer = PrinterMock()
        let executable = GitCommandExecutableMock()
        executable.executeReturnValue = ""

        let service = GitCommandSetupServiceDefault(
            printer: printer,
            gitCommandExecutable: executable
        )

        setenv("GITLAB_TOKEN", "token", 1)
        setenv("CI_SERVER_HOST", "gitlab.com", 1)
        setenv("CI_PROJECT_PATH", "project", 1)
        unsetenv("GIT_AUTHOR_EMAIL")
        unsetenv("GIT_AUTHOR_NAME")
        unsetenv("GITLAB_TOKEN_NAME")

        defer {
            unsetenv("GITLAB_TOKEN")
            unsetenv("CI_SERVER_HOST")
            unsetenv("CI_PROJECT_PATH")
        }

        // WHEN
        try service.setup(
            currentDirectory: nil,
            repository: "origin",
            type: .https,
            verbose: true
        )

        // THEN
        XCTAssertEqual(executable.executeCallsCount, 2)
        // Verify all commands use verbose flag
        XCTAssertTrue(executable.executeReceivedInvocations[0].verbose)
        XCTAssertTrue(executable.executeReceivedInvocations[1].verbose)
    }
}
