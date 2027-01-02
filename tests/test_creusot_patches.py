"""Level 1: awp's carried Creusot patches and the creusot SDK built from them.

The patches (templates/rust/tools/creusot-patches/) are applied by the creusot
SDK to Creusot at its pinned commit; each file is named with its sha256 in the
SDK's stamp and in its licence notice. These tests keep the records of the
patch set equal to its files (README, the SDK's notice of the modified Creusot,
the recipe's version), the fixed cargo config equal everywhere it is checked,
and the SDK's test cases and trusted list well-formed. They need no Creusot.
"""
import hashlib
import re
import sys
import unittest
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hermetic  # noqa: E402,F401

REPO = Path(__file__).resolve().parent.parent
PATCHES = REPO / "templates/rust/tools/creusot-patches"
SDK = REPO / "sdks/creusot"
PIN = "d58c6ef13673db600733aa44a0baf1eb4af5b9e9"
NIGHTLY = "nightly-2026-12-06"
CARGO_CONFIG = b'[patch.crates-io]\ncreusot-std = { path = "/opt/creusot/src/creusot/creusot-std" }\n'


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def patch_files(d=PATCHES):
    return sorted((p for p in d.glob("0*.patch")), key=lambda p: p.name.encode())


def patch_digest(d=PATCHES):
    """The patch-set digest: `(cd creusot-patches && LC_ALL=C sha256sum apply.sh 0*.patch) | sha256sum`,
    the formula of the SDK's stamp step (and of a project's identity check)."""
    names = [d / "apply.sh"] + patch_files(d)
    listing = "".join(f"{sha256(p.read_bytes())}  {p.name}\n" for p in names)
    return sha256(listing.encode())


def readme_rows(text):
    """{file: (sha256, date)} of the README's table of patches."""
    rows = {}
    for line in text.splitlines():
        m = re.match(r"^\| `(0\d{3}-[a-z0-9-]+\.patch)` \|.*\| `([0-9a-f]{64})` \| (\d{4}-\d{2}-\d{2}) \|", line)
        if m:
            rows[m.group(1)] = (m.group(2), m.group(3))
    return rows


class PatchSet(unittest.TestCase):
    def test_the_nine_files_and_their_records(self):
        """The README's table and the SDK's notice of the modified Creusot list exactly the patch files,
        each with its sha256 and the same date; the numbers are P1-P7, P14 and P15."""
        files = {p.name: sha256(p.read_bytes()) for p in patch_files()}
        self.assertEqual([n[:4] for n in files], ["0001", "0002", "0003", "0004", "0005", "0006", "0007", "0014",
                                                  "0015"])
        readme = readme_rows((PATCHES / "README.md").read_text())
        # the notice's table has three columns: file, sha256, date
        notice = {m.group(1): (m.group(2), m.group(3)) for m in re.finditer(
            r"^\| `(0\d{3}-[a-z0-9-]+\.patch)` \| `([0-9a-f]{64})` \| (\d{4}-\d{2}-\d{2}) \|$",
            (SDK / "files/share/licenses/creusot/NOTICE.md").read_text(), re.M)}
        self.assertEqual({k: v[0] for k, v in readme.items()}, files)
        self.assertEqual(notice, readme)
        self.assertIn(PIN, (SDK / "files/share/licenses/creusot/NOTICE.md").read_text())

    def test_a_changed_byte_changes_the_records_check(self):
        """The canary: one byte of a patch changed, and its sha256 no longer equals the README's, and the
        patch-set digest changes."""
        import shutil
        import tempfile
        with tempfile.TemporaryDirectory() as t:
            d = Path(t) / "creusot-patches"
            shutil.copytree(PATCHES, d)
            before = patch_digest(d)
            p = patch_files(d)[0]
            data = bytearray(p.read_bytes())
            data[-2] ^= 1
            p.write_bytes(bytes(data))
            self.assertNotEqual(patch_digest(d), before)
            self.assertNotEqual(readme_rows((d / "README.md").read_text())[p.name][0], sha256(p.read_bytes()))

    def test_the_readme_says_what_it_describes(self):
        text = (PATCHES / "README.md").read_text()
        head = text.split("## The patches")[0]
        self.assertIn("**An SDK with no stamp runs none of them**", head)
        self.assertIn("/opt/creusot/share/awp-creusot.stamp", head)
        self.assertIn(PIN, head)
        self.assertIn("**A campaign never writes in this directory.**", head)
        self.assertIn("`creusot-patches.proposed/`", head)
        self.assertIn("The patch files in this directory are offered under LGPL-2.1-or-later, as Creusot\nis.",
                      head)
        self.assertIn("**Derived equality on generic types is supported when the type's `DeepModel` is written "
                      "in the crate**", text)
        self.assertIn("**A generic type deriving `PartialOrd` or `Ord` stops the crate with E0277, as at the pin**",
                      text)
        self.assertIn("**No replay without Alt-Ergo has been run**", text)
        self.assertIn("## Tool assumptions of the pin", text)
        self.assertTrue((PATCHES / "apply.sh").stat().st_mode & 0o111)


