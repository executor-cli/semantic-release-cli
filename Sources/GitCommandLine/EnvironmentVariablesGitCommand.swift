import ExecutorCore
import Foundation
import GitProviderNetwork
import GitProviderNetworkDetection
import GitProviderNetworkGithub
import GitProviderNetworkGitlab

public protocol EnvironmentVariablesGitCommand: Sendable {
    /// The Git author email address from the GIT_AUTHOR_EMAIL environment variable.
    var gitAuthorEmail: String? { get }

    /// The Git author name from the GIT_AUTHOR_NAME environment variable.
    var gitAuthorName: String? { get }

    /// The CI GITLAB_TOKEN_NAME environment variable, used to push commit by the bot_user.
    var gitTokenName: String? { get }

    /// The GIT_INITIAL_TAG to fallback for empty tags project.
    var gitInitialTag: String? { get }

    /// The CI GITLAB_TOKEN environment variable, used to push commit by the bot_user.
    var gitToken: String? { get }

    /// The CI job token from the CI_JOB_TOKEN environment variable.
    var jobToken: String? { get }

    /// The CI server host from the CI_SERVER_HOST environment variable.
    var serverHost: String? { get }

    /// The CI project path from the CI_PROJECT_PATH environment variable.
    var projectPath: String? { get }

    /// The CI repository url from the CI_REPOSITORY_URL environment variable.
    var repositoryURL: String? { get }

    /// The repository default branch (e.g. `main`). `CI_DEFAULT_BRANCH` on GitLab;
    /// not exposed by GitHub Actions (`nil`). Returns the env value only — see `GitBranchResolver`
    /// for the git-CLI fallback.
    var defaultBranch: String? { get }

    /// The merge/pull-request target (cibled) branch — where the MR/PR will merge into.
    /// `CI_MERGE_REQUEST_TARGET_BRANCH_NAME` on GitLab, `GITHUB_BASE_REF` on GitHub.
    var targetBranch: String? { get }

    /// The current / source branch. `CI_COMMIT_REF_NAME` (or `CI_MERGE_REQUEST_SOURCE_BRANCH_NAME`)
    /// on GitLab; `GITHUB_HEAD_REF` (or `GITHUB_REF_NAME`) on GitHub.
    var currentBranch: String? { get }

    /// The merge/pull-request title.
    ///
    /// - GitLab: `CI_MERGE_REQUEST_TITLE`, predefined in merge-request pipelines — nothing to declare.
    /// - GitHub: `GITHUB_PULL_REQUEST_TITLE`. GitHub Actions does **not** predefine it, so the workflow
    ///   must build it from the event payload:
    ///
    ///   ```yaml
    ///   env:
    ///     GITHUB_PULL_REQUEST_TITLE: ${{ github.event.pull_request.title }}
    ///   ```
    ///
    ///   Only `pull_request` / `pull_request_target` events carry `github.event.pull_request`; on any other
    ///   trigger the value is empty and this property is `nil`.
    var gitRequestTitle: String? { get }
}

private struct EnvironmentVariablesGitCommandGithub: EnvironmentVariablesGitCommand {
    private let envionement: any GitProviderNetwork.EnvironmentVariables

    init(envionement: any GitProviderNetwork.EnvironmentVariables) {
        self.envionement = envionement
    }

    var gitAuthorEmail: String? {
        envionement.gitAuthorEmail
    }

    var gitAuthorName: String? {
        envionement.gitAuthorName
    }

    var gitTokenName: String? {
        envionement.gitTokenName
    }

    var gitInitialTag: String? {
        envionement.gitInitialTag
    }

    var gitToken: String? {
        envionement.gitlabGitToken
    }

    var jobToken: String? {
        envionement.githubGitToken
    }

    var serverHost: String? {
        guard let serverUrl = envionement.serverUrl, let url = URL(string: serverUrl) else {
            return nil
        }

        return url.host
    }

    var projectPath: String? {
        envionement.repository
    }

    var repositoryURL: String? {
        guard let serverUrl = envionement.serverUrl,
              let repository = envionement.repository else {
            return nil
        }

        return "\(serverUrl)/\(repository)"
    }

    var defaultBranch: String? {
        // GitHub Actions does not expose the repository default branch.
        envionement.baseRef
    }

    var targetBranch: String? {
        envionement.baseRef // GITHUB_BASE_REF
    }

    var currentBranch: String? {
        envionement.headRef ?? envionement.commitRefName // GITHUB_HEAD_REF ?? GITHUB_REF_NAME
    }

    var gitRequestTitle: String? {
        envionement.githubPullRequestTitle
    }
}

private struct EnvironmentVariablesGitCommandGitlab: EnvironmentVariablesGitCommand {
    private let envionement: any GitProviderNetwork.EnvironmentVariables

    init(envionement: any GitProviderNetwork.EnvironmentVariables) {
        self.envionement = envionement
    }

    var gitAuthorEmail: String? {
        envionement.gitAuthorEmail
    }

    var gitAuthorName: String? {
        envionement.gitAuthorName
    }

    var gitTokenName: String? {
        envionement.gitTokenName
    }

    var gitInitialTag: String? {
        envionement.gitInitialTag
    }

