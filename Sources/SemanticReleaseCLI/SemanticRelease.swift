import CascadeKit
import CheckCI
import CommandLineKitCompat
import GitCommandLine
import LoggingKitCompat
import ReleaseKit
import SemanticReleaseCore

@main
enum SemanticRelease {
    static func main() async {
        await withDependencies {
            SemanticReleaseCorePlugin.register(in: &$0)
            CommandLineKitCompatPlugin.register(in: &$0)
            LoggingKitCompatPlugin.register(in: &$0)
            GitCommandLinePlugin.register(in: &$0)
            CheckCIPlugin.register(in: &$0)
            ReleaseKitPlugin.register(in: &$0)
        } operation: {
            await CIRelease.main()
        }
    }
}
