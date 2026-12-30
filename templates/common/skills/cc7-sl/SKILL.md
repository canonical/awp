---
name: cc7-sl
description: >-
  Run the Common Criteria CC:2022 EAL7-ready evaluation of a TOE (a code-blind model in Lean or Rocq, the
  pristine C and its ACSL/WP overlay) as a squeeze loop of disjoint actors, only in a project
  generated with `--driver cc`. It is the evaluator workflow, parametrised by PREFIX-cc7/toe.json:
  an ST author barriered from the C, an SPM author, the developer of record, an evaluator that
  re-runs every oracle itself, an independent tester, a vulnerability analyst, a model-to-ACSL
  correspondence auditor (Gate Φ), an ALC auditor, a probe, a certification-body monitor that
  squeezes the evaluator, and a human terminus. It writes the readiness report, the verdict
  ledger and records, a simulated ETR, the traceability matrix and the sign-off sheet under
  PREFIX-cc7/, in the formats bin/cc-lint.sh checks. No certificate is granted or implied. Use
  when /cc reaches its evaluate phase, or to run phase R or E of an EAL7-ready evaluation; also for
  "run the CC evaluation", "EAL7 readiness report" or "write the ETR".
---

# cc7-sl — the CC-EAL7-ready evaluation as a squeeze loop

> This is a CC-EAL7-ready assessment, not a certification. No certificate is granted or implied: a
> real certification requires a certification body working with a licensed evaluation facility.

The loop performs the Common Criteria evaluator workflow at EAL7 on the three artifacts the cleanroom
leaves (the model `PREFIX-formal/`, in Lean or Rocq, the pristine C `DIR/`, the overlay `PREFIX-acsl/`): every
row of the denominator gets a CEM verdict against real evidence, and the result is a readiness
report and a simulated Evaluation Technical Report. Actor 11 is named "certification-body monitor";
it is an agent that reviews the evaluator's records, not a scheme, and its review is not a
certification.

It is driven by the `/cc` command (phases 4 and 5) and, under `/time-loop`, by
`config/skills/time-loop/references/cc-cycle.md`. The evaluator knowledge (the package, the
dependency map, the denominator, the derived methods, where the texts are read) is the `cc-eal7`
skill, `config/skills/cc-eal7/`.

The evaluation runs in two phases, phase R (readiness) and phase E (the ETR); section 6, *Order*,
gives their order and what each writes. The formats, the `toe.json` keys and the human decisions live in the reference
files listed at the end.

## 1. Parameters, not text

Everything that a per-TOE skill would hard-wire is read from `PREFIX-cc7/toe.json`, which `/cc`
writes in phase 0: the source directory and scope, the pinned baseline, the outline, the
architecture, the barrier file, the model and overlay directories, the `cleanroom` state, the push
guard, the holds, the missing corpus documents, the tool identity and the oracles, each with the
command that re-runs it from the project root.

## 2. Who writes where

`PREFIX-cc7/` is the only directory the actors of the evaluation write. `DIR/`, the two step-1 files
(`PREFIX-fun.json`, `PREFIX-architecture.md`), `PREFIX-formal/` and `PREFIX-acsl/` are read-only
evidence for them, at every moment. A finding that needs a change in one of those leaves as a gap
document addressed to that tree's own loop (`cleanroom-sl` or `model-acsl-monitoring`); this is the
only way the evaluation sends work back to steps 1 to 3.

Conversely, exactly three things under `PREFIX-cc7/` are written by another loop
(`references/report-format.md`, the gap register): a gap document with its register row; the status lines of a
gap document, by its receiver; and a file of `evidence/` that a gap of kind *document* names, by the
developer of record. `bin/cc-baseline-verify.sh PREFIX` must exit 0 before any verdict that relies on
faithfulness: a `tree:` failure is the hold `baseline`, an `overlay:` failure an overlay that step 3
repairs (`bin/cc-lint.sh --state PREFIX` prints its `baseline:` line, and C-C0 fails on either until
the hold is listed or the overlay repaired).

