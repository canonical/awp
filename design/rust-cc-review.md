# Review of `design/rust-cc.md` — round 7

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `614039a`
(2550 lines, revision 7), on the branch `design/rust-cc`. Round 6 is
`git show ee01c1b:design/rust-cc-review.md` (0 blockers, 4 should-fix, 7
nits). Two maintainer decisions are not reviewed: Creusot is the verifier,
and the package gate stays.

## What was read and verified

- `rust-cc.md`: the whole diff `ee01c1b..614039a` (214 lines added, 63
  removed), and in full the text around each change: §1.2, §4.3 *In a file
  the patch creates*, *Out-of-scope code*, the stub discipline, *A
  violation*, §4.4, §4.5 C-V15 and C-V18, §4.7, §5.1, §10.5, §11.1 S1, S7,
  X1a to X7, and the review-6 appendix. Each round-6 finding was checked
  against the text its appendix row points to.
- **Creusot at the pinned commit** `f15b98593980ce264a681a275b204891d03e9608`
  (a checkout whose `HEAD` is that commit, clean). Read for this round:
  `creusot/src/validate/traits.rs:52-178`; `translation/traits.rs:96-117`;
  `translation.rs:60-100`; `translation/function/terminator.rs:55-105`;
  `backend.rs:174-192`; `creusot-std/src/std/cmp.rs:1-75`, `std/borrow.rs:12`,
  `std/ops.rs:317`, `std/iter.rs:119`, `:233`, `:259`, `std/string.rs:10-40`,
  `model.rs:50-58`, `logic/ord.rs` (the impl lines);
  `creusot-std-proc/src/creusot.rs:51`, `:105-107`, `:140`, `:187`, `:197`,
  `creusot/logic.rs:378`, `creusot/derive/partial_eq.rs:1-60`;
  `tests/should_fail/bug/2040.{rs,stderr}`, `2254.{rs,stderr}`,
  `1544_2.{rs,stderr}`; `tests/should_succeed/syntax/derive_macros/mixed.rs`.
- **Run, not only read**: `grep` over `creusot-std/src` at the pin for
  every `trait` of an `extern_spec!`, every `impl … DeepModel for`, and the
  pattern of §5.1 in its two readings (7N1); `grep` over the `creusot`
  crate for `automatically_derived`.
- **sudo-rs `v0.2.15`** (`e4cfa9cf`, `git describe` gives the tag): every
  `derive` line and every written `impl` of a bounded trait under `src/`,
  by `grep`, and the definition of each type named below.
- In this repository: `templates/common/tools/bin/cc-lint.sh:14`, `:2931`.
- No Creusot, no `cargo`, no rustc was run.

**Marks.** *(pin)*: read or counted in Creusot's source at `f15b985`.
*(sudo-rs)*: read in the source at `v0.2.15`. *(repo)*: in this
repository. *(known)*: documented behaviour of Rust, from memory.
*(assumed)*: my reasoning, not executed.

**What the reading confirms.**

- *(pin)* The eight traits §4.3 names are all the traits whose
  `creusot-std` specification adds a bound: of the 20 traits specified in
  an `extern_spec!`, the others (`Clone`, `Default`, `From`, `Deref`,
  `DerefMut`, `AsRef`, `AsMut`, `FromIterator`, `FromResidual`, the three
  `Fn` traits) repeat the bounds of `core`. `Hash` and `Eq` have no
  specification.
- *(pin)* `#[trusted]` on a type does not make its derived impl trusted:
  `is_trusted_item` climbs only through `Mod`, `AssocFn`, `Fn` and
  `Closure` (`backend.rs:181-189`).
- *(sudo-rs)* The counts of §4.3 are right: 8 derived `PartialEq` in the
  non-test build of `src/sudoers` (`basic_parser.rs:31`, `tokens.rs:174`,
  `:429`, `ast.rs:13`, `:81`, `:93`, `:105`, `:118`), no `PartialOrd` or
  `Ord` there; outside it 3 written `PartialEq` (`system/term/mod.rs:291`,
  `common/string.rs:112`, `:119`), 8 types deriving `PartialOrd` and `Ord`,
  28 `derive` lines with `PartialEq`; no local impl of `Iterator`,
  `ExactSizeIterator`, `DoubleEndedIterator`, `Borrow` or `RangeBounds`.
- *(pin)* `str` and `String` have `DeepModelTy = Seq<char>`
  (`std/string.rs:14-16`, `:34-36`); `(A, B)` and the integers have
  `OrdLogic` (`logic/ord.rs:214`, `:250`, `:347`).

## Round-6 findings: are they answered

