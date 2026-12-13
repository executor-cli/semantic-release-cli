import CascadeKit
import FileSystemKit
import Foundation
import GitCommandLine
import SemanticReleaseCore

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

struct ReleaseLocalServiceDefault: ReleaseChangeLocalService {
    @Dependency(\.gitService) private var gitService
    @Dependency(\.releaseCommandExecutor) private var releaseCommandExecutor
    @Dependency(\.semanticVersionUseCase) private var semanticVersionUseCase
    @Dependency(\.changeLogWriter) private var changeLogWriter
    @Dependency(\.changeLogTitleUseCase) private var changeLogTitleUseCase
    @Dependency(\.printer) private var printer
    @Dependency(\.gitSetupService) private var gitSetupService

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
