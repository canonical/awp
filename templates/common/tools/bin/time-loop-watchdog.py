#!/usr/bin/env python3
"""Project-local OpenCode heartbeat. Run from the project root."""

import argparse
import fcntl
import json
import math
import os
from pathlib import Path
import re
import select
import signal
import subprocess
import sys
import time

PIDFILE = Path(".time-loop-watchdog.pid")
STOPFILE = Path(".time-loop-watchdog.stop")
LOGFILE = Path(".time-loop-watchdog.log")
ALERTFILE = Path(".time-loop-watchdog.alert")

# 2026-11-25: fail loudly. 55 h of a 96 h budget produced nothing because every
# `opencode run` died in seconds with `Error: Free usage limit reached` (no default
# model was configured, so it fell back to a cloud free tier) while this watchdog
# kept re-firing every 8 minutes and told nobody. The floor stays for that
# signature, but since 2026-12-17 a short run is a failure only when it made no
# progress: an idle cycle is legitimately short (cycle 14 took 47.7 s and
# appended `wake=`/`cycle` to time-loop.state, yet was flagged). See `verdict`.
ANSI = re.compile(rb"\x1b\[[0-9;]*[A-Za-z]")
# The banner opens a run's output line: "> build · <model>". Anchored at the start
# of the line so a `build · <model>` that appears mid-line — a quoted banner, or
# this file's own source echoed into a run — is not mistaken for the model
# (2026-12-16: a wake echoed this script's `BANNER = ...` comment and the run
# stopped on a spurious model `<model>"`).
BANNER = re.compile(rb"^>?\s*build\s+\xc2\xb7\s+(\S+)")   # "> build · <model>"
# The wake command, the prompt appended (see `work`).
WAKE = ["opencode", "run", "--standalone"]
TOOL_FAILURE = b"\xe2\x9c\x97"                      # the "✗ <tool> failed" marker
# A `cycle`/`wake` line a run prints: the other half of the "did it do work"
# test, beside the state file's mtime. A whole word, so `time-loop`'s own
# vocabulary ("cycle 14", "wake 3") counts and an unrelated "bicycle" does not.
CYCLE = re.compile(rb"(?<![0-9A-Za-z_])(?:cycle|wake)(?![0-9A-Za-z_])", re.IGNORECASE)
# 2026-12-30: no bytecode under bin/. A `__pycache__/time-loop-watchdog.cpython-314.pyc`
# appeared in the project's bin/ during a campaign's first cycle and its gate hash,
# which covers bin/ in full, failed as tampered. The worker runs with `-B` and every
# wake inherits PYTHONDONTWRITEBYTECODE=1, so nothing this watchdog starts writes any.
NO_BYTECODE = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}

# The model the banner must name when neither --expect-model nor a config names
# one: the local-inference default. 2026-12-30: a cloud campaign that did not pass
# --expect-model got a false alert from this default, so its agent pinned the
# model it saw in a banner (a free fallback) instead of the one it was given.
DEFAULT_LOCAL_MODEL = "qwen3.8:27b-mlx"


def configured_model(cwd="."):
    """-> (model, source) of the model OpenCode's `build` agent runs with, or
    (None, None). It is `agents.build.model` (or `agent.build.model`) when a
    config sets it, else the top-level `model`. The files are read in
    OpenCode's order, the later winning: the global `$XDG_CONFIG_HOME/opencode/opencode.json` (default
    `~/.config`), then `$OPENCODE_CONFIG`, then the project's `opencode.json`
    and `.opencode/opencode.json`. A file that is missing, unreadable, not
    plain JSON, or that names no model, is skipped. Not read: `opencode.jsonc`
    files, JSONC comments, `$OPENCODE_CONFIG_CONTENT`, a config above the
    project directory, and remote or managed configs."""
    model = build = (None, None)
    xdg = os.environ.get("XDG_CONFIG_HOME") or (
        str(Path(os.environ["HOME"]) / ".config") if os.environ.get("HOME") else "")
    files = [Path(xdg) / "opencode/opencode.json"] if xdg else []
    if os.environ.get("OPENCODE_CONFIG"):
        files.append(Path(os.environ["OPENCODE_CONFIG"]))
    files += [Path(cwd) / "opencode.json", Path(cwd) / ".opencode/opencode.json"]
    for f in files:
        try:
            cfg = json.loads(f.read_text())
        except (OSError, ValueError):
            continue
        if not isinstance(cfg, dict):
            continue
        m = cfg.get("model")
        if isinstance(m, str) and m.strip():
            model = (m.strip(), str(f))
        b = None
        for key in ("agents", "agent"):
            a = cfg.get(key)
            a = a.get("build") if isinstance(a, dict) else None
            a = a.get("model") if isinstance(a, dict) else None
            if isinstance(a, str) and a.strip():
                b = (a.strip(), f"{f} ({key}.build.model)")
                break
        if b:
            build = b
    return build if build[0] else model


