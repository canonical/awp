# The model in Lean

What `model-acsl-sl` and `model-acsl-monitoring` read differently when
`model_language` of `config/auto-wp.json` is `lean`, or absent: the model of
a project generated before the option is a Lean model.

## Names and modules

- The `theorem` cell of a catalogue row is the qualified Lean name of the
  symbol, for example `Toy.accept_sound`; the `module` cell is the `.lean`
  file that declares it, relative to `PREFIX-formal/`.
- Rule C-V1 reads a declaration as a line where `theorem`, `lemma`, `def`,
  `abbrev`, `structure`, `inductive`, `instance`, `axiom` or `opaque`,
  possibly after modifiers and attributes, is followed by the last component
  of the name, outside a Lean comment (`--` to the end of the line, nested
  `/- … -/`).
- The build products under `.lake/` are not part of the model.

## The model side of each kind

| Kind | Lean side |
|---|---|
| K1 | a `def` and a theorem about it |
| K2 | a `structure` state, a step function, an inductive `reachable`, invariants proved by induction on it |
| K3 | an abstract field of a structure, or an `opaque` constant named in `IDEALIZATIONS.md` |
| K4 | a theorem that concludes a rejection or an unchanged state |
| K5 | a constant and a theorem proved by `rfl` or `decide` |
| K6 | a theorem about the model alone (the count, a non-vacuity instance) |

The worked fragments of `obligation-kinds.md` state the model in Lean.

In a model of the depth format the K2 state machine is a `System` value of
the prelude `Cleanroom` and its invariant a theorem of type
`Invariant S P` named by an `invariant` row of `PROPERTIES.tsv`; the
members of `S` are the contracts the depth report lists in its `members`
lines. The meaning a member's ACSL transcribes is the term of the prelude
(`InitCall`, `RefinesCall`, `WritesCall`, `FunctionalCall`, `CodesCall`), read
with `#print` in a scratch file. With several instances of the state in
the C, the ghost state is per object and the link and frame predicates
quantify over the tracked instances. A theorem of `PROPERTIES.tsv` is never
K6.

In a model of depth format 2 the call terms also hold `RelatesCall` (a
`relates` contract) and `PerformsCall` (a `performs` member: the ghost run
always, and the relation under `pre`), read with `#print` in a scratch file
like the five; the relation of a `performs` is proved under the link and
the invariants of its system. `Implies`, `Differs`, `Assumes` and `Moves`
theorems are out of plane (K6), as `obligation-kinds.md` says.

## Axiom-clean

A cited theorem is axiom-clean when `#print axioms` on it shows only
`propext`, `Classical.choice`, `Quot.sound` and the axioms named in
`IDEALIZATIONS.md`. A `sorry` shows as `sorryAx` and is never clean. The
model oracle of `toe.json` (`oracles.model`) is `lake build` in the model's
directory; the auditor re-runs it and `#print axioms` on the cited theorem
(the `lean` skill's `lean_verify`, or a scratch file).

## Reading the statement

- `Nat` subtraction truncates at zero; ACSL's `integer` does not. `/` and
  `%` on `Int` are Euclidean (`Int.ediv`, `Int.emod`: for a positive divisor
  they round toward minus infinity); C and ACSL truncate toward zero
  (`Int.tdiv`, `Int.tmod`).
- `UInt8` to `UInt64` wrap; the ACSL mirror states the range or the modulo
  explicitly.
- A `Bool` (`decide`, `&&`, `==`) and a `Prop` (`∧`, `=`) transcribe
  differently: a theorem about `f x = true` is a statement about a boolean.
- Implicit arguments and coercions (`↑`) hide terms: read the statement as
  `#check` prints it.
