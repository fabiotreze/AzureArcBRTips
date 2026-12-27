import tempfile
import unittest
from pathlib import Path

from sync_profile_catalog import EDITIONS, END, PUBLIC_ROOT, SEPARATOR, START, render_catalogs


class ProfileCatalogTests(unittest.TestCase):
    def setUp(self):
        workspace = self.enterContext(tempfile.TemporaryDirectory())
        self.source = Path(workspace) / "source"
        self.profile = Path(workspace) / "profile"
        self.profile.mkdir()
        project = self.source / "workbooks/example"
        project.mkdir(parents=True)
        (project / "CHANGELOG.md").write_text("# Changelog\n\n## 1.0.0 — 2026-01-02\n", encoding="utf-8")
        for source, profile, guide, header in EDITIONS:
            (project / guide).write_text("# Example\n", encoding="utf-8")
            row = f"| ◇ [Example](workbooks/example/{guide}) | Scope | Note | 2026-01-01 | [2026-01-02](workbooks/example/CHANGELOG.md) |"
            (self.source / source).write_text(f"{START}\n\n{header}\n{SEPARATOR}\n{row}\n\n{END}\n",
                                              encoding="utf-8")
            old = f"Keep this intro\n\n{header}\n{SEPARATOR}\n{row}\n\nKeep this footer\n"
            (self.profile / profile).write_text(old.replace("2026-01-02", "2026-01-01"), encoding="utf-8")

    def test_legacy_adoption_only_changes_the_catalog_and_is_idempotent(self):
        result = render_catalogs(self.source, self.profile)
        for _, profile, guide, _ in EDITIONS:
            rendered = result[profile]
            self.assertTrue(rendered.startswith("Keep this intro\n\n" + START))
            self.assertTrue(rendered.endswith(END + "\n\nKeep this footer\n"))
            self.assertIn(f"[Example]({PUBLIC_ROOT}workbooks/example/{guide})", rendered)
            self.assertIn(f"[2026-01-02]({PUBLIC_ROOT}workbooks/example/CHANGELOG.md)", rendered)
            (self.profile / profile).write_text(rendered, encoding="utf-8")
        self.assertEqual(render_catalogs(self.source, self.profile), result)

    def test_inconsistent_languages_are_rejected(self):
        path = self.source / "README.md"
        path.write_text(path.read_text(encoding="utf-8").replace("2026-01-01", "2025-12-31"), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "catalogs differ"):
            render_catalogs(self.source, self.profile)

    def test_revision_must_match_the_changelog(self):
        path = self.source / "README.en-US.md"
        path.write_text(path.read_text(encoding="utf-8").replace("2026-01-02", "2026-01-03"), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "does not match its changelog"):
            render_catalogs(self.source, self.profile)

    def test_partial_markers_do_not_fall_back_to_legacy_adoption(self):
        path = self.profile / "readme.md"
        with path.open("a", encoding="utf-8") as handle:
            handle.write(START + "\n")
        with self.assertRaisesRegex(ValueError, "exactly one ordered catalog marker pair"):
            render_catalogs(self.source, self.profile)


if __name__ == "__main__":
    unittest.main()
