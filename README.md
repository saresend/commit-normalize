# commit-normalize

A small, portable commit message normalizer that enforces a single
canonical format for commit subjects and gently auto-corrects minor
deviations instead of rejecting them outright.

## Quick start

```bash
./scripts/setup-hooks.sh
```

This points git at the repo-managed `.githooks/` directory. From then on,
every `git commit` runs the normalizer in `scripts/normalize-commit-msg.sh`
against the commit message file.

## Format

`type(scope): subject` — see [docs/commit-message-format.md](docs/commit-message-format.md)
for the full spec, examples, and the list of accepted aliases.

## Layout

```
.githooks/commit-msg          repo-managed hook (delegates to the script)
scripts/
  normalize-commit-msg.sh     pure-bash normalizer; rewrites a message file in place
  setup-hooks.sh              one-time: git config core.hooksPath .githooks
docs/commit-message-format.md format spec
tests/normalize-commit-msg.sh shell test suite (run directly)
```

## Tests

```bash
./tests/normalize-commit-msg.sh
```

No external dependencies — just bash.
