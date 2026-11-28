import ExecutorCore
import Foundation
import GitCommandLine

protocol SemanticVersionUseCase: Sendable {
    func parseVersion(from tag: String) throws -> SemanticVersion
    func determineBumpType(from commits: [GitCommit]) -> BumpType?
}

struct SemanticVersionUseCaseDefault: SemanticVersionUseCase {
    func parseVersion(from tag: String) throws -> SemanticVersion {
        var versionString = tag
        if versionString.lowercased().hasPrefix("v") {
            versionString = String(versionString.dropFirst())
        }

        let components = versionString.split(separator: ".").map(String.init)

        guard components.count == 3,
              let components0 = components[safe: 0], let major = Int(components0),
              let components1 = components[safe: 1], let minor = Int(components1),
              let components2 = components[safe: 2], let patch = Int(components2) else {
            throw ReleaseKitError.invalidVersionFormat(tag)
        }

        return SemanticVersion(major: major, minor: minor, patch: patch)
    }

    func determineBumpType(from commits: [GitCommit]) -> BumpType? {
        var hasBreaking = false
        var hasFeat = false
        var hasPatch = false

        for commit in commits {
            if commit.message.lowercased().contains("breaking change") || commit.type == .breaking {
                hasBreaking = true
                break
            }

            if commit.type == .feat {
                hasFeat = true
            }

            if commit.type == .fix || commit.type == .perf || commit.type == .revert {
                hasPatch = true
            }
        }

        if hasBreaking {
            return .major
        } else if hasFeat {
            return .minor
        } else if hasPatch {
            return .patch
        } else {
            return nil
        }
    }
}
