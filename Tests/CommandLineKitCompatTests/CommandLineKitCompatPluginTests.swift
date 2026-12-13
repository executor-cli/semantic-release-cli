import CascadeKit
import Testing
@testable import CommandLineKitCompat

private struct CommandLineServiceMock: CommandLineService {
    func run(_ path: String, arguments: [String], verbose: Bool) throws -> String {
        ""
    }

    func runZsh(_ arguments: [String], verbose: Bool) throws -> String {
        ""
    }
}

struct CommandLineKitCompatPluginTests {
    @Test
    func commandLineService_resolvesTheOverride() {
        withDependencies {
            $0.commandLineService = CommandLineServiceMock()
        } operation: {
            @Dependency(\.commandLineService) var commandLineService
            #expect(commandLineService is CommandLineServiceMock)
        }
    }

    @Test
    func commandLineService_withoutOverride_isTheDefault() {
        @Dependency(\.commandLineService) var commandLineService
        #expect(commandLineService is CommandLineServiceDefault)
    }

    @Test
    func register_writesTheDefault() {
        withDependencies {
            $0.commandLineService = CommandLineServiceMock()
            CommandLineKitCompatPlugin.register(in: &$0)
        } operation: {
            @Dependency(\.commandLineService) var commandLineService
            #expect(commandLineService is CommandLineServiceDefault)
        }
    }
}
