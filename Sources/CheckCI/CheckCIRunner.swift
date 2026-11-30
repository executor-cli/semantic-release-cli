import CommandLineKitCompat
import ExecutorCore
import Foundation
import GitCommandLine

/// An enumeration representing errors that can occur while checking CI-related tasks.
public enum CheckCIRunnerError: Error, Equatable, Sendable {
    /// Error case when a commit title does not respect the Git commit message convention.
    /// - Parameter message: A `String` describing the invalid commit message.
    case notRespectGitCommitConvention

    case notFoundCiMergeRequestTitle

    case service
}

/// A utility responsible for checking CI compliance, such as verifying commit message conventions.
public enum CheckCIRunner: Sendable {
    static let titlePattern =
        "^(?<emoji>[\\p{Emoji}\\uFE0F\\u200D]+\\s*)?(?<type>build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(?<scope>\\([\\w\\d-]*\\)?((?=:\\s)|(?=!:\\s)))?(?<breaking>!)?(?<subject>:\\s.+)|^(?<merge>Merge .+)|^(?<revert>Revert \".+\")|^(?<initial>Initial commit)"

    /// A protocol defining formatting methods for different message types.
    public protocol Formatter {
        /// Displays an informational message.
        ///
        /// - Parameter message: The informational message to be logged.
        func info(message: String)

        /// Displays an error message.
        ///
        /// - Parameter message: The error message to be logged.
        func error(message: String)

        /// Displays a success message.
        ///
        /// - Parameter message: The success message to be logged.
        func success(message: String)
    }

    /// A factory providing default implementations of services and formatters used for commit title checking.
    public enum Factory {
        /// Returns the default implementation of the `CommitTitle.Formatter` protocol.
        ///
        /// - Returns: An instance conforming to `CommitTitle.Formatter`.
        public static func defaultFormatter() -> any Formatter {
            FormatterDefault()
        }
    }
}

struct FormatterDefault: CheckCIRunner.Formatter, Sendable {
    func info(message: String) {
        print(message)
    }

    func error(message: String) {
        print("🔴 error: \(message)")
        // fputs("🔴 error: \(message)\n", stderr)
    }

    func success(message: String) {
        print("✅ \(message) 🎊 🎉")
    }
}
