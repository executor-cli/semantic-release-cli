import Foundation

public struct GitCommandServiceError: Error, Sendable {
    public struct Code: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let code: Code
    public let reason: String
    public let solutions: [String]

    public init(code: Code, reason: String, solutions: [String]) {
        self.code = code
        self.reason = reason
        self.solutions = solutions
    }
}

extension GitCommandServiceError: Equatable {
    public static func == (lhs: GitCommandServiceError, rhs: GitCommandServiceError) -> Bool {
        lhs.code == rhs.code
    }
}

extension GitCommandServiceError: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(code)
    }
}

extension GitCommandServiceError: LocalizedError {
    public var errorDescription: String? {
        reason
    }

    public var recoverySuggestion: String? {
        solutions.isEmpty ? nil : solutions.joined(separator: " ")
    }
}

extension GitCommandServiceError: CustomStringConvertible {
    public var description: String {
        let solutionText = solutions.isEmpty ? "" : " Solutions: \(solutions.joined(separator: "; "))"
        return "GitCommandServiceError[\(code.rawValue)]: \(reason)\(solutionText)"
    }
}

/// Codes live as constants, not an enum, so feature modules can add their own
/// without taking a dependency on this one.
extension GitCommandServiceError.Code {
    static let notFoundJobToken = GitCommandServiceError.Code(rawValue: "not_found_job_token")
    static let notFoundServerHost = GitCommandServiceError.Code(rawValue: "not_found_server_host")
    static let notFoundProjectPath = GitCommandServiceError.Code(rawValue: "not_found_project_path")
    static let notFoundRepositoryURL = GitCommandServiceError.Code(rawValue: "not_found_repository_url")
    static let pushRejectedNonFastForward = GitCommandServiceError
        .Code(rawValue: "push_rejected_non_fast_forward")
    static let rebaseOnRemoteBranchFailed = GitCommandServiceError
        .Code(rawValue: "rebase_on_remote_branch_failed")
}

extension GitCommandServiceError {
    static func notFoundJobToken() -> Self {
        GitCommandServiceError(
            code: .notFoundJobToken,
            reason: "The git push token could not be found.",
            solutions: [
                "Set GITLAB_TOKEN, CI_JOB_TOKEN, or GITHUB_TOKEN environment variable.",
                "Pass --access-token."
            ]
        )
    }

    static func notFoundServerHost() -> Self {
        GitCommandServiceError(
            code: .notFoundServerHost,
            reason: "The git server host could not be found.",
            solutions: [
                "Set CI_SERVER_HOST (GitLab) or GITHUB_SERVER_URL (GitHub) environment variable."
            ]
        )
    }

    static func notFoundProjectPath() -> Self {
        GitCommandServiceError(
            code: .notFoundProjectPath,
            reason: "The git project path could not be found.",
            solutions: [
                "Set CI_PROJECT_PATH (GitLab) or GITHUB_REPOSITORY (GitHub) environment variable."
            ]
        )
    }

    static func pushRejectedNonFastForward(branch: String, gitOutput: String) -> Self {
        GitCommandServiceError(
            code: .pushRejectedNonFastForward,
            reason: """
            The push to '\(branch)' was rejected: the pushed commit is behind the remote branch, which \
            moved while the job was running. Git reported:
            \(gitOutput)
            """,
            solutions: [
                "Re-run with --rebase-on-reject (or set rebase_on_reject: true in releaserc.yml) to rebase on \(branch) and push again.",
                "Rebase by hand: git fetch origin \(branch) && git rebase origin/\(branch), then push again.",
                "Set GIT_DEPTH: 0 (GitLab) or fetch-depth: 0 (GitHub Actions) on the release job so the full history is available.",
                "Serialize the release job (GitLab resource_group, GitHub concurrency) so two pipelines cannot push at the same time."
            ]
        )
    }

    static func rebaseOnRemoteBranchFailed(branch: String, gitOutput: String) -> Self {
        GitCommandServiceError(
            code: .rebaseOnRemoteBranchFailed,
            reason: """
            The rebase on '\(branch)' failed, so the push was not retried. Git reported:
            \(gitOutput)
            """,
            solutions: [
                "Resolve the conflict locally, then re-run the release.",
                "Set GIT_DEPTH: 0 (GitLab) or fetch-depth: 0 (GitHub Actions): a shallow clone has no common ancestor to rebase onto."
            ]
        )
    }

    static func notFoundRepositoryURL() -> Self {
        GitCommandServiceError(
            code: .notFoundRepositoryURL,
            reason: "The git repository URL could not be found.",
            solutions: [
                "Set CI_REPOSITORY_URL (GitLab) or GITHUB_SERVER_URL + GITHUB_REPOSITORY (GitHub) environment variables."
            ]
        )
    }
}
