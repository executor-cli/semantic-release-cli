import CascadeKit
import ExecutorCore
import Foundation
import GitCommandLine
import GitProviderNetwork
import GitProviderNetworkDetection

struct AccessTokenUseCaseKey: DependencyKey {
    static let liveValue: @Sendable (String?, String?) -> any AccessTokenUseCase = {
        AccessTokenUseCaseDefault(accessToken: $0, environmentAccessToken: $1)
    }
}

struct ProjectIDUseCaseKey: DependencyKey {
    static let liveValue: @Sendable (String?, String?) -> any ProjectIDUseCase = {
        ProjectIDUseCaseDefault(projectID: $0, environmentProjectID: $1)
    }
}

struct APIURLUseCaseKey: DependencyKey {
    static let liveValue: @Sendable (URL?, String?) -> any APIURLUseCase = {
        APIURLUseCaseDefault(apiURL: $0, environmentAPIValue: $1)
    }
}

struct ProjectURLUseCaseKey: DependencyKey {
    static let liveValue: @Sendable (GitProvider) -> any ProjectURLUseCase = {
        ProjectURLUseCaseDefault(provider: $0)
    }
}

struct ReleaseCommandExecutorKey: DependencyKey {
    static let liveValue: @Sendable (any Printer) -> any ReleaseCommandExecutor = {
        ReleaseCommandExecutorDefault(printer: $0)
    }
}

struct ReleaseAPIServiceKey: DependencyKey {
    static let liveValue: @Sendable (any Printer, any ReleasesRepository) -> any ReleaseAPIService = {
        ReleaseAPIServiceDefault(printer: $0, releasesRepository: $1)
    }
}

struct ReleaseRunnerDefaultKey: DependencyKey {
    static let liveValue: @Sendable (
        Manifest,
        any GitCommandService,
        any ChangeLogService,
        any ReleaseAPIService,
        any ReleaseChangeLocalService,
        any Printer,
        String
    ) -> any ReleaseRunner = {
        ReleaseRunnerDefault(
            manifest: $0,
            gitService: $1,
            changeLogService: $2,
            releaseAPIService: $3,
            releaseLocalService: $4,
            printer: $5,
            initialTag: $6
        )
    }
}

struct ReleaseRunnerDryRunKey: DependencyKey {
    static let liveValue: @Sendable (
        Manifest,
        any GitCommandService,
        any ChangeLogService,
        any SemanticVersionUseCase,
        any ChangeLogTitleUseCase,
        any Printer
    ) -> any ReleaseRunner = {
        ReleaseRunnerDryRun(
            manifest: $0,
            gitService: $1,
            changeLogService: $2,
            semanticVersionUseCase: $3,
            changeLogTitleUseCase: $4,
            printer: $5
        )
    }
}

struct SemanticVersionUseCaseKey: DependencyKey {
    static let liveValue: @Sendable () -> any SemanticVersionUseCase = { SemanticVersionUseCaseDefault() }
}

struct ChangeLogTitleUseCaseKey: DependencyKey {
    static let liveValue: @Sendable () -> any ChangeLogTitleUseCase = { ChangeLogTitleUseCaseDefault() }
}

struct ChangeLogAuthorizedUseCaseKey: DependencyKey {
    static let liveValue: @Sendable ()
        -> any ChangeLogAuthorizedUseCase = { ChangeLogAuthorizedUseCaseDefault() }
}

struct ChangeLogWriterKey: DependencyKey {
    static let liveValue: @Sendable () -> any ChangeLogWriter = {
        ChangeLogWriterDefault(fileManager: FileManager.default)
    }
}

struct ChangeLogServiceKey: DependencyKey {
    static let liveValue: @Sendable (
        any SemanticVersionUseCase,
        any MarkdownService.Writer,
        any ChangeLogAuthorizedUseCase
    ) -> any ChangeLogService = {
        ChangeLogServiceDefault(
            semanticVersionUseCase: $0,
            markdownWriter: $1,
            changeLogAuthorizedUseCase: $2
        )
    }
}

struct ChangeLogServiceWithURLKey: DependencyKey {
    static let liveValue: @Sendable (
        String,
        any SemanticVersionUseCase,
        any MarkdownService.Writer,
        any ChangeLogAuthorizedUseCase
    ) -> any ChangeLogService = {
        ChangeLogServiceWithURL(
            url: $0,
            semanticVersionUseCase: $1,
            markdownWriter: $2,
            changeLogAuthorizedUseCase: $3
        )
    }
}

struct ReleaseLocalServiceKey: DependencyKey {
    static let liveValue: @Sendable (
        any GitCommandService,
        any ReleaseCommandExecutor,
        any SemanticVersionUseCase,
        any ChangeLogWriter,
        any ChangeLogTitleUseCase,
        any Printer,
        any GitCommandSetupService
    ) -> any ReleaseChangeLocalService = {
        ReleaseLocalServiceDefault(
            gitService: $0,
            releaseCommandExecutor: $1,
            semanticVersionUseCase: $2,
            changeLogWriter: $3,
            changeLogTitleUseCase: $4,
            printer: $5,
            gitSetupService: $6
        )
    }
}

struct EnvironmentVariablesReleasesKey: DependencyKey {
    static let liveValue: @Sendable (GitProvider, any ProcessInfoProvider)
        -> any EnvironmentVariablesReleases = {
            provider, processInfoProvider in
            switch provider {
            case .github:
                EnvironmentVariablesReleasesGithub(
                    envionement: EnvironmentVariablesFactory
                        .makeGithub(processInfoProvider: processInfoProvider)
                )
            case .gitlab:
                EnvironmentVariablesReleasesGitlab(
                    envionement: EnvironmentVariablesFactory
                        .makeGitlab(processInfoProvider: processInfoProvider)
                )
            }
        }
}

