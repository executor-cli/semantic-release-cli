import CascadeKit
import ExecutorCore
import GitCommandLine
import XCTest
@testable import CheckCI

// ponytail: only `gitRequestTitle` is exercised here; the rest of the protocol stays nil.
private struct EnvironmentVariablesGitCommandMock: EnvironmentVariablesGitCommand {
    var gitRequestTitle: String?

    var gitAuthorEmail: String? {
        nil
    }

    var gitAuthorName: String? {
        nil
    }

    var gitTokenName: String? {
        nil
    }

    var gitInitialTag: String? {
        nil
    }

    var gitToken: String? {
        nil
    }

    var jobToken: String? {
        nil
    }

    var serverHost: String? {
        nil
    }

    var projectPath: String? {
        nil
    }

    var repositoryURL: String? {
        nil
    }

    var defaultBranch: String? {
        nil
    }

    var targetBranch: String? {
        nil
    }

    var currentBranch: String? {
        nil
    }
}

private final class MergeRequestTitleMock: MergeRequestTitle.Services, @unchecked Sendable {
    var invokedGetMergeRequestTitle = false
    var invokedGetMergeRequestTitleCount = 0
    var stubbedGetMergeRequestTitleError: Error?
    var stubbedGetMergeRequestTitleResult: String! = ""

    func getMergeRequestTitle() throws -> String {
        invokedGetMergeRequestTitle = true
        invokedGetMergeRequestTitleCount += 1
        if let error = stubbedGetMergeRequestTitleError {
            throw error
        }
        return stubbedGetMergeRequestTitleResult
    }
}

final class MergeRequestTitleTests: XCTestCase {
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

