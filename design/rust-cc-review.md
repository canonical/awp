# Review of `design/rust-cc.md` — round 9

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `12285c9`
(3113 lines, revision 9), on the branch `design/rust-cc`. Round 7 is
`git show 99a9c96:design/rust-cc-review.md` (1 blocker, 1 should-fix, 5
nits); revision 8 answered it and revision 9 applies the maintainer's
decisions on revision 8's reading. Not reviewed, as decided: Creusot as
the verifier; the package gate (Q14); Q2 (person-only `unsafe` rows); Q8
(termination required); Q15 (a whole-`mod` hatch, which must meet 5B1);
Q16 (upgrade or patch Creusot). What is reviewed is whether the text
carries those decisions out soundly and reachably.

## What was read and verified

- `rust-cc.md`: §1.2, §4.3 from *Out-of-scope code* to *A violation* in
  full (the module hatch, *An impl of a bounded trait*, *A `DeepModel` for
  fields*, the stub discipline, *Termination*), §4.4, the C-V15, C-V18 and
  hatch rows of §4.5, §5.1 to §5.5 in full, §9 Q2, Q8, Q14 to Q17, §10.3
  to §10.5, §11.1 S1, S7, S8, S13, X1a to X7, *When a criterion fails*, and
  the appendix for review 7 with its revision-9 table.
- **Creusot at the pin** `f15b98593980ce264a681a275b204891d03e9608` (a
  clean checkout at that commit): `creusot/src/ctx.rs:572-607`, `:632-652`;
  `translation/traits.rs:96-120`; `translation/function.rs:138-148`;
  `translation/function/terminator.rs:70-90`; `validate/traits.rs:160-178`;
  `validate/purity.rs:30-110`, `:290-330`; `validate/terminates.rs:345-362`,
  `:455-500`; `translation/specification.rs:41-53`, `:345-440`;
  `backend.rs:174-192`; `creusot-std/src/std/cmp.rs:1-80`,
  `std/intrinsics.rs` (whole), `std/ops.rs:670-745`, `std/iter.rs:119-124`,
  `:269-272`, `std/iter/range.rs:30-50`, `std/slice.rs:845-856`,
  `std/borrow.rs:1-18`, `std/collections/hash_map.rs:16-31`,
  `logic/seq.rs:600-650`; `tests/should_succeed/termination/loops.rs`,
  `tests/should_succeed/trait_impl.rs:5-10`, `tests/should_fail/bug/1544_2`.
- **Creusot `master`** at `7d781eca0a8c4ee889ff51929b68cdddca563ce4`
  (2026-12-29; a fresh clone): the tags `v0.15.0` (`fd4d85b2c`) and
  `v0.16.0`; 339 commits from the pin; `ctx.rs:576`, `:650`,
  `translation/traits.rs:103`, `function/terminator.rs:79-82`; `git log -S`
  for `discriminant_value`; `git show --stat` of `7cefc714b` and
  `cc7011e58`; `std/cmp.rs`, `std/ops.rs`, `std/iter.rs` for
  `check(terminates)`.
- **sudo-rs `v0.2.15`** (`e4cfa9cf`): `src/sudoers/ast.rs:10-125`,
  `tokens.rs:170-180`, `:425-435`, `basic_parser.rs:28-36`,
  `common/path.rs:10-16`; every `macro_rules!` and every trait of
  `src/sudoers`.
- **Run**: `grep` counts over `creusot-std/src/std` at the pin of
  `check(terminates)` and `check(ghost)` per file; `grep` for
  `discriminant_value` and `automatically_derived` over `creusot/src` and
  `creusot-std/src` at the pin (no match for either); `rustc 1.89.0
  -Zunpretty=expanded` on three derives (not the pinned nightly); a rough
  script over the non-test functions of `src/sudoers`.
- No Creusot and no `cargo creusot` was run.

**Marks.** *(pin)*: read or counted in Creusot's source at `f15b985`.
*(master)*: read at `7d781eca0`. *(sudo-rs)*: read at `v0.2.15`. *(run)*:
executed here. *(known)*: documented behaviour of Rust, from memory.
*(assumed)*: my reasoning, not executed.

