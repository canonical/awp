"""Level 1 tests of the dialect of the build (design/build-dialect.md §6,
tests 1 to 15 and 23): bin/framac-dialect.sh (the record, the machdeps, the
probe from a fixture of the compiler's answers, the list of wraps) and rules
C-V16 and C-V17 of bin/cc-lint.sh, on a project of tests/test_templates.py
TestCcInsert, whose stand-in frama-c writes the run records. Test 23 runs
the probe with the host's GCC and skips without it."""

import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402
import test_templates as tt  # noqa: E402  (a module: its classes are not collected here)

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
TEMPLATES = REPO / "templates"
REFS = TEMPLATES / "c/skills/frama-c-launch/references"
TABLE = REFS / "dialect-flags.tsv"
TABLE_MD = REFS / "dialect-flags.md"
DIALECT = TEMPLATES / "c/tools/bin/framac-dialect.sh"
CC_LINT = TEMPLATES / "common/tools/bin/cc-lint.sh"

# An invented machine model of the form of Frama-C's (the fields the probe
# compares and the wchar_t macros), x86_64-like.
BASE = """alignof_double: 8
alignof_int: 4
alignof_long: 8
alignof_longdouble: 16
alignof_longlong: 8
alignof_ptr: 8
alignof_short: 2
char_is_unsigned: false
compiler: gcc
custom_defs:
    __SIZEOF_WCHAR_T__: '4'
    __WCHAR_MAX__: '0x7fffffff'
    __WCHAR_MIN__: (-__WCHAR_MAX__ - 1)
    __WCHAR_TYPE__: int
    __WCHAR_WIDTH__: '32'
little_endian: true
machdep_name: machdep_test_x86_64
sizeof_int: 4
sizeof_long: 8
sizeof_longdouble: 16
sizeof_longlong: 8
sizeof_ptr: 8
sizeof_short: 2
wchar_t: int
"""
GCC15 = {"__STDC__": "1", "__GNUC__": "15", "__GNUC_MINOR__": "2", "__BYTE_ORDER__": "__ORDER_LITTLE_ENDIAN__",
         "__STDC_VERSION__": "201710L"}
HOST_CC = {}
SANDBOX = []


def host_sandbox():
    """'' when the bwrap first on PATH runs the probe's own sandbox here
    (framac-dialect.sh SANDBOX: --unshare-all, / read-only), else the
    reason. Without it the probe refuses under the cc driver, so a test
    that needs a compiler's accepted row skips (GitHub's ubuntu-24.04
    runners restrict unprivileged user namespaces)."""
    if not SANDBOX:
        b = shutil.which("bwrap")
        if not b:
            SANDBOX.append("bwrap is not installed: the probe refuses to run without its sandbox")
        else:
            r = subprocess.run([b, "--die-with-parent", "--unshare-all", "--ro-bind", "/", "/", "--dev", "/dev",
                                "--proc", "/proc", "true"], capture_output=True, text=True, stdin=subprocess.DEVNULL)
            SANDBOX.append("" if r.returncode == 0 else
                           f"bwrap cannot create the probe's sandbox here ({r.stderr.strip()[-120:]}): the probe "
                           "refuses to run without it")
    return SANDBOX[0]


def host_cc(name):
    """The absolute path of the host's `name` (gcc, clang) when it compiles
    for x86_64 LP64, the target of the tests' base machdep; else None."""
    if name not in HOST_CC:
        p = shutil.which(name)
        ok = False
        if p:
            r = subprocess.run([p, "-dM", "-E", "-x", "c", "-"], input="", capture_output=True, text=True,
                               env=hermetic.minimal_env(os.environ["HOME"], os.environ["TMPDIR"]))
            ok = r.returncode == 0 and "#define __x86_64__ 1" in r.stdout and "#define __LP64__ 1" in r.stdout
        HOST_CC[name] = os.path.realpath(p) if ok else None
    return HOST_CC[name]


def answer(macros=None, uc=False, stdc=None, real=None, **kw):
    """The compiler's answers of a fixture: GCC 15.2 on x86_64 (gnu17), plain
    char unsigned with uc, another __STDC_VERSION__ with stdc ("" for none).
    An answer with none of macros, stdc and kw is `real`: the test runs the
    host's compiler instead (the linter accepts no row of a fixture), and is
    skipped when there is none."""
    a = {"macros": dict(GCC15 if macros is None else macros)}
    a["macros"].setdefault("__STDC__", "1")
    a["real"] = (macros is None and stdc is None and not kw) if real is None else real
    if uc:
        a["macros"]["__CHAR_UNSIGNED__"] = "1"
    if stdc is not None:
        a["macros"].pop("__STDC_VERSION__", None)
        if stdc:
            a["macros"]["__STDC_VERSION__"] = stdc
    a.update(kw)
    return a


class DialectBase(tt.CcScripts):
    project, pin, ins, run_unit = (tt.TestCcInsert.project, tt.TestCcInsert.pin, tt.TestCcInsert.ins,
                                   tt.TestCcInsert.run_unit)

    def env(self, root, **kw):
        """The environment of TestCcInsert, in the fixture mode of the probe
        (--answers); the linter refuses a fixture's rows whatever the
        environment."""
        e = tt.TestCcInsert.env(self, root, **kw)
        e.setdefault("AWP_DIALECT_FIXTURE", "1")
        return e
    BIN = tt.TestCcInsert.BIN + ["c/tools/bin/framac-dialect.sh"]
    STANDIN, CAT, VER = tt.TestCcInsert.STANDIN, tt.TestCcInsert.CAT, tt.TestCcInsert.VER
    PATCH_FILES = tt.TestCcInsert.PATCH_FILES + ("0018-rte-signed-div-guard.patch",)
    SRC = "int f(int a, int b)\n{\n\treturn a + b;\n}\n\nint g(int a)\n{\n\treturn a << 1;\n}\n"
    ISO = ("-wp", "-wp-rte", "-wp-fct=f")
    WRAP = ("-wp", "-wp-rte", "-wp-fct=f", "-no-warn-signed-overflow", "-rte-signed-div-guard")
    WLOG = "p-acsl/logs/T1.wrap.f.log"

    def patch_set(self, root, stamp="right", drop=()):
        """The patch set of TestCcInsert, with 0018 and an apply.sh that
        applies the `0*.patch` files (C-V16 (e) reads it)."""
        dg = tt.TestCcInsert.patch_set(self, root, stamp, drop)
        (root / "frama-c-patches/apply.sh").write_text(
            'HERE="$(cd "$(dirname "$0")" && pwd)"\nPATCHES=("$HERE"/0*.patch)\n'
            'for p in "${PATCHES[@]}"; do patch -p1 < "$p"; done\n')
        dg = subprocess.run(
            ["bash", "-c", "cd frama-c-patches && export LC_ALL=C && sha256sum apply.sh 0*.patch "
             "cabs2cil-c23-auto/cabs2cil-c23-auto.patch wp-cbits-bound-lemmas/cbits.mlw.patch "
             "wp-cbits-bound-lemmas/Cbits.v.realization | sha256sum"],
            cwd=root, capture_output=True, text=True, check=True).stdout.split()[0]
        if stamp != "none":
            (root / "fc/share/awp-patches.sha256").write_text(f"{dg if stamp == 'right' else 'f' * 64}  frama-c-patches\n")
        return dg

    def setup_root(self, name, src=None, args='["-cpp-extra-args=-DX=1"]'):
        root = self.project(name, src=self.SRC if src is None else src, ins=False, args=args)
        (root / "config/skills/frama-c-launch/references").mkdir(parents=True)
        shutil.copy2(TABLE, root / "config/skills/frama-c-launch/references/dialect-flags.tsv")
        (root / "base-test.yaml").write_text(BASE)
        dg = self.patch_set(root)
        toe = json.loads((root / "p-cc7/toe.json").read_text())
        toe["tool_identity"] = f"34.0 (Selenium)+awp-patches-{dg[:12]}"
        (root / "p-cc7/toe.json").write_text(json.dumps(toe))
        self.verdicts(root)
        return root

    def verdicts(self, root, rows=(("load.c", "T1", "f", "VERIFIED", "-"),)):
        (root / "p-acsl/verdicts.tsv").write_text(
            self.VER + "".join(f"{u}\t{t}\t{f}\t{v}\t1/1\t{n}\n" for u, t, f, v, n in rows))

    def dialect(self, root, *args):
        return self.run_script(root / "bin/framac-dialect.sh", *args, cwd=root, env=self.env(root))

    def record(self, root, entries, answers, proxy=False, expect=0):
        """The database, the base machdep and the probe from the answers."""
        (root / "cdb.json").write_text(json.dumps(entries))
        (root / "answers.json").write_text(json.dumps(answers))
        r = self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml", *(["--proxy"] if proxy else []),
                         "p")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        r = self.dialect(root, "--probe", *self.probe_mode(entries, answers), "p")
        self.assertEqual(r.returncode, expect, r.stdout + r.stderr)
        return r

    def probe_mode(self, entries, answers):
        """The arguments of --probe: the host's compiler when every answer is
        `real` (--compiler NAME=PATH), else the fixture (--answers)."""
        if not all(a.get("real") for a in answers.values()):
            return ["--answers", "answers.json"]
        if host_sandbox():
            # No sandbox, so no compiler's row: the record is checked from
            # the fixture, and the test skips where the linter would read
            # the probe rows (lint()).
            self.no_real = host_sandbox()
            return ["--answers", "answers.json"]
        names = set()
        for e in entries:
            w = [x for x in (e.get("arguments") or shlex.split(e["command"])) if x not in ("ccache", "distcc", "sccache")]
            names.add(w[0])
        out = []
        for n in sorted(names):
            p = host_cc(n)
            if p is None:
                self.skipTest(f"no host {n} for x86_64 LP64: the linter accepts only a compiler's probe rows")
            out += ["--compiler", f"{n}={p}"]
        return out

    def entry(self, root, *flags, cc="gcc", unit="load.c"):
        return {"directory": str(root / "src"), "file": unit, "arguments": [cc, *flags, "-c", "-o", "x.o", unit]}

    def lay(self, name, *flags, ans=None, cc="gcc", proxy=False, runs=(ISO,), src=None, expect=0):
        root = self.setup_root(name, src=src)
        self.last = self.record(root, [self.entry(root, *flags, cc=cc)], {"load.c": ans or answer()}, proxy=proxy,
                                expect=expect)
        for opts in runs:
            log = self.WLOG if "-no-warn-signed-overflow" in opts else "p-acsl/logs/T1.log"
            r = self.run_unit(root, *opts, log=log)
            self.assertEqual(r.returncode, 0, r.stderr)
        return root

    def rows(self, root, unit="load.c"):
        out = {}
        for l in (root / "p-acsl/dialect.tsv").read_text().splitlines()[1:]:
            c = l.split("\t")
            if c[0] == unit:
                out.setdefault(c[1], []).append(c)
        return out

    def lint(self, root, *extra, reserved=True, rules=("C-V16", "C-V17")):
        if getattr(self, "no_real", None):
            self.skipTest(self.no_real)
        lint = root / "bin/cc-lint.sh"
        if not reserved:
            text = lint.read_text()
            self.assertEqual(text.count("WRAP_MODE_RESERVED = True"), 1)
            lint.write_text(text.replace("WRAP_MODE_RESERVED = True", "WRAP_MODE_RESERVED = False"))
        r = self.run_script(lint, "--overlay", "p-acsl", *extra, cwd=root, env=self.env(root))
        if not reserved:
            lint.write_text(text)
        self.assertIn(r.returncode, (0, 1), r.stdout + r.stderr)
        pat = r"(FAIL|WARN) (" + "|".join(rules) + r") "
        return r, [l for l in r.stdout.splitlines() if re.match(pat, l)]

    def wrapped(self, name, *flags, notes="dialect: wrap", **kw):
        """A unit of -fwrapv banked in wrap mode for f, with every condition."""
        root = self.lay(name, *(flags or ("-fwrapv",)), runs=(self.ISO, self.WRAP), **kw)
        self.verdicts(root, (("load.c", "T1", "f", "VERIFIED", notes),))
        return root

    def edit_record(self, root, fn, log="p-acsl/logs/T1.log", n=1):
        p = root / log
        out, k = [], 0
        for line in p.read_text().split("\n"):
            if line.startswith("frama-c-run: "):
                k += 1
                if k == n:
                    line = "frama-c-run: " + json.dumps(fn(json.loads(line[len("frama-c-run: "):])))
            out.append(line)
        p.write_text("\n".join(out))

    @staticmethod
    def before_source(*words):
        return lambda a: a[:-1] + list(words) + a[-1:]


