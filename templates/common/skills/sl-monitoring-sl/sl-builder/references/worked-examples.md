# SL Builder — worked examples

Two complete plans drafted with the `sl-builder` method. Use them as scaffolds:
when a request matches one, start from it and ask only what diverges (operating
procedure step 2 in `SKILL.md`). Section references below (§2 template, §9 SL-1.0
representation, §10 packaging) point into `SKILL.md`.

- **Worked example A** — a single SL validating C code with Frama-C/WP.
- **Worked example B** — a nested SL (a monitor of a monitor) coordinating
  contracts across compilation units, with Example A as its base loop.

## Worked example A — Frama-C C validation (single SL)

Request: *"Draft a plan to generate an SL validation of C code using Frama-C."*

**Deliverable:** C code proven to satisfy its requirement.
**Terrain:** A/B mix — the *requirement* is external (transcription) but the
**ACSL contracts** that make it checkable must be **authored upstream**
(authored authority), so author independence is load-bearing.
**Dominant coherent-and-wrong:** a **vacuously-true contract** — `ensures \true`,
an `assigns` clause so loose nothing is constrained, a postcondition implied by a
too-strong (unreachable) precondition. WP discharges, but the proved theorem is
not the property intended.

**Bounds**
- `U` = the requirement (plain English) **plus** a coding standard, made precise
  as ACSL contracts (requires/ensures/assigns/loop invariants).
- `L` = **Frama-C/WP proof-obligation discharge** — each VC discharges or it does
  not — **plus** test execution of the compiled code.

**Actors and disjoint (U,L) pairs**

| Actor | Builds | U (above) | L (below) | Forbidden move | Must NOT see |
|-------|--------|-----------|-----------|----------------|--------------|
| coordinator | approvals, sequencing, gate verdicts, the SL-1.0 `framac.sl.json` | the requirement + plan sections | gate output (WP logs, test logs) | edit C/ACSL; approve an unjudged plan | — |
| contract/spec author | the ACSL contracts from the requirement | the requirement + coding standard | expressibility: each clause dischargeable by *some* WP/test mechanism | propose or read the implementation | the C implementation |
| implementer | the C code satisfying the contracts | the ACSL contracts (strongest mandated claim) | WP discharge + standing test suite | weaken a contract/gate to land; touch acceptance properties | the acceptance/adversarial properties |
| exerciser/verifier | runs WP; authors adversarial properties from the spec only | the requirement's acceptance clauses + the documented surface | what actually discharges/proves when WP is run | read the implementation or any diff | the C implementation |
| probe (opt.) | minimal Frama-C experiments (does WP handle this construct?) | one design claim per probe | Frama-C's actual behaviour | implement a fix | — |

Disjointness (C1): the author holds the requirement (never the code); the
implementer holds the contracts (never the adversarial properties); the verifier
holds the spec + the runnable WP (never the code). No actor can relieve its own
constraint. Intersection = C that *both* discharges all VCs and meets adversarial
properties derived independently from the spec.

> **Encoding note (SL-1.0).** The optional `probe` and the `verifier` answer to
> genuinely distinct evidence bases — the verifier asks "does *this unit's spec*
> discharge when the prover runs?", the probe asks "how does the *tool itself*
> behave on a construct, independent of any unit." When you encode this cast as an
> SL-1.0 `*.sl.json`, give them **distinct source ids** (e.g. verifier →
> `req_spec`/`proof_log`/`acceptance_run`; probe → `tool_trace`/`construct_output`/
> `design_eval`). Reusing one id-set for both makes `sl_disjointness_check.py`
> false-trip a *shared-evidence* (C1) failure on a cast that is actually disjoint.
> (Cross-provider-judged ENCODING-ARTIFACT, not a doctrine defect, 2026-06-26.)

Catchability (C2): implementer's blind spot (writing C that games a weak
contract) is caught by the verifier's adversarial properties + the author's
clause coverage; the author's blind spot (a vacuous contract) is caught at
**Gate C** by the verifier (who proves the contract is non-trivial) and by the
adversarial properties that *should* fail against a vacuous spec.

**Gates**
- **Gate A (editorial):** coordinator approves the contract & plan — each
  requirement clause is typed and pre-bound to an ACSL obligation; the
  strongest-claim check; NOT-claims named. Amend/cut/sharpen, never rubber-stamp.
- **Gate B (machine):** all VCs **discharged** by WP; tests pass; **no axioms or
  `assumes`/`admit`/`lemma`-as-axiom smuggled in** to make a VC vanish; standing
  proof count (previously discharged VCs stay discharged — total additivity).
