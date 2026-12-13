#!/usr/bin/env bash
#
# check_pr_comment.sh — manual pre-release verification for
# `executor check-ci merge-request-title --post-comment` against live targets on
# BOTH providers (the command auto-detects the provider; we force each one).
#
# For each selected provider the same four assertions run against a real,
# throwaway merge/pull request, checked via that provider's comments API:
#   1. invalid title + --post-comment → command exits non-zero AND a comment
#      carrying the hidden marker `<!-- semantic-release:comment:merge-request-title -->`
#      is present.
#   2. re-running the invalid case still leaves exactly one marked comment
#      (delete-then-recreate, no duplicates).
#   3. valid title + --post-comment → command exits zero AND the marked comment
#      is gone (success-clears).
#   4. invalid title WITHOUT the flag → exits non-zero AND no marked comment is
#      created (the feature stays fully gated).
#
# Cleanup (EXIT trap): any leftover marked comment is deleted on each selected
# provider. Idempotent and safe to re-run.
#
# Targets (defaults are the throwaway MR/PR; override via env):
#   GitHub  PR  amine2233/StateMachine#13
#   GitLab  MR  intech-consulting-app/shared/executor!181
#
# Required env vars (sourced from .envrc if present):
#   GITHUB_TOKEN  — repo/PR comment scope (skips the GitHub scenario if unset)
#   GITLAB_TOKEN or CI_JOB_TOKEN — api scope  (skips the GitLab scenario if unset)
#
# Optional overrides:
#   GITHUB_OWNER GITHUB_REPO GITHUB_PR GITHUB_API_URL
#   GITLAB_PROJECT_PATH GITLAB_MR CI_API_V4_URL  (GitLab API base, default https://gitlab.com/api/v4)
#
# Usage:
#   ./Scripts/check_pr_comment.sh [--provider github|gitlab|both] [--skip-build]

set -euo pipefail

PROVIDER="both"
SKIP_BUILD=0

usage() {
    sed -n '2,39p' "$0"
    exit 64
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --provider)   PROVIDER="${2:-}"; shift 2 ;;
        --skip-build) SKIP_BUILD=1; shift ;;
        -h|--help)    usage ;;
        *) echo "Unknown argument: $1" >&2; usage ;;
    esac
done

case "$PROVIDER" in
    github|gitlab|both) ;;
    *) echo "Invalid --provider '$PROVIDER' (github|gitlab|both)" >&2; exit 64 ;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if [[ -f .envrc ]]; then
    # shellcheck disable=SC1091
    set +u; source .envrc; set -u
fi

BINARY=".build/debug/executor"
MARKER="<!-- semantic-release:comment:merge-request-title -->"

# --- GitHub target ----------------------------------------------------------
GH_API="${GITHUB_API_URL:-https://api.github.com}"
GH_OWNER="${GITHUB_OWNER:-amine2233}"
GH_REPO="${GITHUB_REPO:-StateMachine}"
GH_PR="${GITHUB_PR:-13}"
GH_TOKEN="${GITHUB_TOKEN:-}"

