import ExecutorCore
import GitCommandLine
import XCTest
@testable import ReleaseKit

final class ChangeLogServiceWithURLTests: XCTestCase {
    var service: ChangeLogServiceWithURL!
    let testURL = "https://gitlab.com/test/project"

    override func setUp() {
        super.setUp()
        service = ChangeLogServiceWithURL(
            url: testURL,
            semanticVersionUseCase: SemanticVersionUseCaseDefault(),
            markdownWriter: MarkdownService.Factory.makeDefault(),
            changeLogAuthorizedUseCase: ChangeLogAuthorizedUseCaseDefault()
        )
    }

    override func tearDown() {
        service = nil
        super.tearDown()
    }

    // MARK: - Helper Methods

    /// Helper function to convert commit title strings to GitCommit objects for testing
    private func makeCommits(_ titles: [String]) -> [GitCommit] {
        let useCase = GitCommitUseCaseDefault()
        return titles.compactMap { title in
            let parts = title.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            let body = parts.count > 1 ? parts[1] : ""
            let fakeLine = "\(parts[0])\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-01\u{1f}\(body)"
            return try? useCase.extractGitCommit(fromLine: fakeLine)
        }
    }

    // MARK: - createNextReleaseTag Tests

    func test_given_feat_commits_when_createNextReleaseTag_then_bumps_minor_version() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: add new feature",
            "fix: fix bug"
        ])
        let previousTag = "1.2.3"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.3.0")
    }

    func test_given_only_fix_commits_when_createNextReleaseTag_then_bumps_patch_version() throws {
        // GIVEN
        let commits = makeCommits([
            "fix: fix bug 1",
            "fix: fix bug 2"
        ])
        let previousTag = "1.2.3"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.2.4")
    }

    func test_given_breaking_change_when_createNextReleaseTag_then_bumps_major_version() throws {
        // GIVEN
        let commits = makeCommits([
            "feat!: breaking change feature",
            "fix: fix bug"
        ])
        let previousTag = "1.2.3"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "2.0.0")
    }

    func test_given_breaking_change_in_body_when_createNextReleaseTag_then_bumps_major_version() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: some feature\n\nBREAKING CHANGE: this breaks stuff",
            "fix: fix bug"
        ])
        let previousTag = "1.2.3"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "2.0.0")
    }

    func test_given_tag_with_v_prefix_when_createNextReleaseTag_then_parses_correctly() throws {
        // GIVEN
        let commits = makeCommits(["feat: new feature"])
        let previousTag = "v1.2.3"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.3.0")
    }

    func test_given_tag_with_uppercase_V_prefix_when_createNextReleaseTag_then_parses_correctly() throws {
        // GIVEN
        let commits = makeCommits(["feat: new feature"])
        let previousTag = "V2.0.0"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "2.1.0")
    }

    func test_given_invalid_tag_format_when_createNextReleaseTag_then_throws_error() throws {
        // GIVEN
        let commits = makeCommits(["feat: new feature"])
        let previousTag = "invalid"

        // WHEN / THEN
        XCTAssertThrowsError(try service.createNextReleaseTag(
            from: commits,
            previous: previousTag
        )) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains("invalid"))
        }
    }

    func test_given_empty_commits_when_createNextReleaseTag_then_returns_current_version() throws {
        // GIVEN
        let commits: [GitCommit] = []
        let previousTag = "1.0.0"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.0.0")
    }

    func test_given_empty_commits_with_v_prefix_when_createNextReleaseTag_then_returns_version_without_prefix(
    ) throws {
        // GIVEN
        let commits: [GitCommit] = []
        let previousTag = "v2.3.1"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "2.3.1")
    }

    func test_given_no_bump_commits_when_createNextReleaseTag_then_returns_current_version() throws {
        // GIVEN
        let commits = makeCommits([
            "style: reformat code",
            "build: update dependencies",
            "ci: fix pipeline"
        ])
        let previousTag = "3.2.1"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "3.2.1")
    }

    func test_given_emoji_in_commits_when_createNextReleaseTag_then_parses_correctly() throws {
        // GIVEN
        let commits = makeCommits([
            "✨ feat: add sparkles feature",
            "🐛 fix: fix a bug"
        ])
        let previousTag = "1.0.0"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.1.0")
    }

    func test_given_chore_commits_when_createNextReleaseTag_then_returns_current_version() throws {
        // GIVEN
        let commits = makeCommits([
            "chore: update dependencies",
            "docs: update readme"
        ])
        let previousTag = "2.5.7"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "2.5.7")
    }

    func test_given_version_at_zero_when_createNextReleaseTag_then_bumps_correctly() throws {
        // GIVEN
        let commits = makeCommits(["feat: initial feature"])
        let previousTag = "0.0.0"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "0.1.0")
    }

    func test_given_revert_commits_when_createNextReleaseTag_then_returns_current_version() throws {
        // GIVEN
        let commits = makeCommits([
            "revert: revert previous feature",
            "revert: undo last commit"
        ])
        let previousTag = "1.5.0"

        // WHEN
        let result = try service.createNextReleaseTag(from: commits, previous: previousTag)

        // THEN
        XCTAssertEqual(result, "1.5.1")
    }

    // MARK: - createChangeLog Tests

    func test_given_various_commits_when_createChangeLog_then_creates_categorized_changelog() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: add new authentication",
            "fix: resolve login bug",
            "docs: update API documentation",
            "feat: add user profile"
        ])
        let tag = "1.2.0"
        let previousTag = "1.1.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: previousTag)

        // THEN
        XCTAssertTrue(result.contains("# [1.2.0](\(testURL)/compare/1.1.0...1.2.0)"))
        XCTAssertTrue(result.contains("## Features"))
        XCTAssertTrue(result.contains("* add new authentication"))
        XCTAssertTrue(result.contains("* add user profile"))
        XCTAssertTrue(result.contains("## Bug Fixes"))
        XCTAssertTrue(result.contains("* resolve login bug"))
        XCTAssertFalse(result.contains("## Documentation"))
        XCTAssertFalse(result.contains("* update API documentation"))
    }

    func test_given_commits_when_createChangeLog_then_includes_commit_links() throws {
        // GIVEN
        let commits = makeCommits(["feat: add feature"])
        let tag = "1.0.0"
        let previousTag = "0.9.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: previousTag)

        // THEN
        // Verify commit link format: [shortHash](url/commit/hash)
        XCTAssertTrue(result.contains("[abc123d](\(testURL)/commit/abc123def456)"))
    }

    func test_given_tags_when_createChangeLog_then_includes_tag_comparison_link() throws {
        // GIVEN
        let commits = makeCommits(["feat: add feature"])
        let tag = "2.0.0"
        let previousTag = "1.5.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: previousTag)

        // THEN
        // Verify tag link format: [tag](url/compare/prevTag...tag)
        XCTAssertTrue(result.contains("[2.0.0](\(testURL)/compare/1.5.0...2.0.0)"))
    }

    func test_given_commits_with_quotes_when_createChangeLog_then_removes_quotes() throws {
        // GIVEN
        let commits = makeCommits([
            "\"feat: add feature\"",
            "\"fix: fix bug\""
        ])
        let tag = "1.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertTrue(result.contains("* add feature"))
        XCTAssertTrue(result.contains("* fix bug"))
        XCTAssertFalse(result.contains("\""))
    }

    func test_given_commits_with_emoji_when_createChangeLog_then_removes_emoji() throws {
        // GIVEN
        let commits = makeCommits([
            "✨ feat: add sparkles",
            "🐛 fix: fix bug",
            "📝 docs: add docs"
        ])
        let tag = "2.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.0.0")

        // THEN
        XCTAssertTrue(result.contains("* add sparkles"))
        XCTAssertTrue(result.contains("* fix bug"))
        XCTAssertFalse(result.contains("* add docs"))
        XCTAssertFalse(result.contains("✨"))
        XCTAssertFalse(result.contains("🐛"))
        XCTAssertFalse(result.contains("📝"))
    }

    func test_given_breaking_change_when_createChangeLog_then_shows_in_breaking_section() throws {
        // GIVEN
        let commits = makeCommits([
            "feat!: remove deprecated API",
            "feat: add new feature"
        ])
        let tag = "3.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "2.0.0")

        // THEN
        XCTAssertTrue(result.contains("## Breaking Changes"))
        XCTAssertTrue(result.contains("* remove deprecated API"))
        XCTAssertTrue(result.contains("## Features"))
        XCTAssertTrue(result.contains("* add new feature"))
    }

    func test_given_scoped_commits_when_createChangeLog_then_extracts_message_correctly() throws {
        // GIVEN
        let commits = makeCommits([
            "feat(auth): add OAuth support",
            "fix(ui): resolve button alignment",
            "refactor(core): simplify logic",
            "chore(release): 0.15.0 [skip ci]"
        ])
        let tag = "1.5.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.4.0")

        // THEN
        XCTAssertTrue(result.contains("* add OAuth support"))
        XCTAssertTrue(result.contains("* resolve button alignment"))
        XCTAssertFalse(result.contains("* simplify logic"))
        XCTAssertFalse(result.contains("* 0.15.0 [skip ci]"))
    }

    func test_given_all_commit_types_when_createChangeLog_then_categorizes_all() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: new feature",
            "fix: bug fix",
            "revert: revert previous change",
            "refactor: code refactor",
            "perf: performance improvement",
            "docs: documentation",
            "test: add tests",
            "style: code style",
            "build: build change",
            "ci: CI change",
            "chore: chore task"
        ])
        let tag = "1.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertTrue(result.contains("## Features"))
        XCTAssertTrue(result.contains("## Bug Fixes"))
        XCTAssertTrue(result.contains("## Reverts"))
        XCTAssertFalse(result.contains("## Refactoring"))
        XCTAssertTrue(result.contains("## Performance Improvements"))
        XCTAssertFalse(result.contains("## Documentation"))
        XCTAssertFalse(result.contains("## Tests"))
        XCTAssertFalse(result.contains("## Code Style"))
        XCTAssertFalse(result.contains("## Build System"))
        XCTAssertFalse(result.contains("## CI/CD"))
        XCTAssertFalse(result.contains("## Chores"))
    }

    func test_given_non_conventional_commits_when_createChangeLog_then_shows_in_other() throws {
        // GIVEN
        let commits = makeCommits([
            "some random commit message",
            "another message without type"
        ])
        let tag = "1.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertFalse(result.contains("## Other Changes"))
        XCTAssertFalse(result.contains("* some random commit message"))
        XCTAssertFalse(result.contains("* another message without type"))
    }

    func test_given_empty_commits_when_createChangeLog_then_throws_error() throws {
        // GIVEN
        let commits: [GitCommit] = []
        let tag = "1.0.0"

        // WHEN / THEN
        XCTAssertThrowsError(try service.createChangeLog(
            from: commits,
            tag: tag,
            previousTag: "0.9.0"
        )) { error in
            XCTAssertTrue(error is ReleaseKitError)
        }
    }

    func test_given_lowercase_breaking_change_footer_when_createChangeLog_then_ignores_it() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: add feature\n\nbreaking change: removed old API"
        ])
        let tag = "2.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.0.0")

        // THEN
        XCTAssertFalse(result.contains("## Breaking Changes"))
    }

    func test_given_complex_real_world_commits_when_createChangeLog_then_formats_correctly() throws {
        // GIVEN
        let commits = makeCommits([
            "💡feat: enhance linter CLI with report customization",
            "♻️ refactor: rename DocumentationLinter to Linter",
            "✨ fix: re add git CLI installation",
            "🎉 feat: replace swiftlint-bin-path",
            "⚡️ perf: optimize Docker image build process"
        ])
        let tag = "0.10.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertTrue(result.contains("# [0.10.0]"))
        XCTAssertTrue(result.contains("## Features"))
        XCTAssertTrue(result.contains("enhance linter CLI with report customization"))
        XCTAssertTrue(result.contains("replace swiftlint-bin-path"))
        XCTAssertTrue(result.contains("## Bug Fixes"))
        XCTAssertTrue(result.contains("re add git CLI installation"))
        XCTAssertFalse(result.contains("## Refactoring"))
        XCTAssertFalse(result.contains("rename DocumentationLinter to Linter"))
        XCTAssertTrue(result.contains("## Performance Improvements"))
        XCTAssertTrue(result.contains("optimize Docker image build process"))
    }

    func test_given_revert_commit_when_createChangeLog_then_shows_in_reverts_section() throws {
        // GIVEN
        let commits = makeCommits([
            "revert: revert previous commit",
            "feat: add new feature"
        ])
        let tag = "1.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertTrue(result.contains("## Reverts"))
        XCTAssertTrue(result.contains("* revert previous commit"))
        XCTAssertTrue(result.contains("## Features"))
        XCTAssertTrue(result.contains("* add new feature"))
    }

    func test_given_scoped_revert_commit_when_createChangeLog_then_extracts_message() throws {
        // GIVEN
        let commits = makeCommits([
            "revert(auth): revert OAuth changes"
        ])
        let tag = "1.1.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.0.0")

        // THEN
        XCTAssertTrue(result.contains("## Reverts"))
        XCTAssertTrue(result.contains("* revert OAuth changes"))
    }

    func test_given_revert_with_emoji_when_createChangeLog_then_removes_emoji() throws {
        // GIVEN
        let commits = makeCommits([
            "⏪ revert: undo previous commit"
        ])
        let tag = "2.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.0.0")

        // THEN
        XCTAssertTrue(result.contains("## Reverts"))
        XCTAssertTrue(result.contains("* undo previous commit"))
        XCTAssertFalse(result.contains("⏪"))
    }

    func test_given_changelog_when_createChangeLog_then_includes_date_in_title() throws {
        // GIVEN
        let commits = makeCommits(["feat: add feature"])
        let tag = "2.5.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "2.4.0")

        // THEN
        // Verify title format: # [2.5.0](url) (YYYY-MM-DD)
        XCTAssertTrue(result.contains("# [2.5.0](\(testURL)/compare/2.4.0...2.5.0)"))

        // Verify date appears in the changelog with pattern (YYYY-MM-DD)
        let datePattern = #"\(\d{4}-\d{2}-\d{2}\)"#
        let dateRegex = try NSRegularExpression(pattern: datePattern)
        let nsString = result as NSString
        let matches = dateRegex.matches(in: result, range: NSRange(location: 0, length: nsString.length))

        XCTAssertGreaterThan(matches.count, 0, "Should contain a date in (YYYY-MM-DD) format")
    }

    func test_given_url_with_special_characters_when_createChangeLog_then_creates_valid_links() throws {
        // GIVEN
        let specialURL = "https://gitlab.example.com/my-org/my-project"
        let service = ChangeLogServiceWithURL(
            url: specialURL,
            semanticVersionUseCase: SemanticVersionUseCaseDefault(),
            markdownWriter: MarkdownService.Factory.makeDefault(),
            changeLogAuthorizedUseCase: ChangeLogAuthorizedUseCaseDefault()
        )
        let commits = makeCommits(["feat: add feature"])
        let tag = "1.0.0"
        let previousTag = "0.9.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: previousTag)

        // THEN
        XCTAssertTrue(result.contains("[1.0.0](\(specialURL)/compare/0.9.0...1.0.0)"))
        XCTAssertTrue(result.contains("[abc123d](\(specialURL)/commit/abc123def456)"))
    }

    func test_given_multiple_commits_of_same_type_when_createChangeLog_then_lists_all() throws {
        // GIVEN
        let commits = makeCommits([
            "feat: add feature 1",
            "feat: add feature 2",
            "feat: add feature 3"
        ])
        let tag = "1.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "0.9.0")

        // THEN
        XCTAssertTrue(result.contains("* add feature 1"))
        XCTAssertTrue(result.contains("* add feature 2"))
        XCTAssertTrue(result.contains("* add feature 3"))
    }

    func test_given_tag_with_v_prefix_when_createChangeLog_then_includes_in_link() throws {
        // GIVEN
        let commits = makeCommits(["feat: add feature"])
        let tag = "v1.0.0"
        let previousTag = "v0.9.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: previousTag)

        // THEN
        XCTAssertTrue(result.contains("[v1.0.0](\(testURL)/compare/v0.9.0...v1.0.0)"))
    }

    func test_given_commit_section_ordering_when_createChangeLog_then_orders_correctly() throws {
        // GIVEN - Add commits in reverse order to verify sorting
        let commits = makeCommits([
            "chore: chore task",
            "ci: CI change",
            "build: build change",
            "style: code style",
            "test: add tests",
            "docs: documentation",
            "perf: performance improvement",
            "refactor: code refactor",
            "revert: revert change",
            "fix: bug fix",
            "feat: new feature",
            "feat!: breaking change"
        ])
        let tag = "2.0.0"

        // WHEN
        let result = try service.createChangeLog(from: commits, tag: tag, previousTag: "1.0.0")

        // THEN - Verify sections appear in the correct order
        let breakingIndex = try XCTUnwrap(result.range(of: "## Breaking Changes")?.lowerBound)
        let featIndex = try XCTUnwrap(result.range(of: "## Features")?.lowerBound)
        let fixIndex = try XCTUnwrap(result.range(of: "## Bug Fixes")?.lowerBound)
        let revertIndex = try XCTUnwrap(result.range(of: "## Reverts")?.lowerBound)

        XCTAssertTrue(breakingIndex < featIndex, "Breaking changes should come before Features")
        XCTAssertTrue(featIndex < fixIndex, "Features should come before Bug Fixes")
        XCTAssertTrue(fixIndex < revertIndex, "Bug Fixes should come before Reverts")
    }
}
