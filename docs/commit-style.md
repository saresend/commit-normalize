# Commit message style

This repo follows [Conventional Commits](https://www.conventionalcommits.org/).
A local `commit-msg` hook (`scripts/normalize-commit-msg.sh`) normalizes and
validates each message. Install it with:

```
./scripts/install-commit-hook.sh
```

## Format

```
<type>(<scope>)?!?: <summary>

<optional body, wrapped at 72 chars>

<optional trailers, e.g. Refs: #123>
```

## Subject rules

- Must start with a recognized **type** (see below), optionally followed by a
  parenthesized **scope** and an optional `!` to mark a breaking change.
- Then a colon, a space, and a **summary**.
- The summary's first character is capitalized automatically by the hook.
- A trailing period is removed automatically.
- Maximum length: **72 characters**.

### Allowed types

| Type       | When to use                                     |
| ---------- | ----------------------------------------------- |
| `feat`     | New user-visible feature                        |
| `fix`      | Bug fix                                         |
| `docs`     | Documentation only                              |
| `style`    | Formatting, whitespace, no logic change         |
| `refactor` | Code change that neither fixes nor adds feature |
| `perf`     | Performance improvement                         |
| `test`     | Add or fix tests                                |
| `build`    | Build system or external dependency change      |
| `ci`       | CI configuration change                         |
| `chore`    | Anything else (tooling, housekeeping)           |
| `revert`   | Revert of a previous commit                     |

### Scope syntax

Scope is optional. When present, it goes in parentheses immediately after
the type. Allowed characters: letters, digits, `.`, `_`, `/`, `-`.

```
feat(api): Add /healthz endpoint
fix(parser/lexer): Handle empty input
```

## Body rules

- Separated from the subject by exactly one blank line (the hook normalizes
  this for you).
- Hard-wrapped at 72 characters. Lines containing a URL and `Key: value`
  trailer lines are exempt from wrapping.
- Runs of blank lines are collapsed to a single blank line.

## Breaking changes

Either append `!` after the type/scope, or use a `BREAKING CHANGE:` footer
(or both):

```
feat(api)!: Drop deprecated /v1 routes

BREAKING CHANGE: callers must migrate to /v2 before this release.
```

## Examples

Good:

```
feat(auth): Add OAuth device-code flow

The flow is gated behind the AUTH_DEVICE_CODE env var so we can ship it
dark and enable it per-tenant after QA signs off.

Refs: #482
```

Rejected (and why):

```
added new login page.
^ no type, lowercase, trailing period; rejected.

feat: this subject line is far too long and definitely exceeds the maximum
^ over 72 characters; rejected.
```
