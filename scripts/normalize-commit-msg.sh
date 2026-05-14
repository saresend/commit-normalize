#!/bin/sh
# normalize-commit-msg.sh
#
# Reads a commit message file (path as $1), normalizes it in place to
# Conventional Commits format, and validates the result. Exits 0 on
# success, non-zero with a helpful error if validation fails.
#
# Format:
#   <type>(<optional-scope>): <subject>
#   <blank>
#   <optional body, wrapped to 72 columns>
#   <blank>
#   <optional footers: Token: value>
#
# Allowed types: feat, fix, docs, style, refactor, perf, test, build, ci,
# chore, revert.

set -eu

MSG_FILE=${1:-}
if [ -z "$MSG_FILE" ] || [ ! -f "$MSG_FILE" ]; then
	echo "normalize-commit-msg: missing or invalid commit message file" >&2
	exit 2
fi

ALLOWED_TYPES='feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert'
MAX_SUBJECT=72
MAX_LINE=72

TMP=$(mktemp "${TMPDIR:-/tmp}/normalize-commit-msg.XXXXXX")
trap 'rm -f "$TMP"' EXIT INT TERM

# Strip git's comment lines (^#) and the scissors marker, but keep blank
# lines so paragraph boundaries survive.
awk '
	/^# ------------------------ >8 ------------------------$/ { exit }
	/^#/ { next }
	{ print }
' "$MSG_FILE" > "$TMP"

# Trim trailing whitespace on every line and drop trailing blank lines.
awk '
	{ sub(/[ \t\r]+$/, ""); lines[NR] = $0 }
	END {
		end = NR
		while (end > 0 && lines[end] == "") end--
		for (i = 1; i <= end; i++) print lines[i]
	}
' "$TMP" > "$TMP.t" && mv "$TMP.t" "$TMP"

# Skip empty messages — let git handle the "aborting commit due to empty
# message" path itself.
if [ ! -s "$TMP" ]; then
	cp "$TMP" "$MSG_FILE"
	exit 0
fi

# Pass through merge/revert/fixup commits that git generates — they have
# their own conventions and the user did not author them.
FIRST_LINE=$(awk 'NR==1{print; exit}' "$TMP")
case "$FIRST_LINE" in
	"Merge "*|"Revert \""*|"fixup! "*|"squash! "*|"amend! "*)
		cp "$TMP" "$MSG_FILE"
		exit 0
		;;
esac

# --- Normalize the subject line --------------------------------------------

SUBJECT=$FIRST_LINE
# Lowercase the type token (and scope) before the colon.
SUBJECT=$(printf '%s\n' "$SUBJECT" | awk '
	{
		# Match: optional leading space, type, optional (scope), optional !, colon, rest
		if (match($0, /^[[:space:]]*[A-Za-z]+(\([^)]+\))?!?:[[:space:]]*/)) {
			head = substr($0, RSTART, RLENGTH)
			rest = substr($0, RSTART + RLENGTH)
			# lowercase the head
			low = tolower(head)
			# collapse leading whitespace in head
			sub(/^[[:space:]]+/, "", low)
			# ensure single space after colon
			sub(/:[[:space:]]*$/, ": ", low)
			print low rest
		} else {
			print $0
		}
	}
')

# Strip trailing punctuation (., !, ?, ;, ,) and trailing whitespace.
SUBJECT=$(printf '%s' "$SUBJECT" | sed -E 's/[[:space:]]+$//; s/[.!?;,]+$//')

# Truncate to MAX_SUBJECT characters at a word boundary when possible.
SUBJECT_LEN=$(printf '%s' "$SUBJECT" | awk '{print length($0)}')
if [ "$SUBJECT_LEN" -gt "$MAX_SUBJECT" ]; then
	SUBJECT=$(printf '%s' "$SUBJECT" | awk -v max="$MAX_SUBJECT" '
		{
			s = substr($0, 1, max)
			# back off to the last space so we do not split a word
			n = length(s)
			while (n > 0 && substr(s, n, 1) != " ") n--
			if (n > 0) s = substr(s, 1, n - 1)
			sub(/[[:space:]]+$/, "", s)
			print s
		}
	')
fi

# --- Validate subject shape ------------------------------------------------

if ! printf '%s\n' "$SUBJECT" | grep -Eq "^(${ALLOWED_TYPES})(\([^)]+\))?!?: .+"; then
	cat >&2 <<EOF
normalize-commit-msg: invalid commit subject.

Got:     $FIRST_LINE
Expected: <type>(<optional-scope>): <subject>

Allowed types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert.
Example: feat(api): add pagination to list endpoint

See docs/commit-style.md for the full convention.
EOF
	exit 1
fi

# --- Re-assemble: subject, blank, body (wrapped), blank, footers -----------

# Split the remainder of the file (everything after the first line) into
# body and footer blocks. Footers are the trailing block whose every line
# matches "Token: value" or "Token #ref" (git trailer style).

awk -v subject="$SUBJECT" -v maxline="$MAX_LINE" '
	BEGIN {
		body_count = 0
		print subject
	}
	NR == 1 { next }
	{
		body[++body_count] = $0
	}
	END {
		# strip leading blanks of the remainder
		start = 1
		while (start <= body_count && body[start] == "") start++

		# find footer block at end: contiguous trailer lines preceded by
		# at least one blank line (or the start of the remainder)
		footer_start = 0
		i = body_count
		while (i >= start) {
			line = body[i]
			if (line ~ /^[A-Za-z][A-Za-z0-9-]*:[[:space:]]/ || line ~ /^BREAKING CHANGE:[[:space:]]/ || line ~ /^[A-Za-z][A-Za-z0-9-]*[[:space:]]#[0-9]+/) {
				footer_start = i
				i--
			} else {
				break
			}
		}
		# footers must be separated from body by a blank line, or be the
		# only content. If the line above footer_start is not blank and
		# footer_start > start, treat them as body instead.
		if (footer_start > 0 && footer_start > start) {
			if (body[footer_start - 1] != "") footer_start = 0
		}

		if (footer_start == 0) {
			body_end = body_count
			footer_first = 0
		} else {
			body_end = footer_start - 1
			# drop trailing blanks before footer
			while (body_end >= start && body[body_end] == "") body_end--
			footer_first = footer_start
		}

		has_body = (body_end >= start)
		has_footer = (footer_first > 0)

		if (has_body) {
			print ""
			# Wrap each body line to maxline columns. Preserve blank lines
			# (paragraph breaks). Do not wrap lines that look like list
			# items glued to a long URL — keep it simple and wrap on words.
			for (j = start; j <= body_end; j++) {
				wrap(body[j], maxline)
			}
		}

		if (has_footer) {
			print ""
			for (j = footer_first; j <= body_count; j++) {
				print body[j]
			}
		}
	}

	function wrap(line, width,    n, words, i, out, w) {
		if (line == "") { print ""; return }
		# preserve leading indentation
		match(line, /^[[:space:]]*/)
		indent = substr(line, 1, RLENGTH)
		rest = substr(line, RLENGTH + 1)
		n = split(rest, words, /[[:space:]]+/)
		out = indent
		first = 1
		for (i = 1; i <= n; i++) {
			w = words[i]
			if (w == "") continue
			if (first) {
				out = out w
				first = 0
			} else if (length(out) + 1 + length(w) <= width) {
				out = out " " w
			} else {
				print out
				out = indent w
			}
		}
		if (out != indent || first == 0) print out
	}
' "$TMP" > "$TMP.t" && mv "$TMP.t" "$TMP"

cp "$TMP" "$MSG_FILE"
exit 0
