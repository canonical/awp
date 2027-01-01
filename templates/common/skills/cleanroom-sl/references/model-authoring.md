# Authoring and auditing the model `PREFIX-formal/`

Author B writes the model from two inputs only: the outline (`outline.json`)
and the architectural intent (`architecture.md`). It never sees the code.

## Layout

A Lake project in pure Lean 4. No Mathlib, unless a human has decided
otherwise.

```
PREFIX-formal/
├── lakefile.toml        (or lakefile.lean; lakefile.toml only in the depth format)
├── lean-toolchain
├── .gitignore           holds .lake/
├── <Root>.lean          imports every module
├── <Root>/<Section>.lean   one module per architecture section
├── <Root>/Contracts/…   one Contract value per outline function
├── <Root>/Oddities.lean the oddities, collected and labelled
├── README.md            the module map and the grade of every property
├── IDEALIZATIONS.md     one home line per idealization
├── ABSTRACTIONS.tsv     depth format 2: the assumptions and the declared inputs
├── RELIES.tsv           depth format 2: what a contract session adds to the carriers
└── AUDIT.md             written at promotion, never by Author B
```

- **`lakefile.toml`** in the depth format has an exact shape (rule A4 of
  `bin/cc-model-check.sh`, checked before anything is built: anything else
  is a `FAIL C-D9 lakefile.toml: …` and costs a whole session). It holds
  the keys `name` and `defaultTargets` and `[[lean_lib]]` tables, **and
  nothing else**, and a `[[lean_lib]]` table holds `name` only. The exact
  text, for a model whose root is `Toy`:

  ```toml
  name = "toy"
  defaultTargets = ["Toy"]

  [[lean_lib]]
  name = "Cleanroom"

  [[lean_lib]]
  name = "Toy"
  ```

  So no `roots`, `globs`, `srcDir` or `moreLeanArgs` line in a
  `[[lean_lib]]` table, no `[leanOptions]` table, no `[[require]]` or other
  dependency, no `[[lean_exe]]`, no script. None is needed: with the file
  above, `lake -d model build <Root>.System.Session` builds a module under
  `<Root>/` by name. No library is named `Lean`, `Init`, `Std` or `Lake`,
  and `lean-toolchain` is the one line `leanprover/lean4:v<version>`.
- **One module per section** of the architecture: typed models of its data
  and state, and the invariants it states, proved where possible. In the
  depth format the system layer stands for the sections (*The two layers*):
  no other section module is asked.
- **Contracts.** A structure such as

  ```lean
  structure Contract where
    name : String
    pre  : Prop
    post : Prop
  ```

  (refined as the model needs), one value per key of `fun` in the outline,
  collected in a list, with a count theorem:

  ```lean
  theorem total_count : allContracts.length = N := rfl
  ```

  where `N` is the number of entries of `fun` in your `outline.json`.
- **Oddities.** Every oddity of the outline, as a labelled definition or
  comment, so that step 3 can decide which are defects.

## The two layers

A campaign of depth format 1 (`references/depth-format`, read at the skill
pin) whose architecture has identified lines (`- C<n> — …`) builds the
model in two layers, by two sessions of the model author
(`barrier.md`, *Actors*). A campaign whose architecture has none gets the
prelude and every contract with component `0`; a legacy campaign none of
this section. A model of the depth format is configured by `lakefile.toml`
only: a `lakefile.lean` is code Lake runs to read it, and fails C-D0 (and
the typed reader runs nothing of such a model).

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

**The prelude** `Cleanroom.lean` (Rocq: `theories/Cleanroom.v`, the module
`<Root>.Cleanroom`, first in `_RocqProject`) is staged from the skill pin.
**Never edit it**: its digest is checked (C-D0). It defines `System`
(`State`, `Action`, `init`, `step`), `Reachable`, `Invariant`,
`InductiveInv` with `invariant_of_inductive`, `Excludes P`, `Live S`,
`Steps S acts`, `Moves S acts`, `Results` and the six forms of a contract
(the eight forms in depth format 2: *Depth format 2* below):

