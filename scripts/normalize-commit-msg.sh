#!/usr/bin/env bash
# commit-msg hook: normalize and validate the commit message.
#
# Invoked by git as:   commit-msg <path-to-msg-file>
#
# Normalization (rewrites the file):
#   - Strip trailing whitespace on every line.
#   - Drop the git-added scissors/comment lines (starting with '#').
#   - Collapse runs of blank lines to a single blank line.
#   - Drop leading and trailing blank lines.
#   - Ensure exactly one blank line between the subject and body.
#   - Capitalize the first character of the summary (after the type/scope).
#   - Remove a trailing period from the subject.
#   - Hard-wrap body lines at 72 cols (URLs and "Key: value" trailers exempt).
#
# Validation (exits 1 on failure):
#   - Subject matches: type(scope)?!?: summary
#     types: feat fix docs style refactor perf test build ci chore revert
#   - Subject <= 72 chars.

set -eu

msg_file=${1:-}
if [ -z "$msg_file" ] || [ ! -f "$msg_file" ]; then
  echo "normalize-commit-msg: missing or unreadable message file" >&2
  exit 1
fi

types_re='feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert'
subject_re="^(${types_re})(\([a-zA-Z0-9._/-]+\))?!?: .+$"

# --- 1. Read, drop comment lines, trim trailing whitespace -----------------
raw_lines=()
while IFS= read -r line || [ -n "$line" ]; do
  case $line in
    \#*) continue ;;
  esac
  # strip trailing whitespace
  trimmed=${line%"${line##*[![:space:]]}"}
  raw_lines+=("$trimmed")
done < "$msg_file"

# --- 2. Collapse blank-line runs, strip leading/trailing blanks ------------
collapsed=()
prev_blank=1
for l in "${raw_lines[@]}"; do
  if [ -z "$l" ]; then
    if [ "$prev_blank" -eq 0 ]; then
      collapsed+=("")
      prev_blank=1
    fi
  else
    collapsed+=("$l")
    prev_blank=0
  fi
done
# strip trailing blank
if [ "${#collapsed[@]}" -gt 0 ]; then
  last_idx=$((${#collapsed[@]} - 1))
  if [ -z "${collapsed[$last_idx]}" ]; then
    unset 'collapsed[last_idx]'
  fi
fi

if [ "${#collapsed[@]}" -eq 0 ]; then
  echo "normalize-commit-msg: empty commit message" >&2
  exit 1
fi

subject=${collapsed[0]}

# --- 3. Normalize subject: capitalize summary, drop trailing period --------
if [[ $subject =~ ^(${types_re})(\([a-zA-Z0-9._/-]+\))?!?:\ (.*)$ ]]; then
  prefix=${subject%%: *}
  summary=${subject#*: }
  # capitalize first character of the summary
  first=${summary:0:1}
  rest=${summary:1}
  upper_first=$(printf '%s' "$first" | tr '[:lower:]' '[:upper:]')
  summary="${upper_first}${rest}"
  # remove trailing period (but not "..." which is intentional)
  case $summary in
    *..) : ;;
    *.)  summary=${summary%.} ;;
  esac
  subject="${prefix}: ${summary}"
  collapsed[0]=$subject
fi

# --- 4. Validate subject format/length ------------------------------------
if ! [[ $subject =~ $subject_re ]]; then
  cat >&2 <<EOF
normalize-commit-msg: subject does not match Conventional Commits.

Expected: <type>(<scope>)?!?: <summary>
Types:    feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert

Got: $subject
EOF
  exit 1
fi

if [ "${#subject}" -gt 72 ]; then
  echo "normalize-commit-msg: subject is ${#subject} chars (max 72)" >&2
  echo "  $subject" >&2
  exit 1
fi

# --- 5. Wrap body lines at 72 cols (URLs and trailers exempt) -------------
wrap_at=72
trailer_re='^[A-Za-z][A-Za-z0-9-]*: '

wrap_line() {
  local line=$1 width=$wrap_at out= cur=
  # exempt: lines that contain a URL scheme or look like a trailer
  case $line in
    *http://* | *https://*) printf '%s\n' "$line"; return ;;
  esac
  if [[ $line =~ $trailer_re ]]; then
    printf '%s\n' "$line"
    return
  fi
  if [ "${#line}" -le "$width" ]; then
    printf '%s\n' "$line"
    return
  fi
  # greedy word wrap
  for word in $line; do
    if [ -z "$cur" ]; then
      cur=$word
    elif [ $((${#cur} + 1 + ${#word})) -le "$width" ]; then
      cur="$cur $word"
    else
      out+="$cur"$'\n'
      cur=$word
    fi
  done
  out+="$cur"
  printf '%s\n' "$out"
}

# --- 6. Rebuild output: subject, blank line, wrapped body -----------------
output=$subject
if [ "${#collapsed[@]}" -gt 1 ]; then
  output+=$'\n\n'
  body_started=0
  i=1
  while [ "$i" -lt "${#collapsed[@]}" ]; do
    line=${collapsed[$i]}
    # skip leading blanks of the body (we just added the single separator)
    if [ "$body_started" -eq 0 ] && [ -z "$line" ]; then
      i=$((i + 1))
      continue
    fi
    body_started=1
    if [ -z "$line" ]; then
      output+=$'\n'
    else
      wrapped=$(wrap_line "$line")
      output+="$wrapped"$'\n'
    fi
    i=$((i + 1))
  done
  # strip the final newline so the file ends with exactly one \n below
  output=${output%$'\n'}
fi

printf '%s\n' "$output" > "$msg_file"
exit 0
