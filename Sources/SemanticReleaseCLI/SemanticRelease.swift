import CascadeKit
import CheckCI
import ExecutorCore
import GitCommandLine
import LoggingKitCompat
import PullRequestCommentKit
import ReleaseKit

@main
enum SemanticRelease {
    static func main() async {
        await withDependencies {
            ExecutorCorePlugin.register(in: &$0)
            LoggingKitCompatPlugin.register(in: &$0)
            GitCommandLinePlugin.register(in: &$0)
            CheckCIPlugin.register(in: &$0)
            ReleaseKitPlugin.register(in: &$0)
            PullRequestCommentKitPlugin.register(in: &$0)
        } operation: {
            await CIRelease.main()
        }
    }
}
