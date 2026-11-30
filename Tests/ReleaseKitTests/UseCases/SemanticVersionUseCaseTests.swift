import XCTest
@testable import GitCommandLine
@testable import ReleaseKit

final class SemanticVersionUseCaseTests: XCTestCase {
    // MARK: - parseVersion Tests

    func test_given_simple_version_when_parseVersion_then_returns_correct_semantic_version() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1.2.3"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 1)
        XCTAssertEqual(result.minor, 2)
        XCTAssertEqual(result.patch, 3)
    }

    func test_given_version_with_lowercase_v_prefix_when_parseVersion_then_strips_prefix_and_parses() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "v1.2.3"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 1)
        XCTAssertEqual(result.minor, 2)
        XCTAssertEqual(result.patch, 3)
    }

    func test_given_version_with_uppercase_V_prefix_when_parseVersion_then_strips_prefix_and_parses() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "V2.5.7"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 2)
        XCTAssertEqual(result.minor, 5)
        XCTAssertEqual(result.patch, 7)
    }

    func test_given_zero_version_when_parseVersion_then_returns_all_zeros() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "0.0.0"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 0)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_given_major_version_only_when_parseVersion_then_returns_correct_major() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "10.0.0"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 10)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_given_large_version_numbers_when_parseVersion_then_parses_correctly() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "123.456.789"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 123)
        XCTAssertEqual(result.minor, 456)
        XCTAssertEqual(result.patch, 789)
    }

    func test_given_invalid_tag_with_two_components_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1.2"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_invalid_tag_with_four_components_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1.2.3.4"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_invalid_tag_with_non_numeric_major_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "a.2.3"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_invalid_tag_with_non_numeric_minor_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1.b.3"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_invalid_tag_with_non_numeric_patch_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1.2.c"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_empty_tag_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = ""

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            let expected = "Invalid version format: ''. Expected MAJOR.MINOR.PATCH."
            XCTAssertTrue(releaseError.reason == expected)
        }
    }

    func test_given_tag_with_only_v_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "v"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(tag))
        }
    }

    func test_given_tag_with_negative_numbers_when_parseVersion_then_parses_as_is() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "-1.2.3"

        // WHEN
        // Note: The current implementation doesn't validate for negative numbers
        // Swift's Int() initializer will parse negative numbers successfully
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, -1)
        XCTAssertEqual(result.minor, 2)
        XCTAssertEqual(result.patch, 3)
    }

    func test_given_tag_with_spaces_when_parseVersion_then_throws_error() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let tag = "1 . 2 . 3"

        // WHEN & THEN
        XCTAssertThrowsError(try useCase.parseVersion(from: tag)) { error in
            guard (error as? ReleaseKitError)?.code == .invalidVersionFormat else {
                XCTFail("Expected ReleaseKitError with code .invalidVersionFormat, got \(error)")
                return
            }
        }
    }

    // MARK: - determineBumpType Tests - Breaking Changes

    func test_given_breaking_change_text_in_feat_message_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add new feature with breaking change",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_uppercase_breaking_change_text_in_feat_message_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature with BREAKING CHANGE",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_breaking_change_text_in_refactor_message_when_determineBumpType_then_ignores_text_and_returns_nil(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "refactor: Breaking Change in implementation",
                type: .refactor,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_breaking_change_text_in_fix_message_with_feat_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: breaking change in API",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    // MARK: - determineBumpType Tests - Feature Commits

    func test_given_feat_commit_when_determineBumpType_then_returns_minor() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add new feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_multiple_feat_commits_when_determineBumpType_then_returns_minor() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature 1",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "feat: add feature 2",
                type: .feat,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_feat_and_chore_commits_when_determineBumpType_then_returns_minor() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "chore: update dependencies",
                type: .chore,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    // MARK: - determineBumpType Tests - Fix Commits

    func test_given_fix_commit_when_determineBumpType_then_returns_patch() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .patch)
    }

    func test_given_perf_commit_when_determineBumpType_then_returns_patch() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "perf: improve performance",
                type: .perf,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .patch)
    }

    func test_given_multiple_fix_commits_when_determineBumpType_then_returns_patch() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "fix: resolve bug 1",
                type: .fix,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: resolve bug 2",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .patch)
    }

    func test_given_fix_and_perf_commits_when_determineBumpType_then_returns_patch() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "perf: improve performance",
                type: .perf,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .patch)
    }

    // MARK: - determineBumpType Tests - Other Commit Types

    func test_given_chore_commit_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "chore: update dependencies",
                type: .chore,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_docs_commit_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "docs: update documentation",
                type: .docs,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_test_commit_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "test: add tests",
                type: .test,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_style_commit_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "style: format code",
                type: .style,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_refactor_commit_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "refactor: restructure code",
                type: .refactor,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    func test_given_empty_commits_array_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits: [GitCommit] = []

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    // MARK: - determineBumpType Tests - Priority and Mixed Scenarios

    func test_given_breaking_change_text_in_fix_and_feat_commits_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: breaking change in fix",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_feat_and_fix_commits_when_determineBumpType_then_returns_minor() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_fix_and_chore_commits_when_determineBumpType_then_returns_patch() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "chore: update dependencies",
                type: .chore,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .patch)
    }

    func test_given_breaking_change_text_in_first_feat_message_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: breaking change here",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            ),
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "ghi789",
                shortHash: "ghi",
                date: "2024-01-03"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_breaking_change_text_in_last_chore_message_when_determineBumpType_then_ignores_text_and_returns_minor(
    ) {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: resolve bug",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            ),
            GitCommit(
                message: "chore: breaking change in dependencies",
                type: .chore,
                hash: "ghi789",
                shortHash: "ghi",
                date: "2024-01-03"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_only_non_version_bump_commits_when_determineBumpType_then_returns_nil() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "chore: update config",
                type: .chore,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "docs: update readme",
                type: .docs,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            ),
            GitCommit(
                message: "style: format code",
                type: .style,
                hash: "ghi789",
                shortHash: "ghi",
                date: "2024-01-03"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertNil(result)
    }

    // MARK: - Protocol Conformance Tests

    func test_given_protocol_reference_when_parseVersion_then_works_correctly() throws {
        // GIVEN
        let useCase: SemanticVersionUseCase = SemanticVersionUseCaseDefault()
        let tag = "3.4.5"

        // WHEN
        let result = try useCase.parseVersion(from: tag)

        // THEN
        XCTAssertEqual(result.major, 3)
        XCTAssertEqual(result.minor, 4)
        XCTAssertEqual(result.patch, 5)
    }

    func test_given_protocol_reference_when_determineBumpType_then_works_correctly() {
        // GIVEN
        let useCase: SemanticVersionUseCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add feature",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    // MARK: - Real World Scenarios

    func test_given_typical_release_commits_when_determineBumpType_then_determines_correct_bump() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let commits = [
            GitCommit(
                message: "feat: add user authentication",
                type: .feat,
                hash: "abc123",
                shortHash: "abc",
                date: "2024-01-01"
            ),
            GitCommit(
                message: "fix: resolve login issue",
                type: .fix,
                hash: "def456",
                shortHash: "def",
                date: "2024-01-02"
            ),
            GitCommit(
                message: "docs: update API documentation",
                type: .docs,
                hash: "ghi789",
                shortHash: "ghi",
                date: "2024-01-03"
            ),
            GitCommit(
                message: "test: add integration tests",
                type: .test,
                hash: "jkl012",
                shortHash: "jkl",
                date: "2024-01-04"
            )
        ]

        // WHEN
        let result = useCase.determineBumpType(from: commits)

        // THEN
        XCTAssertEqual(result, .minor)
    }

    func test_given_various_valid_version_tags_when_parseVersion_then_parses_all_correctly() throws {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()
        let testCases: [(tag: String, expected: (Int, Int, Int))] = [
            ("0.0.1", (0, 0, 1)),
            ("0.1.0", (0, 1, 0)),
            ("1.0.0", (1, 0, 0)),
            ("v1.2.3", (1, 2, 3)),
            ("V4.5.6", (4, 5, 6)),
            ("10.20.30", (10, 20, 30)),
            ("99.99.99", (99, 99, 99))
        ]

        // WHEN & THEN
        for testCase in testCases {
            let result = try useCase.parseVersion(from: testCase.tag)
            XCTAssertEqual(result.major, testCase.expected.0, "Failed for tag: \(testCase.tag)")
            XCTAssertEqual(result.minor, testCase.expected.1, "Failed for tag: \(testCase.tag)")
            XCTAssertEqual(result.patch, testCase.expected.2, "Failed for tag: \(testCase.tag)")
        }
    }

    func test_given_sendable_protocol_conformance_when_used_in_concurrent_context_then_compiles() {
        // GIVEN
        let useCase = SemanticVersionUseCaseDefault()

        // WHEN & THEN
        // This test verifies that the protocol conforms to Sendable
        // If it compiles, the test passes
        let _: any SemanticVersionUseCase = useCase
    }
}