| Form | Says of a call of the function | Carries | Counted |
|---|---|---|---|
| `establishes c "key" S res sat` | afterwards the abstract state satisfies `S.init` | `sat : Live S` | member |
| `refines c "key" S acts res moves narrows` | the state moves by zero or more steps whose actions satisfy `acts` | `moves : Moves S acts`, `narrows : ∃ a, ¬ acts a` | member |
| `writes c "key" S res sat` | the state moves by any steps of `S`: the function writes the state and preserves every invariant | `sat : Live S` | member, shown apart |
| `functional c "key" spec varies` | the result equals `spec` of the input | `varies : ∃ a b, spec a ≠ spec b` | — |
| `codes c "key" first rest` | the integer result is one of a non-empty list; nothing else | — | debt C-D8 |
| `opaque c "key"` | nothing but the name | — | debt C-D2 |

`c` is the numeral of the component's `C<n>` line and `"key"` a string
literal equal to the outline key. A contract is never `[thm]`: all six
forms (the eight forms in depth format 2) are `[def]`.

**The system layer** is the prelude, `PROPERTIES.tsv` and every source
file but the root file, `<Root>/Contracts/` and `<Root>/Oddities.lean`
(Rocq: `theories/Contracts/`, or the one file `theories/Contracts.v` in
its place, never both, and `theories/Oddities.v`):
the section modules and `<Root>/System/<Name>.lean`
(`theories/System/<Name>.v`), where every `System` value, every
specification function of the data model and every theorem of
`PROPERTIES.tsv` are declared. Its files import only the prelude and one
another. The **system session** (`prompts/model-systems.md`) writes it from
the architecture alone, with its grades in `PROPERTIES.tsv` (it writes no
`README.md`: the contract session does); the system auditor audits it; the
**contract session** never changes it. A system layer that is not the one
a system session laid (its `systems-sha256:`) fails C-D0, is given to no
system auditor, and no contract session continues on it: a system session
lays it again. In depth format 2 `ABSTRACTIONS.tsv` and `IDEALIZATIONS.md`
are part of the system layer too.

**The contract layer** is the rest: one top-level declaration per outline
key, of type `Cleanroom.Contract`, whose body is a direct application of
one of the six constructors to the numeral and the key; `allContracts` and
the count theorem; the oddities; the README, which grades the same names
the same way; in depth format 2, `RELIES.tsv`.

**Limits.** `Contract : Type 1`: a `functional` whose input or output type
holds a `System` or a `Contract` is rejected. A Lean model's root is never
named `Cleanroom`, and the lakefile has a second
`[[lean_lib]] name = "Cleanroom"`. In Rocq the prelude puts `init`,
`step`, `name`, `form`, `component`, `system`, `admits`, `opaque`,
`codes`, `writes` at the top of `<Root>.Cleanroom`: a model declaration of
the same short name shadows them (and a pattern variable named `S` is the
successor of `nat`); no section module is named `System`.

**`PROPERTIES.tsv`**, at the root of the model, tab-separated, one row per
`P<n>`:

```
property	component	kind	system	theorem	excludes	grade	reason
```

`property`: the id `P<n>`. `component`: the id `C<n>` its `P<n>` line
names, written `C1`, never the bare numeral `1` that a contract takes
(C-D1 fails, and the system audit does not count). `kind`: `invariant`,
`law`, `liveness`. `system`: the `System` value of an `invariant` row,
else `-`. `excludes`: a theorem of type `Cleanroom.Excludes
P` for the same `P`, or `-`. `grade`: `thm`, `def`, `assumed`. `reason`: `-`
for `thm`; otherwise `unproved: <the step that failed>`, `needs I<n>`, or
`liveness` (then `theorem` and `excludes` are `-` and `grade` is `def`).
`needs I<n>` names a home line `- I<n> — …` of the model's
`IDEALIZATIONS.md` (C-D1 fails otherwise); only such an `assumed` row is
not counted as debt. The theorem of an `assumed` row is checked and its
axioms printed as for `thm`: an axiom of the idealization is allowed.
An `invariant` theorem has type `Cleanroom.Invariant S P` for the system
of the row; a `thm` invariant row needs its `pair P<n> ok` line in the typed
file, and a `thm` law row its `law P<n>` line (C-D1). A property that is not proved is graded `def` with the step
that failed; it is never weakened.

