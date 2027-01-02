---
name: time-loop
description: >-
  Run an N-hour, deadline-driven META loop for Rust that drives creusot-monitoring
  (and its creusot-sl sub-loops) on a crate XXX to maximize high-value proved
  coverage, ranked by a code-blind risk study (rmf-sl, or fips-sl under the fips
  driver). It does not prove code itself: each cycle it triages the open items
  (class A Creusot/solver limit, class B crypto, OUT OF REACH system state,
  class C unfinished contract work - the only class budget is spent on), drives
  one thread in a time-boxed verifier sub-agent, judges the delivered verdicts,
  records them in XXX-creusot/verdicts.tsv, rewrites the report XXX.md, commits
  and pushes, and re-arms its heartbeat. There is no diminishing-returns stop:
  it ends only at the true terminus and pauses at the deadline. A re-run keeps
  the original deadline; after it, a re-run gives a new budget. XXX/ stays pristine (never run cargo in it). Use for
  `/time-loop XXX N` on a Rust crate, or when asked to start, resume, continue
  or check on an N-hour Creusot campaign on a crate.
---

# time-loop (Rust) — an N-hour Creusot campaign over a crate `XXX`

This is a **meta / monitoring** loop (the `sl-monitoring-sl` pattern, time-boxed). The *base*
loop is `creusot-monitoring`, which verifies a crate file by file with `creusot-sl`. `time-loop`
does not write contracts or proofs; it **triages, ranks, drives and monitors** that base loop over
`N` hours, and is the disjoint actor that catches its two failures: relabelling unfinished work as
an exemption, and burning the clock — on one hard function, or on idle cycles.

It is the Rust port of the C `time-loop` (Frama-C/WP). The cycle, the state file, the heartbeat
and the report are the same; the verifier, the residue classes and the oracles are Creusot's.

## Invocation and arguments

`/time-loop XXX N [flags]` reaches this skill in one of two ways.
Under Claude Code and OpenCode, `config/commands/time-loop.md` parses the arguments, then loads
this skill. The GitHub Copilot CLI and the Google Antigravity CLI load this skill directly for
`/time-loop`, in place of the command. Copilot writes the typed arguments between these
brackets: **[$ARGUMENTS]**. If the brackets hold text, that text IS the invocation's arguments:
parse it with the rules of `config/commands/time-loop.md` (flags, `XXX`, `N`) and start; do not
look for them in the user's message, which Copilot replaces with a notice that the skill was
invoked. If the brackets are empty or still hold the placeholder, the arguments are the text
after `/time-loop` in the user's message (Antigravity), or come from the command. Ask only for
a positional that is really missing, never for one already given.

## The campaign driver

The `driver` key of `config/auto-wp.json` selects the code-blind risk study. Without it, `rmf`.

| | `rmf` | `fips` |
|---|---|---|
| risk study skill | `rmf-sl` | `fips-sl` |
| report | `XXX-analysis-rmf-report.md` | `XXX-analysis-fips-report.md` |
| feedback | `XXX-analysis-monitor-feedback-NN.md` | `XXX-analysis-fips-feedback-NN.md` |
| linter | `bin/rmf-lint.sh` | `bin/fips-lint.sh` |
| ranked item and scale | `RS#`, `High`/`Moderate`/`Low` | `VO#`, `P1`/`P2`/`P3` |
| terminus signs | Authorizing Official | the owner of the protected information |
| compliance dossier | — | `XXX-fips-compliance/`, regenerated with every `XXX.md` (`fips-sl` §10) |

## 0. Artifacts (all in the project root, next to `XXX/`, never inside it)