| Finding | Status in revision 7 |
|---|---|
| 6S1 a local impl of a bounded trait is a fatal E0277 | **partly**. The impl-level error, its remedy for the comparison traits, the named limitation for the iterator traits, S1, S1(b), X1b and X7 are all there, and the sudo-rs counts are right. But the `DeepModel` removes only the error on the impl: the **body** of a derived comparison raises the same fatal error at each field it compares, and no form reaches it. On sudo-rs that happens in and out of scope: **7B1** |
| 6S2 callers with no module | **fixed** for the three cases and the reverse abuse, by names; canary (x) is there. One of the two new C-V15 clauses cannot be met by the callers the other one adds: **7S1** |
| 6S3 the regex and its counts | **fixed**: a wider pattern, two new kinds, no count claimed, X6(b). The pattern is given in prose and has two readings that differ by 25 lines at the pin: 7N1 |
| 6S4 the floor | **fixed**: defined once in C-V18, a finding leaves the denominator, a gate from phase 4. How the overlay lint knows the phase is not said: 7N3 |
| 6N1 to 6N7 | fixed as the appendix says (6N4 in part, the twin left to S7(b), which is the right place) |

## Blockers

### 7B1 — A derived `PartialEq`, `PartialOrd` or `Ord` whose fields include a type parameter or a foreign type without a `DeepModel` aborts the translation inside the derive's output; no form removes it, and sudo-rs has such derives in `src/sudoers`

