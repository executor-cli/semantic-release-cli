import Foundation

/// A use case protocol for retrieving the API URL.
///
/// Conforming types provide the base URL to be used for API requests.
public protocol APIURLUseCase: Sendable {
    /// Retrieves the base API URL.
    ///
    /// - Returns: A `URL` representing the base API endpoint.
    func getAPIURL() -> URL?
}

struct APIURLUseCaseDefault: APIURLUseCase, Sendable {
    private let apiURL: URL?
    private let environmentAPIURL: URL?

    init(
        apiURL: URL?,
        environmentAPIValue: String?
    ) {
        self.apiURL = apiURL
        self.environmentAPIURL = environmentAPIValue.flatMap(URL.init(string:))
    }

    func getAPIURL() -> URL? {
        apiURL ?? environmentAPIURL
    }
}
