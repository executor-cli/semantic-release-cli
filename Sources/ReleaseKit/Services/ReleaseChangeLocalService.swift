import ExecutorCore
import Foundation
import GitCommandLine

protocol ReleaseChangeLocalService: Sendable {
    func writeReleaseNote(
        manifest: Manifest,
        currentDirectory: AbsolutePath?,
        changeLog: String,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        skipCI: Bool,
        verbose: Bool
    ) throws
}

enum ReleaseChangeLocalServiceFactory: Sendable {
    static func make(
        gitService: any GitCommandService,
        gitSetupService: any GitCommandSetupService,
        printer: any Printer
    ) -> any ReleaseChangeLocalService {
        let releaseCommandExecutor = ReleaseKitFactory.makeReleaseCommandExecutor(printer: printer)
        let semanticVersionUseCase = SemanticVersionUseCaseDefault()
        let changeLogWriter = ChangeLogWriterDefault(fileManager: FileManager.default)
        let changeLogTitleUseCase = ChangeLogTitleUseCaseDefault()

        return ReleaseLocalServiceDefault(
            gitService: gitService,
            releaseCommandExecutor: releaseCommandExecutor,
            semanticVersionUseCase: semanticVersionUseCase,
            changeLogWriter: changeLogWriter,
            changeLogTitleUseCase: changeLogTitleUseCase,
            printer: printer,
            gitSetupService: gitSetupService
        )
    }
}

struct ReleaseLocalServiceDefault: ReleaseChangeLocalService {
    private let gitService: any GitCommandService
    private let releaseCommandExecutor: any ReleaseCommandExecutor
    private let semanticVersionUseCase: any SemanticVersionUseCase
    private let changeLogWriter: any ChangeLogWriter
    private let changeLogTitleUseCase: any ChangeLogTitleUseCase
    private let printer: any Printer
    private let gitSetupService: any GitCommandSetupService

    init(
        gitService: any GitCommandService,
        releaseCommandExecutor: any ReleaseCommandExecutor,
        semanticVersionUseCase: any SemanticVersionUseCase,
        changeLogWriter: any ChangeLogWriter,
        changeLogTitleUseCase: any ChangeLogTitleUseCase,
        printer: any Printer,
        gitSetupService: any GitCommandSetupService
    ) {
        self.gitService = gitService
        self.releaseCommandExecutor = releaseCommandExecutor
        self.semanticVersionUseCase = semanticVersionUseCase
        self.changeLogWriter = changeLogWriter
        self.changeLogTitleUseCase = changeLogTitleUseCase
        self.printer = printer
        self.gitSetupService = gitSetupService
    }

    func writeReleaseNote(
        manifest: Manifest,
        currentDirectory: AbsolutePath?,
        changeLog: String,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        skipCI: Bool,
        verbose: Bool
    ) throws {
        guard let currentDirectory else {
            throw ReleaseKitError.cantFindCurrentDirectory()
        }

        let changeLogPath = currentDirectory.appending(component: "CHANGELOG.md")

        try changeLogWriter.write(changeLog: changeLog, file: changeLogPath)

        try executeHooks(
            manifest: manifest,
            currentDirectory: currentDirectory,
            commits: commits,
            currentTag: currentTag,
            nextTag: nextTag,
            skipCI: skipCI,
            verbose: verbose
        )

        printer.print("✅ pushed new changelog")
    }

    private func executeHooks(
        manifest: Manifest,
        currentDirectory: AbsolutePath?,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        skipCI: Bool,
        verbose: Bool
    ) throws {
        try executeScripts(
            scripts: manifest.content.scripts,
            commits: commits,
            currentTag: currentTag,
            nextTag: nextTag,
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        let title = try changeLogTitleUseCase.makeTitle(
            usingTag: nextTag,
            skipCI: skipCI,
            skipCILabel: manifest.content.skipCILabel
        )

        if verbose {
            printer.print("Commit title: \(title)")
        }

        let gitGlobPatterns = ["CHANGELOG.md"] + (manifest.content.gitGlobPatterns ?? [])

        let globs = gitGlobPatterns
            .compactMap { currentDirectory?.glob(pattern: $0) }
            .flatMap { $0 }

        let files: [String] = currentDirectory.map {
            directory in globs.map { $0.pathString.deletingPrefix(directory.pathString + "/") }
        }?.uniqued() ?? []

        if verbose {
            printer.print("files to add:\n\(files.joined(separator: "\n"))")
        }

        try gitSetupService.setup(
            currentDirectory: currentDirectory,
            repository: manifest.content.defaultRepository,
            type: .https,
            verbose: verbose
        )
        try gitService.add(paths: files, currentDirectory: currentDirectory, verbose: verbose)
        try gitService.commit(message: title, currentDirectory: currentDirectory, verbose: verbose)
        try gitService.push(
            repository: manifest.content.defaultRepository,
            branch: manifest.content.defaultBranch,
            currentDirectory: currentDirectory,
            verbose: verbose,
            rebaseOnReject: manifest.content.rebaseOnReject ?? false
        )
    }

    private func executeScripts(
        scripts: [String]?,
        commits: [GitCommit],
        currentTag: String?,
        nextTag: String,
        currentDirectory: AbsolutePath?,
        verbose: Bool = false
    ) throws {
        let semanticRelease = semanticVersionUseCase
            .determineBumpType(from: commits)?
            .rawValue

        guard let scripts else {
            return
        }

        let resolved = scripts.map {
            $0
                .replacingOccurrences(of: "${lastRelease.version}", with: currentTag ?? "")
                .replacingOccurrences(of: "${nextRelease.version}", with: nextTag)
                .replacingOccurrences(of: "${nextRelease.type}", with: semanticRelease ?? "none")
        }

        for script in resolved {
            do {
                _ = try releaseCommandExecutor.execute(
                    script: script,
                    currentDirectory: currentDirectory,
                    verbose: verbose
                )
            } catch {
                printer.print("failed command: \(script)")
                printer.print(error.localizedDescription)
                throw ReleaseKitError.scriptExecutionFailed(script: script, underlyingError: error)
            }
        }
    }
}
