#!/usr/bin/env bash
# Install the commit-msg normalizer into the local .git/hooks directory.
#
# Symlinks scripts/normalize-commit-msg.sh -> .git/hooks/commit-msg so the hook
# stays in sync with the version-controlled script. Must be run from inside the
# repo working tree.

set -eu

repo_root=$(git rev-parse --show-toplevel)
hook_src="$repo_root/scripts/normalize-commit-msg.sh"
hooks_dir=$(git rev-parse --git-path hooks)
hook_dest="$hooks_dir/commit-msg"

if [ ! -f "$hook_src" ]; then
    echo "install-commit-hook: missing $hook_src" >&2
    exit 1
fi

chmod +x "$hook_src"
mkdir -p "$hooks_dir"

if [ -e "$hook_dest" ] || [ -L "$hook_dest" ]; then
    rm -f "$hook_dest"
fi

ln -s "$hook_src" "$hook_dest"
echo "Installed commit-msg hook: $hook_dest -> $hook_src"
