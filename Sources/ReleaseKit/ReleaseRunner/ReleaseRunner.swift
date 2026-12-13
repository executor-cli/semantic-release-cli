import FileSystemKit
import Foundation
import GitCommandLine
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GitProviderNetwork
import NetworkingMiddle

protocol ReleaseRunner: Sendable {
    /// Creates a new GitLab release with automatically generated changelog
    /// - Parameters:
    ///   - currentDirectory: Working directory path (optional)
    ///   - verbose: Enable verbose logging
    ///   - writeChangeLog: Enable to create file
    ///   - skipCI: Enable to skip ci
    /// - Throws: `ReleaseKitError` if required parameters are missing or invalid
    func createRelease(
        currentDirectory: AbsolutePath?,
        verbose: Bool,
        writeChangeLog: Bool,
        skipCI: Bool
    ) async throws
}
