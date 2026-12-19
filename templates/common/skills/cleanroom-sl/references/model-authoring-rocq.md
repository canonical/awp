# Authoring and auditing the model `PREFIX-formal/` in Rocq

Author B writes the model from two inputs only: the outline (`outline.json`)
and the architectural intent (`architecture.md`). It never sees the code.

This project's model is written in Rocq (`model_language` `rocq` of
`config/auto-wp.json`): Rocq 9.2 with its standard library only, no
MathComp, no other library. `design/proove-with-rocq.md` of auto-wp is the
specification of what follows.

## Layout

A Rocq development, compiled file by file. No build system.

```
PREFIX-formal/
├── _RocqProject            -Q theories <Root>, then the files in dependency order
├── .gitignore              *.vo, *.glob, .*.aux, *.cache
├── theories/<Section>.v    one module per architecture section
├── theories/Contracts/….v  one Contract value per outline function
├── theories/Oddities.v     the oddities, collected and labelled
├── README.md               the module map and the grade of every property
├── IDEALIZATIONS.md        one home line per idealization
└── AUDIT.md                written at promotion, never by Author B
```

- **`_RocqProject`** holds exactly one option line, `-Q theories <Root>`, then
  one `theories/….v` path per line — **and nothing else**: no blank line
  between the option and the first path, and no blank line between paths. The
  exact text, for a model whose root is `ToyModel` and one file:

  ```
  -Q theories ToyModel
  theories/Checksum.v
  ```

  (a second file is a second `theories/<File>.v` line, in dependency order).
  A **blank line** where a path must be is the defect
  `bin/cc-model-check.sh` refuses as `a blank line follows …: drop the blank
  line`; it costs a whole author, so copy the form above. `<Root>`
  is a capitalised name such as `ToyModel`, and never the root of a library
  of the switch (`Corelib`, `Stdlib`, `Ltac2`, `Coq`, `Rocq`, `Top`), which
  it would shadow. `theories/A/B.v` is the module
  `<Root>.A.B`; a declaration `x` of it is `<Root>.A.B.x`, and inside an
  inner `Module M`, `<Root>.A.B.M.x`. A `Section` adds nothing to a name.
- **Nothing else.** No `Makefile`, `dune`, `dune-project`, `_CoqProject`,
  `.ml` file or plugin, and no `.v` file outside `theories/`. The build
  products of `rocq compile` (`X.vo`, `X.glob`, `.X.aux` beside `X.v`) are
  not part of the model: they are in no digest, and the gate compiles from
  the sources in an empty copy.
- **Imports.** The `Require` sentences of a file are at its top, one per
  line, in one of two exact forms:

  ```coq
  From Stdlib Require Import A B.C.
  From <Root> Require Import D E.F.
  ```

  (`Export`, or neither, in place of `Import`). No `Load`, `Declare ML
  Module`, `Redirect`, `Cd`, `Print Universes` to a file, no `Extraction`
  of any form (`Extraction TestCompile` starts the OCaml compiler), no
  `Unset Guard Checking`, `Unset Positivity Checking`, `Unset Universe
  Checking` and no `bypass_check` attribute.
- **`lia`, not `nia` or `psatz`, where it is enough.** A solver cache is a
  build product: `lia` writes `.lia.cache`, `nia` `.nia.cache`, `psatz`
  `.csdp.cache`, at the model root — and none is staged, copied out or
  counted in a digest, so an allowed compile that writes one is not a stage
  change (`bin/cc-model-check.sh` and `stage_changes()` treat `*.cache` like
  `X.vo`; `design/2026-12-17-2-fix.md` §5j). `lia` is still preferred where
  it is enough; `psatz` also needs the `csdp` program, which is not
  installed.
- **One module per section** of the architecture: typed models of its data
  and state (a `Record` state, a step function, an inductive `reachable`),
  and the invariants it states, proved where possible. Numbers are `nat`,
  `N` or `Z`, with their ranges stated; no primitive integers, floats or
  arrays, and no `Stdlib.Reals`.
