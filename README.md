# commit-normalize

Portable commit message normalizer and `commit-msg` git hook. Enforces a Conventional Commits-style format with zero dependencies beyond POSIX shell and `awk`.

## Layout

```
scripts/normalize-commit-msg.sh   # the normalizer
.githooks/commit-msg              # git hook wrapper
docs/commit-style.md              # format spec + examples
tests/test-normalize-commit-msg.sh # fixture-based test harness
```

## Commit Messages

All commits must follow the format documented in [docs/commit-style.md](docs/commit-style.md):

```
<type>(<optional-scope>): <subject>

<optional body wrapped at 72 cols>

<optional footers>
```

Enable the hook in your local clone:

```sh
git config core.hooksPath .githooks
```

The hook auto-fixes case, whitespace, trailing punctuation, and over-long subjects; it rejects messages it can't repair (e.g., missing or unknown type).

## Tests

```sh
bash tests/test-normalize-commit-msg.sh
```

The harness runs each fixture in `tests/fixtures/` through the normalizer and diffs against the expected output. Validation-failure cases live in `tests/fixtures/*.fail.in` with no `.out` counterpart.
