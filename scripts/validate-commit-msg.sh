#!/usr/bin/env bash
# Validate that a commit message conforms to Conventional Commits.
#
# Allowed types: feat, fix, docs, style, refactor, perf, test, build, ci,
#                chore, revert
# Allowed shape: type(scope): subject       (scope optional)
#                type!: subject             (breaking change indicator)
#                type(scope)!: subject
#
# Exits 0 on success, non-zero with a clear error on violation.
# Merge, revert (auto-generated), fixup, squash, and WIP messages are skipped.
#
# Usage:
#   validate-commit-msg.sh <commit-msg-file>

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "usage: validate-commit-msg.sh <commit-msg-file>" >&2
  exit 2
fi

msg_file="$1"
if [ ! -f "$msg_file" ]; then
  echo "validate-commit-msg: file not found: $msg_file" >&2
  exit 2
fi

# First non-comment, non-empty line is the subject.
subject=""
while IFS= read -r line; do
  case "$line" in
    \#*) continue ;;
    "") continue ;;
    *) subject="$line"; break ;;
  esac
done < "$msg_file"

if [ -z "$subject" ]; then
  echo "validate-commit-msg: empty commit message" >&2
  exit 1
fi

# Skip auto-generated messages we don't want to police.
case "$subject" in
  "Merge "*|"Revert \""*|"fixup! "*|"squash! "*|"amend! "*|"WIP"*|"wip"*)
    exit 0 ;;
esac

allowed='feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert'
pattern="^(${allowed})(\([a-z0-9._/-]+\))?(!)?: .+"

if ! printf '%s' "$subject" | grep -Eq "$pattern"; then
  cat >&2 <<EOF
validate-commit-msg: subject does not match Conventional Commits.

  subject: $subject

Expected: <type>(<scope>)?: <subject>
  where <type> is one of: feat, fix, docs, style, refactor, perf, test,
                          build, ci, chore, revert
  e.g.    feat(parser): support nested groups
          fix: handle empty input
          chore!: drop node 16 support

See docs/COMMIT_CONVENTIONS.md for details.
EOF
  exit 1
fi

exit 0
