import XCTest
@testable import GitCommandLine

final class GitBranchComparisonUseCaseTests: XCTestCase {
    private let sut = GitBranchComparisonUseCaseDefault()

    func test_given_added_line_when_extract_then_returns_added() throws {
        let change = try sut.extractFileChange(fromLine: "A\tnew/file.txt")
        XCTAssertEqual(change.kind, .added)
        XCTAssertEqual(change.path, "new/file.txt")
        XCTAssertNil(change.originalPath)
    }

    func test_given_modified_line_when_extract_then_returns_modified() throws {
        let change = try sut.extractFileChange(fromLine: "M\tSources/App.swift")
        XCTAssertEqual(change.kind, .modified)
        XCTAssertEqual(change.path, "Sources/App.swift")
    }

    func test_given_deleted_line_when_extract_then_returns_deleted() throws {
        let change = try sut.extractFileChange(fromLine: "D\told/file.txt")
        XCTAssertEqual(change.kind, .deleted)
        XCTAssertEqual(change.path, "old/file.txt")
    }

    func test_given_renamed_line_when_extract_then_returns_renamed_with_both_paths() throws {
        let change = try sut.extractFileChange(fromLine: "R100\told/path.swift\tnew/path.swift")
        XCTAssertEqual(change.kind, .renamed)
        XCTAssertEqual(change.originalPath, "old/path.swift")
        XCTAssertEqual(change.path, "new/path.swift")
    }

    func test_given_copied_line_when_extract_then_returns_copied_with_both_paths() throws {
        let change = try sut.extractFileChange(fromLine: "C75\tsrc.txt\tcopy.txt")
        XCTAssertEqual(change.kind, .copied)
        XCTAssertEqual(change.originalPath, "src.txt")
        XCTAssertEqual(change.path, "copy.txt")
    }

    func test_given_type_changed_line_when_extract_then_returns_type_changed() throws {
        let change = try sut.extractFileChange(fromLine: "T\tlink.swift")
        XCTAssertEqual(change.kind, .typeChanged)
        XCTAssertEqual(change.path, "link.swift")
    }

    func test_given_unknown_status_when_extract_then_returns_unknown() throws {
        let change = try sut.extractFileChange(fromLine: "X\tmystery.txt")
        XCTAssertEqual(change.kind, .unknown)
        XCTAssertEqual(change.path, "mystery.txt")
    }

    func test_given_empty_line_when_extract_then_throws_emptyLine() {
        XCTAssertThrowsError(try sut.extractFileChange(fromLine: "   ")) { error in
            XCTAssertEqual(error as? GitBranchComparisonUseCaseError, .emptyLine)
        }
    }

    func test_given_status_without_path_when_extract_then_throws_missingPath() {
        XCTAssertThrowsError(try sut.extractFileChange(fromLine: "A")) { error in
            XCTAssertEqual(error as? GitBranchComparisonUseCaseError, .missingPath)
        }
    }

    func test_given_rename_without_destination_when_extract_then_throws_missingPath() {
        XCTAssertThrowsError(try sut.extractFileChange(fromLine: "R100\told.swift")) { error in
            XCTAssertEqual(error as? GitBranchComparisonUseCaseError, .missingPath)
        }
    }
}

extension GitBranchComparisonUseCaseError: Equatable {
    public static func == (
        lhs: GitBranchComparisonUseCaseError,
        rhs: GitBranchComparisonUseCaseError
    ) -> Bool {
        switch (lhs, rhs) {
        case (.emptyLine, .emptyLine), (.missingStatus, .missingStatus), (.missingPath, .missingPath):
            true
        default:
            false
        }
    }
}
