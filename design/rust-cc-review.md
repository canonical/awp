# Review of `design/rust-cc.md` — round 2

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `c7bf46e`
(1055 lines, revision 2), on the branch `design/rust-cc`. Round 1 is
`git show cf02036:design/rust-cc-review.md` (3 blockers, 13 should-fix,
9 nits). The choice of Creusot as the verifier is a maintainer's decision
and is not reviewed.

## What was read and verified

- The whole of `rust-cc.md` and the round-1 review, finding by finding
  against the appendix.
- In this repository (read-only): `auto-wp.py:300-310` (the refusal);
  `templates/common/tools/bin/cc-lint.sh:2488-2508` (`PROVER_IDENT`,
  `project_language`); `templates/c/commands/cc.md` (flags, `:63-65` scope,
  every line naming ACSL, Frama-C, ctags); `templates/c/tools/bin/`
  (`cc-baseline-verify.sh:66-67`, `:494-525`, `cc-run-options.txt`);
  `templates/c/skills/model-acsl-monitoring/SKILL.md:136-146` and
  `references/overlay-ledgers.md` (`:77-94`, the C-V table `:503-522`,
  `:1490-1516`); `templates/rust/skills/creusot/SKILL.md` (`:92-100`,
  `:180-202`, `:312-326`); the `getting-better/` notes the spec cites;
  `templates/rust/skills/time-loop/SKILL.md:128`, `:289-293`, `:329`;
  `tests/rust/install-test.sh:1-63`; `design/sudo-rs-test.md:30-50`;
  `design/intent-approval-gate.md:255-263`.
- In the bench (outside this repository, read-only):
  `config/skills/sl-awp-test/references/drivers.md:24-77`,
  `acceptance.md:23`, `:940-985` (Q56, A72).
- Upstream Creusot, **at `master` on 2026-12-30, not at `f15b985`**:
  `creusot-std-proc/src/creusot/invariant.rs` and
  `creusot-std-proc/src/creusot.rs`, read through a web fetch.
- No Creusot was run. No sudo-rs source is in the repository.

**Marks on Creusot facts in this review.** *(repo)*: recorded in this
repository, with its path. *(master)*: read in upstream `master` today, so
*assumed* at the pinned `f15b985`. *(assumed)*: my recollection, not
checked. *(known)*: rustc's or Rust's documented behaviour.

## Round-1 findings: are they fixed

| Finding | Status in revision 2 |
|---|---|
| 1B1 erasure list incomplete | fixed in shape (closed grammar, E4, `__awp_spec.rs`); the positions of the forms are not yet decidable by the gate as described: 2S2 |
| 1B2 token equality unsound | **partly**: the `use`/prelude channel is closed (N1, N2, full paths). Two channels remain: the names the annotation macros bind themselves (2B1), and attribute and derive macros as macro input (2S1) |
| 1B3 in-place annotation unverified | fixed as a plan (whole-package translation, `stub` rows, spike with exit criteria); the exit criteria have defects: 2S5 |
| 1S1 banked runs | fixed in design; rests on unmarked Creusot facts: 2S6 |
| 1S2, 1S3, 1S5, 1S7, 1S9, 1S10, 1S11, 1S13 | fixed |
| 1S4 escape hatches | fixed, except `#[trusted(…)]` with arguments (2S3) and the discipline of a stub's contract (2S4) |
| 1S6 compiler-side test | the wrong test is dropped, but assumption A2 that replaces it is false as worded: 2B1 |
| 1S8 `creusot-launch` | fixed (none in version 1) |
| 1S12 lift after the evaluation speaks Rust | fixed for the lift; the tests placed before the lift cannot run: 2S7 |
| 1N1 to 1N9 | fixed |

## Blocker

### 2B1 — The annotation macros bind names and rewrite loops: A2 is false as worded, N1 misses a capture, and X3 stops the design for the wrong reason

**Where.** §4.3 table, row *The annotation macros themselves*; §4.3 *Why
this is sound by construction*; §5.4 A2; §11.1 S5 and X3; form E2.

**Defect.** The soundness argument says each form binds only `__awp_`
names, and delegates the macros to A2: "the attribute macros of
`creusot-std` leave the tokens of the item they annotate unchanged". For
E2 this is not what Creusot does.

**Evidence.**

