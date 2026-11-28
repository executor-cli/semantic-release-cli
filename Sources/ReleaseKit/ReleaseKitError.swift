import CommandLineKitCompat
import Foundation

public struct ReleaseKitError: Error, Sendable {
    public struct Code: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let code: Code
    public let reason: String
    public let solutions: [String]

    public init(code: Code, reason: String, solutions: [String]) {
        self.code = code
        self.reason = reason
        self.solutions = solutions
    }
}

extension ReleaseKitError: Equatable {
    public static func == (lhs: ReleaseKitError, rhs: ReleaseKitError) -> Bool {
        lhs.code == rhs.code
    }
}

extension ReleaseKitError: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(code)
    }
}

extension ReleaseKitError: LocalizedError {
    public var errorDescription: String? {
        reason
    }

    public var recoverySuggestion: String? {
        solutions.isEmpty ? nil : solutions.joined(separator: " ")
    }
}

extension ReleaseKitError: CustomStringConvertible {
    public var description: String {
        let solutionText = solutions.isEmpty ? "" : " Solutions: \(solutions.joined(separator: "; "))"
        return "ReleaseKitError[\(code.rawValue)]: \(reason)\(solutionText)"
    }
}

/// Codes live as constants, not an enum, so feature modules can add their own
/// without taking a dependency on this one.
extension ReleaseKitError.Code {
    // Release configuration
    static let projectIdNotFound = ReleaseKitError.Code(rawValue: "project_id_not_found")
    static let projectIdCantBeSplit = ReleaseKitError.Code(rawValue: "project_id_cant_be_split")
    static let cantConvertProjectID = ReleaseKitError.Code(rawValue: "cant_convert_project_id")
    static let accessTokenNotFound = ReleaseKitError.Code(rawValue: "access_token_not_found")
    static let projectURLNotFound = ReleaseKitError.Code(rawValue: "project_url_not_found")
    static let invalidProjectURL = ReleaseKitError.Code(rawValue: "invalid_project_url")
    static let apiURLNotFound = ReleaseKitError.Code(rawValue: "api_url_not_found")
    // Release runner
    static let noCommitsToCreateRelease = ReleaseKitError.Code(rawValue: "no_commits_to_create_release")
    static let cantFindCurrentDirectory = ReleaseKitError.Code(rawValue: "cant_find_current_directory")
    static let cantCreateReleaseManifest = ReleaseKitError.Code(rawValue: "cant_create_release_manifest")
    /// Changelog
    static let invalidVersionFormat = ReleaseKitError.Code(rawValue: "invalid_version_format")
    // Manifest
    static let manifestInvalidPath = ReleaseKitError.Code(rawValue: "manifest_invalid_path")
    static let manifestNoData = ReleaseKitError.Code(rawValue: "manifest_no_data")
    static let manifestFileTooLarge = ReleaseKitError.Code(rawValue: "manifest_file_too_large")
    static let manifestDecodingError = ReleaseKitError.Code(rawValue: "manifest_decoding_error")
    static let manifestValidationFailed = ReleaseKitError.Code(rawValue: "manifest_validation_failed")
    static let manifestOtherError = ReleaseKitError.Code(rawValue: "manifest_other_error")
    /// ChangeLog writer
    static let couldNotCreateDataFromChangeLog = ReleaseKitError
        .Code(rawValue: "could_not_create_data_from_changelog")
    static let couldNotReadDataFromFile = ReleaseKitError.Code(rawValue: "could_not_read_data_from_file")
    static let couldNotWriteDataToFile = ReleaseKitError.Code(rawValue: "could_not_write_data_to_file")
    /// Command execution
    static let shellBinaryNotFound = ReleaseKitError.Code(rawValue: "shell_binary_not_found")
    static let scriptExecutionFailed = ReleaseKitError.Code(rawValue: "script_execution_failed")
}

extension ReleaseKitError {
    static func projectIdNotFound() -> Self {
        ReleaseKitError(
            code: .projectIdNotFound,
            reason: "The project ID could not be found.",
            solutions: [
                "Set GITLAB_PROJECT_ID / CI_PROJECT_ID / GITHUB_REPOSITORY env var.",
                "pass --project-id."
            ]
        )
    }

    static func projectIdCantBeSplit() -> Self {
        ReleaseKitError(
            code: .projectIdCantBeSplit,
            reason: "The GitHub project ID cannot be split into owner/repo.",
            solutions: ["Ensure GITHUB_REPOSITORY is in the format 'owner/repo'."]
        )
    }

    static func accessTokenNotFound() -> Self {
        ReleaseKitError(
            code: .accessTokenNotFound,
            reason: "The access token could not be found.",
            solutions: [
                "Set GITLAB_TOKEN / CI_JOB_TOKEN / GITHUB_TOKEN env var.",
                "pass --access-token."
            ]
        )
    }

    static func projectURLNotFound() -> Self {
        ReleaseKitError(
            code: .projectURLNotFound,
            reason: "The project URL could not be found.",
            solutions: [
                "Set CI_PROJECT_URL / GITHUB_SERVER_URL env var.",
                "pass --project-url."
            ]
        )
    }

