import CascadeKit

struct CheckCIFormatterKey: DependencyKey {
    static let liveValue: any CheckCIRunner.Formatter = FormatterDefault()
}

struct CommitTitleServiceKey: DependencyKey {
    static let liveValue: any CommitTitle.Services = CommitTitleServiceDefault()
}

struct MergeRequestTitleServiceKey: DependencyKey {
    static let liveValue: any MergeRequestTitle.Services = MergeRequestTitleServiceDefault()
}

extension DependencyValues {
    var checkCIFormatter: any CheckCIRunner.Formatter {
        get { self[CheckCIFormatterKey.self] }
        set { self[CheckCIFormatterKey.self] = newValue }
    }

    var commitTitleService: any CommitTitle.Services {
        get { self[CommitTitleServiceKey.self] }
        set { self[CommitTitleServiceKey.self] = newValue }
    }

    /// The service that reads the merge/pull request title from the CI environment.
    public var mergeRequestTitleService: any MergeRequestTitle.Services {
        get { self[MergeRequestTitleServiceKey.self] }
        set { self[MergeRequestTitleServiceKey.self] = newValue }
    }
}

/// Registers the `CheckCI` services in cascade-kit.
public enum CheckCIPlugin {
    /// Writes every `CheckCI` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.checkCIFormatter = CheckCIFormatterKey.liveValue
        values.commitTitleService = CommitTitleServiceKey.liveValue
        values.mergeRequestTitleService = MergeRequestTitleServiceKey.liveValue
    }
}