gh_curl() { curl -fsS -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" "$@"; }
gh_marked_ids() {
    gh_curl "$GH_API/repos/$GH_OWNER/$GH_REPO/issues/$GH_PR/comments?per_page=100" \
        | jq -r --arg m "$MARKER" '.[] | select(.body | contains($m)) | .id'
}
gh_count() { gh_marked_ids | grep -c . || true; }
gh_delete_marked() {
    local id
    for id in $(gh_marked_ids); do
        gh_curl -X DELETE "$GH_API/repos/$GH_OWNER/$GH_REPO/issues/comments/$id" >/dev/null || true
    done
}
gh_run() { # gh_run <title> [args...] — prints the command exit code
    local title="$1"; shift
    set +e
    env -u GITLAB_CI -u CI_API_V4_URL -u CI_PROJECT_ID -u CI_MERGE_REQUEST_IID \
        GITHUB_ACTIONS=true \
        GITHUB_API_URL="$GH_API" \
        GITHUB_REPOSITORY="$GH_OWNER/$GH_REPO" \
        GITHUB_REF="refs/pull/$GH_PR/merge" \
        GITHUB_TOKEN="$GH_TOKEN" \
        CI_MERGE_REQUEST_TITLE="$title" \
        "$BINARY" check-ci merge-request-title "$@" >/dev/null 2>&1
    local code=$?; set -e; echo "$code"
}

# --- GitLab target ----------------------------------------------------------
GL_API="${CI_API_V4_URL:-https://gitlab.com/api/v4}"
GL_PATH="${GITLAB_PROJECT_PATH:-intech-consulting-app/shared/executor}"
GL_MR="${GITLAB_MR:-181}"
GL_TOKEN="${GITLAB_TOKEN:-${CI_JOB_TOKEN:-}}"
GL_PROJECT_ID=""

gl_resolve_project_id() {
    [[ -n "$GL_PROJECT_ID" ]] && return
    local enc body code
    enc="${GL_PATH//\//%2F}"
    body="$(curl -sS -w $'\n%{http_code}' -H "PRIVATE-TOKEN: $GL_TOKEN" "$GL_API/projects/$enc")"
    code="${body##*$'\n'}"
    body="${body%$'\n'*}"
    if [[ "$code" != "200" ]]; then
        echo "FAIL: GitLab project lookup for '$GL_PATH' returned HTTP $code via $GL_API." >&2
        echo "      Ensure GITLAB_TOKEN is a valid, non-expired token with 'api' scope (sent as PRIVATE-TOKEN)," >&2
        echo "      and that CI_API_V4_URL points at the v4 API base. Response: $body" >&2
        exit 1
    fi
    GL_PROJECT_ID="$(jq -r '.id' <<<"$body")"
    [[ "$GL_PROJECT_ID" =~ ^[0-9]+$ ]] || { echo "FAIL: could not parse GitLab project id for '$GL_PATH'" >&2; exit 1; }
}
gl_marked_ids() {
    curl -fsS -H "PRIVATE-TOKEN: $GL_TOKEN" \
        "$GL_API/projects/$GL_PROJECT_ID/merge_requests/$GL_MR/notes?per_page=100" \
        | jq -r --arg m "$MARKER" '.[] | select(.body | contains($m)) | .id'
}
gl_count() { gl_marked_ids | grep -c . || true; }
gl_delete_marked() {
    local id
    for id in $(gl_marked_ids); do
        curl -fsS -X DELETE -H "PRIVATE-TOKEN: $GL_TOKEN" \
            "$GL_API/projects/$GL_PROJECT_ID/merge_requests/$GL_MR/notes/$id" >/dev/null || true
    done
}
gl_run() { # gl_run <title> [args...] — prints the command exit code
    local title="$1"; shift
    set +e
    env -u GITHUB_ACTIONS -u GITHUB_REPOSITORY -u GITHUB_REF -u GITHUB_TOKEN \
        GITLAB_CI=true \
        CI_API_V4_URL="$GL_API" \
        CI_PROJECT_ID="$GL_PROJECT_ID" \
        CI_MERGE_REQUEST_IID="$GL_MR" \
        GITLAB_TOKEN="$GL_TOKEN" \
        CI_MERGE_REQUEST_TITLE="$title" \
        "$BINARY" check-ci merge-request-title "$@" >/dev/null 2>&1
    local code=$?; set -e; echo "$code"
}

# --- harness ----------------------------------------------------------------
PASS=0
FAIL=0
check() { # check <description> <expected> <actual>
    if [[ "$2" == "$3" ]]; then
        echo "  ✅ $1"; PASS=$((PASS + 1))
    else
        echo "  ❌ $1 (expected '$2', got '$3')"; FAIL=$((FAIL + 1))
    fi
}

# Runs the four assertions for one provider. $1 label, $2 run fn, $3 count fn, $4 delete fn.
run_scenarios() {
    local name="$1" run="$2" count="$3" delete="$4" code

    "$delete"  # clean slate

    echo "→ [$name] invalid title with --post-comment posts and fails"
    code=$("$run" "broken title without a type" --post-comment)
    check "[$name] command failed (non-zero exit)" "nonzero" "$([[ "$code" -ne 0 ]] && echo nonzero || echo zero)"
    check "[$name] exactly one marked comment" "1" "$("$count")"

    echo "→ [$name] re-running replaces (does not duplicate) the comment"
    "$run" "still broken" --post-comment >/dev/null
    check "[$name] still exactly one marked comment" "1" "$("$count")"

    echo "→ [$name] valid title clears the comment and passes"
    code=$("$run" "feat(ci): add merge request title comment" --post-comment)
    check "[$name] command succeeded (zero exit)" "zero" "$([[ "$code" -eq 0 ]] && echo zero || echo nonzero)"
    check "[$name] marked comment removed" "0" "$("$count")"

    echo "→ [$name] invalid title WITHOUT the flag never comments"
    "$delete"
    code=$("$run" "broken again no flag")
    check "[$name] command failed (non-zero exit)" "nonzero" "$([[ "$code" -ne 0 ]] && echo nonzero || echo zero)"
    check "[$name] no marked comment created" "0" "$("$count")"
}

cleanup() {
    local exit_code=$?
    [[ "$RUN_GH" -eq 1 ]] && gh_delete_marked || true
    [[ "$RUN_GL" -eq 1 ]] && gl_delete_marked || true
    exit $exit_code
}

for tool in curl jq; do
    command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: '$tool' is required" >&2; exit 1; }
done

# Decide which providers actually run (selected AND have a token).
RUN_GH=0
RUN_GL=0
if [[ "$PROVIDER" == "github" || "$PROVIDER" == "both" ]]; then
    if [[ -n "$GH_TOKEN" ]]; then RUN_GH=1; else echo "⏭  GitHub skipped: GITHUB_TOKEN unset"; fi
fi
if [[ "$PROVIDER" == "gitlab" || "$PROVIDER" == "both" ]]; then
    if [[ -n "$GL_TOKEN" ]]; then RUN_GL=1; else echo "⏭  GitLab skipped: set GITLAB_TOKEN or CI_JOB_TOKEN"; fi
fi
if [[ "$RUN_GH" -eq 0 && "$RUN_GL" -eq 0 ]]; then
    echo "FAIL: no provider to run (missing tokens)" >&2; exit 1
fi
trap cleanup EXIT

if [[ "$SKIP_BUILD" -eq 0 ]]; then
    echo "→ Building executor (debug)..."
    swift build
fi
[[ -x "$BINARY" ]] || { echo "FAIL: executor binary not found at $BINARY" >&2; exit 1; }

if [[ "$RUN_GH" -eq 1 ]]; then
    echo "== GitHub: $GH_OWNER/$GH_REPO#$GH_PR =="
    run_scenarios "github" gh_run gh_count gh_delete_marked
fi
if [[ "$RUN_GL" -eq 1 ]]; then
    gl_resolve_project_id
    echo "== GitLab: $GL_PATH!$GL_MR (project $GL_PROJECT_ID) =="
    run_scenarios "gitlab" gl_run gl_count gl_delete_marked
fi

echo
echo "Summary: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
