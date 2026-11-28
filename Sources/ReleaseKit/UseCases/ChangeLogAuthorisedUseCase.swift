import Foundation
import GitCommandLine

protocol ChangeLogAuthorizedUseCase: Sendable {
    func canAddCommit(type: CommitType) -> Bool
}

struct ChangeLogAuthorizedUseCaseDefault: ChangeLogAuthorizedUseCase {
    func canAddCommit(type: CommitType) -> Bool {
        let types: [CommitType] = [.docs, .test, .style, .build, .ci, .chore, .other, .refactor]
        return !types.contains(where: { $0 == type })
    }
}
