#!/usr/bin/env bash
# commit-msg hook: normalize a commit message to the project's standard format.
#
# Rules applied (in order):
#   1. Strip git comment lines (leading '#') and trailing whitespace per line.
#   2. Capitalize the first letter of the subject.
#   3. Drop a trailing period from the subject.
#   4. Warn (non-blocking) if the subject exceeds 50 characters.
#   5. Ensure a blank line separates the subject from the body.
#   6. Wrap body paragraphs to 72 columns, leaving trailer lines untouched.
#
# The script is idempotent: running it on already-normalized input is a no-op.

set -eu

msg_file="${1:?usage: normalize-commit-msg.sh <commit-msg-file>}"

if [ ! -f "$msg_file" ]; then
    echo "normalize-commit-msg: file not found: $msg_file" >&2
    exit 1
fi

tmp_file="${msg_file}.normalize.$$"
trap 'rm -f "$tmp_file"' EXIT

awk '
    /^#/ { next }
    { sub(/[[:space:]]+$/, ""); print }
' "$msg_file" > "$tmp_file"

# Drop leading blank lines.
awk '
    BEGIN { started = 0 }
    {
        if (!started && $0 == "") next
        started = 1
        print
    }
' "$tmp_file" > "${tmp_file}.2" && mv "${tmp_file}.2" "$tmp_file"

if [ ! -s "$tmp_file" ]; then
    echo "normalize-commit-msg: empty commit message" >&2
    exit 1
fi

subject=$(sed -n '1p' "$tmp_file")

# Capitalize first character of subject.
first_char=$(printf '%s' "$subject" | cut -c1)
rest=$(printf '%s' "$subject" | cut -c2-)
upper_first=$(printf '%s' "$first_char" | tr '[:lower:]' '[:upper:]')
subject="${upper_first}${rest}"

# Strip a single trailing period (but leave '...' alone).
case "$subject" in
    *..) : ;;
    *.) subject="${subject%.}" ;;
esac

subject_len=${#subject}
if [ "$subject_len" -gt 50 ]; then
    echo "normalize-commit-msg: warning: subject is ${subject_len} chars (>50 recommended)" >&2
fi

body_file="${tmp_file}.body"
sed -n '2,$p' "$tmp_file" > "$body_file"

# If the body's first line is non-empty, prepend a blank line.
if [ -s "$body_file" ]; then
    first_body=$(sed -n '1p' "$body_file")
    if [ -n "$first_body" ]; then
        { printf '\n'; cat "$body_file"; } > "${body_file}.fixed" && mv "${body_file}.fixed" "$body_file"
    fi
fi

# Wrap body paragraphs at 72 chars. Lines that look like trailers
# (Key: value) or start with whitespace/'#' are preserved as-is.
wrap_body() {
    awk '
        function flush_para(   wrapped) {
            if (para == "") return
            cmd = "printf %s \"" para "\" | fold -s -w 72"
            while ((cmd | getline wrapped) > 0) print wrapped
            close(cmd)
            para = ""
        }
        BEGIN { para = "" }
        {
            if ($0 == "") {
                flush_para()
                print ""
                next
            }
            if ($0 ~ /^[A-Za-z][A-Za-z0-9_-]*:[[:space:]]/ || $0 ~ /^[[:space:]]/) {
                flush_para()
                print
                next
            }
            if (para == "") para = $0
            else para = para " " $0
        }
        END { flush_para() }
    ' "$1"
}

wrapped_body=$(wrap_body "$body_file")
rm -f "$body_file"

{
    printf '%s\n' "$subject"
    if [ -n "$wrapped_body" ]; then
        printf '%s\n' "$wrapped_body"
    fi
} > "$tmp_file"

# Collapse runs of >1 blank line to a single blank line.
awk '
    BEGIN { blank = 0 }
    {
        if ($0 == "") {
            if (blank) next
            blank = 1
        } else {
            blank = 0
        }
        print
    }
' "$tmp_file" > "${tmp_file}.2" && mv "${tmp_file}.2" "$tmp_file"

mv "$tmp_file" "$msg_file"
trap - EXIT