- **Contracts.** A record such as

  ```coq
  Record Contract := { name : string; pre : Prop; post : Prop }.
  ```

  (refined as the model needs), **one distinct, named contract per key of
  `fun`** in the outline, collected in a list `allContracts`, transparent,
  with a count theorem:

  ```coq
  Definition contract_crc32 : Contract := {| name := "crc32"; … |}.
  …
  Definition allContracts := [contract_crc32; contract_open; … ].
  Theorem total_count : length allContracts = N.
  Proof. reflexivity. Qed.
  ```

  where `N` is the number of entries of `fun` in your `outline.json`. A
  **distinct** contract per key, each its own declaration: a filler that
  repeats one default (`Definition allContracts := repeat defaultContract N`)
  satisfies the count theorem and **fails the machine gate** — it is a stub,
  not coverage, and `bin/cc-model-check.sh` rejects it
  (`design/2026-12-17-2-fix.md` §5c). The count theorem is not the coverage
  check; the per-key declarations are.
- **Oddities.** Every oddity of the outline, as a labelled definition or
  comment, so that step 3 can decide which are defects.
- **One declaration per sentence** (no `Theorem a … with b …`), each keyword
  at the start of its line, one record field per line. Inner modules
  (`Module M.` … `End M.`, `Module Import`, `Module Export`, `Module Type`,
  `Module M <: S.`, `Module M : S with Definition t := u.`) and sections may
  be used: a declaration of `M` is named `<Root>.A.B.M.x`, and a section
  adds nothing to a name. A module sealed by `:` (`Module M : S.`) hides
  from outside what `S` does not list, so a `[thm]` inside it cannot be
  checked: seal with `<:` where a graded property is inside. `Module M :=
  N.` (an alias, or an application of a functor of the standard library)
  opens nothing.
- **No functor of the model** (`Module F (X : S).`, `Module G (X : S) :=
  F X.`, `Module Type T (X : S).`): `Print Assumptions` cannot name a
  theorem inside one, and the linter fails on it.
- **Sentences that are not read.** A sentence that can declare a name, an
  axiom or an admitted constant that the linter does not see is refused,
  and its file then declares nothing (rule C-V6 and the gate fail):
  - a control prefix before a command: `Time`, `Timeout`, `Redirect`,
    `Fail`, `Succeed`, `Instructions`, `Optimize`, `Profile`
    (`Time Axiom foo : False.` hides an `Axiom`);
  - `Include`, `Declare Module`, `Declare Instance` (the parameters of a
    module type become axioms of the module that includes it);
  - the obligations of `Program`: `Admit Obligations`, `Next Obligation`,
    `Obligation`, `Solve Obligations`, `Final Obligation` (a `Program`
    definition is allowed only when Rocq solves its obligations itself);
  - `Let` (an admitted `Let` of a section is a global axiom), `Canonical`,
    `Add` (`Add Morphism … as m.`), `Primitive`, `Load`, `Derive` (it
    declares the term and its proof);
  - an `Instance` without a name (Rocq names it `C_instance_0`), and a
    theorem with a second statement (`Lemma a : A with b : B.`);
  - a declaration, a module, a section or a `Goal` behind a bullet or a
    brace (`- Axiom foo : False.`): bullets and braces structure a proof,
    never a declaration;
  - a `Goal` whose proof ends otherwise than by `Qed` or `Abort` (`Goal
    False. Admitted.` is the axiom `Unnamed_thm`).
- **ASCII names.** Every name the model declares (a theorem, a definition,
  an assumption, a field, a module, a section) starts with an ASCII letter
  or `_`; a name that starts with another letter is not read.
- **Assumptions name every variable.** `Parameter`, `Axiom`, `Conjecture`,
  `Variable`, `Hypothesis` and `Context` (and their plurals) are written
  `a b : T` or as binders `(a b : T)`, `{a : T}`, `[a : T]`, `` `{a : T} ``,
  each with names and a type. A binder without a name (`` `{EqDec A} ``,
  `(_ : T)`), without a type (`{A}`), with `:=`, or a universe annotation on
  the name (`x@{u}`), is a form the linter does not read: it fails, rather
  than lose the name. `Variable`, `Hypothesis` and `Context` belong in a
  section (outside one, Rocq 9.2 refuses them unless a warning is turned
  off, and they are then axioms). A section discharges them at its `End`:
  they are no axioms, and an idealization never names one. The `Parameter`
  or `Axiom` of an idealization is written outside any section and any
  module type (`Module Type S. Parameter t : Type. End S.` declares no
  axiom of the model; an `Axiom` inside a section is refused, as Rocq's
  record of it cannot be told from an admitted `Let`).
