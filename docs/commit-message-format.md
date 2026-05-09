# Commit message format

This repository uses a single, lightweight commit message format. The
`commit-msg` hook normalizes minor issues automatically; everything else is
just convention.

## Layout

```
<Subject line, capitalized, imperative mood, <= 72 chars, no period>

<Optional body. Wrap at 72 columns. Use blank lines to separate
paragraphs. Explain *why* the change was made, not just what.>

<Optional trailers>
Trailer-Name: value
Co-Authored-By: Name <email@example.com>
```

## Subject

- Imperative mood: "Add feature" not "Added feature" or "Adds feature".
- Capitalize the first letter.
- No trailing period.
- Soft limit 50 chars, hard limit 72. The normalizer truncates anything
  longer at the previous word boundary, so favor a tight first sentence.

Examples:

```
Add commit message normalizer hook
Fix off-by-one in pagination cursor
Document opt-in workflow for git hooks
```

## Body

- Separated from the subject by exactly one blank line.
- Wrapped at 72 columns. The normalizer reflows long lines automatically.
- Multiple consecutive blank lines collapse to a single blank line.
- Use the body for the *why* and the *trade-offs*; the diff already shows
  the *what*.

## Trailers

- A trailer is a `Token: value` line where `Token` matches
  `[A-Za-z][A-Za-z0-9-]*`.
- The trailer block is the final paragraph, separated from the body by a
  blank line. Every line in that paragraph must be a trailer.
- Trailers pass through verbatim — no wrapping, no case changes.

Common trailers:

```
Co-Authored-By: Name <email@example.com>
Refs: #1234
Reviewed-By: Reviewer <reviewer@example.com>
```

## Enabling the hook

Hooks are opt-in to avoid surprising contributors who already have their own
commit workflow. Enable per-clone by pointing git at the in-repo hooks
directory:

```
git config core.hooksPath .githooks
```

Disable again with `git config --unset core.hooksPath`. The setting is
local to the clone and never touches global git config.

## Testing the normalizer

The fixture-driven harness lives in `tests/`:

```
./tests/test-normalize-commit-msg.sh
```

Each fixture is a pair of files — `<name>.in` (raw input) and `<name>.out`
(expected normalized output). Adding a regression test means dropping a new
pair into `tests/fixtures/`.
