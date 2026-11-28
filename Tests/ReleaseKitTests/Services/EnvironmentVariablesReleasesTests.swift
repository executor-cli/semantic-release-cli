import Foundation
import GitProviderNetworkDetection
import Testing
@testable import ReleaseKit

// MARK: - Helpers

private func parseEnvFile(named fileName: String) throws -> [String: String] {
    let url = try #require(
        Bundle.module.url(forResource: fileName, withExtension: nil),
        "Resource \(fileName) not found in test bundle"
    )
    let content = try String(contentsOf: url, encoding: .utf8)
    var dict: [String: String] = [:]
    for line in content.components(separatedBy: .newlines) {
        guard let eqRange = line.range(of: "=") else { continue }

        let key = String(line[..<eqRange.lowerBound]).trimmingCharacters(in: .whitespaces)
        let value = String(line[eqRange.upperBound...])
        guard !key.isEmpty,
              !value.contains("[MASKED]"),
              value != "***",
              !value.isEmpty else { continue }

        dict[key] = value
    }
    return dict
}

private let gitlabEnvKeys = [
    "CI_PROJECT_ID", "GITLAB_PROJECT_ID",
    "GITLAB_TOKEN", "CI_JOB_TOKEN",
    "CI_PROJECT_URL", "CI_API_V4_URL"
]

private let githubEnvKeys = [
    "GITHUB_REPOSITORY", "GITHUB_TOKEN",
    "GITHUB_SERVER_URL", "GITHUB_API_URL"
]

private func unsetAll(_ keys: [String]) {
    for key in keys {
        unsetenv(key)
    }
}

// MARK: - GitLab

@Suite("EnvironmentVariablesReleases — GitLab", .serialized)
struct EnvironmentVariablesReleasesGitlabTests {
    private let env: [String: String]

    init() throws {
        self.env = try parseEnvFile(named: "environments.gitlab.txt")
    }

    @Test("projectId reads CI_PROJECT_ID when GITLAB_PROJECT_ID absent")
    func projectIdFromCIProjectID() throws {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let expected = try #require(env["CI_PROJECT_ID"])
        setenv("CI_PROJECT_ID", expected, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectId == expected)
    }

    @Test("projectId prefers GITLAB_PROJECT_ID over CI_PROJECT_ID")
    func projectIdPrefersGitlabProjectID() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        setenv("GITLAB_PROJECT_ID", "primary-id", 1)
        setenv("CI_PROJECT_ID", "fallback-id", 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectId == "primary-id")
    }

    @Test("projectId falls back to CI_PROJECT_ID when GITLAB_PROJECT_ID absent")
    func projectIdFallbackToCIProjectID() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        setenv("CI_PROJECT_ID", "fallback-id", 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectId == "fallback-id")
    }

    @Test("projectId is nil when no project env vars set")
    func projectIdNilWhenAbsent() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectId == nil)
    }

    @Test("accessToken reads GITLAB_TOKEN")
    func accessTokenFromGitlabToken() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        setenv("GITLAB_TOKEN", "test-gitlab-token", 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.accessToken == "test-gitlab-token")
    }

    @Test("accessToken falls back to CI_JOB_TOKEN when GITLAB_TOKEN absent")
    func accessTokenFallbackToCIJobToken() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        setenv("CI_JOB_TOKEN", "test-job-token", 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.accessToken == "test-job-token")
    }

    @Test("accessToken is nil when neither GITLAB_TOKEN nor CI_JOB_TOKEN set")
    func accessTokenNilWhenAbsent() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.accessToken == nil)
    }

    @Test("projectURL reads CI_PROJECT_URL from real GitLab CI environment file")
    func projectURLFromRealEnv() throws {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let expected = try #require(env["CI_PROJECT_URL"])
        setenv("CI_PROJECT_URL", expected, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectURL == expected)
    }

    @Test("providerURL reads CI_API_V4_URL from real GitLab CI environment file")
    func providerURLFromRealEnv() throws {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let expected = try #require(env["CI_API_V4_URL"])
        setenv("CI_API_V4_URL", expected, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.providerURL == expected)
    }

    @Test("all fields nil when no env vars set")
    func allNilWhenNoEnvVars() {
        unsetAll(gitlabEnvKeys); defer { unsetAll(gitlabEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab)
        #expect(sut.projectId == nil)
        #expect(sut.accessToken == nil)
        #expect(sut.projectURL == nil)
        #expect(sut.providerURL == nil)
    }
}

// MARK: - GitHub

@Suite("EnvironmentVariablesReleases — GitHub", .serialized)
struct EnvironmentVariablesReleasesGithubTests {
    private let env: [String: String]

    init() throws {
        self.env = try parseEnvFile(named: "environments.github.txt")
    }

    @Test("projectId reads GITHUB_REPOSITORY from real GitHub Actions environment file")
    func projectIdFromRealEnv() throws {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let expected = try #require(env["GITHUB_REPOSITORY"])
        setenv("GITHUB_REPOSITORY", expected, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectId == expected)
    }

    @Test("projectId is nil when GITHUB_REPOSITORY absent")
    func projectIdNilWhenAbsent() {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectId == nil)
    }

    @Test("accessToken reads GITHUB_TOKEN")
    func accessTokenFromGithubToken() {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        setenv("GITHUB_TOKEN", "test-github-token", 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.accessToken == "test-github-token")
    }

    @Test("accessToken is nil when GITHUB_TOKEN absent")
    func accessTokenNilWhenAbsent() {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.accessToken == nil)
    }

    @Test("projectURL combines GITHUB_SERVER_URL and GITHUB_REPOSITORY into a full repo URL")
    func projectURLFromRealEnv() throws {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let serverURL = try #require(env["GITHUB_SERVER_URL"])
        let repository = try #require(env["GITHUB_REPOSITORY"])
        setenv("GITHUB_SERVER_URL", serverURL, 1)
        setenv("GITHUB_REPOSITORY", repository, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectURL == "\(serverURL)/\(repository)")
    }

    @Test("projectURL is nil when GITHUB_SERVER_URL is set but GITHUB_REPOSITORY is absent")
    func projectURLNilWhenRepositoryAbsent() throws {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let serverURL = try #require(env["GITHUB_SERVER_URL"])
        setenv("GITHUB_SERVER_URL", serverURL, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectURL == nil)
    }

    @Test("projectURL is nil when GITHUB_REPOSITORY is set but GITHUB_SERVER_URL is absent")
    func projectURLNilWhenServerURLAbsent() throws {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let repository = try #require(env["GITHUB_REPOSITORY"])
        setenv("GITHUB_REPOSITORY", repository, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectURL == nil)
    }

    @Test("providerURL reads GITHUB_API_URL from real GitHub Actions environment file")
    func providerURLFromRealEnv() throws {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let expected = try #require(env["GITHUB_API_URL"])
        setenv("GITHUB_API_URL", expected, 1)
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.providerURL == expected)
    }

    @Test("all fields nil when no env vars set")
    func allNilWhenNoEnvVars() {
        unsetAll(githubEnvKeys); defer { unsetAll(githubEnvKeys) }
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github)
        #expect(sut.projectId == nil)
        #expect(sut.accessToken == nil)
        #expect(sut.projectURL == nil)
        #expect(sut.providerURL == nil)
    }
}
