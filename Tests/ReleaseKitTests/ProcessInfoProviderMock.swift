import GitProviderNetwork

struct ProcessInfoProviderMock: ProcessInfoProvider {
    var environment: [String: String] = [:]

    subscript(key: String) -> String? {
        environment[key]
    }
}
