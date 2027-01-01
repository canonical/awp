---
name: cc-eal7
description: >-
  The evaluator knowledge of a Common Criteria CC:2022 EAL7 evaluation of a C code base (the package, its dependency map, the 210 work units and the derived methods), for use only in a project generated with `--driver cc`.
  It is loaded by the `cc7-sl` evaluation loop that `/cc` runs: it tells an actor where each component and work unit is read in the corpus `cc-specs/text/`, which dependencies are normative, how a verdict is reached and what each class needs as evidence.
  Use it to assign a CEM verdict to a work unit, to check evidence against an EAL7 component (ASE, ADV, AGD, ALC, ATE, AVA), to apply the derived methods (ADV_FSP.6, ADV_TDS.6, ATE_DPT.4, ATE_IND.3), to rate attack potential for AVA_VAN.5, or to answer what EAL7 requires ("is this EAL7-ready").
  It never answers from memory: CC:2022 Parts 3 and 5 and CEM:2022 are its authority, and without them the evaluation holds.
  It performs a CC-EAL7-ready assessment, never a certification.
---

# cc-eal7 — the EAL7 evaluator knowledge (CC:2022, CEM:2022)

This skill holds what an evaluator of the `cc` driver needs that does not depend on
the TOE: the EAL7 package, the dependency map, the denominator of work units, the
methods for the four components the CEM leaves to the scheme, and the judgment
rules. The loop that applies it, with its actors, gates and records, is `cc7-sl`;
the command that runs the whole chain is `/cc`.

**Scope honesty.** State this once at the start of any engagement and in every
report, in these words:

> This is a CC-EAL7-ready assessment, not a certification. No certificate is
> granted or implied: a real certification requires a certification body
> working with a licensed evaluation facility.

EAL7, *formally verified design and tested*, is the highest pre-defined evaluation
assurance level of CC:2022. It asks for a formal security policy model, a formal
functional specification, a formally presented design, the whole implementation
mapped to the design, testing in depth, and resistance to attackers with **High**
attack potential.

## 1. Where the texts are read

The normative texts are **not** in this skill. They are the project's corpus,
`cc-specs/` (see `cc-specs/README.md`), read as text:

| Id | File | What it is used for |
|---|---|---|
| `CC2022-P1` | `cc-specs/text/CC2022-P1.txt` | terms, the structure of a Security Target |
| `CC2022-P2` | `cc-specs/text/CC2022-P2.txt` | SFR identifiers (ASE_REQ.2, ASE_ECD.1, ASE_CCL.1) |
| `CC2022-P3` | `cc-specs/text/CC2022-P3.txt` | the elements (`.nD`, `.nC`, `.nE`) and `Dependencies` of every component |
| `CC2022-P4` | `cc-specs/text/CC2022-P4.txt` | the vocabulary of evaluation methods, against which the derived methods are written |
| `CC2022-P5` | `cc-specs/text/CC2022-P5.txt` | the EAL7 package, Table 8 |
| `CEM2022` | `cc-specs/text/CEM2022.txt` | the work units, the verdict rules, the attack-potential annex |

The files are large: never read one whole. The text is not post-processed, so
navigate with two searches, both **case-insensitive** and tolerant of leading
section numbers (one heading of the CEM spells "Work Unit"):

- `Evaluation of sub-activity (<COMPONENT>)` finds a component's sub-activity in
  the CEM;
- `Work unit <COMPONENT>-<n>` finds a work unit.

Example, for ADV_SPM.1 (a component that has work units):

```bash
grep -n "^ADV_SPM\.1" cc-specs/text/CC2022-P3.txt                      # elements, dependencies
grep -in "evaluation of sub-activity (ADV_SPM\.1)" cc-specs/text/CEM2022.txt
grep -inE "work unit ADV_SPM\.1-[0-9]+" cc-specs/text/CEM2022.txt       # its 14 work units
```

Then read the surrounding line ranges. A work unit is numbered `<component>-<n>`
and serves one content element (`.nC`) through an evaluator action (`.nE`).

ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3 have no work units: the CEM restates
their Part 3 elements and refers to the scheme. A search for their work units
finds nothing, by design: use `references/derived-methods.md` for them.

**A missing document** (the ids are recorded in `toe.json` as `corpus_missing`):

| Missing | Effect |
|---|---|
| `CC2022-P3`, `CC2022-P5` or `CEM2022` | the evaluation does not start: `/cc` ends at `PREFLIGHT-HOLD`, reason `corpus:<ids>`, with the import command of `cc-specs/README.md`. These three are the authority of every verdict; the evaluation never answers from memory |
| `CC2022-P1` | the ST author works from the ASE elements of Part 3 alone; recorded as a gap of class `LOOP` |
| `CC2022-P2` | SFR content is written now, SFR identifiers stay provisional with an extended-component fallback; cap `R-CORPUS` applies (`cc7-sl/references/decisions.md`) |
| `CC2022-P4` | the derived methods are still used, and the ETR says that Part 4 was not available to check their vocabulary against |

## 2. The package, the dependencies and the denominator