## 3. Bounds

The upper bound is the corpus (`cc-specs/text/`) and the references of `cc-eal7`, cited by
identifier in every verdict. For the ST author it is also the outline and the architecture, and
deliberately not the C. The lower bound is the set of oracles of `toe.json`. **The evaluator never
accepts a log; it re-runs the recipe.** A figure quoted from a ledger of the overlay is a claim, not
evidence. The evaluation never answers from memory: without `CC2022-P3`, `CC2022-P5` or `CEM2022` in
`cc-specs/text/` it does not start (`/cc` holds with `corpus:<ids>`).

## 4. The cast

Every actor is a fresh context that receives files, never a transcript.

| # | Actor | Upper bound | Lower bound | Must not see |
|---|---|---|---|---|
| 1 | coordinator | Part 5 Table 8, the dependency map | the gate outputs | developer rationale, evaluator deliberation |
| 2 | ST author (ASE) | the architecture, the outline, Part 1 | every SFR is statable in the model's language; with identified lines, the SFRs derive from the `P<n>` lines and cite them (an SFR derived from a `liveness` property cannot have a `proof` row on plane `MODEL`, C-C21) | `PREFIX-acsl/`, `DIR/`, the submission |
| 3 | SPM author (ADV_SPM.1) | the ST's SFRs, Part 3 | the model oracle of `toe.json` (`lake build`, `#print axioms`; `bin/cc-model-check.sh` for Rocq) | the C |
| 4 | developer of record (sub-loop `model-acsl-monitoring`) | the ST, the FSP and TDS obligations | the WP recipes, the gates | the independent tests, the flaw hypotheses |
| 5 | evaluator | Part 3 elements, the work units | its own re-run of every oracle | developer rationale |
| 6 | independent tester (ATE_IND.3) | the documented surface | execution of the compiled TOE | the developer's tests while devising its own; the C |
| 7 | vulnerability analyst (AVA_VAN.5) | the AVA work units, the attack-potential annex, public sources | penetration witnesses, Gate E | developer rationale (not the source: CC gives the analyst everything) |
| 8 | correspondence auditor (Gate Φ) | the theorem statements of the model | the ACSL text, a WP re-run, the canary | the annotator's rationale |
| 9 | ALC auditor | the ALC elements | repository forensics | developer rationale |
| 10 | probe | one design claim | the tool's actual behaviour | developer rationale |
| 11 | certification-body monitor | the verdict rules, Table 8 | the evaluator's records and spot re-runs | the TOE-side rationale |
| 12 | human | the ST and the package | none | — |

**Configuration requirements** (`design/configuration-requirements.md` §3.4): the ST author and the
ETR read `PREFIX-cc7/environment-requirements.tsv`, which the coordinator writes and rule C-C24
recomputes (`references/report-format.md`, *`environment-requirements.tsv` and the ST*), never
`PREFIX-acsl/`. Each line is an assumption of the security problem definition with an objective for
the operational environment, under the pinned heading `Security objectives for the operational
environment`, named by its `id` and the operator's `set_by` name (never the C identifier): for an
`I<k>` of origin `A<n>`, the assumption as below; for a row of origin `evaluation`, the row's id, and
the ST says that the requirement comes from the evaluation and not from the developer's
documentation. AGD_OPE must state it; when the developer's documentation does not, that is a gap of
the guidance class, which an accepted proposal does not close. The ETR lists the configuration rows
with the idealizations: the values the evaluation covers, per object.

