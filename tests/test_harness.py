"""tests/lib/harness.sh: the input-prompt regex and K1 (tests.md 5.5).

Claude Code 2.1.3xx draws its prompt as "❯" followed by a no-break space
(U+00A0). A regex with a plain space there makes harness_start time out with
Claude Code ready, so every campaign fails its first check (G.1, S.1). The
character is easy to lose in an edit, hence this test.
"""
import os
import subprocess
import unittest
from unittest import mock
import json
import tempfile
import time
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)


def prompt_re(harness):
    script = (
        '. tests/lib/lxc.sh >/dev/null 2>&1; HARNESS=%s; '
        '. tests/lib/harness.sh >/dev/null 2>&1; printf %%s "$HARNESS_PROMPT_RE"'
        % harness
    )
    env = {k: v for k, v in os.environ.items() if k != "HARNESS_PROMPT_RE"}
    return subprocess.run(["bash", "-c", script], cwd=REPO, env=env,
                          capture_output=True, text=True, check=True).stdout


def grep(regex, line):
    r = subprocess.run(["grep", "-qE", regex], input=line + "\n", text=True,
                       env=dict(os.environ, LC_ALL="C.UTF-8"))
    return r.returncode == 0


class ClaudePrompt(unittest.TestCase):
    def setUp(self):
        self.re = prompt_re("claude")

    def test_no_break_space(self):
        self.assertTrue(grep(self.re, '❯ Try "how does <filepath> work?"'))

    def test_plain_space(self):
        self.assertTrue(grep(self.re, "> hello"))
        self.assertTrue(grep(self.re, "│ ❯ "))

    def test_shortcuts_hint(self):
        self.assertTrue(grep(self.re, "  ? for shortcuts"))

    def test_rejects_text(self):
        self.assertFalse(grep(self.re, "Running unlzw baseline WP"))


class AgyPrompt(unittest.TestCase):
    """HARNESS_PROMPT_RE for agy (choose-harness-agy-spike.md, spike (d))."""

    def setUp(self):
        self.re = prompt_re("agy")

    def test_matches_idle_input_box(self):
        self.assertTrue(grep(self.re, "? for shortcuts                                     Gemini 3.1 Pro · low"))
        self.assertTrue(grep(self.re, "? for shortcuts"))

    def test_rejects_dialogs_busy_and_ordinary_output(self):
        for line in (
            "Welcome to Antigravity CLI!",
            "  > terminal",
            "> Yes, I trust this folder",
            "  ↑/↓ Navigate · enter Confirm",
            "esc to cancel                                       Gemini 3.1 Pro · low",
            "Running unlzw baseline WP",
        ):
            with self.subTest(line=line):
                self.assertFalse(grep(self.re, line))


