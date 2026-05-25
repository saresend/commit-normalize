# commit-normalize

A portable POSIX shell hook that normalizes commit messages against the
[Conventional Commits](https://www.conventionalcommits.org/) convention.

## What it does

The `commit-msg` hook calls `scripts/normalize-commit-msg.sh`, which:

- Lowercases the commit type (`Feat: …` → `feat: …`)
- Validates the subject against `<type>(scope)?!?: <subject>`
- Rejects unknown types or subjects longer than 72 characters
- Inserts the blank line between subject and body when it is missing
- Trims trailing whitespace and strips leading blank lines
- Preserves git trailers (e.g. `Signed-off-by:`, `Co-authored-by:`)
- Skips merge, revert, fixup, and squash messages

## Install

From the repository root:

```sh
git config core.hooksPath .githooks
```

Run this once per clone. It is local to your working copy and does not need to
be committed.

## Commit conventions

See [docs/COMMIT_CONVENTIONS.md](docs/COMMIT_CONVENTIONS.md) for the full set
of rules, accepted types, and examples.

## Tests

```sh
tests/test-normalize-commit-msg.sh
```

The test harness exercises the script directly — no git invocation required —
so it runs anywhere `sh` and `awk` are available.
