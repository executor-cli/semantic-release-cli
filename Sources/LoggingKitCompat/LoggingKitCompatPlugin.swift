import CascadeKit
import LoggerKit

struct LoggerWrapperKey: DependencyKey {
    static let liveValue: @Sendable (any AppLogger) -> any LoggerWrapper = {
        LoggerWrapperDefault(appLogger: $0)
    }
}

extension DependencyValues {
    var loggerWrapper: @Sendable (any AppLogger) -> any LoggerWrapper {
        get { self[LoggerWrapperKey.self] }
        set { self[LoggerWrapperKey.self] = newValue }
    }
}

/// Registers the `LoggingKitCompat` services in cascade-kit.
public enum LoggingKitCompatPlugin {
    /// Writes every `LoggingKitCompat` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.loggerWrapper = LoggerWrapperKey.liveValue
    }
}
