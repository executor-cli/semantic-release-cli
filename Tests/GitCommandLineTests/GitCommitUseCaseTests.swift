import XCTest
@testable import GitCommandLine

final class GitCommitUseCaseTests: XCTestCase {
    var useCase: GitCommitUseCaseDefault!

    override func setUp() {
        super.setUp()
        useCase = GitCommitUseCaseDefault()
    }

    override func tearDown() {
        useCase = nil
        super.tearDown()
    }

    // MARK: - extractGitCommit Tests

    func test_given_valid_csv_when_extractGitCommit_then_returns_parsed_commit() throws {
        // GIVEN
        let csv = "\"feat: Add new feature\"\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.message, "Add new feature")
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.hash, "abc123def456")
        XCTAssertEqual(result.shortHash, "abc123d")
        XCTAssertEqual(result.date, "2024-01-15")
    }

    func test_given_empty_csv_when_extractGitCommit_then_throws_emptyCommit() {
        // GIVEN
        let csv = ""

        // WHEN/THEN
        XCTAssertThrowsError(try useCase.extractGitCommit(fromLine: csv)) { error in
            XCTAssertEqual(error as? GitCommitUseCaseError, .emptyCommit)
        }
    }

    func test_given_csv_with_only_spaces_title_when_extractGitCommit_then_parses_as_other() throws {
        // GIVEN - After quote removal and trimming, title becomes empty which is treated as "other" type
        let csv = "\"   \"\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .other)
        XCTAssertEqual(result.message, "")
    }

    func test_given_csv_with_missing_hash_field_when_extractGitCommit_then_throws_emptyHash() {
        // GIVEN
        let csv = "\"feat: Add feature\""

        // WHEN/THEN
        XCTAssertThrowsError(try useCase.extractGitCommit(fromLine: csv)) { error in
            XCTAssertEqual(error as? GitCommitUseCaseError, .emptyHash)
        }
    }

    func test_given_csv_with_missing_slash_at_the_end_of_the_message() throws {
        // GIVEN
        let csv = "\"feat: Add feature\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.message, "Add feature")
        XCTAssertEqual(result.type, .feat)
    }

    func test_given_csv_with_missing_slash_at_the_start_of_the_message() throws {
        // GIVEN
        let csv = "feat: Add feature\"\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.message, "Add feature")
        XCTAssertEqual(result.type, .feat)
    }

    func test_given_csv_with_missing_shortHash_field_when_extractGitCommit_then_throws_emptyShotHash() {
        // GIVEN
        let csv = "\"feat: Add feature\"\u{1f}abc123def456"

        // WHEN/THEN
        XCTAssertThrowsError(try useCase.extractGitCommit(fromLine: csv)) { error in
            XCTAssertEqual(error as? GitCommitUseCaseError, .emptyShotHash)
        }
    }

    func test_given_csv_with_missing_date_field_when_extractGitCommit_then_throws_emptyDate() {
        // GIVEN
        let csv = "\"feat: Add feature\"\u{1f}abc123def456\u{1f}abc123d"

        // WHEN/THEN
        XCTAssertThrowsError(try useCase.extractGitCommit(fromLine: csv)) { error in
            XCTAssertEqual(error as? GitCommitUseCaseError, .emptyDate)
        }
    }

    func test_given_csv_with_missing_fields_when_extractGitCommit_then_throws_appropriate_error() {
        // GIVEN
        let csv = "\"feat: Add feature\"\u{1f}abc123def456"

        // WHEN/THEN
        XCTAssertThrowsError(try useCase.extractGitCommit(fromLine: csv)) { error in
            XCTAssertEqual(error as? GitCommitUseCaseError, .emptyShotHash)
        }
    }

    // MARK: - Commit Type Parsing Tests

    func test_given_feat_commit_when_extractGitCommit_then_returns_feat_type() throws {
        // GIVEN
        let csv = "\"feat: Add authentication\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add authentication")
    }

    func test_given_fix_commit_when_extractGitCommit_then_returns_fix_type() throws {
        // GIVEN
        let csv = "\"fix: Fix login bug\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .fix)
        XCTAssertEqual(result.message, "Fix login bug")
    }

    func test_given_revert_commit_when_extractGitCommit_then_returns_revert_type() throws {
        // GIVEN
        let csv = "\"revert: Revert previous changes\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .revert)
        XCTAssertEqual(result.message, "Revert previous changes")
    }

    func test_given_refactor_commit_when_extractGitCommit_then_returns_refactor_type() throws {
        // GIVEN
        let csv = "\"refactor: Improve code structure\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .refactor)
        XCTAssertEqual(result.message, "Improve code structure")
    }

    func test_given_perf_commit_when_extractGitCommit_then_returns_perf_type() throws {
        // GIVEN
        let csv = "\"perf: Optimize database queries\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .perf)
        XCTAssertEqual(result.message, "Optimize database queries")
    }

    func test_given_chore_commit_when_extractGitCommit_then_returns_chore_type() throws {
        // GIVEN
        let csv = "\"chore: Update dependencies\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .chore)
        XCTAssertEqual(result.message, "Update dependencies")
    }

    func test_given_docs_commit_when_extractGitCommit_then_returns_docs_type() throws {
        // GIVEN
        let csv = "\"docs: Update README\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .docs)
        XCTAssertEqual(result.message, "Update README")
    }

    func test_given_test_commit_when_extractGitCommit_then_returns_test_type() throws {
        // GIVEN
        let csv = "\"test: Add unit tests\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .test)
        XCTAssertEqual(result.message, "Add unit tests")
    }

    func test_given_style_commit_when_extractGitCommit_then_returns_style_type() throws {
        // GIVEN
        let csv = "\"style: Format code\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .style)
        XCTAssertEqual(result.message, "Format code")
    }

    func test_given_ci_commit_when_extractGitCommit_then_returns_ci_type() throws {
        // GIVEN
        let csv = "\"ci: Update pipeline\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .ci)
        XCTAssertEqual(result.message, "Update pipeline")
    }

    func test_given_build_commit_when_extractGitCommit_then_returns_build_type() throws {
        // GIVEN
        let csv = "\"build: Configure webpack\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .build)
        XCTAssertEqual(result.message, "Configure webpack")
    }

    func test_given_unknown_commit_type_when_extractGitCommit_then_returns_other_type() throws {
        // GIVEN
        let csv = "\"Random commit message\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .other)
        XCTAssertEqual(result.message, "Random commit message")
    }

    // MARK: - Breaking Change Tests

    func test_given_breaking_change_text_in_subject_when_extractGitCommit_then_keeps_feat_type() throws {
        // GIVEN
        let csv = "\"feat: Add new API BREAKING CHANGE: API v1 removed\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add new API BREAKING CHANGE: API v1 removed")
    }

    func test_given_breaking_change_footer_in_body_when_extractGitCommit_then_returns_breaking_type() throws {
        // GIVEN
        let csv = "feat: Add new API\u{1f}hash\u{1f}short\u{1f}2024-01-15\u{1f}Details\n\nBREAKING CHANGE: API v1 removed"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .breaking)
        XCTAssertEqual(result.message, "Add new API")
    }

    func test_given_breaking_change_hyphen_footer_in_body_when_extractGitCommit_then_returns_breaking_type(
    ) throws {
        // GIVEN
        let csv = "fix: Drop v1\u{1f}hash\u{1f}short\u{1f}2024-01-15\u{1f}BREAKING-CHANGE: v1 removed"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .breaking)
        XCTAssertEqual(result.message, "Drop v1")
    }

    func test_given_docs_mentioning_breaking_change_when_extractGitCommit_then_returns_docs_type() throws {
        // GIVEN
        let csv = "docs: mention breaking change\u{1f}hash\u{1f}short\u{1f}2024-01-15\u{1f}"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .docs)
        XCTAssertEqual(result.message, "mention breaking change")
    }

    func test_given_exclamation_later_in_subject_when_extractGitCommit_then_keeps_real_type() throws {
        // GIVEN
        let csv = "fix: handle foo!: bar\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .fix)
        XCTAssertEqual(result.message, "handle foo!: bar")
    }

    func test_given_commit_with_exclamation_mark_when_extractGitCommit_then_returns_breaking_type() throws {
        // GIVEN
        let csv = "\"feat!: Remove deprecated API\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .breaking)
        XCTAssertEqual(result.message, "Remove deprecated API")
    }

    func test_given_commit_with_scope_and_exclamation_when_extractGitCommit_then_returns_breaking_type(
    ) throws {
        // GIVEN
        let csv = "\"feat(api)!: Change authentication method\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .breaking)
        XCTAssertEqual(result.message, "Change authentication method")
    }

    // MARK: - Scope Tests

    func test_given_commit_with_scope_when_extractGitCommit_then_parses_correctly() throws {
        // GIVEN
        let csv = "\"feat(auth): Add OAuth support\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add OAuth support")
    }

    func test_given_commit_with_scope_and_multiple_words_when_extractGitCommit_then_parses_correctly() throws {
        // GIVEN
        let csv = "\"fix(user-profile): Correct avatar upload\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .fix)
        XCTAssertEqual(result.message, "Correct avatar upload")
    }

    // MARK: - Emoji Removal Tests

    func test_given_commit_with_emoji_when_extractGitCommit_then_removes_emoji() throws {
        // GIVEN
        let csv = "\"✨ feat: Add new feature\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add new feature")
    }

    func test_given_commit_with_multiple_emojis_when_extractGitCommit_then_removes_all_emojis() throws {
        // GIVEN
        let csv = "\"🔥 fix: critical bug 🐛 resolved ✅\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .fix)
        XCTAssertEqual(result.message, "critical bug  resolved")
    }

    func test_given_commit_with_emoji_and_exclamation_when_extractGitCommit_then_parses_correctly() throws {
        // GIVEN
        let csv = "\"🚀 fix!: critical security patch\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .breaking)
        XCTAssertEqual(result.message, "critical security patch")
    }

    // MARK: - Quote Handling Tests

    func test_given_commit_with_double_quotes_when_extractGitCommit_then_removes_quotes() throws {
        // GIVEN
        let csv = "\"feat: Add feature\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.message, "Add feature")
    }

    func test_given_commit_without_quotes_when_extractGitCommit_then_parses_correctly() throws {
        // GIVEN
        let csv = "feat: Add feature\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add feature")
    }

    // MARK: - Whitespace Handling Tests

    func test_given_commit_with_leading_whitespace_when_extractGitCommit_then_trims_whitespace() throws {
        // GIVEN
        let csv = "\"  feat: Add feature  \"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add feature")
    }

    func test_given_commit_with_extra_spaces_after_colon_when_extractGitCommit_then_trims_message() throws {
        // GIVEN
        let csv = "\"feat:    Add feature\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add feature")
    }

    // MARK: - Edge Cases

    func test_given_commit_with_no_colon_when_extractGitCommit_then_treats_as_other() throws {
        // GIVEN
        let csv = "\"Some commit without conventional format\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .other)
        XCTAssertEqual(result.message, "Some commit without conventional format")
    }

    func test_given_commit_with_colon_in_message_when_extractGitCommit_then_parses_correctly() throws {
        // GIVEN
        let csv = "\"feat: Add feature: advanced mode\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "Add feature: advanced mode")
    }

    func test_given_commit_with_special_characters_when_extractGitCommit_then_preserves_them() throws {
        // GIVEN
        let csv = "\"fix: Resolve issue #123 (v2.0.0)\"\u{1f}hash\u{1f}short\u{1f}2024-01-15"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .fix)
        XCTAssertEqual(result.message, "Resolve issue #123 (v2.0.0)")
    }

    func test_given_subject_with_semicolon_when_extractGitCommit_then_keeps_fields_and_full_message() throws {
        // GIVEN
        let csv = "feat: add a; b\u{1f}abc123def456\u{1f}abc123d\u{1f}2024-01-15\u{1f}"

        // WHEN
        let result = try useCase.extractGitCommit(fromLine: csv)

        // THEN
        XCTAssertEqual(result.type, .feat)
        XCTAssertEqual(result.message, "add a; b")
        XCTAssertEqual(result.hash, "abc123def456")
        XCTAssertEqual(result.shortHash, "abc123d")
        XCTAssertEqual(result.date, "2024-01-15")
    }

    // MARK: - Real-World Commit Examples

    func test_given_real_world_commits_when_extractGitCommit_then_parses_correctly() throws {
        let testCases: [(csv: String, expectedType: CommitType, expectedMessage: String)] = [
            ("\"🎉 feat: begin a project\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .feat, "begin a project"),
            (
                "\"🔖 chore: release/version tags\"\u{1f}hash\u{1f}short\u{1f}2024-01-15",
                .chore,
                "release/version tags"
            ),
            (
                "\"🚧 wip: work in progress\"\u{1f}hash\u{1f}short\u{1f}2024-01-15",
                .other,
                "wip: work in progress"
            ),
            ("\"💚 fix: fix CI build\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .fix, "fix CI build"),
            (
                "\"📌 chore: pin dependencies\"\u{1f}hash\u{1f}short\u{1f}2024-01-15",
                .chore,
                "pin dependencies"
            ),
            (
                "\"👷 ci: add or update CI build system\"\u{1f}hash\u{1f}short\u{1f}2024-01-15",
                .ci,
                "add or update CI build system"
            ),
            ("\"📈 feat: add analytics\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .feat, "add analytics"),
            ("\"✏️ fix: fix typos\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .fix, "fix typos"),
            ("\"⏪️ revert: revert changes\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .revert, "revert changes"),
            ("\"📄 chore: add license\"\u{1f}hash\u{1f}short\u{1f}2024-01-15", .chore, "add license")
        ]

        for (csv, expectedType, expectedMessage) in testCases {
            // WHEN
            let result = try useCase.extractGitCommit(fromLine: csv)

            // THEN
            XCTAssertEqual(result.type, expectedType, "Failed for input: '\(csv)'")
            XCTAssertEqual(result.message, expectedMessage, "Failed for input: '\(csv)'")
        }
    }
}
