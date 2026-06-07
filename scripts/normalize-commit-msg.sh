#!/usr/bin/env bash
# Normalize and validate a commit message in place.
#
# Usage: normalize-commit-msg.sh <path-to-commit-msg-file>
#
# Enforced format (Conventional Commits):
#
#   <type>(<optional scope>)!?: <subject>
#
#   <optional body paragraphs, wrapped at 72 columns>
#
#   <optional trailer block, e.g. Co-Authored-By: ...>
#
# Allowed types: feat, fix, docs, style, refactor, perf, test, build, ci,
# chore, revert.
#
# Normalization performed:
#   * Strip trailing whitespace on every line.
#   * Lower-case the type (and scope) and ensure ": " separator.
#   * Strip a trailing period from the subject.
#   * Insert a blank line between subject and body.
#   * Wrap body paragraphs at 72 columns (trailer block preserved verbatim).
#
# Hard rejections (non-zero exit):
#   * Missing or unknown type.
#   * Empty subject.
#   * Subject longer than 72 chars after normalization.

set -eu

if [ "$#" -ne 1 ]; then
  echo "normalize-commit-msg: expected exactly one argument (commit message file)" >&2
  exit 2
fi

MSG_FILE="$1"
if [ ! -f "$MSG_FILE" ]; then
  echo "normalize-commit-msg: file not found: $MSG_FILE" >&2
  exit 2
fi

ALLOWED_TYPES='feat fix docs style refactor perf test build ci chore revert'
SUBJECT_LIMIT=72
WRAP_WIDTH=72

is_allowed_type() {
  local candidate="$1" t
  for t in $ALLOWED_TYPES; do
    if [ "$t" = "$candidate" ]; then
      return 0
    fi
  done
  return 1
}

# Trailer line: starts with a token like "Co-Authored-By:" or "Signed-off-by:".
is_trailer_line() {
  printf '%s' "$1" | grep -Eq '^[A-Za-z][A-Za-z0-9-]*:[[:space:]]'
}

# Read raw lines, skip git comment lines, strip trailing whitespace.
LINES=()
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    \#*) continue ;;
  esac
  line="$(printf '%s' "$line" | sed -e 's/[[:space:]]*$//')"
  LINES+=("$line")
done < "$MSG_FILE"

