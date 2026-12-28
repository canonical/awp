"""design/step3-decisions.md §6, tests 1 to 20: the proposals of step 3
(rows H10.<n> of DECISIONS.md and their sheets), rule C-V12 for every
person-only kind of tcb.tsv, C-C17 for every class, `--proposals`, the lines
of `--state` and what `--delta` sees, on copies of skeleton/proposals/ (the
toy with a pending configuration proposal H10.1 that blocks T1 and an
accepted trust proposal H10.2, kind compiler, that T2 conforms under)."""

import hashlib
import os
import shutil
import subprocess

import hermetic
import test_depth as td

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = td.REPO
TCB_CHECK = REPO / "templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py"
BASELINE = REPO / "templates/c/tools/bin/cc-baseline-verify.sh"


def digest(text):
    return hashlib.sha256(" ".join(text.split()).encode()).hexdigest()[:12]


def sheet(n, cls, obj, statement, blocks="T2", evidence="toy-analysis-acsl/logs/T2.log",
          why="no option of Frama-C gives the behaviour", remove="A Frama-C option that maps it exactly."):
    return (f"# H10.{n} \u2014 step-3 {cls} {obj} \u2014 a proposal\n\n## Statement\n{statement}\n\n"
            f"## Blocks\n{blocks}\n\n## Why step 3 cannot close it\n{why}\n\n## Evidence\n{evidence}\n\n"
            "## Choices\naccepted: the row enters tcb.tsv. rejected: the rows stay OPEN.\n\n"
            f"## What would remove the need\n{remove}\n\n## Recommendation (advisory)\nnone.\n")


class ProposalsBase(td.SkeletonCopy):
    A, C = "toy-analysis-acsl", "toy-analysis-cc7"
    C1 = ("The compiler of the TOE builds main.c with -funsigned-char, a flag of the dialect table of class "
          "defines-unmapped (no option of Frama-C maps it): a plain char is unsigned. crc32 reads its bytes "
          "through uint8_t, and the campaign relies on the flag changing nothing that crc32 computes.")

    def lay(self, name="pr"):
        root = self.copy(name)
        shutil.copytree(root / "proposals", root, dirs_exist_ok=True)
        shutil.rmtree(root / "proposals")
        return root

    # --- edits
    def sub(self, root, rel, old, new, count=1):
        p = root / rel
        t = p.read_text()
        self.assertIn(old, t, rel)
        p.write_text(t.replace(old, new, count))

    def add(self, root, rel, text):
        p = root / rel
        p.write_text(p.read_text() + text)

    def tcb(self, root, rid, kind, statement, red="HARD"):
        p = root / self.A / "tcb.tsv"
        lines = [l for l in p.read_text().splitlines() if l.split("\t")[0] != rid]
        p.write_text("\n".join(lines + [f"{rid}\t{kind}\t{' '.join(statement.split())}\tmain.c:crc32\t{red}"]) + "\n")

    def row(self, root, n, cls, obj, statement, outcome="accepted", status="DECIDED", by="A. Person",
            date="2026-12-27", hexd=None):
        self.add(root, f"{self.C}/DECISIONS.md",
                 f"| H10.{n} | step-3 {cls} {obj} [{hexd or digest(statement)}] | {outcome} | {status} | {by} | "
                 f"{date} |\n")

    def propose(self, root, n, cls, obj, statement, kind=None, red="HARD", sheet_kw=None, **row_kw):
        (root / self.A / "decisions" / f"H10.{n}.md").write_text(sheet(n, cls, obj, statement, **(sheet_kw or {})))
        self.row(root, n, cls, obj, statement, **row_kw)
        if row_kw.get("status") == "PENDING":
            # SOFT-RESIDUAL.md §C names every row not DECIDED.
            self.add(root, f"{self.C}/SOFT-RESIDUAL.md", "")
            self.sub(root, f"{self.C}/SOFT-RESIDUAL.md", "## D. Named residuals",
                     f"H10.{n} is not decided.\n\n## D. Named residuals")
        if kind:
            self.tcb(root, obj, kind, statement, red)

    def set_row(self, root, hid, outcome, status="DECIDED", by="A. Person", date="2026-12-27"):
        p = root / self.C / "DECISIONS.md"
        lines = p.read_text().split("\n")
        for k, l in enumerate(lines):
            if l.startswith(f"| {hid} |"):
                cells = [c.strip() for c in l.strip()[1:-1].split("|")]
                cells[2:6] = [outcome, status, by, date]
                lines[k] = "| " + " | ".join(cells) + " |"
        p.write_text("\n".join(lines))

    # --- the lint modes
    def overlay(self, root, model=True, d=None):
        return self.lint(root, "--overlay", d or self.A, *(("--model", f"{self.P}-formal") if model else ()))

    def rule(self, r, rule="C-V12", kind="FAIL"):
        return [l for l in r.stdout.splitlines() if l.startswith(f"{kind} {rule} ")]

    def c12(self, root, **k):
        return self.rule(self.overlay(root, **k))

    def c17(self, root):
        return self.rule(self.lint(root, self.C), "C-C17")

    def git(self, root, *args):
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@e", GIT_COMMITTER_NAME="t",
                   GIT_COMMITTER_EMAIL="t@e")
        subprocess.run(["git", *args], cwd=root, check=True, env=env, capture_output=True)

    def commit(self, root):
        if not (root / ".git").is_dir():
            self.git(root, "init", "-q", "-b", "main")
        self.git(root, "add", "-A")
        self.git(root, "commit", "-q", "--allow-empty", "-m", "x")

    def delta(self, root):
        return self.lint(root, "--delta", self.P)


