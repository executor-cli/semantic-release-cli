import XCTest
@testable import CheckCI

final class FormatterMock: CheckCIRunner.Formatter, @unchecked Sendable {
    // MARK: - info

    var infoMessageCallsCount = 0
    var infoMessageCalled: Bool {
        infoMessageCallsCount > 0
    }

    var infoMessageReceivedMessage: String?
    var infoMessageReceivedInvocations: [String] = []
    var infoMessageClosure: ((String) -> Void)?

    func info(message: String) {
        infoMessageCallsCount += 1
        infoMessageReceivedMessage = message
        infoMessageReceivedInvocations.append(message)
        infoMessageClosure?(message)
    }

    // MARK: - error

    var errorMessageCallsCount = 0
    var errorMessageCalled: Bool {
        errorMessageCallsCount > 0
    }

    var errorMessageReceivedMessage: String?
    var errorMessageReceivedInvocations: [String] = []
    var errorMessageClosure: ((String) -> Void)?

    func error(message: String) {
        errorMessageCallsCount += 1
        errorMessageReceivedMessage = message
        errorMessageReceivedInvocations.append(message)
        errorMessageClosure?(message)
    }

    // MARK: - success

    var successMessageCallsCount = 0
    var successMessageCalled: Bool {
        successMessageCallsCount > 0
    }

    var successMessageReceivedMessage: String?
    var successMessageReceivedInvocations: [String] = []
    var successMessageClosure: ((String) -> Void)?

    func success(message: String) {
        successMessageCallsCount += 1
        successMessageReceivedMessage = message
        successMessageReceivedInvocations.append(message)
        successMessageClosure?(message)
    }
}

enum AnyError: Error {
    case serviceFailed
}
