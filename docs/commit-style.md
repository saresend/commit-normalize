# Commit message style

We use [Conventional Commits](https://www.conventionalcommits.org/) for commit
subject lines. The shape is:

```
<type>(<scope>)?!?: <subject>

<optional body>

<optional trailers>
```

A repo-local `commit-msg` hook normalizes and validates messages before they
land. It is opt-in — see [Installing the hook](#installing-the-hook).

## Allowed types

| type       | use for                                                |
|------------|--------------------------------------------------------|
| `feat`     | a new user-facing feature                              |
| `fix`      | a bug fix                                              |
| `docs`     | docs-only changes                                      |
| `style`    | formatting, whitespace, missing semicolons (no logic)  |
| `refactor` | code change that neither fixes a bug nor adds a feature|
| `perf`     | performance improvement                                |
| `test`     | add or fix tests                                       |
| `build`    | build system, packaging, dependencies                  |
| `ci`       | CI configuration                                       |
| `chore`    | maintenance that doesn't touch source or tests         |
| `revert`   | revert a previous commit                               |

A type outside this list is rejected.

## Subject rules

- Type is lowercase.
- Scope is optional, written in parentheses: `feat(parser): ...`.
- Use `!` after the type/scope to mark a breaking change: `feat(api)!: ...`.
- Subject text starts lowercase and has no trailing period.
- Soft limit is 72 characters — the hook warns past that but does not reject.

## Required trailers

Every commit produced as part of a Nightshift task must include:

```
Nightshift-Task: <task-id>
Nightshift-Ref: <task-url>
```

Trailers go in a block at the bottom of the message, separated from the body
by one blank line. The hook preserves anything below the subject line, so
trailers pass through unchanged.

## Examples

Valid:

```
feat(parser): support negative numbers

Nightshift-Task: parser-negatives
Nightshift-Ref: https://github.com/marcus/nightshift
```

```
fix: handle empty input

The previous path crashed on a zero-length buffer; now we early-return.

Nightshift-Task: parser-empty-input
Nightshift-Ref: https://github.com/marcus/nightshift
```

Rejected:

```
Update README              # missing type
wip: tweak thing           # 'wip' is not in the allowlist
Feat: add feature          # type must be lowercase
feat add feature           # missing colon
feat:                      # empty subject
```

Normalized (these go in unchanged-looking, get rewritten on disk):

```
feat: Add commit normalizer hook.   →   feat: add commit normalizer hook
fix(api): Return early    .         →   fix(api): return early
```

## Installing the hook

From the repo root:

```sh
git config core.hooksPath .githooks
```

That points git at the checked-in `.githooks/` directory, which delegates to
`scripts/normalize-commit-msg.sh`. Unset with `git config --unset core.hooksPath`.

You can also run the normalizer directly on any file:

```sh
scripts/normalize-commit-msg.sh path/to/COMMIT_EDITMSG
```