**`depth-findings.txt`**, staged by the launcher on a continue, holds the
findings of `bin/cc-lint.sh --depth` on the work in progress: for a system
session the FAIL lines, with the `FAIL C-D9` lines of the typed file, when
there is one (the build, an axiom: fix them first), else the `DEBT C-D3`
lines and the `DEBT C-D4 … no-invariant` lines; for a contract session the
FAIL lines only (a Rocq model with `theories/X.v` beside a directory
`theories/X/`, which the build gate refuses, has its FAIL C-D0 line there). Rule ids,
`C<n>`, `P<n>` and the reasons the author wrote: never a line about a form
or a count of contracts.

**The system auditor** (`prompts/system-auditor.md`) writes, after its
first line, one line per row of grade `thm` or `assumed` and one per
system:

```
statement P<n> faithful|weaker|unrelated — <one sentence>
system <name> C<n> faithful|weaker|unrelated — <one sentence>
```

`<name>` is the system as the `system` column writes it, in full, and
`C<n>` the component of its rows. Any `weaker` or `unrelated` makes the
body `Auditor: FAIL`. The audit is a gate: no contract session starts, and
C-D0 fails, unless the body starts with `Auditor: PASS` and holds a
`faithful` line for every row of grade `thm` or `assumed` and for every
system of an `invariant` row (every line read after its leading blanks). A
missing line is a FAIL. An audit holds for the identified lines of the
architecture it read (`- C<n>`, `- X<n>`, `- P<n>` lines, and `- A<n>`
lines in depth format 2): a change of one of them, not of prose, asks for a
new system session and audit.

## Depth format 2

A campaign whose pin holds depth format 2 (`references/depth-format`; its
prelude defines the forms `relates` and `performs`, and its typed file
starts with `depth-typed 2`) keeps everything above and adds what follows.
A campaign of depth format 1 reads none of it: its pin keeps its own
prelude and texts.

**The eight forms.** The prelude adds two forms to the six, both `[def]`:

| Form | Says of a call of the function | Carries | Counted |
|---|---|---|---|
| `relates c "key" pre post binds` | for an input that satisfies `pre`, the output satisfies `post input output`; the input and output types are the model's own and may hold a state of a system | `binds : RelatesBinds pre post`: a result admitted for one input is refused for another input that has a result | — |
| `performs c "key" S acts pre rel sound narrows sat binds` | the call is a run of the actions `acts` of `S`, and from an input and a state that satisfy `pre` it ends in a state and a result that satisfy `rel input s s' ret`; the result type is a parameter | `sound`: under `pre`, from a reachable state, `rel` implies `Steps S acts s s'`; `narrows : ∃ a, ¬ acts a`; `sat`: `rel` holds from a reachable state; `binds : PerformsBinds S acts pre rel` | member |

`α` and `β`, the input and output types, are implicit arguments. `functional` stays: it is the `relates` whose result is a
function of the input. A result set that does not depend on the input is
`codes`: `relates` refuses it.

**The two call terms**, what step 3 transcribes: `RelatesCall pre post
input output` is `pre input → post input output`; `PerformsCall S acts pre
rel i s s' r` is `Steps S acts s s'` and, under `pre i s`, `rel i s s' r`.
The steps hold unconditionally, as in `RefinesCall`: `performs_preserves`
gives every invariant of `S` after a call from a reachable state, with no
hypothesis on `pre`.

**The floor** (C-D4) does not change: `no-members` reads `performs` as a
member form, and `no-functional` is met by a `functional` or a `relates`
contract.

**`Implies`, `Differs`, `Assumes`.** `Contract.In`, `.Out`, `.Pre`, `.Post` say what a contract takes,
gives, asks and promises, for `functional`, `relates` and `performs`; for
the other five forms the precondition is `False`: nothing follows from them
and nothing differs from them. `Cleanroom.Implies c Q`: every outcome contract `c`
admits satisfies `Q`, and `Q` refuses some outcome of an admitted input.
`Cleanroom.Differs c Q`: `c` admits an outcome that `Q` refuses. Both name the
contract declaration itself, and `Q` is written with its types (`fun (x :
α) (r : β) => …`). `Cleanroom.Assumes I`, for `I : E → Prop`: some value
satisfies `I` and some value does not.

