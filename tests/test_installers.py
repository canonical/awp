"""The release side and the installers (design/easy-install.md §9.1).

install/render.sh is the script release.yml runs: the tag checks (R5), the
source archive (R3) and the rendering of the templates (R1). The tests build
their own git repositories in temporary directories; nothing reaches the
network.
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
RENDER = REPO / "install/render.sh"


def run(cmd, cwd=None, env=None, input=None, timeout=120):
    return subprocess.run([str(c) for c in cmd], cwd=cwd, env=env, input=input,
                          capture_output=True, text=True, timeout=timeout)


def git(repo, *args):
    r = run(["git", "-C", repo, *args])
    if r.returncode:
        raise AssertionError(f"git {' '.join(args)}: {r.stderr}")
    return r.stdout.strip()


def make_repo(d, version="0.12.0", notes=True):
    """A repository with auto-wp.py at VERSION and, if notes, its release
    notes, on a branch main."""
    repo = Path(d) / "repo"
    repo.mkdir()
    git(repo, "init", "-q", "-b", "main")
    (repo / "auto-wp.py").write_text(f'#!/usr/bin/env python3\nVERSION = "{version}"\n')
    if notes:
        (repo / "design/release-notes").mkdir(parents=True)
        (repo / f"design/release-notes/v{version}.md").write_text("### Added\n\n- things\n")
    (repo / "README.md").write_text("readme\n")
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", "first")
    return repo


class TestRelease(unittest.TestCase):
    """R3 and R5: the archive and the tag checks of release.yml."""

    def check_tag(self, repo, tag, main_ref="main"):
        return run([RENDER, "check-tag", tag, "--main-ref", main_ref], cwd=repo)

    def test_R5_tag_checks(self):
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            head = git(repo, "rev-parse", "HEAD")
            for tag in ("v0.12.0", "v0.12.0-rc1", "v0.12.0-rc12", "v0.13.0", "v0.12.0-rc0", "v0.12.0-beta"):
                git(repo, "tag", tag)
            r = self.check_tag(repo, "v0.12.0")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(r.stdout, f"version=0.12.0\ntag=v0.12.0\ncommit={head}\nprerelease=false\n")
            r = self.check_tag(repo, "v0.12.0-rc1")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertIn("version=0.12.0-rc1\n", r.stdout)
            self.assertIn("prerelease=true\n", r.stdout)
            self.assertEqual(self.check_tag(repo, "v0.12.0-rc12").returncode, 0)
            for tag in ("v0.13.0", "v0.12.0-rc0", "v0.12.0-beta"):
                with self.subTest(tag=tag):
                    r = self.check_tag(repo, tag)
                    self.assertEqual(r.returncode, 1, r.stdout)
            self.assertIn("does not match VERSION 0.12.0", self.check_tag(repo, "v0.13.0").stderr)
            # A tag on a side branch releases nothing.
            git(repo, "checkout", "-q", "-b", "side")
            (repo / "x").write_text("x\n")
            git(repo, "add", "x")
            git(repo, "commit", "-q", "-m", "side")
            git(repo, "tag", "v0.12.0-rc2")
            r = self.check_tag(repo, "v0.12.0-rc2")
            self.assertEqual(r.returncode, 1)
            self.assertIn("is not on main", r.stderr)
            self.assertEqual(self.check_tag(repo, "v0.12.0", main_ref="nosuchref").returncode, 1)
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d, notes=False)
            git(repo, "tag", "v0.12.0")
            r = self.check_tag(repo, "v0.12.0")
            self.assertEqual(r.returncode, 1)
            self.assertIn("design/release-notes/v0.12.0.md", r.stderr)

    def test_R3_archive_is_reproducible(self):
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            git(repo, "tag", "v0.12.0-rc1")
            shas = []
            for n in (1, 2):
                out = Path(d) / f"out{n}"
                out.mkdir()
                r = run([RENDER, "archive", "v0.12.0-rc1", out], cwd=repo)
                self.assertEqual(r.returncode, 0, r.stderr)
                path = Path(r.stdout.strip())
                self.assertEqual(path, out / "awp-0.12.0-rc1.tar.gz")
                shas.append(run([RENDER, "sha256", path]).stdout.strip())
            self.assertRegex(shas[0], r"^[0-9a-f]{64}$")
            self.assertEqual(shas[0], shas[1])
            names = run(["tar", "-tzf", path]).stdout.split()
            self.assertIn("awp-0.12.0-rc1/auto-wp.py", names)
            self.assertTrue(all(n.startswith("awp-0.12.0-rc1/") for n in names), names)

    def test_sums(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d)
            (out / "awp-0.12.0.tar.gz").write_bytes(b"archive")
            (out / "other.txt").write_text("not an asset\n")
            r = run([RENDER, "sums", out])
            self.assertEqual(r.returncode, 0, r.stderr)
            lines = (out / "SHA256SUMS").read_text().splitlines()
            self.assertEqual(len(lines), 1)
            self.assertRegex(lines[0], r"^[0-9a-f]{64}  awp-0\.12\.0\.tar\.gz$")
            self.assertEqual(run([RENDER, "nosuch"]).returncode, 2)


if __name__ == "__main__":
    unittest.main()
