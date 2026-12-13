import CascadeKit

struct GitExecutableKey: DependencyKey {
    static let liveValue: any GitCommandExecutable = GitCommandExecutableDefault()
}

struct GitCommitUseCaseKey: DependencyKey {
    static let liveValue: any GitCommitUseCase = GitCommitUseCaseDefault()
}

struct GitServiceKey: DependencyKey {
    static let liveValue: any GitCommandService = GitCommandServiceDefault()
}

struct GitBranchComparisonUseCaseKey: DependencyKey {
    static let liveValue: any GitBranchComparisonUseCase = GitBranchComparisonUseCaseDefault()
}

struct GitBranchComparisonServiceKey: DependencyKey {
    static let liveValue: any GitBranchComparisonService = GitBranchComparisonServiceDefault()
}

struct GitBranchResolverKey: DependencyKey {
    static let liveValue: any GitBranchResolver = GitBranchResolverDefault()
}

struct GitSetupServiceKey: DependencyKey {
    static let liveValue: any GitCommandSetupService = GitCommandSetupServiceDefault()
}

struct EnvironmentVariablesGitCommandKey: DependencyKey {
    static let liveValue: any EnvironmentVariablesGitCommand = GitCommandLine.Factory
        .makeEnvironmentVariables()
}

extension DependencyValues {
    /// The executable that runs `git` commands.
    public var gitExecutable: any GitCommandExecutable {
        get { self[GitExecutableKey.self] }
        set { self[GitExecutableKey.self] = newValue }
    }

    var gitCommitUseCase: any GitCommitUseCase {
        get { self[GitCommitUseCaseKey.self] }
        set { self[GitCommitUseCaseKey.self] = newValue }
    }

    /// The service that reads tags and commits and commits and pushes changes.
    public var gitService: any GitCommandService {
        get { self[GitServiceKey.self] }
        set { self[GitServiceKey.self] = newValue }
    }

    var gitBranchComparisonUseCase: any GitBranchComparisonUseCase {
        get { self[GitBranchComparisonUseCaseKey.self] }
        set { self[GitBranchComparisonUseCaseKey.self] = newValue }
    }

    /// The service that lists the files changed between two branches.
    public var gitBranchComparisonService: any GitBranchComparisonService {
        get { self[GitBranchComparisonServiceKey.self] }
        set { self[GitBranchComparisonServiceKey.self] = newValue }
    }

    /// The resolver for the current, default and target branches.
    public var gitBranchResolver: any GitBranchResolver {
        get { self[GitBranchResolverKey.self] }
        set { self[GitBranchResolverKey.self] = newValue }
    }

    /// The service that configures the git remote and author before a push.
    public var gitSetupService: any GitCommandSetupService {
        get { self[GitSetupServiceKey.self] }
        set { self[GitSetupServiceKey.self] = newValue }
    }

    /// The CI environment variables of the detected git provider.
    public var environmentVariablesGitCommand: any EnvironmentVariablesGitCommand {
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
        values.gitCommitUseCase = GitCommitUseCaseKey.liveValue
        values.gitService = GitServiceKey.liveValue
        values.gitBranchComparisonUseCase = GitBranchComparisonUseCaseKey.liveValue
        values.gitBranchComparisonService = GitBranchComparisonServiceKey.liveValue
        values.gitBranchResolver = GitBranchResolverKey.liveValue
        values.gitSetupService = GitSetupServiceKey.liveValue
        values.environmentVariablesGitCommand = EnvironmentVariablesGitCommandKey.liveValue
    }
}