**Where.** §1.2 ("A local `PartialEq`, `PartialOrd` or `Ord` impl is in
scope: the patch adds its spec-file `DeepModel`"); §4.3 *An impl of a
bounded trait*; §11.1 S1 ("then runs again with the spec-file `DeepModel`
impls `init` lists … and the error list above is that second run's"), X1a,
X1b, X7 ("without them nothing translates"); §10.5 item 2.

**Evidence.**

- *(pin)* Every call is checked against the added bounds of the callee's
  specification, in the caller's own parameter environment, and a failure
  is fatal: `check_additional_predicates(fun_def_id, subst,
  self.typing_env().param_env, span)` then `err.raise_fatal()`
  (`translation/function/terminator.rs:77-84`). Creusot's test
  `tests/should_fail/bug/2040` is exactly that: `fn f<T: Eq>(x: T) -> bool
  { x == x }` gives `E0277: the trait bound T: DeepModel is not satisfied`
  on `x == x`.
- *(pin)* A derived method is translated like any body: the loop runs over
  `hir_body_owners()` and skips only trusted or `no_translate` items
  (`translation.rs:72-85`), and nothing in the `creusot` crate reads
  `automatically_derived` (searched). `#[trusted]` cannot be put on a
  derived method, and on the type it does not cover the impl
  (`backend.rs:181-189`).
- *(known)* `derive(PartialEq)` on `enum Q<T>` writes `impl<T: PartialEq>
  PartialEq for Q<T>` whose `eq` compares the fields with `==`. So the
  body calls `PartialEq::eq` on a `T` that has `PartialEq` and not
  `DeepModel`: the case of `2040`. A spec-file `impl DeepModel for Q<T>`
  satisfies `validate_impls` and changes nothing in that body.
- *(pin)* Creusot's own derive exists for this reason: it adds `T:
  PartialEq + DeepModel` to each type parameter
  (`creusot-std-proc/src/creusot/derive/partial_eq.rs:35-43`), and its
  test types carry `A: DeepModel` (`derive_macros/mixed.rs:14-17`). The
  pristine code uses `core`'s derive, which the grammar cannot replace.
- *(pin)* For a field of a foreign type the bound is on that type, and
  `creusot-std` has no `DeepModel` for `OsString`, `OsStr`, `PathBuf`,
  `Path` or `SystemTime` (the list of its 40 impls was read). The package
  cannot add one: the trait and the type are both foreign *(known: the
  orphan rule)*, and the spec-file form is "for a type of the package".
- *(sudo-rs)* In `src/sudoers`, non-test build: `enum Qualified<T>`
  (`ast.rs:13-18`, a type parameter) and `enum Args` (`tokens.rs:174-179`,
  `Box<[OsString]>`). Outside it, among others: `struct User`
  (`system/mod.rs:359`, a `PathBuf` field), `enum NameOrId<'a, T>`
  (`common/resolve.rs:16`, a type parameter), `enum TouchResult`
  (`system/timestamp.rs:311`, `SystemTime`), `struct SuOptions`
  (`su/cli.rs:182`, `Option<OsString>`).

**Defect.** Revision 7 states an expected outcome that the pinned source
contradicts. With every `DeepModel` that `init` lists in place, the second
run of S1 still aborts with an E0277 whose span is inside a derive's
output. For the out-of-scope types X1b fails by the note's own rule (the
error is not on a `fn`, `struct` or `enum` that an E1 removes, and it is
not the impl-level E0277). For `Qualified<T>` and `Args` no exit criterion
says anything: X1a counts functions that take an E1, and a derived method
cannot take one. So, as the note stands, PR 2 cannot start on sudo-rs
`v0.2.15`, the campaign of PR 7 and the acceptance of §10.5 cannot be
reached, and X7 cannot be measured. A scope at a crate boundary does not
help for the two in-scope types. The same holds for any package that
derives a comparison on a generic type or on a type holding a path or an
OS string, which is most of them.

Soundness is not at stake: the translation fails, nothing is assumed. This
is a blocker because the build stops at PR 1 on the named target, and the
reading shows it now. It is *(pin)* and *(sudo-rs)* by reading, not by a
run; the one thing not read is rustc's exact expansion of the derive
*(known)*.

**Proposed fix.** Text first, then one decision.

1. In *An impl of a bounded trait*, say that the `DeepModel` removes the
   error on the impl only, and that the body of a **derived** comparison
   is translated and checked field by field
   (`terminator.rs:77-84`, `bug/2040`). A written impl has an exit: an E1
   `trusted` on its method, a `stub` row.
2. `init` decides it by syntax and holds `rust-context:bounded-impl
   <path:line> <field type>` for a derived `PartialEq`, `PartialOrd` or
   `Ord` when a field's type is not built from: the primitives; the
   types `creusot-std` gives a `DeepModel` at the pin (a list in the
   stamp); `Option`, `Vec`, `Box`, `Rc`, `Arc`, a reference, a tuple, an
   array or a slice of such; a type of the package that is itself on
   `init`'s list. A type parameter never qualifies. An alias or a field
   type it cannot classify falls to the translation, which fails closed.
3. §1.2 names it as a limitation of version 1, and S1's expected outcome,
   X1a, X1b and X7 say what a derive-body error means (X1b fails; in
   scope, the criterion fails too).
4. **The decision**, which the text cannot make: sudo-rs `v0.2.15` is then
   held at `init`. Without reopening the choice of Creusot, the options
   are: (a) the SDK builds the pinned commit with one carried patch that
   lets a derived impl of a bounded trait be skipped as a trusted impl is
   (the stamp already digests the built tool; §5.4 gains a tool
   assumption, and each such impl gets a row); (b) a first target and an
   acceptance of §10.5 that have no such derive; (c) a later pin, if
   upstream lifts the check. The note should choose one and state its
   cost before the spike is run, since the spike as written can only
   report the failure.
5. Spike check, named: **S1(c)**, the fixture gains `#[derive(PartialEq)]
   enum Q<T> { A(T), B(T) }` and a struct with an `OsString` field, each
   with its spec-file `DeepModel`; the E0277, its span and the `init` hold
   are recorded. S1(c) confirms the reading; it does not replace the
   decision.

## Should-fix

### 7S1 — The two C-V15 clauses of 6S2 contradict each other for a caller whose probe cannot reach the proof stage

**Where.** §4.3 *A violation*, *Callers that have no module*, items (1)
and (3); §4.5 C-V15; stub discipline rule 5.

**Evidence** *(the note's own text)*. Item (1): a `#[P::trusted]` function
"(in-scope `cannot-prove` or `cannot-translate` stub, out-of-scope stub)"
whose body names a filed key fails C-V15 "unless it is itself filed
`requires(false)` with `waits: FI-<n>`". Item (3) and C-V15: `trusted`
with `requires(false)` is accepted only on a `VIOLATION` row or on "an
`OPEN` row … that cites its own non-zero probe record". Rule 5: a probe
"is evidence only when its translation succeeded and its non-zero status
is the proof stage's (a translation error makes the row
`cannot-translate`)".

**Defect.** Two of the three kinds of caller that item (1) sends to the
filing cannot pass item (3):

1. A `cannot-translate` stub has no proof-stage probe: `prove-probe`
   removes its `#[trusted]` and the translation fails, which is why it is
   a stub.
2. An out-of-scope stub has a `tcb.tsv` row and no catalogue row. `OPEN`
   is a verdict of a catalogue row; the note does not say where `waits:
   FI-<n>` is written for it, nor whether its `stub` row stays (6N2's
   sentence, "a function with an `FI-<n>` gets no `stub` row", reads as
   covering it).

For such a caller the only clause C-V15 leaves is the `notes` sentence
"why the call is unreachable", which is false here. So when a campaign
finds a violation in a function that an untranslatable function calls, the
gate closes only with a false note, or not at all: the case 5B2 was meant
to remove. It fails closed; a builder who implements C-V15 as written
ships a rule with no honest exit, and canary (x) does not see it (its stub
is `cannot-prove`).

**Proposed fix.** One sentence in item (3) and in C-V15: the probe record
is asked of a caller that has a module without its `#[trusted]`; a
`cannot-translate` stub cites its `translate-<key>.log` instead, and an
out-of-scope stub is refiled in its `tcb.tsv` row, whose `statement` then
starts `waits: FI-<n>` (it is a `stub` row no longer and counts with the
keys the ST lists as not proved). Canary (x) gains a `cannot-translate`
stub that calls a filed mutant.

## Nits

- **7N1** — §5.1, the pattern is prose ("one of the words `trusted`, …")
  and the note says `#[creusot::trusted_trivial_if_param_trivial]` is
  matched. *(pin, counted)* Read as a substring it gives 1008 lines; read
  as a word (`\b…\b`, `grep -w`) it gives 983: the 25 `trivial-if-param`
  lines are lost, `_` being a word character. X6 cannot tell (it compares
  the pattern with the file the pattern made), and X6(b) does not count
  that attribute. Give the regex itself, for example
  `#!?\[.*(trusted|opaque|law|builtin|intrinsic)|extern_spec`. X6(b)'s
  list should also name `creusot::decl::trusted_ghost`,
  `trusted_terminates` and `trusted_positive`
  (`creusot-std-proc/src/creusot.rs:105-107`; `creusot-std` has 3
  `#[trusted(ghost` and 3 `#[trusted(positive` at the pin) and
  `creusot::trusted_trivial_if_param_trivial`. No attribute at the pin has
  its opener on one line and one of the five words on the next (searched).
  Spike check: **X6(b)**.
- **7N2** — §4.3 and §1.2 put `Borrow` with the traits no form can
  satisfy. *(pin)* Its added bound is `DeepModel` alone
  (`std/borrow.rs:12`), so the spec-file `DeepModel` serves it as it
  serves `PartialEq`. Conservative as written; sudo-rs has none. Also
  state the constraint on a right-hand type: `PartialEq<Rhs>` asks `Rhs:
  DeepModel<DeepModelTy = Self::DeepModelTy>` (`std/cmp.rs:13`), so for
  `impl PartialEq<str> for SudoString` (`common/string.rs:112`) the
  `DeepModelTy` must be `Seq<char>`. Spike check: **S1(b)**, the fixture
  gains a written `PartialEq<str>`.
- **7N3** — C-V18, "from the run's entry into phase 4 on". *(repo)* The
  overlay lint takes no phase; only the evaluation lint has one, inferred
  from `ETR.md` (`cc-lint.sh:14`, `:2931`). Name the signal the overlay
  lint reads (the presence of `<prefix>-cc7/`, or a flag the cycle
  passes), and say that without it the share is printed, not gated.
- **7N4** — Rule 5 calls the floor "X2's share". X2 is the share of
  functions that **reach** VC generation untrusted; the floor is the share
  **proved** with a contract row. A spike that passes X2 at 25% says
  nothing about the floor. Drop the cross-reference, or have X2 record how
  many of its functions were proved under a contract.
- **7N5** — The same call-site check (`terminator.rs:77-84`) makes every
  in-scope function that compares, with `==` or an ordering operator, a
  value whose type has no `DeepModel` in its environment a
  `cannot-translate` key. *(sudo-rs)* `src/sudoers/mod.rs:103`, `:164`,
  `:190`, `:234`, `:267`, `:289`, `:299` and `:494` are generic over
  `User: UnixUser + PartialEq<User>`, the policy check among them. The
  mechanism exists (E1 `trusted`, X1a's 10%); whether the scope survives
  it is the spike's to measure. Spike check: **S8** counts such functions
  apart, and those that call a method of `impl Iterator` argument, before
  X1a and X2 are judged.

## What only the spike can settle

S1(b) (7N2), S8 (7N5), X6(b) (7N1), S7(b) and the X7 count per derive (as
in round 6), S12(a) and (d). S1(c) confirms 7B1, which is read at the pin
and needs a decision before the spike, not after it. 7S1 and 7N3, 7N4 are
text changes.

## Counts

Round 7: **1 blocker, 1 should-fix, 5 nits.** Of round 6's 11 findings, 10
are fixed (6S2 to 6S4 and 6N1 to 6N7, with the remainders 7S1, 7N1 and
7N3); 6S1 is fixed for the impl and open for the derived body (7B1).

VERDICT: NEEDS-REVISION
