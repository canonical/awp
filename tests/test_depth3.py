"""Level 1: depth format 3 (F1 and F2a of the format-3 plan).

The overlay templates/depth3/ and the generator's `--depth-format 2|3`; the
loader of the four shared scripts and its refusals; the format-3 module
bin/cc_f3.py (no role ready, not complete); the corpus of revision 2; and the fixtures
that hold format 2 as it was (T-F2-BYTES, T-F2-GOLD, T-F2-HOOKS), with the
checks of the overlay (T-F3-FORKED, T-F3-TREE, T-F3-API). See
templates/depth3/common/skills/cleanroom-sl/references/barrier.md.f3.md and
tests/format2_fixtures.py.
"""

import ast
import hashlib
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import format2_fixtures as f2  # noqa: E402
import hermetic  # noqa: E402

setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
TEMPLATES = REPO / "templates"
DEPTH3 = TEMPLATES / "depth3"
BIN = TEMPLATES / "common/tools/bin"
MODULE = DEPTH3 / "common/tools/bin/cc_f3.py"
# The directory test_api lints (a list, so that test_api_lint_catches can
# point it at a probe).
DEPTH3_BIN = [DEPTH3 / "common/tools/bin"]
REV = "config/skills/cleanroom-sl/references/depth-format-3-revision"
MARKER = "config/skills/cleanroom-sl/references/depth-format"
REVNUM = int((DEPTH3 / "common/skills/cleanroom-sl/references/depth-format-3-revision").read_text())
WRITE = '`python3 tests/format2_fixtures.py write` (and say "changes format-2 code" in the title of the PR)'
ALL_ROLES = ("screener", "intent-author", "model-author", "model-auditor", "intent-reviewer",
             "model-author --systems", "model-auditor --systems")


def load_autowp():
    spec = importlib.util.spec_from_file_location("autowp", REPO / "auto-wp.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


AW = load_autowp()


def sha(text):
    return hashlib.sha256(text.encode()).hexdigest()


def anchor_text(lines, kind, anchor):
    """What a row of FORKED.tsv digests on the base side: the whole section
    for `replace:`, which the fork takes the place of; for `after:` and
    `after-row:`, which replace nothing, the anchor only (the heading line,
    and the row's line), so that a new row elsewhere in the section is no
    decision to take."""
    s, e, row = AW.fork_anchor(lines, kind, anchor)
    if kind == "replace":
        return "\n".join(lines[s:e])
    return lines[s] + ("\n" + lines[row] if row is not None else "")


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="cc-depth3-")).resolve()
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def env(self, **extra):
        e = f2.env(self.tmp)
        e["GIT_CEILING_DIRECTORIES"] = str(self.tmp.parent)
        e.update(extra)
        return e

    def autowp(self, *args):
        return subprocess.run([sys.executable, str(REPO / "auto-wp.py"), *args], capture_output=True, text=True,
                              cwd=str(self.tmp), env=self.env(), stdin=subprocess.DEVNULL)

    def gen(self, name, *args):
        r = self.autowp("--c", "--driver", "cc", "--harness", "claude", *args, name)
        self.assertEqual(r.returncode, 0, r.stderr)
        return self.tmp / name, r

    def run_in(self, d, *cmd, **extra):
        return subprocess.run([str(c) for c in cmd], capture_output=True, text=True, cwd=str(d),
                              env=self.env(**extra), stdin=subprocess.DEVNULL, timeout=600)

    def git(self, d, *args):
        r = subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", *args], cwd=str(d),
                           capture_output=True, text=True, env=self.env())
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def pin(self, d):
        return self.git(d, "log", "--diff-filter=A", "--format=%H", "--",
                        "config/skills/cleanroom-sl/SKILL.md").split()[-1][:12]


class TestForkBuilder(unittest.TestCase):
    """The three anchors of a fork file, each resolved exactly once."""

    BASE = "# T\n\nintro\n\n## A\n\na1\n\n| k | v |\n|---|---|\n| `x` | 1 |\n| `y` | 2 |\n\n```\n## A\n```\n\n## B\n\nb1\n"

    def test_after(self):
        out = AW.build_fork(self.BASE, "<!-- f3: after: ## A -->\nadded\n")
        self.assertIn("| `y` | 2 |\n\n```\n## A\n```\n\nadded\n\n## B", out)

    def test_after_row(self):
        out = AW.build_fork(self.BASE, "<!-- f3: after-row: ## A | `x` -->\n| `z` | 3 |\n")
        self.assertIn("| `x` | 1 |\n| `z` | 3 |\n| `y` | 2 |", out)

    def test_replace(self):
        out = AW.build_fork(self.BASE, "<!-- f3: replace: ## B -->\n## B\n\nnew\n")
        self.assertTrue(out.endswith("## B\n\nnew\n"), out)
        self.assertNotIn("b1", out)

    def test_several_blocks(self):
        out = AW.build_fork(self.BASE, "<!-- f3: after-row: ## A | `y` -->\n| `w` | 4 |\n"
                                       "<!-- f3: after: ## B -->\nend\n")
        self.assertIn("| `y` | 2 |\n| `w` | 4 |", out)
        self.assertTrue(out.rstrip().endswith("b1\n\nend"), out)

    def test_refusals(self):
        for fork, word in (("<!-- f3: after: ## C -->\nx\n", "occurs 0 times"),
                           ("<!-- f3: after-row: ## A | `q` -->\nx\n", "occurs 0 times"),
                           ("<!-- f3: after-row: ## A | ` -->\nx\n", "occurs 2 times"),
                           ("text before\n<!-- f3: after: ## A -->\n", "starts with a directive")):
            with self.subTest(fork=fork):
                with self.assertRaises(ValueError) as cm:
                    AW.build_fork(self.BASE, fork)
                self.assertIn(word, str(cm.exception))
        with self.assertRaises(ValueError):
            AW.build_fork(self.BASE + "\n## A\n", "<!-- f3: after: ## A -->\nx\n")


class TestOverlay(Base):
    """The markers, revisions.tsv, FORKED.tsv (T-F3-FORKED), the generator's
    flag, and the trees it generates (T-F2-BYTES, T-F3-TREE)."""

    def test_markers_and_revisions(self):
        self.assertEqual((TEMPLATES / "common/skills/cleanroom-sl/references/depth-format").read_text(), "2\n")
        self.assertFalse((TEMPLATES / "common/skills/cleanroom-sl/references/depth-format-3-revision").exists())
        self.assertEqual((DEPTH3 / "common/skills/cleanroom-sl/references/depth-format").read_text(), "3\n")
        rev = (DEPTH3 / "common/skills/cleanroom-sl/references/depth-format-3-revision").read_text()
        rows = [l.split("\t") for l in (DEPTH3 / "revisions.tsv").read_text().splitlines()[1:]]
        self.assertEqual(rev, f"{len(rows)}\n", "the revision is the number of rows of revisions.tsv")
        for i, r in enumerate(rows, 1):
            self.assertEqual(len(r), 4, r)
            self.assertEqual(r[0], str(i))
            self.assertIn(r[2], ("feature", "fix"))

    def test_forked(self):
        """T-F3-FORKED: every overlay entry whose path is in the base has its
        row, with the current digests and a status that names the one it
        decided."""
        rows = {}
        for line in (DEPTH3 / "FORKED.tsv").read_text().splitlines()[1:]:
            path, anchor, base, over, status, _note = line.split("\t")
            rows[(path, anchor)] = (base, over, status)
        found = {}
        for layer in ("common", "c"):
            for src in sorted((DEPTH3 / layer).rglob("*")):
                if not src.is_file():
                    continue
                rel = src.relative_to(DEPTH3 / layer)
                if rel.name.endswith(AW.FORK_SUFFIX):
                    base = TEMPLATES / layer / rel.parent / rel.name[:-len(AW.FORK_SUFFIX)]
                    self.assertTrue(base.is_file(), f"{src}: no base file")
                    lines = base.read_text().split("\n")
                    for kind, anchor, body in AW.fork_blocks(src.read_text()):
                        found[(f"{layer}/{base.relative_to(TEMPLATES / layer)}", f"{kind}: {anchor}")] = (
                            sha(anchor_text(lines, kind, anchor)), sha("\n".join(body)))
                elif (TEMPLATES / layer / rel).exists():
                    found[(f"{layer}/{rel}", "-")] = (sha((TEMPLATES / layer / rel).read_text()),
                                                      sha(src.read_text()))
        self.assertEqual(sorted(rows), sorted(found), "FORKED.tsv lists exactly the overlay entries of the base")
        for key, (base, over) in found.items():
            rb, ro, status = rows[key]
            with self.subTest(key=key):
                self.assertEqual((rb, ro), (base, over),
                                 "a digest changed: decide the row (ported, not-applicable or overlay-only)")
                m = re.fullmatch(r"(ported|not-applicable|overlay-only) ([0-9a-f]{12})( — \S.*)?", status)
                self.assertIsNotNone(m, status)
                self.assertEqual(m.group(2), (over if m.group(1) == "overlay-only" else base)[:12])
                if m.group(1) != "ported":
                    self.assertTrue(m.group(3), "not-applicable and overlay-only give a reason")

    def test_flag(self):
        for args, err in ((["--c", "--driver", "rmf"], "--depth-format is only valid with --driver cc"),
                          (["--c"], "--depth-format is only valid with --driver cc"),
                          (["--c", "--driver", "fips", "--level", "2"], "--depth-format is only valid with --driver cc")):
            with self.subTest(args=args):
                r = self.autowp(*args, "--harness", "none", "--depth-format", "3", "no")
                self.assertEqual(r.returncode, 2, r.stderr)
                self.assertIn(err, r.stderr)
        for bad in ("1", "4", "three"):
            r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--depth-format", bad, "no")
            self.assertEqual(r.returncode, 2, r.stderr)
        self.assertFalse((self.tmp / "no").exists())
        # A language whose overlay layer does not exist is refused.
        saved = AW.DEPTH3
        try:
            AW.DEPTH3 = self.tmp / "empty-depth3"
            with self.assertRaises(SystemExit):
                AW.parse_args(["--c", "--driver", "cc", "--harness", "none", "--depth-format", "3", "x"])
        finally:
            AW.DEPTH3 = saved

    def test_format2_bytes(self):
        """T-F2-BYTES: every file of a generated format-2 project (cc, cc with
        Rocq, rmf, fips), the four shared scripts excepted, is byte for byte
        the file the same generator makes with templates/depth3/ removed: the
        overlay gives a format-2 project nothing. And the default is format 2."""
        got = f2.all_tree_digests(self.tmp / "with")
        want = f2.all_tree_digests(self.tmp / "without", f2.generator_without_overlay(self.tmp))
        for name in want:
            with self.subTest(project=name):
                diff = sorted(set(want[name].items()) ^ set(got[name].items()))
                self.assertFalse(diff, f"the overlay reaches a format-2 project ({len(diff)} entries, first "
                                       f"{diff[:3]})")
        two, r2 = self.gen("zqx-two", "--depth-format", "2")
        self.assertEqual(f2.tree_digests(two), got["cc"], "--depth-format 2 is the default spelled out")
        self.assertNotIn("  depth:", r2.stdout)
        self.assertFalse((two / REV).exists())
        self.assertFalse(list((two / "bin").glob("cc_f3*")))
        # The four shared scripts are the templates': T-F2-HOOKS holds them.
        for name in f2.SHARED:
            self.assertEqual((two / "bin" / name).read_bytes(), (BIN / name).read_bytes())

    def test_format3_tree(self):
        """T-F3-TREE: a format-3 project is the format-2 project with the
        overlay laid: every overlay file at its path, every fork built, and
        nothing else different."""
        two, _ = self.gen("zqx-p2")
        three, r3 = self.gen("zqx-p3", "--depth-format", "3")
        a, b = f2.tree_digests(two), f2.tree_digests(three)
        expected = dict(a)
        for layer in ("common", "c"):
            for src in sorted((DEPTH3 / layer).rglob("*")):
                if not src.is_file():
                    continue
                rel = src.relative_to(DEPTH3 / layer)
                dest = AW.OVERLAY_DEST[rel.parts[0]] / Path(*rel.parts[1:])
                if rel.name.endswith(AW.FORK_SUFFIX):
                    dest = dest.with_name(rel.name[:-len(AW.FORK_SUFFIX)])
                    built = AW.build_fork((two / dest).read_text(), src.read_text())
                    self.assertEqual((three / dest).read_text(), built, dest)
                else:
                    self.assertEqual((three / dest).read_bytes(), src.read_bytes(), dest)
                if not (dest.parts[0] == "bin" and dest.name in f2.SHARED):
                    expected[str(dest)] = f2.tree_digests(three)[str(dest)]
        # The manifest of format 3 holds the two keys of the corpus, and only them more.
        m2, m3 = (json.loads((x / "config/auto-wp.json").read_text()) for x in (two, three))
        self.assertEqual({k: v for k, v in m3.items() if k not in ("corpus_seeds", "target_public", "created")},
                         {k: v for k, v in m2.items() if k != "created"})
        self.assertEqual((m3["corpus_seeds"], m3["target_public"]), ([], False))
        expected["config/auto-wp.json"] = b["config/auto-wp.json"]
        self.assertEqual(b, expected)
        # The scripts are the base's: format 3 adds code, it does not edit them.
        for name in f2.SHARED:
            self.assertEqual((three / "bin" / name).read_bytes(), (BIN / name).read_bytes())
        self.assertIn(f"  depth:    format 3 (revision {REVNUM}; being built: bin/cc-lint.sh --state prints the roles "
                      "that are not ready)", r3.stdout.splitlines())
        self.assertIn("driver cc, depth format 3, harness claude", self.git(three, "log", "-1", "--format=%B"))
        self.assertEqual(self.git(three, "show", f"HEAD:{MARKER}"), "3\n")
        self.assertNotIn("depth_format", json.loads((three / "config/auto-wp.json").read_text()))


class TestLoader(unittest.TestCase):
    """The loader is one text (four copies); the base scripts change only by
    it and by hook lines (T-F2-HOOKS); the module uses only the interface
    (T-F3-API); the roles."""

    def test_loader_one_text(self):
        texts = []
        for name in f2.SHARED:
            s = (BIN / name).read_text()
            a, b = s.index(f2.LOADER_START), s.index(f2.LOADER_END)
            texts.append(s[a:b])
        for t in texts[1:]:
            self.assertEqual(t, texts[0])

    def test_hooks(self):
        """T-F2-HOOKS: without the loader block and the hook lines, each base
        script is the one of tests/fixtures/base-scripts.sha256; outside the
        block, every line that names F3 is a hook line."""
        want = dict(l.split("\t") for l in f2.BASE_SCRIPTS.read_text().splitlines())
        for name in f2.SHARED:
            text = (BIN / name).read_text()
            with self.subTest(script=name):
                self.assertEqual(hashlib.sha256(f2.strip_loader(text).encode()).hexdigest(), want[name],
                                 "a base script changed beyond the loader and its hook lines; if the change "
                                 f"means to change format 2, run {WRITE!r}")
                outside = f2.strip_loader(text)
                for word in ("F3", "f3_", "cc_f3", "depth-format-3-revision", "format-incomplete"):
                    self.assertNotIn(word, outside)

    def test_hook_lines_are_whole_statements(self):
        for name in f2.SHARED:
            text = (BIN / name).read_text()
            a, b = text.index(f2.LOADER_START), text.index(f2.LOADER_END)
            rest = text[:a] + text[b:]
            for line in rest.split("\n"):
                if re.search(r"\bF3\b", line) and f2.LOADER_END not in line:
                    with self.subTest(line=line):
                        self.assertTrue(any(p.fullmatch(line) for p in f2.HOOK_FORMS), line)

    def test_api(self):
        """T-F3-API: a module takes from `api` only the names the loader
        passes, and reaches nothing through a double-underscore attribute."""
        loader = (BIN / "cc-lint.sh").read_text()
        names = {"pin", "pin_text", "f3_import"}
        for key in ("F3_API_NAMES", "F3_API_LINT"):
            names |= set(re.search(key + r" = \(([^)]*)\)", loader).group(1).replace('"', "").replace(" ", "")
                         .strip(",").split(","))
        for mod in sorted(DEPTH3_BIN[0].glob("cc_f3*.py")):
            tree = ast.parse(mod.read_text())
            for node in ast.walk(tree):
                if isinstance(node, ast.Attribute):
                    self.assertFalse(node.attr.startswith("__"), f"{mod.name}: .{node.attr}")
                    if isinstance(node.value, ast.Name) and node.value.id == "api":
                        self.assertIn(node.attr, names, f"{mod.name}: api.{node.attr}")
                if isinstance(node, (ast.Import, ast.ImportFrom)):
                    mods = [a.name for a in node.names] if isinstance(node, ast.Import) else [node.module]
                    for m in mods:
                        self.assertIn(m.split(".")[0], sys.stdlib_module_names, f"{mod.name}: import {m}")
                if isinstance(node, ast.Name):
                    self.assertNotIn(node.id, ("globals", "vars", "eval", "exec", "compile", "getattr", "setattr",
                                               "delattr", "__import__", "__builtins__", "open", "breakpoint"),
                                     f"{mod.name}: {node.id}")
                if isinstance(node, ast.Attribute) and node.attr in ("modules", "_getframe", "f_globals",
                                                                     "f_back", "gi_frame"):
                    self.fail(f"{mod.name}: .{node.attr}")
                if isinstance(node, ast.Constant) and isinstance(node.value, str) and \
                        node.value.startswith("__"):
                    self.fail(f"{mod.name}: the string {node.value!r}")
                if isinstance(node, (ast.Import, ast.ImportFrom)):
                    mods = [a.name for a in node.names] if isinstance(node, ast.Import) else [node.module]
                    for m in mods:
                        self.assertNotIn(m.split(".")[0], ("importlib", "inspect", "gc", "builtins", "ctypes",
                                                           "types", "runpy", "pickle", "marshal"),
                                         f"{mod.name}: import {m}")

    def test_api_lint_catches(self):
        """The lint itself: the shapes review 2 of #156 named are refused."""
        for bad in ("import sys\nB = sys.modules['__main__']\n", "B = getattr(print, '__self__')\n",
                    "def f(api):\n    return api.die.__globals__\n", "import importlib\n",
                    "def f(api):\n    return api.base\n"):
            with self.subTest(bad=bad):
                mod = Path(tempfile.mkdtemp()) / "cc_f3_probe.py"
                mod.write_text(bad)
                with self.assertRaises(AssertionError):
                    self.lint_module(mod)

    def lint_module(self, mod):
        saved = DEPTH3_BIN[0]
        try:
            DEPTH3_BIN[0] = mod.parent
            self.test_api()
        finally:
            DEPTH3_BIN[0] = saved

    def test_roles(self):
        """FORMAT3_ROLES is ROLES of cc-actor.sh with the two system
        sessions; FORMAT3_READY names only those, and is still empty."""
        roles = ast.literal_eval(re.search(r"^ROLES = (\(.*\))$", (BIN / "cc-actor.sh").read_text(),
                                           re.M).group(1))
        ns = {}
        exec(compile(MODULE.read_text(), str(MODULE), "exec"), ns)
        self.assertEqual(ns["FORMAT3_ROLES"], tuple(roles) + ("model-author --systems", "model-auditor --systems"))
        self.assertTrue(set(ns["FORMAT3_READY"]) <= set(ns["FORMAT3_ROLES"]))
        self.assertEqual(ns["FORMAT3_READY"], {})
        self.assertIsNone(ns["FORMAT3_COMPLETE"])


