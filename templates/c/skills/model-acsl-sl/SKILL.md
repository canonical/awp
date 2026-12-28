---
name: model-acsl-sl
description: >-
  The per-unit enforcement squeeze loop of the cleanroom (step 3), only in a project generated
  with `--driver cc`. It annotates ONE translation unit of the C code base with ACSL and proves
  with `frama-c -wp -wp-rte` that the pristine C enforces the property the code-blind model
  `PREFIX-formal/` (Lean or Rocq) states for it. It is `framac-sl` with a two-lever delta: (Lever 1)
  the upper bound is a theorem of the model, transcribed into ACSL by obligation kind K1 to K6 by a
  spec author blind to the C body; (Lever 2) a fidelity auditor and Gate Φ check that each ACSL
  clause mirrors its source in the model, mechanically (axiom-clean theorem, a `model:` comment per
  clause, a canary) and then by a human (decision H5), since there is no WP-to-model backend.
  Everything else is inherited from `framac-sl`. Driven unit by unit by `model-acsl-monitoring`;
  use it to prove one unit against its catalogue rows ("transcribe this model theorem into ACSL",
  "run Gate Φ on this unit").
---

# model-acsl-sl — one unit against the model

## Before you start

**Base.** This skill *is* `framac-sl` with the two levers below and nothing else. **Load and
follow `config/skills/framac-sl/SKILL.md` for all unchanged machinery**: the bounds, the actor
cast and its disjoint `(U, L)` pairs, the physical barriers, Gates A, B, C, C′ and S, the loop
steps, the executable oracle (pure WP, **no EVA**), the faithfulness baseline (strip-ACSL equals
the pristine C), the mutation and refutation probes, the DRAFT → APPROVED → DONE life cycle and
the capitalization rules. Do not re-derive them here.

**Context.** `PREFIX` and `DIR` are those of the `/cc` command.

- The model is `PREFIX-formal/` (read-only for this loop).
- The overlay is `PREFIX-acsl/`.
- `DIR/` stays pristine (`bin/cc-baseline-verify.sh PREFIX` must exit 0). A failure that names
  `tree:` is the hold `baseline`; one that names `overlay:` is this loop's own patch or insertion
  (it does not apply to the pristine file, or changes C once its ACSL is removed): it is re-made
  from the pristine file plus its annotations before any verdict of the unit is recorded.
- **An insertion, not a patch**, for an annotation where a macro builds the code (a loop that a macro expands, an `asm` statement a
  macro builds, a call inside a macro), which no patch can reach: a comment before the macro attaches
  to the wrong statement, and one inside the `#define` is dropped by the preprocessor. Never for what
  a patch reaches. Statement annotations only (`assert`, `check`, `admit`, a statement contract,
  loop annotations, ghost statements); no function contract and no global annotation. The
  faithfulness baseline then has two forms, both checked by `bin/cc-baseline-verify.sh PREFIX`: the
  patches under `PREFIX-acsl/patches/` and the insertion files `PREFIX-acsl/insertions/<unit>.ins`.
  An insertion file is a sequence of blocks `@@ insert function=<name> anchor=<k>/<N> macro=<NAME>
  [at=after]`, one anchor line, `@@ text`, one ACSL block comment `/*@ … */`, `@@ end`; the format
  and its rules are in `config/skills/model-acsl-monitoring/references/overlay-ledgers.md` (*The
  insertion file*). `bin/cc-insert.sh` builds what Frama-C reads from it; a probe uses
  `bin/cc-insert.sh build PREFIX <unit> --insertions <file under PREFIX-acsl/probes/> --out <dir
  under PREFIX-acsl/probes/>`, which banks nothing.
- The unit's rows are the rows of `PREFIX-acsl/catalogue.tsv` whose `unit` is this translation
  unit (`config/skills/model-acsl-monitoring/references/overlay-ledgers.md`).

**The model's language.** The model is written in the language of `model_language` of
`config/auto-wp.json` (absent: `lean`). What depends on it (how a theorem is named and declared,
which axioms are clean, how the statement reads) is in `references/model-lean.md` or
`references/model-rocq.md`; read the one of the project with this file.

## Lever 1 — the upper bound is a theorem of the model

- `U` for the unit is the theorem or theorems of `PREFIX-formal/` that its catalogue rows name
  (`theorem`, `module`), not an English requirement.
- The **spec author**, still blind to the C body (it sees prototypes, the catalogue rows and the
  statements of the model), transcribes each statement into ACSL according to the row's obligation
  kind, K1 to K6: `references/obligation-kinds.md` gives the shape of each kind, a worked fragment,
  and the comment form `/* model: <qualified name> */` that every transcribed clause carries.