class TestDialectRecord(DialectBase):
    """Tests 1 to 7: the record, the machdeps, the probe (fixture mode)."""

    def test_01_unsigned_char(self):
        root = self.lay("uc", "-funsigned-char", ans=answer(uc=True), runs=())
        rows = self.rows(root)
        self.assertEqual(rows["char"][0][2:7], ["unsigned", "machine", "-funsigned-char",
                                                "field:char_is_unsigned=true", "yes"])
        md = [p for p in (root / "p-acsl/machdep").iterdir() if p.name != "base.yaml"]
        gen = [p for p in md if "char_is_unsigned: true" in p.read_text()]
        self.assertEqual(len(gen), 1)
        base = (root / "p-acsl/machdep/base.yaml").read_text().split("\n")
        diff = [(a, b) for a, b in zip(base, gen[0].read_text().split("\n")) if a != b]
        self.assertEqual(diff, [("char_is_unsigned: false", "char_is_unsigned: true")])
        self.assertEqual(gen[0].name, hashlib.sha256(gen[0].read_bytes()).hexdigest()[:12] + ".yaml")
        pp = json.loads((root / "p-acsl/pp-args.tsv").read_text().splitlines()[1].split("\t")[1])
        self.assertIn(f"-machdep=${{ROOT}}/p-acsl/machdep/{gen[0].name}", pp)

    def test_02_m32_probe_fails(self):
        root = self.setup_root("m32")
        r = self.record(root, [self.entry(root, "-m32")],
                        {"load.c": answer(fields={"sizeof_long": 4, "sizeof_ptr": 4})}, expect=1)
        self.assertIn("dialect: load.c: probe fails sizeof_long (machdep 8, compiler 4)", r.stdout)
        self.assertIn("dialect: load.c: probe fails sizeof_ptr (machdep 8, compiler 4)", r.stdout)
        probe = (root / "p-acsl/dialect-probe.tsv").read_text()
        self.assertIn("\tfail sizeof_long sizeof_ptr\t", probe)
        # The gate fails the unit; so does C-V16 for a banked row of it.
        self.assertEqual(self.run_unit(root, *self.ISO).returncode, 0)
        _, lines = self.lint(root)
        self.assertTrue(any("the probe of load.c is 'fail sizeof_long sizeof_ptr', not pass" in l for l in lines), lines)

    def test_03_strict_overflow(self):
        root = self.lay("so", "-fno-strict-overflow", runs=())
        rows = self.rows(root)
        self.assertEqual(rows["compiler"][0][2], "gcc 15.2")
        self.assertEqual(rows["overflow"][0][2:4], ["wrap", "defines"])
        self.assertEqual(rows["pointer-overflow"][0][2:4], ["wrap", "defines-unmapped"])
        old = dict(GCC15, __GNUC__="7", __GNUC_MINOR__="5")
        root = self.lay("so7", "-fno-strict-overflow", ans=answer(old), runs=())
        self.assertEqual(self.rows(root)["overflow"][0][2], "unknown")
        self.assertIn("before GCC 8", self.rows(root)["overflow"][0][7])
        # -fwrapv under GCC 7.5 is not the flag of the GCC 8 clause, and 7.5
        # is not a checked version either: unknown.
        root = self.lay("w7", "-fwrapv", ans=answer(old), runs=())
        self.assertEqual(self.rows(root)["overflow"][0][2], "unknown")

    def test_04_unknown(self):
        for n, (flags, word) in enumerate(((("-fsome-new-flag",), "-fsome-new-flag"), (("-EB",), "-EB"),
                            (("-Xclang", "-fnative-half-type"), "-Xclang -fnative-half-type"),
                            (("-Wp,-I,inc",), "-Wp,-I,inc"), (("-gnu",), "-gnu"),
                            (("-Wp,-MD,e.d,-fnew-thing",), "-Wp,-fnew-thing"))):
            root = self.lay(f"u{n}", *flags, ans=answer(real=False), runs=())
            unk = [r for r in self.rows(root).get("flag", []) if r[3] == "unknown"]
            self.assertEqual([r[2] for r in unk], [word])
        root = self.lay("plain", "-O2", "-Wall", "-g", runs=())
        # The compiler row and the standard (the compiler's default: Frama-C's
        # own c11 is never assumed); no other row.
        self.assertEqual(sorted(self.rows(root)), ["compiler", "std"])
        self.assertEqual(self.rows(root)["std"][0][7], "compiler default")

    def test_04b_words_handed_on(self):
        """The words of -Wp,, -Xpreprocessor and -Xclang are read, not
        skipped: a machine flag through -Wp, is the machine row, a macro is a
        cpp row that pp-args.tsv must carry, a dependency file is neutral."""
        root = self.lay("xc", "-Xclang", "-fwrapv", ans=answer(real=False), runs=())
        self.assertEqual(self.rows(root)["overflow"][0][2:5], ["wrap", "defines", "-Xclang -fwrapv"])
        root = self.lay("wp", "-O2", "-Wp,-MD,e.d,-funsigned-char,-fshort-enums,-DFOO=1", "-Xpreprocessor", "-fwrapv",
                        "-Xpreprocessor", "-DBAR", "-pthread", ans=answer(uc=True, enum_ok=[1], real=True), runs=())
        rows = self.rows(root)
        self.assertEqual(rows["char"][0][2:5], ["unsigned", "machine", "-Wp,-funsigned-char"])
        self.assertEqual(rows["enums"][0][2:5], ["short", "machine", "-Wp,-fshort-enums"])
        self.assertEqual(rows["overflow"][0][2], "wrap")
        self.assertEqual(sorted(r[2] for r in rows["flag"]), ["-Wp,-DFOO=1", "-Xpreprocessor -DBAR", "-pthread"])
        pp = json.loads((root / "p-acsl/pp-args.tsv").read_text().splitlines()[1].split("\t")[1])
        cpp = next(a for a in pp if a.startswith("-cpp-extra-args=")).split()
        for w in ("-DFOO=1", "-DBAR", "-D_REENTRANT"):
            self.assertIn(w, cpp)
        # C-V16 (a): the row of pp-args.tsv that drops a carried word fails.
        self.assertEqual(self.run_unit(root, *self.ISO).returncode, 0)
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertEqual(lines, [])
        p = root / "p-acsl/pp-args.tsv"
        p.write_text(p.read_text().replace(" -D_REENTRANT", ""))
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("-cpp-extra-args does not hold -D_REENTRANT" in l for l in lines), lines)

    def test_04d_compiler_is_the_authority(self):
        """The record must equal the compiler's answers: a -funsigned-char
        the compiler does not honour, an overflow mode it reports otherwise,
        a standard it does not give, each fail the unit with the field."""
        for name, flags, ans, field in (("ch", ("-funsigned-char",), answer(real=False),
                                         "char (record unsigned, compiler signed)"),
                                        ("ov", ("-fwrapv",), answer(overflow="iso"), "overflow (record wrap, compiler iso)"),
                                        ("sd", ("-std=gnu11",), answer(real=False), "std (record gnu11, compiler gnu17)")):
            with self.subTest(name):
                root = self.lay(name, *flags, ans=ans, expect=1, runs=())
                self.assertIn(f"dialect: load.c: probe fails {field}", self.last.stdout)
                _, lines = self.lint(root, rules=("C-V16",))
                self.assertTrue(any("probe" in l and "load.c" in l for l in lines), lines)

    def test_04f_empty_answer(self):
        """An answer of -dM -E with no __STDC__ (empty: the command wrote
        its output elsewhere) is a probe error, never a compiler `other`."""
        for n, macros in enumerate(({}, {"__GNUC__": "15"})):
            with self.subTest(macros=macros):
                root = self.setup_root(f"em{n}")
                self.record(root, [self.entry(root, "-O2")], {"load.c": {"macros": macros}}, expect=1)
                row = (root / "p-acsl/dialect-probe.tsv").read_text().splitlines()[1].split("\t")
                self.assertTrue(row[11].startswith("error -dM -E gave no __STDC__"), row)

    def test_04e_fixture_rows_refused(self):
        """A probe row written from --answers is refused by C-V16 whatever
        the environment (AWP_DIALECT_FIXTURE only lets the script read the
        answers); a compiler's row of the same unit is accepted."""
        root = self.lay("fx", ans=answer(real=False))
        for env in (tt.TestCcInsert.env(self, root), self.env(root)):
            r = self.run_script(root / "bin/cc-lint.sh", "--overlay", "p-acsl", cwd=root, env=env)
            self.assertIn("the row of load.c was not written by a compiler (path fixture", r.stdout)
        root = self.lay("fxr")
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertEqual(lines, [])

    def test_04c_nested_response_file(self):
        """A nested @file is read relative to the entry's directory, as GCC
        and Clang read it, and with GCC's quoting (a backslash escapes in
        single quotes too)."""
        root = self.setup_root("rsp")
        (root / "src/sub").mkdir()
        (root / "src/sub/a.rsp").write_text("@b.rsp\n")
        (root / "src/sub/b.rsp").write_text("-fwrapv\n")
        (root / "src/b.rsp").write_text("-funsigned-char '-DQ=a\\'b'\n")
        e = {"directory": str(root / "src"), "file": "load.c", "arguments": ["gcc", "@sub/a.rsp", "-c", "load.c"]}
        self.record(root, [e], {"load.c": answer(uc=True)})
        rows = self.rows(root)
        self.assertEqual(rows["char"][0][2], "unsigned")
        self.assertNotIn("overflow", rows)
        db = json.loads((root / "p-acsl/dialect-db.json").read_text())[0]
        self.assertIn("-DQ=a'b", db["arguments"])
        self.assertEqual(db["raw"], ["gcc", "@sub/a.rsp", "-c", "load.c"])

    def test_05_last_wins(self):
        for flags, fam, want in ((("-fwrapv", "-fno-wrapv"), "overflow", "iso"),
                                 (("-funsigned-char", "-fsigned-char"), "char", "signed"),
                                 (("-fshort-enums", "-fno-short-enums"), "enums", "int"),
                                 (("-fwrapv", "-fstrict-overflow"), "overflow", "iso"),
                                 (("-fwrapv", "-ftrapv"), "overflow", "unknown"),
                                 (("-ftrapv", "-fwrapv"), "overflow", "unknown"),
                                 (("-ftrapv",), "overflow", "trap"),
                                 (("-ftrapv", "-fno-trapv"), "overflow", "iso")):
            with self.subTest(flags=flags):
                root = self.lay("lw" + "".join(flags).replace("-", "_"), *flags, runs=())
                self.assertEqual(self.rows(root)[fam][0][2], want)

    def test_06_database_forms(self):
        root = self.setup_root("cmd")
        src = str(root / "src")
        a = {"directory": src, "file": "load.c", "command": "ccache gcc -O2 '-DNAME=\"a b\"' -fwrapv -c load.c"}
        self.record(root, [a], {"load.c": answer()})
        one = (root / "p-acsl/dialect.tsv").read_text()
        db = json.loads((root / "p-acsl/dialect-db.json").read_text())
        self.assertIn('-DNAME="a b"', db[0]["arguments"])
        b = {"directory": src, "file": "load.c",
             "arguments": ["ccache", "gcc", "-O2", '-DNAME="a b"', "-fwrapv", "-c", "load.c"]}
        self.record(root, [b], {"load.c": answer()})
        self.assertEqual((root / "p-acsl/dialect.tsv").read_text(), one)
        # A response file is expanded; an unreadable one is an unknown row.
        (root / "src/flags.rsp").write_text("-funsigned-char '-DY=1 2'\n")
        self.record(root, [{"directory": src, "file": "load.c", "arguments": ["gcc", "@flags.rsp", "-c", "load.c"]}],
                    {"load.c": answer(uc=True)})
        self.assertEqual(self.rows(root)["char"][0][2], "unsigned")
        self.assertIn("-DY=1 2", json.loads((root / "p-acsl/dialect-db.json").read_text())[0]["arguments"])
        self.record(root, [{"directory": src, "file": "load.c", "arguments": ["gcc", "@nope.rsp", "-c", "load.c"]}],
                    {"load.c": answer(real=False)})
        rows = self.rows(root)
        self.assertEqual([r[2:4] for r in rows["flag"]], [["@nope.rsp", "unknown"]])
        self.assertEqual(rows["overflow"][0][2], "unknown")
        # Two entries of one file that differ in -fwrapv: the build is ambiguous.
        (root / "cdb.json").write_text(json.dumps([self.entry(root, "-fwrapv"), self.entry(root)]))
        r = self.dialect(root, "--db", "cdb.json", "p")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("dialect: load.c: two entries of the database differ", r.stdout)
        (root / "cdb.json").write_text(json.dumps([self.entry(root, "-O2"), self.entry(root, "-O1")]))
        self.assertEqual(self.dialect(root, "--db", "cdb.json", "p").returncode, 0)

    def test_07_proxy_and_target_defaults(self):
        arm = {"__GNUC__": "15", "__GNUC_MINOR__": "2", "__BYTE_ORDER__": "__ORDER_LITTLE_ENDIAN__",
               "__CHAR_UNSIGNED__": "1", "__STDC_VERSION__": "201710L"}
        root = self.lay("arm", "--target=arm-none-eabi", "-mabi=aapcs", ans=answer(arm), proxy=True, runs=())
        rows = self.rows(root)
        self.assertEqual(rows["char"][0][2:8], ["unsigned", "machine", "-", "field:char_is_unsigned=true", "yes",
                                                "target default"])
        self.assertEqual(rows["target"][0][6:8], ["approx", "proxy base-test; not compared: floating-point formats, "
                                                            "custom defines, max_align_t"])
        self.assertTrue(any("char_is_unsigned: true" in p.read_text() for p in (root / "p-acsl/machdep").iterdir()
                            if p.name != "base.yaml"))
        root = self.lay("arm1", "-mcpu=cortex-m4", ans=answer(arm, enum_ok=[1]), proxy=True, runs=())
        self.assertEqual(self.rows(root)["enums"][0][2:8], ["short", "machine", "-", "opt:-enums=gcc-short-enums",
                                                            "yes", "target default"])
        self.assertIn('"-enums=gcc-short-enums"', (root / "p-acsl/pp-args.tsv").read_text())
        root = self.setup_root("arm2")
        r = self.record(root, [self.entry(root)], {"load.c": answer(arm, enum_ok=[2])}, proxy=True, expect=1)
        self.assertIn("dialect: load.c: probe fails enum_size", r.stdout)
        root = self.lay("gnu23", ans=answer(dict(GCC15, __STDC_VERSION__="202311L")), runs=())
        self.assertEqual(self.rows(root)["std"][0][2:8], ["gnu23", "language", "-", "-std=c23", "yes",
                                                          "compiler default"])
        pp = json.loads((root / "p-acsl/pp-args.tsv").read_text().splitlines()[1].split("\t")[1])
        self.assertIn("-std=c23", pp)
        self.assertIn("-cpp-extra-args=-DX=1 -std=gnu23", pp)
        root = self.setup_root("err")
        r = self.record(root, [self.entry(root)], {"load.c": answer(control="unknown argument -fx")}, expect=1)
        self.assertIn("dialect: load.c: probe error unknown argument -fx", r.stdout)

    def test_probe_check_and_wraps(self):
        """--probe --check compares with the committed file; --wraps writes
        the lines of one function from the WP report of its ISO log."""
        root = self.lay("chk", ans=answer(real=False), runs=())
        self.assertEqual(self.dialect(root, "--probe", "--check", "--answers", "answers.json", "p").returncode, 0)
        (root / "answers.json").write_text(json.dumps({"load.c": answer(fields={"sizeof_int": 2})}))
        r = self.dialect(root, "--probe", "--check", "--answers", "answers.json", "p")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("differs from what the probe gives now", r.stdout)
        rep = [{"goal": "typed_f_assert_rte_signed_overflow", "property": "f_assert_rte_signed_overflow",
                "function": "f", "line": 3, "passed": False, "verdict": "timeout"},
               {"goal": "typed_f_assert_rte_signed_overflow_2", "property": "f_assert_rte_signed_overflow_2",
                "function": "f", "line": 3, "passed": True, "verdict": "valid"},
               {"goal": "typed_g_assert_rte_signed_overflow", "property": "g_assert_rte_signed_overflow",
                "function": "g", "line": 8, "passed": False, "verdict": "timeout"}]
        (root / "rep.json").write_text(json.dumps(rep))
        self.assertEqual(self.dialect(root, "--wraps", "p", "load.c", "f", "rep.json").returncode, 0)
        self.assertEqual((root / "p-acsl/dialect-wraps.tsv").read_text(),
                         "unit\tfunction\tgoal\tline\tverdict\nload.c\tf\ttyped_f_assert_rte_signed_overflow\t3\ttimeout\n")

    def test_split_db(self):
        """The parse oracle's splitter: a command split by the shell rules,
        the -I/-D/-U/-include/-isystem words kept and quoted."""
        root = self.setup_root("split")
        (root / "db.json").write_text(json.dumps([
            {"directory": "/b", "file": "a.c", "command": "gcc -I inc '-DNAME=\"a b\"' -O2 -include x.h -c a.c"},
            {"directory": "/b", "file": "b.c", "arguments": ["gcc", "-Iy", "-fwrapv", "b.c"]}]))
        r = self.dialect(root, "--split-db", "db.json", "5")
        self.assertEqual(r.stdout, "a.c\t-I inc '-DNAME=\"a b\"' -include x.h\nb.c\t-Iy\n", r.stderr)
        onb = (TEMPLATES / "c/tools/bin/framac-onboard.sh").read_text()
        self.assertIn("framac-dialect.sh\" --split-db", onb)
        self.assertNotIn('split(" ")', onb)


