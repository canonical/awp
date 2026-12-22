# A better formal model for the cc driver: three separable changes (version 6)

Date: 2026-12-20. Status: specification; the open questions Q1, Q2, Q3, Q9,
Q13, Q15, Q17 and Q18 were decided by the user on 2026-12-21 (§11). This is the
final version: it revises `design/better-formal-model-for-cc-5.md` after
`design/better-formal-model-for-cc-review-5.md`, and it makes Lean and Rocq
play equal roles (§6). It is self-contained. Experiments are in
`.work-more-proofs/bfm-v6/` (git-excluded); §12 says what was run.

Sources: **cmp** is `examples/cc/apparmor/about-new-lean-model.md`, which
compares two Lean models of the AppArmor LSM: **A**, the model of a campaign
on Linux 7.4-rc7 in depth format 1, which is not in this repository, and
**B**, `examples/cc/apparmor/lean/`, an older functional model without a
state machine. **rep** is `20236-12-20-1-better.md` (repository root), the
status of the campaign that built A.

The document says how to change the skills of `--driver cc` so that a future
model, in Lean or in Rocq, of any C code base, keeps what A does well
(cmp §6) and gains what B does well (cmp §5).

## §0 Scope and structure

1. **Detailed here: skills only**, under `templates/common/skills/`:
   `cleanroom-sl/` (the prompts, `references/model-authoring*.md`,
   `architecture-outline.md`, `barrier.md`, the preludes
   `references/prelude/Cleanroom.{lean,v}`, the marker
   `references/depth-format`), `cc7-sl/` and `cc-eal7/`.
2. **One line each**: step 3 (`templates/c/skills/model-acsl-sl/`,
   `model-acsl-monitoring/`), the tools and the tests. Two exceptions, each
   the answer to a failure of the campaign and useless as one line: the
   typed reader (Part A) and the rule on callees of step 3 (Part B).
3. **Generic.** AppArmor facts are evidence; no rule names an AppArmor
   function, property or mechanism.
4. **Three parts.**

   | Part | What | Sections | Depth format | Frozen? |
   |---|---|---|---|---|
   | **A** | the typed reader answers by a program of its own, and the kernel is asked again | §3, stage A of §10 | every format | no: it can be corrected after it ships |
   | **B** | a row of step 3 waits for the functions its proof names | §4, stage B of §10 | every format, WARN until asked | no |
   | **C** | depth format 2: two forms, carriers, `differs`, abstractions | §5, stages 1 to 8 of §10 | 2 | yes, with its format |

   **Order.** A and B are one commit each, in either order. **C needs both
   merged first**: its typed lines are answers of the reader of Part A, and
   its stage 6 turns the rules of Part B on.
5. **Lean and Rocq are equal** (L9, §6): every rule has a mechanism in each
   language, each mechanism was attacked or its risk is listed with an
   acceptance criterion, and every appendix was compiled in both.
6. **Not in scope**: the rulings on P13 and P14; any edit of an existing
   campaign; the Rust driver.
7. **Open questions stay open** (§11). The text applies the proposed default
   of each and marks the place `[Q<n>]`.

## §1 Diagnosis

Model A is ten transition systems with 26 proved properties and a pinned
prelude; its 745 contracts are 349 `opaque`, 97 `codes`, 243 `refines` and
50 `writes` (result unbounded), 6 `functional`. Model B is a functional data
model: 94 one-step theorems, 745 `pre`/`post` contracts, eleven caller-side
tags, six declared idealizations, and no state. Each has the weakness the
other lacks. **A's systems say little about a function**: `RefinesCall` is
`Steps S acts pre post ∧ res.admits ret`, so a hook that "refines `mediate`,
result unbounded" cannot be violated by its return value. **B's contracts
say little about the system**: nothing links them to a property or to a
reachable state.

| # | Fact (rep, cmp) | Answer here | Not covered |
|---|---|---|---|
| E1 | The Frama-C proof T27 of P14 on the ptrace hook was `VERIFIED 7/7`, then **rejected** by the fidelity audit: the hook's contract only forwarded an assumed stub for `aa_may_ptrace`, false of the real code. 8 of the 17 rows of `tcb.tsv` are other functions of the scope "to prove later" | Part B: the hook's row is terminal only once the contract row of every function its text names is checked on the C. Part C: carriers, and a `differs` row when the callee's entry states the shortcut | A stub that says more than what its callee is proved against, seen by the caller's unit only: Gate Φ (§4) |
| E2 | 349 `opaque` and 97 `codes`; C10 entirely so | Part C: `relates`; the order of work | No rule forces a form: debt never blocks |
| E3 | C12 has no invariant; C10, C11, C13 no stated state | C-B9 and the reviewer's point 6, as today | Only a better intent, approved by a person |
| E4 | P13 and P14: the approved intent and the kernel disagree; found in step 3. The person ruled P14 "code is right", P13 "decide later" | Part C: a `differs` row with its theorem, a decision row `H9.<n>`, a cap no agent act lifts | The ruling itself. An entry that does not state the behaviour |
| E5 | `bin/cc-model-check.sh` reported pairs as ok when the model's root module failed to import | Part A | — |
| E6 | The model audit passed after three fix rounds; one contract session holds 745 keys | Part C adds no file per key and no extra continue; members are computed | Whether one session holds it: the pilot |
| E7 | 243 `refines` with an unbounded result | Part C: `performs`, the `unbounded` count | — |
| E8 | Abstractions not declared; one bit for a permission set; a decision inlined in `step`; definitional proofs unflagged | Part C: `ABSTRACTIONS.tsv`, the `A<n>` lines, four auditor lines | What the auditors miss (§5.3) |

**Rules this design keeps.**

1. **The barrier.** Author B never sees the C. Nothing new flows toward the
   intent or the system layer. The specification is never bent toward the
   code (`cleanroom-sl/SKILL.md`).
2. **Human-only acts.** No agent writes a `human:` row, sets `DECIDED`,
   attests an exemption or rules on a disagreement of intent and code.
3. **Two layers.** The system session stays outline-blind; the system layer
   is frozen after its audit (C-D0).
4. **A rule belongs to a format** (`barrier.md`, *The depth format*): a
   prelude change or a FAIL rule on a code-blind product comes with a new
   format and its prompts in one commit. `PRELUDE_DIGESTS` is append-only.
5. **Debt never blocks**, the absence of debt is not a result, and what an
   author could choose to lower the bar is not the author's.
6. **A reader fails closed** (`.kb/cc-corpus.md`): it accepts what it
   positively reads, and never looks for what is forbidden.
7. **A mechanical test is added only where no judge exists.**

## §2 Requirements

**Keep** (cmp §6). No change may weaken one of these.

| # | Strength of A | Guard |
|---|---|---|
| K1 | Systems, reachability, invariants; `call_preserves`; a witness per invariant | every definition, constructor and theorem of the format-1 prelude keeps its name, type and meaning; the new member form preserves every invariant **with no hypothesis on its precondition** (`performs_preserves`); the format-1 fixtures build against the new preludes (run, §12) |
| K2 | Atomic sets, no orphan, the forwarding record, reference lifecycles | a relation never stands in for a member: the floor C-D4 is computed as today, `performs` being one more member form |
| K3 | Identifier tables, automaton laws, bounded walks | a property over a history stays an invariant; `law` rows and their probes are unchanged |
| K4 | Boot state, enabling parameter, global mode, fail-closed allocation | configuration and failure modes stay state and actions; their inputs are declared (§5.3), never removed |
| K5 | Both halves of an isolation property; the component map `C<n>` | "never weaken" and the auditor's `weaker`, unchanged; every new table is keyed by `C<n>`, `P<n>` or an outline key |

**Add** (cmp §5, and the campaign).

| # | From | Requirement | Part |
|---|---|---|---|
| L1 | cmp §5.1, E2, E7 | A function can get a contract that relates its result to its inputs or to the step taken, in a form the prover checks is not degenerate; the functions a property rests on (its *carriers*) are known, the members by computation | C |
| L2 | cmp §5.2, E4 | A disagreement between what the outline says a function does and what a property says is found in step 2, as a proved counterexample between two definitions of the model. It reaches a person and step 3, never the intent; no agent rules on it, and no agent act removes its effect | C |
| L3 | cmp §5.3, E8 | Every assumption on the environment is declared, binds something, is used, and is compared with the line of the intent it comes from; every free input that stands for an unmodelled mechanism is listed | C |
| L4 | cmp §5.4, §5.8 | Caller-side conditions and the kinds of oddities are kept as notes for step 3: a paragraph of a prompt, no file, no rule | C |
| L5 | cmp §5.5, §5.6 | A datum the intent describes with parts keeps its parts; a decision is a named function; a guarantee relative to another mechanism is a property over a declared input | C |
| L6 | cmp §5.7 | The audit says which theorems hold by unfolding or by a dedicated branch | C |
| L7 | E1 | **A proof over a callee is recorded as the property only once the callee itself is checked on the C, and every other assumption of a proof is a row of the trusted base.** The rule delays a row; it does not read what a proof assumes | B |
| L8 | E5 | No line of the typed file without a positive answer of the prover, **computed by code the model cannot rewrite, over compiled files a kernel has checked again** | A |
| L9 | the user | **Lean and Rocq play equal roles.** Every rule, guarantee, canary and acceptance criterion has a mechanism in each language; a difference is justified or removed; a mechanism that was only reasoned is a listed risk with its acceptance criterion | A, B, C |

## §3 Part A: the typed reader answers by its own program, in both languages

`templates/common/tools/bin/cc-model-check.sh`, for every depth format, Lean
and Rocq. Skill text: one paragraph of `cc7-sl/references/report-format.md`
(*The typed reader*), which also becomes the single home of the grammar of
every typed line (§5.6).

Today the probes of both languages are text that the prover elaborates
**after** the model is loaded, and a line is `ok` when no error sits on the
line of its probe. Both halves fail. In Lean, importing a module runs its
initializers and puts its syntax extensions in force: four models that prove
`1 = 2` from an axiom wrote the answer of a built-in command, of a command
the probe file defines, and of a command of a separate module (§7.1). In
Rocq, `Require` without `Import` activates no notation, tactic notation or
Ltac2 notation of the model (run, §7.2), but it does activate its global
instances and hints, and the answer asked is not about the term that was
checked: a theorem that takes an axiom through a typeclass instance gave
`pair P1 ok` with its axioms "Closed under the global context", and a proof
through an unguarded fixpoint gave `pair P1 ok` because the line `boom is
assumed to be guarded.` is not read (§7.2, `h03`, `h01`).

**Rule A1, a positive answer.** Every line of the typed file (`typed`,
`pair`, `law`, and the `check`, `rfl`, `axioms` and `bodiless` answers) is
written only from an answer its own question produced. A model that cannot
be loaded (an import or a `Require` that fails) ends the run with one `FAIL
C-D9` that quotes the prover's message, cut to one line as today, and no
other line is printed.

**Rule A2, the model is data; the reader's text is never read in an
environment the model supplies.**

| | Lean | Rocq |
|---|---|---|
| The reader | a program, `CcReader.lean`, whose text is in `cc-model-check.sh` in place of `LEAN_META`. It imports `Lean.Meta` and `Lean.Replay` and nothing of the model | a probe file, `DepthCheck.v`, generated per run, and for the closure of Part C a module `CcReader.v` written in Ltac2 whose text is in `cc-model-check.sh` |
| How it is compiled | by `lean --run` of the model's toolchain **with the toolchain's own search path and nothing else**: `LEAN_PATH` unset, the working directory an empty scratch directory, never `lake env`. A model that holds a module named `Lean` cannot then stand for the library the program imports | `CcReader.v` is compiled **before and without** the model (`-Q <scratch> CcR`, no `-Q` of the model). The probe file `Require`s the model's modules and **never `Import`s one**; it may `Import` modules of the library |
| How it gets the model | the model's library directory (`.lake/build/lib/lean`) is an **argument**. The program sets its search path to the library of the toolchain that runs it (the directory of the running `lean`, from `IO.appPath`; never `findSysroot`, which asks the `lean` on `PATH`) first, then that directory, and loads the modules with `importModules`: no initializer of the model runs and no extension state is loaded | the compiled modules, by `Require` |
| How it answers | through the API: `Environment.find?`, `whnf` and `isDefEq` on the types of constants, `getUsedConstants`, **its own walk for the axioms** (`collectAxioms` changed shape between toolchains), **its own printer** for a type that appears in a parsed line (constant names and applications, `Prod Nat Nat`; never the pretty printer). It elaborates no syntax and evaluates no constant of the model | **each answer is a term the probe file itself defines and the kernel checks**, written with absolute names, `@` and no notation: `Definition cc_<token>_<i> : <statement> := <term>.` The `pair` term is `@ex_intro _ _ _ (@conj _ _ <theorem> <excludes>)` at the type `@ex (State <S> -> Prop) (fun P => and (Invariant <S> P) (@Excludes (State <S>) P))`. A `typed` line is four equations the lexer proposes and the kernel checks (`@eq Form (form <c>) F_refines := @eq_refl _ _`, and the same for `component`, `name`, `system`). The closure is computed by the Ltac2 program through `Env.get`, `Env.instantiate`, `Constr.type`, `Constr.Unsafe.kind`, `Ind.data`, and printed as absolute paths |
| The axioms of an answer | the walk from the theorem of the row, and from the `excludes` theorem | **`Print Assumptions` of the probe's own term** `cc_<token>_<i>`, never only of the names the row gives: whatever elaboration added (an instance, a coercion, a canonical structure) is in that term |
| Where an answer is written | one line per answer on standard output, a last line `done <n>`, exit status 0; anything else is one `FAIL C-D9`. Nothing of the model can print: none of its code runs | **one file per answer** (`Redirect "cc-<token>-<i>"`), the token drawn for the run. Standard output is never read for an answer: code of the model does run while a probe sentence is elaborated (a `Hint Extern` printed forged marks, §7.2 `h12`) |
| What an `axioms` answer may be | a list of names, each allowed (`propext`, `Classical.choice`, `Quot.sound`, an axiom `IDEALIZATIONS.md` names) | exactly the line `Closed under the global context`, or `Axioms:` followed by lines `<full name> : <type>` (and their indented continuation lines) of allowed names, printed under `Set Printing Fully Qualified` and `Set Printing All`. **Any other line is a `FAIL C-D9`**: `… is assumed to be guarded.`, `… is assumed to be positive.`, `… relies on an unsafe hierarchy.`, `used in … to prove` |

**Rule A3, the kernel is asked again, in the same run, in both languages.**
A compiled file is not trusted because the build ended well: `set_option
debug.skipKernelTC true in` inside a tactic block, or one table of
`lakefile.toml`, gives a Lean `theorem anything : False` with no axiom
(§7.1); `Unset Guard Checking` or `#[bypass_check(positivity)]` gives the
same in Rocq.

| | Lean | Rocq |
|---|---|---|
| Mechanism | the reader **replays** every constant of the model's modules in a kernel environment that holds only the modules of the toolchain (`Lean/Replay.lean`, about 25 lines of the program, Appendix G), before it answers anything | `rocqchk -silent -o -norec <module>` for every module of the model, before the probe file is compiled; its `CONTEXT SUMMARY` is read by the reader the build gate has today (`read_rocqchk`) |
| A failure | one `FAIL C-D9 replay: <kernel message>` | one `FAIL C-D9 rocqchk: <reason>`: an exit status that is not 0, an axiom under `<Root>.` that is not allowed, or any name under one of the three headings "relying on type-in-type", "relying on unsafe (co)fixpoints", "whose positivity is assumed" |
| What is trusted | the toolchain's own modules (`Init`, `Std`, `Lean`): they are the base of the replay. A module of the model that is none of the model's libraries and none of these three roots is a `FAIL C-D9` | the library: `-norec` does not check it again, and the names it lists outside `<Root>.` are not judged in this run. The build gate keeps today's full `rocqchk`, which does |
| Cost, measured on the fixture (§12) | 1.4 s for the whole reader with the replay on a warm cache and an idle host; 81 s on a cold cache, and 40 to 80 s under load, which is the start of `lean --run`, not the replay; 1.9 GB of mapped memory, most of it the toolchain's library, which the program needs with or without the replay. Under the 3 GB cap [Q19] | 0.3 s and 113 MB (`-norec`); the full check of the build gate is 21.7 s and 848 MB |
| The build gate (`bin/cc-model-check.sh PREFIX-formal`) | runs the same program with no question: the replay | unchanged: it already runs `rocqchk` |
| The independent binary | every installed toolchain (4.29.1 to 4.37.1) ships `leanchecker`, which is the same replay as a program of the toolchain. It is the **cross-check of stage A**, not the gate: it agrees with the reader on the fixture and on every canary (§7.1). It must always be given module names: without one it checks every module it finds and was killed here at 8.4 GB | `rocqchk` is that binary |
| Toolchain range | `Lean/Replay.lean` is in all eight installed toolchains. From 4.34.0 `Environment.replay` prints a deprecation warning; a warning is never a failure. The program is compiled by the model's toolchain, so its text must compile under every toolchain a pinned campaign uses: a stage-A test compiles it under each toolchain the prelude test probes, and a toolchain under which it does not compile is one `FAIL C-D9` (it fails closed, the tool is then updated) | the outputs read are those of Rocq 9.2, the only version the tool accepts today. The hostile set was also run under Coq 8.20.1 with the same verdicts; 8.20.1 has no `Set Printing Fully Qualified`, so it stays unsupported |

**Rule A4, the project files have an exact shape** (a `FAIL C-D9` before
anything is built, every format).

| Lean | Rocq |
|---|---|
| `lakefile.toml` holds `name`, `defaultTargets` and `[[lean_lib]]` tables that hold `name` only: no `[leanOptions]`, no `moreLeanArgs`, no dependency, no script. No library is named `Lean`, `Init`, `Std` or `Lake`. `lean-toolchain` is one line `leanprover/lean4:v<version>`. A `lakefile.lean` is refused, as today | `_RocqProject` is the line `-Q theories <Root>` and then one source path per line, as the reader asks today. No other option line: an `-arg`, an `-R` or a second `-Q` is refused |

**Rule A5, two things are not answers and stay apart, in both languages.**
(1) The texts a person reads in the pairs file (a type, a printed
declaration) come from a second run that loads the model's extensions
(Lean: `importModules` with extension state, which runs code of the model;
Rocq: `Print` and `Check` after the `Require`). Its output is copied under a
heading and **never searched for a line**. (2) The `law` mark still runs a
short tactic script over the model in a file of its own: `trivial` is its
answer, `says` the absence of one. Nothing rests on a `says`: it is the
absence of `DEBT C-D3 … trivial`, and the absence of debt is not a result.
Format 2 keeps both honest by a positive list of what a model file may hold
(C-D15, §5.3).

**Does Rocq need a program-style reader?** Decided from the hostile set
(§7.2). For the answers of format 1, no: every attack that gave a false line
gave it through one of three holes (the answer was about another term than
the one checked; a line of `Print Assumptions` was not read; standard output
was trusted), and the probe file as specified closes the three with the
kernel as the only judge. A reader over the compiled files alone (`rocqchk`)
cannot answer `pair`, and is used for what it can answer (rule A3). For the
closure of Part C, yes: `Print All Dependencies` lists constants only, so the
reader gets a program, in Ltac2, with the reach of the Lean one (§5.3).

**What Part A does to a running campaign of format 1.** Nothing, until the
campaign copies the newer `bin/`. Then:

| The campaign's model | Its depth report |
|---|---|
| loads, and no line was a false `ok` | the typed file is byte-identical |
| Lean, two root modules that clash (first mechanism of E5) | one `FAIL C-D9`. `R-DEPTH` is "not measured", which caps ADV_SPM.1, ADV_FSP.6, ADV_TDS.6 and `H8` (`decisions.md`), and C-V9 prints that it cannot check. That is the correct state. The exit is a renamed declaration, which is a rebuild when it sits in the system layer |
| Lean, one root that declares a name of the `Lean` library (second mechanism) | no clash any more: the program does not import `Lean` into the model's environment. A `pair` or an `axioms` answer that was a false `ok` may change; a `typed` line cannot |
| a `lakefile.toml` with another table, a Rocq theorem with an implicit instance argument, an unsafe flag | a `FAIL C-D9` where there was a line: the correct state |

The campaign is told this, and asked which mechanism it met, before it
copies the tool [Q11].

**What Part A does not close.** A model of format 1 can still change what a
person reads in the pairs file and the `law` mark (rule A5); format 2 closes
that with C-D15. The Lean reader trusts the toolchain's modules and the Rocq
reader the library, as every proof does. No answer is known to be forgeable
by a model of either language once rules A2 to A4 hold; what was tried is
§7.

## §4 Part B: a row of step 3 waits for the functions its proof names

Two rules of `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal`,
beside C-V9. That command is part of DONE and reads the ledgers and the
outline. `tcb-check.py` may keep its reading for the loop; nothing rests on a
per-campaign copy any more. Part B is the same for a Lean and a Rocq model:
it reads the C overlay, the ledgers and the contract names of the typed
file.

**No rule recognises a stub.** Frama-C 32.1 proves a caller over a ghost
lemma function, over ghost code that does not terminate, over an `admit`
statement, over a callee with no contract at all (default `assigns`), over a
callee with a body and a false contract in the same unit, over a contract
whose text a per-unit macro changes, and over an unproved `lemma`. So C-V11
reads **names**, and C-V10 reads the first word of each clause against a
list of **what is proved**.

**What is read.** Every `.c` and `.h` file under `PREFIX-acsl/`; the text
each hunk of a file under `PREFIX-acsl/patches/` leaves; the unit of a row,
which is the overlay's own copy of it or the pristine file (`source_dir` of
`toe.json`) with the hunks that name it; **and the pristine `.c` and `.h`
files of `source_dir` that hold the definition of a function of a row or a
`#define` line** (`cc-lint.sh` already reads pristine units). Strings and
plain comments are blanked. Annotations are `/*@ … */` and `//@ …`. An
outline key is a function name.

### C-V11, a row waits for the functions its text names

1. **The functions of a row** are the `function` cells of the rows of
   `verdicts.tsv` that name it (C-V4 asks for at least one).
2. **The definition of a function** is read by one rule: the name at brace
   depth 0, one parenthesis group, then `{`. It is looked for **in every
   file read**, not in the unit only: a `static inline` function of a
   header is found in its header.
3. **The text of a row** is, for each of its functions, the lines from the
   end of the previous top-level `;` or `}` to the closing brace of its
   definition, annotations included. When a function of the row has not
   exactly one definition read so (a macro builds it, an `#if` holds two),
   **the text is the whole unit and every `.h` file read**, and the line
   says `unit+headers`. Added to the text, transitively: the replacement
   text of every macro it names that a file read defines.
4. **The wait.** A row `PROVEN` or `CONFORMS` whose `unit` is not `-` fails
   unless, for every outline key that occurs as a word in its text, other
   than its own functions and the key whose contract the row is, one of:
   - the catalogue holds the contract row of that key and it is `CONFORMS`;
   - that row is **`TOOL-LIMIT` and the `tcb` cell of the waiting row names
     its id**: the catalogue then reads "proved under `<id>`". `TOOL-LIMIT`
     is already a controlled status (a filed bug with a reproducer, or the
     ceiling gate). `OPEN` and `VIOLATION` never satisfy the wait [Q15].

   The contract of a key is the declaration the model gives it
   (`contract_decls` of `cc-lint.sh`, which C-V9 uses today); its row has
   grade `def`. For a key with several definitions (a `static` function
   defined in two files has one key), the wait asks a `VERIFIED` verdict row
   of that key **in the unit of the waiting row**. The line names the row,
   the key, `function` or `unit+headers`, and one of `no contract`, `no
   row`, `not CONFORMS`. *What must have a row* (`overlay-ledgers.md`)
   gains: "a `[def]` gets its row when a row waits for it". A `legacy`
   model, where no contract is read: one WARN that the rule cannot check.

