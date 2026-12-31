# Primitives on OpenCode, GitHub Copilot CLI and Google Antigravity CLI

Load at activation on any harness other than Claude Code, and whenever the OpenCode watchdog
must be started, checked, stopped or diagnosed.
Section numbers refer to `../SKILL.md`. The text below was moved verbatim from SKILL.md, "Primitives on each harness".

- **OpenCode:** there is no in-session wakeup, but the loop is resumable from `time-loop.state` (§0 —
  a fresh `/time-loop XXX N` reuses the stored start and deadline, and typed by a person after the
  deadline gives the same campaign a new budget), so the heartbeat is an EXTERNAL
  watchdog the skill owns in tests and manual sessions alike, armed once at activation and
  re-armed if absent. It re-invokes the campaign headlessly when the state file has gone quiet.
  Disable the shared service so wakes inherit the launcher's provider key:
  ```bash
  opencode service set disabled true
  python3 -B bin/time-loop-watchdog.py start XXX-analysis-acsl/time-loop.state DEADLINE_EPOCH \
      "Load the time-loop skill and run its next cycle for XXX (budget N hours) from XXX-analysis-acsl/time-loop.state (a heartbeat wake: --wake)"
  ```
  Its prompt is a wake (`--wake`, SKILL.md §0): it never gives a budget. The worker ends at the last
  `deadline=` line of the state file, and `start` refuses a passed deadline.
  Each wake is a fresh `opencode run --standalone` session (a private server, never the shared
  background service, which keeps the config it started with) that re-enters this skill,
  reconciles from the last checkpoint and drives ONE cycle (arm-last is then implicit: the watchdog
  IS the armed wake). At the terminus or the deadline create `.time-loop-watchdog.stop`. To
  interrupt externally, run
  `python3 -B bin/time-loop-watchdog.py stop`; it stops the live worker's process group, including an
  active wake. `status` and `stop` find the live worker **of this directory**, not only by the
  recorded pid: after repeated restarts the pidfile can hold a dead pid while the worker still runs,
  and a second campaign (or a concurrent test shard) on the same host has a worker of its own. The
  match is by the `/proc` command line, scoped by the worker's working directory (by the command
  line alone when that directory is unreadable — a container worker seen from the host). `start`
  still uses the pidfile with process-start identity and locks it to prevent duplicate watchdogs,
  removing the stop flag only for an unexpired deadline.
  **It fails loudly.** A wake that exits under `--min-runtime` (60 s), prints a session-fatal
  `Error:` line, or whose `build · <model>` banner is not `--expect-model` stops the re-firing,
  writes `.time-loop-watchdog.alert` and says so in `status` — 55 h of one 96 h budget were lost to
  a watchdog that re-fired every 8 minutes into a provider error and told nobody. The expected
  model is the one OpenCode's config gives the `build` agent (`agents.build.model` (or
  `agent.build.model`), else `model`;
  `~/.config/opencode/opencode.json`, then `$OPENCODE_CONFIG`, then the project's `opencode.json`
  and `.opencode/opencode.json`; the later wins), else the local default; `start` prints which. A
  banner that drops the `provider/` segment still matches. Pass
  `--expect-model <model>` only to name a model the config does not, and **never** a model you
  read in a banner: that pins the check to whatever the run fell back to. Pass `--no-fail-fast`
  only to downgrade all three to warnings.
  **Its cadence tracks the session lifetime.** After a short wake it re-arms a shorter window
  (`--short-idle`, default 300 s) so the next collection is minutes away, and after a healthy long
  run it keeps the longer `--idle` (default 600 s); `--min-runtime` stays the floor. The worker
  records the cadence it is running at as a `watchdog:` line of the state file
  (`--interval <i> --idle <idle>, pid <pid>`).
  Verify the watchdog at the start of every cycle: a live process is not enough on its own — check
  the state file is being refreshed and, if the watchdog died (container restart), re-arm it.
  Entry point: `/time-loop XXX N`. Verifier spawn/report read-back and background stop are
  not yet verified: **run the verifier inline**, a known weakening of the delegation barrier,
  rather than calling unavailable Claude tools. Keep the risk study code-blind: if no fresh
  isolated study actor can be created, require an independently prepared report before reading
  source. Stop tool processes by their recorded PID. Never use name-based process killing.
- **Copilot (supervised only):** Entry point: `/time-loop XXX N` typed in the CLI, which loads
  this skill with the arguments in its brackets ("Invocation and arguments" above). Do not stop to
  ask which harness mode to use: state once that the session has no self-firing heartbeat, then
  start the campaign. No in-session wakeup or watchdog is verified (the unattended mode is gated on
  the spike in `design/choose-harness.md` of the generator repository), so chain cycles within the
  turn for as long as the session runs. At the end of every cycle, checkpoint and commit so that
  the human can resume with the same `/time-loop XXX N`, which reuses the stored deadline (typed after
  it, it gives the same campaign a new budget; every invocation here is a person's). Do not
  assume Claude primitives exist. Delegation is unverified: **run the verifier inline**, a known
  weakening of the delegation barrier. Keep the study code-blind: if no fresh isolated study actor
  can be created, require an independently prepared report before reading source. Stop tool
  processes by their recorded PID, never by name.
- **Google Antigravity CLI (`agy`):** `schedule` (`DurationSeconds` one-shot timer armed as the cycle's
  LAST action, plus a recurring `CronExpression` idle watchdog checked at the start of every cycle via
  `manage_task` `Action="list"` and re-armed if absent; both prompts are `/time-loop XXX N --wake`).
  Stop at the terminus or deadline by cancelling
  active schedules with `manage_task` (`Action="kill"`). Spawn the verifier with `invoke_subagent`, read
  its delivered `send_message` report, and stop subagents with `manage_subagents` (`Action="kill"` /
  `"kill_all"`). Entry point: `/time-loop XXX N` (expands `.agents/skills/time-loop/SKILL.md`;
  see "Invocation and arguments" above). Short idle wakes and subagent return were verified in
  the spike (`agy 1.5.31`); multi-hour compaction survival is pending Level 3 campaign
  verification.
