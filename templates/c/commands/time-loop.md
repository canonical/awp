---
description: Run the time-loop META squeeze — drive /rmf XXX XXX-analysis to maximize high-value verified coverage within an N-hour budget
argument-hint: <source-dir> <hours> [--dir=<subdir>] [--machdep=<name>] [--linux] [--full-tu] [--fresh] [--continue[=<token>]] [--wake] [--no-coq]
---

Run the **`time-loop`** meta squeeze loop: an `N`-hour, budget-disciplined campaign that drives the
existing `/rmf` loop to **maximize high-value verified coverage** of a target — not raw PROVED-cell
count. **Invoke the `time-loop` skill** (it holds the full design — residue triage, bounds, gates,
the deadline loop) and run it per that skill.

**The campaign driver.** Which base loop `/rmf` names depends on the project: the `driver` key of
`config/auto-wp.json` (what `auto-wp.py --driver` records) selects it, and every RMF-specific name
below is read through this table. Without a `driver` key, assume `rmf`.

| | `rmf` | `fips` | `cc` |
|---|---|---|---|
| base command | `/rmf` | `/fips` | `/cc` |
| report | `XXX-analysis-rmf-report.md` | `XXX-analysis-fips-report.md` | `XXX-analysis-cc7/READINESS.md`, then `XXX-analysis-cc7/ETR.md` |
| gaps | `XXX-analysis-rmf-gaps.md` | `XXX-analysis-fips-gaps.md` | `XXX-analysis-cc7/GAPS.tsv` and `gaps/` |
| feedback | `XXX-analysis-monitor-feedback-NN.md` | `XXX-analysis-fips-feedback-NN.md` | none: gap documents are the return path |
| linter | `bin/rmf-lint.sh` | `bin/fips-lint.sh` | `bin/cc-lint.sh XXX-analysis-cc7` |
| ranked item and scale | `RS#`, risk `High`/`Moderate`/`Low` | `VO#`, priority `P1`/`P2`/`P3` | the non-PASS rows of `.workunits.tsv`, in three tiers: closeable now, bounded engineering, fundamental |
| Plane W (WP) | Tier-1 untrusted-input `RS#` | `VO#` of class `zeroize`, `no-plain-ssp-out` | catalogue rows of kinds K1, K3, K4 |
| Plane H (macsl system properties) | Tier-3 authorization/integrity `RS#` | `VO#` of the six system-level classes of `fips-sl/references/area-properties.md` | catalogue rows of kind K2 |
| outside both planes | — | `approved-only` (a call-graph check, not a WP proof) | K5 (configuration), K6 (architecture), and every row of the evaluation whose plane is `DOC` or `EXEC` |
| terminus | Authorizing Official | the owner of the protected information, or the agency's responsible authority (Ann. 13) | none before the deadline; a human signs `SOFT-RESIDUAL.md` |

**Under `driver: cc`, read `skills/time-loop/references/cc-cycle.md` first; where it differs from this file, it wins.**

**Parse `$ARGUMENTS` (strip flags first):**
- Treat any `--`-prefixed token as a non-positional **flag**; strip them out BEFORE computing the
  positionals. Recognized flags are **forwarded verbatim to the underlying `/rmf`**: `--machdep=<name>`,
  `--linux`, `--full-tu`, `--fresh`/`--force`, `--no-coq`. (`--linux`/`--full-tu` select the Linux-kernel
  onboarding profile of `/rmf`; `--fresh` and `--no-coq` are `/rmf` run-modes.) **`--dir=<subdir>`,
  `--continue` and `--wake` are the exceptions — they are time-loop-level, NOT forwarded to `/rmf`** (see their bullets below).
- **`--continue[=<token>]`** gives the **existing** campaign a new budget of `N` hours on its own
  state: run `python3 -B bin/time-loop-watchdog.py continue XXX-analysis-acsl/time-loop.state N --token
  <token>` first, on every harness (`<token>` is the value after `--continue=`, or `first` for a bare
  `--continue`). It appends `continue=<now>`, `continue-token=<token>` and `deadline=<now + N·3600>`
  (the stored `start`, the log and every artifact are kept, and nothing is re-run), then the loop runs
  as usual. The deadline is the **last** `deadline=` line; a live watchdog reads it from the state
  file, so it needs no restart. **One budget per token**, whether that budget is running or spent:
  when any `continue-token=` line of the campaign (since its `start=`) holds the same token the command appends nothing
  (`continue: no-op …`), so a wake whose prompt still carries `--continue` can never extend the budget.
  **To give another budget**, before or after the current one ends, a person types a new token:
  `/time-loop XXX N --continue=<new word>` (a date will do: `--continue=2026-12-27`). **The
  heartbeat's prompt drops `--continue`:** every `ScheduleWakeup`, cron or watchdog prompt this
  campaign arms is `/time-loop XXX N --wake` with the other flags, never with `--continue`. Without a state
  file, or with only the legacy `START_EPOCH=`/`DEADLINE_EPOCH=` lines, there is no campaign to continue (the command exits 1): stop and report. It cannot be combined
  with `--fresh` (a new campaign): stop and report.
