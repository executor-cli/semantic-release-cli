import Testing
@testable import PullRequestCommentKit

struct CommentIdentifierTests {
    @Test
    func rawValue_roundTrips() {
        let identifier = CommentIdentifier(rawValue: "custom")
        #expect(identifier.rawValue == "custom")
    }

    @Test
    func wellKnownConstants_haveStableRawValues() {
        #expect(CommentIdentifier.coverage.rawValue == "coverage")
        #expect(CommentIdentifier.tests.rawValue == "tests")
        #expect(CommentIdentifier.lint.rawValue == "lint")
        #expect(CommentIdentifier.mergeRequestTitle.rawValue == "merge-request-title")
    }

    @Test
    func equality_isByRawValue() {
        #expect(CommentIdentifier.coverage == CommentIdentifier(rawValue: "coverage"))
        #expect(CommentIdentifier.coverage != CommentIdentifier.lint)
    }
}
