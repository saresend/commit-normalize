#!/usr/bin/env bash
# Shell-based test suite for scripts/normalize-commit-msg.sh.
# Each case writes a fixture, runs the normalizer, and compares the result.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NORMALIZER="$ROOT/scripts/normalize-commit-msg.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

# expect_normalized <name> <input> <expected>
expect_normalized() {
    local name="$1" input="$2" expected="$3"
    local file="$TMP/msg"
    printf '%s' "$input" > "$file"
    if ! "$NORMALIZER" "$file" 2>"$TMP/err"; then
        FAIL=$((FAIL+1))
        printf 'FAIL  %s\n        expected success, got error:\n        %s\n' \
            "$name" "$(sed 's/^/        /' < "$TMP/err")"
        return
    fi
    local got
    got="$(cat "$file")"
    if [[ "$got" == "$expected" ]]; then
        PASS=$((PASS+1))
        printf 'PASS  %s\n' "$name"
    else
        FAIL=$((FAIL+1))
        printf 'FAIL  %s\n        input:    %q\n        got:      %q\n        expected: %q\n' \
            "$name" "$input" "$got" "$expected"
    fi
}

# expect_failure <name> <input>
expect_failure() {
    local name="$1" input="$2"
    local file="$TMP/msg"
    printf '%s' "$input" > "$file"
    if "$NORMALIZER" "$file" 2>/dev/null; then
        FAIL=$((FAIL+1))
        printf 'FAIL  %s (expected non-zero exit)\n' "$name"
    else
        PASS=$((PASS+1))
        printf 'PASS  %s\n' "$name"
    fi
}

# --- Cases ---------------------------------------------------------------

expect_normalized "lowercase the type" \
    "Feat: add login" \
    "feat: add login"

expect_normalized "alias 'feature' becomes 'feat'" \
    "feature: add login" \
    "feat: add login"

expect_normalized "alias 'bugfix' becomes 'fix'" \
    "bugfix: crash on startup" \
    "fix: crash on startup"

expect_normalized "missing space after colon is fixed" \
    "fix(auth):resolve token bug" \
    "fix(auth): resolve token bug"

expect_normalized "trailing period is stripped" \
    "fix: resolve race condition." \
    "fix: resolve race condition"

expect_normalized "multiple trailing periods are stripped" \
    "fix: weird subject..." \
    "fix: weird subject"

expect_normalized "lowercase the scope" \
    "feat(API): handle retries" \
    "feat(api): handle retries"

expect_normalized "preserve breaking-change marker" \
    "feat(api)!: drop v1" \
    "feat(api)!: drop v1"

expect_normalized "no-op for already-canonical message" \
    "feat(parser): add tokenizer" \
    "feat(parser): add tokenizer"

expect_normalized "trim trailing whitespace on subject" \
    "feat: add tokenizer    " \
    "feat: add tokenizer"

expect_normalized "truncate overlong subject with ellipsis" \
    "feat: this subject is way too long and absolutely will not fit inside seventy two characters at all" \
    "feat: this subject is way too long and absolutely will not fit inside..."

expect_normalized "preserve body and trailers, drop trailing blank lines" \
    "Fix: bug.

Some body text explaining the fix.

Nightshift-Task: commit-normalize

" \
    "fix: bug

Some body text explaining the fix.

Nightshift-Task: commit-normalize"

expect_normalized "merge commits pass through unchanged" \
    "Merge branch 'feature/x' into main" \
    "Merge branch 'feature/x' into main"

expect_normalized "revert commits pass through unchanged" \
    "Revert \"feat: bad idea\"" \
    "Revert \"feat: bad idea\""

expect_normalized "leading comments skipped, subject normalized" \
    "# please enter your commit message
Feat: add thing" \
    "# please enter your commit message
feat: add thing"

# Truncation at exactly 72 chars (no ellipsis needed).
expect_normalized "subject at exact 72 char boundary is unchanged" \
    "feat: $(printf 'a%.0s' {1..66})" \
    "feat: $(printf 'a%.0s' {1..66})"

# --- Failures ------------------------------------------------------------

expect_failure "empty message rejected" ""

expect_failure "unparseable subject rejected" \
    "update stuff"

expect_failure "unknown type rejected" \
    "wibble: do a thing"

# --- Summary -------------------------------------------------------------

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
