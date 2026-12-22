These methods are the driver's own and no scheme has approved them: the CEM refers to the scheme for these sub-activities, and this process has no scheme.

Residual `R-DERIVED` says the same in every report.

CEM:2022 gives no work units for ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3: it
restates their CC:2022 Part 3 elements and refers to the scheme. Each Part 3
element of these four components is therefore one derived work unit of the
denominator (`workunits-eal7.tsv`, source `DERIVED:Part3`), named by the element,
and has one method below. The element is cited by identifier and paraphrased; its
wording is in `cc-specs/text/CC2022-P3.txt`. Where the CEM has a work unit for the
same requirement in the component one level below (ADV_FSP.5, ADV_TDS.5, ATE_DPT.3,
ATE_IND.2), the method is modelled on it and names it; read that work unit in
`cc-specs/text/CEM2022.txt` before applying the method. Where the element is new at
this level (the formal ones), the method names the oracle the evaluator re-runs.

Every method has the same fields: Element, Modelled on, Input, Procedure, PASS,
FAIL, INCONCLUSIVE, Plane. The verdict is recorded in the format of
`cc7-sl/references/report-format.md`; a plane `MODEL`, `PROOF` or `EXEC` needs a
`Re-run:` file under `repro/`. Rules that hold for all of them:

- A derived row of ADV_FSP.6 or ADV_TDS.6 is never on plane `EXEC` or `CONFIG`; a
  method for a formal-correspondence element (ADV_FSP.6.2C, ADV_FSP.6.9C,
  ADV_TDS.6.8C, ADV_TDS.6.10C) accepts only `MODEL` (or `PROOF` where it says so).
- An ATE row is on plane `EXEC` or `DOC`: a WP proof is not a test.
- A model re-run is the command of `oracles.model` of `toe.json`, by the
  model's language (`model_language`; absent, `lean`):

  | Language | Re-run | Allowed axioms |
  |---|---|---|
  | Lean | `lake build` in the model directory, then `#print axioms` on each cited theorem | `propext`, `Classical.choice`, `Quot.sound` and the axioms named in the model's `IDEALIZATIONS.md` |
  | Rocq | `bin/cc-model-check.sh PREFIX-formal` (the build from the sources, `Print Assumptions` on every `[thm]`, `rocqchk`), under the identity of `repro/model-identity.txt` | none but the idealizations of `IDEALIZATIONS.md`, a logical axiom of the standard library only as one, with its own `H3.<n>` |

  "Re-run `lake build` and `#print axioms`" below means this re-run.
- **Depth format 2** (a model with the forms `relates` and `performs`,
  `ABSTRACTIONS.tsv` and `RELIES.tsv`; `cc7-sl/references/report-format.md`)
  adds evidence to read in the methods of ADV_FSP.6.2C, 6.5C, 6.6C and
  ADV_TDS.6.8C, 6.10C below; **no element gets a new FAIL condition**.
  A WP re-run uses a recipe of the `wp` oracles of `toe.json`, under the tool
  identity of `repro/tool-identity.txt`.

## ADV_FSP.6

### ADV_FSP.6.1C
Element: the functional specification represents the whole TSF.
Modelled on: CEM work unit ADV_FSP.5-1, which examines the same requirement
  one level below.
Input: evidence/ADV/ADV_FSP.md (the TSFI home lines); the design
  decomposition staged for ADV_TDS.6; the boundary of toe.json.
Procedure:
  1. List the parts of the TSF inside the boundary, from the design.
  2. For each part, find a TSFI that reaches it, or a stated reason why it
     has no interface.
  3. Re-run the oracle that lists the entry points of the built TOE
     (exported symbols, registered handlers) and check that each one is
     under a TSFI.
PASS: every part maps to a TSFI or has a reason the evaluator accepts, and
  no entry point lies outside the TSFI list.
FAIL: the specification was examined and a part of the TSF or an entry
  point is not represented.
INCONCLUSIVE: the functional specification or the design is absent.
Plane: DOC, with the re-run of step 3 cited.

### ADV_FSP.6.2C
Element: the TSFIs are described in a formal style.
Modelled on: CEM work unit ADV_FSP.5-2, which checks a semiformal presentation;
  the formal style is new at this level.
