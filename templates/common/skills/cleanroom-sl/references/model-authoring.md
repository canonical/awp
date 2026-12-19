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
└── AUDIT.md             written at promotion, never by Author B
```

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
`Steps S acts`, `Moves S acts`, `Results` and the six forms of a contract:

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
forms are `[def]`.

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
lays it again.

**The contract layer** is the rest: one top-level declaration per outline
key, of type `Cleanroom.Contract`, whose body is a direct application of
one of the six constructors to the numeral and the key; `allContracts` and
the count theorem; the oddities; the README, which grades the same names
the same way.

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

`kind`: `invariant`, `law`, `liveness`. `system`: the `System` value of an
`invariant` row, else `-`. `excludes`: a theorem of type `Cleanroom.Excludes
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
architecture it read (`- C<n>`, `- X<n>`, `- P<n>` lines): a change of one
of them, not of prose, asks for a new system session and audit.

## Grades

`README.md` gives each property one grade:

| Grade | Meaning |
|---|---|
| `[thm]` | Lean proved it |
| `[def]` | Lean only states it (a definition the code may conform to) |
| `[assumed]` | an abstract field that step 3 will assume of the code |

Only a `[thm]` may later be recorded as proved of the C.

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
