import GitProviderNetwork
import GitProviderNetworkDetection

final class ProcessInfoProviderMock: ProcessInfoProvider, @unchecked Sendable {
    var environment: [String: String]

    init(_ environment: [String: String] = [:]) {
        self.environment = environment
    }

    subscript(key: String) -> String? {
        get { environment[key] }
        set { environment[key] = newValue }
    }
}

struct GitRemoteProviderMock: GitRemoteProvider {
    var remoteOriginURLReturnValue: String?

    func remoteOriginURL() throws -> String? {
        remoteOriginURLReturnValue
    }
}