Input: evidence/ADV/ADV_FSP.md; the formal presentation it points to (the model's
  definitions of the TSFIs in the model directory, or an ACSL contract per TSFI
  in the overlay).
Procedure:
  1. For each TSFI home line, find its formal description: a definition of the model or
     structure with a theorem about it, or an ACSL contract.
  2. Re-run `lake build` on the model and `#print axioms` on the cited theorems;
     for an ACSL description, re-run its WP recipe.
  3. Check that the notation has a defined semantics (Lean 4 or Rocq, ACSL), not prose
     shaped like a formula. In a model of the depth format an `opaque` contract is
     prose shaped like a formula: a TSFI whose only formal description is the
     `opaque` contract of a key of its `keys:` cell fails, **unless** it has an ACSL
     contract in the overlay cited by a catalogue row; while some TSFI line has no
     `keys:` cell, any such `opaque` contract in the boundary fails it. A `codes`
     contract describes the results only, and the record says so.
  4. In depth format 2, a `relates` or `performs` contract **of a function that
     is a TSFI** is a formal description of it (an `opaque` one is treated as in
     step 3); a contract of an internal function is evidence about the design
     (ADV_TDS), not a description of a TSFI.
PASS: every TSFI has a formal description that builds (or is proved) with only
  the allowed axioms.
FAIL: a TSFI is described only in prose or semiformally, or only by an `opaque`
  contract (above), or its formal description does not build or rests on an axiom
  that is not allowed; or `bin/cc-lint.sh --depth PREFIX` prints a FAIL (the oracle
  is absent).
INCONCLUSIVE: the functional specification or the formal presentation is absent.
Plane: MODEL, or PROOF for a TSFI described by an ACSL contract; never EXEC or CONFIG.

### ADV_FSP.6.3C
Element: the purpose and the method of use of every TSFI are described.
Modelled on: CEM work units ADV_FSP.5-3 (purpose) and ADV_FSP.5-4 (method of use).
Input: evidence/ADV/ADV_FSP.md.
Procedure:
  1. For each TSFI home line, find a statement of what the interface is for.
  2. Find how it is used: the calling convention, the order of calls, the
     preconditions a caller must meet.
PASS: every TSFI has both, specific enough for a tester to call it.
FAIL: a TSFI lacks its purpose or its method of use.
INCONCLUSIVE: the functional specification is absent.
Plane: DOC.

### ADV_FSP.6.4C
Element: every parameter of every TSFI is identified and described.
Modelled on: CEM work units ADV_FSP.5-6 (identification) and ADV_FSP.5-7
  (description).
Input: evidence/ADV/ADV_FSP.md; the implementation representation (the pristine
  C under `source_dir`).
Procedure:
  1. For each TSFI, list the parameters the specification gives.
  2. Compare with the parameters of the interface in the C (the prototype, the
     message or structure it reads).
  3. Check that each parameter's meaning, range and constraints are stated.
PASS: the lists agree and every parameter is described.
FAIL: a parameter is missing, wrong or undescribed.
INCONCLUSIVE: the functional specification is absent.
Plane: DOC.

### ADV_FSP.6.5C
Element: every action of every TSFI is described.
Modelled on: CEM work unit ADV_FSP.5-8.
Input: evidence/ADV/ADV_FSP.md; the design staged for ADV_TDS.6; the C.
Procedure:
  1. For each TSFI, list the actions the specification gives, SFR-related
     behaviour first.
  2. Check them against the design of the modules the TSFI reaches and against
     the C, looking for an action the specification omits.
  3. In depth format 2, a `relates` or `performs` contract of the TSFI lists its
     results with their conditions: compare them with the actions found.
PASS: every action the TSF performs through the TSFI is described.
FAIL: an action is missing or described wrongly.
INCONCLUSIVE: the functional specification or the design is absent.
Plane: DOC.

### ADV_FSP.6.6C
Element: every direct error message that an invocation of a TSFI can produce is
  described.
