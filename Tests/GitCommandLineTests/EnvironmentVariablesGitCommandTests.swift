import XCTest
@testable import GitCommandLine

final class EnvironmentVariablesGitCommandTests: XCTestCase {
    private var processInfo = ProcessInfoProviderMock()

    override func setUp() {
        super.setUp()
        processInfo = ProcessInfoProviderMock()
    }

    private func makeSUT() -> any EnvironmentVariablesGitCommand {
        GitCommandLine.Factory.makeEnvironmentVariables(
            processInfoProvider: processInfo,
            gitRemoteProvider: GitRemoteProviderMock(remoteOriginURLReturnValue: nil)
        )
    }

    // MARK: - makeGitCommandEnvironmentVariables — provider dispatch

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_uses_gitlab_token() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["GITLAB_TOKEN"] = "my-gitlab-token"

        // WHEN
        let sut = makeSUT()

        // THEN — gitToken maps to GITLAB_TOKEN on GitLab
        XCTAssertEqual(sut.gitToken, "my-gitlab-token")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_reads_server_host() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_SERVER_HOST"] = "gitlab.internal.com"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.serverHost, "gitlab.internal.com")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_reads_project_path() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_PROJECT_PATH"] = "group/my-project"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.projectPath, "group/my-project")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_job_token_reads_ci_job_token() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_JOB_TOKEN"] = "job-token-123"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.jobToken, "job-token-123")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_job_token_reads_github_token() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_TOKEN"] = "gh-token-abc"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.jobToken, "gh-token-abc")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_reads_project_path_from_github_repository(
    ) {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_REPOSITORY"] = "owner/my-repo"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.projectPath, "owner/my-repo")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_repository_url_combines_server_and_repo(
    ) {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_SERVER_URL"] = "https://github.com"
        processInfo["GITHUB_REPOSITORY"] = "owner/my-repo"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.repositoryURL, "https://github.com/owner/my-repo")
    }

    func test_given_no_ci_env_when_makeEnvironmentVariables_then_falls_back_to_gitlab() {
        // GIVEN — no GITLAB_CI or GITHUB_ACTIONS set; the injected remote returns nil
        processInfo["CI_SERVER_HOST"] = "gitlab.fallback.com"

        // WHEN — detection fails → falls back to .gitlab
        let sut = makeSUT()

        // THEN — GitLab impl reads CI_SERVER_HOST
        XCTAssertEqual(sut.serverHost, "gitlab.fallback.com")
    }

    // MARK: - Common environment variables (shared across both providers)

    func test_given_git_author_email_when_makeEnvironmentVariables_gitlab_then_returns_email() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["GIT_AUTHOR_EMAIL"] = "author@example.com"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitAuthorEmail, "author@example.com")
    }

    func test_given_git_author_email_when_makeEnvironmentVariables_github_then_returns_email() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GIT_AUTHOR_EMAIL"] = "author@example.com"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitAuthorEmail, "author@example.com")
    }

    func test_given_git_author_name_when_makeEnvironmentVariables_gitlab_then_returns_name() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["GIT_AUTHOR_NAME"] = "Bot User"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitAuthorName, "Bot User")
    }

    func test_given_git_author_name_when_makeEnvironmentVariables_github_then_returns_name() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GIT_AUTHOR_NAME"] = "Bot User"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitAuthorName, "Bot User")
    }

    func test_given_git_token_name_when_makeEnvironmentVariables_gitlab_then_returns_token_name() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["GITLAB_TOKEN_NAME"] = "my-bot"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitTokenName, "my-bot")
    }

    func test_given_git_initial_tag_when_makeEnvironmentVariables_gitlab_then_returns_initial_tag() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"
        processInfo["GIT_INITIAL_TAG"] = "0.0.1"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitInitialTag, "0.0.1")
    }

    func test_given_git_initial_tag_when_makeEnvironmentVariables_github_then_returns_initial_tag() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GIT_INITIAL_TAG"] = "0.0.1"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertEqual(sut.gitInitialTag, "0.0.1")
    }

    // MARK: - Nil when env vars are absent

    func test_given_no_server_host_when_makeEnvironmentVariables_gitlab_then_server_host_is_nil() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertNil(sut.serverHost)
    }

    func test_given_no_project_path_when_makeEnvironmentVariables_gitlab_then_project_path_is_nil() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertNil(sut.projectPath)
    }

    func test_given_no_gitlab_token_when_makeEnvironmentVariables_gitlab_then_git_token_is_nil() {
        // GIVEN
        processInfo["GITLAB_CI"] = "true"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertNil(sut.gitToken)
    }

    func test_given_no_github_token_when_makeEnvironmentVariables_github_then_job_token_is_nil() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertNil(sut.jobToken)
    }

    func test_given_no_github_repository_when_makeEnvironmentVariables_github_then_repository_url_is_nil() {
        // GIVEN
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_SERVER_URL"] = "https://github.com"
        // GITHUB_REPOSITORY intentionally not set

        // WHEN
        let sut = makeSUT()

        // THEN
        XCTAssertNil(sut.repositoryURL)
    }

    // MARK: - Branch accessors

    func test_given_gitlab_ci_default_branch_when_makeEnvironmentVariables_then_reads_default_branch() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_DEFAULT_BRANCH"] = "main"

        let sut = makeSUT()

        XCTAssertEqual(sut.defaultBranch, "main")
    }

    func test_given_gitlab_mr_target_branch_when_makeEnvironmentVariables_then_reads_target_branch() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_MERGE_REQUEST_TARGET_BRANCH_NAME"] = "develop"

        let sut = makeSUT()

        XCTAssertEqual(sut.targetBranch, "develop")
    }

    func test_given_gitlab_commit_ref_name_when_makeEnvironmentVariables_then_reads_current_branch() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_COMMIT_REF_NAME"] = "feature/x"

        let sut = makeSUT()

        XCTAssertEqual(sut.currentBranch, "feature/x")
    }

    func test_given_github_base_ref_when_makeEnvironmentVariables_then_reads_target_branch() {
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_BASE_REF"] = "main"

        let sut = makeSUT()

        XCTAssertEqual(sut.targetBranch, "main")
    }

    func test_given_github_head_ref_when_makeEnvironmentVariables_then_reads_current_branch() {
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_HEAD_REF"] = "feature/y"

        let sut = makeSUT()

        XCTAssertEqual(sut.currentBranch, "feature/y")
    }

    func test_given_github_actions_when_makeEnvironmentVariables_then_default_branch_is_nil() {
        processInfo["GITHUB_ACTIONS"] = "true"

        let sut = makeSUT()

        XCTAssertNil(sut.defaultBranch)
    }

    // MARK: - Merge / pull request title

    func test_given_gitlab_mr_title_when_makeEnvironmentVariables_then_reads_git_request_title() {
        processInfo["GITLAB_CI"] = "true"
        processInfo["CI_MERGE_REQUEST_TITLE"] = "feat: add new feature"

        let sut = makeSUT()

        XCTAssertEqual(sut.gitRequestTitle, "feat: add new feature")
    }

    func test_given_github_pr_title_when_makeEnvironmentVariables_then_reads_git_request_title() {
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["GITHUB_PULL_REQUEST_TITLE"] = "fix: repair thing"

        let sut = makeSUT()

        XCTAssertEqual(sut.gitRequestTitle, "fix: repair thing")
    }

    func test_given_github_actions_with_gitlab_mr_title_when_makeEnvironmentVariables_then_git_request_title_is_nil(
    ) {
        processInfo["GITHUB_ACTIONS"] = "true"
        processInfo["CI_MERGE_REQUEST_TITLE"] = "feat: gitlab only"

        let sut = makeSUT()

        XCTAssertNil(sut.gitRequestTitle)
    }

    func test_given_gitlab_ci_with_github_pr_title_when_makeEnvironmentVariables_then_git_request_title_is_nil(
    ) {
        processInfo["GITLAB_CI"] = "true"
        processInfo["GITHUB_PULL_REQUEST_TITLE"] = "fix: github only"

        let sut = makeSUT()

        XCTAssertNil(sut.gitRequestTitle)
    }

    func test_given_no_title_env_when_makeEnvironmentVariables_gitlab_then_git_request_title_is_nil() {
        processInfo["GITLAB_CI"] = "true"

        let sut = makeSUT()

        XCTAssertNil(sut.gitRequestTitle)
    }
}
