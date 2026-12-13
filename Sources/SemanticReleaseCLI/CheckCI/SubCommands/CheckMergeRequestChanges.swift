import ArgumentParser
import CascadeKit
import ExecutorCore
import Foundation
import GitCommandLine
import LoggingKitCompat
import PullRequestCommentKit
import TextTable

struct CheckMergeRequestChanges: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "merge-request-changes",
        abstract: "Summarize the files changed between the current branch and the target branch.",
        discussion: """
        Compares the current/source branch against the merge/pull-request target branch \
        (auto-resolved from the CI environment, falling back to the local git CLI) and prints a \
        summary of added/modified/deleted/renamed files. With --post-comment it also publishes \
        the summary as a comment on the merge/pull request.
        """
    )

    @Option(name: .long, help: "Source branch. Defaults to the current / MR source branch.")
    var source: String?

    @Option(
        name: .long,
        help: "Target branch. Defaults to the MR/PR target branch, then the default branch, then main."
    )
    var target: String?

    @Flag(
        name: .long,
        help: "Fetch the target branch from origin before diffing (needed for shallow CI clones)."
    )
    var fetch: Bool = false

    @OptionGroup
    var comment: PullRequestCommentOptions

    @Flag(help: "See some additional information")
    var verbose: Bool = false

    func run() async throws {
        let comparison = try GitCommandLineRunner.compareBranches(
            source: source,
            target: target,
            fetchTarget: fetch,
            currentDirectory: nil,
            verbose: verbose
        )

        let markdown = ChangesSummaryMarkdown.make(from: comparison)
        print(markdown)

        if comment.postComment {
            await postSummaryComment(markdown)
        }
    }

    private func makeLogger() -> (any LoggerWrapper)? {
        try? LoggingWrapperFactory.setupLoggerKit(for: "merge-request-changes", verbose: verbose)
    }

    /// Publishes the summary as an info comment. Never throws: a comment failure must not fail the job,
    /// and outside an MR/PR the kit no-ops with a warning.
    private func postSummaryComment(_ body: String) async {
        guard let logger = makeLogger() else { return }

        do {
            let service = try PullRequestCommentServiceFactory.make(
                token: comment.token,
                target: comment.target,
                footer: CommentSignature.footer,
                logger: logger,
                verbose: verbose
            )
            try await service.post(identifier: .mergeRequestChanges, body: body, type: .info)
        } catch {
            logger.error(
                "[merge-request-changes] failed to post comment: \(error.localizedDescription)",
                for: Self.self
            )
        }
    }
}

/// Builds the markdown body summarizing a ``GitBranchComparison`` using `MarkdownService`,
/// rendering the changed files as a markdown table via `TextTable`'s pipe style.
private enum ChangesSummaryMarkdown {
    private struct ChangeRow {
        let file: String
        let change: String
    }

    static func make(from comparison: GitBranchComparison) -> String {
        @Dependency(\.markdownWriter) var markdownWriter
        let writer = markdownWriter
            .makeTitle("Merge request changes", type: .title2)
            .makeLineBreak(count: 1)
            .makeText(
                "👋 Thanks for your contribution! Here is a summary of the changes in this merge/pull request.\n"
            )
            .makeLineBreak(count: 1)
            .makeList(["Source: `\(comparison.source)`", "Target: `\(comparison.target)`"])
            .makeLineBreak(count: 1)

        if comparison.changes.isEmpty {
            return writer.makeList(["No file changes detected."]).build()
        }

        return writer.makeText(table(for: comparison)).build()
    }

    private static func table(for comparison: GitBranchComparison) -> String {
        let rows = comparison.changes.map { change -> ChangeRow in
            let file = (change.kind == .renamed || change.kind == .copied)
                ? "\(change.originalPath ?? "?") → \(change.path)"
                : change.path
            return ChangeRow(file: file, change: change.kind.displayName)
        }

        let table = TextTable<ChangeRow> {
            [
                Column("File" <- $0.file),
                Column("Change" <- $0.change)
            ]
        }

        return table.string(for: rows, style: Style.pipe) ?? ""
    }
}
