#!/bin/sh
# test-normalizer.sh — fixture-based harness for normalize-commit-msg.sh.
#
# For each scripts/fixtures/<name>.in we copy it to a temp file, run the
# normalizer over it, and diff against scripts/fixtures/<name>.out.
# Exits non-zero if any fixture fails.

set -eu

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
NORMALIZER="$SCRIPT_DIR/normalize-commit-msg.sh"
FIXTURES_DIR="$SCRIPT_DIR/fixtures"

if [ ! -x "$NORMALIZER" ] && [ ! -f "$NORMALIZER" ]; then
    echo "test-normalizer: cannot find $NORMALIZER" >&2
    exit 1
fi

if [ ! -d "$FIXTURES_DIR" ]; then
    echo "test-normalizer: cannot find $FIXTURES_DIR" >&2
    exit 1
fi

PASS=0
FAIL=0
FAILED_NAMES=""

WORK_DIR=$(mktemp -d 2>/dev/null || mktemp -d -t commit-normalize)
trap 'rm -rf "$WORK_DIR"' EXIT INT HUP TERM

for in_file in "$FIXTURES_DIR"/*.in; do
    [ -f "$in_file" ] || continue
    name=$(basename "$in_file" .in)
    expected="$FIXTURES_DIR/$name.out"

    if [ ! -f "$expected" ]; then
        echo "SKIP  $name (missing $name.out)"
        continue
    fi

    work="$WORK_DIR/$name"
    cp "$in_file" "$work"

    if [ -x "$NORMALIZER" ]; then
        "$NORMALIZER" "$work"
    else
        sh "$NORMALIZER" "$work"
    fi

    if diff -u "$expected" "$work" > "$WORK_DIR/$name.diff" 2>&1; then
        echo "PASS  $name"
        PASS=$((PASS + 1))
    else
        echo "FAIL  $name"
        cat "$WORK_DIR/$name.diff"
        FAIL=$((FAIL + 1))
        FAILED_NAMES="$FAILED_NAMES $name"
    fi
done

echo ""
echo "results: $PASS passed, $FAIL failed"

if [ "$FAIL" -ne 0 ]; then
    echo "failed:$FAILED_NAMES" >&2
    exit 1
fi
