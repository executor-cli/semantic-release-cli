import CascadeKit
import CommandLineKitCompat
import FileSystemKit
import Foundation

public protocol GitCommandExecutable: Sendable {
    func execute(
        _ arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String
}

extension GitCommandExecutable {
    func config(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        try execute(
            ["config"] + options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }

    func remoteAdd(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        try execute(
            ["remote", "add"] + options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }

    func remoteDelete(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        try execute(
            ["remote", "rm"] + options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }
}

public enum GitCommandExecutableError: Error {
    case notFoundGitBinary
}

struct GitCommandExecutableDefault: GitCommandExecutable {
    private let fileManager: FileManager
    @Dependency(\.commandLineService) private var commandLineService

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func execute(
        _ arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        var gitCommands: [String] = []

        if let currentDirectory {
            gitCommands.append(contentsOf: ["-C", currentDirectory.path.path()])
        }

        gitCommands.append(contentsOf: arguments)

        guard let path = fileManager.pathForCLI(withName: "git") else {
            throw GitCommandExecutableError.notFoundGitBinary
        }

        return try commandLineService.run(path, arguments: gitCommands, verbose: verbose)
    }
}

struct GitCommandExecutableZSH: GitCommandExecutable {
    @Dependency(\.commandLineService) private var commandLineService

    func execute(
        _ arguments: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws -> String {
        var gitCommands = ["git"]

        if let currentDirectory {
            gitCommands.append(contentsOf: ["-C", currentDirectory.path.path()])
        }

        gitCommands.append(contentsOf: arguments)

        return try commandLineService.runZsh(gitCommands, verbose: verbose)
    }
}