class Recipe(unittest.TestCase):
    def setUp(self):
        self.text = (SDK / "sdkcraft.yaml").read_text()
        self.y = yaml.safe_load(self.text)

    def test_pin_version_and_nightly(self):
        """The version names the number of carried files; the checkout and the build's COMMIT are the pin;
        the nightly is the same in the recipe, the hooks and the SDK test."""
        n = len(patch_files())
        self.assertEqual(self.y["version"], f"0.17.0-d58c6ef13-awp.{n}")
        self.assertEqual(self.y["parts"]["creusot"]["source-commit"], PIN)
        self.assertIn(f"COMMIT={PIN}\n", self.text)
        for f in ("sdkcraft.yaml", "hooks/setup-project", "hooks/check-health"):
            with self.subTest(f=f):
                t = (SDK / f).read_text()
                self.assertIn(NIGHTLY, t)
                self.assertNotIn("nightly-2026-08-03", t)
        self.assertIn(NIGHTLY, (REPO / "sdks/test-sdk.sh").read_text())
        self.assertNotIn("f15b985", (SDK / "files/creusot.profile").read_text())
        self.assertIn("export CREUSOT_SDK_COMMIT=d58c6ef13\n", (SDK / "files/creusot.profile").read_text())
        self.assertIn('PINNED_SDK_COMMIT = "d58c6ef13"', (SDK / "mcp/creusot_mcp/__init__.py").read_text())

    def test_the_patches_come_from_the_template(self):
        """prepare.sh vendors the template's folder; the build applies it with apply.sh, checks the trusted
        list, replays patch 0015's proofs, writes the stamp and strips Colibri2."""
        prep = (SDK / "prepare.sh").read_text()
        self.assertIn('TOOLS=$HERE/../../templates/rust/tools', prep)
        self.assertIn('cp -a "$TOOLS/creusot-patches" "$HERE/vendor/"', prep)
        self.assertEqual(self.y["parts"]["creusot"]["after"], ["awp-vendor"])
        self.assertEqual(self.y["parts"]["awp-vendor"]["source"], "vendor")
        self.assertEqual(self.y["parts"]["awp-vendor"]["prime"], ["-awp-vendor"])
        build = self.y["parts"]["creusot"]["override-build"]
        for s in ('CREUSOT_SRC="$R/src/creusot" "$V/creusot-patches/apply.sh"',
                  '"$V/trusted-list.sh" "$R/src/creusot" > /tmp/trusted-now.tsv',
                  "cargo test --test why3 -- str_iter",
                  'rm -rf tests/.why3find',
                  '"$R/share/awp-creusot.stamp"',
                  'echo "creusot ${COMMIT:0:9}+awp.$n"',
                  "LC_ALL=C sha256sum apply.sh 0*.patch | sha256sum",
                  'rm -f "$CREUSOT_DATA_HOME/bin/colibri2"',
                  "--external colibri2",
                  'echo "why3 $WHY3_VERSION"', 'echo "why3find $WHY3FIND_VERSION"',
                  'echo "coma-prelude $PRELUDE_DIGEST"',
                  'cp /tmp/p15-replay-*.log "$R/share/build/"',
                  'rm_tmp "$SMOKE1" "$SMOKE2"',
                  "creusot-setup/src/tools_versions_urls.rs",
                  'cmp "/tmp/lic/$Z3_ZIP/bin/z3"', 'cmp "/tmp/lic/$CVC5_ZIP/bin/cvc5"'):
            with self.subTest(step=s):
                self.assertIn(s, build)
        self.assertLess(build.index("apply.sh"), build.index("./INSTALL"))
        self.assertLess(build.index("cargo test --test why3"), build.index('"$R/share/awp-creusot.stamp"'))
        self.assertLess(build.index('"$R/share/awp-creusot.stamp"'), build.index('rm -rf "$R/src/creusot/.git"'))
        # A temporary directory is removed only through rm_tmp's guard, never from a computed dirname.
        for line in build.splitlines():
            if "rm -rf" in line and line.strip() != 'rm -rf -- "$d"':   # rm_tmp's own, after its guard
                with self.subTest(line=line.strip()):
                    self.assertNotIn("$(", line)
                    self.assertNotRegex(line, r'"\$(p|p2|d|SMOKE1|SMOKE2|SEEDTMP)"')

    def test_one_cargo_config(self):
        """The fixed cargo config: the bytes setup-project writes are the ones whose sha256 the build, the
        health check and the SDK test compare."""
        h = sha256(CARGO_CONFIG)
        setup = (SDK / "hooks/setup-project").read_text()
        self.assertIn("printf '[patch.crates-io]\\ncreusot-std = { path = \"/opt/creusot/src/creusot/creusot-std\" }"
                      "\\n'", setup)
        self.assertNotIn("creusot config", setup.split("(At this Creusot")[0])
        self.assertIn(f"CARGO_CONFIG_SHA256={h}", self.text)
        self.assertIn(h, (SDK / "hooks/check-health").read_text())
        self.assertIn(h, (REPO / "sdks/test-sdk.sh").read_text())
        self.assertNotIn('cargo creusot config |', (SDK / "hooks/check-health").read_text())

    def test_the_trusted_list(self):
        """Five columns; the kinds of trusted-list.sh; the lines the patches add (std/ffi.rs of 0002,
        std/str_iter.rs of 0015) are the ones read by hand."""
        rows = [l.split("\t") for l in (SDK / "creusot-std-trusted.tsv").read_text().splitlines()
                if l and not l.startswith("#")]
        self.assertGreater(len(rows), 1000)
        kinds = {"trusted", "opaque", "law", "law+opaque", "builtin", "intrinsic", "trivial-if-param", "extern-spec", "comment"}
        for r in rows:
            self.assertEqual(len(r), 5, r)
            self.assertIn(r[3], kinds, r)
            self.assertTrue(r[1].isdigit(), r)
            self.assertEqual(r[4], "read" if r[0] in ("std/ffi.rs", "std/str_iter.rs") else "rule", r)
            if "law" in r[2] and "opaque" in r[2] and not r[2].lstrip().startswith("//"):
                self.assertEqual(r[3], "law+opaque", r)
        self.assertTrue(any(r[0] == "std/ffi.rs" for r in rows))
        self.assertTrue(any(r[0] == "std/str_iter.rs" for r in rows))
        self.assertEqual(rows, sorted(rows, key=lambda r: (r[0], int(r[1]))))

    def test_licences(self):
        """Creusot's modification notice ships; Z3's and CVC5's licences come from their release archives
        (the sha256 the installer checks), CVC4's from its source tag; the licence field names each."""
        build = self.y["parts"]["creusot"]["override-build"]
        for s in ("26d463cddad3901cbf86e3868c784914539f4e3f9b4de1a0b8dc2969806d60e2",
                  "30b6a718a6cfe1b2db056038cc32eda5410f6d02e5937622b5238645347f59d5",
                  "d0b54324ec2129697975da8753767fd255309947b87832917d32a78da7d16666",
                  "e6cac10f5b80177b21ef56660ea580120fb8b614ceacc8ba8907c0fcfd9a1e7c",
                  '"$V/licenses/cvc4/COPYING"', 'cp "$R/src/creusot/LICENSE"'):
            self.assertIn(s, build)
        self.assertEqual(sha256((SDK / "licenses/cvc4/COPYING").read_bytes()),
                         "e36e9ab422f18555f6b8b58385e37b0b83380194d7ff4d8bf3486626787b6f33")
        self.assertEqual(self.y["license"], "LGPL-2.1-or-later AND LicenseRef-OCamlPro-Non-Commercial-1.0 AND MIT "
                                            "AND BSD-3-Clause AND GPL-3.0-only")
        notice = (SDK / "files/share/licenses/creusot/NOTICE.md").read_text()
        self.assertIn("They are offered under LGPL-2.1-or-later, as Creusot is.", notice)


