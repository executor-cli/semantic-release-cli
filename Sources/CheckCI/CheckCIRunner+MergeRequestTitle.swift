import CommandLineKitCompat
import ExecutorCore
import Foundation
import GitCommandLine

public enum MergeRequestTitle: Sendable {
    /// A protocol defining a service responsible for retrieving the merge request title.
    ///
    /// Implementations of this protocol provide logic to access the title of a merge request,
    /// typically used to validate naming conventions in CI workflows.
    public protocol Services: Sendable {
        /// Retrieves the merge request title.
        ///
        /// - Returns: A `String` containing the merge request title.
        /// - Throws: An error if the title cannot be retrieved.
        func getMergeRequestTitle() throws -> String
    }

    /// An error type representing failures related to retrieving the merge request title.
    enum ServicesError: LocalizedError, Sendable {
        /// Thrown when the merge request title could not be retrieved from environment variables.
        case failedToGetMergeRequestTitle

        var errorDescription: String? {
            switch self {
            case .failedToGetMergeRequestTitle:
                "No merge/pull request title found in the environment."
            }
        }

        var failureReason: String? {
            switch self {
            case .failedToGetMergeRequestTitle:
                """
                The title is read from `CI_MERGE_REQUEST_TITLE` on GitLab and from \
                `GITHUB_PULL_REQUEST_TITLE` on GitHub, and neither is set. GitLab only defines its \
                variable in merge-request pipelines; GitHub Actions never defines one — the workflow has \
                to map it from the event payload.
                """
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .failedToGetMergeRequestTitle:
                """
                GitLab — run the job in a merge-request pipeline:
                    rules:
                      - if: $CI_PIPELINE_SOURCE == "merge_request_event"
                GitHub Actions — trigger on `pull_request` and map the title:
                    env:
                      GITHUB_PULL_REQUEST_TITLE: ${{ github.event.pull_request.title }}
                Locally — export it by hand:
                    export GITHUB_PULL_REQUEST_TITLE="feat: my title"
                """
            }
        }
    }

    /// A factory providing default implementations of services and formatters used for merge request title
    /// checking.
    public enum Factory: Sendable {
        /// Returns the default implementation of the `MergeRequestTitle.Services` protocol.
        ///
        /// - Returns: An instance conforming to `MergeRequestTitle.Services`.
        public static func `default`(
            environmentVariablesGitCommand: any EnvironmentVariablesGitCommand
        ) -> any Services {
            MergeRequestTitleServiceDefault(
                environmentVariablesGitCommand: environmentVariablesGitCommand
            )
        }
    }
}

/// The default implementation of `MergeRequestTitle.Services` used to retrieve the merge request title.
struct MergeRequestTitleServiceDefault: MergeRequestTitle.Services, Sendable {
    private let environmentVariablesGitCommand: any EnvironmentVariablesGitCommand

    init(environmentVariablesGitCommand: any EnvironmentVariablesGitCommand) {
        self.environmentVariablesGitCommand = environmentVariablesGitCommand
    }

    /// Retrieves the merge request title from the environment variable `CI_MERGE_REQUEST_TITLE`.
    ///
    /// - Returns: A `String` containing the merge request title.
    /// - Throws: `MergeRequestTitle.ServicesError.failedToGetMergeRequestTitle` if the title is not found in
    /// the environment.
    func getMergeRequestTitle() throws -> String {
        guard let message = environmentVariablesGitCommand.gitRequestTitle else {
            throw MergeRequestTitle.ServicesError.failedToGetMergeRequestTitle
        }

        return message
    }
}

extension CheckCIRunner {
    /// Validates the merge request title against the conventional commit format.
    ///
    /// This method retrieves the merge request title from the environment (typically from GitLab CI via
    /// `CI_MERGE_REQUEST_TITLE`)
    /// and checks if it conforms to the conventional commit message format using a predefined regular
    /// expression.
    ///
    /// The supported types include: `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`,
    /// `revert`, `style`, `test`.
    /// An optional emoji at the start of the commit message is also supported.
    /// It also accepts merge commits (`Merge ...`) and initial commits (`Initial commit`).
    ///
    /// - Parameters:
    ///   - verbose: If `true`, provides detailed logging output through the provided formatter.
    ///   - mergeRequestTitleService: A service conforming to `MergeRequestTitle.Services` responsible for
    /// retrieving the
    /// title. Defaults to the GitLab CI service.
    ///   - formatter: A formatter to handle success, error, and info messages. Defaults to a basic console
    /// formatter.
    ///
    /// - Throws:
    ///   - `CheckCIRunnerError.notRespectGitCommitConvention` if the title does not conform to the
    /// convention.
    ///   - `CheckCIRunnerError.notFoundCiMergeRequestTitle` if the environment variable is missing.
    ///   - `CheckCIRunnerError.service` for unknown service-related errors.
    public static func checkMergeRequestTitle(
        verbose: Bool = false,
        mergeRequestTitleService: any MergeRequestTitle.Services,
        formatter: any CheckCIRunner.Formatter = CheckCIRunner.Factory.defaultFormatter()
    ) throws {
        let regex = try Regex(
            "^(?<emoji>[\\p{Emoji}\\uFE0F\\u200D]+\\s*)?(?<type>build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(?<scope>\\([\\w\\d-]*\\)?((?=:\\s)|(?=!:\\s)))?(?<breaking>!)?(?<subject>:\\s.*)?|^(?<merge>Merge [\\w\\d\\h\\-$?]*)|^(?<initial>Initial commit)"
        )

        do {
            let mergeRequestTitle = try mergeRequestTitleService.getMergeRequestTitle()

            guard let result = try regex.wholeMatch(in: mergeRequestTitle) else {
                throw CheckCIRunnerError.notRespectGitCommitConvention
            }

            if verbose {
                result.output.compactMap { $0 }.forEach { element in
                    let value = element.value ?? "no-value"
                    if let name = element.name {
                        formatter.info(message: "name: [\(name): \(value)]")
                    } else {
                        formatter.info(message: "value: [\(value)]")
                    }
                }
            }
            formatter.success(message: "Valid merge request title")
        } catch {
            switch error {
            case is CheckCIRunnerError:
                if verbose {
                    formatter.error(message: "No valid commit title found")
                }
                throw error
            case let error as MergeRequestTitle.ServicesError:
                formatter.error(message: error.errorDescription ?? "not found merge request title")
                if let reason = error.failureReason {
                    formatter.info(message: reason)
                }
                if let suggestion = error.recoverySuggestion {
                    formatter.info(message: suggestion)
                }
                throw CheckCIRunnerError.notFoundCiMergeRequestTitle
            default:
                if verbose {
                    formatter.info(message: "error: [\(error.localizedDescription)]")
                    formatter.error(message: "invalid commit title")
                }
                throw CheckCIRunnerError.service
            }
        }
    }
}
