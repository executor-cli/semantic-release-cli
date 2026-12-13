# semantic-release

Check merge/pull request requirements and release Swift package repositories, on GitLab and GitHub.

The `check-ci` and `release` commands were extracted from [executor](https://gitlab.com/intech-consulting-app/shared/executor).
Command names, options, environment variables and comment markers are unchanged, so a pipeline moves over by
replacing `executor` with `semantic-release`:

```bash
semantic-release check-ci commit-title [<path>]
semantic-release check-ci merge-request-title [--post-comment]
semantic-release check-ci merge-request-changes [--post-comment]
semantic-release release package [--dry-run] [--write-change-log]
```

## Documentation

- [check-ci](Documentation/check-ci-cli.md)
- [release package](Documentation/release-package.md)
- [release setup](Documentation/release-setup.md)
- [release manifest](Documentation/release-manifest.md)

## Build and test

```bash
swift build -c release
mise run test
```

`mise run test` runs `swift test` under a 10-minute time limit and names the last started test if it is hit.

Requires Swift 6.3 and runs on macOS 14+ and Linux. The `gitlab-network` and `logger-kit` dependencies are still
hosted on GitLab, so resolving needs access to them.

## Modules

| Module | Role |
|---|---|
| `CheckCI` | Commit, merge-request title and changed-files checks |
| `ReleaseKit` | Next version, changelog, release commit and provider release |
| `GitCommandLine` | Git commands and CI environment variables |
| `PullRequestCommentKit` | Posts and replaces merge/pull request comments |
| `SemanticReleaseCore`, `CommandLineKitCompat`, `LoggingKitCompat` | Copied from executor; shared until they get their own package |

Each module that builds services registers them in a `<Module>Plugin` (for example `ReleaseKitPlugin`) with
[cascade-kit](https://github.com/amine2233/cascade-kit). The `semantic-release` executable assembles all the plugins
once at startup. Services declare what they need with `@Dependency(\.key)`, which falls back to the live service when
nothing is assembled; tests override a key with `withDependencies`.