class TestSkeleton(ProposalsBase):
    def test_expected_output(self):
        """The fixture: the overlay fails C-V5 for T1 (unfinished work) and
        C-V19 (no print, as before); no C-V12 line; C-C17 passes; the lines of
        --proposals and --state."""
        root = self.lay()
        r = self.overlay(root)
        self.assertEqual(self.rule(r), [], r.stdout)
        self.assertIn("FAIL C-V5 catalogue T1: OPEN", r.stdout.splitlines())
        self.assertEqual(self.c17(root), [])
        p = self.lint(root, "--proposals", self.P)
        self.assertEqual(p.returncode, 0)
        self.assertEqual(p.stdout.splitlines(), [
            "H10.1 configuration K1 blocks 1 catalogue rows (T1) and 1 open goals of 1 functions; sheet "
            "toy-analysis-acsl/decisions/H10.1.md",
            "proposals: 1 pending, 0 stale, 0 rejected"])
        st = self.lint(root, "--state", self.P).stdout.splitlines()
        self.assertIn("proposal H10.1: step-3 configuration K1 [7ef193739e3d]", st)
        self.assertIn(f"proposal H10.2: step-3 trust C1 [{digest(self.C1)}]", st)
        k = st.index("proposal H10.1: step-3 configuration K1 [7ef193739e3d]")
        self.assertEqual(st[k + 2], "proposals: 1 pending, 0 stale, 0 rejected")
        self.assertIn(f"step-3 trust C1 [{digest(self.C1)}]", (root / self.C / "DECISIONS.md").read_text())

    def test_9_no_proposal_no_line(self):
        """Test 9: a campaign with no sheet and no H10.<n> row prints no
        proposal line in --state."""
        root = self.copy("plain")
        st = self.lint(root, "--state", self.P).stdout
        self.assertNotRegex(st, r"(?m)^proposals?\b")
        p = self.lint(root, "--proposals", self.P)
        self.assertEqual(p.stdout, "proposals: 0 pending, 0 stale, 0 rejected\n")


