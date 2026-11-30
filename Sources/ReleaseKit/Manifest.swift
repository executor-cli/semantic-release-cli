import ExecutorCore
import Foundation
import Validation
import Yams

/// Configuration block embedded inside ``Manifest`` under the `content` YAML key.
///
/// Optional properties may be omitted from `releaserc.yml`; the non-optional ones are required keys —
/// synthesized decoding does not fall back to the Swift default when a key is missing.
struct Release: Codable, Equatable, Sendable {
    /// Branch the release commit is pushed to. YAML key: `default_branch`.
    var defaultBranch: String = "main"
    /// Git remote name used when pushing. YAML key: `default_repository`.
    var defaultRepository: String = "origin"
    /// Template for the tag name; `${version}` is replaced with the computed semver. YAML key: `tag_format`.
    var tagFormat: String = "${version}"
    /// Shell scripts run after the release tag is pushed. YAML key: `scripts`.
    var scripts: [String]?
    /// Glob patterns that restrict which changed files are staged in the release commit. YAML key:
    /// `git_glob_patterns`.
    var gitGlobPatterns: [String]?
    /// The commit-message token that tells CI to skip pipeline execution.
    ///
    /// When `nil` (the default), the token `[skip ci]` is appended to the release commit message when
    /// `--skip-ci` is active. Set this to a provider-specific alternative — for example `"[skip actions]"`
    /// on GitHub Actions — to skip only that provider's pipeline without affecting other CI systems
    /// on the same repository. YAML key: `skip_ci_label`.
    var skipCILabel: String?
    /// Rebases on the remote branch and pushes once more when the release push is rejected as a
    /// non-fast-forward — which happens when the branch moves while the job runs. `nil`/`false` (the
    /// default) makes the push fail instead, with the reason and the manual fix. YAML key:
    /// `rebase_on_reject`.
    var rebaseOnReject: Bool?

    enum CodingKeys: String, CodingKey {
        case defaultBranch = "default_branch"
        case defaultRepository = "default_repository"
        case tagFormat = "tag_format"
        case scripts
        case gitGlobPatterns = "git_glob_patterns"
        case skipCILabel = "skip_ci_label"
        case rebaseOnReject = "rebase_on_reject"
    }
}

extension Release {
    static var `default`: Release {
        Release(
            defaultBranch: "main",
            defaultRepository: "origin",
            tagFormat: "${version}",
            scripts: nil,
            gitGlobPatterns: nil,
            skipCILabel: nil,
            rebaseOnReject: nil
        )
    }
}

extension Release: Validatable, Reflectable {
    /// Defines validation rules for the `Label` model.
    ///
    /// - Returns: A collection of validations to be applied to instances of `Label`.
    /// - Throws: An error if the validation configuration fails.
    static func validations() throws -> Validation.Validations<Self> {
        var validations = Validations(Self.self)
        try validations.add(\.defaultBranch, !.empty)
        try validations.add(\.defaultRepository, !.empty)
        try validations.add(\.tagFormat, !.empty)
        try validations.add(\.gitGlobPatterns, "relative paths") { patterns in
            if let absolute = patterns?.first(where: { $0.hasPrefix("/") }) {
                throw BasicValidationError(
                    "'\(absolute)' is an absolute path; use a path relative to the project"
                )
            }
        }
        return validations
    }
}

/// The Manifest YML Representation
struct Manifest: Codable, Equatable, Sendable {
    /// The version of the manifest
    var version: Int = 1
    /// The content of the manifest
    var content: Release

    /// Initializes a new instance with the specified version and associated labels.
    ///
    /// - Parameters:
    ///   - version: The version number associated with the data.
    ///   - labels: An array of `Label` items relevant to this version.
    init(version: Int, content: Release) {
        self.version = version
        self.content = content
    }

    /// Initializes a new instance by parsing a YAML string.
    ///
    /// - Parameter yml: A `String` containing YAML-formatted data.
    /// - Throws: An error if the YAML cannot be parsed or is invalid.
    init(yml: String) throws {
        self = try YAMLDecoder().decode(Self.self, from: yml)
    }
}

