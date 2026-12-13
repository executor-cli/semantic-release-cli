import CascadeKit
import FileSystemKit
import XCTest
@testable import GitCommandLine

private final class GitCommandExecutableMock: GitCommandExecutable, @unchecked Sendable {
    var returnValue = ""
    var throwableError: Error?
    var closure: (([String], AbsolutePath?, Bool) throws -> String)?
    private(set) var receivedArguments: [[String]] = []

    func execute(_ arguments: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        receivedArguments.append(arguments)
        if let throwableError {
            throw throwableError
        }
        if let closure {
            return try closure(arguments, currentDirectory, verbose)
        }
        return returnValue
    }
}

private enum DiffOutput {
    /// Mock closure: every `rev-parse --verify` succeeds (refs exist); `diff` returns `output`.
    static func allRefsExist(_ output: String) -> ([String], AbsolutePath?, Bool) throws -> String {
        { arguments, _, _ in
            arguments.first == "rev-parse" ? "abc123\n" : output
        }
    }
}

final class GitBranchComparisonServiceTests: XCTestCase {
    func test_given_existing_branches_when_compare_then_runs_two_dot_name_status_diff() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = DiffOutput.allRefsExist("")
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            _ = try sut.compare(source: "feature", target: "main", currentDirectory: nil, verbose: false)

            XCTAssertTrue(mock.receivedArguments.contains(["diff", "--name-status", "-M", "main..feature"]))
        }
    }

    func test_given_target_missing_locally_when_compare_then_falls_back_to_origin_ref() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            guard arguments.first == "rev-parse" else { return "" }

            switch arguments.last {
            case "main^{commit}": return "" // not present locally
            case "origin/main^{commit}": return "abc123\n" // remote-tracking ref present
            case "feature^{commit}": return "abc123\n"
            default: return ""
            }
        }
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            _ = try sut.compare(source: "feature", target: "main", currentDirectory: nil, verbose: false)

            XCTAssertTrue(mock.receivedArguments.contains([
                "diff",
                "--name-status",
                "-M",
                "origin/main..feature"
            ]))
        }
    }

    func test_given_detached_head_source_when_compare_then_falls_back_to_head() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = { arguments, _, _ in
            guard arguments.first == "rev-parse" else { return "" }

            // Only the target and HEAD resolve; the source branch name does not (detached HEAD).
            switch arguments.last {
            case "main^{commit}": return "abc123\n"
            case "HEAD^{commit}": return "def456\n"
            default: return ""
            }
        }
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            _ = try sut.compare(source: "chore/x", target: "main", currentDirectory: nil, verbose: false)

            XCTAssertTrue(mock.receivedArguments.contains(["diff", "--name-status", "-M", "main..HEAD"]))
        }
    }

    func test_given_name_status_output_when_compare_then_categorizes_changes() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = DiffOutput.allRefsExist([
            "A\tadded.txt",
            "M\tmodified.swift",
            "D\tdeleted.txt",
            "R100\told.swift\tnew.swift"
        ].joined(separator: "\n"))
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            let result = try sut.compare(
                source: "feature",
                target: "main",
                currentDirectory: nil,
                verbose: false
            )

            XCTAssertEqual(result.source, "feature")
            XCTAssertEqual(result.target, "main")
            XCTAssertEqual(result.changes.count, 4)
            XCTAssertEqual(result.added.map(\.path), ["added.txt"])
            XCTAssertEqual(result.modified.map(\.path), ["modified.swift"])
            XCTAssertEqual(result.deleted.map(\.path), ["deleted.txt"])
            XCTAssertEqual(result.renamed.first?.originalPath, "old.swift")
            XCTAssertEqual(result.renamed.first?.path, "new.swift")
        }
    }

    func test_given_malformed_lines_when_compare_then_skips_them() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = DiffOutput
            .allRefsExist(["A\tgood.txt", "garbage-without-tab", ""].joined(separator: "\n"))
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            let result = try sut.compare(
                source: "feature",
                target: "main",
                currentDirectory: nil,
                verbose: false
            )

            XCTAssertEqual(result.changes.map(\.path), ["good.txt"])
        }
    }

    func test_given_empty_output_when_compare_then_returns_empty_comparison() throws {
        let mock = GitCommandExecutableMock()
        mock.closure = DiffOutput.allRefsExist("")
        try withDependencies {
            $0.gitExecutable = mock
        } operation: {
            let sut = GitBranchComparisonServiceDefault()

            let result = try sut.compare(source: "a", target: "b", currentDirectory: nil, verbose: false)

            XCTAssertTrue(result.changes.isEmpty)
        }
    }
}