def model_matches(expected, seen):
    """The banner is the configured id without its provider segment:
    `openrouter/deepseek/deepseek-v4.1-flash` is shown as
    `deepseek/deepseek-v4.1-flash`, `ollama/<m>` as `<m>`."""
    return seen == expected or seen == expected.partition("/")[2]


def identity(pid):
    try:
        fields = Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()
        return None if fields[0] == "Z" else fields[19]
    except (OSError, IndexError):
        return None


def run_worker_pid():
    """The pid of the live `time-loop-watchdog.py run` worker **of this
    campaign**, or None. A stale pidfile can sit beside a live worker after
    repeated start/restart, so `status`/`stop` find the worker by its command
    line, not only by the recorded pid (observed 2026-12-17: a dead pid 177887
    in the pidfile while the worker 342307 ran, so `status` said stopped and
    `stop` no-opped).

    Only this campaign's worker matches. Two campaigns on one host (two `cc`
    projects, or two level-1 test shards) each run a worker of their own, and
    one must not stop the other's — a concurrent shard's `stop` was killing the
    worker a sibling test had just started. The worker runs in the same
    directory as the `status`/`stop` command, so its `/proc/<pid>/cwd` is
    compared with this process's; when that link is unreadable (a container
    worker seen from the host) the command line is all there is, and it is
    taken. None where /proc is absent (macOS)."""
    try:
        entries = os.listdir("/proc")
    except OSError:
        return None
    here = os.getcwd()
    candidates = []          # (pid, cwd or None) of every live worker
    for n in entries:
        if not n.isdigit():
            continue
        try:
            raw = Path(f"/proc/{n}/cmdline").read_bytes()
        except OSError:
            continue
        args = [os.fsdecode(a) for a in raw.rstrip(b"\x00").split(b"\x00")] if raw else []
        if "run" not in args or not any(a.endswith("time-loop-watchdog.py") for a in args):
            continue
        try:
            cwd = os.readlink(f"/proc/{n}/cwd")
        except OSError:
            cwd = None
        candidates.append((int(n), cwd))
    for pid, cwd in candidates:
        if cwd == here:
            return pid
    for pid, cwd in candidates:
        if cwd is None:
            return pid
    return None


def running():
    """The pid the pidfile records, if that process is still alive. Used by
    `start` to confirm a freshly spawned worker has written its record; a
    stale record never matches (the process-start identity is compared)."""
    try:
        record = json.loads(PIDFILE.read_text())
        pid = record["pid"]
        if pid > 1 and identity(pid) == record["start"]:
            return pid
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return None


def live_pid():
    """The running worker's pid, whether or not the pidfile is current."""
    return run_worker_pid() or running()


def stop():
    STOPFILE.touch()
    pid = live_pid()
    if pid is None:
        return
    # The worker is a session leader; its agent and tool children share this
    # process group. Never signal an unverified pid from a stale pidfile.
    try:
        if os.getpgid(pid) != pid:
            raise RuntimeError("watchdog is not its process-group leader")
        os.killpg(pid, signal.SIGTERM)
    except ProcessLookupError:
        return
    for _ in range(50):
        if running() is None:
            break
        time.sleep(0.1)
    try:
        os.killpg(pid, signal.SIGKILL)
    except ProcessLookupError:
        pass


def alert(reasons):
    """Record a loud, durable alert and echo it into the run log."""
    stamp = time.strftime("%Y-%m-%dT%H:%M:%S%z")
    body = ["", "=" * 72,
            f"WATCHDOG ALERT {stamp}: re-firing STOPPED, the campaign is NOT advancing."]
    body += [f"  - {r}" for r in reasons]
    body += [f"  Log: {LOGFILE}    Alert: {ALERTFILE}",
             "  Fix the cause, then restart the watchdog (`time-loop-watchdog.py start ...`).",
             "=" * 72, ""]
    text = "\n".join(body)
    print(text, flush=True)
    try:
        with ALERTFILE.open("a", encoding="utf-8") as fh:
            fh.write(text + "\n")
    except OSError:
        pass