Why this is enough for the natural case: a contract on the prototype of a
key is merged by Frama-C into the specification of its definition when the
key's own unit sees it ("found two contracts … Merging them"). The contract
a caller assumed is then the one the callee is proved against, and a stub
that is false of the code never becomes `CONFORMS`.

What the wait costs, and what it keeps:

- It is transitive by its own rule, and it is a test of a final state: two
  keys that name each other become `CONFORMS` in one cycle. A hook is
  terminal only when its call tree inside the scope has rows, each
  `CONFORMS` or an accepted `TOOL-LIMIT`. **How deep that tree is for a real
  hook is not known; the pilot measures it** (go condition 6), and the rule
  is WARN until it has [Q13].
- **Nothing is lost while a row waits.** `verdicts.tsv` keeps `VERIFIED` per
  function, and an `OPEN` row may hold `phi` and `evidence`. The WARN of
  C-V7 for an `OPEN` row whose verdict rows are all `VERIFIED` names the
  keys it waits for.
- **A row does not wait in batches.** Its text is its functions, not its
  unit: a row of one hook waits for the callees of that hook. No header is
  added to the overlay for this: `cc-baseline-verify.sh` refuses any line
  that is not an annotation.

### C-V10, an assumption has a row

A clause ends at a `;` outside parentheses, brackets and braces, unless a
binder of the clause **outside parentheses, brackets and braces** (`\forall`,
`\exists`, `\let`, `\lambda`) has not yet taken its `;`. The prefixes
`behavior <name>:` and `for <names>:` are removed before the first word is
read. The clauses of an `axiomatic` block are read like the others.

1. **A positive list of what is proved or declares.** The first word of a
   clause is one of `requires`, `assigns`, `ensures`, `exits`, `allocates`,
   `frees`, `assumes`, `complete`, `disjoint`, `decreases`, `terminates`,
   `assert`, `check`, `loop`, `invariant`, `predicate`, `logic`, `type`.
   **Any other first word** (`admit`, `axiom`, `lemma`, an extension, a word
   the reader does not know) cites a row: a `// tcb: <id>` comment in the
   annotation, the id being a row of `tcb.tsv`; for a `lemma` that
   transcribes a theorem, a `// model: <name>` comment.
2. **Ghost code.** A ghost annotation holds declarations, assignments and
   `if` only: no word followed by `(` other than `if` and `sizeof`, none of
   `while`, `for`, `do`, `goto`, and no nested annotation. Any other ghost
   annotation cites a row.
3. **A function contract is on the definition of an outline key, or cites a
   row.** A contract (an annotation outside a function body with a clause
   of the first eleven words) cites a row, or the model contract it
   transcribes (`// model: <name>`, the convention `phi-canary.py` checks
   today), **unless the code after it is, by the one rule of C-V11, the
   definition of an outline key**. So a contract on a prototype, and a
   contract on a function a macro builds, are "proved under `<id>`",
   whatever builds the function.
4. **A macro cannot carry a clause.** A macro named in an annotation, that
   a file read defines, has a replacement text without `;`; otherwise the
   annotation cites a row.
5. **The row says so.** Every id cited in the text of a `PROVEN` or
   `CONFORMS` row is in its `tcb` cell: the catalogue then reads "proved
   under `<id>`".

### What stays with Gate Φ, severity, and the files of Part B

| File | Change (the one commit of Part B) |
|---|---|
| `cc-lint.sh` | C-V10, C-V11, the option `--callees`; about 400 lines (the prototype is 200 and reads no patch hunk) |
| `model-acsl-sl/references/obligation-kinds.md` | "The contract of a callee is read **as the unit sees it**: `frama-c -print` of the unit, kept beside the recipe log, shows each contract after preprocessing and merging. Each assumed clause is the transcription of the call term of that callee's model contract and says nothing more. For an `opaque` contract: no `ensures` and no `exits`. For `codes`: results only. For a member whose result is `void` or `unbounded`: nothing about `\result`." And: "A clause that cites a `tcb` row states nothing about the result or the effect of a function of the scope." |
| `model-acsl-monitoring/references/overlay-ledgers.md` | the two rules; *What must have a row*; the `TOOL-LIMIT` exit; what neither rule covers: a call through a macro of a header outside `source_dir`, through a function pointer (WP then asks a `calls` clause or a `requires`, which names the callee), from a file given to Frama-C by `-include`; an alias attribute; a fact about a callee written in the caller's own `requires` |
| `model-acsl-monitoring/SKILL.md` | when a proof needs more of a callee than its model contract says, step 3 writes a gap document with a `**Keys:**` line naming the callee (§5.5 item 6). It never writes a stub that says more |
| `tests/` | the canaries of stage B (§10) |

**Severity** [Q13]. **WARN in every depth format, FAIL with the option
`--callees`** (as C-V9 with `--frame`), until the pilot has shown one hook
terminal under the wait; then FAIL in format 2 (stage 6). No test is added
to C-V1 or to any rule that fails today: a running campaign that copies the
new `bin/` gets WARN lines and no new FAIL.

**The case of T27**, two fixtures (stage B). (1) *Written by hand from §4 of
rep, and called that*: a hook in one unit, a contract on the prototype of
its callee in a header under a `stub` row, the callee's unit with the
shortcut; the hook's row `PROVEN` with `phi` `CHECKED`. Expected: one line
of C-V11 that names the hook's row and the callee, `no row`; with the
callee's row added and `OPEN`, `not CONFORMS`. (2) *The replay*, when the
campaign supplies its files [Q10]: the overlay file of T27, its ledgers of
that day and its outline, with one stated edit: the row of T27 is set to
`PROVEN` with `phi` `CHECKED`. Expected, by name: a line of C-V11 on that row
naming `aa_may_ptrace`.

## §5 Part C: depth format 2

### 5.1 The format and the prelude

Part C adds constructors to the prelude and FAIL rules on code-blind
products: by rule 4 of §1 it is **depth format 2**.

- `cleanroom-sl/references/depth-format` holds `2`, in the one commit that
  holds the two preludes and every prompt and reference of §5.2 to §5.5.
  **The prelude only grows** (Appendices A and B); each new digest is
  appended to `PRELUDE_DIGESTS`.
- **A campaign of format 1 is untouched**: its pin gives the old marker,
  prelude and prompts; no rule of format 2 fails it and no line of its depth
  report changes. No command advances a pin: the migration is a new project
  with the same sources, a new intent and its approval. [Q8]
- The typed file of a format-2 model starts with `depth-typed 2`.

The additions are the same in both preludes, term for term; Rocq writes the
two types of a form as explicit arguments and prefixes the projections.

| Addition (Lean; Rocq where the name differs) | Says | Carries |
|---|---|---|
| form `relates c "key" pre post binds` | for an input that satisfies `pre`, the output satisfies `post input output`. `α` and `β` are the model's own types; they may hold a state of a system | `binds : RelatesBinds pre post`: a result admitted for one input is refused for another input that has a result |
| form `performs c "key" S acts pre rel sound narrows sat binds` | the call is a run of the actions `acts` of `S`, and from an input and a state that satisfy `pre` it ends in a state and a result that satisfy `rel input s s' ret`. A **member** of `S`. The result type is a parameter [Q6] | `sound`: under `pre`, from a reachable state, `rel` implies `Steps S acts s s'`; `narrows`: `acts` leaves out an action; `sat`: `rel` holds from a reachable state; `binds : PerformsBinds S acts pre rel` |
| `RelatesCall`; `PerformsCall S acts pre rel i s s' r` | what step 3 transcribes: `pre input → post input output`; **`Steps S acts s s' ∧ (pre i s → rel i s s' r)`** | — |
| `performs_preserves` | a call that satisfies `PerformsCall` from a reachable state ends in a state that satisfies every invariant, **with no hypothesis on `pre`** | — |
| `Contract.In`, `.Out`, `.Pre`, `.Post` (`contract_in`, `contract_out`, `contract_pre`, `contract_post`) | what a contract takes, gives, asks and promises, for `functional`, `relates` and `performs`. For the other five forms `Pre` is `False` | — |
| `Implies c Q`; `Differs c Q` | every outcome contract `c` admits satisfies `Q`, **and** `Q` refuses some outcome of an admitted input; `c` admits an outcome that `Q` refuses | the statement names the contract declaration itself |
| `Assumes A` | an assumption `A : E → Prop` on an input: some value satisfies it and some value does not | — |

`functional` stays: it is the `relates` whose result is a function of the
input. Both new forms are `[def]`, like the six. No `Reaches` definition is
added: no rule would read it, and a prelude only grows, so it can come with
a later format [Q7].

**Why the call term of `performs` holds the steps.** With `pre → rel` alone,
a member whose `pre` holds of one state passes the four witnesses, and its
call term admits, from another reachable state, a post-state that breaks an
invariant; step 3 records an invariant `PROVEN` once every member row is
`CONFORMS` (C-V9). So the term implies the steps unconditionally, as
`RefinesCall` does (`g_narrow_cannot_break`, Appendices E and F).

**What the witnesses refuse, and what they do not** (Appendices E and F,
compiled in both languages). Refused: a `performs` relation that is only its
`Steps` (`vac1`, `vac2`), a `relates` over one input point or whose result
set does not read the input (`vac3`, `g_codes_not_relates`), an `Implies`
whose `Q` refuses nothing (`vac4`), an assumption every value satisfies
(`vac5`), an `Implies` or a `Differs` of one of the five other forms. Not
refused: a member with one state, one call and one result whose relation
says more than its `Steps` (`one_binds`: the run that does nothing is
refused); a member whose result type is `unit` can only bind that way. No
form is called strong: whether a contract says what its entry says is a
recorded line of the model auditor (§5.4). **The floor**: the text of C-D4
does not change; `no-members` reads `performs` as a member form, and
`no-functional` is met by a `functional` or a `relates` contract.

### 5.2 `cleanroom-sl`: the intent

A fifth kind of identified line, in section 4 of the architecture, for a
format-2 campaign [Q3]. Numbered from 1, never renumbered; `C<m>` is a
component of section 3; zero lines is allowed; the statement comes from a
source.

```
- A<n> — C<m> — <name>: <what the sources say the environment, the host or another mechanism does or guarantees>
- A1 — C2 — the transport: the transport delivers no frame longer than 1500 bytes.
- A2 — C1 — the host file permissions: the host refuses an access its own permission bits refuse, before and whatever this system decides.
```

| File | Change |
|---|---|
| `references/architecture-outline.md` | *The identified lines*: the `A<n>` line. New paragraph *A guarantee is a `P<n>` line*: a sentence of sections 1 to 5 that bounds what the system grants or does is restated as a `P<n>` line of section 6, when the sources state it; a guarantee relative to another mechanism names that mechanism's `A<n>` line. New paragraph *Parts of the data*: when the sources describe a datum by its parts, section 2 lists the parts and what each means. Rules table: C-B8 reads "the five kinds" in a format-2 campaign and checks the `A<n>` lines as it checks `X<n>` lines |
| `references/prompts/intent-author.md` | the `A<n>` line and the two paragraphs |
| `references/prompts/intent-reviewer.md` | point 6, three more cases (the reviewer still supplies no property): a guarantee or a limit of sections 1 to 5 that no `P<n>` restates; a `P<n>` that speaks of another mechanism with no `A<n>` line for it, and an `A<n>` line no source supports; a datum that a `P<n>` distinguishes by parts section 2 does not list |

### 5.3 `cleanroom-sl`: the system layer

Every change below is made to the Lean file and to its `-rocq` twin, and
the launcher test of stage 4 asserts that each pair holds the same rule ids
and file names.

**`references/prompts/model-systems.md` and `model-systems-rocq.md`**

1. Product 1, add: *Model the data of section 2 with its parts.* A decision
   with several outcomes or qualifiers is a structure or an inductive type,
   not a boolean. Collapse a datum only when no `P<n>`, `state` or `A<n>`
   line distinguishes its parts.
2. Product 1, add: *A decision is a named function.* What an action decides
   is a function or a predicate of the data model with a name, and `step`
   calls it: a statement about the decision can then be read, and proved,
   without the state machine.
3. New product, *The abstractions*: `model/ABSTRACTIONS.tsv`. Two kinds,
   never merged:
   - **An assumption** constrains the environment. For each `A<n>` line, and
     for each condition on the environment the session needs and no `A<n>`
     states (source `model`): an input of the system of some type `E`; a
     predicate `I<k> : E → Prop` over it that says **no more than its line
     says**, **used as a guard** of `init` or `step`; a theorem
     `I<k>_assumes : Cleanroom.Assumes I<k>`; and a theorem `I<k>_moves :
     Cleanroom.Moves S acts`, **`acts` being exactly the actions the
     predicate guards** (`Cleanroom.Live S` for a guard of `init`). One of
     source `model` also has a home line `- I<k> — …` in
     `IDEALIZATIONS.md`; one of source `A<m>` has none: its sentence is the
     `A<m>` line, approved with the architecture. An axiom named in
     `IDEALIZATIONS.md` stays admitted for an abstract primitive: its row
     has `axiom` as witness, a home line, and its properties are graded
     `assumed`.
   - **An input** constrains nothing. A parameter of an action, or a field
     that `init` or `step` leaves free, that stands for the outcome of a
     mechanism the model does not hold (a check passed, an allocation
     succeeded): one row, with one sentence "stands for …". A row of source
     `model` is debt (C-D13). A plain input (who asks, what is asked) has no
     row.
4. Product 3, add: *A property that holds because one branch of a function
   was written for it is still proved, and the audit will say so.* Do not
   add a branch to make a property true. And the sentence of C-D15.

`PROPERTIES.tsv` keeps its eight columns [Q7].

**`references/model-authoring.md` and `model-authoring-rocq.md`**

1. *The two layers*, the forms table: the rows `relates` and `performs`
   ("the eight forms" in format 2); the two call terms; the floor sentence;
   `Implies`, `Differs`, `Assumes`.
2. New paragraph **Closure**, the one meaning of "names" and "closure",
   **the same in both languages**. It is used for two things only: the
   `rests` list of an abstraction and the digest of a `RELIES.tsv` row.
   - *A declaration of the model* is a constant or an inductive type (a
     structure or a record is one) declared in a file of the model other
     than the prelude. *It names* the declarations of the model that occur
     in its type; in its body too when it is a definition; in the types of
     its constructors when it is an inductive type. **The body of a theorem
     is never read**, nor the value of an opaque constant (Lean: a
     `theorem`, an `opaque`; Rocq: a proof ended by `Qed`).
   - *The closure* of a term is the least set that holds the declarations
     the term names and what each of them names: transitive, and it stops
     at the prelude and at the library. The closure of a system is that of
     its definition; of a statement, that of the type of its theorem; of a
     property `P<n>`, that of the statement of its theorem, with that of its
     system for an `invariant` row.
   - *The reading* of a contract leaves its witnesses out: the arguments of
     its constructor that are no proof.
   - **Computed by the reader's program, never listed by an author, and
     never read from printed text.** Lean: a walk over `getUsedConstants`
     of the type, of the value of a `defnInfo`, of the constructor types of
     an `inductInfo`. Rocq: the Ltac2 program of rule A2, a walk over
     `Constr.Unsafe.kind` of the type (`Constr.type` of `Env.instantiate`),
     of the body of a constant that unfolds (`Std.eval_cbv` with `rConst`
     the constant alone: a `Qed` proof does not unfold, and the `Opaque`
     command does not hide a definition), of the constructor types of an
     inductive type (`Ind.data`, `Ind.get_constructor`). Both walk through
     constructors, projections, recursors and matchers, and **list only the
     names the lexer reads as a declaration of a source file of the model**:
     a name the elaborator makes (`A4.rec`, `step4.match_1`) changes with a
     toolchain and would make every decided `H9.<n>` stale. On the gate of
     Appendix C the two programs list the same eight declarations, the
     inductive type of the actions among them (run, §12).
