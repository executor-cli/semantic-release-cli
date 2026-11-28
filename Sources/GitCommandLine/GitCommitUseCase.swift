import ExecutorCore
import Foundation

public enum GitCommitUseCaseError: Error {
    case emptyCommit
    case emptyTitle
    case emptyCommitType
    case emptyHash
    case emptyShotHash
    case emptyDate
}

public protocol GitCommitUseCase: Sendable {
    func extractGitCommit(fromLine csv: String) throws -> GitCommit
}

public struct GitCommitUseCaseDefault: GitCommitUseCase {
    public init() {}

    public func extractGitCommit(fromLine csv: String) throws -> GitCommit {
        let infos = csv.split(separator: ";")
        guard !infos.isEmpty else { throw GitCommitUseCaseError.emptyCommit }
        guard let title = infos[safe: 0], !title.isEmpty else { throw GitCommitUseCaseError.emptyTitle }
        guard let hash = infos[safe: 1], !hash.isEmpty else { throw GitCommitUseCaseError.emptyHash }
        guard let shortHash = infos[safe: 2], !shortHash.isEmpty else {
            throw GitCommitUseCaseError.emptyShotHash
        }
        guard let date = infos[safe: 3], !date.isEmpty else { throw GitCommitUseCaseError.emptyDate }

        let commit = parseCommit(String(title))

        return GitCommit(
            message: commit.1,
            type: commit.0,
            hash: String(hash),
            shortHash: String(shortHash),
            date: String(date)
        )
    }

    private func parseCommit(_ commit: String) -> (CommitType, String) {
        var cleanedCommit = commit.trimmingCharacters(in: .whitespacesAndNewlines)

        if cleanedCommit.hasPrefix("\"") {
            cleanedCommit = String(cleanedCommit.dropFirst())
        }

        if cleanedCommit.hasSuffix("\"") {
            cleanedCommit = String(cleanedCommit.dropLast())
        }

        cleanedCommit = cleanedCommit.removeEmoji()

        if cleanedCommit.lowercased().contains("breaking change") ||
            cleanedCommit.contains("!:") {
            let message = extractMessage(from: cleanedCommit)
            return (.breaking, message)
        }

        for type in CommitType.allCases {
            if cleanedCommit.hasPrefix("\(type.rawValue):") ||
                cleanedCommit.hasPrefix("\(type.rawValue)(") {
                let message = extractMessage(from: cleanedCommit)
                return (type, message)
            }
        }

        return (.other, cleanedCommit)
    }

    private func extractMessage(from commit: String) -> String {
        guard let colonIndex = commit.firstIndex(of: ":") else {
            return commit
        }

        let message = commit[commit.index(after: colonIndex)...]
            .trimmingCharacters(in: .whitespaces)

        return String(message)
    }
}
