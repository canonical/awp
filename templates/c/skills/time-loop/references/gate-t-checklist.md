# Gate T — the six items of the PRE-STOP TERMINUS CHECKLIST

Load every time before a true-terminus `ScheduleWakeup({ stop: true })` (Invocation reason (a)).
Run every item THIS cycle and log PASS with its command/evidence in `time-loop.state`.
Section numbers (§0–§8), Gate names and coherent-and-wrong letters refer to `../SKILL.md`; the §7
stabilizers are in `stabilizers.md`. The text below was moved verbatim from SKILL.md.

1. **ENUMERATION-COMPLETE — `{in-scope .c} ∖ {covered} == ∅`, re-run THIS cycle (never cached).** Every
   in-scope `.c` file — **INCLUDING the ENCODE / serialize / output-sizing side (not just decode/parse),
   macro-instantiation units, thin wrappers, and every "trivial-looking 4-line" file** — is either
   **covered-by-driven-verdict** or **OUT-OF-SCOPE-BY-ROLE with a written reason**. "Looks trivial" / "macro
   only" / "wrapper" is **NOT a coverage class** — a file is covered only by a verdict or an explicit
   justified out-of-scope declaration. (Observed near-miss: a "trivial 4-line macro" file instantiated the
   encode-side serializers — the RS10 flagged untrusted-output-sizing surface — and hid a CWE-787 heap-OOB
   VIOLATION.) §8's "coverage as a fraction of the high-value surface" ranks *effort*; it is **NOT a licence
   to leave an in-scope file un-classified.** Under `--dir`, intersect with the subtree (Invocation §).
2. **GOAL-STATUS-COMPLETE — no bare class-C, no CEILING-PENDING (§6 trichotomy).** Every open goal is
   EXACTLY one of: **PROVEN** · **VIOLATION-reported** (in found-issues.md) · **status-3 FILED** (with its
   ≤10-line non-proving twin + `no_ceiling_gate.py` PASS) · **OUT-OF-PLANE-routed** (named tool + AO, §4.1) ·
   **class-B BLOCKED** (RR#). A **bare class-C**, a **`CEILING-CLAIM (PENDING)`** (bundle-unattested class-A,
   §4.1), or any un-probed relabel is an OPEN goal ⇒ FAIL.
3. **GATE-S TCB-CLEAN — no REDUCIBLE trusted-base entry (§0 tier 2.5, §6).** Re-scan
   `…-analysis-acsl/trusted-base.md`: every entry is PROVEN-away or IRREDUCIBLE-with-reason. A reducible leaf
   / transcription-faithfulness assumption / un-onboarded real TU is class-C rigor-completion ⇒ FAIL
   (coherent-and-wrong i).
4. **TWO-ORACLE — discharge-complete ≠ alarm-complete (§1 two-oracle squeeze).** `…-kit/formal-tests.tsv`
   **EXISTS**, and **every in-scope Tier-1 untrusted-input entry** is Oracle-B-harnessed (a
   `Frama_C_make_unknown` nondet harness over the deployment envelope, satisfying the EVIDENCE-GATE
   `count == direct -wp-fct`, §1) **or** OUT-OF-SCOPE-declared. An entry with only an Oracle-A per-contract
   pass and NO nondet harness is a class-C completeness row ⇒ FAIL. (Observed near-miss: terminus declared on
   an Oracle-A all-green with **no `formal-tests.tsv` at all** — alarm-completeness never certified.)
5. **GATE-R RECONCILED (§4.5).** The interim/summary report was REGENERATED from `verdicts.tsv` this cycle;
   every asserted count `== grep -c` ledger count; `git diff` on the report is empty except this cycle's
   legitimate additions; ALL VIOLATIONS are consolidated into `…-found-issues.md`. A report that changes on
   regeneration ⇒ FAIL.
6. **VERDICT-PROVENANCE — every recorded verdict traces to a DELIVERED verifier report OR the coordinator's
   OWN re-run — NEVER a mid-run artifact (coherent-and-wrong j, §7 stabilizer).** No CLOSED/PROVEN/CEILING
   row may be recorded by inferring from a partial on-disk ARTIFACT (an overlay/session file a sub-agent is
   still writing) while its verifier is still running. (Observed near-miss: a class-C goal was recorded CLOSED
   off the overlay-file-on-disk *before* the verifier delivered — and the delivered report REFUTED it, the
   added contract closed ZERO goals.) A verdict whose provenance is a still-running verifier's disk snapshot
   ⇒ FAIL; re-record only from the delivered report or your own re-run.