class TestCV12(ProposalsBase):
    def test_1_compiler_row_needs_its_proposal(self):
        cases = [
            ("none", lambda r: self.sub(r, f"{self.C}/DECISIONS.md", f"| H10.2 | step-3 trust C1 [{digest(self.C1)}] | "
                                        "accepted | DECIDED | A. Person | 2026-12-27 |\n", "")),
            ("pending", lambda r: self.set_row(r, "H10.2", "-", "PENDING", "-", "-")),
            ("rejected", lambda r: self.set_row(r, "H10.2", "rejected")),
            ("agent", lambda r: self.set_row(r, "H10.2", "accepted", by="coordinator")),
            ("no-decisions", lambda r: (r / self.C / "DECISIONS.md").unlink()),
        ]
        for name, edit in cases:
            with self.subTest(name):
                root = self.lay(f"t1-{name}")
                edit(root)
                r = self.overlay(root)
                got = self.rule(r)
                self.assertTrue(any(l.startswith("FAIL C-V12 tcb C1: ") for l in got), r.stdout)
                self.assertEqual(r.returncode, 1)
        # An overlay not named PREFIX-acsl.
        root = self.lay("t1-name")
        shutil.copytree(root / self.A, root / "ov")
        got = self.c12(root, d="ov")
        self.assertTrue(any("tcb C1" in l and "no decision file accepts it" in l for l in got), got)

    def test_2_stale_and_white_space(self):
        root = self.lay("t2")
        sp = root / self.A / "decisions/H10.2.md"
        base = sp.read_text()
        sp.write_text(base.replace("a plain char is unsigned", "a plain char is unsigned!"))
        got = self.c12(root)
        self.assertTrue(any("tcb C1" in l and "is stale" in l for l in got), got)
        self.assertIn("proposals: 1 pending, 1 stale, 0 rejected", self.lint(root, "--state", self.P).stdout)
        self.assertIn("H10.2 trust C1 stale blocks 1 catalogue rows (T2)",
                      self.lint(root, "--proposals", self.P).stdout)
        self.assertTrue(any("H10.2 is DECIDED and stale" in l for l in self.rule(self.lint(root, self.C), "C-C17",
                                                                                   "WARN")))
        sp.write_text(base.replace("a plain char is unsigned", "a  plain\nchar   is unsigned"))
        self.assertEqual(self.c12(root), [])

    def test_3_statement_and_fences(self):
        root = self.lay("t3")
        self.tcb(root, "C1", "compiler", self.C1.replace("unsigned.", "unsigned, always."))
        got = self.c12(root)
        self.assertTrue(any("the sheet's Statement is not the row's statement" in l for l in got), got)
        # A Statement with a fenced block that holds `## x` and back-quotes.
        st = "The asm below has the effect of the contract.\n```c\n## x\nasm(\"\");\n```\n```acsl\nassigns `a`;\n```"
        root = self.lay("t3b")
        self.propose(root, 3, "trust", "C3", st, kind="compiler")
        hand = hashlib.sha256(("The asm below has the effect of the contract. ```c ## x asm(\"\"); ``` ```acsl "
                               "assigns `a`; ```").encode()).hexdigest()[:12]
        self.assertEqual(digest(st), hand)
        self.assertIn(f"proposal H10.3: step-3 trust C3 [{hand}]", self.lint(root, "--state", self.P).stdout)
        self.assertFalse([l for l in self.c12(root) if "C3" in l], self.c12(root))

    def test_10_bc(self):
        root = self.lay("t10")
        self.tcb(root, "O9", "other", self.C1)
        got = self.c12(root)
        self.assertTrue(any("tcb O9: kind other holds the Statement of decisions/H10.2.md, a trust proposal" in l
                            for l in got), got)
        root = self.lay("t10b")
        self.tcb(root, "C1", "stub", self.C1)
        got = self.c12(root)
        self.assertTrue(any("tcb C1: the object of H10.2 (class trust) is of kind stub" in l for l in got), got)
        # (c) reads the sheets in any state: a pending one too.
        root = self.lay("t10c")
        self.propose(root, 3, "trust", "C3", "Another statement of the compiler.", status="PENDING", outcome="-",
                     by="-", date="-", sheet_kw={"blocks": ""})
        self.tcb(root, "S9", "stub", "Another statement of the compiler.")
        self.assertTrue(any("tcb S9: kind stub holds the Statement of decisions/H10.3.md" in l
                            for l in self.c12(root)))

    def test_13_reducibility(self):
        for red, msg in (("LOOP-DISCHARGEABLE", "a compiler row is HARD or IRREDUCIBLE, not LOOP-DISCHARGEABLE"),
                         ("IRREDUCIBLE", "names a tool change or a proof: HARD")):
            with self.subTest(red):
                root = self.lay(f"t13-{red}")
                self.tcb(root, "C1", "compiler", self.C1, red)
                got = self.c12(root)
                self.assertTrue(any(msg in l for l in got), got)
        # `nothing:` makes it IRREDUCIBLE, and HARD then fails.
        root = self.lay("t13-nothing")
        self.sub(root, f"{self.A}/decisions/H10.2.md", "A Frama-C option that maps -funsigned-char exactly "
                 "(design/build-dialect.md §3.5).", "nothing: a property of the environment")
        self.assertTrue(any("says `nothing:`" in l for l in self.c12(root)))
        self.tcb(root, "C1", "compiler", self.C1, "IRREDUCIBLE")
        self.assertEqual(self.c12(root), [])
        # A configuration row tagged HARD.
        root = self.lay("t13-conf")
        self.tcb(root, "K9", "configuration", "The operator keeps x at 0. For another value this evaluation "
                 "claims nothing about T1.", "HARD")
        self.assertTrue(any("tcb K9" in l and "not IRREDUCIBLE" in l for l in self.c12(root)))

    def test_7_citations(self):
        root = self.lay("t7")
        pdir = root / self.A / "patches"
        pdir.mkdir()
        patch = ("--- a/main.c\n+++ b/main.c\n@@ -16,2 +16,4 @@\n \n+/*@ // tcb: K1\n+  @ requires toy_allow_long "
                 "== 0; */\n int toy_parse(const uint8_t *buf, size_t len, uint32_t want) {\n")
        (pdir / "0001.patch").write_text(patch)
        got = self.c12(root)
        self.assertTrue(any(l.startswith("FAIL C-V12 patches/0001.patch:") and "cites K1" in l and "H10.1 PENDING" in l
                            for l in got), got)
        # Under probes/, and in a sheet: not read.
        shutil.move(str(pdir / "0001.patch"), str(root / "p.tmp"))
        pr = root / self.A / "probes/H10.1"
        pr.mkdir(parents=True)
        shutil.move(str(root / "p.tmp"), str(pr / "main.c.diff"))
        (pr / "main.c").write_text((root / "toy/main.c").read_text().replace(
            "int toy_parse", "/*@ // tcb: K1\n  @ requires toy_allow_long == 0; */\nint toy_parse"))
        self.assertEqual(self.c12(root), [])
        # The accepted C1 is cited freely.
        (root / self.A / "src").mkdir()
        (root / self.A / "src/a.c").write_text("/*@ // tcb: C1\n  @ assigns \\nothing; */\nint g(void);\n")
        self.assertEqual(self.c12(root), [])

    def test_7_probes_read_by_no_script(self):
        root = self.lay("t7s")
        (root / self.A / "src").mkdir()
        (root / self.A / "src/main.c").write_text((root / "toy/main.c").read_text())
        before = [self.run_script(BASELINE, self.P, cwd=root),
                  subprocess.run(["python3", "-B", str(TCB_CHECK), str(root / self.A)], cwd=root,
                                 capture_output=True, text=True, timeout=60)]
        pr = root / self.A / "probes/H10.1"
        pr.mkdir(parents=True)
        (pr / "main.c").write_text((root / "toy/main.c").read_text().replace(
            "int toy_parse", "/*@ axiom bad: \\false; */\n/*@ // tcb: NOPE\n  @ requires len <= 64; */\nint toy_parse"))
        (pr / "main.c.diff").write_text("+/*@ // tcb: NOPE */\n")
        after = [self.run_script(BASELINE, self.P, cwd=root),
                 subprocess.run(["python3", "-B", str(TCB_CHECK), str(root / self.A)], cwd=root,
                                capture_output=True, text=True, timeout=60)]
        for b, a in zip(before, after):
            self.assertEqual((b.returncode, b.stdout, b.stderr), (a.returncode, a.stdout, a.stderr))
        # C-V10 does not read it either (the reader of the overlay's text).
        r = self.overlay(root)
        self.assertFalse([l for l in r.stdout.splitlines() if "NOPE" in l or "probes/" in l], r.stdout)
        # The same file outside probes/ is read (the test can fail).
        shutil.copy2(pr / "main.c", root / self.A / "src/main.c")
        r = self.overlay(root)
        self.assertTrue([l for l in r.stdout.splitlines() if "NOPE" in l], r.stdout)

    def test_14_waits(self):
        cases = [
            ("unknown", "\tlength bound, for toy.allow_long 0 only waits: H10.1", "\tx waits: H10.7",
             "waits for H10.7, which is no row of"),
            ("residue-c", "RESIDUE(B)\t11/12", "RESIDUE(C)\t11/12", "with verdict RESIDUE(C), not RESIDUE(B)"),
            ("form", "only waits: H10.1", "only waits: H10.1 then more", "not the end of the cell"),
        ]
        for name, old, new, msg in cases:
            with self.subTest(name):
                root = self.lay(f"t14-{name}")
                self.sub(root, f"{self.A}/verdicts.tsv", old, new)
                got = self.c12(root)
                self.assertTrue(any(msg in l for l in got), got)
        # The row of a waiting verdict row is OPEN.
        root = self.lay("t14-open")
        self.add(root, f"{self.A}/verdicts.tsv", "main.c\tT2\tcrc32\tRESIDUE(B)\t3/4\tx waits: H10.1\n")
        self.assertTrue(any("its row T2 is CONFORMS, not OPEN" in l for l in self.c12(root)))
        # A wait for a current row: a WARN.
        root = self.lay("t14-cur")
        self.sub(root, f"{self.A}/verdicts.tsv", "only waits: H10.1", "only waits: H10.1 H10.2")
        r = self.overlay(root)
        self.assertTrue(any("waits for H10.2, which is current" in l for l in self.rule(r, kind="WARN")), r.stdout)

    def test_17_acsl_block(self):
        st = ("The function ext_read, declared in main.c, has the effect of the contract below and no other.\n"
              "```acsl\nassigns \\nothing;\nensures \\result >= 0;\n```\nSource: the manual, section 1.")
        root = self.lay("t17")
        self.propose(root, 3, "trust", "B1", st, kind="compiler")
        (root / self.A / "src").mkdir()
        good = "/*@ // tcb: B1\n  @ assigns   \\nothing;\n  @ ensures \\result >= 0; */\nint ext_read(void);\n"
        bad = "/*@ // tcb: B1\n  @ assigns \\nothing;\n  @ ensures \\result >= 0;\n  @ ensures \\result < 9; */\n"
        (root / self.A / "src/a.c").write_text(good + bad + "int ext_read2(void);\n")
        got = self.c12(root)
        self.assertEqual(len(got), 1, got)
        self.assertTrue(got[0].startswith("FAIL C-V12 src/a.c:5: an annotation that cites B1 is not the acsl block"),
                        got)
        (root / self.A / "src/a.c").write_text("/*@ assigns \\nothing;\n\n  ensures \\result\n >= 0;\n"
                                               "   // tcb: B1\n*/\nint ext_read(void);\n")
        self.assertEqual(self.c12(root), [])
        # In the added lines of a patch, block by block: only the citing one.
        (root / self.A / "src/a.c").unlink()
        (root / self.A / "patches").mkdir()
        (root / self.A / "patches/0001.patch").write_text(
            "--- a/main.c\n+++ b/main.c\n@@ -1,1 +1,4 @@\n+/*@ requires \\true; */\n #include <stddef.h>\n"
            "+/*@ // tcb: B1\n+  @ assigns \\nothing; */\n")
        got = self.c12(root)
        self.assertEqual(len(got), 1, got)
        self.assertTrue(got[0].startswith("FAIL C-V12 patches/0001.patch:6:"), got)

    def test_18_19_20_kinds(self):
        root = self.lay("t18")
        self.tcb(root, "G1", "binding", "the ghost g equals lift of u at the entry and the exit of every function")
        self.assertTrue(any(l.startswith("FAIL C-V12 tcb G1: a row of the person-only kind binding needs a current")
                            for l in self.c12(root)))
        self.propose(root, 3, "trust", "G1", "the ghost g equals lift of u at the entry and the exit of every "
                     "function", kind="binding")
        self.assertEqual([l for l in self.c12(root) if "G1" in l], [])
        for kind, msg in (("toolchain", "kind toolchain is reserved in version 1"),
                          ("allocator", "kind allocator is reserved until SDK test 18")):
            with self.subTest(kind):
                root = self.lay(f"t19-{kind}")
                self.propose(root, 3, "trust", "X1", f"a fact of kind {kind}", kind=kind)
                got = self.c12(root)
                self.assertEqual(got, [f"FAIL C-V12 tcb X1: {msg}" + got[0].split(msg, 1)[1]] if got else [], got)
                self.assertTrue(got, got)
        # The reserves are constants of the shipped script.
        text = td.CC_LINT.read_text()
        self.assertEqual(text.count("TOOLCHAIN_RESERVED = True"), 1)
        self.assertEqual(text.count("ALLOCATOR_RESERVED = True"), 1)