- **`--wake`** marks a heartbeat wake. Every prompt the campaign arms for itself carries it, and no
  person types it. A wake never gives a budget: one that finds the deadline passed writes the report
  if it was not written for this deadline, removes the heartbeat and stops. Without `--wake`, a
  `/time-loop XXX N` typed after the deadline continues the campaign (below).
- **`--machdep=<name>`** (value-bearing, e.g. `--machdep=gcc_x86_32`) **pins Frama-C's `-machdep`** for
  the whole campaign, overriding the value `frama-c-launch`'s prober would otherwise derive from the real
  build. Use it when the target's architecture differs from the x86_64 default — most often a **cross /
  embedded** target. Frama-C 34.0 has **no 32-bit bare-metal ARM machdep**; the ABI-faithful proxies are
  **`gcc_x86_32` for 32-bit ARM** (Cortex-M / Zephyr on `mps2_an385`: ILP32, same 4/4/4 int/long/ptr,
  little-endian) and **`macos_arm` for AArch64** (LP64). The name must be one Frama-C accepts
  (`frama-c -machdep help`): `avr_16 avr_8 gcc_x86_16 gcc_x86_32 gcc_x86_64 macos_arm msvc_x86_64 ppc_32
  x86_16 x86_32 x86_64`. It does **not** replace the real build — the `-I`/`-D`/force-includes still come
  from the target's actual compilation; `--machdep` only pins the width/alignment model WP reasons under.
- **`--dir=<subdir>`** (value-bearing) **scopes the campaign to a subdirectory** of `XXX`'s
  source — a scope filter, not a separate campaign. `XXX` still names the campaign (on an existing campaign its
  `XXX-analysis-rmf-report.md`, onboarding, build, and harness are **reused, not re-bootstrapped**; on a
  fresh launch they are made as usual, below); `--dir` only **narrows the
  time-loop's own working set** to the in-scope C under the **source-root-relative** path `XXX/<subdir>`.
  Concretely the loop restricts, to that subtree: the Phase-0 reconcile, the residue **triage**, the
  **coverage/enumeration ledger**, and the **terminus enumeration cross-check** (`{in-scope C functions
  under <subdir>} ∖ {covered} == ∅`). Use it to focus a campaign on one attack surface — most usefully a
  subsystem the code-blind RMF report named only **generically by role** (so the specific files were never
  enumerated). A C file under `<subdir>` that the report never named is therefore **an in-scope class-C
  scope-gap to DRIVE** (Plane-W memory-safety + any Plane-H gate found by the privilege-op enumeration),
  not out-of-scope. **Verify the resolved dir exists** (`ls -d XXX/<subdir>`, or the campaign's real source
  root + `<subdir>`) before launching; if absent, stop and report. The scope is persisted in
  `time-loop.state` so re-invocations stay focused. It is **NOT** forwarded to `/rmf` (onboarding still
  covers the whole build; the filter acts on which units the loop's cycles target). **On a fresh
  launch** (no `XXX-analysis-acsl/time-loop.state` yet), `--dir` does not need an existing campaign:
  the run starts a new one as without it (new `start=` and `deadline=`; the base command's bootstrap,
  onboarding and code-blind study run over the whole of `XXX`, as `--dir` is not forwarded), and from
  the first cycle on the loop works on `XXX/<subdir>` only, the scope persisted as above.
- `XXX` = the **first** positional token — **the exact name of an existing source directory at repo
  root** (or, under `--linux`, the kernel source subdir, e.g. `linux/linux-7.1.1/security/apparmor`).
  **Before launching, verify it exists** (`ls -d XXX`); if not, **stop and report** rather than
  proceeding on a mis-parsed path. Use the directory name exactly (e.g. `openssl-3.5.5`, hyphen — not
  a normalized/underscored variant); the `/rmf` `DIR` must match the real directory.
- `N` = the **second** positional token — a **positive number of hours** (the wall-clock budget).
  If `$ARGUMENTS` lacks either positional, **stop and ask** for the missing one.
- The base campaign driven each cycle is `/rmf XXX XXX-analysis <forwarded-flags>` (its `PREFIX` =
  `XXX-analysis`, root-safe slug if `XXX` is nested). Under `--linux`, the two positionals are the
  kernel-src subdir + the analysis dir, per `/rmf`'s `--linux` profile (and `meta-penguin` is the
  worked instance) — forward them through unchanged.

**Examples:**
- `/time-loop openssl-3.5.5 6` ⇒ `time-loop` with `XXX=openssl-3.5.5`, `N=6` → drives
  `/rmf openssl-3.5.5 openssl-analysis` continue-converge cycles for 6 hours.
- `/time-loop BearSSL 2 --fresh` ⇒ `XXX=BearSSL`, `N=2`, forwarding `--fresh` to `/rmf`.
- `/time-loop BearSSL 24 --continue` (then, for another budget later, `--continue=2026-12-27`) ⇒ the **existing** `BearSSL` campaign, past or before its deadline,
  gets 24 more hours from now on its own state; nothing is forwarded to `/rmf`.
