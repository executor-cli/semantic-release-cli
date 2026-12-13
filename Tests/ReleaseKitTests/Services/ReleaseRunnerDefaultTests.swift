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
    var getHEADRefClosure: ((AbsolutePath?, Bool) throws -> String)?

    func getHEADRef(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        getHEADRefCallsCount += 1
        if let error = getHEADRefThrowableError {
            throw error
        }
        return try getHEADRefClosure.map { try $0(currentDirectory, verbose) } ?? getHEADRefReturnValue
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

private final class ReleaseAPIServiceMock: ReleaseAPIService, @unchecked Sendable {
    var createReleaseUsingAPICallsCount = 0
    var createReleaseUsingAPIReceivedArguments: (
        manifest: Manifest,
        nextTag: String,
        changeLog: String,
        ref: String,
        verbose: Bool
    )?
    var createReleaseUsingAPIThrowableError: Error?

    func createReleaseUsingAPI(
        manifest: Manifest,
        nextTag: String,
        changeLog: String,
        ref: String,
        verbose: Bool
    ) async throws {
        createReleaseUsingAPICallsCount += 1
        createReleaseUsingAPIReceivedArguments = (
            manifest,
            nextTag,
            changeLog,
            ref,
            verbose
        )
        if let error = createReleaseUsingAPIThrowableError {
            throw error
        }
    }
}

private final class ReleaseChangeLocalServiceMock: ReleaseChangeLocalService, @unchecked Sendable {
    var writeReleaseNoteCallsCount = 0
    var writeReleaseNoteReceivedArguments: (
        manifest: Manifest,
        currentDirectory: AbsolutePath?,
        changeLog: String,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        skipCI: Bool,
        verbose: Bool
    )?
    var writeReleaseNoteThrowableError: Error?
    var writeReleaseNoteClosure: ((
        Manifest,
        AbsolutePath?,
        String,
        [GitCommit],
        String?,
        String,
        Bool,
        Bool
    ) throws -> Void)?

    func writeReleaseNote(
        manifest: Manifest,
        currentDirectory: AbsolutePath?,
        changeLog: String,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        skipCI: Bool,
        verbose: Bool
    ) throws {
        writeReleaseNoteCallsCount += 1
        writeReleaseNoteReceivedArguments = (
            manifest,
            currentDirectory,
            changeLog,
            commits,
            currentTag,
            nextTag,
            skipCI,
            verbose
        )
        if let error = writeReleaseNoteThrowableError {
            throw error
        }
        try writeReleaseNoteClosure?(
            manifest,
            currentDirectory,
            changeLog,
            commits,
            currentTag,
            nextTag,
            skipCI,
            verbose
        )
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

final class ReleaseRunnerDefaultTests: XCTestCase {
    // MARK: - Happy Path Tests

    func test_given_valid_inputs_when_createRelease_then_creates_release_successfully() async throws {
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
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
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertEqual(gitService.getLastCommitsReceivedArguments?.tag, "1.0.0")
            XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
            XCTAssertEqual(changeLogService.createNextReleaseTagReceivedArguments?.previous, "1.0.0")
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.tag, "1.1.0")
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.previousTag, "1.0.0")
            XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 0)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 1)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPIReceivedArguments?.nextTag, "1.1.0")
            XCTAssertEqual(
                releaseAPIService.createReleaseUsingAPIReceivedArguments?.changeLog,
                "## [1.1.0]\n- feat: new feature"
            )
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPIReceivedArguments?.ref, "main")
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPIReceivedArguments?.verbose, false)
        }
    }

    func test_given_writeChangeLog_true_when_createRelease_then_writes_changelog_locally() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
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
        changeLogService.createNextReleaseTagReturnValue = "1.0.1"
        changeLogService.createChangeLogReturnValue = "## [1.0.1]\n- fix: bug fix"

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)
        let currentDirectory = try AbsolutePath(validating: "/tmp/test")

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

            // WHEN
            try await runner.createRelease(
                currentDirectory: currentDirectory,
                verbose: true,
                writeChangeLog: true,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 1)
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.manifest, manifest)
            XCTAssertEqual(
                releaseLocalService.writeReleaseNoteReceivedArguments?.currentDirectory?.pathString,
                "/tmp/test"
            )
            XCTAssertEqual(
                releaseLocalService.writeReleaseNoteReceivedArguments?.changeLog,
                "## [1.0.1]\n- fix: bug fix"
            )
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.commits.count, 1)
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.currentTag, "1.0.0")
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.nextTag, "1.0.1")
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.verbose, true)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 1)
        }
    }

    // MARK: - Early Return Tests

    func test_given_no_commits_when_createRelease_then_prints_warning_and_returns() async throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.getLastTagReturnValue = "1.0.0"
        gitService.getLastCommitsReturnValue = []

        let changeLogService = ChangeLogServiceMock()
        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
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
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertEqual(gitService.getHEADRefCallsCount, 0)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 0)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
            XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 0)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 0)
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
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
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            // getHEADRef is now called after createNextReleaseTag; the early-return
            // for "no version change" fires before reaching it.
            XCTAssertEqual(gitService.getHEADRefCallsCount, 0)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
            XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 0)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 0)
            XCTAssertEqual(printer.printCallsCount, 1)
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
        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
                // getHEADRef is called after createNextReleaseTag + createChangeLog; both
                // ran before the throw so counts reflect the new ordering.
                XCTAssertEqual(gitService.getHEADRefCallsCount, 1)
                XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
                // getHEADRef is now called after createNextReleaseTag; since
                // createNextReleaseTag throws, getHEADRef is never reached.
                XCTAssertEqual(gitService.getHEADRefCallsCount, 0)
                XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 1)
                XCTAssertEqual(changeLogService.createChangeLogCallsCount, 0)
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
                XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 0)
            }
        }
    }

    func test_given_writeReleaseNote_throws_when_createRelease_then_throws_error() async {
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        releaseLocalService.writeReleaseNoteThrowableError = NSError(domain: "test", code: 6)
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

            // WHEN & THEN
            do {
                try await runner.createRelease(
                    currentDirectory: nil,
                    verbose: false,
                    writeChangeLog: true,
                    skipCI: false
                )
                XCTFail("Expected error to be thrown")
            } catch {
                XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
                XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 1)
                XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 0)
            }
        }
    }

    func test_given_createReleaseUsingAPI_throws_when_createRelease_then_throws_error() async {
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

        let releaseAPIService = ReleaseAPIServiceMock()
        releaseAPIService.createReleaseUsingAPIThrowableError = NSError(domain: "test", code: 7)
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
                XCTAssertEqual(releaseLocalService.writeReleaseNoteCallsCount, 0)
                XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 1)
            }
        }
    }

    // MARK: - Verbose Mode Tests

    func test_given_verbose_true_when_createRelease_then_passes_verbose_to_all_services() async throws {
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)
        let currentDirectory = try AbsolutePath(validating: "/tmp/test")

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

            // WHEN
            try await runner.createRelease(
                currentDirectory: currentDirectory,
                verbose: true,
                writeChangeLog: true,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(releaseLocalService.writeReleaseNoteReceivedArguments?.verbose, true)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPIReceivedArguments?.verbose, true)
        }
    }

    // MARK: - Multiple Commits Tests

    func test_given_multiple_commits_when_createRelease_then_passes_all_commits_to_services() async throws {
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
        changeLogService.createChangeLogReturnValue = "## [2.1.0]\n- Multiple changes"

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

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
        }
    }

    // MARK: - First Release Tests

    func test_given_no_tag_when_createRelease_then_uses_initialTag_as_nextTag() async throws {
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

        let releaseAPIService = ReleaseAPIServiceMock()
        let releaseLocalService = ReleaseChangeLocalServiceMock()
        let printer = PrinterMock()

        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService,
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
            XCTAssertEqual(gitService.getLastCommitsCallsCount, 1)
            XCTAssertNil(gitService.getLastCommitsReceivedArguments?.tag)
            XCTAssertEqual(changeLogService.createNextReleaseTagCallsCount, 0)
            XCTAssertEqual(changeLogService.createChangeLogCallsCount, 1)
            XCTAssertEqual(changeLogService.createChangeLogReceivedArguments?.tag, "1.0.0")
            XCTAssertNil(changeLogService.createChangeLogReceivedArguments?.previousTag)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPICallsCount, 1)
            XCTAssertEqual(releaseAPIService.createReleaseUsingAPIReceivedArguments?.nextTag, "1.0.0")
        }
    }

    // MARK: - Ordering Tests

    func test_given_writeChangeLog_true_when_createRelease_then_getHEADRef_called_after_writeReleaseNote(
    ) async throws {
        // GIVEN
        // This verifies that the provider receives the SHA of the CHANGELOG commit,
        // not the pre-changelog SHA (Issue 1 regression guard).
        var callOrder: [String] = []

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
        gitService.getHEADRefClosure = { _, _ in
            callOrder.append("getHEADRef")
            return "sha-after-changelog"
        }

        let changeLogService = ChangeLogServiceMock()
        changeLogService.createNextReleaseTagReturnValue = "1.1.0"
        changeLogService.createChangeLogReturnValue = "## [1.1.0]\n- feat: new feature"

        let releaseAPIService = ReleaseAPIServiceMock()

        let releaseLocalService = ReleaseChangeLocalServiceMock()
        releaseLocalService.writeReleaseNoteClosure = { _, _, _, _, _, _, _, _ in
            callOrder.append("writeReleaseNote")
        }

        let printer = PrinterMock()
        let manifest = Manifest(version: 1, content: .default)

        try await withDependencies {
            $0.gitService = gitService
            $0.releaseLocalService = releaseLocalService
            $0.printer = printer
        } operation: {
            let runner = ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: releaseAPIService
            )

            // WHEN
            try await runner.createRelease(
                currentDirectory: nil,
                verbose: false,
                writeChangeLog: true,
                skipCI: false
            )

            // THEN
            XCTAssertEqual(
                callOrder,
                ["writeReleaseNote", "getHEADRef"],
                "getHEADRef must be called after writeReleaseNote so the tag points to the CHANGELOG commit"
            )
            XCTAssertEqual(
                releaseAPIService.createReleaseUsingAPIReceivedArguments?.ref,
                "sha-after-changelog"
            )
        }
    }
}
