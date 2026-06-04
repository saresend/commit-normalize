#!/bin/sh
# test-normalize.sh — run the commit-message normalizer against every
# fixture in scripts/testdata/ and diff against the matching .expected file.
#
# A fixture is a pair of files:
#     scripts/testdata/<name>.in        — the raw commit message
#     scripts/testdata/<name>.expected  — the normalized result we expect
#
# Exits non-zero if any case diverges.

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
NORMALIZER="$SCRIPT_DIR/normalize-commit-msg.sh"
TESTDATA="$SCRIPT_DIR/testdata"

if [ ! -x "$NORMALIZER" ]; then
    echo "error: normalizer not executable: $NORMALIZER" >&2
    exit 2
fi

pass=0
fail=0
failed_cases=""

for input in "$TESTDATA"/*.in; do
    [ -f "$input" ] || continue
    name=$(basename "$input" .in)
    expected="$TESTDATA/$name.expected"
    if [ ! -f "$expected" ]; then
        echo "skip: $name (no .expected file)"
        continue
    fi
    work=$(mktemp "${TMPDIR:-/tmp}/normalize-test.XXXXXX")
    cp "$input" "$work"
    "$NORMALIZER" "$work"
    if diff -u "$expected" "$work" > /dev/null; then
        pass=$((pass + 1))
        printf 'ok   %s\n' "$name"
    else
        fail=$((fail + 1))
        failed_cases="$failed_cases $name"
        printf 'FAIL %s\n' "$name"
        diff -u "$expected" "$work" || true
    fi
    rm -f "$work"
done

printf '\n%d passed, %d failed\n' "$pass" "$fail"
if [ "$fail" -gt 0 ]; then
    printf 'failed:%s\n' "$failed_cases"
    exit 1
fi
