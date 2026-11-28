import ArgumentParser

@main
struct CIRelease: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ci-release",
        abstract: "Check merge/pull request requirements and release Swift package repositories.",
        version: CIReleaseVersion.version,
        subcommands: [
            CheckCI.self,
            Release.self
        ]
    )
}
