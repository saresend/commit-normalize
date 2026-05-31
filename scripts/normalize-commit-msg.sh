#!/bin/sh
# Normalize and validate a commit message in place.
#
# Enforces a Conventional Commits style:
#   <type>(<optional scope>)<!>: <subject>
#
# Rules:
#   - Allowed types: feat, fix, docs, style, refactor, perf, test,
#                    build, ci, chore, revert
#   - Subject must be <= 72 characters
#   - Subject must not end with a period
#   - Exactly one blank line between subject and body (if a body exists)
#   - Trailing whitespace stripped from every line
#   - Comment lines (starting with '#') dropped, the way git does
#   - Git trailers (Key: value at end of message) preserved verbatim
#
# Usage: normalize-commit-msg.sh <commit-msg-file>
# Exits non-zero (1) with a diagnostic on stderr if the message is invalid.

set -eu

if [ $# -lt 1 ]; then
  printf 'usage: normalize-commit-msg.sh <commit-msg-file>\n' >&2
  exit 2
fi

msg_file=$1
if [ ! -f "$msg_file" ]; then
  printf 'normalize-commit-msg: file not found: %s\n' "$msg_file" >&2
  exit 2
fi

tmp_file=${msg_file}.normalized.$$
# shellcheck disable=SC2064
trap "rm -f '$tmp_file'" EXIT INT TERM

ALLOWED_TYPES='feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert'
MAX_SUBJECT=72

# Step 1: strip comments and trailing whitespace; collapse runs of blank
# lines so there is at most one blank between content lines.
awk '
  /^# ------------------------ >8 ------------------------$/ { exit }
  /^#/ { next }
  {
    sub(/[ \t\r]+$/, "", $0)
    if ($0 == "") {
      blank = 1
      next
    }
    if (!seen) {
      print $0
      seen = 1
      blank = 0
      next
    }
    if (blank) {
      print ""
      blank = 0
    }
    print $0
  }
' "$msg_file" > "$tmp_file"

# Step 2: read subject and remainder; validate.
subject=$(awk 'NR==1 { print; exit }' "$tmp_file")

if [ -z "$subject" ]; then
  printf 'normalize-commit-msg: empty commit message\n' >&2
  exit 1
fi

# Validate Conventional Commits prefix.
if ! printf '%s' "$subject" | grep -Eq "^($ALLOWED_TYPES)(\\([^)]+\\))?!?: .+"; then
  printf 'normalize-commit-msg: subject does not match "<type>(<scope>): <subject>"\n' >&2
  printf 'normalize-commit-msg: allowed types: %s\n' "$ALLOWED_TYPES" >&2
  printf 'normalize-commit-msg: got: %s\n' "$subject" >&2
  exit 1
fi

# Strip a single trailing period from the subject (but leave "..." alone).
case $subject in
  *..)
    ;;
  *.)
    subject=${subject%.}
    ;;
esac

subject_len=$(printf '%s' "$subject" | awk '{ print length }')
if [ "$subject_len" -gt "$MAX_SUBJECT" ]; then
  printf 'normalize-commit-msg: subject is %d chars (>%d): %s\n' \
    "$subject_len" "$MAX_SUBJECT" "$subject" >&2
  exit 1
fi

# Step 3: rebuild the message: normalized subject, optional blank line,
# then body (with collapsed blanks already applied). Trailers pass through
# untouched because we only edit the subject line.
{
  printf '%s\n' "$subject"
  body=$(awk 'NR>1' "$tmp_file")
  if [ -n "$body" ]; then
    # Drop any leading blank lines, then enforce exactly one blank between
    # subject and body.
    body=$(printf '%s\n' "$body" | awk 'NF || seen { seen=1; print }')
    printf '\n%s\n' "$body"
  fi
} > "${tmp_file}.out"

mv "${tmp_file}.out" "$msg_file"
rm -f "$tmp_file"
trap - EXIT INT TERM
