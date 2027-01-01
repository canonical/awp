---
name: model-acsl-monitoring
description: >-
  The whole-code-base enforcement loop of the cleanroom (step 3), only in a project generated with
  `--driver cc`. It drives `model-acsl-sl` over every translation unit of the scope, leaf first, so
  that Frama-C/WP proves the pristine C enforces the code-blind model PREFIX-formal/ (Lean or
  Rocq). It is `frama-c-monitoring` with a two-lever delta: the mission and completeness reference
  are the model, and Gate Φ (fidelity of the ACSL to the model) is a fifth per-unit gate. It keeps two
  ledgers beside verdicts.tsv in PREFIX-acsl/: catalogue.tsv (one row per targeted property) and
  tcb.tsv (the trusted base), receives the gap documents the CC evaluation addresses to it, and is
  DONE only when bin/cc-lint.sh --overlay, bin/cc-baseline-verify.sh and bin/framac-identity.sh all
  exit 0 and no open gap is addressed to it. Run by phase 3 of /cc and stage 1 of /time-loop. Use
  it to run or resume step 3 (enforce), work the `OPEN` catalogue rows, or act on a gap document
  addressed to `model-acsl-monitoring`.
---

# model-acsl-monitoring — the code base against the model

**Base.** This skill *is* `frama-c-monitoring` with the delta below. **Load and follow
`config/skills/frama-c-monitoring/SKILL.md` for all unchanged machinery**: the Phase-0
architectural audit, the file and dependency graph, leaf-first scheduling with ensures
propagation, unsupervised per-unit `framac-sl` runs (here `model-acsl-sl`), the four base gates
(faithfulness, Gate B, non-vacuity, completeness), the prover-escalation soundness audit, the
routing of tooling gaps and bugs, pure WP with **no EVA**, and capitalization. The onboarding
(the real build, the preprocessing context, the overlay scaffold) is `frama-c-launch`'s.

`PREFIX` and `DIR` are those of the `/cc` command. The model `PREFIX-formal/`, the outline and the
architecture are read-only for this loop; `DIR/` stays pristine.

## The record of enforcement — three duties of the coordinator

The evaluation, Gate Φ and DONE read `PREFIX-cc7/toe.json` and `PREFIX-acsl/catalogue.tsv`. Proof
work that is not in them does not exist for the CC-EAL7-ready process, however many functions are
`VERIFIED` in `verdicts.tsv`. The coordinator, and no sub-agent, owns three duties:

1. **When step 3 starts, wire the profile.** As soon as `PREFIX-acsl/` exists, set in
   `PREFIX-cc7/toe.json`: `overlay_dir` to `PREFIX-acsl`; `tool_identity` to the line printed by
   `bin/framac-identity.sh`, also stored in `PREFIX-cc7/repro/tool-identity.txt`; and, from the
   first `VERIFIED` verdict on, one entry of `oracles.wp` per proof recipe (`{"id": …, "cmd": …}`,
   the command that re-runs it from the project root, normally the overlay's `verify.sh` on the
   unit). Whenever `bin/cc-lint.sh --state PREFIX` prints a `cleanroom:` or `corpus-missing:` value
   that `toe.json` does not hold, paste it (`config/skills/cc7-sl/references/toe-profile.md`).
2. **Keep `catalogue.tsv` as the record.** One row per property the model grades `[thm]` or
   `[assumed]` in `PREFIX-formal/README.md`, and one per `[def]` a unit is checked against
   (`references/overlay-ledgers.md`, *What must have a row*). `verdicts.tsv` is the working ledger
   of the Frama-C loop, per function: when a verdict lands, update in the same cycle the catalogue
   rows it concerns (`status`, `tcb`, `phi`, `evidence`) and write their ids in its `SA#` cell.
   After a promotion of the model, the rows are reopened and re-pointed by the promotion
   (`config/skills/cleanroom-sl/references/barrier.md`), and the rows the new model needs are added
   before any proof work resumes.
