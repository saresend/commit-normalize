# Commit message format

This repo uses [Conventional Commits](https://www.conventionalcommits.org/).
A `commit-msg` git hook checks each message locally; the same regex runs in
CI on every PR commit, so the standard holds even if the hook isn't
installed.

## Format

```
<type>(<scope>)?!?: <subject>

<optional body, wrapped at 72 chars>

<optional trailers, e.g. Refs: #123>
```

- **Subject line** is required and must be 72 characters or fewer.
- **Body** is optional. If present, separate it from the subject with a
  single blank line and wrap lines at 72 chars. URLs and `Key: value`
  trailers are exempt from wrapping.

## Allowed types

| Type       | When to use                                            |
| ---------- | ------------------------------------------------------ |
| `feat`     | New user-visible feature                               |
| `fix`      | Bug fix                                                |
| `docs`     | Documentation only                                     |
| `style`    | Formatting, whitespace, no logic change                |
| `refactor` | Code change that neither fixes a bug nor adds a feature|
| `perf`     | Performance improvement                                |
| `test`     | Adding or fixing tests                                 |
| `build`    | Build system, dependencies, packaging                  |
| `ci`       | CI configuration and scripts                           |
| `chore`    | Tooling, repo plumbing, anything else                  |
| `revert`   | Reverts a previous commit                              |

## Scope

Scope is optional. Use a short noun for the affected area: a package name,
a module, or a top-level directory. Lowercase, kebab-case.

```
feat(parser): support multi-line input
fix(api): return 404 when account is missing
docs(commits): document breaking-change marker
```

## Breaking changes

Append `!` after the type/scope to mark a breaking change. Explain what
broke in the body.

```
feat(api)!: drop legacy /v1 endpoints

Callers must migrate to /v2. See MIGRATION.md.
```

## Examples

Good:

```
feat(parser): support multi-line input
fix: handle empty config file
docs: add quickstart to README
chore(deps): bump tokio to 1.40
refactor(auth)!: remove deprecated token format
```

Bad:

```
Update stuff                        # no type prefix
feat: Added a thing.                # imperative mood, no trailing period
feat(parser):support multi-line     # missing space after colon
FIX: typo                           # type must be lowercase
```

## Installing the hook

```
./scripts/install-hooks.sh
```

This sets `core.hooksPath` to `.githooks/` for your local clone. Nothing
global is changed.

## CI

`.github/workflows/commit-lint.yml` runs the same regex on every commit in
a PR. A failure means the subject line doesn't match the format — fix it
with `git rebase -i` and force-push.
