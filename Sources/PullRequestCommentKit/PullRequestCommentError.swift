import Foundation

/// The single error type surfaced by `PullRequestCommentKit`.
///
/// Mirrors the shape of `ReleaseKitError`: a typed `code` for branching, a
/// human-readable `reason`, and actionable `solutions`.
public struct PullRequestCommentError: Error, Sendable {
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

extension PullRequestCommentError: Equatable {
    public static func == (lhs: PullRequestCommentError, rhs: PullRequestCommentError) -> Bool {
        lhs.code == rhs.code
    }
}

extension PullRequestCommentError: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(code)
    }
}

extension PullRequestCommentError: LocalizedError {
    public var errorDescription: String? {
        reason
    }

    public var recoverySuggestion: String? {
        solutions.isEmpty ? nil : solutions.joined(separator: " ")
    }
}

extension PullRequestCommentError: CustomStringConvertible {
    public var description: String {
        let solutionText = solutions.isEmpty ? "" : " Solutions: \(solutions.joined(separator: "; "))"
        return "PullRequestCommentError[\(code.rawValue)]: \(reason)\(solutionText)"
    }
}

/// Codes live as constants, not an enum, so call sites can pattern-match without
/// an exhaustive switch and new codes can be added without source breaks.
extension PullRequestCommentError.Code {
    public static let providerDetectionFailed = PullRequestCommentError
        .Code(rawValue: "provider_detection_failed")
    public static let accessTokenNotFound = PullRequestCommentError.Code(rawValue: "access_token_not_found")
    public static let apiURLNotFound = PullRequestCommentError.Code(rawValue: "api_url_not_found")
    public static let projectIdNotFound = PullRequestCommentError.Code(rawValue: "project_id_not_found")
    public static let projectIdCantBeSplit = PullRequestCommentError
        .Code(rawValue: "project_id_cant_be_split")
    /// Reserved for a future strict mode; not thrown by default (missing id is a no-op).
    public static let mergeRequestIDNotFound = PullRequestCommentError
        .Code(rawValue: "merge_request_id_not_found")
}

extension PullRequestCommentError {
    static func providerDetectionFailed(_ error: any Error) -> Self {
        PullRequestCommentError(
            code: .providerDetectionFailed,
            reason: "Could not detect the git hosting provider: \(error.localizedDescription)",
            solutions: [
                "Run inside GitLab CI or GitHub Actions,",
                "or ensure the git remote origin points at gitlab.com / github.com."
            ]
        )
    }

    static func accessTokenNotFound() -> Self {
        PullRequestCommentError(
            code: .accessTokenNotFound,
            reason: "The API access token could not be found.",
            solutions: [
                "Set GITHUB_TOKEN (GitHub),",
                "or GITLAB_TOKEN / CI_JOB_TOKEN (GitLab)."
            ]
        )
    }

    static func apiURLNotFound() -> Self {
        PullRequestCommentError(
            code: .apiURLNotFound,
            reason: "The API base URL could not be found.",
            solutions: [
                "Set GITHUB_API_URL (GitHub),",
                "or CI_API_V4_URL (GitLab)."
            ]
        )
    }

    static func projectIdNotFound() -> Self {
        PullRequestCommentError(
            code: .projectIdNotFound,
            reason: "The project could not be identified.",
            solutions: [
                "Set CI_PROJECT_ID (GitLab),",
                "or GITHUB_REPOSITORY in the 'owner/repo' format (GitHub)."
            ]
        )
    }

    static func projectIdCantBeSplit(_ value: String) -> Self {
        PullRequestCommentError(
            code: .projectIdCantBeSplit,
            reason: "The GitHub repository '\(value)' cannot be split into owner/repo.",
            solutions: ["Ensure GITHUB_REPOSITORY is in the format 'owner/repo'."]
        )
    }
}