extension Manifest {
    /// Loads an instance of the current type from a file in the specified directory.
    ///
    /// - Parameters:
    ///   - directory: The directory path where the file is located. Defaults to the current directory
    /// (`"."`).
    ///   - maxByteSize: The maximum number of bytes to read. Defaults to `Self.maxByteSize`.
    ///   - fileManager: A file manager used to perform file operations. Defaults to `FileManager.default`.
    /// - Returns: An optional instance of `Self` if loading and decoding succeed; otherwise, `nil`.
    static func load(
        in directory: String = ".",
        maxByteSize: Int = Self.maxByteSize,
        fileManager: FileManagerProtocol = FileManager.default
    ) -> Self? {
        let path = directory.hasSuffix("/")
            ? "\(directory)\(fileName)"
            : "\(directory)/\(fileName)"
        return try? load(from: path, fileManager: fileManager)
    }

    /// Loads and decodes an instance of `Self` from a file at the specified path.
    ///
    /// - Parameters:
    ///   - path: The full file system path to the file to load.
    ///   - fileManager: The file manager used to access the file. Defaults to `FileManager.default`.
    /// - Returns: An instance of `Self` decoded from the file's contents.
    /// - Throws: An error if the file cannot be read or the data cannot be decoded.
    @discardableResult
    static func load(
        from path: String,
        fileManager: FileManagerProtocol = FileManager.default
    ) throws -> Self {
        guard fileManager.fileExists(atPath: path) else {
            throw ReleaseKitError.manifestInvalidPath(path)
        }
        guard let data = fileManager.contents(atPath: path) else {
            throw ReleaseKitError.manifestNoData()
        }

        return try load(data: data)
    }

    /// Decodes an instance of `Self` from raw data.
    ///
    /// - Parameters:
    ///   - data: The raw `Data` to decode.
    ///   - maxByteSize: The maximum number of bytes allowed for decoding. Defaults to `maxByteSize`.
    /// - Returns: A decoded instance of `Self`.
    /// - Throws: An error if the data exceeds `maxByteSize` or fails to decode.
    @discardableResult
    static func load(
        data: Data,
        maxByteSize: Int = maxByteSize
    ) throws -> Self {
        guard data.count <= maxByteSize else {
            throw ReleaseKitError.manifestFileTooLarge(size: data.count)
        }

        var manifest: Self
        do {
            manifest = try .init(yml: String(decoding: data, as: UTF8.self))
        } catch let error as DecodingError {
            switch error {
            case let .typeMismatch(_, context):
                throw ReleaseKitError.manifestDecodingError(
                    "Error at path '\(context.codingPath.map(\.stringValue).joined(separator: "."))': \(context.debugDescription)"
                )

            case let .valueNotFound(_, context):
                throw ReleaseKitError.manifestDecodingError(
                    "Error at path '\(context.codingPath.map(\.stringValue).joined(separator: "."))': \(context.debugDescription)"
                )

            case let .keyNotFound(key, _):
                throw ReleaseKitError.manifestDecodingError("Key not found: '\(key.stringValue)'.")

            case let .dataCorrupted(context):
                throw ReleaseKitError.manifestDecodingError("Data corrupted: '\(context.debugDescription)'")

            @unknown default:
                throw ReleaseKitError.manifestDecodingError("\(error)")
            }
        } catch {
            throw ReleaseKitError.manifestDecodingError("\(error)")
        }

        do {
            try manifest.content.validate()
        } catch let error as ValidationError {
            throw ReleaseKitError.manifestValidationFailed(path: error.path, reason: error.reason)
        } catch {
            throw ReleaseKitError.manifestOtherError("\(error)")
        }

        return manifest
    }
}

extension Manifest {
    /// The default file name used for storing or retrieving label data.
    static var fileName: String {
        "releaserc.yml"
    }

    /// The maximum allowed byte size for reading label data.
    static var maxByteSize: Int {
        1_000_000
    }
}
