import CommandLineKitCompat
import ExecutorCore
import Foundation

public protocol ReleaseCommandExecutor: Sendable {
    /// Runs a release hook.
    ///
    /// - Parameters:
    ///   - script: A shell command line, executed by `zsh` when it is installed and by `sh` otherwise.
    ///   - currentDirectory: The directory the command runs in — the project being released, so hooks
    /// written with relative paths (`./bumpversion.sh`, `sed … README.md`) resolve against that project
    /// instead of the caller's working directory. `nil` keeps the current working directory.
    ///   - verbose: Print the command output.
    /// - Returns: What the command wrote to stdout.
    /// - Throws: `ReleaseKitError.shellBinaryNotFound` when neither shell is available, or `CommandError`
    /// carrying the command output when the script exits with a non-zero status.
    func execute(
        script: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String
}

struct ReleaseCommandExecutorDefault: ReleaseCommandExecutor {
    private let fileManager: FileManagerProtocol
    private let printer: any Printer

    init(
        fileManager: FileManagerProtocol = FileManager.default,
        printer: any Printer
    ) {
        self.fileManager = fileManager
        self.printer = printer
    }

    func execute(
        script: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        let path = fileManager.pathForCLI(withName: "zsh") ?? fileManager.pathForCLI(withName: "sh")

        guard let path else {
            if verbose {
                printer.print("Not found path for zsh or sh")
            }
            throw ReleaseKitError.shellBinaryNotFound()
        }

        // CommandLineKit cannot set a working directory on the spawned process, so the shell changes
        // into it — the equivalent of `git -C <dir>` used by GitCommandExecutable.
        let command = currentDirectory
            .map { "cd \(shellQuoted($0.pathString)) && \(script)" } ?? script

        let arguments = CommandArgumentHandlerArray(arguments: ["-c", command])

        let commandResult = try CommandRunner.run(
            path,
            argumentHandler: arguments,
            outputHandler: CommandOutputHandlerString(),
            verbose: verbose
        )
        if verbose {
            printer.print(commandResult)
        }
        return commandResult
    }

    /// Single-quotes a path so spaces and shell metacharacters stay literal; an embedded quote is closed,
    /// escaped and reopened (`'\''`), which no shell can break out of.
    private func shellQuoted(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
