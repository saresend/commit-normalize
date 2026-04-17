#!/usr/bin/env bash
# setup-hooks.sh: point this repo's git hooks at .githooks/.
#
# Uses `git config core.hooksPath` — scoped to THIS repo only, never touches
# the user's global git config. Run once after cloning.

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

if [[ ! -d .githooks ]]; then
  echo "setup-hooks.sh: .githooks/ not found in $REPO_ROOT" >&2
  exit 1
fi

git config core.hooksPath .githooks
chmod +x .githooks/* 2>/dev/null || true

echo "setup-hooks.sh: core.hooksPath set to .githooks"
echo "setup-hooks.sh: active hooks:"
ls -1 .githooks | sed 's/^/  - /'
