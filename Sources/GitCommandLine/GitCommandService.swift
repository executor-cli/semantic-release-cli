import CommandLineKitCompat
import ExecutorCore

public protocol GitCommandService: Sendable {
    func getLastCommits(from tag: String?, currentDirectory: AbsolutePath?, verbose: Bool) throws
        -> [GitCommit]
    func getLastTag(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String?
    func getHEADRef(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String
    func add(paths: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws
    func commit(message: String, currentDirectory: AbsolutePath?, verbose: Bool) throws
    func push(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool,
        rebaseOnReject: Bool
    ) throws
}

extension GitCommandService {
    /// Pushes without any recovery: a rejected push fails immediately.
    public func push(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        try push(
            repository: repository,
            branch: branch,
            currentDirectory: currentDirectory,
            verbose: verbose,
            rebaseOnReject: false
        )
    }
}

struct GitCommandServiceDefault: GitCommandService {
    private let gitCommandExecutable: any GitCommandExecutable
    private let gitCommitUseCase: any GitCommitUseCase

    init(gitCommandExecutable: any GitCommandExecutable, gitCommitUseCase: any GitCommitUseCase) {
        self.gitCommandExecutable = gitCommandExecutable
        self.gitCommitUseCase = gitCommitUseCase
    }

    func getLastTag(
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String? {
        // --merged HEAD restricts output to tags reachable from HEAD, preventing tags
        // on other branches from being picked as the "last" tag on the current branch.
        let arguments = ["tag", "--sort=-creatordate", "--merged", "HEAD"]
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
        guard let tag = result.split(separator: "\n").first else {
            return nil
        }

        return String(tag)
    }

    func getLastCommits(
        from tag: String?,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> [GitCommit] {
        let range = tag.map { "\($0)..HEAD" } ?? "HEAD"
        let arguments = ["log", range, "--pretty=format:%s%x1f%H%x1f%h%x1f%ad%x1f%b%x1e", "--date=short"]
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            if result.isEmpty {
                print("No commits found")
            } else {
                print(result)
            }
        }
        return result.split(separator: "\u{1e}")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .compactMap { try? gitCommitUseCase.extractGitCommit(fromLine: $0) }
    }

    func getHEADRef(
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        let arguments = ["rev-parse", "HEAD"]
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
        return result
    }

    func add(paths: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws {
        let arguments = ["add", "--force", "--ignore-errors"] + paths
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
    }

    func commit(message: String, currentDirectory: AbsolutePath?, verbose: Bool) throws {
        let arguments = ["commit", "-m", message]
        let result = try gitCommandExecutable.execute(
            arguments,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
    }

    /// Pushes `HEAD` to `branch` on `repository`.
    ///
    /// The remote branch can move while the job runs (a merged request, a concurrent release job), which
    /// makes the push a non-fast-forward. With `rebaseOnReject` the local commits are rebased onto the
    /// freshly fetched remote tip and pushed once more; otherwise — and when that retry fails too — the
    /// rejection is reported as `GitCommandServiceError.pushRejectedNonFastForward`.
    func push(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool,
        rebaseOnReject: Bool
    ) throws {
        do {
            try runPush(
                repository: repository,
                branch: branch,
                currentDirectory: currentDirectory,
                verbose: verbose
            )
        } catch {
            guard let output = commandOutput(of: error), isNonFastForward(output) else {
                throw error
            }
            guard rebaseOnReject else {
                throw GitCommandServiceError.pushRejectedNonFastForward(branch: branch, gitOutput: output)
            }

            try rebaseOnRemoteBranch(
                repository: repository,
                branch: branch,
                currentDirectory: currentDirectory,
                verbose: verbose
            )

            do {
                try runPush(
                    repository: repository,
                    branch: branch,
                    currentDirectory: currentDirectory,
                    verbose: verbose
                )
            } catch {
                throw GitCommandServiceError.pushRejectedNonFastForward(
                    branch: branch,
                    gitOutput: commandOutput(of: error) ?? output
                )
            }
        }
    }

    private func runPush(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        let result = try gitCommandExecutable.execute(
            ["push", repository, "HEAD:\(branch)"],
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            print(result)
        }
    }

    /// Fetches the remote branch and rebases the local commits onto it. `setup` recreates the remote, so
    /// the remote-tracking ref has to be fetched here before anything can be rebased onto it.
    private func rebaseOnRemoteBranch(
        repository: String,
        branch: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        let remoteRef = "refs/remotes/\(repository)/\(branch)"

        _ = try gitCommandExecutable.execute(
            ["fetch", "--no-tags", repository, "+refs/heads/\(branch):\(remoteRef)"],
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        do {
            _ = try gitCommandExecutable.execute(
                ["rebase", "--autostash", remoteRef],
                currentDirectory: currentDirectory,
                verbose: verbose
            )
        } catch {
            _ = try? gitCommandExecutable.execute(
                ["rebase", "--abort"],
                currentDirectory: currentDirectory,
                verbose: verbose
            )
            throw GitCommandServiceError.rebaseOnRemoteBranchFailed(
                branch: branch,
                gitOutput: commandOutput(of: error) ?? "\(error)"
            )
        }
    }

    private func commandOutput(of error: any Error) -> String? {
        (error as? CommandError)?.failureOutput
    }

    // ponytail: git translates its own output; CI runs the C locale, so matching the English wording is
    // enough. Revisit if a runner ever ships a localized git.
    private func isNonFastForward(_ output: String) -> Bool {
        output.contains("[rejected]")
            && (output.contains("non-fast-forward") || output.contains("fetch first"))
    }
}
