# Commit Message Convention

This repo uses [Conventional Commits](https://www.conventionalcommits.org/).
A `commit-msg` git hook rejects messages that don't conform; a normalizer
helper can auto-fix the common cases.

## Format

```
<type>(<scope>)!: <subject>

<body>

<trailers>
```

- **type** (required): one of `feat`, `fix`, `docs`, `style`, `refactor`,
  `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- **scope** (optional): a short noun in parentheses, e.g. `(auth)`, `(api)`.
- **!** (optional): marks a breaking change.
- **subject** (required): imperative mood, no trailing period, max 72 chars
  for the whole first line.
- **body** (optional): separated from the subject by a blank line, wrapped at
  72 cols. Use `-` or `*` for lists.
- **trailers** (optional): `Key: value` lines at the end. Nightshift
  automation uses `Nightshift-Task` and `Nightshift-Ref`; these are
  preserved by the hook and the normalizer.

## Examples

Valid:

```
feat(auth): add refresh-token rotation
```

```
fix(api): reject requests with malformed UUIDs

The previous regex accepted hyphenated strings of any length, letting
bogus IDs reach the database layer.

Nightshift-Task: fix-uuid-validation
Nightshift-Ref: https://github.com/marcus/nightshift
```

```
refactor!: drop python 3.9 support
```

Invalid — and why:

| Message                          | Problem                            |
| -------------------------------- | ---------------------------------- |
| `Added login form`               | no type prefix, not imperative     |
| `FEAT: Login`                    | uppercase type                     |
| `feat: add login.`               | trailing period                    |
| `feat: ` + 80-char subject       | subject exceeds 72 chars           |
| `feat: subject` / body (no gap)  | missing blank line before body     |

## Setup

One-time, per clone:

```sh
./scripts/setup-hooks.sh
```

This sets `core.hooksPath` to `.githooks/` **for this repo only** — your
global git config is untouched.

## Auto-fix

```sh
# Normalize a raw message
./scripts/normalize-commit-msg.sh "FEAT: Add login."
# -> feat: add login

# Normalize an in-progress commit message file (during `git commit`)
./scripts/normalize-commit-msg.sh --in-place .git/COMMIT_EDITMSG
```

The normalizer lowercases types, trims whitespace, wraps body at 72 cols,
inserts the blank line between subject and body, and preserves all trailers.

## CI

`.github/workflows/commit-lint.yml` runs the same hook against every
commit in a PR. PRs with non-conforming commits fail the check.