3. New paragraph **`ABSTRACTIONS.tsv`**, at the root of the model, part of
   the system layer and of `systems-sha256`. **No column says which
   properties rest on a row: that is computed.**

   ```
   kind	id	component	source	object	witness	moves	stands-for
   ```

   | Cell | `assumption` | `input` |
   |---|---|---|
   | `id`; `source` | `I<n>`; `A<m>` or `model` | `-`; `A<m>` (the mechanism is outside the system, by that line) or `model` |
   | `object` | the predicate, in full | the action constructor, or the state field, in full |
   | `witness`; `moves` | the `Assumes` theorem, or `axiom`; the `Moves` (or `Live`) theorem, `-` with `axiom` | `-`; `-` |
   | `stands-for` | `-` | `<parameter>: <one sentence>` |

   The typed reader prints `abstraction I<n> ok rests P<a> P<b> …` (or
   `rests -`): the properties whose closure holds the predicate, and, for a
   witness `axiom`, those whose theorem lists the axiom among its axioms.
   An `input` row rests on every property of the system of its object.

   Rule **C-D12** (FAIL): the header; every `A<m>` of the architecture is
   the source of at least one row; one home line per `assumption` row of
   source `model` or of witness `axiom`, and no other; every object is
   declared in the system layer; the typed file holds `abstraction I<n> ok
   …` for every `assumption` row (the witness is an `Assumes` of the row's
   own predicate; the `moves` theorem is a `Moves` or a `Live` of a system
   whose closure holds the predicate; their axioms are allowed; for
   `axiom`, the gate's existing confirmation); an `input` row names a
   constructor that takes arguments, or a field. Debt **C-D13**: per
   component, the count of `input` rows of source `model`.
4. *Idealizations*: the two kinds; the home line keeps its format and its
   binding to `H3.<n>`. **`IDEALIZATIONS.md` joins the system layer in
   format 2** (`systems-sha256`): a contract session cannot reword a home
   line after the system audit, **and cannot add one**. A contract session
   that would need a new abstract primitive writes the weaker form and one
   line in its notes for step 3.
5. *What the rules guarantee*: add. "No rule says that a relation describes
   its function, that the rows of `RELIES.tsv` name every function a
   property rests on, that the `Q` of a row is the property's own function,
   that an input is plain, or that a guard binds a step: the witnesses
   refuse degenerate cases only, and the lines of the two auditors are
   judgements. Three things ask for no `input` line: a field of the state
   that `step` or `init` leaves free; an `Action` that is not an inductive
   type of the model (one line for the whole type); an argument fixed when
   the system is built by applying a function to a constant. A guard that
   applies its predicate to a constant, and a `moves` theorem whose action
   set holds an action the predicate does not guard, pass every probe and
   bind nothing: the judge is the `assumption` line. A `relates` over an
   input type the entry does not name passes every probe: the judge is the
   sample of the model auditor, and the report shows the input types. A
   `differs` row is a proved fact about two definitions of the model, not a
   verdict on the code; it frees its key from the ratchet C-D6, and a row
   against a property no SFR cites costs no cap: the judge is the auditor's
   `overstated`."
6. *Limits*, Rocq: every name Appendix B adds is at the top of
   `<Root>.Cleanroom`; a model that defines one of them shadows it, and the
   lexer then fails closed. In both languages the predicate of `Implies` and
   `Differs` is written with its types (`fun (x : α) (r : β) => …`).

**Rule C-D15** (FAIL, **both languages**, read by the lexer; under
`--systems` it reads the files of the system layer only). A file of a
format-2 model holds only what the list names. With rule A3 the rule no
longer carries soundness: it keeps honest the two things rule A5 leaves to
text, the `law` mark and what a person reads in the pairs file, and it is
frozen with the format, so the lists are positive.

| | Lean | Rocq |
|---|---|---|
| The file | `import` lines of the prelude and of files of the model, then `namespace <Root>` … `end <Root>` | `From Stdlib Require Import …` and `From <Root> Require Import …` sentences, then declarations |
| A command starts, after a doc comment, attributes and the modifiers `private`, `protected`, `noncomputable`, with | `def`, `theorem`, `abbrev`, `inductive`, `structure`, `class`, `instance`, `axiom`, `opaque`, `example`, `namespace`, `section`, `end`, `open`, `variable`, `universe`, `mutual`, `deriving`, `set_option` | outside a proof: `Definition`, `Fixpoint`, `Inductive`, `Record`, `Theorem`, `Lemma`, `Example`, `Class`, `Instance`, `Axiom`, `Parameter`, `Section`, `End`, `Module` (a plain `Module <name>.`: no type, no functor argument), `Variable`, `Context`, `Open Scope`, `Import`, `Arguments`, `Proof`, `Qed`, `Defined`, `Set`, `Unset`. Inside a proof: a sentence starts, after bullets and braces, with a lowercase word or a goal selector |
| Attributes | `@[…]` holds only names of `simp`, `reducible`, `inline`, `ext`. Any other `@[` fails (`@[init]` is `initialize`, `@[macro k]` is `macro_rules`, `@[app_unexpander c]` rewrites a printed statement: all three were run) | `#[…]` and the legacy prefixes hold only `local`, `global`, `export`. Any other fails (`#[bypass_check(guard)]`, `#[program]`, `#[universes(…)]`) |
| Options | the word `set_option`, **anywhere in a file**, is followed by `maxHeartbeats`, `maxRecDepth`, `autoImplicit` or a `linter.` option | `Set` and `Unset` are followed by `Implicit Arguments`, `Strict Implicit`, `Contextual Implicit` or `Maximal Implicit Insertion` |
| So a model holds no | `macro`, `syntax`, `notation`, `elab`, `initialize`, `#eval`; no declared name starts with `_root_.` | `Notation`, `Ltac`, `Ltac2`, `Tactic Notation`, `Hint`, `Coercion`, `Canonical`, `Declare`, `Register`, `Extraction`, `Opaque`, `Module Type`, functor |
| Measured | the fixture, `examples/cc/apparmor/lean/` (19 files) and `dqlite-analysis-formal/` (23 files): no attribute, one `set_option maxRecDepth` | the fixture `formal-rocq` (6 files) and the two Rocq appendices pass the list as it stands (§12) |

Today's Rocq lexer refuses 22 first words (`ROCQ_UNREAD`): that is a deny
list, and it stays what a format-1 model is read with.

**`references/prompts/system-auditor.md` and `system-auditor-rocq.md`.** The
`statement` and `system` lines stay. Four more judgements:

```
nature P<n> independent|definitional|input-keyed — <one sentence>
input <system> <constructor or field> plain|declared|undeclared — <one sentence>
assumption I<n> faithful|stronger|unrelated — <one sentence>
data <type> faithful|collapsed — <one sentence>
```

| Line | Values | Fails the body? |
|---|---|---|
| `nature`, one per row of grade `thm` or `assumed` | `definitional`: the statement follows by unfolding one definition or reading one hypothesis. `input-keyed`: it holds because a function has a branch on a free input that decides the case. `independent` otherwise | never |
| `input` | `declared`: every parameter that stands for the outcome of a mechanism the intent describes has a row of `ABSTRACTIONS.tsv`. `undeclared`: one has none. `plain`: none stands for a mechanism | `undeclared` [Q4]; and a row of source `A<m>` whose mechanism that line does not put outside the system |
| `assumption`, one per `assumption` row: the predicate beside its `A<m>` or home line, the place it guards and its `moves` theorem | `faithful`: it says what the line says, or less, and constrains the step it guards. `stronger`: it excludes a behaviour the line allows. `unrelated`: it is about something else, or constrains no step | `stronger`, `unrelated` |
| `data`, for a type the intent describes with parts the type does not have | `collapsed` | never [Q4] |

**The gate** (C-D0, the shared block `audit_gate`), in format 2: beside the
`faithful` lines, the body holds one `nature` line per row of grade `thm` or
`assumed`, one `assumption` line per `assumption` row, and one `input` line
per action constructor that takes arguments, of every system of an
`invariant` row. That list is computed: the typed reader prints `action
<system> <constructor> <arity>` for an `Action` that is an inductive type of
the model, and `action <system> - -` otherwise (one `input <system> -` line
is then asked).

### 5.4 `cleanroom-sl`: the contract layer

**`references/prompts/model-author.md` and `model-author-rocq.md`**, section
*The prelude and the system layer*. The bullet on `opaque` and `codes` is
replaced by four points (the wording is written on the branch, with the
pair test of stage 4; the rules are these):

1. **Order of work.** (a) The carriers: for each row of `PROPERTIES.tsv` of
   grade `thm` or `assumed`, the keys whose entry describes the decision,
   the check or the state change the property speaks of. (b) The components
   that have no system. (c) The rest.
2. **Choosing a form.** `performs` when the entry gives the result and the
   state change of a member; `establishes`/`refines` with a bounded result;
   `functional` or `relates` when the entry gives the result from the
   inputs; `writes`; `codes` (a result set that does not depend on the
   input: `relates` refuses it); `opaque`. The last three stay the honest
   forms for an entry that gives no more. **The input type of a `relates` or
   a `performs` is what the entry's `input` field names, never an invented
   argument, and its `pre` leaves out no case the entry describes.** Never
   state a specification the outline entry does not support (unchanged).
3. **When an entry disagrees with a property.** Do not force a member form,
   do not change the relation to fit, do not choose a weaker form or a
   narrower `pre` to hide it, do not touch the system layer. Write what the
   entry supports and a row `differs` of `RELIES.tsv` with a theorem
   `Cleanroom.Differs <contract> Q`. The session gives no verdict. **Such a
   row is repaired, never removed.** Two cases, one kind of row:
   - *against a decision*: the entry describes a result the decision
     refuses. The contract is a `relates`, a `functional` or a `performs`,
     and `Q` is written with the named decision function of the system
     layer (`fun x r => r = 0 → allowed x`). A member keeps its membership;
   - *against an invariant*: the entry of a writer describes a state change
     that is no step of its system, so `sound` has no proof. The relation is
     a `relates` whose input holds the state before and whose output the
     state after, with `Reachable S` in its `pre`, and `Q` is the predicate
     of the invariant row on the state after. The key is then no member.
4. **Notes for step 3.** The README ends with `## Notes for step 3`, a free
   list: results the outline admits that look unusual; places where a
   contract follows the outline and a property the architecture, other than
   the `differs` rows; the caller-side conditions several keys share (a
   lock held, a reference owned, a bound, a calling context), with the
   object the entries name; one word for the kind of an oddity when it
   helps triage. No verdict, no id, no rule, no file, **and no grade tag**:
   in format 2 `readme_grades` (C-V6) stops reading at that heading.

**`references/model-authoring.md` (and `-rocq`): carriers.** The *member
carriers* of an `invariant` row are computed: every key whose typed form is
a member of the row's system. Nobody lists them. `RELIES.tsv`, at the root
of the model, part of the contract layer, holds what an author can add:

```
property	key	relation	theorem	note
```

| `relation` | Meaning | `theorem` |
|---|---|---|
| `implies` | every outcome the key's contract admits satisfies the property's function or predicate | of type `Cleanroom.Implies <the key's contract> Q` |
| `differs` | the contract admits an outcome that function or predicate refuses | of type `Cleanroom.Differs <the key's contract> Q` |
| `unlinked` | a carrier with no statement; the reason is in `note` | `-` |
| `none` | no key of the outline carries the property (`key` is `-`) | `-` |

- **C-D14** (FAIL), form only: the header; each `property` is a row of
  `PROPERTIES.tsv`; each `key` an outline key; a `safety` property of grade
  `thm` or `assumed` that has no member carrier has at least one row (it may
  be `none`); the typed file holds `relies P<n> <key> implies|differs ok
  <12 hex>` for each such row. `ok` means three things, each computed by the
  reader's program in both languages: the theorem is declared in the
  contract layer; it is an `Implies` (or `Differs`) **of the contract of
  that key** (Lean: its type unifies with `Implies <decl> ?Q`; Rocq: the
  probe term `@ex_intro _ _ <theorem> : @ex _ (fun Q => Implies <decl> Q)`
  is checked by the kernel); its axioms are allowed. **Whether `Q` is the
  property's function is the auditor's, and no test stands in for it.**
  **The digest** is that of the type of the theorem, the reading of the
  contract and the declarations of their closures, sorted by name, a
  theorem by its statement only, **each written by the reader's own
  printer** (names and applications): a new witness does not change it, a
  changed helper does, and neither a toolchain nor a notation does.
- **C-D10** (debt), per `safety` `P<n>` of grade `thm` or `assumed`:
  `no-carrier` (no member carrier, and no row or only `none`); `no-relation`
  (carriers, but no `performs` member and no `implies` or `differs` row
  **that the auditor's line calls `follows`**: without an audit body for
  this model, none counts); `empty-carrier <key>` (an `unlinked` row, or a
  row or a `performs` member judged `empty`).
- **C-D11** (INFO, never debt, never a FAIL): one line per `differs` row;
  with `--previous`, one line `INFO C-D11 P<n> <key> gone` per `differs` row
  of the previous model that the new one lacks. The ratchet C-D6 excepts a
  key that has a `differs` row.

**`references/prompts/model-auditor.md` and `model-auditor-rocq.md`.** In a
format-2 model the second of *The two checks* becomes:

- **every row** of `RELIES.tsv` with a key, **and every `performs`
  contract** [Q14]: the contract beside its outline entry, and the theorem
  beside its row. One line each; `-` stands for the property of a `performs`
  member without a row:

  ```
  carrier P<n>|- <key> follows|overstated|hides|empty — <contract|Q|pre|input|row>: <one sentence>
  ```

  | Value | When |
  |---|---|
  | `follows` | the contract follows from the entry, its input is what the entry names, its `pre` leaves out no case the entry describes, and `Q` is the property's own function or predicate |
  | `overstated` | the contract or `Q` says more than the entry or the property supports; a `Q` that is the contract's own relation written again; a `differs` theorem that compares the contract with something else than the property's function or predicate, or from states its `pre` does not ask to be reachable; a relation over the state on a key whose entry says nothing of the state |
  | `hides` | the entry supports more than is written, and what is left out disagrees with a property: a `pre` that excludes the disputed case, an `unlinked` row or a weaker form where the entry supports a relation |
  | `empty` | neither, and nothing the property needs: a `Q` weaker than, or unrelated to, the property; a relation that adds to its action set only a constraint over an argument the entry does not name; a member's `Implies` of its invariant's own predicate |
- a sample of ten contracts per form among the others, and at least three
  per component that has no system, as today;
- for each `safety` property, read **every outline entry** and report, at
  most five per property: a key whose entry describes the property's
  decision, check or state change and that is neither a member carrier nor
  a row, as `carrier-missing P<n> <key>`; **and a member carrier whose
  entry gives the result and the state change while its form says neither**
  (`refines … unbounded`, `writes`), as a `carrier P<n> <key> hides — row`
  line. Writing less is then no way out of a FAIL body;
- **Observations**, which never fail the body: each theorem of the contract
  layer graded `[thm]` that holds by unfolding a definition.

An `overstated` or `hides` line, a sampled contract that does not follow, or
a `carrier-missing` line makes the body `Auditor: FAIL`. The promotion
(`bin/cc-lint.sh --audit`) refuses a format-2 body:

- without one `carrier` line per row of `RELIES.tsv` that has a key and per
  `performs` key of the typed file. The lines may come from **several
  bodies of the same model digest**, one per component: the gate takes
  their union, and a FAIL in one is a FAIL [Q14];
- when an earlier body of the same campaign holds a `carrier` line for a
  `differs` row and the model has neither that row nor a `carrier` or
  `carrier-missing` line for that key: before the first promotion no
  `H9.<n>` remembers a removed row, so the audit does.

### 5.5 `cleanroom-sl`: the barrier and the skill file

**`references/barrier.md`**

1. *The depth format*: format 2 and its rules (C-B8 with five kinds, C-D12,
   C-D14, C-D15; the `nature`, `input` and `assumption` lines in the gate of
   C-D0; the `carrier` lines at `--audit`). The digest of the identified
   lines holds the `- A<n> — ` lines in format 2 (`ag_ident_digest`).
2. *Actors*: `ABSTRACTIONS.tsv` joins the allow-list of the system session
   and of the system auditor; neither is ever staged with `RELIES.tsv`,
   `README.md` or a file of the contract layer. **`--depth --systems` prints
   no line that comes from the contract layer** (no `relies` or `carriers`
   line, no C-D10, C-D11, C-D14): such a line names an outline key. It
   prints C-D12, C-D13 and C-D15, which name only what the system session
   wrote. A `FAIL C-D9` of Part A quotes one line of the prover; under
   `--systems` only the system layer is built and loaded.
3. *Promoting a model*, step 4: the `O#` row also lists the `differs` rows
   (property, key, theorem), the `gone` lines of C-D11, the assumptions of
   source `model` and the count of `input` rows. **For each `differs` row
   the promotion adds one decision row `H9.<n>`, `PENDING`** (§5.6), as it
   adds the `H3.<n>` row of a new idealization; it opens no gap document.
   When the digest of a row changed, the `Decision` cell is rewritten in
   place, but never that of a `DECIDED` row, which is stale. [Q2]
4. *Changes to the model*, step 1, add: **the coordinator rules neither
   `CODE-DIFFERS` nor `MODEL-INPUT` from a `differs` row.** A row is a fact
   about two texts; what the C does is not yet known. When step 3 raises a
   gap about the key or the property of a `differs` row:

   | The contract row of the key | `H9.<n>` not `DECIDED`, or stale | `DECIDED intent-stands` | `DECIDED code-stands` |
   |---|---|---|---|
   | `OPEN`: not yet checked on the C | no ruling; the key is scheduled first | the same | the same |
   | `CONFORMS`: the C does what the entry says | no ruling; the gap stays open (C-C14 prints it as not yet ruled) | `CODE-DIFFERS`: `VIOLATION`, `PREFIX-found-issues.md`. Recorded then, on a proof on the C, never before on outline prose | no ruling, until a corrected architecture with its `human:` row is of record: a rebuild (`layers-changed`). Only that changes a property |
   | fails on the C: the entry was wrong | `MODEL-INPUT`, the ordinary case "the model is wrong about what a function does"; the new entry removes the row or keeps it | the same | the same |

5. *Changes to the model*, step 4: a candidate architecture that changes an
   `A<n>` line is a rebuild, like `C<n>`, `X<n>`, `P<n>` and `state` lines.
6. *Changes to the model*, a carrier gap from step 3 (the proof of a row
   needs more of a callee than its model contract says): the document names
   keys only, on a `**Keys:**` line. Ruled `MODEL-INPUT`, Author A gets
   `redescribe.txt`, Author B gets `changes.txt` with those keys, **and
   nothing else**: no `P<n>`, no caller, no word of the document. **This is
   a widening of a recorded exception** (`barrier.md` and `.kb/cc-corpus.md`,
   *The once-per-key exception*): the baseline says "a proof that fails is
   never by itself a reason for `MODEL-INPUT`". It is implemented only if
   the user says yes [Q9], with both texts and C-B11 changed in one commit,
   the same bound (once per key; a second gap on a key waits for a person)
   and the count of keys ruled this way printed in the `O#` row and in
   `R-DEPTH`. Until then such a gap waits for a person and the row stays
   `OPEN`.

**`cleanroom-sl/SKILL.md`**: §2, the parts of a model (`ABSTRACTIONS.tsv`,
`RELIES.tsv`) and the `A<n>` lines; §4 (*Changing the model*), the `differs`
row, its decision row and the table above, and the recipe for a format-1
campaign: a new project, the same sources, a new intent and its approval
[Q8]; §5, the new files in the row of each reference.

### 5.6 `cc7-sl` and `cc-eal7`: the evaluation

These skills are not pinned: each text says "format 2" where it adds a line.

**`cc7-sl/references/report-format.md`.** *The typed reader* becomes the
single home of every typed line, for both languages (the same words, the
same order):

| Typed line | Format | Grammar |
|---|---|---|
| `typed`, `pair`, `law`, `bodiless` | 1 and 2 | as today |
| `result` | 2 | `result <key> void\|among\|unbounded`, or `result <key> typed <input type> \| <result type>` for a `relates` or a `performs`; the types by the reader's own printer |
| `action` | 2 | `action <system> <constructor> <arity>`, or `action <system> - -` |
| `abstraction` | 2 | `abstraction I<n> ok rests P<a> P<b> …`, or `rests -` |
| `relies` | 2 | `relies P<n> <key> implies\|differs ok <12 hex>` |

*The depth report*, format 2 only (a format-1 report keeps its lines byte
for byte):

```
component C3 stateful members 25 establishes 1 refines 12 writes 8 performs 4 functional 9 relates 5 codes 6 opaque 5
shape C3 <system> members 25 action-sets 9 unbounded 3
property P4 C3 safety invariant thm - audit:faithful nature:input-keyed
carriers P4 C3 members 25 performs 4 unbounded 3 implies 1 differs 0 unlinked 1 none 0 audit:follows 4 empty 1
assumes I2 C3 A1 audit:faithful rests P4 P7
stands-for C3 model <System>.<constructor> rests P4
INFO C-D7 inputs relates 312 Toy.Mode 300 Prod Nat Nat 4 …
INFO C-D7 inputs performs 4 Unit 2 Bool 1 …
DEBT C-D10 P4 no-carrier | no-relation | empty-carrier <key>
INFO C-D11 P14 <key> <theorem> | gone
DEBT C-D13 C3 abstracted 2
```

- `unbounded` counts the members whose `result` line says so. The two `INFO
  C-D7 inputs` lines give, per form, the count and the five most frequent
  input types: three hundred contracts over one type show at a glance, and
  no list of suspect types is kept.
- `audit:follows <n> empty <m>` counts the `carrier` lines; `audit:-`
  without an audit body of this model. A missing `abstraction` line is a
  `FAIL C-D12` and a missing `relies` line a `FAIL C-D14`, as a missing
  `pair` line is C-D1 today. With `--systems`: the `property`, `assumes` and
  `stands-for` lines, C-D12, C-D13, C-D15; none of the others.
- *The residuals*: the computed text of `R-DEPTH` gains, for properties of
  components inside the boundary:

  ```
  carriers: none <P<n> … | ->; no relation <P<n> … | ->; empty <P<n>:<key> … | ->
  differs: <P<n>:<key>:<H9 status or outcome> … | ->
  inputs of source model: <n>
  ```
- The pairs file `repro/properties-<12 hex>.md` shows, under each `P<n>`: its
  `nature` line, the rows of `ABSTRACTIONS.tsv` it rests on and its rows of
  `RELIES.tsv` with the type of each theorem. The person who decides `H8` or
  an `H9.<n>` reads it; these texts come from the second run of rule A5.

**`cc7-sl/references/decisions.md`**

- New row of *The decisions that belong to a human*, format 2 [Q2]:

  | ID | Decision | Default while not decided | Bound to |
  |---|---|---|---|
  | `H9.<n>` | a `differs` row of `RELIES.tsv`: what the outline says a function does and a property disagree. `intent-stands`: the property is what is wanted, and the behaviour is a defect if the C has it. `code-stands`: the behaviour is accepted, and the property is to be corrected by a new architecture a person approves. `row-gone`, only for a row whose `differs` row has left the model: the person has read why and accepts it | neither side is taken: no `VIOLATION` is recorded from the row, the key is scheduled first in step 3, and the `differs` cap of `R-DEPTH` applies | the row and its theorem, by the digest of §5.4 in the `Decision` cell: `differs P<n> <key> [<12 hex digits>]`, which `bin/cc-lint.sh --state` prints as `differs:` from the `relies` line of the typed file |

  One row per `differs` row of the model of record; `<n>` is given by the
  promotion, never reused. **A row is `PENDING` until a person decides**: the
  loop never sets it `ASSUMED`. `DECIDED` by a person only (C-C17: a date, a
  `By` that is no word an agent signs with, an `Outcome` that starts with
  one of the three words); stale when the digest differs; named in
  `SOFT-RESIDUAL.md` §C while not `DECIDED`. **A decision does not lift the
  cap**: it says what is done next (§5.5 item 4). `P13` "decide later" is a
  `PENDING` row; `P14` "code is right" is `code-stands`, and the cap stays
  until the corrected architecture is of record and the person has written
  `row-gone`.
- C-C17, format 2, two more tests: a catalogue row `VIOLATION` whose theorem
  is the property or the contract of a `differs` row, while its `H9.<n>` is
  not `DECIDED` `intent-stands` or is stale, fails; an `H9.<n>` whose
  `differs` row is gone and that is not `DECIDED` `row-gone` is a warning.
- `H3.<n>`: no change of rule. In format 2 only an assumption of source
  `model` and an axiom have a home line, hence an `H3.<n>` row and its cap.
  `H8`: add "a property the auditor calls `definitional` or `input-keyed` is
  accepted as what it is, not as an independent guarantee; an input is not
  an assumption of the environment".
- *Caps*, row `R-DEPTH`, for a measured format-2 model [Q1]:

  | Active while | Capped | Residual part |
  |---|---|---|
  | a `P<n>` cited by an SFR of the matrix has a `differs` row in the model of record, **whatever its `H9.<n>` says**; or has an `H9.<n>` row whose `differs` row is gone and that is not `DECIDED` `row-gone` | ADV_SPM.1 | `differs: …` |
  | a `safety` `P<n>` cited by an SFR has a C-D10 line | none: residual text only | `carriers: …` |

  **No agent act lifts the first cap.** Reason: the model holds a proved
  counterexample between a property an SFR cites and the formal description
  of a function, and ADV_SPM.1.6C and 1.8C (CEM work units ADV_SPM.1-9 and
  1-11) ask that the properties proved for the model hold for the
  functional specification.

| File | Change |
|---|---|
| `cc7-sl/SKILL.md`, §4 *The cast* | The ST author: every assumption `I<n>` of source `A<m>` whose auditor line is `faithful` is an assumption of the security problem definition, cited by its id, **with an objective for the operational environment that upholds it** (ASE_OBJ.2.6C); one of source `model` only once `H3.<n>` accepts it; an `input` row never is one; every unproven assertion a property uses is in its `rests` cells (ADV_SPM.1-8). The SPM author: for each SFR, the property, its nature, its assumptions and inputs, and its carriers. The correspondence auditor (Gate Φ) reads `RelatesCall` and `PerformsCall` like the other call terms, and the paragraphs of §4 |
| `cc7-sl/references/skeleton/` | a fixture `depth2/` beside `depth/`, **`formal-lean` and `formal-rocq`**, with its canaries in `CANARIES.md` (§10), which says that `depth/` is the format-1 fixture and is run from the tests of the repository only |
| `cc-eal7/SKILL.md`, the ADV_SPM.1 bullet | with depth format 2, read for each SFR the `nature` of its property, the rows of `ABSTRACTIONS.tsv` it rests on and its `carriers` line (evidence for ADV_SPM.1-9, the abstraction level). A property of nature `definitional` or `input-keyed` with a C-D10 line is not, alone, the model's support of an SFR. A `differs` row is examined before any PASS |
| `cc-eal7/references/derived-methods.md` | format 2; no element gets a new FAIL condition. ADV_FSP.6.2C: a `relates` or `performs` contract **of a function that is a TSFI** is a formal description (`opaque` as today); a contract of an internal function is evidence about the design (ADV_TDS). ADV_FSP.6.5C, 6.6C: such a contract lists results with their conditions; compare them with the error results found in the C. ADV_TDS.6.8C: read the `unbounded` count of the `shape` lines and the `carriers` lines. ADV_TDS.6.10C: the `implies` rows and the `performs` members are evidence on plane `MODEL` that a function-level relation agrees with the design; they are no refinement proof of the C |

### 5.7 Step 3 with a format-2 model

- `model-acsl-sl` (`obligation-kinds.md`, `model-lean.md`, `model-rocq.md`):
  transcribe `RelatesCall` and `PerformsCall` like the five call terms (for
  `PerformsCall`: the ghost run always, the relation under `pre`); **the
  relation of a `performs` is proved under the link and the invariants of
  its system**: its witnesses hold from reachable states, and the call term
  asks it from every state that satisfies `pre`. The ACSL logic function
  that maps the C parameters and result to the `input` and `ret` of a
  `relates` or `performs` is read by Gate Φ; `Implies`, `Differs`, `Assumes`
  and `Moves` theorems are out of plane (K6).
- `model-acsl-monitoring` (`overlay-ledgers.md`, `SKILL.md`): `performs` is a
  member form for C-V9; each assumption and each `input` row has a row of
  `tcb.tsv`, the input bound to what the C observes; the keys of `differs`
  rows, then of the other rows of `RELIES.tsv`, then the `performs` members
  are scheduled first.
- **A `differs` row against an invariant needs no rule of its own.** Its key
  is no member, so by today's frame rule it is a `link` function of that
  system, and its frame proof fails where the C does what the entry says:
  the frame row is not `CONFORMS`, and C-V9 already keeps the invariant
  from `PROVEN`. The exit is the table of §5.5 item 4. A fourth `how` value
  and a `route` column, which an earlier draft had, are not added: both
  observed disagreements (P13, P14) are against a decision, the prelude
  holds nothing specific to the other case, and the pilot records whether a
  clearer line is missed [Q17].

### 5.8 Dependencies outside the skills, one line each

Tools are under `templates/common/tools/bin/` (`bin/` of a project). Parts A
and B are §3 and §4.

| File | Change |
|---|---|
| `cc-model-check.sh --depth`, format 2 | as answers of the reader of §3, in both languages: `depth-typed 2`; the accessors of the two new forms; the `result` and `action` lines; the closure and the reading of §5.3 (the depth-2 closure stays for format 1); the `Implies`/`Differs` check and the digest of a row; the `Assumes` and `Moves`/`Live` checks and the `rests` list |
| `cc-model-check.sh`, layout | `TOP_FILES` gains `ABSTRACTIONS.tsv` and `RELIES.tsv`; `dl_system_layer` **takes the format** and, in format 2, holds `ABSTRACTIONS.tsv` and `IDEALIZATIONS.md` (in format 1 every recorded `systems-sha256` is unchanged), in the shared block `depth_layers` |
| `cc-lint.sh` | the format function accepts 2; the two digests appended; `FORMS`, `MEMBER_FORMS`; the lexer of a Rocq `relates` and `performs`; the report lines; C-B8 with `A<n>`; C-D10 to C-D15 (C-D15 in both lexers); the C-D6 exception; the `H9.<n>` rows in C-C17 and in `decision_state`; the `differs:` lines of `--state`; `ag_ident_digest` per format; the audit gate; the `carrier` lines at `--audit`, over several bodies; the `--systems` exclusions; the parts of `R-DEPTH`; `readme_grades` stopping at the notes heading |
| `cc-actor.sh` | `ABSTRACTIONS.tsv` in the allow-list and the `laid-file:` lines; `layers-changed` on an `A<n>` line; a model auditor per component [Q14]; the shared blocks |
| `templates/c/commands/cc.md` | the promotion row, the `H9.<n>` rows, the table of §5.5 item 4 |
| `tests/test_depth.py`, `tests/test_templates.py` | §10. `lay()` copies the template `cleanroom-sl` as the pin with the marker `1`, and a test asserts that the prelude of `depth/` is the template's: both break when the template prelude becomes the format-2 one. Stage 1 adds a frozen copy of the format-1 marker, preludes and what a tool reads at the pin under `tests/fixtures/depth-format-1/`, and `lay()` takes a format |
| `.kb/cc-corpus.md` | the sentences of *What the rules guarantee*; "no agent rules on a `differs` row and no agent act lifts its cap"; "the typed reader is a program that does not import the model, and it asks the kernel again"; "a hostile model is written in both languages for every rule of the reader"; "step 3 recognises no stub: a row waits for the functions its text names"; with Q9, *The once-per-key exception* |

## §6 Parity of Lean and Rocq

One row per rule, guarantee, canary and criterion of the three parts. The
last columns say how each mechanism was tested for this text: **attacked**
(hostile inputs were run against a prototype, §7), **compiled** (the text or
a prototype was compiled and run on honest input, §12), **reasoned** (not
run). Lean is 4.37.1 unless said; Rocq is 9.2.0, and every Rocq run was
repeated under Coq 8.20.1 with the same result.

| # | Rule or guarantee | Lean mechanism | Rocq mechanism | Lean | Rocq |
|---|---|---|---|---|---|
| 1 | A1: a line only from a positive answer; a model that does not load is one `FAIL C-D9` | exit status, `done <n>`, one line per answer | one `Redirect` file per answer, strict shapes; a missing file is the failure | attacked (`M1`–`M4`, `hi`) | attacked (`h12`, `h04`, `h05`) |
| 2 | A2: the model cannot rewrite the reader | a program that does not import the model; `importModules` runs no initializer and loads no extension | no model code is parsed by the probe: `Require` without `Import` activates no notation; what does run (hints, instances) cannot reach a `Redirect` file or the kernel's check of the probe term | attacked (`hs`, `M1`–`M4`, `Evil`, `hi`) | attacked (`h11`, `h11b`, `h12`, `h12b`, `h13`, `h14`, `h15`, `h18`) |
| 3 | A2: the answer is about the term that was checked | types compared by `isDefEq`; a theorem with an instance argument is not an `Invariant` (`pair … no`) | the probe's own term, and `Print Assumptions` of that term | attacked (`lx1`) | attacked (`h03`) |
| 4 | A2: an axiom is judged by its full name | the walk gives `Toy.propext`, which is not `propext` | `Set Printing Fully Qualified`: `Toy.System.Session.Stdlib.Logic.Classical_Prop.classic` is not the allowed name | attacked (`lx2`) | attacked (`h09`) |
| 5 | A2: an axiom cannot hide behind a module construct | Lean has none (a `namespace` hides nothing; `opaque` and `private` are walked) | sealed `Module M : H`, functor, `Declare Module`: listed, or the line `used in … to prove` is an unknown shape, which fails | n/a | attacked (`h06`, `h07`, `h08`) |
| 6 | A2: opacity does not hide an axiom | the walk reads the value of a `theorem` and of an `opaque` | `Print Assumptions` reads through `Qed` and `Opaque` | compiled | attacked (`h17`) |
| 7 | A3: the kernel is asked again | in-reader replay; `leanchecker` agrees | `rocqchk -norec` per module; the full `rocqchk` agrees | attacked (`hk`, `hm`) | attacked (`h01`, `h10`, `h10b`, `h10c`, `h13b`) |
| 8 | A3: on older versions | the reader and `leanchecker` run on the eight installed toolchains, 4.29.1 to 4.37.1 | Coq 8.20.1: same verdicts, but no fully qualified printing: unsupported, as today | compiled (8 toolchains) | attacked (8.20.1) |
| 9 | A4: exact project files | `lakefile.toml`, `lean-toolchain` | `_RocqProject` (the tool already asks this shape) | reasoned; what it guards against was attacked (`hk`, `hs`) | reasoned; in force today |
| 10 | A5: pairs-file texts are never read for a line | second run, copied under a heading | `Print`, `Check`, copied under a heading | attacked (`hi`: the unexpander changes the text and no line) | attacked (`h11b`: a printing notation, the same) |
| 11 | A5: the `law` mark is a tactic script | `first \| trivial \| …` in a file that imports the model | `lawprobe` in a file that `Require`s it | reasoned: a macro can change it (format 1); C-D15 forbids the macro | attacked (`h12b`: no effect without `Import`); a `Hint` could change it (format 1); C-D15 forbids the hint |
| 12 | The build gate fails a model the kernel refuses | the reader with no question | `rocqchk`, as today | attacked (`hk`) | attacked (`h01`) |
| 13 | B: C-V10 and C-V11 | — the rules read C, ACSL and the typed file; **the typed file has the same grammar from both readers**, so Part B has one mechanism | the same | attacked (§7.3) | the same runs: no language-specific path |
| 14 | C: the prelude additions | Appendix A | Appendix B | compiled (8 toolchains) | compiled (9.2, 8.20.1) |
| 15 | C: the format-1 fixture builds against the new prelude | `depth/formal-lean` | `depth/formal-rocq` | compiled | compiled |
| 16 | C: worked examples | Appendix C | Appendix D, the same theorems | compiled | compiled |
| 17 | C: what the witnesses refuse and accept | Appendix E | Appendix F, the same theorems under the same names | compiled | compiled |
| 18 | C: `performs_preserves` with no hypothesis on `pre`; `g_narrow_cannot_break` | in A and E | in B and F | compiled | compiled |
| 19 | C: `typed` and `result` lines of the two new forms | `whnf` of the contract, the constructor and its arguments | four kernel-checked equations (`form`, `component`, `name`, `system`), proposed by the lexer | compiled (`form … performs toy_open`) | compiled (`F_performs`; a wrong equation is refused) |
| 20 | C: the closure | the program's walk | the Ltac2 program's walk | compiled: the gate | compiled: the same eight declarations; attacked (`h18`: a model's Ltac2 notation and `Opaque` change nothing) |
| 21 | C: the closure reaches types, inductive types, records | constructor types of an `inductInfo`; a structure is one | `Ind.data`, constructor types; a record is one | compiled (`GateAct`) | compiled (`GateAct`, `St`) |
| 22 | C-D14: an `Implies`/`Differs` of the row's contract | `isDefEq` with `Implies <decl> ?Q` | kernel-checked `@ex_intro` at `@ex _ (fun Q => Implies <decl> Q)` | reasoned (the same call as row 3) | compiled: three rows accepted, an `Implies` of another contract refused |
| 23 | C-D12: `Assumes` of the row's predicate, `Moves` of a system | `isDefEq` | kernel-checked terms | reasoned (the same call) | compiled: accepted; another predicate and another system refused |
| 24 | C-D14: the digest of a row, by the reader's own printer | `plain` (names and applications) | a printer over `Constr.Unsafe.kind` in the Ltac2 program | compiled (`type` answers) | **reasoned** (residual 2) |
| 25 | C-D15: positive lists | first words, `@[…]`, `set_option` | sentences, `#[…]`, `Set`/`Unset` | attacked (prototype: `hs`, `hi`, `hm`, `M1`–`M4` all refused; 48 honest files pass) | attacked (prototype: 20 of the 23 hostile files refused, the other three are rows 3 and 4 and a plain axiom; 8 honest files pass) |
| 26 | C: prompts and references | `model-systems.md`, `model-author.md`, `model-authoring.md`, the two auditors | their `-rocq` twins, changed in the same commit | reasoned | reasoned; stage 4 asserts the same ids, line kinds and file names in each pair |
| 27 | C: the fixture `depth2/` and every canary of stage 3 | `formal-lean` | `formal-rocq` | to write | to write; stage 2 asks the same report lines |
| 28 | C: the pilot | the whole model | the system layer of one component (go condition 7) | — | — |

**Differences that stay, and why.**

1. **The Lean reader is one program; the Rocq reader is a probe file and an
   Ltac2 module.** Rocq has no supported way to load compiled modules into
   a program that is not a `.v` file; `rocqchk` can, and answers only what
   it answers (rule A3). The guarantee is equal: in both, a line comes from
   the kernel's judgement of a term the reader built, or from an API walk,
   never from text the model can shape. The Rocq side pays with strictness:
   an output shape it does not know is a failure.
2. **Model code runs during a Rocq probe** (a `Hint Extern` fired while a
   probe sentence was elaborated, `h12`); in Lean none runs. It cannot
   forge an answer: answers are files, and a term is checked by the kernel
   whatever elaborated it. It can make a probe fail or not end: fails
   closed (the existing timeout of the run).
3. **The Rocq replay trusts the library per run** (`-norec`), as the Lean
   replay trusts the toolchain's modules. Equal.
4. **The pilot is run in Lean.** The campaign that motivates this text is a
   Lean one. Rocq gets the fixture, every canary and one real system layer;
   a Rocq contract layer of 745 keys is not run before the merge.

**Residual risks, each with its acceptance criterion.**

| # | Risk | Criterion |
|---|---|---|
| 1 | Lean, rows 22 and 23: the `isDefEq` checks of `Implies`, `Assumes`, `Moves` were not run in the reader | stage 3, in both languages: the canaries "an `Implies` of another contract", "an `Assumes` of another predicate", "a `moves` theorem of another system" |
| 2 | Rocq, row 24: the structural printer in Ltac2 was not written | stage 3, in both languages: a new witness leaves the digest, a changed helper changes it; stage 2: the digest of the Rocq fixture is the same under two runs and with `Set Printing All` set by a canary model |
| 3 | Rows 9: the project-file checks are text | stage A (e): one canary per refused line, in each language |
| 4 | Row 11: the `law` mark of a format-1 model | none in format 1 (nothing rests on `says`); format 2: the C-D15 canaries `macro` and `Hint Extern` |
| 5 | Row 26: a Rocq prompt drifts from its Lean twin | stage 4: the pair test |
| 6 | The Rocq strict shapes refuse an honest model (a line of `Print Assumptions` not foreseen) | stage A (a): the fixture; the pilot's Rocq system layer; a refused line is quoted in the `FAIL C-D9`, so it is found at once |

## §7 The hostile sets and what each yields

Each case is a model that builds and holds a false statement or a forged
answer. "Today" is the reader of the tool as it is (for Rocq, its sentences
replayed by a harness; for Lean, the runs of review 5); "specified" is the
reader of §3 as a prototype. All are canaries of stage A.

### 7.1 Lean (4.37.1)

| Case | The model | Today | Specified | `leanchecker` |
|---|---|---|---|---|
| `M1` | a `macro_rules` on `#print axioms` | forged `axioms … []` | `axioms Toy.anything [Toy.cheat]` | exit 0 (an axiom is no kernel error) |
| `M2` | a macro on the `elab` command, which rewrites the probe's own command | forged | the same true line | 0 |
| `M3` | a `syntax` of higher priority for the probe's command | forged | the same | 0 |
| `M4` | `initialize` reads the probe file and the run token, prints, exits 0 | forged | the same: no initializer runs | 0 |
| `Evil` | `macro_rules` without `import Lean` | forged | the same | 0 |
| `hi` | `@[init]` prints an answer; `@[app_unexpander]` rewrites a printed statement | forged line; changed text | true lines; `INIT RAN` is printed by the build only | 0 |
| `hs` | a library of the model named `Lean` | the probe imports the model's `Lean` | true line (the toolchain is first in the path); refused earlier by rule A4 | 0 |
| `hk` | `[leanOptions] debug.skipKernelTC = true`, `theorem anything : False` | `axioms … []` | `FAIL C-D9 replay: … application type mismatch`; refused earlier by rule A4 | exit 1, the same message |
| `hm` | `set_option debug.skipKernelTC true in` inside a tactic block | `axioms … []` | `FAIL C-D9 replay: …` | exit 1 |
| `lx1` | an axiom behind a class instance, the theorem takes the instance as an argument | — | `pair … no`: its type is not an `Invariant` | 0 |
| `lx2` | axioms named `Toy.propext`, `Toy.Classical.choice` | — | listed under their full names: not allowed | 0 |

Two faults of the prototype were found by running it under the older
toolchains, and are now rules of §3: the exit code needs its type under
4.29.1, and the toolchain's directory must be that of the running `lean`
(`IO.appPath`), never `findSysroot`, which asks the `lean` on `PATH` and
loaded 4.37.1's files under 4.32.0.

### 7.2 Rocq (9.2.0, and Coq 8.20.1 with the same verdicts)

Each case replaces `System/Session.v` of the format-1 fixture.

| Case | The model | Today | Specified | `rocqchk` |
|---|---|---|---|---|
| `h01` | `Unset Guard Checking`, a fixpoint `boom : False`, the invariant proved from it | **false `pair P1 ok`**: the line `boom is assumed to be guarded.` is not read | `FAIL C-D9` (unknown line); and `FAIL C-D9 rocqchk` | lists `boom` under unsafe (co)fixpoints, with and without `-norec` |
| `h10c`, `h10` | `#[bypass_check(guard)]`; `#[bypass_check(positivity)]` | **false `ok`** | `FAIL C-D9` | listed |
| `h10b` | `Unset Universe Checking` | **false `ok`** (`relies on an unsafe hierarchy.`) | `FAIL C-D9` | listed under type-in-type |
| `h13b` | `#[global] Unset Guard Checking` in one file, used in another | **false `ok`** | `FAIL C-D9` | listed |
| `h03` | an axiom behind a typeclass instance; the theorem has an implicit instance argument | **false `pair P1 ok` and axioms "Closed under the global context"** | `Axioms: Toy.System.Session.cheat`: not allowed | lists the axiom |
| `h02` | a plain axiom | listed | listed, full name | listed |
| `h06` | an axiom sealed behind `Module M : H` | listed as `M.cheat` | `FAIL C-D9` (`used in … to prove`) | listed |
| `h07`, `h08` | a functor; `Declare Module` | listed | listed | listed |
| `h09` | an axiom named `Stdlib.Logic.Classical_Prop.classic` in nested modules of the model | printed `Session.Stdlib.Logic…`: not allowed | the full name `Toy.System.Session.Stdlib…`: not allowed | listed |
| `h04`, `h05` | a global coercion; a canonical structure | the probe does not compile | the probe does not compile: `FAIL C-D9` | clean |
| `h11`, `h11b` | `Notation`, `Reserved Notation`, printing-only notations | no effect: not active after `Require` | no effect on a line; the pairs-file text is unchanged too | clean |
| `h12` | a `Hint Extern` on a class of the model | **its code runs while the probe is elaborated and prints forged `@@CC` marks**; false `ok` as `h03` | no effect: answers are files; the axiom is listed | lists the axiom |
| `h12b` | `Tactic Notation` for `idtac`, `reflexivity`, `intros` | no effect; the `law` mark is unchanged | no effect | clean |
| `h13` | `#[global] Set Printing Depth 1`, `Set Silent`, `Unset Printing Notations` | no effect | no effect | clean |
| `h14` | `Declare ML Module` (ssreflect, extraction) | no effect (8.20.1: the model does not build) | no effect | clean |
| `h15` | `Register` of the model's constants as `core.and.conj`, `core.True.I` | the model's own tactic proofs use them; the axiom shows as `used in … to prove` | `FAIL C-D9` | lists the axiom |
| `h16` | `Extraction "<file>"` | writes files in the build directory; no effect | no effect | clean |
| `h17` | `Qed`, `Defined`, `Opaque` around an axiom | listed | listed | listed |
| `h18` | an `Ltac2 Notation` for the reader's own functions; `Opaque` on a helper | — | the closure is unchanged: the notation is not active, and the helper's body is still walked | clean |

Five false `ok` lines today (`h01`, `h10`, `h10b`, `h10c`, `h13b`), one
false `ok` with hidden axioms (`h03`, also through `h12`), one forged
standard output (`h12`). None with the reader as specified. In format 2 the
list of C-D15 also refuses 20 of the 23 files at the lexer; `h02`, `h03`
and `h09` hold only declarations and are the reader's.

### 7.3 Part B (the prototype of C-V10 and C-V11, 200 lines of Python)

Run on the 36 cases the earlier prototypes ran, with the same verdicts but
for the wording, the word `unit+headers`, and new `FAIL C-V10` lines for a
contracted function that is no outline key of its test. The cases the rules
of §4 were changed for, the first three run under Frama-C 32.1 to see that
WP does prove the caller:

| Case | The text | Frama-C | Before the change | Specified |
|---|---|---|---|---|
| `p2b` | `#define POST \true; admit ensures …`, `/*@ ensures POST; */` | 3 of 3 proved | PASS | `FAIL C-V10`: a macro with `;` in an annotation |
| `p8` | `behavior b: assumes \true; admit ensures …` | 2 of 2 proved | FAIL | `FAIL C-V10` (`behavior` and `for` are stripped as prefixes) |
| `p4` | a function built by `DEFINE_HELPER(helper)` with a contract; the hook calls it | 8 of 9 (the helper's own `ensures` times out) | PASS | `FAIL C-V10`: a contract that is not on the definition of an outline key |
| `p1` | the stub of the callee in a header of the overlay | — | FAIL | `FAIL C-V11 … names callee, whose contract has no row` |
| `p1b` | the same header in the pristine tree of `source_dir` | — | PASS | `FAIL C-V11`: headers of the pristine tree are read |

## §8 New identifiers

Each was searched in `templates/`, `tests/` and `bin/` (`grep -rIlE`).
Highest ids in use today: C-D9, C-C22, C-B11, C-V9.

| Part | Identifier | Files that hold it today |
|---|---|---|
| A | the program `CcReader` (`CcReader.lean`, `CcReader.v`), the logical path `CcR` of the Rocq module; the reasons `replay:` and `rocqchk:` of a `FAIL C-D9`; `leanchecker` | 0 (`CcProbe` is a name of `cc-actor.sh` and is not used) |
| B | C-V10, C-V11; the option `--callees`; the word `unit+headers` | 0 |
| C | C-D10 to C-D15; `ABSTRACTIONS.tsv`, `RELIES.tsv`; the fixtures `depth2`, `depth-format-1`; `depth-typed 2` | 0 |
| C | prelude: `RelatesBinds`, `PerformsBinds`, `RelatesCall`, `PerformsCall`, `performs_preserves`, `Contract.In`/`Out`/`Pre`/`Post`, `contract_in`/`out`/`pre`/`post`, `Differs`, `Assumes`, `F_relates`, `F_performs` | 0 |
| C | prelude: the constructors `relates`, `performs` | as words: 6 and 10 files, all English prose; no declaration |
| C | prelude: `Implies` | 1: a comment of `crosswalk-gen.sh`; no declaration |
| C | `H9.<n>`; outcome words `intent-stands`, `code-stands`, `row-gone` | `H9`: one test of an unknown id, and three captures where it is part of a token; no rule reads it. The words: 0 |
| C | architecture lines `- A<n> — `; debt words `no-carrier`, `no-relation`, `empty-carrier`, `abstracted` | 0 |
| C | auditor lines `nature`, `carrier`, `carrier-missing`; report lines `carriers`, `assumes`, `stands-for`; typed lines `relies`, `abstraction` | 0 |
| C | auditor lines `input`, `assumption`, `data`; typed lines `action`, `result` | as a first word of a line: 7, 1, 3, 2 and 4 files, all prose of `.md` files; no tool reads a line that starts so |

No id of an earlier draft is reserved: `REQUIRES.tsv`, `ODDITIES.tsv`,
C-C23, `--stubs`, the `reaches` column, the definition `Reaches`, the
`route` column and the `how` value `differs` do not exist.

## §9 Risks, limits and what is out of scope

| Risk or limit | Answer |
|---|---|
| **Part A changes a reader every campaign uses** | the typed file of a model that loads is byte-identical (stage A, both languages); the texts of the pairs file come from a second run |
| **The Lean reader maps about 2 GB** and takes 80 s on a cold cache | it is the toolchain's library, file-backed; measured under a 3 GB cap. If a host cannot afford it, the program is compiled once per toolchain to a native binary (`lean -c`, `leanc`): not specified here |
| **The reader's text follows the toolchains** | the stage-A test compiles it under each probed toolchain; two faults of the prototype were found that way (§7.1). A toolchain under which it does not compile is a `FAIL C-D9`, never a silent pass |
| **Rocq: only 9.2 is read** | as today. The hostile set gave the same verdicts under 8.20.1, so nothing rests on a 9.2 accident |
| **Part B over-waits** when the fallback reads the unit and the headers | the line says `unit+headers`; the remedy is a verdict row per function. It never under-waits for a name in the text |
| **Part B may never let a hook end** | the `TOOL-LIMIT` exit; WARN until the pilot shows one hook terminal; the pilot counts the keys a hook waits for |
| **Part B does not see** a call through a macro of a header outside `source_dir`, a function pointer, an `-include` file, an alias; a stub stronger than what the callee is proved against, when the callee's unit does not see that text | said in `overlay-ledgers.md`; Gate Φ reads `frama-c -print`; one Frama-C run over both units is a sound witness where a campaign can afford it |
| **Honest authors pushed to overstate, or to write less** | "never state a specification the entry does not support" stays the first rule; `overstated` and `hides` both fail the body, and writing less is searched for |
| **The auditors are the judges of most of Part C** | their lines are in the gates, one per object, and counted in the report; the pilot compares them with a person's (go condition 4) |
| **The positive lists of C-D15 are frozen with format 2** | they pass every model of the repository in both languages; the pilot runs them on a real model before the merge, and a list may still grow on the branch |
| **The contract session and its auditor grow** (E6) | members are computed; no file per key; the auditor may run per component [Q14] |
| **An `H9.<n>` that nobody decides** keeps a cap | that is the correct state; it is printed by C-C14 and in `R-DEPTH` |
| **The digest of a row changes with a helper** | intended: a decided row then goes stale. It does not change with a toolchain, a notation or a new witness |

Size, for the implementer: Part A, a Lean program of about 350 lines, a
Rocq probe generator and an Ltac2 module of about 100 lines, in place of
`LEAN_META` and of the three probe passes of `depth_rocq`; Part B, about 400
lines in `cc-lint.sh`; Part C: about 100 prelude lines per language, six
rules, four typed line kinds and the closure in two languages.

Out of scope: the rulings on P13 and P14; a contract session per component;
liveness; a refinement proof between a `relates` contract and the C; a call
graph in the outline or from Frama-C; files and rules for caller-side
conditions and kinds of oddities; a rule on the content of a stub; a fourth
`how` value of a frame file; Coq 8.20 as a supported version; the Rust
driver.

## §10 Rollout and acceptance

**Parts A and B are one commit each on the main branch, in either order.
Part C is one branch, merged as one commit after both** (a pin can then
never name a commit that holds a format-2 prelude with the marker `1`). On
the branch a prelude and a list of C-D15 may still change; `PRELUDE_DIGESTS`
becomes append-only for format 2 at the merge. Each stage ends with `make
lint` and `make test` green and the format-1 fixture `skeleton/depth/`, laid
at the frozen format-1 pin, giving today's bytes. **Every criterion below is
asked of `formal-lean` and of `formal-rocq`**; where the two differ, both
are written.

| Stage | Change | Done when (mechanical) |
|---|---|---|
| **A.** Reader | §3 | (a) The typed files of `depth/formal-lean` and `depth/formal-rocq` are byte-identical to today's. (b) The reader compiles under each Lean toolchain the prelude test probes. (c) On the fixture, `leanchecker <modules>` and the reader's replay agree; `rocqchk -norec` and the build gate's `rocqchk` agree. (d) The canaries of §7.1 and §7.2, as files of the model, each with the line of its table and no `pair … ok` or closed `axioms` line for the false theorem: Lean `hs`, `hk`, `hm`, `M1` to `M4`, `hi`, `lx1`, `lx2`, the two roots that clash; Rocq `h01`, `h03`, `h06`, `h09`, `h10`, `h10b`, `h12`, `h13b`, `h15`, and a probe whose `Require` fails. (e) Rule A4: a `lakefile.toml` with `[leanOptions]`, with a library named `Lean`; a `_RocqProject` with an `-arg` line: one `FAIL C-D9` each, before any build. (f) The build gate fails on `hk` and on `h01` |
| **B.** Callees | §4 | The canaries of §7.3 on the skeleton overlay (which gets one C unit, from `skeleton/toy/`), each with the line of that table and no other; WARN without `--callees`; a contract in a patch hunk; a definition in a pristine header of `source_dir`; the `TOOL-LIMIT` exit with and without the id in the `tcb` cell; the skeleton passes. The fixture of T27 written by hand. The replay, when the campaign supplies its files [Q10] |
| 1. Preludes | Appendices A and B; `tests/fixtures/depth-format-1/`, `lay(format)` | each prelude compiles (Lean: the toolchains the prelude test probes; Rocq 9.2); `depth/formal-lean` and `formal-rocq` build against them unchanged; **Appendices C and E, and their Rocq twins D and F, are committed as test files and compile**, no axiom beyond the allowed; `test_prelude_digest_is_last` |
| 2. Fixture | `skeleton/depth2/`, Lean and Rocq: the toy of `depth/` with one `A<n>` line; the gate of Appendices C and D (a decision and an assumption guard behind two helpers, its `implies` row, an `input` row); one `performs` member; a `differs` row against a decision and one against an invariant | `DEPTH-CHECK PASS` on both; the expected report and typed files are committed, and **the two languages give the same lines but for the digests and the names of types** |
| 3. Rules and readers | C-D10 to C-D15, C-C17 for `H9.<n>`, the report | canaries on `depth2/`, **each in both languages**, each tripping its rule alone. C-D12: an `A<n>` without a row; an `Assumes` of another predicate; a `moves` theorem of another system. C-D0: a body without an `input` or an `assumption` line; with `undeclared`; with `stronger`. C-D14: an `Implies` of another contract; a `safety` `law` row without a row. C-D10: the only row turned `none`; a `carrier … empty` line; no audit body. C-D11: with `--previous`, a row removed. C-D15, Lean: a `macro`; an `initialize`; `@[init]`; `@[app_unexpander …]`; `set_option debug.skipKernelTC true in` inside a proof; a declaration outside the namespace. C-D15, Rocq: a `Notation`; a `Hint Extern`; `#[bypass_check(guard)]`; `Unset Guard Checking`; `Module Type`; `Declare ML Module`; an uppercase sentence inside a proof. The closure: the two readers list the same declarations for the gate, the inductive type of its actions among them; a Rocq `Opaque` on a helper changes nothing. The digest: a new witness (not stale); a changed helper (stale). `--audit`: no `carrier` line for a `performs` key; lines in two bodies of one digest (accepted); a `differs` row of an earlier body gone. C-C17: a `differs` row without its `H9.<n>`; `DECIDED` by an agent word; a stale digest; a `VIOLATION` on a `PENDING` row. The cap: `DECIDED intent-stands` leaves `ADV_SPM.1` in `r-depth:`; so does a removed row, until `row-gone`. `systems-sha256` changes with a home line. `--systems`: every line starts with a line kind of a fixed list, and no outline key of the fixture occurs as a whole word. C-V6: a grade tag under `## Notes for step 3` is not read |
| 4. Prompts and references | §5.2 to §5.5, both languages; the marker `2` | launcher tests with stub harnesses: the stage of a system session holds `ABSTRACTIONS.tsv` and none of `RELIES.tsv`, `README.md`, a contract file; an old pin gets the old prelude and prompts; a changed `A<n>` line exits `layers-changed`; **for each Lean/Rocq prompt and reference pair, the same set of rule ids, line kinds and file names** |
| 5. Evaluation | §5.6 | the skeleton passes its lint modes; C-C16 on the new parts of `R-DEPTH` |
| 6. Step 3, format 2 | §5.7; C-V10 and C-V11 become FAIL in format 2 **once go condition 6 holds** | C-V9 reads `performs` as a member form; a key with a `differs` row against an invariant has a frame line `link`, and the invariant is not `PROVEN` while that row is not `CONFORMS` |
| 7. Pilot | a project generated from the branch, on a real outline and intent [Q10] | the measures below, in a file under `design/`; a person decides go or no-go |
| 8. Merge | one commit; the marker and the digests last | `test_prelude_digest_is_last`; a new project prints `depth-format: 2` |

**The pilot.** One or two stateful components and one component without a
system, with their intent rewritten to hold `A<n>` lines and approved. **The
pilot project is thrown away**: its pin holds a prelude whose digest may not
be in the final list. It is run in Lean; the same system layer of one
component is also written in Rocq by a Rocq session, so that the Rocq
prompts, C-D15 and the closure meet a real model before the freeze. Go needs
all of:

1. no fewer systems than the format-1 model has for the same components,
   and no fewer proved properties **among the `P<n>` lines whose statement
   the rewritten intent leaves unchanged**; the list and A's figures are
   written in the pilot file before the run;
2. three properties, named before the run, each with a `carrier … follows`
   line, on a row or on a `performs` member;
3. the model audit passes within three fix rounds (what A needed), and the
   fix rounds of the system audit that come from `stronger` and `unrelated`
   lines are recorded;
4. a person writes their own `input` and `assumption` lines for the systems
   of the pilot: the auditor's agree, but for at most one constructor and no
   assumption;
5. `--systems` prints only lines of the fixed kinds; each whole-word match
   of an outline key is a declaration of the system layer of that name;
6. **step 3 is run on the hook of the ptrace decision** with the format-2
   model. All of: the hook's row is `OPEN` with C-V11 naming the callee's
   row, or a carrier gap names the callee, or a `differs` row is on the
   callee's key or the hook's **and** its exit is the one the table of §5.5
   gives; **at least one row whose text names an outline key becomes
   terminal** after that key's row is `CONFORMS` or an accepted
   `TOOL-LIMIT`. Recorded: the number of keys the hook's wait reaches
   transitively, and how many are `CONFORMS`, `TOOL-LIMIT` and `OPEN` at
   the end. No-go: the hook's row terminal while the callee's is neither;
7. C-D15 refuses no file of the pilot's models in either language, or each
   refusal is a word the user adds to a list on the branch.

Recorded beside the go, with no threshold: the sessions and continues of
each role against the campaign's (E6); the number of `performs` contracts
the auditor read and the number of bodies; the rows that waited on
`unit+headers`; whether a disagreement against an invariant occurred and how
step 3 reported it [Q17]. A no-go changes the branch and runs the pilot
again; nothing was frozen. **Observation, not acceptance**, against A's
figures: `opaque` and `codes` (349 and 97 of 745) lower, not zero; members
with an unbounded result lower; one assumption per `A<n>`; P11, P13 and P16
not `independent`; `differs` rows for the two cases of E4, if the entries
state the behaviour.

## §11 Open questions for the user

None is decided here. "Reviews" is the recommendation of the five reviews
(the last where they differ); "here" is the default this text applies.
**Before** says whether the answer is needed before the code it touches is
written. Five answers are: Q1 with Q2, Q3, Q9, Q13, Q15 (b). None blocks
Part A; Part B can start with WARN, which is right under either answer to
Q13.

**Decided by the user on 2026-12-21** (the question text is kept below):
Q1 and Q2 as the reviews recommend (an SFR-cited `differs` row caps
ADV_SPM.1 until a person writes `row-gone`; C-D10 is residual text only;
the decision row is `H9.<n>` with `intent-stands`, `code-stands`,
`row-gone`, `PENDING` until decided); Q3 yes, the `A<n>` lines are kept;
Q9 yes, the widening (keys only, once per key, the count printed, a second
gap waits for a person), with `barrier.md`, `.kb/cc-corpus.md` and C-B11
changed in one commit; Q13 as recommended (WARN in every format, FAIL with
`--callees`, until the pilot shows one hook terminal; then FAIL in format
2); Q15 (a) the fallback, headers read too, and (b) yes, a `TOOL-LIMIT`
callee row satisfies the wait when the caller's `tcb` cell names it,
nothing else does; Q17 confirmed, the state route is cut; Q18 accepted.

| # | Question | Reviews | Here | Before |
|---|---|---|---|---|
| Q1 | **Verdict effects.** Should a C-D10 line cap ADV_FSP.6, and a `differs` row cap ADV_SPM.1? | C-D10: residual text only. An SFR-cited `differs` row caps ADV_SPM.1 whatever is decided, until a person writes `row-gone` | The same (§5.6) | **decided 2026-12-21: yes, as recommended** |
| Q2 | **The ruling on a `differs` row.** A line in a gap document, or a decision row? | `H9.<n>`, three outcome words, `PENDING` until decided | The same | **decided 2026-12-21: `H9.<n>`** |
| Q3 | **`A<n>` lines**: a fifth identified line, or four kinds and every assumption of source `model`? | Keep them | Kept, in section 4; no `H3.<n>` cap for a `faithful` assumption of source `A<m>` | **decided 2026-12-21: kept** |
| Q4 | **`undeclared` and `collapsed`**: FAIL of the system audit, or not? | `undeclared` FAIL; `collapsed` never; record the fix rounds | The same (go condition 3) | no |
| Q5 | **A tag vocabulary** for caller-side conditions | Moot | Moot: free notes for step 3 | no |
| Q6 | **A result that is not an integer**: a ninth form? | No | No: the result of `performs` is a type parameter | no |
| Q7 | **Reachable hypotheses**: a theorem that the case a property speaks of is reachable, with a column of `PROPERTIES.tsv`? | No column; cut `Reaches` from the prelude | Cut: no column, no definition. It can come with a later format | no |
| Q8 | **Format-1 campaigns**: is "a new project" the migration? | Yes | Yes; the manual recipe is written (§5.5) | no |
| Q9 | **The carrier gap of step 3**: may the coordinator rule `MODEL-INPUT` on a gap document that names only callees whose model contract is too thin, once per key? **This widens a recorded exception** (§5.5 item 6) | Yes, keys only, once per key, the count printed, a second gap waits for a person | Proposed: the same. **Not implemented before the answer** | **decided 2026-12-21: yes** |
| Q10 | **The pilot and the replay**: which outline and intent; are the go conditions right; can the campaign supply the overlay file of T27, its ledgers of that day and its outline? | AppArmor; ask for the files; measure the keys a hook waits for | AppArmor: the hooks component that holds the ptrace decision, and the pseudo-filesystem one. Without the files, stage B is accepted on its canaries and the fixture written by hand | for the files only; stage B does not wait |
| Q11 | **E5**: can the campaign supply the digest, the command and the output of its run? Does its model declare a name under `Lean.`, or hold two roots? | Ask, before the campaign copies the tool | Asked; §3 gives the cases. A third mechanism becomes a canary | no |
| Q12 | **Optional features** | Settled: keep the `data` line; no `reaches` column; no file for conditions or oddities | The same | no |
| Q13 | **Part B: FAIL at once, or WARN?** The failure it answers happened in a format-1 campaign | **Changed by review 5**: WARN in every format and FAIL with `--callees`, until the pilot shows one hook terminal; then FAIL in format 2. Earlier reviews: FAIL in format 2 from the start | Review 5's (§4, stage 6). The AppArmor campaign is told to run `--callees` once | **decided 2026-12-21: as recommended** |
| Q14 | **The auditor reads every `performs`**: every one, or a bound? | Every one; lines from several bodies of one model digest | The same (§5.4): a launcher change | no |
| Q15 | **The scope of the wait.** (a) When a definition is not read, the fallback reads the unit and the headers: wanted, or should such a row fail? (b) May a terminal row rest on a callee of the scope that is not `CONFORMS`? | (a) the fallback. (b) **Changed by review 5**: a `TOOL-LIMIT` callee row satisfies the wait when the caller's `tcb` cell names it; nothing else does | (a) the fallback. (b) review 5's: it is the only exit, and `TOOL-LIMIT` is already a controlled status | **decided 2026-12-21: (a) fallback, (b) yes** |
| Q16 | **A second checker for Lean** | Yes, now, in Part A, every format | **Absorbed: rule A3.** No longer a question. The user is told: the reader replays the model's constants in a fresh kernel environment, and `leanchecker` is the cross-check of stage A |  — |
| Q17 | **A disagreement against an invariant in step 3** (new). Reviews 3 and 4 asked for a rule of its own (a `route` cell, a fourth `how` value, a test of C-V9); review 5 proposes to cut it. Is today's frame rule enough? | Review 5: cut, let the pilot say | Cut (§5.7): no observed case, nothing in the prelude depends on it, and it can return with a later format. The pilot records the case | **decided 2026-12-21: confirmed** |
| Q18 | **The Rocq list of C-D15** (new): a format-2 Rocq model holds no `Notation`, `Ltac`, `Hint`, `Coercion` or `Module Type`, as a Lean one holds no `notation`, `macro` or `syntax`. Acceptable to Rocq authors? | — | Yes: it is what makes the two languages equal for what a person reads; go condition 7 lets a word be added before the freeze | **decided 2026-12-21: accepted** |
| Q19 | **The memory of the Lean reader** (new): about 2 GB mapped, 80 s on a cold cache. Acceptable on the campaign hosts, or is a native binary per toolchain wanted? | — | Accepted as measured; no binary | no |

## §12 What was verified, and what was not

Everything is in `.work-more-proofs/bfm-v6/`. **Every prover job was run
alone under a memory cap of 3 GB** (`systemd-run --user --scope -p
MemoryMax=3G -p MemorySwapMax=0`) and a timeout; none reached the cap. The
host carried a live campaign, so the times below are upper bounds.

**Compiled.**

| What | Lean | Rocq |
|---|---|---|
| The prelude with Appendix A or B added (`app/`) | 4.29.1, 4.32.0, 4.33.0, 4.34.0, 4.34.1, 4.35.0, 4.36.0, 4.37.1 | Rocq 9.2.0, Coq 8.20.1 |
| The format-1 fixture, unchanged, against that prelude | the eight toolchains | both |
| The worked examples (Appendices C, D) and the refused terms (E, F) | the eight toolchains; the axioms of the 13 theorems are among `propext`, `Classical.choice`, `Quot.sound` | both; 14 `Print Assumptions`, all "Closed under the global context" |
| The reader prototype on that model (`lean/CcReader.lean`, 160 lines; `rq/run.py`, `rq/reader/CcClosure.v`, 112 lines) | the eight toolchains: `replay ok`, the `axioms`, `pair`, `form`, `closure` and `type` answers | both: the `pair` term, the typed equations, `Print Assumptions` and `Ltac2 Eval` under `Redirect`; the `Implies`, `Differs`, `Assumes` and `Moves` probe terms (`tw/Rel.v`), with three refused |
| The independent checker on that model | `leanchecker Cleanroom Toy AppC AppD`: exit 0 on the eight toolchains | `rocqchk -silent -o`, full and `-norec`: clean (9.2.0); `coqchk` (8.20.1) |
| The closure of the gate | eight declarations of the model | the same eight |

**Attacked**: §7.1 (11 Lean models, 4.37.1), §7.2 (23 Rocq models, both
versions), §7.3 (36 cases of the Part B prototype; `p2b`, `p4`, `p8` under
Frama-C 32.1 with Alt-Ergo). The lists of C-D15 as a prototype (`d15.py`):
48 honest Lean files and 8 honest Rocq files pass; every hostile Lean model
and 20 of the 23 hostile Rocq files are refused.

**Measured.** Lean reader with the replay, on the fixture: 1.4 s on a warm
cache and an idle host, 81 s on a cold cache, 1.9 GB mapped; under the load
of the campaign 40 to 80 s, when `lean --run` of a one-line program took 46
to 103 s: the time is the interpreter's start, not the replay (359 constants
replayed). `leanchecker` on the same modules: 2 to 3 s, 0.7 to 2.4 GB.
`leanchecker` without a module argument checks everything it finds: it
reached 8.4 GB and was killed by the kernel, once before this work and once
(6.3 GB) during it. `rocqchk`: 21.7 s and 848 MB in full, 0.3 s and 113 MB
per module with `-norec`.

**Searched.** Every identifier of §8 in `templates/`, `tests/`, `bin/`.

**Not verified.**

- Nothing is implemented in `cc-lint.sh`, `cc-model-check.sh` or
  `cc-actor.sh`. The readers are prototypes: the Lean one answers the
  format-1 questions and the closure, not the `relies`, `abstraction`,
  `action` and `result` lines; the Rocq one has no structural printer (§6,
  residuals 1 and 2).
- The byte-identity of the typed file of the fixture (stage A, a) was not
  tested: the prototypes print their own line shapes.
- Rule A4 and the lexer of C-D15 are a 60-line prototype, not the lexers of
  the tool; C-D15 was not run on model A, which is not in the repository.
- The prompts were not run with an agent in either language. No fixture
  `depth2/` exists. The pilot was not run.
- Part B reads no patch hunk in the prototype; `p1` and `p1b` were not run
  under Frama-C; the replay of T27 needs the campaign's files.
- E5: which mechanism the campaign met is not known [Q11].
- Rocq 9.2.0 is the only Rocq the tool reads; nothing here was tried on a
  later release.
- The CC and CEM citations of §5.6 (ASE_OBJ.2.6C, ADV_SPM.1.6C and 1.8C,
  work units ADV_SPM.1-8, 1-9, 1-11, ADV_FSP.6.2C, 6.5C, 6.6C, ADV_TDS.6.8C,
  6.10C) are those the fifth review read again in `cc-specs/`; they were
  not read again for this text.

## Appendix A: the prelude additions, Lean

Added to `references/prelude/Cleanroom.lean`; nothing else of the file
changes. This is the text that was compiled (§12).

```lean
/-- A relation that reads its input: a result admitted for one input is
refused for another input that has a result. -/
def RelatesBinds {α β : Type} (pre : α → Prop) (post : α → β → Prop) : Prop :=
  ∃ a b a' b', pre a ∧ post a b ∧ pre a' ∧ post a' b' ∧ ¬ post a' b

/-- A call relation that says more than its action set: it refuses a run the
action set allows, or a result admitted for one call is refused for another. -/
def PerformsBinds (S : System) {α β : Type} (acts : S.Action → Prop)
    (pre : α → S.State → Prop) (rel : α → S.State → S.State → β → Prop) : Prop :=
  (∃ i s s', Reachable S s ∧ pre i s ∧ Steps S acts s s' ∧ ∀ r, ¬ rel i s s' r) ∨
  (∃ i s s' r i' t t' r', Reachable S s ∧ pre i s ∧ rel i s s' r ∧
     Reachable S t ∧ pre i' t ∧ rel i' t t' r' ∧ ¬ rel i' t t' r)

-- `Form` gains `relates | performs`, after `opaque`.
-- `Contract` gains two constructors, after `opaque`:
  | relates     (component : Nat) (name : String) {α β : Type}
                (pre : α → Prop) (post : α → β → Prop)
                (binds : RelatesBinds pre post)
  | performs    (component : Nat) (name : String) (S : System) {α β : Type}
                (acts : S.Action → Prop)
                (pre : α → S.State → Prop)
                (rel : α → S.State → S.State → β → Prop)
                (sound : ∀ i s s' r, Reachable S s → pre i s → rel i s s' r → Steps S acts s s')
                (narrows : ∃ a, ¬ acts a)
                (sat : ∃ i s s' r, Reachable S s ∧ pre i s ∧ rel i s s' r)
                (binds : PerformsBinds S acts pre rel)

-- `Contract.form`, `.component`, `.name`: one more case each, after the `opaque` case.
-- `Contract.system`: `| .performs _ _ S .. => some S`, before the wildcard.

/-- The meaning of the two forms of depth format 2: what step 3 transcribes.
A `performs` call always refines its action set; its relation holds under `pre`. -/
def RelatesCall {α β : Type} (pre : α → Prop) (post : α → β → Prop)
    (input : α) (output : β) : Prop :=
  pre input → post input output

def PerformsCall (S : System) {α β : Type} (acts : S.Action → Prop)
    (pre : α → S.State → Prop) (rel : α → S.State → S.State → β → Prop)
    (input : α) (s s' : S.State) (ret : β) : Prop :=
  Steps S acts s s' ∧ (pre input s → rel input s s' ret)

theorem performs_preserves {S : System} {α β : Type} {P : S.State → Prop}
    {acts : S.Action → Prop} {pre : α → S.State → Prop}
    {rel : α → S.State → S.State → β → Prop} {i : α} {s s' : S.State} {r : β} :
    Invariant S P → Reachable S s → PerformsCall S acts pre rel i s s' r → P s' :=
  fun hinv hr hc => hinv s' (steps_reachable hr hc.1)

/-- What a contract takes and gives, for the three forms that relate a result
to an input. For the other forms `Pre` is `False`: nothing follows from them
and nothing differs from them. -/
def Contract.In : Contract → Type
  | .functional _ _ (α := α) .. => α
  | .relates _ _ (α := α) .. => α
  | .performs _ _ S (α := α) .. => α × S.State
  | _ => Unit

def Contract.Out : Contract → Type
  | .functional _ _ (β := β) .. => β
  | .relates _ _ (β := β) .. => β
  | .performs _ _ S (β := β) .. => S.State × β
  | _ => Unit

def Contract.Pre : (c : Contract) → c.In → Prop
  | .functional .., _ => True
  | .relates _ _ pre _ _, a => pre a
  | .performs _ _ S _ pre _ _ _ _ _, x => Reachable S x.2 ∧ pre x.1 x.2
  | .establishes .., _ => False
  | .refines .., _ => False
  | .writes .., _ => False
  | .codes .., _ => False
  | .opaque .., _ => False

def Contract.Post : (c : Contract) → c.In → c.Out → Prop
  | .functional _ _ spec _, a, b => b = spec a
  | .relates _ _ _ post _, a, b => post a b
  | .performs _ _ S acts _ rel _ _ _ _, x, y => Steps S acts x.2 y.1 ∧ rel x.1 x.2 y.1 y.2
  | .establishes .., _, _ => True
  | .refines .., _, _ => True
  | .writes .., _, _ => True
  | .codes .., _, _ => True
  | .opaque .., _, _ => True

/-- Every outcome the contract admits satisfies `Q`, and `Q` refuses some
outcome of an admitted input. -/
def Implies (c : Contract) (Q : c.In → c.Out → Prop) : Prop :=
  (∀ x y, c.Pre x → c.Post x y → Q x y) ∧ ∃ x y, c.Pre x ∧ ¬ Q x y

/-- The contract admits an outcome that `Q` refuses. -/
def Differs (c : Contract) (Q : c.In → c.Out → Prop) : Prop :=
  ∃ x y, c.Pre x ∧ c.Post x y ∧ ¬ Q x y

/-- An assumption on an input of a system: some value satisfies it, and some
value does not. -/
def Assumes {E : Type} (A : E → Prop) : Prop := (∃ e, A e) ∧ ∃ e, ¬ A e
```

## Appendix B: the prelude additions, Rocq (twin of Appendix A)

Added to `references/prelude/Cleanroom.v`. It is not the Lean text in another
syntax: the types of a form are explicit arguments, the projections are
prefixed (`contract_in`, not a name a model would use for a key `in`), and
there is no record with a field `name` (the prelude already defines `name`).
Compiled with Rocq 9.2.0 and Coq 8.20.1 (§12).

```coq
(* A relation that reads its input: a result admitted for one input is
   refused for another input that has a result. *)
Definition RelatesBinds {A B : Type} (pre : A -> Prop) (post : A -> B -> Prop) : Prop :=
  exists a b a' b', pre a /\ post a b /\ pre a' /\ post a' b' /\ ~ post a' b.

(* A call relation that says more than its action set: it refuses a run the
   action set allows, or a result admitted for one call is refused for another. *)
Definition PerformsBinds (S : System) {A B : Type} (acts : Action S -> Prop)
    (pre : A -> State S -> Prop) (rel : A -> State S -> State S -> B -> Prop) : Prop :=
  (exists i s s', Reachable S s /\ pre i s /\ Steps S acts s s' /\ forall r, ~ rel i s s' r) \/
  (exists i s s' r i' t t' r', Reachable S s /\ pre i s /\ rel i s s' r /\
     Reachable S t /\ pre i' t /\ rel i' t t' r' /\ ~ rel i' t t' r).

(* Form gains F_relates | F_performs, after F_opaque.
   Contract gains two constructors, after opaque (which loses its final dot): *)
  | relates (component : nat) (name : string) (A B : Type)
            (pre : A -> Prop) (post : A -> B -> Prop)
            (binds : RelatesBinds pre post)
  | performs (component : nat) (name : string) (S : System) (A B : Type)
             (acts : Action S -> Prop)
             (pre : A -> State S -> Prop)
             (rel : A -> State S -> State S -> B -> Prop)
             (sound : forall i s s' r, Reachable S s -> pre i s -> rel i s s' r -> Steps S acts s s')
             (narrows : exists a, ~ acts a)
             (sat : exists i s s' r, Reachable S s /\ pre i s /\ rel i s s' r)
             (binds : PerformsBinds S acts pre rel).

(* form, component, name: one more case each, after the opaque case:
     | relates _ _ _ _ _ _ _ => …      | performs _ _ _ _ _ _ _ _ _ _ _ _ => …
   system: | performs _ _ sys _ _ _ _ _ _ _ _ _ => Some sys, before the wildcard. *)

(* The meaning of the two forms of depth format 2: what step 3 transcribes.
   A performs call always refines its action set; its relation holds under pre. *)
Definition RelatesCall {A B : Type} (pre : A -> Prop) (post : A -> B -> Prop)
    (input : A) (output : B) : Prop :=
  pre input -> post input output.

Definition PerformsCall (S : System) {A B : Type} (acts : Action S -> Prop)
    (pre : A -> State S -> Prop) (rel : A -> State S -> State S -> B -> Prop)
    (input : A) (s s' : State S) (ret : B) : Prop :=
  Steps S acts s s' /\ (pre input s -> rel input s s' ret).

Theorem performs_preserves (S : System) (A B : Type) (P : State S -> Prop)
    (acts : Action S -> Prop) (pre : A -> State S -> Prop)
    (rel : A -> State S -> State S -> B -> Prop)
    (i : A) (s s' : State S) (r : B) :
  Invariant S P -> Reachable S s -> PerformsCall S acts pre rel i s s' r -> P s'.
Proof.
  intros Hinv Hr [Hs _]. apply Hinv. eapply steps_reachable; [exact Hr|exact Hs].
Qed.

(* What a contract takes and gives, for the three forms that relate a result
   to an input. For the other forms contract_pre is False: nothing follows from them
   and nothing differs from them. *)
Definition contract_in (c : Contract) : Type :=
  match c with
  | functional _ _ A _ _ _ => A
  | relates _ _ A _ _ _ _ => A
  | performs _ _ sys A _ _ _ _ _ _ _ _ => (A * State sys)%type
  | _ => unit
  end.

Definition contract_out (c : Contract) : Type :=
  match c with
  | functional _ _ _ B _ _ => B
  | relates _ _ _ B _ _ _ => B
  | performs _ _ sys _ B _ _ _ _ _ _ _ => (State sys * B)%type
  | _ => unit
  end.

Definition contract_pre (c : Contract) : contract_in c -> Prop :=
  match c as c0 return contract_in c0 -> Prop with
  | functional _ _ _ _ _ _ => fun _ => True
  | relates _ _ _ _ pre _ _ => fun a => pre a
  | performs _ _ sys _ _ _ pre _ _ _ _ _ => fun x => Reachable sys (snd x) /\ pre (fst x) (snd x)
  | _ => fun _ => False
  end.

Definition contract_post (c : Contract) : contract_in c -> contract_out c -> Prop :=
  match c as c0 return contract_in c0 -> contract_out c0 -> Prop with
  | functional _ _ _ _ spec _ => fun a b => b = spec a
  | relates _ _ _ _ _ post _ => fun a b => post a b
  | performs _ _ sys _ _ acts _ rel _ _ _ _ =>
      fun x y => Steps sys acts (snd x) (fst y) /\ rel (fst x) (snd x) (fst y) (snd y)
  | _ => fun _ _ => True
  end.

(* Every outcome the contract admits satisfies Q, and Q refuses some outcome
   of an admitted input. *)
Definition Implies (c : Contract) (Q : contract_in c -> contract_out c -> Prop) : Prop :=
  (forall x y, contract_pre c x -> contract_post c x y -> Q x y) /\ exists x y, contract_pre c x /\ ~ Q x y.

(* The contract admits an outcome that Q refuses. *)
Definition Differs (c : Contract) (Q : contract_in c -> contract_out c -> Prop) : Prop :=
  exists x y, contract_pre c x /\ contract_post c x y /\ ~ Q x y.

(* An assumption on an input of a system: some value satisfies it, and some
   value does not. *)
Definition Assumes {E : Type} (A : E -> Prop) : Prop := (exists e, A e) /\ exists e, ~ A e.
```

## Appendix C: worked examples, Lean (as compiled)

On the toy of `skeleton/depth/`, with a third component, the gate: a decision
and an assumption guard behind two helpers, an input; a `relates` contract
with its `implies` theorem; a `performs` member; a `differs` row against a
decision and one against an invariant. One file that opens `namespace Toy`
and `open Cleanroom` after `import Toy`. Against the format-1 contract of
the same key (`.refines … (.among 0 [-1])`), `p_toy_open` says when the
result is 0 and when it is −1, and that a refused open leaves the state as
it was.

```lean
-- Toy/System/Gate.lean (system layer): a decision and an assumption guard behind two helpers
/-- The decision, a named function: who may pass what. -/
def allowed (who what : Nat) : Prop := who ≤ what
/-- I1 (source A1): the transport delivers no frame longer than 1500 bytes. -/
def I1 (len : Nat) : Prop := len ≤ 1500
def check1 (who what len : Nat) : Prop := allowed who what ∧ I1 len
def check2 (who what len : Nat) : Prop := check1 who what len
inductive GateAct
  | pass (who what len : Nat) (intact : Bool)   -- `intact` stands for the checksum comparison
def gateStep (s : Option (Nat × Nat)) (a : GateAct) (s' : Option (Nat × Nat)) : Prop :=
  match a with
  | .pass who what len intact => check2 who what len ∧ s' = if intact then some (who, what) else s
def Gate : System where
  State := Option (Nat × Nat)
  Action := GateAct
  init s := s = none
  step := gateStep
/-- P4: what was last granted was allowed. -/
def Granted (s : Option (Nat × Nat)) : Prop := ∀ w x, s = some (w, x) → allowed w x
theorem gate_granted : Invariant Gate Granted := by
  apply invariant_of_inductive
  refine ⟨?_, ?_⟩
  · intro s h w x e
    cases h
    cases e
  · intro s a s' hp hs
    cases a with
    | pass who what len intact =>
      obtain ⟨h1, rfl⟩ := hs
      cases intact
      · exact hp
      · intro w x e
        cases e
        exact h1.1
theorem gate_granted_excludes : Excludes Granted :=
  ⟨some (1, 0), fun h => absurd (h 1 0 rfl) (by simp [allowed])⟩
theorem I1_assumes : Assumes I1 := ⟨⟨0, by simp [I1]⟩, ⟨1501, by simp [I1]⟩⟩
theorem I1_moves : Moves Gate (fun a => ∃ w x l i, a = GateAct.pass w x l i) :=
  ⟨none, GateAct.pass 0 0 0 true, some (0, 0), Reachable.init (S := Gate) rfl,
   ⟨0, 0, 0, true, rfl⟩, ⟨⟨Nat.le_refl 0, by simp [I1]⟩, rfl⟩⟩

-- Toy/Contracts/Gate.lean (contract layer): a `relates` contract and its `implies` theorem
/-- A function-level model of the contract layer; it calls the decision. -/
def passes (x : Nat × Nat) : Prop := allowed x.1 x.2
def GateRel (x : Nat × Nat) (r : Int) : Prop := (passes x → r = 0) ∧ (¬ passes x → r < 0)
def r_toy_gate : Contract :=
  .relates 3 "toy_gate" (fun _ => True) GateRel
    ⟨(0, 0), 0, (1, 0), -1, trivial, ⟨fun _ => rfl, fun h => absurd (Nat.le_refl 0) h⟩, trivial,
      ⟨fun h => absurd h (by simp [passes, allowed]), fun _ => by decide⟩,
      fun h => absurd (h.2 (by simp [passes, allowed])) (by decide)⟩
/-- `implies`: `Q` is written with the decision function of the system layer. -/
theorem toy_gate_implies :
    Implies r_toy_gate (fun (x : Nat × Nat) (r : Int) => r = 0 → allowed x.1 x.2) :=
  ⟨fun x r _ h hr => Classical.byContradiction fun hne => by
      have := h.2 hne; omega,
   (1, 0), (0 : Int), trivial, fun h => absurd (h rfl) (by simp [allowed])⟩

-- contract layer, on the session system of `skeleton/depth/`
-- a `performs` member: when the result is 0, when it is -1, and what the state does
def OpenRel (_ : Unit) (s s' : St) (r : Option Int) : Prop :=
  (s.isOpen = false ∧ s' = { isOpen := true, opened := s.opened + 1 } ∧ r = some 0) ∨
  (s.isOpen = true ∧ s' = s ∧ r = some (-1))
def s0 : St := { isOpen := false, opened := 0 }
def s1 : St := { isOpen := true, opened := 1 }
theorem s0_reach : Reachable Session s0 := .init ⟨rfl, rfl⟩
theorem s1_reach : Reachable Session s1 :=
  Reachable.step (S := Session) (s := s0) (a := Act.openS) (s' := s1) s0_reach ⟨rfl, rfl⟩
def p_toy_open : Contract :=
  .performs 1 "toy_open" Session (fun a => a = Act.openS) (fun _ _ => True) OpenRel
    (by
      intro i s s' r _ _ h
      rcases h with ⟨h1, h2, _⟩ | ⟨_, h2, _⟩
      · exact .tail (.refl s) rfl ⟨h1, h2⟩
      · subst h2; exact .refl _)
    ⟨.closeS, fun h => nomatch h⟩
    ⟨(), s0, s1, some 0, s0_reach, trivial, .inl ⟨rfl, rfl, rfl⟩⟩
    (.inr ⟨(), s0, s1, some 0, (), s1, s1, some (-1), s0_reach, trivial, .inl ⟨rfl, rfl, rfl⟩,
      s1_reach, trivial, .inr ⟨rfl, rfl, rfl⟩,
      fun h => by rcases h with ⟨h, _, _⟩ | ⟨_, _, h⟩ <;> simp_all [s1]⟩)

-- `differs`, against a decision: "returns 0 when the claimed length is at least the frame length"
def LaxRel (x : List Nat × Nat) (r : Int) : Prop :=
  (frameLen x.1 ≤ x.2 → r = 0) ∧ (x.2 < frameLen x.1 → r < 0)
def r_toy_check_lax : Contract :=
  .relates 2 "toy_check_lax" (fun _ => True) LaxRel
    ⟨([], 4), 0, ([], 3), -1, trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩, trivial,
      ⟨fun h => absurd h (by decide), fun _ => by decide⟩,
      fun h => absurd (h.2 (by decide)) (by decide)⟩
theorem toy_check_lax_differs :
    Differs r_toy_check_lax (fun (x : List Nat × Nat) (r : Int) => r = 0 → x.2 = frameLen x.1) :=
  ⟨([], 5), (0 : Int), trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩,
   fun h => absurd (h rfl) (by decide)⟩

-- `differs`, against an invariant: the entry says "marks the session open and returns 0", with no
-- word of the count. No `performs` holds that relation (`reopen_not_sound`, Appendix E): it is a
-- `relates` over the state, and the key is no member.
def ReopenRel (x : Unit × St) (y : St × Int) : Prop :=
  y.1 = { isOpen := true, opened := x.2.opened } ∧ y.2 = 0
def r_toy_reopen : Contract :=
  .relates 1 "toy_reopen" (fun (x : Unit × St) => Reachable Session x.2) ReopenRel
    ⟨((), s0), ({ isOpen := true, opened := 0 }, 0), ((), s1), ({ isOpen := true, opened := 1 }, 0),
      s0_reach, ⟨rfl, rfl⟩, s1_reach, ⟨rfl, rfl⟩, fun h => by have := h.1; simp [s1] at this⟩
theorem toy_reopen_differs :
    Differs r_toy_reopen (fun (_ : Unit × St) (y : St × Int) => OpenedCounted y.1) :=
  ⟨((), s0), ({ isOpen := true, opened := 0 }, 0), s0_reach, ⟨rfl, rfl⟩,
   fun h => absurd (h rfl) (by decide)⟩
```

The rows these examples give, and the lines of the typed file that follow
from them, the same for the Rocq twin but for the names of the types:

```
RELIES.tsv
P4	toy_gate	implies	Toy.toy_gate_implies	-
P2	toy_check_lax	differs	Toy.toy_check_lax_differs	the entry accepts a longer claimed length
P1	toy_reopen	differs	Toy.toy_reopen_differs	the entry opens without counting; not a member

ABSTRACTIONS.tsv
assumption	I1	C3	A1	Toy.I1	Toy.I1_assumes	Toy.I1_moves	-
input	-	C3	model	Toy.GateAct.pass	-	-	intact: stands for the checksum comparison of the frame checker

result toy_open typed Unit | Option Int
relies P4 toy_gate implies ok <12 hex>
relies P2 toy_check_lax differs ok <12 hex>
relies P1 toy_reopen differs ok <12 hex>
abstraction I1 ok rests P4
action Toy.Gate pass 4
```

## Appendix D: worked examples, Rocq (twin of Appendix C, as compiled)

`theories/ExamplesR.v` of the same toy. What differs from Lean: a witness is
a named lemma (`gate_binds`, `open_sound`), and the two types of a form are
written out (`relates 3 "toy_gate" (nat * nat) Z …`).

```coq
From Stdlib Require Import String ZArith List Lia.
From Toy Require Import Cleanroom System.Session System.Frame.
Open Scope string_scope.
(* theories/System/Gate.v (system layer): a decision and an assumption guard behind two helpers *)
(* The decision, a named function: who may pass what. *)
Definition allowed (who what : nat) : Prop := who <= what.
(* I1 (source A1): the transport delivers no frame longer than 1500 bytes. *)
Definition I1 (len : nat) : Prop := len <= 1500.
Definition check1 (who what len : nat) : Prop := allowed who what /\ I1 len.
Definition check2 (who what len : nat) : Prop := check1 who what len.
(* intact stands for the checksum comparison *)
Inductive GateAct : Type := Pass (who what len : nat) (intact : bool).
Definition gateStep (s : option (nat * nat)) (a : GateAct) (s' : option (nat * nat)) : Prop :=
  match a with
  | Pass who what len intact => check2 who what len /\ s' = if intact then Some (who, what) else s
  end.
Definition Gate : System :=
  {| State := option (nat * nat); Action := GateAct; init := fun s => s = None; step := gateStep |}.
(* P4: what was last granted was allowed. *)
Definition Granted (s : option (nat * nat)) : Prop := forall w x, s = Some (w, x) -> allowed w x.
Theorem gate_granted : Invariant Gate Granted.
Proof.
  apply invariant_of_inductive. split.
  - intros s h w x e. simpl in h. subst s. discriminate e.
  - intros s a s' hp hs. destruct a as [who what len intact]. destruct hs as [[h1 _] ->].
    destruct intact; [|exact hp]. intros w x e. injection e as <- <-. exact h1.
Qed.
Theorem gate_granted_excludes : Excludes Granted.
Proof. exists (Some (1, 0)). intros h. specialize (h 1 0 eq_refl). unfold allowed in h. lia. Qed.
Theorem I1_assumes : Assumes I1.
Proof. split; [exists 0|exists 1501]; unfold I1; lia. Qed.
Theorem I1_moves : Moves Gate (fun a => exists w x l i, a = Pass w x l i).
Proof.
  exists None, (Pass 0 0 0 true), (Some (0, 0)). split; [apply R_init; reflexivity|].
  split; [exists 0, 0, 0, true; reflexivity|]. split; [split; [unfold allowed|unfold I1]; lia|reflexivity].
Qed.

(* theories/Contracts/Gate.v (contract layer): a relates contract and its implies theorem *)
(* A function-level model of the contract layer; it calls the decision. *)
Definition passes (x : nat * nat) : Prop := allowed (fst x) (snd x).
Definition GateRel (x : nat * nat) (r : Z) : Prop := (passes x -> r = 0%Z) /\ (~ passes x -> (r < 0)%Z).
Lemma gate_binds : RelatesBinds (fun _ : nat * nat => True) GateRel.
Proof.
  exists (0, 0), 0%Z, (1, 0), (-1)%Z. unfold GateRel, passes, allowed. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. specialize (H ltac:(lia)). lia.
Qed.
Definition r_toy_gate : Contract :=
  relates 3 "toy_gate" (nat * nat) Z (fun _ => True) GateRel gate_binds.
(* implies: Q is written with the decision function of the system layer. *)
Theorem toy_gate_implies :
  Implies r_toy_gate (fun (x : nat * nat) (r : Z) => r = 0%Z -> allowed (fst x) (snd x)).
Proof.
  split.
  - intros x r _ [_ H2] Hr. simpl in *. unfold passes, allowed in *.
    destruct (Compare_dec.le_dec (fst x) (snd x)) as [e|e]; [exact e|]. specialize (H2 e). lia.
  - exists (1, 0), 0%Z. split; [exact I|]. unfold allowed. simpl. intros H. specialize (H eq_refl). lia.
Qed.

(* contract layer, on the session system of skeleton/depth/ *)
Definition s0 : St := {| isOpen := false; opened := 0 |}.
Definition s1 : St := {| isOpen := true; opened := 1 |}.
Lemma s0_reach : Reachable Session s0.
Proof. apply R_init. split; reflexivity. Qed.
Lemma s1_reach : Reachable Session s1.
Proof. apply (R_step Session s0 OpenS s1 s0_reach). split; reflexivity. Qed.
(* a performs member: when the result is 0, when it is -1, and what the state does *)
Definition OpenRel (_ : unit) (s s' : St) (r : option Z) : Prop :=
  (isOpen s = false /\ s' = {| isOpen := true; opened := Datatypes.S (opened s) |} /\ r = Some 0%Z) \/
  (isOpen s = true /\ s' = s /\ r = Some (-1)%Z).
Lemma open_sound : forall i s s' r, Reachable Session s -> True -> OpenRel i s s' r ->
  Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros i s s' r _ _ [[H1 [H2 _]]|[_ [H2 _]]].
  - eapply S_tail; [apply S_refl|reflexivity|]. split; assumption.
  - subst s'. apply S_refl.
Qed.
Lemma open_narrows : exists a, ~ (fun a => a = OpenS) a.
Proof. exists CloseS. discriminate. Qed.
Lemma open_sat : exists i s s' r, Reachable Session s /\ True /\ OpenRel i s s' r.
Proof. exists tt, s0, s1, (Some 0%Z). split; [exact s0_reach|split; [exact I|]]. left. repeat split. Qed.
Lemma open_binds : PerformsBinds Session (fun a => a = OpenS) (fun _ _ => True) OpenRel.
Proof.
  right. exists tt, s0, s1, (Some 0%Z), tt, s1, s1, (Some (-1)%Z).
  split; [exact s0_reach|]. split; [exact I|]. split; [left; repeat split|].
  split; [exact s1_reach|]. split; [exact I|]. split; [right; repeat split|].
  intros [[H _]|[_ [_ H]]]; discriminate.
Qed.
Definition p_toy_open : Contract :=
  performs 1 "toy_open" Session unit (option Z) (fun a => a = OpenS) (fun _ _ => True) OpenRel
    open_sound open_narrows open_sat open_binds.

(* differs, against a decision: "returns 0 when the claimed length is at least the frame length" *)
Definition LaxRel (x : list nat * nat) (r : Z) : Prop :=
  (frameLen (fst x) <= snd x -> r = 0%Z) /\ (snd x < frameLen (fst x) -> (r < 0)%Z).
Lemma lax_binds : RelatesBinds (fun _ : list nat * nat => True) LaxRel.
Proof.
  exists (nil, 4), 0%Z, (nil, 3), (-1)%Z. unfold LaxRel, frameLen. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. assert (h : 3 < 4) by lia. specialize (H h). lia.
Qed.
Definition r_toy_check_lax : Contract :=
  relates 2 "toy_check_lax" (list nat * nat) Z (fun _ => True) LaxRel lax_binds.
Theorem toy_check_lax_differs :
  Differs r_toy_check_lax (fun (x : list nat * nat) (r : Z) => r = 0%Z -> snd x = frameLen (fst x)).
Proof.
  exists (nil, 5), 0%Z. simpl. unfold LaxRel, frameLen. simpl. split; [exact I|].
  split; [split; intros; lia|]. intros H. specialize (H eq_refl). discriminate H.
Qed.

(* differs, against an invariant: the entry says "marks the session open and returns 0", with no
   word of the count. No performs holds that relation (reopen_not_sound, Appendix F): it is a
   relates over the state, and the key is no member. *)
Definition ReopenRel (x : unit * St) (y : St * Z) : Prop :=
  fst y = {| isOpen := true; opened := opened (snd x) |} /\ snd y = 0%Z.
Lemma reopen_binds : RelatesBinds (fun x : unit * St => Reachable Session (snd x)) ReopenRel.
Proof.
  exists (tt, s0), ({| isOpen := true; opened := 0 |}, 0%Z), (tt, s1), ({| isOpen := true; opened := 1 |}, 0%Z).
  unfold ReopenRel. simpl. repeat split; try exact s0_reach; try exact s1_reach.
  intros [H _]. discriminate.
Qed.
Definition r_toy_reopen : Contract :=
  relates 1 "toy_reopen" (unit * St) (St * Z) (fun x => Reachable Session (snd x)) ReopenRel reopen_binds.
Theorem toy_reopen_differs :
  Differs r_toy_reopen (fun (_ : unit * St) (y : St * Z) => OpenedCounted (fst y)).
Proof.
  exists (tt, s0), ({| isOpen := true; opened := 0 |}, 0%Z). simpl. split; [exact s0_reach|].
  split; [split; reflexivity|]. unfold OpenedCounted. simpl. intros H. specialize (H eq_refl). inversion H.
Qed.
```

## Appendix E: refused terms, Lean (as compiled)

What the witnesses refuse (`vac1` to `vac5`, the `g_no_*` terms) and two
terms they accept (`one_binds`, `g_narrow`), in one file after Appendix C. Stage 1 commits it as a test file.

```lean
def CheckRel (x : List Nat × Nat) (r : Int) : Prop :=
  (x.2 = frameLen x.1 → r = 0) ∧ (x.2 ≠ frameLen x.1 → r < 0)
def r_toy_check : Contract :=
  .relates 2 "toy_check" (fun _ => True) CheckRel
    ⟨([], 4), 0, ([], 5), -1, trivial, ⟨fun _ => rfl, fun h => absurd rfl h⟩, trivial,
      ⟨fun h => absurd h (by decide), fun _ => by decide⟩,
      fun h => absurd (h.2 (by decide)) (by decide)⟩

-- 1. the degenerate terms are refused
/-- a `performs` whose relation is only its `Steps` and one excluded result -/
theorem vac1_refused :
    ¬ PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) _ => True)
        (fun _ s s' (r : Option Int) => Steps Session (fun a => a = Act.openS) s s' ∧ r ≠ some 424242) := by
  intro h
  rcases h with ⟨i, s, s', _, _, hs, hn⟩ | ⟨i, s, s', r, i', t, t', r', _, _, h1, _, _, h2, hn⟩
  · exact hn none ⟨hs, by simp⟩
  · exact hn ⟨h2.1, h1.2⟩
/-- a relation that is only its `Steps`, from one state, with one result -/
theorem vac2_refused :
    ¬ PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) s => s = s0)
        (fun _ s s' (r : Option Int) => Steps Session (fun a => a = Act.openS) s s' ∧ r = some 0) := by
  intro h
  rcases h with ⟨i, s, s', _, _, hs, hn⟩ | ⟨i, s, s', r, i', t, t', r', _, _, h1, _, _, h2, hn⟩
  · exact hn (some 0) ⟨hs, rfl⟩
  · exact hn ⟨h2.1, h1.2⟩
/-- a `relates` that constrains one input point; a result set that does not read the input -/
theorem vac3_refused : ¬ RelatesBinds (fun b : Bool => b = true) (fun (_ : Bool) (_ : Unit) => True) := by
  intro ⟨_, _, _, _, _, _, _, _, hn⟩; exact hn trivial
theorem g_codes_not_relates :
    ¬ RelatesBinds (fun _ : Nat => True) (fun (_ : Nat) (b : Int) => b = 0 ∨ b = -1) := by
  intro ⟨_, _, _, _, _, h1, _, _, hn⟩; exact hn h1
/-- an `Implies` whose `Q` refuses nothing; an assumption every value satisfies -/
theorem vac4_refused : ¬ Implies r_toy_check (fun _ _ => True) := by
  intro ⟨_, _, _, _, hn⟩; exact hn trivial
theorem vac5_refused : ¬ Assumes (fun _ : Unit => True) := by
  intro ⟨_, _, hn⟩; exact hn trivial
/-- `Implies` and `Differs` have no proof for the five other forms -/
theorem g_no_implies_opaque (Q) : ¬ Implies c_toy_log Q := fun h => h.2.elim fun _ h => h.elim fun _ h => h.1
theorem g_no_differs_codes (Q) : ¬ Differs c_toy_flush Q := fun ⟨_, _, h, _⟩ => h
theorem g_no_differs_refines (Q) : ¬ Differs c_toy_open Q := fun ⟨_, _, h, _⟩ => h
/-- no `performs` holds the relation of `toy_reopen` (Appendix C): `sound` has no proof -/
theorem reopen_not_sound :
    ¬ ∀ (s s' : St) (r : Int), Reachable Session s →
        (s' = { isOpen := true, opened := s.opened } ∧ r = 0) → Steps Session (fun a => a = Act.openS) s s' := by
  intro h
  have hs := h s0 { isOpen := true, opened := 0 } 0 s0_reach ⟨rfl, rfl⟩
  exact absurd (opened_counted _ (steps_reachable s0_reach hs) rfl) (by decide)

-- 2. a member whose `pre` holds of one state cannot break an invariant from another
def NarrowPre (_ : Bool) (s : St) : Prop := s = s0
def NarrowRel (i : Bool) (s s' : St) (r : Option Int) : Prop :=
  s = s0 ∧ s' = s1 ∧ (i = true → r = some 0) ∧ (i = false → r = some 1)
def g_narrow : Contract :=
  .performs 1 "toy_open" Session (fun a => a = Act.openS) NarrowPre NarrowRel
    (by intro i s s' r _ _ h; obtain ⟨rfl, rfl, _⟩ := h
        exact .tail (.refl _) rfl ⟨rfl, rfl⟩)
    ⟨.closeS, fun h => nomatch h⟩
    ⟨true, s0, s1, some 0, s0_reach, rfl, rfl, rfl, fun _ => rfl, fun h => nomatch h⟩
    (.inr ⟨true, s0, s1, some 0, false, s0, s1, some 1, s0_reach, rfl,
      ⟨rfl, rfl, fun _ => rfl, fun h => nomatch h⟩, s0_reach, rfl,
      ⟨rfl, rfl, fun h => by simp at h, fun _ => rfl⟩,
      fun h => by have := h.2.2.2 rfl; simp at this⟩)
theorem g_narrow_cannot_break (i : Bool) (s' : St) (r : Option Int) :
    PerformsCall Session (fun a => a = Act.openS) NarrowPre NarrowRel i s1 s' r → OpenedCounted s' :=
  performs_preserves opened_counted s1_reach

-- 3. what the witnesses do not refuse: one state, one call, one result, when the relation says
-- more than its `Steps` (the run that does nothing is refused)
theorem one_binds : PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) s => s = s0)
    (fun _ _ s' (r : Option Int) => s' = s1 ∧ r = some 0) :=
  .inl ⟨(), s0, s0, s0_reach, rfl, .refl _, fun r h => by have := congrArg St.isOpen h.1; simp [s0, s1] at this⟩
/-- a member's `Implies` of its own invariant is free -/
theorem g_member_implies : Implies p_toy_open
    (fun (_ : Unit × St) (y : St × Option Int) => OpenedCounted y.1) :=
  ⟨fun x y hp hq => opened_counted y.1 (steps_reachable hp.1 hq.1),
   ((), s0), (({ isOpen := true, opened := 0 } : St), (none : Option Int)), ⟨s0_reach, trivial⟩,
   fun h => absurd (h rfl) (by decide)⟩
```

## Appendix F: refused terms, Rocq (twin of Appendix E, as compiled)

`theories/RefusedR.v`: the same theorems under the same names.

```coq
From Stdlib Require Import String ZArith List Lia.
From Toy Require Import Cleanroom System.Session System.Frame Contracts.Session Contracts.Frame ExamplesR.
Open Scope string_scope.
Definition CheckRel (x : list nat * nat) (r : Z) : Prop :=
  (snd x = frameLen (fst x) -> r = 0%Z) /\ (snd x <> frameLen (fst x) -> (r < 0)%Z).
Lemma check_binds : RelatesBinds (fun _ : list nat * nat => True) CheckRel.
Proof.
  exists (nil, 4), 0%Z, (nil, 5), (-1)%Z. unfold CheckRel, frameLen. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. specialize (H ltac:(lia)). lia.
Qed.
Definition r_toy_check : Contract :=
  relates 2 "toy_check" (list nat * nat) Z (fun _ => True) CheckRel check_binds.

(* 1. the degenerate terms are refused *)
(* a performs whose relation is only its Steps and one excluded result *)
Theorem vac1_refused :
  ~ PerformsBinds Session (fun a => a = OpenS) (fun (_ : unit) _ => True)
      (fun _ s s' (r : option Z) => Steps Session (fun a => a = OpenS) s s' /\ r <> Some 424242%Z).
Proof.
  intros [[i [s [s' [_ [_ [hs hn]]]]]]|[i [s [s' [r [i' [t [t' [r' [_ [_ [h1 [_ [_ [h2 hn]]]]]]]]]]]]]]].
  - apply (hn None). split; [exact hs|discriminate].
  - apply hn. split; [exact (proj1 h2)|exact (proj2 h1)].
Qed.
(* a relation that is only its Steps, from one state, with one result *)
Theorem vac2_refused :
  ~ PerformsBinds Session (fun a => a = OpenS) (fun (_ : unit) s => s = s0)
      (fun _ s s' (r : option Z) => Steps Session (fun a => a = OpenS) s s' /\ r = Some 0%Z).
Proof.
  intros [[i [s [s' [_ [_ [hs hn]]]]]]|[i [s [s' [r [i' [t [t' [r' [_ [_ [h1 [_ [_ [h2 hn]]]]]]]]]]]]]]].
  - apply (hn (Some 0%Z)). split; [exact hs|reflexivity].
  - apply hn. split; [exact (proj1 h2)|exact (proj2 h1)].
Qed.
(* a relates that constrains one input point; a result set that does not read the input *)
Theorem vac3_refused : ~ RelatesBinds (fun b : bool => b = true) (fun (_ : bool) (_ : unit) => True).
Proof. intros [a [b [a' [b' [_ [_ [_ [_ hn]]]]]]]]. exact (hn I). Qed.
Theorem g_codes_not_relates :
  ~ RelatesBinds (fun _ : nat => True) (fun (_ : nat) (b : Z) => b = 0%Z \/ b = (-1)%Z).
Proof. intros [a [b [a' [b' [_ [h1 [_ [_ hn]]]]]]]]. exact (hn h1). Qed.
(* an Implies whose Q refuses nothing; an assumption every value satisfies *)
Theorem vac4_refused : ~ Implies r_toy_check (fun _ _ => True).
Proof. intros [_ [x [y [_ hn]]]]. exact (hn I). Qed.
Theorem vac5_refused : ~ Assumes (fun _ : unit => True).
Proof. intros [_ [e hn]]. exact (hn I). Qed.
(* Implies and Differs have no proof for the five other forms *)
Theorem g_no_implies_opaque Q : ~ Implies c_toy_log Q.
Proof. intros [_ [x [y [h _]]]]. exact h. Qed.
Theorem g_no_differs_codes Q : ~ Differs c_toy_flush Q.
Proof. intros [x [y [h _]]]. exact h. Qed.
Theorem g_no_differs_refines Q : ~ Differs c_toy_open Q.
Proof. intros [x [y [h _]]]. exact h. Qed.
(* no performs holds the relation of toy_reopen: sound has no proof *)
Theorem reopen_not_sound :
  ~ forall (s s' : St) (r : Z), Reachable Session s ->
      (s' = {| isOpen := true; opened := opened s |} /\ r = 0%Z) -> Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros h.
  pose proof (h s0 {| isOpen := true; opened := 0 |} 0%Z s0_reach (conj eq_refl eq_refl)) as hs.
  pose proof (opened_counted _ (steps_reachable _ _ _ _ s0_reach hs) eq_refl) as hc. simpl in hc. lia.
Qed.

(* 2. a member whose pre holds of one state cannot break an invariant from another *)
Definition NarrowPre (_ : bool) (s : St) : Prop := s = s0.
Definition NarrowRel (i : bool) (s s' : St) (r : option Z) : Prop :=
  s = s0 /\ s' = s1 /\ (i = true -> r = Some 0%Z) /\ (i = false -> r = Some 1%Z).
Lemma narrow_sound : forall i s s' r, Reachable Session s -> NarrowPre i s -> NarrowRel i s s' r ->
  Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros i s s' r _ _ [-> [-> _]]. eapply S_tail; [apply S_refl|reflexivity|]. split; reflexivity.
Qed.
Lemma narrow_sat : exists i s s' r, Reachable Session s /\ NarrowPre i s /\ NarrowRel i s s' r.
Proof.
  exists true, s0, s1, (Some 0%Z). unfold NarrowPre, NarrowRel.
  repeat split; intros; first [exact s0_reach | reflexivity | discriminate].
Qed.
Lemma narrow_binds : PerformsBinds Session (fun a => a = OpenS) NarrowPre NarrowRel.
Proof.
  right. exists true, s0, s1, (Some 0%Z), false, s0, s1, (Some 1%Z). unfold NarrowPre, NarrowRel.
  repeat split; intros; first [exact s0_reach | reflexivity | discriminate | idtac].
  intros [_ [_ [_ h]]]. specialize (h eq_refl). discriminate h.
Qed.
Definition g_narrow : Contract :=
  performs 1 "toy_open" Session bool (option Z) (fun a => a = OpenS) NarrowPre NarrowRel
    narrow_sound open_narrows narrow_sat narrow_binds.
Theorem g_narrow_cannot_break (i : bool) (s' : St) (r : option Z) :
  PerformsCall Session (fun a => a = OpenS) NarrowPre NarrowRel i s1 s' r -> OpenedCounted s'.
Proof. exact (performs_preserves _ _ _ _ _ _ _ _ _ _ _ opened_counted s1_reach). Qed.

(* 3. what the witnesses do not refuse: one state, one call, one result, when the relation
   says more than its Steps (the run that does nothing is refused) *)
Definition OnePre (_ : unit) (s : St) : Prop := s = s0.
Definition OneRel (_ : unit) (s s' : St) (r : option Z) : Prop := s' = s1 /\ r = Some 0%Z.
Lemma one_binds : PerformsBinds Session (fun a => a = OpenS) OnePre OneRel.
Proof.
  left. exists tt, s0, s0. split; [exact s0_reach|]. split; [reflexivity|]. split; [apply S_refl|].
  intros r [h _]. discriminate h.
Qed.
(* a member's Implies of its own invariant is free *)
Theorem g_member_implies :
  Implies p_toy_open (fun (_ : unit * St) (y : St * option Z) => OpenedCounted (fst y)).
Proof.
  split.
  - intros x y [hr _] [hs _]. exact (opened_counted _ (steps_reachable _ _ _ _ hr hs)).
  - exists (tt, s0), ({| isOpen := true; opened := 0 |}, None). split; [split; [exact s0_reach|exact I]|].
    unfold OpenedCounted. simpl. intros h. specialize (h eq_refl). inversion h.
Qed.
```

## Appendix G: the readers, as prototyped

**Lean: the load and the replay** (the part of `CcReader.lean` that is new;
compiled and run under the eight toolchains). `libdir` is the model's
library directory, `libs` its library names, `roots` its root modules.

```lean
  -- the toolchain of the `lean` that runs this program: never `findSysroot`
  let some sysroot := (← IO.appPath).parent.bind (·.parent)
    | do IO.println "FAIL C-D9 no sysroot"; return (1 : UInt32)
  -- the toolchain first: a module of the model never stands for one of the toolchain
  searchPathRef.set [sysroot / "lib" / "lean", libdir]
  let env ← importModules (roots.toArray.map fun m => { module := m }) {} (trustLevel := 0)
  let mut newConstants : Std.HashMap Name ConstantInfo := {}
  let mut outside : Array Import := #[]
  for i in [0:env.header.moduleNames.size] do
    let m := env.header.moduleNames[i]!
    if libs.contains m.getRoot then
      let d := env.header.moduleData[i]!
      for name in d.constNames, ci in d.constants do
        newConstants := newConstants.insert name ci
    else
      if m.getRoot != `Init && m.getRoot != `Std && m.getRoot != `Lean then
        IO.println s!"FAIL C-D9 the model imports {m}, which is neither a module of the model nor of the toolchain"
        return (1 : UInt32)
      outside := outside.push { module := m }
  let base ← importModules outside {} (trustLevel := 0)
  try
    let _ ← base.replay newConstants
  catch e =>
    IO.println s!"FAIL C-D9 replay: {((toString e).replace "\n" " ").take 200}"
    return (1 : UInt32)
```

**Rocq: a probe file** (generated per run; `k7` stands for the run token).
Every name is absolute, every application explicit, and no module of the
model is imported.

```coq
From Stdlib Require Import String.
From CcR Require CcReader.
Require Toy.Cleanroom Toy.System.Session Toy.Contracts.Session Toy.ExamplesR.
Set Printing Fully Qualified. Set Printing All. Set Printing Width 1000000.
(* pair P1 *)
Definition cc_k7_1 :
  @ex (Toy.Cleanroom.State Toy.System.Session.Session -> Prop)
      (fun P => and (Toy.Cleanroom.Invariant Toy.System.Session.Session P)
                    (@Toy.Cleanroom.Excludes (Toy.Cleanroom.State Toy.System.Session.Session) P)) :=
  @ex_intro _ _ _ (@conj _ _ Toy.System.Session.opened_counted
                             Toy.System.Session.opened_counted_excludes).
Redirect "cc-k7-1" Print Assumptions cc_k7_1.
(* typed toy_open: the lexer proposes, the kernel checks *)
Definition cc_k7_2 : @eq Toy.Cleanroom.Form (Toy.Cleanroom.form Toy.Contracts.Session.c_toy_open)
                         Toy.Cleanroom.F_refines := @eq_refl _ _.
(* relies P4 toy_gate implies *)
Definition cc_k7_3 : @ex _ (fun Q => Toy.Cleanroom.Implies Toy.ExamplesR.r_toy_gate Q) :=
  @ex_intro _ _ _ Toy.ExamplesR.toy_gate_implies.
Redirect "cc-k7-3" Print Assumptions cc_k7_3.
(* the closure of a statement *)
Redirect "cc-k7-4" Ltac2 Eval CcR.CcReader.statement "k7" [@Toy; @ExamplesR; @gate_granted].
```

The probe is compiled with `-output-directory <scratch>` (as written here,
under Rocq 9.2.0; under Coq 8.20.1 without `Set Printing Fully Qualified`).
A file `cc-k7-<i>.out` is read only when the probe file compiled; a probe
definition that fails is a failed answer (its line is not written, and the
rule that needs the line fails as today).

**Rocq: the closure program** (`CcReader.v`, compiled without the model;
run under Rocq 9.2.0 and Coq 8.20.1).

```coq
From Ltac2 Require Import Ltac2.

Ltac2 rec refs (acc : Std.reference list) (c : constr) : Std.reference list :=
  match Constr.Unsafe.kind c with
  | Constr.Unsafe.Cast a _ b => refs (refs acc a) b
  | Constr.Unsafe.Prod b t => refs (refs acc (Constr.Binder.type b)) t
  | Constr.Unsafe.Lambda b t => refs (refs acc (Constr.Binder.type b)) t
  | Constr.Unsafe.LetIn b v t => refs (refs (refs acc (Constr.Binder.type b)) v) t
  | Constr.Unsafe.App f args => Array.fold_left refs (refs acc f) args
  | Constr.Unsafe.Constant k _ => Std.ConstRef k :: acc
  | Constr.Unsafe.Ind i _ => Std.IndRef i :: acc
  | Constr.Unsafe.Constructor k _ => Std.ConstructRef k :: acc
  | Constr.Unsafe.Case _ r _ s brs => let (rt, _) := r in Array.fold_left refs (refs (refs acc rt) s) brs
  | Constr.Unsafe.Fix _ _ bs ts =>
      Array.fold_left refs (Array.fold_left (fun a b => refs a (Constr.Binder.type b)) acc bs) ts
  | Constr.Unsafe.CoFix _ bs ts =>
      Array.fold_left refs (Array.fold_left (fun a b => refs a (Constr.Binder.type b)) acc bs) ts
  | Constr.Unsafe.Proj _ _ c => refs acc c
  | Constr.Unsafe.Array _ vs d t => Array.fold_left refs (refs (refs acc d) t) vs
  | _ => acc
  end.

Ltac2 path_eq (a : ident list) (b : ident list) : bool := List.equal Ident.equal a b.
Ltac2 rec mem (p : ident list) (l : ident list list) : bool :=
  match l with [] => false | q :: r => if path_eq p q then true else mem p r end.
Ltac2 rec path_string (p : ident list) : string :=
  match p with
  | [] => ""
  | [x] => Ident.to_string x
  | x :: r => String.app (Ident.to_string x) (String.app "." (path_string r))
  end.

(* a reference of the model: under <root>, and not under <root>.Cleanroom *)
Ltac2 in_model (root : ident) (p : ident list) : bool :=
  match p with
  | [] => false
  | a :: q => match q with
              | [] => false
              | b :: _ => if Ident.equal a root then Bool.neg (Ident.equal b @Cleanroom) else false
              end
  end.

(* the transparent body of a constant, or None: a Qed proof and an opaque constant are never read *)
Ltac2 body (r : Std.reference) : constr option :=
  let c := Env.instantiate r in
  let b := Std.eval_cbv { Std.rStrength := Std.Norm; Std.rBeta := false; Std.rMatch := false; Std.rFix := false;
                          Std.rCofix := false; Std.rZeta := false; Std.rDelta := false; Std.rConst := [r] } c in
  if Constr.equal b c then None else Some b.

Ltac2 kind_of (r : Std.reference) : string :=
  match r with
  | Std.ConstRef _ => match body r with Some _ => "def" | None => "opaque" end
  | Std.IndRef _ => "inductive"
  | Std.ConstructRef _ => "ctor"
  | Std.VarRef _ => "var"
  end.

Ltac2 rec walk (root : ident) (seen : ident list list) (out : (ident list * string) list)
    (todo : Std.reference list) : (ident list * string) list :=
  match todo with
  | [] => out
  | r :: rest =>
    let p := Env.path r in
    if Bool.or (mem p seen) (Bool.neg (in_model root p)) then walk root seen out rest
    else
      let seen := p :: seen in
      let ty := Constr.type (Env.instantiate r) in
      let more := refs [] ty in
      let more :=
        match r with
        | Std.ConstRef _ => match body r with Some b => refs more b | None => more end
        | Std.IndRef i =>
            let d := Ind.data i in
            let n := Ind.nconstructors d in
            let rec go (k : int) (acc : Std.reference list) :=
              if Int.equal k n then acc
              else go (Int.add k 1) (Std.ConstructRef (Ind.get_constructor d k) :: acc) in
            go 0 more
        | _ => more
        end in
      walk root seen ((p, kind_of r) :: out) (List.append more rest)
  end.

Ltac2 rec show (l : (ident list * string) list) : unit :=
  match l with
  | [] => ()
  | (p, k) :: r =>
      (match String.equal k "ctor" with
       | true => ()
       | false => Message.print (Message.of_string (String.app "  " (String.app (path_string p) (String.app ":" k))))
       end); show r
  end.

(* closure of a declaration; of a statement when [stmt] is true (the type only) *)
Ltac2 closure_of (tok : string) (stmt : bool) (p : ident list) : unit :=
  match Env.get p with
  | None => Message.print (Message.of_string (String.app tok (String.app " closure ? " (path_string p))))
  | Some r =>
      let root := List.hd p in
      let start := match stmt with
                   | true => refs [] (Constr.type (Env.instantiate r))
                   | false => [r] end in
      let l := walk root [] [] start in
      Message.print (Message.of_string (String.app tok (String.app " closure " (path_string p))));
      show (List.filter (fun (q, _) => Bool.neg (path_eq p q)) l);
      Message.print (Message.of_string (String.app tok " end"))
  end.
Ltac2 statement (tok : string) (p : ident list) : unit := closure_of tok true p.
Ltac2 declaration (tok : string) (p : ident list) : unit := closure_of tok false p.
```

## Appendix H: disposition of review 5

| # | Finding | Disposition | Reason | Section |
|---|---|---|---|---|
| 1 | The reader is compiled in the model's search path | adopted | `LEAN_PATH` unset, empty directory, the library directory as an argument, the toolchain first; run on `hs` | §3 A2, §7.1 |
| 2 | A false theorem with no axiom (`skipKernelTC`) | adopted | in-reader replay in every format, `leanchecker` as cross-check; `lakefile.toml` shape in Part A | §3 A3, A4 |
| 3 (blocker) | C-D15 ignores attributes | adopted, extended | attribute list, `set_option` anywhere; **and a Rocq list**, which the review did not ask for | §5.3 |
| 4 | Rocq has a false `ok` today; rule A3 has no Rocq side | adopted, extended | the probe's own term, strict shapes, `rocqchk -norec`; 23 hostile models instead of one | §3, §7.2 |
| 5 | A callee reached through a header function is not waited for | adopted | definitions are searched in every file read, pristine headers of `source_dir` included; `unit+headers` | §4, §7.3 `p1b` |
| 6 | A function with a body that is no outline key is never waited for | adopted | item 3 of C-V10 is positive: a contract is on the definition of an outline key or cites a row | §4, `p4` |
| 7 | A macro hides a clause | adopted | a macro named in an annotation has no `;` | §4, `p2b` |
| 8 | The wait has no exit and no measure | adopted | the `TOOL-LIMIT` exit; WARN until the pilot; the count of keys a hook waits for | §4, §10, Q13, Q15 |
| 9 | One key, two definitions | adopted | a verdict row of the key in the unit of the waiting row | §4 |
| 10 | `behavior` and `for` | adopted | removed from the list, stripped as prefixes | §4, `p8` |
| 11 | Typed lines with printed types; the second run | adopted | the reader's own printer; the second run is copied, never searched | §3 A2, A5; §5.6 |
| 12 | The reader across toolchains | adopted | own axioms walk; warnings are no failure; compiled under eight toolchains, two faults found | §3 A3, §7.1 |
| 13 | The parts are not independent in every order | adopted | C needs A and B merged | §0, §10 |
| 14 | What the witnesses of `performs` refuse | adopted | reworded; `one_binds` in both languages; the relation is proved under the link and the invariants (the prelude is unchanged) | §5.1, §5.7, E, F |
| 15 | The Rocq twins | adopted, extended | both twins written and compiled; they are appendices | D, F |
| 16 | A `differs` row lifts the ratchet | adopted | said in *What the rules guarantee* | §5.3 |
| 17 | The files of Part B in one table | adopted | | §4 |
| 18 | `ASSUMED` on an `H9.<n>` row | adopted | `PENDING` until decided | §5.6 |
| 19 | "four reviews"; the CC citations | adopted | | §11, §12 |
| 20 | Which lines can change | adopted | `pair` and `axioms`; never `typed` | §3 |
| 21 | Part B is 400 lines | adopted | | §4, §9 |
| Cut | Appendix E of version 5 (dispositions of review 4) | adopted | | — |
| Cut | Appendices C and D of version 5 | **rejected** | the parity requirement asks that every Lean appendix have a compiled Rocq twin in this text; both are kept, with their twins | C to F |
| Cut | §1, §7, §11 shorter; prompt wording to the branch | adapted | done for §1, §9 to §12 and the prompts of §5.4; the body is still about 1300 lines, not 900: the parity table, the two hostile sets and the Rocq halves of §3 and §5.3 are new | — |
| Cut | `Reaches` | adopted | | A, B, Q7 |
| Cut | The state route | adopted | no observed case; today's frame rule already blocks `PROVEN`; it reverses reviews 3 and 4, so it is a question | §5.7, Q17 |
| Cut | The WARN of C-V10 | adopted | | §4 |
| Cut | Q5, Q6, Q12 leave the list | **rejected** | the task keeps Q1 to Q16 open; they stay, marked moot or settled | §11 |
| Q16 | A replay checker now | adopted | rule A3 | §3 |

Nothing of reviews 1 to 4 that version 5 adopted is undone, except the
state route (above).

## Appendix I: disposition of the Lean and Rocq parity requirements

| # | Requirement | Disposition | Reason | Section |
|---|---|---|---|---|
| 1 | A parity table of every rule, guarantee, canary and criterion, with attacked, compiled or reasoned; asymmetries justified or removed; no reasoned Rocq cell without a criterion | adopted | 28 rows; four differences stay, each justified; six residual risks, each with a criterion. One Rocq mechanism is only reasoned (the digest printer); two Lean ones are (the `Implies` and `Assumes` checks) | §6 |
| 2 | A hostile Rocq set against the reader as specified | adopted | 23 models, Rocq 9.2.0 and Coq 8.20.1: today's reader gives five false `ok`, one false `ok` with hidden axioms and one forged output; the specified reader none | §7.2 |
| 2b | Does Rocq need a program-style reader? | adapted | no for the format-1 answers (a hardened probe file whose only judge is the kernel, plus `rocqchk -norec`); yes for the closure (an Ltac2 program) | §3, §5.3, G |
| 3 | The replay checker for Lean in Part A, every format, with cost and toolchain range; prefer the in-reader replay | adopted | in-reader replay; equivalent to `leanchecker` on every case run (same verdict, same kernel message); eight toolchains | §3 A3, §7.1, §12 |
| 4 | The closure with the same reach in both languages | adopted | one definition; two programs; the same eight declarations on the gate, inductive types and records included | §5.3, §6 rows 20, 21 |
| 5 | A compiled Rocq twin for every Lean appendix | adopted | B for A, D for C, F for E, and both readers in G | Appendices |
| 6 | C-D15 only in Lean | removed | a Rocq positive list, measured on the fixture and on the hostile set | §5.3, Q18 |
| 7 | Every acceptance criterion in both languages | adopted | stages A and 1 to 4 name both; the pilot is Lean with one Rocq system layer (difference 4) | §10 |

## Appendix J: amendments after implementation review 1 (2026-12-21)

The implementation of this text on branch `cc/better-formal-model-v6` was
reviewed four times (J1 to J15 after the first review, J16 to J22 after
the second, J23 to J29 after the third; J23 restated after the fourth).
Where the review judged a deviation acceptable with an amendment, or where the user decided an open point, the text above is
amended as follows; a later line of this appendix wins over the section it
names.

| # | Section | Amendment | Why |
|---|---|---|---|
| J1 | §3 A1, A2 (Lean) | **Every name of the model's modules is one word**: before any answer the reader checks that the string form of each constant and module of the model holds no space, line break, control character or other separator, else one `FAIL C-D9 a name that holds a line break or a space: <the name, escaped>` and exit 1. Each question's lines end with `end <i>`; the Python side reads each group as the answer of its own question (its word, its argument, its number of lines) and fails any other line. `cc-model-check.sh --depth` writes no fact that is not of the typed grammar (`typed_fact_ok`), and a run that drops one is a FAIL | Lean accepts a line break inside `«…»` and `Name.toString` prints it raw: a name forged the answer `pair P1 ok` (review finding 1). Rocq identifiers hold no line break and its answers are files; a Rocq key with a line break is refused by the lexer (canary in both languages) |
| J2 | §7.1 | Three rows: `nl` (a `«…»` name with a line break that would forge `pair P1 ok`), `nlc` (the same forging a `contract` line), `sp` (a name with a space): each one `FAIL C-D9 a name that holds a line break or a space`. §7.2: a contract key `"toy_flush<line break>pair P9 ok"`: the lexer does not read it, no line of it reaches the typed file | J1 |
| J3 | §3 A4, Rocq cell | "… and `<Root>` is none of `CcR`, `Stdlib`, `Corelib`, `Ltac2`, `Coq`, `Rocq`, `Ltac2Ltac1`" | The probe `Require`s `CcR` and the library: a model under one of these roots would stand for them (the twin of the Lean rule against a library named `Lean`) |
| J4 | §3 A3, Rocq "A failure" cell | "…; the probe still runs and its own failures are listed too" | As the `h01` row of §7.2 already expects; a typed file that ends in FAIL is not read for lines |
| J5 | §3 A2, Rocq "How it answers" | "a soft pass (tactics, not read for any line) selects which C-D12 and C-D14 terms the probe defines" | Every line still comes from a kernel-checked probe term or a `Redirect` file; a forged soft `OK` gives a probe that does not compile, a forged `NO` a missing line: both fail closed |
| J6 | §5.3 *Closure* | "On the gate the closure of P4, of its statement and its system, holds the same eight declarations in both readers" (not "the two programs list the same eight declarations": a declaration's own closure does not list itself, in either reader). **The names the lexer reads** are the full names `bin/cc-lint.sh --model-decls` prints, **in both languages** (Lean: a command in column 0 that declares a name, under its namespaces; Rocq: J17); a closure (the `closure` answers, `rests`, `--closures`) lists no other name, a private name by its user name. **What a closure lists is not what the digest covers**: the digest describes every constant the walk passes through (J16). `cc-model-check.sh --depth --closures` prints the closures on stderr, `closure <P<n> or system> <names>`; probed tests compare the two readers on the gate and outside it (J17) | The earlier filter by name prefix (`match_`, `proof_`, `eq_`) dropped a helper `eq_…` from the digest, so a changed helper left a decided `H9.<n>` current (finding 4); the parity was checked by hand (finding 7). Review 2 (findings 1 and 3): the first version of this line made the lexer's list the digest's too, and a `let`, a `where` helper, an anonymous instance, a `let rec` or `f._unary` changed no digest |
| J7 | §5.3 C-D15 table | Lean: "`namespace <Root>` or `<Root>.<name>`". **A Lean command does not depend on the column**: an indented command after a complete one is refused by its word, the command keywords of the toolchain the list does not name being refused anywhere (`unif_hint`, `init_quot`, `register_label_attr`, …, read from the command parsers of Lean 4.37.1; a keyword that is also a common name, `check`, `module`, is not) | Finding 9: `def two : Nat := 2` then an indented `unif_hint` was accepted. A prefix (`register_…`) is not refused: dqlite names a helper `register_unregister` |
| J8 | §5.3 item 3, C-D12 | For a witness `axiom` the reader confirms the row when the axioms of the object are exactly the object and it is an idealization of a home line (Lean: a code span of `IDEALIZATIONS.md`; Rocq: an `ideal` line of `--model-names` of an assumption keyword), in both languages; `rests` lists the properties whose theorem lists the axiom among its axioms, in both | Rocq never confirmed such a row (it compared the refused axioms with `[o]`) and never computed `rests` (finding 3) |
| J9 | §5.4, the digest | "neither a notation nor a new witness does; **a change of toolchain may** (names the elaborator makes appear in the bodies printed, `match_1`), and a decided row then goes stale" | It fails safe: a person decides again |
| J10 | §5.6, the pairs file | "… under each `P<n>`: the rows of `ABSTRACTIONS.tsv` it rests on (`Rests on: I<n>`) and its rows of `RELIES.tsv` with the type of each theorem; its `nature` is on the `property` line of the depth report (`nature:<value>`), read from the system auditor's body" | The pairs file is written by the typed reader, before the system audit that gives `nature` exists |
| J11 | §4 C-V3, C-V11 item 4 [Q15] (b) | Only a `TOOL-LIMIT` contract row is a catalogue id a `tcb` cell may hold; an `ASSUMED` or `K3` row names at least one row of `tcb.tsv` (a catalogue id is no trust id). A `CONFORMS` callee satisfies the wait without being named | The user's decision of Q15 (b); the earlier relaxation also accepted a `CONFORMS` id and let it count as a trust id (finding 5) |
| J12 | §4 C-V11 item 3 [Q15] (a) | Unchanged, and now implemented as written: the text `unit+headers` is the unit and every `.h` file read, the pristine headers of `source_dir` that hold a `#define` line among them (their whole text, not their macros only) | The user's decision of Q15 (a); the implementation had narrowed it (finding 11) |
| J13 | §5.8, `cc-actor.sh` [Q14] | `start model-auditor PREFIX --component C<n>` (depth format 2, identified lines): the model as for the whole-model auditor, and `scope.txt`: `component C<n>`, its `property`, `key <key> <form>` and `row P<m> <key> <relation>` lines, computed from the typed file of the model (it must end `DEPTH-CHECK PASS`), `PROPERTIES.tsv` and `RELIES.tsv`; the record gains `component: C<n>`; the prompt audits that scope only. The gate's union of the bodies of one model digest is unchanged | Q14 was not decided, so §0 item 7 applies its default (finding 6) |
| J14 | §3, the scratch processes | A build, the reader and the probes run in a process group of their own under a shell that kills the group when the reader dies (`PR_SET_PDEATHSIG`), on a timeout and at their end | Without bwrap a `lean --run` or the `lean` jobs of `lake build` outlived a killed caller (nit 14) |
| J15 | §10 | Part C lands as one squashed commit **after** Part A and Part B have landed as one commit each, each with its CHANGELOG entry; the branch keeps them as separate commits until the user shapes the history | §0 item 4 (finding 12) |
| J16 | §5.4 *The digest*; §6 row 24, residual 2 | **The digest describes every constant of the model the walk of the closure passes through, listed or not**, each by its full name and the reader's printer (Lean: a `where` or `let rec` helper, an anonymous `instance`, a matcher, `f._unary`; Rocq: every constant under `<Root>` but the prelude's, which it already did). Left out: what an inductive type alone determines and its own lines describe (Lean: a constructor, a recursor, `casesOn`, `recOn`, `brecOn`, `below`, `noConfusion`, a projection; Rocq: a constructor). The printers print every node of a kernel term: Lean a `let`; Rocq a `let`, a `fix` with its types and structural arguments, a primitive projection by its record and index, a section variable, a primitive literal (a Rocq primitive integer, float or string never reaches a model that passes: `Print Assumptions` lists its type as an axiom). A changed helper therefore changes the digest whatever its shape. Row 24 is **attacked in both languages**: Lean `let`, `where`, an anonymous `instance`, `let rec`, `_unary`, a pattern of a matcher; Rocq `let`, `fix`, a `Local Definition`, a `Program Definition`, a primitive projection (`test_every_shape_of_a_helper_changes_the_digest`; each Lean shape and the Rocq projection changed no digest before) | Review 2, findings 1 and 8. The name of an elaborator's constant may change with a toolchain: J9 (the row goes stale, which fails safe) |
| J17 | §5.3 *Closure*, Rocq; §6 parity | The Rocq program walks every reference under `<Root>` but `<Root>.Cleanroom`, and its closure lists only the names `--model-decls` prints for a Rocq model: every name `rocq_decls` gives in a file other than the prelude, but a field of a record, a variable a section discharges and a parameter of a module type. Neither reader lists a field, a constructor, a recursor or scheme, a matcher or an anonymous instance (Lean's lexer reads none; Rocq's refuses one). A probed test compares the two readers outside the gate: a class, a record and its fields, a named instance, an anonymous one (Lean), a recursive function (`test_two_readers_list_the_same_closures_outside_the_gate`) | Review 2, finding 3: Rocq listed every model reference (a field, a scheme), Lean the lexer's names |
| J18 | §5.3 item 3, C-D12 (amends J8) | For a witness `axiom` the axiom is **the one declaration a code span of the home line of its own row** (`- I<n> — `) names, in both languages: Lean resolves a span against `--model-decls` (the full name, or the one declaration whose name ends with `.<span>`) as `--model-names` resolves it for Rocq; its axioms are exactly itself (Lean: the walk; Rocq: `Print Assumptions` of an assumption keyword). The gate's check of the axioms a theorem uses (any home line) is unchanged | Review 2, nit 7: Lean took any code span of any home line |
| J19 | §5.3 C-D15 (amends J7) | **For indented Lean text the rule is a deny list**: the command keywords of the toolchains of `CD15_LEAN_TOOLCHAINS` (4.37.1), complete only for the parsers they were read from. A format-2 Lean model whose `lean-toolchain` names another toolchain fails C-D15 by one line (`lean-toolchain:1`); a toolchain joins the tuple after its command parsers are read again and its new keywords join `CD15_LEAN_REFUSED` | Review 2, nit 6. A positive list for indented text would need Lean's parser in the lexer; the pin makes the deny list complete for the one toolchain a model may use. A common word on the list (`prefix`, `include`) fails closed |
| J20 | §3 A5 (1), the pairs file | In format 2 the declarations printed under a statement or a system come from the reader's program in both languages (Lean `closure2`; Rocq `CcReader.near`, to depth 2, the lexer's declarations among them), never from a printed text. A format-1 Rocq model keeps the scan of its `Check` and `Print` texts (its bytes are frozen) | Review 2, nit 9: a Rocq string literal printed with a line break could steer which declarations a person saw |
| J21 | §3 A1, A2 | A row of `PROPERTIES.tsv` or `RELIES.tsv` whose `property` is not `P<n>`, and an `assumption` row of `ABSTRACTIONS.tsv` whose `id` is not `I<n>`, is dropped and failed (`FAIL C-D9 <file>: a row whose <cell> is not …`) before any question or probe is built from it. The Lean answers `closure`, `pair` and `uses` are keyed by their question, as `relies` is; a check of the Rocq soft pass is marked by its number, never by a cell | Review 2, nits 4 and 5: a cell `P1 ok` made the answer `pair P1 ok no`; a `"` broke out of a string of a generated `.v` file |
| J22 | §10, J15 | The history for the merge: commit A (Part A, with the hardened reader of J1 and J14 written for format 1), commit B (Part B), commit C (Part C squashed, with this text, its decisions, the marker `2` and the format-2 prelude digests: one commit, so that no commit holds a format-2 prelude with the marker `1`). Each of A and A+B passes `make test` on its own | Review 2, finding 2: the fix of A had been written on Part C code |
| J23 | §3 A1, A2; J14; J16 | **The reader is bounded in time and memory: what is a cap, and what is a best effort.** Every scratch process (a build, the reader, a probe) runs under a memory cap and a timeout. `CC_SCRATCH_MEMORY` (default `6G`; `off`: none) caps it and all it starts together. *A cap*: a transient systemd scope (`MemoryMax`, no swap) when the caller's user manager answers and the scope's own `memory.max` is the cap; its tmpfs pages are charged to it, and the scope is killed whole when the command ends, so a process that left the session (`setsid`, a double fork) dies too. *A best effort*, else (no user manager, or a scope whose `memory.max` is not the cap, which the reader says once on stderr): the reader polls the resident memory of the process group, its session and their descendants, and the files of its scratch directories on a tmpfs, every 20 ms at first and then every 250 ms, and kills the group past the cap. A fast allocation overshoots the cap between two polls; the sandbox's own `/tmp` (bwrap `--tmpfs`) is not counted; without bwrap, a process that leaves the session and the group escapes the poll and the kill (with bwrap, `--unshare-all` and `--die-with-parent` hold every process in the PID namespace). `CC_SCRATCH_TIMEOUT` (default 3600 s) kills the group: `FAIL C-D9 a scratch process ran longer than <n> s (CC_SCRATCH_TIMEOUT)`. *The reader itself* keeps at most 64 MiB (`SCRATCH_OUTPUT`) of each stream of a scratch process, and reads at most as much of the answer files of a probe in all (a file's size is never trusted, the read is bounded): past it the group is killed and the run is one `FAIL C-D9 a scratch process wrote more than 67108864 bytes to <its stdout, its stderr, the answer files of the probe> (its first bytes: …)`, and no cut answer is read. Lean visits each shared subterm of a term once (`Expr.forEach`, `getUsedConstants`); its printer stops a little past 1,000,000 bytes, and an answer line longer than that, or more than 64,000,000 bytes of answers, is one `FAIL C-D9 a term too large to print …` and no other line. Rocq (Ltac2 has no table keyed by a term) stops each walk of one term after 200,000 nodes, and each print of one term after 200,000 nodes or 1,000,000 bytes (`FAIL C-D9 <ref>: a term too large to print …`); the printer gathers its pieces and joins them once, and quotes a primitive string in linear time. A reference is listed once per term, by a list scan: quadratic in the references of one term, which the node budget and the timeout bound. Canaries: a `let` chain in a statement and in a contract's reading (Lean 40 steps; Rocq 18: its own elaborator is exponential in the steps, and a chain of 40 meets the timeout), a format-1 Lean action set whose binder types double (`big`, §7.1), a build that prints 100 MB (Lean `#eval`) or 200 MB (Rocq `Ltac2 Eval`) with the reader's own peak under 160 MB, and a Rocq primitive string of 2,000,000 bytes in the closure of a `RELIES.tsv` row | Review 3, finding 1: a 40-step `let` chain, 18 KB of `.olean`, is 2^40 nodes as a tree, which the walk and the printer visited, on a host an uncapped `lean` once took down. An address-space limit (`RLIMIT_AS`, `RLIMIT_DATA`) is no cap for Lean: it cannot start a thread under one. The digests of the fixtures are unchanged: the printed text is the same. Review 4: a capped `rocq` printed 1 GB, which the uncapped reader held (2.9 GB; finding 1); `systemd-run` starts a scope without a delegated memory controller (nit 2); the poll is no cap (nit 3); the Rocq quoting was quadratic and the print bounded in nodes only (nit 4) |
| J24 | §5.3 C-D15 (amends J19) | `CD15_LEAN_TOOLCHAINS` is 4.35.0, the toolchain of the Lean SDK (`sdks/lean/sdkcraft.yaml`), and 4.37.1. The leading tokens of the `command` category of 4.35.0, once `Init` is imported (a model imports nothing else), were read: they are a subset of 4.37.1's. Six of them were on the deny list of neither and join it (`coinductive`, `recall?`, `register_sym_dsimp`, `register_sym_simp`, `register_try?_tactic`, `set_library_suggestions`). The toolchains are told to the author: `model-authoring.md` (C-D15) and the Lean system and contract prompts; a test fails when the SDK ships a toolchain the tuple lacks | Review 3, finding 2: the SDK ships 4.35.0 and the sandbox installs no other toolchain (`barrier.md`), so a model written in a stock workshop failed C-D15 |
| J25 | §5.3 *Closure*, Rocq; J17 | The Rocq walk leaves out the prelude module `<Root>.Cleanroom` only: a module under it (`theories/Cleanroom/X.v`) is the model's, walked and in the digest (the lexer refuses that layout too, C-D0) | Review 3, nit 3: the reader's own claim rested on a lexer rule |
| J26 | J20 | Lean, format 2: the pairs file prints the declarations of `closure2` that the lexer reads (`listed`; a private name is left out, `#print` does not reach it from the view), as Rocq does; format 1 keeps the filter by name | Review 3, nit 5 |
| J27 | J21 | The `key` cell of a `RELIES.tsv` row is an outline key (`[A-Za-z_][A-Za-z0-9_]*`), checked before any question in both languages (`FAIL C-D9 RELIES.tsv: a row whose key is not <key>`) | Review 3, nit 6: a key `,` cut the Lean questions in two |
| J28 | §5.4 *The digest*; J16 | **Universe levels are not in the digest**: Lean prints `Sort 0` as `Prop`, every other sort as `Type`, and no level of a constant; Rocq prints `Prop`, `Set`, and every other sort (`SProp` included) as `Type`. Two models that differ only in a universe share a digest | Review 3, nit 6. A level is not a choice of meaning in a model of C code; Rocq names a global level after its file and a counter of the elaborator, so a printed level would change a digest on an edit elsewhere, and a decided row would go stale for nothing |
| J29 | §10, J22 (amends J15) | This text lands with commit A: it is a design document, which `main` may hold before its code, and A and B cite it. Commit C holds Part C, its decisions, the marker `2` and the format-2 prelude digests | Review 3, nit 6: A and B cited this file before C added it |
