# Review of `design/rust-cc.md` — round 6

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `b039aa2`
(2399 lines, revision 6), on the branch `design/rust-cc`. Round 5 is
`git show f4b042b:design/rust-cc-review.md` (2 blockers, 4 should-fix, 7
nits). Two maintainer decisions are not reviewed: Creusot is the verifier,
and the package gate stays.

## What was read and verified

- `rust-cc.md`: the header, the summary, §1, §3, §4.1 to §4.7, §5, §8 to
  §11 and the review-5 appendix in full; §2, §6, §7 in part. Each round-5
  finding was checked against the text its appendix row points to.
- **Creusot at the pinned commit**, from a fresh shallow fetch of
  `f15b98593980ce264a681a275b204891d03e9608`. Read for this round:
  `creusot/src/translation.rs:36-100`; `backend.rs:172-194`;
  `backend/traits.rs` (whole); `translation/traits.rs:44-175`;
  `translation/specification.rs:355-445`; `validate/traits.rs:40-178`;
  `translation/function/terminator.rs:60-100`;
  `creusot-std-proc/src/creusot.rs:44-200` (by search);
  `creusot-std/src/std/cmp.rs:1-70`, `std/clone.rs:1-30`,
  `std/iter.rs:100-150`, `std/convert.rs` (the trait block),
  `std/fmt.rs` (by search), `logic/ord.rs:128-158`, `lib.rs:470-484`;
  `tests/should_fail/bug/2254.{rs,stderr}`, `2040.{rs,stderr}`.
- **Run, not only read**: the regex of §5.1 with `grep -rE` over
  `creusot-std/src` at the pin, and counts of every attribute spelling in
  that tree (6S3).
- In this repository (read-only):
  `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md:28-33`,
  `:1450-1470`.
- No Creusot, no `cargo`, no rustdoc and no syn were run. No sudo-rs
  source was available; what is said of it is marked *(assumed)*.

**Marks.** *(pin)*: read or counted in Creusot's source at `f15b985`, with
its `path:line`. *(repo)*: in this repository. *(known)*: documented
behaviour of Rust or cargo, from memory. *(assumed)*: my reasoning or
recollection, not executed.

**What the reading confirms** *(pin)*.

- *`#[trusted] #[requires(false)]` is sound for callers, and not vacuous.*
  A trusted function writes no module (`translation.rs:37-39`) and its
  contract is what callers see. A caller's module then holds the goal
  `false` at the call: it gets exit status 0 only when the call is
  unreachable under the caller's own precondition, and a non-zero status
  otherwise. No caller is proved vacuously; a caller that reaches it fails.
  That is the C outcome in rows (C's wait is transitive by its own rule,
  `overlay-ledgers.md:1464`), with two differences the note states (a
  caller loses its module; a trait blocks all) and one it does not (6S2).
- *A trusted impl method keeps its `__refines`.* `lower_impl` iterates the
  impl's refinements with no test of the item's trust
  (`backend/traits.rs:14-15`; `translation/traits.rs:57-90`); only the impl
  is filtered (`translation.rs:88-95`). `#[trusted]` on an impl method is
  not refused (`validate/traits.rs:70-76` tests the impl).
- *The refinement goal* is `trait_pre ==> impl_pre && (impl_post ==>
  trait_post)` (`translation/traits.rs:150-163`), and no module is written
  when a trait precondition is the literal `false` or the goal is the
  literal `true` (`backend/traits.rs:26-28`). See 6N1.
- *The regex total.* The regex of §5.1 gives 873 lines at the pin, 325 of
  them `#[trusted`, 105 `#[builtin(`, 97 `extern_spec!`. No `macro_rules!`
  body of `creusot-std/src` assembles an attribute from a fragment (no
  `#[$…]`, no `:meta` matcher). The other two counts, and what the regex
  misses, are 6S3.

## Round-5 findings: are they answered