| Path | Content |
|---|---|
| `XXX/` | the crate under study — **read-only**, for builds too |
| `XXX-analysis-rmf-report.md` | the code-blind risk study (per the driver table) |
| `XXX-creusot/` | the overlay: a Cargo workspace of its own that depends on `creusot-std`; one member crate per modelled area; `failing/` (outside the workspace) holds the expected-failing models that witness findings |
| `XXX-creusot/time-loop.state` | the campaign state (§2) |
| `XXX-creusot/verdicts.tsv` | the verdict ledger, the single source of truth (§5) |
| `XXX-creusot/trusted-base.md` | every `#[trusted]` item, every transcription assumption, every abstraction, each REDUCIBLE or IRREDUCIBLE-with-reason |
| `XXX-analysis-found-issues.md` | the finding ledger, in the format of `config/skills/sl-monitoring-sl/references/found-issues-format.md` |
| `XXX-analysis-monitor-feedback-NN.md` | the scenario-keyed feedback to the risk study, on a verdict delta only |
| `XXX.md` | the report of the run (§6) |

When `XXX` is a path, the artifacts use a root-safe slug (`crates/foo` → `crates-foo`).

## 1. Bounds and invariants

- **L (ground truth):** `cargo creusot` verdicts (Why3 + the solvers) on the overlay; the
  faithfulness check (§5); a **running reproduction** of every finding on the unmodified code,
  built in a copy.
- **U (target):** the code-blind risk study's ranked items on the crate's untrusted-input surface,
  bounded by what Creusot can express (the moving frontier of L).
- **Invariants, inherited by every sub-agent (put them in its prompt):**
    - **`XXX/` is pristine — BUILD IN A COPY.** Never run `cargo`, a build script or any tool that
      writes inside `XXX/` (cargo rewrites `Cargo.lock`, and the SDK's global `[patch]` adds a
      `[[patch.unused]]` stanza). To build or run the real code: `cp -a XXX /tmp/XXX-build` and
      build there with `--target-dir` outside the project. After any build step,
      `git -C XXX status --short` must be empty.
    - No `#[trusted]`, `assume` or `#[ensures(false)]` in a shipped proof unless the item is an
      entry of `trusted-base.md`. A proof that relies on an unlisted trusted item is REJECTED.
    - Honest residuals: an item is PROVEN, a finding, a filed Creusot bug, or OUT OF REACH with a
      reason. "Hard" is not a status.
    - The Authorize step stays **PENDING**: the human signs (driver table), the loop never does.

## 2. State — `XXX-creusot/time-loop.state`

**Pinned lines** (`key=value`, one per line, epoch seconds from `date +%s`; tests and resumes parse
them, so never reword them):

- `start=<epoch>` and `deadline=<epoch>` once, written on the first invocation and never changed,
  except that `--continue[=<token>]` appends `continue=<epoch>`, `continue-token=<token>` and then
  a new `deadline=<epoch>` (`bin/time-loop-watchdog.py continue`: one budget per token, a no-op
  for a token the campaign already used), and the **last** `deadline=` line is the deadline; a
  person's re-run after the deadline appends the same lines with the token `after-<D>`, `<D>` the
  passed deadline; no `start=`, `continue=` or `deadline=` line is ever rewritten or removed;
- then **`wake=<epoch>` appended as the first action of every wake**, never rewritten or removed;
- **`terminus=<epoch>` appended once, when the true terminus is reached** (step 6, after Gate T
  passes, before the final report), never at a pause, once per budget (a `terminus=` line before
  the last `deadline=` line is void);
- `scope=<subdir>` when `--dir` is given (on a fresh launch too: with no campaign yet, `--dir`
  starts a new one as a launch without it would, over the whole crate, and the scope applies from
  the first cycle on);
- and each cycle's log entry starts `cycle <n>: ` (a space before the number).

Take every time from `date -u` or `date +%s`, never from your own estimate. Free text goes on
other lines.