3. **Run the checks every cycle, and repair first.** `bin/cc-lint.sh --state PREFIX` must print
   `profile: consistent` and `overlay: PREFIX-acsl consistent`;
   `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` gives the lines. A `FAIL C-V5 catalogue T<n>: OPEN` line is
   unfinished work. **Any other `FAIL` line, and any `INCONSISTENT` line of `--state`, is repaired
   before other work of the cycle**: a missing row is written, a stale one re-pointed or removed
   by the promotion procedure, a `toe.json` key set. "Only C-V5 fails" is the one acceptable
   failing state of the overlay lint, and it is read from the output, never assumed.
   **An overlay that is not faithful to the pristine tree** is such a line (`profile: INCONSISTENT
   the overlay is not faithful to the pristine tree: …`, C-V8; `bin/cc-baseline-verify.sh PREFIX`
   fails with `overlay:`): a patch that does not apply to the pristine files, a patch that changes
   C once its ACSL is removed, an insertion that does not rebuild (found only by the full check:
   `--state` and C-V8 run it with `--no-rebuild`). It is no hold. Re-make the patch
   from the pristine file plus its annotations and re-run the proofs of the units it names; until
   then no verdict of those units is recorded `VERIFIED`. When it cannot be repaired without
   changing C, it leaves as a gap document addressed to `model-acsl-monitoring`. A `tree:` failure
   is the other case: `DIR/` is not the pinned tree, the hold `PREFLIGHT-HOLD` `baseline` of the
   `/cc` command, which a person lifts by restoring the tree.

## Lever 1 — the mission is the model

- The **mission** and the **completeness reference** are `PREFIX-formal/`: every property the model
  states for the scope gets a catalogue row, and the coverage roll-up is `catalogue.tsv`. Rule C-V6
  checks it against the grades of `PREFIX-formal/README.md`: every `[thm]` and `[assumed]` name has
  a row; a theorem about the model alone is a `K6` row, `OUT-OF-PLANE`, never a missing one.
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
  fails `bin/cc-baseline-verify.sh PREFIX` with `tree:` and holds the campaign.
- **A row waits for its callees.** A row is `PROVEN` or `CONFORMS` only once the contract row of
  every outline key its text names (its functions, their contracts, the macros they use) is
  `CONFORMS`, or `TOOL-LIMIT` and named by its id in the row's `tcb` cell; `OPEN` and `VIOLATION`
  never do. Every assumption of an annotation that is not a clause WP proves cites a row of
  `tcb.tsv`. Rules C-V10 and C-V11 (`references/overlay-ledgers.md`, *Callees*): WARN, FAIL with
  `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal --callees`, which the coordinator runs
  to see what each row waits for. **When a proof needs more of a callee than its model contract
  says**, step 3 writes a gap document addressed to `cleanroom-sl` with a `**Keys:**` line naming
  the callee (`config/skills/cc7-sl/references/report-format.md`, *The gap register and the gap documents*). It never writes
  a stub that says more than the callee's model contract: a stub is the contract the caller
  assumes, and the callee's own unit is never proved against it.
- **The register of configuration objects** `PREFIX-acsl/configuration.tsv` is written in the
  Phase-0 audit with the catalogue: every C object, field, macro or accessor whose value the
  operator, the build or the boot sets and the scope reads, `build` or `runtime`, with what was
  searched (`config/skills/frama-c-monitoring/references/phase0-audit.md`). The loop adds a row in
  the cycle in which an annotation it writes, or a clause it reads, names a global or a field that
  a registration table of the code base sets and that the register lacks. Every value of a
  `runtime` object is in the evaluated configuration until a person says otherwise (`evaluated`
  `all`). C-V19 reads the clauses in the verified print of each banked run, so a campaign that
  does not bank through `bin/cc-insert.sh run` fails C-V19 once it has a register.
