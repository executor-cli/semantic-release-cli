import Foundation
import GitProviderNetworkDetection

/// Parameters required to interact with releases in a project.
///
/// This struct encapsulates the necessary configuration to access and modify releases,
/// including project path, ID, access token, API URL, and verbosity flag.
struct ReleaseConfiguration: Sendable {
    /// Optional project identifier.
    let projectId: String

    /// Optional access token for API authentication.
    let accessToken: String

    /// Optional base URL for the API.
    let apiURL: URL

    /// The project URL
    let projectURL: URL

    let repositoryProvider: GitProvider

    /// Initializes a new `ReleasesParameters` instance.
    ///
    /// - Parameters:
    ///   - projectId: The project ID.
    ///   - projectURL: The project ID.
    ///   - accessToken: The access token for authentication.
    ///   - apiURL: The API base URL.
    init(
        projectId: String,
        projectURL: URL,
        accessToken: String,
        apiURL: URL,
        repositoryProvider: GitProvider
    ) {
        self.projectId = projectId
        self.projectURL = projectURL
        self.accessToken = accessToken
        self.apiURL = apiURL
        self.repositoryProvider = repositoryProvider
    }
}
