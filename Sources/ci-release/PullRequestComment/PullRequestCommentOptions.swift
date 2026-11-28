import ArgumentParser

/// Reusable options for any command that publishes its result as a comment on the
/// current merge-request / pull-request via `PullRequestCommentKit`.
///
/// `--post-comment` gates the whole feature (off by default). The token and the
/// MR/PR id are optional overrides: when omitted they are auto-resolved from the
/// environment (`GITHUB_TOKEN` / `GITLAB_TOKEN` → `CI_JOB_TOKEN`; `CI_MERGE_REQUEST_IID`
/// or the GitHub PR number). The provider, API URL and repository are always
/// auto-detected.
///
/// Mix into a command with `@OptionGroup var comment: PullRequestCommentOptions`.
struct PullRequestCommentOptions: ParsableArguments {
    @Flag(
        name: .customLong("post-comment"),
        help: "Publish the result as a comment on the current merge/pull request (off by default)."
    )
    var postComment: Bool = false

    @Option(
        name: .customLong("comment-token"),
        help: ArgumentHelp(
            "API token used to post the comment.",
            discussion: "Defaults to GITHUB_TOKEN (GitHub) or GITLAB_TOKEN / CI_JOB_TOKEN (GitLab)."
        )
    )
    var token: String?

    @Option(
        name: .customLong("comment-target"),
        help: ArgumentHelp(
            "Merge-request / pull-request number to comment on.",
            discussion: "Defaults to CI_MERGE_REQUEST_IID (GitLab) or the GitHub pull-request number."
        )
    )
    var target: Int?
}