- **Six classes, 26 components**: ASE 7, ADV 6, AGD 2, ALC 6, ATE 4, AVA 1.
  `references/eal7-package.md` lists them, with the deliverables checklist and the
  attack-potential pointers. CC:2022 Part 5, Table 8 is the authority.
- **Dependencies**: `references/dependencies-eal7.tsv`, 47 edges re-derived from the
  `Dependencies` clauses of Part 3. A dependency names the lowest qualifying level;
  a higher component of the same family that the package includes satisfies it, so
  each edge is written with the EAL7 component (`depends_on`) and the edge as Part 3
  states it (`part3_edge`). The map has cycles; the roll-up rule of
  `cc7-sl/references/report-format.md` makes them harmless.
- **Denominator**: `references/workunits-eal7.tsv`, 210 rows, one verdict each:
  - 176 CEM work units of the 22 components that have them (source `CEM:2022`).
    One of them, AVA_VAN.5-5, has no heading in the published CEM (the text runs
    from AVA_VAN.5-4 into its body); its row reads `CEM:2022-RECONSTRUCTED` and is
    evaluated from that body.
  - 34 derived work units (source `DERIVED:Part3`), one per Part 3 element of the
    four components without work units, named by the element (`ADV_FSP.6.3C`,
    `ATE_IND.3.2E`): 12 for ADV_FSP.6, 12 for ADV_TDS.6, 5 for ATE_DPT.4, 5 for
    ATE_IND.3. Their methods are `references/derived-methods.md`.

  A check that read "every CEM work unit has a verdict" would pass these four
  components vacuously; the denominator cannot be passed that way.

## 3. Workflow

### Step 0 — Scope the engagement

Read `PREFIX-cc7/toe.json` (the TOE profile `/cc` writes): the TOE, its source
directory and scope, the boundary of decision `H1`, the oracles. If no Security
Target exists, that is the first gap: nothing else is evaluated without one. Mode:
phase R (readiness, `PENDING` rows and absent evidence allowed) or phase E (the
ETR, every row decided).

### Step 1 — Load the package

Read `references/eal7-package.md` and build the tracking view from the denominator:
component, required evidence, evidence present, verdict.

### Step 2 — ASE first

ASE_INT.1, ASE_CCL.1, ASE_SPD.1, ASE_OBJ.2, ASE_ECD.1, ASE_REQ.2, ASE_TSS.1. Every
other verdict depends on a sound ST. At EAL7 the SFRs must be precise enough to be
stated in the model's language (ADV_SPM.1): vague SFRs are the common root cause of failure.

### Step 3 — ADV, AGD, ALC, in dependency order

Follow `references/dependencies-eal7.tsv`. What distinguishes EAL7:

- **ADV_SPM.1**: a formal model of the policies the TSF enforces, with formal
  proofs of their properties and a correspondence to the functional specification.
  Check the proofs, not their presence: are the proved properties the SFR-relevant
  ones, are the hypotheses justified? Re-run the model oracle of `toe.json` (`oracles.model`:
  `lake build` and `#print axioms` for Lean, `bin/cc-model-check.sh` for Rocq). With a depth
  format, re-run the two depth oracles (`depth-typed`, `depth`); for each SFR read the theorem the
  matrix names beside its `P<n>` line and the definitions in the pairs file
  (`repro/properties-<12 hex>.md`), with the system auditor's line and the state of `H8`. Not
  acceptable as the model's support of an SFR: a count, a non-vacuity or `excludes` theorem, a
  `[def]`, a prelude theorem, a row marked `trivial` or `foreign`, a theorem of another component
  (C-C21 checks the matrix). With depth format 2, read for each SFR the `nature` of its property,
  the rows of `ABSTRACTIONS.tsv` it rests on and its `carriers` line (evidence for ADV_SPM.1-9, the
  abstraction level). A property of nature `definitional` or `input-keyed` with a C-D10 line is
  not, alone, the model's support of an SFR. A `differs` row of `RELIES.tsv` on its property is
  examined before any PASS: on a property an SFR cites, it caps ADV_SPM.1 (`R-DEPTH`) whatever its
  `H9.<n>` says, until the row has left the model and a person has written `row-gone`. A `row-gone`
  the bench wrote from outside the campaign (`By` `agent-simulated`: `cc7-sl/references/decisions.md`,
  *Agent-simulated `H9.<n>` rows*) is read as decided, with the marker named, and keeps the cap.
- **ADV_FSP.6**: every TSFI in a formal style with explanatory text, all error
  messages accounted for, the SFRs traced to TSFIs (derived methods).
- **ADV_TDS.6**: subsystems and modules described semiformally, the subsystems
  specified formally, and a proof that the design refines the functional
  specification (derived methods).
- **ADV_IMP.2**: the whole implementation, mapped to the design.
- **ADV_INT.3**: the whole TSF well structured, with its complexity minimised.
- **ADV_ARC.1**: self-protection, domain separation, non-bypassability.
- **AGD_OPE.1, AGD_PRE.1**: guidance for every role; acceptance and installation.
- **ALC_CMC.5, ALC_CMS.5, ALC_DEL.1, ALC_DVS.2, ALC_LCD.2, ALC_TAT.3**: automated
  CM with full coverage including the tools, delivery, development security and
  its sufficiency, a measurable life-cycle model, implementation standards for all
  parts.

