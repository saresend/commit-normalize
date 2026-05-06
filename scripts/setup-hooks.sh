#!/usr/bin/env bash
# One-time setup: point git at the repo-managed hooks directory.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath .githooks
chmod +x .githooks/commit-msg scripts/normalize-commit-msg.sh
echo "core.hooksPath set to .githooks; commit-msg hook installed."
