# commit-normalize

Repository-local tooling for keeping commit messages tidy: a normalizer
script, an opt-in `commit-msg` hook, and a fixture-based test suite.

## What it does

The normalizer rewrites a commit message file in place to match the standard
format described in [docs/commit-message-format.md](docs/commit-message-format.md):

- Capitalizes the subject and strips a trailing period.
- Ensures a blank line between subject and body.
- Wraps body paragraphs at 72 columns and collapses extra blank lines.
- Preserves the trailer block (`Key: value` lines) verbatim at the end.

It is intentionally conservative: it tidies obvious noise without inventing
content or rejecting messages.

## Layout

```
.githooks/commit-msg                # thin wrapper that calls the normalizer
scripts/normalize-commit-msg.sh     # POSIX shell normalizer
docs/commit-message-format.md       # format spec
tests/test-normalize-commit-msg.sh  # fixture-driven test harness
tests/fixtures/                     # *.in / *.out pairs
```

## Contributing

### Enable the commit-msg hook (opt-in)

Point git at this repo's hooks directory for the current clone only:

```
git config core.hooksPath .githooks
```

After that, every `git commit` runs the normalizer against your message
before the commit is finalized. The change is local — global hooks and
other clones are unaffected.

To turn it off again:

```
git config --unset core.hooksPath
```

### Run the tests

```
./tests/test-normalize-commit-msg.sh
```

The harness pipes each `tests/fixtures/*.in` through the normalizer and
diffs the result against the matching `*.out`. Add new fixtures to cover
new edge cases.