**A re-run keeps the original deadline:** if the state file exists, the invocation reuses the
stored start and deadline and ignores its own `N` while that deadline (the last `deadline=` line)
has not passed. **After the deadline, a re-run typed by a person continues the campaign:**
`/time-loop XXX N` without `--wake` or `--fresh` runs `python3 -B bin/time-loop-watchdog.py continue
XXX-creusot/time-loop.state N --token after-<D>` (`<D>` the epoch of the passed deadline) and goes
on from the last checkpoint; the ledger, the proofs and every artifact are kept, nothing is redone.
**A heartbeat wake never gives a budget:** its prompt carries `--wake` (§7), and a wake past the
deadline writes the report (§6) if it was not written for this deadline, removes the heartbeat and
stops. `--continue` gives the same campaign a new budget at any time (append `continue=<epoch>`,
then `deadline=<epoch + N·3600>`); only `--fresh` writes a new `start` and `deadline` (append a
`fresh=<epoch>` line first; never delete the old log).

## 3. First cycle — the risk study and the overlay

1. **Code-blind risk study.** If the driver's report does not exist, spawn a **fresh sub-agent
   that never sees `XXX/`** (give it the crate's name, its public documentation URL and its role,
   never a path into the source) to write it with the driver's skill. It must pass the driver's
   linter (`bin/rmf-lint.sh XXX-analysis-rmf-report.md`). Only then may anything read the code.
2. **Overlay.** If `creusot-launch` is installed (`config/skills/creusot-launch/`), run it on `XXX`.
   Otherwise create `XXX-creusot/` as a Cargo workspace of its own whose members depend on
   `creusot-std` (`config/skills/creusot/references/install.md`), and check the toolchain once
   (`cargo creusot version`, `cargo creusot config`). Each member models one area: the crate's
   functions transcribed verbatim (or as close as Creusot allows; every deviation goes in
   `trusted-base.md`), with their contracts. When `prover_set` in `config/auto-wp.json` is
   `no-alt-ergo`, remove Alt-Ergo from every `why3find.json` the overlay gets, before the first
   proof (`config/skills/creusot/SKILL.md`, "The project's prover set").
3. **Baseline build in a copy:** `cp -a XXX /tmp/XXX-build && cargo build` there. Record whether
   the crate builds as shipped (a missing system library is an apt package for
   `.workshop/autowp-packages/hooks/setup-base`; with sudo in the container, install it and record
   it in the report).
4. **Schedule:** the `creusot-monitoring` Phase-0 audit ranks the files by exposure to untrusted
   input, refined by the risk study's levels, leaf files first within a level.

## 4. The cycle (resumable, idempotent, deadline-aware)

Each wake, in this order:

0. **Reconcile.** Append `wake=<epoch>`. If `now > deadline`: on a wake (`--wake`) → step 6, then
   stop; on a person's re-run → the new budget of §2, then go on. Check the heartbeat is live
   (§7) and re-arm it if not. `cargo creusot` on the overlay must still print `Proved` for every
   item the ledger calls VERIFIED; a regression is the first thread of this cycle.
1. **Triage (Gate A).** Classify every open item:
    - **Class A — a Creusot / Why3 / solver limit** on an expressible goal (an unsupported feature:
      `fn` pointers, some closures, trait objects; solver incompleteness). **Skip**, unless the
      toolchain improved since it was tried. A class-A claim needs: the failing goal named (not
      "timeout"), a minimal reproduction that still fails, and a disjoint check (another solver, a
      split goal, a manual Why3 session). Without them it is **class C**. A genuine Creusot bug
      with a reproducer goes to `config/skills/creusot-monitoring/bugs-to-report/`.
    - **Class B — crypto, entropy, side channels, supply chain.** Residual by design. **Skip.**
    - **OUT OF REACH — system state.** FFI, `unsafe` over raw memory, PAM, `exec`, terminals,
      signals, file-system races, the libc. **Recorded, never modelled with trusted axioms.** Its
      *pure* parts are not out of reach: an index computation, a parser of a `/proc` line, a
      permission predicate are extracted and proved (they are class C).
    - **Class C — unfinished contract work:** a missing `#[requires]`, a loop `#[invariant]` or
      `#[variant]`, a callee `#[ensures]`, a model of a std type. **The only class budget is spent
      on.**
    - **Value order, all by default within the budget — never stop to ask between tiers:**
        1. finding-bearing class C, by risk rank on the untrusted-input surface;
        2. absence of panics, overflows and out-of-bounds accesses on every remaining in-scope
           function;
        3. stronger, functional properties (the reference model, if the crate ships one) on the
           items already proved;
        4. reducing the trusted base: every REDUCIBLE entry of `trusted-base.md` proved away.
