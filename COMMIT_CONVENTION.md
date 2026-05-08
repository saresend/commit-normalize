# Commit message convention

This repo uses a Conventional Commits-style format. The `commit-msg` hook
normalizes obvious issues (extra whitespace, casing, trailing periods) and
rejects messages that still don't match the convention.

## Format

```
<type>(<scope>): <subject>

<optional body, wrapped to ~72 chars>

<optional footer / trailers>
```

- **type** — one of: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
  `test`, `build`, `ci`, `chore`, `revert`.
- **scope** — optional. Lowercase letters, digits, `.`, `_`, `/`, `-`.
- **subject** — imperative mood, lowercase first letter, no trailing period,
  max 72 chars *including* the `<type>(<scope>): ` prefix.
- **body** — optional. Separated from the subject by a blank line.
- **footer** — optional. `Key: value` trailers (e.g. `Refs: #123`,
  `Co-Authored-By: ...`).

## Examples

Good:

```
feat(parser): support multi-line input
fix(api): return 404 when account is missing
docs: add quickstart to README
chore(deps): bump tokio to 1.40
```

Bad (and what the normalizer / hook does):

| input                                  | result                                              |
| -------------------------------------- | --------------------------------------------------- |
| `Feat: Add Thing.`                     | normalized to `feat: Add Thing`                     |
| `  fix(API):  fix bug   `              | normalized to `fix(api): fix bug`                   |
| `update stuff`                         | rejected — no `<type>:` prefix                      |
| `feat: ` + 80-char subject             | normalized: truncated at the last word boundary     |
| `feat: do thing\nbody starts here`     | rejected — missing blank line between subject/body  |

The normalizer is intentionally cautious: it cleans noise but won't invent a
type. If you forget the prefix, the hook fails and points you here.

## Installation

Hooks are opt-in. From anywhere inside the repo:

```
./scripts/install-hooks.sh
```

That sets `core.hooksPath` to `.githooks/` for this clone only — it never
touches your global git config and doesn't require any external tooling.

To uninstall, run `git config --unset core.hooksPath`.

## Testing

Run the fixture-based harness:

```
./scripts/test-normalizer.sh
```

It feeds messy inputs through `normalize-commit-msg.sh` and diffs against
expected outputs. Add new fixtures under `scripts/fixtures/` as
`<name>.in` / `<name>.out` pairs.