- *(master)* `desugar_for` in `creusot-std-proc/src/creusot/invariant.rs`
  rewrites an annotated `for` loop into
  `match IntoIterator::into_iter(e) { mut iter => { let iter_old = snapshot!{…}; let mut produced; loop { … match Iterator::next(&mut iter) { None => break, Some(elem) => { let pat = elem; body } } } } }`.
  The identifiers `iter`, `iter_old` and `produced` are made with
  `Ident::new(…, for_span)`, the span of the user's `for` token, so they
  have the hygiene of the user's code and are in scope in the pristine
  body. Only the element binding uses `def_site`.
- *(repo)* `templates/rust/skills/creusot/SKILL.md:184-189` records that
  an invariant names `produced`: the name must be visible to user tokens.
- *(master)* `while_to_loop` rewrites `while c b` into
  `loop { if c b else { break; } }`, and each invariant is inserted as a
  `let _ = #[creusot::spec] || { … };` statement in the loop body.
- *(assumed)* `requires` and `ensures` also insert spec closures in the
  function body.

**Consequences.**

1. **A capture N1 does not see.** A pristine body under an E2 `for` that
   uses an outer variable named `iter`, `iter_old` or `produced` resolves
   it to the macro's binding in the program Creusot analyses.
   `let mut iter = a.iter(); for x in b { iter.next(); }` with an E2 on
   the loop type-checks when the two iterators have the same type, and
   then advances the loop's own iterator. The erased text equals the
   pristine text, the gate passes, and the proof is about another program.
   `iter` is a common name.
