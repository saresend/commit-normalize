#!/bin/sh
# install-hooks.sh — point this repo's hooks at .githooks/.
# One-time, opt-in: run from anywhere inside the repo.

set -eu

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || {
    echo "install-hooks: not inside a git repository" >&2
    exit 1
})

cd "$REPO_ROOT"

if [ ! -d .githooks ]; then
    echo "install-hooks: .githooks/ directory missing" >&2
    exit 1
fi

git config core.hooksPath .githooks
echo "install-hooks: core.hooksPath -> .githooks"

for hook in .githooks/*; do
    [ -f "$hook" ] || continue
    chmod +x "$hook"
done

echo "install-hooks: done. commit messages will now be normalized and validated."