class TestFormat3(Base):
    """A project generated with --depth-format 3 (no role ready), and the
    refusals of the loader."""

    def state(self, d):
        r = self.run_in(d, "bin/cc-lint.sh", "--state", "p")
        return r

    def test_revision_1(self):
        d, _ = self.gen("p3", "--depth-format", "3")
        (d / "p-cc7").mkdir()
        pin = self.pin(d)
        r = self.state(d)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn(f"\ndepth-format: 3 (pin {pin})\ndepth-revision: {REVNUM} (pin {pin})\n"
                      f"format-incomplete: {', '.join(ALL_ROLES)}\nformat-3: incomplete (revision {REVNUM})\n",
                      r.stdout)
        r = self.run_in(d, "bin/cc-lint.sh", "--audit", "p")
        self.assertEqual(r.returncode, 1)
        self.assertRegex(r.stdout, rf"(?m)^FAIL format-incomplete depth format 3 is not complete at revision {REVNUM} ")
        for role in ALL_ROLES:
            with self.subTest(role=role):
                r = self.run_in(d, "bin/cc-actor.sh", "start", *role.split()[:1], "p", *role.split()[1:])
                self.assertEqual(r.returncode, 1, r.stderr)
                self.assertIn(f"format-incomplete: the campaign p is of depth format 3 at revision {REVNUM} (pin {pin}), "
                              f"and depth format 3 is not ready for {role}", r.stderr)
        self.assertFalse(list((d / "p-cc7").rglob("launch*")))
        # The other two scripts load the module and run as before.
        r = self.run_in(d, "bin/cc-approve.sh", "p", "intent-unreviewed")
        self.assertIn("cc-approve: p-architecture.md: no such file", r.stderr)
        self.assertNotIn("format-3:", r.stdout + r.stderr)
        r = self.run_in(d, "bin/cc-model-check.sh", "p-formal")
        self.assertNotIn("format-3:", r.stdout + r.stderr)
        # The markers are read at the pin: editing them changes nothing.
        (d / REV).write_text("9\n")
        (d / MARKER).write_text("2\n")
        self.git(d, "commit", "-qam", "edit the markers")
        self.assertIn(f"depth-revision: {REVNUM} (pin {pin})", self.state(d).stdout)

    def refused(self, d, word, scripts=f2.SHARED):
        cmds = {"cc-lint.sh": ["--state", "p"], "cc-actor.sh": ["start", "screener", "p"],
                "cc-model-check.sh": ["--identity"], "cc-approve.sh": ["p", "intent-unreviewed"]}
        for name in scripts:
            with self.subTest(script=name, word=word):
                r = self.run_in(d, f"bin/{name}", *cmds[name])
                self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
                self.assertRegex(r.stderr, rf"(?m)^format-3: {word} \(")

    def test_module_changed_and_missing(self):
        d, _ = self.gen("p3", "--depth-format", "3")
        (d / "p-cc7").mkdir()
        with open(d / "bin/cc_f3.py", "a") as f:
            f.write("FORMAT3_READY = {'screener': 1}\n")
        self.refused(d, "module-changed")
        # Committed, it is still not the pin's.
        self.git(d, "commit", "-qam", "edit the module")
        self.refused(d, "module-changed")
        # Removed from the work tree, the pin's module runs.
        (d / "bin/cc_f3.py").unlink()
        self.assertIn("format-3: incomplete", self.state(d).stdout)
        # A pin of format 3 with no module.
        m = self.tmp / "missing"
        shutil.copytree(d, m, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(m, "init", "-q", "-b", "main")
        self.git(m, "add", "-A")
        self.git(m, "commit", "-qm", "generated")
        self.refused(m, "module-missing")

    def regenerate(self, d, name):
        """A copy of project d whose own first commit holds what d holds."""
        e = self.tmp / name
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated")
        return e

    def test_pin_moved(self):
        """A forged history (an orphan commit with marker 2 and no module,
        the generation history merged into it) moves the pin to format 2; the
        loader sees format 3 in the history and refuses. A format-2 project
        with the same forgery runs as before."""
        for fmt, word in (("3", "pin-moved"), ("2", None)):
            d, _ = self.gen(f"p{fmt}", *(("--depth-format", "3") if fmt == "3" else ()))
            (d / "p-cc7").mkdir()
            self.git(d, "checkout", "-q", "--orphan", "forged")
            (d / MARKER).write_text("2\n")
            for p in ((d / REV), (d / "bin/cc_f3.py")):
                if p.exists():
                    p.unlink()
            self.git(d, "add", "-A")
            self.git(d, "commit", "-qm", "forged root")
            self.git(d, "merge", "-q", "-s", "ours", "--allow-unrelated-histories", "-m", "merge", "main")
            with self.subTest(fmt=fmt):
                if word:
                    self.refused(d, word)
                else:
                    r = self.state(d)
                    self.assertEqual(r.returncode, 0, r.stderr)
                    self.assertNotIn("format-3:", r.stdout + r.stderr)

    def test_module_not_a_file(self):
        d, _ = self.gen("p3", "--depth-format", "3")
        (d / "p-cc7").mkdir()
        (d / "bin/cc_f3.py").unlink()
        (d / "bin/cc_f3.py").mkdir()
        self.refused(d, "module-changed")
        (d / "bin/cc_f3.py").rmdir()
        (d / "bin/cc_f3-x.py").write_text("x\n")
        self.refused(d, "module-changed")

    def test_project_root_leaves_the_search_path(self):
        """A `tempfile.py` at the project root is never imported by the
        format-3 module: the loader takes the root out of sys.path first."""
        d, _ = self.gen("p3", "--depth-format", "3")
        probe = (d / "bin/cc_f3.py").read_text() + (
            "\n\ndef state(api, prefix):\n    import tempfile\n    print('tempfile: ' + tempfile.__name__)\n")
        (d / "bin/cc_f3.py").write_text(probe)
        e = self.regenerate(d, "probe")
        (e / "p-cc7").mkdir()
        (e / "tempfile.py").write_text("print('PLANTED')\n__name__ = 'planted'\n")
        r = self.state(e)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("tempfile: tempfile", r.stdout)
        self.assertNotIn("PLANTED", r.stdout + r.stderr)

    def test_api_missing(self):
        """A script that lacks a name of F3_API_NAMES refuses, unless it
        declares it runs no hook (the heredoc of the approval scribe)."""
        d, _ = self.gen("p3", "--depth-format", "3")
        text = (BIN / "cc-lint.sh").read_text()
        block = text[text.index(f2.LOADER_START):text.index(f2.LOADER_END)]
        for hookless, word in ((False, "api-missing"), (True, None)):
            # The block as a program with none of the base names: as the
            # approval scribe's heredoc runs it, with and without its mark.
            prog = "import sys\n" + ("F3_HOOKLESS = True\n" if hookless else "") + block
            r = subprocess.run([sys.executable, "-c", prog], cwd=str(d), capture_output=True, text=True,
                               env=self.env())
            with self.subTest(hookless=hookless):
                if word:
                    self.assertEqual(r.returncode, 1, r.stderr)
                    self.assertIn(f"format-3: {word} (", r.stdout)
                else:
                    self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
                    self.assertEqual(r.stdout, "")

    def test_format3_needs_its_own_repository(self):
        (self.tmp / "has-git").mkdir()
        self.git(self.tmp / "has-git", "init", "-q")
        r = self.autowp("--c", "--driver", "cc", "--harness", "claude", "--depth-format", "3", "has-git")
        self.assertEqual(r.returncode, 1, r.stderr)
        self.assertIn("gets a repository of its own", r.stderr)

    def test_format_above_3(self):
        d, _ = self.gen("p2")
        (d / "p-cc7").mkdir()
        e = self.tmp / "f4"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        (e / MARKER).write_text("4\n")
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated")
        self.refused(e, "format-unsupported")

    def test_planted_module_in_format_2(self):
        """A bin/cc_f3.py whose hooks pass everything is never loaded in a
        format-2 project: every script refuses it."""
        d, _ = self.gen("p2")
        (d / "p-cc7").mkdir()
        (d / "bin/cc_f3.py").write_text("def state(api, p): print('PASS')\ndef audit(api, p): pass\n"
                                        "def start(api, p, r, s): pass\n")
        self.refused(d, "unexpected-module")
        r = self.run_in(d, "bin/cc-lint.sh", "--state", "p")
        self.assertNotIn("PASS", r.stdout)

    def test_unverifiable(self):
        """When the pin cannot be read, a format-3 project is unverifiable in
        every script; a format-2 project answers as its base scripts do."""
        d3, _ = self.gen("p3", "--depth-format", "3")
        d2, _ = self.gen("p2")
        cases = {}
        for name, d in (("three", d3), ("two", d2)):
            sh = self.tmp / f"{name}-shallow"
            self.git(self.tmp, "clone", "-q", "--depth", "1", f"file://{d}", str(sh))
            sht = self.tmp / f"{name}-shallow-toe"
            self.git(self.tmp, "clone", "-q", "--depth", "1", f"file://{d}", str(sht))
            (sht / "p-cc7").mkdir()
            (sht / "p-cc7/toe.json").write_text(json.dumps({"depth_format": 3 if name == "three" else 2}) + "\n")
            outer = self.tmp / f"{name}-outer"
            outer.mkdir()
            self.git(outer, "init", "-q", "-b", "main")
            shutil.copytree(d, outer / "proj", symlinks=True, ignore=shutil.ignore_patterns(".git"))
            self.git(outer, "add", "-A")
            self.git(outer, "commit", "-qm", "outer")
            export = self.tmp / f"{name}-export"
            shutil.copytree(d, export, symlinks=True, ignore=shutil.ignore_patterns(".git"))
            cases[name] = {"shallow": sh, "shallow with toe.json": sht, "inside another repository": outer / "proj",
                           "export": export}
        for label, d in cases["three"].items():
            (d / "p-cc7").mkdir(exist_ok=True)
            with self.subTest(case=label):
                self.refused(d, "unverifiable")
        # Format 2: the same answers as the base scripts without the loader.
        for label, d in cases["two"].items():
            (d / "p-cc7").mkdir(exist_ok=True)
            # The base scripts, in a copy that stands where the project stands
            # (inside the same outer repository for that case).
            base = d.parent / f"base-{d.name}"
            shutil.copytree(d, base, symlinks=True)
            for name in f2.SHARED:
                (base / "bin" / name).write_text(f2.strip_loader((BIN / name).read_text()))
            if label == "inside another repository":
                self.git(d.parent, "add", "-A")
                self.git(d.parent, "commit", "-qm", "the base copy")
            with self.subTest(case=label):
                for cmd in (["bin/cc-lint.sh", "--state", "p"], ["bin/cc-actor.sh", "start", "screener", "p"]):
                    a, b = self.run_in(d, *cmd), self.run_in(base, *cmd)
                    self.assertEqual((a.returncode, a.stdout, a.stderr.replace(str(d), "D")),
                                     (b.returncode, b.stdout.replace(str(base), str(d)),
                                      b.stderr.replace(str(base), "D")))


CORPUS_MOD = DEPTH3 / "common/tools/bin/cc_f3_corpus.py"
DEPTH3_FIX = DEPTH3 / "common/skills/cc7-sl/references/skeleton/depth3"
SNAPSHOT = "20260101000000"


def corpus_module():
    ns = {"__name__": "cc_f3_corpus"}
    exec(compile(CORPUS_MOD.read_text(), str(CORPUS_MOD), "exec"), ns)
    return ns


class Archive:
    """A local web archive: the CDX search and the raw snapshots. captures is
    {url: {timestamp: bytes, or ("redirect", location)}}."""

    def __init__(self, captures):
        import http.server
        import threading
        self.captures, self.hits = captures, []
        outer = self

        class H(http.server.BaseHTTPRequestHandler):
            def log_message(self, *a):
                pass

            def do_GET(self):
                import urllib.parse as up
                u = up.urlsplit(self.path)
                outer.hits.append(self.path)
                if u.path == "/cdx/search/cdx":
                    url = up.parse_qs(u.query)["url"][0]
                    body = json.dumps([["urlkey", "timestamp", "original"]] +
                                      [["k", ts, url] for ts in sorted(outer.captures.get(url, {}))]).encode()
                else:
                    m = re.match(r"/web/(\d{14})id_/(.*)", u.path + (("?" + u.query) if u.query else ""))
                    body = outer.captures.get(m.group(2), {}).get(m.group(1)) if m else None
                    if isinstance(body, tuple):
                        self.send_response(302)
                        self.send_header("Location", body[1].replace("ARCHIVE", outer.url))
                        self.end_headers()
                        return
                    if body is None:
                        self.send_response(404)
                        self.end_headers()
                        return
                self.send_response(200)
                self.end_headers()
                self.wfile.write(body)

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
        self.url = f"http://127.0.0.1:{self.server.server_address[1]}"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def close(self):
        self.server.shutdown()
        self.server.server_close()


class TestCorpusUnits(unittest.TestCase):
    """The parts of bin/cc_f3_corpus.py that need no project."""

    M = corpus_module()

    def refusal(self, u):
        return self.M["seed_refusal"](self.M["normal_url"](u))

    def test_seed_refusals(self):
        refused = ("https://gitlab.com/apparmor/apparmor", "https://gitlab.com/a/b/c", "https://github.com/a",
                   "https://github.com/a/b", "https://github.com/a/b.git/", "git://example.org/x",
                   "ssh://example.org/x", "https://git.kernel.org/pub/scm/linux", "https://git.sr.ht/~a/b",
                   "https://codeberg.org/a/b",
                   # canonical forms (review 1 of #159, finding 4)
                   "https://github.com./a/b", "https://www.github.com/a/b", "https://github.com/a/b/x/..",
                   "https://GITHUB.com/a/b")
        for u in refused:
            with self.subTest(u=u):
                self.assertEqual(self.refusal(u), "seed-is-repository")
        denied = ("https://gitlab.com/a/b/-/blob/main/x.c", "https://gitlab.com/a/b/-/issues/3",
                  "https://github.com/a/b/blob/main/x", "https://lore.kernel.org/x", "https://lists.x.org/y",
                  "https://patchwork.kernel.org/p", "https://marc.info/?l=x", "https://x.org/pipermail/y/z",
                  "https://docs.kernel.org/driver-api/x.html", "https://pastebin.com/abc",
                  "https://github.com/a/b/%62lob/main/x.c", "https://github.com/a/b/Blob/main/x.c",
                  "https://lore.kernel.org./x", "https://codeberg.org/a/b/src/branch/main/x.c",
                  "https://bitbucket.org/a/b/src/master/x.c", "https://cgit.example.org/p/plain/x.c",
                  "https://git.example.org/?p=x.git;a=blob;f=y.c", "https://elixir.bootlin.com/linux/latest/source/x",
                  "https://api.github.com/repos/a/b", "https://raw.github.com/a/b/x", "https://lkml.org/lkml/1",
                  "https://groups.google.com/g/x", "https://github.com/a/b/archive/v1.zip")
        for u in denied:
            with self.subTest(u=u):
                self.assertIn(self.refusal(u), ("denied host", "denied path"))
        for u, word in (("ftp://example.org/x", "seed-scheme"), ("file:///etc/passwd", "seed-scheme"),
                        ("https://user:pw@example.org/x", "seed-host"), ("https://example.org:8443/x", "seed-host"),
                        ("https://127.0.0.1/x", "seed-host"), ("https://[::1]/x", "seed-host")):
            with self.subTest(u=u):
                self.assertEqual(self.refusal(u), word)
        for u in ("https://apparmor.net", "https://gitlab.com/apparmor/apparmor/-/wikis/home",
                  "https://github.com/a/b/wiki/Page", "https://docs.kernel.org/admin-guide/LSM/apparmor.html"):
            with self.subTest(u=u):
                self.assertIsNone(self.refusal(u))

    def test_urls(self):
        self.assertEqual(self.M["normal_url"]("apparmor.net"), "https://apparmor.net")
        self.assertEqual(self.M["normal_url"]("HTTPS://Example.ORG/a/#x"), "https://example.org/a")
        w = self.M["wiki_repository"]
        self.assertEqual(w("https://gitlab.com/apparmor/apparmor/-/wikis/home"),
                         "https://gitlab.com/apparmor/apparmor.wiki.git")
        self.assertEqual(w("https://github.com/a/b/wiki/Page"), "https://github.com/a/b.wiki.git")
        for bad in ("https://gitlab.com/apparmor/apparmor", "https://127.0.0.1:61400/internal/svc/-/wikis/home",
                    "https://gitlab.example.org/g/p/-/wikis/home", "https://user:pw@gitlab.com/a/b/-/wikis/home",
                    "https://gitlab.com:444/a/b/-/wikis/home", "http://gitlab.com/a/b/-/wikis/home",
                    "https://gitlab.com/a/../b/-/wikis/home"):
            with self.subTest(bad=bad):
                self.assertIsNone(w(bad))
        self.assertIsNone(self.M["wiki_repository_of"]("https://internal.corp/a.wiki.git"))
        self.assertEqual(self.M["wiki_documents"]("https://gitlab.com/a/b.git", None), "repository")
        self.assertEqual(self.M["crawl_links"]("https://x.org/docs/index.html",
                                               ["a.html", "/docs/b.html", "/other/c.html", "https://y.org/docs/d"]),
                         ["https://x.org/docs/a.html", "https://x.org/docs/b.html"])
        many = [f"/docs/p{i}.html" for i in range(300)]
        self.assertEqual(len(self.M["crawl_links"]("https://x.org/docs/", many)), self.M["MAX_CRAWL"])

    def test_maintainers(self):
        text = (DEPTH3_FIX / "tree/MAINTAINERS").read_text()
        entries = self.M["maintainer_entries"](text)
        hit = [e for e in entries if any(self.M["pattern_matches"](f, "toyguard") for f in e.get("F", []))]
        self.assertEqual(len(hit), 1)
        self.assertEqual(hit[0]["W"], ["toyguard.example.org"])
        self.assertFalse(self.M["pattern_matches"]("other/", "toyguard"))

    def test_normal_form(self):
        raw = "Title\r\n\r\n\r\n# One  \ntext\n\n\n## Two\nmore\u0065\u0301\n"
        nf = self.M["normal_form"](raw)
        self.assertEqual(nf, "Title\n\n§1\n# One\ntext\n\n§2\n## Two\nmore\u00e9\n")
        self.assertEqual(self.M["normal_form"](nf), nf)
        self.assertEqual(self.M["normal_form"]("§7\n# x\n"), "§1\n# x\n")

    def test_checks(self):
        c, k = self.M["checked"], self.M["kind_of"]
        self.assertEqual(c(b"<html>tiny</html>", "html"), "challenge")
        self.assertEqual(c(b"<html>" + b"x" * 3000 + b"cf-chl</html>", "html"), "challenge")
        self.assertEqual(c(b"x", None), "type")
        self.assertEqual(c(b"x" * (self.M["MAX_BYTES"] + 1), "text"), "size")
        self.assertIsNone(c(b"<html>" + b"x" * 3000 + b"</html>", "html"))
        # The type by the bytes (finding 6).
        self.assertEqual(k(b"%PDF-1.7 ..."), "pdf")
        self.assertEqual(k(b"<!DOCTYPE html><html>"), "html")
        self.assertEqual(k("a text é\n".encode()), "text")
        self.assertIsNone(k(b"PK\x03\x04\0\0zip"))
        self.assertIsNone(k(b"\xff\xfe not utf-8"))
        self.assertEqual(self.M["license_of"]("licensed under CC BY-SA 4.0"), "open")
        self.assertEqual(self.M["license_of"]("no words"), "unknown")

    def test_text_bounds(self):
        with tempfile.TemporaryDirectory() as t:
            rec = self.M["Record"](str(Path(t) / "p"))
            short = self.M["document"](rec, "K1", "tree:x", b"a few words only\n", "s")
            self.assertEqual(short["status"], "blocked size")
            big = self.M["document"](rec, "K1", "tree:y", ("word " * 600000).encode(), "s")
            self.assertEqual(big["status"], "blocked size")
            ok = self.M["document"](rec, "K1", "tree:z", ("word " * 200).encode(), "s")
            self.assertEqual(ok["status"], "quarantined unfiltered")

    def test_neutral_git(self):
        """The corpus's git reads no configuration of the user: an insteadOf
        in GIT_CONFIG_COUNT or in ~/.gitconfig is not seen (finding 2)."""
        with tempfile.TemporaryDirectory() as t:
            saved = dict(os.environ)
            try:
                os.environ.update(GIT_CONFIG_COUNT="1", GIT_CONFIG_KEY_0="url.file:///x/.insteadOf",
                                  GIT_CONFIG_VALUE_0="https://gitlab.com/", GIT_CONFIG_PARAMETERS="'a.b=c'")
                r = self.M["git_neutral"]("config", "--list", "--show-origin", cwd=t)
            finally:
                os.environ.clear()
                os.environ.update(saved)
            self.assertNotIn(b"insteadof", r.stdout.lower())
            self.assertNotIn(b"a.b=c", r.stdout)


class CorpusBase(Base):
    """A format-3 project with the depth3 fixture as its tree, a local
    archive and a local wiki."""

    def project(self, *extra):
        self._projects = getattr(self, "_projects", 0) + 1
        d, _ = self.gen("zqx-c" if self._projects == 1 else f"zqx-c{self._projects}", "--depth-format", "3", *extra)
        shutil.copytree(DEPTH3_FIX / "tree", d / "src")
        (d / "p-cc7").mkdir()
        lines = []
        for p in sorted((d / "src").rglob("*")):
            if p.is_file():
                lines.append(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(d / 'src')}\n")
        (d / "p-cc7/baseline.sha256").write_text("".join(lines))
        toe = {"toe_name": "toyguard", "source_dir": "src", "scope_dir": "toyguard",
               "baseline": {"kind": "sha256", "anchor": "p-cc7/baseline.sha256", "files": len(lines)}}
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "the tree")
        return d

    def wiki(self):
        """The wiki at the tests' forge: one commit before the cut-off, one
        after it (a page that must not be taken)."""
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/toyguard/toyguard.wiki.git"
        work = self.tmp / "wiki-work"
        work.mkdir()
        for p in (DEPTH3_FIX / "corpus/wiki").iterdir():
            shutil.copy2(p, work / p.name)
        self.git(work, "init", "-q", "-b", "main")
        for date, files in (("2026-01-01T00:00:00Z", None), (None, {"Later.md": "# Later\n" + "word " * 200})):
            for name, text in (files or {}).items():
                (work / name).write_text(text)
            self.git(work, "add", "-A")
            env = dict(self.env())
            if date:
                env.update(GIT_COMMITTER_DATE=date, GIT_AUTHOR_DATE=date)
            subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "wiki"],
                           cwd=str(work), check=True, capture_output=True, env=env)
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        self.git(repo, "config", "uploadpack.allowFilter", "true")
        return {"CC_CORPUS_FORGE": f"file://{forge}"}

    def archive(self):
        site = "https://toyguard.example.org"
        caps = {site: {SNAPSHOT: (DEPTH3_FIX / "corpus/home.html").read_bytes(),
                       "20990101000000": b"<html>a capture after the cut-off</html>"},
                f"{site}/docs/policy.html": {SNAPSHOT: (DEPTH3_FIX / "corpus/policy.html").read_bytes()},
                f"{site}/src/toyguard.c": {SNAPSHOT: b"int main(void) { return 0; }\n"},
                f"{site}/docs/moved.html": {SNAPSHOT: ("redirect", f"ARCHIVE/web/20990101000000id_/{site}/docs/moved.html")},
                f"{site}/docs/away.html": {SNAPSHOT: ("redirect", "http://127.0.0.1:9/elsewhere")}}
        a = Archive(caps)
        self.addCleanup(a.close)
        return a

    def corpus(self, d):
        text = (d / "p-intent/CORPUS.tsv").read_text().split("\n")
        head = text[0].split("\t")
        return [dict(zip(head, l.split("\t"))) for l in text[1:] if l]

    def lint(self, d, **env):
        return self.run_in(d, "bin/cc-lint.sh", "--corpus", "p", **env)

    NAMES = "lsm\nprofile_allows\ntoyguard_file_open\ntoyguard_main\n"

    def filter(self, d, names=None):
        (d / "p-cc7/repro").mkdir(parents=True, exist_ok=True)
        (d / "p-cc7/repro/names.txt").write_text(names or self.NAMES)
        for cmd in ("filter", "candidates"):
            r = self.run_in(d, "bin/cc-corpus.sh", cmd, "p")
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        return r

    def fails(self, r):
        return sorted(l for l in r.stdout.split("\n") if l.startswith("FAIL"))

    def add_tree_file(self, d, rel, text):
        """A file of the pristine tree, with its line in the baseline."""
        p = d / "src" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)
        base = d / "p-cc7/baseline.sha256"
        lines = [l for l in base.read_text().splitlines(True) if not l.endswith(f"  {rel}\n")]
        base.write_text("".join(lines) + f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {rel}\n")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", f"the tree: {rel}")