def next_idle(elapsed, idle, short_idle):
    """The idle window for the next ping (design/2026-12-17-2-fix.md §5h).

    A code-blind session is short (`DEAD` in minutes, a stub author, a gate
    reject) or long (a real Rocq build). After a short session the loop should
    not wait out a quarter hour to collect it, so the next ping uses the short
    window; after a healthy long run it keeps the long one. `--min-runtime` is
    still the floor that guards a too-fast re-fire.
    """
    return short_idle if elapsed < idle else idle


# Complete lines only (they end in a newline): a line read while it is being
# appended is cut, and a cut epoch would read as a year of the 1970s.
DEADLINE_LINE = re.compile(r"^deadline=(\d{9,11})\n", re.M)
START_LINE = re.compile(r"^start=(\d{9,11})\n", re.M)
TOKEN_LINE = re.compile(r"^continue-token=(\S+)\n", re.M)
TOKEN = re.compile(r"[A-Za-z0-9._:-]{1,64}")
DEFAULT_TOKEN = "first"
LEGACY_LINE = re.compile(r"^\s*(?:START|DEADLINE)_(?:EPOCH|UTC)\s*[=:]", re.M | re.I)


def campaign(text):
    """The part of a state file that belongs to its current campaign: from its
    last `start=` line on (the Rust `--fresh` appends `fresh=`, `start=` and
    `deadline=` to the same file), or all of it when there is none."""
    starts = list(START_LINE.finditer(text))
    return (text[starts[-1].start():], int(starts[-1].group(1))) if starts else (text, None)


def state_deadline(state, fallback):
    """The deadline of the campaign: the last complete `deadline=<epoch>` line
    of the state file at or after its `start=` (`/time-loop XXX N --continue`
    appends one), else `fallback` (the deadline given on the command line).
    Read on every turn of the worker, so a live watchdog follows a new budget
    (R-008)."""
    try:
        text, start = campaign(Path(state).read_text(encoding="utf-8", errors="replace"))
    except OSError:
        return fallback
    found = [int(d) for d in DEADLINE_LINE.findall(text) if start is None or int(d) >= start]
    return found[-1] if found else fallback


def continue_budget(state, hours, token=DEFAULT_TOKEN, now=None):
    """`continue STATE HOURS [--token T]`: give the campaign of STATE a new
    budget of HOURS from now, by appending `continue=<now>`,
    `continue-token=<T>` and `deadline=<now + HOURS*3600>`.

    A budget is given **once per token**, whether or not it has expired: when
    any `continue-token=` line of the current campaign (after its last
    `start=`) holds T, nothing is appended. A state file with only the legacy
    START_EPOCH=/DEADLINE_EPOCH= lines is refused (exit 1), not converted. The heartbeat re-fires the same
    prompt at every wake, so a wake that still carries `--continue` (or
    `--continue=T`) can never extend the budget again; a person who wants
    another budget types a new token (`--continue=<new word>`). Returns
    (code, message)."""
    now = int(time.time() if now is None else now)
    if not TOKEN.fullmatch(token):
        return 2, f"continue: the token {token!r} is not 1-64 of [A-Za-z0-9._:-]"
    try:
        whole = Path(state).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return 1, f"continue: {state}: no state file, so no campaign to continue"
    text, _ = campaign(whole)
    if not DEADLINE_LINE.search(text):
        if LEGACY_LINE.search(whole):
            # Not converted: the worker and state_json read the pinned lines.
            return 1, (f"continue: {state} holds the legacy START_EPOCH=/DEADLINE_EPOCH= lines and no "
                       f"pinned deadline= line: --continue needs the pinned start=/deadline= lines "
                       f"(time-loop SKILL.md §4); start a new campaign with --fresh")
        return 1, f"continue: {state} has no deadline= line: no campaign to continue"
    # Every token the campaign used, not only the last: two leftover wake
    # prompts with different tokens must not alternate new budgets.
    if token in TOKEN_LINE.findall(text):
        return 0, (f"continue: no-op: the token {token} already gave this campaign a budget "
                   f"(deadline={state_deadline(state, '-')}); another budget needs a new token "
                   f"(--continue=<new word>)")
    deadline = now + int(round(hours * 3600))
    with open(state, "a", encoding="utf-8") as fh:
        fh.write(("" if whole.endswith("\n") or not whole else "\n")
                 + f"continue={now}\ncontinue-token={token}\ndeadline={deadline}\n")
    return 0, f"deadline={deadline}"


