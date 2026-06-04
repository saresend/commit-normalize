# commit-normalize

Standardized commit message format and a normalizer that enforces it.

## Quick start

Enable the commit-msg hook for this clone:

```sh
git config core.hooksPath .githooks
```

From then on, every commit message you write will be normalized to match the
project style before the commit is created. The hook is opt-in per clone and
reversible (`git config --unset core.hooksPath`).

## What it does

`scripts/normalize-commit-msg.sh` rewrites a commit message file in place. It
applies the rules documented in [docs/commit-style.md](docs/commit-style.md):

* Conventional-style type prefix (`feat:`, `fix:`, `chore:`, `docs:`,
  `refactor:`, `test:`, `build:`, `ci:`, etc.)
* Subject ≤ 72 characters, capitalized, no trailing period
* Blank line between subject and body
* Body wrapped at 72 columns
* Git trailers (`Co-Authored-By:`, `Signed-off-by:`, `Nightshift-Task:`,
  `Nightshift-Ref:`) preserved verbatim at the end

## Tests

```sh
scripts/test-normalize.sh
```

Fixtures live under `scripts/testdata/` as `*.in` / `*.expected` pairs.