# Drop trailing blank lines.
while [ "${#LINES[@]}" -gt 0 ]; do
  last_index=$(( ${#LINES[@]} - 1 ))
  if [ -z "${LINES[$last_index]}" ]; then
    unset 'LINES[last_index]'
  else
    break
  fi
done

if [ "${#LINES[@]}" -eq 0 ]; then
  echo "normalize-commit-msg: commit message is empty" >&2
  exit 1
fi

SUBJECT="${LINES[0]}"

# Parse "<type>(<scope>)?!?: <subject>" with a tolerant pattern (extra spaces
# around the colon will be normalized).
PARSE_RE='^([A-Za-z]+)(\(([^)]+)\))?(!?)[[:space:]]*:[[:space:]]*(.*)$'
if [[ ! "$SUBJECT" =~ $PARSE_RE ]]; then
  cat >&2 <<EOF
normalize-commit-msg: subject does not match "<type>(<scope>)?: <subject>".

  Got:      "$SUBJECT"
  Expected: <type>(<optional-scope>)!?: <subject>
  Types:    $ALLOWED_TYPES
EOF
  exit 1
fi

TYPE_RAW="${BASH_REMATCH[1]}"
SCOPE_RAW="${BASH_REMATCH[3]}"
BANG="${BASH_REMATCH[4]}"
SUBJ_TEXT="${BASH_REMATCH[5]}"

TYPE_LC="$(printf '%s' "$TYPE_RAW" | tr '[:upper:]' '[:lower:]')"
if ! is_allowed_type "$TYPE_LC"; then
  cat >&2 <<EOF
normalize-commit-msg: unknown type "$TYPE_RAW".
  Allowed: $ALLOWED_TYPES
EOF
  exit 1
fi

SCOPE_LC=""
if [ -n "$SCOPE_RAW" ]; then
  SCOPE_LC="$(printf '%s' "$SCOPE_RAW" | tr '[:upper:]' '[:lower:]')"
fi

# Strip a single trailing period (but not "..." which is intentional).
case "$SUBJ_TEXT" in
  *..) ;;
  *.) SUBJ_TEXT="${SUBJ_TEXT%.}" ;;
esac
# Trim leading/trailing whitespace from subject text.
SUBJ_TEXT="$(printf '%s' "$SUBJ_TEXT" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

if [ -z "$SUBJ_TEXT" ]; then
  echo "normalize-commit-msg: subject is empty after the type prefix" >&2
  exit 1
fi

if [ -n "$SCOPE_LC" ]; then
  NEW_SUBJECT="${TYPE_LC}(${SCOPE_LC})${BANG}: ${SUBJ_TEXT}"
else
  NEW_SUBJECT="${TYPE_LC}${BANG}: ${SUBJ_TEXT}"
fi

if [ "${#NEW_SUBJECT}" -gt "$SUBJECT_LIMIT" ]; then
  echo "normalize-commit-msg: subject is ${#NEW_SUBJECT} chars; limit is $SUBJECT_LIMIT." >&2
  echo "  Subject: $NEW_SUBJECT" >&2
  exit 1
fi

# Everything after the subject.
TAIL=()
i=1
while [ "$i" -lt "${#LINES[@]}" ]; do
  TAIL+=("${LINES[$i]}")
  i=$((i + 1))
done

# Drop leading blank lines from tail (we'll re-insert exactly one).
while [ "${#TAIL[@]}" -gt 0 ] && [ -z "${TAIL[0]}" ]; do
  TAIL=("${TAIL[@]:1}")
done

# Identify a trailing trailer block: the last non-blank paragraph where every
# line is a trailer-shaped "Token: value". Preserved verbatim.
TRAILERS=()
if [ "${#TAIL[@]}" -gt 0 ]; then
  start=${#TAIL[@]}
  i=$(( ${#TAIL[@]} - 1 ))
  # Walk upward over a contiguous non-blank block.
  while [ "$i" -ge 0 ] && [ -n "${TAIL[$i]}" ]; do
    start=$i
    i=$((i - 1))
  done
  # Check every line in TAIL[start..] is a trailer line.
  all_trailers=1
  j=$start
  while [ "$j" -lt "${#TAIL[@]}" ]; do
    if ! is_trailer_line "${TAIL[$j]}"; then
      all_trailers=0
      break
    fi
    j=$((j + 1))
  done

  if [ "$all_trailers" = "1" ] && [ "$start" -lt "${#TAIL[@]}" ]; then
    j=$start
    while [ "$j" -lt "${#TAIL[@]}" ]; do
      TRAILERS+=("${TAIL[$j]}")
      j=$((j + 1))
    done
    # Truncate TAIL to drop the trailer block.
    NEW_TAIL=()
    k=0
    while [ "$k" -lt "$start" ]; do
      NEW_TAIL+=("${TAIL[$k]}")
      k=$((k + 1))
    done
    TAIL=("${NEW_TAIL[@]:-}")
    if [ "${#TAIL[@]}" -eq 1 ] && [ -z "${TAIL[0]-}" ]; then
      TAIL=()
    fi
  fi
fi

# Drop trailing blanks from the body portion.
while [ "${#TAIL[@]}" -gt 0 ]; do
  last_index=$(( ${#TAIL[@]} - 1 ))
  if [ -z "${TAIL[$last_index]}" ]; then
    unset 'TAIL[last_index]'
    TAIL=("${TAIL[@]:-}")
  else
    break
  fi
done

# Wrap body paragraphs at WRAP_WIDTH using `fold -s` per paragraph so blank
# lines (paragraph separators) are preserved.
WRAPPED_BODY=()
if [ "${#TAIL[@]}" -gt 0 ]; then
  para=""
  flush_para() {
    if [ -n "$para" ]; then
      # Use fold -s -w to break on spaces; drop any trailing newline.
      local wrapped
      wrapped="$(printf '%s\n' "$para" | fold -s -w "$WRAP_WIDTH")"
      while IFS= read -r out_line || [ -n "$out_line" ]; do
        out_line="$(printf '%s' "$out_line" | sed -e 's/[[:space:]]*$//')"
        WRAPPED_BODY+=("$out_line")
      done <<EOF
$wrapped
EOF
      para=""
    fi
  }

  k=0
  while [ "$k" -lt "${#TAIL[@]}" ]; do
    line="${TAIL[$k]}"
    if [ -z "$line" ]; then
      flush_para
      WRAPPED_BODY+=("")
    else
      if [ -z "$para" ]; then
        para="$line"
      else
        para="$para $line"
      fi
    fi
    k=$((k + 1))
  done
  flush_para

  # Collapse runs of >1 blank line in wrapped body into a single blank.
  COLLAPSED=()
  prev_blank=0
  k=0
  while [ "$k" -lt "${#WRAPPED_BODY[@]}" ]; do
    line="${WRAPPED_BODY[$k]}"
    if [ -z "$line" ]; then
      if [ "$prev_blank" = "0" ]; then
        COLLAPSED+=("")
      fi
      prev_blank=1
    else
      COLLAPSED+=("$line")
      prev_blank=0
    fi
    k=$((k + 1))
  done
  WRAPPED_BODY=("${COLLAPSED[@]:-}")
  while [ "${#WRAPPED_BODY[@]}" -gt 0 ]; do
    last_index=$(( ${#WRAPPED_BODY[@]} - 1 ))
    if [ -z "${WRAPPED_BODY[$last_index]}" ]; then
      unset 'WRAPPED_BODY[last_index]'
      WRAPPED_BODY=("${WRAPPED_BODY[@]:-}")
    else
      break
    fi
  done
fi

# Assemble the output.
OUT=("$NEW_SUBJECT")
if [ "${#WRAPPED_BODY[@]}" -gt 0 ]; then
  OUT+=("")
  k=0
  while [ "$k" -lt "${#WRAPPED_BODY[@]}" ]; do
    OUT+=("${WRAPPED_BODY[$k]}")
    k=$((k + 1))
  done
fi
if [ "${#TRAILERS[@]}" -gt 0 ]; then
  OUT+=("")
  k=0
  while [ "$k" -lt "${#TRAILERS[@]}" ]; do
    OUT+=("${TRAILERS[$k]}")
    k=$((k + 1))
  done
fi

TMP="${MSG_FILE}.normalize.tmp"
: > "$TMP"
i=0
while [ "$i" -lt "${#OUT[@]}" ]; do
  printf '%s\n' "${OUT[$i]}" >> "$TMP"
  i=$((i + 1))
done
mv "$TMP" "$MSG_FILE"