2. **Drive one thread per verifier, as a sub-agent.** The coordinator **never verifies inline**:
   writing a model, running `cargo creusot` or a reproduction is done only inside a spawned
   sub-agent (`creusot-monitoring` / `creusot-sl` for that file), and the coordinator records only
   its delivered report, never a mid-run artifact.
    - **TIME BOX — 45 minutes of wall clock per verifier** (state it in its prompt). At the box it
      stops and delivers: each finished item with its verdict, each unfinished one as `RESIDUE(C)`
      with its last `valid/total` goal count, the obstacle and the next lever. Re-queue the open
      part as a narrower thread. A verifier still running 15 minutes past its box is stopped
      (`TaskStop`) and its thread re-spawned narrower.
    - **PARALLEL** — never wait on one verifier while a disjoint file is nameable, but count
      PROCESSES, not agents: one agent fans out to many cargo/creusot/why3/prover processes. The
      concurrent-agent cap is `min(nproc / 2, floor(RAM_GiB / 3))` (2 on a 6-core / 8 GiB box), and
      every agent works under the resource guard below (overloaded solvers time out: flaky
      verdicts, not residue).
    - **RESOURCE GUARD (R6)** and **CONTEXT HYGIENE** apply to every verifier and to the
      coordinator; both are set out in full after this list.
    - **BUILD IN A COPY** (§1) is in every verifier's prompt.
    - **A finding needs two witnesses:** an expected-failing model in `XXX-creusot/failing/<name>/`
      (the faithful model has exactly the unproved goal; the minimal fix makes it prove) **and**,
      wherever the code can run, a reproduction on the unmodified code (built in a copy, or the
      verbatim function in a small `main.rs`). A finding seen only by reading is labelled so.
3. **Monitor (`sl-monitoring-sl`).** Judge the delivered verdicts against U and L only:
   **PASS** (proved with no unlisted trusted item; a finding with its witnesses) · **CARVE-OUT** (a
   claim wider than its proof → narrow it) · **REJECT** (an unlisted `#[trusted]`/`assume`, a model
   that does not match the source, a class-A label without its evidence, a build inside `XXX/`) →
   discard and re-plan.
4. **Record.** Append to `verdicts.tsv` and, for a new finding, to `XXX-analysis-found-issues.md`
   a new `FI-<n>` section, a later verdict on it a History line of that section, and its Index row
   (`config/skills/sl-monitoring-sl/references/found-issues-format.md`: the trigger, the effect, the witnesses, the fix).
   The file starts with the status legend of that format, written once when the first finding
   creates the file: the one format of every driver, which `bin/found-issues-lint.sh` checks (a
   ledger born under the format with per-cycle sections and no `FI-<n>` section, or an `FI-<n>` and no
   Index, is a FAIL that blocks the commit, not a style warning; the
   positive results stay in `verdicts.tsv`, so the section statuses of the legend are unused here). Emit the next feedback
   file on a verdict delta only (scenario-keyed, no proof internals, so a re-run of the risk study
   stays code-blind).
5. **Checkpoint.** Rewrite `XXX.md` from the ledger (§6). **Gate ND:** the cumulative artifacts
   (`verdicts.tsv`, the finding ledger, `time-loop.state`, `trusted-base.md`) only grow — append or
   edit, never re-`Write` an existing one; `git diff --stat` must be net-additive, and
   `bin/found-issues-lint.sh XXX-analysis-found-issues.md --since HEAD` exits 0 before the commit
   (no `FI-<n>` dropped, renumbered or retitled; no file yet passes). Then **commit and
   push**: invoking `/time-loop` is the user's standing request to commit and push to `origin` at
   every cycle boundary — do it without asking (rebase before push; never stage `target/` or solver
   caches; `XXX/` is a separate repository and is never staged). **With no remote**
   (`git remote get-url origin` fails) the local commit is the checkpoint and the push is skipped:
   append `push=none (no remote)` once to `time-loop.state`, name it in the report, never add a
   remote and never retry the push each cycle. A push that fails with `origin` set is an error to
   report and fix, never `push=none`. Append the `cycle <n>: ` line.
   Arm the next wake as the **last** action (§7).