- `/time-loop BearSSL 96`, typed after the deadline of the existing `BearSSL` campaign ⇒ the same campaign
  gets 96 more hours from now and goes on from its last checkpoint (`--continue=after-<D>`).
- `/time-loop linux/linux-7.1.1/kernel/bpf 6 --linux --full-tu` ⇒ the Linux profile (cf. `meta-penguin`).
- `/time-loop zephyr 8 --machdep=gcc_x86_32` ⇒ `XXX=zephyr`, `N=8`, pinning the 32-bit-ARM ABI proxy for
  a Cortex-M Zephyr build (forwarded to `/rmf` → `frama-c-launch`).
- `/time-loop zephyr 3 --dir=subsys/dfu/boot --machdep=gcc_x86_32` ⇒ the **existing** `zephyr` campaign,
  3-hour budget, but the loop **focuses only on `zephyr/subsys/dfu/boot/`** (e.g. the MCUboot DFU shim
  `mcuboot.c` — an RS7-class flash-parse the code-blind report named only generically). Reuses the zephyr
  onboarding/build/harness; the `--machdep` still pins the Cortex-M ABI.
- `/time-loop openssl 48 --dir=ssl`, with no `openssl` campaign yet ⇒ a **new** campaign with a 48-hour
  budget: the base command's study and onboarding cover `openssl`, and every cycle targets
  `openssl/ssl/` only.

**What the run does (per the `time-loop` skill — do not re-derive it here):**
- `deadline = start + N hours`, state in `XXX-analysis-acsl/time-loop.state`. **A re-run keeps the
  original deadline:** the first invocation fixes start and deadline; a later `/time-loop XXX N` on the
  same campaign (after a stop, a crash or a reboot) reuses the stored start and deadline and ignores its
  `N` while that deadline (the last `deadline=` line) has not passed. **After the deadline, a re-run
  typed by a person continues the campaign:** it runs `python3 -B bin/time-loop-watchdog.py continue
  XXX-analysis-acsl/time-loop.state N --token after-<D>` (`<D>` the epoch of the passed deadline), which
  appends `continue=<now>` and a new `deadline=<now + N·3600>`, and goes on from the last checkpoint;
  nothing is redone. A heartbeat wake (`--wake`) past the deadline emits the report if not yet done,
  removes the heartbeat and stops: only a person gives a new budget. `--continue` gives one at any time;
  `--fresh` starts a new campaign. Resumable, idempotent, deadline-aware; scheduled via the harness heartbeat (Claude Code: `/loop` / `ScheduleWakeup`; OpenCode: the external `opencode run` watchdog — the time-loop skill, "Primitives on each harness" and `references/harness-primitives.md`) (per-cycle checkpoint + a restart-after-idle watchdog every ~8–12 min),
  reserving the last ~15–20 min for the terminus report.
- **Each cycle:** TRIAGE the residue ledger into class **A** (tool / `U`-ceiling — SKIP, retry only if
  the toolchain was enriched), class **B** (BLOCKED crypto/entropy — SKIP), class **C**
  (unfinished-contract — a refutation probe flips it — the ONLY class spent on); pick the highest-value
  class-C thread by RMF risk on the untrusted-input attack surface; drive ONE targeted `/rmf`
  continue-converge cycle **as a sub-agent**; monitor its claims (PASS/CARVE-OUT/REJECT) against U/L;
  emit the next `XXX-analysis-monitor-feedback-NN.md` on a verdict delta; **commit + push a
  crash-safe checkpoint** (the push only when the repository has a remote).
- **Stop** only on: the true terminus (every in-scope goal PROVEN, VIOLATION reported, or BUG IN
  FRAMA-C filed, and Gate T passes) — emit the final report to `XXX.md`; or the deadline / budget
  exhausted — a **pause**, not a finish: emit the interim report to `XXX.md` and resume from the
  checkpoint on the next invocation. Running out of class-C work is not a stop: drive the remaining
  class-A goals to PROVEN or to a filed Frama-C bug. **Never** burn remaining hours re-grinding the same
  class A/B items without a new lever. The report (triage verdict, units WITNESSED, attack-surface
  coverage gained, residue ledger by class) goes to `XXX.md` in the project root, next to `XXX/` (root-safe
  slug when `XXX` is a path: `zephyr/kernel` → `zephyr-kernel.md`), never inside the source tree; each new
  report replaces the previous one.
- **Inherited invariants:** pure WP, **NO EVA** (TCB-minimization); admit-free audited Coq; `XXX/`
  kept pristine (faithfulness baseline); honest residuals; **R5/Authorize PENDING — the human AO
  signs, the loop never does.**

Activating an N-hour autonomous campaign is a deliberate, resource-significant step: confirm `XXX`
exists and `N` is set, then arrange the schedule and run the `time-loop` skill's cycle.
