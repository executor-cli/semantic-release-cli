import ArgumentParser
import CheckCI
import ExecutorCore
import GitCommandLine
import LoggingKitCompat
import PullRequestCommentKit

struct CommitTitle: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "commit-title",
        abstract: "Check the commit title.",
        discussion: ""
    )

    @Argument(
        help: "The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var path: AbsolutePath?

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run() async throws {
        try CheckCIRunner.checkCommitTitle(
            currentDirectory: path,
            verbose: verbose
        )
    }
}

struct CheckMergeRequestTitle: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "merge-request-title",
        abstract: "Check the merge request title.",
        discussion: "The title is read from `CI_MERGE_REQUEST_TITLE` on GitLab (predefined in merge-request pipelines) or from `GITHUB_PULL_REQUEST_TITLE` on GitHub, which the workflow must set itself with `GITHUB_PULL_REQUEST_TITLE: ${{ github.event.pull_request.title }}`."
    )

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    @OptionGroup
    var comment: PullRequestCommentOptions

    private var environmentVariables: any EnvironmentVariablesGitCommand {
        GitCommandLine.Factory.makeEnvironmentVariables()
    }

    func run() async throws {
        do {
            let mergeRequestTitleService = MergeRequestTitle.Factory.default(
                environmentVariablesGitCommand: environmentVariables
            )

            try CheckCIRunner.checkMergeRequestTitle(
                verbose: verbose,
                mergeRequestTitleService: mergeRequestTitleService
            )

            if comment.postComment {
                await clearComment()
            }
        } catch {
            if comment.postComment {
                await postFailureComment(for: error)
            }
            throw error
        }
    }

    private func makeLogger() -> (any LoggerWrapper)? {
        try? LoggingWrapperFactory.setupLoggerKit(for: "merge-request-title", verbose: verbose)
    }

    private func makeCommentService(logger: any LoggerWrapper) throws -> any PullRequestCommentService {
        try PullRequestCommentServiceFactory.make(
            token: comment.token,
            target: comment.target,
            footer: CommentSignature.footer,
            logger: logger,
            verbose: verbose
        )
    }

    /// Posts an error comment describing why the title was rejected. Never throws: a comment failure
    /// must not mask the original validation error, and outside an MR/PR the kit no-ops with a warning.
    private func postFailureComment(for error: any Error) async {
        guard let logger = makeLogger() else { return }

        do {
            let service = try makeCommentService(logger: logger)
            try await service.post(
                identifier: .mergeRequestTitle,
                body: failureBody(for: error),
                type: .error
            )
        } catch {
            logger.error(
                "[merge-request-title] failed to post comment: \(error.localizedDescription)",
                for: Self.self
            )
        }
    }

    /// Removes any comment left by a previous failing run once the title is valid. Never throws.
    private func clearComment() async {
        guard let logger = makeLogger() else { return }

        do {
            let service = try makeCommentService(logger: logger)
            try await service.remove(identifier: .mergeRequestTitle)
        } catch {
            logger.error(
                "[merge-request-title] failed to remove comment: \(error.localizedDescription)",
                for: Self.self
            )
        }
    }

    private static let allowedTypes = [
        "build",
        "chore",
        "ci",
        "docs",
        "feat",
        "fix",
        "perf",
        "refactor",
        "revert",
        "style",
        "test"
    ]
    .map { "`\($0)`" }
    .joined(separator: ", ")

    private var currentTitle: String? {
        try? MergeRequestTitle.Factory.default(
            environmentVariablesGitCommand: environmentVariables
        ).getMergeRequestTitle()
    }

    /// Builds the comment posted on the merge/pull request: what was checked, why it was rejected and
    /// the fix for that specific failure — a rejected title and a missing title need different actions.
    private func failureBody(for error: any Error) -> String {
        var facts: [String] = []
        if let title = currentTitle {
            facts.append("**Title:** `\(title)`")
        }
        facts.append("**Reason:** \(reason(for: error))")
        facts.append(contentsOf: details(for: error))

        return MarkdownService.Factory.makeDefault()
            .makeTitle("Merge request title check failed", type: .title2)
            .makeLineBreak(count: 2)
            .makeList(facts)
            .makeLineBreak()
            .makeText(fix(for: error))
            .build()
    }

    private func reason(for error: any Error) -> String {
        switch error {
        case CheckCIRunnerError.notRespectGitCommitConvention:
            "The title does not match the conventional-commit format."
        case CheckCIRunnerError.notFoundCiMergeRequestTitle:
            """
            No merge/pull request title was found in the job environment \
            (`CI_MERGE_REQUEST_TITLE` on GitLab, `GITHUB_PULL_REQUEST_TITLE` on GitHub).
            """
        default:
            error.localizedDescription
        }
    }

    private func details(for error: any Error) -> [String] {
        switch error {
        case CheckCIRunnerError.notRespectGitCommitConvention:
            [
                "**Expected format:** `type(scope): subject` — for example `feat(auth): add login`.",
                "**Allowed types:** \(Self.allowedTypes).",
                """
                **Also accepted:** a leading emoji, a `!` breaking-change marker \
                (`feat(api)!: drop v1`), `Merge …` titles, `Revert "…"` titles and `Initial commit`.
                """
            ]
        case CheckCIRunnerError.notFoundCiMergeRequestTitle:
            [
                "**GitLab:** `CI_MERGE_REQUEST_TITLE` is predefined, but only in merge-request pipelines.",
                """
                **GitHub:** `GITHUB_PULL_REQUEST_TITLE` is never predefined — the workflow has to map it \
                from the `pull_request` event payload.
                """
            ]
        default:
            []
        }
    }

    private func fix(for error: any Error) -> String {
        switch error {
        case CheckCIRunnerError.notRespectGitCommitConvention:
            """
            **How to fix:** rename this merge/pull request so the title starts with an allowed type, \
            then re-run the job. This comment is removed automatically once the title is valid.
            """
        case CheckCIRunnerError.notFoundCiMergeRequestTitle:
            """
            **How to fix:** make the title available to the job.

            ```yaml
            # GitLab — run the job in a merge-request pipeline
            rules:
              - if: $CI_PIPELINE_SOURCE == "merge_request_event"

            # GitHub Actions — map the title from the event payload
            on:
              pull_request:
            env:
              GITHUB_PULL_REQUEST_TITLE: ${{ github.event.pull_request.title }}
            ```
            """
        default:
            """
            **How to fix:** re-run the job with `--verbose` to get the full error output, \
            then fix the reported problem.
            """
        }
    }
}
