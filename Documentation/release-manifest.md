# Release Manifest (`releaserc.yml`)

Configure the release pipeline without touching source code.

## Overview

The release manifest is an optional YAML file that customises how `semantic-release release package` behaves.
Place it at the root of your project under the name **`releaserc.yml`**.

When the file is absent, all fields fall back to their built-in defaults and the command continues
normally. A file that exists but cannot be read, parsed or validated stops the command with a
`manifest_*` error.

---

## File location and name

```
<project-root>/
└── releaserc.yml      ← must be exactly this name
```

The file is looked up relative to the value of `--current-directory` (defaults to the working
directory when the command is invoked).

---

## Structure

Every valid manifest has a top-level `version` integer and a `content` block that holds the
release configuration:

```yaml
version: 1
content:
  default_branch: main
  default_repository: origin
  tag_format: "${version}"
  scripts:
    - echo "running post-release hook"
  git_glob_patterns:
    - "Sources/**/*.swift"
  skip_ci_label: "[skip ci]"
  rebase_on_reject: false
```

The `version` field is reserved for future schema evolution.  Use `1` today.

---

## Fields

### `default_branch`

| | |
|---|---|
| **Type** | `String` |
| **Default** | `main` |
| **YAML key** | `default_branch` |

The branch to which the release commit (and tag) is pushed.

```yaml
content:
  default_branch: develop
```

---

### `default_repository`

| | |
|---|---|
| **Type** | `String` |
| **Default** | `origin` |
| **YAML key** | `default_repository` |

The Git remote name used when pushing.

```yaml
content:
  default_repository: upstream
```

---

### `tag_format`

| | |
|---|---|
| **Type** | `String` |
| **Default** | `${version}` |
| **YAML key** | `tag_format` |

Template for the tag name. The placeholder `${version}` is replaced with the computed
semantic version string.

```yaml
content:
  tag_format: "v${version}"      # produces e.g. v1.2.3
```

---

### `scripts`

| | |
|---|---|
| **Type** | `[String]` (optional) |
| **Default** | _(none)_ |
| **YAML key** | `scripts` |

An ordered list of shell commands executed after the release tag is pushed.  Each entry is
run through the default shell.  The following substitution tokens are available inside each
script string:

| Token | Replaced with |
|---|---|
| `${lastRelease.version}` | Previous semver tag (empty string when no prior tag exists). |
| `${nextRelease.version}` | Newly computed semver tag. |
| `${nextRelease.type}` | Version bump type: `major`, `minor`, or `patch` (or `none`). |

```yaml
content:
  scripts:
    - 'echo "Released ${nextRelease.version} (${nextRelease.type} bump)"'
    - 'make post-release VERSION=${nextRelease.version}'
```

If any script exits with a non-zero status, the remaining scripts are skipped and the release
command reports an error.

---

### `git_glob_patterns`

| | |
|---|---|
| **Type** | `[String]` (optional) |
| **Default** | _(none — only `CHANGELOG.md` is always staged)_ |
| **YAML key** | `git_glob_patterns` |

Additional glob patterns used to select files for the release commit.  `CHANGELOG.md` is
always included; every pattern listed here is evaluated relative to `--current-directory`
and the matched files are added on top.

```yaml
content:
  git_glob_patterns:
    - "Sources/**/*.swift"
    - "*.podspec"
```

---

### `skip_ci_label`

| | |
|---|---|
| **Type** | `String` (optional) |
| **Default** | `[skip ci]` |
| **YAML key** | `skip_ci_label` |

The token appended to the release commit message when the `--skip-ci` flag is active (which
it is by default).  Its purpose is to prevent CI from treating the automated release commit
as a new trigger and starting an infinite release loop.

Both GitLab CI and GitHub Actions recognise `[skip ci]` out of the box.  However, GitHub
also supports the more targeted token `[skip actions]`, which skips only GitHub Actions
without interfering with other CI systems that may share the same repository (e.g. a
third-party status check).

**GitLab (default behaviour — omit the key):**

```yaml
version: 1
content:
  default_branch: main
```

The release commit message will be: `chore(release): 1.2.3 [skip ci]`

**GitHub Actions (skip only Actions):**

```yaml
version: 1
content:
  default_branch: main
  skip_ci_label: "[skip actions]"
```

The release commit message will be: `chore(release): 1.2.3 [skip actions]`

**Disable the skip token entirely (`--no-skip-ci` flag):**

The `skip_ci_label` field has no effect when `--no-skip-ci` is passed on the command line —
no token is appended regardless of the manifest value.

---

### `rebase_on_reject`

| | |
|---|---|
| **Type** | `Bool` (optional) |
| **Default** | `false` |
| **YAML key** | `rebase_on_reject` |

Controls what happens when the release push is rejected as a non-fast-forward — the branch moved
while the job was running (a merged request, a concurrent release job, a queued pipeline).

With `false` (the default) the release fails with `push_rejected_non_fast_forward` and the manual fix.
With `true` the command fetches `default_branch`, rebases the release commit onto it and pushes **once**
more; a conflicting rebase is aborted and reported as `rebase_on_remote_branch_failed`. Nothing is ever
force-pushed.

```yaml
version: 1
content:
  default_branch: main
  rebase_on_reject: true
```

`--rebase-on-reject` on the command line has the same effect; either source enables it. See
<doc:release-setup> for the CI-side settings that stop the rejection from happening at all.

---

## Minimal examples

**GitLab CI — all defaults:**

```yaml
version: 1
content:
  default_branch: main
```

**GitHub Actions — with `[skip actions]`:**

```yaml
version: 1
content:
  default_branch: main
  skip_ci_label: "[skip actions]"
```

**Full manifest with all fields:**

```yaml
version: 1
content:
  default_branch: main
  default_repository: origin
  tag_format: "v${version}"
  skip_ci_label: "[skip actions]"
  git_glob_patterns:
    - "Sources/**/*.swift"
  scripts:
    - 'echo "Released ${nextRelease.version}"'
```

---

## Validation

The manifest is validated on load.  The following fields are required to be non-empty when
present:

- `default_branch`
- `default_repository`
- `tag_format`

Each `git_glob_patterns` entry must be a path relative to the project (no leading `/`), and the
file must be at most 1 MB.

A malformed or unreadable file causes the command to exit with a `manifest_*` error code.
See the Troubleshooting section of <doc:release-setup> for the full list of error codes.
