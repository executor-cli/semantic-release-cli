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

// MARK: - GitLab

@Suite("EnvironmentVariablesReleases — GitLab", .serialized)
struct EnvironmentVariablesReleasesGitlabTests {
    private let env: [String: String]

    init() throws {
        self.env = try parseEnvFile(named: "environments.gitlab.txt")
    }

    @Test("projectId reads CI_PROJECT_ID when GITLAB_PROJECT_ID absent")
    func projectIdFromCIProjectID() throws {
        var processInfo = ProcessInfoProviderMock()
        let expected = try #require(env["CI_PROJECT_ID"])
        processInfo.environment["CI_PROJECT_ID"] = expected
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.projectId == expected)
    }

    @Test("projectId prefers GITLAB_PROJECT_ID over CI_PROJECT_ID")
    func projectIdPrefersGitlabProjectID() {
        var processInfo = ProcessInfoProviderMock()
        processInfo.environment["GITLAB_PROJECT_ID"] = "primary-id"
        processInfo.environment["CI_PROJECT_ID"] = "fallback-id"
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.projectId == "primary-id")
    }

    @Test("projectId falls back to CI_PROJECT_ID when GITLAB_PROJECT_ID absent")
    func projectIdFallbackToCIProjectID() {
        var processInfo = ProcessInfoProviderMock()
        processInfo.environment["CI_PROJECT_ID"] = "fallback-id"
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.projectId == "fallback-id")
    }

    @Test("projectId is nil when no project env vars set")
    func projectIdNilWhenAbsent() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .gitlab,
            processInfoProvider: ProcessInfoProviderMock()
        )
        #expect(sut.projectId == nil)
    }

    @Test("accessToken reads GITLAB_TOKEN")
    func accessTokenFromGitlabToken() {
        var processInfo = ProcessInfoProviderMock()
        processInfo.environment["GITLAB_TOKEN"] = "test-gitlab-token"
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.accessToken == "test-gitlab-token")
    }

    @Test("accessToken falls back to CI_JOB_TOKEN when GITLAB_TOKEN absent")
    func accessTokenFallbackToCIJobToken() {
        var processInfo = ProcessInfoProviderMock()
        processInfo.environment["CI_JOB_TOKEN"] = "test-job-token"
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.accessToken == "test-job-token")
    }

    @Test("accessToken is nil when neither GITLAB_TOKEN nor CI_JOB_TOKEN set")
    func accessTokenNilWhenAbsent() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .gitlab,
            processInfoProvider: ProcessInfoProviderMock()
        )
        #expect(sut.accessToken == nil)
    }

    @Test("projectURL reads CI_PROJECT_URL from real GitLab CI environment file")
    func projectURLFromRealEnv() throws {
        var processInfo = ProcessInfoProviderMock()
        let expected = try #require(env["CI_PROJECT_URL"])
        processInfo.environment["CI_PROJECT_URL"] = expected
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.projectURL == expected)
    }

    @Test("providerURL reads CI_API_V4_URL from real GitLab CI environment file")
    func providerURLFromRealEnv() throws {
        var processInfo = ProcessInfoProviderMock()
        let expected = try #require(env["CI_API_V4_URL"])
        processInfo.environment["CI_API_V4_URL"] = expected
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .gitlab, processInfoProvider: processInfo)
        #expect(sut.providerURL == expected)
    }

    @Test("all fields nil when no env vars set")
    func allNilWhenNoEnvVars() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .gitlab,
            processInfoProvider: ProcessInfoProviderMock()
        )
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
        var processInfo = ProcessInfoProviderMock()
        let expected = try #require(env["GITHUB_REPOSITORY"])
        processInfo.environment["GITHUB_REPOSITORY"] = expected
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.projectId == expected)
    }

    @Test("projectId is nil when GITHUB_REPOSITORY absent")
    func projectIdNilWhenAbsent() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .github,
            processInfoProvider: ProcessInfoProviderMock()
        )
        #expect(sut.projectId == nil)
    }

    @Test("accessToken reads GITHUB_TOKEN")
    func accessTokenFromGithubToken() {
        var processInfo = ProcessInfoProviderMock()
        processInfo.environment["GITHUB_TOKEN"] = "test-github-token"
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.accessToken == "test-github-token")
    }

    @Test("accessToken is nil when GITHUB_TOKEN absent")
    func accessTokenNilWhenAbsent() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .github,
            processInfoProvider: ProcessInfoProviderMock()
        )
        #expect(sut.accessToken == nil)
    }

    @Test("projectURL combines GITHUB_SERVER_URL and GITHUB_REPOSITORY into a full repo URL")
    func projectURLFromRealEnv() throws {
        var processInfo = ProcessInfoProviderMock()
        let serverURL = try #require(env["GITHUB_SERVER_URL"])
        let repository = try #require(env["GITHUB_REPOSITORY"])
        processInfo.environment["GITHUB_SERVER_URL"] = serverURL
        processInfo.environment["GITHUB_REPOSITORY"] = repository
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.projectURL == "\(serverURL)/\(repository)")
    }

    @Test("projectURL is nil when GITHUB_SERVER_URL is set but GITHUB_REPOSITORY is absent")
    func projectURLNilWhenRepositoryAbsent() throws {
        var processInfo = ProcessInfoProviderMock()
        let serverURL = try #require(env["GITHUB_SERVER_URL"])
        processInfo.environment["GITHUB_SERVER_URL"] = serverURL
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.projectURL == nil)
    }

    @Test("projectURL is nil when GITHUB_REPOSITORY is set but GITHUB_SERVER_URL is absent")
    func projectURLNilWhenServerURLAbsent() throws {
        var processInfo = ProcessInfoProviderMock()
        let repository = try #require(env["GITHUB_REPOSITORY"])
        processInfo.environment["GITHUB_REPOSITORY"] = repository
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.projectURL == nil)
    }

    @Test("providerURL reads GITHUB_API_URL from real GitHub Actions environment file")
    func providerURLFromRealEnv() throws {
        var processInfo = ProcessInfoProviderMock()
        let expected = try #require(env["GITHUB_API_URL"])
        processInfo.environment["GITHUB_API_URL"] = expected
        let sut = ReleaseRun.makeProjectIDUseCase(usingGitProvider: .github, processInfoProvider: processInfo)
        #expect(sut.providerURL == expected)
    }

    @Test("all fields nil when no env vars set")
    func allNilWhenNoEnvVars() {
        let sut = ReleaseRun.makeProjectIDUseCase(
            usingGitProvider: .github,
            processInfoProvider: ProcessInfoProviderMock()
        )
        #expect(sut.projectId == nil)
        #expect(sut.accessToken == nil)
        #expect(sut.projectURL == nil)
        #expect(sut.providerURL == nil)
    }
}
