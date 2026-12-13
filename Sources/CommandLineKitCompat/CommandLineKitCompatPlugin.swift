import CascadeKit

struct CommandLineServiceKey: DependencyKey {
    static let liveValue: any CommandLineService = CommandLineServiceDefault()
}

extension DependencyValues {
    /// The service that runs command line tools.
    public var commandLineService: any CommandLineService {
        get { self[CommandLineServiceKey.self] }
        set { self[CommandLineServiceKey.self] = newValue }
    }
}

/// Registers the `CommandLineKitCompat` services in cascade-kit.
public enum CommandLineKitCompatPlugin {
    /// Writes every `CommandLineKitCompat` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.commandLineService = CommandLineServiceKey.liveValue
    }
}
