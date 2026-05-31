# Commit message style

This repository standardizes commit messages on a small subset of
[Conventional Commits](https://www.conventionalcommits.org/). The
`commit-msg` hook in `.githooks/` enforces the rules and applies a few
tidying transformations automatically.

## Format

```
<type>(<optional scope>)<optional !>: <subject>

<optional body>

<optional trailers, e.g. Co-Authored-By: ...>
```

* **type** — one of: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`
* **scope** — optional, lowercase, in parentheses (e.g. `feat(api):`)
* **!** — optional, marks a breaking change (e.g. `feat!: drop legacy auth`)
* **subject** — short imperative summary, **<= 72 characters**, no trailing
  period
* **body** — optional, separated from the subject by exactly one blank
  line, used to explain the *why*
* **trailers** — optional `Key: value` lines at the end, preserved verbatim

## What the normalizer does

When the hook runs it will:

* Drop comment lines (`#`) and anything below the git scissors marker.
* Strip trailing whitespace from every line.
* Collapse runs of blank lines so there is at most one blank between
  content lines, and enforce exactly one blank line between the subject
  and body.
* Strip a single trailing period from the subject (`fix: handle X.` →
  `fix: handle X`).
* Preserve git trailers (`Key: value` at the end) untouched.

If the subject is missing, doesn't start with an allowed type, or
exceeds 72 characters, the commit is rejected with a diagnostic.

## Examples

Good:

```
feat(api): add pagination to /users endpoint
```

```
fix(parser): handle empty input without panicking

The recursive descent path assumed at least one token. Return a typed
error instead so callers can surface a useful message.
```

```
chore: bump CI runner image to ubuntu-24.04

Co-Authored-By: Some One <some.one@example.com>
```

Bad:

```
Update stuff.                            # no type prefix; ends with period
fixed the bug                            # no type prefix; past tense
feat: add a very long subject line that goes well past the 72 character
                                         # over 72 chars
random(notatype): something              # "random" is not an allowed type
```

## Enabling the hook locally

The hook lives under `.githooks/`, not `.git/hooks/`, so it ships with the
repo. Each contributor opts in once:

```sh
git config core.hooksPath .githooks
```

That's it. Subsequent `git commit` invocations will run
`.githooks/commit-msg`, which delegates to
`scripts/normalize-commit-msg.sh`.

To disable temporarily, unset the config (`git config --unset
core.hooksPath`) or commit with `--no-verify`.
