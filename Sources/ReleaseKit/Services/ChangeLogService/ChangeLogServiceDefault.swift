import ExecutorCore
import Foundation
import GitCommandLine

struct ChangeLogServiceDefault: ChangeLogService {
    private let semanticVersionUseCase: any SemanticVersionUseCase
    private let markdownWriter: any MarkdownService.Writer
    private let changeLogAuthorizedUseCase: any ChangeLogAuthorizedUseCase

    init(
        semanticVersionUseCase: any SemanticVersionUseCase,
        markdownWriter: any MarkdownService.Writer,
        changeLogAuthorizedUseCase: any ChangeLogAuthorizedUseCase
    ) {
        self.semanticVersionUseCase = semanticVersionUseCase
        self.markdownWriter = markdownWriter
        self.changeLogAuthorizedUseCase = changeLogAuthorizedUseCase
    }

    func createNextReleaseTag(from commits: [GitCommit], previous tag: String) throws -> String {
        let version = try semanticVersionUseCase.parseVersion(from: tag)

        guard !commits.isEmpty else { return version.description }

        let bumpType = semanticVersionUseCase.determineBumpType(from: commits)

        let nextVersion: SemanticVersion = switch bumpType {
        case .some(.major):
            version.bumpMajor()
        case .some(.minor):
            version.bumpMinor()
        case .some(.patch):
            version.bumpPatch()
        case .none:
            version
        }

        return nextVersion.description
    }

    func createChangeLog(
        from commits: [GitCommit],
        tag: String,
        previousTag: String?
    ) throws -> String {
        guard !commits.isEmpty else { throw ReleaseKitError.noCommitsToCreateRelease() }

        var categorizedCommits: [CommitType: [String]] = [:]

        for commit in commits where changeLogAuthorizedUseCase.canAddCommit(type: commit.type) {
            if categorizedCommits[commit.type] == nil {
                categorizedCommits[commit.type] = []
            }
            categorizedCommits[commit.type]?.append(commit.message)
        }

        let currentDate = Date.now.formatCurrentDate()
        var changelog = markdownWriter.makeTitle(tag)
            .makeWhiteSpace()
            .makeDate(currentDate)
            .makeLineBreak(count: 2)

        let orderedTypes: [CommitType] = [
            .breaking, .feat, .fix, .revert, .perf
        ]

        for type in orderedTypes {
            guard let commits = categorizedCommits[type], !commits.isEmpty else {
                continue
            }

            changelog = changelog
                .makeSubtitle(type.displayName)
                .makeLineBreak(count: 2)
                .makeList(commits)
                .makeLineBreak()
        }

        return changelog.build()
    }
}