**The dialect of the build** (`design/build-dialect.md` §3.12): the ST author's upper bound also holds
`toe.json` `dialect_flags`, the list of the build's flags that change the meaning of the C (classes
`machine`, `defines`, `defines-unmapped`, `machine-unmapped`, `language`), pasted from `bin/cc-lint.sh
--state PREFIX` (`dialect-flags:`). It holds flags and no proof detail; the ST author reads it, never
`PREFIX-acsl/dialect.tsv`, and the description of the evaluated configuration in the Security Target
names those flags. The ETR lists, in the section of the trusted base that `design/step3-decisions.md`
Q4 names, the catalogue rows `bin/cc-lint.sh --overlay` prints as `proved under dialect wrap`, and the
scope statement names each `defines-unmapped`, `machine-unmapped` and `unknown` flag
(`model-acsl-monitoring/references/overlay-ledgers.md`, *The dialect of the build*).

**With a model of depth format 2** (`references/report-format.md`, *Depth format 2*):

- **The ST author**: every assumption `I<n>` of `ABSTRACTIONS.tsv` of source `A<m>` whose system
  auditor's `assumption` line is `faithful` is an assumption of the security problem definition,
  cited by its id, **with an objective for the operational environment that upholds it**
  (ASE_OBJ.2.6C); one of source `model` only once its `H3.<n>` row accepts it; an `input` row never
  is one; every unproven assertion a property uses is in its `rests` cells (ADV_SPM.1-8).
- **The SPM author**: for each SFR, the property, its `nature`, the assumptions and inputs it rests
  on, and its `carriers` line.
- **The correspondence auditor (Gate Φ)** reads `RelatesCall` and `PerformsCall` like the other call
  terms: for `PerformsCall`, the ghost run always and the relation under `pre`; the ACSL logic
  function that maps the C parameters and result to the input and result of a `relates` or a
  `performs` is part of what it reads. `Implies`, `Differs`, `Assumes` and `Moves` theorems are no
  transcription. A `differs` row is no verdict of the evaluator either: it waits for its `H9.<n>`
  (`references/decisions.md`).

Actor 11 squeezes the evaluator. It reads records, not the TOE, and checks: every work unit has a
verdict; no PASS sits on a non-PASS dependency; the rate of non-PASS verdicts is neither zero (a
rubber stamp) nor everything (saturation); every exemption is a `CANDIDATE` or is attested by the
human. It writes `cb-monitor-review.md` and issues no certificate.

## 5. Gates

| Gate | Check |
|---|---|
| A, editorial | The coordinator approves each evidence plan and each work-unit interpretation before work, and challenges the TOE boundary both ways: a boundary that excludes a component with a known confirmed defect needs a non-bypassability argument (ADV_ARC.1) and is recorded in ETR §3 |
| B, machine | `bin/cc-baseline-verify.sh PREFIX`, then the tool-identity gate `bin/framac-identity.sh`, then the evaluator's own re-run of every cited oracle |
| C, coverage and no blend | One verdict per row of the denominator; two-way traceability from SFR to TSFI to module to implementation to proof or test; every leaf claim carries a plane and planes are not blended |
| D, dependency admissibility | `PASS(c)` implies `PASS(d)` for every dependency `d` of `c` (the roll-up rule) |
| E, exemption | The exemption buckets are named, so none can be invented quietly. See *Gate E in detail* below |
| Φ, fidelity | inherited from step 3 (`model-acsl-sl`): the mechanical half, and decision `H5` for the human half |
| S | learned notes are squeezed before being cited |

**Gate E in detail.** No agent may issue an exemption: the most an agent produces is a `CANDIDATE`,
and the verdict belongs to the human. A `CANDIDATE` is evidence-bearing. Its lower bound is the three
scripts under `config/skills/sl-internal/scripts/`:

- `refutation_probe.py` for every candidate,
- `no_ceiling_gate.py` for a `BLOCKED-ON-TOOLING` claim,
- `conservation_gate.py` where an artifact was transformed.

Their output is stored under `repro/` and named by the record's `Re-run:` line.

Gates C and D, the form of Gate E and the format of every record are mechanised in `bin/cc-lint.sh`:

