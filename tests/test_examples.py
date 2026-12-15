"""examples/mini-c/ matches tests/e2e/ (design/tests.md §2, "e2e").

The walkthrough holds copies of the unit the end-to-end job proves, of its
two mutants and of the reports of one real run. These tests fail when a
copy drifts from what tests/e2e/ holds, or when the README quotes a figure
its reports do not give. They run no prover.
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
E2E = REPO / "tests" / "e2e"
MINI = REPO / "examples" / "mini-c"
UNITS = ("sum", "mutant-bound", "mutant-init")


def mutations():
    """The (name, from, to) of each `mutate` call of tests/e2e/run.sh."""
    return re.findall(r"^mutate (\S+)\s+'([^']*)'\s+'([^']*)'$",
                      (E2E / "run.sh").read_text(), re.M)


def strip_acsl(text):
    """Remove the /*@ ... */ comments, then the blank lines they leave."""
    text = re.sub(r"[ \t]*/\*@.*?\*/[ \t]*\n", "", text, flags=re.S)
    return re.sub(r"\n{3,}", "\n\n", text)


def proved(name, suffix):
    """The (proved, total) of the last 'Proved goals' line of a log."""
    found = re.findall(r"^\[wp\] Proved goals:\s+(\d+) / (\d+)$",
                       (MINI / "out" / (name + suffix)).read_text(), re.M)
    assert found, "%s%s has no 'Proved goals' line" % (name, suffix)
    return found[-1]


class TestMiniC(unittest.TestCase):
    def test_annotated_unit_is_the_e2e_unit(self):
        self.assertEqual((MINI / "sum.c").read_bytes(), (E2E / "sum.c").read_bytes())

    def test_mutants_are_those_of_run_sh(self):
        muts = mutations()
        self.assertEqual(sorted(m[0] for m in muts), ["mutant-bound", "mutant-init"])
        unit = (E2E / "sum.c").read_text()
        for name, old, new in muts:
            self.assertEqual(unit.count(old), 1, name)
            self.assertEqual((MINI / (name + ".c")).read_text(), unit.replace(old, new, 1), name)

    def test_plain_unit_is_the_unit_without_acsl(self):
        plain = (MINI / "sum.orig.c").read_text()
        self.assertEqual(plain, strip_acsl((E2E / "sum.c").read_text()))
        self.assertNotIn("/*@", plain)
        self.assertNotIn("//@", plain)
        self.assertIn("int array_sum(int *a, int n)", plain)

    def test_no_file_beyond_the_listed_ones(self):
        want = {"README.md", "sum.c", "sum.orig.c", "mutant-bound.c", "mutant-init.c", "out/wp-list-provers.log"}
        want |= {"out/%s%s" % (u, s) for u in UNITS for s in (".smoke.log", ".wp-report.txt")}
        have = {p.relative_to(MINI).as_posix() for p in MINI.rglob("*") if p.is_file()}
        self.assertEqual(have, want)

    def test_reports_agree_with_each_other(self):
        for u in UNITS:
            smoke = (MINI / "out" / (u + ".smoke.log")).read_text()
            n, total = proved(u, ".smoke.log")
            self.assertEqual((n, total), proved(u, ".wp-report.txt"), u)
            verdict = "SMOKE-PASS" if n == total else "SMOKE-FAIL"
            self.assertEqual(smoke.strip().splitlines()[-1], "%s %s/%s" % (verdict, n, total), u)
            self.assertIn("e2e/%s.c" % u, smoke)
        self.assertEqual(proved("sum", ".smoke.log")[0], proved("sum", ".smoke.log")[1])
        for u in UNITS[1:]:
            self.assertIn("[Timeout]", (MINI / "out" / (u + ".wp-report.txt")).read_text(), u)

    def test_readme_quotes_the_figures_of_the_reports(self):
        readme = (MINI / "README.md").read_text()
        quoted = re.findall(r"SMOKE-(?:PASS|FAIL) (\d+)/(\d+)", readme)
        self.assertEqual(sorted(set(quoted)), sorted({proved(u, ".smoke.log") for u in UNITS}))
        for u in UNITS[1:]:
            n, total = proved(u, ".smoke.log")
            self.assertRegex(readme, r"`%s\.c` \| `SMOKE-FAIL %s/%s`" % (re.escape(u), n, total))
        n, total = proved("sum", ".smoke.log")
        self.assertIn("[wp] Proved goals:   %s / %s\nSMOKE-PASS %s/%s" % (n, total, n, total), readme)
        report = (MINI / "out" / "sum.wp-report.txt").read_text()
        qed = re.search(r"Qed:\s+(\d+)", report).group(1)
        # Why3 1.8.2 does not recognise the image's Alt-Ergo (alt-ergo-free
        # 2.4.3): the report says "Alt-Ergo :", -wp-list-provers "[Alt-Ergo:]".
        ergo, count = re.search(r"Alt-Ergo ([\d.]*):\s+(\d+)", report).groups()
        self.assertIn("%s\ngoals by Qed" % qed, readme)
        self.assertIn("%s by Alt-Ergo" % count, readme)
        listed = re.search(r"^\[wp\] Prover Alt-Ergo .*(\[Alt-Ergo:[\d.]*\])",
                           (MINI / "out" / "wp-list-provers.log").read_text(), re.M).group(1)
        self.assertEqual(listed, "[Alt-Ergo:%s]" % ergo)
        self.assertIn("`%s`" % listed, readme)
        self.assertIn("`Alt-Ergo %s:`" % ergo if ergo else "`Alt-Ergo :`", readme)
        self.assertRegex(readme, r"hand-written")


if __name__ == "__main__":
    unittest.main()
