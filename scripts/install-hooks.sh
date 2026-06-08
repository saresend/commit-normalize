#!/bin/sh
# Opt-in installer: point this clone's git hooks at scripts/hooks/.
#
# Run from anywhere inside the repo:
#   scripts/install-hooks.sh
#
# Disable with:
#   git config --unset core.hooksPath

set -eu

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

chmod +x scripts/hooks/commit-msg

git config core.hooksPath scripts/hooks

echo "Hooks installed. core.hooksPath -> scripts/hooks"
echo "Disable with: git config --unset core.hooksPath"