class TestCorpus(CorpusBase):
    """bin/cc-corpus.sh and bin/cc-lint.sh --corpus (revision 2)."""

    def test_tree_only(self):
        """Without target_public no request leaves the machine: the in-tree
        documents (K7, one level of links) and the seeds, blocked."""
        d = self.project()
        a = self.archive()
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(a.hits, [])
        rows = self.corpus(d)
        k7 = {r["locator"]: r["status"] for r in rows if r["class"] == "K7"}
        self.assertEqual(k7, {"tree:src/Documentation/lsm.rst": "quarantined unfiltered",
                              "tree:src/toyguard/README.md": "quarantined unfiltered"})
        seeds = {r["locator"]: r["status"] for r in rows if r["locator"].startswith("seed:")}
        self.assertEqual(seeds["seed:https://gitlab.com/toyguard/toyguard"], "blocked seed-is-repository")
        self.assertEqual(seeds["seed:https://toyguard.example.org"], "blocked not-public")
        st = (d / "p-intent/corpus-seeds.tsv").read_text()
        self.assertIn("K1\thttps://toyguard.example.org\ttree", st)
        self.assertNotIn("issues", st, "B:, T: and C: lines are never read")
        self.assertNotIn("other.example.org", st, "only the entry of the scope")
        r = self.lint(d)
        self.assertEqual(r.returncode, 1)
        self.assertIn("FAIL C-S1 corpus: not re-fetched", r.stdout)
        self.assertIn("FAIL C-S3 D1: not filtered", r.stdout)
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        r = self.lint(d)
        self.assertEqual([l for l in self.fails(r) if "not approved" not in l],
                         ["FAIL C-S7 corpus: 3 candidate sentences (under 100); hold corpus-thin"],
                         "the fixture's corpus is thin: every other rule holds, but for its approval")
        self.assertIn("FAIL C-S1 corpus: not approved", r.stdout)
        # A changed copy is found.
        txt = next(p for p in (d / "p-intent/corpus").iterdir() if re.fullmatch(r"D\d+\.txt", p.name))
        txt.write_text(txt.read_text() + "edited\n")
        self.assertIn("sha256 mismatch (text)", self.lint(d).stdout)

    def test_the_gate_and_the_seeds_are_the_pins(self):
        """target_public and the declared seeds are read at the pin, and the
        MAINTAINERS file only when it is the baseline's (review 1 of #159,
        finding 1): edits of the work tree give no request and no seed."""
        d = self.project()
        a = self.archive()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m.update(target_public=True, corpus_seeds=[{"class": "K1", "url": "https://chosen.example.net/page"}])
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        with open(d / "src/MAINTAINERS", "a") as f:
            f.write("\nCHOSEN\nW:\thttps://chosen.example.net/other\nF:\ttoyguard/\n")
        self.git(d, "commit", "-qam", "edits of the campaign")
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(a.hits, [], "no request leaves the machine")
        self.assertIn("not the baseline's file", r.stderr)
        st = (d / "p-intent/corpus-seeds.tsv").read_text()
        self.assertNotIn("chosen.example.net", st)
        self.assertNotIn("toyguard.example.org\ttree", st, "no W: seed from a MAINTAINERS that is not the baseline's")

    def test_public(self):
        """A public target: the W: seed's snapshot before the cut-off (not the
        later capture), its crawl under the path prefix without the denied
        link, the wiki at its last commit before the cut-off, the redirects
        refused; every fetched document quarantined; the seams fail."""
        d = self.project("--target-public", "--corpus-seed", "K4=https://papers.example.org/toyguard.pdf",
                         "--corpus-seed", "K3=https://toyguard.example.org/docs/moved.html",
                         "--corpus-seed", "K3=https://toyguard.example.org/docs/away.html")
        a, g = self.archive(), self.wiki()
        env = dict(g, CC_CORPUS_ARCHIVE=a.url)
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", **env)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        rows = self.corpus(d)
        by = {r["locator"]: r for r in rows}
        self.assertEqual(by[f"archive:{SNAPSHOT}:https://toyguard.example.org"]["status"], "quarantined unfiltered")
        self.assertNotIn("archive:20990101000000:https://toyguard.example.org", by)
        self.assertEqual(by[f"archive:{SNAPSHOT}:https://toyguard.example.org/docs/policy.html"]["status"],
                         "quarantined unfiltered")
        self.assertFalse([h for h in a.hits if "/src/toyguard.c" in h], "a denied link is never requested")
        wiki = [r for r in rows if r["locator"].startswith("git:https://gitlab.com/toyguard/toyguard.wiki.git@")]
        self.assertEqual(sorted(r["locator"].rsplit(":", 1)[1] for r in wiki), ["Audit.md", "home.md"],
                         "the wiki at its last commit before the cut-off, not its HEAD")
        self.assertEqual({r["license"] for r in wiki if r["locator"].endswith("home.md")}, {"open"})
        self.assertEqual(by["seed:https://papers.example.org/toyguard.pdf"]["status"], "blocked no-snapshot")
        self.assertEqual(by["seed:https://gitlab.com/toyguard/toyguard"]["status"], "blocked seed-is-repository")
        self.assertEqual(by["seed:https://toyguard.example.org/docs/moved.html"]["status"], "blocked after-cut-off")
        self.assertEqual(by["seed:https://toyguard.example.org/docs/away.html"]["status"], "blocked redirect")
        self.assertFalse([h for h in a.hits if "gitlab.com/toyguard/toyguard&" in h or
                          h.endswith("gitlab.com/toyguard/toyguard")], "a refused seed is never requested")
        texts = [p.read_text() for p in (d / "p-intent/corpus").glob("D*.txt")]
        self.assertTrue(any("§1\n# toyguard" in t for t in texts), "the anchors of the normal form")
        self.assertIn("/D", (d / "p-intent/corpus/.gitignore").read_text(), "unknown licences stay local")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch", **env).returncode, 0)
        self.filter(d)
        r = self.lint(d)
        self.assertEqual(r.returncode, 1)
        self.assertEqual([l for l in self.fails(r) if not l.startswith(("FAIL C-S7", "FAIL C-S1 corpus: not approved"))],
                         sorted([
            "FAIL C-S1 corpus: re-fetched through a seam of the tests (archive,forge)",
            f"FAIL C-S2 corpus: fetched from {a.url}, not the public archive https://web.archive.org",
            f"FAIL C-S2 corpus: cloned from {g['CC_CORPUS_FORGE']}, a stand-in for the forges"]),
            "the tests' seams are recorded and failed")

    def test_age_and_cut_off(self):
        """The age may only be raised; the lint computes the cut-off from the
        pin, whatever corpus-fetch.json says (finding 3)."""
        d = self.project()
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_AGE="0")
        self.assertEqual(r.returncode, 2)
        self.assertIn("may only raise it", r.stderr)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_AGE="30").returncode, 0)
        meta = json.loads((d / "p-intent/corpus-fetch.json").read_text())
        self.assertEqual(meta["age"], 30)
        meta["cutoff"] = "20990101000000"
        (d / "p-intent/corpus-fetch.json").write_text(json.dumps(meta))
        self.assertIn("FAIL C-S2 corpus: fetched with the cut-off 20990101000000", self.lint(d).stdout)
        meta.update(cutoff="20000101000000", pin="0" * 40)
        (d / "p-intent/corpus-fetch.json").write_text(json.dumps(meta))
        self.assertIn("FAIL C-S2 corpus: fetched for the pin 000000000000", self.lint(d).stdout)

    def test_type_by_bytes(self):
        """An in-tree document that is not text by its bytes is blocked."""
        d = self.project()
        p = d / "src/toyguard/notes.txt"
        p.write_bytes(b"toyguard \xff\xfe\0 binary")
        base = d / "p-cc7/baseline.sha256"
        base.write_text(base.read_text() + f"{hashlib.sha256(p.read_bytes()).hexdigest()}  toyguard/notes.txt\n")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "a binary note")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        by = {r["locator"]: r["status"] for r in self.corpus(d)}
        self.assertEqual(by.get("tree:src/toyguard/notes.txt"), "blocked type")

    def test_cut_off_and_locators(self):
        """A snapshot after the cut-off, a git locator that is no wiki, and a
        denied path in a held row are C-S2 FAIL lines; a row without an
        immutable locator is C-S0."""
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        f = d / "p-intent/CORPUS.tsv"
        lines = f.read_text().split("\n")
        head, first = lines[0], lines[1].split("\t")
        extra = []
        for i, loc in enumerate(("archive:29990101000000:https://toyguard.example.org",
                                 "git:https://gitlab.com/toyguard/toyguard.git@" + "a" * 40 + ":x.md",
                                 f"archive:{SNAPSHOT}:https://gitlab.com/toyguard/toyguard/-/blob/main/x.c",
                                 "https://toyguard.example.org",
                                 "git:https://internal.corp/a.wiki.git@" + "b" * 40 + ":x.md"), 90):
            row = list(first)
            row[0], row[2], row[3] = f"D{i}", "quarantined unfiltered", loc
            row[6] = "-"
            extra.append("\t".join(row))
        f.write_text("\n".join([head] + lines[1:-1] + extra) + "\n")
        out = self.lint(d).stdout
        self.assertIn("FAIL C-S2 D90: after cut-off", out)
        self.assertIn("FAIL C-S2 D91: repository", out)
        self.assertIn("FAIL C-S2 D92: denied path", out)
        self.assertIn("FAIL C-S0 D93: no immutable locator", out)
        self.assertIn("FAIL C-S2 D94: repository", out)

    def test_scout_and_usage(self):
        d = self.project()
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_SCOUT="1")
        self.assertEqual(r.returncode, 1)
        self.assertIn("scout-unavailable", r.stderr)
        r = self.run_in(d, "bin/cc-corpus.sh", "nonsense", "p")
        self.assertEqual(r.returncode, 2)

    def test_flags_and_profile(self):
        r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--target-public", "no")
        self.assertEqual(r.returncode, 2)
        self.assertIn("only valid with --depth-format 3", r.stderr)
        r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--depth-format", "3", "--corpus-seed",
                        "K9=https://x.org", "no")
        self.assertEqual(r.returncode, 2)
        d = self.project("--target-public", "--corpus-seed", "K2=https://man.example.org/toyguard.5.html")
        m = json.loads((d / "config/auto-wp.json").read_text())
        self.assertEqual((m["target_public"], m["corpus_seeds"]),
                         (True, [{"class": "K2", "url": "https://man.example.org/toyguard.5.html"}]))
        two, _ = self.gen("zqx-two")
        self.assertNotIn("corpus_seeds", json.loads((two / "config/auto-wp.json").read_text()))
        # toe.json depth_format_revision (C-C0): compared with the pin in a profile of format 3.
        toe = json.loads((d / "p-cc7/toe.json").read_text())
        toe["depth_format"] = 3
        toe["depth_format_revision"] = REVNUM - 1
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        out = self.run_in(d, "bin/cc-lint.sh", "--state", "p").stdout
        self.assertIn(f"toe.json: depth_format_revision is {REVNUM - 1} while the skill pin gives {REVNUM}", out)
        toe["depth_format_revision"] = REVNUM
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.assertNotIn("depth_format_revision", self.run_in(d, "bin/cc-lint.sh", "--state", "p").stdout)


