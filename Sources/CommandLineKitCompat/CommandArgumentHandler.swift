@_exported import CommandLineKit
import Foundation

public protocol CommandArgumentHandler: Sendable {
    func getArguments() -> [String]
}

extension CommandArgumentHandler {
    var debugDescription: String {
        getArguments().joined(separator: " ")
    }
}

public struct CommandArgumentHandlerArray: CommandArgumentHandler {
    public let arguments: [String]

    public init(arguments: [String]) {
        self.arguments = arguments
    }

    public func getArguments() -> [String] {
        arguments
    }
}

public struct CommandArgumentHandlerString: CommandArgumentHandler {
    public let arguments: [String]

    public init(argument: String) {
        self.arguments = [argument]
    }

    public func getArguments() -> [String] {
        arguments
    }
}
