# commit-normalize

A small, opt-in `commit-msg` git hook that standardizes commit messages to a
Conventional Commits style. Pure shell — no language runtime, no
`node_modules`, no `pre-commit` to install.

## Install

Per clone:

```sh
scripts/install-hooks.sh
```

That sets `core.hooksPath=.githooks` for this repository only. Uninstall with
`git config --unset core.hooksPath`.

## Commit message format

See [docs/commit-style.md](docs/commit-style.md) for the full rules. In short:

```
<type>(<optional scope>)!?: <subject>

<optional body, wrapped at 72 cols>

<optional trailers, e.g. Co-Authored-By: ...>
```

* `type` is one of: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`.
* Subject is lowercase, has no trailing period, and the entire first line is
  **<= 72 characters**.
* A blank line separates subject and body.
* Body paragraphs are wrapped at 72 columns by the hook.
* A trailer block at the end (lines like `Co-Authored-By: ...`,
  `Nightshift-Task: ...`) is preserved verbatim.

## Tests

```sh
tests/normalize-commit-msg.sh
```
