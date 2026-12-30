# Review of `design/rust-cc.md` — round 3

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `0e7b781`
(1586 lines, revision 3), on the branch `design/rust-cc`. Round 2 is
`git show 34bb735:design/rust-cc-review.md` (1 blocker, 8 should-fix, 10
nits). The choice of Creusot as the verifier is a maintainer's decision and
is not reviewed.

## What was read and verified

- The whole of `rust-cc.md` and the round-2 review, finding by finding
  against the review-2 appendix.
- **Creusot at the pinned commit**, from a shallow clone of
  `f15b98593980ce264a681a275b204891d03e9608` (its `rust-toolchain` says
  `nightly-2026-08-03`, as `sdks/creusot/sdkcraft.yaml:54`). Read:
  `creusot-std-proc/src/creusot/invariant.rs` (whole), `specs.rs:1-290`,
  `:395-435`, `creusot.rs:1-260`, `proof.rs:1-70`, `pretyping.rs:92-112`,
  `:578-592`, `common.rs:30-123`; `creusot-args/src/lib.rs`,
  `options.rs:1-110`; `cargo-creusot/src/main.rs:1-260`,
  `why3find_wrapper.rs:1-200`; `creusot/src/validate/purity.rs:50-62`,
  `translation.rs:140-215`; `creusot-std/src/lib.rs:84-650` (the `macros`
  module); `Cargo.lock` (`syn`, `proc-macro2`); and
  `tests/should_succeed/filter_positive.{rs,coma}`.
- In this repository (read-only): `sdks/creusot/sdkcraft.yaml:35-70`,
  `:110-125`, `:160-180`; `templates/rust/workshop/autowp.yaml:8-20`;
  `tests/rust/install-test.sh:10-20`; `auto-wp.py:300-308`, `:503-526`;
  `design/sudo-rs-test.md:36`; `.github/workflows/tests.yml:30-52`.
- In the bench (read-only): `resolve.py` (the `cc-rust` refusal),
  `acceptance.md:23`, `:940-950`.
- No Creusot, no `cargo` and no syn were run. No sudo-rs source was read.

**Marks.** *(pin)*: read in Creusot's source at `f15b985`, with its
`path:line`. *(repo)*: in this repository. *(known)*: Rust's documented
behaviour (the Reference). *(assumed)*: my reasoning or recollection, not
executed.

**What the reading confirms** *(pin)*. The spec's account of the macros is
exact: `desugar_for` (`invariant.rs:207-275`) binds `iter`, `iter_old`,
`produced` with `Ident::new(…, for_span)` (`:218-220`), binds the element
with `def_site` (`:239`), uses a `let`, not a `match` (`:252`), and calls
`snapshot!` bare three times (`:253`, `:256`, `:267`); only a bare-ident
`invariant`/`variant` is grouped (`:130-132`); `while_to_loop` is
`loop { if c b else { break; } }` (`:170-182`); `trusted` with an empty
argument gives `#[creusot::decl::trusted]` (`creusot.rs:48-54`);
`check(terminates)` plus trusted is `TrustedTerminates`
(`purity.rs:54-57`); `CREUSOT_RUSTC_ARGS` is as quoted
(`creusot-args/src/lib.rs:4-18`); `cargo creusot` has no `prove` subcommand
and runs `why3find prove -j n [--no-cache] --summary
--no-autodetect-provers` (`why3find_wrapper.rs:70-110`); `syn` is
`2.0.119` and `proc-macro2` `1.0.107` in the lock. No generated `<uuid>`
name occurs in any `.coma` file of the repository at the pin, so the
non-determinism of the expansion does not reach the Coma text.

**On "the loop rewrite is trusted" as a TCB statement.** Acceptable in
kind: it is named (A2), tied to the stamp, re-read on a bump, and guarded
by a golden expansion; it is what trusting Frama-C's normalisation of a C
loop is. It is acceptable in content only when the list of differences
from rustc's lowering is complete; at the pin it is not for editions
before 2024 (3S2).

