# Commit Conventions

This repository follows [Conventional Commits](https://www.conventionalcommits.org/).
A commit-msg hook normalizes and validates messages locally before they land.

## Subject line

```
<type>(<scope>)?<!>?: <subject>
```

- **type** — one of:
  - `feat` — a new feature
  - `fix` — a bug fix
  - `docs` — documentation only
  - `style` — formatting, whitespace, no code change
  - `refactor` — code change that neither fixes a bug nor adds a feature
  - `test` — adding or fixing tests
  - `chore` — tooling, build, housekeeping
  - `perf` — performance improvement
  - `build` — build system or external dependencies
  - `ci` — CI configuration
  - `revert` — reverts a previous commit
- **scope** — optional, parenthesized, free-form (e.g. `feat(parser):`).
- **!** — optional, marks a breaking change (e.g. `feat!:`).
- **subject** — imperative mood, no trailing period, max 72 characters total
  including the type/scope prefix.

The normalizer lowercases the type for you. It rejects unknown types and
overlong subjects rather than truncating them silently.

## Body

- Separated from the subject by a single blank line.
- Wrap at 72 characters by convention; the hook does not enforce body width.
- Use the body to explain *why* a change was made when the subject is not enough.

The hook inserts the blank line between subject and body if it is missing.

## Trailers

Git trailers (lines like `Key: value` at the end of the message) are preserved
as-is. Common trailers in this repo:

- `Signed-off-by: …`
- `Co-authored-by: …`
- `Nightshift-Task: …` / `Nightshift-Ref: …` for automated commits

## Examples

Valid:

```
feat(parser): support nested scopes

The previous grammar rejected scopes containing parentheses,
which broke commits like feat(parser(extended)):.

Signed-off-by: Jane Doe <jane@example.com>
```

```
fix: avoid divide-by-zero in rate limiter
```

Rejected:

- `Add feature` — missing type prefix.
- `feat add feature` — missing `:`.
- `wip: hack things together` — `wip` is not in the allowed type list.
- A 90-character subject — too long.

## Installation

From the repo root:

```sh
git config core.hooksPath .githooks
```

This points git at the in-tree hooks directory for the current clone. Each
contributor runs this once per clone; it is not committed to git config.