class TestDialectRules(DialectBase):
    """Tests 8 to 14: C-V16 and C-V17."""

    def test_08_iso_banked_passes(self):
        root = self.lay("iso", "-funsigned-char", ans=answer(uc=True))
        r, lines = self.lint(root)
        self.assertEqual(lines, [], r.stdout)

    def test_08_signed_overflow_option(self):
        # -no-warn-signed-overflow for a unit whose setting is iso.
        root = self.wrapped("iso-w", "-O2")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("the overflow setting of load.c is iso, not wrap" in l for l in lines), lines)
        # A unit with wrap and a verdict row without the mark.
        root = self.wrapped("nomark", notes="-")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("no row of verdicts.tsv for f says dialect: wrap" in l for l in lines), lines)
        # In the ISO log rather than a wrap log.
        root = self.lay("inlog", "-fwrapv", runs=(self.WRAP,))
        p = root / self.WLOG
        (root / "p-acsl/logs/T1.log").write_text(p.read_text())
        p.unlink()
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("-no-warn-signed-overflow in the ISO log" in l for l in lines), lines)

    def test_08_wrap_licensed_and_reserved(self):
        root = self.wrapped("lic")
        (root / "fc/STANDIN_WP").write_text(json.dumps([
            {"goal": "typed_f_assert_rte_signed_overflow", "property": "f_assert_rte_signed_overflow",
             "function": "f", "line": 3, "passed": False, "verdict": "timeout"}]))
        (root / "p-acsl/logs/T1.log").unlink()
        r = self.run_unit(root, *self.ISO)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.dialect(root, "--wraps", "p", "load.c", "f", "p-acsl/logs/T1.wp.json").returncode, 0)
        (root / "p-acsl/dialect-wraps-review.tsv").write_text(
            "unit\tfunction\tgoal\tdisposition\nload.c\tf\ttyped_f_assert_rte_signed_overflow\trelied-on\n")
        r, lines = self.lint(root, reserved=False)
        self.assertEqual(lines, [], r.stdout)
        self.assertIn("INFO C-V17 catalogue T1: proved under dialect wrap (1 operations)", r.stdout)
        # Under the reserve (Q1, the person's acceptance): the same records fail.
        r, lines = self.lint(root)
        self.assertTrue(lines and all("wrap mode waits for a person's acceptance" in l for l in lines), lines)
        self.assertIn("INFO C-V16 load.c: the build defines signed overflow (-fwrapv)", r.stdout)

    def test_08_conditions(self):
        for name, edit, want in (
                ("nodivg", lambda a: [x for x in a if x != "-rte-signed-div-guard"], "no -rte-signed-div-guard"),
                ("nodiv", self.before_source("-rte-no-div"), "-rte-no-div: the division guard"),
                ("norte", lambda a: [x for x in a if x != "-wp-rte"], "no -wp-rte"),
                ("fct", lambda a: [x if x != "-wp-fct=f" else "-wp-fct=g" for x in a], "not -wp-fct=f")):
            with self.subTest(name):
                root = self.wrapped(name)
                self.edit_record(root, edit, log=self.WLOG)
                _, lines = self.lint(root, reserved=False)
                self.assertTrue(any(want in l for l in lines), lines)
        root = self.wrapped("opt", ans=answer(optimize=True))
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("has optimize yes" in l for l in lines), lines)

    def test_08_options(self):
        for name, words, want in (("md2", ("-machdep=gcc_x86_64",), "2 -machdep options, not one"),
                                  ("then", ("-then", "-wp-print"), "-then: after it"),
                                  ("lsn", ("-no-warn-left-shift-negative",), "-no-warn-left-shift-negative"),
                                  ("both", ("-warn-signed-overflow", "-no-warn-signed-overflow"), "at most one")):
            with self.subTest(name):
                root = self.lay(name)
                self.edit_record(root, self.before_source(*words))
                _, lines = self.lint(root)
                self.assertTrue(any(want in l for l in lines), lines)
        for name, words in (("wuo", ("-warn-unsigned-overflow",)), ("nac", ("-no-asm-contracts",)),
                            ("kwk", ("-kernel-warn-key=typing:implicit-function-declaration=error",))):
            with self.subTest(name):
                root = self.lay(name)
                self.edit_record(root, self.before_source(*words))
                _, lines = self.lint(root, rules=("C-V16",))
                self.assertEqual(lines, [])
        # A change of the record that changes the machdep digest: the old record fails.
        root = self.lay("chg")
        self.record(root, [self.entry(root, "-funsigned-char")], {"load.c": answer(uc=True)})
        _, lines = self.lint(root)
        self.assertTrue(any("is not the machdep of the current record" in l for l in lines), lines)

    def test_09_derived_files(self):
        root = self.lay("hand")
        p = root / "p-acsl/dialect.tsv"
        p.write_text(p.read_text().replace("gcc 15.2", "gcc 15.3"))
        _, lines = self.lint(root)
        self.assertTrue(any("dialect.tsv is not what bin/framac-dialect.sh computes" in l for l in lines), lines)
        root = self.lay("yaml")
        md = next(x for x in (root / "p-acsl/machdep").iterdir() if x.name != "base.yaml")
        md.write_text(md.read_text().replace("sizeof_int: 4", "sizeof_int: 8"))
        _, lines = self.lint(root)
        self.assertTrue(any("its name is not the digest of its content" in l for l in lines), lines)
        root = self.lay("pp")
        p = root / "p-acsl/pp-args.tsv"
        p.write_text(re.sub(r"-machdep=[^\"]+", "-machdep=gcc_x86_64", p.read_text()))
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("pp-args.tsv, the row of load.c: the -machdep is -machdep=gcc_x86_64" in l
                            for l in lines), lines)
        root = self.lay("nodb")
        (root / "p-acsl/dialect-db.json").unlink()
        _, lines = self.lint(root)
        self.assertEqual(lines, ["WARN C-V16 no recorded database (p-acsl/dialect-db.json): no dialect record; the "
                                 "build's flags are not checked; run bin/framac-dialect.sh p at onboarding"])

    def test_09h_tcb_rows(self):
        root = self.lay("tcb")
        (root / "p-acsl/tcb.tsv").write_text("id\tkind\tstatement\twhere_used\treducibility\n"
                                             "C1\tother\tUnder -fwrapv-pointer, gcc wraps p + n.\t-\tHARD\n"
                                             "S1\tother\tthe build passes -O2 and -I inc\t-\tHARD\n")
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertEqual(len(lines), 1, lines)
        self.assertIn("tcb.tsv C1: the statement names the dialect flag -fwrapv-pointer", lines[0])
        (root / "p-acsl/tcb.tsv").write_text("id\tkind\tstatement\twhere_used\treducibility\n"
                                             "C1\tcompiler\tUnder -fwrapv-pointer, gcc wraps p + n.\t-\tHARD\n")
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertEqual(lines, [])

    def test_10_patch(self):
        for name, drop, ident, ok in (("nop", True, True, False), ("yes", False, True, True),
                                      ("oth", False, False, False)):
            for src in (self.SRC, "int f(int a, int b) { return a / b; }\n",
                        "#define DIV(a, b) ((a) / (b))\nint f(int a, int b) { return DIV(a, b); }\n"):
                with self.subTest(name=name, src=src[:12]):
                    root = self.wrapped(name + str(len(src)), src=src)
                    (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
                    if drop:
                        (root / "frama-c-patches/0018-rte-signed-div-guard.patch").unlink()
                    if not ident:
                        toe = json.loads((root / "p-cc7/toe.json").read_text())
                        toe["tool_identity"] = "34.0 (Selenium)+awp-patches-0123456789ab"
                        (root / "p-cc7/toe.json").write_text(json.dumps(toe))
                    _, lines = self.lint(root, reserved=False, rules=("C-V16",))
                    pat = [l for l in lines if "0018" in l or "tool_identity" in l or "patch-set digest" in l]
                    self.assertEqual(bool(pat), not ok, lines)
        clang21 = {"__clang__": "1", "__clang_major__": "21", "__clang_minor__": "1", "__GNUC__": "4",
                   "__BYTE_ORDER__": "__ORDER_LITTLE_ENDIAN__", "__STDC_VERSION__": "201710L"}
        root = self.wrapped("c21", ans=answer(clang21, real=True), cc="clang")
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        _, lines = self.lint(root, reserved=False, rules=("C-V16",))
        self.assertEqual(lines, [])
        clang18 = dict(clang21, __clang_major__="18")
        root = self.wrapped("c18", ans=answer(clang18), cc="clang")
        self.assertEqual(self.rows(root)["overflow"][0][2], "unknown")
        _, lines = self.lint(root, reserved=False, rules=("C-V16",))
        self.assertTrue(any("the overflow setting of load.c is unknown" in l for l in lines), lines)
        root = self.lay("c18iso", "-O2", ans=answer(clang18), cc="clang", runs=())
        self.assertNotIn("overflow", self.rows(root))
        self.assertNotIn("flag", self.rows(root))

    def test_09i_gnu89_extern_inline(self):
        """C-V16 (i): a function declared extern inline in a unit of gnu89
        inline is not banked; the same under gnu11 is."""
        src = "extern inline int f(int a, int b)\n{\n\treturn a + b;\n}\n"
        for name, flags, stdc, bad in (("g89", ("-std=gnu89",), "", True), ("g89f", ("-fgnu89-inline",), None, True),
                                       ("g11", ("-std=gnu11",), "201112L", False)):
            with self.subTest(name):
                root = self.lay(name, *flags, src=src, ans=answer(stdc=stdc))
                _, lines = self.lint(root, rules=("C-V16",))
                self.assertEqual(any("is declared extern inline (load.c) in a unit of gnu89 inline" in l
                                     for l in lines), bad, lines)

    HDR = "#include \"h.h\"\nint g(int a)\n{\n\treturn a;\n}\n"

    def two_units(self, name, flags_b, src=None):
        root = self.setup_root(name, src=src or self.HDR)
        (root / "src/h.h").write_text("static inline int f(int a, int b) { return a + b; }\n")
        (root / "src/other.c").write_text(self.HDR)
        self.pin(root)
        self.record(root, [self.entry(root, "-fwrapv"), self.entry(root, *flags_b, unit="other.c")],
                    {"load.c": answer(), "other.c": answer(uc="-funsigned-char" in flags_b)})
        return root

    def test_11_header_function(self):
        root = self.two_units("hdr", ())
        for opts in (self.ISO, self.WRAP):
            log = self.WLOG if "-no-warn-signed-overflow" in opts else "p-acsl/logs/T1.log"
            self.assertEqual(self.run_unit(root, *opts, log=log).returncode, 0)
        self.verdicts(root, (("load.c", "T1", "f", "VERIFIED", "dialect: wrap"),))
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        _, lines = self.lint(root, reserved=False, rules=("C-V16",))
        self.assertTrue(any("defined in a header and a unit of the database has another overflow setting" in l
                            for l in lines), lines)
        # Two machdep digests, one verdict row: fails; one row per digest: passes.
        root = self.two_units("hdr2", ("-fwrapv", "-funsigned-char"))
        self.assertEqual(self.run_unit(root, *self.ISO).returncode, 0)
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("is defined in a header and the units of the database have 2 machdep" in l
                            for l in lines), lines)
        self.verdicts(root, (("load.c", "T1", "f", "VERIFIED", "-"), ("other.c", "T2", "f", "VERIFIED", "-")))
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertEqual([l for l in lines if "header" in l], [])

    def test_12b_carved_out_blocks(self):
        """C-V16 (f): a banked row of a carved-out unit fails: a
        machine-unmapped flag (-fpack-struct), and a target whose
        enumerations take 2 bytes."""
        root = self.lay("pack", "-fpack-struct", ans=answer(real=False))
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("the unit load.c is carved out (-fpack-struct:" in l for l in lines), lines)
        root = self.lay("en2", ans=answer(enum_ok=[2]), expect=1)
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("the unit load.c is carved out (size 2:" in l for l in lines), lines)

    def test_09b_exact_paths(self):
        """C-V16 (b): the -machdep of a record is the overlay's file itself
        (resolved), not a path that ends like it; C-V16 (e): apply.sh applies
        0018 through its PATCHES list, not a comment."""
        root = self.lay("evil")
        (root / "evilp-acsl/machdep").mkdir(parents=True)
        md = next(x for x in (root / "p-acsl/machdep").iterdir() if x.name != "base.yaml")
        shutil.copy2(md, root / "evilp-acsl/machdep" / md.name)
        self.edit_record(root, lambda a: [x.replace(str(root / "p-acsl/machdep"), str(root / "evilp-acsl/machdep"))
                                          if x.startswith("-machdep=") else x for x in a])
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("is not the machdep of the current record" in l for l in lines), lines)
        root = self.wrapped("cmt")
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        ap = root / "frama-c-patches/apply.sh"
        ap.write_text("# 0018-rte-signed-div-guard.patch is applied below\nPATCHES=(\"$HERE\"/0001*.patch)\n")
        _, lines = self.lint(root, reserved=False, rules=("C-V16",))
        self.assertTrue(any("apply.sh does not apply 0018-rte-signed-div-guard.patch" in l for l in lines), lines)

    def test_12_unknown_blocks(self):
        root = self.lay("unk", "-fsome-new-flag", ans=answer(real=False))
        _, lines = self.lint(root)
        self.assertTrue(any("of class unknown" in l and "-fsome-new-flag" in l for l in lines), lines)
        root = self.lay("trap", "-fwrapv", "-ftrapv")
        self.assertEqual(self.rows(root)["overflow"][0][2], "unknown")
        _, lines = self.lint(root, reserved=False)
        self.assertEqual(lines, [])
        root = self.wrapped("trapw", "-fwrapv", "-ftrapv")
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        _, lines = self.lint(root, reserved=False, rules=("C-V16",))
        self.assertTrue(any("the overflow setting of load.c is unknown" in l for l in lines), lines)

    def wraps_ready(self, name, ops=1):
        root = self.wrapped(name)
        rep = [{"goal": f"typed_f_assert_rte_signed_overflow_{i}", "property": f"f_assert_rte_signed_overflow_{i}",
                "function": "f", "line": 3, "passed": False, "verdict": "timeout"} for i in range(ops)]
        (root / "fc/STANDIN_WP").write_text(json.dumps(rep))
        (root / "p-acsl/logs/T1.log").unlink()
        r = self.run_unit(root, *self.ISO)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.dialect(root, "--wraps", "p", "load.c", "f", "p-acsl/logs/T1.wp.json").returncode, 0)
        (root / "p-acsl/dialect-wraps-review.tsv").write_text(
            "unit\tfunction\tgoal\tdisposition\n" + "".join(
                f"load.c\tf\ttyped_f_assert_rte_signed_overflow_{i}\trelied-on\n" for i in range(ops)))
        return root

    def test_13_wraps(self):
        root = self.wraps_ready("w0")
        _, lines = self.lint(root, reserved=False)
        self.assertEqual(lines, [])
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("holds 0 lines of it" in l for l in lines), lines)
        root = self.wraps_ready("w3", ops=3)
        p = root / "p-acsl/dialect-wraps.tsv"
        p.write_text("\n".join(p.read_text().split("\n")[:2]) + "\n")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("holds 1 lines of it, while bin/framac-dialect.sh --wraps gives 3" in l for l in lines))
        root = self.wraps_ready("nodisp")
        (root / "p-acsl/dialect-wraps-review.tsv").write_text("unit\tfunction\tgoal\tdisposition\n")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("has no disposition" in l for l in lines), lines)
        root = self.wraps_ready("finding")
        (root / "p-acsl/dialect-wraps-review.tsv").write_text(
            "unit\tfunction\tgoal\tdisposition\nload.c\tf\ttyped_f_assert_rte_signed_overflow_0\tfinding F9\n")
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("is neither relied-on nor finding" in l for l in lines), lines)
        (root / "p-found-issues.md").write_text("# Found issues\n\n## F9 — an overflow\n")
        _, lines = self.lint(root, reserved=False)
        self.assertEqual(lines, [])
        root = self.wraps_ready("norep")
        (root / "p-acsl/logs/T1.wp.json").unlink()
        _, lines = self.lint(root, reserved=False)
        self.assertTrue(any("the WP report p-acsl/logs/T1.wp.json of the ISO log is missing" in l for l in lines))
        root = self.wraps_ready("sha")
        p = root / "p-acsl/logs/T1.log"
        p.write_text(re.sub(r"src-sha256=\S+", "src-sha256=" + "0" * 64, p.read_text()))
        _, lines = self.lint(root, reserved=False, rules=("C-V17",))
        self.assertTrue(any("do not read the same text" in l for l in lines), lines)
        # No guard left open in ISO mode: wrap mode was not needed.
        root = self.wrapped("none")
        (root / "p-acsl/dialect-wraps.tsv").write_text("unit\tfunction\tgoal\tline\tverdict\n")
        _, lines = self.lint(root, reserved=False, rules=("C-V17",))
        self.assertTrue(any("wrap mode was not needed" in l for l in lines), lines)

    def test_14_migration(self):
        """A layout without dialect-db.json: exactly the one WARN line, and
        every other line of the linter is what a linter without the two
        rules prints."""
        root = self.lay("mig")
        (root / "p-acsl/dialect-db.json").unlink()
        r, lines = self.lint(root)
        self.assertEqual([l for l in r.stdout.splitlines() if "C-V16" in l or "C-V17" in l], lines)
        self.assertEqual(len(lines), 1)
        lint = root / "bin/cc-lint.sh"
        text = lint.read_text()
        stub = text.replace("def dialect_overlay(d, cat, ver, tcb, cv, read_c):",
                            "def dialect_overlay(d, cat, ver, tcb, cv, read_c):\n    return [], [], [], [], []\n\n"
                            "def dialect_overlay_unused(d, cat, ver, tcb, cv, read_c):")
        self.assertNotEqual(stub, text)
        lint.write_text(stub)
        r2 = self.run_script(lint, "--overlay", "p-acsl", cwd=root, env=self.env(root))
        self.assertEqual([l for l in r.stdout.splitlines() if l not in lines], r2.stdout.splitlines())


