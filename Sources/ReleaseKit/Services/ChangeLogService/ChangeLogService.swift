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