- **Gate C (coverage / no-blend / coherent-and-wrong):** every requirement clause
  maps to a *proven* contract clause, **and the proved theorem is the property
  intended** — i.e. guard against vacuous/trivial contracts: a non-vacuity check
  (the postcondition is reachable and constrains the output; the `assigns` set is
  tight; mutation of the implementation that violates the requirement is *caught*
  by some VC or adversarial property). Two planes — the *proof plane* (WP
  discharge) and the *test plane* (execution) — must never blend (a discharged VC
  never stands in for an untested runtime behaviour, and vice versa).

**Loop steps:** coordinator delegates a function/unit → contract author writes
ACSL @ DRAFT → Gate A → implementer writes C, runs WP locally → verifier runs WP
fresh + authors adversarial properties from the spec → Gate B → Gate C → DONE.
Divergence (a VC won't discharge, or a vacuity probe fires) → gap doc → re-plan.

**Executable oracle setup:** `frama-c -wp` over the unit; "a verdict" = the per-VC
discharge status; build the WP invocation + a determinism re-run convention as
the first item (pilot on the smallest function end-to-end before any sweep).

**Done:** **all proof obligations discharged** (no `Admitted`/axiom/`assumes`
shortcut), tests pass, Gate C coverage map complete, no vacuous contract.

**Stabilizers engaged:** guard against **vacuously-true contracts** (Gate C
non-vacuity check); **assigns/ensures gaming** (tight `assigns`; mutation check);
no smuggled axioms (Gate B); **strictness has a safe direction** (the C may be
stricter than the contract, never weaker); **author independence** (contract
author and verifier never see the code); **done is gate-defined**.

---

## Worked example B — Nested SL (a monitor of a monitor)

Request: *"Draft a plan to generate an SL validating a bunch of C files. This SL
monitors another SL validating C code with Frama-C. The top-level SL starts with
leaf functions and coordinates contracts between compilation units."*

This is **two levels**. Use the `sl-monitoring-sl` meta-pattern (a loop
monitoring a loop): the top SL squeezes the **base SL's soft outputs** (the
contracts it infers or strengthens) against the **global spec**, from a disjoint
evidence base.

### Level 0 — the base SL (per compilation unit)
Exactly Example A, instantiated **once per compilation unit (CU)**. Each base SL
validates one CU with Frama-C/WP; its deliverable is that CU's functions proven
against their ACSL contracts. Its `U` = that CU's local contracts + the
requirement; its `L` = WP discharge + unit tests.

### Level 1 — the top-level SL (cross-CU contract coordination)
- **Deliverable:** a coherent set of **interface contracts across compilation
  units** such that every caller/callee pair is consistent and the whole program
  meets the global spec.
- **Strategy — bottom-up:** process **leaf functions first** (functions calling
  nothing un-contracted), then their callers. Propagate each callee's proven
  **`ensures` as the caller's `assumes`/`requires`**; reconcile interface
  contracts where a caller's expectation and a callee's guarantee disagree.
- **Upper bound `U_top`:** the **global / interface specification** (the
  cross-CU requirement: what the whole program must guarantee at its module
  boundaries).
- **Lower bound `L_top`:** the **base SLs' machine verdicts** — WP discharge
  *across* units (a callee's `ensures` actually proves; the caller's assumed
  `requires` is actually established at the call site) — **plus integration /
  link tests** of the linked binary.
- **It monitors the base SL (`sl-monitoring-sl`):** the base SL's *soft outputs*
  are the contracts it **infers or strengthens** while proving a CU. Those are
  learned, one-signal artifacts — they can be **coherent-and-wrong**: a contract
  the base loop strengthened to make *its own* VCs discharge may over-constrain a
  callee in a way the *global* spec forbids, or weaken an interface the global
  spec relies on. The top SL squeezes each such contract between `U_top` (the
  global spec — the contract must not contradict it) and `L_top` (cross-unit WP
  discharge + integration tests — the differential comparator), **from an
  evidence base the base SL's actors do not hold**.

**Two-level actor map**

