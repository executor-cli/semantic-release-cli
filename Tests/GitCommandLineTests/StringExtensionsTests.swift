import XCTest
@testable import GitCommandLine

final class StringExtensionsTests: XCTestCase {
    // MARK: - removeEmoji Tests

    func test_given_string_without_emoji_when_removeEmoji_then_returns_same_string() {
        // GIVEN
        let input = "This is a normal string"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "This is a normal string")
    }

    func test_given_string_with_single_emoji_when_removeEmoji_then_removes_emoji() {
        // GIVEN
        let input = "Hello 👋 World"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Hello  World")
    }

    func test_given_string_with_multiple_emojis_when_removeEmoji_then_removes_all_emojis() {
        // GIVEN
        let input = "✨ feat: add new feature 🎉"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "feat: add new feature")
    }

    func test_given_string_with_emoji_at_start_when_removeEmoji_then_removes_emoji_and_trims() {
        // GIVEN
        let input = "🚀 Starting the app"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Starting the app")
    }

    func test_given_string_with_emoji_at_end_when_removeEmoji_then_removes_emoji_and_trims() {
        // GIVEN
        let input = "Finished successfully ✅"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Finished successfully")
    }

    func test_given_only_emoji_when_removeEmoji_then_returns_empty_string() {
        // GIVEN
        let input = "🎉🚀✨"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "")
    }

    func test_given_string_with_skin_tone_modifier_when_removeEmoji_then_removes_emoji() {
        // GIVEN
        let input = "Hello 👋🏻 there"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Hello  there")
    }

    func test_given_string_with_flag_emoji_when_removeEmoji_then_removes_flag() {
        // GIVEN
        let input = "France 🇫🇷 is nice"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "France  is nice")
    }

    func test_given_conventional_commit_with_emoji_when_removeEmoji_then_returns_clean_commit() {
        // GIVEN
        let input = "✨ feat: add authentication system"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "feat: add authentication system")
    }

    func test_given_string_with_various_emoji_types_when_removeEmoji_then_removes_all() {
        // GIVEN
        let input = "🔥 fix: critical bug 🐛 resolved ✅"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "fix: critical bug  resolved")
    }

    func test_given_string_with_emoji_presentation_selector_when_removeEmoji_then_removes_emoji() {
        // GIVEN
        let input = "Update ℹ️ information"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Update  information")
    }

    func test_given_string_with_variation_selector_when_removeEmoji_then_removes_selector() {
        // GIVEN
        // Variation selectors (U+FE00 to U+FE0F) modify the appearance of characters
        let input = "Text\u{FE0F} with selector"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Text with selector")
    }

    func test_given_string_with_leading_and_trailing_whitespace_when_removeEmoji_then_trims_whitespace() {
        // GIVEN
        let input = "  🎨 refactor: improve code style  "

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "refactor: improve code style")
    }

    func test_given_string_with_numbers_and_special_chars_when_removeEmoji_then_preserves_them() {
        // GIVEN
        let input = "🔢 Version 1.2.3 - fixes #123"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Version 1.2.3 - fixes #123")
    }

    func test_given_string_with_mixed_content_when_removeEmoji_then_only_removes_emojis() {
        // GIVEN
        let input = "💡 docs: update README with examples (v2.0.0) 📝"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "docs: update README with examples (v2.0.0)")
    }

    func test_given_empty_string_when_removeEmoji_then_returns_empty_string() {
        // GIVEN
        let input = ""

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "")
    }

    func test_given_string_with_only_whitespace_when_removeEmoji_then_returns_empty_string() {
        // GIVEN
        let input = "   "

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "")
    }

    func test_given_string_with_emoji_in_middle_when_removeEmoji_then_preserves_spaces() {
        // GIVEN
        let input = "before 🎯 after"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "before  after")
    }

    func test_given_real_world_commit_messages_when_removeEmoji_then_cleans_correctly() {
        // Test various real-world commit message patterns
        let testCases: [(input: String, expected: String)] = [
            ("🎉 feat: begin a project", "feat: begin a project"),
            ("🔖 chore: release/version tags", "chore: release/version tags"),
            ("🚧 wip: work in progress", "wip: work in progress"),
            ("💚 fix: fix CI build", "fix: fix CI build"),
            ("📌 chore: pin dependencies", "chore: pin dependencies"),
            ("👷 ci: add or update CI build system", "ci: add or update CI build system"),
            ("📈 feat: add analytics", "feat: add analytics"),
            ("✏️ fix: fix typos", "fix: fix typos"),
            ("⏪️ revert: revert changes", "revert: revert changes"),
            ("📄 chore: add license", "chore: add license")
        ]

        for (input, expected) in testCases {
            // WHEN
            let result = input.removeEmoji()

            // THEN
            XCTAssertEqual(result, expected, "Failed for input: '\(input)'")
        }
    }

    func test_given_string_with_zero_width_joiner_emoji_when_removeEmoji_then_removes_complex_emoji() {
        // GIVEN
        // Zero-width joiner emojis like family emoji: 👨‍👩‍👧‍👦
        let input = "Family 👨‍👩‍👧‍👦 emoji test"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        // Should remove the complex emoji
        XCTAssertFalse(result.contains("👨"))
        XCTAssertFalse(result.contains("👩"))
        XCTAssertFalse(result.contains("👧"))
        XCTAssertFalse(result.contains("👦"))
    }

    func test_given_string_with_textual_emoji_representation_when_removeEmoji_then_preserves_text() {
        // GIVEN
        let input = ":smile: and :heart: are text"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, ":smile: and :heart: are text")
    }

    func test_given_string_with_unicode_characters_when_removeEmoji_then_preserves_non_emoji_unicode() {
        // GIVEN
        let input = "Café résumé naïve"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "Café résumé naïve")
    }

    func test_given_string_with_chinese_characters_when_removeEmoji_then_preserves_characters() {
        // GIVEN
        let input = "你好世界 Hello World"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "你好世界 Hello World")
    }

    func test_given_string_with_japanese_characters_when_removeEmoji_then_preserves_characters() {
        // GIVEN
        let input = "こんにちは世界"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "こんにちは世界")
    }

    func test_given_string_with_arabic_characters_when_removeEmoji_then_preserves_characters() {
        // GIVEN
        let input = "مرحبا بالعالم"

        // WHEN
        let result = input.removeEmoji()

        // THEN
        XCTAssertEqual(result, "مرحبا بالعالم")
    }
}
