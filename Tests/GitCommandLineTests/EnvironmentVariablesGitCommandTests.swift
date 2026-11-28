import XCTest
@testable import GitCommandLine

final class EnvironmentVariablesGitCommandTests: XCTestCase {
    private let envVars = [
        "GITLAB_CI", "GITHUB_ACTIONS",
        "GIT_AUTHOR_EMAIL", "GIT_AUTHOR_NAME", "GITLAB_TOKEN_NAME", "GIT_INITIAL_TAG",
        "GITLAB_TOKEN", "CI_JOB_TOKEN", "CI_SERVER_HOST", "CI_PROJECT_PATH",
        "GITHUB_TOKEN", "GITHUB_SERVER_URL", "GITHUB_REPOSITORY",
        "CI_DEFAULT_BRANCH", "CI_MERGE_REQUEST_TARGET_BRANCH_NAME",
        "CI_COMMIT_REF_NAME", "CI_MERGE_REQUEST_SOURCE_BRANCH_NAME",
        "GITHUB_BASE_REF", "GITHUB_HEAD_REF", "GITHUB_REF_NAME",
        "CI_MERGE_REQUEST_TITLE", "GITHUB_PULL_REQUEST_TITLE"
    ]

    // MARK: - setUp / tearDown

    override func setUp() {
        super.setUp()
        envVars.forEach { unsetenv($0) }
    }

    override func tearDown() {
        envVars.forEach { unsetenv($0) }
        super.tearDown()
    }