- Grade caps follow the model's grades:
    - only a `[thm]` row can become `PROVEN`;
    - a `[def]` row is at most `CONFORMS`;
    - an `[assumed]` field is `ASSUMED` (kind K3), never proved of the C;
    - a K6 row is `OUT-OF-PLANE`, with a document as evidence.
- The spec is never bent toward the code. When the C does not meet the transcription, the row is a
  `VIOLATION` (reported in `PREFIX-found-issues.md`) or the finding goes back as a gap document
  addressed to `cleanroom-sl`; this loop never edits the model, the outline or the architecture.
- A Timeout is unfinished work: the row stays `OPEN`.

## Lever 2 — the fidelity auditor and Gate Φ

One actor and one gate are added to the `framac-sl` cast.

| Actor | Sees | Must not see | Produces |
|---|---|---|---|
| fidelity auditor | the statements of the model, the transcribed ACSL, a WP re-run, the canary | the spec author's and annotator's rationale | the `phi` cell: `CHECKED` or a finding |

The fidelity auditor is disjoint from the spec author. **Gate Φ** has two halves:

1. **Mechanical** (the auditor):
    - the cited theorem is axiom-clean (the rule of the model's language,
      `references/model-lean.md` or `references/model-rocq.md`);
    - each transcribed ACSL clause carries the comment `/* model: <qualified name> */` naming the
      symbol of the model it mirrors;
    - hypotheses, operators and conclusion correspond one for one.

   When it passes, the row's `phi` is `CHECKED`.
2. **Human** (decision `H5` of `PREFIX-cc7/DECISIONS.md`): a person confirms that the ACSL says the
   same thing as the model. Only then may a row be `ACCEPTED`. No agent writes `ACCEPTED` without a
   `DECIDED` `H5` with outcome `accepted <commit>`, and no agent sets a decision to `DECIDED`.

**Members and the frame** (a model of the depth format, `model-acsl-monitoring/references/overlay-ledgers.md`,
*Members and the frame*): the auditor also checks that the footprint lists every ghost and every
mirrored field, that each member's contract transcribes its form, that each `link` function's
contract holds the frame predicate, and that the `entry` cells agree with the call graph.

**Calibration.** The gate is calibrated by a canary: the per-TOE script under
`PREFIX-acsl/scripts/` seeds green but mis-transcribed contracts (and clean controls), and the
auditor must flag exactly the seeded ones before its `CHECKED` counts
(`config/skills/model-acsl-monitoring/references/overlay-ledgers.md`).

## Done for a unit

The `framac-sl` DONE, plus:

- every catalogue row of the unit has a terminal status;
- every `PROVEN` or `CONFORMS` row has `phi` at least `CHECKED` and is named in the `SA#` cell of a
  `VERIFIED` row of `verdicts.tsv`;
- every assumed clause of a stub is a row of `tcb.tsv`;
- no clause cites the object of a proposal `H10.<n>` that is not current (C-V12 (d)), and an
  annotation that cites an accepted person-only row is exactly the `acsl` block of its sheet, a
  proved clause in another block (C-V12 (f)). A fact the unit needs that is a new kind of trust
  (a compiler, allocator or binding statement) or a requirement on the configuration is never
  written under `stub` or `other`: it is a proposal of step 3, probed with its twin under
  `PREFIX-acsl/probes/H10.<n>/` (`model-acsl-monitoring`, *Proposals of step 3*).

## Reference files

- `references/obligation-kinds.md` — read when transcribing a row into ACSL or auditing a
  transcription: the K1 to K6 table (model side, ACSL side), the grade caps, the exact
  `model: <qualified name>` comment forms Gate Φ greps for, and a worked fragment per kind.
- `references/model-lean.md` — read when `model_language` is `lean` or absent: how a Lean theorem
  is named and declared (rule C-V1), the Lean side of each kind, which axioms are clean, and how
  to read the statement for Gate Φ.
- `references/model-rocq.md` — read when `model_language` is `rocq`: the same for a Rocq 9.2 model
  (`_RocqProject`, module paths, declaration keywords, clean axioms, worked fragments on the toy,
  reading the statement for Gate Φ).
- `config/skills/framac-sl/SKILL.md` (another skill) — read first, for all inherited machinery.
- `config/skills/model-acsl-monitoring/references/overlay-ledgers.md` (another skill) — the columns
  of `catalogue.tsv`, `tcb.tsv` and `verdicts.tsv`, and the canary script.
