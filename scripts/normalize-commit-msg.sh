#!/bin/sh
# Normalize a git commit message in-place to a standardized format:
#   - Conventional Commits prefix (feat|fix|chore|docs|refactor|test|perf|
#     build|ci|style|revert); when missing, "chore: " is prepended.
#   - First letter of the subject description is capitalized.
#   - Trailing period on the subject is stripped.
#   - Trailing whitespace is stripped from every line.
#   - Subjects longer than 72 characters produce a warning (not an error).
#   - Exactly one blank line separates the subject from the body.
#   - Body content (including git trailers such as Signed-off-by,
#     Co-Authored-By, Nightshift-Task, Nightshift-Ref) is preserved.
#
# Usage: normalize-commit-msg.sh <commit-msg-file>

set -eu

if [ "$#" -ne 1 ]; then
    echo "usage: $0 <commit-msg-file>" >&2
    exit 2
fi

msgfile=$1
if [ ! -f "$msgfile" ]; then
    echo "normalize-commit-msg: file not found: $msgfile" >&2
    exit 2
fi

CC_TYPES='feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert'
SUBJECT_LIMIT=72

tmp=$(mktemp "${TMPDIR:-/tmp}/normalize-commit-msg.XXXXXX")
trap 'rm -f "$tmp"' EXIT INT TERM HUP

# Drop git comment lines and strip trailing whitespace.
awk '!/^#/' "$msgfile" | sed 's/[[:space:]]*$//' > "$tmp"

# Subject = first non-blank line.
subject=$(awk 'NF { print; exit }' "$tmp")

# Body = everything after the subject, skipping the separator blank line(s).
body=$(awk '
    state == 0 { if (NF) state = 1; next }
    state == 1 { if (!NF) next; state = 2 }
    { print }
' "$tmp")

# Strip trailing blank lines from body to keep output tidy.
body=$(printf '%s' "$body" | awk '
    { lines[NR] = $0 }
    END {
        last = NR
        while (last > 0 && lines[last] ~ /^[[:space:]]*$/) last--
        for (i = 1; i <= last; i++) print lines[i]
    }
')

# 1. Conventional Commits prefix; default to chore: when missing.
if ! printf '%s' "$subject" | grep -Eq "^($CC_TYPES)(\([^)]+\))?!?: "; then
    subject="chore: $subject"
fi

# 2. Strip any trailing period(s) from the subject.
subject=$(printf '%s' "$subject" | sed 's/\.*$//')

# 3. Capitalize the first letter of the description (after the prefix).
subject=$(printf '%s\n' "$subject" | awk '
    match($0, /^([a-z]+)(\([^)]+\))?(!)?: /) {
        head = substr($0, 1, RLENGTH)
        rest = substr($0, RLENGTH + 1)
        first = substr(rest, 1, 1)
        tail = substr(rest, 2)
        printf "%s%s%s\n", head, toupper(first), tail
        next
    }
    { print }
')

# 4. Warn (do not fail) when the subject is too long.
sub_len=$(printf '%s' "$subject" | awk '{ print length }')
if [ "$sub_len" -gt "$SUBJECT_LIMIT" ]; then
    echo "normalize-commit-msg: warning: subject is ${sub_len} chars (> ${SUBJECT_LIMIT})" >&2
fi

# 5. Rewrite the file: subject, blank line, body.
{
    printf '%s\n' "$subject"
    if [ -n "$body" ]; then
        printf '\n%s\n' "$body"
    fi
} > "$msgfile"
