import Foundation
import GitProviderNetwork
import GitProviderNetworkDetection
import GitProviderNetworkGithub
import GitProviderNetworkGitlab

protocol EnvironmentVariablesReleases {
    /// The project ID
    var projectId: String? { get }
    /// The token for API authentication
    var accessToken: String? { get }
    /// The API base URL
    var providerURL: String? { get }
    /// The project URL
    var projectURL: String? { get }
}

private struct EnvironmentVariablesReleasesGithub: EnvironmentVariablesReleases {
    private let envionement: any GitProviderNetwork.EnvironmentVariables

    init(envionement: any GitProviderNetwork.EnvironmentVariables) {
        self.envionement = envionement
    }

    var projectId: String? {
        // for github is `GITHUB_REPOSITORY`
        envionement.repository
    }

    var accessToken: String? {
        // GITHUB_TOKEN
        envionement.githubToken
    }

    var projectURL: String? {
        // Full repository URL: GITHUB_SERVER_URL/GITHUB_REPOSITORY
        // e.g. https://github.com/owner/repo
        guard let serverUrl = envionement.serverUrl,
              let repository = envionement.repository else {
            return nil
        }

        return "\(serverUrl)/\(repository)"
    }

    var providerURL: String? {
        // GITHUB_API_URL
        envionement.apiUrl
    }
}

private struct EnvironmentVariablesReleasesGitlab: EnvironmentVariablesReleases {
    private let envionement: any GitProviderNetwork.EnvironmentVariables

    init(envionement: any GitProviderNetwork.EnvironmentVariables) {
        self.envionement = envionement
    }

    var projectId: String? {
        // GITLAB_PROJECT_ID | CI_PROJECT_ID
        envionement.gitlabProjectId ?? envionement.ciProjectId
    }

    var accessToken: String? {
        // GITLAB_TOKEN | CI_JOB_TOKEN
        envionement.gitlabToken ?? envionement.ciGitlabToken
    }

    var projectURL: String? {
        // CI_PROJECT_URL
        envionement.projectURL
    }

    var providerURL: String? {
        // CI_API_V4_URL
        envionement.apiUrl
    }
}

extension ReleaseRun {
    static func makeProjectIDUseCase(
        usingGitProvider provider: GitProvider,
        processInfoProvider: any ProcessInfoProvider = .default
    ) -> any EnvironmentVariablesReleases {
        switch provider {
        case .github:
            EnvironmentVariablesReleasesGithub(
                envionement: EnvironmentVariablesFactory.makeGithub(processInfoProvider: processInfoProvider)
            )
        case .gitlab:
            EnvironmentVariablesReleasesGitlab(
                envionement: EnvironmentVariablesFactory.makeGitlab(processInfoProvider: processInfoProvider)
            )
        }
    }
}

extension GitProviderNetwork.EnvironmentVariables {
    fileprivate var gitlabToken: String? {
        self["GITLAB_TOKEN"]
    }

    fileprivate var ciGitlabToken: String? {
        self["CI_JOB_TOKEN"]
    }

    fileprivate var ciProjectId: String? {
        self["CI_PROJECT_ID"]
    }

    fileprivate var gitlabProjectId: String? {
        self["GITLAB_PROJECT_ID"]
    }

    fileprivate var gitlabAccessToken: String? {
        self["CI_JOB_TOKEN"]
    }

    fileprivate var providerURL: String? {
        self["CI_API_V4_URL"]
    }

    fileprivate var projectURL: String? {
        self["CI_PROJECT_URL"]
    }
}

extension GitProviderNetwork.EnvironmentVariables {
    fileprivate var githubToken: String? {
        self["GITHUB_TOKEN"]
    }
}
