import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import ExecutorCore
import GitProviderModel
import GitProviderNetwork
import GitProviderNetworkGitlab
import NetworkingMiddle

protocol ReleaseAPIService: Sendable {
    func createReleaseUsingAPI(
        manifest: Manifest,
        nextTag: String,
        changeLog: String,
        ref: String,
        verbose: Bool
    ) async throws
}

struct ReleaseAPIServiceDefault: ReleaseAPIService {
    private let printer: any Printer
    private let releasesRepository: any ReleasesRepository

    init(
        printer: any Printer,
        releasesRepository: any ReleasesRepository
    ) {
        self.printer = printer
        self.releasesRepository = releasesRepository
    }

    func createReleaseUsingAPI(
        manifest: Manifest,
        nextTag: String,
        changeLog: String,
        ref: String,
        verbose: Bool = false
    ) async throws {
        let _nextTag = manifest.content.tagFormat.replacingOccurrences(of: "${version}", with: nextTag)

        // tagName intentionally uses the raw semantic version (e.g. "1.2.3") so the
        // actual git tag is always a plain semver string. tagFormat is applied only to
        // the human-readable release name (e.g. "v1.2.3"). This is by design.
        let result = try await releasesRepository.create(
            requestBody: ReleaseRequest
                .create(
                    name: _nextTag,
                    tagInfo: ReleaseRequestTagInfo(
                        tagName: nextTag,
                        ref: ref
                    ),
                    description: changeLog,
                    milestones: nil,
                    assets: nil
                )
        )

        printer.print("✅ 🎉 Just released \(result.name) for tag: \(result.tagName))")
    }
}
