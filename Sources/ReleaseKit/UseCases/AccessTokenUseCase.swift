import Foundation

/// A use case protocol for retrieving an access token.
///
/// Conforming types are responsible for providing the appropriate access token,
/// which may come from user input, configuration, or an environment variable.
public protocol AccessTokenUseCase: Sendable {
    /// Retrieves the access token.
    ///
    /// - Returns: An optional `String` containing the access token, or `nil` if none is available.
    func getAccessToken() -> String?
}

struct AccessTokenUseCaseDefault: AccessTokenUseCase {
    private let accessToken: String?
    private let environmentAccessToken: String?

    init(
        accessToken: String?,
        environmentAccessToken: String?
    ) {
        self.accessToken = accessToken
        self.environmentAccessToken = environmentAccessToken
    }

    func getAccessToken() -> String? {
        if let _accessToken = accessToken, !_accessToken.isEmpty {
            _accessToken
        } else if let _environmentAccessToken = environmentAccessToken, !_environmentAccessToken.isEmpty {
            _environmentAccessToken
        } else {
            nil
        }
    }
}