- `bin/cc-lint.sh --phase R PREFIX-cc7` after phase R,
- `bin/cc-lint.sh PREFIX-cc7` after phase E,
- `bin/cc-lint.sh --rollup PREFIX-cc7` prints ETR §6, to paste, never to retype.

## 6. Order

Phase R (readiness over the whole package; `PENDING` rows and absent evidence are allowed), then phase
E (the ETR). In each: the E-0 pilot on ADV_SPM.1; ASE whole class; ADV (FSP.6, TDS.6, SPM.1 against
the real ST, IMP.2, INT.3, ARC.1); AGD; ALC; ATE; AVA_VAN.5 last.

Each component goes: stage the evidence, Gate A, evaluator, class-specific actors, gates B, D, C, E,
the monitor's review, then close or a gap document.

Phase R writes `READINESS.md`, `GAPS.tsv` and `gaps/`, and the frozen `.workunits.tsv` with `PENDING`
rows. Phase E writes `workunits/<COMPONENT>.md`, `ETR.md`, `traceability-matrix.tsv`,
`cb-monitor-review.md` and a first `SOFT-RESIDUAL.md` (rule C-C0 requires it in phase E); phase 5 of
`/cc` updates `SOFT-RESIDUAL.md` and hands it to the human. A later pass that changes no record and no computed
verdict writes nothing and says "no delta".

## 7. Fixed rules

Settled in the reference runs as rules of the process, not open per TOE:

- **Readiness first, then the full ETR.** The ETR proceeds unless readiness finds the one
  show-stopper: no boundary on which ADV_SPM.1 and ADV_FSP.6 are both reachable. A projected FAIL is
  not a show-stopper. (A failing baseline never reaches phase R, nor a failing tool identity phase
  E: phase 0 of `/cc` holds first.)
- **Any verdict the evidence supports may be emitted**, including AVA_VAN.5 = FAIL and an overall FAIL.
  Verdicts are the CEM's three, rolled up and never averaged; "evidence absent" is INCONCLUSIVE,
  "examined and inadequate" is FAIL.
- **The cast has a developer side** (actors 2 to 4, who write the ST, the SPM and the files of
  `evidence/`) and an evaluation side (actors 5 to 11), which never writes developer evidence. An
  evaluator re-run that diverges, or evidence that CC requires and that does not exist (above all the
  functional specification, ADV_FSP.6, and the design, ADV_TDS.6), is a gap document addressed to
  `model-acsl-monitoring`, of kind *proof* or *document*. The evaluation never starts that loop
  itself.
- **Actors 2 and 3 are kept from the C and the overlay by their instructions only**: they are ordinary
  fresh contexts, not code-blind sessions of `bin/cc-actor.sh`, and no log covers them. Residual
  `R-ST` says so in every report.
- **No agent writes a `human:` row, sets a decision to `DECIDED`, attests an exemption or ticks the
  sign-off line** (`references/decisions.md`). The loop applies the rigorous default, marks the row
  `ASSUMED` and continues. An `H2` `DECIDED` by `agent-simulated` (a simulated AO, written by
  `bin/cc-approve.sh … --as-agent-simulated` from outside the loop) lifts the barrier hold only: cap
  `H2` stays, and every report names it as agent-simulated.

## Reference files

| File | Consult it when |
|---|---|
| `references/report-format.md` | writing or checking any record under `PREFIX-cc7/`: every format under `PREFIX-cc7/`, the single home. A format is changed there and in `bin/cc-lint.sh` together |
| `references/toe-profile.md` | reading or writing `toe.json`: each key, its type, who writes it and when |
| `references/decisions.md` | a decision reserved to a human is reached: the decisions reserved to a human, their defaults, staleness and the caps |
| `references/skeleton/` | testing the linter or a format change: a miniature project on which every lint mode passes, and `CANARIES.md`, the edits that must trip each rule |
