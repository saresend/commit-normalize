#!/bin/sh
# normalize-commit-msg.sh
#
# Rewrite a commit message file in place toward the repo's standard format:
#   - Subject line: capitalized, imperative mood, <= 72 chars, no trailing period.
#   - Blank line between subject and body.
#   - Body wrapped at 72 columns; multiple blank lines collapsed.
#   - Trailing "Key: value" trailer block preserved verbatim at end.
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

awk '
    function rtrim(s)     { sub(/[[:space:]]+$/, "", s); return s }
    function ltrim(s)     { sub(/^[[:space:]]+/, "", s); return s }
    function capitalize(s,    first, rest) {
        if (length(s) == 0) return s
        first = substr(s, 1, 1)
        rest  = substr(s, 2)
        return toupper(first) rest
    }
    function is_trailer(line) {
        # Conventional git trailer: "Token: value" where Token is
        # letters/digits/dashes and starts with a letter.
        return line ~ /^[A-Za-z][A-Za-z0-9-]*:[[:space:]]/
    }
    # wrap_paragraph fills the global `wrap_out[1..wrap_n]` with lines wrapped
    # at 72 columns. Reset wrap_n / wrap_out before each call.
    function wrap_paragraph(text,    words, wc, wi, line, w) {
        wc = split(text, words, /[[:space:]]+/)
        line = ""
        for (wi = 1; wi <= wc; wi++) {
            w = words[wi]
            if (w == "") continue
            if (line == "") {
                line = w
            } else if (length(line) + 1 + length(w) <= 72) {
                line = line " " w
            } else {
                wrap_out[++wrap_n] = line
                line = w
            }
        }
        if (line != "") wrap_out[++wrap_n] = line
    }

    BEGIN { n = 0 }

    {
        # Skip git scissor lines and comment lines that the editor inserts.
        if ($0 ~ /^# ------------------------ >8 ------------------------/) {
            scissored = 1
        }
        if (scissored) next
        if ($0 ~ /^#/) next
        raw[++n] = rtrim($0)
    }

    END {
        # Drop leading blank lines.
        start = 1
        while (start <= n && raw[start] == "") start++

        if (start > n) { exit 0 }  # empty message; let git handle it

        # Subject is first remaining line.
        subject = raw[start++]
        subject = ltrim(rtrim(subject))
        # Collapse internal runs of whitespace.
        gsub(/[[:space:]]+/, " ", subject)
        # Strip trailing period (single).
        sub(/\.$/, "", subject)
        subject = capitalize(subject)

        # Soft-truncate to 72 chars at the previous word boundary.
        if (length(subject) > 72) {
            cut = substr(subject, 1, 72)
            for (p = length(cut); p > 1; p--) {
                if (substr(cut, p, 1) == " ") {
                    cut = substr(cut, 1, p - 1)
                    break
                }
            }
            sub(/[[:space:]]+$/, "", cut)
            sub(/[,;:]+$/, "", cut)
            subject = cut
        }

        print subject

        # Skip blank lines between subject and body.
        while (start <= n && raw[start] == "") start++

        if (start > n) { exit 0 }  # subject only

        # Trim trailing blank lines.
        while (n >= start && raw[n] == "") n--

        # Detect a trailer block: the final paragraph where every non-blank
        # line is a "Token: value" trailer. Walk back from the end to the
        # blank line preceding it.
        trailer_start = 0
        i = n
        while (i >= start && raw[i] != "") i--
        # Now i is either start-1 or points at a blank line before the last paragraph.
        last_para_start = i + 1
        if (last_para_start <= n) {
            all_trailers = 1
            for (j = last_para_start; j <= n; j++) {
                if (!is_trailer(raw[j])) { all_trailers = 0; break }
            }
            if (all_trailers) trailer_start = last_para_start
        }

        body_end = (trailer_start > 0) ? trailer_start - 1 : n
        # Trim trailing blank lines from body.
        while (body_end >= start && raw[body_end] == "") body_end--

        # Wrap body paragraph by paragraph; collapse consecutive blank lines.
        printf "\n"
        para = ""
        first_para = 1
        for (k = start; k <= body_end; k++) {
            if (raw[k] == "") {
                if (para != "") {
                    if (!first_para) print ""
                    delete wrap_out
                    wrap_n = 0
                    wrap_paragraph(para)
                    for (m = 1; m <= wrap_n; m++) print wrap_out[m]
                    para = ""
                    first_para = 0
                }
            } else {
                if (para == "") para = raw[k]
                else            para = para " " raw[k]
            }
        }
        if (para != "") {
            if (!first_para) print ""
            delete wrap_out
            wrap_n = 0
            wrap_paragraph(para)
            for (m = 1; m <= wrap_n; m++) print wrap_out[m]
        }

        # Trailers, verbatim.
        if (trailer_start > 0) {
            print ""
            for (k = trailer_start; k <= n; k++) print raw[k]
        }
    }
' "$MSG_FILE" > "$TMP_FILE"

mv "$TMP_FILE" "$MSG_FILE"
trap - EXIT INT HUP TERM
