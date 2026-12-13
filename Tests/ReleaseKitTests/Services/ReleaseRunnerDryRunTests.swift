import CascadeKit
import FileSystemKit
import Foundation
import SemanticReleaseCore
import XCTest
@testable import GitCommandLine
@testable import ReleaseKit

// MARK: - Mocks

private final class GitCommandServiceMock: GitCommandService, @unchecked Sendable {
    var getLastCommitsCallsCount = 0
    var getLastCommitsReceivedArguments: (tag: String?, currentDirectory: AbsolutePath?, verbose: Bool)?
    var getLastCommitsReturnValue: [GitCommit] = []
    var getLastCommitsThrowableError: Error?

    func getLastCommits(from tag: String?, currentDirectory: AbsolutePath?, verbose: Bool) throws
        -> [GitCommit] {
        getLastCommitsCallsCount += 1
        getLastCommitsReceivedArguments = (tag, currentDirectory, verbose)
        if let error = getLastCommitsThrowableError {
            throw error
        }
        return getLastCommitsReturnValue
    }

    // MARK: - getLastTag

    var getLastTagThrowableError: Error?
    var getLastTagCallsCount = 0
    var getLastTagCalled: Bool {
        getLastTagCallsCount > 0
    }

    var getLastTagReceivedArguments: (
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )?
    var getLastTagReceivedInvocations: [(
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )] = []
    var getLastTagReturnValue: String?
    var getLastTagClosure: ((AbsolutePath?, Bool) throws -> String?)?

