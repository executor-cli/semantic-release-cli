import Foundation
import LoggingKitWrapper

/// Test logger capturing warning and info messages so the no-target no-op and the
/// posted-comment path can be asserted.
final class RecordingLoggerWrapper: LoggerWrapper, @unchecked Sendable {
    private let lock = NSLock()
    private var _warnings: [String] = []
    private var _infos: [String] = []

    var warnings: [String] {
        lock.lock(); defer { lock.unlock() }
        return _warnings
    }

    var infos: [String] {
        lock.lock(); defer { lock.unlock() }
        return _infos
    }

    func debug(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func info(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        let text = String(describing: message())
        lock.lock(); _infos.append(text); lock.unlock()
    }

    func warning(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        let text = String(describing: message())
        lock.lock(); _warnings.append(text); lock.unlock()
    }

    func error(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func trace(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func notice(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func critical(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        for _: (some Any).Type,
        file _: String,
        function _: String,
        line _: UInt
    ) {}
}
