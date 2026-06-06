#!/usr/bin/env bash
# Minimal self-test for normalize-commit-msg.sh.
#
# For each case we write a sample commit message to a temp file, run the
# normalizer, and check the exit code and (optionally) the rewritten contents.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NORM="$REPO_ROOT/scripts/normalize-commit-msg.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS=0
FAIL=0

run_case() {
  local name="$1" expected_rc="$2" input="$3" expected_output="${4-}"
  local file="$TMP_DIR/$name.msg"
  printf '%s' "$input" > "$file"

  local rc=0
  "$NORM" "$file" >/dev/null 2>&1 || rc=$?

  if [[ "$rc" -ne "$expected_rc" ]]; then
    echo "FAIL [$name]: expected exit $expected_rc, got $rc"
    FAIL=$((FAIL + 1))
    return
  fi

  if [[ -n "$expected_output" ]]; then
    local actual
    actual="$(cat "$file")"
    if [[ "$actual" != "$expected_output" ]]; then
      echo "FAIL [$name]: output mismatch"
      echo "  expected: $(printf '%q' "$expected_output")"
      echo "  actual:   $(printf '%q' "$actual")"
      FAIL=$((FAIL + 1))
      return
    fi
  fi

  echo "PASS [$name]"
  PASS=$((PASS + 1))
}

# 1. Valid, already-normalized message: passes unchanged (modulo trailing \n).
run_case "valid-simple" 0 \
  "feat: Add a thing" \
  "feat: Add a thing"

# 2. Valid with scope.
run_case "valid-scoped" 0 \
  "fix(parser): Handle empty input" \
  "fix(parser): Handle empty input"

# 3. Lowercase subject gets capitalized.
run_case "auto-capitalize" 0 \
  "feat: add a thing" \
  "feat: Add a thing"

# 4. Trailing period stripped.
run_case "strip-trailing-period" 0 \
  "fix: Handle empty input." \
  "fix: Handle empty input"

# 5. Missing blank line between subject and body gets inserted.
run_case "insert-blank-line" 0 \
  "feat: Add a thing
body line one
body line two" \
  "feat: Add a thing

body line one
body line two"

# 6. Trailing whitespace on subject is stripped.
run_case "strip-trailing-ws" 0 \
  "chore: Tidy up   " \
  "chore: Tidy up"

# 7. Missing type prefix => rejected.
run_case "reject-no-type" 1 \
  "Added a thing"

# 8. Unknown type => rejected.
run_case "reject-unknown-type" 1 \
  "wip: Try something"

# 9. Subject too long (> 72) => rejected.
LONG_SUBJECT="feat: $(printf 'x%.0s' {1..80})"
run_case "reject-too-long" 1 \
  "$LONG_SUBJECT"

# 10. Empty message => rejected.
run_case "reject-empty" 1 \
  ""

# 11. Subject that's only the type prefix => rejected.
run_case "reject-empty-subject" 1 \
  "feat: "

# 12. Comment lines (git's "# ..." padding) ignored.
run_case "ignore-comments" 0 \
  "feat: Add a thing
# Please enter a commit message...
# Lines starting with '#' will be ignored." \
  "feat: Add a thing"

# 13. Breaking-change marker ("!") allowed.
run_case "allow-bang" 0 \
  "feat!: Drop legacy endpoint" \
  "feat!: Drop legacy endpoint"

# 14. No-arg invocation => usage error.
if "$NORM" >/dev/null 2>&1; then
  echo "FAIL [reject-no-args]: expected non-zero exit"
  FAIL=$((FAIL + 1))
else
  echo "PASS [reject-no-args]"
  PASS=$((PASS + 1))
fi

echo
echo "Results: $PASS passed, $FAIL failed"
if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
