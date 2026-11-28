import Foundation

protocol ChangeLogTitleUseCase: Sendable {
    func makeTitle(usingTag tag: String, skipCI: Bool, skipCILabel: String?) throws -> String
}

struct ChangeLogTitleUseCaseDefault: ChangeLogTitleUseCase {
    func makeTitle(usingTag tag: String, skipCI: Bool, skipCILabel: String?) throws -> String {
        var title = "chore(release): \(tag)"
        if skipCI {
            title += " \(skipCILabel ?? "[skip ci]")"
        }
        return title
    }
}
