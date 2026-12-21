# The model in Rocq

What `model-acsl-sl` and `model-acsl-monitoring` read differently when
`model_language` of `config/auto-wp.json` is `rocq`: a model written in Rocq
9.2 with its standard library only (`design/proove-with-rocq.md`).

## Names and modules

- The model is a Rocq development: `_RocqProject` (`-Q theories <Root>`,
  then the `.v` files in dependency order) and the files under `theories/`.
  `theories/A/B.v` is the module `<Root>.A.B`; a declaration `x` of it is
  `<Root>.A.B.x`, and `<Root>.A.B.M.x` inside an inner `Module M`. A
  `Section` adds nothing to a name.
- The `theorem` cell of a catalogue row is that qualified name, for example
  `ToyModel.Checksum.accept_sound`; the `module` cell is the file,
  `theories/Checksum.v`. Rule C-V1 checks that the file declares the last
  component of the name and that the name starts with the module's name.
- A declaration is a sentence that starts a line with one of these keywords,
  after optional attributes (`#[…]`) and the prefixes `Local`, `Global`,
  `Polymorphic`, `Monomorphic`, `Program`, outside a `(* *)` comment (a
  comment nests, and a string inside it is read as a string):

  | Grade | Keywords |
  |---|---|
  | `[thm]` | `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition`, `Property`, closed by `Qed` |
  | `[def]` | `Definition`, `Fixpoint`, `CoFixpoint`, `Function`, `Inductive`, `CoInductive`, `Variant`, `Record`, `Structure`, `Class`, `Instance`, `Example` |
  | `[assumed]` | a field of a `Record` or `Class` (preferred); a `Variable`, `Hypothesis` or `Context` of a `Section`; a top-level `Parameter` or `Axiom` named in `IDEALIZATIONS.md` |

- `X.vo`, `X.glob` and `.X.aux` beside `X.v` are build products of
  `rocq compile`: in no digest, never staged, never committed.

In a model of the depth format the K2 state machine is a `System` value of
the prelude `Cleanroom` and its invariant a theorem of type
`Invariant S P` named by an `invariant` row of `PROPERTIES.tsv`; the
members of `S` are the contracts the depth report lists in its `members`
lines. The meaning a member's ACSL transcribes is the term of the prelude
(`InitCall`, `RefinesCall`, `WritesCall`, `FunctionalCall`, `CodesCall`), read
with `Print` in a scratch file. With several instances of the state in
the C, the ghost state is per object and the link and frame predicates
quantify over the tracked instances. A theorem of `PROPERTIES.tsv` is never
K6.

In a model of depth format 2 the call terms also hold `RelatesCall` (a
`relates` contract) and `PerformsCall` (a `performs` member: the ghost run
always, and the relation under `pre`), read with `Print` in a scratch file
like the five; the relation of a `performs` is proved under the link and
the invariants of its system. `Implies`, `Differs`, `Assumes` and `Moves`
theorems are out of plane (K6), as `obligation-kinds.md` says.

## Axiom-clean

A cited theorem is axiom-clean when `bin/cc-model-check.sh PREFIX-formal`
passes: `Print Assumptions` on it prints `Closed under the global context`,
or an `Axioms:` list whose every name is an idealization of
`IDEALIZATIONS.md` (a `Parameter` or `Axiom` of the model, or one of the four
logical axioms of the standard library, each with its own decision
`H3.<n>`), and `rocqchk` agrees. There is no axiom allowed by default: an
`Admitted` lemma is an axiom, and a `[thm]` closed by anything but `Qed` is
not a theorem. The model oracle of `toe.json` (`oracles.model`) is
`{"id": "check", "cmd": "bin/cc-model-check.sh PREFIX-formal"}`.

## The model side of each kind

The kinds and their ACSL side are those of `obligation-kinds.md`; the
comment of a transcribed clause is `/* model: <qualified name> */` with the
Rocq name, for example `/* model: ToyModel.Checksum.accept_sound */`.

