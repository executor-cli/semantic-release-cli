/// Posts a single, marker-managed comment to the current merge-request / pull-request.
///
/// Each call reconciles the comment to a single instance: any comment carrying the
/// identifier's hidden marker from a previous run is removed before a fresh one is
/// posted. Running outside an MR/PR context is a no-op.
public protocol PullRequestCommentService: Sendable {
    /// Delete every comment carrying `identifier`'s marker, then post a fresh
    /// markdown comment decorated with `type`.
    ///
    /// - Parameters:
    ///   - identifier: The strongly-typed comment identity (drives the hidden marker).
    ///   - body: The markdown body of the comment.
    ///   - type: The comment category, used to decorate the heading.
    func post(identifier: CommentIdentifier, body: String, type: CommentKind) async throws

    /// Delete every comment carrying `identifier`'s marker. No-op when none exist
    /// (e.g. a previously-failing check that is now green).
    func remove(identifier: CommentIdentifier) async throws
}
