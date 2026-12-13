import FileSystemKit
import Foundation
import XCTest
@testable import ReleaseKit

private final class FileManagerMock: FileManagerProtocol, @unchecked Sendable {
    // MARK: - currentDirectoryPath

    var currentDirectoryPathCallsCount = 0
    var currentDirectoryPathCalled: Bool {
        currentDirectoryPathCallsCount > 0
    }

    var underlyingCurrentDirectoryPath: String!
    var currentDirectoryPath: String {
        underlyingCurrentDirectoryPath
    }

    var fileExistsAtPathCallsCount = 0
    var fileExistsAtPathCalled: Bool {
        fileExistsAtPathCallsCount > 0
    }

    var fileExistsAtPathReceivedPath: String?
    var fileExistsAtPathReceivedInvocations: [String] = []
    var fileExistsAtPathReturnValue: Bool = false
    var fileExistsAtPathClosure: ((String) -> Bool)?

    func fileExists(atPath path: String) -> Bool {
        fileExistsAtPathCallsCount += 1
        fileExistsAtPathReceivedPath = path
        fileExistsAtPathReceivedInvocations.append(path)
        return fileExistsAtPathClosure.map { $0(path) } ?? fileExistsAtPathReturnValue
    }

    var createFileCallsCount = 0
    var createFileCalled: Bool {
        createFileCallsCount > 0
    }

    var createFileReceivedArguments: (path: String, data: Data?, attr: [FileAttributeKey: Any]?)?
    var createFileReturnValue: Bool = true

    func createFile(atPath path: String, contents data: Data?, attributes attr: [FileAttributeKey: Any]?)
        -> Bool {
        createFileCallsCount += 1
        createFileReceivedArguments = (path: path, data: data, attr: attr)
        return createFileReturnValue
    }

    var removeItemAtPathCallsCount = 0
    var removeItemAtPathThrowableError: Error?

    func removeItem(atPath path: String) throws {
        removeItemAtPathCallsCount += 1
        if let error = removeItemAtPathThrowableError {
            throw error
        }
    }

    var removeItemAtURLCallsCount = 0
    var removeItemAtURLThrowableError: Error?

    func removeItem(at URL: URL) throws {
        removeItemAtURLCallsCount += 1
        if let error = removeItemAtURLThrowableError {
            throw error
        }
    }

    var contentsAtPathCallsCount = 0
    var contentsAtPathReceivedPath: String?
    var contentsAtPathReturnValue: Data?

    func contents(atPath path: String) -> Data? {
        contentsAtPathCallsCount += 1
        contentsAtPathReceivedPath = path
        return contentsAtPathReturnValue
    }

    var isDirectoryCallsCount = 0
    var isDirectoryReturnValue: Bool = false

    func isDirectory(at url: URL) -> Bool {
        isDirectoryCallsCount += 1
        return isDirectoryReturnValue
    }

    var contentsOfDirectoryCallsCount = 0
    var contentsOfDirectoryReturnValue: [URL] = []
    var contentsOfDirectoryThrowableError: Error?

    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        contentsOfDirectoryCallsCount += 1
        if let error = contentsOfDirectoryThrowableError {
            throw error
        }
        return contentsOfDirectoryReturnValue
    }

    var createDirectoryCallsCount = 0
    var createDirectoryThrowableError: Error?

    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {
        createDirectoryCallsCount += 1
        if let error = createDirectoryThrowableError {
            throw error
        }
    }

    var moveItemCallsCount = 0
    var moveItemThrowableError: Error?

    func moveItem(atPath srcPath: String, toPath dstPath: String) throws {
        moveItemCallsCount += 1
        if let error = moveItemThrowableError {
            throw error
        }
    }

    func createDirectory(
        at path: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {}

    func copyItem(atPath srcPath: String, toPath dstPath: String) throws {}

    func pathForCLI(withName name: String) -> String? {
        nil
    }
}

enum ChangeLogWriterTestError: Error {
    case readFailed
    case writeFailed
}

final class ChangeLogWriterTests: XCTestCase {
    private var tempDirectory: URL!
    private var testFilePath: AbsolutePath!