Modelled on: CEM work units ADV_FSP.5-9 and ADV_FSP.5-10.
Input: evidence/ADV/ADV_FSP.md; the C.
Procedure:
  1. For each TSFI, list the error results the specification gives (return
     codes, error replies, logged errors) and their meaning.
  2. Search the C paths of the interface for every error result it can return.
  3. In depth format 2, a `relates` or `performs` contract of the TSFI lists its
     results with their conditions: compare them with the error results found in
     the C.
PASS: every error result reachable from the TSFI is described, with its meaning.
FAIL: an error result of the C is missing from the specification, or described
  wrongly.
INCONCLUSIVE: the functional specification is absent.
Plane: DOC.

### ADV_FSP.6.7C
Element: every error message contained in the TSF implementation is described.
Modelled on: CEM work unit ADV_FSP.5-11.
Input: evidence/ADV/ADV_FSP.md; the C of the TSF.
Procedure:
  1. Re-run a search of the TSF's C for its error results (error codes,
     error strings, error-logging calls) and store the list under `repro/`.
  2. Check that each one is described in the specification, whether or not a
     TSFI produces it.
PASS: every error result of the implementation is described.
FAIL: an error result of the implementation is not described.
INCONCLUSIVE: the functional specification is absent.
Plane: DOC, with the re-run of step 1 cited.

### ADV_FSP.6.8C
Element: each error message of the implementation that is not tied to a TSFI has
  a rationale for why it is not.
Modelled on: CEM work unit ADV_FSP.5-12.
Input: evidence/ADV/ADV_FSP.md; the list of step 1 of ADV_FSP.6.7C.
Procedure:
  1. Take the error results of the implementation that no TSFI produces.
  2. For each, find the rationale and check it against the C (dead code,
     internal consistency check, unreachable under the boundary).
PASS: every such error result has a rationale the C bears out.
FAIL: a rationale is missing, or the C contradicts it (a TSFI does reach it).
INCONCLUSIVE: the functional specification is absent.
Plane: DOC.

### ADV_FSP.6.9C
Element: the formal presentation of the functional specification describes the
  TSFIs in a formal style, with explanatory text where it helps.
Modelled on: none: the formal presentation is new at this level; ADV_FSP.5-2 is
  read for what "presentation" covers.
Input: evidence/ADV/ADV_FSP.md; the formal presentation (the model, or ACSL
  contracts in the overlay).
Procedure:
  1. Check that the formal presentation covers the TSFIs of the home lines, one
     formal object per TSFI.
  2. Re-run `lake build` and `#print axioms` on the theorems that state the
     TSFIs' behaviour (or the WP recipe of their contracts).
  3. Check that the explanatory text agrees with the formal objects and adds no
     behaviour they do not state.
PASS: the formal presentation covers every TSFI, builds or is proved with only
  the allowed axioms, and the text agrees with it.
FAIL: a TSFI is missing from the formal presentation, a proof does not build, or
  the text claims what the formal object does not state.
INCONCLUSIVE: the formal presentation is absent.
Plane: MODEL, or PROOF for ACSL contracts; never EXEC or CONFIG.

### ADV_FSP.6.10C
Element: the tracing shows that the SFRs trace to TSFIs.
Modelled on: CEM work unit ADV_FSP.5-13.
Input: evidence/ASE/ST.md (the SFR home lines); evidence/ADV/ADV_FSP.md;
  traceability-matrix.tsv.
Procedure:
  1. Run `bin/cc-lint.sh PREFIX-cc7` and keep its C-C18 lines (every SFR and
     TSFI home id in the matrix).
  2. For each SFR, check that the TSFIs it traces to can enforce it.
PASS: every SFR traces to at least one TSFI that bears on it.
FAIL: an SFR traces to no TSFI, or to TSFIs unrelated to it.
INCONCLUSIVE: the ST, the functional specification or the matrix is absent.
Plane: DOC, with the linter output cited.

### ADV_FSP.6.1E
Element: the evaluator confirms that the information provided meets every
  content and presentation requirement of the component.
Modelled on: the CEM action ADV_FSP.5.1E, whose work units are ADV_FSP.5-1 to
  ADV_FSP.5-13.
Input: the records of ADV_FSP.6.1C to ADV_FSP.6.10C.
Procedure:
  1. Check that each content and presentation row of the component has a
     verdict in the ledger.
  2. Take the worst of them (FAIL, then INCONCLUSIVE, then PASS).