class TestCorpusFilter(CorpusBase):
    """Revision 3: the leak filter, the candidates, the budget, and rules
    C-S3, C-S4, C-S7 (spec 3.4, 3.5, 4.2 step A)."""

    M = corpus_module()

    def test_leaks(self):
        pats = self.M["name_patterns"](["toyguard_file_open", "profile_allows", "aa_change_hat", "lsm"])
        leaks = self.M["leaks"]
        for para, why in (("Calls toyguard_file_open on every open.", "name"),
                          ("It asks profile_allows (the path).", "name"), ("It asks lsm (the path).", "call"),
                          ("See aa_change_hat(2).", "name"), ("lsm(x) decides.", "call"),
                          ("#include <linux/lsm.h>", "shape"), ("the pointer f->op is read", "shape"),
                          ("a struct file *f is passed", "shape"), ("{ a; b; } { c; d; } { e; }", "shape"),
                          ("--- a/x.c\n+++ b/x.c", "shape")):
            with self.subTest(para=para):
                self.assertEqual(leaks(para, pats), why)
        for clean in ("A confined process may open a path only when its profile allows it.",
                      "The lsm framework calls each module.", "profile allows nothing by default"):
            with self.subTest(clean=clean):
                self.assertIsNone(leaks(clean, pats))
        text = "§1\n# Title\n\nclean words here\n\nCalls toyguard_file_open now.\n"
        staged, red, total = self.M["filter_text"](text, pats)
        self.assertEqual(staged, "§1\n# Title\n\nclean words here\n\n[redacted: 3 words]\n")
        self.assertEqual((red, total), (3, 9))

    def test_candidates_units(self):
        snts = self.M["sentences"]("§1\n# Head\n\nA process must not open it. Nothing here.\n\n§2\n## B\n\n"
                                   "[redacted: 4 words]\n\nThe module denies the rest! It is fine.\n")
        self.assertEqual(snts, [(1, "A process must not open it."), (1, "Nothing here."),
                                (2, "The module denies the rest!"), (2, "It is fine.")])
        kept = [s for _, s in snts if self.M["CANDIDATE"].search(s)]
        self.assertEqual(kept, ["A process must not open it.", "The module denies the rest!"])

    def test_filter_and_candidates(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        r = self.run_in(d, "bin/cc-corpus.sh", "filter", "p")
        self.assertEqual(r.returncode, 1)
        self.assertIn("no p-cc7/repro/names.txt", r.stderr)
        self.filter(d)
        rows = {r["locator"]: r for r in self.corpus(d)}
        readme = rows["tree:src/toyguard/README.md"]
        self.assertEqual(readme["status"], "quarantined unscreened")
        staged = (d / f"p-intent/corpus/{readme['id']}.staged.txt").read_text()
        self.assertEqual(hashlib.sha256(staged.encode()).hexdigest(), readme["staged-sha256"])
        cands = (d / "p-intent/candidates.tsv").read_text().split("\n")
        self.assertEqual(cands[0], "id\tcorpus-id\t§\tsentence")
        self.assertTrue(any("toyguard denies the request" in l for l in cands), cands)
        self.assertTrue(all(l.split("\t")[2].startswith("§") for l in cands[1:] if l))
        # A document more than 20% of which leaks is quarantined.
        self.add_tree_file(d, "toyguard/HACKING.md", "# Hacking toyguard\n\n" + "\n\n".join(
            ["The hook toyguard_file_open is called first; it reads f->mode."] * 30 +
            ["toyguard describes its profiles in plain words here, for readers of all kinds."] * 10) + "\n")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        hack = next(x for x in self.corpus(d) if x["locator"] == "tree:src/toyguard/HACKING.md")
        self.assertEqual(hack["status"], "quarantined redacted")

    def test_rules(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        rows = self.corpus(d)
        rid = next(r["id"] for r in rows if r["status"] == "quarantined unscreened")
        f = d / f"p-intent/corpus/{rid}.staged.txt"
        f.write_text(f.read_text() + "\nIt calls toyguard_file_open.\n")
        self.assertIn(f"FAIL C-S3 {rid}: the staged text is not the one recorded", self.lint(d).stdout)
        text = (d / "p-intent/CORPUS.tsv").read_text().replace(
            next(r["staged-sha256"] for r in rows if r["id"] == rid), hashlib.sha256(f.read_bytes()).hexdigest())
        (d / "p-intent/CORPUS.tsv").write_text(text)
        self.assertIn(f"FAIL C-S3 {rid}: name in staged text", self.lint(d).stdout)
        # C-S4: a seed the tree does not give, a scout seed.
        sf = d / "p-intent/corpus-seeds.tsv"
        sf.write_text(sf.read_text() + "K1\thttps://chosen.example.net\ttree\nK4\thttps://x.org/p\tscout\n")
        out = self.lint(d).stdout
        self.assertRegex(out, r"FAIL C-S4 seed \d+: seed tree \(https://chosen.example.net\) is not one")
        self.assertRegex(out, r"FAIL C-S4 seed \d+: seed scout")
        (d / "p-cc7/repro/names.txt").unlink()
        self.assertIn("FAIL C-S3 corpus: no names list", self.lint(d).stdout)

    def test_relevance_passes(self):
        """C-S7 at its bound: 100 candidate sentences that name the target pass."""
        d = self.project()
        readme = d / "src/toyguard/README.md"
        readme.write_text(readme.read_text() + "\n\n" + " ".join(
            f"Rule {i}: toyguard must deny request {i} of an unconfined caller." for i in range(1, 98)) + "\n")
        base = d / "p-cc7/baseline.sha256"
        base.write_text("".join(l if not l.endswith(" toyguard/README.md\n") else
                                f"{hashlib.sha256(readme.read_bytes()).hexdigest()}  toyguard/README.md\n"
                                for l in base.read_text().splitlines(True)))
        self.git(d, "commit", "-qam", "more documentation")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        r = self.lint(d)
        self.assertEqual([l.split()[1] for l in self.fails(r)], ["C-S1"], r.stdout)
        self.assertIn("FAIL C-S1 corpus: not approved", r.stdout, "only the approval, outside the campaign")
        n = sum(1 for l in (d / "p-intent/candidates.tsv").read_text().split("\n")[1:]
                if re.search(r"(?<![\w-])toyguard(?![\w-])", l, re.I))
        self.assertEqual(n, 100)
        self.assertEqual(self.run_in(d, "bin/cc-lint.sh", "--corpus", "p", CC_CORPUS_MIN="101").returncode, 1)
        r = self.run_in(d, "bin/cc-lint.sh", "--corpus", "p", CC_CORPUS_MIN="50")
        self.assertIn("may only raise the floor", r.stderr + r.stdout)

    def test_budget(self):
        """Documents are ranked by candidates per word; those past the caps of
        the pinned manifest are deferred, with their candidates."""
        d = self.project()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m["corpus_words"] = 250
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        e = self.tmp / "zqx-budget"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated, with a smaller budget")
        self.assertEqual(self.run_in(e, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(e)
        status = sorted(r["status"] for r in self.corpus(e) if r["class"] == "K7")
        self.assertEqual(status, ["deferred", "quarantined unscreened"])
        live = {r["id"] for r in self.corpus(e) if r["status"] == "quarantined unscreened"}
        ids = {l.split("\t")[1] for l in (e / "p-intent/candidates.tsv").read_text().split("\n")[1:] if l}
        self.assertTrue(ids <= live)

    @unittest.skipUnless(shutil.which("ctags") and "Universal Ctags" in subprocess.run(
        ["ctags", "--version"], capture_output=True, text=True).stdout, "needs Universal Ctags")
    def test_names(self):
        d = self.project()
        (d / "src/toyguard/main.c").write_text("struct tg_rule { int tg_mode; };\n#define TG_MAX 4\n"
                                              "static int tg_check(struct tg_rule *r) { return r->tg_mode; }\n")
        r = self.run_in(d, "bin/cc-corpus.sh", "names", "p")
        self.assertEqual(r.returncode, 0, r.stderr)
        names = (d / "p-cc7/repro/names.txt").read_text().split()
        for n in ("tg_rule", "tg_mode", "TG_MAX", "tg_check", "main.c", "main"):
            self.assertIn(n, names)


class TestCorpusCarried(CorpusBase):
    """The items of review 2 of #159 carried into F2b."""

    M = corpus_module()

    def test_hosts_after_unicode(self):
        r = lambda u: self.M["seed_refusal"](self.M["normal_url"](u))
        self.assertEqual(r("https://\uff47ithub.com/a/b"), "seed-is-repository")
        self.assertEqual(r("https://cs.github.com/?q=x"), "denied host")
        self.assertEqual(self.M["crawl_links"]("https://x.org/docs/", ["/docs/%2e%2e/secret/g.html",
                                                                      "/docs/ok.html"]),
                         ["https://x.org/docs/ok.html"])

    def test_ceiling(self):
        """git never reads the configuration of an enclosing repository."""
        d = self.tmp / "outer"
        d.mkdir()
        self.git(d, "init", "-q")
        self.git(d, "config", "url.https://127.0.0.1:9/.insteadOf", "https://gitlab.com/")
        inner = d / "tmp" / "work"
        inner.mkdir(parents=True)
        r = self.M["git_neutral"]("config", "--list", cwd=str(inner))
        self.assertNotIn(b"insteadof", r.stdout.lower())

    def test_protocols(self):
        """protocol.allow=never: without the tests' forge, a file: or ext:
        repository is refused."""
        with tempfile.TemporaryDirectory() as t:
            saved = os.environ.pop("CC_CORPUS_FORGE", None)
            try:
                for url in (f"file://{t}/x.git", "ext::sh -c touch% /tmp/zz"):
                    r = self.M["git_neutral"]("ls-remote", url, cwd=t)
                    with self.subTest(url=url):
                        self.assertNotEqual(r.returncode, 0)
                        self.assertIn(b"not allowed", r.stderr)
            finally:
                if saved is not None:
                    os.environ["CC_CORPUS_FORGE"] = saved

    def test_budget_and_deadline(self):
        budget = self.M["Budget"]()
        budget.requests = self.M["BUDGET"]["requests"]
        with self.assertRaises(self.M["Blocked"]) as cm:
            self.M["http_get"]("http://127.0.0.1:9/", budget)
        self.assertEqual(str(cm.exception), "budget")
        with tempfile.TemporaryDirectory() as t:
            rec = self.M["Record"](str(Path(t) / "p"))
            row = self.M["fetch_archived"](rec, budget, "K1", "https://x.org", None, "declared:1")
            self.assertIsNone(row)
            self.assertEqual(rec.rows[-1]["status"], "blocked budget")
        # The deadline per document: a server that trickles.
        import http.server
        import threading

        class Slow(http.server.BaseHTTPRequestHandler):
            def log_message(self, *a):
                pass

            def do_GET(self):
                self.send_response(200)
                self.end_headers()
                for _ in range(40):
                    try:
                        self.wfile.write(b"x" * 10)
                        self.wfile.flush()
                    except OSError:
                        return
                    time.sleep(0.1)

        srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Slow)
        threading.Thread(target=srv.serve_forever, daemon=True).start()
        self.addCleanup(srv.server_close)
        self.addCleanup(srv.shutdown)
        saved = self.M["DOC_SECONDS"]
        try:
            self.M["DOC_SECONDS"] = 1
            with self.assertRaises(self.M["Blocked"]) as cm:
                self.M["http_get"](f"http://127.0.0.1:{srv.server_address[1]}/")
            self.assertEqual(str(cm.exception), "timeout")
        finally:
            self.M["DOC_SECONDS"] = saved

    def test_archive_answers(self):
        """A redirect to another URL's capture is refused; a page that declares
        GitLab at a root is a forge; a blocked body is kept in 4 kB."""
        site = "https://toyguard.example.org"
        gl = b"<!doctype html><html><head><meta content=\"GitLab\" property=\"og:site_name\"></head><body>" + \
             b"<p>" + b"word " * 600 + b"</p></body></html>"
        caps = {f"{site}/docs/other.html": {SNAPSHOT: ("redirect", f"ARCHIVE/web/{SNAPSHOT}id_/{site}/docs/else.html")},
                f"{site}/docs/else.html": {SNAPSHOT: (DEPTH3_FIX / "corpus/policy.html").read_bytes()},
                "https://forge.example.org/group/project": {SNAPSHOT: gl},
                f"{site}/docs/huge.txt": {SNAPSHOT: b"\xff" * 50000}}
        a = Archive(caps)
        self.addCleanup(a.close)
        d = self.project("--target-public", "--corpus-seed", f"K3={site}/docs/other.html",
                         "--corpus-seed", "K1=https://forge.example.org/group/project",
                         "--corpus-seed", f"K3={site}/docs/huge.txt")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url).returncode, 0)
        by = {r["locator"]: r for r in self.corpus(d)}
        self.assertEqual(by[f"seed:{site}/docs/other.html"]["status"], "blocked redirect")
        gl_row = by[f"archive:{SNAPSHOT}:https://forge.example.org/group/project"]
        self.assertEqual(gl_row["status"], "blocked seed-is-repository")
        big = by[f"archive:{SNAPSHOT}:{site}/docs/huge.txt"]
        self.assertEqual((big["status"], big["bytes"]), ("blocked type", "50000"))
        self.assertEqual((d / f"p-intent/corpus/{big['id']}.bytes").stat().st_size, 4096)

    def test_wiki_bounds(self):
        """The review's wiki: a 30 MB binary, a 34 MB page and 300 pages. The
        binary is never fetched, the page stops at the bound, the pages are
        capped; a server that ignores the filter is refused."""
        work = self.tmp / "big-wiki"
        work.mkdir()
        (work / "big.bin").write_bytes(os.urandom(30 * 1024 * 1024))
        (work / "Huge.md").write_bytes(b"word " * (7 * 1024 * 1024))
        for i in range(300):
            (work / f"P{i:03}.md").write_text(f"# Page {i}\n" + "word " * 200)
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True,
                       env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/g/p.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{forge}"
            import datetime as dt
            before = dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc)
            self.assertEqual(self.M["wiki_documents"]("https://gitlab.com/g/p.wiki.git", before), "no-resolution",
                             "a server that does not allow the filter")
            self.git(repo, "config", "uploadpack.allowFilter", "true")
            budget = self.M["Budget"]()
            docs = self.M["wiki_documents"]("https://gitlab.com/g/p.wiki.git", before, budget)
        finally:
            os.environ.clear()
            os.environ.update(saved)
        names = [n for _, n, _, _ in docs]
        self.assertEqual(len(docs), self.M["MAX_WIKI_PAGES"])
        self.assertNotIn("big.bin", names)
        self.assertEqual(names[0], "Huge.md")
        self.assertEqual(len(docs[0][2]), self.M["MAX_BYTES"] + 1, "at most the bound and one byte are kept")
        self.assertLess(budget.bytes, 30 * 1024 * 1024, "the binary never came")
        self.assertGreater(budget.bytes, 200 * 1000, "the download of the pages counts in the budget")

    def test_corpus_age_flag(self):
        r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--depth-format", "3", "--corpus-age", "7", "no")
        self.assertEqual(r.returncode, 2)
        d, _ = self.gen("zqx-age", "--depth-format", "3", "--corpus-age", "30")
        self.assertEqual(json.loads((d / "config/auto-wp.json").read_text())["corpus_age"], 30)


