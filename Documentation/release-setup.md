# Release CLI Setup

## Overview

The `semantic-release release` command creates versioned releases automatically by reading your Git history, computing the next semantic version, generating a changelog, and publishing the release to your Git provider.

It supports three operating modes:

- **GitLab CI** — credentials and project metadata are injected automatically by the runner.
- **GitHub Actions** — credentials and project metadata are injected automatically by the runner.
- **Local / manual** — all values are supplied via CLI flags or environment variables you set yourself.

---

## How the version is determined

The command reads commits since the last tag and bumps the version following [Conventional Commits](https://www.conventionalcommits.org):

| Commit type | Version bump |
|---|---|
| `feat!:` / `BREAKING CHANGE` | Major (`1.0.0 → 2.0.0`) |
| `feat:` | Minor (`1.0.0 → 1.1.0`) |
| `fix:` / `perf:` / `revert:` | Patch (`1.0.0 → 1.0.1`) |
| `chore:` / `docs:` / `ci:` / `style:` / `test:` | No bump (skipped) |

If no bump-worthy commits are found, no release is created.

---

## Manifest file (`releaserc.yml`)

Place an optional `releaserc.yml` at the root of your project to override defaults:

```yaml
version: 1
content:
  default_branch: main
  default_repository: origin
  tag_format: "${version}"
  scripts:
    - echo "post-release hook"
  git_glob_patterns:
    - "*.swift"
  skip_ci_label: "[skip ci]"   # omit to use this default
```

| Field | Default | Description |
|---|---|---|
| `default_branch` | `main` | Branch the release commit is pushed to. |
| `default_repository` | `origin` | Git remote name. |
| `tag_format` | `${version}` | Tag name template; `${version}` is replaced with the computed semver. |
| `scripts` | _(none)_ | Shell scripts executed after the release tag is pushed. |
| `git_glob_patterns` | _(none)_ | Glob patterns used to limit which changed files are staged. |
| `skip_ci_label` | `[skip ci]` | Token appended to the release commit when `--skip-ci` is active. Use `[skip actions]` on GitHub to skip only GitHub Actions. |

If the file is absent, built-in defaults are used and the command continues normally. A file that
exists but cannot be read, parsed or validated stops the command with a `manifest_*` error.

> See <doc:release-manifest> for the full manifest reference.

---

## CLI flags

All flags are optional when the equivalent environment variable is set.

```
USAGE: semantic-release release package [OPTIONS]

OPTIONS:
  --provider-url <url>        Git provider API base URL
  --project-id <id>           Project identifier (integer for GitLab, owner/repo for GitHub)
  --access-token <token>      API access token
  --project-url <url>         Repository web URL (e.g. https://gitlab.com/myorg/myrepo)
  --current-directory <path>  Project root; defaults to the working directory
  --dry-run                   Preview the release without publishing it
  --write-change-log          Append the generated changelog to CHANGELOG.md
  --skip-ci / --no-skip-ci    Append the skip-CI token to the release commit (default: --skip-ci). The token defaults to [skip ci]; override it with skip_ci_label in releaserc.yml.
  --rebase-on-reject          Rebase on the remote branch and push again when the release push is rejected as a non-fast-forward. Same as rebase_on_reject in releaserc.yml.
  --verbose                   Print detailed execution logs
  -h, --help                  Show help information.
```

---

## Setup — GitLab CI

GitLab CI injects most variables automatically. The minimum required configuration is a token with `api` scope.

### Required environment variables

| Variable | Description |
|---|---|
| `CI_PROJECT_ID` | GitLab project ID (injected automatically). |
| `CI_PROJECT_URL` | Full web URL of the project (injected automatically). |
| `CI_API_V4_URL` | GitLab REST API v4 base URL (injected automatically). |
| `GITLAB_TOKEN` | Personal or project access token with `api` + `write_repository` scope. Set this as a CI/CD variable. |
| `CI_JOB_TOKEN` | Fallback when `GITLAB_TOKEN` is absent; has limited write permissions. |

You can also override the project ID with `GITLAB_PROJECT_ID` if `CI_PROJECT_ID` is not suitable.

### Minimal `.gitlab-ci.yml`

```yaml
release:
  image: <an image with semantic-release installed>
  script:
    - semantic-release release package --write-change-log
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
```

The job uses `CI_PROJECT_ID`, `CI_PROJECT_URL`, `CI_API_V4_URL`, and `GITLAB_TOKEN` automatically — no flags needed.

### With explicit flags (useful for cross-project releases)

```yaml
release:
  script:
    - semantic-release release package
        --project-id $MY_PROJECT_ID
        --access-token $MY_TOKEN
        --project-url $MY_PROJECT_URL
        --provider-url $CI_API_V4_URL
```

---

## Setup — GitHub Actions

GitHub Actions injects `GITHUB_TOKEN`, `GITHUB_REPOSITORY`, `GITHUB_SERVER_URL`, and `GITHUB_API_URL` for every workflow run.

### Required environment variables

| Variable | Description |
|---|---|
| `GITHUB_REPOSITORY` | Owner and repository in `owner/repo` format (injected automatically). |
| `GITHUB_SERVER_URL` | Base URL of the GitHub server (injected automatically). |
| `GITHUB_API_URL` | GitHub REST API base URL (injected automatically). |
| `GITHUB_TOKEN` | Workflow token with `contents: write` permission (injected automatically). |

### Minimal workflow step

```yaml
- name: Create release
  run: semantic-release release package --write-change-log
  env:
    GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

The workflow permission must allow writing contents:

```yaml
permissions:
  contents: write
```

### With explicit flags

```yaml
- name: Create release
  run: |
    semantic-release release package \
      --project-id $GITHUB_REPOSITORY \
      --access-token ${{ secrets.MY_CUSTOM_TOKEN }} \
      --project-url $GITHUB_SERVER_URL/$GITHUB_REPOSITORY \
      --provider-url $GITHUB_API_URL
```

---

## Setup — Local / manual

For local runs, export the required variables or pass them as CLI flags directly.

### GitLab project

```bash
export GITLAB_TOKEN="glpat-xxxxxxxxxxxxxxxxxxxx"
export CI_PROJECT_ID="12345678"
export CI_PROJECT_URL="https://gitlab.com/myorg/myrepo"
export CI_API_V4_URL="https://gitlab.com/api/v4"

semantic-release release package --dry-run --verbose
```

### GitHub repository

```bash
export GITHUB_TOKEN="ghp_xxxxxxxxxxxxxxxxxxxx"
export GITHUB_REPOSITORY="myorg/myrepo"
export GITHUB_SERVER_URL="https://github.com"
export GITHUB_API_URL="https://api.github.com"

semantic-release release package --dry-run --verbose
```

### Self-hosted instances

Pass your instance URLs via flags:

```bash
# GitLab self-hosted
semantic-release release package \
  --provider-url https://gitlab.example.com/api/v4 \
  --project-url https://gitlab.example.com/myorg/myrepo \
  --project-id 42 \
  --access-token $GITLAB_TOKEN

# GitHub Enterprise
semantic-release release package \
  --provider-url https://api.github.example.com \
  --project-url https://github.example.com/myorg/myrepo \
  --project-id myorg/myrepo \
  --access-token $GITHUB_TOKEN
```

---

## Initial release (no tags yet)

When the repository has no tags reachable from `HEAD`, the command treats the project as a first release. It scans commits from the very beginning of `HEAD`'s history, applies the usual semantic-version rules, and publishes the first tag automatically.

### Default first version

If no override is provided, the first release is tagged `1.0.0`.

```bash
semantic-release release package --dry-run --verbose
# Output: next version → 1.0.0
```

### Overriding the initial version

Set the `GIT_INITIAL_TAG` environment variable to start from a different version:

```bash
GIT_INITIAL_TAG=0.1.0 semantic-release release package
```

This is useful when a project already has a conventional versioning history but no git tags, or when you want to bootstrap at a specific version (e.g. `2.0.0` after a rewrite).

The variable works in CI too — set it as a project-level CI/CD variable alongside `GITLAB_TOKEN` / `GITHUB_TOKEN`:

```yaml
# GitLab CI
variables:
  GIT_INITIAL_TAG: "0.1.0"
```

```yaml
# GitHub Actions
env:
  GIT_INITIAL_TAG: "0.1.0"
```

### What counts as "no tags"

The command only considers tags **reachable from the current `HEAD`** (ancestors of the current commit). Tags on other branches are ignored. This means:

- A freshly cloned repository with no tags → first release.
- A new branch cut from a tagged commit → the parent tag is found, no first-release logic is triggered.
- A branch that was never branched from a tagged commit → first-release logic applies, even if other branches have tags.

---

## Dry run

Use `--dry-run` to preview what the command would do without pushing any tag, commit, or release:

```bash
semantic-release release package --dry-run --verbose
```

The output shows the computed next version, the generated changelog entries, and any scripts that would run — nothing is written to the remote.

---

## Push rejected (non-fast-forward)

With `--write-change-log` the command commits `CHANGELOG.md` (plus anything in `git_glob_patterns`) and pushes it
to `default_branch` before creating the tag. CI checks out a **detached HEAD** at the pipeline's commit, so that
push carries whatever the branch looked like when the runner cloned. If the branch moved in the meantime, git
rejects the push:

```text
 ! [rejected]        HEAD -> main (non-fast-forward)
hint: Updates were rejected because a pushed branch tip is behind its remote counterpart.
```

The branch moves whenever an MR/PR is merged while the release pipeline runs, a previous release job already
pushed its `chore(release):` commit (a re-run, or two pipelines racing), or the pipeline sat queued while `main`
advanced. Because the tag is created **after** the push, a rejected push also means no release — and re-running
stacks a second changelog commit on the same stale base, which fails the same way.

### Recover automatically

```bash
semantic-release release package --write-change-log --rebase-on-reject
```

```yaml
# releaserc.yml — same effect, no flag needed
content:
  rebase_on_reject: true
```

On a rejection the command fetches `default_branch`, rebases the release commit onto it (`--autostash`) and pushes
**once** more. If the rebase conflicts it is aborted and the job fails with `rebase_on_remote_branch_failed`; if the
retry is rejected again the job fails with `push_rejected_non_fast_forward`. Nothing is ever force-pushed.

### Prevent it

```yaml
release:
  variables:
    GIT_DEPTH: 0          # full history: also stops getLastTag from seeing "no tags" in a shallow clone
  resource_group: release # one release job at a time
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
```

On GitHub Actions the equivalents are `actions/checkout` with `fetch-depth: 0` and a `concurrency:` group.
Keep `--skip-ci` on (the default) so the release commit does not trigger the pipeline that produced it.

---

## Troubleshooting

| Error code | Meaning | Fix |
|---|---|---|
| `project_id_not_found` | No project ID was resolved. | Set `CI_PROJECT_ID` / `GITLAB_PROJECT_ID` / `GITHUB_REPOSITORY` or pass `--project-id`. |
| `access_token_not_found` | No token was found. | Set `GITLAB_TOKEN` / `CI_JOB_TOKEN` / `GITHUB_TOKEN` or pass `--access-token`. |
| `project_url_not_found` | Project web URL is missing. | Set `CI_PROJECT_URL` / `GITHUB_SERVER_URL` or pass `--project-url`. |
| `api_url_not_found` | API base URL is missing. | Set `CI_API_V4_URL` / `GITHUB_API_URL` or pass `--provider-url`. |
| `no_commits_to_create_release` | No release-worthy commits since the last tag. | Add a `feat:` or `fix:` commit before running the command. |
| `invalid_version_format` | The previous tag cannot be parsed as semver. | Ensure the last tag uses `MAJOR.MINOR.PATCH` or `vMAJOR.MINOR.PATCH`. |
| `manifest_invalid_path` | `releaserc.yml` was not found at the given path. | Check `--current-directory` or remove the manifest to use defaults. |
| `push_rejected_non_fast_forward` | The branch moved while the job was running, so the release commit is behind it. | See [Push rejected (non-fast-forward)](#push-rejected-non-fast-forward) — enable `--rebase-on-reject`, or rebase by hand. |
| `rebase_on_remote_branch_failed` | `--rebase-on-reject` could not rebase on the remote branch (conflict, or a shallow clone with no common ancestor). | Resolve the conflict locally, or set `GIT_DEPTH: 0` on the job. |
