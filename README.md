# commit-normalize

A small Python utility that rewrites a commit message into a consistent
[Conventional Commits]-style format. It can run as a standalone CLI or as
a git `commit-msg` hook so every commit you author lands in the same
shape.

[Conventional Commits]: https://www.conventionalcommits.org/

## What it normalizes

Given any commit message, `commit-normalize` produces output where:

- The subject begins with one of the canonical types: `feat`, `fix`,
  `docs`, `style`, `refactor`, `test`, `chore`, `ci`, `perf`, `build`.
- Common synonyms (`feature`, `bugfix`, `hotfix`, `doc`, `tests`, …) are
  rewritten to their canonical type. Anything unrecognized falls back to
  `chore`.
- An optional scope is preserved as `type(scope): description`.
- The description starts with a lowercase letter, has no trailing period,
  and is truncated to fit within 72 characters.
- Body paragraphs are word-wrapped at 72 columns, with bullet lines
  (`- ` or `* `) kept intact and re-indented on continuation.
- A blank line is inserted between the subject and body if missing.
- Git trailers at the end of the message (e.g. `Signed-off-by:`,
  `Co-Authored-By:`) are detected and preserved verbatim.

## Requirements

- Python 3.9 or newer (uses PEP 585 generic type hints).
- No third-party runtime dependencies.

## Installation

Clone the repo and either run the script directly or symlink it where
you need it:

```bash
git clone https://github.com/saresend/commit-normalize.git
cd commit-normalize
chmod +x commit_normalize.py
```

## Usage

### Command line

Pass a message as a positional argument:

```bash
python commit_normalize.py "Feature: Add user login."
# -> feat: add user login
```

Or normalize a file in place — convenient for scripting:

```bash
python commit_normalize.py --file COMMIT_EDITMSG --in-place
```

Without `--in-place`, the normalized message is written to stdout and
the input file is left untouched.

### As a git `commit-msg` hook

Point git's `commit-msg` hook at the script. Git invokes the hook with
the path to the commit message file as the first argument:

```bash
ln -s "$(pwd)/commit_normalize.py" .git/hooks/commit-msg
chmod +x .git/hooks/commit-msg
```

Then add a small wrapper at `.git/hooks/commit-msg` (or replace the
symlink with one) that forwards the file:

```bash
#!/usr/bin/env bash
exec python /path/to/commit_normalize.py --file "$1" --in-place
```

After this, every `git commit` rewrites the message before the commit is
finalized.

## Programmatic use

The `normalize` function can be imported directly:

```python
from commit_normalize import normalize

print(normalize("BUGFIX: Crash on Startup."))
# fix: crash on startup
```

`normalize` returns the rewritten string and raises `ValueError` if the
message is empty or whitespace-only.

## Examples

| Input                                    | Output                          |
| ---------------------------------------- | ------------------------------- |
| `Feature: Add user login.`               | `feat: add user login`          |
| `bugfix: Resolve crash on startup`       | `fix: resolve crash on startup` |
| `fix(auth): Token refresh.`              | `fix(auth): token refresh`      |
| `Updated the readme`                     | `chore: updated the readme`     |
| `feat!: breaking change`                 | `feat: breaking change`         |

## Development

Tests live alongside the source and use `pytest`:

```bash
pip install pytest
pytest
```

The test suite covers subject normalization, body wrapping, trailer
preservation, and edge cases such as empty input.

## License

No license has been declared yet; treat this repository as
all-rights-reserved until one is added.
