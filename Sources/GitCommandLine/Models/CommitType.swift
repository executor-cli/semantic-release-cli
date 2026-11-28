import Foundation

public enum CommitType: String, Sendable, CaseIterable, Equatable {
    case feat
    case fix
    case breaking
    case revert
    case refactor
    case perf
    case chore
    case docs
    case test
    case style
    case ci
    case build
    case other

    public var displayName: String {
        switch self {
        case .feat: "Features"
        case .fix: "Bug Fixes"
        case .breaking: "Breaking Changes"
        case .revert: "Reverts"
        case .refactor: "Refactoring"
        case .perf: "Performance Improvements"
        case .chore: "Chores"
        case .docs: "Documentation"
        case .test: "Tests"
        case .style: "Code Style"
        case .ci: "CI/CD"
        case .build: "Build System"
        case .other: "Other Changes"
        }
    }
}
