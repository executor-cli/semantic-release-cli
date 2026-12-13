import CommandLineKit

/// Runs a command line tool and returns its stdout as a string.
public protocol CommandLineService: Sendable {
    func run(_ path: String, arguments: [String], verbose: Bool) throws -> String
    func runZsh(_ arguments: [String], verbose: Bool) throws -> String
}

struct CommandLineServiceDefault: CommandLineService {
    func run(_ path: String, arguments: [String], verbose: Bool) throws -> String {
        try CommandRunner.run(
            path,
            argumentHandler: CommandArgumentHandlerArray(arguments: arguments),
            outputHandler: CommandOutputHandlerString(),
            verbose: verbose
        )
    }

    func runZsh(_ arguments: [String], verbose: Bool) throws -> String {
        try CommandRunner.runZsh(
            CommandArgumentHandlerArray(arguments: arguments),
            outputHandler: CommandOutputHandlerString(),
            verbose: verbose
        )
    }
}
