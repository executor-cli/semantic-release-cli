import GitProviderNetwork
import GitProviderNetworkDetection
import GitProviderNetworkGithub
import GitProviderNetworkGitlab

/// Where a note should be posted, resolved per provider.
enum CommentRepository: Sendable, Equatable {
    /// GitLab project, addressed by numeric project id (`CI_PROJECT_ID`).
    case gitlab(projectID: Int)
    /// GitHub repository, addressed by `owner` / `repo` (`GITHUB_REPOSITORY`).
    case github(owner: String, repo: String)
}

/// Provider-agnostic access to the environment values needed to post a comment.
///
/// Mirrors `ReleaseKit`'s `EnvironmentVariablesReleases`: a small protocol with a
/// GitHub and a GitLab implementation, each wrapping the shared
/// `GitProviderNetwork.EnvironmentVariables`, selected by the detected provider.
protocol CommentEnvironmentVariables: Sendable {
    /// API token — `GITHUB_TOKEN`, or `GITLAB_TOKEN` falling back to `CI_JOB_TOKEN`.
    var accessToken: String? { get }
    /// API base URL — `GITHUB_API_URL` / `CI_API_V4_URL`.
    var apiURL: String? { get }
    /// The merge-request / pull-request number, or `nil` outside an MR/PR context.
    var targetID: Int? { get }
    /// The repository the comment targets.
    var repository: CommentRepository? { get }
}

enum CommentEnvironmentVariablesFactory {
    static func make(provider: GitProvider) -> any CommentEnvironmentVariables {
        switch provider {
        case .github:
            CommentEnvironmentVariablesGithub(environment: .github)
        case .gitlab:
            CommentEnvironmentVariablesGitlab(environment: .gitlab)
        }
    }
}

private struct CommentEnvironmentVariablesGithub: CommentEnvironmentVariables {
    private let environment: any EnvironmentVariables

    init(environment: any EnvironmentVariables) {
        self.environment = environment
    }

    var accessToken: String? {
        environment["GITHUB_TOKEN"]
    }

    var apiURL: String? {
        environment.apiUrl // GITHUB_API_URL
    }

    var targetID: Int? {
        // GITHUB_REF looks like "refs/pull/<number>/merge" on pull-request events.
        guard let ref = environment["GITHUB_REF"] else { return nil }

        let parts = ref.split(separator: "/")
        guard parts.count >= 3, parts[0] == "refs", parts[1] == "pull" else { return nil }

        return Int(parts[2])
    }

    var repository: CommentRepository? {
        guard let repository = environment.repository else { return nil }

        // GITHUB_REPOSITORY
        let parts = repository.split(separator: "/")
        guard parts.count == 2 else { return nil }

        return .github(owner: String(parts[0]), repo: String(parts[1]))
    }
}

private struct CommentEnvironmentVariablesGitlab: CommentEnvironmentVariables {
    private let environment: any EnvironmentVariables

    init(environment: any EnvironmentVariables) {
        self.environment = environment
    }

    var accessToken: String? {
        environment["GITLAB_TOKEN"] ?? environment["CI_JOB_TOKEN"]
    }

    var apiURL: String? {
        environment.apiUrl // CI_API_V4_URL
    }

    var targetID: Int? {
        environment["CI_MERGE_REQUEST_IID"].flatMap(Int.init)
    }

    var repository: CommentRepository? {
        environment["CI_PROJECT_ID"].flatMap(Int.init).map(CommentRepository.gitlab(projectID:))
    }
}
