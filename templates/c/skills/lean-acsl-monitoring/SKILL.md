---
name: lean-acsl-monitoring
description: >-
  The whole-code-base enforcement loop of the cleanroom (step 3), only in a project generated with
  `--driver cc`. It drives `lean-acsl-sl` over every translation unit of the scope, leaf first, so
  that Frama-C/WP proves the pristine C enforces the code-blind Lean model PREFIX-formal/. It is
  `frama-c-monitoring` with a two-lever delta: the mission and completeness reference are the Lean
  model, and Gate Φ (fidelity of the ACSL to the Lean) is a fifth per-unit gate. It keeps two
  ledgers beside verdicts.tsv in PREFIX-acsl/: catalogue.tsv (one row per targeted property) and
  tcb.tsv (the trusted base), receives the gap documents the CC evaluation addresses to it, and is
  DONE only when bin/cc-lint.sh --overlay, bin/cc-baseline-verify.sh and bin/framac-identity.sh all
  exit 0 and no open gap is addressed to it. Run by phase 3 of /cc and stage 1 of /time-loop.
---

# lean-acsl-monitoring — the code base against the Lean model

**Base.** This skill *is* `frama-c-monitoring` with the delta below. **Load and follow
`config/skills/frama-c-monitoring/SKILL.md` for all unchanged machinery**: the Phase-0
architectural audit, the file and dependency graph, leaf-first scheduling with ensures
propagation, unsupervised per-unit `framac-sl` runs (here `lean-acsl-sl`), the four base gates
(faithfulness, Gate B, non-vacuity, completeness), the prover-escalation soundness audit, the
routing of tooling gaps and bugs, pure WP with **no EVA**, and capitalization. The onboarding
(the real build, the preprocessing context, the overlay scaffold) is `frama-c-launch`'s.

`PREFIX` and `DIR` are those of the `/cc` command. The model `PREFIX-formal/`, the outline and the
architecture are read-only for this loop; `DIR/` stays pristine.

## Lever 1 — the mission is the model

- The **mission** and the **completeness reference** are `PREFIX-formal/`: every property the model
  states for the scope gets a catalogue row, and the coverage roll-up is `catalogue.tsv`.
- **The catalogue** `PREFIX-acsl/catalogue.tsv` is written in the Phase-0 audit by the code-aware
  architect: this is where the model first meets the code. The loop updates `status`, `tcb`, `phi`
  and `evidence`. Its status words (`PROVEN`, `CONFORMS`, `ASSUMED`, `VIOLATION`, `TOOL-LIMIT`,
  `OUT-OF-PLANE`, `OPEN`) are not CEM verdicts and never appear in a CC report.
- **The trusted base** `PREFIX-acsl/tcb.tsv` names every stub, frame, idealization and concurrency
  assumption. Every row is a reduction target until shown irreducible; `LOOP-DISCHARGEABLE` rows are
  unfinished work, but they do not block DONE.
- **Scope.** With `--dir`, the catalogue targets units under `DIR/<subdir>`; the onboarding still
  covers the real build of the whole of `DIR/`. A function outside the scope that the scope calls
  is a stub with a contract, hence a row of `tcb.tsv`.
- The build runs out of tree or on a copy of `DIR/`; an in-tree build that touches a tracked file
  fails `bin/cc-baseline-verify.sh PREFIX` and holds the campaign.
- The formats of the three ledgers, the rules C-V0 to C-V5 and DONE are in
  `references/overlay-ledgers.md`.

## Lever 2 — Gate Φ, the fifth per-unit gate

Beside faithfulness, Gate B, non-vacuity and completeness, each unit passes **Gate Φ**
(`config/skills/lean-acsl-sl/SKILL.md`): the fidelity auditor, disjoint from the spec author,
checks the transcription mechanically (`phi` `CHECKED`), and a human accepts it through decision
`H5` (`phi` `ACCEPTED`). The Phase-0 audit writes the per-TOE Gate Φ canary and the trusted-base
check into `PREFIX-acsl/scripts/`; both are run before a unit closes.

## Every cycle

1. **Tool identity.** `bin/framac-identity.sh` exits 0, or the cycle stops: a mismatch means the
   Frama-C on `PATH` is not the patched one this project's records cite.
2. **Baseline.** `bin/cc-baseline-verify.sh PREFIX` exits 0.
3. **Gap intake.** List the open gap documents under `PREFIX-cc7/gaps/` whose
   `**Addressed to:**` is `lean-acsl-monitoring`, and turn each into work:
   - `**Wants:** proof`: set the catalogue rows the finding concerns to `OPEN`, or add rows, with
     the gap document's path as `evidence`; work them like any `OPEN` row.
   - `**Wants:** document evidence/<CLASS>/<file>`: the developer of record, an actor of this loop,
     writes that file under `PREFIX-cc7/evidence/<CLASS>/` in the form CC requires, from the overlay
     and the model. It writes nothing else under `PREFIX-cc7/`, and no other actor writes developer
     evidence.
   - When the work is done, write `**Status:** CLOSED` and `**Closed by:** …` (catalogue ids, or the
     path of the evidence file) in the document. Only the evaluator sets the register row of
     `GAPS.tsv` to `CLOSED`, after its own re-run.
4. **Work** the `OPEN` rows, `[thm]` first, leaf first, each unit through `lean-acsl-sl`.
5. **Model changes.** A finding that needs a change of the model, the outline or the architecture is
   a gap document addressed to `cleanroom-sl` (with its `GAPS.tsv` row, class `FID` or `LOOP`).
   This loop never edits them; a proof that fails is never by itself a reason to change the model.

## Under the cc driver

- No crosswalk: `bin/crosswalk-gen.sh` is not run at campaign close (a `cc` campaign has no study
  report); the coverage roll-up is `catalogue.tsv`. `bin/ledger-ratchet.sh` finds no ledger and
  skips.
- No feedback packet: findings return as gap documents, and no proof internals reach the
  code-blind actors.

## DONE

Computed, not declared: `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` exits 0 (in
particular no catalogue row is `OPEN`), `bin/cc-baseline-verify.sh PREFIX` exits 0,
`bin/framac-identity.sh` exits 0, and no open gap document is addressed to this loop.
`LOOP-DISCHARGEABLE` rows of `tcb.tsv` do not block DONE, and DONE does not end a `/time-loop`
campaign: the evaluation follows, and stage 3 may send work back.
