import CascadeKit
import FileSystemKit
import Foundation
import SemanticReleaseCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GitCommandLine
import GitProviderModel
import GitProviderNetwork
import GitProviderNetworkDetection
import NetworkingMiddle

/// Provides functionality to create GitLab releases automatically
public enum ReleaseRun {
    /// Creates a new GitLab release with automatically generated changelog
    /// - Parameters:
    ///   - gitProviderURL: GitLab API base URL
    ///   - gitProjectID: GitLab project ID
    ///   - gitToken: GitLab API access token
    ///   - gitRepositoryURL: GitLab project repository URL (optional)
    ///   - currentDirectory: Working directory path (optional)
    ///   - verbose: Enable verbose logging
    ///   - dryRun: Preview release without creating it
    ///   - writeChangeLog: Enable to create file
    ///   - skipCI: Enable to skip ci
    ///   - rebaseOnReject: Rebase on the remote branch and push again when the release push is rejected as
    /// a non-fast-forward. Enabling it here or with `rebase_on_reject` in the manifest has the same effect.
    /// - Throws: `ReleaseKitError` if required parameters are missing or invalid
    public static func createRelease(
        releaseParameters: ReleaseParameters,
        detection: any GitProviderDetection = GitProviderDetectionFactory.makeDefault(),
        verbose: Bool = false,
        dryRun: Bool = false,
        writeChangeLog: Bool = false,
        skipCI: Bool = true,
        rebaseOnReject: Bool = false
    ) async throws {
        let configuration = try checkParameters(releaseParameters: releaseParameters, detection: detection)

        var manifest = loadManifest(currentDirectory: releaseParameters.projectPath, verbose: verbose)
        manifest.content.rebaseOnReject = (manifest.content.rebaseOnReject ?? false) || rebaseOnReject

        if verbose {
            print(manifest)
        }

        @Dependency(\.printer) var printer
        let changeLogService = ChangeLogServiceWithURL(url: configuration.projectURL.absoluteString)
        let releaseRunner: any ReleaseRunner = if dryRun {
            ReleaseRunnerDryRun(manifest: manifest, changeLogService: changeLogService)
        } else {
            try ReleaseRunnerDefault(
                manifest: manifest,
                changeLogService: changeLogService,
                releaseAPIService: ReleaseAPIServiceDefault(
                    releasesRepository: buildRepositoryAutodetection(
                        configuration: configuration,
                        outputFormatter: printer,
                        verbose: verbose
                    )
                ),
                initialTag: ProcessInfo.processInfo.environment["GIT_INITIAL_TAG"] ?? "1.0.0"
            )
        }

        try await releaseRunner.createRelease(
            currentDirectory: releaseParameters.projectPath,
            verbose: verbose,
            writeChangeLog: writeChangeLog,
            skipCI: skipCI
        )
    }

    static func checkParameters(
        releaseParameters: ReleaseParameters,
        detection: any GitProviderDetection
    ) throws -> ReleaseConfiguration {
        let provider = try detection.detect()
            .repositoryProvider

        let envionement = makeProjectIDUseCase(
            usingGitProvider: provider
        )

        let _apiURL: URL? = if let apiURL = releaseParameters.apiURL {
            URL(string: apiURL)
        } else {
            nil
        }

        let gitlabAPIURLUseCase = APIURLUseCaseDefault(
            apiURL: _apiURL,
            environmentAPIValue: envionement.providerURL
        )

        let accessTokenUseCase = AccessTokenUseCaseDefault(
            accessToken: releaseParameters.accessToken,
            environmentAccessToken: envionement.accessToken
        )

        guard let projectId = releaseParameters.projectId ?? envionement.projectId else {
            throw ReleaseKitError.projectIdNotFound()
        }
        guard let accessToken = accessTokenUseCase.getAccessToken() else {
            throw ReleaseKitError.accessTokenNotFound()
        }
        guard let rawProjectURLString = releaseParameters.projectURL ?? envionement.projectURL else {
            throw ReleaseKitError.projectURLNotFound()
        }

        let projectURLUseCase = ProjectURLUseCaseDefault(provider: provider)
        let projectURLString = projectURLUseCase.resolve(url: rawProjectURLString, projectId: projectId)
        guard let projectURL = URL(string: projectURLString) else {
            throw ReleaseKitError.invalidProjectURL(projectURLString)
        }
        guard let apiURL = gitlabAPIURLUseCase.getAPIURL() else {
            throw ReleaseKitError.apiURLNotFound()
        }

        return ReleaseConfiguration(
            projectId: projectId,
            projectURL: projectURL,
            accessToken: accessToken,
            apiURL: apiURL,
            repositoryProvider: provider
        )
    }

