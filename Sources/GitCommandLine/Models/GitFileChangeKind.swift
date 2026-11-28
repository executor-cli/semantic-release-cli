/// The kind of change a file underwent between two branches, mapped from the
/// status column of `git diff --name-status`.
public enum GitFileChangeKind: String, Sendable, Codable, CaseIterable, Equatable {
    case added
    case modified
    case deleted
    case renamed
    case copied
    case typeChanged
    case unmerged
    case unknown

    /// Maps a git `--name-status` status field to a change kind.
    ///
    /// The field may carry a similarity score (e.g. `R100`, `C75`); only the
    /// leading letter is significant.
    public init(statusCode: String) {
        switch statusCode.first {
        case "A": self = .added
        case "M": self = .modified
        case "D": self = .deleted
        case "R": self = .renamed
        case "C": self = .copied
        case "T": self = .typeChanged
        case "U": self = .unmerged
        default: self = .unknown
        }
    }

    /// A human-readable label for the change kind, suitable for reports.
    public var displayName: String {
        switch self {
        case .added: "Added"
        case .modified: "Modified"
        case .deleted: "Deleted"
        case .renamed: "Renamed"
        case .copied: "Copied"
        case .typeChanged: "Type Changed"
        case .unmerged: "Unmerged"
        case .unknown: "Unknown"
        }
    }
}
