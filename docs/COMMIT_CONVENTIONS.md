# Commit message conventions

This repository follows the [Conventional Commits](https://www.conventionalcommits.org/)
format. The rules are enforced by `scripts/hooks/commit-msg` locally and by
the `commit-lint` GitHub Actions workflow on every pull request.

## Format

```
<type>(<optional scope>)<optional !>: <subject>

<optional body>

<optional footer trailers>
```

### Header (first line)

* **type** — required. One of:
  * `feat`     — a new user-facing feature
  * `fix`      — a bug fix
  * `docs`     — documentation only
  * `style`    — formatting, whitespace, no code change
  * `refactor` — code change that neither fixes a bug nor adds a feature
  * `perf`     — performance improvement
  * `test`     — adding or fixing tests
  * `build`    — build system or external dependency changes
  * `ci`       — CI configuration changes
  * `chore`    — anything else that doesn't modify src or test files
  * `revert`   — reverts a previous commit
* **scope** — optional. Lowercase, alphanumeric, may include hyphens, in
  parentheses (e.g. `feat(parser):`).
* **!** — optional. Append `!` after the type/scope to flag a breaking
  change (e.g. `feat!:` or `refactor(api)!:`).
* **subject** — required. Written in the imperative mood ("add", not "added"
  or "adds"), no trailing period. The entire header must be 72 characters
  or fewer.

### Body

* Optional.
* Separated from the header by **one blank line**.
* Wrapped to ~72 columns for readability.
* Explain *what* and *why*, not *how* — the diff already shows how.

### Footer

* Optional trailers in `Token: value` form, one per line, after a blank
  line following the body.
* Common trailers: `Co-Authored-By:`, `Signed-off-by:`, `Refs:`, `Fixes:`,
  `BREAKING CHANGE:`.

## Examples

### Valid

```
feat(auth): add refresh token rotation
```

```
fix: handle empty payload from upstream

The decoder previously panicked on a zero-length body because it
assumed at least one length-prefixed frame.

Fixes: #482
```

```
refactor(api)!: drop deprecated /v1 endpoints

BREAKING CHANGE: callers must migrate to /v2 before upgrading.
```

```
docs: document the install-hooks script
```

### Rejected

```
Added a thing
```
> Missing type prefix.

```
feat: this subject is way too long and definitely goes past the seventy-two character limit
```
> Header exceeds 72 characters.

```
wip: try something
```
> `wip` is not a recognized type.

```
feat: add a thing
body line with no blank line above
```
> Missing blank line between header and body.

## Bypassing (don't, but if you must)

The local hook is opt-in (`scripts/install-hooks.sh`). The CI check is
not — every PR commit must pass. If a commit truly must skip the check
(e.g. an emergency revert), open a follow-up PR to clean up history.