    private static func loadManifest(
        currentDirectory: AbsolutePath?,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) -> Manifest {
        guard let manifestPath = currentDirectory?.appending(component: Manifest.fileName) else {
            return Manifest(
                version: 1,
                content: .default
            )
        }

        if verbose, fileManager.fileExists(atPath: manifestPath.pathString) {
            print("\(Manifest.fileName) file found")
        }
        return (try? Manifest.load(from: manifestPath.pathString)) ?? Manifest(
            version: 1,
            content: .default
        )
    }

    private static func buildRepositoryAutodetection(
        configuration: ReleaseConfiguration,
        outputFormatter: any Printer,
        verbose: Bool
    ) throws -> ReleasesRepository {
        let projectIDUseCase = ProjectIDUseCaseDefault(
            projectID: configuration.projectId,
            environmentProjectID: configuration.projectId
        )

        switch configuration.repositoryProvider {
        case .gitlab:
            return try buildRepositoryGitlab(
                configuration: configuration,
                outputFormatter: outputFormatter,
                projectIDUseCase: projectIDUseCase,
                verbose: verbose
            )
        case .github:
            return try buildRepositoryGithub(
                configuration: configuration,
                outputFormatter: outputFormatter,
                projectIDUseCase: projectIDUseCase,
                verbose: verbose
            )
        }
    }

    private static func buildRepositoryGitlab(
        configuration: ReleaseConfiguration,
        outputFormatter: any Printer,
        projectIDUseCase: any ProjectIDUseCase,
        verbose: Bool
    ) throws -> ReleasesRepository {
        let networkProvider = Self.buildNetworkClient(
            accessToken: configuration.accessToken,
            formatter: outputFormatter,
            verbose: verbose
        )

        guard let projectID = projectIDUseCase.getProjectID() else {
            throw ReleaseKitError.projectIdNotFound()
        }
        guard let projectIDInteger = Int(projectID) else {
            throw ReleaseKitError.cantConvertProjectID(projectID)
        }

        var url = configuration.apiURL

        if !configuration.apiURL.absoluteString.contains("api") {
            url = url.appendingPathComponent("/api/v4")
        }

        return ReleasesRepositoryFactory.makeGitlab(
            baseURL: url.absoluteString,
            projectID: projectIDInteger,
            networkProvider: networkProvider
        )
    }

    private static func buildRepositoryGithub(
        configuration: ReleaseConfiguration,
        outputFormatter: any Printer,
        projectIDUseCase: any ProjectIDUseCase,
        envionement: any GitProviderNetwork.EnvironmentVariables = .github,
        verbose: Bool
    ) throws -> ReleasesRepository {
        let networkProvider = Self.buildNetworkClient(
            accessToken: configuration.accessToken,
            formatter: outputFormatter,
            verbose: verbose,
            provider: .github
        )

        guard let projectID = projectIDUseCase.getProjectID() else {
            throw ReleaseKitError.projectIdNotFound()
        }

        let split = projectID.split(separator: "/", maxSplits: 1)

        guard split.count == 2 else {
            throw ReleaseKitError.projectIdCantBeSplit()
        }

        return ReleasesRepositoryFactory.makeGithub(
            baseURL: configuration.apiURL.absoluteString,
            owner: String(split[0]),
            repo: String(split[1]),
            networkProvider: networkProvider
        )
    }

    private static func buildNetworkClient(
        accessToken: String,
        formatter: any Printer,
        verbose: Bool = false,
        provider: GitProvider = .gitlab
    ) -> NetworkProvider {
        var interceptors: [Interceptor] = []
        if verbose {
            interceptors.append(
                InterceptorFactory.interceptorLogger { value in
                    formatter.print(value)
                }
            )
        }
        var modifiers: [RequestModifier] = []
        switch provider {
        case .gitlab:
            modifiers.append(
                RequestModifierFactory.header(
                    forHttpHeaderKey: "PRIVATE-TOKEN",
                    value: accessToken
                )
            )
        case .github:
            modifiers.append(
                RequestModifierFactory.bearerToken(token: accessToken)
            )
            modifiers.append(
                RequestModifierFactory.header(
                    forHttpHeaderKey: "Accept",
                    value: "application/vnd.github+json"
                )
            )
        }
        let networkService = URLSession.shared
        return NetworkProviderFactory.create(
            networkService: networkService,
            modifiers: modifiers,
            interceptors: interceptors
        )
    }
}