**Closure.** One meaning of "names" and of "closure", the same in both
languages, used for two things only: the `rests` list of an abstraction and
the digest of a `RELIES.tsv` row.

- *A declaration of the model* is a constant or an inductive type (a
  structure or a record is one) declared in a file of the model other than
  the prelude. *It names* the declarations of the model that occur in its
  type; in its body too when it is a definition; in the types of its
  constructors when it is an inductive type. **The body of a theorem is
  never read**, nor the value of an opaque constant (a `theorem`, an `opaque`).
- *The closure* of a term is the least set that holds the declarations the
  term names and what each of them names: transitive, and it stops at the
  prelude and at the library. The closure of a system is that of its
  definition; of a statement, that of the type of its theorem; of a
  property `P<n>`, that of the statement of its theorem, with that of its
  system for an `invariant` row.
- *The reading* of a contract leaves its witnesses out: the arguments of
  its constructor that are no proof.
- **Computed, never listed by an author, and never read from printed
  text.** Lean: the typed reader's program walks `getUsedConstants` of the type, of
the value of a definition and of the constructor types of an inductive
type, through constructors, projections, recursors and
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
  a predicate `I<n> : E → Prop` that says no more than its line says,
  used as a guard of `init` or `step`; a theorem `Cleanroom.Assumes I<n>`; a
  theorem `Cleanroom.Moves S acts`, `acts` being exactly the actions the predicate
  guards (`Cleanroom.Live S` for a guard of `init`). One of source `model` has a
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
a file is `import` lines of the prelude and of files of the model, then
`namespace <Root>` … `end <Root>` (`namespace <Root>.<name>` opens it
too; a root file of `import` lines only is a file). A command starts a
line, in column 0, after a doc comment,
attributes and the modifiers `private`, `protected`, `noncomputable`, with
`def`, `theorem`, `abbrev`, `inductive`, `structure`, `class`, `instance`,
`axiom`, `opaque`, `example`, `namespace`, `section`, `end`, `open`,
`variable`, `universe`, `mutual`, `deriving` or `set_option`. An attribute
`@[…]` holds only `simp`, `reducible`, `inline`, `ext`. The word
`set_option`, anywhere in a file, is followed by `maxHeartbeats`,
`maxRecDepth`, `autoImplicit` or a `linter.` option. So a model holds no
`macro`, `syntax`, `notation`, `elab`, `initialize` or `#eval`, and no
declared name starts with `_root_.`. The list keeps honest what a person
reads in the pairs file and the `law` mark, which are text. `lean-toolchain`
names `leanprover/lean4:v4.35.0` (the toolchain of the Lean SDK) or
`leanprover/lean4:v4.37.1`, the toolchains the list was read from; another
fails C-D15 (`lean-toolchain:1`), and the sandbox installs no other.

**Carriers and `RELIES.tsv`.** The *member carriers* of an `invariant` row
are computed: every key whose typed form is a member of the row's system.
Nobody lists them. `RELIES.tsv`, at the root of the model, tab-separated,
part of the contract layer, holds what an author can add:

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
  `thm` or `assumed` that has no member carrier has at least one row (it
  may be `none`); the typed file holds `relies P<n> <key> implies|differs
  ok <12 hex>` for each such row. `ok` means that the theorem is declared
  in the contract layer, that it is an `Implies` (or a `Differs`) **of the
  contract of that key**, and that its axioms are allowed. Whether `Q` is
  the property's function is the model auditor's, and no test stands in
  for it. The digest is that of the type of the theorem, the reading of the
  contract and every definition the walk of their closures passes through,
  listed or not (a `where` or `let rec` helper, an anonymous `instance`, a
  matcher), each written by the reader's own printer: a new witness does
  not change it, a changed helper does whatever its shape, a notation does
  not, and a new toolchain may (the row then goes stale).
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
and a property disagree (`prompts/model-author.md`): it is written, never
ruled on by a session, and **repaired, never removed**. The promotion adds
a decision row `H9.<n>` per `differs` row, which no session of the campaign
decides: a person does, or the bench from outside the campaign with `By`
`agent-simulated` (`barrier.md`, *Promoting a model*).

