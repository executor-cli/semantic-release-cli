// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "semantic-release-cli",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "CheckCI", targets: ["CheckCI"]),
        .library(name: "ReleaseKit", targets: ["ReleaseKit"]),
        .library(name: "GitCommandLine", targets: ["GitCommandLine"]),
        .library(name: "PullRequestCommentKit", targets: ["PullRequestCommentKit"]),
        .executable(name: "semantic-release", targets: ["SemanticReleaseCLI"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2"),
        .package(url: "https://github.com/amine2233/swift-command-line-kit.git", exact: "1.1.0"),
        .package(url: "https://github.com/tuist/Path", exact: "0.3.8"),
        .package(
            url: "https://github.com/amine2233/swift-git-provides-network.git",
            from: "1.0.0"
        ),
        .package(url: "https://github.com/amine2233/swift-logger-kit.git", from: "1.0.0"),
        .package(url: "https://github.com/jpsim/Yams.git", from: "6.0.2"),
        .package(url: "https://github.com/amine2233/Validation.git", from: "0.0.2"),
        .package(url: "https://github.com/ordo-one/TextTable", from: "0.0.2"),
        .package(url: "https://github.com/amine2233/cascade-kit.git", exact: "1.0.0")
    ],
    targets: [
        .executableTarget(
            name: "SemanticReleaseCLI",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .target(name: "CheckCI"),
                .target(name: "CommandLineKitCompat"),
                .target(name: "ExecutorCore"),
                .target(name: "GitCommandLine"),
                .target(name: "LoggingKitCompat"),
                .target(name: "PullRequestCommentKit"),
                .target(name: "ReleaseKit"),
                .product(name: "TextTable", package: "TextTable")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "CommandLineKitCompat",
            dependencies: [
                .product(name: "CommandLineKit", package: "swift-command-line-kit")
            ]
        ),
        .testTarget(
            name: "CommandLineKitCompatTests",
            dependencies: [.target(name: "CommandLineKitCompat")]
        ),
        .target(
            name: "ExecutorCore",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .product(name: "Path", package: "Path")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "ExecutorCoreTests",
            dependencies: [
                .target(name: "ExecutorCore"),
                .product(name: "CascadeKit", package: "cascade-kit")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "LoggingKitCompat",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .target(name: "ExecutorCore"),
                .product(name: "LoggerKit", package: "swift-logger-kit"),
                .product(name: "LoggerKitSyslog", package: "swift-logger-kit"),
                .product(name: "LoggerKitStderr", package: "swift-logger-kit")
            ]
        ),
        .target(
            name: "GitCommandLine",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .target(name: "CommandLineKitCompat"),
                .product(name: "GitProviderNetwork", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkDetection", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkGitlab", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkGithub", package: "swift-git-provides-network"),
                .target(name: "ExecutorCore")
            ]
        ),
        .testTarget(
            name: "GitCommandLineTests",
            dependencies: [
                .target(name: "GitCommandLine"),
                .product(name: "CascadeKit", package: "cascade-kit")
            ]
        ),
        .target(
            name: "CheckCI",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .target(name: "CommandLineKitCompat"),
                .target(name: "GitCommandLine"),
                .target(name: "ExecutorCore")
            ]
        ),
        .testTarget(
            name: "CheckCITests",
            dependencies: [
                .target(name: "CheckCI"),
                .target(name: "GitCommandLine"),
                .product(name: "CascadeKit", package: "cascade-kit")
            ]
        ),
        .target(
            name: "ReleaseKit",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .target(name: "CommandLineKitCompat"),
                .target(name: "GitCommandLine"),
                .product(name: "GitProviderModel", package: "swift-git-provides-network"),
                .product(name: "Yams", package: "Yams"),
                .product(name: "Validation", package: "Validation")
            ]
        ),
        .testTarget(
            name: "ReleaseKitTests",
            dependencies: [
                .target(name: "ReleaseKit"),
                .target(name: "CommandLineKitCompat"),
                .product(name: "CascadeKit", package: "cascade-kit")
            ],
            resources: [
                .copy("Resources/environments.gitlab.txt"),
                .copy("Resources/environments.github.txt")
            ]
        ),
        .target(
            name: "PullRequestCommentKit",
            dependencies: [
                .product(name: "CascadeKit", package: "cascade-kit"),
                .product(name: "GitProviderModel", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetwork", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkDetection", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkGitlab", package: "swift-git-provides-network"),
                .product(name: "GitProviderNetworkGithub", package: "swift-git-provides-network"),
                .target(name: "LoggingKitCompat"),
                .target(name: "ExecutorCore")
            ]
        ),
        .testTarget(
            name: "PullRequestCommentKitTests",
            dependencies: [
                .target(name: "PullRequestCommentKit"),
                .product(name: "CascadeKit", package: "cascade-kit")
            ]
        )
    ]
)
