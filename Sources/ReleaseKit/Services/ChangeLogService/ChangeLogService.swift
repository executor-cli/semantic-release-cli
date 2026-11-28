import ExecutorCore
import Foundation
import GitCommandLine

protocol ChangeLogService: Sendable {
    func createNextReleaseTag(from commits: [GitCommit], previous tag: String) throws -> String
    func createChangeLog(
        from commits: [GitCommit],
        tag: String,
        previousTag: String?
    ) throws -> String
}

/// Factory for creating changelog service instances
enum ChangeLogServiceFactory {
    /// Creates a default changelog service without URL references
    /// - Returns: A changelog service instance
    static func buildChangeLogService() -> any ChangeLogService {
        ChangeLogServiceDefault(
            semanticVersionUseCase: SemanticVersionUseCaseDefault(),
            markdownWriter: MarkdownService.Factory.makeDefault(),
            changeLogAuthorizedUseCase: ChangeLogAuthorizedUseCaseDefault()
        )
    }

    /// Creates a changelog service with URL references
    /// - Parameter url: Repository URL to include in changelog
    /// - Returns: A changelog service instance with URL support
    static func buildChangeLogService(url: String) -> any ChangeLogService {
        ChangeLogServiceWithURL(
            url: url,
            semanticVersionUseCase: SemanticVersionUseCaseDefault(),
            markdownWriter: MarkdownService.Factory.makeDefault(),
            changeLogAuthorizedUseCase: ChangeLogAuthorizedUseCaseDefault()
        )
    }

    static func make(usingURL url: String?) -> any ChangeLogService {
        switch url {
        case .none:
            buildChangeLogService()
        case let .some(url):
            buildChangeLogService(url: url)
        }
    }
}