    func test_given_valid_commit_message_when_merge_request_title_then_return_success() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "feat: Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_with_emoji_when_merge_request_title_then_return_success() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "⭐️ feat: Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_when_merge_request_title_then_return_success_complex_title() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "feat(EXEC-1234): Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
    }

    func test_given_valid_commit_message_when_merge_request_title_then_return_success_with_verose() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "feat: Add new feature"
        let formatterMock = FormatterMock()

        // WHEN
        try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle(verbose: true)
        }

        // THEN
        XCTAssertTrue(formatterMock.successMessageCalled)
        XCTAssertTrue(formatterMock.infoMessageCalled)
        XCTAssertEqual(formatterMock.infoMessageCallsCount, 10)
    }

    func test_given_not_valid_commit_message_when_merge_request_title_then_return_failure() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "Add new feature"
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notRespectGitCommitConvention)
        }
    }

    func test_given_not_valid_commit_message_when_merge_request_title_then_return_failure_verbose() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleResult = "Add new feature"
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle(verbose: true)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notRespectGitCommitConvention)
        }
        XCTAssertTrue(formatterMock.errorMessageCalled)
    }

    func test_given_throw_service_when_merge_request_title_then_return_failure() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleError = MergeRequestTitle.ServicesError
            .failedToGetMergeRequestTitle
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notFoundCiMergeRequestTitle)
        }
    }

    func test_given_throw_service_when_merge_request_title_then_return_failure_verbose() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleError = MergeRequestTitle.ServicesError
            .failedToGetMergeRequestTitle
        let formatterMock = FormatterMock()

        // WHEN

        // THEN
        XCTAssertThrowsError(try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle(verbose: true)
        }) { error in
            guard let error = error as? CheckCIRunnerError else {
                XCTFail("The error is not \(CheckCIRunnerError.self)")
                return
            }

            XCTAssertEqual(error, .notFoundCiMergeRequestTitle)
        }
        XCTAssertTrue(formatterMock.errorMessageCalled)
    }

    func test_given_throw_service_when_merge_request_title_then_reports_reason_and_recovery() throws {
        // GIVEN
        let serviceMock = MergeRequestTitleMock()
        serviceMock.stubbedGetMergeRequestTitleError = MergeRequestTitle.ServicesError
            .failedToGetMergeRequestTitle
        let formatterMock = FormatterMock()

        // WHEN
        XCTAssertThrowsError(try withDependencies {
            $0.mergeRequestTitleService = serviceMock
            $0.checkCIFormatter = formatterMock
        } operation: {
            try CheckCIRunner.checkMergeRequestTitle()
        })

        // THEN — the guidance is printed even without --verbose
        XCTAssertEqual(
            formatterMock.errorMessageReceivedMessage,
            MergeRequestTitle.ServicesError.failedToGetMergeRequestTitle.errorDescription
        )
        let info = formatterMock.infoMessageReceivedInvocations.joined(separator: "\n")
        XCTAssertTrue(info.contains("CI_MERGE_REQUEST_TITLE"))
        XCTAssertTrue(info.contains("GITHUB_PULL_REQUEST_TITLE"))
        XCTAssertTrue(info.contains("github.event.pull_request.title"))
    }

    // MARK: - Default service

    func test_given_environment_title_when_default_service_then_returns_title() throws {
        // GIVEN
        try withDependencies {
            $0.environmentVariablesGitCommand = EnvironmentVariablesGitCommandMock(
                gitRequestTitle: "feat: Add new feature"
            )
        } operation: {
            let service = MergeRequestTitleServiceDefault()

            // WHEN
            let title = try service.getMergeRequestTitle()

            // THEN
            XCTAssertEqual(title, "feat: Add new feature")
        }
    }

    func test_given_no_environment_title_when_default_service_then_throws() throws {
        // GIVEN
        try withDependencies {
            $0.environmentVariablesGitCommand = EnvironmentVariablesGitCommandMock(gitRequestTitle: nil)
        } operation: {
            let service = MergeRequestTitleServiceDefault()

            // WHEN

            // THEN
            XCTAssertThrowsError(try service.getMergeRequestTitle()) { error in
                guard let error = error as? MergeRequestTitle.ServicesError else {
                    XCTFail("The error is not \(MergeRequestTitle.ServicesError.self)")
                    return
                }

                XCTAssertEqual(error, .failedToGetMergeRequestTitle)
            }
        }
    }

    func test_given_environment_title_when_check_merge_request_title_then_return_success() throws {
        // GIVEN
        try withDependencies {
            $0.environmentVariablesGitCommand = EnvironmentVariablesGitCommandMock(
                gitRequestTitle: "fix(EXEC-1): repair thing"
            )
        } operation: {
            let service = MergeRequestTitleServiceDefault()
            let formatterMock = FormatterMock()

            // WHEN
            try withDependencies {
                $0.mergeRequestTitleService = service
                $0.checkCIFormatter = formatterMock
            } operation: {
                try CheckCIRunner.checkMergeRequestTitle()
            }

            // THEN
            XCTAssertTrue(formatterMock.successMessageCalled)
        }
    }

    func test_given_accepted_titles_when_merge_request_title_then_return_success() throws {
        for title in Self.acceptedTitles {
            let serviceMock = MergeRequestTitleMock()
            serviceMock.stubbedGetMergeRequestTitleResult = title
            let formatterMock = FormatterMock()

            try CheckCIRunner.checkMergeRequestTitle(
                mergeRequestTitleService: serviceMock,
                formatter: formatterMock
            )

            XCTAssertTrue(formatterMock.successMessageCalled, title)
        }
    }

    func test_given_rejected_titles_when_merge_request_title_then_return_failure() {
        for title in Self.rejectedTitles {
            let serviceMock = MergeRequestTitleMock()
            serviceMock.stubbedGetMergeRequestTitleResult = title

            XCTAssertThrowsError(try CheckCIRunner.checkMergeRequestTitle(
                mergeRequestTitleService: serviceMock,
                formatter: FormatterMock()
            ), title) { error in
                XCTAssertEqual(error as? CheckCIRunnerError, .notRespectGitCommitConvention, title)
            }
        }
    }
}