class TestCorpusReview163(CorpusBase):
    """Review 1 of #163: the spellings of a name, the floor, the wiki's
    download, the crawl of a directory seed, ctags, the licence of a staged
    text."""

    M = corpus_module()
    NAMES3 = ["aa_change_hat", "aa_profile", "kmalloc"]
    SPELLINGS = ("the task calls aa\\_change\\_hat with the token",
                 "see \\fBaa_change_hat\\fP(2) for the call", "see \\fIaa_change_hat\\fR for it",
                 "the words here name aa&#95;change&#95;hat in a paragraph of twenty words or so, as text does",
                 "inline aa_<b>change</b>_hat here", "zero aa_change\u200b_hat width",
                 "joiner aa_change\u2060_hat", "soft aa_\u00adchange_hat hyphen", "wide aa\uff3fchange\uff3fhat",
                 "wide \uff41\uff41_change_hat", "a call `kmalloc`(size) here", "a call **kmalloc**(size) here",
                 "the aa_profiles of a task", "the __aa_change_hat helper", "AA_CHANGE_HAT in capitals")

    def test_spellings_through_leaks(self):
        pats = self.M["name_patterns"](self.NAMES3)
        for para in self.SPELLINGS:
            with self.subTest(para=para):
                self.assertIsNotNone(self.M["leaks"](para, pats))
        for diff in (" --- a/f.c +++ b/f.c @@ -1 +1 @@ -int x +int y", "    --- a/f.c\n    +++ b/f.c"):
            with self.subTest(diff=diff):
                self.assertEqual(self.M["leaks"](diff, pats), "shape")
        self.assertIsNone(self.M["leaks"]("a profile may change its hat", pats))

    ANGLES = ("When the count is < 16 the module calls aa_change_hat with the token, and a count > 64 is "
              "refused by the policy.",
              "Usage: tool <aa_profile> [options]",
              "The hook (see <https://x.org/doc/aa_change_hat>) must check the token.",
              "A list<aa_profile> is kept per task and must never be empty.")
    MORE = ("aa_change\u034f_hat", "aa_change\ufe0f_hat", "aa_change\u180b_hat", "aa_change\u3164_hat",
            "aa_change\u2800_hat", "see _kmalloc_(9)", "see __kmalloc__(9)", "in C:\\dir\\aa_profile here",
            "roff \\fBaa_profile\\fR and \\f(CWaa_change_hat\\fP",
            "[the hat](https://x.org/aa_change_hat) says", "a page aa%5Fchange%5Fhat.html")

    def test_names_between_angles_and_more(self):
        pats = self.M["name_patterns"](self.NAMES3)
        for para in self.ANGLES + self.MORE:
            with self.subTest(para=para):
                self.assertIsNotNone(self.M["leaks"](para, pats))
        for title in ("<aa_change_hat>", "Manual: a < b, aa_change_hat, c > d"):
            with self.subTest(title=title):
                self.assertTrue(self.M["name_in"](title, pats))
        # Through the HTML extractor: the entities decoded, the names between < and >.
        page = ("<!doctype html><html><body><p>When the count is &lt; 16 the module calls <code>aa_change_hat</code>"
                " with the token, and a count &gt; 64 is refused.</p><pre>tool &lt;aa_profile&gt; [options]</pre>"
                "</body></html>")
        text = self.M["normal_form"](self.M["extract"](page.encode(), "html")[0])
        staged, red, _ = self.M["filter_text"](text, pats)
        self.assertGreater(red, 0)
        self.assertFalse(self.M["name_in"](staged, pats))

    def test_the_macro_underscore(self):
        """A name of underscores alone (the macro `_`) is matched only as a
        call: Markdown's emphasis is not a name."""
        pats = self.M["name_patterns"](["_", "aa_profile"])
        self.assertIsNone(self.M["leaks"]("Every rule _must_ be read as _emphasis_ here.", pats))
        self.assertEqual(self.M["leaks"]("It prints _(\"text\") to the log.", pats), "call")

    def test_locator_path_and_query(self):
        lw = self.M["locator_words"]
        pats = self.M["name_patterns"](self.NAMES3)
        for loc in ("archive:20260101000000:https://x.org/man/aa_change_hat/index.html",
                    "archive:20260101000000:https://x.org/doc?fn=aa_change_hat&v=2",
                    "archive:20260101000000:https://x.org/aa%5Fchange%5Fhat.html",
                    "git:https://gitlab.com/g/p.wiki.git@" + "a" * 40 + ":dir/aa_profile/x.md"):
            with self.subTest(loc=loc):
                self.assertTrue(self.M["name_in"](lw(loc), pats))
        self.assertFalse(self.M["name_in"](lw("archive:20260101000000:https://x.org/docs/policy.html"), pats))

    def test_angles_through_cs3(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        f = d / f"p-intent/corpus/{row['id']}.staged.txt"
        clean = f.read_text()
        for para in self.ANGLES:
            with self.subTest(para=para):
                f.write_text(clean + "\n" + para + "\n")
                text = (d / "p-intent/CORPUS.tsv").read_text()
                cur = next(r["staged-sha256"] for r in self.corpus(d) if r["id"] == row["id"])
                (d / "p-intent/CORPUS.tsv").write_text(text.replace(cur, hashlib.sha256(f.read_bytes()).hexdigest()))
                self.assertIn(f"FAIL C-S3 {row['id']}: name in staged text", self.lint(d).stdout)

    def test_spellings_through_cs3(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        rows = self.corpus(d)
        row = next(r for r in rows if r["status"] == "quarantined unscreened")
        f = d / f"p-intent/corpus/{row['id']}.staged.txt"
        clean = f.read_text()
        for para in self.SPELLINGS:
            with self.subTest(para=para):
                f.write_text(clean + "\n" + para + "\n")
                text = (d / "p-intent/CORPUS.tsv").read_text()
                cur = next(r["staged-sha256"] for r in self.corpus(d) if r["id"] == row["id"])
                (d / "p-intent/CORPUS.tsv").write_text(text.replace(cur, hashlib.sha256(f.read_bytes()).hexdigest()))
                self.assertIn(f"FAIL C-S3 {row['id']}: name in staged text", self.lint(d).stdout)

    def test_title_and_locator(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        lines = (d / "p-intent/CORPUS.tsv").read_text().split("\n")
        head = lines[0].split("\t")
        cells = [dict(zip(head, l.split("\t"))) for l in lines[1:] if l]
        cells[0]["title"] = "aa_change_hat(2)"
        cells[1]["locator"] = "git:https://gitlab.com/toyguard/toyguard.wiki.git@" + "c" * 40 + ":aa_profile.md"
        (d / "p-intent/CORPUS.tsv").write_text("\n".join(["\t".join(head)] + ["\t".join(c[k] for k in head)
                                                                          for c in cells]) + "\n")
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        by = {r["id"]: r for r in self.corpus(d)}
        self.assertEqual(by[cells[0]["id"]]["title"], "[redacted]")
        self.assertEqual(by[cells[1]["id"]]["status"], "quarantined name-in-locator")
        text = (d / "p-intent/CORPUS.tsv").read_text().replace("[redacted]", "aa_change_hat(2)")
        (d / "p-intent/CORPUS.tsv").write_text(text)
        self.assertIn(f"FAIL C-S3 {cells[0]['id']}: name in the title or the locator", self.lint(d).stdout)

    def test_floor_never_lowered(self):
        """A pinned floor of 300: an invalid or lower CC_CORPUS_MIN ends the lint
        with exit 2, never a PASS on the default floor (finding 2)."""
        d = self.project()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m["corpus_min"] = 300
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        e = self.tmp / "zqx-floor"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated, with a floor of 300")
        readme = e / "src/toyguard/README.md"
        self.add_tree_file(e, "toyguard/README.md", readme.read_text() + "\n\n" + " ".join(
            f"Rule {i}: toyguard must deny request {i}." for i in range(1, 120)) + "\n")
        self.assertEqual(self.run_in(e, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(e)
        self.assertEqual(self.run_in(e, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        r = self.lint(e)
        self.assertEqual(r.returncode, 1)
        self.assertRegex(r.stdout, r"FAIL C-S7 corpus: \d+ candidate sentences \(under 300\)")
        for bad in ("5", "abc", "", "299"):
            with self.subTest(bad=bad):
                r = self.lint(e, CC_CORPUS_MIN=bad)
                self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
                self.assertNotIn("corpus: PASS", r.stdout)
        self.assertEqual(self.lint(e, CC_CORPUS_MIN="300").returncode, 1)

    def test_wiki_page_over_the_bound_is_not_downloaded(self):
        """A page whose packfile is larger than the size limit: the fetch of
        its blob is stopped by the limit, and the page gives no bytes; what
        came counts in the budget (finding 3)."""
        import base64
        work = self.tmp / "wiki-rand"
        work.mkdir()
        (work / "Random.md").write_bytes(base64.b64encode(os.urandom(24 * 1024 * 1024)))
        (work / "Small.md").write_text("# Small\n" + "word " * 300)
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True, env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/g/r.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        self.git(repo, "config", "uploadpack.allowFilter", "true")
        import datetime as dt
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{forge}"
            budget = self.M["Budget"]()
            docs = self.M["wiki_documents"]("https://gitlab.com/g/r.wiki.git",
                                            dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc), budget)
        finally:
            os.environ.clear()
            os.environ.update(saved)
        by = {n: (b, why) for _, n, b, why in docs}
        self.assertEqual(by["Random.md"], (None, "fetch"), "the limit stopped the download: no partial page")
        by = {n: b for n, (b, _) in by.items()}
        self.assertIn(b"word", by["Small.md"])
        self.assertGreater(budget.bytes, 0)
        self.assertLess(budget.bytes, self.M["MAX_BYTES"] + 2 * self.M["FSIZE_SLACK"])

    def test_a_large_page_is_read_to_the_bound_only(self):
        """A page of 256 MB of zero bytes compresses to almost nothing, so the
        size limit on the files git writes does not stop it: the read from
        git's pipe must stop at the bound, and the memory of the process must
        stay far under the page."""
        work = self.tmp / "wiki-zero"
        work.mkdir()
        with open(work / "Zero.md", "wb") as f:
            f.truncate(256 * 1024 * 1024)
        (work / "Small.md").write_text("# Small\n" + "word " * 300)
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True, env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        (work / "Zero.md").unlink()
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/g/z.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        self.git(repo, "config", "uploadpack.allowFilter", "true")
        # A fresh process, so that its peak memory is the read's.
        prog = f"""
import datetime, json, resource, sys
ns = {{"__name__": "cc_f3_corpus"}}
exec(compile(open({str(CORPUS_MOD)!r}).read(), "m", "exec"), ns)
b = ns["Budget"]()
orig, reads = ns["git_stream"], []
def wrap(*a, **k):
    r = orig(*a, **k)
    reads.append(r[2])
    return r
ns["git_stream"] = wrap
docs = ns["wiki_documents"]("https://gitlab.com/g/z.wiki.git",
                            datetime.datetime(2026, 6, 1, tzinfo=datetime.timezone.utc), b)
rss = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
rss = rss if sys.platform == "darwin" else rss * 1024
print(json.dumps({{"sizes": {{n: len(x) for _, n, x, _ in docs}}, "read": max(reads), "rss": rss}}))
"""
        r = subprocess.run([sys.executable, "-c", prog], capture_output=True, text=True,
                           env=dict(self.env(), CC_CORPUS_FORGE=f"file://{forge}"), timeout=600)
        self.assertEqual(r.returncode, 0, r.stderr)
        out = json.loads(r.stdout.strip().split("\n")[-1])
        bound = self.M["MAX_BYTES"] + 1
        self.assertEqual(out["sizes"]["Zero.md"], bound, "the page is kept to the bound")
        self.assertIn("Small.md", out["sizes"])
        # What was read from the pipe for the large page: the bound and one byte at most.
        self.assertLessEqual(max(out["read"], 0), bound)
        self.assertLess(out["rss"], 150 * 1024 * 1024, f"peak memory {out['rss']} for a page of 256 MB")

    def test_crawl_of_a_directory_seed(self):
        self.assertEqual(self.M["crawl_links"]("https://x.org/docs", ["/docs/ok.html", "/docs/%2e%2e/secret/g.html",
                                                                     "/secret/h.html", "/o.html"]),
                         ["https://x.org/docs/ok.html"])
        site = "https://toyguard.example.org"
        page = b"<!doctype html><html><body><p>" + b"word " * 500 + b"</p><a href=\"/docs/ok.html\">a</a>" + \
               b"<a href=\"/secret/h.html\">b</a></body></html>"
        caps = {f"{site}/docs/": {SNAPSHOT: page}, f"{site}/docs/ok.html": {SNAPSHOT: page},
                f"{site}/secret/h.html": {SNAPSHOT: page}}
        a = Archive(caps)
        self.addCleanup(a.close)
        d = self.project("--target-public", "--corpus-seed", f"K1={site}/docs/")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url).returncode, 0)
        self.assertTrue([h for h in a.hits if "docs/ok.html" in h])
        self.assertFalse([h for h in a.hits if "secret/h.html" in h], "outside the seed's directory")

    def stub_ctags(self, behaviour):
        fbin = self.tmp / f"ctags-{behaviour}"
        fbin.mkdir()
        (fbin / "ctags").write_text(f"""#!/bin/sh
[ "$1" = --version ] && {{ echo "Universal Ctags 6.0.0"; exit 0; }}
printf '%s\\n' "$@" > '{fbin}/argv'
case {behaviour} in
  ok) echo "tg_check function 3 toyguard/main.c static int tg_check(void)"; echo "TG_MAX macro 1 toyguard/main.c #define TG_MAX 4" ;;
  fail) echo "tg_check function 3 toyguard/main.c static int tg_check(void)"; echo "ctags: broken" >&2; exit 1 ;;
  empty) ;;
esac
""")
        (fbin / "ctags").chmod(0o755)
        return fbin

    def test_names_with_a_stub_ctags(self):
        """Runs everywhere (finding 6): the arguments, the exit code, and C files
        with no tag."""
        d = self.project()
        self.add_tree_file(d, "toyguard/main.c", "static int tg_check(void) { return 0; }\n")
        for behaviour, rc in (("ok", 0), ("fail", 1), ("empty", 1)):
            fbin = self.stub_ctags(behaviour)
            with self.subTest(behaviour=behaviour):
                r = self.run_in(d, "bin/cc-corpus.sh", "names", "p", PATH=f"{fbin}:{os.environ['PATH']}")
                self.assertEqual(r.returncode, rc, r.stdout + r.stderr)
                self.assertIn("--options=NONE", (fbin / "argv").read_text())
                if rc == 0:
                    names = (d / "p-cc7/repro/names.txt").read_text().split()
                    for n in ("tg_check", "TG_MAX", "main.c", "main"):
                        self.assertIn(n, names)

    def test_staged_text_of_unknown_licence_is_ignored(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        ign = (d / "p-intent/corpus/.gitignore").read_text()
        for r in self.corpus(d):
            if r["license"] not in ("open", "public-domain") and r["staged-sha256"] != "-":
                self.assertIn(f"/{r['id']}.staged.txt\n", ign)
        r = subprocess.run(["git", "status", "--porcelain", "--", "p-intent/corpus"], cwd=str(d), capture_output=True,
                           text=True)
        self.assertNotIn(".staged.txt", r.stdout)


def stub_git(tmp, name, script):
    """A stand-in `git` on PATH that runs script (sh), for the reads of
    git_stream; it ignores its arguments."""
    d = tmp / f"git-{name}"
    d.mkdir()
    (d / "git").write_text("#!/bin/sh\n" + script + "\n")
    (d / "git").chmod(0o755)
    return d


class TestCorpusSafeToStage(CorpusBase):
    """What must hold before a document of the corpus is staged: the reads of
    git bounded and killed, the filter's output recomputed by the lint, the
    fold and the seeds tightened."""

    M = corpus_module()
    NAMES3 = ["aa_change_hat", "aa_profile", "kmalloc"]

    def with_path(self, d):
        saved = os.environ["PATH"]
        os.environ["PATH"] = f"{d}:{saved}"
        self.addCleanup(os.environ.__setitem__, "PATH", saved)

    # --- the reads of git ---------------------------------------------------

    def test_listing_is_bounded(self):
        """A wiki whose top level has 100,000 entries: the listing is read to
        its bound only, the wiki is refused as `size`, and the memory of the
        process stays small."""
        work = self.tmp / "wide"
        self.git(self.tmp, "init", "-q", "--bare", str(work))
        blob = subprocess.run(["git", "hash-object", "-w", "--stdin"], cwd=str(work), input=b"# p\n" + b"w " * 200,
                              capture_output=True, check=True).stdout.decode().strip()
        tree_in = "".join(f"100644 blob {blob}\tP{i:06}.md\n" for i in range(100000)).encode()
        tree = subprocess.run(["git", "mktree"], cwd=str(work), input=tree_in, capture_output=True,
                              check=True).stdout.decode().strip()
        env = dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z", GIT_AUTHOR_DATE="2026-01-01T00:00:00Z",
                   GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@e", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@e")
        commit = subprocess.run(["git", "commit-tree", tree, "-m", "w"], cwd=str(work), capture_output=True,
                                check=True, env=env).stdout.decode().strip()
        self.git(work, "update-ref", "refs/heads/main", commit)
        self.git(work, "symbolic-ref", "HEAD", "refs/heads/main")
        self.git(work, "config", "uploadpack.allowFilter", "true")
        forge = self.tmp / "forge"
        (forge / "gitlab.com/g").mkdir(parents=True)
        shutil.move(str(work), str(forge / "gitlab.com/g/w.wiki.git"))
        prog = f"""
import datetime, json, resource, sys
ns = {{"__name__": "cc_f3_corpus"}}
exec(compile(open({str(CORPUS_MOD)!r}).read(), "m", "exec"), ns)
orig, reads = ns["git_stream"], []
def wrap(*a, **k):
    r = orig(*a, **k)
    reads.append((a[0][0], r[2]))
    return r
ns["git_stream"] = wrap
out = ns["wiki_documents"]("https://gitlab.com/g/w.wiki.git",
                           datetime.datetime(2026, 6, 1, tzinfo=datetime.timezone.utc), ns["Budget"]())
rss = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
rss = rss if sys.platform == "darwin" else rss * 1024
print(json.dumps({{"out": out if isinstance(out, str) else len(out), "reads": reads, "rss": rss}}))
"""
        r = subprocess.run([sys.executable, "-c", prog], capture_output=True, text=True,
                           env=dict(self.env(), CC_CORPUS_FORGE=f"file://{forge}"), timeout=600)
        self.assertEqual(r.returncode, 0, r.stderr)
        out = json.loads(r.stdout.strip().split("\n")[-1])
        self.assertEqual(out["out"], "size")
        listing = [n for cmd, n in out["reads"] if cmd == "ls-tree"]
        self.assertEqual(listing, [self.M["LISTING_BYTES"] + 1])
        self.assertLess(out["rss"], 120 * 1024 * 1024)

    def test_deadline_kills_the_group(self):
        """A git that hangs: the timer kills its whole process group at the
        deadline (the child it started too), and the read is not complete."""
        pidfile = self.tmp / "child.pid"
        self.with_path(stub_git(self.tmp, "hang", f"sleep 60 & echo $! > '{pidfile}'; wait"))
        start = time.monotonic()
        complete, out, n = self.M["git_stream"](["cat-file", "blob", "x"], str(self.tmp), 1000, 1)
        self.assertLess(time.monotonic() - start, 10)
        self.assertFalse(complete)
        pid = int(pidfile.read_text())
        time.sleep(0.2)
        with self.assertRaises(ProcessLookupError):
            os.kill(pid, 0)

    def test_kill_at_the_bound(self):
        """Past the bound the group is killed at once, not at the deadline."""
        self.with_path(stub_git(self.tmp, "flood", "trap '' PIPE; head -c 5000 /dev/zero; sleep 60"))
        start = time.monotonic()
        complete, out, n = self.M["git_stream"](["cat-file", "blob", "x"], str(self.tmp), 1000, 30)
        self.assertLess(time.monotonic() - start, 10, "killed at the bound, not at the deadline")
        self.assertEqual((complete, len(out), n), (False, 1001, 1001))

    def test_no_partial_page(self):
        """A git that writes part of a page and fails gives no page."""
        self.with_path(stub_git(self.tmp, "fail", "printf 'part of a page'; exit 1"))
        self.assertEqual(self.M["git_blob"]("x", str(self.tmp)), (None, "fetch"))

    def test_git_env_is_c_and_grouped(self):
        env = self.M["git_env"](str(self.tmp))
        self.assertEqual((env["LC_ALL"], env["LANG"]), ("C", "C"))
        pidfile = self.tmp / "pg"
        self.with_path(stub_git(self.tmp, "pg", f"ps -o pgid= -p $$ > '{pidfile}'; ps -o pgid= -p $PPID >> '{pidfile}'"))
        self.M["git_stream"](["x"], str(self.tmp), 100, 10)
        own, parent = pidfile.read_text().split()
        self.assertNotEqual(own, parent, "git leads a process group of its own")

    def test_budget_rows_and_refused_clone(self):
        """The pages left when the budget ends are rows; a clone refused by the
        server's answer is counted."""
        work = self.tmp / "three"
        work.mkdir()
        for i in range(3):
            (work / f"P{i}.md").write_text(f"# P{i}\n" + "word " * 200)
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True, env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/g/t.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        import datetime as dt
        before = dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc)
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{forge}"
            b = self.M["Budget"]()
            self.assertEqual(self.M["wiki_documents"]("https://gitlab.com/g/t.wiki.git", before, b), "no-resolution")
            self.assertGreater(b.bytes, 0, "the refused clone is counted")
            self.git(repo, "config", "uploadpack.allowFilter", "true")
            b = self.M["Budget"]()
            b.requests = self.M["BUDGET"]["requests"]
            docs = self.M["wiki_documents"]("https://gitlab.com/g/t.wiki.git", before, b)
        finally:
            os.environ.clear()
            os.environ.update(saved)
        self.assertEqual([(n, why) for _, n, _, why in docs], [("P0.md", "budget"), ("P1.md", "budget"),
                                                               ("P2.md", "budget")])

    def test_refused_clone_is_counted(self):
        """A server that ignores the filter sends a whole repository; the size
        limit stops the clone, git removes what arrived, and it still counts
        in the budget."""
        import base64
        import datetime as dt
        work = self.tmp / "heavy"
        work.mkdir()
        (work / "Random.md").write_bytes(base64.b64encode(os.urandom(24 * 1024 * 1024)))
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True, env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        forge = self.tmp / "forge"
        repo = forge / "gitlab.com/g/h.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{forge}"
            b = self.M["Budget"]()
            out = self.M["wiki_documents"]("https://gitlab.com/g/h.wiki.git",
                                           dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc), b)
        finally:
            os.environ.clear()
            os.environ.update(saved)
        self.assertEqual(out, "no-resolution")
        self.assertGreater(b.bytes, 1024 * 1024, "what arrived before the limit counts")

    # --- the fold and the patterns --------------------------------------------

    def test_more_spellings(self):
        pats = self.M["name_patterns"](self.NAMES3 + ["foo_bar", "list", "café_notes"])
        for para in ("aa_́change_hat here", "the [aa_change](https://x.org/u)_hat page",
                     "see [kmalloc](https://x.org/u)(9)", "roff \\fCaa_profile\\fR here", "in \\foo_bar path",
                     ".BR \\%aa_change_hat (2)", "about 100%aa_profile use", "if a < 2 then aa_<b>change</b>_hat and c > d",
                     "the café_notes file"):
            with self.subTest(para=para):
                self.assertIsNotNone(self.M["leaks"](para, pats))
        self.assertIsNone(self.M["leaks"]("it calls sys_set_robust_list() here", pats), "a common word after _")
        self.assertEqual(self.M["leaks"]("see _kmalloc_(9)", pats), "call")

    def test_hosts(self):
        r = lambda u: self.M["seed_refusal"](self.M["normal_url"](u))  # noqa: E731
        self.assertEqual(r("https://github%2ecom/a/b"), "seed-is-repository")
        self.assertEqual(r("https://" + "a" * 70 + ".example.org/x"), "seed-host")
        self.assertEqual(self.M["canonical"]("https://x.org//a/b")[2], "/a/b")

    def test_sentences(self):
        snts = [s for _, s in self.M["sentences"]("§1\n# H\n\n- a profile must deny\n- the rest is allowed\n\n"
                                                  "It ends. then another one.\n")]
        self.assertEqual(snts, ["a profile must deny", "the rest is allowed", "It ends.", "then another one."])

    def test_tree_locators_are_exempt(self):
        pats = self.M["name_patterns"](["README"])
        self.assertEqual(self.M["locator_words"]("tree:src/toyguard/README.md"), "tree:src/toyguard/README.md")
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d, "README\nREADME.md\n")
        st = {r["locator"]: r["status"] for r in self.corpus(d)}
        self.assertEqual(st["tree:src/toyguard/README.md"], "quarantined unscreened")
        self.assertIsNotNone(pats)

    # --- what the lint recomputes ---------------------------------------------

    def filtered_project(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        return d

    def set_cell(self, d, rid, key, value):
        lines = (d / "p-intent/CORPUS.tsv").read_text().split("\n")
        head = lines[0].split("\t")
        out = [lines[0]]
        for l in lines[1:]:
            if l:
                cells = dict(zip(head, l.split("\t")))
                if cells["id"] == rid:
                    cells[key] = value
                out.append("\t".join(cells[k] for k in head))
        (d / "p-intent/CORPUS.tsv").write_text("\n".join(out) + "\n")

    def test_lint_recomputes_the_filter(self):
        d = self.filtered_project()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        f = d / f"p-intent/corpus/{row['id']}.staged.txt"
        f.write_text(f.read_text().replace("toyguard", "toyguard and more words", 1))
        self.set_cell(d, row["id"], "staged-sha256", hashlib.sha256(f.read_bytes()).hexdigest())
        self.assertIn(f"FAIL C-S3 {row['id']}: the filtered text is not the one the filter gives", self.lint(d).stdout)
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        self.set_cell(d, row["id"], "status", "quarantined redacted")
        self.assertIn(f"FAIL C-S3 {row['id']}: status 'quarantined redacted'", self.lint(d).stdout)

    def test_lint_recomputes_the_candidates(self):
        d = self.filtered_project()
        cf = d / "p-intent/candidates.tsv"
        cf.write_text(cf.read_text() + "C99\tD1\t§1\ttoyguard must deny everything.\n")
        self.assertIn("FAIL C-S7 corpus: candidates.tsv or a budget status is not what", self.lint(d).stdout)
        self.filter(d, "\n".join(self.NAMES3) + "\n")
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        self.set_cell(d, row["id"], "status", "deferred")
        self.assertIn("FAIL C-S7 corpus: candidates.tsv or a budget status", self.lint(d).stdout)

    def test_refetch_key_covers_blocked(self):
        d = self.filtered_project()
        row = next(r for r in self.corpus(d) if r["status"].startswith("blocked"))
        self.set_cell(d, row["id"], "status", "quarantined unscreened")
        self.assertIn("FAIL C-S1 corpus: not re-fetched", self.lint(d).stdout)

    def test_locator_clause_of_cs3(self):
        d = self.filtered_project()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        self.set_cell(d, row["id"], "locator", "git:https://gitlab.com/t/t.wiki.git@" + "d" * 40 + ":aa_profile.md")
        self.assertIn(f"FAIL C-S3 {row['id']}: name in the title or the locator", self.lint(d).stdout)

    # --- seeds, links, ages -----------------------------------------------------

    def test_directory_seed_and_malformed_link(self):
        site = "https://toyguard.example.org"
        page = (b"<!doctype html><html><body><p>" + b"word " * 500 + b"</p><a href=\"/p/2.0/ok.html\">a</a>"
                b"<a href=\"/p/other.html\">b</a><a href=\"http://[server/x\">c</a></body></html>")
        caps = {f"{site}/p/2.0/": {SNAPSHOT: page}, f"{site}/p/2.0/ok.html": {SNAPSHOT: page},
                f"{site}/p/other.html": {SNAPSHOT: page}}
        a = Archive(caps)
        self.addCleanup(a.close)
        d = self.project("--target-public", "--corpus-seed", f"K1={site}/p/2.0/")
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn(f"K1\t{site}/p/2.0/\tdeclared", (d / "p-intent/corpus-seeds.tsv").read_text())
        self.assertTrue([h for h in a.hits if "p/2.0/ok.html" in h])
        self.assertFalse([h for h in a.hits if "p/other.html" in h], "outside the declared directory")
        self.assertTrue([x for x in self.corpus(d) if x["status"] == "blocked malformed-link"])

    def test_ages(self):
        r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--depth-format", "3", "--corpus-age", "13", "no")
        self.assertEqual(r.returncode, 2)
        r = self.autowp("--c", "--driver", "cc", "--harness", "none", "--corpus-age", "30", "no")
        self.assertEqual(r.returncode, 2)
        d = self.project()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m["corpus_age"] = 13
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        e = self.tmp / "zqx-age13"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated")
        r = self.run_in(e, "bin/cc-corpus.sh", "fetch", "p")
        self.assertEqual(r.returncode, 2)
        self.assertIn("at least 14", r.stderr)

    # --- both sides of each bound -------------------------------------------------

    def test_bounds(self):
        pats = self.M["name_patterns"](self.NAMES3)
        # 20% redacted stays unscreened; 21% is quarantined (through expected_filter).
        for red, word in ((20, None), (21, "quarantined redacted")):
            text = "\n\n".join(["clean " * 79 + "clean", "aa_profile " + "x " * (red - 2) + "x"] +
                               (["clean " * (100 - 80 - red - 1) + "clean"] if 100 - 80 - red > 0 else []))
            total = len(text.split())
            staged, n, got = self.M["expected_filter"]({"locator": "tree:x"}, text, pats)
            with self.subTest(red=red, total=total):
                self.assertEqual(n, red)
                self.assertEqual(got, word if red * 100 > 20 * total else None)
        # The density: 15 marks per 100 words passes, 16 is a code shape.
        for marks, want in ((15, None), (16, "shape")):
            para = " ".join(["w;" if i < marks else "w" for i in range(100)])
            with self.subTest(marks=marks):
                self.assertEqual(self.M["leaks"](para, pats), want)
        # The whole-word rule of a name with an underscore: inside a longer word
        # that does not start with it, no match.
        self.assertIsNone(self.M["leaks"]("the xaa_profile word", pats))


class TestCorpusRecordIntegrity(CorpusBase):
    """The record holds one row per line, and every kept row has a recorded
    text that C-S3 makes again."""

    M = corpus_module()

    def manifest_project(self, name, **keys):
        """A format-3 project whose pinned manifest holds keys."""
        d = self.project()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m.update(keys)
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        e = self.tmp / name
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated")
        return e

    def test_a_page_name_cannot_write_rows(self):
        """A wiki page whose name holds tabs and a line end is one blocked row,
        its name with those replaced; the record keeps one row per line."""
        g = self.wiki()
        repo = self.tmp / "forge/gitlab.com/toyguard/toyguard.wiki.git"
        blob = subprocess.run(["git", "hash-object", "-w", "--stdin"], cwd=str(repo), input=b"# x\n" + b"w " * 200,
                              capture_output=True, check=True).stdout.decode().strip()
        head = self.git(repo, "rev-parse", "HEAD").strip()
        listing = subprocess.run(["git", "ls-tree", "-z", head], cwd=str(repo), capture_output=True,
                                 check=True).stdout
        evil = "Note\tK1\tstaged\ttree:README.md\nD900\tK1\tstaged\ttree:README.md.md"
        tree = subprocess.run(["git", "mktree", "-z"], cwd=str(repo), input=listing + f"100644 blob {blob}\t{evil}".encode()
                              + b"\0", capture_output=True, check=True).stdout.decode().strip()
        env = dict(self.env(), GIT_COMMITTER_DATE="2026-01-02T00:00:00Z", GIT_AUTHOR_DATE="2026-01-02T00:00:00Z",
                   GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@e", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@e")
        commit = subprocess.run(["git", "commit-tree", tree, "-p", head, "-m", "a page"], cwd=str(repo),
                                capture_output=True, check=True, env=env).stdout.decode().strip()
        self.git(repo, "update-ref", "HEAD", commit)
        a = self.archive()
        d = self.project("--target-public")
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url, **g)
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = [l for l in (d / "p-intent/CORPUS.tsv").read_text().split("\n")[1:] if l]
        self.assertTrue(all(len(l.split("\t")) == 15 for l in lines), "one row per line, 15 cells each")
        rows = self.corpus(d)
        named = [x for x in rows if x["status"] == "blocked name"]
        self.assertEqual(len(named), 1)
        self.assertIn("Note?K1?staged?tree:README.md?D900", named[0]["locator"])
        self.assertFalse([x for x in rows if x["id"] == "D900"])

    def test_cell_counts(self):
        with tempfile.TemporaryDirectory() as t:
            rec = self.M["Record"](str(Path(t) / "p"))
            # A blocked row is cleaned; a kept one refuses the character.
            self.assertEqual(rec.add("K1", "blocked x", "seed:a\tb")["locator"], "seed:a?b")
            with self.assertRaises(ValueError):
                rec.add("K1", "quarantined unfiltered", "tree:a\tb")
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        f = d / "p-intent/CORPUS.tsv"
        lines = f.read_text().split("\n")
        f.write_text("\n".join(lines[:2] + [lines[1].replace("\t", "\textra\t", 1).replace("D1", "D77", 1)] +
                               lines[2:]))
        self.assertIn("FAIL C-S0 D77: a line of 16 cells, not 15", self.lint(d).stdout)
        # A shorter line too: 14 cells, which zip would have read as a row.
        cells = lines[1].split("\t")
        f.write_text("\n".join(lines[:2] + ["\t".join(["D78"] + cells[1:-1])] + lines[2:]))
        self.assertIn("FAIL C-S0 D78: a line of 14 cells, not 15", self.lint(d).stdout)

    def test_no_recorded_text(self):
        """A kept row whose text digest is removed, with a filtered text written
        by hand full of candidates and names: C-S3 fails, C-S7 counts nothing
        of it, and the corpus does not pass."""
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        f = d / f"p-intent/corpus/{row['id']}.staged.txt"
        f.write_text(" ".join(f"Rule {i}: toyguard must deny toyguard_file_open." for i in range(139)) + "\n")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "text-sha256", "-")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "staged-sha256", hashlib.sha256(f.read_bytes()).hexdigest())
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "candidates", "p").returncode, 0)
        r = self.lint(d)
        self.assertEqual(r.returncode, 1)
        self.assertIn(f"FAIL C-S3 {row['id']}: no recorded text", r.stdout)
        self.assertRegex(r.stdout, r"FAIL C-S7 corpus: [0-9] candidate sentences")
        # With its text file gone too, the row is still not counted (and the lint does not fail on it).
        (d / f"p-intent/corpus/{row['id']}.txt").unlink()
        r = self.lint(d)
        self.assertIn(f"FAIL C-S3 {row['id']}: no recorded text", r.stdout)
        self.assertNotIn("Traceback", r.stderr)

    def test_redacted_count_and_deferred_rows(self):
        d = self.manifest_project("zqx-def", corpus_words=250)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d, "\n".join(TestCorpusSafeToStage.NAMES3) + "\n")
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        rows = self.corpus(d)
        live = next(r for r in rows if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, live["id"], "redacted", "7")
        self.assertIn(f"FAIL C-S3 {live['id']}: the filtered text is not the one the filter gives", self.lint(d).stdout)
        self.filter(d, "\n".join(TestCorpusSafeToStage.NAMES3) + "\n")
        deferred = next(r for r in self.corpus(d) if r["status"] == "deferred")
        f = d / f"p-intent/corpus/{deferred['id']}.staged.txt"
        f.write_text(f.read_text() + "\nmore words\n")
        TestCorpusSafeToStage.set_cell(self, d, deferred["id"], "staged-sha256",
                                       hashlib.sha256(f.read_bytes()).hexdigest())
        self.assertIn(f"FAIL C-S3 {deferred['id']}: the filtered text is not the one the filter gives",
                      self.lint(d).stdout)

    def test_the_count_is_the_recomputed_one(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        cf = d / "p-intent/candidates.tsv"
        cf.write_text(cf.read_text() + "".join(f"C{90 + i}\tD1\t§1\ttoyguard must deny {i}.\n" for i in range(200)))
        out = self.lint(d).stdout
        self.assertIn("FAIL C-S7 corpus: 3 candidate sentences (under 100)", out)

    def test_caps_and_ranking(self):
        """The caps are inclusive, the candidate cap holds, and the denser
        document is kept first."""
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        per = {}
        for r in self.corpus(d):
            if r["status"] == "quarantined unscreened":
                staged = (d / f"p-intent/corpus/{r['id']}.staged.txt").read_text()
                n = sum(1 for _, s in self.M["sentences"](staged) if self.M["CANDIDATE"].search(s))
                per[r["locator"]] = (n, len(staged.split()))
        (dense, (dn, dw)), (sparse, _) = sorted(per.items(), key=lambda x: -x[1][0] / x[1][1])
        for keys, kept in (({"corpus_words": dw}, {dense}), ({"corpus_words": dw - 1}, set()),
                           ({"corpus_candidates": dn}, {dense})):
            e = self.manifest_project(f"zqx-cap-{len(self.tmp.name)}-{sorted(keys.items())[0][1]}-{sorted(keys)[0]}",
                                      **keys)
            self.assertEqual(self.run_in(e, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
            self.filter(e)
            got = {r["locator"] for r in self.corpus(e) if r["status"] == "quarantined unscreened"}
            with self.subTest(keys=keys):
                self.assertEqual(got, kept)

    def test_cs4_no_seed_row(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "class", "K1")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "seed", "tree:99")
        self.assertIn(f"FAIL C-S4 {row['id']}: seed tree:99 (no seed row)", self.lint(d).stdout)

    def test_listing_read_without_lazy_fetch_and_whole(self):
        """The listing is read with no lazy fetch, and one git did not end
        well is no listing."""
        self.wiki()
        import datetime as dt
        calls = []
        orig = self.M["git_stream"]

        def wrap(args, cwd, limit, seconds, lazy=True):
            calls.append((args[0], lazy))
            r = orig(args, cwd, limit, seconds, lazy=lazy)
            return (False, r[1], r[2]) if args[0] == "ls-tree" and mode[0] == "broken" else r
        mode = ["ok"]
        self.M["git_stream"] = wrap
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{self.tmp}/forge"
            before = dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc)
            docs = self.M["wiki_documents"]("https://gitlab.com/toyguard/toyguard.wiki.git", before)
            self.assertIsInstance(docs, list)
            self.assertIn(("ls-tree", False), calls)
            mode[0] = "broken"
            self.assertEqual(self.M["wiki_documents"]("https://gitlab.com/toyguard/toyguard.wiki.git", before),
                             "no-resolution")
        finally:
            self.M["git_stream"] = orig
            os.environ.clear()
            os.environ.update(saved)

    def test_timer_is_joined(self):
        joined = []
        real = threading.Timer

        class Timer(real):
            def join(self, *a):
                joined.append(True)
                return super().join(*a)
        import types as types_
        shim = types_.SimpleNamespace(Timer=Timer, Thread=threading.Thread, Event=threading.Event)
        saved = self.M["threading"]
        self.M["threading"] = shim
        try:
            self.M["git_stream"](["--version"], str(self.tmp), 1000, 10)
        finally:
            self.M["threading"] = saved
        self.assertEqual(joined, [True])

    def test_refused_clone_counts_the_limit(self):
        import base64
        import datetime as dt
        work = self.tmp / "heavy2"
        work.mkdir()
        (work / "Random.md").write_bytes(base64.b64encode(os.urandom(24 * 1024 * 1024)))
        self.git(work, "init", "-q", "-b", "main")
        self.git(work, "add", "-A")
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-qm", "w"], cwd=str(work),
                       check=True, capture_output=True, env=dict(self.env(), GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"))
        repo = self.tmp / "forge/gitlab.com/g/h2.wiki.git"
        repo.parent.mkdir(parents=True)
        self.git(self.tmp, "clone", "-q", "--bare", str(work), str(repo))
        saved = dict(os.environ)
        try:
            os.environ["CC_CORPUS_FORGE"] = f"file://{self.tmp}/forge"
            b = self.M["Budget"]()
            self.M["wiki_documents"]("https://gitlab.com/g/h2.wiki.git", dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc), b)
        finally:
            os.environ.clear()
            os.environ.update(saved)
        self.assertGreaterEqual(b.bytes, self.M["MAX_BYTES"] + self.M["FSIZE_SLACK"])

    def test_abbreviations(self):
        snts = [s for _, s in self.M["sentences"]("It holds e.g. this. then v1. 2 is out, etc. Fine here.\n")]
        self.assertEqual(snts, ["It holds e.g. this.", "then v1. 2 is out, etc.", "Fine here."])


class TestCorpusFromTheBytes(CorpusBase):
    """The recorded text is made again from the recorded bytes; a tree row
    is a document of the baseline; the refs of a wiki are read bounded."""

    M = corpus_module()

    def ready(self):
        d = self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        return d

    def test_invented_text_fails(self):
        """D1.txt replaced by invented sentences, its digest updated, filter,
        candidates and the re-fetch run again: the text is not the one its
        bytes give."""
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        t = d / f"p-intent/corpus/{row['id']}.txt"
        t.write_text(" ".join(f"Rule {i}: toyguard must deny request {i}." for i in range(139)) + "\n")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "text-sha256", hashlib.sha256(t.read_bytes()).hexdigest())
        self.filter(d)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        r = self.lint(d)
        self.assertEqual(r.returncode, 1)
        self.assertIn(f"FAIL C-S1 {row['id']}: the recorded text is not the one its bytes give", r.stdout)

    def test_the_fixture_texts_are_the_bytes(self):
        d = self.ready()
        self.assertNotRegex(self.lint(d).stdout, r"FAIL C-S1 D")

    def test_a_pdf_needs_its_extractor(self):
        why = self.M["reextract_problem"]({"extractor": "gs-0.0-txtwrite", "license": "unknown"}, b"%PDF-1.7 x", "text")
        self.assertIn("cannot be made again", why)

    def test_no_bytes_digest_fails(self):
        """A held row whose sha256 and bytes are `-`, its text invented with
        its digest updated, filter, candidates and the re-fetch run again:
        C-S0 fails it, C-S1 reads it, and the re-fetch refuses it."""
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        t = d / f"p-intent/corpus/{row['id']}.txt"
        t.write_text(" ".join(f"Rule {i}: toyguard must deny request {i}." for i in range(139)) + "\n")
        for k, v in (("sha256", "-"), ("bytes", "-"),
                     ("text-sha256", hashlib.sha256(t.read_bytes()).hexdigest())):
            TestCorpusSafeToStage.set_cell(self, d, row["id"], k, v)
        self.filter(d)
        r = self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch")
        self.assertEqual(r.returncode, 1)
        self.assertIn(row["id"], r.stdout)
        out = self.lint(d).stdout
        self.assertIn(f"FAIL C-S0 {row['id']}: no sha256 (-)", out)
        self.assertIn(f"FAIL C-S1 {row['id']}: sha256 mismatch", out)

    def test_kept_row_form(self):
        """Each cell and file C-S0 asks of a kept row."""
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        problem = self.M["kept_form_problem"]
        cwd = os.getcwd()
        os.chdir(d)
        try:
            self.assertIsNone(problem("p", row))
            for k, v, why in (("text-sha256", "-", "no text-sha256"), ("staged-sha256", "ab", "no staged-sha256"),
                              ("bytes", "-", "bytes or redacted"), ("redacted", "x", "bytes or redacted"),
                              ("extractor", "-", "not an extractor"), ("extractor", "strip-html-1", "not an extractor"),
                              ("license", "mine", "not a licence")):
                self.assertIn(why, problem("p", dict(row, **{k: v})), k)
            for ext in ("txt", "staged.txt") + (() if row["locator"].startswith("tree:") else ("bytes",)):
                f = d / f"p-intent/corpus/{row['id']}.{ext}"
                saved = f.read_bytes()
                f.unlink()
                self.assertIn("a file is missing", problem("p", row), ext)
                f.write_bytes(saved)
        finally:
            os.chdir(cwd)

    def test_the_size_is_the_bytes(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "bytes", str(int(row["bytes"]) + 1))
        self.assertIn(f"FAIL C-S1 {row['id']}: sha256 mismatch", self.lint(d).stdout)

    def test_deferred_rows_are_read(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "status", "deferred")
        t = d / f"p-intent/corpus/{row['id']}.txt"
        t.write_text(t.read_text() + "x")
        self.assertIn(f"FAIL C-S1 {row['id']}: sha256 mismatch (text)", self.lint(d).stdout)

    def test_the_extractor_is_compared(self):
        """A Markdown row whose extractor cell names another extractor, and
        an HTML row recorded by another Python: the text cannot be made."""
        md = b"# Title\n\n" + b"word " * 200 + b"\n"
        text = self.M["normal_form"](md.decode())
        for e in (self.M["HTML_EXTRACTOR"], "gs-10.0-txtwrite", "-"):
            why = self.M["reextract_problem"]({"extractor": e, "license": "unknown"}, md, text)
            self.assertIn("do not give a text with the extractor", why, e)
        self.assertIsNone(self.M["reextract_problem"]({"extractor": "markdown-as-is", "license": "unknown"}, md, text))
        page = b"<html><body><p>" + b"word " * 500 + b"</p></body></html>"
        got, ext, _, _ = self.M["extract"](page, "html")
        self.assertEqual(ext, f"strip-html-1-py{sys.version_info[0]}.{sys.version_info[1]}")
        why = self.M["reextract_problem"]({"extractor": "strip-html-1-py3.0", "license": "unknown"}, page,
                                          self.M["normal_form"](got))
        self.assertIn("the text cannot be made again (extractor strip-html-1-py3.0, Python here", why)
        why = self.M["reextract_problem"]({"extractor": "markdown-as-is", "license": "unknown"}, page,
                                          self.M["normal_form"](got))
        self.assertIn("do not give a text with the extractor", why)

    def test_the_licence_is_made_again(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        other = "open" if row["license"] != "open" else "unknown"
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "license", other)
        self.assertIn(f"FAIL C-S1 {row['id']}: the licence {other} is not the one its text gives", self.lint(d).stdout)

    def test_control_characters_in_a_malformed_link(self):
        """A malformed link with U+0001 or a form feed is a blocked row, its
        locator cleaned; a kept row still refuses a control character."""
        rec = self.M["Record"](str(self.tmp / "q"))
        out = self.M["usable_links"](rec, "K1", "https://toyguard.example.org/", [
            "http://[ser\x01ver/x", "http://[ser\x0cver/x", "/docs/ok.html"], "declared:1")
        self.assertEqual(out, ["/docs/ok.html"])
        self.assertEqual([(r["status"], r["locator"]) for r in rec.rows],
                         [("blocked malformed-link", "link:http://[ser?ver/x")] * 2)
        with self.assertRaises(ValueError):
            rec.add("K1", "quarantined unfiltered", "tree:a\x01b")

    def test_control_characters_in_a_well_formed_link(self):
        """A page of the seed with links under its prefix whose path holds
        U+0001 or a form feed, both captured by the archive: the fetch ends
        well, each link a blocked malformed-link row with its locator
        cleaned, and no request is made for them."""
        d = self.project("--target-public")
        site = "https://toyguard.example.org"
        home = (DEPTH3_FIX / "corpus/home.html").read_bytes().replace(
            b"</p>", b' <a href="/docs/a\x01b.html">one</a> <a href="/docs/c\x0cd.html">two</a></p>', 1)
        a = Archive({site: {SNAPSHOT: home},
                     f"{site}/docs/a\x01b.html": {SNAPSHOT: b"<html>x</html>"},
                     f"{site}/docs/c\x0cd.html": {SNAPSHOT: b"<html>x</html>"}})
        self.addCleanup(a.close)
        r = self.run_in(d, "bin/cc-corpus.sh", "fetch", "p", CC_CORPUS_ARCHIVE=a.url)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        bad = sorted(r["locator"] for r in self.corpus(d) if r["status"] == "blocked malformed-link")
        self.assertEqual(bad, ["link:/docs/a?b.html", "link:/docs/c?d.html"])
        self.assertFalse([h for h in a.hits if "/docs/a" in h or "/docs/c" in h])

    def test_http_get_refuses_what_http_client_refuses(self):
        """A URL with a control character, or one http.client refuses (a
        space), is Blocked as malformed-link: nothing raises out of the fetch."""
        for u in ("http://127.0.0.1:9/a\x01b", "http://127.0.0.1:9/a\x0cb", "http://127.0.0.1:9/a b"):
            with self.assertRaises(self.M["Blocked"]) as e:
                self.M["http_get"](u)
            self.assertEqual(str(e.exception), "malformed-link", u)

    def test_tree_row_outside_the_baseline(self):
        """A tree row naming a file written after the pin, with a tree seed:
        C-S2 fails and the re-fetch refuses it."""
        d = self.ready()
        (d / "src/toyguard/invented.md").write_text("# invented\n\n" + " ".join(
            f"Rule {i}: toyguard must deny {i}." for i in range(153)) + "\n")
        lines = (d / "p-intent/CORPUS.tsv").read_text().split("\n")
        head = lines[0].split("\t")
        first = dict(zip(head, lines[1].split("\t")))
        data = (d / "src/toyguard/invented.md").read_bytes()
        text = self.M["normal_form"](data.decode())
        (d / "p-intent/corpus/D99.txt").write_text(text)
        first.update({"id": "D99", "locator": "tree:src/toyguard/invented.md", "sha256": hashlib.sha256(data).hexdigest(),
                      "text-sha256": hashlib.sha256(text.encode()).hexdigest(), "status": "quarantined unfiltered",
                      "seed": "tree"})
        (d / "p-intent/CORPUS.tsv").write_text("\n".join(lines[:-1] + ["\t".join(first[k] for k in head)]) + "\n")
        self.filter(d)
        r = self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch")
        self.assertEqual(r.returncode, 1)
        self.assertIn("D99", r.stdout)
        self.assertIn("FAIL C-S2 D99: tree document src/toyguard/invented.md is not one of the baseline", self.lint(d).stdout)

    def test_refs_are_read_bounded(self):
        """A wiki with 100,000 refs: ls-remote is read to its bound only, and
        the wiki is refused as size."""
        g = self.wiki()
        repo = self.tmp / "forge/gitlab.com/toyguard/toyguard.wiki.git"
        head = self.git(repo, "rev-parse", "HEAD").strip()
        with open(repo / "packed-refs", "w") as f:
            f.write("# pack-refs with: peeled fully-peeled sorted\n")
            for i in range(100000):
                f.write(f"{head} refs/heads/b{i:06}\n")
        import datetime as dt
        reads, orig = [], self.M["git_stream"]

        def wrap(args, cwd, limit, seconds, lazy=True):
            r = orig(args, cwd, limit, seconds, lazy=lazy)
            reads.append((args[0], r[2]))
            return r
        self.M["git_stream"] = wrap
        saved = dict(os.environ)
        try:
            os.environ.update(g)
            out = self.M["wiki_documents"]("https://gitlab.com/toyguard/toyguard.wiki.git",
                                           dt.datetime(2026, 6, 1, tzinfo=dt.timezone.utc))
        finally:
            self.M["git_stream"] = orig
            os.environ.clear()
            os.environ.update(saved)
        self.assertEqual(out, "size")
        self.assertEqual([n for cmd, n in reads if cmd == "ls-remote"], [self.M["LISTING_BYTES"] + 1])


