import FileSystemKit
import Foundation

protocol ChangeLogWriter: Sendable {
    func write(changeLog: String, file: AbsolutePath) throws
}

protocol ChangeLogFileWriter: Sendable {
    func fileWrier(data: Data, file: Path.AbsolutePath) throws
}

struct ChangeLogFileWriterDefault: ChangeLogFileWriter {
    func fileWrier(data: Data, file: Path.AbsolutePath) throws {
        try data.write(to: file.path, options: .atomic)
    }
}

struct ChangeLogWriterDefault: ChangeLogWriter {
    private let fileManager: FileManagerProtocol
    private let changeLogFileWriter: ChangeLogFileWriter

    init(
        fileManager: FileManagerProtocol,
        changeLogFileWriter: ChangeLogFileWriter
    ) {
        self.fileManager = fileManager
        self.changeLogFileWriter = changeLogFileWriter
    }

    init(fileManager: FileManagerProtocol) {
        self.fileManager = fileManager
        self.changeLogFileWriter = ChangeLogFileWriterDefault()
    }

    func write(changeLog: String, file: Path.AbsolutePath) throws {
        guard let newData = changeLog.data(using: .utf8) else {
            throw ReleaseKitError.couldNotCreateDataFromChangeLog()
        }

        var combinedData = Data()
        combinedData.append(newData)

        if fileManager.fileExists(atPath: file.pathString) {
            do {
                let existingData = try Data(contentsOf: file.path)

                // Combine: new data + existing data
                combinedData.append(existingData)
            } catch {
                throw ReleaseKitError.couldNotReadDataFromFile(file.pathString, underlyingError: error)
            }
        }
        do {
            // Write back to file
            try changeLogFileWriter.fileWrier(data: combinedData, file: file)
        } catch {
            throw ReleaseKitError.couldNotWriteDataToFile(underlyingError: error)
        }
    }
}
