#!/bin/sh
# Normalize a commit message in-place against the Conventional Commits convention.
# Argument: path to a commit message file (the same value git passes to commit-msg hooks).
#
# Behavior:
#   * Skip merge/revert/squash/fixup messages and amend templates.
#   * Strip trailing whitespace from every line.
#   * Require a Conventional Commits subject: type(scope)?!?: subject
#   * Lowercase the type and (when present) the trailing "!".
#   * Reject subjects whose post-prefix text is empty or exceeds 72 chars.
#   * Ensure a blank line separates subject from body.
#   * Preserve git trailers (lines like "Key: value") at the end of the body.

set -eu

if [ "$#" -ne 1 ]; then
    echo "normalize-commit-msg: expected exactly one argument (commit message file)" >&2
    exit 2
fi

msg_file=$1

if [ ! -f "$msg_file" ]; then
    echo "normalize-commit-msg: file not found: $msg_file" >&2
    exit 2
fi

ALLOWED_TYPES="feat fix docs style refactor test chore perf build ci revert"
SUBJECT_MAX=72

# Skip merge/revert/squash/fixup messages — git generates these and they have their own conventions.
first_line=$(sed -n '1p' "$msg_file")
case "$first_line" in
    "Merge "*|"Revert "*|"fixup! "*|"squash! "*|"amend! "*)
        exit 0
        ;;
esac

tmp_in=$(mktemp 2>/dev/null || mktemp -t normalize-commit-msg)
tmp_out=$(mktemp 2>/dev/null || mktemp -t normalize-commit-msg)
trap 'rm -f "$tmp_in" "$tmp_out"' EXIT INT TERM

# Drop comment lines (git uses '#' prefixed scissors/instructions) and trim trailing whitespace.
awk '
    /^#/ { next }
    { sub(/[[:space:]]+$/, ""); print }
' "$msg_file" > "$tmp_in"

# Strip leading blank lines.
awk '
    NR == 1 && $0 == "" { skipping = 1; next }
    skipping && $0 == "" { next }
    { skipping = 0; print }
' "$tmp_in" > "$tmp_out"
mv "$tmp_out" "$tmp_in"

if [ ! -s "$tmp_in" ]; then
    echo "normalize-commit-msg: commit message is empty" >&2
    exit 1
fi

subject=$(sed -n '1p' "$tmp_in")

# Parse subject: <type>(<scope>)?!?: <text>
type_part=$(printf '%s\n' "$subject" | awk -F'[(:!]' '{print $1}')
remainder=${subject#"$type_part"}
lower_type=$(printf '%s\n' "$type_part" | tr '[:upper:]' '[:lower:]')

case "$remainder" in
    \(*\)!:\ *|\(*\):\ *|!:\ *|:\ *) ;;
    *)
        printf 'normalize-commit-msg: subject must follow "<type>(scope)?!?: <text>" — got:\n  %s\n' "$subject" >&2
        exit 1
        ;;
esac

allowed=0
for t in $ALLOWED_TYPES; do
    if [ "$lower_type" = "$t" ]; then
        allowed=1
        break
    fi
done

if [ "$allowed" -ne 1 ]; then
    printf 'normalize-commit-msg: unknown type "%s" — expected one of: %s\n' \
        "$type_part" "$ALLOWED_TYPES" >&2
    exit 1
fi

# Lowercase the prefix (everything up to and including the first ":").
prefix=${subject%%:*}
rest=${subject#*:}
lower_prefix=$(printf '%s\n' "$prefix" | tr '[:upper:]' '[:lower:]')
new_subject="$lower_prefix:$rest"

subject_text=${rest# }
if [ -z "$subject_text" ]; then
    echo "normalize-commit-msg: subject text is empty after the type prefix" >&2
    exit 1
fi

# Reject overlong subjects — wrapping silently could change meaning, so we surface it.
subject_len=$(printf '%s' "$new_subject" | awk '{print length}')
if [ "$subject_len" -gt "$SUBJECT_MAX" ]; then
    printf 'normalize-commit-msg: subject is %s chars, max is %s:\n  %s\n' \
        "$subject_len" "$SUBJECT_MAX" "$new_subject" >&2
    exit 1
fi

# Reassemble: normalized subject, blank line, body (with trailing whitespace-only lines trimmed).
{
    printf '%s\n' "$new_subject"
    body=$(sed -n '2,$p' "$tmp_in")
    if [ -n "$body" ]; then
        # Ensure a blank line follows the subject.
        first_body=$(printf '%s\n' "$body" | sed -n '1p')
        if [ -n "$first_body" ]; then
            printf '\n'
        fi
        printf '%s\n' "$body"
    fi
} > "$tmp_out"

# Drop trailing blank lines.
awk '
    { lines[NR] = $0 }
    END {
        end = NR
        while (end > 0 && lines[end] == "") end--
        for (i = 1; i <= end; i++) print lines[i]
    }
' "$tmp_out" > "$tmp_in"

mv "$tmp_in" "$msg_file"