**The system auditor, in depth format 2** (`prompts/system-auditor.md`),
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

**Limits, in depth format 2.** The predicate of `Implies` and `Differs`
is written with its types (`fun (x : α) (r : β) => …`), as in Rocq.

## Grades

`README.md` gives each property one grade:

| Grade | Meaning |
|---|---|
| `[thm]` | Lean proved it |
| `[def]` | Lean only states it (a definition the code may conform to) |
| `[assumed]` | an abstract field that step 3 will assume of the code |

A known limit of the linter, the same for a Rocq model: rule C-V6 asks
for a catalogue row for every name graded `[assumed]` that the model
declares, a structure field included, but rule C-V1 checks a row's
`theorem` cell against the declarations of its `module` file and does not
read structure fields. A row that names a field graded `[assumed]`
therefore fails C-V1 at step 3. That failure is the linter's, not the
model's: the grade stays what the model says.

Only a `[thm]` may later be recorded as proved of the C.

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

## Axioms

`#print axioms` on every `[thm]` may show only `propext`,
`Classical.choice`, `Quot.sound`, and the axioms named in
`IDEALIZATIONS.md`. No `sorry`, no `admit`, no other `axiom`.

## Working rules

- Write files with the file tools (Write, Edit), not through the shell. The
  shell is only for the commands your prompt lists: `lake -d model build`,
  `lake -d model build <Module>`, `lake -d model env lean
  .tmp/<File>.lean`, `lake -d model env lean model/<File>.lean`, `lean
  <File>.lean`. No other command is allowed, a pipe or a redirection
  included: the harness refuses most of them, and one that runs can be
  recorded as a breach, and then the session's product is discarded.
- A refusal concerns the one command that was refused. The commands of the
  list still run after it: a build or a check is never skipped because
  another command was refused.
- The `lean-lsp` tools work only on files of the Lean project under
  `model/` (`previous/` for the auditor). For a file of `.tmp/` they answer
  that no Lean project holds it, and `lean_run_code` can answer "No valid
  Lean project path found". A scratch file is checked with `lake -d model
  env lean .tmp/Check.lean`.
- A file that prints axioms holds `import` lines and its `#print axioms`
  lines. It is a scratch file, not part of the model: it goes to the
  stage's `.tmp/` (`.tmp/Check.lean`) and is checked with `lake -d model
  env lean .tmp/Check.lean`. The author keeps it out of `model/`, and the
  auditor writes nothing in `model/`.
- No tool deletes a file. A file of `model/` that is no longer needed is
  emptied and imported nowhere.
- The files the launcher wrote for the session (`.prompt.md`, `.refs/`,
  `.claude/`, `.opencode/`, `.mcp.json`, `opencode.json`, `.exit`) are
  read, never written: a write to one is recorded as a breach.
- The model needs no dependency: no `lake update`, no package that is
  fetched.
- Stay inside the stage. Temporary files go to the stage's `.tmp/`. No
  directory outside the stage is exempt, the Lean toolchain's included
  (`~/.elan`, `/usr`): a tool call that names a path there is recorded as a
  breach. A library declaration is looked up with `#check` or `#print`.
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

1. `lake -d model build`: green, and no `sorry`;
2. `#print axioms` on every `[thm]` of `README.md`: only the allowed axioms;
3. the coverage counts: one contract per outline key (the count theorem
   matches the outline), one module per architecture section;
4. per idealization: one home line, and one non-vacuity theorem.

Its body, `audit-body.md`, starts with exactly one of

```
Auditor: PASS
Auditor: FAIL
```

on the first line, then one finding per line (each oracle re-run, its
result, and every defect found).

In a model of the depth format the model auditor also checks that the
system layer is the one the system auditor read, and, for a sample of ten
contracts per form, reports a `functional` whose specification does not
follow from its outline entry and a member whose action set does not. It
does not judge the statements again: the system auditor did (*The two
layers*).

**The model auditor, in depth format 2** (`prompts/model-auditor.md`).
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
changed-modules: <paths of .lean files> | - | ALL
```

a blank line, then the auditor's body, unchanged. The linter recomputes the
head; any difference is a mismatch and the record is held or repaired.