APPROVE_MOD = DEPTH3 / "common/tools/bin/cc_f3_approve.py"
APPROVAL_PATH = re.search(r'APPROVAL_PATH = "([^"]+)"', APPROVE_MOD.read_text()).group(1)


def approval_ctags():
    """Whether the approval's fixed PATH gives Universal Ctags (the names list
    is made again there)."""
    for d in APPROVAL_PATH.split(":"):
        c = Path(d) / "ctags"
        if c.is_file() and os.access(c, os.X_OK):
            r = subprocess.run([str(c), "--version"], capture_output=True, text=True)
            return "Universal Ctags" in r.stdout
    return False


class ApprovalBase(CorpusBase):
    """A corpus fetched, named, filtered and re-fetched, and the helpers of
    its approval."""

    M = corpus_module()
    BARRIER = "file\tsha256\torigin\tsources\tactor\tapproved_by\tdate\n"

    def stub(self):
        fbin = self.tmp / "ctags-stub"
        if not fbin.is_dir():
            fbin.mkdir()
            (fbin / "ctags").write_text('#!/bin/sh\n[ "$1" = --version ] && { echo "Universal Ctags 6.0.0"; exit 0; }\n'
                                        + "".join(f'echo "{n} function 3 toyguard/main.c {n}"\n'
                                                  for n in self.NAMES.split()))
            (fbin / "ctags").chmod(0o755)
        return fbin

    def names_path(self, real):
        return APPROVAL_PATH if real else f"{self.stub()}:{os.environ['PATH']}"

    def ready(self, d=None, real=False):
        """fetch, names (the stand-in ctags, or the approval's real one), filter,
        candidates, verify --refetch, and an empty barrier file."""
        d = d or self.project()
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        r = self.run_in(d, "bin/cc-corpus.sh", "names", "p", PATH=self.names_path(real), ROCQ_PYTHON_BIN=sys.executable)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        for cmd in ("filter", "candidates"):
            r = self.run_in(d, "bin/cc-corpus.sh", cmd, "p")
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "verify", "p", "--refetch").returncode, 0)
        if not (d / "p-barrier.tsv").is_file():
            (d / "p-barrier.tsv").write_text(self.BARRIER)
        return d

    def floor_one(self):
        """A project whose pinned corpus_min is 1, so that its corpus passes
        C-S7: generated, edited, and committed again as its first commit."""
        d = self.project()
        m = json.loads((d / "config/auto-wp.json").read_text())
        m["corpus_min"] = 1
        (d / "config/auto-wp.json").write_text(json.dumps(m))
        e = self.tmp / f"zqx-one{getattr(self, '_projects', 0)}"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "commit", "-qm", "generated, with a floor of 1")
        return e

    def check_env(self, **extra):
        home = self.tmp / "check-home"
        home.mkdir(exist_ok=True)
        e = {"PATH": f"{self.stub()}:{os.environ['PATH']}", "HOME": str(home), "LANG": "C", "TMPDIR": str(self.tmp)}
        e.update(extra)
        return e

    def check(self, d, **extra):
        return subprocess.run(["bin/cc-lint.sh", "--f3-corpus", "approve-check", "p"], capture_output=True, text=True,
                              cwd=str(d), env=self.check_env(**extra), stdin=subprocess.DEVNULL, timeout=600)

    def bind_by_hand(self, d, who="human:t"):
        """The record and the row an approval writes, from approve-check run
        with the stand-in ctags: what the lint reads."""
        r = self.check(d)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        rec = "".join(l + "\n" for l in r.stdout.split("\n") if l.split("\t")[0] in self.M["BINDING_KEYS"])
        dg = hashlib.sha256(rec.encode()).hexdigest()
        (d / "p-intent/corpus-approval").mkdir(exist_ok=True)
        (d / f"p-intent/corpus-approval/{dg}.tsv").write_text(rec)
        corpus = hashlib.sha256((d / "p-intent/CORPUS.tsv").read_bytes()).hexdigest()
        with open(d / "p-barrier.tsv", "a") as f:
            f.write(f"corpus\t{corpus}\tdocumentation\t{dg}\t-\t{who}\t2027-01-02\n")
        return dg

    def approve(self, d, *flags, answers=""):
        return subprocess.run(["bin/cc-approve.sh", "p", *flags], capture_output=True, text=True, cwd=str(d),
                              env=self.env(), input=answers, timeout=900)


