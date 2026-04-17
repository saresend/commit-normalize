"""Tests for commit_normalize."""

import pytest

from commit_normalize import normalize


class TestSubjectNormalization:
    def test_already_valid(self):
        result = normalize("feat: add user login")
        assert result.startswith("feat: add user login\n")

    def test_uppercase_type(self):
        result = normalize("FEAT: Add user login")
        assert result.startswith("feat: add user login\n")

    def test_type_alias(self):
        result = normalize("feature: add user login")
        assert result.startswith("feat: add user login\n")

    def test_bugfix_alias(self):
        result = normalize("bugfix: resolve crash on startup")
        assert result.startswith("fix: resolve crash on startup\n")

    def test_unknown_type_becomes_chore(self):
        result = normalize("update something")
        assert result.startswith("chore: update something\n")

    def test_scope_preserved(self):
        result = normalize("fix(auth): token refresh")
        assert result.startswith("fix(auth): token refresh\n")

    def test_trailing_period_removed(self):
        result = normalize("fix: remove trailing period.")
        assert result.startswith("fix: remove trailing period\n")

    def test_subject_lowercase(self):
        result = normalize("fix: Capitalize first word")
        assert result.startswith("fix: capitalize first word\n")

    def test_long_subject_truncated(self):
        long_desc = "a" * 100
        result = normalize(f"feat: {long_desc}")
        subject = result.splitlines()[0]
        assert len(subject) <= 72

    def test_exclamation_breaking_change(self):
        result = normalize("feat!: breaking change")
        assert result.startswith("feat: breaking change\n")


class TestBodyNormalization:
    def test_body_separated_by_blank_line(self):
        msg = "feat: subject\n\nThis is the body."
        result = normalize(msg)
        lines = result.splitlines()
        assert lines[0] == "feat: subject"
        assert lines[1] == ""
        assert lines[2] == "This is the body."

    def test_missing_blank_line_added(self):
        msg = "feat: subject\nThis is the body."
        result = normalize(msg)
        lines = result.splitlines()
        assert lines[0] == "feat: subject"
        assert lines[1] == ""
        assert "This is the body." in result

    def test_body_wraps_long_lines(self):
        long_line = "word " * 30
        msg = f"feat: subject\n\n{long_line}"
        result = normalize(msg)
        for line in result.splitlines():
            assert len(line) <= 72

    def test_list_items_preserved(self):
        msg = "feat: subject\n\n- item one\n- item two"
        result = normalize(msg)
        assert "- item one" in result
        assert "- item two" in result


class TestTrailers:
    def test_trailers_preserved(self):
        msg = "feat: subject\n\nBody text.\n\nSigned-off-by: Alice <alice@example.com>"
        result = normalize(msg)
        assert "Signed-off-by: Alice <alice@example.com>" in result

    def test_multiple_trailers(self):
        msg = (
            "feat: subject\n\nBody.\n\n"
            "Signed-off-by: Alice <a@b.com>\n"
            "Co-Authored-By: Bob <b@b.com>"
        )
        result = normalize(msg)
        assert "Signed-off-by: Alice <a@b.com>" in result
        assert "Co-Authored-By: Bob <b@b.com>" in result


class TestEdgeCases:
    def test_empty_message_raises(self):
        with pytest.raises(ValueError, match="empty"):
            normalize("")

    def test_whitespace_only_raises(self):
        with pytest.raises(ValueError, match="empty"):
            normalize("   \n\n  ")

    def test_subject_only(self):
        result = normalize("fix: simple fix")
        assert result == "fix: simple fix\n"

    def test_plain_message_no_type(self):
        result = normalize("Updated the readme")
        assert result.startswith("chore: updated the readme\n")
