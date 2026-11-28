import CommandLineKit
import Foundation

/// Synchronous entry points with the 0.2.x call shapes, running on the async 1.x engine.
///
/// Transitional: each call blocks its thread until the child exits. Callers are being moved to
/// `try await CommandRunner.run(_:)` module by module; delete this target once none is left.
extension CommandRunner {
    public static func runZsh<Output: CommandOutputHandler>(
        _ argumentHandler: any CommandArgumentHandler,
        outputHandler: Output,
        verbose: Bool = false
    ) throws -> Output.OutputType {
        try run(
            "/bin/zsh",
            argumentHandler: CommandArgumentHandlerArray(
                arguments: ["-c", argumentHandler.getArguments().joined(separator: " ")]
            ),
            outputHandler: outputHandler,
            verbose: verbose
        )
    }

    public static func runXcrun<Output: CommandOutputHandler>(
        _ argumentHandler: any CommandArgumentHandler,
        outputHandler: Output,
        verbose: Bool = false
    ) throws -> Output.OutputType {
        try run(
            "/usr/bin/xcrun",
            argumentHandler: argumentHandler,
            outputHandler: outputHandler,
            verbose: verbose
        )
    }

    public static func run<Output: CommandOutputHandler>(
        _ path: String,
        argumentHandler: any CommandArgumentHandler,
        outputHandler: Output,
        verbose: Bool = false
    ) throws -> Output.OutputType {
        if verbose {
            print("\(path) \(argumentHandler.debugDescription)")
        }

        let command = Command(path, arguments: argumentHandler.getArguments())
        let result = try blocking { try await CommandRunner.run(command) }
        return try outputHandler.handleOutput(result.stdout)
    }

    /// Streams to `outputHandler` / `errorHandler` while the command runs, then hands the whole stdout to
    /// `output` on success, or the whole stderr to `outputError` before rethrowing on failure.
    public static func execute(
        _ path: String,
        argumentHandler: any CommandArgumentHandler,
        output: any CommandShellDataHandler = CommandShellDataHandlerDefault(),
        outputError: (any CommandShellDataHandler)? = nil,
        outputHandler: (any CommandShellDataHandler)? = nil,
        errorHandler: (any CommandShellDataHandler)? = nil,
        environment: [String: String] = [:],
        verbose: Bool = false
    ) throws {
        let command = Command(path, arguments: argumentHandler.getArguments(), environment: environment)
        if verbose {
            print("execution command:")
            print(([path] + command.arguments).joined(separator: " "))
        }
        if !environment.isEmpty {
            print("Environments:")
            print(environment.keys.sorted().joined(separator: " "))
        }

        let result: CommandResult
        do {
            result = try blocking {
                try await CommandRunner.run(command, outputHandler: outputHandler, errorHandler: errorHandler)
            }
        } catch let error as CommandError {
            if let outputError, case let .nonZeroExit(failed) = error {
                try outputError.handle(failed.stderr)
                outputError.end()
            }
            throw error
        }

        try output.handle(result.stdout)
        output.end()
    }

    /// Blocks on a semaphore while a detached task drives the async engine. The engine drains the pipes on
    /// its own threads, so this only parks one cooperative thread when called from async code.
    private static func blocking<T: Sendable>(
        _ operation: @escaping @Sendable () async throws -> T
    ) throws -> T {
        let box = ResultBox<T>()
        let semaphore = DispatchSemaphore(value: 0)
        Task.detached {
            do {
                box.result = try await .success(operation())
            } catch {
                box.result = .failure(error)
            }
            semaphore.signal()
        }
        semaphore.wait()
        guard let result = box.result else {
            throw CommandError.outputHandling(reason: "blocking run finished without a result")
        }

        return try result.get()
    }
}

/// Written once by the task before `signal()`, read once after `wait()`: the semaphore orders the accesses.
private final class ResultBox<T: Sendable>: @unchecked Sendable {
    var result: Result<T, any Error>?
}