    // MARK: - makeGitCommandEnvironmentVariables — provider dispatch

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_uses_gitlab_token() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("GITLAB_TOKEN", "my-gitlab-token", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN — gitToken maps to GITLAB_TOKEN on GitLab
        XCTAssertEqual(sut.gitToken, "my-gitlab-token")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_reads_server_host() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_SERVER_HOST", "gitlab.internal.com", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.serverHost, "gitlab.internal.com")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_reads_project_path() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_PROJECT_PATH", "group/my-project", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.projectPath, "group/my-project")
    }

    func test_given_gitlab_ci_env_when_makeEnvironmentVariables_then_job_token_reads_ci_job_token() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_JOB_TOKEN", "job-token-123", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.jobToken, "job-token-123")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_job_token_reads_github_token() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_TOKEN", "gh-token-abc", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.jobToken, "gh-token-abc")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_reads_project_path_from_github_repository(
    ) {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_REPOSITORY", "owner/my-repo", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.projectPath, "owner/my-repo")
    }

    func test_given_github_actions_env_when_makeEnvironmentVariables_then_repository_url_combines_server_and_repo(
    ) {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_SERVER_URL", "https://github.com", 1)
        setenv("GITHUB_REPOSITORY", "owner/my-repo", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.repositoryURL, "https://github.com/owner/my-repo")
    }

    func test_given_no_ci_env_when_makeEnvironmentVariables_then_falls_back_to_gitlab() {
        // GIVEN — no GITLAB_CI or GITHUB_ACTIONS set; GIT_DIR is an empty dir so remote detection fails
        setenv("CI_SERVER_HOST", "gitlab.fallback.com", 1)
        let emptyDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: emptyDir, withIntermediateDirectories: true)
        let previousGitDir = ProcessInfo.processInfo.environment["GIT_DIR"]
        setenv("GIT_DIR", emptyDir.path, 1)
        defer {
            if let previousGitDir {
                setenv("GIT_DIR", previousGitDir, 1)
            } else {
                unsetenv("GIT_DIR")
            }
            try? FileManager.default.removeItem(at: emptyDir)
        }

        // WHEN — detection fails → falls back to .gitlab
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN — GitLab impl reads CI_SERVER_HOST
        XCTAssertEqual(sut.serverHost, "gitlab.fallback.com")
    }

    // MARK: - Common environment variables (shared across both providers)

    func test_given_git_author_email_when_makeEnvironmentVariables_gitlab_then_returns_email() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("GIT_AUTHOR_EMAIL", "author@example.com", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitAuthorEmail, "author@example.com")
    }

    func test_given_git_author_email_when_makeEnvironmentVariables_github_then_returns_email() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GIT_AUTHOR_EMAIL", "author@example.com", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitAuthorEmail, "author@example.com")
    }

    func test_given_git_author_name_when_makeEnvironmentVariables_gitlab_then_returns_name() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("GIT_AUTHOR_NAME", "Bot User", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitAuthorName, "Bot User")
    }

    func test_given_git_author_name_when_makeEnvironmentVariables_github_then_returns_name() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GIT_AUTHOR_NAME", "Bot User", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitAuthorName, "Bot User")
    }

    func test_given_git_token_name_when_makeEnvironmentVariables_gitlab_then_returns_token_name() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("GITLAB_TOKEN_NAME", "my-bot", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitTokenName, "my-bot")
    }

    func test_given_git_initial_tag_when_makeEnvironmentVariables_gitlab_then_returns_initial_tag() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)
        setenv("GIT_INITIAL_TAG", "0.0.1", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitInitialTag, "0.0.1")
    }

    func test_given_git_initial_tag_when_makeEnvironmentVariables_github_then_returns_initial_tag() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GIT_INITIAL_TAG", "0.0.1", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertEqual(sut.gitInitialTag, "0.0.1")
    }

    // MARK: - Nil when env vars are absent

    func test_given_no_server_host_when_makeEnvironmentVariables_gitlab_then_server_host_is_nil() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertNil(sut.serverHost)
    }

    func test_given_no_project_path_when_makeEnvironmentVariables_gitlab_then_project_path_is_nil() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertNil(sut.projectPath)
    }

    func test_given_no_gitlab_token_when_makeEnvironmentVariables_gitlab_then_git_token_is_nil() {
        // GIVEN
        setenv("GITLAB_CI", "true", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertNil(sut.gitToken)
    }

    func test_given_no_github_token_when_makeEnvironmentVariables_github_then_job_token_is_nil() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertNil(sut.jobToken)
    }

    func test_given_no_github_repository_when_makeEnvironmentVariables_github_then_repository_url_is_nil() {
        // GIVEN
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_SERVER_URL", "https://github.com", 1)
        // GITHUB_REPOSITORY intentionally not set

        // WHEN
        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        // THEN
        XCTAssertNil(sut.repositoryURL)
    }

    // MARK: - Branch accessors

    func test_given_gitlab_ci_default_branch_when_makeEnvironmentVariables_then_reads_default_branch() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_DEFAULT_BRANCH", "main", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.defaultBranch, "main")
    }

    func test_given_gitlab_mr_target_branch_when_makeEnvironmentVariables_then_reads_target_branch() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_MERGE_REQUEST_TARGET_BRANCH_NAME", "develop", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.targetBranch, "develop")
    }

    func test_given_gitlab_commit_ref_name_when_makeEnvironmentVariables_then_reads_current_branch() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_COMMIT_REF_NAME", "feature/x", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.currentBranch, "feature/x")
    }

    func test_given_github_base_ref_when_makeEnvironmentVariables_then_reads_target_branch() {
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_BASE_REF", "main", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.targetBranch, "main")
    }

    func test_given_github_head_ref_when_makeEnvironmentVariables_then_reads_current_branch() {
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_HEAD_REF", "feature/y", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.currentBranch, "feature/y")
    }

    func test_given_github_actions_when_makeEnvironmentVariables_then_default_branch_is_nil() {
        setenv("GITHUB_ACTIONS", "true", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertNil(sut.defaultBranch)
    }

    // MARK: - Merge / pull request title

    func test_given_gitlab_mr_title_when_makeEnvironmentVariables_then_reads_git_request_title() {
        setenv("GITLAB_CI", "true", 1)
        setenv("CI_MERGE_REQUEST_TITLE", "feat: add new feature", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.gitRequestTitle, "feat: add new feature")
    }

    func test_given_github_pr_title_when_makeEnvironmentVariables_then_reads_git_request_title() {
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("GITHUB_PULL_REQUEST_TITLE", "fix: repair thing", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertEqual(sut.gitRequestTitle, "fix: repair thing")
    }

    func test_given_github_actions_with_gitlab_mr_title_when_makeEnvironmentVariables_then_git_request_title_is_nil(
    ) {
        setenv("GITHUB_ACTIONS", "true", 1)
        setenv("CI_MERGE_REQUEST_TITLE", "feat: gitlab only", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertNil(sut.gitRequestTitle)
    }

    func test_given_gitlab_ci_with_github_pr_title_when_makeEnvironmentVariables_then_git_request_title_is_nil(
    ) {
        setenv("GITLAB_CI", "true", 1)
        setenv("GITHUB_PULL_REQUEST_TITLE", "fix: github only", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertNil(sut.gitRequestTitle)
    }

    func test_given_no_title_env_when_makeEnvironmentVariables_gitlab_then_git_request_title_is_nil() {
        setenv("GITLAB_CI", "true", 1)

        let sut = GitCommandLine.Factory.makeEnvironmentVariables()

        XCTAssertNil(sut.gitRequestTitle)
    }
}