| Finding | Status in revision 6 |
|---|---|
| 5B1 E1m assumes more than its row | **fixed**: E1m is gone, impls write their `__refines`, the invariant assumption is stated (rule 6). Withdrawing E1m removes the one thing that silenced Creusot's impl validation: **6S1** |
| 5B2 no exit for a wrong function | **fixed**, and sound for callers that have a module (above). Callers that have none are not found: **6S2**. Wording: 6N1, 6N5 |
| 5S1 the "cannot prove" exit | **fixed as to evidence** (rule 5, the probe record). The bound is an acceptance sentence, not a gate, and its terms are undefined: **6S4**; 6N3 |
| 5S2 key-to-module spans | **fixed**: mapped through the patch, by the parser; head column and base left to S12(a), which is the right place |
| 5S3 `open-goal` | **fixed**: person-only, goal digest, X7 with contracts. X7's premise about derived `PartialEq` is wrong at the pin: 6S1 |
| 5S4 the trusted list | **partly**: the list is now producible, but the regex misses spellings that are in the tree, and two of the five counts the note gives are not the regex's: **6S3** |
| 5N1 to 5N7 | fixed as the appendix says |

## Blockers

None. The two mechanisms this round adds are sound where they apply, and
no step is impossible to build. What remains is a false premise about the
pinned tool (6S1), a hole in a wait (6S2), a list that is incomplete at the
pin (6S3) and an undefined bound (6S4). None lets a row be `PROVEN` over an
assumption that no row or ST line states.

## Should-fix

### 6S1 — A `PartialEq`, `PartialOrd`, `Ord` or `Iterator` impl is a fatal validation error at the pin, not an open `__refines`; with E1m gone no form the note names removes it

