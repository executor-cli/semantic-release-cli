import Foundation
import XCTest
@testable import ReleaseKit

final class ProjectURLUseCaseTests: XCTestCase {
    // MARK: - GitHub

    func test_github_given_server_url_only_when_resolve_then_appends_project_id() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .github)
        // WHEN
        let result = sut.resolve(url: "https://github.com", projectId: "owner/repo")
        // THEN
        XCTAssertEqual(result, "https://github.com/owner/repo")
    }

    func test_github_given_server_url_with_trailing_slash_when_resolve_then_no_double_slash() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .github)
        // WHEN
        let result = sut.resolve(url: "https://github.com/", projectId: "owner/repo")
        // THEN
        XCTAssertEqual(result, "https://github.com/owner/repo")
    }

    func test_github_given_full_url_already_contains_project_id_when_resolve_then_unchanged() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .github)
        // WHEN — user passed --project-url https://github.com/owner/repo directly
        let result = sut.resolve(url: "https://github.com/owner/repo", projectId: "owner/repo")
        // THEN — no double-append
        XCTAssertEqual(result, "https://github.com/owner/repo")
    }

    func test_github_given_full_url_with_trailing_slash_when_resolve_then_normalized() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .github)
        // WHEN
        let result = sut.resolve(url: "https://github.com/owner/repo/", projectId: "owner/repo")
        // THEN
        XCTAssertEqual(result, "https://github.com/owner/repo")
    }

    func test_github_given_enterprise_server_when_resolve_then_appends_project_id() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .github)
        // WHEN
        let result = sut.resolve(url: "https://github.example.com", projectId: "myorg/myrepo")
        // THEN
        XCTAssertEqual(result, "https://github.example.com/myorg/myrepo")
    }

    // MARK: - GitLab

    func test_gitlab_given_full_project_url_when_resolve_then_unchanged() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .gitlab)
        // WHEN — CI_PROJECT_URL already contains the full path
        let result = sut.resolve(url: "https://gitlab.com/myorg/myrepo", projectId: "12345678")
        // THEN
        XCTAssertEqual(result, "https://gitlab.com/myorg/myrepo")
    }

    func test_gitlab_given_self_hosted_url_when_resolve_then_unchanged() {
        // GIVEN
        let sut = ReleaseKitFactory.makeProjectURLUseCase(provider: .gitlab)
        // WHEN
        let result = sut.resolve(url: "https://gitlab.example.com/myorg/myrepo", projectId: "42")
        // THEN
        XCTAssertEqual(result, "https://gitlab.example.com/myorg/myrepo")
    }
}
