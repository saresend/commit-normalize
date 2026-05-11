# Commit message style

This repo standardizes commit messages with a small POSIX shell script wired
in as a `commit-msg` hook. The goal is a consistent, readable history that
plays well with changelog tooling and `git log --oneline`.

## Format

```
<type>[(<scope>)][!]: <Subject>

<optional body, wrapped at ~72 cols>

<optional git trailers>
```

- **type** — one of `feat`, `fix`, `chore`, `docs`, `refactor`, `test`,
  `perf`, `build`, `ci`, `style`, `revert`.
- **scope** — optional, parenthesized identifier (e.g. `feat(api):`).
- **!** — optional breaking-change marker (e.g. `feat!:`).
- **Subject** — capitalized, no trailing period, ≤ 72 characters.
- **Body** — optional. Separated from the subject by exactly one blank line.
- **Trailers** — standard git trailers (`Signed-off-by`, `Co-Authored-By`,
  `Nightshift-Task`, `Nightshift-Ref`, …) at the end of the message.

## Rules the hook enforces

| Rule                                               | Behavior                          |
| -------------------------------------------------- | --------------------------------- |
| Missing Conventional Commits prefix                | Prepends `chore: `                |
| Lowercase first letter in subject description      | Capitalizes it                    |
| Trailing period on subject                         | Removes it                        |
| Trailing whitespace on any line                    | Strips it                         |
| Missing blank line between subject and body        | Inserts one                       |
| Subject longer than 72 characters                  | Warns on stderr (does not fail)   |
| Body and trailers                                  | Preserved as-is                   |

The hook is idempotent: running it on an already-normalized message is a
no-op.

## Examples

### Good

```
feat(api): Add /login endpoint

Adds a basic email/password login endpoint that returns a JWT.

Signed-off-by: Alice <alice@example.com>
```

```
fix: Handle null user in session middleware
```

```
feat!: Drop legacy v1 auth flow
```

### Bad (and what the hook does to fix them)

```
add login form
```
→ `chore: Add login form` (prefix added, first letter capitalized)

```
feat: add login form.
```
→ `feat: Add login form` (capitalized, period stripped)

```
fix: handle null input
body line without blank
```
→
```
fix: Handle null input

body line without blank
```
(blank line inserted between subject and body)

## Installing the hook

The hook is opt-in per clone. From the repo root:

```sh
git config core.hooksPath .githooks
```

That's it — the next `git commit` will normalize the message in place.

To turn it off:

```sh
git config --unset core.hooksPath
```

## Running the tests

```sh
./tests/test-normalize-commit-msg.sh
```

The script prints `PASS`/`FAIL` per case and exits non-zero if anything
regresses.