    var gitToken: String? {
        envionement.gitlabGitToken
    }

    var jobToken: String? {
        envionement.gitlabJobToken
    }

    var serverHost: String? {
        envionement.gitlabServerHost
    }

    var projectPath: String? {
        envionement.repository
    }

    var repositoryURL: String? {
        envionement.gitlabRepositoryURL
    }

    var defaultBranch: String? {
        envionement.baseRef // CI_DEFAULT_BRANCH
    }

    var targetBranch: String? {
        envionement["CI_MERGE_REQUEST_TARGET_BRANCH_NAME"]
    }

    var currentBranch: String? {
        envionement.commitRefName ?? envionement
            .headRef // CI_COMMIT_REF_NAME ?? CI_MERGE_REQUEST_SOURCE_BRANCH_NAME
    }

    var gitRequestTitle: String? {
        envionement.gitlabMergeRequestTitle
    }
}

/// Common variable
extension GitProviderNetwork.EnvironmentVariables {
    /// The Git author email address from the GIT_AUTHOR_EMAIL environment variable.
    fileprivate var gitAuthorEmail: String? {
        self["GIT_AUTHOR_EMAIL"]
    }

    /// The Git author name from the GIT_AUTHOR_NAME environment variable.
    fileprivate var gitAuthorName: String? {
        self["GIT_AUTHOR_NAME"]
    }

    /// The CI GITLAB_TOKEN_NAME environment variable, used to push commit by the bot_user.
    fileprivate var gitTokenName: String? {
        self["GITLAB_TOKEN_NAME"]
    }

    /// The GIT_INITIAL_TAG to fallback for empty tags project.
    fileprivate var gitInitialTag: String? {
        self["GIT_INITIAL_TAG"]
    }
}

/// GitLab parameter
extension GitProviderNetwork.EnvironmentVariables {
    /// The CI job token from the CI_JOB_TOKEN environment variable.
    fileprivate var gitlabJobToken: String? {
        self["CI_JOB_TOKEN"]
    }

    /// The CI server host from the CI_SERVER_HOST environment variable.
    fileprivate var gitlabServerHost: String? {
        self["CI_SERVER_HOST"]
    }

    /// The CI repository url from the CI_REPOSITORY_URL environment variable.
    fileprivate var gitlabRepositoryURL: String? {
        self["CI_REPOSITORY_URL"]
    }

    /// The CI GITLAB_TOKEN environment variable, used to push commit by the bot_user.
    fileprivate var gitlabGitToken: String? {
        self["GITLAB_TOKEN"]
    }

    /// The CI_MERGE_REQUEST_TITLE this variable is come from gitlab-ci and you not need to override or to add
    /// inside your job
    fileprivate var gitlabMergeRequestTitle: String? {
        self["CI_MERGE_REQUEST_TITLE"]
    }
}

/// GitHub parameter
extension GitProviderNetwork.EnvironmentVariables {
    /// The GitHub token from the GITHUB_TOKEN environment variable.
    fileprivate var githubGitToken: String? {
        self["GITHUB_TOKEN"]
    }

    /// The GitHub pull request title from the GITHUB_PULL_REQUEST_TITLE environment variable.
    ///
    /// Unlike GitLab's `CI_MERGE_REQUEST_TITLE`, GitHub Actions does not expose the PR title as an
    /// environment variable — the workflow has to map it from the event payload:
    ///
    /// ```yaml
    /// env:
    ///   GITHUB_PULL_REQUEST_TITLE: ${{ github.event.pull_request.title }}
    /// ```
    ///
    /// Returns `nil` outside a `pull_request` / `pull_request_target` event, or when the workflow omits
    /// the mapping.
    fileprivate var githubPullRequestTitle: String? {
        self["GITHUB_PULL_REQUEST_TITLE"]
    }
}

extension GitCommandLine.Factory {
    /// Auto-detects the current git provider and returns the matching environment
    /// variables implementation. Falls back to GitLab when detection fails.
    ///
    /// - Parameters:
    ///   - processInfoProvider: The environment used for detection and for every variable. Defaults to the
    /// process environment.
    ///   - gitRemoteProvider: The remote lookup used when no CI environment is detected. Defaults to
    /// `GitRemoteProviderDefault()`.
    public static func makeEnvironmentVariables(
        processInfoProvider: any ProcessInfoProvider = .default,
        gitRemoteProvider: any GitRemoteProvider = GitRemoteProviderDefault()
    ) -> any EnvironmentVariablesGitCommand {
        let detection = GitProviderDetectionFactory.makeDefault(
            processInfoProvider: processInfoProvider,
            gitRemoteProvider: gitRemoteProvider
        )
        let provider = (try? detection.detectRepositoryProvider()) ?? .gitlab
        switch provider {
        case .github:
            return EnvironmentVariablesGitCommandGithub(
                envionement: EnvironmentVariablesFactory.makeGithub(processInfoProvider: processInfoProvider)
            )
        case .gitlab:
            return EnvironmentVariablesGitCommandGitlab(
                envionement: EnvironmentVariablesFactory.makeGitlab(processInfoProvider: processInfoProvider)
            )
        }
    }
}
