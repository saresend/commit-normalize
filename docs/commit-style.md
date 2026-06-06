# Commit message style

This repository uses a small, opt-in `commit-msg` hook to keep commit messages
uniform. The rules below are enforced by `scripts/normalize-commit-msg.sh`.

## Format

```
<type>(<optional scope>): <Subject>

<optional body, wrapped to ~72 cols>

<optional trailers>
```

* **type** — one of `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`.
* **scope** — optional, in parentheses (e.g. `feat(parser):`).
* **subject** — the rest of the first line. Starts with a capital letter, has
  no trailing period, and the entire first line is **<= 72 characters**.
* A **blank line** separates the subject from the body.

## What the hook does for you

When you run `git commit`, the hook will:

1. Strip trailing whitespace from every line.
2. Capitalize the first letter of the subject.
3. Remove a trailing period from the subject.
4. Insert a blank line between subject and body if you forgot one.

If the message is structurally wrong (no type prefix, subject too long, empty
subject), the hook **rejects** the commit and tells you what to fix.

## Examples

### Valid

```
feat(auth): Add refresh token rotation

Rotate refresh tokens on every use so a leaked token only buys an
attacker a single request window.
```

```
fix: Handle empty payload from upstream
```

```
docs(readme): Document the install-hooks script
```

### Rejected

```
Added a thing                 # no type prefix
```

```
feat: add a thing             # auto-fixed to "Add a thing"
```

```
feat: This subject is way too long and will trip the 72-character limit on the first line
                              # rejected: subject > 72 chars
```

## Installing the hook

The hook is opt-in per clone. Run once:

```sh
scripts/install-hooks.sh
```

That sets `core.hooksPath` to `.githooks/` so every `git commit` in this clone
runs the normalizer. To disable:

```sh
git config --unset core.hooksPath
```

## Running the tests

```sh
scripts/test-normalize-commit-msg.sh
```

The test script feeds a series of valid and invalid sample messages through
the normalizer and checks the exit codes and rewritten output.
