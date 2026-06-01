#!/usr/bin/env bash
# Normalize a commit message file in place to follow Conventional Commits.
# Usage: normalize-commit-msg.sh <path-to-commit-msg-file>
#
# Validates the subject's type against an allowlist, trims trailing
# whitespace and a trailing period from the subject, lowercases the first
# letter of the subject text, warns if the subject exceeds 72 characters,
# and leaves the body and trailers untouched.
#
# Exit codes:
#   0  message is valid (possibly normalized in place)
#   1  message is rejected (bad format, unknown type, empty subject)

set -u

MSG_FILE="${1:-}"
if [ -z "$MSG_FILE" ] || [ ! -f "$MSG_FILE" ]; then
  echo "normalize-commit-msg: missing or unreadable commit message file: '$MSG_FILE'" >&2
  exit 1
fi

ALLOWED_TYPES="feat fix docs style refactor perf test build ci chore revert"
SUBJECT_LIMIT=72

# Pull the first non-comment, non-empty line — that's the subject.
SUBJECT_LINE_NUM=0
SUBJECT=""
LINE_NUM=0
while IFS= read -r line || [ -n "$line" ]; do
  LINE_NUM=$((LINE_NUM + 1))
  case "$line" in
    \#*) continue ;;
    "")  continue ;;
    *)
      SUBJECT="$line"
      SUBJECT_LINE_NUM=$LINE_NUM
      break
      ;;
  esac
done < "$MSG_FILE"

if [ -z "$SUBJECT" ]; then
  echo "normalize-commit-msg: commit message has no subject line" >&2
  exit 1
fi

# Skip special commits git generates — never rewrite these.
case "$SUBJECT" in
  "Merge "*|"Revert "*|"fixup! "*|"squash! "*|"amend! "*)
    exit 0
    ;;
esac

# Parse: type(scope)?!?: subject
# Capture groups: 1=type, 2=scope-with-parens (optional), 3=! (optional), 4=subject text
if ! [[ "$SUBJECT" =~ ^([a-zA-Z]+)(\([a-zA-Z0-9_./-]+\))?(!)?:\ (.+)$ ]]; then
  cat >&2 <<EOF
normalize-commit-msg: subject does not match Conventional Commits format.
  expected: <type>(<scope>)?!?: <subject>
  got:      $SUBJECT
  example:  feat(parser): support negative numbers
EOF
  exit 1
fi

TYPE="${BASH_REMATCH[1]}"
SCOPE="${BASH_REMATCH[2]}"
BANG="${BASH_REMATCH[3]}"
TEXT="${BASH_REMATCH[4]}"

# Reject mixed-case types so the allowlist check is meaningful.
LOWER_TYPE="$(printf '%s' "$TYPE" | tr '[:upper:]' '[:lower:]')"
if [ "$TYPE" != "$LOWER_TYPE" ]; then
  echo "normalize-commit-msg: type must be lowercase; got '$TYPE'" >&2
  exit 1
fi

# Enforce the type allowlist.
type_ok=0
for t in $ALLOWED_TYPES; do
  if [ "$TYPE" = "$t" ]; then
    type_ok=1
    break
  fi
done
if [ "$type_ok" -ne 1 ]; then
  echo "normalize-commit-msg: unknown type '$TYPE'. allowed: $ALLOWED_TYPES" >&2
  exit 1
fi

# Trim trailing whitespace and a single trailing period from the subject text.
TEXT="${TEXT%"${TEXT##*[![:space:]]}"}"
TEXT="${TEXT%.}"
TEXT="${TEXT%"${TEXT##*[![:space:]]}"}"

if [ -z "$TEXT" ]; then
  echo "normalize-commit-msg: subject text is empty after trimming" >&2
  exit 1
fi

# Lowercase the first letter of the subject text (sentence-case rule:
# Conventional Commits subjects read as lowercase imperative).
FIRST_CHAR="${TEXT:0:1}"
REST="${TEXT:1}"
LOWER_FIRST="$(printf '%s' "$FIRST_CHAR" | tr '[:upper:]' '[:lower:]')"
TEXT="${LOWER_FIRST}${REST}"

NEW_SUBJECT="${TYPE}${SCOPE}${BANG}: ${TEXT}"

# Warn (do not reject) if the normalized subject exceeds the soft limit.
if [ "${#NEW_SUBJECT}" -gt "$SUBJECT_LIMIT" ]; then
  echo "normalize-commit-msg: warning: subject is ${#NEW_SUBJECT} chars (soft limit ${SUBJECT_LIMIT})" >&2
fi

# Rewrite the file: replace the subject line, leave everything else alone.
TMP="$(mktemp "${TMPDIR:-/tmp}/commit-msg.XXXXXX")"
trap 'rm -f "$TMP"' EXIT

awk -v target="$SUBJECT_LINE_NUM" -v repl="$NEW_SUBJECT" '
  NR == target { print repl; next }
  { print }
' "$MSG_FILE" > "$TMP"

cat "$TMP" > "$MSG_FILE"
exit 0
