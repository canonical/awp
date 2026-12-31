# §7 stabilizers (full text)

Load when a cycle is about to record a verdict, pick a target, stop, or end a turn, and the
one-line index in SKILL.md §7 is not enough. The turn-end stabilizers (CHAIN-WITHIN-TURN,
the CONTINUE rule, "THE SESSION IS LONG") and the Gate R / Gate ND short forms stay in SKILL.md.
Section numbers (§0–§8) refer to `../SKILL.md`. The text below was moved verbatim from SKILL.md §7.

- **Anti-relabel (load-bearing):** every residue is class-tagged + evidence-bearing — class-C carries
  a passing refutation probe, class-A carries an attempted-and-failed lever/lemma; an un-probed
  exemption or a class-C-parked-as-class-A is a REJECT. *A principle satisfiable by relabeling is not
  enforced.*
- **No soft residue / no stop-and-propose (the terminus discipline):** the loop keeps driving until every
  in-scope goal is PROVEN, a reported VIOLATION, or a filed BUG IN FRAMA-C (§6). It NEVER stops at a
  "diminishing-returns" / "converged with carried residue" state, and it NEVER reports "done, here are the
  next targets" — if a next target is nameable, it is driven this cycle. Budget is still ordered (findings
  first, then the rest of the un-PROVEN surface), but "low marginal value" is never a licence to leave a
  goal un-PROVEN-and-un-filed: park it only by PROVING it or FILING the Frama-C bug. Re-grinding a claim
  that keeps timing out is fine ONLY as the escalation ladder toward status 3 (name the obstacle → minimal
  reproducer → `no_ceiling_gate.py` → file) — spinning without advancing that ladder is the budget-burn to
  avoid.
- **SELF-PERPETUATION — THE LOOP ARMS ITS OWN HEARTBEAT; IT NEVER WAITS TO BE POKED (the 6-hour-idle
  relapse, 2026-08-01).** CHAIN-WITHIN-TURN keeps the loop moving *while a turn is live*; but a turn
  eventually ENDS (compaction, context-limit, a completed cycle, a genuine pause). If nothing is scheduled
  to RE-INVOKE the loop when the REPL goes idle, it sits DEAD until a human happens to re-engage — the
  autonomous campaign silently degrades into "advances one step per human poke." **The fix is a self-armed
  heartbeat (Invocation §): `CronCreate` a recurring re-invocation (fires only while idle = restarts the
  chain at the turn-END), VERIFIED live via `CronList` at the start of every cycle and re-armed if absent
  (cron is session-only + 7-day-expiring).** Concrete tripwire: sensing "the turn is about to end" WITHOUT
  a confirmed-live heartbeat this turn IS the relapse — `CronList`/arm before yielding. A live heartbeat is
  what makes the word "autonomous" true; relying on the human's next `/time-loop` or "continue" is the
  failure this abolishes. (Distinct from stop-and-propose, which is a *phrasing* relapse at the turn-end;
  this is a *mechanism* relapse — even a perfectly-phrased "the loop carries forward" is a silent death if
  no wakeup is armed to carry it.)
- **VERDICTS COME FROM DELIVERED REPORTS OR OWN RE-RUNS, NEVER MID-RUN ARTIFACTS (verdict-provenance;
  coherent-and-wrong j; Gate T item 6).** A CLOSED/PROVEN/CEILING verdict is recorded ONLY from (1) a verifier
  sub-agent's **DELIVERED final report**, or (2) the coordinator's OWN independent **re-run** — NEVER inferred
  from a partial on-disk artifact (an overlay/session file) while its verifier is still running. Front-running a
  live run off disk residue is a **monitor-discipline break**: the observed relapse booked a class-C goal CLOSED
  off the overlay file, and the delivered report REFUTED it (the added contract closed ZERO goals). The monitor
  judges DELIVERED verdicts, it does not front-run them from disk. Gate T item 6 is the mechanical enforcement
  before any stop.