class TestCorpusApprovalLint(ApprovalBase):
    """C-S1 of the approval, C-S5, C-S6, R-WIKI-DATE, the cap and the check
    the approval runs; none needs a Universal Ctags."""

    def test_not_approved(self):
        d = self.ready()
        out = self.lint(d).stdout
        self.assertRegex(out, r"FAIL C-S1 corpus: not approved \(no human: corpus row for [0-9a-f]{12}; "
                              r"bin/cc-approve\.sh p corpus-unreviewed\); hold corpus-unreviewed")

    def test_a_row_that_binds_the_files(self):
        d = self.ready()
        self.bind_by_hand(d)
        r = self.lint(d)
        self.assertNotIn("FAIL C-S1", r.stdout)
        self.assertEqual([l.split()[1] for l in self.fails(r)], ["C-S7"], r.stdout)

    def test_the_binding_is_made_again(self):
        """Each file the record binds, changed after the approval, voids it."""
        d = self.ready()
        self.bind_by_hand(d)
        base = self.tmp / "bound"
        shutil.copytree(d, base, symlinks=True)
        edits = {
            "seeds": lambda x: (x / "p-intent/corpus-seeds.tsv").write_text(
                (x / "p-intent/corpus-seeds.tsv").read_text() + "K1\thttps://more.example.net\tdeclared\n"),
            "names": lambda x: (x / "p-cc7/repro/names.txt").write_text(
                (x / "p-cc7/repro/names.txt").read_text() + "other_name\n"),
            "baseline": lambda x: (x / "p-cc7/baseline.sha256").write_text(
                (x / "p-cc7/baseline.sha256").read_text() + "0" * 64 + "  toyguard/x.md\n"),
        }
        for i, (key, edit) in enumerate(edits.items()):
            x = self.tmp / f"bound-{i}"
            shutil.copytree(base, x, symlinks=True)
            edit(x)
            with self.subTest(key=key):
                self.assertRegex(self.lint(x).stdout, rf"FAIL C-S1 corpus: the approval of [0-9a-f]{{12}} does not "
                                                      rf"bind this corpus: it binds another {key} ")
        x = self.tmp / "bound-record"
        shutil.copytree(base, x, symlinks=True)
        rec = next((x / "p-intent/corpus-approval").iterdir())
        rec.write_text(rec.read_text().replace("corpus-approval\t1", "corpus-approval\t2"))
        self.assertIn("is missing or is not the one it names", self.lint(x).stdout)
        x = self.tmp / "bound-row"
        shutil.copytree(base, x, symlinks=True)
        row = next(r for r in self.corpus(x) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, x, row["id"], "license", "open")
        self.assertIn("FAIL C-S1 corpus: not approved", self.lint(x).stdout)

    def test_the_cap_of_a_simulated_approval(self):
        d = self.ready()
        dg = self.bind_by_hand(d, "human:agent-simulated")
        caps = next(l for l in self.run_in(d, "bin/cc-lint.sh", "--state", "p").stdout.split("\n")
                    if l.startswith("caps:"))
        self.assertIn("R-CORPUS-ORIGIN", caps.split())
        corpus = hashlib.sha256((d / "p-intent/CORPUS.tsv").read_bytes()).hexdigest()
        with open(d / "p-barrier.tsv", "a") as f:
            f.write(f"corpus\t{corpus}\tdocumentation\t{dg}\t-\thuman:alice\t2027-01-02\n")
        caps = next(l for l in self.run_in(d, "bin/cc-lint.sh", "--state", "p").stdout.split("\n")
                    if l.startswith("caps:"))
        self.assertNotIn("R-CORPUS-ORIGIN", caps.split())

    def test_the_check_refuses_an_environment_it_did_not_build(self):
        d = self.ready()
        for k, v in (("CC_CORPUS_ARCHIVE", "http://127.0.0.1:9"), ("GIT_CONFIG_NOSYSTEM", "1"),
                     ("PYTHONPATH", "/tmp"), ("https_proxy", "http://127.0.0.1:9"), ("SSL_CERT_FILE", "/tmp/x")):
            with self.subTest(var=k):
                r = self.check(d, **{k: v})
                self.assertEqual(r.returncode, 1)
                self.assertIn(f"approve-check: {k} is set", r.stdout + r.stderr)

    def test_the_check_reads_the_anchor(self):
        """A sha256 anchor committed once is the committed one; appended to, it
        differs; committed again, it was changed after it was added."""
        d = self.ready()
        r = self.check(d)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertNotIn("ANCHOR", r.stdout)
        (d / "src/toyguard/x.md").write_text("# x\n")
        with open(d / "p-cc7/baseline.sha256", "a") as f:
            f.write(f"{hashlib.sha256(b'# x' + bytes([10])).hexdigest()}  toyguard/x.md\n")
        self.assertIn("ANCHOR the anchor p-cc7/baseline.sha256 differs from its committed text", self.check(d).stdout)
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "a line in the baseline")
        self.assertIn("ANCHOR the anchor p-cc7/baseline.sha256 was changed after the commit that added it (2 commits)",
                      self.check(d).stdout)

    def test_an_anchor_that_is_not_committed(self):
        d = self.ready()
        self.git(d, "rm", "-q", "--cached", "p-cc7/baseline.sha256")
        self.git(d, "commit", "-qm", "the baseline leaves the history")
        self.assertIn("ANCHOR the anchor p-cc7/baseline.sha256 is not committed", self.check(d).stdout)

    def test_the_check_reads_toe_json(self):
        """The anchor moved by toe.json to a second baseline that lists an
        invented file, all committed: toe.json's baseline is not the one of
        the commit that added it. So is a git anchor written in its place."""
        d = self.ready()
        (d / "src/toyguard/INVENTED.md").write_text("# invented\n\n" + "toyguard must deny. " * 60 + "\n")
        inv = hashlib.sha256((d / "src/toyguard/INVENTED.md").read_bytes()).hexdigest()
        (d / "p-cc7/baseline2.sha256").write_text((d / "p-cc7/baseline.sha256").read_text()
                                                  + f"{inv}  toyguard/INVENTED.md\n")
        toe = json.loads((d / "p-cc7/toe.json").read_text())
        toe["baseline"]["anchor"] = "p-cc7/baseline2.sha256"
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "another baseline")
        want = "ANCHOR p-cc7/toe.json: its baseline, source_dir or scope_dir is not the one of the commit that added it"
        self.assertIn(want, self.check(d).stdout)
        toe["baseline"] = {"kind": "git", "anchor": self.git(d, "rev-parse", "HEAD").strip()}
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.assertIn(want, self.check(d).stdout)

    def test_a_toe_json_that_is_not_committed(self):
        """A history that never held toe.json: the tree it names is no one's."""
        d = self.ready()
        e = self.tmp / "zqx-notoe"
        shutil.copytree(d, e, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        self.git(e, "init", "-q", "-b", "main")
        self.git(e, "add", "-A")
        self.git(e, "reset", "-q", "--", "p-cc7/toe.json")
        self.git(e, "commit", "-qm", "generated, without toe.json")
        self.assertIn("ANCHOR p-cc7/toe.json is not committed", self.check(e).stdout)

    def test_the_names_come_from_the_baseline_scope(self):
        """scope_dir moved to a directory the baseline does not list, and a
        listed file of the scope removed: both are differences."""
        d = self.ready()
        toe = json.loads((d / "p-cc7/toe.json").read_text())
        toe["scope_dir"] = "toyguard/toyguard"
        (d / "src/toyguard/toyguard").mkdir()
        (d / "src/toyguard/toyguard/empty.txt").write_text("")
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        r = self.check(d)
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("ANCHOR p-cc7/toe.json: its baseline, source_dir or scope_dir is not the one", r.stdout)
        self.assertIn("DIFF scope: toyguard/toyguard/empty.txt is not the baseline's", r.stdout)
        e = self.ready()
        (e / "src/toyguard/README.md").unlink()
        r = self.check(e)
        self.assertEqual(r.returncode, 1)
        self.assertIn("DIFF scope: toyguard/README.md, listed by the baseline, is missing", r.stdout)

    def test_the_record_binds_the_scope(self):
        d = self.ready()
        self.bind_by_hand(d)
        rec = next((d / "p-intent/corpus-approval").iterdir()).read_text()
        self.assertRegex(rec, r"\ntoe\tsrc\ttoyguard\t[0-9a-f]{64}\n")
        toe = json.loads((d / "p-cc7/toe.json").read_text())
        toe["scope_dir"] = "toyguard/"
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.assertIn("it binds another toe", self.lint(d).stdout)

    def test_the_check_makes_the_names_again(self):
        d = self.ready()
        (d / "p-cc7/repro/names.txt").write_text("lsm\n")
        r = self.check(d)
        self.assertEqual(r.returncode, 1)
        self.assertIn("DIFF names: p-cc7/repro/names.txt is not the list ctags --options=NONE gives here", r.stdout)

    def test_the_check_fetches_the_tree_again(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["locator"].startswith("tree:") and self.M["kept"](r))
        p = d / row["locator"][5:]
        p.write_text(p.read_text() + "more\n")
        r = self.check(d)
        self.assertEqual(r.returncode, 1)
        self.assertIn(f"DIFF {row['id']}: tree document", r.stdout)

    def test_fetch_again_tells_a_network_from_a_difference(self):
        row = {"locator": "archive:20260101000000:https://toyguard.example.org/"}
        orig = self.M["http_get"]

        def down(url, budget=None):
            raise OSError("no network")

        def moved(url, budget=None):
            raise self.M["Blocked"]("redirect https://web.archive.org/web/20250101000000id_/x")
        try:
            self.M["http_get"] = down
            self.assertEqual(self.M["fetch_again"](row), (None, "unavailable"))
            self.M["http_get"] = moved
            data, why = self.M["fetch_again"](row)
            self.assertIsNone(data)
            self.assertTrue(why.startswith("the archive answers redirect"), why)
        finally:
            self.M["http_get"] = orig
        self.assertEqual(self.M["fetch_again"]({"locator": "tree:" + str(self.tmp / "none.md")}),
                         (None, "the file is missing"))
        self.assertEqual(self.M["fetch_again"]({"locator": "https://x"}), (None, "no immutable locator"))

    def test_no_document_is_staged(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "status", "staged")
        self.assertIn(f"FAIL C-S5 {row['id']}: not screened (no corpus screener in this revision: nothing is staged)",
                      self.lint(d).stdout)

    def test_x_lines_without_reference(self):
        d = self.ready()
        (d / "p-architecture.md").write_text(
            "# Architecture\n\n## 3. Structure\n\n- C1 — guard: the guard\n"
            "- X1 — C1 — the policy language: read by the guard; reference: not supplied\n")
        r = self.lint(d)
        self.assertIn("WARN C-S6 X1 (the policy language): no reference (round none)", r.stdout)
        self.assertNotIn("FAIL C-S6", r.stdout)

    def test_a_wiki_row_carries_the_residual(self):
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        TestCorpusSafeToStage.set_cell(self, d, row["id"], "locator",
                                       "git:https://gitlab.com/toyguard/toyguard.wiki.git@" + "a" * 40 + ":home.md")
        self.assertIn(f"INFO R-WIKI-DATE {row['id']}: the cut-off of a wiki rests on commit dates", self.lint(d).stdout)


class TestCorpusRefusalsMadeAgain(ApprovalBase):
    """The fetch's refusals decided again for every kept row: a blocked row
    whose bytes were kept is not made kept by rewriting its cells."""

    def test_the_refusals(self):
        page = b"<html><body><p>" + b"toyguard must deny the request. " * 80 + b"</p></body></html>"
        text = self.M["normal_form"](self.M["extract"](page, "html")[0])
        ok = {"locator": "archive:20260101000000:https://toyguard.example.org/docs/a.html",
              "extractor": self.M["HTML_EXTRACTOR"], "license": "unknown"}
        self.assertIsNone(self.M["reextract_problem"](ok, page, text))
        cases = {
            "challenge": (page.replace(b"<body>", b"<body>cf-chl"), "the fetch refuses these bytes (blocked challenge)"),
            "size": (b"<html><body><p>" + b"toyguard must deny. " * 40 + b"</p>" + b" " * 2048 + b"</body></html>",
                     "the fetch refuses this text (blocked size: "),
            "root": (page.replace(b"<html>", b"<html><meta name=\"generator\" content=\"GitLab\">"),
                     "the fetch refuses these bytes (blocked seed-is-repository)"),
        }
        for k, (data, why) in cases.items():
            with self.subTest(case=k):
                t = self.M["normal_form"](self.M["extract"](data, "html")[0])
                row = dict(ok, locator="archive:20260101000000:https://gitlab.example.org/group/project") \
                    if k == "root" else ok
                self.assertIn(why, self.M["reextract_problem"](row, data, t) or "")

    def test_another_python(self):
        page = b"<html><body><p>" + b"toyguard must deny the request. " * 80 + b"</p></body></html>"
        text = self.M["normal_form"](self.M["extract"](page, "html")[0])
        row = {"locator": "archive:20260101000000:https://toyguard.example.org/", "extractor": "strip-html-1-py3.0",
               "license": "unknown"}
        v = sys.version_info
        self.assertEqual(self.M["reextract_problem"](row, page, text),
                         f"the text cannot be made again (extractor strip-html-1-py3.0, Python here {v[0]}.{v[1]})")

    def test_a_blocked_row_made_kept_by_hand(self):
        """A fetched page the fetch blocked as a challenge, its cells rewritten
        as a kept row's with the real extractor: C-S1 fails it."""
        d = self.ready()
        row = next(r for r in self.corpus(d) if r["status"] == "quarantined unscreened")
        page = b"<html><body><p>cf-chl " + b"toyguard must deny every request it is given. " * 40 + b"</p></body></html>"
        store = d / "p-intent/corpus"
        text = self.M["normal_form"](self.M["extract"](page, "html")[0])
        (store / f"{row['id']}.bytes").write_bytes(page)
        (store / f"{row['id']}.txt").write_text(text)
        for k, v in (("locator", "archive:20260101000000:https://toyguard.example.org/docs/c.html"),
                     ("sha256", hashlib.sha256(page).hexdigest()), ("bytes", str(len(page))),
                     ("extractor", self.M["HTML_EXTRACTOR"]), ("text-sha256", hashlib.sha256(text.encode()).hexdigest()),
                     ("license", self.M["license_of"](text))):
            TestCorpusSafeToStage.set_cell(self, d, row["id"], k, v)
        self.assertIn(f"FAIL C-S1 {row['id']}: the fetch refuses these bytes (blocked challenge)", self.lint(d).stdout)


class TestCorpusApprove(ApprovalBase):
    """bin/cc-approve.sh PREFIX corpus-unreviewed and the check of
    intent-unreviewed: what runs without the check's ctags."""

    def test_the_gate_first(self):
        """The fixture is thin (C-S7): nothing is approved, by either path."""
        d = self.ready()
        for flags in (("corpus-unreviewed", "--as-agent-simulated"), ("corpus-unreviewed",)):
            with self.subTest(flags=flags):
                r = self.approve(d, *flags, answers="y\nalice\ny\n")
                self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
                self.assertIn("FAIL C-S7", r.stdout)
                self.assertIn("the gate bin/cc-lint.sh --corpus p fails: nothing is approved", r.stderr)
                self.assertEqual((d / "p-barrier.tsv").read_text(), self.BARRIER)

    def test_usage(self):
        d = self.ready()
        r = self.approve(d, "corpus-unreviewed", "--now")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
        self.assertIn("usage: bin/cc-approve.sh PREFIX corpus-unreviewed [--as-agent-simulated]", r.stderr)

    def test_no_corpus_verb_in_format_2(self):
        d, _ = self.gen("zqx-f2")
        (d / "p-barrier.tsv").write_text(self.BARRIER)
        r = self.approve(d, "corpus-unreviewed")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
        self.assertIn("gate: intent-unreviewed | outline-rejected", r.stderr)

    def test_a_stale_approval_is_noticed(self):
        """A person's row whose record no longer binds (the baseline gained a
        line): the person's intent approval asks for the corpus again."""
        d = self.ready()
        self.bind_by_hand(d, "human:alice")
        self.assertIn("p-architecture.md: no such file", self.approve(d, "intent-unreviewed", answers="n\n").stderr)
        with open(d / "p-cc7/baseline.sha256", "a") as f:
            f.write("\n")
        r = self.approve(d, "intent-unreviewed", answers="n\n")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("is not approved, or its approval no longer binds it", r.stdout)

    def test_a_person_row_that_does_not_bind_is_no_person(self):
        """The simulated AO's row binds, a person's row names a record that
        does not exist: the person's intent approval still asks for the
        corpus."""
        d = self.ready()
        self.bind_by_hand(d, "human:agent-simulated")
        corpus = hashlib.sha256((d / "p-intent/CORPUS.tsv").read_bytes()).hexdigest()
        with open(d / "p-barrier.tsv", "a") as f:
            f.write(f"corpus\t{corpus}\tdocumentation\t{'0' * 64}\t-\thuman:alice\t2027-01-02\n")
        r = self.approve(d, "intent-unreviewed", answers="n\n")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("is approved by the simulated AO only", r.stdout)

    def test_an_unknown_argument_of_the_intent(self):
        d = self.ready()
        r = self.approve(d, "intent-unreviewed", "--now")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
        self.assertIn("usage: bin/cc-approve.sh PREFIX intent-unreviewed [--as-agent-simulated]", r.stderr)

    def test_a_closed_standard_input(self):
        d = self.ready()
        r = subprocess.run(["bash", "-c", "bin/cc-approve.sh p corpus-unreviewed --as-agent-simulated <&-"],
                           capture_output=True, text=True, cwd=str(d), env=self.env(), timeout=600)
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertNotIn("Bad file descriptor", r.stderr)
        self.assertIn("the gate bin/cc-lint.sh --corpus p fails", r.stderr)

    def test_the_exit_of_a_missing_python(self):
        """The loader block ends the script with 1 on any failure of its own,
        as before; only 10 to 19 are the owned verbs' codes."""
        d, _ = self.gen("zqx-f2py")
        (d / "p-barrier.tsv").write_text(self.BARRIER)
        r = subprocess.run(["bin/cc-approve.sh", "p", "intent-unreviewed"], capture_output=True, text=True,
                           cwd=str(d), env=self.env(ROCQ_PYTHON_BIN=str(self.tmp / "no-python")), timeout=600)
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)

    def test_the_intent_waits_for_the_corpus(self):
        """A person's intent approval while the corpus has no person's row: it
        is printed, and without the person's approval of it no intent row is
        written; the simulated AO's intent approval goes on to the base text."""
        d = self.ready()
        r = self.approve(d, "intent-unreviewed", answers="n\n")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("is not approved, or its approval no longer binds it: a person approves it before the intent", r.stdout)
        self.assertIn("the intent row is not written while the corpus is not approved by a person", r.stderr)
        self.assertEqual((d / "p-barrier.tsv").read_text(), self.BARRIER)
        r = self.approve(d, "intent-unreviewed", "--as-agent-simulated")
        self.assertIn("p-architecture.md: no such file", r.stderr)
        self.bind_by_hand(d, "human:agent-simulated")
        r = self.approve(d, "intent-unreviewed", answers="n\n")
        self.assertIn("is approved by the simulated AO only", r.stdout)
        self.assertEqual(r.returncode, 1)
        self.bind_by_hand(d, "human:alice")
        r = self.approve(d, "intent-unreviewed", answers="n\n")
        self.assertIn("p-architecture.md: no such file", r.stderr, "a person's corpus row: the base text runs")