**What the reading confirms.**

- *(master)* §5.5's search is right: `check_additional_predicates` still
  runs in the caller's environment, `param_env` still adds bounds only for
  an extern-specified item, a local `extern_spec!` is still refused, no
  `OsString` in `creusot-std`, no `check(terminates)` in `std/cmp.rs`;
  `cc7011e58` is after `v0.16.0`.
- *(pin)* P1's place is right: `ctx.param_env` (`ctx.rs:572-587`) feeds
  `typing_env` (`:590-593`), the body's call check (`function.rs:144`,
  `terminator.rs:77-84`) and the impl-level check (`validate/traits.rs:173`);
  for a local derived method `inherited_extern_spec` returns `None`
  (`specification.rs:373-375`), so the bare pin adds nothing.
- *(pin, assumed)* **P1 is sound as described.** It only adds trait-bound
  hypotheses to a derived impl's own modules; `PartialEq::eq` has no
  `requires`, so no goal is lost; every translated use of the impl at a
  type is checked for `Self: DeepModel` at the call, in the caller's
  unpatched environment (`bug/2040` stays an error). I found no way for P1
  to make an unproved property look proved.
- *(pin)* P2's model type is usable: `[T]`, `Box<T>`, `Option<T>` have a
  `DeepModel` (`std/slice.rs:50`, `std/boxed.rs:13`, `std/option.rs:10`),
  an opaque `deep_model` in an impl exists already (`logic/real.rs:17`).
- *(sudo-rs)* the eight derived `PartialEq` of `src/sudoers` are as §4.3
  lists them; `SudoPath` derives its `PartialEq`.

## Round-7 findings and the decisions: are they answered

| Item | Status in revision 9 |
|---|---|
| 7B1 derives over generic and foreign fields | **answered for the translation** by P1 and P2 (sound by reading, above). The outcome the note then states (derived modules proved, 8 open `__refines`, 2 left under the cap) is contradicted at the pin for enums: **9B1** |
| 7S1 C-V15 contradiction | **fixed**: one filing per kind of caller, canary (x) widened |
| 7N1 to 7N5 | **fixed** as the appendix says |
| Q2, Q14 | recorded |
| Q8 termination required | applied consistently in §4.3, C-V18, §10.4, §10.5, X2, X7. Its cost at the pin is wider than the text says and no exit criterion tests the floor: **9S1** |
| Q15 module hatch | the four cases of 5B1 are each refused or listed, and the gate recomputes the lists; the recomputation is by syntax and does not see what a macro builds under the hatch: **9B2** |
| Q16 carried patch | P1 and P2 sound by reading; the stamp text and the statement of what P2 assumes are incomplete: **9S2**, **9S3** |

## Blockers

### 9B1 — At the pin a derived comparison on an enum with two or more variants cannot prove its own module: `discriminant_value` has no specification

