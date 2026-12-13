import CascadeKit
import LoggerKit

struct LoggerWrapperKey: DependencyKey {
    static let liveValue: any LoggerWrapper = LoggerWrapperDefault(appLogger: AppLoggerDefault.shared)
}

extension DependencyValues {
    var loggerWrapper: any LoggerWrapper {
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