    override func setUp() {
        super.setUp()
        tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString
        )
        try? FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        testFilePath = try! AbsolutePath(validating: tempDirectory.appendingPathComponent("CHANGELOG.md")
            .path
        )
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        tempDirectory = nil
        testFilePath = nil
        super.tearDown()
    }

    // MARK: - write Tests - New File

    func test_given_new_file_when_write_then_creates_file_with_changelog() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = "# 1.0.0 (2024-01-01)\n\n## Features\n- Initial release\n"

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        XCTAssertTrue(fileManager.fileExistsAtPathCalled)
        XCTAssertEqual(fileManager.fileExistsAtPathReceivedPath, testFilePath.pathString)

        // Verify file was written
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }

    func test_given_new_file_and_simple_changelog_when_write_then_writes_correctly() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = "Simple changelog content"

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }

    func test_given_new_file_and_empty_changelog_when_write_then_creates_empty_file() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = ""

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, "")
    }

    func test_given_new_file_and_multiline_changelog_when_write_then_preserves_formatting() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = """
        # 2.0.0 (2024-01-15)

        ## Breaking Changes
        - Removed deprecated API

        ## Features
        - Added new authentication
        - Improved performance

        ## Bug Fixes
        - Fixed login issue
        """

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }

    // MARK: - write Tests - Existing File

    func test_given_existing_file_when_write_then_prepends_new_changelog() throws {
        // GIVEN
        let existingContent = "# 1.0.0 (2024-01-01)\n\n## Features\n- Initial release\n"
        try existingContent.write(to: testFilePath.path, atomically: true, encoding: .utf8)

        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = true
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let newChangeLog = "# 1.1.0 (2024-01-15)\n\n## Features\n- New feature\n\n"

        // WHEN
        try writer.write(changeLog: newChangeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)

        let expectedContent = newChangeLog + existingContent
        XCTAssertNotNil(writtenContent)
        XCTAssertEqual(writtenContent, expectedContent)
        XCTAssertTrue(try XCTUnwrap(writtenContent?.contains("1.1.0")))
        XCTAssertTrue(try XCTUnwrap(writtenContent?.contains("1.0.0")))
    }

    func test_given_existing_file_with_multiple_versions_when_write_then_prepends() throws {
        // GIVEN
        let existingContent = """
        # 1.1.0 (2024-01-10)

        ## Features
        - Feature A

        # 1.0.0 (2024-01-01)

        ## Features
        - Initial release

        """
        try existingContent.write(to: testFilePath.path, atomically: true, encoding: .utf8)

        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = true
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let newChangeLog = """
        # 1.2.0 (2024-01-20)

        ## Features
        - Feature B


        """

        // WHEN
        try writer.write(changeLog: newChangeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)

        let expectedContent = newChangeLog + existingContent
        XCTAssertNotNil(writtenContent)
        XCTAssertEqual(writtenContent, expectedContent)

        // Verify all three versions are present in correct order
        XCTAssertTrue(try XCTUnwrap(writtenContent?.contains("1.2.0")))
        XCTAssertTrue(try XCTUnwrap(writtenContent?.contains("1.1.0")))
        XCTAssertTrue(try XCTUnwrap(writtenContent?.contains("1.0.0")))
    }

    func test_given_existing_empty_file_when_write_then_writes_new_changelog() throws {
        // GIVEN
        try "".write(to: testFilePath.path, atomically: true, encoding: .utf8)

        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = true
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let newChangeLog = "# 1.0.0 (2024-01-01)\n\n## Features\n- Initial release\n"

        // WHEN
        try writer.write(changeLog: newChangeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, newChangeLog)
    }

    // MARK: - Error Handling Tests

    func test_given_file_read_fails_when_write_then_throws_couldNotReadDataFromFile_error() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = true

        // Create a file path that doesn't exist to trigger read error
        let nonExistentPath = try AbsolutePath(
            validating: tempDirectory.appendingPathComponent("nonexistent.md").path
        )

        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = "# 1.0.0\n"

        // WHEN/THEN
        XCTAssertThrowsError(try writer.write(changeLog: changeLog, file: nonExistentPath)) { error in
            guard let releaseError = error as? ReleaseKitError,
                  releaseError.code == .couldNotReadDataFromFile else {
                XCTFail("Expected ReleaseKitError with code .couldNotReadDataFromFile but got \(error)")
                return
            }

            XCTAssertTrue(releaseError.reason.contains(nonExistentPath.pathString))
        }
    }

    func test_given_write_to_invalid_path_when_write_then_throws_couldNotWriteDataToFile_error() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false

        // Create an invalid path (directory that doesn't exist)
        let invalidPath = try AbsolutePath(
            validating: "/nonexistent/directory/that/does/not/exist/CHANGELOG.md"
        )

        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = "# 1.0.0\n"

        // WHEN/THEN
        XCTAssertThrowsError(try writer.write(changeLog: changeLog, file: invalidPath)) { error in
            guard (error as? ReleaseKitError)?.code == .couldNotWriteDataToFile else {
                XCTFail("Expected ReleaseKitError with code .couldNotWriteDataToFile but got \(error)")
                return
            }
        }
    }

    // MARK: - Integration Tests

    func test_given_real_filesystem_when_write_multiple_times_then_prepends_each_time() throws {
        // GIVEN
        let realFileManager = FileManager.default
        let writer = ChangeLogWriterDefault(fileManager: realFileManager)

        // WHEN - Write first version
        let changelog1 = """
        # 1.0.0 (2024-01-01)

        ## Features
        - Initial release


        """
        try writer.write(changeLog: changelog1, file: testFilePath)

        // Verify first write
        var currentData = try Data(contentsOf: testFilePath.path)
        var currentContent = try XCTUnwrap(String(data: currentData, encoding: .utf8))
        XCTAssertEqual(currentContent, changelog1)

        // WHEN - Write second version
        let changelog2 = """
        # 1.1.0 (2024-01-15)

        ## Features
        - New feature A


        """
        try writer.write(changeLog: changelog2, file: testFilePath)

        // Verify second write prepends to first
        currentData = try Data(contentsOf: testFilePath.path)
        currentContent = try XCTUnwrap(String(data: currentData, encoding: .utf8))
        let expectedAfterSecond = changelog2 + changelog1
        XCTAssertEqual(currentContent, expectedAfterSecond)

        // WHEN - Write third version
        let changelog3 = """
        # 1.2.0 (2024-01-30)

        ## Bug Fixes
        - Fixed critical bug


        """
        try writer.write(changeLog: changelog3, file: testFilePath)

        // THEN - Verify third write prepends to all previous
        let finalData = try Data(contentsOf: testFilePath.path)
        let finalContent = try XCTUnwrap(String(data: finalData, encoding: .utf8))

        // All versions should be present with newest first
        let expectedFinal = changelog3 + changelog2 + changelog1
        XCTAssertEqual(finalContent, expectedFinal)

        // Verify all three versions are present
        let lines = finalContent.split(separator: "\n").map(String.init)
        let versionHeaders = lines.filter { $0.hasPrefix("# ") }
        XCTAssertEqual(versionHeaders.count, 3)
        XCTAssertTrue(versionHeaders[0].contains("1.2.0"))
        XCTAssertTrue(versionHeaders[1].contains("1.1.0"))
        XCTAssertTrue(versionHeaders[2].contains("1.0.0"))
    }

    func test_given_unicode_content_when_write_then_preserves_unicode() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = """
        # 1.0.0 (2024-01-01)

        ## Features
        - Added emoji support 🎉
        - Improved internationalization: こんにちは, 你好, مرحبا
        - Special characters: ñ, é, ü, ß
        """

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }

    func test_given_special_markdown_when_write_then_preserves_markdown() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = """
        # 1.0.0 (2024-01-01)

        ## Features
        - **Bold** text
        - *Italic* text
        - `code` snippets
        - [Links](https://example.com)
        - > Blockquotes

        ```swift
        let code = "block"
        ```
        """

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }

    // MARK: - FileManager Integration Tests

    func test_given_fileExists_is_called_when_write_then_checks_file_existence() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)
        let changeLog = "# 1.0.0\n"

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        XCTAssertEqual(fileManager.fileExistsAtPathCallsCount, 1)
        XCTAssertEqual(fileManager.fileExistsAtPathReceivedPath, testFilePath.pathString)
    }

    func test_given_different_file_paths_when_write_then_writes_to_correct_paths() throws {
        // GIVEN
        let fileManager = FileManagerMock()
        fileManager.fileExistsAtPathReturnValue = false
        let writer = ChangeLogWriterDefault(fileManager: fileManager)

        let path1 = try AbsolutePath(validating: tempDirectory.appendingPathComponent("CHANGELOG1.md").path)
        let path2 = try AbsolutePath(validating: tempDirectory.appendingPathComponent("CHANGELOG2.md").path)

        // WHEN
        try writer.write(changeLog: "# Version 1", file: path1)
        try writer.write(changeLog: "# Version 2", file: path2)

        // THEN
        let content1 = try String(contentsOf: path1.path, encoding: .utf8)
        let content2 = try String(contentsOf: path2.path, encoding: .utf8)

        XCTAssertEqual(content1, "# Version 1")
        XCTAssertEqual(content2, "# Version 2")
    }

    func test_given_atomic_write_option_when_write_then_ensures_data_integrity() throws {
        // GIVEN
        let realFileManager = FileManager.default
        let writer = ChangeLogWriterDefault(fileManager: realFileManager)
        let changeLog = "# 1.0.0 (2024-01-01)\n\n## Features\n- Test atomic write\n"

        // WHEN
        try writer.write(changeLog: changeLog, file: testFilePath)

        // THEN
        // If atomic write worked, the file should exist and be complete
        XCTAssertTrue(realFileManager.fileExists(atPath: testFilePath.pathString))

        let writtenData = try Data(contentsOf: testFilePath.path)
        let writtenContent = String(data: writtenData, encoding: .utf8)
        XCTAssertEqual(writtenContent, changeLog)
    }
}