| Level | Actor | Builds | U | L | Must NOT see |
|-------|-------|--------|---|---|--------------|
| base (per CU) | base coordinator / contract author / implementer / verifier | per-CU proofs (Example A) | local contracts + requirement | per-CU WP discharge + unit tests | (Example A barriers) |
| top | top coordinator | the bottom-up schedule; cross-CU gate verdicts; the contract-reconciliation ledger; the top loop's SL-1.0 `*.sl.json` (each base loop owns its own) | global/interface spec | cross-unit WP verdicts + integration tests | the CU implementations |
| top | interface-spec author | the global interface contracts (what each boundary must guarantee) | the global requirement | expressibility across units | any CU implementation |
| top | **base-SL monitor** | per-contract verdicts on the base SLs' inferred/strengthened contracts | `U_top` (global spec the contract must not contradict) | `L_top` (cross-unit WP + integration tests, used as differential comparator) | the base SL's *rationale* for the contract; the CU code |

**The monitor's discipline (from `sl-monitoring-sl`):**
- It judges each inferred/strengthened contract **against `U_top` and `L_top`
  only** — never the base loop's account of *why* it inferred the contract, and
  it never edits the base SL's implementation. It emits a **verdict** (and a
  carve-out), never a silent fix.
- Verdicts: **PASS** (the contract agrees with the global spec, confirmed across
  units), **CARVE-OUT** (the contract over-reaches on some reachable cross-unit
  input → narrow it with an exception citing the global-spec clause it defers
  to), **REJECT/loud-fail** (the strengthened contract contradicts the global
  spec and cannot be reconciled → discard, gap doc, re-plan).
- Classify the contract by kind: a contract that **drops/ignores** a precondition
  the global spec needs is the high-risk *ignore-signal* kind → **trigger test**
  (perturb the dropped input across the link boundary; does a cross-unit VC or
  integration test move?) → carve-out. A contract that merely **follows** a
  callee guarantee the global spec sanctions is *defer-to-oracle* → **validity
  test** (does WP actually distinguish that case across units?) → usually PASS.

**How the top SL coordinates and audits the base SL**
1. Topo-sort the call graph; schedule **leaves first** (bottom-up).
2. For each function: run its **base SL** (Example A) to prove it against its
   contract. The base SL emits the proven `ensures` (and any contract it had to
   strengthen to discharge). The top coordinator **requests each base loop's
   `*.sl.json`** from its base coordinator and runs the **cross-loop
   source-of-truth check** (`U_top`/`L_top` bound sources disjoint from any
   base-internal/endogenous source; no conflicting shared ids) — so the two levels
   are verified-disjoint before any base output is trusted, not merely asserted.
3. **Propagate:** the top coordinator installs each proven callee `ensures` as
   the caller's `assumes`, and records the binding in the reconciliation ledger.
4. **Audit (monitor):** before accepting a *strengthened* contract, the base-SL
   monitor squeezes it against `U_top`/`L_top` — does it hold across *all*
   callers (cross-unit WP), and does it contradict the global spec? PASS /
   CARVE-OUT / REJECT.
5. **Reconcile interfaces:** where a caller's required precondition and a callee's
   guarantee disagree, the divergence is a gap doc against the interface spec, not
   a silent edit; the interface-spec author re-authors the boundary contract,
   re-running affected base SLs.
6. **Top Gate C:** every global-spec clause maps to a cross-unit-proven interface
   contract; **no plane blends** — a *base* SL's local WP verdict never stands in
   for the *cross-unit* obligation or the integration test, and an inferred
   contract never silently substitutes for the global spec.

**Why two levels are disjoint (the soundness argument):** the base SLs hold
"what discharges within this CU"; the top SL holds "what the global spec mandates
across CUs" + "what discharges/links across CUs." These are **disjoint evidence
bases** — so a contract the base loop strengthened for *local* convenience that is
*globally* wrong is exactly the coherent-and-wrong the monitor is positioned to
catch, and the carve-out (the cross-unit exception) can only come from the actor
holding `U_top` and `L_top`, never from the base loop that produced the contract.
**Nesting closes the base coordinators' hole — by disjoint authority, so it must
terminate.** The top SL squeezes the base coordinators (each now answers to an
authority it does not hold). The closure is by disjoint authority, not mechanical, so
it terminates: the *top* coordinator's editorial judgment is closed only when an
**external reviewer or a human** with true context-independence squeezes it. State
plainly who supplies that terminal check. A nested SL that claims its automation alone
*fully* verified the soft side of the system is making the coherent-and-wrong claim it
was built to catch.

**Done (top level):** every CU's base SL DONE; every interface contract proven
consistent across all callers (cross-unit WP discharged); integration/link tests
pass; the reconciliation ledger complete; every base-SL-inferred contract has a
monitor verdict (PASS or carved); no global-spec clause unmapped.
