import CascadeKit
import ExecutorCore
import XCTest
@testable import CheckCI

private final class CommitTitleServiceMock: CommitTitle.Services, @unchecked Sendable {
    // MARK: - lastCommitTitle

    var lastCommitTitleCurrentDirectoryVerboseThrowableError: Error?
    var lastCommitTitleCurrentDirectoryVerboseCallsCount = 0
    var lastCommitTitleCurrentDirectoryVerboseCalled: Bool {
        lastCommitTitleCurrentDirectoryVerboseCallsCount > 0
    }

    var lastCommitTitleCurrentDirectoryVerboseReceivedArguments: (
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )?
    var lastCommitTitleCurrentDirectoryVerboseReceivedInvocations: [(
        currentDirectory: AbsolutePath?,
        verbose: Bool
    )] = []
    var lastCommitTitleCurrentDirectoryVerboseReturnValue: String!
    var lastCommitTitleCurrentDirectoryVerboseClosure: ((AbsolutePath?, Bool) throws -> String)?

    func lastCommitTitle(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        if let error = lastCommitTitleCurrentDirectoryVerboseThrowableError {
            throw error
        }
        lastCommitTitleCurrentDirectoryVerboseCallsCount += 1
        lastCommitTitleCurrentDirectoryVerboseReceivedArguments = (
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        lastCommitTitleCurrentDirectoryVerboseReceivedInvocations.append((
            currentDirectory: currentDirectory,
            verbose: verbose
        ))
        return try lastCommitTitleCurrentDirectoryVerboseClosure
            .map { try $0(currentDirectory, verbose) } ?? lastCommitTitleCurrentDirectoryVerboseReturnValue
    }
}

final class CommitTitleTests: XCTestCase {
    private static let acceptedTitles = [
        "Merge branch 'dev' into main",
        "Merge pull request #12 from a/b",
        "Merge remote-tracking branch 'origin/main'",
        "Revert \"feat: x\"",
        "fix: x",
        "feat(scope): x",
        "feat(api)!: x",
        "⭐️ feat: x",
        "Initial commit"
    ]

    private static let rejectedTitles = ["fix", "feat!"]

    func test_given_valid_commit_message_when_check_commit_title_then_return_success() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "feat: Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_when_check_commit_title_then_return_success_complex_title() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "feat(EXEC-1234): Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_with_emoji_when_check_commit_title_then_return_success_complex_title(
    ) throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "❤️  feat(EXEC-1234): Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_when_check_commit_title_then_return_success_with_verose() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "feat: Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil, verbose: true)
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
        XCTAssertTrue(formatterMock.infoMessageCalled)
        XCTAssertEqual(formatterMock.infoMessageCallsCount, 10)
    }

    func test_given_not_valid_commit_message_when_check_commit_title_then_return_failure() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "Add new feature"
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notRespectGitCommitConvention)
        }
    }

    func test_given_not_valid_commit_message_when_check_commit_title_then_return_failure_verbose() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = "Add new feature"
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil, verbose: true)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notRespectGitCommitConvention)
        }
        XCTAssertTrue(formatterMock.errorMessageCalled)
    }

    func test_given_throw_service_when_check_commit_title_then_return_failure() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseThrowableError = AnyError.serviceFailed
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .service)
        }
    }

    func test_given_throw_service_when_check_commit_title_then_return_failure_verbose() throws {
        // GIVEN
        let serviceMock = CommitTitleServiceMock()
        serviceMock.lastCommitTitleCurrentDirectoryVerboseThrowableError = AnyError.serviceFailed
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.commitTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkCommitTitle(currentDirectory: nil, verbose: true)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .service)
        }
        XCTAssertTrue(formatterMock.infoMessageCalled)
        XCTAssertTrue(formatterMock.errorMessageCalled)
    }

    func test_given_accepted_titles_when_check_commit_title_then_return_success() throws {
        for title in Self.acceptedTitles {
            let serviceMock = CommitTitleServiceMock()
            serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = title
            let formatterMock = FormatterMock()

            try CheckCIRunner.checkCommitTitle(
                currentDirectory: nil,
                service: serviceMock,
                formatter: formatterMock
            )

            XCTAssertTrue(formatterMock.successMessageCalled, title)
        }
    }

    func test_given_rejected_titles_when_check_commit_title_then_return_failure() {
        for title in Self.rejectedTitles {
            let serviceMock = CommitTitleServiceMock()
            serviceMock.lastCommitTitleCurrentDirectoryVerboseReturnValue = title

            XCTAssertThrowsError(try CheckCIRunner.checkCommitTitle(
                currentDirectory: nil,
                service: serviceMock,
                formatter: FormatterMock()
            ), title) { error in
                XCTAssertEqual(error as? CheckCIRunnerError, .notRespectGitCommitConvention, title)
            }
        }
    }
}