    func getLastTag(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String? {
        getLastTagCallsCount += 1
        getLastTagReceivedArguments = (
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        getLastTagReceivedInvocations.append((
            currentDirectory: currentDirectory,
            verbose: verbose
        ))
        if let error = getLastTagThrowableError {
            throw error
        }
        return try getLastTagClosure.map { try $0(
            currentDirectory,
            verbose
        ) } ?? getLastTagReturnValue
    }

    var getHEADRefCallsCount = 0
    var getHEADRefReturnValue: String = ""
    var getHEADRefThrowableError: Error?

    func getHEADRef(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        getHEADRefCallsCount += 1
        if let error = getHEADRefThrowableError {
            throw error
        }
        return getHEADRefReturnValue
    }

    var addCallsCount = 0
    var addReceivedArguments: (paths: [String], currentDirectory: AbsolutePath?, verbose: Bool)?
    var addThrowableError: Error?

    func add(paths: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws {
        addCallsCount += 1
        addReceivedArguments = (paths, currentDirectory, verbose)
        if let error = addThrowableError {
            throw error
        }
    }

    var commitCallsCount = 0
    var commitReceivedArguments: (message: String, currentDirectory: AbsolutePath?, verbose: Bool)?
    var commitThrowableError: Error?

    func commit(message: String, currentDirectory: AbsolutePath?, verbose: Bool) throws {
        commitCallsCount += 1
        commitReceivedArguments = (message, currentDirectory, verbose)
        if let error = commitThrowableError {
            throw error
        }
    }

    var pushCallsCount = 0
    var pushReceivedArguments: (
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool,
        rebaseOnReject: Bool
    )?
    var pushThrowableError: Error?

    func push(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool,
        rebaseOnReject: Bool
    ) throws {
        pushCallsCount += 1
        pushReceivedArguments = (repository, branch, currentDirectory, verbose, rebaseOnReject)
        if let error = pushThrowableError {
            throw error
        }
    }
}

private final class ChangeLogServiceMock: ChangeLogService, @unchecked Sendable {
    var createNextReleaseTagCallsCount = 0
    var createNextReleaseTagReceivedArguments: (commits: [GitCommit], previous: String)?
    var createNextReleaseTagReturnValue: String = ""
    var createNextReleaseTagThrowableError: Error?

    func createNextReleaseTag(from commits: [GitCommit], previous tag: String) throws -> String {
        createNextReleaseTagCallsCount += 1
        createNextReleaseTagReceivedArguments = (commits, tag)
        if let error = createNextReleaseTagThrowableError {
            throw error
        }
        return createNextReleaseTagReturnValue
    }

    var createChangeLogCallsCount = 0
    var createChangeLogReceivedArguments: (commits: [GitCommit], tag: String, previousTag: String?)?
    var createChangeLogReturnValue: String = ""
    var createChangeLogThrowableError: Error?

    func createChangeLog(from commits: [GitCommit], tag: String, previousTag: String?) throws
        -> String {
        createChangeLogCallsCount += 1
        createChangeLogReceivedArguments = (commits, tag, previousTag)
        if let error = createChangeLogThrowableError {
            throw error
        }
        return createChangeLogReturnValue
    }
}

private final class SemanticVersionUseCaseMock: SemanticVersionUseCase, @unchecked Sendable {
    var parseVersionCallsCount = 0
    var parseVersionReceivedTag: String?
    var parseVersionReturnValue = SemanticVersion(major: 1, minor: 0, patch: 0)
    var parseVersionThrowableError: Error?

    func parseVersion(from tag: String) throws -> SemanticVersion {
        parseVersionCallsCount += 1
        parseVersionReceivedTag = tag
        if let error = parseVersionThrowableError {
            throw error
        }
        return parseVersionReturnValue
    }

    var determineBumpTypeCallsCount = 0
    var determineBumpTypeReceivedCommits: [GitCommit]?
    var determineBumpTypeReturnValue: BumpType?

    func determineBumpType(from commits: [GitCommit]) -> BumpType? {
        determineBumpTypeCallsCount += 1
        determineBumpTypeReceivedCommits = commits
        return determineBumpTypeReturnValue
    }
}

private final class ChangeLogTitleUseCaseMock: ChangeLogTitleUseCase, @unchecked Sendable {
    var makeTitleCallsCount = 0
    var makeTitleReceivedTag: (tag: String, skipCI: Bool, skipCILabel: String?)?
    var makeTitleReturnValue: String = ""
    var makeTitleThrowableError: Error?

    func makeTitle(usingTag tag: String, skipCI: Bool, skipCILabel: String?) throws -> String {
        makeTitleCallsCount += 1
        makeTitleReceivedTag = (tag, skipCI, skipCILabel)
        if let error = makeTitleThrowableError {
            throw error
        }
        return makeTitleReturnValue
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

final class ReleaseRunnerDryRunTests: XCTestCase {
    // MARK: - Happy Path Tests

    func test_given_valid_inputs_when_createRelease_then_prints_release_information() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: new feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "1.1.0"
        changeLogService.createChangeLogReturnValue = "## [1.1.0]\n- feat: new feature"

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleReturnValue = "chore(release): 1.1.0 [skip ci]"

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(gitService.getLastTagCallsCount, 1)
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertEqual(gitService.getLastCommitsReceivedArguments?.tag, "1.0.0")
            XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
            XCTAssertEqual(changeLogService.createNextReleaseTagReceivedArguments?.previous, "1.0.0")
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.tag, "1.1.0")
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.previousTag, "1.0.0")
            XCTAssertEqual(changeLogTitleUseCase.makeTitleCallsCount, 1)
            XCTAssertEqual(changeLogTitleUseCase.makeTitleReceivedTag?.tag, "1.1.0")
            XCTAssertEqual(changeLogTitleUseCase.makeTitleReceivedTag?.skipCI, false)

            // Verify printed output
            XCTAssertEqual(printer.printCallsCount, 4)
            XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: main"))
            XCTAssertTrue(printer.printReceivedInvocations.contains("Next release: 1.1.0"))
            XCTAssertTrue(printer.printReceivedInvocations
                .contains("ChangeLog:\n\n## [1.1.0]\n- feat: new feature")
            )
            XCTAssertTrue(printer.printReceivedInvocations
                .contains("new commit tag: chore(release): 1.1.0 [skip ci]")
            )
        }
    }

    func test_given_verbose_mode_when_createRelease_then_passes_verbose_to_services() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "2.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "fix: bug fix",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]
        gitService.getHEADRefReturnValue = "develop"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "2.0.1"
        changeLogService.createChangeLogReturnValue = "## [2.0.1]\n- fix: bug fix"

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleReturnValue = "chore(release): 2.0.1 [skip ci]"

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)
        let currentDirectory = try AbsolutePath(validating: "/tmp/test")

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: currentDirectory,
                verbose: true,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
            XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: develop"))
            XCTAssertTrue(printer.printReceivedInvocations.contains("Next release: 2.0.1"))
        }
    }

    // MARK: - Early Return Tests

    func test_given_no_commits_when_createRelease_then_prints_warning_and_returns() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = []

        let changeLogService = ChangeLogServiceMock()
        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(gitService.getLastTagCallsCount, 1)
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertEqual(gitService.getHEADRefCallsCount, 0)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 0)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
            XCTAssertEqual(changeLogTitleUseCase.makeTitleCallsCount, 0)
            XCTAssertEqual(printer.printCallsCount, 1)
            XCTAssertTrue(printer.printReceivedInvocations.contains("⚠️ No commits to create a release"))
        }
    }

    func test_given_no_version_change_when_createRelease_then_prints_warning_and_returns() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "chore: update docs",
                type: .chore,
                hash: "xyz789",
                shortHash: "xyz",
                date: "2024-01-03"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "1.0.0" // Same as current tag

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(gitService.getLastTagCallsCount, 1)
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
            XCTAssertEqual(changeLogTitleUseCase.makeTitleCallsCount, 0)
            XCTAssertEqual(printer.printCallsCount, 2)
            XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: main"))
            XCTAssertTrue(printer.printReceivedInvocations
                .contains("⚠️ No change happened to create a release"))
        }
    }

    // MARK: - Error Handling Tests

    func test_given_getLastTag_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagThrowableError = NSError(
            domain: "test",
            code: 1
        )

        let changeLogService = ChangeLogServiceMock()
        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(gitService.getLastTagCallsCount, 1)
                XCTAssertEqual(gitService.getLastCommitsCallsCount, 0)
            }
        }
    }

    func test_given_getLastCommits_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsThrowableError = NSError(domain: "test", code: 2)

        let changeLogService = ChangeLogServiceMock()
        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(gitService.getLastTagCallsCount, 1)
                XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
                XCTAssertEqual(gitService.getHEADRefCallsCount, 0)
            }
        }
    }

    func test_given_getHEADRef_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: feature",
                type: .feat,
                hash: "abc",
                shortHash: "ab",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefThrowableError = NSError(domain: "test", code: 3)

        let changeLogService = ChangeLogServiceMock()
        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(gitService.getLastTagCallsCount, 1)
                XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
                XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
                XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 0)
            }
        }
    }

    func test_given_createNextReleaseTag_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: feature",
                type: .feat,
                hash: "abc",
                shortHash: "ab",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagThrowableError = NSError(domain: "test", code: 4)

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
                XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
                XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
                XCTAssertEqual(printer.printCallsCount, 1)
                XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: main"))
            }
        }
    }

    func test_given_createChangeLog_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: feature",
                type: .feat,
                hash: "abc",
                shortHash: "ab",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "1.1.0"
        changeLogService.createChangeLogThrowableError = NSError(domain: "test", code: 5)

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
                XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
                XCTAssertEqual(changeLogTitleUseCase.makeTitleCallsCount, 0)
                XCTAssertEqual(printer.printCallsCount, 1)
                XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: main"))
            }
        }
    }

    func test_given_makeTitle_throws_when_createRelease_then_throws_error() async {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: feature",
                type: .feat,
                hash: "abc",
                shortHash: "ab",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "1.1.0"
        changeLogService.createChangeLogReturnValue = "## [1.1.0]\n- feat: feature"

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleThrowableError = NSError(domain: "test", code: 6)

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: false,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
                XCTAssertEqual(changeLogTitleUseCase.makeTitleCallsCount, 1)
                XCTAssertEqual(printer.printCallsCount, 3)
                XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: main"))
                XCTAssertTrue(printer.printReceivedInvocations.contains("Next release: 1.1.0"))
                XCTAssertTrue(printer.printReceivedInvocations
                    .contains("ChangeLog:\n\n## [1.1.0]\n- feat: feature")
                )
            }
        }
    }

    // MARK: - Multiple Commits Tests

    func test_given_multiple_commits_when_createRelease_then_prints_all_information() async throws {
        // GIVEN
        let commits = [
            GitCommit(
                message: "feat: first feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: bug fix",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            ),
            GitCommit(
                message: "chore: update deps",
                type: .chore,
                hash: "ghi789",
                shortHash: "ghi",
                date: "2024-01-03"
            )
        ]

        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "2.0.0"
        gitService.getLastCommitsReturnValue = commits
        gitService.getHEADRefReturnValue = "develop"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "2.1.0"
        changeLogService.createChangeLogReturnValue = """
        ## [2.1.0]
        - feat: first feature
        - fix: bug fix
        - chore: update deps
        """

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleReturnValue = "chore(release): 2.1.0 [skip ci]"

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(changeLogService.createNextReleaseTagReceivedArguments?.commits.count, 3)
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.commits.count, 3)
            XCTAssertEqual(printer.printCallsCount, 4)
            XCTAssertTrue(printer.printReceivedInvocations.contains("git commit ref: develop"))
            XCTAssertTrue(printer.printReceivedInvocations.contains("Next release: 2.1.0"))
            XCTAssertTrue(printer.printReceivedInvocations
                .contains("new commit tag: chore(release): 2.1.0 [skip ci]")
            )
        }
    }

    // MARK: - Output Content Verification Tests

    func test_given_complete_flow_when_createRelease_then_prints_all_expected_messages() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "3.2.1"
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat!: breaking change",
                type: .feat,
                hash: "break123",
                shortHash: "bre",
                date: "2024-01-05"
            )
        ]
        gitService.getHEADRefReturnValue = "feature/new-api"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "4.0.0"
        changeLogService.createChangeLogReturnValue = """
        ## [4.0.0]

        ### BREAKING CHANGES

        - feat!: breaking change
        """

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleReturnValue = "chore(release): 4.0.0 [skip ci]"

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)

            // WHEN
            try await runner.createRelease(
                currentDirectory: AbsolutePath(validating: "/tmp/project"),
                verbose: false,
                writeChangeLog: true,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(printer.printCallsCount, 4)

            // Verify each printed message
            let printedMessages = printer.printReceivedInvocations
            XCTAssertEqual(printedMessages[0], "git commit ref: feature/new-api")
            XCTAssertEqual(printedMessages[1], "Next release: 4.0.0")
            XCTAssertEqual(printedMessages[2], """
            ChangeLog:

            ## [4.0.0]

            ### BREAKING CHANGES

            - feat!: breaking change
            """)
            XCTAssertEqual(printedMessages[3], "new commit tag: chore(release): 4.0.0 [skip ci]")
        }
    }

    // MARK: - First Release Tests

    func test_given_no_tag_when_createRelease_then_prints_initialTag_as_nextRelease() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = nil
        gitService.getLastCommitsReturnValue = [
            GitCommit(
                message: "feat: initial commit",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]
        gitService.getHEADRefReturnValue = "main"

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createChangeLogReturnValue = "## [1.0.0]\n- feat: initial commit"

        let semanticVersionUseCase = SemanticVersionUseCaseMock()
        let changeLogTitleUseCase = ChangeLogTitleUseCaseMock()
        changeLogTitleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"

        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.semanticVersionUseCase = semanticVersionUseCase
            $0.changeLogTitleUseCase = changeLogTitleUseCase
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDryRun(
                manifest: manifest,
                changeLogService: changeLogService,
                initialTag: "1.0.0"
            )

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: false,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(gitService.getLastTagCallsCount, 1)
            XCTAssertNil(gitService.getLastCommitsReceivedArguments?.tag)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 0)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.tag, "1.0.0")
            XCTAssertNil(changeLogService.createChangeLogReceivedArguments?.previousTag)
            XCTAssertTrue(printer.printReceivedInvocations.contains("Next release: 1.0.0"))
        }
    }
}
