import CascadeKit
import GitCommandLine

struct CheckCIFormatterKey: DependencyKey {
    static let liveValue: @Sendable () -> any CheckCIRunner.Formatter = { FormatterDefault() }
}

struct CommitTitleServiceKey: DependencyKey {
    static let liveValue: @Sendable () -> any CommitTitle.Services = { CommitTitleServiceDefault() }
}

struct MergeRequestTitleServiceKey: DependencyKey {
    static let liveValue: @Sendable (any EnvironmentVariablesGitCommand) -> any MergeRequestTitle.Services = {
        MergeRequestTitleServiceDefault(environmentVariablesGitCommand: $0)
    }
}

extension DependencyValues {
    var checkCIFormatter: @Sendable () -> any CheckCIRunner.Formatter {
        get { self[CheckCIFormatterKey.self] }
        set { self[CheckCIFormatterKey.self] = newValue }
    }

    var commitTitleService: @Sendable () -> any CommitTitle.Services {
        get { self[CommitTitleServiceKey.self] }
        set { self[CommitTitleServiceKey.self] = newValue }
    }

    var mergeRequestTitleService: @Sendable (any EnvironmentVariablesGitCommand) -> any MergeRequestTitle
        .Services {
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