6. **Terminus or pause.** If every in-scope function is PROVEN, a VIOLATION reported or a Creusot
   bug filed, every OUT OF REACH item is recorded with its reason, and Gate T passes (§6), append
   `terminus=<epoch>` (once), write the final report and stop the heartbeat. Otherwise, at the deadline, this is a **pause**: write
   the interim report and remove every heartbeat (§7); a later `/time-loop XXX N` typed by a
   person gives the campaign a new budget and resumes from the checkpoint. **Never** "converged,
   the next budget should target …": if you can name the next target, drive it.

### When a cycle finds nothing new

**No no-op cycle.** While the deadline is ahead, a cycle that finds nothing new on the current
thread is not a pause: it must start the first of these that applies, in order —

1. an unproved function in an in-scope file;
2. a **mutation check** for a proof that lacks one (break the code or drop a `#[requires]`, and the
   proof must fail — otherwise the contract is vacuous);
3. a finding not yet witnessed by a failing model in `XXX-creusot/failing/` or by a reproduction;
4. the next file by exposure, including the pure-logic parts of files first classed OUT OF REACH;
5. a stronger, functional property for an item already proved;
6. a REDUCIBLE entry of `trusted-base.md`.

Logging "nothing new" and re-arming is a loop-behaviour bug.

### Resource guard (R6)

**RESOURCE GUARD (R6 — mandatory; added after a 2026-11-15 OOM crash on the C side that killed
the coordinator and every agent — a self-referential shared wrapper fork bomb on top of uncapped
parallelism).** Prose limits did not prevent it, so the guard is MECHANICAL and applies here too:

