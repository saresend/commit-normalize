#!/bin/sh
# test-normalize-commit-msg.sh
#
# Run every fixture pair under tests/fixtures/ through the normalizer and
# diff the result against the expected output. Exits non-zero on the first
# mismatch and prints a unified diff for inspection.

set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
NORMALIZER="$ROOT/scripts/normalize-commit-msg.sh"
FIXTURES="$HERE/fixtures"

if [ ! -x "$NORMALIZER" ]; then
    echo "test: normalizer is not executable: $NORMALIZER" >&2
    exit 2
fi

if [ ! -d "$FIXTURES" ]; then
    echo "test: no fixtures directory at $FIXTURES" >&2
    exit 2
fi

pass=0
fail=0
TMP=$(mktemp -d "${TMPDIR:-/tmp}/normalize-test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT HUP TERM

for in_file in "$FIXTURES"/*.in; do
    [ -e "$in_file" ] || { echo "test: no .in fixtures found"; exit 2; }
    name=$(basename "$in_file" .in)
    expected="$FIXTURES/$name.out"
    if [ ! -f "$expected" ]; then
        echo "test: missing expected output for $name (looked for $expected)" >&2
        fail=$((fail + 1))
        continue
    fi

    work="$TMP/$name.msg"
    cp "$in_file" "$work"
    "$NORMALIZER" "$work"

    if diff -u "$expected" "$work" > "$TMP/$name.diff"; then
        printf 'ok   %s\n' "$name"
        pass=$((pass + 1))
    else
        printf 'FAIL %s\n' "$name"
        cat "$TMP/$name.diff"
        fail=$((fail + 1))
    fi
done

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
