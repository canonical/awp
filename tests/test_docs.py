"""The user documentation: README.md, docs/ and the release notes.

The local links of the README and of docs/*.md lead to a file of the
repository, and a `#fragment` on a Markdown file to one of its headings (as
GitHub derives the anchor). design/release-notes/v<version>.md, which the
maintainer passes to `gh release create --notes-file`, is the section of
that version in CHANGELOG.md, once that section exists: notes that still
hold a section TO BE FILLED are a draft for the next release, which
install/render.sh check-tag refuses for a final tag.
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


def quick_start(path):
    """The README's section Quick start."""
    return path.read_text().split("\n## Quick start\n", 1)[1].split("\n## ", 1)[0]


def section(text, heading):
    """The body of the section of that heading, up to the next heading of
    the same or a higher level (a line in a code block is no heading)."""
    out, level, fence = None, 0, False
    for line in text.splitlines():
        if line.startswith("```"):
            fence = not fence
        m = None if fence else re.match(r"(#+) (.*)$", line)
        if out is None:
            if m and m.group(2) == heading:
                out, level = [], len(m.group(1))
        elif m and len(m.group(1)) <= level:
            break
        else:
            out.append(line)
    assert out is not None, f"no heading {heading!r}"
    return "\n".join(out) + "\n"


def tag_names(text):
    """The release tags a text names: in a release URL, or as v=... ."""
    tags = set(re.findall(r"releases/download/(v[^/\s\"'`]+)", text))
    tags |= set(re.findall(r"""(?m)^\$?v\s*=\s*'?(v[0-9][^'\s]*)'?$""", text))
    tags |= set(re.findall(r"--branch (v[0-9][^\s`]*)", text))
    return tags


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
        quick = quick_start(REPO / "README.md")
        self.assertEqual(re.findall(r"(?m)^### (.*)$", quick), ["Windows 11", "Mac OS X", "Linux"])
        self.assertIn("bin/setup-wsl.sh", quick)

    def test_D1_one_liners_and_links(self):
        """design/easy-install.md Q1 (decided 2026-12-30): each platform of
        the README's quick start shows the one-liner of the pinned tag and
        links to the careful path and to the manual route of docs/manual.md;
        the quick start says so in one sentence for whoever does not want
        to pipe a script into a shell."""
        version = re.search(r'(?m)^VERSION = "([^"]+)"$', (REPO / "auto-wp.py").read_text()).group(1)
        base = re.escape(f"https://github.com/canonical/awp/releases/download/v{version}/")
        quick = quick_start(REPO / "README.md")
        self.assertIn("Prefer not to pipe a script into your shell?", quick)
        for name, slug, script, pipe in (("Windows 11", "windows-11", "install.ps1", r"\| iex"),
                                         ("Mac OS X", "macos", "install.sh", r"\| bash"),
                                         ("Linux", "linux", "install.sh", r"\| bash")):
            with self.subTest(platform=name):
                sec = re.search(r"(?ms)^### %s\n(.*?)(?=^### |\Z)" % re.escape(name), quick).group(1)
                self.assertRegex(sec, r"(?m)^(curl -fsSL|irm) %s%s %s$" % (base, re.escape(script), pipe))
                for kind in ("check-and-run-the-installer", "by-hand"):
                    self.assertIn(f"(docs/manual.md#{slug}-{kind})", quick)

    def test_D1_careful_path_in_manual(self):
        """design/easy-install.md §5.5: docs/manual.md shows, per platform,
        the download, the check against SHA256SUMS, the provenance check
        pinned to the release's tag, the dry run and the run of the file,
        and pipes nothing into a shell; its manual routes call the setup
        script of their platform."""
        text = (REPO / "docs/manual.md").read_text()
        for name, script, setup in (("Windows 11", "install.ps1", "bin/setup-wsl.sh"),
                                    ("macOS", "install.sh", "bin/create-multipass-instance.sh"),
                                    ("Linux", "install.sh", "bin/setup-linux.sh")):
            careful = section(text, f"{name}: check and run the installer")
            by_hand = section(text, f"{name}: by hand")
            with self.subTest(platform=name):
                check = careful.find("SHA256SUMS")
                self.assertGreater(check, 0)
                self.assertGreater(careful.find(f"/{script}"), 0)
                self.assertGreater(careful.find("$v"), 0)
                self.assertRegex(careful, r"(--dry-run|-DryRun)")
                self.assertRegex(careful, r"gh attestation verify install\.(sh|ps1) --repo canonical/awp[^\n]*[\\`]\n"
                                          r"\s*--signer-workflow [^\n]*[\\`]\n\s*--source-ref \"refs/tags/\$v\"")
                self.assertNotRegex(careful, r"\|\s*(bash|sh|iex)\b")
                self.assertIn(setup, by_hand)
                self.assertIn("git clone https://github.com/canonical/awp.git", by_hand)
        self.assertIn("poppler-utils", section(text, "Linux: by hand"))
        self.assertIn("git config --global", section(text, "Linux: by hand"))
        self.assertIn("./auto-wp.py", section(text, "The project and the campaign"))

    def test_D4_readme_tag_is_the_version(self):
        """The pinned tag of README.md and docs/manual.md is v<VERSION>; a
        pre-release of that version appears only in the paragraph to delete
        at the release, between <!-- not-published and <!-- /not-published -->."""
        version = re.search(r'(?m)^VERSION = "([^"]+)"$', (REPO / "auto-wp.py").read_text()).group(1)
        note = re.compile(r"<!-- not-published.*?<!-- /not-published -->", re.S)
        for doc in (REPO / "README.md", REPO / "docs/manual.md"):
            text = doc.read_text()
            with self.subTest(doc=doc.name):
                self.assertLessEqual(len(note.findall(text)), 1)
                for block in note.findall(text):
                    self.assertTrue(set(tag_names(block)) <= {f"v{version}-rc{n}" for n in range(1, 100)},
                                    tag_names(block))
                tags = tag_names(note.sub("", text))
                self.assertTrue(tags, "names no release")
                self.assertEqual(tags, {f"v{version}"})

    def test_release_notes_match_changelog(self):
        changelog = (REPO / "CHANGELOG.md").read_text()
        notes = sorted((REPO / "design/release-notes").glob("v*.md"))
        self.assertTrue(notes, "design/release-notes/ holds no v<version>.md")
        for f in notes:
            version = f.stem[1:]
            if "TO BE FILLED" in f.read_text():
                with self.subTest(version=version, draft=True):
                    self.assertNotIn(f"## [{version}]", changelog, "a released version with draft notes")
                continue
            m = re.search(r"^## \[%s\][^\n]*\n\n(.*?)\n(?=\n## \[|\Z)" % re.escape(version), changelog, re.S | re.M)
            with self.subTest(version=version):
                self.assertIsNotNone(m, f"CHANGELOG.md has no section [{version}]")
                self.assertEqual(f.read_text(), m.group(1) + "\n")


if __name__ == "__main__":
    unittest.main()
