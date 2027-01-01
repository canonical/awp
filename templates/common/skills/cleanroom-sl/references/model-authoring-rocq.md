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
├── ABSTRACTIONS.tsv        depth format 2: the assumptions and the declared inputs
├── RELIES.tsv              depth format 2: what a contract session adds to the carriers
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
  `.csdp.cache`, in the directory of the compile — and none is staged,
  copied out or counted in a digest, so an allowed compile that writes one is
  not a stage change (`bin/cc-model-check.sh` and `stage_changes()` treat it like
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
(`Cleanroom.Invariant S P` is `Invariant S P`). A Rocq model meets the
same rules as a Lean one: C-D1 (a `thm` row needs its `pair` or `law`
line in the typed file), C-D2 and C-D8 (the debt of `opaque` and `codes`),
C-D3 (an unproved property), C-D4 (the floor) and C-D9 (the typed reader),
and the two lines the system auditor writes after its first line:

```
statement P<n> faithful|weaker|unrelated — <one sentence>
system <name> C<n> faithful|weaker|unrelated — <one sentence>
```

Write every contract as a `Definition`: an `Example`, a `Let` or any other constant of type
`Contract` is not read by the lexer, and the typed reader fails on it.
In depth format 2 the eight forms, the files `ABSTRACTIONS.tsv` and
`RELIES.tsv`, the closure, the rules C-D10 to C-D15 and the lines of the two
auditors are stated in *Depth format 2* below, with their Rocq names; the
system layer then also holds `ABSTRACTIONS.tsv` and `IDEALIZATIONS.md`, and
the contract layer `RELIES.tsv`.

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

## Depth format 2

A campaign whose pin holds depth format 2 (`references/depth-format`; its
prelude defines the forms `relates` and `performs`, and its typed file
starts with `depth-typed 2`) keeps everything above and adds what follows.
A campaign of depth format 1 reads none of it: its pin keeps its own
prelude and texts.

**The eight forms.** The prelude adds two forms to the six, both `[def]`:

| Form | Says of a call of the function | Carries | Counted |
|---|---|---|---|
| `relates c "key" A B pre post binds` | for an input that satisfies `pre`, the output satisfies `post input output`; the input and output types are the model's own and may hold a state of a system | `binds : RelatesBinds pre post`: a result admitted for one input is refused for another input that has a result | — |
| `performs c "key" S A B acts pre rel sound narrows sat binds` | the call is a run of the actions `acts` of `S`, and from an input and a state that satisfy `pre` it ends in a state and a result that satisfy `rel input s s' ret`; the result type is a parameter | `sound`: under `pre`, from a reachable state, `rel` implies `Steps S acts s s'`; `narrows : exists a, ~ acts a`; `sat`: `rel` holds from a reachable state; `binds : PerformsBinds S acts pre rel` | member |

`A` and `B`, the input and output types, are explicit arguments. `functional` stays: it is the `relates` whose result is a
function of the input. A result set that does not depend on the input is
`codes`: `relates` refuses it.

**The two call terms**, what step 3 transcribes: `RelatesCall pre post
input output` is `pre input -> post input output`; `PerformsCall S acts pre
rel i s s' r` is `Steps S acts s s'` and, under `pre i s`, `rel i s s' r`.
The steps hold unconditionally, as in `RefinesCall`: `performs_preserves`
gives every invariant of `S` after a call from a reachable state, with no
hypothesis on `pre`.

**The floor** (C-D4) does not change: `no-members` reads `performs` as a
member form, and `no-functional` is met by a `functional` or a `relates`
contract.

**`Implies`, `Differs`, `Assumes`.** `contract_in`, `contract_out`, `contract_pre`, `contract_post` say what a contract takes,
gives, asks and promises, for `functional`, `relates` and `performs`; for
the other five forms the precondition is `False`: nothing follows from them
and nothing differs from them. `Implies c Q`: every outcome contract `c`
admits satisfies `Q`, and `Q` refuses some outcome of an admitted input.
`Differs c Q`: `c` admits an outcome that `Q` refuses. Both name the
contract declaration itself, and `Q` is written with its types (`fun (x :
A) (r : B) => …`). `Assumes I`, for `I : E -> Prop`: some value
satisfies `I` and some value does not.

**Closure.** One meaning of "names" and of "closure", the same in both
languages, used for two things only: the `rests` list of an abstraction and
the digest of a `RELIES.tsv` row.

- *A declaration of the model* is a constant or an inductive type (a
  structure or a record is one) declared in a file of the model other than
  the prelude. *It names* the declarations of the model that occur in its
  type; in its body too when it is a definition; in the types of its
  constructors when it is an inductive type. **The body of a theorem is
  never read**, nor the value of an opaque constant (a proof ended by `Qed`).
- *The closure* of a term is the least set that holds the declarations the
  term names and what each of them names: transitive, and it stops at the
  prelude and at the library. The closure of a system is that of its
  definition; of a statement, that of the type of its theorem; of a
  property `P<n>`, that of the statement of its theorem, with that of its
  system for an `invariant` row.
- *The reading* of a contract leaves its witnesses out: the arguments of
  its constructor that are no proof.
- **Computed, never listed by an author, and never read from printed
  text.** Rocq: the Ltac2 program of the typed reader walks the type of a constant,
the body of a constant that unfolds (a `Qed` proof does not, and the
`Opaque` command hides nothing from it) and the constructor types of an
inductive type, through constructors, projections, recursors and
  matchers, and lists only the names the lexer reads as a declaration of a
  source file of the model: a name the elaborator makes changes with a
  toolchain.

**`ABSTRACTIONS.tsv`**, at the root of the model, tab-separated, written
by the system session: part of the system layer and of `systems-sha256`.
No column says which properties rest on a row: that is computed.

```
kind	id	component	source	object	witness	moves	stands-for
```

| Cell | `assumption` | `input` |
|---|---|---|
| `id`; `source` | `I<n>`; `A<m>` or `model` | `-`; `A<m>` (the mechanism is outside the system, by that line) or `model` |
| `object` | the predicate, in full | the action constructor, or the state field, in full |
| `witness`; `moves` | the `Assumes` theorem, or `axiom`; the `Moves` (or `Live`) theorem, `-` with `axiom` | `-`; `-` |
| `stands-for` | `-` | `<parameter>: <one sentence>` |

- **An assumption** constrains the environment: for each `A<m>` line, and
  for each condition on the environment the system session needs and no
  `A<m>` states (source `model`), an input of the system of some type `E`;
  a predicate `I<n> : E -> Prop` that says no more than its line says,
  used as a guard of `init` or `step`; a theorem `Assumes I<n>`; a
  theorem `Moves S acts`, `acts` being exactly the actions the predicate
  guards (`Live S` for a guard of `init`). One of source `model` has a
  home line in `IDEALIZATIONS.md`; one of source `A<m>` has none: its
  sentence is the `A<m>` line, approved with the architecture. An axiom
  named in `IDEALIZATIONS.md` stays admitted for an abstract primitive: its
  row has `axiom` as witness, a home line, and its properties are graded
  `assumed`.
- **An input** constrains nothing: a parameter of an action, or a field
  that `init` or `step` leaves free, that stands for the outcome of a
  mechanism the model does not hold (a check passed, an allocation
  succeeded). One row, with one sentence "stands for …". A plain input (who
  asks, what is asked) has no row.

The typed reader prints `abstraction I<n> ok rests P<a> P<b> …` (or `rests
-`): the properties whose closure holds the predicate, and, for a witness
`axiom`, those whose theorem lists the axiom among its axioms. An `input`
row rests on every property of the system of its object.

- **C-D12** (FAIL): the header; every `A<m>` of the architecture is the
  source of at least one row; one home line per `assumption` row of source
  `model` or of witness `axiom`, and no other; every object is declared in
  the system layer; the typed file holds `abstraction I<n> ok …` for every
  `assumption` row (the witness is an `Assumes` of the row's own predicate;
  the `moves` theorem is a `Moves` or a `Live` of a system whose closure
  holds the predicate; their axioms are allowed; for `axiom`, the gate's
  confirmation of the axiom); an `input` row names a constructor that takes
  arguments, or a field.
- **C-D13** (debt): per component, the count of `input` rows of source
  `model` (`DEBT C-D13 C<n> abstracted <n>`).

**What a file of the model holds** (C-D15, FAIL, read by the lexer; with
`--systems`, over the files of the system layer only). A positive list:
a file is `From Stdlib Require Import …` and `From <Root> Require Import …`
sentences, then declarations. Outside a proof a sentence starts, after its
attributes, with `Definition`, `Fixpoint`, `Inductive`, `Record`,
`Theorem`, `Lemma`, `Example`, `Class`, `Instance`, `Axiom`, `Parameter`,
`Section`, `End`, `Module` (a plain `Module <name>.`: no type, no functor
argument), `Variable`, `Context`, `Open Scope`, `Import`, `Arguments`,
`Proof`, `Qed`, `Defined`, `Set` or `Unset`; inside a proof, after bullets
and braces, with a lowercase word or a goal selector. `#[…]` and the
legacy prefixes hold only `local`, `global`, `export`. `Set` and `Unset`
are followed by `Implicit Arguments`, `Strict Implicit`, `Contextual
Implicit` or `Maximal Implicit Insertion`. So a model holds no `Notation`,
`Ltac`, `Ltac2`, `Tactic Notation`, `Hint`, `Coercion`, `Canonical`,
`Declare`, `Register`, `Extraction`, `Opaque`, `Module Type` or functor:
the sentences of *Layout* that a format-1 model may hold and this list
leaves out (`Module Type`, `Module M <: S.`, `Fact`, `Remark`, …) are
refused in depth format 2. The list keeps honest what a person reads in the
pairs file and the `law` mark, which are text. (The toolchain pin of the
Lean twin does not apply: a Rocq model is read with the Rocq of the SDK.)

**Carriers and `RELIES.tsv`.** The *member carriers* of an `invariant` row
are computed: every key whose typed form is a member of the row's system.
Nobody lists them. `RELIES.tsv`, at the root of the model, tab-separated,
part of the contract layer, holds what an author can add:

```
property	key	relation	theorem	note
```

| `relation` | Meaning | `theorem` |
|---|---|---|
| `implies` | every outcome the key's contract admits satisfies the property's function or predicate | of type `Implies <the key's contract> Q` |
| `differs` | the contract admits an outcome that function or predicate refuses | of type `Differs <the key's contract> Q` |
| `unlinked` | a carrier with no statement; the reason is in `note` | `-` |
| `none` | no key of the outline carries the property (`key` is `-`) | `-` |

- **C-D14** (FAIL), form only: the header; each `property` is a row of
  `PROPERTIES.tsv`; each `key` an outline key; a `safety` property of grade
  `thm` or `assumed` that has no member carrier has at least one row (it
  may be `none`); the typed file holds `relies P<n> <key> implies|differs
  ok <12 hex>` for each such row. `ok` means that the theorem is declared
  in the contract layer, that it is an `Implies` (or a `Differs`) **of the
  contract of that key**, and that its axioms are allowed. Whether `Q` is
  the property's function is the model auditor's, and no test stands in
  for it. The digest is that of the type of the theorem, the reading of the
  contract and every definition the walk of their closures passes through,
  listed or not (a `let`, a `fix`, a `Local Definition`, a `Program`
  definition, a scheme), each written by the reader's own printer: a new
  witness does not change it, a changed helper does whatever its shape, a
  notation does not, and a new toolchain may (the row then goes stale).
- **C-D10** (debt), per `safety` `P<n>` of grade `thm` or `assumed`:
  `no-carrier` (no member carrier, and no row or only `none`);
  `no-relation` (carriers, but no `performs` member and no `implies` or
  `differs` row that the model auditor's line calls `follows`: without an
  audit body for this model, none counts); `empty-carrier <key>` (an
  `unlinked` row, or a row or a `performs` member judged `empty`).
- **C-D11** (INFO, never debt, never a FAIL): one line per `differs` row;
  with `--previous`, one line `INFO C-D11 P<n> <key> gone` per `differs`
  row of the previous model that the new one lacks. The ratchet C-D6
  excepts a key that has a `differs` row.

A `differs` row is how the contract session reports that an outline entry
and a property disagree (`prompts/model-author-rocq.md`): it is written, never
ruled on by a session, and **repaired, never removed**. The promotion adds
a decision row `H9.<n>` per `differs` row, which no session of the campaign
decides: a person does, or the bench from outside the campaign with `By`
`agent-simulated` (`barrier.md`, *Promoting a model*).

**The system auditor, in depth format 2** (`prompts/system-auditor-rocq.md`),
also writes four judgements:

```
nature P<n> independent|definitional|input-keyed — <one sentence>
input <system> <constructor or field> plain|declared|undeclared — <one sentence>
assumption I<n> faithful|stronger|unrelated — <one sentence>
data <type> faithful|collapsed — <one sentence>
```

| Line | Values | Fails the body? |
|---|---|---|
| `nature`, one per row of grade `thm` or `assumed` | `definitional`: the statement follows by unfolding one definition or reading one hypothesis. `input-keyed`: it holds because a function has a branch on a free input that decides the case. `independent` otherwise | never |
| `input` | `declared`: every parameter that stands for the outcome of a mechanism the intent describes has a row of `ABSTRACTIONS.tsv`. `undeclared`: one has none. `plain`: none stands for a mechanism | `undeclared`; and a row of source `A<m>` whose mechanism that line does not put outside the system |
| `assumption`, one per `assumption` row: the predicate beside its `A<m>` or home line, the place it guards and its `moves` theorem | `faithful`: it says what the line says, or less, and constrains the step it guards. `stronger`: it excludes a behaviour the line allows. `unrelated`: it is about something else, or constrains no step | `stronger`, `unrelated` |
| `data`, for a type the intent describes with parts the type does not have | `collapsed` | never |

The gate (C-D0) asks, beside the `faithful` lines, one `nature` line per
row of grade `thm` or `assumed`, one `assumption` line per `assumption`
row, and one `input` line per action constructor that takes arguments, of
every system of an `invariant` row. That list is computed: the typed reader
prints `action <system> <constructor> <arity>` for an `Action` that is an
inductive type of the model, and `action <system> - -` otherwise (one
`input <system> -` line is then asked). An audit also holds for the `A<n>`
lines it read: a change of one is a rebuild, like a change of a `C<n>`,
`X<n>`, `P<n>` or `state` line.

**What the rules guarantee in depth format 2, and what they do not.** No
rule says that a relation describes its function, that the rows of
`RELIES.tsv` name every function a property rests on, that the `Q` of a row
is the property's own function, that an input is plain, or that a guard
binds a step: the witnesses refuse degenerate cases only, and the lines of
the two auditors are judgements. Three things ask for no `input` line: a
field of the state that `step` or `init` leaves free; an `Action` that is
not an inductive type of the model (one line for the whole type); an
argument fixed when the system is built by applying a function to a
constant. A guard that applies its predicate to a constant, and a `moves`
theorem whose action set holds an action the predicate does not guard, pass
every probe and bind nothing: the judge is the `assumption` line. A
`relates` over an input type the entry does not name passes every probe:
the judge is the sample of the model auditor, and the report shows the
input types. A `differs` row is a proved fact about two definitions of the
model, not a verdict on the code; it frees its key from the ratchet C-D6,
and a row against a property no SFR cites costs no cap: the judge is the
auditor's `overstated`.

**Limits, in depth format 2.** Every name the prelude adds
(`RelatesBinds`, `PerformsBinds`, `relates`, `performs`, `F_relates`,
`F_performs`, `RelatesCall`, `PerformsCall`, `performs_preserves`,
`contract_in`, `contract_out`, `contract_pre`, `contract_post`, `Implies`,
`Differs`, `Assumes`) is at the top of `<Root>.Cleanroom`: a model that
defines one of them shadows it, and the lexer then fails closed. The
predicate of `Implies` and `Differs` is written with its types (`fun (x :
A) (r : B) => …`).

## Grades

`README.md` gives each property one grade:

| Grade | Meaning |
|---|---|
| `[thm]` | Rocq proved it: a `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property` closed by `Qed` |
| `[def]` | Rocq only states it (a `Definition`, `Fixpoint`, `Inductive`, `Record`, … the code may conform to) |
| `[assumed]` | an abstract field that step 3 will assume of the code: a field of a `Record` or `Class` (preferred), a `Variable`, `Hypothesis` or `Context` of a `Section`, or a top-level `Parameter` named in `IDEALIZATIONS.md` |

**The tag and the name share one block.** The linter grades a name only when
its tag and the name are in the same block; a Markdown **heading** flushes
its block. In a table each cell is a block, except that a cell holding only
a tag grades the nearest cell before it that holds a name. So write the name
and its grade together, for example a table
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

In depth format 2 the README ends with the heading `## Notes for step 3`
and a free list (the prompt of the contract session says what goes there).
No grade tag is read under that heading: C-V6 stops reading at it, so a
name graded there is not graded.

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

**In depth format 2** an idealization is one of two kinds, each a row of
`ABSTRACTIONS.tsv` (*Depth format 2*): an assumption of source `model` (a
predicate on an input of a system, used as a guard), or an axiom admitted
for an abstract primitive (witness `axiom`; the properties that use it are
graded `assumed`). An assumption of source `A<m>` has no home line: its
sentence is the `A<m>` line of the architecture, approved with it. The home
line keeps its format and its binding to `H3.<n>`. `IDEALIZATIONS.md` is
then part of the system layer (`systems-sha256`): a contract session can
neither reword a home line after the system audit nor add one. A contract
session that would need a new abstract primitive writes the weaker form and
one line in its notes for step 3.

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

**The model auditor, in depth format 2** (`prompts/model-auditor-rocq.md`).
The second of its checks becomes:

- **every row** of `RELIES.tsv` with a key, **and every `performs`
  contract**: the contract beside its outline entry, and the theorem beside
  its row. One line each; `-` stands for the property of a `performs`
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
  per component that has no system;
- for each `safety` property, **every outline entry** is read, and at most
  five per property are reported: a key whose entry describes the
  property's decision, check or state change and that is neither a member
  carrier nor a row, as `carrier-missing P<n> <key>`; and a member carrier
  whose entry gives the result and the state change while its form says
  neither (`refines … unbounded`, `writes`), as a `carrier P<n> <key> hides
  — row` line. Writing less is then no way out of a FAIL body;
- **Observations**, which never fail the body: each theorem of the
  contract layer graded `[thm]` that holds by unfolding a definition.

An `overstated` or `hides` line, a sampled contract that does not follow,
or a `carrier-missing` line makes the body `Auditor: FAIL`. The promotion
(`bin/cc-lint.sh --audit`) refuses a format-2 body without one `carrier`
line per row of `RELIES.tsv` that has a key and per `performs` key of the
typed file; the lines may come from several bodies of the same model
digest, one per component, and the gate takes their union (a FAIL in one
is a FAIL). It also refuses one when an earlier body of the same campaign
holds a `carrier` line for a `differs` row and the model has neither that
row nor a `carrier` or `carrier-missing` line for that key.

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
