import CascadeKit
import ExecutorCore
import GitProviderNetwork
import GitProviderNetworkDetection

struct GitExecutableKey: DependencyKey {
    static let liveValue: @Sendable () -> any GitCommandExecutable = { GitCommandExecutableDefault() }
}

struct GitExecutableZSHKey: DependencyKey {
    static let liveValue: @Sendable () -> any GitCommandExecutable = { GitCommandExecutableZSH() }
}

/// The cascade-kit key that builds the ``GitCommitUseCase``.
public struct GitCommitUseCaseKey: DependencyKey {
    /// Builds a ``GitCommitUseCaseDefault``.
    public static let liveValue: @Sendable () -> any GitCommitUseCase = { GitCommitUseCaseDefault() }
}

struct GitServiceKey: DependencyKey {
    static let liveValue: @Sendable (any GitCommandExecutable) -> any GitCommandService = {
        GitCommandServiceDefault(
            gitCommandExecutable: $0,
            gitCommitUseCase: GitCommandLine.Factory.buildGitCommitUseCase()
        )
    }
}

/// The cascade-kit key that builds the ``GitBranchComparisonUseCase``.
public struct GitBranchComparisonUseCaseKey: DependencyKey {
    /// Builds a ``GitBranchComparisonUseCaseDefault``.
    public static let liveValue: @Sendable () -> any GitBranchComparisonUseCase = {
        GitBranchComparisonUseCaseDefault()
    }
}

struct GitBranchComparisonServiceKey: DependencyKey {
    static let liveValue: @Sendable (any GitCommandExecutable) -> any GitBranchComparisonService = {
        GitBranchComparisonServiceDefault(
            gitCommandExecutable: $0,
            gitBranchComparisonUseCase: GitCommandLine.Factory.buildGitBranchComparisonUseCase()
        )
    }
}

struct GitBranchResolverKey: DependencyKey {
    static let liveValue: @Sendable (any GitCommandExecutable) -> any GitBranchResolver = {
        GitBranchResolverDefault(
            environment: GitCommandLine.Factory.makeEnvironmentVariables(),
            gitCommandExecutable: $0
        )
    }
}

struct GitSetupServiceKey: DependencyKey {
    static let liveValue: @Sendable (any Printer, any GitCommandExecutable) -> any GitCommandSetupService = {
        GitCommandSetupServiceDefault(
            printer: $0,
            gitCommandExecutable: $1,
            environmentVariables: GitCommandLine.Factory.makeEnvironmentVariables()
        )
    }
}

struct EnvironmentVariablesGitCommandKey: DependencyKey {
    static let liveValue: @Sendable (GitProvider, any ProcessInfoProvider)
        -> any EnvironmentVariablesGitCommand = {
            provider, processInfoProvider in
            switch provider {
            case .github:
                EnvironmentVariablesGitCommandGithub(
                    envionement: EnvironmentVariablesFactory
                        .makeGithub(processInfoProvider: processInfoProvider)
                )
            case .gitlab:
                EnvironmentVariablesGitCommandGitlab(
                    envionement: EnvironmentVariablesFactory
                        .makeGitlab(processInfoProvider: processInfoProvider)
                )
            }
        }
}

extension DependencyValues {
    var gitExecutable: @Sendable () -> any GitCommandExecutable {
        get { self[GitExecutableKey.self] }
        set { self[GitExecutableKey.self] = newValue }
    }

    var gitExecutableZSH: @Sendable () -> any GitCommandExecutable {
        get { self[GitExecutableZSHKey.self] }
        set { self[GitExecutableZSHKey.self] = newValue }
    }

    /// Builds the ``GitCommitUseCase`` returned by `GitCommandLine.Factory.buildGitCommitUseCase()`.
    public var gitCommitUseCase: @Sendable () -> any GitCommitUseCase {
        get { self[GitCommitUseCaseKey.self] }
        set { self[GitCommitUseCaseKey.self] = newValue }
    }

    var gitService: @Sendable (any GitCommandExecutable) -> any GitCommandService {
        get { self[GitServiceKey.self] }
        set { self[GitServiceKey.self] = newValue }
    }

    /// Builds the ``GitBranchComparisonUseCase`` returned by
    /// `GitCommandLine.Factory.buildGitBranchComparisonUseCase()`.
    public var gitBranchComparisonUseCase: @Sendable () -> any GitBranchComparisonUseCase {
        get { self[GitBranchComparisonUseCaseKey.self] }
        set { self[GitBranchComparisonUseCaseKey.self] = newValue }
    }

    var gitBranchComparisonService: @Sendable (any GitCommandExecutable) -> any GitBranchComparisonService {
        get { self[GitBranchComparisonServiceKey.self] }
        set { self[GitBranchComparisonServiceKey.self] = newValue }
    }

    var gitBranchResolver: @Sendable (any GitCommandExecutable) -> any GitBranchResolver {
        get { self[GitBranchResolverKey.self] }
        set { self[GitBranchResolverKey.self] = newValue }
    }

    var gitSetupService: @Sendable (any Printer, any GitCommandExecutable) -> any GitCommandSetupService {
        get { self[GitSetupServiceKey.self] }
        set { self[GitSetupServiceKey.self] = newValue }
    }

    var environmentVariablesGitCommand: @Sendable (GitProvider, any ProcessInfoProvider)
        -> any EnvironmentVariablesGitCommand {
        get { self[EnvironmentVariablesGitCommandKey.self] }
        set { self[EnvironmentVariablesGitCommandKey.self] = newValue }
    }
}

/// Registers the `GitCommandLine` services in cascade-kit.
public enum GitCommandLinePlugin {
    /// Writes every `GitCommandLine` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.gitExecutable = GitExecutableKey.liveValue
        values.gitExecutableZSH = GitExecutableZSHKey.liveValue
        values.gitCommitUseCase = GitCommitUseCaseKey.liveValue
        values.gitService = GitServiceKey.liveValue
        values.gitBranchComparisonUseCase = GitBranchComparisonUseCaseKey.liveValue
        values.gitBranchComparisonService = GitBranchComparisonServiceKey.liveValue
        values.gitBranchResolver = GitBranchResolverKey.liveValue
        values.gitSetupService = GitSetupServiceKey.liveValue
        values.environmentVariablesGitCommand = EnvironmentVariablesGitCommandKey.liveValue
    }
}
