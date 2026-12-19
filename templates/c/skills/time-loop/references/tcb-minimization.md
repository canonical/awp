# TCB-minimization: REDUCIBLE vs IRREDUCIBLE trusted-base entries

Load when finding-bearing and rigor-only class-C work is exhausted, when classifying a trusted
callee, ghost model, shim or stub, and before assembling the kit's trusted-base appendix.
Section numbers (§0–§8), Gate names and coherent-and-wrong letters refer to `../SKILL.md`; the §7
stabilizers are in `stabilizers.md`. The text below was moved verbatim from SKILL.md.

## From §0 — value objective, tier 2.5

  - **TCB-minimization is load-bearing rigor-completion — the trusted base is SOFT and EXTENSIBLE, exactly
    like the Frama-C ceiling (§1).** A verification's TCB is every fact it *trusts instead of proves*: a
    callee interface `assigns`/`ensures` whose body is not verified; a Plane-H **establishing-oracle ghost
    model** (`sc_model_drop_complete` `ensures priv_dropped==1`) that MODELS a leaf primitive's effect; a
    frontend shim; a sound stub. **Each such element is either REDUCIBLE or IRREDUCIBLE, and that
    classification is probe-gated exactly like class-A-vs-C:**
    - **REDUCIBLE** = the trusted fact has an **in-scope body** that WP/macsl could verify (e.g.
      `sc_privs_drop` is snap-confine-private C; its ghost model can be REPLACED by proving the real body
      establishes the postcondition). A reducible element is **class-C rigor-completion — verify the body,
      moving the fact TRUSTED→PROVEN and shrinking the TCB.** Parking a reducible leaf as "trusted base" is
      the TCB analog of a class-C-relabeled-as-class-A (coherent-and-wrong i): a fixed-point declared where a
      lever exists. Writing the verification kit while a reducible leaf sits trusted is **premature terminus**.
    - **IRREDUCIBLE** = the trust is genuinely unavoidable *for this loop*: the foundational base (the
      prover, the compiler/ABI machdep, Frama-C's WP/cbits/why3 memory model + its libc ACSL specs), an
      **out-of-scope** body (Go, another declared-out-of-scope TU), or a true **external boundary** (a real
      libc/libcap syscall whose body is not source you verify). An irreducible element is a **declared,
      enumerated TCB entry** in the trusted-base appendix — not a residue, but *named*, so the reader sees
      exactly what is assumed. (A too-narrow `assigns` on an irreducible leaf is still a smuggled axiom —
      irreducible ≠ unchecked; it must be a faithful over-approximation.)
    **The terminus is NOT reached while a REDUCIBLE TCB element remains** (Gate S): the trusted-base ledger
    must show every entry is either PROVEN-away (body verified) or classified IRREDUCIBLE-with-reason. The
    kit's trusted-base appendix is the *irreducible* set only. **Prefer shrinking the TCB near the security
    core first** — a Plane-H establishing-oracle ghost for an authorization primitive (verify the real
    drop/gate body ⟹ the whole gate rests on proven code, not a model) outranks a peripheral logging stub.

## From §4 step 1 — the self-generating reduction sweep

   - **TCB-REDUCTION IS SELF-GENERATING — the loop asks itself "how to reduce the TCB?" EVERY cycle; the
     user must NEVER have to ask it.** Once finding-bearing and rigor-only class-C are exhausted, the loop's
     standing next-target generator is the trusted-base ledger itself: re-scan `…-analysis-acsl/trusted-base.md`
     (and every trusted callee `assigns`/`ensures`, every ghost model, every transcription-faithfulness
     assumption), pick the **highest-value REDUCIBLE entry security-core-first** (a leaf on the untrusted-input
     / authorization path before a peripheral one), and DRIVE its body-proof this cycle — moving it
     TRUSTED→PROVEN. A REDUCIBLE entry parked as "trusted base" is a nameable next target, so by Gate S its
     naming IS the trigger to drive it — the loop keeps sweeping reducible leaves until only IRREDUCIBLE ones
     remain. Enumerating the reduction levers and picking the most relevant is the loop's OWN job, done by
     default; a turn where the human had to ask "what's next / how to reduce the TCB" is a loop-behaviour bug.
     (Transcription-faithfulness — proofs run on `attacks/*.c` transcriptions rather than the pristine TU
     because of a `-nostdinc`/third-party-header wall — is itself a REDUCIBLE TCB element: the standing lever
     is to onboard the real TU via `frama-c-launch`, retiring the "transcription matches source" assumption.)

## From §6 — TCB-minimization as a closure condition

**TCB-minimization is a CLOSURE condition (§0 tier 2.5) — the trusted-base appendix ships the IRREDUCIBLE
set only.** Before terminus, `time-loop` enumerates the TCB (every trusted callee `assigns`/`ensures`, every
Plane-H establishing-oracle ghost model, every shim/stub) and tags each REDUCIBLE (in-scope C body →
verifiable) or IRREDUCIBLE (foundational base / out-of-scope body / real external syscall, with the reason).
**A REDUCIBLE entry BLOCKS the terminus** — it is class-C rigor-completion (verify the body, PROVEN-away),
not a trusted-base entry; assembling the kit with it still trusted is coherent-and-wrong (i). The kit's
`§trusted-base/deployment appendix` lists **only the IRREDUCIBLE entries**, each named with its
irreducibility reason (so the reader sees exactly what is assumed and *why it cannot be verified in this
scope*). Drive TCB-reduction security-core-first (a leaf under an authorization gate before a logging stub).
The trusted-base ledger (`…-analysis-acsl/trusted-base.md`) records, per entry: the trusted fact · REDUCIBLE
(→ the verifying-unit, then its PROVEN status) or IRREDUCIBLE(reason) · faithfulness of the `assigns`
(non-vacuity — a too-narrow assigns is a smuggled axiom even on an irreducible leaf).
