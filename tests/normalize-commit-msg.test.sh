#!/usr/bin/env bash
# Shell-based tests for scripts/normalize-commit-msg.sh.
#
# Each test writes a commit message to a temp file, invokes the hook, and
# asserts the exit code and the rewritten contents.
#
# Run with:
#   bash tests/normalize-commit-msg.test.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
NORMALIZER="$REPO_ROOT/scripts/normalize-commit-msg.sh"

if [ ! -x "$NORMALIZER" ]; then
  echo "FAIL: normalizer not executable at $NORMALIZER" >&2
  exit 1
fi

PASS=0
FAIL=0
FAILED_NAMES=()

mktmp() { mktemp "${TMPDIR:-/tmp}/normalize-commit-msg.XXXXXX"; }

# run_case <name> <expected_exit> <input> <expected_output_or_empty>
# If expected_output is empty, the contents are not checked (used for rejections).
run_case() {
  local name="$1"
  local expected_exit="$2"
  local input="$3"
  local expected_output="${4-}"

  local f
  f="$(mktmp)"
  printf '%s' "$input" > "$f"

  local stderr_capture expected_file
  stderr_capture="$(mktmp)"
  expected_file="$(mktmp)"

  "$NORMALIZER" "$f" 2> "$stderr_capture"
  local actual_exit=$?

  local ok=1
  if [ "$actual_exit" -ne "$expected_exit" ]; then
    ok=0
    echo "  exit: expected $expected_exit got $actual_exit"
    echo "  stderr: $(cat "$stderr_capture")"
  fi

  if [ -n "$expected_output" ]; then
    printf '%s' "$expected_output" > "$expected_file"
    if ! diff -u "$expected_file" "$f" > /dev/null; then
      ok=0
      echo "  output mismatch"
      diff -u "$expected_file" "$f" | sed 's/^/    /'
    fi
  fi

  if [ "$ok" -eq 1 ]; then
    PASS=$((PASS + 1))
    echo "PASS: $name"
  else
    FAIL=$((FAIL + 1))
    FAILED_NAMES+=("$name")
    echo "FAIL: $name"
  fi

  rm -f "$f" "$stderr_capture" "$expected_file"
}

# ---------- accepted, unchanged ----------
run_case "valid message passes untouched" 0 \
"feat(parser): support negative numbers
" \
"feat(parser): support negative numbers
"

run_case "lowercase type stays lowercase" 0 \
"fix: handle empty input
" \
"fix: handle empty input
"

# ---------- normalization ----------
run_case "trailing period stripped" 0 \
"feat: add new flag.
" \
"feat: add new flag
"

run_case "capitalized subject lowered to sentence case" 0 \
"feat: Add new flag
" \
"feat: add new flag
"

run_case "trailing whitespace stripped" 0 \
"feat: add new flag
" \
"feat: add new flag
"

run_case "scope and bang preserved" 0 \
"feat(api)!: Drop legacy endpoint.
" \
"feat(api)!: drop legacy endpoint
"

# ---------- rejections ----------
run_case "missing type rejected" 1 \
"Update the README
" ""

run_case "unknown type rejected" 1 \
"wip: poke at thing
" ""

run_case "uppercase type rejected" 1 \
"Feat: add thing
" ""

run_case "empty subject rejected" 1 \
"feat:
" ""

# ---------- trailers preserved across rewrite ----------
TRAILER_IN="feat: Add commit normalizer hook.

This is the body.

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
"
TRAILER_OUT="feat: add commit normalizer hook

This is the body.

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
"
run_case "trailers preserved across rewrite" 0 "$TRAILER_IN" "$TRAILER_OUT"

# ---------- comment lines ignored when finding subject ----------
COMMENT_IN="# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored.
feat: Add thing.

Body line.
"
COMMENT_OUT="# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored.
feat: add thing

Body line.
"
run_case "leading comment lines ignored" 0 "$COMMENT_IN" "$COMMENT_OUT"

# ---------- special commits skipped ----------
run_case "merge commits skipped" 0 \
"Merge branch 'main' into feature
" \
"Merge branch 'main' into feature
"

run_case "fixup commits skipped" 0 \
"fixup! feat: earlier subject
" \
"fixup! feat: earlier subject
"

# ---------- long subject warns but accepts ----------
LONG_SUBJ="feat: this is a deliberately very long subject line that exceeds seventy-two characters total
"
run_case "overlong subject still accepted" 0 "$LONG_SUBJ" "$LONG_SUBJ"

# ---------- summary ----------
echo
echo "Passed: $PASS  Failed: $FAIL"
if [ "$FAIL" -ne 0 ]; then
  echo "Failures:"
  for n in "${FAILED_NAMES[@]}"; do
    echo "  - $n"
  done
  exit 1
fi
exit 0
