"""The user documentation: README.md, docs/ and the release notes.

The local links of the README and of docs/*.md lead to a file of the
repository, and a `#fragment` on a Markdown file to one of its headings (as
GitHub derives the anchor). design/release-notes/v<version>.md, which the
maintainer passes to `gh release create --notes-file`, is the section of
that version in CHANGELOG.md.
"""
import os
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
DOCS = [REPO / "README.md", *sorted((REPO / "docs").glob("*.md"))]
LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)\)")


def anchors(path):
    """The heading anchors of a Markdown file, as GitHub derives them."""
    out, fence = set(), False
    for line in path.read_text().splitlines():
        if line.startswith("```"):
            fence = not fence
        m = None if fence else re.match(r"#+\s+(.*)", line)
        if m:
            text = re.sub(r"[^\w\- ]", "", m.group(1).strip().lower())
            out.add(text.replace(" ", "-"))
    return out


class TestDocs(unittest.TestCase):

    def test_local_links_resolve(self):
        for doc in DOCS:
            fence = False
            for line in doc.read_text().splitlines():
                if line.startswith("```"):
                    fence = not fence
                if fence:
                    continue
                for target in LINK.findall(line):
                    if re.match(r"[a-z][a-z0-9+.-]*:", target):
                        continue        # http:, https:, mailto:
                    path, _, fragment = target.partition("#")
                    dest = (doc.parent / path).resolve() if path else doc
                    with self.subTest(doc=doc.name, link=target):
                        self.assertTrue(dest.exists(), f"{doc.name}: {target} leads nowhere")
                        if fragment and dest.suffix == ".md":
                            self.assertIn(fragment, anchors(dest), f"{doc.name}: no heading for {target}")

    def test_glossary_terms(self):
        """The terms the plan of design/reviews/gemini-plan.md (item 1) names."""
        got = anchors(REPO / "docs/glossary.md")
        for term in ("squeeze-loop", "ledger", "verdict", "residue", "gates", "gate-a-volume",
                     "fips-level-budget", "driver", "harness", "sdk", "campaign"):
            self.assertIn(term, got)
        self.assertIn("glossary.md#", (REPO / "docs/limitations.md").read_text())

    def test_readme_status(self):
        text = (REPO / "README.md").read_text()
        self.assertNotIn("There are no releases", text)
        self.assertNotRegex(text, r"git clone git@")
        self.assertIn("docs/glossary.md", text)

    def test_readme_quick_start_platforms(self):
        """auto-wp.md 3.4: one quick start per platform, in this order."""
        text = (REPO / "README.md").read_text()
        quick = text.split("\n## Quick start\n", 1)[1].split("\n## ", 1)[0]
        self.assertEqual(re.findall(r"(?m)^### (.*)$", quick), ["Windows 11", "Mac OS X", "Linux"])
        self.assertIn("bin/setup-wsl.sh", quick)

    def test_release_notes_match_changelog(self):
        changelog = (REPO / "CHANGELOG.md").read_text()
        notes = sorted((REPO / "design/release-notes").glob("v*.md"))
        self.assertTrue(notes, "design/release-notes/ holds no v<version>.md")
        for f in notes:
            version = f.stem[1:]
            m = re.search(r"^## \[%s\][^\n]*\n\n(.*?)\n(?=\n## \[|\Z)" % re.escape(version), changelog, re.S | re.M)
            with self.subTest(version=version):
                self.assertIsNotNone(m, f"CHANGELOG.md has no section [{version}]")
                self.assertEqual(f.read_text(), m.group(1) + "\n")


if __name__ == "__main__":
    unittest.main()