class TestDialectState(DialectBase):
    """§3.10 and §3.12: the --state lines, toe.json dialect_flags and the probe oracle."""

    def state(self, root):
        r = self.run_script(root / "bin/cc-lint.sh", "--state", "p", cwd=root, env=self.env(root))
        return r.stdout

    def test_state_and_profile(self):
        root = self.lay("st", "-funsigned-char", "-fwrapv", "-fno-strict-aliasing", "-fsome-new-flag",
                        ans=answer(uc=True, real=False), runs=())
        out = self.state(root)
        self.assertIn("dialect: 1 machine, 1 defines, 1 unmapped, 0 carved out, 1 unknown\n", out)
        self.assertIn("dialect-flags: -fno-strict-aliasing -funsigned-char -fwrapv\n", out)
        self.assertIn("profile: INCONSISTENT toe.json: dialect_flags is null", out)
        self.assertIn("profile: INCONSISTENT toe.json: oracles.gates does not hold", out)
        toe = json.loads((root / "p-cc7/toe.json").read_text())
        toe["dialect_flags"] = ["-fno-strict-aliasing", "-funsigned-char", "-fwrapv"]
        toe["oracles"] = {"model": [], "wp": [], "tests": [], "witnesses": [],
                          "gates": [{"id": "dialect-probe", "cmd": "bin/framac-dialect.sh --probe --check p"}]}
        (root / "p-cc7/toe.json").write_text(json.dumps(toe))
        self.assertNotIn("dialect", "\n".join(l for l in self.state(root).splitlines() if "INCONSISTENT" in l))
        (root / "p-acsl/dialect-db.json").unlink()
        out = self.state(root)
        self.assertIn("dialect: none (no recorded database)\ndialect-flags: none\n", out)
        self.assertIn("toe.json: dialect_flags is set while the overlay has no dialect-db.json", out)


