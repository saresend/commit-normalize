# Commit message style

This repository uses a small, opt-in `commit-msg` hook to keep commit messages
consistent. The rules below are enforced by
`scripts/normalize-commit-msg.sh`.

## Format

```
<type>(<optional scope>)!?: <subject>

<optional body, wrapped at 72 cols>

<optional trailers>
```

* **type** — one of `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`.
* **scope** — optional, in parentheses (e.g. `feat(parser):`).
* **`!`** — optional breaking-change marker between scope and colon.
* **subject** — the rest of the first line. Lowercase, no trailing period,
  and the entire first line must be **<= 72 characters**.
* A **blank line** separates the subject from the body.
* **body** — optional. Paragraphs are wrapped at 72 columns by the hook.
* **trailers** — optional. A contiguous block of `Token: value` lines at the
  end of the message is preserved verbatim (handy for `Co-Authored-By`,
  `Signed-off-by`, `Nightshift-Task`, etc.).

## What the hook normalizes for you

When you run `git commit`, the hook will:

1. Strip trailing whitespace from every line.
2. Lower-case the type and scope.
3. Strip a trailing period from the subject.
4. Insert a blank line between subject and body if you forgot one.
5. Wrap body paragraphs at 72 columns.
6. Preserve a trailer block at the end of the message verbatim.

## What the hook rejects

The hook exits non-zero (cancelling the commit) when the message is
structurally invalid:

* No type prefix (`Added a thing` — missing `<type>:`).
* Unknown type (`wip: ...`).
* Empty subject (`feat: `).
* Subject longer than 72 chars after normalization.

## Examples

### Valid

```
feat(auth): add refresh token rotation

Rotate refresh tokens on every use so a leaked token only buys an
attacker a single request window.

Co-Authored-By: Alice <alice@example.com>
Nightshift-Task: commit-normalize
```

```
fix: handle empty payload from upstream
```

### Auto-fixed

```
Feat: Add a thing.       →  feat: add a thing
fix(Parser): wrap        →  fix(parser): wrap
```

### Rejected

```
Added a thing            # no type prefix
wip: try something       # unknown type
feat:                    # empty subject
```

## Installing the hook

The hook is opt-in per clone. Run once:

```sh
scripts/install-hooks.sh
```

That sets `core.hooksPath` to `.githooks/` so every `git commit` in this
clone runs the normalizer. To disable:

```sh
git config --unset core.hooksPath
```

## Running the tests

```sh
tests/normalize-commit-msg.sh
```

The test runner feeds a series of valid and invalid sample messages through
the normalizer and checks the exit codes and rewritten output.