class TestCC17(ProposalsBase):
    def test_4_form(self):
        cases = [
            ("assumed", lambda r: self.set_row(r, "H10.2", "-", "ASSUMED", "-", "-"), "ASSUMED"),
            ("rigor-rule", lambda r: self.set_row(r, "H10.2", "accepted", by="rigor-rule"), "not a person"),
            ("coordinator", lambda r: self.set_row(r, "H10.2", "accepted", by="coordinator"), "not a person"),
            ("digest", lambda r: self.sub(r, f"{self.A}/decisions/H10.1.md", "at 0.", "at 2."), "PENDING with the digest"),
            ("bracket", lambda r: self.row(r, 3, "trust", "C]3", "x", status="PENDING", outcome="-", by="-", date="-"),
             "Decision is not"),
            ("pipe", lambda r: self.add(r, f"{self.C}/DECISIONS.md", "| H10.3 | step-3 trust C\\|3 [000000000000] | - | "
                                        "PENDING | - | - |\n"), ""),
            ("html", lambda r: self.add(r, f"{self.A}/decisions/H10.2.md", "<!-- hidden -->\n"), "HTML comment"),
            ("section", lambda r: self.sub(r, f"{self.A}/decisions/H10.2.md", "## Choices", "## Options"),
             "not the seven sections"),
            ("no-sheet", lambda r: (r / self.A / "decisions/H10.2.md").unlink(), "has no sheet"),
            ("evidence", lambda r: self.sub(r, f"{self.A}/decisions/H10.2.md", "toy-analysis-acsl/logs/T2.log",
                                            "../T2.log"), "Evidence '../T2.log'"),
            ("two-objects", lambda r: self.propose(r, 3, "trust", "C1", "another text", status="PENDING",
                                                   outcome="-", by="-", date="-", sheet_kw={"blocks": ""}),
             "name the object C1"),
        ]
        for name, edit, msg in cases:
            with self.subTest(name):
                root = self.lay(f"t4-{name}")
                edit(root)
                got = self.c17(root)
                self.assertTrue(got and any(msg in l for l in got), (name, got))

    def test_6_proposals(self):
        root = self.lay("t6")
        self.add(root, f"{self.A}/catalogue.tsv", "T4\tToy.accept_sound\tToy.lean\tthm\tK1\tmain.c\tOPEN\t-\t-\t-\n")
        self.sub(root, f"{self.A}/verdicts.tsv", "only waits: H10.1", "only waits: H10.1 H10.3")
        self.add(root, f"{self.A}/verdicts.tsv", "main.c\tT1\ttoy_parse\tRESIDUE(B)\t9/14\tagain waits: H10.3\n"
                                                 "main.c\tT4\tcrc32\tRESIDUE(B)\t\tnot run waits: H10.3\n")
        self.propose(root, 3, "trust", "C3", "The compiler keeps the order of the two loads.", status="PENDING",
                     outcome="-", by="-", date="-", sheet_kw={"blocks": "T1\nT4"})
        out = self.lint(root, "--proposals", self.P).stdout.splitlines()
        self.assertEqual(out, [
            "H10.3 trust C3 blocks 2 catalogue rows (T1 T4) and 5 open goals of 2 functions, 1 without a count; "
            "shared with H10.1; sheet toy-analysis-acsl/decisions/H10.3.md",
            "H10.1 configuration K1 blocks 1 catalogue rows (T1) and 1 open goals of 1 functions; shared with "
            "H10.3; sheet toy-analysis-acsl/decisions/H10.1.md",
            "proposals: 2 pending, 0 stale, 0 rejected"])
        self.assertEqual([l for l in self.c17(root) if "Blocks" in l], [])
        # Blocks hand-edited: a FAIL.
        self.sub(root, f"{self.A}/decisions/H10.3.md", "T1\nT4", "T4")
        self.assertTrue(any("Blocks is T4, not what bin/cc-lint.sh --proposals computes" in l
                            for l in self.c17(root)), self.c17(root))
        # The accepted H10.2: its row CONFORMS, its Blocks lists it: no line.
        self.assertFalse([l for l in self.c17(root) if "H10.2" in l])

    def test_8_rejected_digest(self):
        root = self.lay("t8")
        self.set_row(root, "H10.2", "rejected")
        self.propose(root, 3, "trust", "C3", self.C1, status="PENDING", outcome="-", by="-", date="-",
                     sheet_kw={"blocks": ""})
        self.assertTrue(any("H10.3 has the digest" in l and "of H10.2, which is DECIDED rejected" in l
                            for l in self.c17(root)), self.c17(root))

    def test_16_narrower_and_resembles(self):
        def lay(name, outcome="rejected", cls="trust"):
            root = self.lay(name)
            self.set_row(root, "H10.2", outcome)
            self.sub(root, f"{self.A}/verdicts.tsv", "VERIFIED\t4/4\tconforms to Toy.crcSpec",
                     "RESIDUE(B)\t3/4\tconforms to Toy.crcSpec waits: H10.3")
            self.sub(root, f"{self.A}/catalogue.tsv", "CONFORMS\tC1\tCHECKED\ttoy-analysis-acsl/logs/T2.log",
                     "OPEN\t-\t-\t-")
            self.sub(root, f"{self.A}/tcb.tsv", "C1\tcompiler", "C9\tcompiler")
            return root
        narrow = self.C1 + " for the function crc32 only"
        root = lay("t16-n")
        self.propose(root, 3, "trust", "C3", narrow, status="PENDING", outcome="-", by="-", date="-",
                     sheet_kw={"why": "Resembles: H10.2"})
        self.assertTrue(any("H10.3: its Statement contains, or is contained in, the Statement of H10.2" in l
                            for l in self.c17(root)), self.c17(root))
        root = lay("t16-ok", outcome="rejected narrower: one function at a time")
        self.propose(root, 3, "trust", "C3", narrow, status="PENDING", outcome="-", by="-", date="-",
                     sheet_kw={"why": "Resembles: H10.2"})
        self.assertEqual(self.c17(root), [])
        self.assertIn("resembles H10.2 (rejected)", self.lint(root, "--proposals", self.P).stdout)
        self.assertIn("H10.2 rejected: T2 stay OPEN (trust route, §3.1)", self.lint(root, "--proposals", self.P).stdout)
        # Another statement for the same rows: Resembles is required.
        root = lay("t16-r")
        self.propose(root, 3, "trust", "C3", "A wholly other statement.", status="PENDING", outcome="-", by="-",
                     date="-")
        self.assertTrue(any("on a line `Resembles: H10.2`" in l for l in self.c17(root)), self.c17(root))
        self.sub(root, f"{self.A}/decisions/H10.3.md", "no option of Frama-C gives the behaviour",
                 "no option of Frama-C gives the behaviour\nResembles: H10.2")
        self.assertEqual(self.c17(root), [])
        # Class configuration: `rejected property-stands; narrower`.
        root = self.lay("t16-c")
        st1 = (root / self.A / "decisions/H10.1.md").read_text().split("## Statement\n")[1].split("\n\n## ")[0]
        self.set_row(root, "H10.1", "rejected property-stands; narrower")
        self.sub(root, f"{self.A}/verdicts.tsv", "only waits: H10.1", "only waits: H10.1 H10.3")
        self.propose(root, 3, "configuration", "K3", st1 + " For the function f only.", status="PENDING",
                     outcome="-", by="-", date="-", sheet_kw={"blocks": "T1", "why": "Resembles: H10.1",
                                                              "evidence": "toy-analysis-acsl/logs/T1.log"})
        self.assertFalse([l for l in self.c17(root) if "H10.3" in l], self.c17(root))
        self.set_row(root, "H10.1", "rejected property-stands")
        self.assertTrue(any("H10.3: its Statement contains" in l for l in self.c17(root)), self.c17(root))


