# Review of `design/rust-cc.md` — round 4

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `8901a2c`
(1817 lines, revision 4), on the branch `design/rust-cc`. Round 3 is
`git show 129521b:design/rust-cc-review.md` (1 blocker, 5 should-fix, 10
nits). The choice of Creusot as the verifier is a maintainer's decision and
is not reviewed.

## What was read and verified

- `rust-cc.md`: the summary, §1 to §5, §7 to §11 and the review-3 appendix
  in full; §6 in part. Each round-3 finding was checked against the text
  the appendix points to.
- **Creusot at the pinned commit**, from a clone at
  `f15b98593980ce264a681a275b204891d03e9608`. Read for this round:
  `creusot/src/backend/logic.rs:60-245`, `backend/traits.rs` (whole),
  `backend/program.rs:50-105`, `backend/signature.rs:20-215`,
  `backend/term.rs:60-90`, `:425-446`, `backend.rs:85-130`,
  `backend/module_context.rs:380-400`, `:620-645`, `util.rs:25-50`,
  `translation.rs:120-215`, `translation/traits.rs:40-165`,
  `translation/specification.rs:120-175`, `:365-440`,
  `validate/terminates.rs` (the variant rules, by search);
  `cargo-creusot/src/main.rs:20-60`, `:84-90`, `:170-176`,
  `why3find_wrapper.rs:15-68`, `:100-160`; `creusot-args/src/options.rs:13-16`,
  `:40-45`; `creusot-std-proc/src/creusot/invariant.rs:262-270`,
  `logic.rs:243-252`; `creusot-std/src/{model,resolve,invariant}.rs` (the
  four trait lines); `tests/should_succeed/filter_positive.{rs,coma}` and
  `spans.{rs,coma}` (whole).
- In this repository (read-only): `.github/workflows/sdks.yml:1-40`,
  `sdks/creusot/sdkcraft.yaml` (by search), `design/sudo-rs-test.md:30-38`.
- No Creusot, no `cargo` and no syn were run. No sudo-rs source was read.

**Marks.** *(pin)*: read in Creusot's source at `f15b985`, with its
`path:line`. *(repo)*: in this repository. *(known)*: Rust's documented
behaviour. *(assumed)*: my reasoning, not executed.

**What the reading confirms** *(pin)*. The writer's account of the Coma
output is right: a module does not `use` the modules of the local items it
relies on, it carries their declarations (`filter_positive.coma:158-169`),
so a `use`-based closure has nothing to read. Contract clauses are lowered
with their source span, a literal `false` included (`backend/term.rs:78-84`,
`:442-444`), and a logic body too (`backend/logic.rs:145`), so the
`ensures(false)` canary does appear in a caller's span table. `--only`
selects the stage (`main.rs:37-49`), a whole path is a pattern
(`why3find_wrapper.rs:40`), `span_mode` defaults to `Absolute`
(`options.rs:15`), `CARGO_TARGET_DIR` is set only when absent
(`main.rs:173-174`), the four spec traits are at the cited lines, and the
`let pat = elem;` precedes the body (`invariant.rs:268`).

## Round-3 findings: are they fixed

| Finding | Status in revision 4 |
|---|---|
| 3B1 records per unit, unproved spec items | **partly**. The two cases of 3B1 are closed (a lemma's clauses are spans of its caller's module; one open goal no longer blocks a file). The closure is still not complete (**4B1**), fails rows it should pass (4S1), and leaves spans it cannot place (4S2) |
| 3S1 enclosing items | fixed: the rule is over the whole path from the crate root, T4 and S8 follow |
| 3S2 edition, tail | fixed: edition 2024 only, checked per target; the positive list for a last-statement form is sound. 4N4 |
| 3S3 E2-for | fixed: a decidable grammar; `0..n` and `0..v.len()` are accepted by it (a range bound is a value operand, the receiver `v` a place). I found no admitted `e` that keeps a temporary with a destructor. 4N5 |
| 3S4 scratch tree | fixed for the binding; two processes share the one path (4S4). 4N1, 4N2, 4N6 |
| 3S5 stamp in PR 4 | fixed: the tool and its stamp are in one PR, the lift waits on the stamp, not a PR number. 4N3 |
| 3N1 to 3N10 | fixed as the appendix says |

