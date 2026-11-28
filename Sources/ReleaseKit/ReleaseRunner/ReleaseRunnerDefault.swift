import ExecutorCore
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GitCommandLine
import GitProviderModel
import GitProviderNetwork
import NetworkingMiddle

struct ReleaseRunnerDefault: ReleaseRunner {
    private let manifest: Manifest
    private let gitService: any GitCommandService
    private let changeLogService: any ChangeLogService
    private let releaseAPIService: any ReleaseAPIService
    private let releaseLocalService: any ReleaseChangeLocalService
    private let printer: any Printer
    private let initialTag: String

    init(
        manifest: Manifest,
        gitService: any GitCommandService,
        changeLogService: any ChangeLogService,
        releaseAPIService: any ReleaseAPIService,
        releaseLocalService: any ReleaseChangeLocalService,
        printer: any Printer,
        initialTag: String = "1.0.0"
    ) {
        self.manifest = manifest
        self.gitService = gitService
        self.changeLogService = changeLogService
        self.releaseAPIService = releaseAPIService
        self.releaseLocalService = releaseLocalService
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

        if writeChangeLog {
            try releaseLocalService.writeReleaseNote(
                manifest: manifest,
                currentDirectory: currentDirectory,
                changeLog: changeLog,
                commits: commits,
                currentTag: currentTag,
                nextTag: nextTag,
                skipCI: skipCI,
                verbose: verbose
            )
        }

        // Resolve HEAD after the optional changelog commit so the provider
        // creates the tag at the correct (post-push) commit SHA.
        let ref = try gitService.getHEADRef(currentDirectory: currentDirectory, verbose: verbose)

        try await releaseAPIService.createReleaseUsingAPI(
            manifest: manifest,
            nextTag: nextTag,
            changeLog: changeLog,
            ref: ref,
            verbose: verbose
        )
    }
}
