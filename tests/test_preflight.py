"""bin/preflight.sh of a generated project (design/auto-wp.md 4.1.1).

The script runs on the host before `workshop launch`. Here it runs with
stubs of `lxc`, `workshop`, `sdk`, `id`, `uname` and `df` first on a PATH
that holds nothing else of the host but the text tools it needs, so a
"not installed" case is not answered by the host's own LXD.

The `sdk info` stub replays tests/fixtures/preflight/: real output of
Workshop 0.9.11 (2026-12-14), neutralised (README.md there). No capture of
an unreachable Store exists: that case is a stub that fails with a message
which is not `no matching SDKs`.
"""
import os
import shutil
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
FIXTURES = REPO / "tests/fixtures/preflight"
# What the script may use besides the stubbed commands.
TOOLS = ("bash", "sh", "env", "sed", "awk", "grep", "head", "tr", "dirname", "cat")

SDK_STUB = r"""#!/bin/sh
# sdk info NAME --base BASE --arch ARCH, replayed from the fixtures.
echo "$*" >> "$STUB_LOG"
[ "$1" = info ] || { echo "error: unknown command $1"; exit 1; }
name=$2; base=; arch=
shift 2
while [ $# -gt 0 ]; do
    case "$1" in --base) base=$2; shift ;; --arch) arch=$2; shift ;; esac
    shift
done
if [ "${STORE:-up}" = down ]; then echo "error: stub: the Store does not answer"; exit 1; fi
case "$name" in frama-c-sdk|creusot|rocq|lean) ;; *) sed "s/nosuchsdkzz/$name/" "$FIXTURES/sdk-info.unknown-name.txt"; exit 1 ;; esac
f="$FIXTURES/sdk-info.$name.$base.$arch.txt"
# A base without any revision: the description, and no CHANNELS table.
[ -f "$f" ] || f="$FIXTURES/sdk-info.rocq.ubuntu@22.04.amd64.txt"
cat "$f"
"""


