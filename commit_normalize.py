#!/usr/bin/env python3
"""Commit message normalizer — standardizes commit message format.

Enforces a consistent format:
  - Type prefix (feat, fix, docs, style, refactor, test, chore, ci, perf, build)
  - Optional scope in parentheses
  - Subject line: lowercase start, no trailing period, max 72 chars
  - Blank line between subject and body
  - Body lines wrapped at 72 chars
  - Trailers preserved at the end

Usage:
  # As a standalone script
  python commit_normalize.py "my commit message"
  python commit_normalize.py --file COMMIT_EDITMSG

  # As a git hook (commit-msg)
  ln -s $(pwd)/commit_normalize.py .git/hooks/commit-msg
"""

import argparse
import re
import sys
import textwrap

VALID_TYPES = [
    "feat", "fix", "docs", "style", "refactor",
    "test", "chore", "ci", "perf", "build",
]

TYPE_ALIASES = {
    "feature": "feat",
    "bug": "fix",
    "bugfix": "fix",
    "hotfix": "fix",
    "doc": "docs",
    "testing": "test",
    "tests": "test",
    "refact": "refactor",
    "performance": "perf",
    "ci/cd": "ci",
}

SUBJECT_MAX_LEN = 72
BODY_WRAP = 72


def normalize(message: str) -> str:
    """Normalize a commit message to the standard format.

    Returns the normalized message string.
    Raises ValueError if the message cannot be normalized.
    """
    if not message or not message.strip():
        raise ValueError("Commit message must not be empty")

    lines = message.strip().splitlines()
    subject = lines[0].strip()
    rest = lines[1:] if len(lines) > 1 else []

    subject = _normalize_subject(subject)

    body_lines, trailers = _split_body_and_trailers(rest)
    body_lines = _normalize_body(body_lines)

    parts = [subject]
    if body_lines:
        parts.append("")
        parts.extend(body_lines)
    if trailers:
        parts.append("")
        parts.extend(trailers)

    return "\n".join(parts) + "\n"


def _normalize_subject(subject: str) -> str:
    """Normalize the subject line."""
    subject = subject.strip()

    # Try to extract existing type prefix
    type_match = re.match(
        r"^(\w+)(?:\(([^)]*)\))?[:\s!]+\s*(.*)", subject
    )

    if type_match:
        raw_type = type_match.group(1).lower()
        scope = type_match.group(2)
        desc = type_match.group(3)

        commit_type = TYPE_ALIASES.get(raw_type, raw_type)
        if commit_type not in VALID_TYPES:
            commit_type = "chore"
            desc = subject
    else:
        commit_type = "chore"
        desc = subject
        scope = None

    # Normalize description
    desc = desc.strip()
    desc = desc.rstrip(".")
    if desc:
        desc = desc[0].lower() + desc[1:]

    # Build subject
    if scope:
        prefix = f"{commit_type}({scope}): "
    else:
        prefix = f"{commit_type}: "

    # Truncate if needed
    max_desc = SUBJECT_MAX_LEN - len(prefix)
    if len(desc) > max_desc:
        desc = desc[: max_desc - 3] + "..."

    return prefix + desc


def _split_body_and_trailers(lines: list[str]) -> tuple[list[str], list[str]]:
    """Separate body lines from git trailers at the end."""
    trailer_pattern = re.compile(r"^[\w-]+:\s+.+$")

    trailers = []
    i = len(lines) - 1
    while i >= 0:
        line = lines[i].strip()
        if trailer_pattern.match(line):
            trailers.insert(0, line)
            i -= 1
        elif line == "" and trailers:
            i -= 1
            break
        else:
            break

    body = lines[: i + 1] if trailers else lines
    return body, trailers


def _normalize_body(lines: list[str]) -> list[str]:
    """Normalize body lines: strip leading blank lines, wrap text."""
    while lines and lines[0].strip() == "":
        lines = lines[1:]
    while lines and lines[-1].strip() == "":
        lines = lines[:-1]

    if not lines:
        return []

    result = []
    paragraph = []
    for line in lines:
        stripped = line.strip()
        if stripped == "":
            if paragraph:
                result.extend(
                    textwrap.fill(
                        " ".join(paragraph), width=BODY_WRAP
                    ).splitlines()
                )
                paragraph = []
            result.append("")
        elif stripped.startswith("- ") or stripped.startswith("* "):
            if paragraph:
                result.extend(
                    textwrap.fill(
                        " ".join(paragraph), width=BODY_WRAP
                    ).splitlines()
                )
                paragraph = []
            result.extend(
                textwrap.fill(
                    stripped, width=BODY_WRAP,
                    subsequent_indent="  "
                ).splitlines()
            )
        else:
            paragraph.append(stripped)

    if paragraph:
        result.extend(
            textwrap.fill(
                " ".join(paragraph), width=BODY_WRAP
            ).splitlines()
        )

    return result


def main():
    """Entry point for CLI use.

    Parses arguments and reads a commit message either from a positional
    argument or from a file (``--file``). Writes the normalized result to
    stdout, or back to the file when ``--in-place`` is set (the typical
    mode when invoked as a ``commit-msg`` git hook). Exits with status 1
    if the input cannot be normalized.
    """
    parser = argparse.ArgumentParser(
        description="Normalize commit messages to a standard format."
    )
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("message", nargs="?", help="Commit message string")
    group.add_argument(
        "--file", "-f", help="Path to commit message file (e.g. COMMIT_EDITMSG)"
    )
    parser.add_argument(
        "--in-place", "-i", action="store_true",
        help="Modify the file in place (for use as git hook)"
    )
    args = parser.parse_args()

    if args.file:
        with open(args.file) as f:
            message = f.read()
    else:
        message = args.message

    try:
        normalized = normalize(message)
    except ValueError as e:
        print(f"Error: {e}", file=sys.stderr)
        sys.exit(1)

    if args.file and args.in_place:
        with open(args.file, "w") as f:
            f.write(normalized)
    else:
        print(normalized, end="")


if __name__ == "__main__":
    main()