- **A string literal is text.** Nothing inside a string (`"Qed."`, `"End
  M."`) is read as a sentence, by Rocq or by the linter.

## The two layers

A campaign of depth format 1 builds the model in two layers: the prelude
`theories/Cleanroom.v` (the module `<Root>.Cleanroom`, first in
`_RocqProject`; never edit it), the system layer (the prelude,
`PROPERTIES.tsv`, every file but those of `theories/Contracts/` and
`theories/Oddities.v`) and the contract layer
(`Definition <name> : Contract := <form> <n> "<key>" … .`, one per key).
The contracts are files of the directory `theories/Contracts/`, with
`allContracts` and its count theorem in `theories/Contracts/All.v`; one
file `theories/Contracts.v` and no directory is also read as the contract
layer. **Never both**: `theories/X.v` beside a directory `theories/X/`
gives two modules one name prefix, `bin/cc-model-check.sh` refuses the pair
(`layout: FAIL`), and the depth report fails C-D0 on it.
The six forms, the format of `PROPERTIES.tsv`, `depth-findings.txt`, the
limits and the lines of the system auditor are stated once, in
`.refs/model-authoring.md`, *The two layers*, staged beside this file in
such a campaign: its Lean names read as the Rocq ones of the prelude
(`Cleanroom.Invariant S P` is `Invariant S P`). Write every contract as a
`Definition`: an `Example`, a `Let` or any other constant of type
`Contract` is not read by the lexer, and the typed reader fails on it.

**What the rules guarantee, and what they do not.** The rules compute the form of the model: that each contract is what
the prelude reduces it to, that nothing is assumed silently, that each form
that claims something carries a proof that the claim is not degenerate, that
a law is not closed by reduction alone, that the systems were written
without the outline and not changed after their audit, and that every count
of a report is recomputed. No rule says whether a predicate says what its
`P<n>` line says, whether a system models its component, whether an action
set describes *this* function, or whether the `P<n>` lines are the right
ones. **A model without a debt line is not thereby a deep model**: never
present the absence of debt as a result. The system auditor, the person who
decides `H8` and step 3 judge what the rules cannot.

## Grades

`README.md` gives each property one grade:

| Grade | Meaning |
|---|---|
| `[thm]` | Rocq proved it: a `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property` closed by `Qed` |
| `[def]` | Rocq only states it (a `Definition`, `Fixpoint`, `Inductive`, `Record`, … the code may conform to) |
| `[assumed]` | an abstract field that step 3 will assume of the code: a field of a `Record` or `Class` (preferred), a `Variable`, `Hypothesis` or `Context` of a `Section`, or a top-level `Parameter` named in `IDEALIZATIONS.md` |

**The tag and the name share one block.** The linter grades a name only when
its tag and the name are in the same block; a Markdown **heading** flushes
its block. So write the name and its grade together, for example a table
row ``| `ToyModel.Checksum.accept_sound` | [thm] | … |`` or a line
`` `ToyModel.Checksum.accept_sound` [thm] ``, **not** a `### [thm]` heading
with the names on a later bullet — that grades **0** `[thm]`, which
`bin/cc-model-check.sh` now fails loudly ("README.md grades 0 [thm]")
(`design/2026-12-17-2-fix.md` §5i).

A known limit of the linter, the same as for a Lean model: rule C-V6 asks
for a catalogue row for every name graded `[assumed]` that the model
declares, a record field included, but rule C-V1 checks a row's `theorem`
cell against the declarations of its `module` file and does not read
record fields. A row that names a field graded `[assumed]` therefore fails
C-V1 at step 3. That failure is the linter's, not the model's: the grade
stays what the model says.

Only a `[thm]` may later be recorded as proved of the C. A `[thm]` is never
stated with `Definition … Qed`, and never closed by `Defined`, `Admitted`
or `Abort`. A definition that must compute (the list of contracts) ends with
`.` after its body, or with `Defined`.

## Idealizations

An idealization is a property the model assumes of something it does not
model (for example the security fields of an abstract cipher). Each has one
home line in `IDEALIZATIONS.md`:

```
- I<n> — <name>: <statement>
```