class TestDialectFiles(unittest.TestCase):
    """Test 15 and the shipped texts."""

    def table(self):
        lines = TABLE.read_text().splitlines()
        return lines[0].split("\t"), [l.split("\t") for l in lines[1:]]

    def test_15_table(self):
        head, rows = self.table()
        self.assertEqual(head, ["flag", "arity", "family", "class", "setting", "frama_c", "exact", "note"])
        keys = [(r[0], r[2]) for r in rows]
        self.assertEqual(len(keys), len(set(keys)))
        for f in ("-fno-strict-overflow", "-fstrict-overflow"):
            self.assertEqual(sorted(r[2] for r in rows if r[0] == f), ["overflow", "pointer-overflow"])
        md = TABLE_MD.read_text()
        for r in rows:
            m = re.search(r"(?m)^\| `" + re.escape(r[0]) + r"` \| " + re.escape(r[2]) + r" \| " + re.escape(r[3])
                          + r" \| ([^|]+) \| ([^|]+) \|$", md)
            self.assertTrue(m and m.group(1).strip() and m.group(2).strip(), r[0])
        spec = [l for l in (REPO / "design/build-dialect.md").read_text().split("\n") if l.startswith("| `-")]
        names = {r[0] for r in rows}
        for l in spec:
            cell = l.split("|")[1]
            for w in re.findall(r"`([^`]+)`", cell):
                w = w.split(" ")[0].replace("*", "…").replace("[=n]", "")
                if w.endswith("…") and w[:-1] + "=" in names:
                    w = w[:-1] + "="
                if w in ("-I", "-D", "-U", "-include", "-imacros", "-isystem", "-idirafter", "-iquote", "-nostdinc",
                         "-O…", "-g…", "-W…", "-fstack-protector…", "-std=…", "-mabi=…", "--target=…", "-march=…",
                         "-mcpu=…", "-ftrivial-auto-var-init=…"):
                    w = {"-O…": "-O2", "-g…": "-g", "-std=…": "-std=", "-mabi=…": "-mabi=", "--target=…": "--target=",
                         "-march=…": "-march=", "-mcpu=…": "-mcpu=", "-fstack-protector…": "-fstack-protector",
                         "-ftrivial-auto-var-init=…": "-ftrivial-auto-var-init="}.get(w, w)
                self.assertIn(w, names, l)

    def test_checked_compilers_documented(self):
        """DL_WRAP_CHECKED is what dialect-flags.md lists as checked."""
        md = TABLE_MD.read_text()
        self.assertIn("| gcc | 8.0 | - |", md)
        self.assertIn("| clang | 21.1 | 21.1 |", md)
        s = DIALECT.read_text()
        self.assertIn('DL_WRAP_CHECKED = {"gcc": ((8, 0), None), "clang": ((21, 1), (21, 1))}', s)

    def test_dialect_rules_one_text(self):
        """The dialect rules are one text in framac-dialect.sh and in
        cc-lint.sh (C-V16), so that the two cannot disagree."""
        def block(p):
            s = p.read_text()
            return s[s.index("# --- dialect_rules: the same text"):s.index("# --- end of dialect_rules")]
        self.assertEqual(block(DIALECT), block(CC_LINT))
        # No name of the block is defined a second time in cc-lint.sh: the
        # later definition would replace the other (a lexer of depth format
        # 2 has its own dl_ functions).
        lint = CC_LINT.read_text()
        for name in re.findall(r"(?m)^(?:def |class )?([A-Za-z_]\w*)(?: =|\()", block(CC_LINT)):
            self.assertEqual(len(re.findall(r"(?m)^(?:def |class )?" + name + r"(?: =|\()", lint)), 1, name)

    def test_k5_and_docs(self):
        k5 = (TEMPLATES / "c/skills/model-acsl-sl/references/obligation-kinds.md").read_text()
        self.assertIn("The configuration of a proof is the `-cpp-extra-args` and the dialect of its unit", tt.norm(k5))
        self.assertIn("never about a runtime object", tt.norm(k5))
        opts = (TEMPLATES / "c/tools/bin/cc-run-options.txt").read_text()
        self.assertRegex(opts, r"(?m)^option\t-rte-signed-div-guard\tnone\t")
        self.assertTrue((TEMPLATES / "c/tools/frama-c-patches/0018-rte-signed-div-guard.patch").is_file())
        toe = (TEMPLATES / "common/skills/cc7-sl/references/toe-profile.md").read_text()
        self.assertIn("`dialect_flags`", toe)