class TestDelta(ProposalsBase):
    def test_5_new_trust(self):
        root = self.lay("t5")
        self.tcb(root, "S5", "stub", "the stub of read writes nothing")
        self.add(root, f"{self.C}/DECISIONS.md", "| L1 | stub S5 of read | taken | TAKEN | rigor-rule | 2026-12-02 |\n")
        self.commit(root)
        self.assertEqual((self.delta(root).returncode, self.delta(root).stdout), (0, ""))
        # A compiler row named only by an L# row.
        self.tcb(root, "C5", "compiler", "the compiler does something")
        self.add(root, f"{self.C}/DECISIONS.md", "| L2 | compiler C5 | taken | TAKEN | rigor-rule | 2026-12-02 |\n")
        d = self.delta(root)
        self.assertEqual(d.returncode, 1)
        self.assertIn("new-trust C5 UNNAMED", d.stdout.splitlines())
        # A new stub row named by an L# row: named, as before.
        self.tcb(root, "S6", "stub", "the stub of write writes nothing")
        self.add(root, f"{self.C}/DECISIONS.md", "| L3 | stub S6 of write | taken | TAKEN | rigor-rule | 2026-12-02 |\n")
        self.assertIn("new-trust S6 named", self.delta(root).stdout.splitlines())
        # The accepted C1 re-kinded to other: UNNAMED.
        self.tcb(root, "C1", "other", self.C1)
        self.assertIn("new-trust C1 UNNAMED", self.delta(root).stdout.splitlines())
        # The stub S5 rewritten: UNNAMED with only its old L# row; named by a new one.
        self.tcb(root, "S5", "stub", "the stub of read writes anything")
        self.assertIn("new-trust S5 UNNAMED", self.delta(root).stdout.splitlines())
        self.add(root, f"{self.C}/DECISIONS.md", "| L4 | stub S5 rewritten | taken | TAKEN | rigor-rule | 2026-12-03 |\n")
        self.assertIn("new-trust S5 named", self.delta(root).stdout.splitlines())

    def test_5_new_compiler_row_named_by_its_proposal(self):
        root = self.lay("t5b")
        self.commit(root)
        self.propose(root, 3, "trust", "C3", "The compiler keeps the loads.", kind="compiler")
        self.assertIn("new-trust C3 named", self.delta(root).stdout.splitlines())
        self.set_row(root, "H10.3", "-", "PENDING", "-", "-")
        self.assertIn("new-trust C3 UNNAMED", self.delta(root).stdout.splitlines())

    def test_11_changed_decision(self):
        root = self.lay("t11")
        self.set_row(root, "H3.1", "accepted")
        self.commit(root)
        new = self.C1.replace("unsigned.", "unsigned, and more.")
        sp = root / self.A / "decisions/H10.2.md"
        sp.write_text(sp.read_text().replace("a plain char is unsigned.", "a plain char is unsigned, and more."))
        self.sub(root, f"{self.C}/DECISIONS.md", digest(self.C1), digest(new))
        self.tcb(root, "C1", "compiler", new)
        self.assertEqual(self.c12(root), [])
        d = self.delta(root)
        self.assertEqual(d.returncode, 1)
        self.assertIn("changed-decision H10.2 UNNAMED", d.stdout.splitlines())
        self.commit(root)
        self.assertEqual((self.delta(root).returncode, self.delta(root).stdout), (0, ""))
        # H3.1, DECIDED at HEAD, its digest rewritten.
        self.sub(root, f"{self.C}/DECISIONS.md", "idealization I1 [2c58bcd302f1]", "idealization I1 [000000000000]")
        self.assertIn("changed-decision H3.1 UNNAMED", self.delta(root).stdout.splitlines())
        self.commit(root)
        # A decided sheet whose Blocks is edited, and a sheet that is gone.
        self.sub(root, f"{self.A}/decisions/H10.2.md", "## Blocks\nT2", "## Blocks\nT1")
        self.assertIn("changed-decision H10.2 UNNAMED", self.delta(root).stdout.splitlines())
        self.git(root, "checkout", "--", ".")
        sp.unlink()
        self.assertIn("changed-decision H10.2 UNNAMED", self.delta(root).stdout.splitlines())
        # A row decided at HEAD whose sheet HEAD does not hold.
        self.git(root, "checkout", "--", ".")
        self.git(root, "rm", "-q", "--cached", f"{self.A}/decisions/H10.2.md")
        self.git(root, "commit", "-q", "-m", "y")
        self.assertIn("changed-decision H10.2 UNNAMED", self.delta(root).stdout.splitlines())

    def test_16_stale_keeps_blocks(self):
        """A formerly accepted row gone stale keeps its frozen Blocks: no
        C-C17 line for them, though its rows are no longer computed."""
        root = self.lay("t16s")
        self.sub(root, f"{self.A}/decisions/H10.2.md", "a plain char is unsigned.", "a plain char is unsigned!")
        self.assertFalse([l for l in self.c17(root) if "Blocks" in l], self.c17(root))


