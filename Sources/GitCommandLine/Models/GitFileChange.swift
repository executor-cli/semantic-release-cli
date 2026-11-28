/// A single file change between two branches.
public struct GitFileChange: Sendable, Codable, Equatable {
    /// The kind of change (added, modified, deleted, renamed, …).
    public let kind: GitFileChangeKind
    /// The current path of the file (the destination path for renames/copies).
    public let path: String
    /// The previous path, set only for renames and copies.
    public let originalPath: String?

    public init(kind: GitFileChangeKind, path: String, originalPath: String? = nil) {
        self.kind = kind
        self.path = path
        self.originalPath = originalPath
    }
}