extension DependencyValues {
    var accessTokenUseCase: @Sendable (String?, String?) -> any AccessTokenUseCase {
        get { self[AccessTokenUseCaseKey.self] }
        set { self[AccessTokenUseCaseKey.self] = newValue }
    }

    var projectIDUseCase: @Sendable (String?, String?) -> any ProjectIDUseCase {
        get { self[ProjectIDUseCaseKey.self] }
        set { self[ProjectIDUseCaseKey.self] = newValue }
    }

    var apiURLUseCase: @Sendable (URL?, String?) -> any APIURLUseCase {
        get { self[APIURLUseCaseKey.self] }
        set { self[APIURLUseCaseKey.self] = newValue }
    }

    var projectURLUseCase: @Sendable (GitProvider) -> any ProjectURLUseCase {
        get { self[ProjectURLUseCaseKey.self] }
        set { self[ProjectURLUseCaseKey.self] = newValue }
    }

    var releaseCommandExecutor: @Sendable (any Printer) -> any ReleaseCommandExecutor {
        get { self[ReleaseCommandExecutorKey.self] }
        set { self[ReleaseCommandExecutorKey.self] = newValue }
    }

    var releaseAPIService: @Sendable (any Printer, any ReleasesRepository) -> any ReleaseAPIService {
        get { self[ReleaseAPIServiceKey.self] }
        set { self[ReleaseAPIServiceKey.self] = newValue }
    }

    var releaseRunnerDefault: ReleaseRunnerDefaultKey.Value {
        get { self[ReleaseRunnerDefaultKey.self] }
        set { self[ReleaseRunnerDefaultKey.self] = newValue }
    }

    var releaseRunnerDryRun: ReleaseRunnerDryRunKey.Value {
        get { self[ReleaseRunnerDryRunKey.self] }
        set { self[ReleaseRunnerDryRunKey.self] = newValue }
    }

    var semanticVersionUseCase: @Sendable () -> any SemanticVersionUseCase {
        get { self[SemanticVersionUseCaseKey.self] }
        set { self[SemanticVersionUseCaseKey.self] = newValue }
    }

    var changeLogTitleUseCase: @Sendable () -> any ChangeLogTitleUseCase {
        get { self[ChangeLogTitleUseCaseKey.self] }
        set { self[ChangeLogTitleUseCaseKey.self] = newValue }
    }

    var changeLogAuthorizedUseCase: @Sendable () -> any ChangeLogAuthorizedUseCase {
        get { self[ChangeLogAuthorizedUseCaseKey.self] }
        set { self[ChangeLogAuthorizedUseCaseKey.self] = newValue }
    }

    var changeLogWriter: @Sendable () -> any ChangeLogWriter {
        get { self[ChangeLogWriterKey.self] }
        set { self[ChangeLogWriterKey.self] = newValue }
    }

    var changeLogService: ChangeLogServiceKey.Value {
        get { self[ChangeLogServiceKey.self] }
        set { self[ChangeLogServiceKey.self] = newValue }
    }

    var changeLogServiceWithURL: ChangeLogServiceWithURLKey.Value {
        get { self[ChangeLogServiceWithURLKey.self] }
        set { self[ChangeLogServiceWithURLKey.self] = newValue }
    }

    var releaseLocalService: ReleaseLocalServiceKey.Value {
        get { self[ReleaseLocalServiceKey.self] }
        set { self[ReleaseLocalServiceKey.self] = newValue }
    }

    var environmentVariablesReleases: @Sendable (GitProvider, any ProcessInfoProvider)
        -> any EnvironmentVariablesReleases {
        get { self[EnvironmentVariablesReleasesKey.self] }
        set { self[EnvironmentVariablesReleasesKey.self] = newValue }
    }
}

/// Registers the `ReleaseKit` services in cascade-kit.
public enum ReleaseKitPlugin {
    /// Writes every `ReleaseKit` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.accessTokenUseCase = AccessTokenUseCaseKey.liveValue
        values.projectIDUseCase = ProjectIDUseCaseKey.liveValue
        values.apiURLUseCase = APIURLUseCaseKey.liveValue
        values.projectURLUseCase = ProjectURLUseCaseKey.liveValue
        values.releaseCommandExecutor = ReleaseCommandExecutorKey.liveValue
        values.releaseAPIService = ReleaseAPIServiceKey.liveValue
        values.releaseRunnerDefault = ReleaseRunnerDefaultKey.liveValue
        values.releaseRunnerDryRun = ReleaseRunnerDryRunKey.liveValue
        values.semanticVersionUseCase = SemanticVersionUseCaseKey.liveValue
        values.changeLogTitleUseCase = ChangeLogTitleUseCaseKey.liveValue
        values.changeLogAuthorizedUseCase = ChangeLogAuthorizedUseCaseKey.liveValue
        values.changeLogWriter = ChangeLogWriterKey.liveValue
        values.changeLogService = ChangeLogServiceKey.liveValue
        values.changeLogServiceWithURL = ChangeLogServiceWithURLKey.liveValue
        values.releaseLocalService = ReleaseLocalServiceKey.liveValue
        values.environmentVariablesReleases = EnvironmentVariablesReleasesKey.liveValue
    }
}
