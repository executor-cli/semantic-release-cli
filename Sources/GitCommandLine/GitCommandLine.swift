import CommandLineKitCompat
import ExecutorCore

/// An enum responsible for executing Git command-line operations.
public enum GitCommandLineRunner: Sendable {
    /// Compares two branches and returns the file changes between them.
    ///
    /// Unspecified branches are resolved via ``GitBranchResolver`` — CI environment
    /// variables first, then the local git CLI — so it works both in MR/PR pipelines
    /// and locally. By default it compares the current/source branch against the
    /// MR/PR target branch (falling back to the default branch, then `main`).
    ///
    /// - Parameters:
    ///   - source: Explicit source branch; when `nil`, the current branch is resolved.
    ///   - target: Explicit target branch; when `nil`, the MR/PR target branch is resolved.
    ///   - currentDirectory: An optional directory path where the Git command should be executed.
    ///   - verbose: A boolean flag indicating whether verbose output should be enabled.
    /// - Returns: A ``GitBranchComparison`` describing added/modified/deleted/renamed files.
    /// - Throws: An error if the Git command execution fails.
    public static func compareBranches(
        source: String? = nil,
        target: String? = nil,
        fetchTarget: Bool = false,
        currentDirectory: AbsolutePath? = nil,
        verbose: Bool = false
    ) throws -> GitBranchComparison {
        let executable = GitCommandLine.Factory.buildGitExecutable()
        let resolver = GitCommandLine.Factory.buildGitBranchResolver(executor: executable)
        let resolvedSource = source ?? resolver.currentBranch(
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        let resolvedTarget = target ?? resolver.targetBranch(
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        // Shallow CI clones check out only the source branch, so the target may be absent.
        // Optionally fetch it into `origin/<target>` so the diff can resolve it.
        if fetchTarget {
            fetchBranchFromOrigin(
                resolvedTarget,
                executable: executable,
                currentDirectory: currentDirectory,
                verbose: verbose
            )
        }

        let service = GitCommandLine.Factory.buildGitBranchComparisonService(executor: executable)
        return try service.compare(
            source: resolvedSource,
            target: resolvedTarget,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }

    /// Fetches `branch` from `origin` into `refs/remotes/origin/<branch>` so a later diff can
    /// resolve it. Best-effort: a failed fetch (offline, no remote) is ignored and the diff
    /// surfaces its own error.
    private static func fetchBranchFromOrigin(
        _ branch: String,
        executable: any GitCommandExecutable,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) {
        let name = branch.hasPrefix("origin/") ? String(branch.dropFirst("origin/".count)) : branch
        _ = try? executable.execute(
            ["fetch", "--no-tags", "origin", "+refs/heads/\(name):refs/remotes/origin/\(name)"],
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }

    /// Retrieves the title of the last commit from the Git log.
    ///
    /// - Parameters:
    ///   - currentDirectory: An optional directory path where the Git command should be executed.
    ///   - verbose: A boolean flag indicating whether verbose output should be enabled.
    /// - Returns: A `String` containing the last commit message title.
    /// - Throws: An error if the Git command execution fails.
    public static func lastCommitTitle(
        currentDirectory: AbsolutePath?,
        verbose: Bool = false
    ) throws -> String {
        let executable = GitCommandLine.Factory.buildGitExecutable()
        let arguments = [
            "log",
            "-1",
            "--format=%s"
        ]
        let gitCommandResult = try executable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(gitCommandResult)
        }
        return gitCommandResult
    }
}

/// Provides Git command-line functionality and factory methods
public enum GitCommandLine {
    /// Factory for creating Git-related service instances
    public enum Factory {
        /// Creates a default Git command executable
        /// - Returns: A Git command executable instance
        public static func buildGitExecutable() -> any GitCommandExecutable {
            GitCommandExecutableDefault()
        }

        /// Creates a Git command executable that uses ZSH shell
        /// - Returns: A Git command executable instance configured for ZSH
        public static func buildGitExecutableZSH() -> any GitCommandExecutable {
            GitCommandExecutableZSH()
        }

        /// Creates a Git commit use case instance
        /// - Returns: A Git commit use case instance
        public static func buildGitCommitUseCase() -> any GitCommitUseCase {
            GitCommitUseCaseDefault()
        }

        /// Creates a Git command service with the specified executor
        /// - Parameter executor: The Git command executable to use
        /// - Returns: A Git command service instance
        public static func buildGitService(executor: any GitCommandExecutable) -> any GitCommandService {
            GitCommandServiceDefault(
                gitCommandExecutable: executor,
                gitCommitUseCase: buildGitCommitUseCase()
            )
        }

        /// Creates a use case that parses `git diff --name-status` lines.
        /// - Returns: A branch-comparison use case instance.
        public static func buildGitBranchComparisonUseCase() -> any GitBranchComparisonUseCase {
            GitBranchComparisonUseCaseDefault()
        }

        /// Creates a service that compares two branches and lists changed files.
        /// - Parameter executor: The Git command executable to use.
        /// - Returns: A branch-comparison service instance.
        public static func buildGitBranchComparisonService(
            executor: any GitCommandExecutable
        ) -> any GitBranchComparisonService {
            GitBranchComparisonServiceDefault(
                gitCommandExecutable: executor,
                gitBranchComparisonUseCase: buildGitBranchComparisonUseCase()
            )
        }

        /// Creates a branch resolver that reads CI environment variables and falls
        /// back to the local git CLI.
        /// - Parameter executor: The Git command executable used for the git fallback.
        /// - Returns: A branch resolver instance.
        public static func buildGitBranchResolver(executor: any GitCommandExecutable)
            -> any GitBranchResolver {
            GitBranchResolverDefault(
                environment: makeEnvironmentVariables(),
                gitCommandExecutable: executor
            )
        }

        /// Builds a Git setup service appropriate for the current environment.
        /// - Parameters:
        ///   - printer: The printer to use for output.
        ///   - executor: The Git command executable.
        /// - Returns: A Git setup service that configures Git for CI or local environments.
        public static func buildGitSetupService(
            printer: any Printer,
            executor: any GitCommandExecutable
        ) -> any GitCommandSetupService {
            GitCommandSetupServiceDefault(
                printer: printer,
                gitCommandExecutable: executor,
                environmentVariables: makeEnvironmentVariables()
            )
        }
    }
}
