/// The set of file changes between a `source` branch and a `target` branch.
public struct GitBranchComparison: Sendable, Codable, Equatable {
    /// The branch whose changes are being described (e.g. the MR/PR source branch).
    public let source: String
    /// The branch being compared against (e.g. the MR/PR target or the default branch).
    public let target: String
    /// Every file change between the two branches.
    public let changes: [GitFileChange]

    public init(source: String, target: String, changes: [GitFileChange]) {
        self.source = source
        self.target = target
        self.changes = changes
    }

    /// Files newly added on the source branch.
    public var added: [GitFileChange] {
        changes.filter { $0.kind == .added }
    }

    /// Files modified on the source branch.
    public var modified: [GitFileChange] {
        changes.filter { $0.kind == .modified }
    }

    /// Files deleted on the source branch.
    public var deleted: [GitFileChange] {
        changes.filter { $0.kind == .deleted }
    }

    /// Files renamed on the source branch (`originalPath` → `path`).
    public var renamed: [GitFileChange] {
        changes.filter { $0.kind == .renamed }
    }
}