For each component: read the Part 3 elements, read the CEM sub-activity (or the
derived methods), walk each work unit against the evidence, and record its
verdict with the evidence cited by document and section.

### Step 4 — ATE

ATE_COV.3 (every TSFI tested, completeness shown), ATE_FUN.2 (test documentation,
ordering dependencies), ATE_DPT.4 and ATE_IND.3 (derived methods). A WP proof is not
a test: an ATE row is discharged on plane `EXEC` or `DOC`, never `PROOF`.

### Step 5 — AVA_VAN.5, last

A methodical vulnerability analysis showing resistance to attackers with **High**
attack potential: search public sources for the TOE type, hypothesise flaws from
all the evidence (ST, FSP, design, architecture, implementation), derive
penetration tests, and rate each scenario with the factors of the CEM annex
(`references/eal7-package.md`, *Attack potential*). A scenario exploitable at High
or below fails AVA_VAN.5. Only the human may accept a "beyond High" rating
(bucket `BEYOND-HIGH`, `ATTESTED:human`); an agent proposes it as a `CANDIDATE`.

### Step 6 — Verdicts

- **Three verdicts only**, the CEM's: `PASS`, `FAIL`, `INCONCLUSIVE`. Evidence
  absent is `INCONCLUSIVE`; evidence examined and inadequate is `FAIL`.
- Verdicts roll up from work unit to component to evaluation and are **never
  averaged**. The roll-up is computed by `bin/cc-lint.sh --rollup PREFIX-cc7`,
  never declared.
- Exemptions are kept apart from verdicts (the `bucket` and `attest` columns).

**Not applicable by the CEM's own text is a PASS.** When the text of a work unit
states a condition under which it "is not applicable and therefore considered to
be satisfied", and the condition holds (an ST that claims conformance to no PP
makes several ASE_CCL.1 work units so), the row is `PASS` with bucket `-`, and the
record's `Analysis:` line states the condition and why it holds. The bucket
`NOT-APPLICABLE` is for the other case only, where the evaluator judges that a
work unit does not apply and the CEM does not say so: that is an exemption, which
an agent may only propose as a `CANDIDATE` and only a human attests.

**Report formats** — the verdict ledger, the records, the ETR, the readiness report,
the gap register, the sign-off sheet — are stated once, in
`cc7-sl/references/report-format.md`, and checked by `bin/cc-lint.sh`. Write to that
file; do not restate a format here or anywhere else.

## 4. Judgment guidance

- **Formal means formal.** At EAL7 "formal" means mathematical semantics with the
  proof obligations discharged; here, theorems of the model that build without `sorry`
  or `Admitted` and rest only on the allowed axioms (Lean: `#print axioms`; Rocq:
  `bin/cc-model-check.sh`, no axiom but the idealizations), and WP proofs re-run under
  the identified Frama-C. A rigorous English argument is semiformal at best: mark
  the gap.
- **Dependencies are normative.** A component cannot be PASS while a dependency is
  not PASS. The roll-up enforces it; the evaluator does not argue around it.
- **Do not inflate verdicts.** An honest FAIL or INCONCLUSIVE with a precise
  remediation is the useful output. The overall verdict of a run of this driver is
  FAIL or INCONCLUSIVE, never PASS, because some caps no decision of the project
  lifts (`cc7-sl/references/decisions.md`).
- **Recommend a smaller TOE.** If the TSF is large or monolithic, say early that
  ADV_INT.3, ADV_SPM.1 and ADV_FSP.6 will be out of reach, and recommend a narrower
  boundary (`/cc --dir=<subdir>`); the boundary itself is decision `H1`, the human's.
- **Re-run, never accept a log.** A figure quoted from a ledger of the overlay is a
  claim; the evaluator re-runs the recipe and cites its own output under `repro/`.
- Be specific: cite work units by identifier ("AVA_VAN.5-4 fails because …"), never
  generically.

## 5. Reference files

- `references/eal7-package.md`: the 26 components by class, the dependency table,
  the deliverables checklist, the attack-potential pointers. Read at Step 1, and
  again at Step 5 for the attack-potential factors.
- `references/dependencies-eal7.tsv`: the 47 edges (`component`, `depends_on`,
  `part3_edge`). Consult to order Step 3 and when a component's verdict depends on
  another's.
- `references/workunits-eal7.tsv`: the 210-row denominator (`work_unit`,
  `component`, `class`, `source`). Consult to build the tracking view (Step 1) and
  to check that every row has a verdict.
- `references/derived-methods.md`: one method per derived work unit, 34 in all.
  Consult for ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3, whose CEM search finds
  no work unit.
- `cc7-sl/references/report-format.md` (in the sibling `cc7-sl` skill): every
  format of the evaluation's records. Consult before writing any ledger row,
  record, ETR, readiness report, gap register or sign-off sheet.
