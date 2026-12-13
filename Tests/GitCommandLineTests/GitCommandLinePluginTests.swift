import CascadeKit
import FileSystemKit
import Testing
@testable import GitCommandLine

private struct GitCommandExecutableTagMock: GitCommandExecutable {
    func execute(_ arguments: [String], currentDirectory: AbsolutePath?, verbose: Bool) throws -> String {
        "1.2.3\n1.2.2"
    }
}

struct GitCommandLinePluginTests {
    @Test
    func gitService_usesTheOverriddenExecutable() throws {
        let tag = try withDependencies {
            $0.gitExecutable = GitCommandExecutableTagMock()
        } operation: {
            @Dependency(\.gitService) var gitService
            return try gitService.getLastTag(currentDirectory: nil, verbose: false)
        }

        #expect(tag == "1.2.3")
    }
}