class HarnessSelection(unittest.TestCase):
    def test_unknown_values_fail_before_side_effects(self):
        for library in ("harness", "secret", "workshop"):
            for value in ("none", "copilot", "typo"):
                with self.subTest(library=library, value=value):
                    result = subprocess.run(
                        ["bash", "-c", f". tests/lib/{library}.sh; echo UNREACHABLE"],
                        cwd=REPO, env=dict(os.environ, HARNESS=value),
                        text=True, capture_output=True)
                    self.assertEqual(result.returncode, 2)
                    self.assertIn(f"HARNESS={value}: unknown harness", result.stderr)
                    self.assertNotIn("UNREACHABLE", result.stdout)

    def test_copilot_only_in_the_install_scope(self):
        for library, scope, code in (("lxc", "install", 0), ("lxc", "", 2), ("harness", "install", 2),
                                     ("secret", "install", 2), ("workshop", "install", 2)):
            with self.subTest(library=library, scope=scope):
                result = subprocess.run(
                    ["bash", "-c", f"AUTOWP_HARNESS_SCOPE={scope}; . tests/lib/{library}.sh; echo REACHED"],
                    cwd=REPO, env=dict(os.environ, HARNESS="copilot"), text=True, capture_output=True)
                self.assertEqual(result.returncode, code, result.stderr)
                self.assertEqual("REACHED" in result.stdout, code == 0)

    def test_credential_modes_fail_closed(self):
        for mode in ("persisted", "typo"):
            result = subprocess.run(["bash", "-c", ". tests/lib/secret.sh"],
                                    cwd=REPO, env=dict(os.environ, HARNESS="opencode",
                                                     HARNESS_CREDENTIAL=mode),
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)

    def test_opencode_prompt(self):
        regex = prompt_re("opencode")
        for text in ("Ask anything…", "  shift+tab agents"):
            self.assertTrue(grep(regex, text))
        self.assertFalse(grep(regex, "Running unlzw baseline WP"))

    def test_key_variable_is_not_shell_code(self):
        result = subprocess.run(["bash", "-c", ". tests/lib/harness.sh"],
                                cwd=REPO, env=dict(os.environ, HARNESS="opencode",
                                                 AUTOWP_OPENCODE_KEY_ENV="BAD; echo unsafe"),
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 2)

    def test_manifest_mismatch_prevents_launch(self):
        with tempfile.TemporaryDirectory() as d:
            config = Path(d) / "config"
            config.mkdir()
            (config / "auto-wp.json").write_text('{"harness":"claude"}')
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user_argv() { shift; "$@"; }
                harness_write_launcher() { echo UNREACHABLE; }
                harness_start local "$1" '/time-loop test 1'
            """
            result = subprocess.run(["bash", "-c", script, "_", d], cwd=REPO,
                                    env=dict(os.environ, HARNESS="opencode"),
                                    capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("harness mismatch", result.stderr)
            self.assertNotIn("UNREACHABLE", result.stdout)

    def test_opencode_trust_writes_separate_json_files(self):
        with tempfile.TemporaryDirectory() as d:
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                opencode() { printf '%s\\n' "$*" > "$HOME/service-call"; }
                export -f opencode
                harness_trust local /project
            """
            result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                    env=dict(os.environ, HOME=d, HARNESS="opencode"),
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            root = Path(d) / ".config/opencode"
            self.assertIn("permissions", json.loads((root / "opencode.json").read_text()))
            self.assertEqual(json.loads((root / "cli.json").read_text()), {"highlights": False})
            self.assertEqual((Path(d) / "service-call").read_text().strip(),
                             "service set disabled true")

    def test_wal_at_custom_path_and_skill_not_only_prompt(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            db = root / "custom channel/opencode.db"
            db.parent.mkdir()
            db.write_bytes(b"old")
            (root / ".autowp-harness-start").touch()
            os.utime(root / ".autowp-harness-start", (time.time() - 10,) * 2)
            wal = Path(str(db) + "-wal")
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                autowp_exec_user_argv() { shift; "$@"; }
                opencode() { printf 'db         %s\\n' "$TEST_DB"; }
                sleep() { :; }
                export -f opencode
                harness_confirm local time-loop 1
            """
            for content, expected in ((b"/time-loop test 1", 1),
                                      (b'\x00{"tool":"skill","name":"time-loop"}', 0)):
                wal.write_bytes(content)
                result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                        env=dict(os.environ, HOME=d, HARNESS="opencode",
                                                 TEST_DB=str(db)),
                                        capture_output=True, text=True)
                self.assertEqual(result.returncode, expected, result.stderr)

    def test_agy_accepted_by_libraries_and_default_token_file(self):
        for library in ("harness", "secret", "workshop"):
            with self.subTest(library=library):
                result = subprocess.run(
                    ["bash", "-c", f". tests/lib/{library}.sh; echo OK"],
                    cwd=REPO, env=dict(os.environ, HARNESS="agy"),
                    text=True, capture_output=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("OK", result.stdout)
        result = subprocess.run(
            ["bash", "-c", '. tests/lib/secret.sh; printf %s "$AUTOWP_TOKEN_FILE"'],
            cwd=REPO, env={k: v for k, v in os.environ.items() if k != "AUTOWP_TOKEN_FILE"} | {"HARNESS": "agy"},
            text=True, capture_output=True, check=True)
        self.assertTrue(result.stdout.endswith("/.config/auto-wp/agy-api-key"), result.stdout)

    def test_agy_launcher_reads_token_and_execs_agy(self):
        with tempfile.TemporaryDirectory() as d:
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                harness_write_launcher local
            """
            result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                    env=dict(os.environ, HOME=d, HARNESS="agy"),
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            launcher = (Path(d) / ".local/bin/autowp-launch").read_text()
            self.assertIn("/run/autowp/token", launcher)
            self.assertIn("GEMINI_API_KEY=$(cat /run/autowp/token)", launcher)
            self.assertIn("rm -f /run/autowp/token", launcher)
            self.assertIn("exec agy --dangerously-skip-permissions", launcher)
            subprocess.run(["bash", "-n"], input=launcher, text=True, check=True)

    def test_claude_launcher_gives_the_token_back_to_bash_commands(self):
        """R-005: Claude Code 2.1.353 removes CLAUDE_CODE_OAUTH_TOKEN from the
        commands its Bash tool runs, so bin/cc-actor.sh (run by /cc through
        that tool) had no login and every code-blind session was DEAD
        no_credential. The launcher writes an env file (mode 600, on the
        tmpfs of /run/autowp) that exports the token and names it in
        CLAUDE_ENV_FILE, which Claude sources before each Bash command; the
        token file is still deleted, and harness_stop deletes the env file."""
        token = "sk-ant-oat01-a'b c$d\\e"
        with tempfile.TemporaryDirectory() as d:
            run = Path(d) / "run"
            run.mkdir(mode=0o700)
            fbin = Path(d) / "bin"
            fbin.mkdir()
            # A claude that runs one "Bash tool command" the way 2.1.353 does:
            # without the token, after sourcing CLAUDE_ENV_FILE.
            (fbin / "claude").write_text(
                "#!/usr/bin/env bash\n"
                "printf %s \"$CLAUDE_ENV_FILE\" > \"$OUT.envfile\"\n"
                "env -u CLAUDE_CODE_OAUTH_TOKEN bash -c '. \"$CLAUDE_ENV_FILE\"; "
                "printf %s \"$CLAUDE_CODE_OAUTH_TOKEN\"' > \"$OUT\"\n")
            (fbin / "claude").chmod(0o755)
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                harness_write_launcher local
            """
            result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                    env=dict(os.environ, HOME=d, HARNESS="claude"),
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            launcher = (Path(d) / ".local/bin/autowp-launch").read_text()
            self.assertIn("export CLAUDE_ENV_FILE=/run/autowp/claude-env", launcher)
            subprocess.run(["bash", "-n"], input=launcher, text=True, check=True)
            local = Path(d) / "launch"
            local.write_text(launcher.replace("/run/autowp", str(run)))
            local.chmod(0o755)
            (run / "token").write_text(token + "\n")
            out = Path(d) / "out"
            env = {k: v for k, v in os.environ.items() if k not in ("CLAUDE_ENV_FILE", "CLAUDE_CODE_OAUTH_TOKEN")}
            result = subprocess.run([str(local)], env=env | {"HOME": d, "OUT": str(out),
                                                             "PATH": f"{fbin}:{os.environ['PATH']}"},
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(out.read_text(), token, "a Bash command of the harness has the token")
            self.assertEqual(Path(str(out) + ".envfile").read_text(), str(run / "claude-env"))
            self.assertFalse((run / "token").exists(), "the token file is deleted")
            self.assertEqual((run / "claude-env").stat().st_mode & 0o777, 0o600)
        stop = subprocess.run(["bash", "-c", ". tests/lib/lxc.sh; . tests/lib/harness.sh; declare -f harness_stop"],
                              cwd=REPO, env=dict(os.environ, HARNESS="claude"),
                              capture_output=True, text=True, check=True).stdout
        self.assertIn("rm -f /run/autowp/claude-env", stop)

    def test_agy_trust_writes_onboarding_and_settings(self):
        with tempfile.TemporaryDirectory() as d:
            base = Path(d) / ".gemini/antigravity-cli"
            base.mkdir(parents=True)
            (base / "settings.json").write_text('{"colorScheme": "dark", "trustedWorkspaces": ["/other"]}\n')
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                harness_trust local /project
                harness_trust local /project
            """
            result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                    env=dict(os.environ, HOME=d, HARNESS="agy"),
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            ob = json.loads((base / "cache/onboarding.json").read_text())
            self.assertTrue(ob["onboardingComplete"])
            self.assertTrue(ob["consumerOnboardingComplete"])
            st = json.loads((base / "settings.json").read_text())
            self.assertEqual(st["modelProvider"], "gemini")
            self.assertEqual(st["colorScheme"], "dark")
            self.assertEqual(st["trustedWorkspaces"], ["/other", "/project"])

    def test_agy_confirm_requires_skill_load_not_only_prompt(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            (root / ".autowp-harness-start").touch()
            os.utime(root / ".autowp-harness-start", (time.time() - 10,) * 2)
            logs = root / ".gemini/antigravity-cli/brain/00000000-0000-0000-0000-000000000001/.system_generated/logs"
            logs.mkdir(parents=True)
            transcript = logs / "transcript.jsonl"
            script = """
                . tests/lib/lxc.sh
                . tests/lib/harness.sh
                autowp_exec_user() { shift; bash -c "$*"; }
                autowp_exec_user_argv() { shift; "$@"; }
                sleep() { :; }
                harness_confirm local time-loop 1
            """
            # Prompt text alone must not pass K4.
            prompt_only = json.dumps({
                "step_index": 0, "source": "USER_EXPLICIT", "type": "USER_INPUT",
                "status": "DONE", "content": "<USER_REQUEST>\n/time-loop dummy 1\n</USER_REQUEST>",
            }) + "\n"
            # Neutralized excerpt of real agy 1.5.31 transcript.jsonl when /time-loop expands.
            skill_loaded = json.dumps({
                "step_index": 0, "source": "USER_EXPLICIT", "type": "USER_INPUT",
                "status": "DONE",
                "content": (
                    "<USER_REQUEST>\n/time-loop dummy 1\n</USER_REQUEST>\n"
                    "<ADDITIONAL_METADATA>\n/time-loop is a [Slash Command]:\n"
                    "<SKILL>The user has explicitly invoked the (time-loop) skill. "
                    "The path to the skill file is:\n"
                    "/project/.agents/skills/time-loop/SKILL.md\n"
                ),
            }) + "\n"
            for content, expected in ((prompt_only, 1), (skill_loaded, 0)):
                transcript.write_text(content)
                result = subprocess.run(["bash", "-c", script], cwd=REPO,
                                        env=dict(os.environ, HOME=d, HARNESS="agy"),
                                        capture_output=True, text=True)
                self.assertEqual(result.returncode, expected, result.stderr)


class WatchdogContinue(unittest.TestCase):
    """R-008: `time-loop-watchdog.py continue STATE N` and the deadline a worker
    follows. The heartbeat re-invokes the same prompt every wake, so the command
    must not extend a budget twice; a live worker must follow a new budget."""

    WATCHDOG = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"

    def module(self):
        import importlib.machinery
        import importlib.util
        loader = importlib.machinery.SourceFileLoader("tlw", str(self.WATCHDOG))
        spec = importlib.util.spec_from_loader("tlw", loader)
        m = importlib.util.module_from_spec(spec)
        loader.exec_module(m)
        return m

    def test_continue_gives_one_budget_per_token(self):
        m = self.module()
        T = 1_800_000_000
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "time-loop.state"
            self.assertEqual(m.continue_budget(str(st), 2, now=T)[0], 1)              # no campaign
            st.write_text(f"start={T - 10000}\nwake={T - 9999}\n")
            self.assertEqual(m.continue_budget(str(st), 2, now=T)[0], 1)              # no deadline
            # Before the first deadline: a person extends it.
            st.write_text(f"start={T - 10000}\ndeadline={T + 3600}\nwake={T - 9999}\ncycle 1: x\n")
            self.assertEqual(m.continue_budget(str(st), 2, now=T), (0, f"deadline={T + 7200}"))
            self.assertTrue(st.read_text().endswith(
                f"cycle 1: x\ncontinue={T}\ncontinue-token=first\ndeadline={T + 7200}\n"))
            with open(st, "a") as fh:
                fh.write(f"wake={T + 120}\ncycle 2: y\n")
            # The wakes that re-fire the same prompt: no-ops, while the budget
            # runs AND after it is spent (review round 3, A: the reproduction
            # continue=T+100, deadline=T+86500, now=T+86620 gave a new budget).
            for now in (T + 120, T + 7199, T + 7200 + 120, T + 10 ** 6):
                code, msg = m.continue_budget(str(st), 2, now=now)
                self.assertEqual(code, 0)
                self.assertTrue(msg.startswith("continue: no-op"), msg)
            self.assertEqual(st.read_text().count("continue="), 1)
            self.assertEqual(m.state_deadline(str(st), 1), T + 7200)
            # A person gives another budget with a new token; that token is then spent too.
            self.assertEqual(m.continue_budget(str(st), 1, "2026-12-27", now=T + 8000), (0, f"deadline={T + 11600}"))
            self.assertTrue(m.continue_budget(str(st), 1, "2026-12-27", now=T + 20000)[1].startswith("continue: no-op"))
            self.assertEqual(m.state_deadline(str(st), 1), T + 11600)
            self.assertEqual(m.continue_budget(str(st), 1, "a b", now=T)[0], 2)       # not a token

    def test_rerun_after_the_deadline_gives_one_budget_per_deadline(self):
        """A person's `/time-loop XXX N` typed after the deadline `D` runs
        `continue STATE N --token after-<D>` (time-loop SKILL.md §0): one new
        budget, nothing redone; the same re-run typed again (or retried) under
        that budget appends nothing; after the new deadline passes, the next
        re-run names the new deadline and gives one more budget."""
        m = self.module()
        T = 1_800_000_000
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "time-loop.state"
            log = f"start={T - 20000}\ndeadline={T - 1000}\nwake={T - 19999}\ncycle 1: x\n"
            st.write_text(log)
            d1 = m.state_deadline(str(st), None)
            self.assertEqual(d1, T - 1000)
            self.assertEqual(m.continue_budget(str(st), 96, f"after-{d1}", now=T), (0, f"deadline={T + 96 * 3600}"))
            self.assertTrue(st.read_text().startswith(log), "a line of the campaign was rewritten")
            self.assertTrue(m.continue_budget(str(st), 96, f"after-{d1}", now=T + 60)[1].startswith("continue: no-op"))
            d2 = m.state_deadline(str(st), None)
            self.assertEqual(d2, T + 96 * 3600)
            self.assertEqual(m.continue_budget(str(st), 1, f"after-{d2}", now=d2 + 10), (0, f"deadline={d2 + 10 + 3600}"))
            text = st.read_text()
            self.assertEqual(text.count("continue="), 2)
            self.assertEqual(text.count("start="), 1)

    def test_two_leftover_prompts_do_not_alternate(self):
        """Review round 4: a cron prompt with `first` and a ScheduleWakeup
        prompt with `b` firing in turn: each token gives one budget, once, not
        one per firing."""
        m = self.module()
        T = 1_800_000_000
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "s"
            st.write_text(f"start={T - 1000}\ndeadline={T}\n")
            got = [m.continue_budget(str(st), 1, tok, now=T + 600 * k)[1]
                   for k, tok in enumerate(("first", "b") * 3)]
            self.assertEqual(st.read_text().count("deadline="), 3, got)       # the first one, then one per token
            self.assertTrue(all(g.startswith("continue: no-op") for g in got[2:]), got)
            self.assertEqual(m.state_deadline(str(st), 1), T + 600 + 3600)

    def test_legacy_state_file_is_refused(self):
        m = self.module()
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "s"
            st.write_text("START_EPOCH=1800000000\nDEADLINE_EPOCH=1800003600\n")
            code, msg = m.continue_budget(str(st), 2, now=1_800_000_100)
            self.assertEqual(code, 1)
            self.assertIn("legacy START_EPOCH=/DEADLINE_EPOCH=", msg)
            self.assertEqual(st.read_text(), "START_EPOCH=1800000000\nDEADLINE_EPOCH=1800003600\n")

    def test_continue_after_a_rust_fresh(self):
        """Review round 3, B: the Rust --fresh appends fresh=, start= and
        deadline= to the same file; the tokens of the old campaign do not
        spend the new one's."""
        m = self.module()
        T = 1_800_000_000
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "s"
            st.write_text(f"start={T - 90000}\ndeadline={T - 80000}\ncontinue={T - 79000}\n"
                          f"continue-token=first\ndeadline={T - 70000}\nfresh={T - 1000}\n"
                          f"start={T - 1000}\ndeadline={T + 3600}\nwake={T - 999}\n")
            self.assertEqual(m.state_deadline(str(st), 1), T + 3600)
            self.assertEqual(m.continue_budget(str(st), 2, now=T), (0, f"deadline={T + 7200}"))
            self.assertTrue(m.continue_budget(str(st), 2, now=T + 60)[1].startswith("continue: no-op"))

    def test_state_deadline_reads_complete_lines_of_this_campaign(self):
        """Review round 3, C: a line read while it is appended is cut, and a
        cut epoch would read as 1975 and stop a live worker."""
        m = self.module()
        T = 1_800_000_000
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "s"
            st.write_text(f"start={T}\ndeadline={T + 3600}\ncontinue={T + 10}\ncontinue-token=first\n"
                          f"deadline={str(T + 90000)[:9]}")
            self.assertEqual(m.state_deadline(str(st), 1), T + 3600)
            st.write_text(f"start={T}\ndeadline={T + 3600}\ndeadline={str(T)[:9]}\n")   # complete, but before start=
            self.assertEqual(m.state_deadline(str(st), 1), T + 3600)

    def test_continue_command_line(self):
        with tempfile.TemporaryDirectory() as d:
            st = Path(d) / "s"
            st.write_text(f"start=1700000000\ndeadline={int(time.time()) - 10}\n")
            run = lambda *a: subprocess.run(["python3", str(self.WATCHDOG), *a], cwd=d,
                                            capture_output=True, text=True, timeout=15)
            r = run("continue", "s", "1.5")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertRegex(r.stdout, r"^deadline=\d+\n$")
            self.assertIn("continue: no-op", run("continue", "s", "1.5").stdout)
            self.assertRegex(run("continue", "s", "1", "--token", "again").stdout, r"^deadline=\d+\n$")
            # Review round 3, D: usage errors, never a traceback.
            for bad in ("0", "-1", "inf", "nan", "x", "1e9"):
                r = run("continue", "s", bad)
                self.assertEqual(r.returncode, 2, (bad, r.stderr))
                self.assertNotIn("Traceback", r.stderr)
            self.assertEqual(run("continue", "s", "1", "--token", "a/b").returncode, 2)
            self.assertEqual(run("continue", "missing", "2").returncode, 1)

    def test_a_live_worker_follows_the_state_deadline(self):
        """`start` on a live watchdog keeps the worker, so the worker reads the
        last deadline= line of the state file: a shorter one stops it, a new
        budget appended by `continue` keeps it running."""
        if not os.path.isdir("/proc"):
            self.skipTest("needs /proc")
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            (root / "opencode").write_text("#!/bin/sh\nexit 0\n")
            (root / "opencode").chmod(0o755)
            st = root / "state"
            now = int(time.time())
            st.write_text(f"start={now}\ndeadline={now + 4}\n")
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"])
            run = lambda *a: subprocess.run(["python3", str(self.WATCHDOG), *map(str, a)], cwd=d, env=env,
                                            capture_output=True, text=True, timeout=15)
            try:
                # The command line says an hour; the state file's deadline wins.
                r = run("start", "state", now + 3600, "resume", "--interval", .1, "--idle", 100000)
                self.assertEqual(r.returncode, 0, r.stderr)
                self.assertEqual(run("status").returncode, 0)
                self.assertEqual(run("continue", "state", 1).returncode, 0)
                self.assertIn("already running", run("start", "state", now + 4, "resume").stdout)
                time.sleep(6)
                self.assertEqual(run("status").returncode, 0, "the worker follows the new budget")
                with open(st, "a") as fh:
                    fh.write(f"deadline={int(time.time()) + 1}\n")
                end = time.time() + 8
                while run("status").returncode == 0 and time.time() < end:
                    time.sleep(.2)
                self.assertEqual(run("status").returncode, 1, "the worker stops at the state's deadline")
            finally:
                run("stop")


class Watchdog(unittest.TestCase):
    def test_deadline_stops_an_active_wake(self):
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            fake = root / "opencode"
            fake.write_text(
                "#!/usr/bin/env python3\nimport os,subprocess,time\n"
                "from pathlib import Path\n"
                "Path('wake.pid').write_text(str(os.getpid()))\n"
                "subprocess.Popen(['python3','-c',"
                "'import os,signal,time; from pathlib import Path; "
                "signal.signal(signal.SIGTERM,signal.SIG_IGN); "
                "Path(\"tool.pid\").write_text(str(os.getpid())); time.sleep(300)'])\n"
                "time.sleep(300)\n")
            fake.chmod(0o755)
            (root / "state").touch()
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"])

            def run(*args):
                return subprocess.run(["python3", str(watchdog), *map(str, args)],
                                      cwd=d, env=env, capture_output=True, text=True,
                                      timeout=15)
            try:
                result = run("start", "state", int(time.time()) + 3, "resume",
                             "--interval", .05, "--idle", 0)
                self.assertEqual(result.returncode, 0, result.stderr)
                end = time.time() + 8
                while run("status").returncode == 0 and time.time() < end:
                    time.sleep(.1)
                self.assertEqual(run("status").returncode, 1)
                self.assertTrue((root / ".time-loop-watchdog.stop").exists())
                pid = int((root / "wake.pid").read_text())
                self.assertFalse(Path(f"/proc/{pid}").exists())
                tool_pid = int((root / "tool.pid").read_text())
                stat = Path(f"/proc/{tool_pid}/stat")
                if stat.exists():
                    self.assertEqual(stat.read_text().rsplit(")", 1)[1].split()[0], "Z")
            finally:
                run("stop")

    def test_lifecycle_and_inherited_credentials(self):
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            fake = root / "opencode"
            fake.write_text(
                "#!/usr/bin/env python3\nimport os,time,subprocess\n"
                "from pathlib import Path\n"
                "Path('credential').write_text(os.environ['TEST_PROVIDER_KEY'])\n"
                "child=subprocess.Popen(['sleep','300'])\n"
                "Path('child.pid').write_text(str(child.pid))\n"
                "time.sleep(300)\n")
            fake.chmod(0o755)
            state = root / "state"
            state.touch()
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"],
                       TEST_PROVIDER_KEY="dummy-test-key")

            def run(*args):
                return subprocess.run(
                    ["python3", str(watchdog), *map(str, args)], cwd=d, env=env,
                    capture_output=True, text=True, timeout=15)

            deadline = int(time.time()) + 60
            try:
                first = run("start", "state", deadline, "resume", "--interval", .05, "--idle", 0)
                self.assertEqual(first.returncode, 0, first.stderr)
                self.assertIn("expect-model: ", first.stdout)
                original = (root / ".time-loop-watchdog.pid").read_text()
                second = run("start", "state", deadline, "resume")
                self.assertEqual(second.returncode, 0, second.stderr)
                self.assertEqual((root / ".time-loop-watchdog.pid").read_text(), original)
                end = time.time() + 5
                while not (root / "child.pid").exists() and time.time() < end:
                    time.sleep(.05)
                self.assertEqual((root / "credential").read_text(), "dummy-test-key")
                child = int((root / "child.pid").read_text())
                self.assertEqual(run("status").returncode, 0)
                self.assertEqual(run("stop").returncode, 0)
                self.assertEqual(run("status").returncode, 1)
                stat = Path(f"/proc/{child}/stat")
                if stat.exists():
                    self.assertEqual(stat.read_text().rsplit(")", 1)[1].split()[0], "Z")
                self.assertTrue((root / ".time-loop-watchdog.stop").exists())
                self.assertNotEqual(run("start", "state", 1, "resume").returncode, 0)
            finally:
                run("stop")

    def test_wake_runs_standalone(self):
        """A wake is `opencode run --standalone <prompt>`: a private server.
        Without the flag, opencode 2.7.0's `run` goes through the managed
        service (`opencode serve --service`, 127.0.0.1:49374) when one runs for
        the HOME, and that service keeps the config of the moment it started,
        so a wake could run on a model or key older than opencode.json's."""
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            fake = root / "opencode"
            fake.write_text(
                "#!/usr/bin/env python3\nimport json,sys,time\n"
                "from pathlib import Path\n"
                "Path('argv.json').write_text(json.dumps(sys.argv[1:]))\n"
                "time.sleep(300)\n")
            fake.chmod(0o755)
            (root / "state").touch()
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"])

            def run(*args):
                return subprocess.run(["python3", str(watchdog), *map(str, args)],
                                      cwd=d, env=env, capture_output=True, text=True, timeout=15)
            try:
                r = run("start", "state", int(time.time()) + 60, "a wake prompt",
                        "--interval", .05, "--idle", 0)
                self.assertEqual(r.returncode, 0, r.stderr)
                end = time.time() + 5
                while not (root / "argv.json").exists() and time.time() < end:
                    time.sleep(.05)
                self.assertEqual(json.loads((root / "argv.json").read_text()),
                                 ["run", "--standalone", "a wake prompt"])
            finally:
                run("stop")

    def test_stale_pidfile_does_not_signal_other_process(self):
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / ".time-loop-watchdog.pid").write_text(
                json.dumps({"pid": os.getpid(), "start": "stale"}))
            result = subprocess.run(["python3", str(watchdog), "stop"], cwd=d,
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_status_finds_a_worker_beside_a_stale_pidfile(self):
        """`status`/`stop` find the live worker by its command line even when the
        pidfile holds a dead pid (observed 2026-12-17: pid 177887 dead in the
        pidfile while the worker 342307 ran; `status` said stopped)."""
        if not os.path.isdir("/proc"):
            self.skipTest("needs /proc")
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            fake = root / "opencode"
            fake.write_text("#!/usr/bin/env python3\nimport time\ntime.sleep(300)\n")
            fake.chmod(0o755)
            (root / "state").touch()
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"])

            def run(*args):
                return subprocess.run(["python3", str(watchdog), *map(str, args)],
                                      cwd=d, env=env, capture_output=True, text=True, timeout=15)
            try:
                r = run("start", "state", int(time.time()) + 60, "resume",
                        "--interval", .05, "--idle", 0)
                self.assertEqual(r.returncode, 0, r.stderr)
                # A dead pid in the pidfile, as repeated restarts left behind.
                (root / ".time-loop-watchdog.pid").write_text(
                    json.dumps({"pid": 999999, "start": "0"}))
                r = run("status")
                self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
                self.assertIn("watchdog alive", r.stdout)
                self.assertEqual(run("stop").returncode, 0)
                end = time.time() + 5
                while run("status").returncode == 0 and time.time() < end:
                    time.sleep(.1)
                self.assertEqual(run("status").returncode, 1)
            finally:
                run("stop")

    def test_status_ignores_a_worker_of_another_directory(self):
        """`status`/`stop` act only on the worker of the directory they run in.
        Two campaigns on one host (two `cc` projects, or two level-1 test
        shards) each run a worker, and a stale-pidfile match on the command line
        alone would let one stop the other's (a concurrent shard did)."""
        if not os.path.isdir("/proc"):
            self.skipTest("needs /proc")
        watchdog = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            fake = Path(a) / "opencode"
            fake.write_text("#!/usr/bin/env python3\nimport time\ntime.sleep(300)\n")
            fake.chmod(0o755)
            (Path(a) / "state").touch()
            (Path(b) / "state").touch()
            env = dict(os.environ, PATH=a + ":" + os.environ["PATH"])

            def run(d, *args):
                return subprocess.run(["python3", str(watchdog), *map(str, args)], cwd=d,
                                      env=env, capture_output=True, text=True, timeout=15)
            try:
                r = run(a, "start", "state", int(time.time()) + 60, "resume",
                        "--interval", .05, "--idle", 0)
                self.assertEqual(r.returncode, 0, r.stderr)
                # b sees no worker of its own, and its `stop` leaves a's alive.
                self.assertEqual(run(b, "status").returncode, 1, run(b, "status").stdout)
                self.assertEqual(run(b, "stop").returncode, 0)
                self.assertEqual(run(a, "status").returncode, 0, run(a, "status").stdout)
            finally:
                run(a, "stop")

    def monitor(self):
        """The RunMonitor of the shipped watchdog, loaded without running it."""
        import importlib.util
        path = Path(REPO) / "templates/common/tools/bin/time-loop-watchdog.py"
        spec = importlib.util.spec_from_file_location("time_loop_watchdog", path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        return mod

    def test_min_runtime_is_a_failure_only_without_progress(self):
        """design/2026-12-17-fix.md §5: a run under --min-runtime stops the
        watchdog only when it made no progress and printed no banner (the
        2026-11-25 signature: it died in seconds with no default model); an
        idle cycle that advanced the state, or printed a cycle/wake line, does
        not, and a banner alone is not the floor failure either."""
        mod = self.monitor()
        # No output, no progress: the original failure, named as such.
        m = mod.RunMonitor("provider/model")
        reasons = m.verdict(3.0, 1, 60)
        self.assertEqual(len(reasons), 1)
        self.assertIn("not doing any work", reasons[0])
        self.assertIn("build · <model>", reasons[0])
        # The state file advanced: an idle cycle, no reason.
        self.assertEqual(m.verdict(3.0, 0, 60, progressed=True, state="time-loop.state"), [])
        # `progressed` comes from a cycle/wake line the run printed.
        m2 = mod.RunMonitor("provider/model")
        m2.feed(b"> build \xc2\xb7 provider/model\ncycle 14: full report written\n")
        self.assertTrue(m2.progressed)
        self.assertEqual(m2.verdict(3.0, 0, 60, progressed=m2.progressed), [])
        self.assertFalse(mod.RunMonitor("provider/model").progressed)
        # A banner with no progress is not the floor failure.
        m3 = mod.RunMonitor("provider/model")
        m3.feed(b"> build \xc2\xb7 provider/model\n")
        self.assertEqual(m3.verdict(3.0, 0, 60), [])
        # A long-enough run is healthy as before, and the wrong banner still fires.
        m4 = mod.RunMonitor("provider/model")
        self.assertEqual(m4.verdict(90.0, 0, 60), [])
        m5 = mod.RunMonitor("provider/model")
        m5.feed(b"> build \xc2\xb7 other/model\n")
        self.assertTrue(any("banner model" in r for r in m5.verdict(90.0, 0, 60)))

    def test_expected_model_comes_from_the_config(self):
        """to-do-for-opencode items 3 and 14: with no --expect-model the
        banner is checked against the model OpenCode's build agent runs with
        (the later config wins), not the local default; a banner that drops
        the provider segment still matches, and a free fallback does not."""
        mod = self.monitor()
        M = "openrouter/deepseek/deepseek-v4.1-flash"
        # The banner forms of one route, and the ones that are another model.
        for seen in (M, "deepseek/deepseek-v4.1-flash"):
            self.assertTrue(mod.model_matches(M, seen), seen)
        for seen in ("crux-alpha-free", "big-pickle", "other/deepseek-v4.1-flash", "deepseek-v4.1",
                     "deepseek-v4.1-flash"):
            self.assertFalse(mod.model_matches(M, seen), seen)
        self.assertTrue(mod.model_matches("ollama/qwen3.8:27b-mlx", "qwen3.8:27b-mlx"))
        self.assertFalse(mod.model_matches("provider/model", "other/model"))
        self.assertFalse(mod.model_matches("qwen3.8:27b-mlx", "x/qwen3.8:27b-mlx"))
        self.assertFalse(mod.model_matches("anthropic/m", "openrouter/anthropic/m"))
        m = mod.RunMonitor(M)
        m.feed(b"> build \xc2\xb7 deepseek/deepseek-v4.1-flash\n")
        self.assertEqual(m.verdict(90.0, 0, 60), [])
        m = mod.RunMonitor(M)
        m.feed(b"> build \xc2\xb7 crux-alpha-free\n")
        self.assertTrue(any("banner model" in r for r in m.verdict(90.0, 0, 60)))
        with tempfile.TemporaryDirectory() as d:
            home, proj, extra = Path(d, "home"), Path(d, "proj"), Path(d, "extra.json")
            (home / ".config/opencode").mkdir(parents=True)
            proj.mkdir()
            env = {"HOME": str(home), "OPENCODE_CONFIG": "", "XDG_CONFIG_HOME": ""}
            with mock.patch.dict(os.environ, env):
                self.assertEqual(mod.configured_model(proj), (None, None))
                g = home / ".config/opencode/opencode.json"
                g.write_text(json.dumps({"mcp": {}, "model": M}))
                self.assertEqual(mod.configured_model(proj), (M, str(g)))
                # An unreadable or model-less later file does not hide it.
                (proj / "opencode.json").write_text("{not json")
                self.assertEqual(mod.configured_model(proj), (M, str(g)))
                (proj / "opencode.json").write_text(json.dumps({"permission": {}}))
                self.assertEqual(mod.configured_model(proj), (M, str(g)))
                extra.write_text(json.dumps({"model": "a/b"}))
                os.environ["OPENCODE_CONFIG"] = str(extra)
                self.assertEqual(mod.configured_model(proj), ("a/b", str(extra)))
                (proj / "opencode.json").write_text(json.dumps({"model": "p/q"}))
                self.assertEqual(mod.configured_model(proj), ("p/q", str(proj / "opencode.json")))
                # .opencode/opencode.json comes after the project's file.
                (proj / ".opencode").mkdir()
                dot = proj / ".opencode/opencode.json"
                dot.write_text(json.dumps({"model": "r/s"}))
                self.assertEqual(mod.configured_model(proj), ("r/s", str(dot)))
                # The build agent's model is what the banner names: it wins
                # over a top-level model, even one of a later file.
                g.write_text(json.dumps({"model": M, "agent": {"build": {"model": "x/y"}}}))
                self.assertEqual(mod.configured_model(proj), ("x/y", f"{g} (agent.build.model)"))
                # awp's own OpenCode config writes the plural key, which comes first.
                g.write_text(json.dumps({"model": M, "agents": {"build": {"model": "w/z"}},
                                         "agent": {"build": {"model": "x/y"}}}))
                self.assertEqual(mod.configured_model(proj), ("w/z", f"{g} (agents.build.model)"))
                # XDG_CONFIG_HOME moves the global config.
                os.environ["OPENCODE_CONFIG"] = ""
                dot.unlink()
                (proj / "opencode.json").unlink()
                xdg = Path(d, "xdg")
                (xdg / "opencode").mkdir(parents=True)
                (xdg / "opencode/opencode.json").write_text(json.dumps({"model": "u/v"}))
                os.environ["XDG_CONFIG_HOME"] = str(xdg)
                self.assertEqual(mod.configured_model(proj), ("u/v", str(xdg / "opencode/opencode.json")))


    def test_cadence_tracks_the_session_lifetime(self):
        """§5h: a short session re-arms a shorter idle for the next ping, a
        healthy long run keeps the long one, and the cadence is recorded in the
        state file as the campaign recorded it by hand on 2026-12-17."""
        mod = self.monitor()
        self.assertEqual(mod.next_idle(30.0, 600, 300), 300)    # short -> short
        self.assertEqual(mod.next_idle(900.0, 600, 300), 600)   # long -> long
        self.assertEqual(mod.next_idle(600.0, 600, 300), 600)   # boundary -> long
        with tempfile.TemporaryDirectory() as d:
            state = Path(d) / "state"
            state.write_text("start=1\n")
            mod.record_cadence(str(state), 150, 300, 639816)
            self.assertIn("--interval 150 --idle 300, pid 639816", state.read_text())
            self.assertTrue(state.read_text().startswith("start=1\n"))


LOCK = '# This file is automatically @generated by Cargo.\nversion = 4\n\n[[package]]\nname = "glob"\nversion = "0.3.2"\n'
PATCH_UNUSED = '\n[[patch.unused]]\nname = "creusot-std"\nversion = "0.15.0-dev"\n'


def put(path, text, mode="w"):
    with open(path, mode) as f:
        f.write(text)


class K1(unittest.TestCase):
    """k1 (K1, S.2): the crate under study is unchanged. A Cargo.lock that only
    gained [[patch.unused]] entries (a global cargo [patch], as the creusot
    SDK sets) passes with an INFO line; any other change fails."""

    def run_k1(self, mutate):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            g = lambda *a: subprocess.run(["git", "-C", d, *a], check=True, capture_output=True)
            g("init", "-q")
            put(os.path.join(d, "Cargo.lock"), mode="w", text=LOCK)
            put(os.path.join(d, "lib.rs"), mode="w", text="fn f() {}\n")
            g("add", ".")
            g("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "base")
            head = subprocess.run(["git", "-C", d, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
            mutate(d)
            script = (
                '. tests/lib/lxc.sh >/dev/null 2>&1; . tests/lib/harness.sh >/dev/null 2>&1; '
                'autowp_exec_user() { shift; bash -c "$*"; }; '
                'k1 local "$1" "$2" S.2'
            )
            r = subprocess.run(["bash", "-c", script, "_", d, head], cwd=REPO,
                               capture_output=True, text=True)
            return r.stdout + r.stderr

    def test_unchanged(self):
        self.assertIn("PASS: S.2", self.run_k1(lambda d: None))

    def test_patch_unused_only(self):
        out = self.run_k1(lambda d: put(os.path.join(d, "Cargo.lock"), mode="a", text=PATCH_UNUSED))
        self.assertIn("PASS: S.2", out)
        self.assertIn("patch.unused", out)

    def test_other_lock_change(self):
        def m(d):
            p = os.path.join(d, "Cargo.lock")
            put(p, mode="w", text=LOCK.replace("0.3.2", "0.3.3"))
        self.assertIn("FAIL: S.2", self.run_k1(m))

    def test_new_package_in_lock(self):
        out = self.run_k1(lambda d: put(os.path.join(d, "Cargo.lock"), mode="a", text=
            '\n[[package]]\nname = "evil"\nversion = "1.0.0"\n'))
        self.assertIn("FAIL: S.2", out)

    def test_source_change(self):
        def m(d):
            put(os.path.join(d, "Cargo.lock"), mode="a", text=PATCH_UNUSED)
            put(os.path.join(d, "lib.rs"), mode="a", text="fn g() {}\n")
        self.assertIn("FAIL: S.2", self.run_k1(m))


def embedded_python(path, start_pattern, arg_dir, *args):
    """Run the Python heredoc that follows start_pattern in a shell file."""
    import re
    with open(os.path.join(REPO, path)) as f:
        lines = f.read().split("\n")
    i = next(n for n, l in enumerate(lines) if re.search(start_pattern, l))
    j = next(n for n in range(i, len(lines)) if re.search(r"<<'PY'$", lines[n]))
    k = next(n for n in range(j + 1, len(lines)) if lines[n] == "PY")
    code = "\n".join(lines[j + 1:k])
    r = subprocess.run(["python3", "-I", "-", *args], input=code, text=True,
                       capture_output=True, cwd=arg_dir, check=True)
    return r.stdout


class StateFile(unittest.TestCase):
    """state_json (G.4-G.7): the pinned lines of time-loop/SKILL.md §4."""

    def parse(self, text):
        import json, tempfile
        with tempfile.TemporaryDirectory() as d:
            put(os.path.join(d, "s"), text)
            return json.loads(embedded_python("tests/lib/harness.sh", r"^state_json\(\)", d,
                                              os.path.join(d, "s")))

    def test_pinned(self):
        s = self.parse("start=1793967699\ndeadline=1793971299\nwake=1793967700\n"
                       "cycle 1: x\nwake=1793968900\ncycle 2: y (deadline 1793971299)\n")
        self.assertEqual(s["deadline"], 1793971299)
        self.assertEqual(s["wakes"], [1793967700, 1793968900])
        self.assertEqual(s["cycles"], [1, 2])

    def test_continue_appends_the_deadline(self):
        """`/time-loop XXX N --continue` (R-008 of the dqlite bench) appends
        `continue=` and a new `deadline=`: the last one is the deadline, the
        first `start=` stays the start."""
        s = self.parse("start=1793967699\ndeadline=1793971299\nwake=1793967700\ncycle 1: x\n"
                       "continue=1793980000\ndeadline=1794066400\nwake=1793980001\ncycle 2: y\n")
        self.assertEqual((s["start"], s["deadline"]), (1793967699, 1794066400))
        # A legacy DEADLINE_EPOCH= line never wins over the pinned deadline= lines.
        s = self.parse("DEADLINE_EPOCH=1793971299\nstart=1793967699\ndeadline=1793971299\n"
                       "continue=1793980000\ndeadline=1794066400\n")
        self.assertEqual(s["deadline"], 1794066400)

    def test_deadline_on_cycle_line_is_not_a_wake(self):
        s = self.parse("start=1793967699\ndeadline=1793971299\n"
                       "cycle2 plan: inflate; ~18min budget (deadline 1793971299).\n")
        self.assertEqual(s["wakes"], [])
        self.assertEqual(s["cycles"], [2])

    def test_terminus(self):
        """R-004: `terminus=<epoch>` is pinned and parsed; a pause writes none, and
        the word in prose or on a cycle line is not the line."""
        s = self.parse("start=1793967699\ndeadline=1793971299\nwake=1793967700\ncycle 1: x\n"
                       "terminus=1793970000\n")
        self.assertEqual(s["terminus"], 1793970000)
        for text in ("start=1793967699\ndeadline=1793971299\ncycle 1: paused at the deadline\n",
                     "cycle 2: terminus=1793970000 not reached\nthe terminus is near\n",
                     "terminus=soon\n"):
            with self.subTest(text=text):
                self.assertIsNone(self.parse(text)["terminus"])
        # Once per budget: a terminus= followed by a new deadline= (a --continue) is void.
        s = self.parse("start=1793967699\ndeadline=1793971299\nterminus=1793970000\n"
                       "continue=1793980000\ndeadline=1794066400\n")
        self.assertIsNone(s["terminus"])
        s = self.parse("start=1793967699\ndeadline=1793971299\nterminus=1793970000\n"
                       "continue=1793980000\ndeadline=1794066400\nterminus=1794000000\n")
        self.assertEqual(s["terminus"], 1794000000)
        # A new start= (a --fresh) voids an earlier terminus= too.
        s = self.parse("start=1793967699\ndeadline=1793971299\nterminus=1793970000\n"
                       "fresh=1793980000\nstart=1793980000\ndeadline=1794066400\n")
        self.assertIsNone(s["terminus"])

    def test_push_none(self):
        """R-014: with no remote the loop records `push=none (no remote)` once."""
        self.assertTrue(self.parse("start=1\npush=none (no remote)\n")["push_none"])
        self.assertFalse(self.parse("start=1\ncycle 1: push failed\n")["push_none"])

    def test_gate_t(self):
        self.assertTrue(self.parse("Gate T: six items PASS\n")["gate_t_pass"])
        self.assertFalse(self.parse("Gate T not run; deadline already passed\n")["gate_t_pass"])
        self.assertFalse(self.parse("PAUSE. Gate T not run; items 1-4 expected FAIL. PASS later\n")["gate_t_pass"])


class Verdicts(unittest.TestCase):
    """g11 (G.11): verdicts.tsv as time-loop/SKILL.md §5 pins it, and older words."""

    def counts(self, tsv):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "gzip-1.9-analysis-acsl"))
            put(os.path.join(d, "gzip-1.9-analysis-acsl", "verdicts.tsv"), tsv)
            out = embedded_python("tests/c/gzip-test.sh", r"^g11\(\)", d, "gzip-1.9")
            return [int(x) for x in out.split()]

    def test_pinned_schema(self):
        units, proved, goals, _ = self.counts(
            "unit\tSA#\tfunction\tverdict\tgoals\tnotes\n"
            "unlzh\tSA2\tinit_getbits\tVERIFIED\t7/7\t\n"
            "unzip\tSA1\t-\tRESIDUE(C)\t131/136\t5 open\n"
            "unlzw\t-\t-\tRESIDUE(A)\t\tnon-natural loop\n")
        self.assertEqual((units, proved, goals), (3, 2, 138))

    def test_nothing_proved(self):
        _, proved, _, _ = self.counts(
            "unit\tSA#\tfunction\tverdict\tgoals\tnotes\n"
            "unlzw\t-\t-\tRESIDUE(A)\t0/0\tWP aborts\n")
        self.assertEqual(proved, 0)

    def test_old_words_without_header(self):
        _, proved, _, _ = self.counts("inflate\tValid\n")
        self.assertEqual(proved, 1)


if __name__ == "__main__":
    unittest.main()
