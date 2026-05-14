#!/usr/bin/env bash
# Fixture-based tests for scripts/normalize-commit-msg.sh.
#
# Each test feeds an input commit message through the normalizer and
# compares the rewritten file to an expected output. "fail" cases assert
# the normalizer exits non-zero.

set -u

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd)
NORMALIZER="$REPO_ROOT/scripts/normalize-commit-msg.sh"

if [ ! -x "$NORMALIZER" ]; then
	echo "FAIL: $NORMALIZER not found or not executable" >&2
	exit 1
fi

TMPDIR_=$(mktemp -d "${TMPDIR:-/tmp}/normalize-tests.XXXXXX")
trap 'rm -rf "$TMPDIR_"' EXIT INT TERM

pass=0
fail=0
failures=()

run_case() {
	local name=$1 input=$2 expected=$3
	local file="$TMPDIR_/$name"
	printf '%s' "$input" > "$file"
	if ! "$NORMALIZER" "$file" >/dev/null 2>&1; then
		fail=$((fail + 1))
		failures+=("$name: normalizer exited non-zero")
		return
	fi
	local got
	got=$(cat "$file")
	if [ "$got" = "$expected" ]; then
		pass=$((pass + 1))
		printf '  PASS  %s\n' "$name"
	else
		fail=$((fail + 1))
		failures+=("$name: output mismatch")
		printf '  FAIL  %s\n' "$name"
		printf '    expected:\n'
		printf '%s\n' "$expected" | sed 's/^/      | /'
		printf '    got:\n'
		printf '%s\n' "$got" | sed 's/^/      | /'
	fi
}

run_fail_case() {
	local name=$1 input=$2
	local file="$TMPDIR_/$name"
	printf '%s' "$input" > "$file"
	if "$NORMALIZER" "$file" >/dev/null 2>&1; then
		fail=$((fail + 1))
		failures+=("$name: expected failure, got success")
		printf '  FAIL  %s (expected non-zero exit)\n' "$name"
	else
		pass=$((pass + 1))
		printf '  PASS  %s\n' "$name"
	fi
}

echo "Running normalize-commit-msg tests..."

# 1. Already-clean message passes through unchanged.
run_case "already-clean" \
"feat(api): add pagination to list endpoint" \
"feat(api): add pagination to list endpoint"

# 2. Uppercase type is lowercased.
run_case "lowercase-type" \
"FEAT: add login flow" \
"feat: add login flow"

# 3. Mixed-case type with scope is lowercased (scope too).
run_case "lowercase-type-with-scope" \
"Feat(Api): add login flow" \
"feat(api): add login flow"

# 4. Trailing period stripped.
run_case "trailing-period" \
"fix: handle null pointer." \
"fix: handle null pointer"

# 5. Trailing multiple punctuation stripped.
run_case "trailing-bangs" \
"fix: handle null pointer!!!" \
"fix: handle null pointer"

# 6. Leading/trailing whitespace trimmed, internal whitespace after colon collapsed.
run_case "whitespace" \
"  fix:   trim me   " \
"fix: trim me"

# 7. Long subject truncated at word boundary to <= 72 chars.
long_in="feat: add a very long subject line that definitely exceeds seventy two characters in total length"
long_out="feat: add a very long subject line that definitely exceeds seventy two"
run_case "long-subject" "$long_in" "$long_out"

# 8. Body present, blank line preserved between subject and body.
read -r -d '' body_in <<'EOF' || true
feat(auth): add refresh token rotation
This change rotates the refresh token on every use so a leaked token cannot be replayed indefinitely.
EOF
read -r -d '' body_out <<'EOF' || true
feat(auth): add refresh token rotation

This change rotates the refresh token on every use so a leaked token
cannot be replayed indefinitely.
EOF
run_case "body-wrapping" "$body_in" "$body_out"

# 9. Footers preserved and separated by blank line.
read -r -d '' footer_in <<'EOF' || true
feat: ship widget

Adds the widget.

Refs: #123
Co-Authored-By: Alice <alice@example.com>
Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
EOF
read -r -d '' footer_out <<'EOF' || true
feat: ship widget

Adds the widget.

Refs: #123
Co-Authored-By: Alice <alice@example.com>
Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
EOF
run_case "footers-preserved" "$footer_in" "$footer_out"

# 10. Git comment lines stripped.
read -r -d '' comments_in <<'EOF' || true
feat: add thing
# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored.

This is the body.
EOF
read -r -d '' comments_out <<'EOF' || true
feat: add thing

This is the body.
EOF
run_case "strip-comments" "$comments_in" "$comments_out"

# 11. Breaking-change marker (!) preserved.
run_case "breaking-change-bang" \
"feat(api)!: drop v1 endpoints" \
"feat(api)!: drop v1 endpoints"

# 12. Missing blank line between subject and body is inserted.
read -r -d '' nblank_in <<'EOF' || true
fix: thing
body line one
body line two
EOF
read -r -d '' nblank_out <<'EOF' || true
fix: thing

body line one
body line two
EOF
run_case "insert-blank-before-body" "$nblank_in" "$nblank_out"

# --- Failure cases ---------------------------------------------------------

# 13. Unknown type → reject.
run_fail_case "unknown-type" "wibble: do a thing"

# 14. No type at all → reject.
run_fail_case "no-type" "added a feature"

# 15. Empty subject after colon → reject.
run_fail_case "empty-subject" "feat: "

echo
echo "Results: $pass passed, $fail failed"
if [ "$fail" -gt 0 ]; then
	echo "Failures:"
	for f in "${failures[@]}"; do
		echo "  - $f"
	done
	exit 1
fi
exit 0
