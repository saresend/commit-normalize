# Contributing

Thanks for working on this project. A few conventions to keep things tidy.

## Commit messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org/).
The short version:

```
<type>(<scope>)?!?: <subject up to 72 chars>
```

Allowed types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`,
`build`, `ci`, `chore`, `revert`. Full spec and examples in
[`docs/COMMITS.md`](docs/COMMITS.md).

To enable the local `commit-msg` hook (recommended):

```
./scripts/install-hooks.sh
```

The same validation runs in CI, so non-conforming subjects will fail the
PR build even without the local hook.