**One physical line.** The home line, and the code span that names its
declaration, must stay on **one physical line**: the reader takes the spans
of the `- I<n> — ` line alone, so a home line that **wraps** puts its span
on a later physical line, locates **0** idealizations, and leaves the
model's axioms bare — `bin/cc-model-check.sh` now fails loudly
("IDEALIZATIONS.md holds N home line(s) but 0 idealizations were located")
(`design/2026-12-17-2-fix.md` §5i).

and a **non-vacuity theorem** in the model: the assumed fields are
satisfiable (an instance exists). An idealization may be carried into the
Security Target as an environment assumption; it is never a proof about the
TOE. Do not number or rename an existing idealization: its line is bound by
digest to a human decision.

In Rocq the home line names, in a code span, every `Parameter` or `Axiom`
the idealization introduces (`crcOracle`). **A span names exactly one
declaration of the model**: the gate (`bin/cc-model-check.sh`) resolves it
with the linter's reader to the one declaration whose name it is or ends
with, and accepts an axiom only when the axiom's full name is that
declaration, declared by `Parameter`, `Axiom` or `Conjecture` (or a
`Variable`, `Hypothesis` or `Context` outside a section), outside any
section and module type, **and Rocq confirms it**: `About <full name>`
places the constant at that declaration's name (`Declared in library …,
line …, characters …`), and the `.glob` file of the gate's build records
there an assumption (`ax`), not an admitted lemma (`prf`), an admitted
definition (`def`), an instance (`inst`) or a section variable (`var`). A short name that two declarations end with (a
field `crcOracle` and an `Axiom crcOracle` of an inner module `Evil`) fails
the gate until the span is written in full (`<Root>.A.B.crcOracle`), and
Rocq's `Locate` of the span must find no other object of the model. A
**logical axiom** of the
standard library is an idealization of the logic, and only one of these
four, by its full name:

```
- I<n> — logical axiom: `Stdlib.Logic.Classical_Prop.classic`, <why the model needs it>
```

`Stdlib.Logic.Classical_Prop.classic`,
`Stdlib.Logic.FunctionalExtensionality.functional_extensionality_dep`,
`Stdlib.Logic.PropExtensionality.propositional_extensionality`,
`Stdlib.Logic.ProofIrrelevance.proof_irrelevance`. It has no non-vacuity
theorem, and a person decides it (`H3.<n>`).

## Axioms

No axiom is allowed by default. `Print Assumptions` on every `[thm]` prints
`Closed under the global context`, or an `Axioms:` list whose every name is
named in a home line of `IDEALIZATIONS.md`. An `Admitted` lemma is an axiom
(and `rocqchk` lists it even when no theorem uses it); `admit` cannot end
with `Qed`. No `Axiom`, `Parameter` or `Conjecture` outside an idealization.
The gate is `bin/cc-model-check.sh PREFIX-formal`: the build from the
sources, `Print Assumptions` on every `[thm]`, and `rocqchk`.

## The input contract

A pass is given, and only: `outline.json` (with `outline-counts.txt`, its
`fun`/`oddities` counts, so no shell command is needed), `architecture.md`,
the model to continue as `model/` when there is one, `audit-findings.txt`
(the auditor's own failing body) and `changes.txt` (what changed); the
references and the `rocq` skill are under `.refs/` and the skill directory.
Read the counts with the `read`/`grep` **tool**, never the shell.

**A whole-tree model is beyond one pass.** A `model-author` cannot hold the
1556 function descriptions of the whole `dqlite` tree and its input cap at
once: it will **stub** them. That is the crux the campaign hit
(`design/2026-12-17-2-fix.md` §5d). The scope, not the model, is the lever:
build the model for a sub-part of the tree, with `--fresh --dir <subtree>`
(scope the campaign to the architecture section it can hold), rather than
stub a function the pass cannot describe. When the outline is huge a
coordinator must say so **before** it spends authors on a model that cannot
fit.

## Working rules

- Write files with the file tools (Write, Edit), not through the shell. The
  shell is only for the commands your prompt lists: `rocq compile -Q
  model/theories <Root> model/theories/<File>.v`, `rocq compile -Q
  model/theories <Root> .tmp/<File>.v`, `rocq compile .tmp/<File>.v`, `rocq
  dep -Q model/theories <Root> -sort …`, `rocqchk -silent -o -Q
  model/theories <Root> …`, `rocq --version`, `rocq --help`. No other
  command is allowed, a pipe or a redirection included, and no `coqc`: the
  harness refuses most of them, and one that runs can be recorded as a
  breach, and then the session's product is discarded.
- A refusal concerns the one command that was refused. The commands of the
  list still run after it: a build or a check is never skipped because
  another command was refused.
- There is no proof server. A goal is seen with `Show.` in a scratch copy
  of the proof under `.tmp/`, ended with `Admitted.`; a library fact with
  `Search`, `Check`, `Print`, `About`, `Locate` in a scratch file.
- A file that prints axioms requires the model and holds its `Print
  Assumptions` lines. It is a scratch file, not part of the model: it goes
  to the stage's `.tmp/` (`.tmp/Check.v`) and is checked with `rocq compile
  -Q model/theories <Root> .tmp/Check.v`. The author keeps it out of
  `model/`, and the auditor writes nothing in `model/` but build products.
- No tool deletes a file. A file of `model/` that is no longer needed is
  emptied and required nowhere (and left in `_RocqProject`).
- The files the launcher wrote for the session (`.prompt.md`, `.refs/`,
  `.claude/`, `.opencode/`, `.mcp.json`, `opencode.json`, `.exit`) are
  read, never written: a write to one is recorded as a breach.
- The model needs no dependency: no package that is fetched, no library
  but the standard library.
- Stay inside the stage. Temporary files go to the stage's `.tmp/`. No
  directory outside the stage is exempt, the Rocq toolchain's included
  (`/opt/rocq`, `/usr`): a tool call that names a path there is recorded as
  a breach. A library declaration is looked up with `Search`, `Check` or
  `Print`.
- `model/` in the stage may hold the model of record or your own work in
  progress: continue it.
- **A continue is not a no-op.** Check the staged model against
  `outline.json`, `architecture.md` and this reference, and complete or
  correct every part that does not meet them (a stub or missing contract, an
  absent section module, an ungraded property). A model left byte-identical
  because there was no `changes.txt` is the defect the campaign hit
  (`design/2026-12-17-2-fix.md` §5e).
- **`changes.txt`**, when present (a model change), lists, as computed by
  the launcher, the outline keys whose entry differs from the outline of
  record and the architecture headings whose section differs, and nothing
  else. Update the model for those changes; keep the rest.
- **`audit-findings.txt`**, when present, is the body of a model auditor
  that reported `Auditor: FAIL` (the failing checks and declarations, in the
  auditor's own words). A continue must **address every finding it names**,
  not only `changes.txt`: a model left byte-identical because there was no
  `changes.txt` is the defect the campaign hit
  (`design/2026-12-17-2-fix.md` §5e).

## The auditor

The model auditor is a different session that sees the inputs, the staged
model as `model/` and, on an update, the model of record as `previous/`. It
re-runs, itself:

1. every file of `model/theories/`, compiled in the order of
   `_RocqProject`: green;
2. `Print Assumptions` on every `[thm]` of `README.md`: closed, or only the
   idealizations;
3. `rocqchk -silent -o` on every module: only the idealizations, and no
   other list than `<none>`;
4. the coverage counts: one contract per outline key (the count theorem
   matches the outline), one module per architecture section;
5. per idealization: one home line, and one non-vacuity theorem (a logical
   axiom: one of the four, by its full name); each code span names one
   declaration of the model, and an axiom is an idealization only by that
   declaration's full name (`Set Printing Fully Qualified.` before `Print
   Assumptions` prints full names; `Locate` lists what a span names).

Its body, `audit-body.md`, starts with exactly one of

```
Auditor: PASS
Auditor: FAIL
```

on the first line, then one finding per line (each oracle re-run, its
result, and every defect found).

## `AUDIT.md`

Written at promotion, never by Author B or the auditor: a `# ` heading line,
a blank line, the seven head lines printed by `bin/cc-lint.sh --audit`

```
outline-sha256: <64 hex digits>
architecture-sha256: <64 hex digits>
model-sha256: <64 hex digits>
actors: <model author id> <model auditor id>
barrier: HELD | NOT-HELD | UNVERIFIED
prompts: TEMPLATE | DIVERGED
sandbox: yes | no
records: clean | R-USERFILES | R-STAGE | R-USERFILES R-STAGE
changed-modules: <paths of .v files> | - | ALL
```

a blank line, then the auditor's body, unchanged. The linter recomputes the
head; any difference is a mismatch and the record is held or repaired.
