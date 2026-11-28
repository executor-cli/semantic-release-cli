import XCTest
@testable import ReleaseKit

final class ChangeLogTitleUseCaseTests: XCTestCase {
    // MARK: - makeTitle Tests

    func test_given_simple_tag_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0 [skip ci]")
    }

    func test_given_simple_tag_when_makeTitle_and_do_not_skip_ci_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: false, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0")
    }

    func test_given_tag_with_v_prefix_when_makeTitle_then_includes_prefix_in_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "v2.3.4"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): v2.3.4 [skip ci]")
    }

    func test_given_tag_with_uppercase_V_prefix_when_makeTitle_then_includes_prefix_in_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "V3.0.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): V3.0.0 [skip ci]")
    }

    func test_given_major_version_bump_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "2.0.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 2.0.0 [skip ci]")
    }

    func test_given_minor_version_bump_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.5.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.5.0 [skip ci]")
    }

    func test_given_patch_version_bump_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.1"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.1 [skip ci]")
    }

    func test_given_zero_version_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "0.0.0"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 0.0.0 [skip ci]")
    }

    func test_given_pre_release_tag_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.0-beta.1"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0-beta.1 [skip ci]")
    }

    func test_given_tag_with_build_metadata_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.0+20240101"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0+20240101 [skip ci]")
    }

    func test_given_tag_with_pre_release_and_metadata_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.0.0-alpha.1+build.123"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0-alpha.1+build.123 [skip ci]")
    }

    func test_given_double_digit_version_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "10.20.30"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 10.20.30 [skip ci]")
    }

    func test_given_triple_digit_version_when_makeTitle_then_returns_correct_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "123.456.789"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 123.456.789 [skip ci]")
    }

    func test_given_empty_tag_when_makeTitle_then_returns_title_with_empty_tag() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = ""

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release):  [skip ci]")
    }

    // MARK: - Title Format Tests

    func test_given_any_tag_when_makeTitle_then_title_starts_with_chore_release() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.2.3"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertTrue(result.hasPrefix("chore(release):"))
    }

    func test_given_any_tag_when_makeTitle_then_title_ends_with_skip_ci() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "1.2.3"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertTrue(result.hasSuffix("[skip ci]"))
    }

    func test_given_any_tag_when_makeTitle_then_title_contains_tag() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "5.6.7"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertTrue(result.contains(tag))
    }

    func test_given_tag_with_special_characters_when_makeTitle_then_includes_characters_in_title() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "v1.0.0-rc.1+build.2024"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): v1.0.0-rc.1+build.2024 [skip ci]")
        XCTAssertTrue(result.contains("v1.0.0-rc.1+build.2024"))
    }

    func test_given_multiple_calls_with_same_tag_when_makeTitle_then_returns_consistent_results() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = "3.2.1"

        // WHEN
        let result1 = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)
        let result2 = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)
        let result3 = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result1, result2)
        XCTAssertEqual(result2, result3)
        XCTAssertEqual(result1, "chore(release): 3.2.1 [skip ci]")
    }

    func test_given_multiple_calls_with_different_tags_when_makeTitle_then_returns_different_results() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()

        // WHEN
        let result1 = try useCase.makeTitle(usingTag: "1.0.0", skipCI: true, skipCILabel: nil)
        let result2 = try useCase.makeTitle(usingTag: "2.0.0", skipCI: true, skipCILabel: nil)
        let result3 = try useCase.makeTitle(usingTag: "3.0.0", skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertNotEqual(result1, result2)
        XCTAssertNotEqual(result2, result3)
        XCTAssertNotEqual(result1, result3)
    }

    // MARK: - Protocol Conformance Tests

    func test_given_protocol_reference_when_makeTitle_then_works_correctly() throws {
        // GIVEN
        let useCase: ChangeLogTitleUseCase = ChangeLogTitleUseCaseDefault()
        let tag = "4.5.6"

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 4.5.6 [skip ci]")
    }

    // MARK: - Custom skip-CI label

    func test_given_custom_label_when_makeTitle_with_skip_ci_then_uses_custom_label() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()

        // WHEN
        let result = try useCase.makeTitle(usingTag: "1.0.0", skipCI: true, skipCILabel: "[skip actions]")

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0 [skip actions]")
    }

    func test_given_custom_label_and_skip_ci_false_when_makeTitle_then_no_label_appended() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()

        // WHEN
        let result = try useCase.makeTitle(usingTag: "1.0.0", skipCI: false, skipCILabel: "[skip actions]")

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0")
    }

    func test_given_nil_label_when_makeTitle_with_skip_ci_then_uses_default_label() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()

        // WHEN
        let result = try useCase.makeTitle(usingTag: "1.0.0", skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release): 1.0.0 [skip ci]")
    }

    // MARK: - Real World Scenarios

    func test_given_realistic_version_sequence_when_makeTitle_then_generates_correct_titles() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let versions = [
            "0.1.0",
            "0.2.0",
            "0.10.0",
            "1.0.0",
            "1.1.0",
            "1.1.1",
            "2.0.0"
        ]

        // WHEN & THEN
        for version in versions {
            let result = try useCase.makeTitle(usingTag: version, skipCI: true, skipCILabel: nil)
            XCTAssertEqual(result, "chore(release): \(version) [skip ci]")
        }
    }

    func test_given_various_pre_release_tags_when_makeTitle_then_generates_correct_titles() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tags = [
            "1.0.0-alpha",
            "1.0.0-alpha.1",
            "1.0.0-beta",
            "1.0.0-beta.2",
            "1.0.0-rc.1"
        ]

        // WHEN & THEN
        for tag in tags {
            let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)
            XCTAssertEqual(result, "chore(release): \(tag) [skip ci]")
        }
    }

    func test_given_tag_with_whitespace_when_makeTitle_then_includes_whitespace() throws {
        // GIVEN
        let useCase = ChangeLogTitleUseCaseDefault()
        let tag = " 1.0.0 "

        // WHEN
        let result = try useCase.makeTitle(usingTag: tag, skipCI: true, skipCILabel: nil)

        // THEN
        XCTAssertEqual(result, "chore(release):  1.0.0  [skip ci]")
    }
}
