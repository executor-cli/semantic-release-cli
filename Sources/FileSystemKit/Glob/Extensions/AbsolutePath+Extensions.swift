import Foundation
@_exported import Path

extension AbsolutePath {
    package func glob(pattern: String) -> [AbsolutePath] {
        Glob(pattern: appending(try! RelativePath(validating: pattern)).pathString)
            .paths
            .compactMap { try? AbsolutePath(validating: $0) }
    }

    /// The current working directory of the file system.
    ///
    /// Retrieves the absolute path of the current working directory.
    /// - Throws: A runtime error if the current directory path cannot be validated.
    public static var currentWorkingDirectory: AbsolutePath {
        try! AbsolutePath(validating: FileManager.default.currentDirectoryPath)
    }
}
