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

    /// The key must stay optional: a required key would break every `releaserc.yml` written before it
    /// existed — and `ReleaseRun.loadManifest` swallows the decoding error, silently releasing with the
    /// default branch and repository.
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
}
