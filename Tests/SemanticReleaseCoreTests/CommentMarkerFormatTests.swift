import SemanticReleaseCore
import Testing

struct CommentMarkerFormatTests {
    @Test
    func token_wrapsPrefixAndIdentifierInAnHTMLComment() {
        #expect(CommentMarkerFormat.token(for: "coverage") == "<!-- semantic-release:comment:coverage -->")
    }
}
