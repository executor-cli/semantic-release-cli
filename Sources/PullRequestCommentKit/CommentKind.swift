/// The category of a pull-request / merge-request comment.
///
/// The kind only decorates the rendered markdown heading; the git provider is
/// auto-detected and is unaffected by this value.
public enum CommentKind: String, Sendable, CaseIterable {
    /// Neutral, informational comment.
    case info
    /// A comment that highlights something the reader should look at.
    case warning
    /// A comment that reports a failure.
    case error

    /// The decorated heading prepended to the comment body.
    var heading: String {
        switch self {
        case .info: "ℹ️ Info"
        case .warning: "⚠️ Warning"
        case .error: "❌ Error"
        }
    }
}
