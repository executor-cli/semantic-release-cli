import Testing
@testable import PullRequestCommentKit

struct CommentKindTests {
    @Test(arguments: [
        (CommentKind.info, "ℹ️ Info"),
        (CommentKind.warning, "⚠️ Warning"),
        (CommentKind.error, "❌ Error")
    ])
    func heading_decoratesPerKind(kind: CommentKind, expected: String) {
        #expect(kind.heading == expected)
    }

    @Test
    func allCases_areCovered() {
        #expect(Set(CommentKind.allCases) == [.info, .warning, .error])
    }
}