2. **S5 fails on every `for` and `while`** (the item's tokens do change),
   and X3 then says "the faithfulness design does not hold". The spike
   would stop the design on a property the design does not need.
3. The fallback of §11.1 (the extracted scope crate) uses the same macros
   and has the same defect.

**Proposed fix.**

- Restate A2: under `cfg(creusot)` the expansion is the pristine item
  plus a closed set of inserted spec statements (`#[creusot::spec…]`
  closures, snapshots), and for loops a desugaring equivalent to rustc's.
  Say that the equivalence of the desugaring is trusted of the tool.
- Add name rule **N3**: the names each form's macro binds with user
  hygiene are generated from the macro expansions at the stamp (S5 lists
  them). The gate fails an E2 on a `for` when the enclosing function, or
  any macro it invokes, holds one of them as an identifier. Add canary T7
  (the `iter.next()` example).
- Rewrite S5 as two checks. (a) The expansion of each form on the
  fixture, with the inserted names and statements listed. (b) For each
  fixture function, the MIR of the pristine function and of the annotated
  one (both on the SDK's nightly, which accepts `-Z`) are equal once the
  spec closures are removed. Consider (b) as a gate over the campaign's
  functions too: it replaces a trust in A2 by a check, and it compares the
  right pair (1S6 objected to the pair, not to checking).
- X3: "S5(a) gives a closed list, S5(b) passes".

## Should-fix

### 2S1 — Attribute and derive macros are macro input too; T4 covers only `name!(…)`

**Where.** §4.3 table, row *Macro input*; E1; trap T4; §1.2.

**Defect.** "No form inside the delimiters of a macro invocation" does
not cover the two other kinds of macro. *(known)* An attribute macro
receives the item with its other attributes, and a derive receives the
item with all its attributes. So:

- E1 `#[P::trusted]` on a `struct` that has `#[derive(…)]` changes the
  input of each derive. A built-in derive ignores it; a derive of a
  dependency may not.
- E1 on a `fn` that carries a pristine attribute macro (`#[test]`-like, a
  tracing or dispatch macro): depending on the order, the pristine macro
  sees the Creusot attribute, or Creusot's macro sees and re-emits the
  pristine one. Either can change the program.
- A pristine `#[cfg_attr(…, …)]` on the item interacts the same way.

The claim "closed by construction" does not hold for these items.

**Proposed fix.** E1 is allowed only on an item whose pristine attributes
all belong to a fixed list of inert built-in attributes (`doc`, `inline`,
`must_use`, `allow`/`warn`/`deny`, `cold`, `track_caller`, …) plus
`derive` of built-in traits only; the form sits after them. Any other
pristine attribute on the item fails the gate, and the function is
`TOOL-LIMIT`. Add both abuses to T4. Add a spike check: built-in derives
at the nightly ignore the Creusot attributes.

### 2S2 — The gate is described as a lexer, but every form is defined by a syntactic position

**Where.** §4.3 *The grammar* ("lexes both texts as Rust tokens"), the
*Where* column of E1 to E7, §7.2 `rust_tokens.py`, §10.1 ("the gate's
lexer and grammar, which need no Creusot").

**Defect.** "On a `fn` item", "a statement position of a block", "the
last item of a module", "outside a macro invocation", "the head of a
file" are parser notions. The spec does not say how a token-level tool
decides them, so the gate is not implementable as written, and its
soundness depends on that missing part. Two concrete cases:

- **Tail position.** `{ if c { a() } else { b() } }` plus
  `P::proof_assert!(…);` after the `if` still parses *(known)*: the tail
  expression becomes a statement. In editions before 2024 the temporaries
  of a tail expression are dropped after the block's locals, those of a
  statement before *(known)*: the drop order changes. sudo-rs is edition
  2024 (`design/sudo-rs-test.md:36`), other crates are not.
- **Closures.** §4.2 says "a contract on a closure is part of that
  function's row", but E1 allows a contract on a `fn` only.

**Proposed fix.** Define each position on the token tree (matched
delimiters), and state it in the grammar: E1 is an attribute followed by
attributes of the inert list, a visibility, qualifiers and `fn`; E3 and
E4 are accepted only when the previous token is `;` or `{` (never after
`}`, which removes the tail case); E5 is followed by the end of the file
or the module's closing brace; a macro invocation is `path ! delimiter`
and `macro_rules! name delimiter`. Say what happens when rustc and the
gate disagree: the tree is also built by `cargo creusot`, so a form the
gate accepted in a place rustc refuses fails there. Decide closures: a
form E1c, or no closure contract in version 1.

### 2S3 — `#[trusted(…)]` with arguments is accepted by E1 and absent from the hatch table

**Where.** E1 ("`trusted` … with its balanced argument"); §4.3
*Termination*; §4.5 hatch table.

**Evidence.** *(master)* `trusted` in `creusot-std-proc/src/creusot.rs`
accepts `ghost`, `terminates` and `positive(…)`, giving
`#[creusot::decl::trusted_terminates]` and others.

**Defect.** `#[P::trusted(terminates)]` asserts termination with no
proof. The termination rule (`check(terminates)` and callees that carry
it) is then met by an assumption no row names. E1 erases any balanced
argument, and the table lists only the bare `#[trusted]`.

**Proposed fix.** E1 fixes the argument of each name from the generated
list: `trusted` takes none in version 1 (or each argument is a hatch-table
row with a kind; `terminates` an `idealization` row cited by every caller
under `check(terminates)`). Add S3: the argument forms of each attribute
at the stamp. One canary.

### 2S4 — A stub's contract has less discipline than under C, and the kind of a `#[trusted]` is not decided mechanically

**Where.** §4.3 *Out-of-scope code*; §4.4; §4.5 C-V11, C-V15 and the
hatch table.

**Defect.** Loop-writable `stub` rows are the C rule, and that part is
consistent. But C bounds what a stub may say, and the Rust reading drops
the bounds:

- C: the contract of a stub holds explicit `assigns`, `exits` and
  `terminates` (`overlay-ledgers.md:1495-1497`, C-V15), and step 3
  "never writes a stub that says more" than the callee's model contract;
  it writes a gap document (`:1503-1507`). Rust: nothing on the final
  value of each `&mut` argument, nothing on panics, and no bound on an
  `ensures` the loop writes on a same-package function. A
  `#[trusted] #[ensures(false)]` out-of-scope callee makes every caller
  proof after the call vacuous, under a row the loop wrote alone.
- C: a caller of a `TOOL-LIMIT` callee cites that callee's catalogue id
  in its `tcb` cell (C-V3, C-V11). The Rust reading of C-V11 does not say
  that a `PROVEN` row calling an in-scope `#[trusted]` "Creusot cannot
  translate" function reads "proved under" it.
- The kinds `unsafe` (person-only) and `stub` (loop-writable) for an
  in-scope `#[trusted]` differ by a claim ("holds `unsafe`" or "cannot be
  translated"). Creusot refuses most `unsafe` code, so the loop can file
  an `unsafe` function as untranslatable and skip the person. Nothing
  says the lint decides.
- Nothing asks for the evidence that a function cannot be translated.

**Proposed fix.** (a) C-V15 for Rust: a `stub` contract states the final
value of each `&mut` argument or says "unspecified", and its `statement`
says whether it may panic. (b) The rule "never more than the model
contract; otherwise a gap document" is carried into
`model-creusot-sl`. (c) C-V11 for Rust: a caller of an in-scope
`#[trusted]` function cites its row. (d) The lint decides the kind: an
`unsafe` token in the function's span (from `functions.spans.tsv`) forces
kind `unsafe`. (e) An in-scope "cannot translate" row cites the banked
Creusot error of the function without its `#[trusted]`. (f) Say who reads
the stub contracts: Gate Φ's review of a stub (`overlay-ledgers.md:961`)
kept for Rust.

### 2S5 — Exit criteria X1 and X2: an incoherent failure path, and items no form can trust

**Where.** §11.1 X1, X2, *When a criterion fails*; §4.3 *Out-of-scope
code*.

**Defect.**

- X1 caps the `#[trusted]` outside `src/sudoers` at 60. When X1 fails,
  the first answer is "a narrower `--dir` inside sudo-rs". A narrower
  scope leaves the out-of-scope count unchanged or raises it. The answer
  cannot repair that half of X1.
- *(repo)* `design/sudo-rs-test.md:46-48`: sudo-rs "has a lot of FFI that
  Creusot cannot model (PAM, `exec`, terminals)", in 91 files. The cap of
  60 is likely to fail on the first target, and no reason is given for
  60, 10%, 20 or 25%.
- E1 `trusted` applies to a `fn`, a `struct` or an `enum`. *(assumed)*
  Creusot can also refuse a `static`, a `const` initializer, a closure
  outside a function, a trait's default method or an `impl`; and a
  function a macro builds cannot be annotated (T4). One such item aborts
  the whole translation *(repo: the `println!` note)*, and no form
  removes the error. X1 does not name this case.

**Proposed fix.** Split X1: X1a (in scope, the 10%), X1b (out of scope).
When X1b fails or an untranslatable item has no form, the answer is the
extracted scope crate (today reserved for X3, X4, X6) or another crate,
not a narrower `--dir`. S1 reports the errors by kind of item (function,
macro-built function, other). State the reason for each threshold, or
replace the cap of 60 by "every one a `stub` row with `where_used`", which
is what the design needs.

### 2S6 — Banked runs rest on Creusot facts that carry no mark and no spike check

**Where.** §4.3 *Banked runs*; C-V18; the claim of the header ("every
statement about Creusot carries one of three marks").

**Defect.** Unmarked, and in none of S1 to S11:

- that the output of `cargo creusot prove` has "one result line per
  function and goal (`valid`, the prover, its time)". *(assumed)*
  why3find prints a summary per file or theory. The C gate reads a
  machine report (`-wp-report-json`, `cc-baseline-verify.sh:66-67`); the
  Rust one would parse text of a development version;
- that `prove <unit>` can select the functions of one `.rs` file;
- the mapping from a rustdoc key (generic arguments, trait impls, §4.2)
  to the name Creusot gives the function's Coma module. Part 4 needs it
  for "a function of the row … listed with every goal valid".

Also, C has a positive list of what a banked run may hold
(`cc-run-options.txt`, read by C-V18). The Rust record keeps "the
argument vector" with no list: `RUSTFLAGS`, an extra `--cfg`, a
`.cargo/config.toml` of the tree, or a `why3find.json` time limit change
the analysed program or the meaning of `valid`.

**Proposed fix.** Add S12 (the output format, the per-function result,
the key-to-module mapping, the selection by unit) and put it in X2. Add a
positive list of arguments and of environment variables for
`creusot-overlay.sh prove`, with the digest of `.cargo/config.toml` in
the record. If the output is not per goal, use the `proof.json` written
by that fresh `--no-cache` run, bound by digest in the same record.

### 2S7 — Tests placed before the lift need a project the generator refuses

**Where.** §11 PR 5 ("level 1 and level 2", "still refused"), PR 6 ("the
level-3 toy test; then lift the refusal"); §10.1, §10.2, §10.4.

**Evidence.** `tests/rust/install-test.sh:57` generates the project with
`auto-wp.py --rust …`. R2.x for `--driver cc` and `cc-toy-test.sh` need
`--rust --driver cc`, which exits 2 until the last step of PR 6. The
`test_auto_wp.py` cases "`--rust --driver cc` is accepted" cannot be in
PR 5 either.

**Proposed fix.** One of: a test-only switch that the tests set and no
document names (and a level-1 test that it is absent from the help); or
move level 2, level 3 and the acceptance tests of `test_auto_wp.py` into
PR 6, as its first commits, with the lift in the same PR before them.
State which tests each PR runs.

### 2S8 — The identity route stops at the project: the Store and the bench's stamp check have no Rust reading

**Where.** §5.1, §8, §10.2, §11 PR 3.

**Defect.**

- The pins equal the stamp of an SDK built with the new step 6. Level 2
  expects the identity line "with the Store SDK" (§10.2), and the first
  campaign needs it. No PR publishes that SDK revision, and nothing says
  what happens meanwhile: every Rust `cc` run holds `tool-identity:DIRTY`
  or `UNKNOWN`.
- The bench checks the Frama-C stamp at resolve time, refuses a mismatch
  (`refused (framac-stamp)`), and accepts a locally built SDK with
  `--framac-sdk=<file>`, which it refuses for a Rust example
  (`acceptance.md:940-985`, Q56, A72). §8 lists none of this for Creusot,
  so a Rust `cc` cell with a stale Store SDK fails late, in the VM.
- TS-5 hashes the tool files of the gate (`drivers.md:73-77`); the Rust
  tool line of §5.1 names `cargo`, `rustup` and `rustc`, which are rustup
  proxies into `RUSTUP_HOME` *(known)*: what is hashed is not said.

**Proposed fix.** PR 3 states the SDK revision and channel to publish and
makes level 2 skip, with a reason, until the Store answers with a stamp.
§8 adds for the bench's maintainer: a Creusot stamp registry and refusal,
the Rust reading of `--framac-sdk` (or its absence, stated), and the
files TS-5 hashes for the Rust tool line.

## Nits

- **2N1** — N2 reads the identifiers of the file that holds the E7
  import. *(known)* A `macro_rules!` defined in another file and expanded
  in this one resolves a method call at the expansion site. Make N2
  package-wide, and add the associated type names (`ViewTy`,
  `DeepModelTy`, *assumed names*) to its list.
- **2N2** — `__awp_spec.rs` location: `src/lib.rs` and `src/main.rs`
  both map `mod __awp_spec;` to `src/__awp_spec.rs`; a pristine
  `#[path]` moves it; an inline `mod` inside a function body has no file
  rule. State each.
- **2N3** — A pristine `#![deny(warnings)]`, `unused_extern_crates`,
  `dead_code` or `#![forbid(unsafe_code)]` can refuse the annotated tree
  (an unused logic function, the macros' expansion). Add it to S1.
- **2N4** — Added lines shift `line!()`, `column!()` and
  `Location::caller()` in the analysed program. Harmless for the shipped
  crate; say that no proved property may depend on them.
- **2N5** — N1 reads the `.rs` files of the package. Code from `include!`
  of `OUT_DIR` or from a proc macro is not read; §1.2 already holds such
  crates, so say N1 relies on that hold.
- **2N6** — The comment row of the grammar says "anywhere outside a macro
  invocation", while non-doc comments are erased from both texts
  everywhere and are not macro input. Drop the restriction or give its
  reason.
- **2N7** — The probe and its twin for an `H10.<n>` proposal
  (`model-acsl-monitoring/SKILL.md:139-145`, `-wp-smoke-tests`) have no
  Rust reading, though `unsafe` and `foreign` rows are `H10.<n>` rows.
  State the Rust probe (a twin with a false goal) or that there is none.
- **2N8** — §1.3 says the Rust `rmf` and `fips` campaigns do not change,
  but two skills are added to the Rust layer. Say whether they are
  installed for `cc` only (the mechanism of `auto-wp.py:510`) and what
  the skill count of `tests/rust/install-test.sh:7-19` becomes.
- **2N9** — sudo-rs is edition 2024 and needs `libpam0g-dev`
  (`design/sudo-rs-test.md:36-37`). Add to S1 that Creusot at `f15b985`
  accepts an edition-2024 crate, and say whether `rust-context.sh` needs
  the package (§7.3 says the sandbox packages are unchanged).
- **2N10** — §11.1: the prototype lexer and grammar are "kept in the
  spike's notes, not shipped", yet X3 depends on them. Name where the
  notes and the canary results are committed, so that PR 4 can be checked
  against them.

## Counts

Round 2: **1 blocker, 8 should-fix, 10 nits.** Of round 1's 25 findings,
20 are fixed as the appendix says; 1B1, 1B2, 1S4, 1S6 and 1S12 are fixed
in part, and their remainders are 2B1, 2S1, 2S2, 2S3, 2S4 and 2S7.

VERDICT: NEEDS-REVISION
