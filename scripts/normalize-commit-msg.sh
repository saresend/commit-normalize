#!/usr/bin/env bash
# Normalize and validate a commit message file in place.
#
# Usage: normalize-commit-msg.sh <path-to-commit-msg-file>
#
# Rules enforced (rejected with non-zero exit when violated):
#   * Subject must start with a Conventional Commits type:
#       feat | fix | docs | style | refactor | perf | test | build | ci | chore | revert
#     optionally followed by a (scope) and then ": ".
#   * Subject (first line) must be <= 72 characters.
#
# Rules normalized (rewritten in place, commit proceeds):
#   * Trailing whitespace stripped from every line.
#   * Subject's first character (after the type/scope prefix) is upper-cased.
#   * Trailing period on the subject is removed.
#   * A blank line is ensured between subject and body.
#
# Written to run on bash 3.2 (macOS default) and up.

set -eu

if [ "$#" -ne 1 ]; then
  echo "normalize-commit-msg: expected exactly one argument (path to commit message file)" >&2
  exit 2
fi

MSG_FILE="$1"

if [ ! -f "$MSG_FILE" ]; then
  echo "normalize-commit-msg: file not found: $MSG_FILE" >&2
  exit 2
fi

TYPES_RE='(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)'
PREFIX_RE="^${TYPES_RE}(\([^)]+\))?!?: "

# Read non-comment lines into an array (bash 3.2 compatible).
LINES=()
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    \#*) ;;
    *) LINES+=("$line") ;;
  esac
done < "$MSG_FILE"

# Drop trailing empty lines.
while [ "${#LINES[@]}" -gt 0 ]; do
  last_index=$(( ${#LINES[@]} - 1 ))
  last="${LINES[$last_index]}"
  trimmed="$(printf '%s' "$last" | tr -d '[:space:]')"
  if [ -z "$trimmed" ]; then
    unset 'LINES[last_index]'
  else
    break
  fi
done

if [ "${#LINES[@]}" -eq 0 ]; then
  echo "normalize-commit-msg: commit message is empty" >&2
  exit 1
fi

# Strip trailing whitespace from each line.
i=0
while [ "$i" -lt "${#LINES[@]}" ]; do
  # shellcheck disable=SC2001
  LINES[$i]="$(printf '%s' "${LINES[$i]}" | sed -e 's/[[:space:]]*$//')"
  i=$((i + 1))
done

SUBJECT="${LINES[0]}"

if [[ ! "$SUBJECT" =~ $PREFIX_RE ]]; then
  cat >&2 <<EOF
normalize-commit-msg: subject is missing a Conventional Commits type prefix.

  Got:      "$SUBJECT"
  Expected: "<type>(<optional-scope>): <subject>"
  Where <type> is one of:
    feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert

  Examples:
    feat(parser): Add support for trailing commas
    fix: Handle empty input
    docs(readme): Document the new flag
EOF
  exit 1
fi

# Split prefix ("type(scope): ") from the human-written portion.
PREFIX="${BASH_REMATCH[0]}"
REST="${SUBJECT#"$PREFIX"}"

# Strip trailing period (but not "..." which is intentional).
case "$REST" in
  *..) ;;
  *.) REST="${REST%.}" ;;
esac

# Capitalize first character of the human-written portion.
if [ -n "$REST" ]; then
  first="$(printf '%s' "${REST%"${REST#?}"}" | tr '[:lower:]' '[:upper:]')"
  REST="${first}${REST#?}"
fi

if [ -z "$REST" ]; then
  echo "normalize-commit-msg: subject is empty after the type prefix" >&2
  exit 1
fi

NEW_SUBJECT="${PREFIX}${REST}"

if [ "${#NEW_SUBJECT}" -gt 72 ]; then
  echo "normalize-commit-msg: subject is ${#NEW_SUBJECT} chars; limit is 72." >&2
  echo "  Subject: $NEW_SUBJECT" >&2
  exit 1
fi

LINES[0]="$NEW_SUBJECT"

# Ensure a blank line between subject and body.
if [ "${#LINES[@]}" -ge 2 ] && [ -n "${LINES[1]}" ]; then
  NEW_LINES=("${LINES[0]}" "")
  i=1
  while [ "$i" -lt "${#LINES[@]}" ]; do
    NEW_LINES+=("${LINES[$i]}")
    i=$((i + 1))
  done
  LINES=("${NEW_LINES[@]}")
fi

# Write back atomically.
TMP="${MSG_FILE}.normalize.tmp"
: > "$TMP"
i=0
while [ "$i" -lt "${#LINES[@]}" ]; do
  printf '%s\n' "${LINES[$i]}" >> "$TMP"
  i=$((i + 1))
done
mv "$TMP" "$MSG_FILE"