## Round-2 findings: are they fixed

| Finding | Status in revision 3 |
|---|---|
| 2B1 macros bind names, A2 | **fixed** against the pinned source; N3, E8 and E2-for answer the capture and the `let`. Remainders: one more desugaring difference (3S2), the wording of E2-for (3S3), names missing from the table (3N1) |
| 2S1 attribute and derive macros | **partly**: closed for the annotated item itself, open for the items that enclose a form (3S1) |
| 2S2 lexer versus positions | fixed (a parser, each form a node); one tail case left (3S2) |
| 2S3 `trusted(…)` | fixed, checked at the pin |
| 2S4 stub discipline, kind | fixed; 3N4 |
| 2S5 X1 | fixed (X1a, X1b, the failure paths agree) |
| 2S6 banked runs | the Creusot facts are now read at the pin and correct; the evidence built on them does not cover what a proof uses (**3B1**) and does not bind the tree (3S4) |
| 2S7 tests before the lift | fixed; 3N7 |
| 2S8 Store SDK, bench | fixed for the bench; the PR that publishes the SDK cannot hold the tool it stamps (3S5) |
| 2N1 to 2N10 | fixed or moot as the appendix says |

## Blocker

### 3B1 — A banked record covers "the unit's functions": the proofs of the `__awp_spec` items a row rests on are in no record, and one unproved function blocks every row of its file

