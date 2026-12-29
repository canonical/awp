"""bin/download-sdk-from-github.sh: --help, --grep and its usage errors.

Offline: the script runs on a PATH of its own, with a `curl` stub that
answers the artifact list of a run from canned GitHub API JSON and each
artifact's zip from a file made here, a `df` stub that reports the free
space a test chooses and a `gh` stub that has no token. The other tools are
the host's, linked by name, so a tool the script does not declare is missing.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
SCRIPT = REPO / "bin/download-sdk-from-github.sh"
RUN = "12345678901"
TOKEN = "ghp_testtokenNOTREAL"
# What the script may use besides curl, df, gh and python3.
TOOLS = ("bash", "sh", "mktemp", "rm", "chmod", "awk", "wc", "tee", "cat",
         "find", "mv", "basename", "unzip", "cp")
# The run: three SDKs and the build log of a failed job.
ARTIFACTS = [
    (101, "frama-c-sdk-noble-amd64", "frama-c-sdk_34.0_amd64.sdk"),
    (102, "frama-c-sdk-noble-arm64", "frama-c-sdk_34.0_arm64.sdk"),
    (103, "rocq-noble-amd64", "rocq_9.0_amd64.sdk"),
    (104, "logs-frama-c-sdk-resolute-amd64", None),
]

CURL_STUB = r"""#!/bin/sh
# curl [-fsSL] -H @FILE -H ... [-o OUT] URL: the API of one canned run.
out= url= auth=
while [ $# -gt 0 ]; do
    case "$1" in
        -o) out=$2; shift ;;
        -H) case "$2" in @*) auth=$(cat "${2#@}") ;; esac; shift ;;
        http*) url=$1 ;;
    esac
    shift
done
echo "url=$url auth=$auth" >> "$STUB_LOG"
case "$url" in
    */runs/*/artifacts\?per_page=100\&page=*)
        f="$FIXDIR/page-${url##*page=}.json"
        [ -f "$f" ] || exit 22
        cat "$f" ;;
    */artifacts/*/zip)
        id=${url%/zip}; id=${id##*/}
        cp "$FIXDIR/$id.zip" "$out" ;;
    *) exit 22 ;;
