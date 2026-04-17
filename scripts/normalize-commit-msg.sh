#!/usr/bin/env bash
# normalize-commit-msg.sh: auto-normalize a commit message.
#
# - Lowercases the type prefix (FEAT: -> feat:)
# - Trims leading/trailing whitespace on every line
# - Ensures a single blank line between subject and body
# - Wraps body paragraphs at 72 cols (list items preserved)
# - Preserves trailers at the bottom, including Nightshift-Task and
#   Nightshift-Ref
#
# Usage:
#   scripts/normalize-commit-msg.sh "raw message"
#   scripts/normalize-commit-msg.sh --file path/to/COMMIT_EDITMSG
#   scripts/normalize-commit-msg.sh --in-place path/to/COMMIT_EDITMSG

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
NORMALIZER="$REPO_ROOT/commit_normalize.py"

if [[ ! -f "$NORMALIZER" ]]; then
  echo "normalize-commit-msg.sh: cannot find $NORMALIZER" >&2
  exit 2
fi

PY="${PYTHON:-python3}"
if ! command -v "$PY" >/dev/null 2>&1; then
  echo "normalize-commit-msg.sh: $PY not found on PATH" >&2
  exit 2
fi

IN_PLACE=0
FILE=""
MESSAGE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --in-place|-i)
      IN_PLACE=1
      shift
      ;;
    --file|-f)
      FILE="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      MESSAGE="$1"
      shift
      ;;
  esac
done

if [[ -n "$FILE" ]]; then
  if (( IN_PLACE == 1 )); then
    "$PY" "$NORMALIZER" --file "$FILE" --in-place
  else
    "$PY" "$NORMALIZER" --file "$FILE"
  fi
elif [[ -n "$MESSAGE" ]]; then
  "$PY" "$NORMALIZER" "$MESSAGE"
else
  echo "normalize-commit-msg.sh: provide a message string or --file PATH" >&2
  exit 2
fi
