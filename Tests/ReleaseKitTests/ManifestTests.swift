import ExecutorCore
import Foundation
import Testing
@testable import ReleaseKit

@Suite("Manifest — releaserc.yml decoding")
struct ManifestTests {
    @Test("rebase_on_reject is decoded")
    func rebaseOnRejectDecoded() throws {
        let manifest = try Manifest(yml: """
        version: 1
        content:
          default_branch: main
          default_repository: origin
          tag_format: "${version}"
          rebase_on_reject: true
        """)

        #expect(manifest.content.rebaseOnReject == true)
    }

    /// The key must stay optional: a required key would make every `releaserc.yml` written before it
    /// existed fail to load, stopping the release.
    @Test("a manifest without rebase_on_reject still decodes")
    func rebaseOnRejectIsOptional() throws {
        let manifest = try Manifest(yml: """
        version: 1
        content:
          default_branch: main
          default_repository: origin
          tag_format: "${version}"
        """)

        #expect(manifest.content.rebaseOnReject == nil)
    }

    private func load(_ yml: String) throws -> Manifest {
        try Manifest.load(data: Data(yml.utf8))
    }

    private func loadError(_ yml: String) -> ReleaseKitError? {
        do {
            try load(yml)
            return nil
        } catch {
            return error as? ReleaseKitError
        }
    }

    private func makeTemporaryDirectory() throws -> AbsolutePath {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return try AbsolutePath(validating: url.path)
    }

    @Test("invalid YAML fails with manifest_decoding_error")
    func invalidYAMLFails() {
        #expect(loadError("version: 1\ncontent: [unclosed")?.code == .manifestDecodingError)
    }

    @Test("a missing required key fails with manifest_decoding_error")
    func missingRequiredKeyFails() {
        let error = loadError("""
        version: 1
        content:
          default_repository: origin
          tag_format: "${version}"
        """)

        #expect(error?.code == .manifestDecodingError)
    }

    @Test("an absolute git_glob_patterns entry fails validation and names the pattern")
    func absoluteGlobPatternFails() {
        let error = loadError("""
        version: 1
        content:
          default_branch: main
          default_repository: origin
          tag_format: "${version}"
          git_glob_patterns: ["/CHANGELOG.md"]
        """)

        #expect(error?.code == .manifestValidationFailed)
        #expect(error?.reason.contains("/CHANGELOG.md") == true)
    }

    @Test("relative git_glob_patterns entries load")
    func relativeGlobPatternsLoad() throws {
        let manifest = try load("""
        version: 1
        content:
          default_branch: main
          default_repository: origin
          tag_format: "${version}"
          git_glob_patterns: ["CHANGELOG.md", "Sources/**/*.swift"]
        """)

        #expect(manifest.content.gitGlobPatterns == ["CHANGELOG.md", "Sources/**/*.swift"])
    }

    @Test("a manifest larger than 1,500 bytes loads")
    func largeManifestLoads() throws {
        let scripts = (1 ... 100).map { "    - echo \"release step number \($0)\"" }.joined(separator: "\n")
        let yml = """
        version: 1
        content:
          default_branch: main
          default_repository: origin
          tag_format: "${version}"
          scripts:
        \(scripts)
        """
        #expect(yml.utf8.count > 1_500)

        let manifest = try load(yml)

        #expect(manifest.content.scripts?.count == 100)
    }

    @Test("loadManifest gives the defaults without a releaserc.yml or a project path")
    func loadManifestDefaultsWhenAbsent() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(atPath: directory.pathString) }
        let defaults = Manifest(version: 1, content: .default)

        #expect(try ReleaseRun.loadManifest(currentDirectory: directory) == defaults)
        #expect(try ReleaseRun.loadManifest(currentDirectory: nil) == defaults)
    }

    @Test("loadManifest throws on an invalid releaserc.yml")
    func loadManifestThrowsOnInvalidFile() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(atPath: directory.pathString) }
        try "version: 1\ncontent: [unclosed".write(
            toFile: directory.appending(component: Manifest.fileName).pathString,
            atomically: true,
            encoding: .utf8
        )

        let error = #expect(throws: ReleaseKitError.self) {
            try ReleaseRun.loadManifest(currentDirectory: directory)
        }

        #expect(error?.code == .manifestDecodingError)
    }
}
