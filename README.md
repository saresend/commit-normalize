# commit-normalize

A tiny, opt-in `commit-msg` hook plus a CI check that standardize commit
messages to the [Conventional Commits](https://www.conventionalcommits.org/)
format. No language runtime, no `node_modules`, no `pre-commit` install —
just shell.

## Commit message format

```
<type>(<optional scope>)<optional !>: <subject>

<optional body>

<optional footer trailers>
```

`<type>` is one of `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
`test`, `build`, `ci`, `chore`, `revert`. The header is at most 72
characters, written in the imperative mood, with no trailing period.

Full rules and examples: [docs/COMMIT_CONVENTIONS.md](docs/COMMIT_CONVENTIONS.md).

## Install the local hook

From a fresh clone, run once:

```sh
scripts/install-hooks.sh
```

That sets `core.hooksPath=scripts/hooks` for this clone only, so every
`git commit` runs the validator. Disable with:

```sh
git config --unset core.hooksPath
```

## CI enforcement

`.github/workflows/commit-lint.yml` runs the same validation on every
pull request, so the rule holds even for contributors who haven't
installed the local hook.
