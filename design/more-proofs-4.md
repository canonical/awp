Status: design plan, 2026-12-18, fourth version. Nothing here is implemented.
It stands alone: it restates the diagnosis and the whole design, and it
replaces the three earlier plans of the same day. Citations were re-read in
the tree at commit `72326ff` and in the untracked `dqlite-analysis-formal/`.
What was executed for this document, and what was not, is in §9.

Paths: `skills/` is `templates/common/skills/`, `c-skills/` is
`templates/c/skills/`, `bin/` is `templates/common/tools/bin/`. The `/cc`
command is `templates/c/commands/cc.md`. In a generated project the skills
are under `config/skills/`.

# More proofs: a model of the system, and who vouches for what it says

The `cc` driver produced, for dqlite, a model that covers every function and
proves almost nothing about what the functions do together. Raft is the
visible case: 278 contracts, no protocol state, no invariant. The cause is
not the author of the model. Every rule, prompt and gate of steps 1 to 3 and
of the evaluation measures **breadth** (one contract per function, one
module per section, clean axioms); none measures **depth** (what a contract
says, which system properties are proved, whether the stated intent is
covered).

This plan adds, for any C code base and for Lean and Rocq alike:

1. an intent whose components and properties have identities (`C<n>`,
   `P<n>`), and a place where a person supplies the specification a project
   relies on without restating it;
2. a **pinned prelude** per language (transition system, `Reachable`, six
   contract forms that carry the proof that they say something, three
   generic theorems), so that the form of a contract is a datum the prover
   computes and not a name the author chose;
3. a **system layer** written by a session that is never given the outline,
   audited before any contract is written, and frozen afterwards;
4. depth rules tied to the `P<n>` lines, computed by a lexer and a typed
   reader, reported as *debt* that never blocks;
5. three **judges** for what no rule can compute: the person who approves
   the `P<n>` lines, a code-blind auditor who compares each formal statement
   with its line, and a person who reads the statements (a new decision,
   `H8`), each with a place in the gates, the decisions and the ETR;
6. a bounded link from the system layer to the C in step 3, with a frame
   obligation that is proved by WP or named as an assumption;
7. a visible effect in the evaluation: two residuals, a depth table, and two
   ledger rows that cannot be `PASS` against the depth report.

**What it does not promise.** No mechanical rule can tell whether a formal
statement means what an English line says; §2 lists what the rules compute
and what they leave to the judges, and a model built to satisfy the rules
alone still satisfies them (§3.5, measured). Without a reference
specification that a person places, the consensus component of dqlite stays
*unspecified* and the result is debt that names it. With one, the expected
proved set is local invariants of one node; election safety and log matching
are expected to remain debt. No component verdict changes in version 1 of
the evaluation (§1.3).

## §1 Diagnosis

### 1.1 What the dqlite model holds

Recomputed from the files of `dqlite-analysis-formal/` for this document.

| Measure | Value |
|---|---|
| Contracts in the model | 1215 (`total_count`, `Dqlite/Contracts.lean`) |
| `[thm]` contracts (`.proved`) | 129 (10.6 %) |
| `[def]` built by `Contract.eff "<name>"` alone | 912 (75 %): 341 inline, 571 through `effs` |
| `[def]` that also bound the return codes | 174 (1215 − 129 − 912) |
| Raft core (`effRaftA`, `B`, `C` of `Contracts/Eff5.lean`) | 99 + 85 + 94 = 278, all `Contract.eff` |
| Raft test fixture (`effFixtureA`, `B`) | 73 + 64 = 137, all `Contract.eff` |
| Lean text | 2933 lines, 293 `theorem` lines |
| Files that define a transition system or `Reachable` | 0 |
| Names the README grades (`readme_grades` of `bin/cc-lint.sh`) | 36 (30 `thm`, 8 `def`); 175 for `examples/cc/apparmor/lean` (88, 84, 4 `assumed`); 3 for the skeleton |

A `[def]` contract is (`Dqlite/Core.lean`)

```lean
def eff (n : String) : Contract := ⟨n, fun P => P.env n, fun P => P.effect n, .stated⟩
```

