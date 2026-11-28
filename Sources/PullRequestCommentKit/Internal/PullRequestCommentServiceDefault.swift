import GitProviderModel
import GitProviderNetwork
import LoggingKitWrapper

/// Delete-then-recreate implementation of ``PullRequestCommentService``.
///
/// All I/O is delegated to the injected `NotesMergeRequestRepository`, so the
/// reconcile rule is fully unit-testable without networking. Every step logs a
/// `[pr-comment]`-prefixed line per the module logging policy.
struct PullRequestCommentServiceDefault: PullRequestCommentService {
    private let repository: any NotesMergeRequestRepository
    private let targetID: Int?
    private let footer: String?
    private let logger: any LoggerWrapper
    private let verbose: Bool

    init(
        repository: any NotesMergeRequestRepository,
        targetID: Int?,
        footer: String? = nil,
        logger: any LoggerWrapper,
        verbose: Bool
    ) {
        self.repository = repository
        self.targetID = targetID
        self.footer = footer
        self.logger = logger
        self.verbose = verbose
    }

    func post(identifier: CommentIdentifier, body: String, type: CommentKind) async throws {
        guard let target = targetID else {
            logSkipNoTarget()
            return
        }

        let marker = CommentMarker(identifier: identifier)
        let stale = try await findMarkedNotes(target: target, marker: marker)
        try await deleteNotes(stale, target: target)
        try await createNote(target: target, body: marker.wrap(kind: type, body: body, footer: footer))
    }

    func remove(identifier: CommentIdentifier) async throws {
        guard let target = targetID else {
            logSkipNoTarget()
            return
        }

        let marker = CommentMarker(identifier: identifier)
        let stale = try await findMarkedNotes(target: target, marker: marker)
        try await deleteNotes(stale, target: target)
    }

    // MARK: - Steps

    private func findMarkedNotes(target: Int, marker: CommentMarker) async throws -> [MergeRequestNote] {
        logger.debug("[pr-comment] listing notes for target #\(target)", for: Self.self)
        // Request newest-first so our just-posted note lands on the first page the API returns:
        // the notes API exposes only sort/order, not page/per_page, so we cannot iterate pages.
        let queryParameters = QueryParametersNotesMergeRequest(orderBy: "created_at", sort: "desc")
        let page = try await repository.list(mergeRequestIID: target, queryParameters: queryParameters)
        let matched = page.data.filter(marker.matches)
        logger.debug(
            "[pr-comment] scanned \(page.data.count) note(s), \(matched.count) marked '\(marker.identifier.rawValue)'",
            for: Self.self
        )
        return matched
    }

    private func deleteNotes(_ notes: [MergeRequestNote], target: Int) async throws {
        for note in notes {
            logger.debug("[pr-comment] deleting note \(note.id)", for: Self.self)
            try await repository.delete(mergeRequestIID: target, objectID: note.id)
        }
    }

    private func createNote(target: Int, body: String) async throws {
        if verbose {
            logger.debug("[pr-comment] creating note with body:\n\(body)", for: Self.self)
        } else {
            logger.debug("[pr-comment] creating note", for: Self.self)
        }
        _ = try await repository.create(
            mergeRequestIID: target,
            requestBody: .create(body: body)
        )
        logger.info("[pr-comment] comment posted to target #\(target)", for: Self.self)
    }

    private func logSkipNoTarget() {
        logger.warning(
            "[pr-comment] no merge-request / pull-request id resolved; skipping comment",
            for: Self.self
        )
    }
}