- **`bin/heavy <cmd>`** — every heavy job (cargo build, `creusot`, `why3`, the SMT provers) runs
  through it: a slot pool shared by ALL agents (`HEAVY_SLOTS`, default `nproc / 2` — 3 on a
  6-core box — flock), `ulimit -v` per process (`mem_kb` of `config/heavy.conf`,
  the person's file, default 1.5 GiB; `HEAVY_MEM_KB` only lowers it),
  `oom_score_adj=1000` (the kernel kills a prover, never the session), its own process group
  killed on exit (no orphan solvers), its own systemd scope (`OOMPolicy=continue`, `MemoryMax`,
  `HEAVY_JOB_MEM_KB`) so an OOM kill of a prover never stops the coordinator's unit, and a
  nesting-depth guard that refuses wrapper recursion.
  The creusot/cargo driver execs through it, so agents inherit it without remembering it.
- **`bin/mem-watchdog start XXX-creusot/watchdog.log`** — the last line of defence: below 1 GiB
  `MemAvailable`, at 10 % memory pressure (PSI `full avg10`) or above 1 500 tasks it kills the
  heaviest `bin/heavy` job group and logs it (`bin/mem-watchdog probe`: reading only). It
  only ever targets `bin/heavy` jobs, complementary to the session heartbeat
  (`time-loop-watchdog.py`) — run both.
- **Coordinator duties:** at activation AND at the start of every cycle run `bin/mem-watchdog
  status` (re-`start` it after a reboot), read the tail of `watchdog.log`, treat any KILLED line
  as an incident, and never record a verdict from a killed run. Never let an agent overwrite a
  SHARED tool (any driver script, `bin/*`); a variant gets its own name in its own directory.
  Calling `creusot`/`why3`/a prover directly, not through `bin/heavy`, is a loop-behaviour bug.

### Context hygiene

**CONTEXT HYGIENE (the parent's context is the scarcest resource).** 85 % of the visible stream
is bash I/O, and ledger/state queries are its single biggest source (measured 2026-11-24 on the
C side: 158k characters in one session; single `notes` fields reach 4 853 characters).

- **Query the ledger with `bin/ledger`, never with `cat` / `grep -n` / `awk` on
  `verdicts.tsv`.** It selects rows by unit, function or status, prints only the columns asked
  for, clips every field (default 200 chars), caps rows (default 40) and prints a count of what
  it omitted. It finds `XXX-creusot/verdicts.tsv` by itself, is read-only and never writes the
  ledger. Examples: `bin/ledger -s RESIDUE -n 20` ·
  `bin/ledger -u parser -c unit,verdict,notes -w 80` · `bin/ledger -f parse -c all` ·
  `bin/ledger --count -s VERIFIED` · `bin/ledger --help`.
- **Tool output is capped at 300 lines / 12 KiB** (`tool_output` in
  `/home/workshop/.config/opencode/opencode.json` under `--local-inference`). Output past the
  cap is spilled to a file whose ABSOLUTE path is
  **`/home/workshop/.local/share/opencode/tool-output/tool_<id>`** — read it with that absolute
  path, never a guessed relative one (three reads failed that way on 2026-11-24). Cheaper than
  reading the spill file is re-running the command with a narrower filter.
- **Gate a subagent delivery with `bin/check-delivery <cycle>`** before reading anything it
  claims: one line, read-only, checks that the report exists, the logs are non-empty and the
  report was committed under a subject naming the cycle (on the C side c191 reported DELIVERED
  with none of the three, and establishing that cost ~540 log lines). **Commit the thread's
  report under the cycle's id (`c<n>: ...`) before the gate**: an uncommitted report reads
  NOT-DELIVERED, alone or beside others. The coordinator makes that commit, staging the unit's
  report and logs only. It is not the checkpoint: no push, and the checkpoint's gates still run
  at the cycle boundary as before. A subject names the cycle through the token `c<n>` anywhere in
  it (`[c3] ...`, `rmf: c3 proved`) or `cycle <n>`; a range or a list names only the ids written
  in it (`c12-c14` is not c13). When several reports are headed with the cycle
  (parallel threads), it checks every one, fail-closed: `c<n> NOT-DELIVERED k/m`, exit 1, names
  each report that is a stub, has no non-empty log or is in no commit naming the cycle. Gate one
  thread on its own with `bin/check-delivery <cycle> --dir <unit>` (its report must be headed
  with the cycle and committed, the same rule).

## 5. Oracles and the ledger

- **Proof:** `cargo creusot` in `XXX-creusot/` (`cargo creusot prove` for one member); `--no-cache`
  for the final re-check before the terminus.
- **Faithfulness:** each transcribed function names its source span (`file:line` and the crate's
  commit) in a comment; a model's code, with the Creusot attributes and ghost code removed, must
  match the source span up to the deviations listed in `trusted-base.md`. Until `creusot-launch`
  supplies a mechanical strip-and-diff script, the check is a sub-agent's side-by-side reading,
  recorded as such.
- **Reproduction:** the unmodified crate built in a copy, or the verbatim function in
  `XXX-creusot/failing/<name>/repro/main.rs`.
- **`verdicts.tsv` schema (pinned; tests read it by column name):** tab-separated, first line the
  header `unit	SA#	function	verdict	goals	notes`, one row per function (or per model item).
  `unit` is the overlay member and file; `verdict` is one of `VERIFIED` (every goal proved),
  `PARSE-BLOCKED` (Creusot cannot translate it), `RESIDUE(A)`, `RESIDUE(B)`, `RESIDUE(C)`;
  OUT OF REACH items are `RESIDUE(A)` with `out-of-reach:` at the start of `notes`; `goals` is
  `<valid>/<total>`, or empty when nothing ran; `SA#` names the risk study's assets the row
  covers, or `-`. **Under the `fips` driver that column is headed `VO#` instead**
  (`unit	VO#	function	verdict	goals	notes`) and names the verification obligations the row
  covers, or `-` (`fips-sl/references/crosswalk-format.md`). A fips campaign whose ledger was
  started with the `SA#` header renames that one header cell to `VO#`, once, in its own commit
  (the only rename allowed). Never rename a column otherwise or add a status word; put
  everything else in `notes`.

## 6. Report and done criteria

`XXX.md`, in the project root next to `XXX/`, is rewritten at the end of every cycle so it is
complete at any moment (`/time-loop sudo-rs 96` → `sudo-rs.md`); git history keeps the earlier
versions. Its counts come from `verdicts.tsv` and the finding ledger, never from memory. Under the
`fips` driver, each rewrite also regenerates the compliance dossier `XXX-fips-compliance/` in full
(`fips-sl` §10). Sections:

1. summary (deadline, status: final or interim, the numbers);
2. method and toolchain versions;
3. proved, by item, with what each proof assumes;
4. the trusted base and the abstractions;
5. findings, each with trigger, effect, witnesses (failing model, reproduction, or "by reading")
   and fix;
6. out of reach, with reasons;
7. control-effectiveness evidence: risk item → proofs and findings → verdict;
8. architecture findings;
9. tooling gaps and Creusot bugs (`getting-better/`, `bugs-to-report/`);
10. pending human items (the Authorize step, the review of learned skills);
11. coverage and what is left, in value order.

**Gate T (before the final report; all must hold, logged in `time-loop.state`):** every in-scope
file enumerated and each function in one of the terminal statuses; no `RESIDUE(C)` row; no
REDUCIBLE trusted-base entry; every proof re-checked with `--no-cache`; every finding with its
witnesses; `git -C XXX status --short` empty; the report regenerated from the ledger. Any
failure is the next thread, not a stop.

## 7. The heartbeat on each harness — primitives per harness

This mapping overrides Claude-specific tool names and delegation requirements elsewhere
in this skill. The risk study must still be code-blind under every harness.

The loop keeps itself alive; it never waits for a human to re-invoke it. Arm the next wake as the
cycle's **last** action (on Claude Code `ScheduleWakeup` ends the turn, so arming first would
yield before any work), keep an idle watchdog live, check both at the start of every cycle, and
stop by not re-arming.

### Claude Code

```javascript
ScheduleWakeup({
  delaySeconds: 120,
  prompt: "/time-loop XXX N --wake",   // the same invocation verbatim, minus `--continue`, plus `--wake`
  reason: "time-loop heartbeat: next cycle of the XXX Creusot campaign"
})
```

plus, on activation, a `CronCreate` restart-after-idle watchdog on an off-minute recurrence
(e.g. `6,16,26,36,46,56 * * * *`, prompt `/time-loop XXX N --wake`); check it with `CronList` at the
start of every cycle and re-arm it if absent (cron jobs are session-only and expire after 7
days). At the terminus or the deadline: `ScheduleWakeup({ stop: true })` and `CronDelete` of every
`CronList` job of this campaign, so that no wake re-invokes the loop after it (a leftover idle cron
did, long after one campaign's deadline). `--wake` marks a wake, which never gives a budget (§2).
Spawn with `Agent`/`Task`, read its delivered report, and stop background work with
`TaskStop`. Entry point: `/time-loop XXX N`.

### OpenCode

No in-session wakeup; the loop is resumable from `time-loop.state`, so the
heartbeat is an external watchdog owned by the skill, in tests and manual sessions alike:

```bash
opencode service set disabled true
python3 -B bin/time-loop-watchdog.py start XXX-creusot/time-loop.state DEADLINE_EPOCH \
    "Load the time-loop skill and run its next cycle for XXX (budget N hours) from XXX-creusot/time-loop.state (a heartbeat wake: --wake)"
```

Its prompt is a wake (`--wake`, §2): it never gives a budget. The worker ends at the last
`deadline=` line of the state file.

- The private server inherits the launcher's provider key.
- At the terminus or deadline create `.time-loop-watchdog.stop`; externally,
  `python3 -B bin/time-loop-watchdog.py stop` stops the live worker's process group including an
  active wake.
- `status` and `stop` find the live worker **of this directory**, not only by the recorded pid:
  after repeated restarts the pidfile can hold a dead pid while the worker still runs, and a
  second campaign (or a concurrent test shard) on the same host has a worker of its own. The
  match is by the `/proc` command line, scoped by the worker's working directory (by the command
  line alone when that directory is unreadable — a container worker seen from the host). `start`
  still uses the pidfile with process-start identity and locks it against duplicate watchdogs,
  removing the stop flag only for an unexpired deadline.
- **It fails loudly:** a wake that exits under `--min-runtime` (60 s), prints a session-fatal
  `Error:` line, or whose `build · <model>` banner is not `--expect-model` stops the re-firing,
  writes `.time-loop-watchdog.alert` and says so in `status` (55 h of one 96 h budget were lost
  to a watchdog that re-fired into a provider error and told nobody). The expected model is the
  one OpenCode's config gives the `build` agent (`agents.build.model` (or `agent.build.model`),
  else `model`; global, then `$OPENCODE_CONFIG`, then the project's `opencode.json` and
  `.opencode/opencode.json`; the later wins), else the local default; `start` prints which. A
  banner that drops the `provider/` segment still matches. Pass
  `--expect-model <model>` only to name a model the config does not, and **never** a model read
  in a banner; pass `--no-fail-fast` only to downgrade all three to warnings.
