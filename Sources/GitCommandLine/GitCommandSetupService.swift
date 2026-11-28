import CommandLineKitCompat
import ExecutorCore

public protocol GitCommandSetupService: Sendable {
    func setup(
        currentDirectory: AbsolutePath?,
        repository: String,
        type: GitPushType,
        verbose: Bool
    ) throws
}

public enum GitPushType: String {
    case ssh
    case https
}

struct GitCommandSetupServiceDefault: GitCommandSetupService {
    private let printer: any Printer
    private let gitCommandExecutable: any GitCommandExecutable
    private let environmentVariables: any EnvironmentVariablesGitCommand

    init(
        printer: any Printer,
        gitCommandExecutable: any GitCommandExecutable,
        environmentVariables: any EnvironmentVariablesGitCommand = GitCommandLine.Factory
            .makeEnvironmentVariables()
    ) {
        self.printer = printer
        self.gitCommandExecutable = gitCommandExecutable
        self.environmentVariables = environmentVariables
    }

    func setup(
        currentDirectory: AbsolutePath?,
        repository: String,
        type: GitPushType,
        verbose: Bool
    ) throws {
        if let email = environmentVariables.gitAuthorEmail {
            try gitConfig(
                options: ["user.email", email],
                currentDirectory: currentDirectory,
                verbose: verbose
            )
        }

        if let name = environmentVariables.gitAuthorName {
            try gitConfig(
                options: ["user.name", name],
                currentDirectory: currentDirectory,
                verbose: verbose
            )
        }

        // No credential.helper here: the https remote below already carries the token, so nothing needs
        // caching. `cache` also leaves `git-credential-cache--daemon` running after `git push` stores the
        // credentials, and CommandRunner reads the spawned git's pipes to EOF — with that daemon alive the
        // read never returns and the CI job hangs until it is killed (0.28.4 regression).
        let url = try createRepositoryURL(type: type)

        if verbose {
            printer.print("set remote url: \(url)")
        }

        try gitRemoteDelete(
            options: [repository],
            currentDirectory: currentDirectory,
            verbose: verbose
        )

        try gitRemoteAdd(
            options: [repository, url],
            currentDirectory: currentDirectory,
            verbose: verbose
        )
    }

    private func gitConfig(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        let result = try gitCommandExecutable.config(
            options: options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            printer.print(result)
        }
    }

    private func gitRemoteAdd(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        let result = try gitCommandExecutable.remoteAdd(
            options: options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            printer.print(result)
        }
    }

    private func gitRemoteDelete(
        options: [String],
        currentDirectory: AbsolutePath?,
        verbose: Bool
    ) throws {
        let result = try gitCommandExecutable.remoteDelete(
            options: options,
            currentDirectory: currentDirectory,
            verbose: verbose
        )
        if verbose {
            printer.print(result)
        }
    }

    private func createRepositoryURL(
        type: GitPushType
    ) throws -> String {
        guard let gitServerHost = environmentVariables.serverHost else {
            throw GitCommandServiceError.notFoundServerHost()
        }
        guard let gitProjectPath = environmentVariables.projectPath else {
            throw GitCommandServiceError.notFoundProjectPath()
        }

        switch type {
        case .https:
            guard let gitToken = environmentVariables.gitToken ?? environmentVariables.jobToken else {
                throw GitCommandServiceError.notFoundJobToken()
            }

            let gitTokenName = environmentVariables.gitTokenName ?? "executor_semantic_release"

            return createHTTPRepositoryURL(
                token: gitToken,
                tokenName: gitTokenName,
                serverHost: gitServerHost,
                projectPath: gitProjectPath
            )
        case .ssh:
            return createSSHRepositoryURL(
                serverHost: gitServerHost,
                projectPath: gitProjectPath
            )
        }
    }

    private func createHTTPRepositoryURL(
        token: String,
        tokenName: String,
        serverHost: String,
        projectPath: String
    ) -> String {
        "https://\(tokenName):\(token)@\(serverHost)/\(projectPath).git"
    }

    private func createSSHRepositoryURL(
        serverHost: String,
        projectPath: String
    ) -> String {
        "git@\(serverHost):\(projectPath).git"
    }
}
