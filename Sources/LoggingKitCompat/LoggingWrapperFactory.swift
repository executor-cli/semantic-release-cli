import CascadeKit
import FileSystemKit
import Foundation
import LoggerKit
import LoggerKitStderr
import LoggerKitSyslog
import Logging

/// Factory that bootstraps the shared logger and returns a `LoggerWrapper` for the given label.
public enum LoggingWrapperFactory {
    /// Bootstraps `AppLoggerDefault` with console, stderr, and file destinations, then returns a wrapper.
    /// - Parameters:
    ///   - label: Subsystem label used for log file naming and logger scoping.
    ///   - verbose: When `true`, debug messages reach the console destination.
    public static func setupLoggerKit(
        for label: String,
        verbose: Bool = false,
        file: String = #fileID,
        function: String = #function,
        line: UInt = #line
    ) throws -> any LoggerWrapper {
        let logsDir = AbsolutePath.currentWorkingDirectory

        var rules: [LogRule] = []
        if !verbose {
            rules.append(LoggerFactory.noVerboseLogRule())
        }

        // App startup
        AppLoggerDefault.shared.addDestination(
            LoggerFactory.consoleLoggerDestination(
                minimumLevel: .debug,
                rules: rules
            )
        )

        AppLoggerDefault.shared.addDestination(
            LoggerFactory.stderrLoggerDestination(
                minimumLevel: .warning
            )
        )

        try AppLoggerDefault.shared.addDestination(
            LoggerFactory.fileLoggerDestination(
                fileURL: logsDir.appending(component: "app-\(label).log").path
            )
        )
        try AppLoggerDefault.shared.addDestination(
            LoggerFactory.fileLoggerDestination(
                fileURL: logsDir.appending(component: "app.log").path,
                fileOverride: false
            )
        )

        AppLoggerDefault.shared.bootstrap() // hooks into LoggingSystem once

        // Anywhere
        let log = AppLoggerDefault.shared.logger(for: label)
        log.debug(
            "Starting logger",
            metadata: ["cli": "executor"],
            file: file,
            function: function,
            line: line
        )

        @Dependency(\.loggerWrapper) var loggerWrapper
        return loggerWrapper
    }
}

/// Re-export of `Logger.Message` for use without importing `Logging` directly.
public typealias LoggerWrapperMessage = Logger.Message
/// Re-export of `Logger.Metadata` for use without importing `Logging` directly.
public typealias LoggerWrapperMetadata = Logger.Metadata
/// Re-export of `Logger.MetadataValue` for use without importing `Logging` directly.
public typealias LoggerWrapperMetadataValue = Logger.MetadataValue

public protocol LoggerWrapper: Sendable {
    func debug<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )

    func info<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )

    func warning<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )

    func error<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )

    func trace<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )

    func notice<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )
    func critical<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    )
}

extension LoggerWrapper {
    /// Convenience overload — forwards to the full `debug` requirement with caller-site defaults for `file`,
    /// `function`, and `line`.
    public func debug<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        debug(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `info` requirement with caller-site defaults.
    public func info<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        info(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `warning` requirement with caller-site defaults.
    public func warning<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        warning(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `error` requirement with caller-site defaults.
    public func error<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        error(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `trace` requirement with caller-site defaults.
    public func trace<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        trace(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `notice` requirement with caller-site defaults.
    public func notice<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        notice(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }

    /// Convenience overload — forwards to the full `critical` requirement with caller-site defaults.
    public func critical<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata? = nil,
        for type: T.Type,
        file: String = #file,
        function: String = #function,
        line: UInt = #line
    ) {
        critical(message(), metadata: metadata(), for: type, file: file, function: function, line: line)
    }
}

struct LoggerWrapperDefault: LoggerWrapper {
    private let appLogger: any AppLogger

    init(appLogger: any AppLogger) {
        self.appLogger = appLogger
    }

    func debug<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.debug(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func info<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.info(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func warning<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.warning(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func error<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.error(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func trace<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.trace(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func notice<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.notice(message(), metadata: metadata(), file: file, function: function, line: line)
    }

    func critical<T>(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata: @autoclosure () -> LoggerWrapperMetadata?,
        for type: T.Type,
        file: String,
        function: String,
        line: UInt
    ) {
        let log = appLogger.logger(for: type)
        log.critical(message(), metadata: metadata(), file: file, function: function, line: line)
    }
}