- Check state-file freshness too; re-arm only if dead.
- Entry point: `/time-loop XXX N`. Until verifier spawn/report read-back is verified, **run
  the verifier inline**, a known weakening of the delegation barrier. If no fresh isolated
  study actor can be created, require an independently prepared code-blind risk report before
  reading source. Stop tool processes by recorded PID, never by name.

### Copilot (supervised only)

Entry point: `/time-loop XXX N` typed in the CLI, which loads
this skill with the arguments in its brackets ("Invocation and arguments" above). Do not stop to
ask which harness mode to use: state once that the session has no self-firing heartbeat, then
start the campaign. No in-session wakeup or watchdog is verified (the unattended mode is gated
on the spike in the generator's `design/choose-harness.md`), so chain cycles within the turn
for as long as the session runs. At the end of every cycle, checkpoint and commit so that the
human can resume with the same `/time-loop XXX N`, which reuses the stored deadline (typed after
it, it gives the same campaign a new budget; every invocation here is a person's). Do not
assume Claude primitives exist. Delegation is unverified: **run the verifier inline**. If no
fresh isolated study actor can be created, require an independently prepared code-blind risk
report before reading source. Stop tool processes by their recorded PID, never by name.

### Google Antigravity CLI (`agy`)

`schedule` (`DurationSeconds` one-shot timer armed as the
cycle's last action, plus a recurring `CronExpression` idle watchdog checked via `manage_task`
`Action="list"` at the start of every cycle and re-armed if absent; both prompts are
`/time-loop XXX N --wake`). At the terminus or deadline,
cancel active schedules with `manage_task` (`Action="kill"`). Spawn the verifier with
`invoke_subagent`, read its delivered `send_message` report, and stop subagents with
`manage_subagents` (`Action="kill"` / `"kill_all"`). Entry point: `/time-loop XXX N` (expands
`.agents/skills/time-loop/SKILL.md`; see "Invocation and arguments" above). Short idle wakes
and subagent return were verified in the spike (`agy 1.5.31`); multi-hour compaction survival
is pending Level 3 campaign verification.

## Pairs with

`config/commands/time-loop.md` (the `/time-loop XXX N` entry point), `creusot-monitoring` (the base
loop), `creusot-sl` (one file), `creusot` (Pearlite), `creusot-launch` (onboarding, when installed),
`rmf-sl` / `fips-sl` (the code-blind risk study), `sl-monitoring-sl` (the pattern this instantiates).
