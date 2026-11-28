import Foundation

public struct GitCommit: Sendable {
    public let message: String
    public let type: CommitType
    public let hash: String
    public let shortHash: String
    public let date: String

    public init(
        message: String,
        type: CommitType,
        hash: String,
        shortHash: String,
        date: String
    ) {
        self.message = message
        self.type = type
        self.hash = hash
        self.shortHash = shortHash
        self.date = date
    }
}