def record_cadence(state, interval, idle, pid):
    """Record the cadence the worker is running at, as the campaign did by hand
    on 2026-12-17 (`--interval 150 --idle 300, pid 639816`), so a reader sees
    the rate the loop is actually running at. Best effort: never a reason to
    stop."""
    try:
        with open(state, "a", encoding="utf-8") as fh:
            fh.write(f"watchdog: --interval {interval:g} --idle {idle:g}, pid {pid}\n")
    except OSError:
        pass


class RunMonitor:
    """Tees a run's output to the log while watching for failure signatures.

    Classification of `Error:` lines is empirical: in the 2026-11-24 log, all 316
    session-fatal errors stand alone, while all 9 benign ones (a failed `Read`,
    say) are immediately preceded by a `✗ <tool> failed` line. Treating every
    `Error:` as fatal would halt the campaign on a missing file.
    """

    def __init__(self, expect_model):
        self.expect_model = expect_model
        self.partial = b""
        self.prev = b""
        self.models = []
        self.fatal_errors = []
        self.tool_errors = 0
        self.progressed = False           # a `cycle`/`wake` line was printed

    def feed(self, chunk):
        data = self.partial + chunk
        *lines, self.partial = data.split(b"\n")
        for raw in lines:
            self._line(ANSI.sub(b"", raw).strip())

    def finish(self):
        if self.partial:
            self._line(ANSI.sub(b"", self.partial).strip())
            self.partial = b""

    def _line(self, line):
        if not line:
            return
        found = BANNER.search(line)
        if found:
            model = found.group(1).decode("utf-8", "replace")
            # A placeholder is not a model the run used: never treat `<model>`
            # (a quoted banner, a template) as the one the run picked.
            if not model.startswith("<") and model not in self.models:
                self.models.append(model)
        elif line.startswith(b"Error:"):
            if self.prev.startswith(TOOL_FAILURE):
                self.tool_errors += 1          # a tool failed; the run continues
            else:
                text = line.decode("utf-8", "replace")
                if len(self.fatal_errors) < 3:
                    self.fatal_errors.append(text[:200])
        if CYCLE.search(line):
            self.progressed = True             # the run printed a cycle/wake line
        self.prev = line

    def verdict(self, elapsed, rc, min_runtime, progressed=False, state=None):
        """Reasons to stop re-firing; empty means the run looked healthy.

        A run under `min_runtime` is a failure only when it made no progress
        and printed no banner (the 2026-11-25 signature: it died in seconds
        with `Error: Free usage limit reached`, before any model banner). A
        short run that advanced the state file (the caller's `progressed`, from
        the file's mtime) or printed a `cycle`/`wake` line is an idle cycle,
        and one that at least printed a `build · <model>` banner started real
        work: neither stops the watchdog.
        """
        reasons = []
        if elapsed < min_runtime and not progressed and not self.models:
            where = f"advanced {state}" if state else "advanced the state file"
            reasons.append(f"run exited after {elapsed:.1f}s, under the {min_runtime:g}s floor "
                           f"(exit={rc}), and neither {where} nor printed a 'build · <model>' "
                           f"line — it is not doing any work")
        for text in self.fatal_errors:
            reasons.append(f"session error in run output: {text}")
        wrong = [m for m in self.models if not model_matches(self.expect_model, m)]
        if wrong:
            reasons.append(f"banner model is {', '.join(wrong)}, expected "
                           f"{self.expect_model} — `opencode run` picked the wrong model")
        return reasons

    def summary(self):
        bits = [f"models={','.join(self.models) if self.models else 'NONE-SEEN'}"]
        if self.tool_errors:
            bits.append(f"tool_errors={self.tool_errors}")
        if self.fatal_errors:
            bits.append(f"session_errors={len(self.fatal_errors)}")
        return " ".join(bits)


