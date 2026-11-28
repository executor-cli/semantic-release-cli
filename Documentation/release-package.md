#  Realese

## Overview

Create a release for specific package or application

## Environment variables

- `GIT_AUTHOR_EMAIL`: The Git author email address from the GIT_AUTHOR_EMAIL environment variable.
- `GIT_AUTHOR_NAME`: The Git author name from the GIT_AUTHOR_NAME environment variable.
- `CI_JOB_TOKEN`: The CI job token from the CI_JOB_TOKEN environment variable.
- `CI_SERVER_HOST`: The CI server host from the CI_SERVER_HOST environment variable.
- `CI_PROJECT_PATH`: The CI project path from the CI_PROJECT_PATH environment variable.
- `CI_REPOSITORY_URL`: The CI repository url from the CI_REPOSITORY_URL environment variable.
- `GITLAB_TOKEN`: The CI GITLAB_TOKEN environment variable, used to push commit by the bot_user.
- `GITLAB_TOKEN_NAME`: The CI GITLAB_TOKEN_NAME environment variable, used to push commit by the bot_user.
- `GIT_INITIAL_TAG`: The GIT_INITIAL_TAG to fallback for empty tags project.

## Description

```bash

OVERVIEW: Create a release for a Swift package repository.

USAGE: semantic-release release package [--provider-url <provider-url>] [--project-id <project-id>] [--access-token <access-token>] [--project-url <project-url>] [--current-directory <current-directory>] [--dry-run] [--write-change-log] [--skip-ci] [--no-skip-ci] [--rebase-on-reject] [--verbose]

OPTIONS:
  --provider-url <provider-url>
                          The git repository api URL (default: https://gitlab.com/api/v4)
  --project-id <project-id>
                          The git project ID
  --access-token <access-token>
                          The access token
  --project-url <project-url>
                          The access token
  --current-directory <current-directory>
                          The current directory.
                          default is current directory `.`
  --dry-run               Check if the command would do any changes
  --write-change-log      Enable writing a changelog
  --skip-ci/--no-skip-ci  Skip ci (default: --skip-ci)
  --rebase-on-reject      Rebase on the remote branch and push again when the
                          release push is rejected as a non-fast-forward (the
                          branch moved while the job was running). Same as
                          rebase_on_reject in releaserc.yml.
  --verbose               Enable verbose mode
  -h, --help              Show help information.
```