- **PRE-STOP GATE-T (mechanical terminus enforcement; §3).** Prose anti-premature-terminus (Gate S, §6, the
  stabilizers above) proved insufficient — one campaign hit THREE premature-halt near-misses. **No
  `ScheduleWakeup({ stop: true })` for a self-declared terminus until all six Gate-T items log PASS in
  `time-loop.state`:** enumeration-complete (incl. encode-side + "trivial" files) · no bare class-C / no
  CEILING-PENDING · no REDUCIBLE TCB entry · `formal-tests.tsv` exists + every Tier-1 entry harnessed-or-OUT ·
  Gate-R reconciled · every verdict traces to a delivered report or own re-run. A stop that skipped Gate-T IS
  the premature-terminus bug.
- **Value order (drive, don't menu):** findings first (a VIOLATION outranks a rigor PROVEN), then the
  remaining un-PROVEN goals by RMF risk, then diagnose-and-file the true-but-unprovable ones as Frama-C
  bugs. This is an ordering over what to DRIVE, never a menu handed to the user.
- **No EVA / pure WP / minimal TCB**; **admit-free audited Coq**; **faithfulness gate**; **monotone
  coverage**; **code-blind barrier** (rmf-sl fresh sub-agent); **emergent-obligation awareness** (the
  verifier's move-set includes cross-callee invariants threaded `requires`→`ensures` leaf-first, not
  only local fixes); **crash-safe per-cycle checkpoint** (commit+push, rebase-before-push); **three-status
  terminus** (every goal PROVEN / VIOLATION-reported / FRAMA-C-bug-filed — no soft residue); **human-AO
  terminus** (R5 PENDING).
- **Dedup blind-spot #4 — SCOUTING with an AREA-filtered grep misses OLD bare-name-format rows.** When
  picking the next target, enumerating an area's already-witnessed leaves via `awk '$(1) ~ /area/'` (col1
  contains the area path) SILENTLY MISSES ledger rows whose col1 is a **bare function name with no area
  prefix** (early-campaign format, e.g. `cap_inode_setxattr<TAB>VERIFIED<TAB>...`). A mature ledger mixes
  `area/file.c fn`, `area/file.c::fn`, AND bare-`fn` rows. So an area-scan can report a function "fresh"
  when it is already VERIFIED under a bare-name row — and you waste a spawn on a duplicate (the verifier's
  mandatory first-step hardened dedup catches it and ABORTS, but that is a burned cycle). **RULE: before
  spawning, run the hardened per-function dedup on the CHOSEN candidate itself —
  `awk -F'\t' -v fn=FN '$(1) ~ ("\\<" fn "\\>"){print NR": ["$(2)"] "$(1)}' verdicts.tsv` (word-boundary match,
  format-agnostic) — and require it to print NOTHING. The area-scan is fine for BROWSING candidates; it is
  NOT sufficient to certify freshness. Companion to blind-spots #1 (header-comment `FN (` false-match),
  #2 (unit-filename ≠ function), #3 (VIOLATION/FI/CLASS-A rows invisible to a keyed awk).**

## From Invocation / activation — the self-perpetuation gate

**SELF-PERPETUATION IS MANDATORY AND GATED — the loop keeps ITSELF alive; it NEVER waits for the human to
re-invoke it (the 6-hour-idle relapse, 2026-08-01).** The **FIRST action on activation** is to ARM a
self-re-invoking heartbeat — `CronCreate` a recurring re-invocation of this loop (or `ScheduleWakeup` in a
`/loop` session; on OpenCode, the external `opencode run --standalone` watchdog of "Primitives on each harness"
above) — and to **VERIFY it is live
(`CronList`) at the start of every cycle**, re-arming if absent. A turn that ENDS (checkpoint, compaction,
context-limit, or a completed cycle) while **no heartbeat job is armed** is a **SILENT DEATH**: the loop
sits idle until a human happens to re-engage — which is exactly the failure this gate abolishes.
**Concrete tripwire:** if you catch yourself finishing a cycle report — or sensing the turn/context is
about to end — WITHOUT having confirmed a live heartbeat this turn, that IS the relapse; run `CronList`
(or re-arm the `ScheduleWakeup`) and arm/re-arm BEFORE the turn ends. The heartbeat is the mechanism
that makes "autonomous N-hour campaign" true; without it the loop is merely "advances one step each time a
human pokes it." Activating an N-hour autonomous campaign is a deliberate, resource-significant step —
arrange the schedule explicitly AND keep it armed until the deadline, then let each wake run steps 0–6.
