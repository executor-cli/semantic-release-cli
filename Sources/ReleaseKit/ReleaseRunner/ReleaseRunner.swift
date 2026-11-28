import ExecutorCore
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

enum ReleaseRunnerFactory {
    static func buildReleaseRunnerDefault(
        manifest: Manifest,
        gitRepositoryURL: URL,
        releasesRepository: any ReleasesRepository,
        verbose: Bool = false
    ) throws -> any ReleaseRunner {
        let printer = PrinterFactory.create()

        let gitCommandExecutable = GitCommandLine.Factory.buildGitExecutable()
        let gitService = GitCommandLine.Factory.buildGitService(executor: gitCommandExecutable)
        let gitSetupService = GitCommandLine.Factory.buildGitSetupService(
            printer: printer,
            executor: gitCommandExecutable
        )

        var interceptor: [Interceptor] = []

        if verbose {
            interceptor.append(InterceptorFactory.interceptorLogger { printer.print($0) })
        }

        let changeLogService = ChangeLogServiceFactory.make(usingURL: gitRepositoryURL.absoluteString)

        let releaseAPIService = ReleaseAPIServiceDefault(
            printer: printer,
            releasesRepository: releasesRepository
        )

        let releaseLocalService = ReleaseChangeLocalServiceFactory.make(
            gitService: gitService,
            gitSetupService: gitSetupService,
            printer: printer
        )

        let initialTag = ProcessInfo.processInfo.environment["GIT_INITIAL_TAG"] ?? "1.0.0"

        return ReleaseRunnerDefault(
            manifest: manifest,
            gitService: gitService,
            changeLogService: changeLogService,
            releaseAPIService: releaseAPIService,
            releaseLocalService: releaseLocalService,
            printer: printer,
            initialTag: initialTag
        )
    }

    static func buildReleaseRunnerDryRun(
        manifest: Manifest,
        gitRepositoryURL: String?
    ) -> any ReleaseRunner {
        let printer = PrinterFactory.create()

        let gitCommandExecutable = GitCommandLine.Factory.buildGitExecutable()

        let gitService = GitCommandLine.Factory.buildGitService(executor: gitCommandExecutable)

        let changeLogService = ChangeLogServiceFactory.make(usingURL: gitRepositoryURL)

        let changeLogTitleUseCase = ChangeLogTitleUseCaseDefault()

        let semanticVersionUseCase = SemanticVersionUseCaseDefault()

        return ReleaseRunnerDryRun(
            manifest: manifest,
            gitService: gitService,
            changeLogService: changeLogService,
            semanticVersionUseCase: semanticVersionUseCase,
            changeLogTitleUseCase: changeLogTitleUseCase,
            printer: printer
        )
    }
}
