/// A strongly-typed identifier for a managed comment.
///
/// Using a value type instead of a raw `String` means a typo at a call site is a
/// compile error rather than a silent mismatch — a mismatched identifier would
/// post a new comment next to the previous one instead of replacing it.
///
/// Prefer the well-known constants (e.g. ``coverage``) and add new ones here so
/// every call site shares the same spelling.
public struct CommentIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

extension CommentIdentifier {
    /// Code-coverage summary comment.
    public static let coverage = CommentIdentifier(rawValue: "coverage")
    /// Test-report summary comment.
    public static let tests = CommentIdentifier(rawValue: "tests")
    /// Lint-report summary comment.
    public static let lint = CommentIdentifier(rawValue: "lint")
    /// Merge-request / pull-request title check comment.
    public static let mergeRequestTitle = CommentIdentifier(rawValue: "merge-request-title")
    /// Merge-request / pull-request changed-files summary comment.
    public static let mergeRequestChanges = CommentIdentifier(rawValue: "merge-request-changes")
}
