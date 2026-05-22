#!/usr/bin/env bash
# One-shot opt-in installer that points this clone's git hooks at .githooks/.
# Run from the repo root:
#
#   ./scripts/install-hooks.sh
#
# This sets core.hooksPath on the local clone only; nothing is changed
# globally, and other clones are unaffected.

set -euo pipefail

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

git config core.hooksPath .githooks

echo "Hooks installed: core.hooksPath -> .githooks"
echo "Try: git commit -m 'oops' (should be rejected)"
