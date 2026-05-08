#!/bin/sh
# normalize-commit-msg.sh — rewrite a commit message file in place toward the
# canonical "<type>(<scope>): <subject>" form.
#
# This script is intentionally conservative: it cleans up obvious noise
# (whitespace, casing, trailing punctuation) but does not invent missing
# metadata. Validation is the hook's job.
#
# Usage: normalize-commit-msg.sh <path-to-commit-msg-file>

set -eu

if [ "$#" -ne 1 ]; then
    echo "usage: $0 <commit-msg-file>" >&2
    exit 2
fi

MSG_FILE="$1"

if [ ! -f "$MSG_FILE" ]; then
    echo "normalize-commit-msg: file not found: $MSG_FILE" >&2
    exit 2
fi

TMP_FILE="${MSG_FILE}.normalize.$$"
trap 'rm -f "$TMP_FILE"' EXIT INT HUP TERM

# Strip leading blank lines and comment lines (git puts a help block after the
# message); keep blank lines inside the body.
awk '
    BEGIN { started = 0 }
    /^#/ { next }
    {
        if (!started) {
            if ($0 ~ /^[[:space:]]*$/) next
            started = 1
        }
        print
    }
' "$MSG_FILE" > "$TMP_FILE"

# Read the first non-empty line as subject; the rest as body.
SUBJECT=$(awk 'NR==1 { print; exit }' "$TMP_FILE")
BODY=$(awk 'NR>1' "$TMP_FILE")

# Normalize the subject: collapse runs of whitespace, drop trailing whitespace
# and a single trailing period (a common typo), then split type/scope/rest.
SUBJECT=$(printf '%s' "$SUBJECT" | tr -s '[:space:]' ' ')
SUBJECT=$(printf '%s' "$SUBJECT" | sed -e 's/^ *//' -e 's/ *$//' -e 's/\.$//')

# Try to match "type(scope): subject" or "type: subject", tolerantly.
# Accepts variants like "Type ( Scope ) : Subject", "type:Subject", etc.
TYPE=""
SCOPE=""
REST=""

case "$SUBJECT" in
    *:*)
        HEAD=$(printf '%s' "$SUBJECT" | sed -e 's/:.*//')
        REST=$(printf '%s' "$SUBJECT" | sed -e 's/^[^:]*://' -e 's/^ *//')
        case "$HEAD" in
            *'('*')'*)
                TYPE=$(printf '%s' "$HEAD" | sed -e 's/(.*//' -e 's/ *$//')
                SCOPE=$(printf '%s' "$HEAD" | sed -e 's/^[^(]*(//' -e 's/).*//' -e 's/^ *//' -e 's/ *$//')
                ;;
            *)
                TYPE=$(printf '%s' "$HEAD" | sed -e 's/^ *//' -e 's/ *$//')
                SCOPE=""
                ;;
        esac
        ;;
    *)
        # No colon — leave the subject as-is for the hook to flag.
        REST="$SUBJECT"
        ;;
esac

# Lowercase type and scope; keep subject text untouched (callers may want
# proper nouns, acronyms, etc.).
TYPE=$(printf '%s' "$TYPE" | tr '[:upper:]' '[:lower:]')
SCOPE=$(printf '%s' "$SCOPE" | tr '[:upper:]' '[:lower:]')

# Trim trailing whitespace and a stray period from the subject text, then
# lowercase the first letter so the result starts with a lowercase verb
# (the convention's imperative mood).
REST=$(printf '%s' "$REST" | sed -e 's/^ *//' -e 's/ *$//' -e 's/\.$//')
REST=$(printf '%s' "$REST" | awk '{
    if (length($0) == 0) { print; next }
    first = substr($0, 1, 1)
    rest  = substr($0, 2)
    print tolower(first) rest
}')

# Reassemble.
if [ -n "$TYPE" ]; then
    if [ -n "$SCOPE" ]; then
        SUBJECT="${TYPE}(${SCOPE}): ${REST}"
    else
        SUBJECT="${TYPE}: ${REST}"
    fi
fi

# Truncate overlong subject at a word boundary near 72 chars.
MAX_LEN=72
SUBJECT_LEN=$(printf '%s' "$SUBJECT" | awk '{print length}')
if [ "$SUBJECT_LEN" -gt "$MAX_LEN" ]; then
    SUBJECT=$(printf '%s' "$SUBJECT" | awk -v max="$MAX_LEN" '{
        s = substr($0, 1, max)
        n = length(s)
        # Walk back to the previous space, if any, so we cut on a word.
        for (i = n; i > 1; i--) {
            if (substr(s, i, 1) == " ") { s = substr(s, 1, i - 1); break }
        }
        sub(/[[:space:]]+$/, "", s)
        print s
    }')
fi

{
    printf '%s\n' "$SUBJECT"
    if [ -n "$BODY" ]; then
        # Ensure a blank line separates subject and body.
        FIRST_BODY_LINE=$(printf '%s' "$BODY" | awk 'NR==1 { print; exit }')
        if [ -n "$FIRST_BODY_LINE" ]; then
            printf '\n'
        fi
        printf '%s\n' "$BODY"
    fi
} > "$TMP_FILE"

mv "$TMP_FILE" "$MSG_FILE"
trap - EXIT INT HUP TERM
