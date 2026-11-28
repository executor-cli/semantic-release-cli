import CascadeKit

struct PrinterKey: DependencyKey {
    static let liveValue: @Sendable () -> any Printer = { ConsolePrinter() }
}

struct MarkdownWriterKey: DependencyKey {
    static let liveValue: @Sendable () -> any MarkdownService.Writer = { MarkdownService.WriterDefault() }
}

extension DependencyValues {
    var printer: @Sendable () -> any Printer {
        get { self[PrinterKey.self] }
        set { self[PrinterKey.self] = newValue }
    }

    var markdownWriter: @Sendable () -> any MarkdownService.Writer {
        get { self[MarkdownWriterKey.self] }
        set { self[MarkdownWriterKey.self] = newValue }
    }
}

/// Registers the `ExecutorCore` services in cascade-kit.
public enum ExecutorCorePlugin {
    /// Writes every `ExecutorCore` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.printer = PrinterKey.liveValue
        values.markdownWriter = MarkdownWriterKey.liveValue
    }
}
