#!/usr/bin/env bash
# Opt-in installer: point this clone's git hooks at .githooks/.
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

git config core.hooksPath .githooks

echo "Hooks installed. core.hooksPath -> .githooks"
echo "Disable with: git config --unset core.hooksPath"