## Blocker

### 4B1 — The closure follows what a module *assumes*; two kinds of obligation a row rests on are assumed by no module, so no span names them

**Where.** §4.3 *Banked runs*: *The key-to-module mapping*, *What a module
rests on*, part 4 (a) and (b) ("a row's status depends on its own goals and
its closure's only"); §4.3 *Termination*; S12, X6.

**Evidence.**

- *(pin)* A trait impl's conformance to the trait's contract is a module of
  its own, `<impl item>__refines`, with one goal `refines`: trait
  precondition implies impl precondition, impl postcondition implies trait
  postcondition (`backend/traits.rs:11-43`, `translation/traits.rs:121-164`).
  `spans.coma:132` and `:148` show `M_impl_Tr_for_S__foo` and
  `M_impl_Tr_for_S__foo__refines` with **the same header span**
  `[#"spans.rs" 17 4 17 27]`.
- *(pin)* A local impl method without a contract does not inherit the
  local trait's contract; only extern specs are inherited
  (`specification.rs:371-386`, `:406-416`). Its postcondition is `true`, so
  the `refines` goal is the trait's postcondition itself.
- *(pin)* A generic function is proved against the trait's contract; its
  caller's module carries the generic function's clauses and nothing of the
  impl. In `M_quux` the callee `decr` is a `let decr … = any […]` whose only
  spans are those of its clauses (`spans.coma:182-189`); a callee with no
  clause has no span at all.
- E1 is accepted on a `TraitItem::Fn` and an `ImplItem::Fn` (§4.3, the E1
  row), so a pristine trait with a contract is inside the grammar.

**Defect.**

1. **Refinement, unsound.** Pristine: `trait Tr { fn foo(&self) -> u32; }`,
   `impl Tr for S { fn foo(&self) -> u32 { 7 } }`, `fn g<T: Tr>(t: &T) ->
   u32 { t.foo() }`, `fn h(s: &S) -> u32 { g(s) }`. Overlay:
   `#[P::ensures(result@ < 5)]` on `Tr::foo`, on `g` and on `h`. The
   modules of `h` and `g` prove. The only failing goal is in
   `M_impl_Tr_for_S__foo__refines`. No module assumes that goal, so no span
   table names it; `h`'s closure is `{h, g}` and `h` is `PROVEN`, while
   `h(&S)` returns 7. With `ensures(result@ == 7)` on the impl, the impl's
   own module proves too. The same holds for a pristine `impl` of a `std`
   trait that `creusot-std` specifies (`Clone`, `PartialEq`, `Default`).
   `src/sudoers` is a parser built on traits, so this is the common case,
   not a corner.
2. **One key, two modules.** "Its key's module" is singular, and the span
   fallback of the mapping gives two modules for one span. Which one part
   4 (a) wants is not said; if the function module alone, the impl method's
   own row is `PROVEN` with its refinement open.
3. **Termination, same root.** A `check(terminates)` row claims total
   correctness (it does not cite `partial-correctness`). Its callees must
   carry `check(terminates)`, and their loop and recursion variants are
   goals of *their* modules (`validate/terminates.rs:76`, `:132-144`). A
   callee with no contract and no type invariant leaves no span in the
   caller, so its module is outside the closure and the claim rests on an
   unproved variant. C-V11's "a row whose callee has no contract fails"
   narrows this, but C-V11 finds callees by name in annotation text, not
   from a call graph.

**Proposed fix.** State the closure as *assumptions plus conformance*:

- The modules of a key are **all** modules whose header span is the key's
  span (the function module and its `__refines`); part 4 (a) asks for each.
- Every `*__refines.coma` the fresh translation writes has a status-0
  record before any row is `PROVEN` (package-wide; the translation writes
  none when the trait has no contract, `backend/traits.rs:26-28`, so the
  set is small), or name the narrower rule and prove it sound.
- A `check(terminates)` row needs a status-0 record, or a cited
  `TrustedTerminates` stub, for every function of the package that carries
  `check(terminates)` (the forms list gives the set), unless the spike
  finds a reading of the callees from the module (its `let <callee> … =
  any` declarations) that maps back to keys.
- Canaries, tool level: the `Tr`/`S`/`g`/`h` case fails `h`; a
  `check(terminates)` caller of a contract-less callee with a wrong loop
  variant fails. Add both shapes to S12.

## Should-fix

### 4S1 — A dependency for which Creusot writes no module fails every row that uses it

**Where.** Part 4 (b) ("every dependency in its closure either has a module
record meeting (a), or is a hatch"); C-V10 ("a `logic` item counts as
proved only when its own Coma module has a status-0 record").

**Evidence** *(pin)*. A logic function whose verification condition is
trivially true gets no module: `if wp.is_true() { return None; }`
(`backend/logic.rs:109-111`). The same for a trivial refinement
(`backend/traits.rs:26-28`) and a constant without contract
(`backend/program.rs:66-76`). In the cited fixture, `M_quux` names the span
of `NonNeg`'s `invariant` (`spans.coma:171`, `52 20 52 32`) and
`spans.coma` holds no module for it.

**Defect.** A non-recursive, contract-less definition is what K1's mirror,
every `impl View` and K2's `impl Invariant` are. Each is a dependency by
the span rule, is not a hatch, and has no `.coma` file to record. As
written, part 4 fails `quux`, and with it nearly every row of a campaign
(X2, §10.5).

**Proposed fix.** A dependency is discharged when it has a status-0 record,
is a cited hatch, **or the fresh translation of the scratch tree writes no
module whose header span lies in the item** (no goal exists). The absence
is read from the fresh translation, never from the records. One canary
each way: a definition-only predicate passes; deleting the record of a
lemma that has a module fails.

### 4S2 — The rule that places a span in an item is incomplete, and reads only one of the two places Creusot writes spans

**Where.** *What a module rests on* ("a span into a file of the scratch
tree lies inside one item, a program function located by
`functions.spans.tsv` (in or out of scope) or an item of a spec file");
§4.2 (`functions.spans.tsv`); S12, X6.

**Defect.**

- `rust-functions.sh` "keeps every function and method with a body under
  the scope" (§4.2), so `functions.spans.tsv` has no out-of-scope function
  and no bodiless trait method. A clause span of a `stub` outside `--dir`,
  or of an E1 on a `TraitItem::Fn`, lies in no listed item. A span in a
  pristine `const` or `static` initializer does neither. What the gate
  does with such a span is not said; skipping it reopens 3B1 for stubs
  (an uncited out-of-scope `#[trusted]` contract).
- *(pin)* A local logic item's declaration carries its definition span as
  an inline attribute, `predicate invariant_NonNeg [#"spans.rs" 51 4 51 30]`
  (`backend/signature.rs:158-162`, `spans.coma:171`), not as a `let%span`
  entry. The spec reads "the span table" only.
- S12 checks six shapes on the fixture. The property part 4 needs is
  universal ("every local item a module declares with a definition or a
  contract is named by a span"); six positive cases do not establish it,
  and X6 has no measurable threshold.

**Proposed fix.** `rust-functions.sh` writes the spans of every function of
the package, bodiless trait methods included, with an in-scope column; the
gate reads `let%span` entries and inline `[#…]` attributes; a span into the
scratch tree that lies in no function, no spec-file item and no type
definition **fails the row** (closed). S12 adds: a trait method contract, a
generic caller, an out-of-scope stub, a `const`, a definition-only
predicate; and, over every module of sudo-rs, the count of `axiom`
declarations and of `any [ return … ]` contracts that carry no span,
each classified. X6 passes only when that count is zero or each class has
a rule.

### 4S3 — A3 does not cover what the closure sends to it

**Where.** *What a module rests on* ("a span into `creusot-std` or `std` is
tool assumption A3"); §5.4 A3; the last row of the hatch table.

**Evidence** *(pin)*. A3 reads "the specifications `creusot-std` gives of
`std` items (its `extern_spec!`s and `View` impls)". `creusot-std/src`
holds 319 `#[trusted]` lines, 144 `logic(…opaque…)` and 215 law lines, most
in its own logic library (`logic/fmap.rs:43-66`: `FMap::empty`, `len_logic`,
`add` are `#[trusted] #[logic(opaque)]` with `ensures`). Its non-trusted
lemmas are proved upstream, not by the SDK build *(repo: `sdkcraft.yaml`
proves a smoke project only, `:129-156`)*. A spec file may `use` the
prelude (§4.3), so a row can rest on any of them.

**Defect.** The closure stops at every `creusot-std` span and names A3, but
A3 as worded is about `std` only. The ST and ALC would understate what a
`PROVEN` row trusts.

**Proposed fix.** Restate A3: every item of `creusot-std` at the stamped
digest, its trusted and opaque logic items, laws and axioms, its lemmas
(not re-proved by the SDK), and the Coma prelude the SDK ships. State how a
span is recognised as `creusot-std`'s (the SDK's source path in the stamp),
and that a span into any other dependency fails the row.

### 4S4 — `prove` and part 4 remove and rebuild the same scratch path, with no rule for two at once

**Where.** *The scratch tree* ("each **remove and rebuild** a scratch
tree … at one fixed path outside the project").

**Defect.** The path must be one (the `.coma` digests depend on it). A
`prove` of a unit runs for a long time; the bench runs the `baseline` gate
on a cadence, and the linter runs beside the loop. A gate that starts
during a `prove` deletes the tree under `why3find`; a `prove` that starts
during a gate changes the files the gate is hashing. The first makes
records void and proofs fail for no reason of the proof; the second can
compare a digest with a half-written translation.

**Proposed fix.** One exclusive lock on the scratch directory, held by
`prove` and by part 4 for their whole run; a gate that cannot take it
within a stated time exits with `banked: busy`, a result the bench reads
as "not evaluated", not as a failure. Or part 4 translates in a second
fixed path and Creusot runs with `--span-mode relative` in both (4N2).

## Nits

- **4N1** — Part 4 (a) asks each module record for the *current tree and
  patch digests*. Any edit of any patch then voids every record of the
  package, so the last `prove` is always the whole package without cache.
  The module's `.coma` digest against the fresh translation already binds
  the record to what was proved; say whether the tree digest is meant as a
  second lock or drop it from (a).
- **4N2** — `--span-mode relative` (`creusot-args/src/options.rs:13-16`;
  used by `spans.rs:1`) would make a `.coma` digest independent of the
  scratch path, and a record portable to the evaluator's host. The
  positive list forbids it without saying why.
- **4N3** — §5.1: "as `sdks.yml` publishes today". The workflow keeps the
  `.sdk` files as artifacts and a person runs `sdkcraft upload`
  (`.github/workflows/sdks.yml:5-8`); it builds on a push to `main` or by
  dispatch. Say who uploads in PR 4 and from which run.
- **4N4** — The last-statement rule refuses an E3 after a final `for`,
  `while` or `if` of a unit function (`{ for … { } P::proof_assert!(…); }`),
  a common place for an assertion, and no form can add the `;`. Sound, but
  count it in S8 and give the canary.
- **4N5** — E2-for: `(0..n).rev()` is refused (the receiver is a
  parenthesised range, not a place). It is as common as `enumerate()`; add
  it to the decided cases and to R5's count.
- **4N6** — The scratch tree is under `$HOME`, so a `$HOME/.cargo/config.toml`
  (when `CARGO_HOME` is the SDK's, as here) is an ancestor config and
  fails every record on a developer's host. And `env -i` keeps `PATH`
  without saying whose value; fix it to the SDK's.
- **4N7** — "The `proof.json` files … are kept": the scratch tree has no
  `verif/` at the start and is removed at the next run. Say where they are
  kept and whether the loop's `tree/verif/**/proof.json` seed the scratch
  run; without them a proof found in `tree/` may not be found again.
- **4N8** — C-V11's T17 case "a row whose callee has no contract fails":
  name the source of the callee set. The linter does not parse Rust and a
  method call cannot be resolved by name.

## Counts

Round 4: **1 blocker, 4 should-fix, 8 nits.** Of round 3's 16 findings, 15
are fixed (3S1, 3S2, 3S3, 3S5 and 3N1 to 3N10 wholly; 3S4 but for 4S4);
3B1 is fixed for the cases it named and its remainder is 4B1, 4S1, 4S2 and
4S3.

VERDICT: NEEDS-REVISION
