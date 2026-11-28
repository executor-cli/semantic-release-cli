import GitProviderModel
import Testing
@testable import PullRequestCommentKit

struct PullRequestCommentServiceTests {
    private func makeService(
        repository: NotesMergeRequestRepositoryMock,
        targetID: Int? = 42,
        logger: RecordingLoggerWrapper = RecordingLoggerWrapper(),
        verbose: Bool = false
    ) -> PullRequestCommentServiceDefault {
        PullRequestCommentServiceDefault(
            repository: repository,
            targetID: targetID,
            logger: logger,
            verbose: verbose
        )
    }

    private func markerToken(_ identifier: CommentIdentifier) -> String {
        CommentMarker(identifier: identifier).token
    }

    @Test
    func post_givenNoExistingComment_createsOneDecoratedComment() async throws {
        let repository = NotesMergeRequestRepositoryMock()
        let service = makeService(repository: repository)

        try await service.post(identifier: .coverage, body: "Coverage 90%", type: .info)

        #expect(repository.deletedIDs.isEmpty)
        #expect(repository.createdBodies.count == 1)
        let body = try #require(repository.createdBodies.first)
        #expect(body.hasPrefix(markerToken(.coverage)))
        #expect(body.contains(CommentKind.info.heading))
        #expect(body.contains("Coverage 90%"))
    }

    @Test
    func post_calledTwiceInARow_leavesExactlyOneComment() async throws {
        let repository = NotesMergeRequestRepositoryMock()
        let service = makeService(repository: repository)

        try await service.post(identifier: .coverage, body: "first run", type: .info)
        try await service.post(identifier: .coverage, body: "second run", type: .info)

        // Two posts ran, but the second deleted the first before recreating.
        #expect(repository.createdBodies.count == 2)
        #expect(repository.deletedIDs.count == 1)

        // Only one marked comment survives, and it is the most recent one.
        let marker = CommentMarker(identifier: .coverage)
        let remaining = try await repository
            .list(mergeRequestIID: 42, queryParameters: nil)
            .data
            .filter(marker.matches)
        #expect(remaining.count == 1)
        #expect(remaining.first?.body.contains("second run") == true)
        #expect(remaining.first?.body.contains("first run") == false)
    }

    @Test
    func post_givenExistingMarkedComments_deletesAllThenCreatesFresh() async throws {
        let token = markerToken(.coverage)
        let repository = NotesMergeRequestRepositoryMock(notes: [
            .fixture(id: 1, body: "\(token)\nold one"),
            .fixture(id: 2, body: "\(token)\nold two")
        ])
        let service = makeService(repository: repository)

        try await service.post(identifier: .coverage, body: "fresh", type: .warning)

        #expect(repository.deletedIDs == [1, 2])
        #expect(repository.createdBodies.count == 1)
    }

    @Test
    func post_neverTouchesCommentsFromADifferentIdentifier() async throws {
        let otherToken = markerToken(.lint)
        let repository = NotesMergeRequestRepositoryMock(notes: [
            .fixture(id: 9, body: "\(otherToken)\nlint output")
        ])
        let service = makeService(repository: repository)

        try await service.post(identifier: .coverage, body: "coverage", type: .info)

        #expect(repository.deletedIDs.isEmpty)
        #expect(repository.createdBodies.count == 1)
    }

    @Test
    func remove_givenMarkedComments_deletesThemWithoutCreating() async throws {
        let token = markerToken(.tests)
        let repository = NotesMergeRequestRepositoryMock(notes: [
            .fixture(id: 5, body: "\(token)\nfailing"),
            .fixture(id: 6, body: "unrelated")
        ])
        let service = makeService(repository: repository)

        try await service.remove(identifier: .tests)

        #expect(repository.deletedIDs == [5])
        #expect(repository.createdBodies.isEmpty)
    }

    @Test
    func remove_givenNoMarkedComments_isANoOp() async throws {
        let repository = NotesMergeRequestRepositoryMock(notes: [.fixture(id: 1, body: "unrelated")])
        let service = makeService(repository: repository)

        try await service.remove(identifier: .coverage)

        #expect(repository.deletedIDs.isEmpty)
        #expect(repository.createdBodies.isEmpty)
    }

    @Test
    func post_givenNoTarget_skipsEveryRepositoryCallAndWarns() async throws {
        let repository = NotesMergeRequestRepositoryMock()
        let logger = RecordingLoggerWrapper()
        let service = makeService(repository: repository, targetID: nil, logger: logger)

        try await service.post(identifier: .coverage, body: "body", type: .info)

        #expect(repository.listCallCount == 0)
        #expect(repository.deletedIDs.isEmpty)
        #expect(repository.createdBodies.isEmpty)
        #expect(logger.warnings.count == 1)
    }
}
