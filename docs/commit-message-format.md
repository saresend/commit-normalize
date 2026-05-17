# Commit Message Format

This repository uses a lightweight, standard commit message format enforced
locally via a `commit-msg` git hook. The hook auto-normalizes messages where
it can and warns on style issues that require author judgment.

## Layout

```
<subject>            ← required, imperative mood, ≤50 chars
                     ← blank line
<body>               ← optional, wrapped at 72 chars
                     ← blank line
<Trailer-Key>: <value>
```

## Rules

1. **Subject line**
   - Use the imperative mood ("Add", "Fix", "Refactor"), not past tense.
   - First letter is capitalized.
   - No trailing period.
   - Soft limit of 50 characters; the hook warns past that but does not block.
2. **Blank line** between subject and body, and between body and trailers.
3. **Body** (optional)
   - Wrap at 72 columns; the hook reflows paragraphs automatically.
   - Explain *why* the change is being made, not just *what*. The diff already
     shows the *what*.
4. **Trailers** (optional)
   - Standard `Key: value` form, one per line, at the end of the message.
   - Lines matching this pattern are preserved verbatim by the normalizer.
   - Examples: `Co-Authored-By:`, `Signed-off-by:`, `Nightshift-Task:`.

## Example

```
Add commit message normalizer hook and docs

Introduce a commit-msg hook that capitalizes the subject, strips a
trailing period, and reflows the body to 72 columns. Pair it with an
installer, a format spec, a template, and a small test harness.

Nightshift-Task: commit-normalize
Nightshift-Ref: https://github.com/marcus/nightshift
```

## Installing the hook

```sh
./scripts/install-commit-hook.sh
```

This symlinks `scripts/normalize-commit-msg.sh` to `.git/hooks/commit-msg`.
Updates to the script take effect on the next commit — no reinstall needed.

## Using the template

```sh
git config commit.template .gitmessage
```

Your next `git commit` (without `-m`) will open an editor pre-filled with the
template skeleton.
