import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GitProviderNetwork
import GitProviderNetworkDetection
import GitProviderNetworkGithub
import GitProviderNetworkGitlab
import NetworkingMiddle

/// Builds a `NotesMergeRequestRepository` wired with per-provider authentication.
///
/// Mirrors `ReleaseRun.buildNetworkClient`: GitLab authenticates with a
/// `PRIVATE-TOKEN` header, GitHub with a bearer token plus the GitHub `Accept`
/// header.
enum NetworkClientBuilder {
    static func makeRepository(
        provider: GitProvider,
        token: String,
        apiURL: String,
        repository: CommentRepository
    ) -> any NotesMergeRequestRepository {
        let networkProvider = NetworkProviderFactory.create(
            networkService: makeNonCachingSession(),
            modifiers: modifiers(for: provider, token: token)
        )

        switch repository {
        case let .gitlab(projectID):
            return NotesMergeRequestRepositoryFactory.make(
                baseURL: apiURL,
                projectID: projectID,
                networkProvider: networkProvider
            )
        case let .github(owner, repo):
            return NotesMergeRequestRepositoryFactory.makeGithub(
                baseURL: apiURL,
                owner: owner,
                repo: repo,
                networkProvider: networkProvider
            )
        }
    }

    /// A `URLSession` that never serves cached responses.
    ///
    /// GitHub returns `Cache-Control: private, max-age=60` on authenticated GETs, and
    /// `URLSession.shared` keeps a disk-backed cache that persists across CLI runs. Reusing it
    /// would let the comment-list read go stale for up to a minute, so a job re-run within that
    /// window posts a duplicate comment instead of replacing the previous one. A fresh, cache-less
    /// session keeps the delete-then-recreate / remove rule correct.
    private static func makeNonCachingSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    private static func modifiers(for provider: GitProvider, token: String) -> [any RequestModifier] {
        switch provider {
        case .gitlab:
            [RequestModifierFactory.header(forHttpHeaderKey: "PRIVATE-TOKEN", value: token)]
        case .github:
            [
                RequestModifierFactory.bearerToken(token: token),
                RequestModifierFactory.header(
                    forHttpHeaderKey: "Accept",
                    value: "application/vnd.github+json"
                )
            ]
        }
    }
}
