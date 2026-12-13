import CascadeKit
import Testing
@testable import SemanticReleaseCore

private struct PrinterMock: Printer {
    func print(_ string: String) {}
}

struct SemanticReleaseCorePluginTests {
    @Test
    func printer_resolvesTheOverride() {
        withDependencies {
            $0.printer = PrinterMock()
        } operation: {
            @Dependency(\.printer) var printer
            #expect(printer is PrinterMock)
        }
    }

    @Test
    func printer_withoutOverride_isConsolePrinter() {
        @Dependency(\.printer) var printer
        #expect(printer is ConsolePrinter)
    }
}
