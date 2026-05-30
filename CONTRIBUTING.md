# Contributing

## Commit messages

All commits follow [Conventional Commits](https://www.conventionalcommits.org/), enforced by a `commit-msg` hook. Read [`docs/COMMIT_CONVENTIONS.md`](docs/COMMIT_CONVENTIONS.md) for the full spec, allowed types, examples, and the required `Nightshift-Task` / `Nightshift-Ref` trailers.

To enable the hook in your clone:

```sh
git config core.hooksPath .githooks
```

The hook normalizes formatting (subject capitalization, trailing-period removal, body wrapping) and then validates the `type(scope): subject` shape. If validation fails, `git commit` is aborted with a message explaining why.
