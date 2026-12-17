# OpenCode heartbeat: `service set disabled` crashes the server, restarts abort tool calls, and two drivers race

- **Date:** 2026-12-17
- **Skill:** `time-loop` — the OpenCode watchdog/`opencode run` heartbeat; hit while driving `/time-loop dqlite 96`.
- **Classification:** harness operations — the campaign advanced, but each finding cost a cycle and one of them (a second driver) is a live risk of duplicate work.

## What happened

Driving the `dqlite` campaign on OpenCode 2.5.1, three harness behaviours showed up:

1. **`opencode service set disabled true` — the recipe's first line under OpenCode — crashed the
   OpenCode server.** It did so **twice**, each time killing the in-flight tool call ("The server
   restarted while you were working"). The command is meant to make wakes inherit the launcher's
   provider key; here the OpenRouter credential is in the account DB, so it is not needed.
2. **A server restart abandons the running tool call but not a detached session.** After a restart the
   tool call returned `aborted`, yet the `setsid` `bin/cc-actor.sh` session it had started was still
   running (`ps` still showed its `bwrap` + `opencode run`), and its product was written. A launch made
   with `setsid nohup … &` outside the tool call survives the same restart.
3. **The interactive session and the watchdog wakes are two drivers of one campaign.** The watchdog
   fires a fresh `opencode run` "next cycle" whenever `time-loop.state` has been idle for `--idle`
   (600–900 s) — it does **not** know an interactive turn is live. During a long wait the wake ran the
   time-loop **concurrently** with the interactive session; both spawned work (e.g. a rewrite of the
   outline and a new screener) and both wrote the campaign's files.

## Why it matters

- (1) turns an advertised setup step into a self-inflicted outage, and its crash looks like a random
  restart, not a command you ran.
- (2) means an "aborted" tool call is **not** evidence its side effect did not happen — re-running the
  same launch duplicates a session (and a second screener/author is a second session, an incident
  budget, not a free retry).
- (3) is the same class as the skill's own "two drivers" worry: a campaign whose state is the only
  coordination point will interleave two loops unless one driver is parked. It is also the concrete
  reason a wake-spawned `cc-actor` role can differ from the one an interactive session would start
  (a different model, a different confinement) with no record of the choice.

## The fix (in use now)

- **Do not run `opencode service set disabled true` in this container.** Start the watchdog without
  it; the wake inherits the stored account auth. If a wake shows a provider/model error, fix the
  model, not the service.
- **Launch long-lived helper sessions detached** (`setsid nohup bin/cc-actor.sh start … >log 2>&1 &`)
  and read the log, so a restart cannot lose the call; and after any restart, re-check
  `bin/cc-actor.sh status ACTOR PREFIX` and `python3 bin/time-loop-watchdog.py status` before
  re-launching anything.
- **Keep one driver.** While driving interactively, `python3 bin/time-loop-watchdog.py stop` (it kills
  the active wake's process group; detached `cc-actor` sessions survive in their own groups), do the
  work, then re-arm with `start … --idle 900`. Re-arm before yielding — a turn that ends with no live
  heartbeat is a silent death.

## Tripwire (one line)

On OpenCode: never `opencode service set disabled true`; treat an `aborted` tool call as "the side
effect may have happened" and re-check status before re-launching; and before any long wait, decide
which single driver owns the campaign — the interactive session (watchdog stopped) or the wakes
(watchdog live) — because the state file does not arbitrate between them.
