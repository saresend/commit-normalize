#!/bin/sh
# Tests for scripts/normalize-commit-msg.sh
#
# Each test writes an input commit message to a temp file, runs the
# normalizer, and diffs the result against the expected output. The runner
# prints "PASS" or a unified diff and exits non-zero on any failure.

set -u

script_dir=$(cd "$(dirname "$0")" && pwd)
repo_root=$(cd "$script_dir/.." && pwd)
normalizer=$repo_root/scripts/normalize-commit-msg.sh

if [ ! -x "$normalizer" ]; then
    echo "FAIL: normalizer not executable at $normalizer" >&2
    exit 1
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/normalize-tests.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT INT TERM HUP

pass=0
fail=0

# run_case <name> <input> <expected>
run_case() {
    name=$1
    input=$2
    expected=$3
    msgfile=$tmpdir/$name.msg
    printf '%s' "$input" > "$msgfile"
    "$normalizer" "$msgfile" 2>/dev/null
    actual=$(cat "$msgfile")
    if [ "$actual" = "$expected" ]; then
        echo "PASS  $name"
        pass=$((pass + 1))
    else
        echo "FAIL  $name"
        echo "--- expected"
        printf '%s\n' "$expected" | sed 's/^/  /'
        echo "--- actual"
        printf '%s\n' "$actual" | sed 's/^/  /'
        fail=$((fail + 1))
    fi
}

# run_idempotent <name> <input>
run_idempotent() {
    name=$1
    input=$2
    msgfile=$tmpdir/$name.msg
    printf '%s' "$input" > "$msgfile"
    "$normalizer" "$msgfile" 2>/dev/null
    once=$(cat "$msgfile")
    "$normalizer" "$msgfile" 2>/dev/null
    twice=$(cat "$msgfile")
    if [ "$once" = "$twice" ]; then
        echo "PASS  $name (idempotent)"
        pass=$((pass + 1))
    else
        echo "FAIL  $name (idempotent)"
        echo "--- once"
        printf '%s\n' "$once" | sed 's/^/  /'
        echo "--- twice"
        printf '%s\n' "$twice" | sed 's/^/  /'
        fail=$((fail + 1))
    fi
}

# 1. Missing Conventional Commits prefix -> chore: prepended.
run_case missing_prefix \
'add login form
' \
'chore: Add login form'

# 2. Trailing period on subject is stripped.
run_case trailing_period \
'feat: add login form.
' \
'feat: Add login form'

# 3. First letter of description is capitalized.
run_case capitalize_subject \
'fix: handle null input
' \
'fix: Handle null input'

# 4. Subject already correct -> unchanged.
run_case already_normalized \
'feat: Add login form
' \
'feat: Add login form'

# 5. Blank line inserted between subject and body when missing.
run_case insert_blank_line \
'feat: add login form
This adds a basic login form with email and password.
' \
'feat: Add login form

This adds a basic login form with email and password.'

# 6. Existing blank line is preserved (not duplicated).
run_case keep_single_blank_line \
'feat: add login form

This adds a basic login form.
' \
'feat: Add login form

This adds a basic login form.'

# 7. Git trailers are preserved verbatim.
run_case preserve_trailers \
'feat: add login form

Body paragraph explaining the change.

Signed-off-by: Alice <alice@example.com>
Co-Authored-By: Bob <bob@example.com>
Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
' \
'feat: Add login form

Body paragraph explaining the change.

Signed-off-by: Alice <alice@example.com>
Co-Authored-By: Bob <bob@example.com>
Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift'

# 8. Trailing whitespace stripped from subject and body lines.
run_case strip_trailing_whitespace \
'feat: add login form
body line with trailing tabs
' \
'feat: Add login form

body line with trailing tabs'

# 9. Scope is preserved (e.g. feat(api):).
run_case preserve_scope \
'feat(api): add /login endpoint.
' \
'feat(api): Add /login endpoint'

# 10. Breaking-change marker is preserved (feat!:).
run_case preserve_breaking \
'feat!: drop legacy auth.
' \
'feat!: Drop legacy auth'

# 11. Git comment lines (verbose mode) are stripped.
run_case strip_comments \
'feat: add login form
# Please enter the commit message for your changes.
# Lines starting with # will be ignored.

Body text.
' \
'feat: Add login form

Body text.'

# 12. Long subject is preserved (warning emitted to stderr, not enforced).
long_sub='feat: add a very long subject line that easily exceeds seventy two characters in total length'
run_case long_subject_warns \
"$long_sub
" \
"feat: Add a very long subject line that easily exceeds seventy two characters in total length"

# 13. Idempotency across the main rules.
run_idempotent idempotent_simple \
'add login form
'

run_idempotent idempotent_full \
'feat: add login form.
Body line without blank.

Signed-off-by: Alice <alice@example.com>
'

echo
echo "passed: $pass  failed: $fail"
[ "$fail" -eq 0 ]
