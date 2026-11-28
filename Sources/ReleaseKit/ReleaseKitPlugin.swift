import CascadeKit
import Foundation

struct SemanticVersionUseCaseKey: DependencyKey {
    static let liveValue: any SemanticVersionUseCase = SemanticVersionUseCaseDefault()
}

struct ChangeLogTitleUseCaseKey: DependencyKey {
    static let liveValue: any ChangeLogTitleUseCase = ChangeLogTitleUseCaseDefault()
}

struct ChangeLogAuthorizedUseCaseKey: DependencyKey {
    static let liveValue: any ChangeLogAuthorizedUseCase = ChangeLogAuthorizedUseCaseDefault()
}

struct ChangeLogWriterKey: DependencyKey {
    static let liveValue: any ChangeLogWriter = ChangeLogWriterDefault(fileManager: FileManager.default)
}

struct ReleaseCommandExecutorKey: DependencyKey {
    static let liveValue: any ReleaseCommandExecutor = ReleaseCommandExecutorDefault()
}

struct ReleaseLocalServiceKey: DependencyKey {
    static let liveValue: any ReleaseChangeLocalService = ReleaseLocalServiceDefault()
}

extension DependencyValues {
    var semanticVersionUseCase: any SemanticVersionUseCase {
        get { self[SemanticVersionUseCaseKey.self] }
        set { self[SemanticVersionUseCaseKey.self] = newValue }
    }

    var changeLogTitleUseCase: any ChangeLogTitleUseCase {
        get { self[ChangeLogTitleUseCaseKey.self] }
        set { self[ChangeLogTitleUseCaseKey.self] = newValue }
    }

    var changeLogAuthorizedUseCase: any ChangeLogAuthorizedUseCase {
        get { self[ChangeLogAuthorizedUseCaseKey.self] }
        set { self[ChangeLogAuthorizedUseCaseKey.self] = newValue }
    }

    var changeLogWriter: any ChangeLogWriter {
        get { self[ChangeLogWriterKey.self] }
        set { self[ChangeLogWriterKey.self] = newValue }
    }

    var releaseCommandExecutor: any ReleaseCommandExecutor {
        get { self[ReleaseCommandExecutorKey.self] }
        set { self[ReleaseCommandExecutorKey.self] = newValue }
    }

    var releaseLocalService: any ReleaseChangeLocalService {
        get { self[ReleaseLocalServiceKey.self] }
        set { self[ReleaseLocalServiceKey.self] = newValue }
    }
}

/// Registers the `ReleaseKit` services in cascade-kit.
public enum ReleaseKitPlugin {
    /// Writes every `ReleaseKit` key to its live value.
    /// - Parameter values: The dependency values to register into.
    public static func register(in values: inout DependencyValues) {
        values.semanticVersionUseCase = SemanticVersionUseCaseKey.liveValue
        values.changeLogTitleUseCase = ChangeLogTitleUseCaseKey.liveValue
        values.changeLogAuthorizedUseCase = ChangeLogAuthorizedUseCaseKey.liveValue
        values.changeLogWriter = ChangeLogWriterKey.liveValue
        values.releaseCommandExecutor = ReleaseCommandExecutorKey.liveValue
        values.releaseLocalService = ReleaseLocalServiceKey.liveValue
    }
}