PASS: every content and presentation row is PASS.
FAIL: one of them is FAIL.
INCONCLUSIVE: none is FAIL and one is not PASS.
Plane: DOC.

### ADV_FSP.6.2E
Element: the evaluator determines that the functional specification is an
  accurate and complete instantiation of the SFRs.
Modelled on: CEM work units ADV_FSP.5-14 (complete) and ADV_FSP.5-15 (accurate).
Input: evidence/ASE/ST.md; evidence/ADV/ADV_FSP.md; the model.
Procedure:
  1. For each SFR, find the TSFI behaviour that realises each of its elements.
  2. Check that no TSFI behaviour contradicts an SFR, and that the formal
     description of the TSFIs implies the SFR where the SFR is stated in the model
     (re-run the theorem).
PASS: every SFR is realised by the specification and nothing in it contradicts
  an SFR.
FAIL: an SFR element is not realised, or is contradicted.
INCONCLUSIVE: the ST or the functional specification is absent.
Plane: DOC, or MODEL when step 2 re-ran a theorem; never EXEC or CONFIG.

## ADV_TDS.6

### ADV_TDS.6.1C
Element: the design describes the structure of the TOE in subsystems.
Modelled on: CEM work unit ADV_TDS.5-1.
Input: evidence/ADV/ (the design document); the boundary of toe.json.
Procedure:
  1. List the subsystems the design gives.
  2. Check that together they cover the whole TOE inside the boundary.
PASS: the TOE is described as a set of subsystems that covers it.
FAIL: part of the TOE belongs to no subsystem.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.2C
Element: the design describes the TSF in modules, each designated SFR-enforcing,
  SFR-supporting or SFR-non-interfering.
Modelled on: CEM work units ADV_TDS.5-2 and ADV_TDS.5-3.
Input: the design document; the C of the TSF.
Procedure:
  1. List the modules and their designations.
  2. Check that every translation unit of the TSF in the C belongs to a module.
  3. Check each designation against what the module does.
PASS: the whole TSF is in modules, each with a designation the evaluator accepts.
FAIL: part of the TSF is in no module, or a designation is wrong.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.3C
Element: the design identifies every subsystem of the TSF.
Modelled on: CEM work unit ADV_TDS.5-4.
Input: the design document.
Procedure:
  1. List the subsystems that contain TSF modules.
  2. Check that each is identified as a subsystem of the TSF.
PASS: every TSF subsystem is identified.
FAIL: a subsystem holding TSF modules is not identified.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.4C
Element: each TSF subsystem has a semiformal description, with explanatory text
  where it helps.
Modelled on: CEM work units ADV_TDS.5-5 (the notation is defined), ADV_TDS.5-6
  (the role in enforcing the SFRs) and ADV_TDS.5-7 (non-interfering subsystems).
Input: the design document.
Procedure:
  1. Check that the semiformal notation is defined or referenced.
  2. For each TSF subsystem, check its description in that notation and its role
     in enforcing the SFRs.
PASS: every TSF subsystem is described semiformally, with its role.
FAIL: a subsystem is described only informally, or its role is missing.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.5C
Element: the interactions among all TSF subsystems are described.
Modelled on: CEM work unit ADV_TDS.5-8.
Input: the design document; the C.
Procedure:
  1. List the interactions the design gives (calls, shared data, messages).
  2. Check them against the calls and shared state between subsystems in the C.
PASS: every interaction of the C is described.
FAIL: an interaction is missing or described wrongly.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.6C
Element: the design maps the TSF subsystems to the TSF modules.
Modelled on: CEM work units ADV_TDS.5-9 (complete) and ADV_TDS.5-10 (accurate).
Input: the design document.
Procedure:
  1. Check that every module is mapped to a subsystem and every subsystem to
     its modules.
  2. Check that the mapping agrees with the descriptions of both.
PASS: the mapping is complete and accurate.
FAIL: a module or subsystem is unmapped or mapped wrongly.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.7C
Element: each module is described semiformally: its purpose, its interactions,
  its interfaces with their return values, and the interfaces of other modules it
  calls, with explanatory text where it helps.
