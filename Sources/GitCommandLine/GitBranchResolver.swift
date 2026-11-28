import ExecutorCore
import Foundation

/// Resolves the branches used for a comparison, preferring CI environment variables
/// and falling back to the local git CLI when a variable is absent (so it works
/// outside CI). Branch resolution never throws — a failing git call degrades to the
/// next fallback.
public protocol GitBranchResolver: Sendable {
    func currentBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String
    func defaultBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String
    func targetBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String
}

struct GitBranchResolverDefault: GitBranchResolver {
    private let environment: any EnvironmentVariablesGitCommand
    private let gitCommandExecutable: any GitCommandExecutable

    init(
        environment: any EnvironmentVariablesGitCommand,
        gitCommandExecutable: any GitCommandExecutable
    ) {
        self.environment = environment
        self.gitCommandExecutable = gitCommandExecutable
    }

    func currentBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String {
        if let branch = environment.currentBranch, !branch.isEmpty {
            return branch
        }
        return gitCurrentBranch(currentDirectory: currentDirectory, verbose: verbose) ?? "HEAD"
    }

    func defaultBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String {
        if let branch = environment.defaultBranch, !branch.isEmpty {
            return branch
        }
        return gitDefaultBranch(currentDirectory: currentDirectory, verbose: verbose) ?? "main"
    }

    func targetBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String {
        if let branch = environment.targetBranch, !branch.isEmpty {
            return branch
        }
        return defaultBranch(currentDirectory: currentDirectory, verbose: verbose)
    }

    // MARK: - git CLI fallbacks

    private func gitCurrentBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String? {
        let value = try? gitCommandExecutable.execute(
            ["rev-parse", "--abbrev-ref", "HEAD"],
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        return value.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .flatMap { $0.isEmpty ? nil : $0 }
    }

    private func gitDefaultBranch(currentDirectory: AbsolutePath?, verbose: Bool) -> String? {
        guard let value = try? gitCommandExecutable.execute(
            ["rev-parse", "--abbrev-ref", "origin/HEAD"],
            currentDirectory: currentDirectory,
            verbose: verbose
        ) else {
            return nil
        }

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Strip the remote prefix: "origin/main" -> "main".
        if let slash = trimmed.firstIndex(of: "/") {
            return String(trimmed[trimmed.index(after: slash)...])
        }
        return trimmed
    }
}