esac
"""


class TestDownloadSdk(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="autowp-dlsdk-"))
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.bin = self.tmp / "stubs"
        self.bin.mkdir()
        for tool in TOOLS:
            path = shutil.which(tool)
            if path is None:
                self.skipTest(f"{tool} is not installed")
            (self.bin / tool).symlink_to(path)
        # The interpreter of the tests, whatever python3 the host's PATH has.
        self.stub("python3", f'exec "{sys.executable}" "$@"\n')
        self.stub("curl", CURL_STUB, raw=True)
        self.stub("df", 'echo "Filesystem 1024-blocks Used Available Capacity Mounted on"\n'
                  'echo "x 1 1 ${FREE_KB:-52428800} 1% /"\n'
                  'echo df >> "$STUB_LOG"\n')
        self.stub("gh", "exit 1\n")
        self.fix = self.tmp / "fixtures"
        self.fix.mkdir()
        page = {"total_count": len(ARTIFACTS), "artifacts": [
            {"id": i, "name": n, "size_in_bytes": 1048576 * i, "expired": False}
            for i, n, _ in ARTIFACTS]}
        (self.fix / "page-1.json").write_text(json.dumps(page))
        for i, _, sdk in ARTIFACTS:
            if sdk:
                with zipfile.ZipFile(self.fix / f"{i}.zip", "w") as z:
                    z.writestr(sdk, f"sdk {i}\n")
        self.work = self.tmp / "work"
        self.work.mkdir()
        self.log = self.tmp / "stub.log"
        self.log.touch()

    def stub(self, name, body, raw=False):
        p = self.bin / name
        p.write_text(body if raw else "#!/bin/sh\n" + body)
        p.chmod(0o755)

    def run_script(self, *args, path=None, **env):
        e = {"PATH": str(path or self.bin), "HOME": str(self.tmp), "LANG": "C.UTF-8",
             "GITHUB_TOKEN": TOKEN, "STUB_LOG": str(self.log), "FIXDIR": str(self.fix)}
        e.update(env)
        return subprocess.run([str(SCRIPT), *args], cwd=self.work, env=e,
                              capture_output=True, text=True, timeout=60)

    def urls(self):
        return [l.split()[0][4:] for l in self.log.read_text().splitlines() if l.startswith("url=")]

    def sdks(self):
        return sorted(p.name for p in self.work.glob("*.sdk"))

    # --- --help --------------------------------------------------------------

    def test_help_needs_no_token_curl_or_network(self):
        # A PATH with bash and awk only: no curl, unzip, python3, nor a token.
        only = self.tmp / "only"
        only.mkdir()
        for tool in ("bash", "awk"):
            (only / tool).symlink_to(self.bin / tool)
        for flag in ("--help", "-h"):
            r = self.run_script(flag, path=only, GITHUB_TOKEN="")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(r.stderr, "")
            for word in ("Usage:", "RUN_ID", "$GITHUB_TOKEN", "$GH_TOKEN", "`gh auth token --hostname github.com`",
                         "$AWP_REPO", "logs-*", "256 MiB", "--grep PATTERN", "--grep=PATTERN",
                         "re.search", "grep -E", "Example:", "--grep frama-c"):
                self.assertIn(word, r.stdout, f"{flag}: {word}")
        self.assertEqual(self.log.read_text(), "")

    def test_help_is_the_header_comment(self):
        head = []
        for line in SCRIPT.read_text().splitlines()[1:]:
            if not line.startswith("#"): break
            head.append(line[2:] if line.startswith("# ") else line[1:])
        r = self.run_script("--help")
        self.assertEqual(r.stdout.splitlines(), head)

    def test_help_wins_after_other_arguments(self):
        r = self.run_script(RUN, "--grep", "frama-c", "--help")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("Usage:", r.stdout)
        self.assertEqual(self.urls(), [])

    # --- downloads -----------------------------------------------------------

    def test_all_sdks_without_grep_and_logs_skipped(self):
        r = self.run_script(RUN)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.sdks(), ["frama-c-sdk_34.0_amd64.sdk", "frama-c-sdk_34.0_arm64.sdk",
                                       "rocq_9.0_amd64.sdk"])
        self.assertNotIn("/artifacts/104/zip", " ".join(self.urls()))
        self.assertIn("run 12345678901: 3 SDK artifact(s), 306 MiB to download", r.stdout)
        self.assertIn("done: 3 downloaded, 0 expired", r.stdout)

    def test_grep_downloads_only_the_matches_in_any_order(self):
        for args in ((RUN, "--grep", "frama-c"), ("--grep", "frama-c", RUN),
                     ("--grep=frama-c", RUN), (RUN, "--grep=frama-c")):
            with self.subTest(args=args):
                for p in self.work.glob("*.sdk"): p.unlink()
                self.log.write_text("")
                r = self.run_script(*args)
                self.assertEqual(r.returncode, 0, r.stderr)
                self.assertEqual(self.sdks(), ["frama-c-sdk_34.0_amd64.sdk", "frama-c-sdk_34.0_arm64.sdk"])
                zips = [u for u in self.urls() if u.endswith("/zip")]
                self.assertEqual([u.split("/")[-2] for u in zips], ["101", "102"])
                self.assertIn("2 SDK artifact(s) matching 'frama-c'", r.stdout)
                # The disk check runs once per downloaded artifact.
                self.assertEqual(self.log.read_text().splitlines().count("df"), 2)

    def test_grep_is_a_regular_expression(self):
        r = self.run_script(RUN, "--grep", "^rocq-|arm64$")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.sdks(), ["frama-c-sdk_34.0_arm64.sdk", "rocq_9.0_amd64.sdk"])

    def test_grep_never_selects_logs(self):
        r = self.run_script(RUN, "--grep", "^logs-")
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.sdks(), [])

    def test_grep_without_a_match_lists_the_names(self):
        r = self.run_script(RUN, "--grep", "lean")
        self.assertEqual(r.returncode, 1)
        self.assertIn("no SDK artifact of the run matches 'lean'", r.stderr)
        for _, name, sdk in ARTIFACTS:
            (self.assertIn if sdk else self.assertNotIn)(f"    {name}\n", r.stderr)
        self.assertEqual([u for u in self.urls() if u.endswith("/zip")], [])
        self.assertEqual(self.sdks(), [])

    def test_grep_pattern_reaches_no_shell(self):
        r = self.run_script(RUN, "--grep", "$(touch pwned)`touch pwned2`")
        self.assertEqual(r.returncode, 1)
        self.assertEqual(sorted(p.name for p in self.work.iterdir()), [])

    def test_disk_check_stops_before_the_download(self):
        r = self.run_script(RUN, "--grep", "rocq", FREE_KB="1000")
        self.assertEqual(r.returncode, 1)
        self.assertIn("MiB free here, rocq-noble-amd64 needs", r.stderr)
        self.assertEqual([u for u in self.urls() if u.endswith("/zip")], [])

    def test_token_in_a_header_file_not_on_the_command_line(self):
        r = self.run_script(RUN, "--grep", "rocq")
        self.assertEqual(r.returncode, 0, r.stderr)
        for line in self.log.read_text().splitlines():
            if line.startswith("url="):
                self.assertTrue(line.endswith(f"auth=Authorization: Bearer {TOKEN}"), line)
        r = self.run_script(RUN, GITHUB_TOKEN="")
        self.assertEqual(r.returncode, 1)
        self.assertIn("no token", r.stderr)

    def test_no_token_says_what_each_source_answered(self):
        self.stub("gh", 'echo "no oauth token found for github.com" >&2; exit 1\n')
        self.stub("git", "exit 1\n")
        r = self.run_script(RUN, GITHUB_TOKEN="", GH_TOKEN="")
        self.assertEqual(r.returncode, 1)
        self.assertIn("GITHUB_TOKEN and GH_TOKEN are not set", r.stderr)
        self.assertIn("`gh auth token --hostname github.com` failed: no oauth token found", r.stderr)
        self.assertIn("git's credential helper keeps no github.com password", r.stderr)
        self.assertIn("gh auth login", r.stderr)
        self.assertEqual(self.urls(), [])

    def test_gh_token_is_asked_for_github_com(self):
        self.stub("gh", '[ "$*" = "auth token --hostname github.com" ] && echo ' + TOKEN + ' && exit 0; exit 1\n')
        r = self.run_script(RUN, "--grep", "rocq", GITHUB_TOKEN="")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue(self.urls())

    def test_git_credential_helper_is_the_last_source(self):
        # gh fails; git's helper answers the github.com password, with no prompt
        self.stub("git", '[ "$1" = credential ] && [ "$2" = fill ] || exit 1\n'
                  '[ "$GIT_TERMINAL_PROMPT" = 0 ] || exit 1\n'
                  'cat >/dev/null; printf "protocol=https\\nhost=github.com\\nusername=x\\npassword=' + TOKEN + '\\n"\n')
        r = self.run_script(RUN, "--grep", "rocq", GITHUB_TOKEN="")
        self.assertEqual(r.returncode, 0, r.stderr)
        for line in self.log.read_text().splitlines():
            if line.startswith("url="):
                self.assertTrue(line.endswith(f"auth=Authorization: Bearer {TOKEN}"), line)

    def test_a_python3_that_cannot_run_is_passed_over(self):
        # the first python3 on PATH is a binary of another system
        bad = self.tmp / "bad"
        bad.mkdir()
        (bad / "python3").write_bytes(b"\x7fELF\x02\x01\x01" + b"\0" * 64)
        (bad / "python3").chmod(0o755)
        r = self.run_script(RUN, "--grep", "rocq", path=f"{bad}:{self.bin}")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn("cannot execute", r.stderr)
        self.assertTrue(self.sdks())

    def test_python_override(self):
        self.stub("python3", "exit 1\n")
        r = self.run_script(RUN, "--grep", "rocq", PYTHON=sys.executable)
        self.assertEqual(r.returncode, 0, r.stderr)

    # --- usage errors --------------------------------------------------------

    def test_usage_errors(self):
        cases = {
            (): "no RUN_ID",
            (RUN, "--grep"): "--grep needs a PATTERN",
            (RUN, "--grep="): "--grep needs a non-empty PATTERN",
            (RUN, "--grep", ""): "--grep needs a non-empty PATTERN",
            (RUN, "--grep", "a", "--grep", "b"): "--grep is given more than once",
            (RUN, "--bogus"): "unknown option '--bogus'",
            (RUN, "-g", "x"): "unknown option '-g'",
            (RUN, "98765"): "one RUN_ID only, not '12345678901' and '98765'",
            ("abc",): "RUN_ID must be a number, not 'abc'",
        }
        for args, msg in cases.items():
            with self.subTest(args=args):
                r = self.run_script(*args)
                self.assertEqual(r.returncode, 2, r.stderr)
                self.assertIn(msg, r.stderr)
                self.assertIn("usage:", r.stderr)
                self.assertEqual(r.stdout, "")
        self.assertEqual(self.urls(), [])

    def test_invalid_regular_expression(self):
        r = self.run_script(RUN, "--grep", "frama-c(")
        self.assertEqual(r.returncode, 2)
        self.assertIn("invalid --grep PATTERN 'frama-c('", r.stderr)
        self.assertEqual(self.sdks(), [])


if __name__ == "__main__":
    unittest.main()