**Where.** §4.4 *Out-of-scope module rows* ("a derived `PartialEq` of an
out-of-scope type, whose `__refines` … cannot be proved"); §11.1 X7 ("their
`__refines` against `creusot-std`'s contract is open at the baseline"), S1
("pristine sudo-rs plus the one `Cargo.toml` line"), X1b ("every S1 error …
is on a `fn`, a `struct` or an `enum` and removed by an E1 `trusted`");
§4.3 *In a file the patch creates* (the four spec traits).

**Evidence** *(pin)*.

- `creusot-std` specifies these traits with added bounds: `trait
  PartialEq<Rhs: … DeepModel<…>>: DeepModel` (`std/cmp.rs:13`),
  `PartialOrd … : DeepModel<DeepModelTy: PartialOrdLogic>` (`:23-24`), `Ord:
  DeepModel<DeepModelTy: OrdLogic>` (`:62`), `Iterator: IteratorSpec`
  (`std/iter.rs:119`), and `Borrow`, `ExactSizeIterator`,
  `DoubleEndedIterator`, `RangeBounds` likewise.
- `validate_impls` checks those bounds for **every local trait impl**,
  derived or written, unless the impl is a trusted item
  (`validate/traits.rs:52-54`, `:168-175`,
  `translation/traits.rs:96-117`); an unmet bound is a rustc error, and
  validation errors abort before any module is written
  (`translation.rs:64-65`).
- Creusot's own test: `tests/should_fail/bug/2254.rs` is an `impl
  PartialEq for ArrayVec<T>` with no `DeepModel`, and its `.stderr` is
  `error[E0277]: the trait bound ArrayVec<T>: DeepModel is not satisfied`
  on `fn eq`. `bug/2040` is the same at a call `x == x` with `T: Eq`
  (`terminator.rs:77-84`, fatal).
- An impl is trusted only through `#[trusted]` on the impl, which is
  refused for an untrusted trait (`validate/traits.rs:70-76`), or on an
  enclosing `mod`: revision 5's E1m, now withdrawn. `#[trusted]` on the
  method or on the type does not make the impl trusted
  (`backend.rs:174-192`).

**Defect.** Review 5 and revision 6 both treat such an impl as a module
that stays open. At the pin it stops the translation of the whole package,
in or out of scope. Three consequences:

1. S1 and X7's first measurement ("with no contract") cannot run on any
   crate that has one `PartialEq` impl of its own type.
2. X1b fails as written: the error is not on a `fn`, `struct` or `enum`
   and no E1 removes it. The note's answer to a failed X1b is to change
   the target; the extracted scope crate and any other crate fail the same
   way.
3. For the comparison traits a remedy exists in the grammar and is not
   named: an `impl ::creusot_std::model::DeepModel for T` in a spec file
   (unconditional in `T`'s parameters: `2040` shows a `T: PartialEq` bound
   gives no `T: DeepModel`). Then, and only then, the `__refines` of §4.4
   exists. For `Iterator` no remedy exists: `IteratorSpec`, `OrdLogic` and
   `PartialOrdLogic` are not among the four traits a spec file may
   implement.

Soundness is not at stake: a `DeepModel` is a definition, and the
`__refines` it uncovers is a counted module.

**Proposed fix.**

- State the behaviour in §4.4 and X7, citing `validate/traits.rs:168-175`.
- `creusot-overlay.sh init` lists every local impl of a trait whose
  `creusot-std` specification adds a bound, and the loop writes the
  `DeepModel` each needs before the first translation. S1 is run on
  pristine sudo-rs plus those impls; X1b names them as a third remedy.
- Decide `Iterator`: add `IteratorSpec` (with `ExactSizeIteratorSpec`,
  `DoubleEndedIteratorSpec`) and the two order-logic traits to the
  spec-file list, their laws being lemmas with modules; or say that a
  package with a local `impl Iterator` fails X1b.
- Each in-scope derived `PartialEq` then gives one `open-goal` (a person's
  decision) against X7's cap of 10. S8 counts them, and the local
  `Iterator` impls, before X7 is judged.
- Spike check, named: **S1(b)**, the fixture gains a derived `PartialEq`,
  a written `PartialOrd` and a local `impl Iterator`; the E0277 and its
  removal by the spec-file impl are recorded.

### 6S2 — The wait on a `VIOLATION` is computed by the prover only for callers that have a module

**Where.** §4.3 *A violation* ("every caller that reaches it fails … needs
no call graph"; "A caller that does reach it is filed the same way");
*Banked runs*, exits (3) and (6); §4.4 *Out-of-scope module rows*; §4.5
C-V15.

**Evidence.** *(pin)* A trusted function's body is not translated
(`translation.rs:37-39`), so a call inside it is no goal. *(repo)* C
computes the wait by names over every row's text
(`overlay-ledgers.md:1450-1457`).

**Defect.** Three callers of a function filed `requires(false)` produce no
failing module, and the note has no rule for them:

1. An in-scope `cannot-prove` or `cannot-translate` stub whose body calls
   it. Its model contract stays assumed, and its callers stay `PROVEN`
   "under" it, although the campaign holds a finding against a function
   that contract rests on.
2. An out-of-scope `#[trusted]` stub whose body calls it: the same.
3. A module no form reaches (derived or macro-built) that calls it. Its
   goal digest changes, and for an out-of-scope one the loop may re-file
   the `stub` module row on its own: the row then assumes a goal `false`,
   that is, that the call is never reached.

The reverse abuse is also open: C-V15 lets the loop file any function
`requires(false)` with `OPEN` and `waits: FI-<n>`, without showing that it
reaches the violation. It cannot make a row proved, but it takes a hard
function off the frontier with no probe record and outside the `in-scope
trusted` count.

**Proposed fix.** Use the callee names `awp-rust-erase forms` already
prints for C-V11.

- A `#[trusted]` function whose body names a `VIOLATION` key (last path
  component, as C-V11) fails C-V15 unless it is filed `requires(false)`
  with `waits: FI-<n>`, or its row's `notes` say why the call is
  unreachable; the ST lists the second kind.
- A `stub` module row is refused when its module's text carries a call to
  a function whose precondition is the literal `false`.
- An `OPEN` row with `waits: FI-<n>` cites a `prove-probe` record of its
  key, non-zero, and its body names a key filed for that `FI-<n>`.
- Canary for §10.3 (x): a `cannot-prove` stub that calls a filed mutant;
  its caller's row is not `PROVEN`.

### 6S3 — The regex of §5.1 misses trusted, opaque, law and builtin occurrences that are in the tree, and two of the note's five counts are not the regex's

**Where.** §5.1 (the regex; "873 lines (325 `#[trusted`, 144
`logic(opaque`, 212 law attributes, 105 `#[builtin(`, 97 `extern_spec!`)");
§5.4 A3 ("its trusted, opaque, law, builtin and `extern_spec!` occurrences
are listed"); §11.1 X6.

**Evidence** *(pin; counted with `grep -rE` over `creusot-std/src`)*. The
regex gives 873 lines: 325 + **140** `#[logic(opaque)]` + **206**
`#[logic(law)]` + 0 `#[law` + 105 + 97. The note's five figures add to
883. Lines in the same classes that the regex does not match:

| Spelling | Count | Example |
|---|---|---|
| `#[logic(opaque, prophetic)]` | 4 | `std/thread.rs:21`, `ghost/lifetime_logic.rs:204` |
| `#[logic(law, prophetic)]` | 6 | `std/iter.rs:43`, `std/iter/chain.rs:75` |
| `#[opaque]`, the documented synonym (`lib.rs:476`), also on abstract types | 24 | `logic/fmap.rs:31`, `std/ptr.rs:829` |
| `#[::creusot_std::macros::logic(law)]` in a `macro_rules!` body | 3 | `logic/ord.rs:140`, `:146`, `:154` |
| `#[cfg_attr(target_pointer_width = "…", builtin(…))]` | 12 | `std/slice.rs:42-44`, `std/ptr.rs:165-167` |
| `#[intrinsic("…")]`, an item Creusot gives a meaning by name | 60 | `resolve.rs:10`, `snapshot.rs:33` |
| `#[creusot::trusted_trivial_if_param_trivial]` (`ty_inv.rs:45`, `resolve.rs:36` skip an obligation on it) | 25 | `invariant.rs:88` |

So 144 and 212 are counts of a looser pattern, and 49 occurrences of
exactly the kinds A3 says are listed are absent, the 3 in `logic/ord.rs`
standing for one law set per type the macro is used on.

**Defect.** The pin is sound without the list (the stamp digests the
source tree, and A3 trusts all of it). But the list is what the ST and ALC
cite and what a bump diffs, and it is described as complete for five
kinds. A bump that adds a `#[opaque]` type or a `#[logic(law, prophetic)]`
shows nothing in the diff the reading is told to read. The "kind by hand"
step only labels matched lines; nothing adds a missed one.

**Proposed fix.** One wider pattern, for example every line that holds an
attribute opener `#[` or `#![` and one of the words `trusted`, `opaque`,
`law`, `builtin`, `intrinsic`, plus `extern_spec`; kinds gain `intrinsic`
and `trivial-if-param`. Give the counts the pattern prints, and have X6
check all of them, not three.

Across macro expansion the text search is the right tool (it sees macro
bodies and `extern_spec!` inputs), with one thing only a run can settle,
so it is a spike check and not a finding: **X6(b)**, expand `creusot-std`
under `cfg(creusot)` (`-Zunpretty=expanded` through `creusot-rustc`), count
the `creusot::decl::trusted`, `decl::opaque`, `decl::law`,
`creusot::builtin` and `creusot::intrinsic` attributes, and require each
to come from a listed line: directly, or through a listed line inside the
`macro_rules!` or the proc macro that emitted it
(`creusot-std-proc/src/creusot.rs:51`, `:105-107`, `:140`, `:187`, `:197`;
`creusot/logic.rs:378`). An expanded occurrence with no listed source
fails X6.

### 6S4 — The 25% floor is not a gate, and its numerator and denominator are not defined

**Where.** §4.3, stub discipline rule 5 ("§10.5 asks that at least 25% of
the in-scope keys be `VERIFIED` untrusted"); §10.5 item 2; §4.5 C-V18.

**Defect.** The floor is the only bound on the loop-writable in-scope
`cannot-prove` stubs, whose evidence is one failed probe (weaker than C's
ceiling, as the note says). As written:

1. It is a sentence of the acceptance of the feature, checked once on
   sudo-rs. No campaign gate reads it: C-V18 prints `in-scope trusted: <k>
   of <n>` and fails nothing.
2. `VERIFIED` is "every module of its key has a status-0 record". A key
   with no contract counts, and so does a key proved under five
   `cannot-prove` stubs. The share is by key, so trusting the few
   functions that hold the logic and proving the accessors meets it.
3. The denominator is unstated: keys in `functions-excluded.txt`
   (derived), `cannot-translate` keys, and keys filed `requires(false)`
   (a `VIOLATION`, or `OPEN` waiting on one). If the last count, a defect
   found in a central helper pushes every transitive caller below the
   floor, and the run fails acceptance for having found it; 5B2's point
   again, at the floor.

**Proposed fix.** Define it once, in C-V18: numerator, the in-scope keys
that have a contract row in the catalogue, are untrusted and `VERIFIED`;
denominator, the in-scope keys of `functions.txt` minus those filed for an
`FI-<n>`. The linter prints the share and the same share over keys that
cite no `cannot-prove` stub. Below 25% the overlay gate fails, or (the
maintainer's choice) each `cannot-prove` beyond the share is an `H10.<n>`
a person decides. State which.

## Nits

- **6N1** — *A violation, through a trait*: "a trait whose method has a
  contract". At the pin the `__refines` of a method filed `requires(false)`
  is written and open for **any** trait method whose precondition is not
  the literal `false`, a local trait with no contract included
  (`translation/traits.rs:150-163`, `backend/traits.rs:26-28`). The gate
  stays closed either way; correct the sentence and add a contract-less
  trait to canary (ix). A finer filing exists for an in-scope trait: put
  `#[P::requires(false)]` on the trait method as well; every refinement of
  it is then skipped (`:26`) and callers through the trait fail by the
  prover, so only they are blocked. Spike check **S7(b)** confirms it;
  **S8** counts the in-scope keys that are trait impl methods (the
  sudoers parser is built on traits *(assumed)*, so "blocks every row"
  may be the usual case there).
- **6N2** — *Through a trait*: "until the code or the scope changes". A
  narrower `--dir` does not remove the module (out-of-scope code is
  counted); it turns the method into an out-of-scope stub whose contract
  must refine the trait's, the statement `FI-<n>` refutes. Say that a
  function with an `FI-<n>` gets no `stub` row.
- **6N3** — Rule 5, the probe: say that the translation of the probe tree
  succeeded and the non-zero status is the proof stage's; and when a probe
  is void (the stub's contract or a callee's contract changed), since part
  4 cannot compare its `.coma` digest with a fresh translation in which
  the function is trusted.
- **6N4** — A literal or unsatisfiable `requires` on an untrusted key
  proves its module vacuously, and the key counts as `VERIFIED`. C-V15's
  literal-`false` test should read every E1, not only stubs; S7 can say
  whether a twin (`proof_assert!(false)` at the head of the body, which
  must stay unproved) is cheap enough to run per key.
- **6N5** — A caller filed `requires(false)` loses its clauses from the
  patch, where C keeps `VERIFIED` (`overlay-ledgers.md:1464-1468`). Say
  where the removed clauses are kept for the day the code is fixed.
- **6N6** — §7.3 and the PR 5 row of §11 still say "the two `tcb.tsv`
  kinds"; §4.4 adds three.
- **6N7** — §11.1 X7 counts the derived `PartialEq` and `PartialOrd`
  refinements apart. Count every module of a built-in derive apart, by
  trait: the derived `fmt` rests on `creusot-std`'s `Formatter`
  specifications (`std/fmt.rs:6-111`) and the derived `clone` on each
  field's, so whether they prove is the spike's to measure.

## What only the spike can settle

Named here so that none is read as a blocker: S1(b) (6S1), X6(b) (6S3),
S7(b) and the S8 count of trait impl keys (6N1), the X7 count per derive
(6N7), and, as before, S12(a) and (d). The four should-fix items are text
changes to this note; none waits for the spike.

## Counts

Round 6: **0 blockers, 4 should-fix, 7 nits.** Of round 5's 13 findings,
11 are fixed (5B1, 5B2, 5S2, 5S3, 5N1 to 5N7); 5S1's remainder is 6S4 and
5S4's is 6S3. 6S1 follows from the withdrawal of E1m; 6S2 from the new
filing of a violation.

VERDICT: NEEDS-REVISION
