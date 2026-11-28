import Foundation
import GitProviderModel
import GitProviderNetwork

/// In-memory `NotesMergeRequestRepository` that records calls, so the reconcile
/// rule can be asserted without any networking.
final class NotesMergeRequestRepositoryMock: NotesMergeRequestRepository, @unchecked Sendable {
    private var notes: [MergeRequestNote]
    private var nextID: Int

    private(set) var listCallCount = 0
    private(set) var deletedIDs: [Int] = []
    private(set) var createdBodies: [String] = []

    init(notes: [MergeRequestNote] = []) {
        self.notes = notes
        self.nextID = (notes.map(\.id).max() ?? 0) + 1
    }

    func create(
        mergeRequestIID _: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        let body = requestBody?.body ?? ""
        createdBodies.append(body)
        let note = MergeRequestNote.fixture(id: nextID, body: body)
        nextID += 1
        notes.append(note)
        return note
    }

    func update(
        mergeRequestIID _: Int,
        objectID: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        MergeRequestNote.fixture(id: objectID, body: requestBody?.body ?? "")
    }

    func delete(
        mergeRequestIID _: Int,
        objectID: Int
    ) async throws {
        deletedIDs.append(objectID)
        notes.removeAll { $0.id == objectID }
    }

    func list(
        mergeRequestIID _: Int,
        queryParameters _: QueryParametersNotesMergeRequest?
    ) async throws -> Pagination<MergeRequestNote> {
        listCallCount += 1
        return Pagination(
            data: notes,
            xTotal: notes.count,
            xTotalPages: 1,
            xPrevPage: nil,
            xPerPage: nil,
            xPage: 1,
            xNextPage: nil
        )
    }

    func get(
        mergeRequestIID _: Int,
        objectID: Int
    ) async throws -> MergeRequestNote {
        guard let note = notes.first(where: { $0.id == objectID }) else {
            return MergeRequestNote.fixture(id: objectID, body: "")
        }

        return note
    }
}

extension MergeRequestNote {
    /// Builds a note with neutral defaults for every field except `id` and `body`.
    static func fixture(id: Int, body: String) -> MergeRequestNote {
        MergeRequestNote(
            id: id,
            body: body,
            author: Author(
                id: 1,
                name: "tester",
                username: "tester",
                state: "active",
                avatarURL: "",
                webURL: "",
                locked: nil
            ),
            createdAt: "2026-01-01T00:00:00Z",
            updatedAt: "2026-01-01T00:00:00Z",
            system: false,
            noteableID: 0,
            noteableType: "MergeRequest",
            projectID: 0,
            resolvable: false,
            confidential: false,
            welcomeInternal: false,
            imported: false,
            importedFrom: "none",
            noteableIid: 0
        )
    }
}
