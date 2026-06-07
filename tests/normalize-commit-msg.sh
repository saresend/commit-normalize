#!/usr/bin/env bash
# Plain shell test runner for scripts/normalize-commit-msg.sh.
#
# Each case writes a sample commit message to a temp file, runs the
# normalizer, then asserts on the exit code and (optionally) the rewritten
# file contents.

set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NORM="$REPO_ROOT/scripts/normalize-commit-msg.sh"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS=0
FAIL=0

assert_case() {
  # $1 name, $2 expected_rc, $3 input, $4 expected_output (optional)
  local name="$1" expected_rc="$2" input="$3" expected_output="${4-}"
  local file="$TMP_DIR/$name.msg"
  printf '%s' "$input" > "$file"

  local rc=0
  "$NORM" "$file" >/dev/null 2>&1 || rc=$?

  if [ "$rc" -ne "$expected_rc" ]; then
    echo "FAIL [$name]: expected exit $expected_rc, got $rc"
    FAIL=$((FAIL + 1))
    return
  fi

  if [ -n "$expected_output" ]; then
    local actual
    actual="$(cat "$file")"
    if [ "$actual" != "$expected_output" ]; then
      echo "FAIL [$name]: output mismatch"
      diff <(printf '%s' "$expected_output") <(printf '%s' "$actual") || true
      FAIL=$((FAIL + 1))
      return
    fi
  fi

  echo "PASS [$name]"
  PASS=$((PASS + 1))
}

# 1. Well-formed message passes through unchanged.
assert_case "well-formed" 0 \
  "feat: add a thing" \
  "feat: add a thing"

# 2. Trailing period on subject is stripped.
assert_case "strip-trailing-period" 0 \
  "fix: handle empty input." \
  "fix: handle empty input"

# 3. Capitalized type gets lowercased.
assert_case "lowercase-type" 0 \
  "Feat: add a thing" \
  "feat: add a thing"

# 4. Capitalized scope gets lowercased.
assert_case "lowercase-scope" 0 \
  "feat(Parser): add support" \
  "feat(parser): add support"

# 5. Missing blank line between subject and body gets inserted.
assert_case "insert-blank-line" 0 \
  "feat: add a thing
body line one
body line two" \
  "feat: add a thing

body line one body line two"

# 6. Body lines longer than 72 chars are wrapped.
LONG_BODY="This is a very long body line that definitely exceeds the seventy two character limit imposed by the normalizer and must be wrapped onto multiple lines so it does not blow past the limit."
assert_case "wrap-long-body" 0 \
  "feat: add a thing

$LONG_BODY"

# 6b. Confirm wrapped result has no line over 72 chars (excluding subject).
wrap_file="$TMP_DIR/wrap-long-body.msg"
over=0
while IFS= read -r line || [ -n "$line" ]; do
  if [ "${#line}" -gt 72 ]; then
    over=1
    echo "  offending line (${#line} chars): $line"
  fi
done < "$wrap_file"
if [ "$over" = "0" ]; then
  echo "PASS [wrap-long-body-width]"
  PASS=$((PASS + 1))
else
  echo "FAIL [wrap-long-body-width]: some lines exceed 72 chars"
  FAIL=$((FAIL + 1))
fi

# 7. Trailer block (Co-Authored-By, Nightshift-Task) is preserved verbatim.
assert_case "preserve-trailers" 0 \
  "feat: add a thing

A body paragraph explaining things.

Co-Authored-By: Alice <alice@example.com>
Nightshift-Task: commit-normalize" \
  "feat: add a thing

A body paragraph explaining things.

Co-Authored-By: Alice <alice@example.com>
Nightshift-Task: commit-normalize"

# 8. Invalid type is rejected.
assert_case "reject-unknown-type" 1 \
  "wip: try something"

# 9. Missing type is rejected.
assert_case "reject-missing-type" 1 \
  "added a thing without a prefix"

# 10. Empty message is rejected.
assert_case "reject-empty" 1 \
  ""

# 11. Subject longer than 72 chars (after normalization) is rejected.
LONG_SUBJECT="feat: $(printf 'x%.0s' $(seq 1 80))"
assert_case "reject-long-subject" 1 \
  "$LONG_SUBJECT"

# 12. Git comment lines are ignored.
assert_case "ignore-comments" 0 \
  "feat: add a thing
# Please enter the commit message...
# Lines starting with '#' will be ignored." \
  "feat: add a thing"

# 13. Breaking-change marker ("!") is preserved.
assert_case "allow-bang" 0 \
  "feat!: drop legacy endpoint" \
  "feat!: drop legacy endpoint"

# 14. Trailer-only-looking single line is NOT mistaken for trailers — needs a
#     preceding body paragraph to be considered a trailer block.
assert_case "trailers-without-body" 0 \
  "feat: add a thing

Co-Authored-By: Alice <alice@example.com>" \
  "feat: add a thing

Co-Authored-By: Alice <alice@example.com>"

# 15. No-arg invocation fails with usage error.
if "$NORM" >/dev/null 2>&1; then
  echo "FAIL [reject-no-args]: expected non-zero exit"
  FAIL=$((FAIL + 1))
else
  echo "PASS [reject-no-args]"
  PASS=$((PASS + 1))
fi

echo
echo "Results: $PASS passed, $FAIL failed"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