class TestStatement(ProposalsBase):
    def test_15(self):
        root = self.lay("t15")
        r = self.lint(root, "--proposals", self.P, "--statement", "H10.2")
        self.assertEqual(r.returncode, 0)
        self.assertEqual(" ".join(r.stdout.split()), self.C1)
        for name, edit in (("pending", None), ("rejected", lambda r_: self.set_row(r_, "H10.2", "rejected")),
                           ("stale", lambda r_: self.sub(r_, f"{self.A}/decisions/H10.2.md", "unsigned.", "unsigned!")),
                           ("agent", lambda r_: self.set_row(r_, "H10.2", "accepted", by="agent"))):
            with self.subTest(name):
                root = self.lay(f"t15-{name}")
                hid = "H10.1" if edit is None else "H10.2"
                if edit:
                    edit(root)
                r = self.lint(root, "--proposals", self.P, "--statement", hid)
                self.assertEqual((r.returncode, r.stdout), (1, ""))
        r = self.lint(root, "--proposals", self.P, "--statement", "K1")
        self.assertEqual(r.returncode, 2)


class TestFormat2(td.TestConfiguration2):
    """Test 5, the last case, and test 12 (depth format 2): a configuration
    row of the form I<k> (A<n>): is named by --delta when the checks of the
    C-V12 exception hold."""

    # The tests of the base class run there, not twice.
    test_12_from_the_intent = None
    test_13_no_proposal_route = None

    def test_5_delta_form_a(self):
        root = self.lay("d5")
        tp = root / f"{self.A}/tcb.tsv"
        row = tp.read_text()
        tp.write_text("id\tkind\tstatement\twhere_used\treducibility\n")
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@e", GIT_COMMITTER_NAME="t",
                   GIT_COMMITTER_EMAIL="t@e")
        for cmd in (["git", "init", "-q", "-b", "main"], ["git", "add", "-A"], ["git", "commit", "-q", "-m", "x"]):
            subprocess.run(cmd, cwd=root, check=True, env=env, capture_output=True)
        tp.write_text(row)
        self.assertEqual(self.c12(root), [])
        r = self.lint(root, "--delta", self.P)
        self.assertIn("new-trust K1 named", r.stdout.splitlines(), r.stdout)
        tp.write_text(row.replace("(A1)", "(A9)"))
        r = self.lint(root, "--delta", self.P)
        self.assertIn("new-trust K1 UNNAMED", r.stdout.splitlines(), r.stdout)
