#!/usr/bin/env bash
# Install scripts/normalize-commit-msg.sh as this clone's commit-msg hook.
# Idempotent: re-running overwrites the existing hook with the latest copy.
#
# Usage:
#   ./scripts/install-commit-hook.sh

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
src="$script_dir/normalize-commit-msg.sh"
dest="$repo_root/.git/hooks/commit-msg"

if [ ! -f "$src" ]; then
  echo "install-commit-hook: cannot find $src" >&2
  exit 1
fi

mkdir -p "$(dirname "$dest")"
cp "$src" "$dest"
chmod +x "$dest"

echo "Installed commit-msg hook -> $dest"
