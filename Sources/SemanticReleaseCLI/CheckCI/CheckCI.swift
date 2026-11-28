import ArgumentParser
import Foundation

struct CheckCI: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "check-ci",
        abstract: "Check the CI requirements for the pull request or the merge request",
        discussion: "",
        subcommands: [
            CommitTitle.self,
            CheckMergeRequestTitle.self,
            CheckMergeRequestChanges.self
        ]
    )
}