Modelled on: CEM work units ADV_TDS.5-11 (purpose and relationships) and
  ADV_TDS.5-12 (interfaces).
Input: the design document; the C.
Procedure:
  1. For each module, check the five parts of its description.
  2. Compare its interfaces, return values and called interfaces with the C.
PASS: every module is described in full and agrees with the C.
FAIL: a part is missing, or disagrees with the C.
INCONCLUSIVE: the design is absent.
Plane: DOC.

### ADV_TDS.6.8C
Element: the formal specification of the TSF subsystems describes the TSF in a
  formal style, with explanatory text where it helps.
Modelled on: none: the formal specification of the subsystems is new at this
  level.
Input: the design document; the modules of the model it names as the formal
  specification of each subsystem.
Procedure:
  1. Check that every TSF subsystem has a formal specification: modules of the model
     with their definitions and theorems.
  2. Re-run `lake build` and `#print axioms` on the theorems of each.
  3. Check that the explanatory text agrees with the formal objects.
  4. In a model of the depth format, the design document names for each subsystem
     the `C<n>` lines it corresponds to; read the depth report (`bin/cc-lint.sh
     --depth PREFIX`). The floor is necessary, not sufficient: still read what the
     members say, with the `shape` lines.
  5. In depth format 2, read the `unbounded` count of the `shape` lines (members
     whose result is unbounded) and the `carriers` lines of the properties of
     each subsystem's components.
PASS: every subsystem is specified formally, builds with only the allowed axioms,
  and the text agrees.
FAIL: a subsystem has no formal specification, or it does not build, or rests on
  an axiom that is not allowed; or one of its components inside the boundary has a
  `DEBT C-D4` line (`no-invariant`, `no-members`, `no-functional`) or a `DEBT C-D5`
  line (`unspecified`, `no-safety`); or `bin/cc-lint.sh --depth PREFIX` prints a
  FAIL (the oracle is absent).
INCONCLUSIVE: the design or the formal specification is absent.
Plane: MODEL; never EXEC or CONFIG.

### ADV_TDS.6.9C
Element: the mapping shows that every TSFI traces to the design behaviour it
  invokes.
Modelled on: CEM work unit ADV_TDS.5-13.
Input: evidence/ADV/ADV_FSP.md; the design document; traceability-matrix.tsv
  (the `tsfi` and `module_c` columns).
Procedure:
  1. For each TSFI home line, find the modules it invokes in the mapping and in
     the matrix.
  2. Check, on the C, that the TSFI's entry point reaches those modules.
PASS: every TSFI maps to the behaviour it invokes.
FAIL: a TSFI is unmapped or mapped to modules it does not reach.
INCONCLUSIVE: the functional specification, the design or the matrix is absent.
Plane: DOC.

### ADV_TDS.6.10C
Element: the proof of correspondence between the formal specifications of the
  subsystems and of the functional specification shows that all behaviour in the
  design correctly and completely refines the TSFI that invokes it.
Modelled on: none: a proof of correspondence is new at this level.
Input: the theorems of the model the design names as the refinement proofs; the formal
  presentation of ADV_FSP.6.9C.
Procedure:
  1. For each TSFI, find the refinement theorem that relates it to the formal
     specifications of the subsystems it invokes.
  2. Re-run `lake build` and `#print axioms` on each.
  3. Check that the theorem states refinement in both senses the element asks
     for: correct (no behaviour the TSFI does not allow) and complete (all the
     behaviour it requires). The prelude's theorems (`call_preserves`,
     `init_reachable`, `steps_reachable`) and a member contract are not refinement
     theorems: `call_preserves` is conditional on `[def]` contracts and gives one
     sense only.
  4. In depth format 2, the `implies` rows of `RELIES.tsv` and the `performs`
     members are evidence on plane `MODEL` that a function-level relation agrees
     with the design; they are no refinement proof of the C.
PASS: every TSFI has a refinement theorem that builds with only the allowed
  axioms and states both senses.
FAIL: a theorem is missing, does not build, rests on an axiom that is not
  allowed, or states less than refinement.
INCONCLUSIVE: the formal specifications or the proofs are absent.
Plane: MODEL; never EXEC or CONFIG.