class Cases(unittest.TestCase):
    KINDS = ("failed", "failed-one", "proved", "refused", "all-proved", "why3find-time")

    def test_every_case(self):
        cases = sorted(p for p in (SDK / "tests/cases").iterdir() if p.is_dir())
        self.assertGreaterEqual(len([c for c in cases if c.name.startswith("cc_")]), 20)
        for c in cases:
            with self.subTest(case=c.name):
                self.assertIn('creusot-std = "0.17.0-dev"', (c / "Cargo.toml").read_text())
                self.assertIn(f'name = "{c.name}"', (c / "Cargo.toml").read_text())
                lines = (c / "expect").read_text().splitlines()
                for line in lines:
                    self.assertIn(line.split(" ")[0], self.KINDS, line)
                if c.name.startswith("cc_"):
                    text = (c / "src/lib.rs").read_text()
                    # the cases carry no reference to the records they were developed with
                    self.assertNotRegex(text, r"(?i)review \d|spike|job \d|batch\d|\.md\b")

    def test_each_patch_has_cases(self):
        readme = (SDK / "tests/README.md").read_text()
        for p in patch_files():
            with self.subTest(patch=p.name):
                self.assertRegex(readme, rf"\n\| {p.name[:4]} \(")


class UiCheck(unittest.TestCase):
    def test_the_expected_differences(self):
        """ui-check.sh compares each expected test's failure block and the suite's test count: the
        blocks of ui-expected.diff are exactly the tests of ui-expected.txt, in the suite's order."""
        names = [l.split("\t")[0] for l in (SDK / "tests/ui-expected.txt").read_text().splitlines()
                 if l and not l.startswith("#")]
        diff = (SDK / "tests/ui-expected.diff").read_text()
        heads = [l[:-len(": failure")] for l in diff.splitlines() if l.endswith(".rs: failure")]
        self.assertEqual(heads, names)
        script = (SDK / "ui-check.sh").read_text()
        self.assertIn('cmp -s "$W/ui-failed.diff" "$HERE/tests/ui-expected.diff"', script)
        self.assertIn('"$n failures out of $UI_TESTS tests"', script)
        self.assertIn("UI_TESTS=561", script)