class TestPreflight(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="autowp-preflight-"))
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.bin = self.tmp / "stubs"
        self.bin.mkdir()
        for tool in TOOLS:
            path = shutil.which(tool)
            self.assertIsNotNone(path, tool)
            (self.bin / tool).symlink_to(path)
        self.log = self.tmp / "sdk.log"
        self.stub("lxc", 'case "$1" in\n'
                  f'  version) cat "{FIXTURES}/lxc-version.txt" ;;\n'
                  '  storage) echo "default,dir,/var/snap/lxd/common/lxd/storage-pools/default,,1,CREATED" ;;\n'
                  'esac\n')
        self.stub("workshop", "echo 0.9.11\n")
        self.stub("sdk", SDK_STUB, raw=True)
        self.stub("id", 'case "$1" in -u) echo 1000 ;; -un) echo alice ;; -nG) echo "alice adm lxd" ;; esac\n')
        self.stub("uname", "echo x86_64\n")
        self.stub("df", 'echo "Filesystem 1024-blocks Used Available Capacity Mounted on"\n'
                  'echo "/dev/x 205314024 100000000 52428800 66% /"\n')   # 50 GiB free

    def stub(self, name, body, raw=False):
        p = self.bin / name
        if os.path.lexists(p):
            p.unlink()
        p.write_text(body if raw else "#!/bin/sh\n" + body)
        p.chmod(0o755)

    @classmethod
    def setUpClass(cls):
        """One generated project per language; each test works on a copy."""
        cls.generated = Path(tempfile.mkdtemp(prefix="autowp-preflight-gen-"))
        cls.addClassCleanup(shutil.rmtree, cls.generated, ignore_errors=True)
        for language in ("c", "rust"):
            r = subprocess.run([sys.executable, str(REPO / "auto-wp.py"), f"--{language}", "--harness", "none",
                                str(cls.generated / language)], capture_output=True, text=True, stdin=subprocess.DEVNULL)
            assert r.returncode == 0, r.stderr

    def project(self, language="c"):
        d = self.tmp / f"proj-{language}"
        if not d.exists():
            shutil.copytree(self.generated / language, d, symlinks=True)
        return d

    def definition(self, d):
        return d / ".workshop/autowp.yaml"

    def edit(self, d, old, new):
        f = self.definition(d)
        text = f.read_text()
        self.assertIn(old, text)
        f.write_text(text.replace(old, new))

    def preflight(self, d, *args, **env):
        e = hermetic.minimal_env(os.environ["HOME"], os.environ["TMPDIR"], STUB_LOG=self.log, FIXTURES=FIXTURES, **env)
        e["PATH"] = str(self.bin)
        return subprocess.run([str(d / "bin/preflight.sh"), *args], capture_output=True, text=True,
                              env=e, stdin=subprocess.DEVNULL, cwd=self.tmp)

    def lines(self, r, status, check):
        return [line for line in r.stdout.splitlines() if line.startswith(status) and f" {check}:" in line]

    # --- the script is installed -------------------------------------------

    def test_installed_in_both_languages(self):
        for language in ("c", "rust"):
            p = self.project(language) / "bin/preflight.sh"
            self.assertTrue(p.is_file() and os.access(p, os.X_OK), language)
            self.assertEqual(p.read_bytes(), (REPO / "templates/common/tools/bin/preflight.sh").read_bytes())
            readme = (self.project(language) / "README.md").read_text()
            self.assertIn("bin/preflight.sh", readme.split("workshop launch\n", 1)[0],
                          f"{language}: the README names the check before `workshop launch`")

    def test_syntax(self):
        r = subprocess.run(["bash", "-n", str(REPO / "templates/common/tools/bin/preflight.sh")],
                           capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)

    # --- a ready host ------------------------------------------------------

    def test_ready_host_c(self):
        d = self.project("c")
        before = {p: p.read_bytes() for p in d.rglob("*") if p.is_file() and ".git" not in p.parts}
        r = self.preflight(d)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertNotIn("FAIL", r.stdout)
        self.assertNotIn("UNKNOWN", r.stdout)
        self.assertIn("PREFLIGHT-OK", r.stdout.splitlines()[-1])
        for n in range(1, 9):
            self.assertEqual(len(self.lines(r, "ok", f"P{n}")), 1, f"P{n}\n{r.stdout}")
        ok = "\n".join(self.lines(r, "ok", "P9"))
        self.assertIn("frama-c-sdk: latest/edge has revision 25 (34.0) for ubuntu@26.04, amd64", ok)
        self.assertIn("rocq: latest/edge has revision 18 (9.2.0)", ok)
        self.assertIn("lean: latest/edge has revision 16 (4.35.0)", ok)
        self.assertIn("project-autowp-packages", "\n".join(self.lines(r, "skip", "P9")))
        # The Store is asked for the definition's base and the host's architecture,
        # never for the project-local SDK.
        self.assertEqual(self.log.read_text().splitlines(),
                         [f"info {s} --base ubuntu@26.04 --arch amd64" for s in ("frama-c-sdk", "rocq", "lean")])
        # It changes nothing.
        self.assertEqual(before, {p: p.read_bytes() for p in d.rglob("*") if p.is_file() and ".git" not in p.parts})

    def test_ready_host_on_the_older_base(self):
        """ubuntu@24.04 is still a base the SDKs are built for: the Store is asked for it."""
        d = self.project("c")
        self.edit(d, "base: ubuntu@26.04", "base: ubuntu@24.04")
        r = self.preflight(d)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("frama-c-sdk: latest/edge has revision 12 (32.1) for ubuntu@24.04, amd64", r.stdout)
        self.assertEqual(self.log.read_text().splitlines(),
                         [f"info {s} --base ubuntu@24.04 --arch amd64" for s in ("frama-c-sdk", "rocq", "lean")])

    def test_ready_host_rust_and_directory_argument(self):
        d = self.project("rust")
        e = hermetic.minimal_env(os.environ["HOME"], os.environ["TMPDIR"], STUB_LOG=self.log, FIXTURES=FIXTURES)
        e["PATH"] = str(self.bin)
        # The copy of another project, given this project's directory.
        r = subprocess.run([str(self.project("c") / "bin/preflight.sh"), str(d)], capture_output=True, text=True, env=e)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("creusot: latest/edge has revision 15 (0.15.0-f15b985)", r.stdout)
        self.assertNotIn("frama-c-sdk", r.stdout)

    def test_arm64_host_asks_for_arm64(self):
        self.stub("uname", "echo aarch64\n")
        r = self.preflight(self.project("c"))
        self.assertIn("--arch arm64", self.log.read_text())
        # No arm64 fixture: the stub answers as for a base without a revision.
        self.assertEqual(r.returncode, 1)
        self.assertIn("no revision for ubuntu@26.04 (arm64) on latest/edge", r.stdout)

    # --- the Store ---------------------------------------------------------

    def test_base_without_revision(self):
        d = self.project("c")
        self.edit(d, "base: ubuntu@26.04", "base: ubuntu@22.04")
        r = self.preflight(d)
        self.assertEqual(r.returncode, 1, r.stdout)
        fails = self.lines(r, "FAIL", "P9")
        self.assertEqual(len(fails), 3, r.stdout)
        self.assertIn('rocq: no revision for ubuntu@22.04 (amd64) on latest/edge', r.stdout)
        self.assertIn('"rocq" SDK: Revision not found', r.stdout)
        self.assertIn("fix: sdk info rocq --arch amd64", r.stdout)
        self.assertNotIn("UNKNOWN", r.stdout)
        self.assertIn("PREFLIGHT-FAIL: 3 check(s) failed", r.stdout)

    def test_channel_without_revision(self):
        d = self.project("c")
        self.edit(d, "- name: rocq                   # Rocq 9.2, for the rocq skill\n    channel: latest/edge",
                  "- name: rocq                   # Rocq 9.2, for the rocq skill\n    channel: latest/stable")
        r = self.preflight(d)
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertEqual(len(self.lines(r, "FAIL", "P9")), 1, r.stdout)
        self.assertIn("rocq: no revision for ubuntu@26.04 (amd64) on latest/stable", r.stdout)
        # A channel the table does not list at all.
        self.edit(d, "channel: latest/stable", "channel: 9/stable")
        r = self.preflight(d)
        self.assertIn("rocq: no revision for ubuntu@26.04 (amd64) on 9/stable", r.stdout)

    def test_unknown_sdk_name(self):
        d = self.project("c")
        self.edit(d, "- name: lean ", "- name: leen ")
        r = self.preflight(d)
        self.assertEqual(r.returncode, 1, r.stdout)
        self.assertIn("FAIL     P9: leen: the SDK Store has no SDK of that name", r.stdout)
        self.assertNotIn("UNKNOWN", r.stdout)

    def test_store_unreachable_is_not_a_missing_revision(self):
        d = self.project("c")
        r = self.preflight(d, STORE="down")
        self.assertEqual(r.returncode, 3, r.stdout)
        self.assertEqual(len(self.lines(r, "UNKNOWN", "P9")), 3, r.stdout)
        self.assertIn("could not ask the SDK Store: error: stub: the Store does not answer", r.stdout)
        self.assertNotIn("FAIL", r.stdout.replace("PREFLIGHT-FAIL", ""))
        self.assertNotIn("Revision not found", r.stdout)
        self.assertIn("PREFLIGHT-UNKNOWN", r.stdout.splitlines()[-1])
        # A failure elsewhere still wins over the unknown.
        self.stub("uname", "echo riscv64\n")
        self.assertEqual(self.preflight(d, STORE="down").returncode, 1)

    def test_offline_skips_the_store(self):
        d = self.project("c")
        r = self.preflight(d, "--offline", STORE="down")
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("skip     P9: SDK Store revisions (--offline)", r.stdout)
        self.assertFalse(self.log.exists(), "sdk was called under --offline")

    def test_try_sdk_and_missing_channel_are_skipped(self):
        d = self.project("c")
        # As tests/lib/workshop.sh writes a try SDK: the name, no channel.
        self.edit(d, "- name: rocq                   # Rocq 9.2, for the rocq skill\n    channel: latest/edge\n",
                  "- name: try-rocq                   # Rocq 9.2, for the rocq skill\n")
        self.edit(d, "- name: lean                   # Lean 4 (elan, Lake, lean-lsp-mcp), for the lean skill\n"
                  "    channel: latest/edge\n", "- name: lean\n")
        r = self.preflight(d)
        self.assertEqual(r.returncode, 0, r.stdout)
        skips = "\n".join(self.lines(r, "skip", "P9"))
        self.assertIn("try-rocq: a try SDK packed on this host", skips)
        self.assertIn("lean: no channel in the definition", skips)
        self.assertEqual(self.log.read_text().splitlines(), ["info frama-c-sdk --base ubuntu@26.04 --arch amd64"])

    # --- the host ----------------------------------------------------------

    def assertFailure(self, r, check, *needles):
        self.assertEqual(r.returncode, 1, r.stdout)
        text = r.stdout
        self.assertEqual(len(self.lines(r, "FAIL", check)), 1, text)
        after = text.split(f"FAIL     {check}:", 1)[1].split("\n", 2)
        self.assertTrue(after[1].startswith("         fix: "), text)
        for needle in needles:
            self.assertIn(needle, after[0] + "\n" + after[1])

    def test_unsupported_architecture(self):
        self.stub("uname", "echo riscv64\n")
        r = self.preflight(self.project("c"))
        self.assertFailure(r, "P1", "riscv64")
        self.assertIn("skip     P9: SDK Store revisions (P1 failed)", r.stdout)

    def test_lxd_not_installed(self):
        (self.bin / "lxc").unlink()
        r = self.preflight(self.project("c"))
        self.assertFailure(r, "P2", "sudo snap install --channel=6/stable lxd")
        self.assertEqual(len(self.lines(r, "skip", "P3")), 1)
        self.assertEqual(len(self.lines(r, "skip", "P5")), 1)
        # The other checks still run.
        self.assertEqual(len(self.lines(r, "ok", "P9")), 3, r.stdout)

    def test_lxd_too_old(self):
        self.stub("lxc", 'case "$1" in version) echo "Client version: 5.21.3 LTS"; echo "Server version: 5.21.3 LTS" ;; '
                  'storage) echo "default,dir,,,1,CREATED" ;; esac\n')
        self.assertFailure(self.preflight(self.project("c")), "P3", "LXD 5.21.3 is older than 6.8",
                           "sudo snap refresh lxd --channel=6/stable")
        self.stub("lxc", 'case "$1" in version) echo "Client version: 6.8"; echo "Server version: 6.8" ;; '
                  'storage) echo "default,dir,,,1,CREATED" ;; esac\n')
        self.assertEqual(self.preflight(self.project("c")).returncode, 0)

    def test_not_in_lxd_group_and_daemon_unreachable(self):
        self.stub("id", 'case "$1" in -u) echo 1000 ;; -un) echo alice ;; -nG) echo "alice adm lxdx" ;; esac\n')
        self.stub("lxc", 'case "$1" in version) echo "Client version: 6.10.3 LTS"; echo "Server version: unreachable" ;; '
                  'storage) echo "Error: stub: permission denied" >&2; exit 1 ;; esac\n')
        r = self.preflight(self.project("c"))
        self.assertEqual(r.returncode, 1)
        self.assertIn("FAIL     P4: user alice is not in the lxd group\n         fix: sudo usermod -aG lxd alice", r.stdout)
        self.assertIn("ok       P3: LXD 6.10.3", r.stdout)          # the client's version
        self.assertIn("FAIL     P5: LXD does not answer: Error: stub: permission denied", r.stdout)

    def test_root_needs_no_group(self):
        self.stub("id", 'case "$1" in -u) echo 0 ;; -un) echo root ;; -nG) echo root ;; esac\n')
        r = self.preflight(self.project("c"))
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("ok       P4: running as root", r.stdout)

    def test_lxd_not_initialised(self):
        self.stub("lxc", f'case "$1" in version) cat "{FIXTURES}/lxc-version.txt" ;; storage) : ;; esac\n')
        self.assertFailure(self.preflight(self.project("c")), "P5", "never initialised", "sudo lxd init --auto")

    def test_workshop_not_installed(self):
        (self.bin / "workshop").unlink()
        (self.bin / "sdk").unlink()
        r = self.preflight(self.project("c"))
        self.assertFailure(r, "P6", "sudo snap install --classic workshop")
        self.assertIn("skip     P9: SDK Store revisions (Workshop is not installed)", r.stdout)

    def test_disk_space(self):
        self.stub("df", 'echo "Filesystem 1024-blocks Used Available Capacity Mounted on"\n'
                  'echo "/dev/x 205314024 200000000 3145728 99% /"\n')    # 3 GiB free
        d = self.project("c")
        self.assertFailure(self.preflight(d), "P7", "3 GiB free", "less than 10 GiB")
        self.assertEqual(self.preflight(d, PREFLIGHT_MIN_FREE_GB="2").returncode, 0)
        self.assertEqual(self.preflight(d, PREFLIGHT_MIN_FREE_GB="lots").returncode, 2)

    def test_definition_missing_or_empty(self):
        d = self.project("c")
        text = self.definition(d).read_text()
        self.definition(d).write_text(text.replace("base: ubuntu@26.04", "bas: ubuntu@26.04"))
        r = self.preflight(d)
        self.assertFailure(r, "P8", "no `base:` line", "a person restores the line")
        self.assertIn("skip     P9: SDK Store revisions (P8 failed)", r.stdout)
        self.definition(d).write_text(text.split("sdks:")[0] + "sdks:\n")
        self.assertFailure(self.preflight(d), "P8", "lists no SDK", "a person restores the definition",
                           "the campaign never edits or checks out .workshop/")
        self.definition(d).unlink()
        self.assertFailure(self.preflight(d), "P8", "does not exist")

    def test_usage(self):
        d = self.project("c")
        r = self.preflight(d, "--frobnicate")
        self.assertEqual(r.returncode, 2)
        self.assertIn("unknown option --frobnicate", r.stderr)
        self.assertEqual(self.preflight(d, "a", "b").returncode, 2)
        r = self.preflight(d, "--help")
        self.assertEqual(r.returncode, 0)
        self.assertIn("bin/preflight.sh [--offline] [PROJECT_DIR]", r.stdout)

    def test_fixtures_hold_no_account_data(self):
        """The captures are neutralised: `sdk info` lists the user's project paths."""
        for f in FIXTURES.glob("*.txt"):
            text = f.read_text()
            for line in text.partition("INSTALLED\n")[2].splitlines()[1:]:
                self.assertRegex(line, r"^  ~/projects/p\d+ ", f.name)
            if "publisher:" in text:
                self.assertIn("publisher:  Example Publisher (example)", text, f.name)
            self.assertNotIn("/home/", text, f.name)


if __name__ == "__main__":
    unittest.main()
