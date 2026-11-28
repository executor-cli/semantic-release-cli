@testable import PullRequestCommentKit

/// Test double letting each resolved value be set independently.
struct CommentEnvironmentVariablesDouble: CommentEnvironmentVariables {
    var accessToken: String?
    var apiURL: String?
    var targetID: Int?
    var repository: CommentRepository?

    static func valid() -> CommentEnvironmentVariablesDouble {
        CommentEnvironmentVariablesDouble(
            accessToken: "token",
            apiURL: "https://example.com/api",
            targetID: 42,
            repository: .gitlab(projectID: 7)
        )
    }
}
