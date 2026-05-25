#!/bin/sh
# Test harness for scripts/normalize-commit-msg.sh.
# Each case writes an input message to a temp file, runs the normalizer, and
# checks either the resulting file content (for accept cases) or the script's
# exit status (for reject cases).

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
normalize="$repo_root/scripts/normalize-commit-msg.sh"

tmpdir=$(mktemp -d 2>/dev/null || mktemp -d -t normalize-test)
trap 'rm -rf "$tmpdir"' EXIT INT TERM

pass=0
fail=0

run_accept() {
    name=$1
    input=$2
    expected=$3
    msg_file="$tmpdir/msg"
    printf '%s' "$input" > "$msg_file"
    if ! "$normalize" "$msg_file" >/dev/null 2>&1; then
        printf 'FAIL [%s]: normalizer rejected message it should have accepted\n' "$name"
        fail=$((fail + 1))
        return
    fi
    actual=$(cat "$msg_file")
    if [ "$actual" != "$expected" ]; then
        printf 'FAIL [%s]: output mismatch\n' "$name"
        printf '  expected: %s\n' "$(printf '%s' "$expected" | od -c | head -3)"
        printf '  actual:   %s\n' "$(printf '%s' "$actual" | od -c | head -3)"
        fail=$((fail + 1))
        return
    fi
    printf 'PASS [%s]\n' "$name"
    pass=$((pass + 1))
}

run_reject() {
    name=$1
    input=$2
    msg_file="$tmpdir/msg"
    printf '%s' "$input" > "$msg_file"
    if "$normalize" "$msg_file" >/dev/null 2>&1; then
        printf 'FAIL [%s]: normalizer accepted message it should have rejected\n' "$name"
        fail=$((fail + 1))
        return
    fi
    printf 'PASS [%s]\n' "$name"
    pass=$((pass + 1))
}

# 1. Valid message passes through unchanged.
run_accept "valid-passes-unchanged" \
"feat: add login flow
" \
"feat: add login flow"

# 2. Uppercase type gets lowercased.
run_accept "lowercases-type" \
"Feat: add login flow
" \
"feat: add login flow"

# 3. Type with scope and breaking-change marker.
run_accept "lowercases-with-scope-and-bang" \
"FIX(api)!: change response shape
" \
"fix(api)!: change response shape"

# 4. Overlong subject is rejected.
long_subject="feat: $(printf 'x%.0s' $(seq 1 100))"
run_reject "rejects-overlong-subject" "$long_subject
"

# 5. Missing blank line between subject and body gets one inserted.
run_accept "inserts-blank-line" \
"feat: thing
body line 1
body line 2
" \
"feat: thing

body line 1
body line 2"

# 6. Trailers preserved verbatim.
run_accept "preserves-trailers" \
"feat: thing

context line.

Signed-off-by: Jane Doe <jane@example.com>
Co-authored-by: John Roe <john@example.com>
" \
"feat: thing

context line.

Signed-off-by: Jane Doe <jane@example.com>
Co-authored-by: John Roe <john@example.com>"

# 7. Unknown type is rejected.
run_reject "rejects-unknown-type" \
"wip: hack things together
"

# 8. Missing colon is rejected.
run_reject "rejects-missing-colon" \
"feat add login flow
"

# 9. Empty subject text after prefix is rejected.
run_reject "rejects-empty-subject" \
"feat:
"

# 10. Merge commit messages pass through unchanged (and are not validated).
run_accept "skips-merge-commits" \
"Merge branch 'main' into feature/x
" \
"Merge branch 'main' into feature/x"

# 11. Comment lines are stripped before validation.
run_accept "strips-comment-lines" \
"feat: add login flow
# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored.
" \
"feat: add login flow"

# 12. Trailing whitespace is trimmed.
run_accept "trims-trailing-whitespace" \
"feat: add login flow
" \
"feat: add login flow"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
