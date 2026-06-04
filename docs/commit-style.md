# Commit message style

This repository uses a standardized commit message format. The normalizer at
`scripts/normalize-commit-msg.sh` rewrites incoming commit messages so they
conform — you can opt in by pointing git at the `.githooks` directory.

## Enabling the hook

From the repo root:

```sh
git config core.hooksPath .githooks
```

This is per-clone and reversible (`git config --unset core.hooksPath`). It does
not affect other contributors.

## Format

```
<type>(<optional scope>)<optional !>: <subject>

<body>

<trailers>
```

* **Type** — one of: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`,
  `build`, `ci`, `perf`, `style`, `revert`.
* **Scope** — short noun in parens, optional (`feat(api): …`).
* **`!`** — appended to type/scope to flag a breaking change.
* **Subject** — short imperative description. The normalizer:
  * trims to 72 characters,
  * capitalizes the first letter of the description (the type prefix stays
    lowercase),
  * strips trailing periods.
* **Body** — optional. Separated from the subject by one blank line. Paragraphs
  are wrapped at 72 columns. Lines that begin with four spaces or a tab are
  treated as code and preserved verbatim.
* **Trailers** — `Token-Name: value` lines at the end of the message are
  preserved exactly (e.g. `Co-Authored-By:`, `Signed-off-by:`,
  `Nightshift-Task:`, `Nightshift-Ref:`).

## Examples

A compliant message:

```
feat(api): Add pagination to listing endpoints

Adds `?page=` and `?per_page=` query parameters. Default page size is
50; maximum is 200. Pagination metadata is returned in the `Link`
header.

Co-Authored-By: Jane Doe <jane@example.com>
```

Given a non-compliant input:

```
feat(api): add pagination to listing endpoints.
Adds `?page=` and `?per_page=` query parameters. Default page size is 50; maximum is 200. Pagination metadata is returned in the `Link` header.
```

The normalizer produces:

```
feat(api): Add pagination to listing endpoints

Adds `?page=` and `?per_page=` query parameters. Default page size is
50; maximum is 200. Pagination metadata is returned in the `Link`
header.
```

It capitalizes the subject description, strips the trailing period,
inserts the missing blank line, and wraps the body at 72 columns. It
does not invent trailers or rewrite body prose beyond wrapping.

## Running tests

```sh
scripts/test-normalize.sh
```

Fixtures live in `scripts/testdata/` as `*.in` / `*.expected` pairs.
