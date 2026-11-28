import Foundation

/// A use case protocol for retrieving a project identifier.
///
/// Conforming types provide the project ID used in API requests or configurations.
public protocol ProjectIDUseCase: Sendable {
    /// Retrieves the project ID.
    ///
    /// - Returns: An optional `String` containing the project ID, or `nil` if none is available.
    func getProjectID() -> String?
}

struct ProjectIDUseCaseDefault: ProjectIDUseCase {
    private let projectID: String?
    private let environmentProjectID: String?

    init(
        projectID: String?,
        environmentProjectID: String?
    ) {
        self.projectID = projectID
        self.environmentProjectID = environmentProjectID
    }

    func getProjectID() -> String? {
        if let _projectID = projectID, !_projectID.isEmpty {
            _projectID
        } else if let _environmentProjectID = environmentProjectID, !_environmentProjectID.isEmpty {
            _environmentProjectID
        } else {
            nil
        }
    }
}