@unittest.skipUnless(shutil.which("gcc"), "no gcc on PATH (test 23 runs the probe with the host's compiler)")
class TestDialectProbeGcc(DialectBase):
    """Test 23 and the review's cases: the probe with the host's GCC, on the
    build's exact command; the compiler is the authority."""

    GCC = shutil.which("gcc") or "gcc"

    def entry(self, root, *flags, cc=None, unit="load.c"):
        return {"directory": str(root / "src"), "file": unit,
                "arguments": [cc or self.GCC, *flags, "-c", "-o", "x.o", unit]}

    def probe(self, root, *flags, table=None, entry=None, args=()):
        if host_sandbox():
            self.skipTest(host_sandbox())
        if table is not None:
            (root / "config/skills/frama-c-launch/references/dialect-flags.tsv").write_text(table)
        (root / "cdb.json").write_text(json.dumps([entry or self.entry(root, *flags)]))
        self.assertEqual(self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml", "p").returncode, 0)
        return self.dialect(root, "--probe", *args, "p")

    def m32_works(self):
        r = subprocess.run([self.GCC, "-m32", "-fsyntax-only", "-x", "c", "-"], input="int x;\n", capture_output=True,
                           text=True, env=hermetic.minimal_env(os.environ["HOME"], os.environ["TMPDIR"]))
        return r.returncode == 0

    def prow(self, root):
        lines = (root / "p-acsl/dialect-probe.tsv").read_text().splitlines()
        return dict(zip(lines[0].split("\t"), lines[1].split("\t")))

    def test_23_probe(self):
        root = self.setup_root("gcc")
        before = sorted(p.name for p in (root / "src").iterdir())
        r = self.probe(root, "-funsigned-char")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        row = self.prow(root)
        self.assertEqual((row["compiler"], row["path"], row["char"], row["enum_size"], row["overflow"],
                          row["optimize"], row["probe"]), ("gcc", self.GCC, "unsigned", "4", "iso", "no", "pass"))
        self.assertRegex(row["id"], r"^[0-9a-f]{12}$")
        # Nothing was written into the build tree.
        self.assertEqual(sorted(p.name for p in (root / "src").iterdir()), before)
        # --check: the committed file is what the probe gives; a hand edit
        # of one cell is refused by its digest, and --check sees it.
        self.assertEqual(self.dialect(root, "--probe", "--check", "p").returncode, 0)
        p = root / "p-acsl/dialect-probe.tsv"
        p.write_text(p.read_text().replace("\tno\tpass\t", "\tno\tpass \t"))
        self.assertEqual(self.dialect(root, "--probe", "--check", "p").returncode, 1)
        self.assertEqual(self.run_unit(root, *self.ISO).returncode, 0)
        _, lines = self.lint(root, rules=("C-V16",))
        self.assertTrue(any("does not match its digest" in l for l in lines), lines)
        # The machdep generated without the field the flag maps to.
        table = TABLE.read_text().replace("field:char_is_unsigned=true", "-")
        r = self.probe(root, "-funsigned-char", table=table)
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("dialect: load.c: probe fails char_is_unsigned (machdep 0, compiler 1)", r.stdout)
        if not self.m32_works():
            self.skipTest("gcc -m32 does not compile here")
        r = self.probe(root, "-m32", table=TABLE.read_text())
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("dialect: load.c: probe fails sizeof_long (machdep 8, compiler 4)", r.stdout)

    def test_wp_machine_flags(self):
        """Review MAJOR 1: -Wp,-MD,e.d,-funsigned-char,-fshort-enums: GCC
        honours both words; the record has them and the probe passes. With
        the table's row removed, the parse misses the word (unknown, which
        blocks the unit) and the record takes the compiler's answer, so the
        machdep is still the compiler's."""
        root = self.setup_root("wp")
        r = self.probe(root, "-O2", "-Wp,-MD,e.d,-funsigned-char,-fshort-enums")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(self.rows(root)["char"][0][2], "unsigned")
        self.assertEqual(self.rows(root)["enums"][0][2], "short")
        self.assertEqual(self.prow(root)["probe"], "pass")
        self.assertFalse((root / "src/e.d").exists())
        table = "\n".join(l for l in TABLE.read_text().split("\n") if not l.startswith("-fshort-enums\t"))
        r = self.probe(root, "-O2", "-Wp,-MD,e.d,-fshort-enums", table=table)
        self.assertEqual(r.returncode, 0, r.stdout)
        rows = self.rows(root)
        self.assertEqual(rows["enums"][0][2], "short")
        self.assertEqual([x[3] for x in rows["flag"]], ["unknown"])
        self.assertEqual(self.prow(root)["probe"], "pass")

    def test_nested_response_file(self):
        """Review MAJOR 2: @sub/a.rsp holds @b.rsp; GCC reads ./b.rsp
        (-funsigned-char), not sub/b.rsp (-fwrapv). The record follows, and
        the probe runs the recorded command, so the compiler expands it."""
        root = self.setup_root("nest")
        (root / "src/sub").mkdir()
        (root / "src/sub/a.rsp").write_text("@b.rsp\n")
        (root / "src/sub/b.rsp").write_text("-fwrapv\n")
        (root / "src/b.rsp").write_text("-funsigned-char\n")
        r = self.probe(root, "@sub/a.rsp")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        row = self.prow(root)
        self.assertEqual((row["char"], row["overflow"], row["probe"]), ("unsigned", "iso", "pass"))
        self.assertNotIn("overflow", self.rows(root))
        # A response file that names an output option: refused.
        (root / "src/b.rsp").write_text("-funsigned-char -o y.o\n")
        r = self.probe(root, "@sub/a.rsp")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("a response file names an output option", r.stdout)

    def test_output_words(self):
        """Review round 2, MAJOR 1: --output=FILE and --output FILE are
        removed like -o; the file of the build tree is left as it was."""
        for n, words in enumerate((("--output=keep.o",), ("--output", "keep.o"))):
            with self.subTest(words=words):
                root = self.setup_root(f"out{n}")
                (root / "src/keep.o").write_text("the build's object\n")
                e = {"directory": str(root / "src"), "file": "load.c",
                     "arguments": [self.GCC, "-O2", "-c", *words, "load.c"]}
                r = self.probe(root, entry=e)
                self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
                row = self.prow(root)
                self.assertEqual((row["compiler"], row["probe"]), ("gcc", "pass"))
                self.assertEqual((root / "src/keep.o").read_text(), "the build's object\n")

    def nobwrap_env(self, root, path=None):
        """The test environment with a bwrap that does not work first on
        PATH: the probe sees no sandbox."""
        fake = root / "nobwrap"
        fake.mkdir(exist_ok=True)
        (fake / "bwrap").write_text("#!/bin/sh\nexit 1\n")
        (fake / "bwrap").chmod(0o755)
        return dict(self.env(root), PATH=f"{fake}:{path or os.environ.get('PATH', '/usr/bin:/bin')}")

    def test_writes_fail(self):
        """A word the probe does not remove and that writes (Clang's -MJ
        FILE) fails the probe in the sandbox, where the tree is read-only.
        Without a working bwrap the cc driver refuses to probe; another
        driver probes with a WARN, and the comparison of the entry's
        directory (recursively) and of the directories the command names
        catches a file rewritten in a subdirectory or outside."""
        clang = host_cc("clang")
        if clang is None:
            self.skipTest("no host clang for x86_64")
        root = self.setup_root("mj")
        e = {"directory": str(root / "src"), "file": "load.c",
             "arguments": [clang, "-O2", "-MJ", "side.json", "-c", "load.c"]}
        if not host_sandbox():
            r = self.probe(root, entry=e)
            self.assertEqual(r.returncode, 1, r.stdout)
            self.assertEqual(self.prow(root)["probe"][:6], "error ")
            self.assertFalse((root / "src/side.json").exists())
        # Another driver (no toe.json): a WARN, and the comparison (a bwrap
        # that fails is first on PATH, so this runs on every host).
        (root / "src/sub").mkdir()
        (root / "outside").mkdir()
        for n, (word, f) in enumerate((("sub/side.json", root / "src/sub/side.json"),
                                       (str(root / "outside/side.json"), root / "outside/side.json"))):
            with self.subTest(word=word):
                f.write_text("kept\n")
                os.utime(f, (1, 1))
                e["arguments"] = [clang, "-O2", "-MJ", word, "-c", "load.c"]
                (root / "cdb.json").write_text(json.dumps([e]))
                self.assertEqual(self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml",
                                              "p").returncode, 0)
                toe = root / "p-cc7/toe.json"
                keep = toe.read_text()
                toe.unlink()
                try:
                    r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "p", cwd=root,
                                        env=self.nobwrap_env(root))
                finally:
                    toe.write_text(keep)
                self.assertEqual(r.returncode, 1, r.stdout)
                self.assertIn("WARN dialect: the probe needs a sandbox", r.stdout)
                self.assertIn("probe error the probe wrote in", r.stdout)
                self.assertIn(f"(-MJ {word})", r.stdout)
                self.assertNotIn("\tother\t", (root / "p-acsl/dialect-probe.tsv").read_text())
        # A write no word names, in a subdirectory: only the recursive
        # comparison sees it (a compiler that logs into the tree).
        (root / "src/sub/log").write_text("")
        os.utime(root / "src/sub/log", (1, 1))
        cc = root / "cc.sh"
        cc.write_text(f"#!/bin/sh\necho x >> sub/log\nexec {self.GCC} \"$@\"\n")
        cc.chmod(0o755)
        (root / "cdb.json").write_text(json.dumps([{"directory": str(root / "src"), "file": "load.c",
                                                    "arguments": [str(cc), "-O2", "-c", "load.c"]}]))
        self.assertEqual(self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml", "p").returncode, 0)
        toe = root / "p-cc7/toe.json"
        keep = toe.read_text()
        toe.unlink()
        try:
            r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "p", cwd=root, env=self.nobwrap_env(root))
        finally:
            toe.write_text(keep)
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("sub/log (no word of the command names it)", r.stdout)

    def test_no_sandbox_cc_refuses(self):
        """Without a working bwrap (one that fails is first on PATH), the cc
        driver (PREFIX-cc7/toe.json) refuses to probe, and runs no compiler."""
        root = self.setup_root("nosb")
        (root / "cdb.json").write_text(json.dumps([self.entry(root, "-O2")]))
        self.assertEqual(self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml", "p").returncode, 0)
        r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "p", cwd=root, env=self.nobwrap_env(root))
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("FAIL dialect: probe refused: the probe needs a sandbox: bwrap", r.stdout)
        self.assertFalse((root / "p-acsl/dialect-probe.tsv").exists())

    def test_overflow_cannot_answer(self):
        """Review round 3: a GCC that cannot answer the overflow question
        (no assembler on PATH: -Q --help=common runs it) is a probe error
        naming the reason, never `-` with the comparison skipped."""
        if host_sandbox():
            self.skipTest(host_sandbox())
        root = self.setup_root("noas")
        tools = root / "tools"
        tools.mkdir()
        for t in ("bash", "env", "python3", "bwrap", "true"):
            w = shutil.which(t)
            if w:
                (tools / t).symlink_to(w)
        e = {"directory": str(root / "src"), "file": "load.c",
             "arguments": [self.GCC, "-fno-wrapv", "-Wp,-fwrapv", "-c", "load.c"]}
        (root / "cdb.json").write_text(json.dumps([e]))
        self.assertEqual(self.dialect(root, "--db", "cdb.json", "--base", root / "base-test.yaml", "p").returncode, 0)
        r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "p", cwd=root,
                            env=dict(self.env(root), PATH=str(tools)))
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("probe error gcc -Q --help=common gave no state of -fwrapv and -ftrapv: ", r.stdout)
        self.assertNotIn("\tpass\t", (root / "p-acsl/dialect-probe.tsv").read_text())
        # With the assembler: the compiler answers, and the record differs.
        r = self.dialect(root, "--probe", "p")
        self.assertIn("probe fails overflow (record wrap, compiler iso)", r.stdout)

    def test_overflow_from_the_compiler(self):
        """The overflow mode is read from GCC (-Q --help=common): -fwrapv and
        -fno-strict-overflow are wrap. A record that says otherwise fails."""
        root = self.setup_root("ovf")
        for flags, want in ((("-fwrapv",), "wrap"), (("-fno-strict-overflow",), "wrap"),
                            (("-fwrapv", "-fno-wrapv"), "iso"), (("-ftrapv",), "trap")):
            with self.subTest(flags=flags):
                r = self.probe(root, *flags, table=TABLE.read_text())
                self.assertEqual(self.prow(root)["overflow"], want, r.stdout)
        table = "\n".join(l for l in TABLE.read_text().split("\n") if not l.startswith("-fwrapv\t"))
        r = self.probe(root, "-fwrapv", table=table)
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("probe fails overflow (record iso, compiler wrap)", r.stdout)

    def test_optimize_spellings(self):
        """Review MAJOR 3: every spelling GCC accepts marks the unit, read in
        the build's own -E of the unit."""
        cases = ['__attribute ((optimize("no-wrapv"))) int f(int a) { return a + 1 > a; }\n',
                 '__attribute__( (optimize("no-wrapv")) ) int f(int a) { return a + 1 > a; }\n',
                 '[[gnu::optimize("no-wrapv")]] int f(int a) { return a + 1 > a; }\n',
                 '[[__gnu__::__optimize__("no-wrapv")]] int f(int a) { return a + 1 > a; }\n',
                 '#pragma GCC optimize ("no-wrapv")\nint f(int a) { return a + 1 > a; }\n',
                 '#pragma GCC push_options\nint f(int a) { return a + 1 > a; }\n#pragma GCC pop_options\n',
                 '#define O _Pragma("GCC optimize (\\"no-wrapv\\")")\nO\nint f(int a) { return a + 1 > a; }\n',
                 # Review round 2: an attribute between two C23 digit
                 # separators, which a lexer of literals reads as a
                 # character literal; the mark lexes nothing.
                 "int k = 1'000; __attribute__((optimize(\"no-wrapv\"))) int h(int a) { return a + 1'000 > a; }\n",
                 # A string that says optimize marks the unit: the closed side.
                 'const char *s = "optimize";\nint f(int a) { return a; }\n']
        for n, text in enumerate(cases):
            with self.subTest(text=text):
                root = self.setup_root(f"opt{n}", src=text)
                r = self.probe(root, "-O2", "-fwrapv", "-std=gnu2x")
                self.assertEqual(self.prow(root)["optimize"], "yes", r.stdout + r.stderr)
        root = self.setup_root("opt-none", src="int optimized, optimize_x, my_optimize;\nint f(int a) { return a; }\n")
        self.probe(root, "-O2", "-fwrapv")
        self.assertEqual(self.prow(root)["optimize"], "no")

    def test_compiler_path_and_environment(self):
        """The compiler is the database's absolute path: a bare name needs
        --compiler; a variable that changes the compiler refuses the probe."""
        root = self.setup_root("bare")
        r = self.probe(root, entry=self.entry(root, cc="gcc"))
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("names the compiler gcc without its path", r.stdout)
        r = self.dialect(root, "--probe", "--compiler", f"gcc={self.GCC}", "p")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(self.prow(root)["path"], self.GCC)
        # --check never takes the path from the committed row: a bare name
        # needs --compiler, and a row that names another compiler is refused.
        r = self.dialect(root, "--probe", "--check", "p")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("names the compiler gcc without its path", r.stdout)
        r = self.dialect(root, "--probe", "--check", "--compiler", f"gcc={self.GCC}", "p")
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn(f"dialect: load.c: ran {self.GCC}\n", r.stdout)
        (root / "cc").symlink_to(self.GCC)
        r = self.dialect(root, "--probe", "--check", "--compiler", f"gcc={root / 'cc'}", "p")
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn(f"the committed row names the compiler {self.GCC}, the database (or --compiler) gives "
                      f"{root / 'cc'}", r.stdout)
        for var in ("CCC_OVERRIDE_OPTIONS", "CPATH", "GCC_EXEC_PREFIX"):
            with self.subTest(var=var):
                r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "p", cwd=root,
                                    env=dict(self.env(root), **{var: "x"}))
                self.assertEqual(r.returncode, 1, r.stdout)
                self.assertIn(f"FAIL dialect: probe refused: the environment sets {var}", r.stdout)
        # --answers outside the fixture mode is refused.
        (root / "answers.json").write_text("{}")
        r = self.run_script(root / "bin/framac-dialect.sh", "--probe", "--answers", "answers.json", "p", cwd=root,
                            env=tt.TestCcInsert.env(self, root))
        self.assertEqual(r.returncode, 2, r.stdout)
        self.assertIn("--answers is the fixture mode", r.stderr)


if __name__ == "__main__":
    unittest.main()