**Where.** §4.3 *Banked runs* ("the patterns are the `.coma` files of the
unit's functions"; part 4: "the row's function's `.coma` file among the
files proved"); §4.3 *Skills* K1, K2 ("`#[logic]` step lemmas"); §4.5
C-V10 ("`logic` without `opaque`/`law`" on the proved list), C-V18.

**Evidence.**

- *(pin)* Creusot writes one Coma file per module
  (`translation.rs:146-149`, "One file per Coma module"), and a `#[logic]`
  function with a contract is a module of its own with its own goals:
  `tests/should_succeed/filter_positive.rs:58-76` gives
  `module M_lemma_num_of_pos_increasing` and
  `module M_lemma_num_of_pos_strictly_increasing`, apart from `module M_m`.
- *(known in principle)* A caller's module assumes the contract of a logic
  function; it does not re-prove it. The same holds for the `#[variant]` of
  a recursive logic function.
- The `unit` of a row is "the `.rs` file relative to `DIR/`" (§4.3 overlay
  table). `__awp_spec.rs` is not a file of `DIR/` and its items are not
  rustdoc keys of the pristine package, so they belong to no unit and no
  row.
- *(pin)* `why3find_prove` proves only the files the patterns select
  (`why3find_wrapper.rs:124-137`).

**Defect.**

1. **Unsound.** `#[P::logic] #[P::ensures(false)] fn __l() {}` in a spec
   file is a legal erasable item, is not a hatch (it is neither `opaque`,
   `law` nor `trusted`), and needs no `tcb.tsv` row. Its goal fails, in a
   `.coma` file no record must contain. A program function that calls it in
   a `proof_assert!` or a contract proves anything, its own `.coma` file is
   proved with exit status 0, and part 4 passes. A recursive logic function
   with an unproved `variant` gives the same. C does not have this hole:
   WP proves the lemmas of the file in the run whose report is banked.
2. **All or nothing.** The exit status is that of the whole unit. A file
   with thirty functions of which one goal is open has no `PROVEN` row,
   since no record of that unit has status 0. An in-scope function cannot
   be made `#[trusted]` to get around it (rule 5 of the stub discipline),
   so the rows stay unproved. X2's "at least 3 proved" is exposed to it.

**Proposed fix.** Define the proved set per row, not per unit: a record's
patterns are the `.coma` file of the row's key plus the `.coma` file of
every local module that file `use`s, transitively (logic functions,
lemmas, type invariants; read from the fresh translation), and part 4
checks that closure, each file with its digest. Or keep one record for the
whole package (no pattern) for the spec modules and one per key for the
rows, part 4 asking for both. State that a non-`opaque`, non-`trusted`
logic function is "proved" only when its own `.coma` file is in a status-0
record. Add to S12: the modules of a spec file's items and the `use` lines
between Coma files. Canaries: the `ensures(false)` lemma above fails part
4; a unit with one open goal keeps its other rows.

## Should-fix

### 3S1 — The inert-attribute rule looks at the annotated item only; a macro on an enclosing item still receives the form

**Where.** §4.3 *Inert attributes* ("on an item or loop whose pristine
outer attributes are all in the fixed list"); *Why this is sound by
construction* ("an attribute or derive macro never sees a form"); §1.2;
T4.

**Defect.** *(known)* An attribute macro receives the whole item, body
included. So:

- E2, E3 and E4 sit inside a function body. The rule checks the loop's own
  attributes (E2) or nothing (E3, E4), not the attributes of the enclosing
  `fn`. `#[instrument] fn f() { P::proof_assert!(…); … }` hands the form
  to `instrument`.
- E1 on a method is inside an `impl` or a `trait`; an attribute macro on
  that `impl`, `trait` or on an enclosing inline `mod` receives it. So
  does a `cfg_attr` that yields one.

The sentence of the soundness argument is false for these, and it is the
case 2S1 raised, one level up.

**Proposed fix.** The rule is on the ancestors: every item that encloses a
form, up to the file (the `fn`, the `impl` or `trait`, each inline `mod`),
has only inert pristine attributes, inner attributes included; otherwise
the function is `TOOL-LIMIT`. Two canaries in T4: an E3 in a function with
a pristine attribute macro, an E1 on a method of an `impl` that carries
one. S8 counts the ancestors too.

### 3S2 — Two tail cases remain, one of them a second difference between Creusot's `for` and rustc's

**Where.** §4.3 *What the macros insert* ("Two facts follow"), E2-for, A2
("`for` rustc's except the drop point of `e`'s temporaries"), E3's tail
rule; §4.2 `rust-context.tsv`.

**Defect.**

- **The body of an annotated `for`, editions before 2024.** *(pin)* The
  pattern is bound by a `let` in a block that holds the body:
  `Some(elem) => { …; let pat = elem; body }` (`invariant.rs:265-270`).
  rustc binds it in the arm: `Some(pat) => body`. *(known: the Reference,
  "Temporary scopes")* Before edition 2024 the temporaries of a block's
  tail expression live to the end of the enclosing temporary scope, here
  the arm's body. Under rustc they are dropped before the bindings of
  `pat`; under Creusot's block they outlive `pat`, a local of that block
  *(assumed: my reading of the scopes, not executed)*. A body whose last
  expression has no `;` and creates a temporary with a destructor
  (`for g in gs { m.lock().unwrap().push(g.id()) }`) drops in another
  order, and one whose temporary borrows `pat` no longer compiles. E2-for
  does not see it; A2 says there is one difference. Edition 2024 has
  neither effect, so sudo-rs is not concerned, but §1.2 accepts any
  edition and `rust-context.tsv` does not record it.
- **A braced macro in tail position.** E3 and E4 are refused after "a
  `Stmt::Expr` without `;`". *(assumed: syn 2 statement parsing)* A final
  `m! { … }` without `;` is a `Stmt::Macro`, not a `Stmt::Expr`, so a form
  after it is accepted and turns the tail into a statement, the case of
  2S2.

**Proposed fix.** Record the edition in `rust-context.tsv` and pass it to
`awp-rust-erase`. In an edition before 2024, an E2 on a `for` whose body
ends with an expression without `;` fails (or version 1 takes edition 2024
only, stated in §1.2). E3 and E4 are accepted as a block's last statement
only when the statement before them ends with `;` or is an item, or there
is none. Add both to A2's list and to T6/T7; S5(a)'s golden file shows the
`let pat`.

### 3S3 — E2-for is not a decidable definition, and as worded refuses `0..n` and `0..v.len()`

**Where.** §4.3 *E2-for, the iterable at the pin*.

**Defect.** "A place expression …, a reference to one, a range of them, or
a single call or method call, outermost, whose receiver and arguments are
of those shapes" leaves open: a literal as a range bound or an argument
(literals are named only for an index); whether a range bound may be a
call (`0..v.len()`, the commonest counted loop, is a range of a call, not
"a call, outermost"); parentheses, casts, unary and binary operators. Two
implementers will write two gates, and the stricter reading sends most
counted loops to `TOOL-LIMIT`, against X2.

The property the rule wants is narrower and syntactic *(known: a temporary
is made only where a value expression is used in a place context)*: no
value expression other than a literal sits in a place context of `e`, that
is, as the receiver of a method call, the operand of `&`/`&mut`, or the
base of a field, index or deref.

**Proposed fix.** Give E2-for as a grammar over `syn::Expr` variants
(allowed: `Path`, `Field`, `Index`, `Unary(*)`, `Reference`, `Lit`,
`Paren`, `Range`, `Cast`, `Binary`, `Call`, `MethodCall`; with the
condition that every receiver, `&` operand and field/index base is a place
or a literal), or keep the strict reading and say so with `0..n` and
`0..v.len()` decided. Canaries for each side: `0..v.len()`,
`v.iter().enumerate()` (a value receiver whose type has no destructor:
refused by syntax, said so), `make().iter()`.

### 3S4 — A banked run and its "fresh translation" are not bound to `DIR/` plus the patches

**Where.** §4.3 *Banked runs* ("translates the materialized tree"; "a
digest equal to a fresh translation's"; "the tree may hold no
`.cargo/config.toml` … in `DIR/` and its ancestors"); the overlay table
(`tree/` ignored by git, `why3find.json` "one per overlay").

**Defect.**

- `tree/` is ignored by git and writable by the loop. `prove` runs on it
  as it stands; the record holds the digests of the patches, not of the
  tree. Nothing says `prove` or part 4 rebuilds it. *(pin)* The
  translation is a `cargo check` with `CARGO_TARGET_DIR=<root>/target/creusot`
  (`main.rs:133-176`): when cargo finds the package fresh it does not run
  `creusot-rustc`, and the `.coma` files under `verif/` stay as they are.
  A `.coma` file edited in place is then proved, recorded with its digest,
  and "a fresh translation" made in the same tree gives the same file.
- cargo reads `.cargo/config.toml` from the ancestors of the directory it
  runs in *(known)*, which is `PREFIX-creusot/tree/`, not `DIR/`.
  `PREFIX-creusot/.cargo/config.toml` is in a directory the loop writes
  and is on neither list; `build.rustflags`, `build.rustc-wrapper`, `[env]`
  or a `[patch]` of `creusot-std` there change the analysed program or A3.
- *(pin)* `cargo creusot` wants `why3find.json` at the workspace root of
  the tree (`why3find_wrapper.rs:58-68`, `:115`), not at
  `PREFIX-creusot/why3find.json`; which file is compared with the template
  is not said, nor what happens when the pristine package ships one.

**Proposed fix.** `prove` and part 4 each materialize a scratch tree from
`DIR/` and the patches, with an empty target directory, outside the
overlay; "fresh" means that. The config list is over the ancestors of the
directory `cargo` runs in, with the legacy `.cargo/config` name, and fails
on any file not recorded. `build` copies the overlay's `why3find.json` to
the tree's root and the gate compares that copy. Canaries: an edited
`verif/…coma` fails; a `PREFIX-creusot/.cargo/config.toml` fails.

### 3S5 — PR 3 publishes and stamps an SDK that holds a tool PR 4 writes

**Where.** §5.1 (the stamp's `awp-rust-erase` line; the pins test; "PR 3
builds it and publishes it"; the lift "waits for that revision"); §11 PR 3
and PR 4; §7.2.

**Defect.** The SDK step "builds `awp-rust-erase` and writes" a stamp with
the digest of `sdks/creusot/rust-erase/`, and the level-1 pins test checks
that digest "in the same commit". That directory is created in PR 4. So
PR 3 cannot pass its own test as written, and the revision it publishes is
not the one a campaign needs: every later change of the tool (PR 4, a fix
in PR 5) changes the stamp and needs a new Store revision and new pins,
while PR 6's lift waits for "the Store revision of PR 3".

**Proposed fix.** One of: move the SDK step, the stamp line and the
publication to PR 4 (PR 3 keeps the identity script and its shims); or
PR 3 stamps without the line and PR 4 adds it and republishes. State that
the lift waits for the Store revision whose stamp equals the pins at the
commit of the lift, and that any change under `sdks/creusot/rust-erase/`
is a new revision.

## Nits

- **3N1** — N3 says it lists the names "they bind or resolve with user
  hygiene". *(pin)* `Some`, `None` (`invariant.rs:265`, `:271`) and
  `::core` (`:252`, `:264`) are resolved at the `for` token's span too. A
  pristine `Some`/`None` in scope gives a type error, so it fails closed;
  add the rows and say so.
- **3N2** — N3 refuses `iter` "as an identifier" anywhere in the body. A
  method or field name (`x.iter()`) and a later path segment are not
  resolved as locals and cannot be captured; the parser can exempt them
  outside macro input. As written, any body that calls `.iter()` is
  refused (R5 undercounts this).
- **3N3** — N1 reads "every `.rs` file". A `#[path]` or `include!` of
  another extension is not read. Take the file list from rustc's dep-info
  of the pristine build.
- **3N4** — Rule 4 of the stub discipline: say which tool finds the
  `unsafe` token (the linter does not parse Rust; `awp-rust-erase forms`
  should print it per function), and that an `unsafe` block made by a
  macro of the package is not seen.
- **3N5** — *(pin)* The default `span_mode` is `Absolute`
  (`options.rs:15`), so a `.coma` digest depends on the absolute path of
  the tree; with 3S4's scratch tree, fix its path or say the record is
  valid at one path only.
- **3N6** — *(pin)* `--erasure-check` defaults to `warn`
  (`options.rs:42-44`) and `cargo creusot` then creates
  `_creusot_erasure/` at the root (`main.rs:86-89`); list it among what
  the run writes.
- **3N7** — §10.2: the level-2 identity check "skips with the reason"
  until the Store answers. After the lift a skip there must be a failure,
  or §10.5(1) passes without a stamp.
- **3N8** — *Inert attributes*: "rustc … refuses a macro attribute after
  `derive` *(known)*" is not rustc's rule *(assumed)*; the forms-first
  order needs no such reason. The list lacks `repr`, `non_exhaustive` and
  `forbid`, which sends a `#[repr(C)]` type to `TOOL-LIMIT`.
- **3N9** — The spec-file grammar writes `impl P::Trait`, but `P` is
  `::creusot_std::macros` and the traits are elsewhere (`model.rs`); and
  it lists a logic `fn` with `requires`/`ensures`/`variant` only, while
  the hatch table has rows for `logic(opaque)`, `law` and a `#[trusted]`
  logic function. Say which the gate accepts.
- **3N10** — `resolve.py:716-717` is `:717` at the bench's `HEAD` and
  `:726` in its working tree; cite the string, not the line.

## Counts

Round 3: **1 blocker, 5 should-fix, 10 nits.** Of round 2's 19 findings,
15 are fixed as the appendix says (2S3, 2S5, 2S7, 2N1 to 2N10 wholly; 2S2
and 2S4 but for 3S2 and 3N4); 2B1, 2S1, 2S6 and 2S8 are fixed in part, and
their remainders are 3S2 and 3S3; 3S1; 3B1 and 3S4; 3S5.

VERDICT: NEEDS-REVISION
