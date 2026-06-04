#!/bin/sh
# normalize-commit-msg.sh — Rewrite a commit message file in place so it
# matches the project's standardized format.
#
# Usage: normalize-commit-msg.sh <path-to-commit-msg-file>
#
# Rules (see docs/commit-style.md):
#   * Strip git scissors and # comment lines
#   * Trim trailing whitespace on every line
#   * Collapse leading/trailing blank lines
#   * Subject line:
#       - <=72 characters (hard-truncated)
#       - Capitalized first letter of the description (preserves
#         conventional type prefix like "feat:" or "feat(scope):")
#       - No trailing period
#   * Blank line between subject and body
#   * Body paragraphs wrapped at 72 columns
#   * Indented (code) lines and trailer block preserved verbatim
#
# POSIX sh + awk only. No external runtime dependencies.

set -eu

if [ "$#" -ne 1 ]; then
    echo "usage: $0 <commit-msg-file>" >&2
    exit 2
fi

MSG_FILE=$1

if [ ! -f "$MSG_FILE" ]; then
    echo "error: commit message file not found: $MSG_FILE" >&2
    exit 2
fi

TMP=$(mktemp "${TMPDIR:-/tmp}/normalize-commit-msg.XXXXXX")
trap 'rm -f "$TMP"' EXIT

awk -v SUBJECT_MAX=72 -v BODY_MAX=72 '
function rtrim(s) {
    sub(/[ \t\r]+$/, "", s)
    return s
}

function is_trailer(s,    head) {
    # Token-Name: value  (Token-Name is letters/digits/hyphen, starts letter)
    return match(s, /^[A-Za-z][A-Za-z0-9-]*:[ \t]/)
}

function capitalize(s,    first, rest) {
    if (length(s) == 0) return s
    first = substr(s, 1, 1)
    rest = substr(s, 2)
    # toupper on a single char
    return toupper(first) rest
}

function strip_trailing_periods(s) {
    while (length(s) > 0 && substr(s, length(s), 1) == ".") {
        s = substr(s, 1, length(s) - 1)
    }
    sub(/[ \t]+$/, "", s)
    return s
}

function normalize_subject(line,    rest, m, prefix, type_part) {
    sub(/^[ \t]+/, "", line)
    sub(/[ \t]+$/, "", line)
    # Match conventional type prefix: type(scope)?!?:
    if (match(line, /^[a-z]+(\([^)]+\))?!?:[ \t]*/)) {
        prefix = substr(line, 1, RLENGTH)
        rest = substr(line, RLENGTH + 1)
        # Normalize prefix to "type(scope)?!?: " (single space after colon)
        sub(/:[ \t]*$/, ": ", prefix)
        rest = capitalize(rest)
        line = prefix rest
        # Trim trailing space if rest empty
        sub(/[ \t]+$/, "", line)
    } else {
        line = capitalize(line)
    }
    line = strip_trailing_periods(line)
    if (length(line) > SUBJECT_MAX) {
        # Truncate at the last word boundary <= SUBJECT_MAX. If the first
        # word itself exceeds the limit, fall back to a hard cut.
        cut = substr(line, 1, SUBJECT_MAX)
        if (match(cut, /[ \t][^ \t]*$/)) {
            cut = substr(cut, 1, RSTART - 1)
        }
        line = cut
        sub(/[ \t.]+$/, "", line)
    }
    return line
}

function flush_paragraph(    i, word, line, words_n, indent_line) {
    if (para_count == 0) return
    # If first line is indented (code), emit verbatim.
    if (para[1] ~ /^(    |\t)/) {
        for (i = 1; i <= para_count; i++) {
            out[++out_n] = para[i]
        }
        para_count = 0
        return
    }
    # Join all paragraph lines and re-split into words.
    text = ""
    for (i = 1; i <= para_count; i++) {
        if (i > 1) text = text " "
        # strip leading whitespace on continuation lines, keep internal as-is
        l = para[i]
        sub(/^[ \t]+/, "", l)
        text = text l
    }
    para_count = 0
    words_n = split(text, words, /[ \t]+/)
    line = ""
    for (i = 1; i <= words_n; i++) {
        word = words[i]
        if (word == "") continue
        if (line == "") {
            line = word
        } else if (length(line) + 1 + length(word) <= BODY_MAX) {
            line = line " " word
        } else {
            out[++out_n] = line
            line = word
        }
    }
    if (line != "") out[++out_n] = line
}

BEGIN {
    in_scissors = 0
    raw_n = 0
    started = 0
}

# Strip git scissors line and anything after.
/^# ------------------------ >8 ------------------------$/ {
    in_scissors = 1
    next
}
{
    if (in_scissors) next
}

# Skip comment lines.
/^#/ { next }

{
    line = $0
    sub(/[ \t\r]+$/, "", line)
    # Skip leading blank lines.
    if (!started) {
        if (line == "") next
        started = 1
    }
    raw[++raw_n] = line
}

END {
    if (raw_n == 0) {
        exit 0
    }

    # Trim trailing blank lines.
    while (raw_n > 0 && raw[raw_n] == "") raw_n--
    if (raw_n == 0) exit 0

    out_n = 0
    out[++out_n] = normalize_subject(raw[1])

    # Identify trailer block at the end.
    trailer_start = raw_n + 1
    for (i = raw_n; i >= 2; i--) {
        if (raw[i] == "") break
        if (!is_trailer(raw[i])) break
        trailer_start = i
    }

    # Anything before trailer_start (except the subject) is body prose.
    body_end = trailer_start - 1
    # Drop trailing blank lines before trailer.
    while (body_end > 1 && raw[body_end] == "") body_end--

    # Walk body, splitting paragraphs on blank lines, wrapping each.
    if (body_end >= 2) {
        out[++out_n] = ""  # blank line after subject
        para_count = 0
        # Skip blank lines immediately after subject.
        j = 2
        while (j <= body_end && raw[j] == "") j++
        for (; j <= body_end; j++) {
            if (raw[j] == "") {
                flush_paragraph()
                out[++out_n] = ""
            } else {
                para[++para_count] = raw[j]
            }
        }
        flush_paragraph()
    }

    if (trailer_start <= raw_n) {
        # Ensure exactly one blank line before trailers if there is a body.
        if (body_end >= 2) {
            if (out[out_n] != "") out[++out_n] = ""
        } else {
            out[++out_n] = ""
        }
        for (i = trailer_start; i <= raw_n; i++) {
            out[++out_n] = raw[i]
        }
    }

    for (i = 1; i <= out_n; i++) print out[i]
}
' "$MSG_FILE" > "$TMP"

cp "$TMP" "$MSG_FILE"