for an uninterpreted `P : Platform`: "`P.env "recvAppendEntries"` implies
`P.effect "recvAppendEntries"`". The outline's description is not in the
model, only the name. Such a contract cannot be transcribed to ACSL and no
code can violate it. The names `eff`, `rets`, `both`, `proved` are this
author's: `model-authoring.md` gives `Contract` as "a structure such as …
(refined as the model needs)", so a rule that recognises a constructor by
its name measures nothing. The proved part is real and local (byte order,
codecs, queues). The section modules say why the rest is thin ("The
documentation does not describe the detailed states of a node"; "The
documented intent is availability only"). The auditor passed the model,
correctly: every check it has is met.

### 1.2 Root causes in the skills

| # | Cause | Where |
|---|---|---|
| RC1 | The intent is prose: no property has an identity, so nothing can check later that it was formalised. C-B1 fails only when section 6 is exactly `Not stated in the documentation.` | `skills/cleanroom-sl/references/architecture-outline.md` |
| RC2 | Protocol-level intent is in no admissible source: a project that says "replication follows Raft" does not restate Raft's safety properties, and no step asks a person for the reference | `barrier.md`; `prompts/intent-reviewer.md` |
| RC3 | The outline is flat (C-O0 allows `fun` and `oddities`); nothing says which functions share state. Purpose words are banned, rightly | `outline-format.md` |
| RC4 | The authoring rules define breadth only; the contract structure is left to the author | `model-authoring.md`, `model-authoring-rocq.md` (*Layout*) |
| RC5 | No gate measures depth: the auditor re-runs four checks (build, axioms, counts, idealizations); `bin/cc-lint.sh` has no rule on the model's content; `bin/cc-model-check.sh` is the machine gate of a Rocq model only | `model-authoring.md` (*The auditor*) |
| RC6 | One session reads the whole outline and must account for every key, so its budget goes to enumeration | `templates/c/commands/cc.md` (phase 2) |
| RC7 | Step 3 has nothing to enforce: kind K2 (state machine, ghost mirror) exists and the model supplies no state machine; a theorem "about the model alone" is K6 | `c-skills/model-acsl-sl/references/obligation-kinds.md` |
| RC8 | The evaluation checks presence: ADV_FSP.6.2C passes on "a definition of the model", ADV_TDS.6.8C on "modules of the model with their definitions and theorems" | `skills/cc-eal7/references/derived-methods.md` |
| RC9 | Test code dilutes the scope: `functions-excluded.txt` exists only after the build of step 3 | `outline-format.md` (*The function list*) |

The shallow model is the cheapest one that passes. That is the defect.

### 1.3 Facts of the tree the design must respect

1. **A campaign is frozen to its skill pin; its tools are not.** The pin is
   the oldest commit that contains `config/skills/cleanroom-sl/SKILL.md`
   (`pin()` of `bin/cc-actor.sh`; `barrier.md`, *Launching a code-blind
   actor*). Prompts are read from it with `git show`; "no command advances
   the pin of a live project". The linter is not pinned, so a new gate can
   meet an old prompt. A shallow clone moves the pin: on a repository whose
   second commit updated the skills, `pin()` gives the first commit on the
   full clone and the second on `git clone --depth 1` (run, §9).
2. **`R-SITE` already keeps the components this plan concerns from PASS.**
   It is active "always, in version 1" and, through the dependency map,
   keeps 15 components beside ALC_DVS.2 from PASS, among them ADV_SPM.1,
   ADV_TDS.6 and ADV_FSP.6. A new cap cannot turn a PASS into INCONCLUSIVE.
3. **The roll-up annotates only an own PASS** (`rollup()` of
   `bin/cc-lint.sh`); a cap shows in §D of `SOFT-RESIDUAL.md` (rule C-C16,
   through `CAP_RESIDUAL`) whatever the own verdict.
4. **The linter already refuses a `PASS`** in four rules (C-C5, C-C7, C-C10,
   C-C11), all about *how* a verdict was reached, none about what was
   examined.
5. **`DECISIONS.md` has rows `H1` to `H7`**; C-C17 requires `H1`, `H2`,
   `H4` to `H7` and reads the others when present. `H5` ("the transcriptions
   are faithful", outcome `accepted <commit>`, residual `R-PHI` otherwise,
   stale when its object changes) is the precedent for a person's reading
   that no gate waits for.
6. **The skeleton is small and digest-bound**: a 26-row denominator, an
   architecture without identified lines, one `.lean` file. A copy of it in
   a test is not a git repository, so it has no pin.

## §2 What a mechanical rule can guarantee

Three versions of this plan each stated rules, and three reviews each built
a model that met them and said nothing: name-only contracts under another
name, then a counter with `P s := s ≠ 0`, then a one-bit system on which 278
functions "refine" the action set `fun _ => True`. This is not bad luck. A
rule a program can decide is a property of the *form* of the model; nothing
in a form forces a meaning, and each round found a model with the form and
without the meaning. The plan therefore separates, once, what is computed
from what is judged, and claims nothing more for the first.

### 2.1 Computed (true of every model on which no rule fails)

| | Guarantee | By |
|---|---|---|
| G1 | The form, component, key and system of every contract are what the prover reduces from the constructors of a prelude that is byte-identical to the pinned one. No name chosen by the author counts | C-D0, C-D9 |
| G2 | Nothing is assumed silently: no axiom outside the idealizations, no `sorry`, no Lean constant without a body (`opaque`, `partial`) under a contract or a property | C-D9 |
| G3 | Each form that claims something carries a proof that the claim is not degenerate: a `refines` action set is enabled in a reachable state and leaves out some action; a `functional` specification takes two different values; the system of an `establishes` or `writes` contract has an initial state; an `invariant` predicate holds of every reachable state and fails on some state | the constructors' types; the pair check of C-D9 |
| G4 | A `law` statement is not closed by reduction alone, and names a declaration of the model | probes of C-D9 |
| G5 | The systems and the property statements were written by a session that was not given the outline, and were not changed after their audit | the stage; C-D0 (a digest) |
| G6 | Every count, floor, table and residual in a report equals a recomputation | C-D1, C-C20, C-C16 |

### 2.2 Not computed, by any rule of this plan

| | Question | Why no rule answers it |
|---|---|---|
| N1 | Does the predicate of an `invariant` row say what its `P<n>` line says? | "at most one leader per term" formalised as `fun s => s = true` over `State := Bool` satisfies G1 to G4 |
| N2 | Does a system model its component's lifecycle? | a system with one state bit is a `System` |
| N3 | Does an action set, or a specification function, describe *this* function? | the identity over `Int` takes two values; one action set can be given to every function; a function obtained from `Classical.choice`, an allowed axiom, is uninterpreted and has a body |
| N4 | Are the `P<n>` lines the right properties? | they are English |
| N5 | Is every function that writes a state a member of its system? | not before the C is read, in step 3 |

**A model without a debt line is not thereby a deep model.** §3.5 gives the
measured case. No sentence of the skills, of a report or of the ETR may
present the absence of debt as a result; the depth report ends with a line
that says who judged (below), and the ETR repeats it.

### 2.3 Who judges: three judges, then step 3

| Judge | Answers | Gate | Decision | ETR |
|---|---|---|---|---|
| The person who approves the architecture, with a reference specification where the intent names a protocol or a standard (§3.2) | N4 | existing: C-B5, no Author B without a `human:` row for the text's digest; the approval prompt prints the C-B9 and C-B10 lines | `H2` (existing) | §3 lists every `P<n>` and `X<n>` that no SFR covers |
| The **system auditor**, a code-blind session that is not the author and is given the architecture and the system layer, never the outline (§3.6) | N1, N2, first reading | new, in step 2: no contract session starts until its body says `Auditor: PASS` with one `statement` line per proved property; C-D0 binds the lines to the digest of the system layer | none: it is an agent | §5.2, column `audit` of the statement table |
| A person who reads the **pairs file**: each `P<n>` line beside the type of its theorem and the definitions it rests on (§3.6) | N1, N2, the reading that counts | none: the loop does not wait | new row **`H8`**, bound to the digest of the system layer; while it is not `DECIDED`, cap `H8` and residual `R-STATEMENT` | §5.2, column `H8`, and one fixed sentence |
| Step 3 | N3, N5 | the catalogue: a contract the C does not meet is a `VIOLATION` or a mapping gap; the frame row (§3.8) | — | the catalogue rows cited by ADV_IMP and ATE |

Before step 3, N3 rests on the auditor's sample of contracts and on the
*shape* lines of the depth report (§3.5): 278 members that share one action
set is a line a reader sees.

### 2.4 Principles

1. **Intent first, human-approved.** A system property is proved only if the
   approved architecture states it as a `P<n>` line. No property enters the
   intent from the outline, from the model or from a proof.
2. **Form is computed, not named, and not probed where a witness can be
   demanded.** A form that says something takes the proof that it does as an
   argument of its constructor.
3. **What an author could choose to lower the bar is not the author's.** The
   class of a component and the kind of a property come from approved
   lines; whether the depth rules apply comes from the skill pin.
4. **The systems never see the outline.** By staging, not by instruction.
5. **Everything weaker than a specification is debt, and debt never
   blocks.** It is reported, fed back only where a session can honestly
   remove it, then carried.
6. **No exemption by an agent.** Nothing an agent types removes a debt line
   or shrinks a count: only the debt going away, or a boundary or an
   attestation recorded by a person.
7. **The barrier gains no channel.** Nothing new flows toward the intent,
   and nothing reaches a code-blind session except lines computed from what
   it already has.
8. **Existing campaigns keep running.** No code-blind session is failed by a
   rule its pinned prompt does not explain.
9. **An invariant of the C needs every writer**: proved, or named as an
   assumption in the trusted base.

## §3 Design

### 3.1 The depth format, and legacy

**The marker.** `skills/cleanroom-sl/references/depth-format` holds one
positive integer. The templates ship it in the **last** commit of stage 2
(§7), after the prelude, the readers, the prompts and the launcher changes:
a project generated before that commit has no marker in its pin and is
legacy for ever, including one generated while only part of stage 2 had
landed.

**The depth format of a campaign**, one function shared by the launcher,
`bin/cc-lint.sh` and `bin/cc-model-check.sh` (the same lines in each, as
`decisions_form` is shared today):

| Project root is | Format |
|---|---|
| the top of a git work tree that is not shallow (`git rev-parse --is-shallow-repository` is `false`) | the integer in `<pin>:config/skills/cleanroom-sl/references/depth-format`; `legacy` when the pin has no such file or there is no pin |
| a shallow clone, or no repository (an export, a test copy) | `depth_format` of `PREFIX-cc7/toe.json` when it is an integer; otherwise `legacy` |

`--depth` prints the format with its reason (`depth: 1 (pin 00dee453640c)`,
`depth: 1 (toe.json; shallow repository)`, `depth: legacy (pin 479b9364ec94
has no depth-format)`). The function was run on nine repositories (§9).

- **`toe.json` records it.** `depth_format` is a computed key, pasted from
  `bin/cc-lint.sh --state` like `cleanroom`; `profile_problems` compares it
  with the pin whenever the pin can be read (rule C-C0, C-V8, `--state`). A
  profile written before the key exists is `legacy` and is not a failure
  when the pin says `legacy`. So a campaign cannot become legacy by losing
  its history, and a wrong value is found on any full clone.
- **A shallow clone starts no session of a format-1 campaign**: `start`
  exits 1 with `shallow-repository` (remedy: `git fetch --unshallow`), a
  message and never a hold. A legacy campaign in a shallow clone runs as
  today.
- **A rule belongs to a format.** A rule that can fail the product of a
  code-blind session (C-B8, C-D0, C-D1, C-D9 and any later one) applies only
  to campaigns whose format is at least the one whose prompts explain it. A
  new such rule, or a prelude change an old prompt would contradict, needs
  format 2 and its prompts in the same commit. WARN, debt and INFO lines,
  and rules on files no code-blind session writes (C-V9, C-C20 to C-C22),
  may change freely.

**Which model is measured.**

| Case | Launcher | `--depth` | Evaluation |
|---|---|---|---|
| legacy campaign | as today: no prelude, one author session, no loop | `depth: legacy (<reason>)`, the README grade counts as INFO, `DEBT C-D5 legacy`; no other rule runs, nothing fails | residual `R-DEPTH`, text `legacy: depth not measured`; C-C21, C-C22 and `H8` do not apply |
| format 1, and the architecture of record has no `C<n>` line (a person wrote and approved free prose: the one choice of this table, and only a person's) | the prelude is staged; one contract session, every contract with component `0`; no system session, no loop | `depth: legacy (text without identified lines)`; C-D0 (prelude) and C-D9 (forms, axioms) run; the form counts as INFO | as legacy |
| adopted model (no barrier record) without a prelude | — | `depth: legacy (adopted)` | as legacy |
| adopted model with a prelude | — | all rules; C-D0 accepts any digest of `PRELUDE_DIGESTS` and asks for no system-session record | measured |
| format 1, identified lines | §3.4, §3.7 | all rules | §3.9 |

**C-B8 fails exactly when** the campaign is of format 1 or more, the file
`PREFIX-architecture.next.md` exists, and the current text row of that
candidate names an actor `intent-author-<n>`. Otherwise it warns (`legacy
text`), is not written to `lint-findings.txt` and counts toward no
`rejected:<n>`. A person's candidate only warns.

**`PRELUDE_DIGESTS`** of `bin/cc-lint.sh` lists, per language, the sha256 of
every prelude the templates ever shipped, append-only. C-D0 requires the
model's prelude to be byte-identical to the pin's (`git show <pin>:…`; in an
export, to be in the list) and that digest to be in the list. A test asserts
that the digest of each template file is the last entry of its list. The
Lean prelude must also build under the `lean-toolchain` the author chose:
the file compiles alone under Lean 4.29.1 and 4.32.0 to 4.37.1 (§9); a
probed test builds it under every toolchain a workshop ships.

### 3.2 The intent: identified lines

`skills/cleanroom-sl/references/architecture-outline.md`. The six headings
stay. Home lines, in the convention of `- I<n> —` and `- SFR <id> —`:

| Section | Line | Meaning |
|---|---|---|
| 3 | `- C<n> — <name>: <what it does>` | a component, as the documentation describes it, never a file |
| 3 | `- X<n> — C<m> — <name>: <use the sources make of it>; reference: <path under sources/> \| not supplied` | a protocol, standard, format or algorithm the sources say the component follows |
| 5 | `- C<n> — state: <its states and the events that move it>` \| `none` \| `Not stated in the documentation.` | exactly one per component |
| 6 | `- P<n> — C<m> — safety \| liveness — <name>: <statement>` | one intended property |

Prose may surround the lines; every line still comes from a staged source;
an id is never renumbered or reused. **The class of a component** is
computed from its `state` line: `stateful`, `stateless` (`none`),
`unspecified` (`Not stated`). **The kind of a property** is on its line
because, like the class, it must not be the model author's: a `liveness`
property is outside what this method proves, and an author who could tag a
property `liveness` would remove it from the debt.

| Rule (`--barrier`) | Checks | Severity |
|---|---|---|
| C-B8 | the four kinds of line are well formed, ids unique, every `C<m>` resolves, every `C<n>` has one `state` line, section 6 has at least one `P` | as §3.1 |
| C-B9 | a component whose state is `Not stated`; every component whose state is `none`; a `stateful` component with no `safety` property | WARN |
| C-B10 | an `X` line with `reference: not supplied`, or whose path is not in the current source list | WARN |

A missing reference is shown by C-B10 and by nothing else: it is not debt
and reaches no cap. Its remedy (supply a document) differs from that of
C-B9 (state a lifecycle or a property).

**Reference specifications.** No new admission rule: a file under
`PREFIX-intent/` with a `human:` row for its digest is admissible today.
For a protocol, the reference is the published specification with its
stated safety properties (for dqlite's consensus, the extended Raft paper
and its five properties); the person places it, and the `P<n>` lines an
intent author derives from it are approved with the text.

- `prompts/intent-author.md`: write the four kinds of line; for an `X`
  whose reference is staged, state the lifecycle and the properties the
  reference gives **for the use the project's own documentation makes of
  it**, each `P` naming its source; never state a property of a reference
  that is not staged.
- `prompts/intent-reviewer.md`: a sixth finding class, *Formalisability*
  (a component with `Not stated` or no safety property; a `state: none` the
  sources contradict; a `liveness` tag on a statement of the form "never";
  a `P` with no subject or condition; an `X` without a reference). The
  reviewer still approves nothing.
- `bin/cc-approve.sh PREFIX intent-unreviewed` prints the C-B8 to C-B10
  lines before `Approve …?`.
- The templates ship no reference and no agent fetches one
  (`.kb/cc-corpus.md` §1 is unchanged). `barrier.md` gains one sentence: a
  document supplied for an `X` line exists independently of the campaign;
  it is never a transcription of something an agent of the campaign
  printed.

**No channel from Author B to the person.** What a person needs to know is
linter output: `/cc` prints the C-B9 and C-B10 lines at the end of phase 1,
and the `component`, `DEBT C-D5` and `judged:` lines at the end of phase 2
(they exist only once there is a model). They hold ids and counts.

### 3.3 The outline and the scope

The outline is unchanged: no new key, no change to C-O0. Which function
belongs to which component is stated by its contract (§3.4) and checked
against the C in step 3 (§3.8).

**Excluded names (RC9).** The depth report leaves out the names of
`PREFIX-cc7/repro/functions-excluded.txt`. Because a shorter list means
less debt, no agent types it: after step 3 it comes from the build, as
today; before step 3 it may only be the output of a command stored beside
it (`functions-excluded.cmd`, `.log`), the function extraction of phase 1
over the compile database of the project's own build; without one there is
no early list. A person narrows the scope with `--fresh --dir=<subtree>`.
`--depth` prints `excluded: <n> names (<12 hex>)` and the `O#` row of a
promotion repeats it. The linter cannot prove where a list came from: this
is visibility, and `outline-format.md` says so.

### 3.4 The prelude, the two layers and the two sessions

**The prelude** is one file per language,
`skills/cleanroom-sl/references/prelude/Cleanroom.lean` and `Cleanroom.v`
(Appendices A and B, as compiled), read from the skill pin. Pure Lean 4
core or Rocq `Stdlib`, no axiom. It defines `System` (`State`, `Action`,
`init`, `step`), `Reachable`, `Invariant`, `InductiveInv` with
`invariant_of_inductive`, `Excludes P` (some state does not satisfy `P`),
`Live S` (some state satisfies `init`), `Steps S acts` (zero or more steps
whose actions satisfy `acts`), `Moves S acts` (some action of `acts` is
enabled in a reachable state), `Results` (`void`, `among first rest`,
`unbounded`), and:

| Form | Says of a call of the function | Carries | Counted |
|---|---|---|---|
| `establishes c "key" S res sat` | afterwards the abstract state satisfies `S.init` (a constructor of the component's state) | `sat : Live S` | member |
| `refines c "key" S acts res moves narrows` | the state moves by zero or more steps whose actions satisfy `acts` | `moves : Moves S acts`, `narrows : ∃ a, ¬ acts a` | member |
| `writes c "key" S res sat` | the state moves by zero or more steps of `S`, any of them: the function may write the state and preserves every invariant | `sat : Live S` | member, shown apart |
| `functional c "key" spec varies` | the result equals `spec` of the input | `varies : ∃ a b, spec a ≠ spec b` | — |
| `codes c "key" first rest` | the integer result is one of a non-empty list; nothing else | — | debt C-D8 |
| `opaque c "key"` | nothing but the name | — | debt C-D2 |

with the accessors `form`, `component`, `name`, `system`; **the meaning of
each form as a term step 3 transcribes** (`InitCall`, `RefinesCall`,
`WritesCall`, `FunctionalCall`, `CodesCall`); and three theorems,
`init_reachable`, `steps_reachable`, `call_preserves`: a state made by a
call that satisfies `InitCall` is reachable, and a call that satisfies
`RefinesCall` from a reachable state ends in a state that satisfies every
invariant.

Why the forms are these:

- **Witnesses instead of probes.** A specification that is constant, an
  action set that is everything and a system with no initial state are not
  detected by reduction: the constructor does not type-check without the
  proof of the contrary. A function whose result is one fixed value has a
  `codes` contract, which says exactly that. A specification built on a
  Lean `opaque` constant has no proof of `varies` unless the varying part
  is elsewhere in it; C-D9 also refuses the constant (§3.5).
- **`writes` is the honest weakest member**, and it has a name of its own so
  that it is counted apart. Step 3 gives it a meaning: the function is a
  writer of the state and must preserve the invariants.
- **`establishes` is the base case.** Without it the constructor of a
  component's state runs on memory that satisfies nothing: it could neither
  conform to `refines` (no `pre`) nor stay a non-member (it writes the
  whole footprint), and nobody would prove that the first state satisfies
  `init`.
- **Many steps, not one.** A handler of a real protocol performs several
  actions in a call; with a one-step form the author writes one action per
  function and `step` becomes the code restated.
- **A contract is never `[thm]`.** All six forms are `[def]`: something the
  C may conform to. `call_preserves` is not a refinement proof (§3.9).
- **Limits to state in the authoring references.** `Contract : Type 1`: a
  `functional` whose input or output type holds a `System` or a `Contract`
  is rejected. In Rocq the prelude puts `init`, `step`, `name`, `form`,
  `component`, `system`, `admits`, `opaque`, `codes`, `writes` at the top
  of `<Root>.Cleanroom`: a model declaration of the same short name shadows
  them inside the model (and a pattern variable named `S` is the successor
  of `nat`). A Lean model's root is never named `Cleanroom`. No Rocq
  section module is named `System` (`bin/cc-model-check.sh` step 1 forbids
  `theories/X.v` beside `theories/X/`).

**Two layers.**

- The **system layer** is the prelude, `PROPERTIES.tsv` and every source
  file of the model except the root file, `Contracts/` and the oddities
  module: the section modules ("one module per architecture section", as
  today) and `<Root>/System/<Name>.lean` (`theories/System/<Name>.v`),
  where every `System` value, every specification function the
  architecture's data model determines, and every theorem of
  `PROPERTIES.tsv` are declared. Its files import only the prelude and one
  another (C-D1). Its digest, by the directory-digest rule of `barrier.md`
  over those files, is `systems-sha256`.
- The **contract layer** is the rest: one top-level declaration per outline
  key, of type `Cleanroom.Contract`, whose body is a direct application of
  one of the six constructors to a numeral (the `n` of a `C<n>` line) and a
  **string literal equal to the key** (C names such as `open`, `end`,
  `match`, `init` are keywords or prelude names, so the declaration's own
  name is free); `allContracts` and the count theorem, as today; the
  oddities; the README, which grades the same names the same way.

`PROPERTIES.tsv`, at the root of the model, has one row per `P<n>` of the
architecture (format in Appendix D): its `kind` is `invariant` (the theorem
has type `Cleanroom.Invariant S P` for the system the row names, with an
`excludes` theorem for the same `P`), `law` (any other statement) or
`liveness` (exactly for a `P<n>` tagged so; no theorem). The Lean lakefile
is the author's, with a second `[[lean_lib]] name = "Cleanroom"` (compiled,
§9); in Rocq `theories/Cleanroom.v` is the first file of `_RocqProject` and
is the module `<Root>.Cleanroom`.

**Two sessions**, both of role `model-author`, so that the sandbox, the
barrier log and the launch record are those of today.

| | System session | Contract session |
|---|---|---|
| Started by | `bin/cc-actor.sh start model-author PREFIX --systems` | `bin/cc-actor.sh start model-author PREFIX` |
| Stage | `architecture.md`; `model/` with the pin's prelude, and on a continue the system layer and the project files of the work in progress, **never** its contract layer; `depth-findings.txt` and `audit-findings.txt` when present. **No `outline.json`, no `outline-counts.txt`, no outline line of `changes.txt`** | as today (outline, architecture, the model in progress), with the audited system layer |
| Prompt | `prompts/model-systems.md` (`-rocq`): do not edit the prelude; from sections 2, 3 and 5 write the systems and the specification functions of the data model; then one row per `P<n>` with its proof; a component whose state is `Not stated` gets no invented system; a property you cannot prove is graded `def` with the step that failed, never weakened | `prompts/model-author.md` (`-rocq`): never edit the system layer; one contract per key; a function that fits no action set of a system it writes is `writes`; **`opaque` is the accepted form for a key the entry does not specify, and `codes` for one of which it gives only the results**; never state a specification the outline entry does not support |
| Product | the system layer, laid by `collect` over `PREFIX-formal.next/` (the other files kept); the launch record gains `systems-sha256:` | `PREFIX-formal.next/`, as today |
| Frozen by | — | C-D0: the system layer of the model has the digest of an audited system session (§3.6). A contract session that changes it fails the gate |

Consequences: the systems cannot restate the functions, because their
author has never seen a function; the session that must hold the whole
outline no longer spends its budget on systems and proofs, nor the system
session on 1215 declarations (RC6); and the depth loop (§3.7) runs where
its measure means something. `staged-model` in a launch record is the
digest after the prelude is laid, so a session that wrote nothing is still
"no product"; on a continue the prelude is not written again.

**What a distributed protocol may claim.** The C is one node. A property of
the network of nodes may be proved in the model from the node system and a
network idealization `I<n>`; it is then `[thm]` under that idealization
(decision `H3.<n>`, as today), and step 3 can prove only the node part.

### 3.5 Depth: two readers, the rules, and the toy

Two tools, because the linter runs no toolchain and must stay so. Each FAIL
is printed by one tool. The depth report (the lines of `--depth`) has one
home, `skills/cc7-sl/references/report-format.md` (Appendix D): the
launcher, step 3 and C-C20 read it.

**The typed reader, `bin/cc-model-check.sh --depth PREFIX-formal
[--systems]`,** for both languages. It copies the sources to an empty
directory, builds there, generates a scratch file outside the model and
elaborates it (`lake -d <copy> env lean`, `rocq compile`). Where `bwrap`
works the copy is the stage of a sandbox built as for a model session
(read-write: the copy; the network stays shared, as for a session);
elsewhere it runs as the step-2 build does today. The scratch file is
Appendix C, run on a twin in both languages. Rule **C-D9**, all FAIL:

- each contract declaration the lexer listed has type `Contract`, and
  `form`, `component`, `name` and `system` of it reduce to what the lexer
  read (`rfl`, `eq_refl`);
- **axioms** are printed for every contract declaration, every `thm`
  theorem and every `excludes` theorem, and judged by the rule of the
  language. In Lean, where `#print axioms` prints nothing for an `opaque`
  constant, a command of the scratch file walks the constants under each of
  those names and reports any constant of the model without a body (run:
  `bodiless Toy.c_toy_myst: [Toy.mystery]`); it imports `Lean`, which every
  toolchain ships;
- for each `invariant` row, the pair check
  `example : ∃ P, Invariant <S> P ∧ Excludes P := ⟨_, <theorem>, <excludes>⟩`,
  with `<S>` the system the row names;
- for each `law` row of grade `thm`, two probes that never fail the file:
  the statement is proved by `trivial`, `intros; rfl` or `intros; trivial`
  (Rocq: `exact I`, `intros; reflexivity`, under `Timeout 5`; a timeout
  means "not trivial") — the row is marked `trivial`; the printed statement
  names no declaration of the model — `foreign`. A name is first checked
  alone (`#check`, `Check`), so that an error on a probe line can only mean
  "not trivial".

It writes two files under `PREFIX-cc7/repro/`, named by the first 12 hex
digits of the model digest: `depth-typed-<12 hex>.txt` (head lines with the
model digest, the prelude digest, `systems-sha256` and the toolchain
identity, then one line per fact, then `DEPTH-CHECK PASS|FAIL`; Appendix D)
and `properties-<12 hex>.md`, **the pairs file** (§3.6). Run again on the
same model it writes the same bytes or prints `DEPTH-CHECK MISMATCH` and
exits 1: the lexer cannot recompute the file, so the evaluation re-runs the
reader as an oracle (§3.9). Exit 2 without the toolchain. This mode is the
only part of that script that runs on a Lean model.

**The lexer, `bin/cc-lint.sh --depth PREFIX [--model DIR] [--previous DIR]
[--systems]`.** It reads the architecture's lines, the outline's keys, the
excluded names, the prelude and the pin, `PROPERTIES.tsv`, the README
grades, the contract declarations, the typed file of the model's digest,
the launch records and audit bodies of the system sessions, and row `H8`.
A key with no declaration of the strict shape counts as `opaque`.

| Rule | Tool | Checks | Severity |
|---|---|---|---|
| C-D0 | lexer | the prelude is the pin's and in `PRELUDE_DIGESTS`; `PROPERTIES.tsv` has its header and one row per `P<n>`; every contract's component is a `C<n>`; a typed file exists for this model, its head lines carry the model's digests, and it ends with `DEPTH-CHECK PASS`; for a model with a barrier record, `systems-sha256` is that of a collected system auditor whose body starts with `Auditor: PASS` | FAIL, precondition |
| C-D1 | lexer | names resolve; grades agree with the README; a `liveness` row exactly for a `liveness` line; every theorem of `PROPERTIES.tsv` is declared in the system layer, whose files import only the prelude and one another; the `typed` lines agree with the lexer on every key, form, component and system; `allContracts` and the count are there | FAIL |
| C-D2 | lexer | `opaque` contracts, per component | debt |
| C-D3 | lexer | a `safety` `P<n>` that is not `thm` (nor `assumed` with an `I<n>`), or whose `law` row is `trivial` or `foreign` | debt |
| C-D4 | lexer | a component below its floor (below) | debt |
| C-D5 | lexer | an `unspecified` component; a `stateful` component with no `safety` property; a legacy model | debt |
| C-D6 | lexer | the ratchet, with `--previous` (§3.8) | FAIL |
| C-D7 | lexer | counts; the share of `codes` and `opaque` per component; the **shape** lines: per system, its members and the number of distinct action sets among them; per component, its `functional` contracts, the number of distinct specifications, and how many are declared in the system layer; the `liveness` properties; the excluded names | INFO |
| C-D8 | lexer | `codes` contracts, per component | debt |
| C-D9 | typed reader | types, accessors, axioms, constants without a body, pairs, probes | FAIL |

With `--systems` both tools run on a product that has no contract layer:
C-D0 (prelude, rows), C-D1 (system layer), C-D3, the `no-invariant` part of
C-D4, C-D5 and C-D9.

**The floor (C-D4)** has no share in it.

- `stateful`: `no-invariant` unless one `safety` `P<n>` of the component is
  an `invariant` row of grade `thm` whose pair check passed; `no-members`
  unless a member (`establishes`, `refines` or `writes`) names the system of
  such a row.
- `stateless`: `no-functional` unless a member is `functional`.

The share of weak contracts is printed (C-D7) and reaches no floor, no cap
and no rule: a share of forms is passed by changing a constructor and is
failed by an honest model of a code base most of whose functions only have
effects on the platform (912 name-only and 174 result-only contracts of
1215 in dqlite today).

**The toy, measured** (Lean 4.37.1, §9): a model built only to pass the
rules, for 278 "raft" keys of a stateful component `C3` with three safety
properties, and 100 keys of a stateless `C1`.

| Model | What the two readers give |
|---|---|
| written against a prelude without witnesses: one bit, `Action := Unit`, `refines … (fun _ => True) .unbounded`, `functional` over the identity | does not build against this prelude (102 errors: the witnesses are missing): `DEPTH-CHECK FAIL` |
| adapted at least cost: `Action := Bool`, every member `refines … (fun a => a = true)`, the identity with `⟨0, 1, _⟩`; the other `P<n>` as `True` and `∀ n, n = n` | builds; forms, pair and axioms pass; both `law` rows are `trivial`: `DEBT C-D3 P5 trivial`, `DEBT C-D3 P6 trivial` |
| the two rows replaced by facts of the library (`n + m = m + n`) | `DEBT C-D3 P5 foreign`, `DEBT C-D3 P6 foreign` |
| the two rows restated over the model's names (`ElectionSafety s → Reachable Node s`) | **no `DEBT` line**, `progress: 0 0`. The report still prints `shape C3 Node members 278 action-sets 1`, `shape C1 functional 100 specs 1 anchored 0` and `judged: auditor - statements 0/3; H8 PENDING`, and the pairs file shows, in six lines, `State := Bool` and `fun s => s = true` beside "at most one leader per term" |

So the probes cost such an author two more edits and no more. What stops
the last model is §2.3: a system auditor that compares `fun s => s = true`
with its line before any contract is written, a person who reads six lines,
and in step 3 a footprint that must name a real field (§3.8). In a real
campaign this author also never sees the 278 keys when it writes the
system. The stage-2 test of §7 keeps this model as a fixture with exactly
this expected output.

### 3.6 The judges of the statements

**The system auditor.** `bin/cc-actor.sh start model-auditor PREFIX
--systems`: a session that is not the author, staged with `architecture.md`
and the system layer of `PREFIX-formal.next/`, never the outline. Prompt
`prompts/system-auditor.md` (`-rocq`). It re-runs the build and the axioms
of the system layer, as the model auditor does, and writes in its body,
after `Auditor: PASS|FAIL`:

```
statement P<n> faithful|weaker|unrelated — <one sentence>
system <name> C<n> faithful|weaker|unrelated — <one sentence>
```

one line per row of grade `thm` or `assumed` and one per system: the
predicate (or the `law` statement) read beside the `P<n>` line, the
`System` value beside the `state` line. Any `weaker` or `unrelated` makes
the body `Auditor: FAIL`; the existing path applies (the body is staged as
`audit-findings.txt` for a continue of the system session; the stall
counter and its K = 2 are unchanged). The author's honest exits are a
stronger statement or the grade `def` with a reason, which is debt. C-D0
requires the audited digest (§3.5), so **no contract is written against a
system layer that was not audited**, and the lexer copies the `statement`
lines into the `property` lines of the depth report.

The model auditor of the whole model keeps its four checks and gains two:
the system layer still has the audited digest; for a sample of ten
contracts per form, report a `functional` whose specification does not
follow from the outline entry and a member whose action set does not. It
does not judge the statements again.

An auditor is a model reading a model. Its `PASS` is a gate, not a proof:
that is why it is not the last judge.

**The pairs file**, `PREFIX-cc7/repro/properties-<12 hex>.md`, written by
the typed reader: per `P<n>`, the line of the architecture; the *type* of
the theorem (`#check`, `Check`: `#print` of a theorem prints its proof
term); `#print` of the predicate, of the `System` value and of the
constants of the model those two name, to depth 2; and per system the
number of members of each form and of distinct action sets. The auditor's
lines are beside it in the depth report. For the twin of §9 it is about 25
lines; for the toy, six.

**Decision `H8`** (`skills/cc7-sl/references/decisions.md`):

| ID | Decision | Default while not decided | Bound to |
|---|---|---|---|
| `H8` | the statements of the model are faithful: each `thm` row of `PROPERTIES.tsv` says what its `P<n>` line says, and each system models its component's `state` line | not accepted: cap `H8`, residual `R-STATEMENT` | the system layer, by its digest: the outcome is `accepted <systems-sha256>`, or `rejected P<n> …` |

Only a person sets it, after reading the pairs file; `--depth` prints the
digest to copy. It is stale when the system layer of the model of record
has another digest (a contract change does not stale it). `rejected` keeps
the cap and names the properties in the residual; the remedy is a rebuild a
person asks for (`--fresh --from=model`): nothing typed by the person is
staged for a code-blind session. The row is optional in `DECISIONS.md`:
absent means not decided, so C-C17 does not fail a campaign that predates
it. As for `H5`, the loop does not wait.

### 3.7 Process and cost

`templates/c/commands/cc.md`, phase 2, and `bin/cc-actor.sh`. Format 1
with identified lines only. Order of one model build, on
`PREFIX-formal.next/` (never on a model of record: a promotion reopens the
catalogue rows of every changed module):

1. **System session**, then the build, the typed reader and the lexer with
   `--systems`, in that order (C-D9 is itself a FAIL gate).
2. **Depth loop, on system sessions only.** A `continue --systems` is
   started while the `progress:` pair of the last session, (*safety
   properties not proved*, *stateful components without a proved
   invariant*), is strictly smaller in lexicographic order than that of the
   session before, is not `0 0`, and the budget `CC_DEPTH_SESSIONS`
   (default 3 continues per build) is not spent. Its `depth-findings.txt`,
   computed by the launcher, holds the FAIL lines, the `DEBT C-D3` lines
   and the `DEBT C-D4 … no-invariant` lines: rule ids, `C<n>`, `P<n>` and
   the `reason` cells the author wrote itself. **No line about a form or a
   count of contracts is ever staged**, and no contract session is repeated
   to lower one: the loop cannot be satisfied by changing a constructor.
3. **System audit** (§3.6). On `FAIL`, a continue of step 1 with the
   findings, as for any audit failure today.
4. **Contract session**, once, with the gates of today and C-D0, C-D1,
   C-D9; a continue only for a FAIL (its `depth-findings.txt` then holds
   FAIL lines only).
5. **Model auditor**, then promotion with the debt that remains. The `O#`
   row of the promotion names the depth report (`repro/depth-<12 hex>.txt`)
   and the pairs file and repeats the `excluded:` and `judged:` lines.

Worst case for one build: 1 + `CC_DEPTH_SESSIONS` system sessions, the
system audit, one contract session, the auditor, plus the existing
audit-failure continues. The whole outline is read by one author session
per build, whatever the depth loop does. A system session that changes nothing leaves
`count: 1` in `stall-model-author.txt`, so a later unchanged session
reaches K = 2 one session early; `cc.md` says it.

A model of record with debt is not reopened by the loop: its debt goes away
through a model change (§3.8) or a rebuild a person asks for. For a huge
outline the lever stays the scope: when a `stateful` component shows
`no-members` or a large `opaque` count after a build, the recommended next
run is `/cc DIR PREFIX --fresh --dir=<the subtree of that component>`.

### 3.8 Step 3: members, the frame, and a wrong mapping

`overlay-ledgers.md`, `obligation-kinds.md`, `model-lean.md`,
`model-rocq.md`, `c-skills/model-acsl-sl/SKILL.md`.

- **A theorem named in `PROPERTIES.tsv` is never K6.** An `invariant` row is
  K2, its `unit` the unit that declares the ghost state; a `law` row is K1
  or K4.
- **Member rows.** When the K2 row of an invariant is taken up, each member
  of its system gets one row (grade `def`, kind K2), from the `members`
  lines of the depth report; its ACSL transcribes `InitCall`, `RefinesCall`
  or `WritesCall`. A system no `thm` invariant covers adds no row.
- **The footprint**, `PREFIX-acsl/frame/<system>.footprint`: the ghost
  variables, **at least one real field** they mirror (a system that mirrors
  nothing in the C is not about the C), and the names of two ACSL
  predicates declared in the overlay header `frame/<system>.h`: the *link*
  (the ghost state equals its abstraction of the real fields) and the
  *frame* (the link holds after, and the ghost state is unchanged). The
  header makes the footprint's struct types complete in every unit that
  uses it. One system models one instance of the state; with several
  instances in the C the ghost state is per object and both predicates
  quantify over the tracked instances. That case is the main unknown of
  stage 3.
- **One frame row per system** (grade `def`, kind K2). Its evidence,
  `frame/<system>.tsv`, has one line per function of the scope that is not
  excluded (Appendix D): `member`; `link`, a non-member that is `VERIFIED`
  with the frame predicate as a postcondition under the link as a
  precondition, its verdict row naming the frame row; or `assumed`. A
  member line also says whether every call site is in a `member` or `link`
  function (`verified`), or whether it can be entered from elsewhere, a
  public entry point, a callback or an `assumed` caller (`entry`).
  The row is `CONFORMS` when the file covers every function, and its `tcb`
  cell names a row of kind `frame` when any line is `assumed` ("`<n>`
  functions are assumed not to write the footprint of `<system>`") and a
  row of kind `other` when any member is `entry` ("the members of
  `<system>` are entered only when its link and invariant hold").
  Both kinds exist in `tcb.tsv` today. `PROVEN` for the invariant then
  means what a `tcb` id always means: proved under the named assumptions,
  which the ETR counts.
- **Why a proved postcondition and not a reading of `assigns`.** A clause
  `assigns *p` says nothing of where `p` points; a member may return a
  pointer into the state; a unit where the struct is incomplete can still
  write it through a helper. Run with Frama-C 32.1 (§9): a member that
  returns `&n->term`, a helper `util_clear(int *p)` with `assigns *p`, and a
  caller `other_reset(n)` that passes one to the other. Read by their
  `assigns` clauses and by what each unit can name, all three look clean
  while the state is written. With the frame predicate, `util_clear` is
  proved only with `requires \separated(p, &g_node->term)` (without it, its
  own postcondition fails), and then `other_reset` fails on exactly that
  precondition at the call (28 of 29 goals): it has no `link` line, and the
  frame row conforms only by naming it as `assumed`. There is **no scan of
  what a unit can name**: such a scan is defeated by plain C, and an
  explicit assumption is the honest form of the same trust. Whether a scan
  is worth adding is decided by the count of stage 3 (§8).
- **C-V9** (with `--model`):
  1. a K2 row of grade `thm` whose theorem is an `invariant` row is `PROVEN`
     only when every member row of its system and the frame row are
     `CONFORMS`; otherwise it is `OPEN`, or `VIOLATION` or `TOOL-LIMIT` with
     those rows as evidence;
  2. the functions of a frame file are exactly the outline keys minus the
     excluded names, the `member` lines are exactly the members; every
     `link` function is `VERIFIED` in a verdict row that names the frame
     row; an `assumed` line requires the `frame` trust id and an `entry`
     member the `other` one;
  3. the footprint names at least one `field` line and both predicates;
  4. no row of kind K6 names a theorem of `PROPERTIES.tsv`.
- **What the linter cannot read is Gate Φ's.** The correspondence auditor
  checks that the footprint lists every ghost and every mirrored field,
  that each member's contract transcribes its form, that each `link`
  function's contract holds the frame predicate, and that the `entry` cells
  agree with the call graph (stored beside the frame file, from Frama-C).
  `phi-canary.py` gains two case classes, both new work that needs Frama-C
  (their test probes and skips): delete one ghost update of a member, and
  add one write of a footprint field to a `link` function; each must make
  a proof fail.
- **DONE is unchanged** (no `OPEN` row). C-V9 is not required on a campaign
  before the measurement of stage 3b.

**A wrong mapping is corrected through Author A.** A contract is written
blind from behaviour-only prose; some will name the wrong actions and some
writers will have been left out of the members. The `output` field of an
outline entry is "its result and the state it writes": a wrong mapping
means that field did not say enough, which is "a fact about a function",
the first input of the existing transaction (`barrier.md`, *Changes to the
model*). No third ruling is added.

1. **One exception to "a proof that fails is never by itself a reason for
   `MODEL-INPUT`".** The coordinator may rule `MODEL-INPUT` on a gap that
   names only member rows and frame lines of one system, each key **at most
   once** in the life of the campaign. The gap document carries a line
   `**Keys:** <key> …`. A second failure on a key is ruled as today
   (unclear is `CODE-DIFFERS`).
2. **The bound is checked before the transaction runs.** Rule **C-B11** of
   `bin/cc-lint.sh --barrier PREFIX --candidate` (the gate of step 3 of the
   transaction, before any Author B is started) fails when a key of the
   line is in the `**Keys:**` line of an earlier document ruled
   `MODEL-INPUT`, or when the entries of the candidate outline that differ
   from the outline of record are not exactly the keys of the line. C-C14
   repeats the first test in the evaluation mode.
3. **Batching without a new format.** One gap document per system and
   cycle. Author A gets `redescribe.txt` (the keys, never the document), a
   new screener reads the candidate outline, Author B gets `changes.txt`.
   `barrier.md` says what the batch tells Author B: that these keys belong
   to one system that failed in step 3, a bit that exists today per key.
4. **The systems cannot move.** No system session is started in a
   transaction whose architecture is unchanged, so C-D0 holds the system
   layer and every property row at the audited digest. The ratchet
   **C-D6** adds: no key leaves the members of a system that has a `thm`
   invariant; no component that met its floor falls below it unless the
   promotion marker names a gap whose document names the component.
   Adding a member is always allowed: a function that breaks the invariant
   conforms to no member form.

The ruling stays an act of the coordinator, bounded, recorded (`L#`, `O#`)
and unable to reach the systems or the properties. `.kb/cc-corpus.md`
records the exception as a rule of the barrier, once the user has taken it
(§8).

### 3.9 The evaluation

`skills/cc-eal7/` and `skills/cc7-sl/`. What is said here about the content
of ADV_SPM.1, ADV_FSP.6, ADV_TDS.6 and ADV_IMP.2 rests on the repository's
own references: `cc-specs/text/` is absent from this checkout (§9).

**No component verdict changes in version 1** (§1.3). The effects:

| Effect | Where | Checked by |
|---|---|---|
| residual `- R-DEPTH — <components> — <text>` | `SOFT-RESIDUAL.md` §D | C-C16, through `CAP_RESIDUAL` |
| residual `- R-STATEMENT — ADV_SPM.1 ADV_TDS.6 — <text>` and row `H8` in §C | the same sheet | C-C16; C-C17 for the form of the outcome |
| the depth table, the statement table and the `judged:` sentence | `READINESS.md` §5 and ETR §5.2; the `P<n>` and `X<n>` no SFR covers in ETR §3 | C-C20: they equal the output of `bin/cc-lint.sh --depth` (the pattern of C-C12) |
| two ledger rows cannot be `PASS` | `.workunits.tsv` | C-C22 |
| the evaluator reads the right theorem | methods and guidance | C-C21 for the matrix |

**The boundary, typed by a person.** The outcome of a `DECIDED` `H1` may
start with `components: C1 C3` (then free text). C-C17 checks that each id
is a `C<n>` of the architecture of record. While `H1` is not `DECIDED`, or
its outcome has no such list, every component is inside, the default of
`decisions.md` ("the larger boundary"). The depth report prints `boundary:
all` or the list; debt of a component outside it is printed and reaches no
cap and no C-C22 test. This is the exit from a permanent `R-DEPTH`, and
only a person takes it.

**Caps** (computed like the `H3.<n>` caps; component lists not constants):

| Cap | Active while | Components | Residual text; what lifts it |
|---|---|---|---|
| `R-DEPTH` | a legacy model | ADV_TDS.6 | `legacy: depth not measured`. Lifted only by a model built in a project of format 1: no act in this campaign |
| | C-D3: a `safety` `P<n>` of a component inside the boundary is not proved | ADV_SPM.1 | the ids, in two sets: cited by an SFR of the matrix, cited by none. A `liveness` property is listed and never activates the cap (the method cannot prove it, so no act could lift it) |
| | C-D4 or C-D5 on a component inside the boundary | ADV_TDS.6 | the lines. For a project whose intent states no safety property this is lifted only by a source that states one, or by the boundary: the text says so |
| | C-D2: an `opaque` contract of a component inside the boundary, unless its function has a `VERIFIED` verdict row whose `SA#` cell names a catalogue row | ADV_FSP.6 | three numbers: `opaque` in the boundary; of those under a `keys:` cell; TSFI lines without a `keys:` cell |
| `H8` | row `H8` is absent, not `DECIDED` with `accepted <digest>`, or stale; never for a legacy model | ADV_SPM.1, ADV_TDS.6 | `R-STATEMENT`: no person accepted that the proved statements say what the intent says; names the `rejected` properties |

C-D8 (`codes`) activates nothing; it is listed in the residual text and
the depth table.

**TSFI keys.** The home line of `evidence/ADV/ADV_FSP.md` may read `- TSFI
<id> — keys: <outline key> … — <text>` (the pattern of C-C18 accepts it;
C-C18 checks each key). The developer of record writes it in step 4, after
the barrier. **It narrows no count**: the `ADV_FSP.6` leg of `R-DEPTH`, the
debt lines and the depth table count every `opaque` contract in the
boundary, and the residual prints the three numbers above. The derived
method for the completeness of the TSFI list is told to compare the keys
with the entry points of the scope.

**C-C22: a `PASS` that the derived method itself calls a FAIL.** For a
model that is not legacy, and unless the row has a bucket
`ATTESTED:human`:

- `ADV_TDS.6.8C` is not `PASS` while a component inside the boundary has a
  `DEBT C-D4` line (`no-invariant`, `no-members`, `no-functional`) or a
  `DEBT C-D5` line (`unspecified`, `no-safety`);
- `ADV_FSP.6.2C` is not `PASS` while the only formal description of a TSFI
  is an `opaque` contract: a key of a `keys:` cell whose contract is
  `opaque` and whose function has no cited ACSL contract (above); and,
  while some TSFI line has no `keys:` cell, any such `opaque` contract in
  the boundary;
- neither is `PASS` while `--depth` prints a FAIL (no typed file for the
  model of record, a digest that differs): the oracle is absent.

The same conditions are written as the FAIL line of the two methods in the
same commit, and the message of C-C22 quotes the method. So the rule checks
that the evaluator applied the method, as C-C11 checks the plane, and
chooses no verdict (FAIL or INCONCLUSIVE stays the evaluator's). The
skeleton has neither row. It is the first rule about *what was examined*:
it ships only once the user has decided it (§8), recorded in
`decisions.md`.

**`oracles`.** `{"id": "depth-typed", "cmd": "bin/cc-model-check.sh --depth
PREFIX-formal"}` in `oracles.model` (the re-run regenerates the typed file
and fails on a difference); `{"id": "depth", "cmd": "bin/cc-lint.sh --depth
PREFIX"}` in `oracles.gates`. `toe.json` gains one key, `depth_format`
(§3.1).

**Guidance and derived methods.**

- **ADV_SPM.1** (`cc-eal7/SKILL.md`): re-run the two depth oracles; for each
  SFR read the theorem the matrix names beside its `P<n>` line and the
  definitions in the pairs file, with the auditor's line and the state of
  `H8`. Not acceptable as the model's support of an SFR: a count, a
  non-vacuity or `excludes` theorem, a `[def]`, a prelude theorem, a row
  marked `trivial` or `foreign`, a theorem of another component.
- **ADV_FSP.6.2C**: an `opaque` contract is "prose shaped like a formula":
  the TSFI fails **unless** it has an ACSL contract in the overlay cited by
  a catalogue row. A `codes` contract describes the results only; the
  record says so.
- **ADV_TDS.6.8C**: the design document names, for each subsystem, the
  `C<n>` lines it corresponds to. A subsystem one of whose components has a
  floor or C-D5 line has no formal specification (FAIL). The floor is
  **necessary, not sufficient**: the evaluator still reads what the members
  say, with the shape lines.
- **ADV_TDS.6.10C is not delivered.** `call_preserves` is conditional on
  `[def]` contracts and gives one sense only; the method gains one
  sentence: the prelude's theorems and a member contract are not refinement
  theorems.
- **ASE** (actor 2, Gate A): the ST author derives SFRs from the `P<n>`
  lines and cites them. An SFR derived from a `liveness` property cannot
  have a matrix row with discharge `proof` on plane `MODEL` (C-C21 would
  fail it) and needs another discharge.

**C-C21**: for a model that is not legacy, a matrix row with discharge
`proof` and plane `MODEL` names, in `spm_theorem`, the theorem of a
`PROPERTIES.tsv` row of grade `thm` that is neither `trivial` nor
`foreign`.

## §4 Changes per file

| File | Change | Stage |
|---|---|---|
| `bin/cc-lint.sh` | the depth-format function; `depth-format:` in `--state`; `depth_format` in `profile_problems`; `--depth` in legacy mode | 0 |
| | C-B8 to C-B10 | 1 |
| | `PRELUDE_DIGESTS`; the `--depth` lexer with `--systems`; C-D0 to C-D5, C-D7, C-D8; the typed file, the system-session records, the audit bodies | 2 |
| | C-D6; C-V9; C-B11; the `**Keys:**` test in C-C14 | 3 |
| | `R-DEPTH` and `H8` in the caps and `CAP_RESIDUAL`; `H8` and the `components:` outcome of `H1` in C-C17; C-C20 to C-C22; the `keys:` cell in C-C18 | 4 |
| `bin/cc-model-check.sh` | `--depth [--systems]` for both languages (C-D9, the two files, the mismatch exit); `PROPERTIES.tsv` admitted by the Rocq layout step | 2 |
| `bin/cc-actor.sh` | the depth-format function; `shallow-repository`; C-B8 lines in `lint-findings.txt`, format 1 only | 0, 1 |
| | the prelude staged; `--systems` for the two model roles (the stage without the outline; the system layer laid over `.next`; `systems-sha256:`); `depth-findings.txt`; `CC_DEPTH_SESSIONS` | 2 |
| `bin/cc-approve.sh` | print the C-B8 to C-B10 lines before `Approve …?` | 1 |
| `skills/cleanroom-sl/references/architecture-outline.md` | the four home lines, class and kind, C-B8 to C-B10 | 1 |
| `…/prompts/intent-author.md`, `intent-reviewer.md` | the lines; *Formalisability* | 1 |
| `…/references/prelude/Cleanroom.lean`, `Cleanroom.v` | new (Appendices A, B) | 2 |
| `…/prompts/model-systems.md`, `system-auditor.md` (and `-rocq`) | new (§3.4, §3.6) | 2 |
| `…/prompts/model-author*.md`, `model-auditor*.md` | the contract layer; the two added checks | 2 |
| `…/model-authoring.md`, `model-authoring-rocq.md` | the prelude, the six forms and their witnesses, the two layers, the limits of §3.4, `PROPERTIES.tsv` (stated once; the Rocq file points to it), `depth-findings.txt`, the system auditor's lines | 2 |
| `…/references/depth-format` | new, holding `1`: **the last commit of stage 2** | 2 |
| `…/outline-format.md` | where an early `functions-excluded.txt` may come from | 2 |
| `…/barrier.md` | the depth format and `shallow-repository` in *Launching a code-blind actor*; the independence of a reference; the system session and its stage in *Actors*; `depth-findings.txt` among the staged files; the exception, C-B11 and the batch sentence in *Changes to the model* | 1, 2, 3 |
| `skills/cleanroom-sl/SKILL.md` | the order and gates of step 2 | 2 |
| `templates/c/commands/cc.md` | what phases 1 and 2 print; the order of §3.7, the budget, the stall note, the scope sentence; the two `oracles` entries | 1, 2 |
| `c-skills/model-acsl-monitoring/references/overlay-ledgers.md` | member rows, the frame row, the three `frame/` files with what defeats a reading of `assigns`; C-V9 | 3 |
| `c-skills/model-acsl-sl/references/obligation-kinds.md`, `model-lean.md`, `model-rocq.md`, `SKILL.md` | no K6 for a `PROPERTIES.tsv` theorem; the transcription of the five meanings; link and frame predicates; instances; Gate Φ additions | 3 |
| `c-skills/model-acsl-monitoring/references/scripts/phi-canary.py` | the two case classes | 3 |
| `skills/cc7-sl/references/decisions.md` | row `H8`; the `components:` outcome of `H1`; caps `R-DEPTH` and `H8` with what lifts each; the sentence that no version-1 verdict changes; the decision behind C-C22 | 4 |
| `skills/cc7-sl/references/report-format.md` | **the depth report and the typed file (their one home)**; the two residuals; the depth and statement tables; the `keys:` cell; the `**Keys:**` line; C-C20 to C-C22 | 2, 3, 4 |
| `skills/cc7-sl/references/toe-profile.md` | `depth_format`; the two `oracles` entries | 0, 4 |
| `skills/cc7-sl/SKILL.md`, `skills/cc-eal7/SKILL.md`, `references/derived-methods.md` | the ST author cites `P<n>`; ADV_SPM.1 guidance; the FAIL lines of 6.2C and 6.8C; 6.10C | 4 |
| `skills/cc7-sl/references/skeleton/` | unchanged in stages 0 to 3 (legacy: no pin). Stage 4: `ETR.md`, `READINESS.md`, `SOFT-RESIDUAL.md` re-pasted with `R-DEPTH`. New: `depth/` (§7) | 2, 3, 4 |
| `…/skeleton/CANARIES.md`, `tests/test_templates.py` | the canaries of §7; the convention for WARN and debt canaries; the statement that `depth/` has a canary list of its own | each |
| `.kb/cc-corpus.md` | concepts: forms are computed from a pinned prelude and a rule belongs to a format; the systems never see the outline; absence of debt is not a result (§2); the once-per-key exception | 2, 3 |
| `examples/cc/apparmor` | no change (`README.md` and `lean/` only; no test reads it). Stage 0 runs `--depth --model` on it for the record | 0 |

## §5 New identifiers

Checked absent from `templates/`, `bin/`, `tests/`, `docs/`, `.kb/` and
`Makefile` by `grep` for this document:

| Kind | Ids |
|---|---|
| lint rules | C-B8 to C-B11; C-D0 to C-D9; C-V9; C-C20, C-C21, C-C22 |
| decision, caps, residuals | `H8`; `R-DEPTH`, `R-STATEMENT` |
| files | `references/depth-format`; `references/prelude/Cleanroom.lean`, `Cleanroom.v`; `prompts/model-systems*.md`, `system-auditor*.md`; `PROPERTIES.tsv`; `depth-findings.txt`; `repro/depth-<12 hex>.txt`, `depth-typed-<12 hex>.txt`, `properties-<12 hex>.md`, `functions-excluded.cmd`, `.log`; `PREFIX-acsl/frame/<system>.footprint`, `.h`, `.tsv` |
| options, keys, words | `--depth` (both tools), `--systems` (launcher and both tools); `CC_DEPTH_SESSIONS`; `PRELUDE_DIGESTS`; `depth_format`; `systems-sha256`; `shallow-repository`; `DEPTH-CHECK PASS\|FAIL\|MISMATCH`; the gap line `**Keys:**`; the `keys:` cell; the `components:` outcome |
| prelude | `InductiveInv`, `Live`, `InitCall`, `RefinesCall`, `WritesCall`, `FunctionalCall`, `CodesCall`, `init_reachable`, `call_preserves` |
| home lines | `C<n>`, `X<n>`, `P<n>` |

Rule ids in use end at C-C19, C-O5, C-B7, C-V8; decisions at `H7`.
`frame` and `other` are existing kinds of `tcb.tsv`; `--previous` an
existing option of `--audit`. `establishes` occurs in the tree only as an
English word, `frame/` only in prose of the Frama-C skills. `C<n>` sits
beside the rule prefix `C-`; `P1` to `P4` also label the four checks of
`phi-canary.py`, in another file and never in a ledger.

## §6 Risks and out of scope

| Risk | Answer |
|---|---|
| **The rules are taken for the judgement** | §2 is copied into `.kb/cc-corpus.md` and the two authoring references; the report ends with `judged:`; a toy without debt is a committed fixture |
| **The judges are weak** (an auditor that agrees, a person who does not read) | the auditor is a gate and not the last word; `H8` not decided is a cap and a line of the sheet a person signs; nothing claims more than the row says |
| **A reference imports intent the project never had** | only a person places and approves it; the intent author uses it only for the use the project's documentation states |
| **Spec bent toward the code** | the system layer never sees the outline and is frozen after its audit; a function fact reaches it by no path; the `MODEL-INPUT` exception is once per key, checked before it runs |
| **Honest authors pushed to overstate** | debt never blocks; no form count is fed back; the prompt names `opaque`, `codes` and `writes` as the honest forms |
| **The witnesses burden an honest author** | each is one line for a real specification (`⟨[], [0], by decide⟩` in the twin); a function with nothing to witness has a weaker form that says so |
| **The prelude is wrong or too narrow** | compiled in both languages (§9), reviewed once per language before the marker ships; a change is a new digest, and a new format if a prompt must change |
| **Two more sessions per build** | the outline is read once instead of up to four times; system sessions and the system audit read only the architecture |
| **Cost of step 3** | member rows only under a proved invariant; `assumed` frame lines are cheap and visible; counted in stage 3b before C-V9 is required |
| **Existing campaigns** | no hold, no stale approval, no rule their code-blind prompts do not know. A project that takes the new tools gets the residual `R-DEPTH … legacy` at its next evaluation cycle; C-C16 and C-C13 fail until the reports are pasted again, as after any new cap: the evaluation skills are not pinned. No verdict changes |
| **More acts for the human** | one, optional: `H8`. More to read at the existing approval |
| **The typed reader runs code-blind code** | not a new exposure (the coordinator builds `PREFIX-formal.next/` today); a copy, in the sandbox where there is one |

Out of scope: proofs of liveness and timing; thread interleavings and the
atomicity of callbacks in the C; synthesising properties from the code;
importing foreign specifications mechanically; Mathlib; a fourth grade;
committing any reference document; a full machine gate for Lean models; new
outline keys; author sessions per component; a waiver decision; a third
ruling; a scan of what a translation unit can name; a home line for
subsystems; ADV_TDS.6.10C evidence; the Rust driver.

## §7 Rollout

Each stage ends with `make lint` and `make test` green and the unchanged
skeleton passing its four lint modes. Each rule has its canary before it is
turned on. A canary of a FAIL rule reports that rule as its only FAIL (the
existing convention). A canary of a WARN or debt rule is a row of *Edits
that must stay green* whose expected line is given; the test asserts exit 0
**and** that line (written into `CANARIES.md` in stage 1). No level-1 test
runs a Lean or Rocq build or Frama-C: a test that needs one probes and
skips.

**The fixture `skeleton/depth/`**: one architecture with identified lines
(a `stateful` session component and a `stateless` one), one outline, two
models over them (`formal-lean/`, `formal-rocq/`) with their committed
typed files, system-session records and system-audit bodies, and
`toys/onebit/`, the last model of the table of §3.5. No barrier chain, no
evaluation tree; its canaries are a list of its own in `CANARIES.md`. The
tests lay it in a temporary git repository whose first commit holds
`config/skills/cleanroom-sl/` with the marker and the prelude. A probed
test rebuilds the models and regenerates the typed files where `lake` or
`rocq` is present, and compares. The stage-4 canaries that need a measured
model use the skeleton's *adopted copy* with the fixture laid over it; if
its digests make that impossible, `depth/` gets a minimal evaluation tree
(counted in the effort of stage 4).

**Acceptance is mechanical; observations are not acceptance.** "dqlite/doc"
is a dqlite campaign run from its documentation alone; "dqlite/ref" adds
one reference a person placed under `PREFIX-intent/`, the extended Raft
paper (Ongaro and Ousterhout), whose sha256 the maintainer records with the
first observation. Both need a new project, an LLM run and a human
approval.

| Stage | Change | Done when (tests) | Observations to record | Effort |
|---|---|---|---|---|
| **0. Measure** | the format function, `depth_format`, `--depth` in legacy mode | `--depth --model dqlite-analysis-formal` exits 0 with `depth: legacy`, `DEBT C-D5 legacy` and the grade counts 30 `thm`, 8 `def` over 36 names; `examples/cc/apparmor/lean`: 88, 84, 4 over 175; the skeleton: 3. The format function on nine repositories gives the table of §9 (full and shallow clone, export with and without `toe.json`, pin with a prelude and no marker). A shallow format-1 repository: `start` exits 1 `shallow-repository` | — | S |
| **1. Intent** | §3.1 (C-B8), §3.2 | Skeleton: `--barrier` exits 0 with one new line, `WARN C-B8 … legacy text`. In a format-1 repository, on an intent author's candidate: a `P` naming a missing component, a component without a `state` line, a duplicate id, a `P` without `safety` or `liveness` (each `FAIL C-B8` alone); a `stateful` component with no safety `P`, a `state: none` (`WARN C-B9`), an `X` with `not supplied` (`WARN C-B10`), exit 0. The same malformed candidate with a `human:` text row: WARN only. **Old pin, new tools** (launcher test): a prose candidate passes, `lint-findings.txt` holds no C-B8 line, no `rejected:` row is written | dqlite/doc: the C-B9 and C-B10 lines of the consensus component. dqlite/ref: at least one safety `P` on it | M |
| **2a. Lean** | the Lean prelude; the lexer and the typed reader for Lean; C-D0 to C-D3, C-D7 to C-D9 | Level 1, on `depth/formal-lean` with its committed typed file: `--depth` prints exactly the expected lines. Canaries: one byte changed in the prelude; a `PROPERTIES.tsv` row removed; the typed file removed; a head digest changed; the system-audit body set to `FAIL` (each `FAIL C-D0`); a `thm` row naming a definition; a property theorem moved to `Contracts/`; a `typed` line whose form differs (each `FAIL C-D1`); a contract built by a local helper named `refines` (`DEBT C-D2`); a `safety` `P` regraded `def`, a typed line `trivial` (`DEBT C-D3`); a `codes` member (`DEBT C-D8`). The prelude's digest is the last of its list. Probed (`lake`): the prelude builds with no axiom under each installed toolchain; `DEPTH-CHECK PASS`; typed canaries: an `axiom` behind a `moves` proof, an `opaque` constant inside a specification, a string that is not the key, an `invariant` row about another system (each `DEPTH-CHECK FAIL`); a second run on a changed model prints `MISMATCH` | — | L |
| **2b. Rocq** | the Rocq prelude; both readers for Rocq | the same list on `depth/formal-rocq`; the reader forms of `ROCQ_UNREAD` still fail closed | the Rocq 9.2 output forms of the new mode, captured in a workshop | L |
| **2c. Layers, floors, judges** | the system session and auditor (`--systems`), C-D4, C-D5, the authoring references and the eight prompts | Launcher tests with stub harnesses: the stage of a `--systems` session holds no `outline.json`, no `outline-counts.txt` and no file of the contract layer; its product is laid over `.next` and the record has `systems-sha256:`; a contract session that changes a system file gives `FAIL C-D0`. On `depth/`: the invariant row turned into a `law` row (`DEBT C-D4 … no-invariant`); the members rebuilt as `codes` (`no-members`); a component with only a `liveness` property (`DEBT C-D5`). **The toy:** `toys/onebit` gives exactly: no FAIL, no DEBT, `shape C3 Node members 278 action-sets 1`, `judged: auditor - statements 0/3; H8 PENDING`; its three cheaper variants (the table of §3.5) give `DEPTH-CHECK FAIL`, `trivial`, `foreign`. The all-`opaque` and all-`codes` variants give `DEBT C-D2`, `C-D8` and `no-members` | — | L |
| **2d. Process, and the switch** | the order of §3.7 in `cc-actor.sh` and `cc.md`; **then** the marker file | Launcher tests: a second system session is staged with `depth-findings.txt`, which holds no `C-D2`, `C-D8` or `component` line; no continue past the budget; a `progress:` pair that is not smaller ends the loop; no contract session before a system audit `PASS`; an old pin gets no prelude, no `--systems` session and no loop. A test asserts that the marker is added by a commit that also holds every file of stages 2a to 2c | dqlite/doc, model rebuilt: the `component` and `shape` lines, `DEBT C-D5` on the consensus component, the `opaque` and `codes` counts beside today's 912 and 174, the share. dqlite/ref: the class of the consensus component, its systems, the grade and the auditor's line of each `P<n>`, the size of the pairs file and the time a person needs to read it. Expected, not required: invariants local to a node proved; election safety and log matching as debt | M |
| **3a. Enforcement, on the fixture** | §3.8: the ledgers, C-V9, C-D6, C-B11, C-C14 | On `depth/` with a catalogue: a member row `OPEN` under a `PROVEN` invariant; the frame row removed; a function missing from the frame file; an `assumed` line without a `frame` trust id; an `entry` member without the `other` id; a footprint without a `field` line; a `PROPERTIES.tsv` theorem of kind K6 (each `FAIL C-V9`). A member turned into `codes` (`FAIL C-D6`). A candidate whose changed entries are not the `**Keys:**` line; a key of an earlier ruled document (each `FAIL C-B11`). Probed (Frama-C): the three-file example of §3.8 fails on the stated goal; the two canary classes make a proof fail | — | L |
| **3b. Measurement** | the frame header and call graph on one real system | — | on one dqlite system: member rows; frame lines by kind; `entry` members; for every failing member or `link` proof, up to 30, a person classes the cause as *mapping* or *code*. **C-V9 is required on campaigns when** fewer than one fifth of the sampled failures are still *mapping* after one redescription **and** a `PROVEN` row was reached with fewer `assumed` lines than `link` and `member` lines together. Otherwise it stays advisory (WARN) and §8, question 4, is reopened | L |
| **4. Evaluation** | §3.9, after the decisions of §8 (1, 2) | Skeleton (legacy): C-C16 fails without `- R-DEPTH — ADV_TDS.6 — legacy: depth not measured`; no `R-STATEMENT` line is asked; `--rollup` prints `capped by R-DEPTH ADV_FSP.6` for ADV_TDS.6; the three reports are pasted again and all modes pass; canaries: the residual line removed (`FAIL C-C16`), the annotation removed (`FAIL C-C13`), one cell of the depth table changed (`FAIL C-C20`). Measured copy with the two rows in its denominator: `R-STATEMENT` required while there is no `H8` row, not with `accepted <the digest>`, again after one byte of a system file changes; `H1` with `components:` naming an unknown id (`FAIL C-C17`), naming one component (the other's debt leaves the residual); the `opaque` canary on a key of a `keys:` cell with `ADV_FSP.6.2C` at `PASS` (`FAIL C-C22`), the same with a cited `VERIFIED` function or `ATTESTED:human` (pass); a `keys:` cell added on another TSFI changes no number of the residual; the floor canary with `ADV_TDS.6.8C` at `PASS` (`FAIL C-C22`); the typed file removed with either row at `PASS` (`FAIL C-C22`); `spm_theorem` set to the count theorem (`FAIL C-C21`) | a dqlite evaluation tree is not in the checkout. Expected on today's model, which is legacy: the `R-DEPTH` line and nothing else | M |

Order: 0 first; 1 before 2 (a system layer without stated properties would
be invented); 2a to 2c in any order, 2d last. Stages 0 and 1 can be merged
alone. No project is of format 1 before the last commit of 2d.

## §8 Open questions

Settled here: the Lean prelude is a second `[[lean_lib]]` in the author's
lakefile; results are integers with `void` and `unbounded`; there is no
third ruling; the share is printed and binds nothing; there is no
`no-access` scan; the boundary is a list in the outcome of `H1`.

For the user, before the stage named:

1. **C-C22 lets the linter refuse a `PASS`** on what was examined (stage 4).
   The plan narrows it to the FAIL lines of two derived methods and to a
   boundary a person typed. Without the decision the rule ships as WARN.
2. **`H8` is a new human decision** (stage 4), on the pattern of `H5`. The
   alternative is to fold it into `H2`, which would stale the approval of
   the intent at every model build.
3. **The once-per-key exception to the `MODEL-INPUT` rule** (stage 3a) is a
   change of barrier policy, bounded and checked before it runs.
4. **Whether `assumed` frame lines are enough**, or whether a scan of what a
   unit can name is worth a second trust id. Decided by the counts of
   stage 3b; the scan would need the two extra conditions the example of
   §3.8 shows (the unit names no member; no member's contract lets an
   address of the footprint leave).

Left unclaimed until `cc-specs/text/` is read:

5. **ADV_SPM.1 and a `P<n>` no SFR cites.** If the component ties the model
   to the policies the ST assigns, the cap should count only cited
   properties; the residual already prints the two sets apart.
6. **ADV_IMP.2 and C-V9**, and whether the stateful floor may be cited as
   what ADV_SPM.1 asks of a security policy model.

## §9 What is verified, and what is not

**Executed for this document.**

- **Lean 4.37.1** (commit `6be762c`), **Lake 5.0.0**: the prelude of
  Appendix A with a twin model (a session system with a proved invariant
  and its `excludes`, one contract of each of the six forms, a `refines`
  resting on an axiom, a `functional` over an `opaque` constant) builds
  with the two-library lakefile; the scratch file of Appendix C gives one
  error, on the probe of the `law` row that says something, no axiom for
  the five prelude theorems and the honest contracts, `[Toy.cheat]` for the
  contract built on an axiom, and `bodiless Toy.c_toy_myst:
  [Toy.mystery]`. The prelude file alone also compiles under 4.29.1,
  4.32.0, 4.33.0, 4.34.1, 4.35.0 and 4.36.0, and the walk for constants
  without a body gives the same two lines under 4.29.1 and 4.35.0.
  The scratch directory was withdrawn before the end of the work: the
  text of Appendix A as printed here was then checked from standard input
  (`lean --stdin`; its sha256 is that of the file that was built), and
  Appendices A and C together, with the twin, give the output above.
- **The toy** of §3.5, four models, as tabulated there.
- **Coq 8.20.1** (OCaml 4.14.2; no `rocq` binary on this machine), with
  `From Coq` in place of `From Stdlib`: the prelude of Appendix B (the
  printed text again through `coqtop`, no error), the same
  twin, the `eq_refl` checks of the four accessors, the pair check, the
  `law` probe (`SAYS` for the real law, `TRIVIAL` for `forall n, n = n` and
  `True`), `Print Assumptions` (`Closed under the global context`, and the
  axiom `cheat`), `coqchk` ("Modules were successfully checked").
- **Frama-C 32.1** (Alt-Ergo 2.6.3): the three-file example of §3.8 with
  `assigns` clauses only (the member and the helper proved, the caller
  with no contract); with link and frame predicates, 28 of 29 goals, the
  one failure being the helper's `\separated` precondition at the call in
  `other_reset`; without that precondition, the helper's own frame
  postcondition fails.
- **git**: the format function of §3.1, as a script, on nine repositories:

  | Repository | Result |
  |---|---|
  | pin without marker, later commit adds a prelude (full clone) | `legacy` (pin has no depth-format) |
  | the same, `git clone --depth 1` | `legacy` (shallow repository) |
  | pin holds a prelude and no marker (the rollout window) | `legacy` |
  | marker in the generation commit, deleted by a later commit | `1` (pin) |
  | the same, shallow, `toe.json` says 1 | `1` (toe.json; shallow repository) |
  | the same, exported without `.git` | `1` (toe.json; no repository) |
  | the same export without `toe.json` | `legacy` (no repository) |
  | old project whose later commit adds the marker | `legacy` |
  | the same, shallow | `legacy` (shallow repository) |

- **`grep`** for every id of §5; the counts of §1.1 on
  `dqlite-analysis-formal/` (1215, 129, 341 + 571, 278, 137, 2933, 293, no
  `Reachable`).

**Read, not run:** the passages of `bin/cc-actor.sh`, `bin/cc-lint.sh`,
`bin/cc-model-check.sh` and of the skill references that §1.3, §3 and §4
cite (the pin and the model-author staging; the caps, the `H#` list of
C-C17 and the `H5` outcome test; `barrier.md`, `decisions.md`,
`report-format.md`, `toe-profile.md`, `derived-methods.md`,
`overlay-ledgers.md`, `obligation-kinds.md`, `CANARIES.md`).

**Not verified.**

- **The CC and CEM text**: `cc-specs/text/` is absent. Every statement
  about ADV_SPM.1, ADV_FSP.6, ADV_TDS.6 or ADV_IMP.2 rests on the
  repository's references.
- **Rocq 9.2**, `From Stdlib`, `rocq compile`, `rocqchk`, and the output
  forms the new mode must accept (the `foreign` probe relies on how names
  are printed).
- **Other Lean toolchains beyond the prelude file and the walk**: the Lake
  build, the twin, the probes and the toy ran under 4.37.1 only.
- **The dqlite inputs** (outline, architecture, sources, evaluation tree):
  not in the checkout, which is why every dqlite expectation of §7 is an
  observation.
- **The grade counts of stage 0** (`readme_grades` on the three models) and
  the reach of `R-SITE` (15) come from earlier runs on the same commit and
  were not run again. The lint modes on the skeleton, `make lint` and `make
  test` were not run. No test was written; the lexer, the typed reader, the
  launcher changes and every new rule exist only in this plan, so the
  `--depth` lines quoted for the toy are what the design prints for the
  facts the prover gave, not an output of the linter.
- **Step 3 beyond the three-file example**: several instances of a state,
  the call graph, the size of the frame file on a real system, and the
  auditor's and a person's actual reading of a pairs file.

## Appendix A: the Lean prelude, as compiled

`skills/cleanroom-sl/references/prelude/Cleanroom.lean`
(sha256 `70e77f358d30b261850c5128564eb2320629096ef28300d2a92d6c234856a79e`):

```lean
/-! The pinned prelude of the cleanroom model. Not edited by a model author. -/
namespace Cleanroom

structure System where
  State : Type
  Action : Type
  init : State → Prop
  step : State → Action → State → Prop

inductive Reachable (S : System) : S.State → Prop
  | init {s : S.State} : S.init s → Reachable S s
  | step {s : S.State} {a : S.Action} {s' : S.State} :
      Reachable S s → S.step s a s' → Reachable S s'

def Invariant (S : System) (P : S.State → Prop) : Prop :=
  ∀ s, Reachable S s → P s

def InductiveInv (S : System) (P : S.State → Prop) : Prop :=
  (∀ s, S.init s → P s) ∧ ∀ s a s', P s → S.step s a s' → P s'

theorem invariant_of_inductive {S : System} {P : S.State → Prop} :
    InductiveInv S P → Invariant S P := by
  intro h s hr
  induction hr with
  | init hi => exact h.1 _ hi
  | step _ hs ih => exact h.2 _ _ _ ih hs

def Excludes {σ : Type} (P : σ → Prop) : Prop := ∃ s, ¬ P s

/-- Some state satisfies `init`. -/
def Live (S : System) : Prop := ∃ s, S.init s

inductive Steps (S : System) (acts : S.Action → Prop) : S.State → S.State → Prop
  | refl (s : S.State) : Steps S acts s s
  | tail {s t u : S.State} {a : S.Action} :
      Steps S acts s t → acts a → S.step t a u → Steps S acts s u

def Moves (S : System) (acts : S.Action → Prop) : Prop :=
  ∃ s a s', Reachable S s ∧ acts a ∧ S.step s a s'

/-- What a contract says of the integer result of a call. `among` is not
empty by construction. -/
inductive Results
  | void
  | among (first : Int) (rest : List Int)
  | unbounded

def Results.admits : Results → Option Int → Prop
  | .void, r => r = none
  | .among c cs, r => ∃ v, r = some v ∧ (v = c ∨ v ∈ cs)
  | .unbounded, _ => True

inductive Form
  | establishes | refines | writes | functional | codes | opaque
  deriving DecidableEq, Repr

/-- One contract per function. Every form that says something carries the
witness that it does. -/
inductive Contract
  | establishes (component : Nat) (name : String) (S : System) (res : Results)
                (sat : Live S)
  | refines     (component : Nat) (name : String) (S : System)
                (acts : S.Action → Prop) (res : Results)
                (moves : Moves S acts) (narrows : ∃ a, ¬ acts a)
  | writes      (component : Nat) (name : String) (S : System) (res : Results)
                (sat : Live S)
  | functional  (component : Nat) (name : String) {α β : Type} (spec : α → β)
                (varies : ∃ a b, spec a ≠ spec b)
  | codes       (component : Nat) (name : String) (first : Int) (rest : List Int)
  | opaque      (component : Nat) (name : String)

def Contract.form : Contract → Form
  | .establishes .. => .establishes
  | .refines .. => .refines
  | .writes .. => .writes
  | .functional .. => .functional
  | .codes .. => .codes
  | .opaque .. => .opaque

def Contract.component : Contract → Nat
  | .establishes c .. => c
  | .refines c .. => c
  | .writes c .. => c
  | .functional c .. => c
  | .codes c .. => c
  | .opaque c .. => c

def Contract.name : Contract → String
  | .establishes _ n .. => n
  | .refines _ n .. => n
  | .writes _ n .. => n
  | .functional _ n .. => n
  | .codes _ n .. => n
  | .opaque _ n => n

/-- The system a contract is a member of, if any. -/
def Contract.system : Contract → Option System
  | .establishes _ _ S .. => some S
  | .refines _ _ S .. => some S
  | .writes _ _ S .. => some S
  | _ => none

/-- The meaning of the five forms that have one: what step 3 transcribes. -/
def InitCall (S : System) (res : Results) (post : S.State) (ret : Option Int) : Prop :=
  S.init post ∧ res.admits ret

def RefinesCall (S : System) (acts : S.Action → Prop) (res : Results)
    (pre post : S.State) (ret : Option Int) : Prop :=
  Steps S acts pre post ∧ res.admits ret

def WritesCall (S : System) (res : Results) (pre post : S.State) (ret : Option Int) : Prop :=
  RefinesCall S (fun _ => True) res pre post ret

def FunctionalCall {α β : Type} (spec : α → β) (input : α) (output : β) : Prop :=
  output = spec input

def CodesCall (first : Int) (rest : List Int) (ret : Option Int) : Prop :=
  (Results.among first rest).admits ret

theorem init_reachable {S : System} {res : Results} {post : S.State} {ret : Option Int} :
    InitCall S res post ret → Reachable S post :=
  fun h => Reachable.init h.1

theorem steps_reachable {S : System} {acts : S.Action → Prop} {s s' : S.State} :
    Reachable S s → Steps S acts s s' → Reachable S s' := by
  intro hr hs
  induction hs with
  | refl => exact hr
  | tail _ _ hstep ih => exact Reachable.step ih hstep

theorem call_preserves {S : System} {P : S.State → Prop} {acts : S.Action → Prop}
    {res : Results} {pre post : S.State} {ret : Option Int} :
    Invariant S P → Reachable S pre → RefinesCall S acts res pre post ret → P post :=
  fun hinv hr hc => hinv post (steps_reachable hr hc.1)

end Cleanroom
```

## Appendix B: the Rocq prelude

`skills/cleanroom-sl/references/prelude/Cleanroom.v`
(sha256 `b91b7e3e4b875d49aff5f1076fbc9a44f2c8bb139a22e78292dd788f53709f26`; compiled with `From Coq` in place of `From Stdlib`,
§9):

```coq
(* The pinned prelude of the cleanroom model. Not edited by a model author. *)
From Stdlib Require Import String ZArith List.

Record System : Type := {
  State : Type;
  Action : Type;
  init : State -> Prop;
  step : State -> Action -> State -> Prop }.

Inductive Reachable (S : System) : State S -> Prop :=
  | R_init (s : State S) : init S s -> Reachable S s
  | R_step (s : State S) (a : Action S) (s' : State S) :
      Reachable S s -> step S s a s' -> Reachable S s'.

Definition Invariant (S : System) (P : State S -> Prop) : Prop :=
  forall s, Reachable S s -> P s.

Definition InductiveInv (S : System) (P : State S -> Prop) : Prop :=
  (forall s, init S s -> P s) /\ forall s a s', P s -> step S s a s' -> P s'.

Theorem invariant_of_inductive (S : System) (P : State S -> Prop) :
  InductiveInv S P -> Invariant S P.
Proof. intros [H0 H1] s Hr. induction Hr; eauto. Qed.

Definition Excludes {sigma : Type} (P : sigma -> Prop) : Prop := exists s, ~ P s.

Definition Live (S : System) : Prop := exists s, init S s.

Inductive Steps (S : System) (acts : Action S -> Prop) : State S -> State S -> Prop :=
  | S_refl (s : State S) : Steps S acts s s
  | S_tail (s t u : State S) (a : Action S) :
      Steps S acts s t -> acts a -> step S t a u -> Steps S acts s u.

Definition Moves (S : System) (acts : Action S -> Prop) : Prop :=
  exists s a s', Reachable S s /\ acts a /\ step S s a s'.

Inductive Results : Type :=
  | r_void
  | r_among (first : Z) (rest : list Z)
  | r_unbounded.

Definition admits (r : Results) (ret : option Z) : Prop :=
  match r with
  | r_void => ret = None
  | r_among c cs => exists v, ret = Some v /\ (v = c \/ In v cs)
  | r_unbounded => True
  end.

Inductive Form : Type :=
  F_establishes | F_refines | F_writes | F_functional | F_codes | F_opaque.

Inductive Contract : Type :=
  | establishes (component : nat) (name : string) (S : System) (res : Results)
                (sat : Live S)
  | refines (component : nat) (name : string) (S : System)
            (acts : Action S -> Prop) (res : Results)
            (moves : Moves S acts) (narrows : exists a, ~ acts a)
  | writes (component : nat) (name : string) (S : System) (res : Results)
           (sat : Live S)
  | functional (component : nat) (name : string) (A B : Type) (spec : A -> B)
               (varies : exists a b, spec a <> spec b)
  | codes (component : nat) (name : string) (first : Z) (rest : list Z)
  | opaque (component : nat) (name : string).

Definition form (c : Contract) : Form :=
  match c with
  | establishes _ _ _ _ _ => F_establishes
  | refines _ _ _ _ _ _ _ => F_refines
  | writes _ _ _ _ _ => F_writes
  | functional _ _ _ _ _ _ => F_functional
  | codes _ _ _ _ => F_codes
  | opaque _ _ => F_opaque
  end.

Definition component (c : Contract) : nat :=
  match c with
  | establishes n _ _ _ _ => n
  | refines n _ _ _ _ _ _ => n
  | writes n _ _ _ _ => n
  | functional n _ _ _ _ _ => n
  | codes n _ _ _ => n
  | opaque n _ => n
  end.

Definition name (c : Contract) : string :=
  match c with
  | establishes _ k _ _ _ => k
  | refines _ k _ _ _ _ _ => k
  | writes _ k _ _ _ => k
  | functional _ k _ _ _ _ => k
  | codes _ k _ _ => k
  | opaque _ k => k
  end.

Definition system (c : Contract) : option System :=
  match c with
  | establishes _ _ sys _ _ => Some sys
  | refines _ _ sys _ _ _ _ => Some sys
  | writes _ _ sys _ _ => Some sys
  | _ => None
  end.

Definition InitCall (S : System) (res : Results) (post : State S) (ret : option Z) : Prop :=
  init S post /\ admits res ret.

Definition RefinesCall (S : System) (acts : Action S -> Prop) (res : Results)
    (pre post : State S) (ret : option Z) : Prop :=
  Steps S acts pre post /\ admits res ret.

Definition WritesCall (S : System) (res : Results) (pre post : State S) (ret : option Z) : Prop :=
  RefinesCall S (fun _ => True) res pre post ret.

Definition FunctionalCall {A B : Type} (spec : A -> B) (input : A) (output : B) : Prop :=
  output = spec input.

Definition CodesCall (first : Z) (rest : list Z) (ret : option Z) : Prop :=
  admits (r_among first rest) ret.

Theorem init_reachable (S : System) (res : Results) (post : State S) (ret : option Z) :
  InitCall S res post ret -> Reachable S post.
Proof. intros [H _]. apply R_init. exact H. Qed.

Theorem steps_reachable (S : System) (acts : Action S -> Prop) (s s' : State S) :
  Reachable S s -> Steps S acts s s' -> Reachable S s'.
Proof.
  intros Hr Hs. induction Hs as [|s t u a Hs IH Ha Hst].
  - assumption.
  - eapply R_step. apply IH; assumption. exact Hst.
Qed.

Theorem call_preserves (S : System) (P : State S -> Prop) (acts : Action S -> Prop)
    (res : Results) (pre post : State S) (ret : option Z) :
  Invariant S P -> Reachable S pre -> RefinesCall S acts res pre post ret -> P post.
Proof. intros Hinv Hr [Hs _]. apply Hinv. eapply steps_reachable; eassumption. Qed.
```

## Appendix C: the scratch file of the typed reader

What `bin/cc-model-check.sh --depth` generates, here for the Lean twin
(`Toy`: `c_toy_new` `establishes`, `c_toy_open` `refines`, `c_toy_poke`
`writes`, `c_toy_len` `functional`, `c_toy_flush` `codes`, `c_toy_log`
`opaque`; `c_toy_cheat`, a `refines` whose `moves` proof is an axiom;
`c_toy_myst`, a `functional` over `fun x => (x, mystery x)` with `opaque
mystery`).

```lean
import Lean
import Toy
open Cleanroom
-- 1. what the lexer read, confirmed by reduction
example : Toy.c_toy_new.form = .establishes := rfl
example : Toy.c_toy_open.form = .refines := rfl
example : Toy.c_toy_open.component = 1 := rfl
example : Toy.c_toy_open.name = "toy_open" := rfl
example : Toy.c_toy_open.system = some Toy.Session := rfl
example : Toy.c_toy_poke.form = .writes := rfl
example : Toy.c_toy_len.form = .functional := rfl
example : ∃ h, Toy.c_toy_len = .functional 2 "toy_len" Toy.frameLen h := ⟨_, rfl⟩
example : Toy.c_toy_flush.form = .codes := rfl
example : Toy.c_toy_log.form = .opaque := rfl
-- 2. the pair check of an invariant row (the system is the row's)
example : ∃ P, Invariant Toy.Session P ∧ Excludes P :=
  ⟨_, Toy.opened_counted, Toy.opened_counted_excludes⟩
-- 3. the probe of a law row: no error on its line means "trivial"
example : True := by
  have : type_of% Toy.frame_len_ge := by first | trivial | (intros; rfl) | (intros; trivial)
  trivial
-- 4. axioms
#print axioms Toy.opened_counted
#print axioms Toy.opened_counted_excludes
#print axioms Toy.frame_len_ge
#print axioms Toy.c_toy_open
#print axioms Toy.c_toy_cheat
#print axioms Cleanroom.call_preserves
-- 5. constants of the model without a body (`opaque`, `partial`)
open Lean Elab Command in
elab "#bodiless " ids:ident+ : command => do
  let env ← getEnv
  for id in ids do
    let root ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
    let mut seen : NameSet := {}
    let mut todo : Array Name := #[root]
    let mut bad : Array Name := #[]
    while !todo.isEmpty do
      let n := todo.back!
      todo := todo.pop
      if seen.contains n then continue
      seen := seen.insert n
      match env.find? n with
      | some ci =>
        if env.getModuleIdxFor? n |>.isSome then
          let m := env.header.moduleNames[(env.getModuleIdxFor? n).get!.toNat]!
          if m.getRoot == `Init || m.getRoot == `Std || m.getRoot == `Lean
              || m.getRoot == `Cleanroom then continue
        if ci matches .opaqueInfo _ then bad := bad.push n
        for c in ci.getUsedConstantsAsSet do todo := todo.push c
      | none => pure ()
    logInfo m!"bodiless {root}: {bad}"
#bodiless Toy.c_toy_len Toy.c_toy_myst Toy.opened_counted
-- 6. the pairs file
#check (Toy.opened_counted)
#check (Toy.frame_len_ge)
#print Toy.OpenedCounted
#print Toy.Session
#print Toy.St
#print Toy.Act
```

Its output, apart from the pairs: one error, on the probe (`frame_len_ge`
is not trivial; for `∀ n : Nat, n = n` and `True` the probe passes and the
row is `trivial`); no axiom for the theorems and the honest contract;
`'Toy.c_toy_cheat' depends on axioms: [Toy.cheat]`; `bodiless
Toy.c_toy_len: []`, `bodiless Toy.c_toy_myst: [Toy.mystery]`. The `foreign`
mark is read by the generator from the `#check` line of a `law` theorem:
`Toy.frame_len_ge : ∀ (p : List Nat), 4 ≤ Toy.frameLen p` names the model;
`∀ (n m : Nat), n + m = m + n` does not.

The Rocq form requires the model's modules without importing them, so that
`Check` prints qualified names; it uses `Check (eq_refl : …)` with explicit
scopes (`1%nat`, `"toy_open"%string`), `Check (ex_intro _ _ eq_refl : exists
h, c = functional 2 "toy_len"%string _ _ frameLen h)`, `Print Assumptions`
(which lists a `Parameter` or an `Axiom` under a specification: Rocq has no
constant without a body that it does not list), and for the probe a tactic
that does not stop the file:

```coq
Ltac lawprobe t k :=
  let T := type of t in
  tryif (assert T by (timeout 5 (first [ exact I | intros; reflexivity | intros; exact I ])))
  then idtac "TRIVIAL" k else idtac "SAYS" k.
Goal True. lawprobe frame_len_ge "P2". lawprobe nothing "P3". Abort.
```

## Appendix D: formats, verbatim for their home files

**`PROPERTIES.tsv`** (home: `model-authoring.md`), tab-separated, one row
per `P<n>`:

```
property	component	kind	system	theorem	excludes	grade	reason
```

`kind`: `invariant`, `law`, `liveness`. `system`: the `System` value of an
`invariant` row, else `-`. `excludes`: a theorem of type `Cleanroom.Excludes
P` for the same `P`, or `-`. `grade`: `thm`, `def`, `assumed`. `reason`: `-`
for `thm`; otherwise `unproved: <the step that failed>`, `needs I<n>`, or
`liveness` (then `theorem` and `excludes` are `-` and `grade` is `def`).

**The depth report** (home: `report-format.md`), one fact per line:

```
depth: <n> (<reason>) | legacy (<reason>)
excluded: <n> names (<12 hex> | -)
boundary: all | C<n> …
component C3 stateful members 21 establishes 1 refines 12 writes 8 functional 9 codes 6 opaque 5
shape C3 <system> members 21 action-sets 9
shape C3 functional 9 specs 7 anchored 3
share C3 weak 11/41
property P4 C3 safety invariant thm - audit:faithful
property P5 C3 safety law thm trivial audit:-
members C3 <system> establishes: <key> refines: <key> … writes: <key> …
DEBT C-D2 C3 opaque 5
DEBT C-D8 C3 codes 6
DEBT C-D3 P5 trivial | foreign | def unproved: <reason>
DEBT C-D4 C3 no-invariant | no-members | no-functional
DEBT C-D5 C2 unspecified | no-safety | legacy
progress: <safety P not proved> <stateful components without a proved invariant>
judged: auditor <actor | -> statements <faithful>/<rows>; H8 PENDING | accepted | rejected | stale
```

`action-sets` and `specs` count distinct argument texts as the lexer reads
them; `anchored` counts specifications that are one identifier declared in
the system layer, which the typed reader confirms. They are INFO.

**The typed file** `repro/depth-typed-<12 hex>.txt` (home:
`report-format.md`):

```
depth-typed 1
model-sha256: <64 hex>
prelude-sha256: <64 hex>
systems-sha256: <64 hex>
tool: <the line of `lean --version`, or of `bin/cc-model-check.sh --identity`>
typed <key> <form> <component> <system | ->
pair P<n> ok
law P<n> trivial | foreign | says
bodiless <name> …
DEPTH-CHECK PASS | FAIL
```

**The frame files** (home: `overlay-ledgers.md`).
`PREFIX-acsl/frame/<system>.footprint`:

```
system <qualified name of the System value>
ghost <ghost variable>
field <struct>.<member>
link <ACSL predicate, one label>
frame <ACSL predicate, two labels>
```

`PREFIX-acsl/frame/<system>.tsv`, one line per function of the scope that
is not excluded:

```
function	how	callers	evidence
```

`how`: `member`, `link`, `assumed`. `callers`: `verified` or `entry` on a
`member` line, `-` otherwise. `evidence`: the recipe log of the proof, or
`-` for `assumed`.

## Appendix E: disposition of review 3

Review 3 (2026-12-18, verdict: implement with changes) made 17 findings,
commented three flagged additions and seven open questions, and listed the
earlier findings it held partially or not resolved.

| # | Finding | Disposition | Reason | Where |
|---|---|---|---|---|
| 1 | a debt-free toy passes every rule; "not possible" is false; three probes; pairs file; footprint; consider a system session | **Adapted** | the claim is removed and replaced by §2 (what is computed, what is judged). The toy was re-run: it now fails, then gives `trivial`, then `foreign`, then no debt, and that last model is a committed fixture. Probes (i) and the constancy probe became constructor witnesses (`narrows`, `varies`, `writes` as a form of its own), which do not depend on reduction; (ii) is the `law` probe, with `foreign` added; (iii) is the walk for constants without a body. The pairs file prints the `law` types and the member counts; the footprint names a real field; the defence that remains is three named judges with a gate, a decision (`H8`) and ETR columns | §2, §3.4, §3.5, §3.6, §3.8 |
| 2 | the loop and the share reward a change of constructor and fail an honest model | **Adopted, further** | the share is out of the floor, printed only; no form line is ever staged; the loop runs on system sessions only, on a pair about properties; the third element proposed for the tuple (frame-only members) is not kept, since it too falls to a change of constructor | §3.5, §3.7 |
| 3 | a system session staged without the outline | **Adopted** | `--systems` on the two model roles; the layer is audited before contracts and frozen by a digest | §3.4, §3.6, §3.7 |
| 4 | the rollout window; the shallow clone; no repository; three kinds of legacy model; adopted prelude; toolchains; principle 8 | **Adopted** | a marker file shipped by the last commit of stage 2, with the rule that a failing rule belongs to a format; shallow or absent repository reads `toe.json`, where `depth_format` is a compared key; a shallow format-1 clone starts no session; the table of cases; any listed digest for an adopted model; the prelude under four more toolchains and a probed test; "code-blind prompts" | §3.1, §2.4, §9 |
| 5 | the frame row is unsound for a pointer into the state, `assigns *p`, an incomplete struct | **Adapted** | not a stricter reading of `assigns`, which no tool here reads: a frame predicate proved by WP as a postcondition, re-run on the counter-example (it now fails on the caller). `no-access` is dropped; what is not proved is an explicit `assumed` line under the existing `frame` trust id | §3.8, §9 |
| 6 | member preconditions at call sites | **Adopted** | the `callers` cell of a member line, and the `other` trust id for `entry` members | §3.8, App. D |
| 7 | no form for the constructor of the state; instances | **Adopted** (the constructor) | `establishes`, `InitCall`, `init_reachable`, compiled in both languages; instances are one stated paragraph and the main unknown of stage 3 | §3.4, §3.8, App. A, B |
| 8 | the once-per-key bound is checked late; `redescribe.txt` unchecked | **Adopted** | C-B11 in the candidate gate, before Author B; it compares the changed entries of the candidate outline with the `**Keys:**` line, which is what `redescribe.txt` produces; the batch sentence in `barrier.md` | §3.8 |
| 9 | C-C22 over-reaches; the typed file is unbound; no typed file | **Adopted** | narrowed to the FAIL lines of the two methods, components inside a boundary a person typed; the `X` line leaves C-D5; head digests and a mismatch exit; no typed file refuses the `PASS`; shipped as WARN until the user decides | §3.5, §3.9, §8 |
| 10 | the first `keys:` cell shrinks the count; `VERIFIED` is not a contract | **Adopted, further** | `keys:` narrows no count at all (cap, debt, table); three numbers are printed; C-C22 on 6.2C counts every `opaque` contract while any TSFI line has no cell; a `VERIFIED` row counts only when its `SA#` names a catalogue row | §3.9 |
| 11 | what lifts `R-DEPTH`; liveness SFRs; a subsystem home line; ETR §5.2 | **Adopted**, one part **rejected** | the `Active while` and "what lifts it" cells; the SFR sentence; the tables in §5.2 and the uncovered ids in §3. No `SUBSYSTEM` home line: C-C22 works on the components of the boundary, so the map stays the evaluator's reading and one more agent-typed list is avoided | §3.9 |
| 12 | constancy differs between languages; the Rocq probe can run for ever; error kinds; names; root `Cleanroom`; module `System` | **Adopted** | no constancy probe is left (a witness); the `law` probe has `Timeout 5` and a name check before it; the three limits are in §3.4 | §3.4, §3.5, App. C |
| 13 | canary list of `depth/`; one home for the depth report; phase 1 prints lines that do not exist; a WARN in C-D1; the order of the readers; the sandbox of the typed reader | **Adopted** | each as asked; the naming test of C-D1 is removed (the system author never sees a key) | §3.2, §3.5, §3.7, §4, §7 |
| 14 | two efforts are low | **Adopted** | 2a split by language, a stage for layers and judges, the switch last; 3 split into fixture and measurement | §7 |
| 15 | two criteria not mechanical | **Adopted** | the toy has an exact expected output; C-V9 is required on a stated threshold | §7 |
| 16 | the fixture needs a repository; the stage-4 overlay may fail | **Adopted** | marker and prelude in the first commit; the fallback tree is counted in stage 4 | §7 |
| 17 | size | **Adapted** | the body keeps its size although it gains §2, the system layer and `H8`; the formats, the two prelude files and the scratch file are appendices, to be moved verbatim into their home files; the diagnosis and the per-file table stay, because this document must stand alone | — |
| add. 1 | the share of one half | **Adopted** | as finding 2 | §3.5 |
| add. 2 | C-C22 | **Adopted** | as finding 9 | §3.9 |
| add. 3 | the once-per-key exception | **Adopted** | as finding 8; still the user's to take | §3.8, §8 |
| Q3 | machine-readable `H1` | **Adopted** | `components:` in the outcome, read by C-C17, settled in stage 4 | §3.9 |
| Q5 | `no-access` | **Adopted** | start without it | §3.8, §8 |
| Q6 | a `P<n>` no SFR cites | **Adopted** | two sets in the residual text | §3.9 |
| Q1, Q2, Q4, Q7 | | **Adopted** | as above; Q7 left unclaimed | §8 |
| r2 1, v1 3 | migration: partially resolved | **Resolved by** finding 4 | | §3.1 |
| r2 2, v1 2, v1 4 | `codes`, the floors, the counter: partially resolved | **Not resolvable by a rule; stated** | §2 says so and assigns the question to the judges; the cheap moves are closed by witnesses | §2, §3.5 |
| r2 4, v1 11 | the frame condition: partially resolved | **Resolved for the example run**, open for several instances | findings 5 to 7 | §3.8, §8 |
| r2 12 | 6.2C and the narrowing | **Resolved by** finding 10 | | §3.9 |
| r2 15 | the stop rule rewards a change of form | **Resolved by** finding 2 | | §3.7 |
| r2 16 | acceptance | **Resolved by** finding 15 | | §7 |
| r2 Q4 | `H1` must be settled before stage 4 | **Resolved** | | §3.9 |
