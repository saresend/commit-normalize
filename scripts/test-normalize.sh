#!/usr/bin/env bash
# Unit tests for scripts/normalize-commit-msg.sh.
#
# Each test writes an input message to a temp file, runs the normalizer, and
# diffs the result against the expected output. Reports pass/fail counts and
# exits non-zero if any test fails.

set -u

script_dir=$(cd "$(dirname "$0")" && pwd)
normalizer="$script_dir/normalize-commit-msg.sh"

if [ ! -x "$normalizer" ]; then
    chmod +x "$normalizer"
fi

tmp_root=$(mktemp -d)
trap 'rm -rf "$tmp_root"' EXIT

pass=0
fail=0

run_case() {
    local name="$1"
    local input="$2"
    local expected="$3"

    local in_file="$tmp_root/$name.in"
    printf '%s' "$input" > "$in_file"

    if ! "$normalizer" "$in_file" 2>"$tmp_root/$name.err"; then
        echo "FAIL: $name (normalizer exited non-zero)"
        cat "$tmp_root/$name.err" >&2
        fail=$((fail + 1))
        return
    fi

    local actual
    actual=$(cat "$in_file")

    if [ "$actual" = "$expected" ]; then
        echo "PASS: $name"
        pass=$((pass + 1))
    else
        echo "FAIL: $name"
        echo "--- expected ---"
        printf '%s\n' "$expected"
        echo "--- actual ---"
        printf '%s\n' "$actual"
        echo "----------------"
        fail=$((fail + 1))
    fi
}

# 1. Subject capitalization + period stripping.
run_case "subject-capitalize-and-strip-period" \
    "add new feature." \
    "Add new feature"

# 2. Trailing whitespace on every line is trimmed.
run_case "trim-trailing-whitespace" \
"Fix bug

Body line with trailing spaces   " \
"Fix bug

Body line with trailing spaces"

# 3. Missing blank line between subject and body is inserted.
run_case "insert-blank-line-after-subject" \
"Refactor parser
Move tokenizer into its own module." \
"Refactor parser

Move tokenizer into its own module."

# 4. Long subject is preserved verbatim (warning only).
long_subject="Add a very long subject line that exceeds the fifty character soft limit"
run_case "long-subject-preserved" \
    "$long_subject" \
    "$long_subject"

# 5. Body lines longer than 72 chars are wrapped.
long_body="This is a very long line in the commit body that absolutely exceeds the seventy-two character recommended wrap width and should be reflowed."
expected_wrapped=$(printf '%s' "$long_body" | fold -s -w 72)
run_case "wrap-long-body" \
"Tweak config

$long_body" \
"Tweak config

$expected_wrapped"

# 6. Trailers are preserved verbatim (not wrapped, not reflowed into prose).
run_case "preserve-trailers" \
"Add hook

Explain why this change matters in a short body.

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift" \
"Add hook

Explain why this change matters in a short body.

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift"

# 7. Comment lines (git's '#'-prefixed scissors block) are stripped.
run_case "strip-comments" \
"Fix typo
# Please enter the commit message for your changes.
# Lines starting with '#' will be ignored." \
"Fix typo"

# 8. Idempotency: running the normalizer twice yields the same output.
idem_in_file="$tmp_root/idempotent.in"
printf 'add thing.\n\nA body paragraph that is short.\n' > "$idem_in_file"
"$normalizer" "$idem_in_file" >/dev/null 2>&1
first_pass=$(cat "$idem_in_file")
"$normalizer" "$idem_in_file" >/dev/null 2>&1
second_pass=$(cat "$idem_in_file")
if [ "$first_pass" = "$second_pass" ]; then
    echo "PASS: idempotent-rerun"
    pass=$((pass + 1))
else
    echo "FAIL: idempotent-rerun"
    echo "--- first pass ---"
    printf '%s\n' "$first_pass"
    echo "--- second pass ---"
    printf '%s\n' "$second_pass"
    fail=$((fail + 1))
fi

echo
echo "Results: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
