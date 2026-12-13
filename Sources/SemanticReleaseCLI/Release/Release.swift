import ArgumentParser
import FileSystemKit
import Foundation
import ReleaseKit

struct Release: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "release",
        abstract: "A dedicated command to release a Swift package repository.",
        discussion: "This command is currently under development.",
        subcommands: [
            Package.self
        ],
        defaultSubcommand: Package.self
    )
}

private struct ReleaseOptions: ParsableArguments {
    @Option(
        help: """
        The git repository api URL
        """
    )
    var providerURL: String?

    @Option(
        help: "The git project ID"
    )
    var projectID: String?

    @Option(
        help: "The access token"
    )
    var accessToken: String?

    @Option(
        help: "The project URL"
    )
    var projectURL: String?

    @Option(
        help: """
        The current directory.
        default is current directory `.`
        """,
        completion: .directory,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var currentDirectory: AbsolutePath = .currentWorkingDirectory

    @Flag(help: "Check if the command would do any changes")
    var dryRun: Bool = false

    @Flag(help: "Enable writing a changelog")
    var writeChangeLog: Bool = false

    @Flag(
        inversion: .prefixedNo,
        help: "Skip ci"
    )
    var skipCI: Bool = true

    @Flag(
        help: """
        Rebase on the remote branch and push again when the release push is rejected as a non-fast-forward \
        (the branch moved while the job was running). Same as rebase_on_reject in releaserc.yml.
        """
    )
    var rebaseOnReject: Bool = false
}

private struct Package: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "package",
        abstract: "Create a release for a Swift package repository.",
        discussion: ""
    )

    @OptionGroup
    var options: ReleaseOptions

    @Flag(
        help: "Enable verbose mode"
    )
    var verbose: Bool = false

    init() {}

    func run() async throws {
        let releaseParameters = ReleaseParameters(
            projectPath: options.currentDirectory,
            projectId: options.projectID,
            projectURL: options.projectURL,
            accessToken: options.accessToken,
            apiURL: options.providerURL
        )

        try await ReleaseRun.createRelease(
            releaseParameters: releaseParameters,
            verbose: verbose,
            dryRun: options.dryRun,
            writeChangeLog: options.writeChangeLog,
            skipCI: options.skipCI,
            rebaseOnReject: options.rebaseOnReject
        )
    }
}
