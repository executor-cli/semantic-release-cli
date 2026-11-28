import CommandLineKitCompat
import ExecutorCore
import Foundation

public protocol GitBranchComparisonService: Sendable {
    /// Compares two branches and returns the file changes between them.
    ///
    /// Uses a direct, tip-to-tip diff: `git diff --name-status -M <target>..<source>`.
    ///
    /// - Parameters:
    ///   - source: The branch whose changes are described (e.g. the MR/PR source branch).
    ///   - target: The branch compared against (e.g. the MR/PR target branch).
    ///   - currentDirectory: Optional working directory for the git command.
    ///   - verbose: Whether to print verbose output.
    func compare(
        source: String,
        target: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> GitBranchComparison
}

struct GitBranchComparisonServiceDefault: GitBranchComparisonService {
    private let gitCommandExecutable: any GitCommandExecutable
    private let gitBranchComparisonUseCase: any GitBranchComparisonUseCase

    init(
        gitCommandExecutable: any GitCommandExecutable,
        gitBranchComparisonUseCase: any GitBranchComparisonUseCase
    ) {
        self.gitCommandExecutable = gitCommandExecutable
        self.gitBranchComparisonUseCase = gitBranchComparisonUseCase
    }

    func compare(
        source: String,
        target: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> GitBranchComparison {
        // CI clones often check out only the source branch (frequently as a *detached HEAD*, so the
        // source branch name is not a local ref either), with the target present only as a remote
        // ref. Resolve each side to a revision that actually exists — `<ref>` → `origin/<ref>`, and
        // for the source `HEAD` as a last resort — so the diff does not fail with "unknown revision".
        let resolvedTarget = resolveRevision(
            target,
            fallbackToHead: false,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        let resolvedSource = resolveRevision(
            source,
            fallbackToHead: true,
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        let arguments = ["diff", "--name-status", "-M", "\(resolvedTarget)..\(resolvedSource)"]
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
        let changes = result
            .split(separator: "\n")
            .compactMap { try? gitBranchComparisonUseCase.extractFileChange(fromLine: String($0)) }
        // Keep the human-friendly branch names in the result, not the resolved refs.
        return GitBranchComparison(source: source, target: target, changes: changes)
    }

    /// Returns `ref` if it resolves to a commit; otherwise tries `origin/<ref>`; otherwise (when
    /// `fallbackToHead`) `HEAD`; otherwise `ref` (letting git surface the error).
    private func resolveRevision(
        _ ref: String,
        fallbackToHead: Bool,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) -> String {
        if revisionExists(ref, currentDirectory: currentDirectory, verbose: verbose) {
            return ref
        }
        if !ref.contains("/") {
            let remote = "origin/\(ref)"
            if revisionExists(remote, currentDirectory: currentDirectory, verbose: verbose) {
                return remote
            }
        }
        if fallbackToHead, revisionExists("HEAD", currentDirectory: currentDirectory, verbose: verbose) {
            return "HEAD"
        }
        return ref
    }

    private func revisionExists(_ ref: String, currentDirectory: AbsolutePath?, verbose: Bool) -> Bool {
        let output = try? gitCommandExecutable.execute(
            ["rev-parse", "--verify", "--quiet", "\(ref)^{commit}"],
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        guard let output else { return false }

        return !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
