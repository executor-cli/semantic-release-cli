import Testing
@testable import PullRequestCommentKit

struct PullRequestCommentErrorTests {
    @Test
    func equality_isByCodeOnly() {
        #expect(PullRequestCommentError.accessTokenNotFound() == PullRequestCommentError
            .accessTokenNotFound())
        #expect(PullRequestCommentError.accessTokenNotFound() != PullRequestCommentError.apiURLNotFound())
    }

    @Test
    func description_includesCodeReasonAndSolutions() {
        let description = PullRequestCommentError.accessTokenNotFound().description
        #expect(description.contains("access_token_not_found"))
        #expect(description.contains("Solutions:"))
    }

    @Test
    func errorDescription_isTheReason() {
        let error = PullRequestCommentError.apiURLNotFound()
        #expect(error.errorDescription == error.reason)
    }

    @Test
    func resolve_givenMissingToken_throwsAccessTokenNotFound() {
        var environment = CommentEnvironmentVariablesDouble.valid()
        environment.accessToken = nil

        #expect(throws: PullRequestCommentError.accessTokenNotFound()) {
            try PullRequestCommentServiceFactory.resolve(environment: environment)
        }
    }

    @Test
    func resolve_givenMissingAPIURL_throwsAPIURLNotFound() {
        var environment = CommentEnvironmentVariablesDouble.valid()
        environment.apiURL = nil

        #expect(throws: PullRequestCommentError.apiURLNotFound()) {
            try PullRequestCommentServiceFactory.resolve(environment: environment)
        }
    }

    @Test
    func resolve_givenMissingRepository_throwsProjectIdNotFound() {
        var environment = CommentEnvironmentVariablesDouble.valid()
        environment.repository = nil

        #expect(throws: PullRequestCommentError.projectIdNotFound()) {
            try PullRequestCommentServiceFactory.resolve(environment: environment)
        }
    }

    @Test
    func resolve_givenValidEnvironment_returnsResolvedValues() throws {
        let resolved = try PullRequestCommentServiceFactory.resolve(
            environment: CommentEnvironmentVariablesDouble.valid()
        )
        #expect(resolved.token == "token")
        #expect(resolved.apiURL == "https://example.com/api")
        #expect(resolved.repository == CommentRepository.gitlab(projectID: 7))
    }

    @Test
    func resolve_givenTokenOverride_winsOverEnvironmentToken() throws {
        let resolved = try PullRequestCommentServiceFactory.resolve(
            environment: CommentEnvironmentVariablesDouble.valid(),
            tokenOverride: "flag-token"
        )
        #expect(resolved.token == "flag-token")
    }

    @Test
    func resolve_givenEmptyTokenOverride_fallsBackToEnvironmentToken() throws {
        let resolved = try PullRequestCommentServiceFactory.resolve(
            environment: CommentEnvironmentVariablesDouble.valid(),
            tokenOverride: ""
        )
        #expect(resolved.token == "token")
    }

    @Test
    func resolve_givenTokenOverrideButNoEnvironmentToken_usesTheOverride() throws {
        var environment = CommentEnvironmentVariablesDouble.valid()
        environment.accessToken = nil

        let resolved = try PullRequestCommentServiceFactory.resolve(
            environment: environment,
            tokenOverride: "flag-token"
        )
        #expect(resolved.token == "flag-token")
    }
}
