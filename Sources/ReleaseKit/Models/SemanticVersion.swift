import Foundation

struct SemanticVersion {
    let major: Int
    let minor: Int
    let patch: Int

    var description: String {
        "\(major).\(minor).\(patch)"
    }

    func bumpMajor() -> SemanticVersion {
        SemanticVersion(major: major + 1, minor: 0, patch: 0)
    }

    func bumpMinor() -> SemanticVersion {
        SemanticVersion(major: major, minor: minor + 1, patch: 0)
    }

    func bumpPatch() -> SemanticVersion {
        SemanticVersion(major: major, minor: minor, patch: patch + 1)
    }
}

public enum BumpType: String {
    case major
    case minor
    case patch
}
