#!/usr/bin/env bash
# Tests for scripts/normalize-commit-msg.sh.
#
# Each case feeds a sample message to the hook and asserts the resulting
# file content and the hook's exit code.

set -u

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
hook="$script_dir/../scripts/normalize-commit-msg.sh"

if [ ! -x "$hook" ]; then
  echo "FAIL: hook not executable at $hook" >&2
  exit 1
fi

pass=0
fail=0
failures=()

# Run the hook on a message. Args: <test-name> <expected-exit> <input> [<expected-output>]
# If <expected-output> is unset, output is not compared (used for failure cases).
run_case() {
  local name=$1 expected_exit=$2 input=$3
  local has_expected_output=0 expected_output=""
  if [ "$#" -ge 4 ]; then
    has_expected_output=1
    expected_output=$4
  fi

  local tmp
  tmp=$(mktemp)
  printf '%s' "$input" > "$tmp"

  local actual_exit=0
  "$hook" "$tmp" >/dev/null 2>&1 || actual_exit=$?

  local actual_output
  actual_output=$(cat "$tmp")
  rm -f "$tmp"

  if [ "$actual_exit" != "$expected_exit" ]; then
    fail=$((fail + 1))
    failures+=("$name: exit $actual_exit (want $expected_exit)")
    return
  fi
  if [ "$has_expected_output" -eq 1 ] && [ "$actual_output" != "$expected_output" ]; then
    fail=$((fail + 1))
    failures+=("$name: output mismatch
--- got ---
$actual_output
--- want ---
$expected_output
---")
    return
  fi
  pass=$((pass + 1))
}

# 1. Valid subject passes through unchanged (modulo trailing newline).
run_case "valid subject" 0 \
"feat(api): Add healthz endpoint" \
"feat(api): Add healthz endpoint"

# 2. Lowercase first letter of summary is capitalized.
run_case "capitalize summary" 0 \
"fix: handle empty input" \
"fix: Handle empty input"

# 3. Trailing period on subject is removed.
run_case "strip trailing period" 0 \
"docs: Update README." \
"docs: Update README"

# 4. Trailing whitespace is trimmed.
run_case "trim trailing whitespace" 0 \
"chore: tidy up   " \
"chore: Tidy up"

# 5. Multiple blank lines between subject and body collapsed to one.
run_case "collapse blank lines" 0 \
"feat: Add thing


Body explains why." \
"feat: Add thing

Body explains why."

# 6. Missing blank line between subject and body is inserted.
#    (The hook treats line 2 onward as body and always emits exactly one
#    blank line between subject and body.)
run_case "insert blank line before body" 0 \
"feat: Add thing
Body explains why." \
"feat: Add thing

Body explains why."

# 7. Body line longer than 72 chars is hard-wrapped.
long_body="This is a long body line that goes well past the seventy-two character limit so it must be wrapped."
run_case "wrap long body" 0 \
"feat: Add thing

$long_body" \
"feat: Add thing

This is a long body line that goes well past the seventy-two character
limit so it must be wrapped."

# 8. URLs in body lines are NOT wrapped.
url_line="See https://example.com/very/long/path/that/would/otherwise/be/wrapped/here/now"
run_case "preserve url lines" 0 \
"fix: Tweak

$url_line" \
"fix: Tweak

$url_line"

# 9. Trailer lines (Key: value) are NOT wrapped.
trailer_line="Reviewed-by: Someone With A Rather Long Name <very.long.email@example.com>"
run_case "preserve trailer lines" 0 \
"fix: Tweak

$trailer_line" \
"fix: Tweak

$trailer_line"

# 10. Comment lines (git editor scissors) are stripped.
run_case "strip comment lines" 0 \
"feat: Add thing
# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored.

Body." \
"feat: Add thing

Body."

# 11. Subject without a recognized type is rejected.
run_case "reject bad type" 1 \
"wip: doing stuff"

# 12. Subject exceeding 72 chars is rejected.
too_long="feat: this subject line is far too long and definitely exceeds the seventy-two character cap that we enforce"
run_case "reject overlong subject" 1 \
"$too_long"

# 13. Empty message is rejected.
run_case "reject empty message" 1 \
""

# 14. Breaking-change marker '!' is accepted.
run_case "accept breaking marker" 0 \
"feat(api)!: Drop /v1 routes" \
"feat(api)!: Drop /v1 routes"

# 15. Ellipsis is preserved (only single trailing period is stripped).
run_case "preserve ellipsis" 0 \
"chore: work in progress..." \
"chore: Work in progress..."

# --- Report ---------------------------------------------------------------
echo
echo "Passed: $pass"
echo "Failed: $fail"
if [ "$fail" -gt 0 ]; then
  echo
  echo "Failures:"
  for f in "${failures[@]}"; do
    echo "  - $f"
  done
  exit 1
fi
