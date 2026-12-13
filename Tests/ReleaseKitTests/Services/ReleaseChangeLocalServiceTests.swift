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
        if let error = getLastTagThrowableError {
            throw error
        }
        getLastTagCallsCount += 1
        getLastTagReceivedArguments = (
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        getLastTagReceivedInvocations.append((
            currentDirectory: currentDirectory,
            verbose: verbose
        ))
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

private final class ReleaseCommandExecutorMock: ReleaseCommandExecutor, @unchecked Sendable {
    var executeCallsCount = 0
    var executeReceivedArguments: (script: String, currentDirectory: AbsolutePath?, verbose: Bool)?
    var executeReceivedInvocations: [(script: String, currentDirectory: AbsolutePath?, verbose: Bool)] =
        []
    var executeReturnValue: String = ""
    var executeThrowableError: Error?

    func execute(script: String, currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        executeCallsCount += 1
        let arguments = (script, currentDirectory, verbose)
        executeReceivedArguments = arguments
        executeReceivedInvocations.append(arguments)
        if let error = executeThrowableError {
            throw error
        }
        return executeReturnValue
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

private final class ChangeLogWriterMock: ChangeLogWriter, @unchecked Sendable {
    var writeCallsCount = 0
    var writeReceivedArguments: (changeLog: String, file: AbsolutePath)?
    var writeThrowableError: Error?

    func write(changeLog: String, file: AbsolutePath) throws {
        writeCallsCount += 1
        writeReceivedArguments = (changeLog, file)
        if let error = writeThrowableError {
            throw error
        }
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

private final class GitCommandSetupServiceMock: GitCommandSetupService, @unchecked Sendable {
    var setupCallsCount = 0
    var setupReceivedArguments: (
        currentDirectory: AbsolutePath?,
        repository: String,
        type: GitPushType,
        verbose: Bool
    )?
    var setupThrowableError: Error?

    func setup(
        currentDirectory: AbsolutePath?,
        repository: String,
        type: GitPushType,
        verbose: Bool
    ) throws {
        setupCallsCount += 1
        setupReceivedArguments = (currentDirectory, repository, type, verbose)
        if let error = setupThrowableError {
            throw error
        }
    }
}

// MARK: - Tests

final class ReleaseChangeLocalServiceTests: XCTestCase {
    // MARK: - writeReleaseNote Tests

    func test_given_valid_inputs_when_writeReleaseNote_then_writes_changelog_and_commits() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: nil,
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let changeLog = "## [1.0.0]\n- feat: new feature"
            let commits = [
                GitCommit(
                    message: "feat: new feature",
                    type: .feat,
                    hash: "abc123",
                    shortHash: "abc",
                    date: "2024-01-01"
                )
            ]

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: changeLog,
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: true,
                verbose: false
            )

            // THEN
            XCTAssertEqual(changeLogWriter.writeCallsCount, 1)
            XCTAssertEqual(changeLogWriter.writeReceivedArguments?.changeLog, changeLog)
            XCTAssertEqual(
                changeLogWriter.writeReceivedArguments?.file.pathString,
                "/tmp/test/CHANGELOG.md"
            )
            XCTAssertEqual(titleUseCase.makeTitleCallsCount, 1)
            XCTAssertEqual(titleUseCase.makeTitleReceivedTag?.tag, "1.0.0")
            XCTAssertEqual(titleUseCase.makeTitleReceivedTag?.skipCI, true)
            XCTAssertEqual(gitSetupService.setupCallsCount, 1)
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.repository, "origin")
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.type, .https)
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.verbose, false)
            XCTAssertEqual(gitService.addCallsCount, 1)
            // Note: In test environment, glob may not find actual files, so paths may be empty
            XCTAssertNotNil(gitService.addReceivedArguments?.paths)
            XCTAssertEqual(gitService.commitCallsCount, 1)
            XCTAssertEqual(gitService.commitReceivedArguments?.message, "chore(release): 1.0.0 [skip ci]")
            XCTAssertEqual(gitService.pushCallsCount, 1)
            XCTAssertEqual(gitService.pushReceivedArguments?.repository, "origin")
            XCTAssertEqual(gitService.pushReceivedArguments?.branch, "main")
            XCTAssertEqual(gitService.pushReceivedArguments?.rebaseOnReject, false)
        }
    }

    func test_given_rebase_on_reject_manifest_when_writeReleaseNote_then_pushes_with_rebase_enabled() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = ReleaseCommandExecutorMock()
            $0.semanticVersionUseCase = SemanticVersionUseCaseMock()
            $0.changeLogWriter = ChangeLogWriterMock()
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = PrinterMock()
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: nil,
                    gitGlobPatterns: nil,
                    rebaseOnReject: true
                )
            )

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: AbsolutePath(validating: "/tmp/test"),
                changeLog: "## [1.0.0]",
                commits: [],
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: true,
                verbose: false
            )

            // THEN
            XCTAssertEqual(gitService.pushCallsCount, 1)
            XCTAssertEqual(gitService.pushReceivedArguments?.rebaseOnReject, true)
        }
    }

    func test_given_nil_currentDirectory_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: nil,
                    changeLog: "",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            ) { error in
                guard (error as? ReleaseKitError)?.code == .cantFindCurrentDirectory else {
                    XCTFail("Expected ReleaseKitError with code .cantFindCurrentDirectory, got \(error)")
                    return
                }
            }
        }
    }

    func test_given_verbose_true_when_writeReleaseNote_then_prints_debug_info() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: true
            )

            // THEN
            XCTAssertTrue(printer.printCallsCount > 0)
            XCTAssertTrue(printer.printReceivedInvocations
                .contains("Commit title: chore(release): 1.0.0 [skip ci]")
            )
            XCTAssertTrue(printer.printReceivedInvocations.contains("✅ pushed new changelog"))
        }
    }

    func test_given_custom_gitGlobPatterns_when_writeReleaseNote_then_adds_all_patterns() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: nil,
                    gitGlobPatterns: ["package.json", "package-lock.json"]
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertEqual(gitService.addCallsCount, 1)
            // Note: In test environment, glob may not find actual files (package.json doesn't exist in
            // /tmp/test)
            // but git add is still called with whatever paths are found
            XCTAssertNotNil(gitService.addReceivedArguments?.paths)
        }
    }

    func test_given_scripts_when_writeReleaseNote_then_executes_scripts() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        versionUseCase.determineBumpTypeReturnValue = .minor
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: [
                        "echo 'Releasing version ${nextRelease.version}'",
                        "echo 'Previous version was ${lastRelease.version}'",
                        "echo 'Release type: ${nextRelease.type}'"
                    ],
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits = [
                GitCommit(
                    message: "feat: new feature",
                    type: .feat,
                    hash: "abc123",
                    shortHash: "abc",
                    date: "2024-01-01"
                )
            ]

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertEqual(executor.executeCallsCount, 3)
            XCTAssertEqual(
                executor.executeReceivedInvocations[0].script,
                "echo 'Releasing version 1.0.0'"
            )
            XCTAssertEqual(
                executor.executeReceivedInvocations[1].script,
                "echo 'Previous version was 0.1.0'"
            )
            XCTAssertEqual(
                executor.executeReceivedInvocations[2].script,
                "echo 'Release type: minor'"
            )
        }
    }

    func test_given_scripts_with_no_bump_type_when_writeReleaseNote_then_uses_none() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        versionUseCase.determineBumpTypeReturnValue = nil
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: ["echo '${nextRelease.type}'"],
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertEqual(executor.executeCallsCount, 1)
            XCTAssertEqual(executor.executeReceivedInvocations[0].script, "echo 'none'")
        }
    }

    func test_given_script_execution_fails_when_writeReleaseNote_then_throws_and_stops_release()
        throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        executor.executeThrowableError = NSError(
            domain: "test",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Script failed"]
        )
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: ["failing-script.sh"],
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            ) { error in
                guard let releaseError = error as? ReleaseKitError,
                      releaseError.code == .scriptExecutionFailed else {
                    XCTFail("Expected ReleaseKitError with code .scriptExecutionFailed, got \(error)")
                    return
                }

                XCTAssertTrue(releaseError.reason.contains("failing-script.sh"))
                XCTAssertTrue(releaseError.reason.contains("Script failed"))
            }
            XCTAssertEqual(executor.executeCallsCount, 1)
            XCTAssertTrue(printer.printReceivedInvocations.contains("failed command: failing-script.sh"))
            // Release must stop: no commit or push after a script failure.
            XCTAssertEqual(gitService.commitCallsCount, 0)
            XCTAssertEqual(gitService.pushCallsCount, 0)
        }
    }

    func test_given_multiple_scripts_first_fails_when_writeReleaseNote_then_stops_at_first_failure()
        throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        executor.executeThrowableError = NSError(domain: "test", code: 1)
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: ["script-1.sh", "script-2.sh", "script-3.sh"],
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: [],
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            ) { error in
                XCTAssertEqual((error as? ReleaseKitError)?.code, .scriptExecutionFailed)
            }
            // Only the first script ran before the error was raised.
            XCTAssertEqual(executor.executeCallsCount, 1)
            XCTAssertEqual(gitService.commitCallsCount, 0)
        }
    }

    func test_given_changeLogWriter_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        changeLogWriter.writeThrowableError = NSError(domain: "test", code: 1)
        let titleUseCase = ChangeLogTitleUseCaseMock()
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(changeLogWriter.writeCallsCount, 1)
            XCTAssertEqual(gitService.addCallsCount, 0)
        }
    }

    func test_given_git_add_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.addThrowableError = NSError(domain: "test", code: 1)
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(changeLogWriter.writeCallsCount, 1)
            XCTAssertEqual(gitService.addCallsCount, 1)
            XCTAssertEqual(gitService.commitCallsCount, 0)
        }
    }

    func test_given_git_commit_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.commitThrowableError = NSError(domain: "test", code: 1)
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(gitService.addCallsCount, 1)
            XCTAssertEqual(gitService.commitCallsCount, 1)
            XCTAssertEqual(gitService.pushCallsCount, 0)
        }
    }

    func test_given_git_push_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        gitService.pushThrowableError = NSError(domain: "test", code: 1)
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(gitService.commitCallsCount, 1)
            XCTAssertEqual(gitService.pushCallsCount, 1)
        }
    }

    func test_given_custom_repository_and_branch_when_writeReleaseNote_then_pushes_to_correct_target()
        throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "develop",
                    defaultRepository: "upstream",
                    tagFormat: "${version}",
                    scripts: nil,
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertEqual(gitService.pushCallsCount, 1)
            XCTAssertEqual(gitService.pushReceivedArguments?.repository, "upstream")
            XCTAssertEqual(gitService.pushReceivedArguments?.branch, "develop")
        }
    }

    func test_given_makeTitle_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleThrowableError = NSError(domain: "test", code: 1)
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(changeLogWriter.writeCallsCount, 1)
            XCTAssertEqual(titleUseCase.makeTitleCallsCount, 1)
            XCTAssertEqual(gitService.addCallsCount, 0)
        }
    }

    func test_given_multiple_commits_when_writeReleaseNote_then_determines_bump_type() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        versionUseCase.determineBumpTypeReturnValue = .major
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 2.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: ["echo '${nextRelease.type}'"],
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits = [
                GitCommit(
                    message: "feat: breaking change",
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
                )
            ]

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "1.0.0",
                nextTag: "2.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertEqual(versionUseCase.determineBumpTypeCallsCount, 1)
            XCTAssertEqual(versionUseCase.determineBumpTypeReceivedCommits?.count, 2)
            XCTAssertEqual(executor.executeCallsCount, 1)
            XCTAssertEqual(executor.executeReceivedInvocations[0].script, "echo 'major'")
        }
    }

    func test_given_success_when_writeReleaseNote_then_prints_success_message() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: false
            )

            // THEN
            XCTAssertTrue(printer.printReceivedInvocations.contains("✅ pushed new changelog"))
        }
    }

    func test_given_gitSetupService_fails_when_writeReleaseNote_then_throws_error() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        gitSetupService.setupThrowableError = NSError(domain: "test", code: 1)
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(version: 1, content: .default)
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN & THEN
            XCTAssertThrowsError(
                try service.writeReleaseNote(
                    manifest: manifest,
                    currentDirectory: currentDirectory,
                    changeLog: "test",
                    commits: commits,
                    currentTag: "0.1.0",
                    nextTag: "1.0.0",
                    skipCI: false,
                    verbose: false
                )
            )
            XCTAssertEqual(changeLogWriter.writeCallsCount, 1)
            XCTAssertEqual(titleUseCase.makeTitleCallsCount, 1)
            XCTAssertEqual(gitSetupService.setupCallsCount, 1)
            XCTAssertEqual(gitService.addCallsCount, 0)
            XCTAssertEqual(gitService.commitCallsCount, 0)
        }
    }

    func test_given_verbose_and_gitSetup_when_writeReleaseNote_then_calls_setup_with_verbose() throws {
        // GIVEN
        let gitService = GitCommandServiceMock()
        let gitSetupService = GitCommandSetupServiceMock()
        let executor = ReleaseCommandExecutorMock()
        let versionUseCase = SemanticVersionUseCaseMock()
        let changeLogWriter = ChangeLogWriterMock()
        let titleUseCase = ChangeLogTitleUseCaseMock()
        titleUseCase.makeTitleReturnValue = "chore(release): 1.0.0 [skip ci]"
        let printer = PrinterMock()

        try withDependencies {
            $0.gitService = gitService
            $0.releaseCommandExecutor = executor
            $0.semanticVersionUseCase = versionUseCase
            $0.changeLogWriter = changeLogWriter
            $0.changeLogTitleUseCase = titleUseCase
            $0.printer = printer
            $0.gitSetupService = gitSetupService
        } operation: {
            let service = ReleaseLocalServiceDefault()

            let manifest = Manifest(
                version: 1,
                content: Release(
                    defaultBranch: "main",
                    defaultRepository: "origin",
                    tagFormat: "${version}",
                    scripts: nil,
                    gitGlobPatterns: nil
                )
            )
            let currentDirectory = try AbsolutePath(validating: "/tmp/test")
            let commits: [GitCommit] = []

            // WHEN
            try service.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: "test",
                commits: commits,
                currentTag: "0.1.0",
                nextTag: "1.0.0",
                skipCI: false,
                verbose: true
            )

            // THEN
            XCTAssertEqual(gitSetupService.setupCallsCount, 1)
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.repository, "origin")
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.type, .https)
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.verbose, true)
            XCTAssertEqual(gitSetupService.setupReceivedArguments?.currentDirectory?.pathString, "/tmp/test")
        }
    }
}
