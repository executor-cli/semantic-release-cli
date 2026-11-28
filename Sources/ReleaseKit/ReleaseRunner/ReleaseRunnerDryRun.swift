import ExecutorCore
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GitCommandLine
import GitProviderModel
import GitProviderNetwork
import NetworkingMiddle

struct ReleaseRunnerDryRun: ReleaseRunner {
    private let manifest: Manifest
    private let gitService: any GitCommandService
    private let changeLogService: any ChangeLogService
    private let semanticVersionUseCase: any SemanticVersionUseCase
    private let changeLogTitleUseCase: any ChangeLogTitleUseCase
    private let printer: any Printer
    private let initialTag: String

    init(
        manifest: Manifest,
        gitService: any GitCommandService,
        changeLogService: any ChangeLogService,
        semanticVersionUseCase: any SemanticVersionUseCase,
        changeLogTitleUseCase: any ChangeLogTitleUseCase,
        printer: any Printer,
        initialTag: String = "1.0.0"
    ) {
        self.manifest = manifest
        self.gitService = gitService
        self.changeLogService = changeLogService
        self.semanticVersionUseCase = semanticVersionUseCase
        self.changeLogTitleUseCase = changeLogTitleUseCase
        self.printer = printer
        self.initialTag = initialTag
    }

    func createRelease(
        currentDirectory: AbsolutePath? = nil,
        verbose: Bool = false,
        writeChangeLog: Bool = false,
        skipCI: Bool = false
    ) async throws {
        let currentTag = try gitService.getLastTag(
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        let commits = try gitService.getLastCommits(
            from: currentTag,
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        guard !commits.isEmpty else {
            return printer.print("⚠️ No commits to create a release")
        }

        let ref = try gitService.getHEADRef(currentDirectory: currentDirectory, verbose: verbose)

        printer.print("git commit ref: \(ref)")

        let nextTag: String
        if let currentTag {
            nextTag = try changeLogService.createNextReleaseTag(from: commits, previous: currentTag)
            if nextTag == currentTag {
                return printer.print("⚠️ No change happened to create a release")
            }
        } else {
            nextTag = initialTag
        }

        let changeLog = try changeLogService.createChangeLog(
            from: commits,
            tag: nextTag,
            previousTag: currentTag
        )

        printer.print("Next release: \(nextTag)")
        printer.print("ChangeLog:\n\n\(changeLog)")

        let commitTitle = try changeLogTitleUseCase.makeTitle(
            usingTag: nextTag,
            skipCI: skipCI,
            skipCILabel: manifest.content.skipCILabel
        )

        printer.print("new commit tag: \(commitTitle)")
    }
}
