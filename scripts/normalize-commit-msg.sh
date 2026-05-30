#!/usr/bin/env bash
# Normalize a commit message file in place.
#
# Behavior:
#   - Strip trailing whitespace on every line.
#   - Drop comment lines (starting with '#') the way git does.
#   - Capitalize the first letter of the subject (after any "type(scope):" prefix).
#   - Remove a single trailing period from the subject.
#   - Warn (on stderr) if the subject exceeds 50 characters.
#   - Ensure exactly one blank line between subject and body.
#   - Wrap body paragraphs at 72 columns, preserving blank lines and trailers.
#
# Usage:
#   normalize-commit-msg.sh <commit-msg-file>

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "usage: normalize-commit-msg.sh <commit-msg-file>" >&2
  exit 2
fi

msg_file="$1"
if [ ! -f "$msg_file" ]; then
  echo "normalize-commit-msg: file not found: $msg_file" >&2
  exit 2
fi

tmp_file="${msg_file}.normalized.$$"
trap 'rm -f "$tmp_file"' EXIT

awk '
  BEGIN { subject_done = 0; blank_pending = 0 }

  # Skip git scissors line and everything after.
  /^# ------------------------ >8 ------------------------$/ { exit }

  # Skip comment lines.
  /^#/ { next }

  {
    # Strip trailing whitespace.
    sub(/[ \t]+$/, "", $0)

    if (!subject_done) {
      if ($0 == "") { next }                  # leading blank lines before subject
      subject = $0
      subject_done = 1
      next
    }

    if ($0 == "") {
      blank_pending = 1
      next
    }

    if (blank_pending) {
      body[++bcount] = ""
      blank_pending = 0
    }
    body[++bcount] = $0
  }

  END {
    if (!subject_done) { exit }

    # Capitalize first letter of the subject portion after "type(scope):".
    sub_prefix = ""
    sub_text   = subject
    if (match(subject, /^[a-zA-Z]+(\([^)]*\))?(!)?:[ \t]+/)) {
      sub_prefix = substr(subject, 1, RLENGTH)
      sub_text   = substr(subject, RLENGTH + 1)
    }
    if (length(sub_text) > 0) {
      first  = substr(sub_text, 1, 1)
      rest   = substr(sub_text, 2)
      upper  = toupper(first)
      sub_text = upper rest
    }
    # Remove a single trailing period from the subject (but not "...").
    if (sub_text ~ /[^.]\.$/) { sub_text = substr(sub_text, 1, length(sub_text) - 1) }
    subject = sub_prefix sub_text

    if (length(subject) > 50) {
      printf "normalize-commit-msg: warning: subject is %d chars (>50)\n", length(subject) > "/dev/stderr"
    }

    print subject

    # Trim leading/trailing blank entries from the body.
    bstart = 1
    while (bstart <= bcount && body[bstart] == "") bstart++
    while (bcount >= bstart && body[bcount] == "") bcount--

    if (bstart > bcount) { exit }

    # Ensure exactly one blank line between subject and body.
    print ""

    # Wrap body lines at 72 cols, preserving paragraph breaks and trailers.
    for (i = bstart; i <= bcount; i++) {
      line = body[i]
      if (line == "") { print ""; continue }
      # Trailers (Key: value lines) and quoted/indented lines: print as-is.
      if (line ~ /^[A-Za-z][A-Za-z0-9-]*:[ \t]/ || line ~ /^[ \t>]/) {
        print line
        continue
      }
      # Soft-wrap at 72 columns on word boundaries.
      n = split(line, words, /[ \t]+/)
      out = ""
      for (w = 1; w <= n; w++) {
        word = words[w]
        if (word == "") continue
        if (out == "") {
          out = word
        } else if (length(out) + 1 + length(word) <= 72) {
          out = out " " word
        } else {
          print out
          out = word
        }
      }
      if (out != "") print out
    }
  }
' "$msg_file" > "$tmp_file"

mv "$tmp_file" "$msg_file"
trap - EXIT