### ADV_TDS.6.1E
Element: the evaluator confirms that the information provided meets every
  content and presentation requirement of the component.
Modelled on: the CEM action ADV_TDS.5.1E, whose work units are ADV_TDS.5-1 to
  ADV_TDS.5-13.
Input: the records of ADV_TDS.6.1C to ADV_TDS.6.10C.
Procedure:
  1. Check that each content and presentation row of the component has a
     verdict in the ledger.
  2. Take the worst of them (FAIL, then INCONCLUSIVE, then PASS).
PASS: every content and presentation row is PASS.
FAIL: one of them is FAIL.
INCONCLUSIVE: none is FAIL and one is not PASS.
Plane: DOC.

### ADV_TDS.6.2E
Element: the evaluator determines that the design is an accurate and complete
  instantiation of all the SFRs.
Modelled on: CEM work units ADV_TDS.5-14 (complete) and ADV_TDS.5-15 (accurate).
Input: evidence/ASE/ST.md; the design document; traceability-matrix.tsv.
Procedure:
  1. For each SFR, find the modules that realise it, through its TSFIs.
  2. Check that the design behaviour of those modules realises the SFR and that
     no module contradicts it.
PASS: every SFR is realised by the design and nothing in it contradicts an SFR.
FAIL: an SFR is not realised, or is contradicted.
INCONCLUSIVE: the ST or the design is absent.
Plane: DOC; never EXEC or CONFIG.

## ATE_DPT.4

### ATE_DPT.4.1C
Element: the analysis of the depth of testing shows the correspondence between
  the tests of the test documentation and the TSF subsystems and modules of the
  design.
Modelled on: CEM work units ATE_DPT.3-1 to ATE_DPT.3-5.
Input: the test documentation and the depth analysis under evidence/ATE/; the
  design document.
Procedure:
  1. For each subsystem and each module interface, find the tests the analysis
     maps to it.
  2. Read the tests' plans, steps and expected results and check that they
     exercise the behaviour they are mapped to.
PASS: the correspondence is given and each mapped test exercises its target.
FAIL: the analysis maps tests to behaviour they do not exercise.
INCONCLUSIVE: the test documentation, the analysis or the design is absent.
Plane: DOC.

### ATE_DPT.4.2C
Element: the analysis shows that every TSF subsystem of the design has been
  tested.
Modelled on: CEM work unit ATE_DPT.3-6.
Input: the depth analysis; the design document.
Procedure:
  1. List the TSF subsystems of the design.
  2. Check that each has at least one test in the analysis, covering its
     behaviour and its interactions.
PASS: every subsystem is tested.
FAIL: a subsystem, or one of its interactions, is untested.
INCONCLUSIVE: the analysis or the design is absent.
Plane: DOC.

### ATE_DPT.4.3C
Element: the analysis shows that every module of the design has been tested.
Modelled on: CEM work unit ATE_DPT.3-7, which asks it of module interfaces.
Input: the depth analysis; the design document.
Procedure:
  1. List the modules of the design.
  2. Check that each module, not only its interface, has tests in the analysis.
PASS: every module is tested.
FAIL: a module is untested.
INCONCLUSIVE: the analysis or the design is absent.
Plane: DOC.

### ATE_DPT.4.4C
Element: the analysis shows that the TSF operates as its implementation
  representation says.
Modelled on: none: testing against the implementation representation is new at
  this level.
Input: the depth analysis; the test oracles of toe.json; the C.
Procedure:
  1. Find, in the analysis, the tests that target the implementation
     representation (paths, branches, error results of the C).
  2. Re-run them through the `tests` oracles of toe.json on the compiled TOE and
     store the output under `repro/`.
  3. Compare the actual results with the expected ones and with the C.
PASS: the tests cover the implementation representation and the re-run gives
  the expected results.
FAIL: a re-run result differs from the expected one, or the analysis leaves part
  of the implementation untargeted.
INCONCLUSIVE: the analysis or a runnable test suite is absent.
Plane: EXEC (a WP proof does not discharge a test element).

### ATE_DPT.4.1E
Element: the evaluator confirms that the information provided meets every
  content and presentation requirement of the component.
