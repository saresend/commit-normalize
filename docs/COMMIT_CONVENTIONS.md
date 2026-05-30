# Commit Message Conventions

This repository follows the [Conventional Commits](https://www.conventionalcommits.org/) 1.0 standard. A `commit-msg` hook normalizes formatting and rejects messages that don't match.

## Format

```
<type>(<scope>)?: <subject>

<body>

<trailers>
```

- **Subject line:** imperative mood, no trailing period, 50 chars or fewer (warn at >50).
- **Blank line** between subject and body.
- **Body lines** wrapped at 72 columns. Explain *why*, not *what*.
- **Trailers** (`Key: value`) at the end, separated from the body by a blank line.

## Allowed Types

| Type       | Use for                                                  |
| ---------- | -------------------------------------------------------- |
| `feat`     | A new feature                                            |
| `fix`      | A bug fix                                                |
| `docs`     | Documentation-only changes                               |
| `style`    | Formatting, whitespace, missing semicolons, etc.         |
| `refactor` | Code change that neither fixes a bug nor adds a feature  |
| `perf`     | Performance improvement                                  |
| `test`     | Adding or fixing tests                                   |
| `build`    | Build system or dependency changes                       |
| `ci`       | CI configuration changes                                 |
| `chore`    | Routine maintenance with no production code impact       |
| `revert`   | Revert of a previous commit                              |

Use `!` after the type/scope to indicate a breaking change: `feat(api)!: drop v1 endpoints`.

## Required Nightshift Trailers

Every commit made by a Nightshift agent must include:

```
Nightshift-Task: <task-id>
Nightshift-Ref:  <task-or-repo-url>
```

These let us trace a commit back to the task that produced it.

## Examples

### Good

```
feat(parser): support nested groups

The previous tokenizer treated every '(' as the start of a top-level
group, so deeply nested patterns failed silently. Rewrite the loop
to track depth explicitly.

Nightshift-Task: parser-nesting
Nightshift-Ref:  https://github.com/marcus/nightshift
```

```
fix: handle empty stdin

Nightshift-Task: stdin-empty
Nightshift-Ref:  https://github.com/marcus/nightshift
```

### Bad

| Subject                              | Why                                  |
| ------------------------------------ | ------------------------------------ |
| `Added thing.`                       | Missing type; trailing period        |
| `feat: added new endpoint`           | Not imperative ("add" not "added")   |
| `update`                             | No type, no real subject             |
| `feat(api): support a brand new ...` | >50 chars (warn-only, but avoid it)  |

## Enabling the Hook

Once per clone:

```sh
git config core.hooksPath .githooks
```

After that, `git commit` will run `scripts/normalize-commit-msg.sh` (which fixes up formatting in place) and then `scripts/validate-commit-msg.sh` (which rejects messages that don't fit the format).

To bypass for a one-off commit (avoid this in PR commits): `git commit --no-verify`.
