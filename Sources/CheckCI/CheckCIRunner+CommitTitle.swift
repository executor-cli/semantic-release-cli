import CascadeKit
import CommandLineKitCompat
import FileSystemKit
import Foundation
import GitCommandLine

/// A namespace containing components for commit title validation.
public enum CommitTitle: Sendable {
    /// A protocol defining a service capable of retrieving the last Git commit title.
    public protocol Services: Sendable {
        func lastCommitTitle(
            currentDirectory: AbsolutePath?,
            verbose: Bool
        ) throws -> String
    }
}

struct CommitTitleServiceDefault: CommitTitle.Services, Sendable {
    func lastCommitTitle(currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        try GitCommandLineRunner.lastCommitTitle(currentDirectory: currentDirectory, verbose: verbose)
    }
}

extension CheckCIRunner {
    /// Validates the latest Git commit message against the conventional commit format.
    ///
    /// This method fetches the most recent Git commit title and ensures it matches the conventional commit
    /// format
    /// using a predefined regular expression. It supports enhanced logging through a customizable formatter
    /// and
    /// supports injecting a service for retrieving the commit title, making it flexible and testable.
    ///
    /// The allowed types include: `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`,
    /// `revert`, `style`, and `test`.
    /// An optional emoji at the start of the commit message is also supported.
    ///
    /// - Parameters:
    ///   - currentDirectory: The directory from which to run the Git command. If `nil`, the current working
    /// directory is used.
    ///   - verbose: Enables verbose output of matched groups and error information if `true`. Defaults to
    /// `false`.
    ///
    /// - Throws:
    ///   - `CheckCIRunnerError.notRespectGitCommitConvention` if the commit title doesn't follow the expected
    /// format.
    ///   - `CheckCIRunnerError.service` if an unexpected error occurs while fetching the commit title.
    public static func checkCommitTitle(
        currentDirectory: AbsolutePath?,
        verbose: Bool = false
    ) throws {
        @Dependency(\.commitTitleService) var service
        @Dependency(\.checkCIFormatter) var formatter
        let regex = try Regex(
            "^(?<emoji>[\\p{Emoji}\\uFE0F\\u200D]+\\s*)?(?<type>build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(?<scope>\\([\\w\\d-]*\\)?((?=:\\s)|(?=!:\\s)))?(?<breaking>!)?(?<subject>:\\s.*)?|^(?<merge>Merge [\\w\\d\\h\\-$?]*)|^(?<initial>Initial commit)"
        )

        do {
            let commitTitle = try service.lastCommitTitle(
                currentDirectory: currentDirectory,
                verbose: verbose
            )

            guard let result = try regex.wholeMatch(in: commitTitle) else {
                throw CheckCIRunnerError.notRespectGitCommitConvention
            }

            if verbose {
                result.output.compactMap { $0 }.forEach { element in
                    let value = element.value ?? "no-value"
                    if let name = element.name {
                        formatter.info(message: "name: [\(name): \(value)]")
                    } else {
                        formatter.info(message: "value: [\(value)]")
                    }
                }
            }
            formatter.success(message: "Valid commit title")
        } catch {
            switch error {
            case is CheckCIRunnerError:
                if verbose {
                    formatter.error(message: "No valid commit title found")
                }
                throw error
            default:
                if verbose {
                    formatter.info(message: "error: [\(error.localizedDescription)]")
                    formatter.error(message: "invalid commit title")
                }
                throw CheckCIRunnerError.service
            }
        }
    }
}
