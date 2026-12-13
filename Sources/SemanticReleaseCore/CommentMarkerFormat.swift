/// The hidden HTML-comment marker that tags a pull request comment written by semantic-release,
/// so a later run can find and replace it.
package enum CommentMarkerFormat {
    package static let prefix = "semantic-release:comment:"

    /// The full marker for a comment identifier, e.g. `<!-- semantic-release:comment:coverage -->`.
    package static func token(for identifier: String) -> String {
        "<!-- \(prefix)\(identifier) -->"
    }
}
