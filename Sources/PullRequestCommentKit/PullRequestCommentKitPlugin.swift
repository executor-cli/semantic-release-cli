import CascadeKit
import GitProviderNetwork
import GitProviderNetworkDetection
import LoggingKitCompat

struct PullRequestCommentServiceKey: DependencyKey {
    static let liveValue: @Sendable (
        any NotesMergeRequestRepository,
        Int?,
        String?,
        any LoggerWrapper,
        Bool
    ) -> any PullRequestCommentService = {
        PullRequestCommentServiceDefault(
            repository: $0,
            targetID: $1,
            footer: $2,
            logger: $3,
            verbose: $4
        )
    }
}

struct CommentEnvironmentVariablesKey: DependencyKey {
    static let liveValue: @Sendable (GitProvider) -> any CommentEnvironmentVariables = { provider in
        switch provider {
        case .github:
            CommentEnvironmentVariablesGithub(environment: .github)
        case .gitlab:
            CommentEnvironmentVariablesGitlab(environment: .gitlab)
        }
    }
}

extension DependencyValues {
    var pullRequestCommentService: PullRequestCommentServiceKey.Value {
        get { self[PullRequestCommentServiceKey.self] }
        set { self[PullRequestCommentServiceKey.self] = newValue }
    }

    var commentEnvironmentVariables: @Sendable (GitProvider) -> any CommentEnvironmentVariables {
        get { self[CommentEnvironmentVariablesKey.self] }
        set { self[CommentEnvironmentVariablesKey.self] = newValue }
    }
}

/// Registers the `PullRequestCommentKit` services in cascade-kit.
public enum PullRequestCommentKitPlugin {
    /// Writes every `PullRequestCommentKit` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.pullRequestCommentService = PullRequestCommentServiceKey.liveValue
        values.commentEnvironmentVariables = CommentEnvironmentVariablesKey.liveValue
    }
}