Modelled on: the CEM action ATE_DPT.3.1E, whose work units are ATE_DPT.3-1 to
  ATE_DPT.3-7.
Input: the records of ATE_DPT.4.1C to ATE_DPT.4.4C.
Procedure:
  1. Check that each content and presentation row of the component has a
     verdict in the ledger.
  2. Take the worst of them (FAIL, then INCONCLUSIVE, then PASS).
PASS: every content and presentation row is PASS.
FAIL: one of them is FAIL.
INCONCLUSIVE: none is FAIL and one is not PASS.
Plane: DOC.

## ATE_IND.3

### ATE_IND.3.1C
Element: the TOE is suitable for testing.
Modelled on: CEM work units ATE_IND.2-1 (the test configuration is the evaluated
  one) and ATE_IND.2-2 (installed properly, in a known state).
Input: the ST; the preparative procedures; the build recipe of toe.json.
Procedure:
  1. Build and install the TOE in the configuration of the ST, following the
     preparative procedures, and store the log under `repro/`.
  2. Check that the result is in a known state and matches the evaluated
     configuration.
PASS: the TOE builds, installs and reaches a known state in the evaluated
  configuration.
FAIL: it cannot be brought to the evaluated configuration.
INCONCLUSIVE: the TOE, its build recipe or the procedures are absent.
Plane: EXEC.

### ATE_IND.3.2C
Element: the developer provides resources equivalent to those used in its own
  functional testing.
Modelled on: CEM work unit ATE_IND.2-3.
Input: the test documentation; the test environment the developer provides.
Procedure:
  1. List the resources the developer's tests use (harnesses, fixtures, tools,
     configurations).
  2. Check that each is provided and is the one the tests were run with.
PASS: an equivalent set of resources is provided.
FAIL: a resource is missing or differs.
INCONCLUSIVE: the test documentation or the resources are absent.
Plane: DOC.

### ATE_IND.3.1E
Element: the evaluator confirms that the information provided meets every
  content and presentation requirement of the component.
Modelled on: the CEM action ATE_IND.2.1E, whose work units are ATE_IND.2-1 to
  ATE_IND.2-3.
Input: the records of ATE_IND.3.1C and ATE_IND.3.2C.
Procedure:
  1. Check that each content and presentation row of the component has a
     verdict in the ledger.
  2. Take the worst of them (FAIL, then INCONCLUSIVE, then PASS).
PASS: both rows are PASS.
FAIL: one of them is FAIL.
INCONCLUSIVE: none is FAIL and one is not PASS.
Plane: DOC.

### ATE_IND.3.2E
Element: the evaluator runs all the tests of the test documentation to verify the
  developer's results.
Modelled on: CEM work units ATE_IND.2-4 and ATE_IND.2-5, which run a sample; at
  this level every test is run.
Input: the test documentation; the TOE of ATE_IND.3.1C.
Procedure:
  1. Re-run every developer test through the `tests` oracles of toe.json and
     store the output under `repro/`.
  2. Compare each actual result with the developer's expected and recorded
     results.
PASS: every test was run and every result agrees.
FAIL: a result differs from the developer's.
INCONCLUSIVE: the test documentation or the TOE is absent, or a test cannot be
  run.
Plane: EXEC.

### ATE_IND.3.3E
Element: the evaluator tests the TSF to confirm that the whole TSF operates as
  specified.
Modelled on: CEM work units ATE_IND.2-6 to ATE_IND.2-11, which devise and run a
  test subset; at this level the independent tests cover the entire TSF.
Input: evidence/ADV/ADV_FSP.md (the TSFIs); the ST; the TOE. The independent
  tester does not read the developer's tests while devising its own, nor the C.
Procedure:
  1. Devise independent tests from the documented surface, covering every TSFI
     and every SFR, and document them so they can be repeated.
  2. Run them on the compiled TOE; store the plan and the output under `repro/`.
  3. Compare the actual results with the behaviour the specification states.
PASS: the independent tests cover the whole TSF and every result agrees with the
  specification.
FAIL: a result contradicts the specification.
INCONCLUSIVE: the TOE or the functional specification is absent, or part of the
  TSF could not be tested.
Plane: EXEC.