| Kind | Rocq side |
|---|---|
| K1 | a `Definition` or `Fixpoint`, and a theorem about it |
| K2 | a `Record` state, a step function, an inductive `reachable`, invariants proved by induction on it |
| K3 | a record field, a section variable, or a `Parameter` named in `IDEALIZATIONS.md` |
| K4 | a theorem that concludes a rejection or an unchanged state |
| K5 | a constant and a theorem proved by `reflexivity` |
| K6 | a theorem about the model alone (the count, a non-vacuity instance) |

## Worked fragments, on the toy

The model is the Rocq twin of the skeleton
(`cc7-sl/references/skeleton/rocq/toy-analysis-formal/`), root `ToyModel`,
module `Checksum`. The ACSL side of each is the one of `obligation-kinds.md`,
with the Rocq name in its comment.

- **K1.** `Definition crcSpec (bs : list N) : N := crcOracle bs.` and a
  theorem about it; the ACSL `axiomatic` mirrors `crcSpec` as a logic
  function and the C is proved to return it:
  `/* model: ToyModel.Checksum.crcSpec */`.
- **K2.** `Record Session := { opened : nat }.`, `Definition step (s :
  Session) : option Session := if opened s =? 0 then Some {| opened := 1 |}
  else None.`, `Inductive reachable : Session -> Prop := | r0 : reachable
  {| opened := 0 |} | rs s s' : reachable s -> step s = Some s' ->
  reachable s'.` and `Theorem no_second_open s : reachable s -> opened s <= 1.`
  proved by induction on `reachable`. The ghost mirror of the ACSL steps
  where the C changes the real state, as for Lean.
- **K3.** `Parameter crcOracle : list N -> N.`, named in the home line of
  I1: an opaque stub contract with a frame, its assumed clause a row of
  `tcb.tsv`, the catalogue row `ASSUMED`.
- **K4.** `Theorem reject_long bs w : 64 < length bs -> accept bs w =
  false.` The ACSL states the rejection and `assigns \nothing`.
- **K5.** `Definition maxFrame : nat := 64.` and `Theorem max_frame :
  maxFrame = 64. Proof. reflexivity. Qed.`; the lemma is proved under the
  recorded production flags.
- **K6.** `Theorem total_count : length allContracts = 3. Proof.
  reflexivity. Qed.` or `crcOracle_inhabited`: `OUT-OF-PLANE`, a document
  as evidence.

## Reading the statement (Gate Φ)

What a transcriber and the fidelity auditor watch in a Rocq statement:

- **Number types.** ACSL's `integer` is unbounded. On `nat` and `N`,
  subtraction truncates at zero (`3 - 5 = 0`); on `Z` it does not. A model
  over `nat` that subtracts needs its hypothesis (`off <= size`) in the
  ACSL too.
- **Division and remainder.** C and ACSL truncate toward zero. `Z.div` and
  `Z.modulo` (`/` and `mod` in `%Z`) round toward minus infinity; the
  truncating pair is `Z.quot` and `Z.rem`, and WP itself maps C's `%` to
  `Z.rem` (`frama-c/references/coq-escalation.md`). `N.div` and `Nat.div`
  agree with C on non-negative values; division by zero is `0` in Rocq and
  undefined in C.
- **Scopes.** `%Z`, `%N` and `%nat` change the meaning of a literal and of
  an operator: read the statement with its scopes (`Print` shows them).
- **Booleans and propositions.** `<=?`, `=?` and `&&` compute a `bool`;
  `<=`, `=` and `/\` state a `Prop`. A theorem about `f x = true` and one
  about a `Prop` transcribe differently.
- **Implicit arguments and coercions** hide terms: read the statement as
  `About` or `Print` shows it, never as the source shows it.
- **No shared prover.** The model is checked by Rocq 9.2; WP's goals, when
  escalated to Coq, by Coq 8.20.1. Nothing links them: Gate Φ, its canary
  and decision `H5` are the link, as for Lean, and no report says the two
  share a prover (`design/proove-with-rocq.md` §5.5).
