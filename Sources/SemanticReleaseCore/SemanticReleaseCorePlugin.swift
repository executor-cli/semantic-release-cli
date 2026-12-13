import CascadeKit

struct PrinterKey: DependencyKey {
    static let liveValue: any Printer = ConsolePrinter()
}

struct MarkdownWriterKey: DependencyKey {
    static let liveValue: any MarkdownService.Writer = MarkdownService.WriterDefault()
}

extension DependencyValues {
    /// The printer that writes command output. Defaults to the console.
    public var printer: any Printer {
        get { self[PrinterKey.self] }
        set { self[PrinterKey.self] = newValue }
    }

    /// An empty markdown writer to start a document from.
    public var markdownWriter: any MarkdownService.Writer {
        get { self[MarkdownWriterKey.self] }
        set { self[MarkdownWriterKey.self] = newValue }
    }
}

/// Registers the `SemanticReleaseCore` services in cascade-kit.
public enum SemanticReleaseCorePlugin {
    /// Writes every `SemanticReleaseCore` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.printer = PrinterKey.liveValue
        values.markdownWriter = MarkdownWriterKey.liveValue
    }
}
