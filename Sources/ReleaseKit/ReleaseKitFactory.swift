import CommandLineKitCompat
import ExecutorCore
import Foundation
import GitProviderNetworkDetection

/// Umbrella factory for every public service exposed by `ReleaseKit`.
/// Single seam — concrete `*Default` structs stay internal to the module.
public enum ReleaseKitFactory: Sendable {
    /// Builds an `AccessTokenUseCase` that resolves the access token from an
    /// explicit value first, then falls back to an environment variable.
    ///
    /// - Parameters:
    ///   - accessToken: An explicit token passed by the caller (e.g. from a CLI flag).
    ///   - environmentAccessToken: A token read from the environment (e.g. `GITLAB_TOKEN`).
    public static func makeAccessTokenUseCase(
        accessToken: String?,
        environmentAccessToken: String?
    ) -> any AccessTokenUseCase {
        AccessTokenUseCaseDefault(
            accessToken: accessToken,
            environmentAccessToken: environmentAccessToken
        )
    }

    /// Builds a `ProjectIDUseCase` that resolves the project ID from an
    /// explicit value first, then falls back to an environment variable.
    ///
    /// - Parameters:
    ///   - projectID: An explicit project ID passed by the caller.
    ///   - environmentProjectID: A project ID read from the environment (e.g. `CI_PROJECT_ID`).
    public static func makeProjectIDUseCase(
        projectID: String?,
        environmentProjectID: String?
    ) -> any ProjectIDUseCase {
        ProjectIDUseCaseDefault(
            projectID: projectID,
            environmentProjectID: environmentProjectID
        )
    }

    /// Builds an `APIURLUseCase` that resolves the API base URL from an
    /// explicit value first, then falls back to an environment variable.
    ///
    /// - Parameters:
    ///   - apiURL: An explicit URL passed by the caller.
    ///   - environmentAPIValue: A URL string read from the environment (e.g. `CI_API_V4_URL`).
    public static func makeAPIURLUseCase(
        apiURL: URL?,
        environmentAPIValue: String?
    ) -> any APIURLUseCase {
        APIURLUseCaseDefault(
            apiURL: apiURL,
            environmentAPIValue: environmentAPIValue
        )
    }

    /// Builds a `ProjectURLUseCase` that resolves the full repository web URL.
    ///
    /// For GitHub the raw URL is the server root and the project ID (`owner/repo`) is
    /// appended automatically. For GitLab the URL is used as-is.
    ///
    /// - Parameter provider: The detected or configured Git provider.
    public static func makeProjectURLUseCase(provider: GitProvider) -> any ProjectURLUseCase {
        ProjectURLUseCaseDefault(provider: provider)
    }

    /// Builds a `ReleaseCommandExecutor` that runs shell scripts via `zsh` or `sh`.
    ///
    /// - Parameter printer: A `Printer` used to emit verbose output.
    public static func makeReleaseCommandExecutor(
        printer: any Printer
    ) -> any ReleaseCommandExecutor {
        ReleaseCommandExecutorDefault(printer: printer)
    }
}
