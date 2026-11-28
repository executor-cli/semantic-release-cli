import CascadeKit
import GitProviderNetworkDetection
import Testing
@testable import PullRequestCommentKit

struct PullRequestCommentKitPluginTests {
    @Test
    func commentEnvironmentVariablesFactory_resolvesThroughCascadeKit() {
        withDependencies {
            $0.commentEnvironmentVariables = { _ in CommentEnvironmentVariablesDouble.valid() }
        } operation: {
            let environment = CommentEnvironmentVariablesFactory.make(provider: .github)

            #expect(environment is CommentEnvironmentVariablesDouble)
            #expect(environment.accessToken == "token")
        }
    }
}
