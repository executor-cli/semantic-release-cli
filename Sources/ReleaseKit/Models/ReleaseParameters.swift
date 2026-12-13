import FileSystemKit
import Foundation

/// Parameters required to interact with releases in a project.
///
/// This struct encapsulates the necessary configuration to access and modify releases,
/// including project path, ID, access token, API URL, and verbosity flag.
public struct ReleaseParameters: Sendable {
    /// The absolute path to the project directory.
    let projectPath: AbsolutePath

    /// Optional project identifier.
    let projectId: String?

    /// Optional access token for API authentication.
    let accessToken: String?

    /// Optional base URL for the API.
    let apiURL: String?

    /// The project URL
    let projectURL: String?

    /// Initializes a new `ReleasesParameters` instance.
    ///
    /// - Parameters:
    ///   - projectPath: The absolute path to the project directory.
    ///   - projectId: An optional project ID.
    ///   - accessToken: An optional access token for authentication.
    ///   - apiURL: An optional API base URL.
    public init(
        projectPath: AbsolutePath,
        projectId: String?,
        projectURL: String?,
        accessToken: String? = nil,
        apiURL: String? = nil
    ) {
        self.projectPath = projectPath
        self.projectId = projectId
        self.projectURL = projectURL
        self.accessToken = accessToken
        self.apiURL = apiURL
    }
}
