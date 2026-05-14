# Commit Message Style

This repo standardizes commit messages on a [Conventional Commits](https://www.conventionalcommits.org/) variant. The `commit-msg` hook (`.githooks/commit-msg`) auto-normalizes messages and rejects anything it can't fix.

## Format

```
<type>(<optional-scope>): <subject>

<optional body, wrapped at 72 columns>

<optional footers: Token: value>
```

Rules:

- **type** is required and lowercase. Allowed: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- **scope** is optional, in parentheses, lowercase, no spaces.
- A literal `!` after type/scope marks a breaking change: `feat(api)!: drop /v1 endpoints`.
- **subject** is required, imperative mood ("add", not "added" or "adds"), starts lowercase, no trailing period, ≤ 72 characters.
- **body** is optional, separated from subject by one blank line, wrapped at 72 columns.
- **footers** are optional trailers (`Token: value` or `Token #ref`), separated from the body by one blank line. Common trailers: `BREAKING CHANGE:`, `Refs:`, `Co-Authored-By:`, `Nightshift-Task:`, `Nightshift-Ref:`.

## Types

| Type       | Use for                                       |
| ---------- | --------------------------------------------- |
| `feat`     | new user-facing functionality                 |
| `fix`      | bug fix                                       |
| `docs`     | documentation only                            |
| `style`    | formatting, whitespace; no behavior change    |
| `refactor` | code change that neither fixes nor adds       |
| `perf`     | performance improvement                       |
| `test`     | add or fix tests                              |
| `build`    | build system, dependencies, packaging         |
| `ci`       | CI configuration and scripts                  |
| `chore`    | maintenance with no production code change    |
| `revert`   | revert a previous commit                      |

## Examples

Good:

```
feat(api): add pagination to list endpoint
```

```
fix(auth): handle expired refresh tokens

The previous flow tried to refresh against the old endpoint and
silently returned a 401 to the caller. Route refresh through the
new identity service and surface the error.

Refs: #482
```

```
chore(commit-msg): add commit message normalizer

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
```

Bad → what the normalizer does:

| Input                                  | After normalization                          |
| -------------------------------------- | -------------------------------------------- |
| `Feat: Add Login.`                     | `feat: Add Login` (then re-lowercases head)  |
| `FEAT(API): adds new endpoint!`        | `feat(API): adds new endpoint`               |
| `  fix:   trailing whitespace   `      | `fix: trailing whitespace`                   |
| Subject 90 chars long                  | truncated at word boundary ≤ 72 chars        |

If the subject does not start with a known type, the commit is **rejected** — the normalizer cannot infer intent.

## Enabling the hook

```
git config core.hooksPath .githooks
```

This is opt-in per clone. CI can enforce the same rules by running:

```
scripts/normalize-commit-msg.sh <path-to-message-file>
```

on each commit in a range.

## Running the normalizer manually

```
scripts/normalize-commit-msg.sh path/to/COMMIT_EDITMSG
```

The script rewrites the file in place and exits non-zero on validation failure.
