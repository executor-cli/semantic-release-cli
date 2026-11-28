import Foundation
import GitProviderNetworkDetection

/// Resolves the full repository web URL from a raw URL and a project identifier.
///
/// For GitHub the raw URL is typically the server root (`https://github.com`) while
/// the project ID carries the `owner/repo` path. For GitLab the raw URL already
/// contains the full path (`CI_PROJECT_URL`).
public protocol ProjectURLUseCase: Sendable {
    /// Returns the full repository URL for the given server URL and project identifier.
    func resolve(url: String, projectId: String) -> String
}

struct ProjectURLUseCaseDefault: ProjectURLUseCase {
    private let provider: GitProvider

    init(provider: GitProvider) {
        self.provider = provider
    }

    func resolve(url: String, projectId: String) -> String {
        switch provider {
        case .github:
            let normalized = url.hasSuffix("/") ? String(url.dropLast()) : url
            return normalized.hasSuffix(projectId) ? normalized : "\(normalized)/\(projectId)"
        case .gitlab:
            return url
        }
    }
}
