import ExecutorCore
import Foundation

public enum GitBranchComparisonUseCaseError: Error {
    case emptyLine
    case missingStatus
    case missingPath
}

public protocol GitBranchComparisonUseCase: Sendable {
    /// Parses one line of `git diff --name-status` output into a ``GitFileChange``.
    ///
    /// - Throws: ``GitBranchComparisonUseCaseError`` for empty or malformed lines.
    func extractFileChange(fromLine line: String) throws -> GitFileChange
}

public struct GitBranchComparisonUseCaseDefault: GitBranchComparisonUseCase {
    public init() {}

    public func extractFileChange(fromLine line: String) throws -> GitFileChange {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw GitBranchComparisonUseCaseError.emptyLine }

        let fields = trimmed.split(separator: "\t").map(String.init)
        guard let status = fields[safe: 0], !status.isEmpty else {
            throw GitBranchComparisonUseCaseError.missingStatus
        }

        let kind = GitFileChangeKind(statusCode: status)

        switch kind {
        case .renamed, .copied:
            // Rename/copy lines carry two paths: "R100\told\tnew".
            guard let originalPath = fields[safe: 1], !originalPath.isEmpty,
                  let path = fields[safe: 2], !path.isEmpty else {
                throw GitBranchComparisonUseCaseError.missingPath
            }

            return GitFileChange(kind: kind, path: path, originalPath: originalPath)
        default:
            guard let path = fields[safe: 1], !path.isEmpty else {
                throw GitBranchComparisonUseCaseError.missingPath
            }

            return GitFileChange(kind: kind, path: path)
        }
    }
}