**Where.** §4.3 *A `DeepModel` for fields* ("The derived method's own
module (its safety goals) is proved as any module"); §5.5 *How it is
tested*, case (1) ("`enum Q<T>` … translates, and its derived module
proves"); §11.1 S1(c) ("the derived modules proved"), X7 ("all 8 with the
carried patch, which leaves at most 2 for everything else"); §10.3; §10.5
item 2.

**Evidence.**

- *(run, rustc 1.89.0)* `#[derive(PartialEq)] enum Q<T> { A(T), B(T) }`
  expands to a body that calls `::core::intrinsics::discriminant_value`
  twice, compares the results, and ends its `match` with `_ => unsafe {
  ::core::intrinsics::unreachable() }`; a fieldless `enum E3 { I, II, III }`
  expands to the two calls and the comparison alone. When some variant has
  no field the last arm is `_ => true` *(known)*.
- *(pin)* Nothing in `creusot/src` or `creusot-std/src` names
  `discriminant_value` (searched); `std/intrinsics.rs` specifies only
  `ub_checks`, `unreachable` (`requires(false)`), `assume`, `size_of`,
  `align_of`. A function of another crate with no specification gets the
  precondition `false` (`translation/specification.rs:429-436`). Creusot's
  own test has the case commented out (`tests/should_succeed/trait_impl.rs:5-10`).
- *(master)* The specification arrived one day after the pin: `7cefc714b`
  "implement type discriminant" (2026-10-28, 19 files, 371 insertions, 16
  of the files in the compiler and the backend), in `v0.15.0`.
- *(known; assumed for the pinned nightly)* The call is still a call in
  the MIR Creusot reads: rustc lowers the intrinsic after borrow checking.
- *(sudo-rs)* Six of the eight derived `PartialEq` of `src/sudoers` are on
  enums with two or more variants: `Authenticate`, `EnvironmentControl`,
  `ExecControl` (`ast.rs:81-113`), `ChDir` (`tokens.rs:429-434`),
  `Qualified<T>` (`ast.rs:13-18`), `Args` (`tokens.rs:174-179`).

**Defect.** Each of those six derived `eq` has a module with a goal
`false`, in scope, that no form reaches (T4). By the note's own rules each
is an `open-goal` decided by a person, so `src/sudoers` has 14 in-scope
modules no form reaches before any other, against X7's cap of 10: the
first target fails X7 by reading, and "2 left" is wrong. Case (1) of
`cc-derive/` asks a module to prove that cannot, so the SDK's tool-level
test fails and PR 4 cannot merge as specified. An `extern_spec!` of
`discriminant_value` with the contract `true` (a `stub` row) would close
the three fieldless enums and `ChDir`; `Qualified<T>` and `Args`, whose
last arm is `unreachable()`, stay open: 10 of 10, and case (1) still
fails. The agreement twin of S1(c) ("a written impl whose body is the
derive's expansion") cannot be written for an enum either: the intrinsic
is unstable, and proving the twin needs its meaning.

Nothing is assumed silently (the module is open), so this is not
unsoundness; it is the same kind of defect as 7B1: the note states an
outcome the pin contradicts, on the named target, and the build stops.

**Proposed fix.** Q16 reads "upgrade or patch", so both are open:

1. **Move the pin to a commit that has `7cefc714b`** (`v0.15.0`,
   `fd4d85b2c`, is the nearest release), keeping P1 and P2, with the bump
   reading of §5.4 (N3/E8, E2-for, the §5.1 pattern, the span mapping).
   §5.5 argued the pin need not move because no version removes P1; it did
   not look for what the pin lacks for the derives to prove.
2. Or **a third carried part, P3**, the backport of `7cefc714b`: not
   minimal, and in the backend, so its review is heavier than P1's.
3. Or keep the bare pin and say so: derived enum comparisons are
   `open-goal` modules, X7's count for `src/sudoers` is stated as 14 (or
   10 with the `extern_spec!` row), the cap is changed by the maintainer
   or the scope leaves `ast.rs` and `tokens.rs` out as in revision 8, and
   case (1) asks the translation only.

Whichever is taken: correct X7's sentence, S1(c)'s expected outcome and
case (1); say how the twin of an enum is written. Spike check **S1(c)**
confirms the reading on the fixture (a fieldless enum, an enum with one
fieldless variant, `Q<T>`).

### 9B2 — The module hatch's lists are recomputed "by syntax", so an impl, a function or a call that a macro invocation builds under an E1m is neither listed nor refused: 5B1's first case is open again

**Where.** §4.3 *A module hatch* ("the gate recomputes every list from
`awp-rust-erase forms` (which prints, per E1m, every item under it, by
syntax: each `impl <Trait> for <Ty>`, each function signature, the callee
names of each body)"; items 2 to 4; (b), (c), (d)); §4.5 hatch table
("each list recomputed by the gate"); the E1m row of the grammar.

**Evidence.**

- *(known)* An item-position macro invocation (`m! { … }`), a pristine
  attribute macro and a non-built-in derive are, to syn, a token tree or
  an attribute: the `impl`s and functions they produce are not syntax
  items. The note knows this for the trusted list (§5.1, 5S4: "syn does
  not parse inside a macro invocation") and for `unsafe` (rule 4 reads the
  macro's tokens and the package's `macro_rules!` bodies).
- The inert-attribute rule covers the path **to** the E1m, not the items
  **under** it; nothing in *A module hatch* speaks of a macro.
- *(pin)* Under a trusted `mod` no `__refines` is written and no bound is
  checked (`backend.rs:174-192`), whoever wrote the impl.

**Defect.** Take 5B1's case with the impl written by a macro: `trait Tr`
in scope with `ensures(result@ < 5)`; under an E1m, `make_impl!(S, 7);`
expanding to `impl Tr for S { fn foo(&self) -> u32 { 7 } }`. `forms` lists
no impl, so check (b) passes, the row's impl list is empty and equal to
the recomputed one, every module proves, and `h(&S)` is `PROVEN` while it
returns 7. The same route gives an unlisted `impl PartialEq` (item 2), an
unlisted function returning an invariant type (item 3), and a body naming
an in-scope key with a `requires` or a filed key (c, d). The person who
decides the row reads a `statement` the gate certified as complete. So the
hatch does not "state and mechanically check everything it assumes", and
it can hide an in-scope obligation: the condition the decision Q15 set.
sudo-rs `v0.2.15` has no such impl of a `src/sudoers` trait *(sudo-rs:
its `macro_rules!` out of scope build no impl of `Parse`, `Token`, `Many`,
`UserFriendly`)*, so the first target is not hit; the rule is general.

**Proposed fix.** One rule and two canaries. Under an E1m the gate fails
on (i) an item-position macro invocation other than a listed inert one
(`forms` prints them), (ii) an item with a pristine attribute macro or a
non-built-in derive, unless the row lists it as "`<macro>` at
`<path:line>`: any impl, any callee (assumed)" and no trait with a
contract is declared in the scope; built-in derives are expanded by rule
(the traits they implement are known). Callee names are read from the
tokens of macro invocations inside bodies, as rule 4 reads `unsafe`. Or,
stricter and simpler: the lists are recomputed from the pristine rustdoc
JSON that `rust-functions.sh` already builds, which holds every impl after
expansion, and syntax is used only for the callee names. Canaries (T8): a
`macro_rules!` impl of an in-scope trait under an E1m; a macro-built
function returning an invariant type.

## Should-fix

### 9S1 — What termination costs at the pin is understated, and no exit criterion tests the 25% floor that §10.5 requires

**Where.** §4.3 *What termination costs at the pin*; §9 Q8, Q17; §10.4
("the fixture's … functions compare only primitives, so that the purity
cost … does not apply"); §10.5 item 2; §4.5 C-V18; §11.1 S13, X2.

**Evidence** *(pin; the same at master)*.

- A callee with no `check` attribute is `Impure` and a `check(terminates)`
  function may not call it (`specification.rs:356-361`, `purity.rs:63-72`).
- `FromResidual<Result<Infallible, E>> for Result<T, F>::from_residual`
  has no `check` (`std/ops.rs:732-742`; the `Option` one is
  `check(ghost)`, `:702-709`). So **`?` on a `Result` is refused in a
  `check(terminates)` function.**
- `Iterator::next` has none (`std/iter.rs:119-124`), and `Range<Idx>` gets
  only `size_hint` (`std/iter/range.rs:38-50`), so its `next` inherits the
  trait's. `next` is `check(ghost)` for `slice::Iter` and `IterMut` only
  (`std/slice.rs:845-853`, two in `std/`). So **a `for` over a range, or
  over any iterator but a slice's, is refused.**
- `std/cmp.rs`, every file of `std/iter/` and of `std/collections/`
  carry no `check(terminates)`, and the collections and most iterator
  adaptors no `check(ghost)` either *(run: counted per file)*.
- *(sudo-rs, run; a rough script, `==` on primitives over-counted)* of 167
  non-test functions of `src/sudoers`, 47 use `?` (`Parsed<T>` is a
  `Result`, `basic_parser.rs:29`), 17 a `for`, 35 an `==`/`!=`; 93 use none
  of the three, 59 of them with a body of three lines or fewer; callers of
  a refused key are refused in turn unless it becomes a stub (path (b)).

**Defect.** (1) The note names comparisons as the cost and Q17 as the
patch that would lift it; on a parser, `?` on `Result` is the larger cost,
and Q17 as written does not touch it. (2) §10.5 asks C-V18's floor: 25% of
the in-scope keys `VERIFIED`, untrusted, with a contract row and
`check(terminates)`. X2 asks for 3 such functions, and S13 only writes the
share down. So the spike can pass every exit criterion on a scope where
the acceptance of §10.5 is out of reach, and PR 2 to PR 7 are then built
toward it. Whether the share is above 25% on `src/sudoers` is the spike's
to measure, not mine; that nothing compares the two numbers is a defect of
the text. (3) Path (b) for a purity refusal makes a body that would prove
its safety goals a trusted one, under the word `cannot-translate`, to buy
its callers a `PROVEN`.

**Proposed fix.** In *What termination costs*, list the three kinds
(comparison, `?` on `Result`, a `for` over a non-slice iterator) with the
lines above, and widen Q17 to them. Add an exit criterion **X8**: S13's
share of in-scope keys that can carry `check(terminates)` untrusted, with
every callee terminating or a cited stub, is at least 25% plus a stated
margin; when it fails, the scope narrows by S13's table or Q8/Q17 go back
to the maintainer before PR 2. §10.4: the fixture's K1, K2 and K4 use no
`?` on `Result` and no `for` over a range. Path (b) on a purity refusal
gets its own reason word, and the ST lists those keys as "safety goals not
proved".

### 9S2 — How the patch enters the stamp is said in §5.2 and §5.5 and not in §5.1, which defines the stamp

**Where.** §5.1 (the stamp's lines; the pins test; the identity line);
§5.2; §5.5 ("the stamp digests each file and names the build
`f15b985+awp.<n>` (§5.1)").

**Evidence** *(the note's own text)*. §5.1's list of lines has `creusot
<commit>` and no patch line; its example line is `cargo-creusot 0.15.0-dev
(f15b985)+…`; the level-1 test checks that "the commit … of each section
are those of `sdkcraft.yaml`". Nothing says whether the `creusot-std`
digest and the §5.1 pattern run on the tree **after** `git apply` (P2 adds
a `#[logic(opaque)]` line and a file), nor what `<n>` is.

**Defect.** A builder can satisfy §5.1 with a stamp that does not change
when a patch file changes, which is the one property §5.5 relies on ("a
project made with another patch set fails identity"). The patch is in the
trusted base; its pin must not be inferable.

**Proposed fix.** In §5.1: the line `creusot f15b985+awp.<n>`, `<n>` the
count of files; one line `creusot-patch <file name> <sha256>` per file, in
name order; the order of the step (checkout, `git apply`, then the
`creusot-std` digest, the pattern and the build, all on the patched tree);
the pins test compares the base commit with `sdkcraft.yaml` and the patch
lines with `sdks/creusot/patches/`; a tool-level canary: one byte changed
in a patch file changes the stamp. Spike check **X6**: what `cargo creusot
version` prints from a patched tree.

### 9S3 — A6 states less than P2 makes `creusot-std` assert

**Where.** §5.4 A6; §5.5 *Why it cannot affect soundness* ("`OsString`'s
comparisons agree with equality and order of some byte sequence").

**Evidence** *(pin)*. The opaque functions assume nothing alone; they
switch on every specification bounded by `DeepModel` for these two types:
`Ord`/`PartialOrd` through `Seq<u8>: OrdLogic`, which is the lexicographic
order with a prefix smaller (`logic/seq.rs:603-650`); the cross-type impls
`PartialEq<OsStr> for OsString` and its reverse, which ask that the **two**
opaque functions agree on equal strings; `Borrow<OsStr> for OsString`
(`std/borrow.rs:11-13`, `result.deep_model() == self.deep_model()`);
`HashMap` and `HashSet` keyed by `OsString` (`hash_map.rs:16-17`; sudo-rs
has `HashMap<OsString, OsString>` out of scope, `sudo/env/environment.rs:16`).
All hold on Unix with both functions the bytes *(known)*; the order claim
is platform-specific in principle.

**Defect.** The statement is true and narrower than its use: "some byte
sequence", per type, does not say one function serves both types, nor
that hashing and borrowing are covered. A6 is what the ST and ALC cite.

**Proposed fix.** A6 and `design/creusot-patches.md` state: one
order-embedding of `OsStr` into `Seq<u8>` (the platform's bytes), the
same for `OsString` through `as_os_str`; the list of `std` impls and
specifications it activates (those above), re-derived on a bump; the
stamp's `arch` lines limit it to Linux. A further P2 line (`PathBuf`)
carries the same list.

## Nits

- **9N1** — P1 keys on `#[automatically_derived]`; `init` keys on a
  `derive` token. Derive crates also emit the attribute, with bodies that
  need not be structural. The gate should treat an impl P1 widens that has
  no built-in `derive` as a written impl: no generated model, no "by
  construction" argument. Also a field whose type is a projection (`T::A`)
  gets no bound from P1 and fails closed. Spike check: **S1(c)**, both
  shapes in `cc-derive/`.
- **9N2** — §5.5 says "both checks read that one environment". *(pin)*
  There is a third reader, the termination graph
  (`validate/terminates.rs:356`, `:468`, `:478-479`). The patch record
  should list every reader. Spike check: case (4) of `cc-derive/` names
  `tests/should_fail/terminates/`.
- **9N3** — "the derive compares … the fields in declaration order".
  *(run, 1.89.0)* For `struct S<T> { a: T, b: u8 }` the derived `eq` is
  `self.b == other.b && self.a == other.a`. The result is the same; the
  sentence and the twin should say "the conjunction over the fields" and
  take the expansion of the pinned nightly. Spike check: **S1(c)**.
- **9N4** — §4.3's table gives `Tag` a `Vec<Span>` field. *(sudo-rs)*
  `ast.rs:116-124` has five fields and no `Vec<Span>`. The model is
  generated, so only the table is wrong.
- **9N5** — *A module hatch*, item 1: a generated `DeepModel` under an E1m
  is "an uninterpreted function, which assumes nothing". With item 2's
  "assumed to refine `PartialEq`" the pair assumes that `eq` is the kernel
  of a function, so an equivalence (and a total order for `Ord`); the row
  should say it. That a logic function under a trusted `mod` is opaque to
  an in-scope module is *(assumed)*. Spike check: **S7(c)**.
- **9N6** — The derived `__refines` argument ("holds when it holds for
  each field type, which is a generated model again or a `creusot-std`
  one") omits a field of a package type with a **written** comparison:
  the `open-goal` row should cite that impl's row. None in `src/sudoers`.

## What only the spike can settle

S1(c) (9B1's confirmation, 9N1, 9N3), S7(c) (9N5), S13 with the proposed
X8 (9S1), X6 (9S2), case (4) of `cc-derive/` (9N2), and as before S12, X7's
counts and that P1's twenty lines suffice in `param_env`. 9B1 is read at
the pin and needs a choice before the spike; 9B2, 9S2, 9S3 are text.

## Counts

Round 9: **2 blockers, 3 should-fix, 6 nits.** Of round 7's 7 findings, 6
are fixed (7S1, 7N1 to 7N5); 7B1 is answered for the translation, by a
patch that is sound by reading, and open for the proof of the derived
enum modules (9B1). The decisions Q2, Q8, Q14 are applied; Q15 is applied
short of 5B1 for macro-built items (9B2); Q16 is applied with the gaps of
9B1, 9S2 and 9S3.

VERDICT: NEEDS-REVISION
