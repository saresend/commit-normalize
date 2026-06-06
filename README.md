# commit-normalize

A tiny, opt-in `commit-msg` hook that standardizes commit messages to a
Conventional Commits style. No language runtime, no `node_modules`, no
`pre-commit` install — just shell.

## Install

From a fresh clone:

```sh
scripts/install-hooks.sh
```

That sets `core.hooksPath=.githooks` for this clone only. Uninstall with
`git config --unset core.hooksPath`.

## Commit message format

```
<type>(<optional scope>): <Subject>

<optional body>
```

* `<type>` is one of `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`.
* Subject is capitalized, has no trailing period, and the first line is
  **<= 72 characters**.
* A blank line separates subject and body.

Full rules and examples: [docs/commit-style.md](docs/commit-style.md).

## Tests

```sh
scripts/test-normalize-commit-msg.sh
```
