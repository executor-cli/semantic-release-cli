import ExecutorCore
import Foundation
import GitCommandLine

struct ChangeLogServiceWithURL: ChangeLogService {
    private let url: String
    private let semanticVersionUseCase: any SemanticVersionUseCase
    private let markdownWriter: any MarkdownService.Writer
    private let changeLogAuthorizedUseCase: any ChangeLogAuthorizedUseCase

    init(
        url: String,
        semanticVersionUseCase: any SemanticVersionUseCase,
        markdownWriter: any MarkdownService.Writer,
        changeLogAuthorizedUseCase: any ChangeLogAuthorizedUseCase
    ) {
        self.url = url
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

        var categorizedCommits: [CommitType: [GitCommit]] = [:]

        for commit in commits where changeLogAuthorizedUseCase.canAddCommit(type: commit.type) {
            if categorizedCommits[commit.type] == nil {
                categorizedCommits[commit.type] = []
            }
            categorizedCommits[commit.type]?.append(commit)
        }

        let currentDate = Date.now.formatCurrentDate()
        let title: String = if let previousTag {
            markdownWriter
                .make()
                .makeLink(
                    label: tag,
                    url: "\(url)/compare/\(previousTag)...\(tag)"
                )
                .build()
        } else {
            tag
        }
        var changelog = markdownWriter.makeTitle(title)
            .makeWhiteSpace()
            .makeDate(currentDate)
            .makeLineBreak(count: 2)

        let orderedTypes: [CommitType] = [
            .breaking, .feat, .fix, .revert, .refactor, .perf,
            .docs, .test, .style, .build, .ci, .chore, .other
        ]

        for type in orderedTypes {
            guard let commits = categorizedCommits[type], !commits.isEmpty else {
                continue
            }

            let commitsString = commits.map {
                "\($0.message) ([\($0.shortHash)](\(url)/commit/\($0.hash)))"
            }

            changelog = changelog
                .makeSubtitle(type.displayName)
                .makeLineBreak(count: 2)
                .makeList(commitsString, type: .star)
                .makeLineBreak()
        }

        return changelog.build()
    }
}
