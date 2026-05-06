# Commit Message Format

This repo uses a [Conventional Commits](https://www.conventionalcommits.org/)–style
subject line, enforced and gently auto-corrected by the `commit-msg` hook in
`.githooks/commit-msg`.

## Canonical form

```
type(scope): subject
```

- **type** — required, lowercase, one of:
  `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`,
  `ci`, `perf`, `build`, `revert`.
- **scope** — optional, lowercase, in parentheses (e.g. `feat(parser):`).
- **`!`** — optional breaking-change marker between scope and colon
  (e.g. `feat(api)!: drop legacy v1 endpoints`).
- **subject** — short summary. No trailing period. Hard cap: 72 characters
  (including the prefix). Longer subjects are truncated with `...`.

A blank line separates the subject from the body. Body text and trailers
(`Signed-off-by:`, `Nightshift-Task:`, etc.) are preserved as-is, with
trailing whitespace trimmed.

## Examples

| Input                                  | Normalized                          |
|----------------------------------------|-------------------------------------|
| `Feat: add login`                      | `feat: add login`                   |
| `fix(auth):resolve token bug.`         | `fix(auth): resolve token bug`      |
| `Feature(API): handle retries`         | `feat(api): handle retries`         |
| `BUGFIX - crash on startup`            | `fix: crash on startup`             |
| `chore: ` + 80-char description        | truncated to 72 chars with `...`    |

## What gets rejected

The hook fails (and aborts the commit) only when the message is
irrecoverable:

- empty message
- no parseable type prefix at all (e.g. just `update stuff`)
- type that isn't a known type or alias
- prefix alone exceeds 72 characters

Pass-through messages are never rewritten:

- merge commits (`Merge ...`)
- revert auto-messages (`Revert ...`)
- fixup/squash commits (`fixup! ...`, `squash! ...`)
- comment-only lines (`# ...`)

## Setup

From a fresh clone:

```bash
./scripts/setup-hooks.sh
```

That runs `git config core.hooksPath .githooks` and marks the hook
executable. After this, every `git commit` runs through the normalizer.

## Type aliases

These are auto-corrected to the canonical type:

| Alias                       | Canonical |
|-----------------------------|-----------|
| `feature`, `features`       | `feat`    |
| `bug`, `bugfix`, `hotfix`   | `fix`     |
| `doc`                       | `docs`    |
| `tests`, `testing`          | `test`    |
| `refact`                    | `refactor`|
| `performance`               | `perf`    |
| `ci/cd`, `cicd`             | `ci`      |
