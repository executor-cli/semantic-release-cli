import CascadeKit
import Testing
@testable import ExecutorCore

private struct PrinterMock: Printer {
    func print(_ string: String) {}
}

struct ExecutorCorePluginTests {
    @Test
    func printerFactory_resolvesThroughCascadeKit() {
        withDependencies {
            $0.printer = { PrinterMock() }
        } operation: {
            #expect(PrinterFactory.create() is PrinterMock)
        }
    }

    @Test
    func printerFactory_withoutOverride_returnsConsolePrinter() {
        #expect(PrinterFactory.create() is ConsolePrinter)
    }
}
