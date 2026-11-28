import CommandLineKitCompat
import ExecutorCore
import Foundation
import Testing
@testable import ReleaseKit

private final class PrinterSpy: Printer, @unchecked Sendable {
    var messages: [String] = []

    func print(_ string: String) {
        messages.append(string)
    }
}

/// Drives the real shell: the point of this type is what the spawned process sees, which a mocked runner
/// cannot show.
@Suite("ReleaseCommandExecutorDefault — real shell", .serialized)
struct ReleaseCommandExecutorTests {
    private let sut = ReleaseCommandExecutorDefault(printer: PrinterSpy())

    private func makeTemporaryDirectory(named name: String = UUID().uuidString) throws -> AbsolutePath {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        // /var vs /private/var: compare what the shell reports against the resolved path.
        return try AbsolutePath(validating: url.resolvingSymlinksInPath().path)
    }

    @Test("the script runs in currentDirectory")
    func runsInCurrentDirectory() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(atPath: directory.pathString) }

        let output = try sut.execute(script: "pwd", currentDirectory: directory, verbose: false)

        #expect(output == directory.pathString)
    }

    @Test("a relative script resolves against currentDirectory")
    func relativeScriptResolvesAgainstCurrentDirectory() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(atPath: directory.pathString) }
        let hook = directory.appending(component: "hook.sh")
        try "#!/bin/sh\necho bumped\n".write(toFile: hook.pathString, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hook.pathString)

        let output = try sut.execute(script: "./hook.sh", currentDirectory: directory, verbose: false)

        #expect(output == "bumped")
    }

    @Test("a directory containing a space and a quote is not mangled")
    func quotesTheDirectory() throws {
        let directory = try makeTemporaryDirectory(named: "release dir 'quoted' \(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(atPath: directory.pathString) }

        let output = try sut.execute(script: "pwd", currentDirectory: directory, verbose: false)

        #expect(output == directory.pathString)
    }

    @Test("a nil currentDirectory keeps the process working directory")
    func nilCurrentDirectoryKeepsProcessDirectory() throws {
        let output = try sut.execute(script: "pwd", currentDirectory: nil, verbose: false)

        #expect(output == FileManager.default.currentDirectoryPath)
    }

    @Test("stdout is returned to the caller")
    func returnsStandardOutput() throws {
        let output = try sut.execute(
            script: "echo 'Releasing version 1.0.0'",
            currentDirectory: nil,
            verbose: false
        )

        #expect(output == "Releasing version 1.0.0")
    }

    @Test("a failing script throws, and the release error carries the script's own message")
    func failingScriptCarriesItsOutput() throws {
        let script = "echo 'bumpversion: Missing arguments' >&2; exit 1"

        do {
            _ = try sut.execute(script: script, currentDirectory: nil, verbose: false)
            Issue.record("The script was expected to fail")
        } catch {
            // What the release reports for that error — the script's message, not "CommandError error 1".
            let releaseError = ReleaseKitError.scriptExecutionFailed(script: script, underlyingError: error)
            #expect(releaseError.reason.contains("bumpversion: Missing arguments"))
            #expect(!releaseError.reason.contains("CommandLineKit.CommandError"))
        }
    }
}