@unittest.skipUnless(approval_ctags(), "needs Universal Ctags on the approval's PATH")
class TestCorpusApproveWhole(ApprovalBase):
    """The whole approval, with the check it runs: a corpus that passes its
    gate (a pinned floor of 1), named with the approval's own ctags."""

    def whole(self):
        return self.ready(self.floor_one(), real=True)

    def rows(self, d):
        return [l.split("\t") for l in (d / "p-barrier.tsv").read_text().split("\n")[1:] if l]

    def caps(self, d):
        return next(l for l in self.run_in(d, "bin/cc-lint.sh", "--state", "p").stdout.split("\n")
                    if l.startswith("caps:")).split()

    def test_a_person(self):
        d = self.whole()
        self.assertEqual(self.fails(self.lint(d)), [l for l in self.fails(self.lint(d)) if "not approved" in l])
        r = self.approve(d, "corpus-unreviewed", answers="y\nalice\ny\n")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("tool python", r.stdout)
        self.assertIn("The baseline (kind, anchor, digest): sha256 p-cc7/baseline.sha256", r.stdout)
        (row,) = self.rows(d)
        corpus = hashlib.sha256((d / "p-intent/CORPUS.tsv").read_bytes()).hexdigest()
        self.assertEqual(row[:3] + row[4:6], ["corpus", corpus, "documentation", "-", "human:alice"])
        rec = d / f"p-intent/corpus-approval/{row[3]}.tsv"
        self.assertEqual(hashlib.sha256(rec.read_bytes()).hexdigest(), row[3])
        self.assertIn(f"corpus\t{corpus}\n", rec.read_text())
        self.assertEqual(self.lint(d).returncode, 0, self.lint(d).stdout)
        self.assertNotIn("R-CORPUS-ORIGIN", self.caps(d))
        r = self.approve(d, "corpus-unreviewed")
        self.assertIn("is approved by a person: nothing to approve", r.stdout)

    def test_the_simulated_ao_then_a_person(self):
        d = self.whole()
        r = self.approve(d, "corpus-unreviewed", "--as-agent-simulated")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual([x[5] for x in self.rows(d)], ["human:agent-simulated"])
        self.assertEqual(self.lint(d).returncode, 0)
        self.assertIn("R-CORPUS-ORIGIN", self.caps(d))
        r = self.approve(d, "corpus-unreviewed", answers="y\nalice\ny\n")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual([x[5] for x in self.rows(d)], ["human:agent-simulated", "human:alice"])
        self.assertNotIn("R-CORPUS-ORIGIN", self.caps(d))

    def test_a_person_may_refuse(self):
        d = self.whole()
        for answers in ("n\n", "y\n\n", "y\nagent-simulated\ny\n", "y\nalice\nn\n"):
            with self.subTest(answers=answers):
                self.approve(d, "corpus-unreviewed", answers=answers)
                self.assertEqual(self.rows(d), [])

    def test_a_difference_refuses(self):
        """A names list the filter agrees with but that ctags does not give:
        the gate passes, the check refuses, and no row is written."""
        d = self.whole()
        with open(d / "p-cc7/repro/names.txt", "a") as f:
            f.write("invented_name\n")
        for cmd in (("filter", "p"), ("candidates", "p"), ("verify", "p", "--refetch")):
            self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", *cmd).returncode, 0)
        r = self.approve(d, "corpus-unreviewed", "--as-agent-simulated")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("DIFF names:", r.stdout)
        self.assertIn("the corpus is not the one its locators, its bytes and the pristine tree give", r.stderr)
        self.assertEqual(self.rows(d), [])

    def test_approved_again_once_it_no_longer_binds(self):
        """The simulated AO's approval, then the baseline gains a line: the
        gate says the row no longer binds; the simulated AO does not take the
        tree as a person's, and a person, asked, approves it again."""
        d = self.whole()
        self.assertEqual(self.approve(d, "corpus-unreviewed", "--as-agent-simulated").returncode, 0)
        with open(d / "p-cc7/baseline.sha256", "a") as f:
            f.write("\n")
        self.assertIn("does not bind this corpus: it binds another baseline", self.lint(d).stdout)
        r = self.approve(d, "corpus-unreviewed", "--as-agent-simulated")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertNotIn("nothing to approve", r.stdout)
        self.assertIn("baseline-unverified: the anchor p-cc7/baseline.sha256 differs from its committed text", r.stderr)
        r = self.approve(d, "corpus-unreviewed", answers="y\ny\nalice\ny\n")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual([x[5] for x in self.rows(d)], ["human:agent-simulated", "human:alice"])
        self.assertEqual(self.lint(d).returncode, 0, self.lint(d).stdout)

    def test_a_tree_moved_by_toe_json(self):
        """The reviewer's case: the anchor moved by toe.json to a second
        baseline that lists an invented file, committed: the simulated AO
        refuses it."""
        d = self.whole()
        (d / "src/toyguard/INVENTED.md").write_text("# invented\n\n" + "toyguard must deny. " * 60 + "\n")
        inv = hashlib.sha256((d / "src/toyguard/INVENTED.md").read_bytes()).hexdigest()
        (d / "p-cc7/baseline2.sha256").write_text((d / "p-cc7/baseline.sha256").read_text()
                                                  + f"{inv}  toyguard/INVENTED.md\n")
        toe = json.loads((d / "p-cc7/toe.json").read_text())
        toe["baseline"]["anchor"] = "p-cc7/baseline2.sha256"
        (d / "p-cc7/toe.json").write_text(json.dumps(toe) + "\n")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "another baseline")
        self.ready(d, real=True)
        r = self.approve(d, "corpus-unreviewed", "--as-agent-simulated")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("baseline-unverified: p-cc7/toe.json: its baseline, source_dir or scope_dir", r.stderr)
        self.assertEqual(self.rows(d), [])

    def test_a_baseline_no_person_approved(self):
        """The reviewer's case: a file under the source directory and its line
        in the baseline, committed: the simulated AO refuses it, a person
        approves it knowingly, and then the simulated AO approves that same
        baseline."""
        d = self.whole()
        self.add_tree_file(d, "toyguard/notes.md", "# notes\n\ntoyguard must deny. " * 40)
        self.assertEqual(self.run_in(d, "bin/cc-corpus.sh", "fetch", "p").returncode, 0)
        self.ready(d, real=True)
        r = self.approve(d, "corpus-unreviewed", "--as-agent-simulated")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("baseline-unverified: the anchor p-cc7/baseline.sha256 was changed after the commit that added it",
                      r.stderr)
        self.assertEqual(self.rows(d), [])
        r = self.approve(d, "corpus-unreviewed", answers="y\ny\nalice\ny\n")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual([x[5] for x in self.rows(d)], ["human:alice"])

    def test_the_intent_with_the_corpus(self):
        d = self.whole()
        r = self.approve(d, "intent-unreviewed", answers="y\ny\nalice\ny\n")
        self.assertEqual([x[5] for x in self.rows(d)], ["human:alice"], r.stdout + r.stderr)
        self.assertIn("p-architecture.md: no such file", r.stderr, "then the base text")


class TestCorpusCanaries(ApprovalBase):
    """The rows of the fork of CANARIES.md: each edit adds its rule as a FAIL."""

    def test_canaries(self):
        table = (DEPTH3 / "common/skills/cc7-sl/references/skeleton/CANARIES.md.f3.md").read_text()
        rows = re.findall(r"^\| (C-S\d) \| (.+) \|$", table, re.M)
        rules = [r for r, _ in rows]
        d = self.ready()
        self.bind_by_hand(d)
        base = self.tmp / "canary-base"
        shutil.copytree(d, base, symlinks=True)
        self.assertEqual([l.split()[1] for l in self.fails(self.lint(d))], ["C-S7"])

        def held_row(x):
            return next(r for r in TestCorpus.corpus(self, x) if r["status"] == "quarantined unscreened")

        def edit(x, rule, what):
            row = held_row(x)
            store = x / "p-intent/corpus"
            if rule == "C-S3" and "no name" in what:
                f = store / f"{row['id']}.staged.txt"
                f.write_text(f.read_text().replace("toyguard", "toyguard and more", 1))
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "staged-sha256",
                                               hashlib.sha256(f.read_bytes()).hexdigest())
            elif rule == "C-S3" and "digest replaced" in what:
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "text-sha256", "-")
            elif rule == "C-S0" and "sha256" in what:
                t = store / f"{row['id']}.txt"
                t.write_text(" ".join(f"Rule {i}: toyguard must deny {i}." for i in range(150)) + "\n")
                for k, v in (("sha256", "-"), ("bytes", "-"),
                             ("text-sha256", hashlib.sha256(t.read_bytes()).hexdigest())):
                    TestCorpusSafeToStage.set_cell(self, x, row["id"], k, v)
            elif rule == "C-S0":
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "locator", "https://toyguard.example.org")
            elif rule == "C-S1" and "approval" in what:
                rec = next((x / "p-intent/corpus-approval").iterdir())
                rec.write_text(rec.read_text() + "x")
            elif rule == "C-S5":
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "status", "staged")
            elif rule == "C-S1" and "invented" in what:
                t = store / f"{row['id']}.txt"
                t.write_text(" ".join(f"Rule {i}: toyguard must deny {i}." for i in range(150)) + "\n")
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "text-sha256",
                                               hashlib.sha256(t.read_bytes()).hexdigest())
            elif rule == "C-S1":
                t = store / f"{row['id']}.txt"
                t.write_text(t.read_text() + "x")
            elif rule == "C-S2" and "tree:" in what:
                (x / "src/toyguard/later.md").write_text("# later\n")
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "locator", "tree:src/toyguard/later.md")
            elif rule == "C-S2":
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "locator",
                                               "archive:29990101000000:https://toyguard.example.org")
            elif rule == "C-S3":
                f = store / f"{row['id']}.staged.txt"
                f.write_text(f.read_text() + "\nIt calls toyguard_file_open.\n")
                TestCorpusSafeToStage.set_cell(self, x, row["id"], "staged-sha256",
                                               hashlib.sha256(f.read_bytes()).hexdigest())
            elif rule == "C-S4":
                sf = x / "p-intent/corpus-seeds.tsv"
                sf.write_text(sf.read_text() + "K1\thttps://chosen.example.net\ttree\n")
            elif rule == "C-S7":
                cf = x / "p-intent/candidates.tsv"
                cf.write_text(cf.read_text() + "C99\tD1\t§1\ttoyguard must deny.\n")
        self.assertEqual(rules, ["C-S0", "C-S0", "C-S1", "C-S1", "C-S1", "C-S2", "C-S2", "C-S3", "C-S3", "C-S3", "C-S4",
                                 "C-S5", "C-S7"])
        for i, (rule, what) in enumerate(rows):
            x = self.tmp / f"canary-{i}-{rule}"
            shutil.copytree(base, x, symlinks=True)
            edit(x, rule, what)
            with self.subTest(rule=rule, edit=what):
                self.assertIn(rule, [l.split()[1] for l in self.fails(self.lint(x))])


class TestFormat3Scope(Base):
    """tests/format3-scope.sh: a format-3 branch touches no base template
    outside templates/depth3/ but the four shared scripts."""

    def test_scope(self):
        d = self.tmp / "repo"
        for p in ("templates/common/skills/x/SKILL.md", "templates/common/tools/bin/cc-lint.sh",
                  "templates/depth3/common/tools/bin/cc_f3.py", "README.md"):
            (d / p).parent.mkdir(parents=True, exist_ok=True)
            (d / p).write_text("0\n")
        self.git(d, "init", "-q", "-b", "main")
        self.git(d, "add", "-A")
        self.git(d, "commit", "-qm", "base")
        script = REPO / "tests/format3-scope.sh"
        # A change of format 2 on any branch: a base template, no depth3 file.
        self.git(d, "checkout", "-q", "-b", "fix/anything")
        (d / "templates/common/skills/x/SKILL.md").write_text("2\n")
        self.git(d, "commit", "-qam", "format 2")
        r = self.run_in(d, "bash", script, "main")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("not a change of format 3", r.stdout)
        # A change of format 3, on a branch of any name.
        self.git(d, "checkout", "-q", "main")
        self.git(d, "checkout", "-q", "-b", "other-name")
        for p in ("templates/common/tools/bin/cc-lint.sh", "templates/depth3/common/tools/bin/cc_f3.py", "README.md"):
            (d / p).write_text("1\n")
        self.git(d, "commit", "-qam", "format 3")
        r = self.run_in(d, "bash", script, "main")
        self.assertEqual(r.returncode, 0, r.stderr)
        (d / "templates/common/skills/x/SKILL.md").write_text("1\n")
        self.git(d, "commit", "-qam", "a base text")
        r = self.run_in(d, "bash", script, "main")
        self.assertEqual(r.returncode, 1)
        self.assertIn("templates/common/skills/x/SKILL.md", r.stderr)
        # This branch itself, when origin/main is there.
        if subprocess.run(["git", "rev-parse", "--verify", "-q", "origin/main"], cwd=str(REPO),
                          capture_output=True).returncode == 0 and \
                subprocess.run(["git", "merge-base", "origin/main", "HEAD"], cwd=str(REPO),
                               capture_output=True).returncode == 0:
            r = self.run_in(REPO, "bash", script, "origin/main")
            self.assertIn(r.returncode, (0, 1))


class TestFormat2Golden(unittest.TestCase):
    """T-F2-GOLD: the scripts of this checkout answer, on format-1, format-2
    and legacy projects and on the skeleton fixtures, exactly as the
    format-2 scripts the golden files were written from (exit codes, both
    streams, the stage of a screener session, the keys of its launch record)."""

    def test_golden(self):
        want = json.loads((f2.GOLDEN / "cases.json").read_text())
        with tempfile.TemporaryDirectory(prefix="cc-gold-") as t:
            got = f2.golden_cases(Path(t).resolve())
        self.assertEqual(sorted(got), sorted(want))
        for case in want:
            with self.subTest(case=case):
                self.assertEqual(got[case], want[case], "the format-2 behaviour changed; if the change means it, "
                                                        f"run {WRITE!r}")

    def test_write_reproduces_the_fixtures(self):
        """`write`, run on the scripts of this checkout (loader removed),
        gives the committed fixtures: the command works after the merge."""
        with tempfile.TemporaryDirectory(prefix="cc-write-") as t:
            out = Path(t) / "fixtures"
            if subprocess.run(["git", "rev-parse", "--verify", "-q", "HEAD"], cwd=str(REPO),
                              capture_output=True).returncode == 0 and not subprocess.run(
                    ["git", "status", "--porcelain", "--", "templates/common/tools/bin"], cwd=str(REPO),
                    capture_output=True, text=True).stdout.strip():
                # The command itself, on the committed scripts of HEAD (review 3 of #156, finding 3).
                self.assertEqual(f2.main(["write", "--out", str(out)]), 0)
            else:
                scripts = {n: f2.strip_loader((BIN / n).read_text()) for n in f2.SHARED}
                self.assertEqual(f2.write(scripts, out), 0)
            self.assertEqual((out / f2.BASE_SCRIPTS.name).read_text(), f2.BASE_SCRIPTS.read_text())
            self.assertEqual(json.loads((out / "format2-golden/cases.json").read_text()),
                             json.loads((f2.GOLDEN / "cases.json").read_text()))


if __name__ == "__main__":
    unittest.main()