def work(args):
    signal.signal(signal.SIGTERM, lambda *_: STOPFILE.touch())
    sink = getattr(sys.stdout, "buffer", None)
    with os.fdopen(args.lock_fd, "w") as lock:
        lock.write(json.dumps({"pid": os.getpid(), "start": identity(os.getpid())}))
        lock.flush()
        child = None
        current_idle = args.idle
        record_cadence(args.state, args.interval, current_idle, os.getpid())
        seen = [None]

        def ahead():
            # The state file's last deadline= line wins (R-008: --continue);
            # read again only when the file changed.
            try:
                m = Path(args.state).stat().st_mtime_ns
            except OSError:
                m = None
            if m != seen[0]:
                seen[0] = m
                args.deadline = state_deadline(args.state, args.deadline)
            return time.time() < args.deadline

        try:
            while not STOPFILE.exists() and ahead():
                time.sleep(min(args.interval, max(0, args.deadline - time.time())))
                if STOPFILE.exists() or not ahead():
                    break
                try:
                    state_mtime = Path(args.state).stat().st_mtime
                    idle = time.time() - state_mtime
                except FileNotFoundError:
                    continue
                if idle < current_idle:
                    continue
                monitor = RunMonitor(args.expect_model)
                started = time.time()
                # --standalone: a private server for this wake, as the
                # launcher's `opencode --standalone` and cc-actor.sh's sessions.
                # Without it `opencode run` goes through the managed service
                # (`opencode serve --service`, 127.0.0.1:49374) when one runs for
                # this HOME, and that service keeps the config and environment
                # of the moment it started: a model or provider key written
                # since is not seen (opencode 2.7.0, 2026-12-31).
                child = subprocess.Popen(WAKE + [args.prompt],
                                         stdout=subprocess.PIPE,
                                         stderr=subprocess.STDOUT,
                                         env=NO_BYTECODE)
                pipe = child.stdout
                eof = False
                while child.poll() is None:
                    if STOPFILE.exists() or not ahead():
                        # TERM reaches both the agent and its tool processes.
                        os.killpg(os.getpgrp(), signal.SIGTERM)
                        try:
                            child.wait(timeout=5)
                        except subprocess.TimeoutExpired:
                            pass
                        # The agent may exit before a TERM-resistant tool.
                        # End the entire owned group, including this worker.
                        os.killpg(os.getpgrp(), signal.SIGKILL)
                    if eof:
                        time.sleep(0.1)
                        continue
                    # Drain the pipe as we wait, so a chatty run cannot block on a
                    # full pipe buffer, and tee it to the log exactly as before.
                    try:
                        ready, _, _ = select.select([pipe], [], [], 0.1)
                    except (OSError, ValueError):
                        eof = True
                        continue
                    if not ready:
                        continue
                    chunk = pipe.read1(65536) if hasattr(pipe, "read1") else pipe.read(65536)
                    if not chunk:
                        eof = True
                        continue
                    if sink is not None:
                        sink.write(chunk)
                        sink.flush()
                    monitor.feed(chunk)
                rest = b""
                try:
                    rest = pipe.read() or b""
                except (OSError, ValueError):
                    pass
                if rest:
                    if sink is not None:
                        sink.write(rest)
                        sink.flush()
                    monitor.feed(rest)
                monitor.finish()
                try:
                    pipe.close()
                except OSError:
                    pass
                rc = child.wait()
                elapsed = time.time() - started
                child = None
                print(f"wake exit={rc}", flush=True)
                print(f"wake took={elapsed:.1f}s {monitor.summary()}", flush=True)
                if not monitor.models:
                    print("wake WARNING: no 'build · <model>' banner in this run's output",
                          flush=True)
                try:
                    advanced = Path(args.state).stat().st_mtime > state_mtime
                except OSError:
                    advanced = False
                # Progress is either the state file moving forward or a
                # cycle/wake line the run printed (2026-12-17).
                progressed = advanced or monitor.progressed
                reasons = monitor.verdict(elapsed, rc, args.min_runtime, progressed, args.state)
                # §5h: adapt the wake cadence to the session's lifetime, and
                # record it so a reader sees the rate the loop is running at.
                current_idle = next_idle(elapsed, args.idle, args.short_idle)
                record_cadence(args.state, args.interval, current_idle, os.getpid())
                if reasons and args.fail_fast:
                    alert(reasons)
                    break
                if reasons:
                    print("wake WARNING (--no-fail-fast): " + "; ".join(reasons), flush=True)
        finally:
            STOPFILE.touch()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["start", "run", "stop", "status", "continue"])
    parser.add_argument("state", nargs="?")
    parser.add_argument("deadline", nargs="?",
                        help="the deadline epoch (start, run), or the hours of the new budget (continue)")
    parser.add_argument("prompt", nargs="?")
    parser.add_argument("--interval", type=float, default=480)
    parser.add_argument("--idle", type=float, default=600)
    parser.add_argument("--short-idle", type=float, default=300,
                        help="the idle window for the next ping after a short session (seconds)")
    parser.add_argument("--min-runtime", type=float, default=60,
                        help="a run that exits sooner than this is a failure (seconds)")
    parser.add_argument("--expect-model",
                        help="model the `build · <model>` banner must name (default: the `model` "
                             "of OpenCode's config, else " + DEFAULT_LOCAL_MODEL + ")")
    parser.add_argument("--no-fail-fast", dest="fail_fast", action="store_false",
                        help="warn instead of stopping when a run looks broken")
    parser.add_argument("--lock-fd", type=int)
    parser.add_argument("--token", default=DEFAULT_TOKEN,
                        help="continue: the invocation's token; one budget per token")
    args = parser.parse_args()
    if args.action == "stop":
        stop()
        return 0
    if args.action == "status":
        pid = live_pid()
        print(f"watchdog alive: {pid}" if pid else "watchdog stopped")
        if ALERTFILE.exists():
            print(f"ALERT PENDING -- read {ALERTFILE}")
        return 0 if pid else 1
    if args.action == "continue":
        try:
            hours = float(args.deadline or "")
        except ValueError:
            hours = 0
        # inf, nan and an absurd budget are usage errors, never a traceback.
        if not args.state or not math.isfinite(hours) or not 0 < hours <= 100000:
            parser.error("continue needs the state file and a number of hours, 0 < N <= 100000")
        code, msg = continue_budget(args.state, hours, args.token)
        print(msg, file=sys.stderr if code else sys.stdout)
        return code
    try:
        args.deadline = int(args.deadline) if args.deadline else None
    except ValueError:
        parser.error("the deadline is an epoch in seconds")
    if not args.state or not args.deadline or not args.prompt:
        parser.error("start/run needs state, deadline epoch and resume prompt")
    if args.interval <= 0 or args.idle < 0:
        parser.error("interval must be positive and idle nonnegative")
    if args.short_idle < 0:
        parser.error("short-idle must be nonnegative")
    if args.min_runtime < 0:
        parser.error("min-runtime must be nonnegative")
    source = "--expect-model"
    if not args.expect_model:
        args.expect_model, source = configured_model()
        if not args.expect_model:
            args.expect_model, source = DEFAULT_LOCAL_MODEL, "the local-inference default"
    if args.action == "run":
        work(args)
        return 0
    with PIDFILE.open("a+") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            # The live worker reads the last deadline= line of the state file
            # on every turn, so a new budget (--continue) reaches it as is.
            print(f"watchdog already running (its deadline is the last deadline= line of {args.state})")
            return 0
        args.deadline = state_deadline(args.state, args.deadline)
        if args.deadline <= time.time():
            STOPFILE.touch()
            parser.error("deadline already passed; not re-arming")
        STOPFILE.unlink(missing_ok=True)
        lock.seek(0)
        lock.truncate()
        argv = [sys.executable, "-B", str(Path(__file__).resolve()), "run", args.state,
                str(args.deadline), args.prompt, "--lock-fd", str(lock.fileno()),
                "--interval", str(args.interval), "--idle", str(args.idle),
                "--short-idle", str(args.short_idle),
                "--min-runtime", str(args.min_runtime),
                "--expect-model", args.expect_model]
        if not args.fail_fast:
            argv.append("--no-fail-fast")
        with LOGFILE.open("ab") as log:
            child = subprocess.Popen(
                argv, stdin=subprocess.DEVNULL, stdout=log, stderr=log,
                start_new_session=True, pass_fds=(lock.fileno(),), env=NO_BYTECODE)
        for _ in range(50):
            if running() == child.pid:
                print(f"expect-model: {args.expect_model} (from {source})")
                return 0
            if child.poll() is not None:
                break
            time.sleep(0.1)
        child.terminate()
        child.wait(timeout=10)
        raise RuntimeError(f"watchdog failed to start; read {LOGFILE}")


if __name__ == "__main__":
    sys.exit(main())