    static func invalidProjectURL(_ urlString: String) -> Self {
        ReleaseKitError(
            code: .invalidProjectURL,
            reason: "The project URL '\(urlString)' is not a valid URL.",
            solutions: [
                "Check the value of CI_PROJECT_URL / GITHUB_SERVER_URL.",
                "pass --project-url."
            ]
        )
    }

    static func apiURLNotFound() -> Self {
        ReleaseKitError(
            code: .apiURLNotFound,
            reason: "The API URL could not be found.",
            solutions: [
                "Set CI_API_V4_URL / GITHUB_API_URL env var.",
                "pass --provider-url."
            ]
        )
    }

    static func cantConvertProjectID(_ id: String) -> Self {
        ReleaseKitError(
            code: .cantConvertProjectID,
            reason: "Cannot convert project ID '\(id)' to an integer.",
            solutions: ["Ensure the project ID is a valid integer."]
        )
    }

    static func noCommitsToCreateRelease() -> Self {
        ReleaseKitError(
            code: .noCommitsToCreateRelease,
            reason: "No commits found to create a release.",
            solutions: ["Ensure there are new commits since the last tag."]
        )
    }

    static func cantFindCurrentDirectory() -> Self {
        ReleaseKitError(
            code: .cantFindCurrentDirectory,
            reason: "The current working directory could not be determined.",
            solutions: ["Pass --path with an explicit directory."]
        )
    }

    static func cantCreateReleaseManifest(_ message: String) -> Self {
        ReleaseKitError(
            code: .cantCreateReleaseManifest,
            reason: "Cannot create release manifest: \(message)",
            solutions: ["Check the releaserc.yml configuration file."]
        )
    }

    static func invalidVersionFormat(_ tag: String) -> Self {
        ReleaseKitError(
            code: .invalidVersionFormat,
            reason: "Invalid version format: '\(tag)'. Expected MAJOR.MINOR.PATCH.",
            solutions: ["Use a valid semantic version tag, e.g. '1.2.3' or 'v1.2.3'."]
        )
    }

    static func manifestInvalidPath(_ path: String) -> Self {
        ReleaseKitError(
            code: .manifestInvalidPath,
            reason: "Manifest file not found at path: '\(path)'.",
            solutions: ["Ensure the releaserc.yml file exists at the expected location."]
        )
    }

    static func manifestNoData() -> Self {
        ReleaseKitError(
            code: .manifestNoData,
            reason: "The manifest file contains no data.",
            solutions: ["Check that the releaserc.yml file is not empty."]
        )
    }

    static func manifestFileTooLarge(size: Int) -> Self {
        ReleaseKitError(
            code: .manifestFileTooLarge,
            reason: "Manifest file is too large: \(size) bytes.",
            solutions: ["Keep the releaserc.yml file under the maximum allowed size."]
        )
    }

    static func manifestDecodingError(_ message: String) -> Self {
        ReleaseKitError(
            code: .manifestDecodingError,
            reason: "Manifest decoding error: \(message)",
            solutions: ["Check the releaserc.yml file for syntax or type errors."]
        )
    }

    static func manifestValidationFailed(path: [String], reason: String) -> Self {
        ReleaseKitError(
            code: .manifestValidationFailed,
            reason: "Manifest validation failed at '\(path.joined(separator: "."))': \(reason)",
            solutions: ["Fix the invalid field in the releaserc.yml file."]
        )
    }

    static func manifestOtherError(_ message: String) -> Self {
        ReleaseKitError(
            code: .manifestOtherError,
            reason: "Manifest error: \(message)",
            solutions: ["Check the releaserc.yml file."]
        )
    }

    static func couldNotCreateDataFromChangeLog() -> Self {
        ReleaseKitError(
            code: .couldNotCreateDataFromChangeLog,
            reason: "Could not convert the changelog string to UTF-8 data.",
            solutions: ["Ensure the changelog content contains only valid UTF-8 characters."]
        )
    }

    static func couldNotReadDataFromFile(_ path: String, underlyingError: Error) -> Self {
        ReleaseKitError(
            code: .couldNotReadDataFromFile,
            reason: "Could not read data from file '\(path)': \(underlyingError.localizedDescription)",
            solutions: ["Check that the file exists and has read permissions."]
        )
    }

    static func couldNotWriteDataToFile(underlyingError: Error) -> Self {
        ReleaseKitError(
            code: .couldNotWriteDataToFile,
            reason: "Could not write data to file: \(underlyingError.localizedDescription)",
            solutions: ["Check that the destination directory exists and has write permissions."]
        )
    }

    static func shellBinaryNotFound() -> Self {
        ReleaseKitError(
            code: .shellBinaryNotFound,
            reason: "Could not find a shell binary (zsh or sh) on the system.",
            solutions: ["Ensure zsh or sh is installed and available in PATH."]
        )
    }

    static func scriptExecutionFailed(script: String, underlyingError: any Error) -> Self {
        ReleaseKitError(
            code: .scriptExecutionFailed,
            reason: "Script failed: '\(script)'. \(message(of: underlyingError))",
            solutions: [
                "Check the script output above for details.",
                "Fix the failing script or remove it from the scripts list in releaserc.yml."
            ]
        )
    }

    /// The script's own stderr when it has one; its exit status otherwise.
    private static func message(of error: any Error) -> String {
        guard let output = (error as? CommandError)?.failureOutput, !output.isEmpty else {
            return error.localizedDescription
        }

        return output
    }
}
