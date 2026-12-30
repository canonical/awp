# OpenCode heartbeat: `service set disabled` crashes the server, restarts abort tool calls, and two drivers race

- **Date:** 2026-12-17
- **Skill:** `time-loop` — the OpenCode watchdog/`opencode run` heartbeat; hit while driving `/time-loop dqlite 96`.
- **Classification:** harness operations — the campaign advanced, but each finding cost a cycle and one of them (a second driver) is a live risk of duplicate work.

## What happened

Driving the `dqlite` campaign on OpenCode 2.5.1, four harness behaviours showed up:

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
4. **A restart could leave the pidfile stale.** After a restart and a re-arm, the pidfile could
   hold a **dead** pid while the worker still ran, so `status` reported `stopped` and `stop` was a
   silent no-op. Observed 2026-12-17: the pidfile held `{"pid": 177887, …}` while the live worker
   was `342307`.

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
- (4) blinds a re-arm: `status` says the campaign is unwatched and `stop` does nothing, so a driver
  that believes it parked the watchdog is really running a second one into a campaign already
  being driven.


## The fix (in use now)

- **Do not run `opencode service set disabled true` in this container.** Start the watchdog without
  it; the wake inherits the stored account auth. If a wake shows a provider/model error, fix the
  model, not the service.
- **Launch long-lived helper sessions detached** (`setsid nohup bin/cc-actor.sh start … >log 2>&1 &`)
  and read the log, so a restart cannot lose the call; and after any restart, re-check
  `bin/cc-actor.sh status ACTOR PREFIX` and `python3 -B bin/time-loop-watchdog.py status` before
  re-launching anything.
- **Keep one driver.** While driving interactively, `python3 -B bin/time-loop-watchdog.py stop` (it kills
  the active wake's process group; detached `cc-actor` sessions survive in their own groups), do the
  work, then re-arm with `start … --idle 900`. Re-arm before yielding — a turn that ends with no live
  heartbeat is a silent death.
- **Let `status`/`stop` trust the command line, not the pidfile — scoped to this directory.** A stale
  pidfile (a dead pid beside a live worker after a restart) yields to a search of the process table
  for the `time-loop-watchdog.py run` command line whose working directory is this one, so `status`
  and `stop` see the real worker and not a second campaign's (or a concurrent test shard's); where
  that directory is unreadable (a container worker from the host), the command line alone is taken.
  `start` keeps the pidfile's process-start identity check and its lock.

## Tripwire (one line)

On OpenCode: never `opencode service set disabled true`; treat an `aborted` tool call as "the side
effect may have happened" and re-check status before re-launching; a restart can leave a stale
pidfile beside a live worker, so trust `status`/`stop` (they find this directory's worker by its command line);
and before any long wait, decide which single driver owns the campaign — the interactive session
(watchdog stopped) or the wakes (watchdog live) — because the state file does not arbitrate between
them.