- **A proof that holds for some values of a runtime object only** (`design/configuration-requirements.md`
  §3.3). Step 3 never writes the restriction: no `requires` on the switch, no `-main`, no `-D`
  (rule C-V19). It does three things. (1) The pending form: the honest contract (the property for
  every value, or one behaviour per case with `complete behaviors`), the failed goals unproved, the
  verdict row `RESIDUE(B)` with `waits: H10.<n>` at the end of its `notes`, the catalogue row
  `OPEN`; a probe under `PREFIX-acsl/probes/H10.<n>/` may show what holds per value and changes no
  ledger. (2) The proposal: a row `H10.<n>` of class `configuration`, `PENDING`, and its sheet
  `PREFIX-acsl/decisions/H10.<n>.md` (in depth format 1 and legacy its `Statement` is `The operator
  keeps <set_by> at <values>. For another value this evaluation claims nothing about <catalogue
  ids>.`; in depth format 2 the same form, advisory, its `Choices` naming the source that would
  have to state it). (3) No ruling: no gap document for these rows while the proposal is pending,
  and no `CODE-DIFFERS` or `MODEL-INPUT`. The person answers `accepted` (format 1 and legacy only:
  the next cycle writes the row of kind `configuration` with the sheet's statement, names it in the
  register's `evaluated` cell, re-runs the units of `Blocks` with the clause citing it), `rejected
  property-stands` (a gap document naming `H10.<n>`, ruled `CODE-DIFFERS` towards a `VIOLATION`)
  or `rejected intent-corrected` (a gap document to `cleanroom-sl` naming `H10.<n>`, ruled
  `MODEL-INPUT`). In depth format 2 a configuration row exists only from the intent: an `A<n>`
  line a source states, its assumption `I<k>`, and the row `I<k> (A<n>): the operator keeps
  <set_by> at <values>.` (*Configuration requirements* in `references/overlay-ledgers.md`).
- **A proposal instead of a stub, an axiom or an option** (`design/step3-decisions.md`). When a
  goal is true and closes only with something the loop may not take, a new kind of trusted
  statement (what the compiler does for an `asm` statement, a builtin or a `defines-unmapped`
  flag; an allocator's freshness; the link of a Gate Φ binding) or a requirement on the
  configuration, step 3 does not write it under `stub` or `other`, nor as an axiom, nor as an
  option of `verify.sh`. It writes a `PENDING` row `H10.<n>` (class `trust` or `configuration`,
  the `Decision` cell pasted from the `proposal H10.<n>:` line of `bin/cc-lint.sh --state`) and its
  sheet `PREFIX-acsl/decisions/H10.<n>.md`, with `Blocks` pasted from `bin/cc-lint.sh --proposals`,
  keeps the verdict rows `RESIDUE(B)` with `waits: H10.<n>` and the catalogue rows `OPEN`, and works
  on other rows. One proposal, one statement: a clause per call site is as many proposals. A row of
  a person-only kind exists only under a current `H10.<n>` (C-V12); a `stub` row that transcribes an
  `[assumed]` field of the model, a `frame` row of an `assumed` line and the rows the depth format
  asks for stay with the loop.
- **The probe and its twin.** Before the person decides, a probe may show that the statement is
  the only missing fact: under `PREFIX-acsl/probes/H10.<n>/`, copies of the overlay files of the
  unit with the statement and its `// tcb: <object>` citation added, each with its `<file>.diff`,
  run under `bin/heavy` with `-wp-smoke-tests`, and a twin (the same run with the goal replaced by
  a false goal naming the statement's symbols at a concrete point) that must stay unproved. A probe
  without its twin is not evidence; an unproved twin shows no contradiction was found, not that
  none exists. A probe changes no ledger and no rule reads it.
- The formats of the three ledgers and of the register, the rules C-V0 to C-V19 and DONE are in
  `references/overlay-ledgers.md`.

## Lever 2 — Gate Φ, the fifth per-unit gate

Beside faithfulness, Gate B, non-vacuity and completeness, each unit passes **Gate Φ**
(`config/skills/model-acsl-sl/SKILL.md`): the fidelity auditor, disjoint from the spec author,
checks the transcription mechanically (`phi` `CHECKED`), and a human accepts it through decision
`H5` (`phi` `ACCEPTED`). The Phase-0 audit copies the Gate Φ canary and the trusted-base check
from `references/scripts/` (`phi-canary.py`, `tcb-check.py`) into `PREFIX-acsl/scripts/`, replacing
the canary's placeholder cases with the TOE's own; both are run before a unit closes. The
auditor also reads the print of the banked run (`<log>.print.c`) for the configuration checks of
*Configuration requirements* in `references/overlay-ledgers.md` (each `INFO C-V19` contract, the
register's completeness, aliases, ghost mirrors, the controlled state, unregistered accessors, the
binding of a configuration row against its source); the canary seeds each of them.

## Every cycle

0. **The records.** `bin/cc-lint.sh --state PREFIX` and
   `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal`: an `INCONSISTENT` line, or a
   `FAIL` line other than `C-V5 catalogue T<n>: OPEN`, is repaired now (*The record of
   enforcement*, duty 3).
1. **Tool identity.** `bin/framac-identity.sh` exits 0, or the cycle stops: a mismatch means the
   Frama-C on `PATH` is not the patched one this project's records cite. Its line is the
   `tool_identity` of `toe.json`; when it changed (new patches), paste the new line there and in
   `PREFIX-cc7/repro/tool-identity.txt`.
2. **Baseline.** `bin/cc-baseline-verify.sh PREFIX` exits 0. A `tree:` failure is the hold
   `baseline`; an `overlay:` failure is repaired now (*The record of enforcement*, duty 3).
3. **Gap intake.** List the open gap documents under `PREFIX-cc7/gaps/` whose
   `**Addressed to:**` is `model-acsl-monitoring`, and turn each into work:
   - `**Wants:** proof`: set the catalogue rows the finding concerns to `OPEN`, or add rows, with
     the gap document's path as `evidence`; work them like any `OPEN` row.
   - `**Wants:** document evidence/<CLASS>/<file>`: the developer of record, an actor of this loop,
     writes that file under `PREFIX-cc7/evidence/<CLASS>/` in the form CC requires, from the overlay
     and the model. It writes nothing else under `PREFIX-cc7/`, and no other actor writes developer
     evidence.
   - When the work is done, write `**Status:** CLOSED` and `**Closed by:** …` (catalogue ids, or the
     path of the evidence file) in the document. Only the evaluator sets the register row of
     `GAPS.tsv` to `CLOSED`, after its own re-run.
4. **Work** the `OPEN` rows, `[thm]` first, leaf first, each unit through `model-acsl-sl`. A
   delivered verdict is recorded in `verdicts.tsv` **and** in the catalogue rows it concerns before
   the cycle ends. With a model of depth format 2, the keys of the `differs` rows of `RELIES.tsv`
   come first, then the keys of its other rows, then the `performs` members
   (`references/overlay-ledgers.md`, *A model of depth format 2*).
5. **Model changes.** A finding that needs a change of the model, the outline or the architecture is
   a gap document addressed to `cleanroom-sl` (with its `GAPS.tsv` row, class `FID` or `LOOP`).
   This loop never edits them; a proof that fails is never by itself a reason to change the model.
   A `differs` row of a format-2 model is no finding by itself: what the C does about its key is
   recorded as for any row, and its exit is the table of `cleanroom-sl/references/barrier.md`, *A
   `differs` row in step 3*; no agent of the campaign rules on the row (a row the bench decided,
   `By` `agent-simulated`, is read as decided: `cc7-sl/references/decisions.md`, *Agent-simulated
   `H9.<n>` rows*).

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

## Reference files

- `references/overlay-ledgers.md` — the formats of `catalogue.tsv`, `tcb.tsv` and `verdicts.tsv`
  (columns, status words, *What must have a row*), the rules C-V0 to C-V19 of
  `bin/cc-lint.sh --overlay` (*Callees*: what a row waits for), DONE, what `bin/cc-baseline-verify.sh` takes for a patch, and what
  the two per-TOE scripts must do. Consult it when writing or updating a ledger row, reading a
  `FAIL` line of the overlay lint, or adapting the scripts in the Phase-0 audit.
- `references/scripts/phi-canary.py` — template of the Gate Φ mechanical half (`check`, rules P1 to
  P4) and its canary (`make`, `score`); copy it into `PREFIX-acsl/scripts/` in the Phase-0 audit
  and replace its placeholder `CASES`.
- `references/scripts/tcb-check.py` — template of the trusted-base check (rules T0 to T4) of
  `tcb.tsv` against the overlay; copied into `PREFIX-acsl/scripts/` with the canary.
