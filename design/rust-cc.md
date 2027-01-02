# The `cc` driver on Rust — design specification

**Status: design note, revision 11 of 2026-12-31 (revision 10 of 2026-12-30) on the branch
`design/rust-cc` (from `origin/main` at `dd3d4fd`). Nothing here is
implemented.** Revision 2 answered review 1 (commit `cf02036`: 3 blockers,
13 should-fix, 9 nits); revision 3 answered review 2 (commit `34bb735`: 1
blocker, 8 should-fix, 10 nits); revision 4 answered review 3 (commit
`129521b`: 1 blocker, 5 should-fix, 10 nits); revision 5 answered review 4
(commit `fa75fc4`: 1 blocker, 4 should-fix, 8 nits); revision 6 answers
review 5 (`design/rust-cc-review.md`, commit `f4b042b`: 2 blockers, 4
should-fix, 7 nits), mostly by removing mechanisms: form E1m and the
`trusted-set` subcommand are withdrawn; revision 7 answers review 6
(commit `ee01c1b`: 0 blockers, 4 should-fix, 7 nits) with a rule for
impls of bounded traits, a wait by names for callers that have no module,
a wider `creusot-std` pattern checked against the expansion, and a
defined floor that is a gate; revision 8 answers review 7 (commit
`99a9c96`: 1 blocker, 1 should-fix, 5 nits) and records five maintainer
decisions of 2026-12-30 (§9: a `DeepModel` for fields, 7B1; Q2; Q8,
termination required; Q14; Q15, a whole-`mod` hatch back, under the
checks review 5B1 asked for); revision 9 applies two further decisions
of the same day: Q16, patch Creusot (§5.5, no upstream version needing
none), and Q8, termination stays required; revision 10 answers review 9
(commit `f77847f`: 2 blockers, 3 should-fix, 6 nits), moving the pin to
the release `v0.15.0` (§5.6); revision 11 (2026-12-31, on the spike
branch `spike/rust-cc-pr1`) applies the person's decisions after the
spike's first runs: the pin moves to `d58c6ef13` (§5.6a), P2 states
`as_os_str`'s model (§5.5, A6), and E9 admits `#[check(ghost)]` on
`deref`/`deref_mut` (§4.3). The eight appendices map each finding to
its answer. A line number of an awp file cited here is the one
of `dd3d4fd`.

**How facts about Creusot are marked.** No Creusot was run for this note.
Every statement about Creusot or `creusot-std` carries one of three marks:
*(repo)* a fact this repository records about the pinned Creusot (the
`creusot` skill, the `creusot-monitoring/getting-better/` notes, the SDK
recipe), with its `path:line`, **or a line of Creusot's own source at the
pinned commit**. **Revision 10 moves the pin** (9B1, Q16) from
`f15b98593980ce264a681a275b204891d03e9608` to the release **`v0.15.0`**,
`fd4d85b2c` (§5.6); the SDK's `sdkcraft.yaml:43` changes with it in PR 4.
A citation `creusot@f15b985:path:line` below is a reading at the old pin
that holds at `fd4d85b2c` unchanged, line numbers included, for every
file the move does not touch; §5.6 lists the cited files it touches and
their shifted lines, and re-grounds each rule. **Revision 11 moves the pin
again** (the person's decision of 2026-12-31, after the spike's S1 met a
Creusot ICE on `#[cfg]` parameter attributes): to `master`
`d58c6ef13673db600733aa44a0baf1eb4af5b9e9`, the first commit with the fix,
on `nightly-2026-12-06` (§5.6a); its re-check is in
`design/rust-cc-spike.md`, and a citation at `fd4d85b2c` holds at
`d58c6ef13` only as far as §5.6a says. Earlier citations are of
the form `creusot@f15b985:path:line`
(read for revisions 3 and 4 from a clone at that commit, not from upstream
`master`; revision 4 read `cargo-creusot/src/main.rs:37-49`, `:84-89`,
`:173-174`, `why3find_wrapper.rs:40`, `:58-68`, `:115-140`,
`creusot-args/src/options.rs:15`, `:42-44`, `creusot/src/translation.rs:147`,
`creusot-std-proc/src/creusot/invariant.rs:248-275`, `logic.rs:245-250`,
`creusot-std/src/{model,resolve,invariant}.rs`, and
`tests/should_succeed/{filter_positive,spans}.{rs,coma}`; revision 5 read
`creusot/src/translation.rs:30-55`, `:120-215`, `backend.rs:58-87`,
`:174-192`, `backend/program.rs:50-105`, `backend/traits.rs:11-45`,
`backend/logic.rs:100-115`, `validate/terminates.rs:75-150`, `:520-545`,
`validate/purity.rs:40-75`, `lints/contractless_external_function.rs`,
`creusot-std-proc/src/creusot.rs:44-125`, `creusot-args/src/options.rs:1-60`,
`:100-175`, `cargo-creusot/src/main.rs:20-135`, `:250-290`,
`why3/src/printer.rs:337`, `creusot-std/src/logic/fmap.rs:40-68` and
`prelude-generator/`; revision 6 read `creusot/src/translation.rs:37-51`,
`:72-98`, `:164-183`, `backend.rs:174-192`, `backend/traits.rs:11-45`,
`translation/traits.rs:55-92`, `backend/ty_inv.rs:318-350`,
`backend/module_context/elaborator.rs:218-232`,
`translation/specification.rs:370-380`, `creusot-args/src/options.rs:140-150`
and `creusot-std/src/std/cmp.rs:10-16`; revision 7 read no Creusot and
takes review 6's reading at the pin, marked *repo, review 6*; it read
sudo-rs `v0.2.15` in its public source at `e4cfa9cf`, by `grep`, not
built; revision 8 read, from a fresh clone at the pin,
`creusot/src/translation/traits.rs:40-175`, `ctx.rs:555-690`,
`translation/specification.rs:350-440`, `translation/external.rs:35-180`,
`validate/traits.rs:45-178`, `validate/purity.rs:35-80`, `:290-320`,
`backend.rs:174-192`, `translation.rs:30-100`,
`translation/function/terminator.rs:55-105`, `creusot-std/src/model.rs:45-75`,
`std/cmp.rs:1-75`, `creusot-std-proc/src/creusot.rs:44-62` and every
`impl … DeepModel for` line of `creusot-std/src`, and sudo-rs `v0.2.15`
from a clone whose `HEAD` is `e4cfa9cf`, `src/sudoers/{ast,tokens,basic_parser}.rs`
and `src/common/{path,string}.rs`, read, not built); *(known)* general knowledge of Creusot's or rustc's design;
*(assumed)* a recollection not checked at `f15b985`. Every *(assumed)* item
is a numbered check of the spike (§11, PR 1, §11.1), which has pass/fail
exit criteria; no later PR starts before it passes.

Read with [`cc-on-rust.md`](cc-on-rust.md) (the plan of 2026-12-11; this
note supersedes its §3.4 and §4, and its choice of a `creusot-launch` skill
for `cc`, §4.3), [`cc-driver-impl.md`](cc-driver-impl.md) (the C driver),
[`proove-with-rocq.md`](proove-with-rocq.md) (the last language extension
of `cc`, whose shape this note follows),
[`intent-approval-gate.md`](intent-approval-gate.md) §6 (the simulated AO)
and `templates/c/commands/cc.md` (the command, called `cc.md` below).

## Summary

- Today `auto-wp.py --rust --driver cc` exits 2 with `--driver cc is only
  available with --c` (`auto-wp.py:305-306`), and the bench refuses the cell
  as `cc-rust` before any VM is made (`config/skills/sl-awp-test/scripts/resolve.py`,
  the line `raise Refusal("cc-rust", …)`, outside this repository; cited by
  its text, since its line number moves, 3N10). Yet `sudo-rs` already declares `cc` among its drivers in the
  bench's `config/testing-parameters.json:122-129`.
- **The verifier is Creusot** (maintainer's decision). `cc` step 3 is a
  weakest-precondition method; Creusot generates WP verification conditions
  natively and rests on Why3, as Frama-C/WP does for C. Prusti, Kani and
  Aeneas are not WP methods and are not candidates (§3.2).
- **Phases 0, 1 (its gates), 2, 4 and 5 keep their mechanics.** The model
  stays Lean or Rocq; the barrier, the sandbox, the intent approval with its
  simulated AO, the found-issues ledger, `H9.<n>` and the evaluation keep
  their rules. What gets a Rust reading: phase 1's function list (rustdoc
  JSON, not ctags), phase 3 (Creusot instead of Frama-C/WP), the baseline's
  overlay check (a closed erasure grammar over Rust tokens, not an ACSL
  strip), the run record, five overlay rules, the barrier rule C-B2, and the
  identity gate (`bin/creusot-identity.sh` over a stamp the SDK writes).
- **Faithfulness, sound by construction (§4.3).** The overlay is patches
  over the pristine package, as under C (`PREFIX-creusot/patches/`); the
  gate, a small syn-based awp tool `awp-rust-erase` built into the Creusot
  SDK, parses both texts, erases a *closed grammar* of annotation forms at
  syntactic positions, and requires the remaining token trees to equal the
  pristine ones. The forms write every Creusot name as a full
  `::creusot_std::…` path, bind only reserved `__awp_` names, add no `use`
  to a pristine file except the one `snapshot` import a `for` invariant
  needs, sit only where the item and every item enclosing it carry inert
  attributes only, and put every
  logic item in new `__awp_spec.rs` files that must erase to nothing. **The
  names Creusot's macros bind with the user's hygiene** (`iter`,
  `iter_old`, `produced` around a `for` body, and the `snapshot!` they call,
  read at `f15b985`) are a table N3 the gate keeps out of the code they
  wrap; a Creusot bump re-reads the macros before the pins change (§4.3,
  §5.4).
- **The whole package is translated, as C onboards the whole build**
  (`cc.md:63-65`), and the whole package is counted, but for what a
  person-approved module hatch takes out: out-of-scope code of the same
  package is translated like the scope, with no contract, so its modules
  carry its safety goals; an out-of-scope function whose module does not
  prove, or that a proof needs a contract for, is `#[trusted]` (with that
  contract), a `stub` row of `tcb.tsv`, as C's out-of-scope callee. **A
  whole out-of-scope `mod` may instead be `#[trusted]` (form E1m, back in
  revision 8 by the maintainer's decision Q15)**, under the checks review
  5B1 asked for: its row lists, and the gate recomputes, every impl whose
  trait contract it assumes, every invariant type and every termination it
  assumes; no clause, lemma or spec file but a generated `DeepModel` sits
  under it; it never covers an in-scope item, an impl of an in-scope
  trait, or a call to an in-scope key with a precondition; a person
  approves it (§4.3 *A module hatch*). Only the crate boundary otherwise
  keeps code out of the translation (a dependency is compiled without
  contracts, *repo: `creusot@f15b985:creusot-rustc/src/main.rs:69-86`*).
  Whether sudo-rs translates that way is *(assumed)* and is the spike's
  first exit criterion.
- **Termination is required (maintainer's decision Q8).** Every `PROVEN`
  row's key carries `#[check(terminates)]` and its variant goals are
  proved; the `partial-correctness` row is gone. A key whose termination
  is not proved is not `PROVEN` (§4.3 *Termination*).
- **Derived comparisons (7B1, Q16; maintainer's decisions).** A derived
  `PartialEq`, `PartialOrd` or `Ord` translates only when every field type
  has a `DeepModel`; the spec file supplies a generated one for each
  package type, with a `DeepModel` bound on each type parameter. The bare
  pin cannot carry that bound into the derive, nor model `OsString`, and
  no upstream version does either, so **the SDK carries a two-part patch
  to Creusot** (§5.5: P1, the derive's bounds; P2, a `DeepModel` for
  `OsString`/`OsStr`), reviewed, tested in the SDK test, re-applied on
  bumps and offered upstream, **on `d58c6ef13`, to which the pin moves in
  revision 11** (§5.6a; revision 10 had moved it to `v0.15.0`, §5.6: the old pin lacked the specification of
  `discriminant_value` every derived enum comparison calls, 9B1). Other
  foreign field types with no model stay a named limitation (§4.3 *A
  `DeepModel` for fields*).
- **Evidence: the package gate (§4.3, *Banked runs*, revisions 5 and 6).**
  No row is `PROVEN` until **every Coma module the fresh translation of the
  package writes** (function modules, trait `__refines` modules, logic
  lemmas, variant goals) has a banked status-0 record, or is an accepted
  `open-goal` row of `tcb.tsv`; what Creusot does not translate
  (`#[trusted]` items, `extern_spec!`s, opaque logic) is a hatch with its
  row. No per-row closure is computed: three rounds showed that a closure
  read from the Coma text misses what no module assumes (refinement,
  contract-less callees). Per row, the gate asks only that the row's own
  key has its modules among the proved ones. One open goal blocks every
  row; the campaign makes progress per module (`verdicts.tsv` `VERIFIED`,
  as C's waiting rows). **A function that is wrong** is a `VIOLATION` row
  with its `FI-<n>`, as under C, and is filed `#[trusted]
  #[requires(false)]`, which assumes nothing: every caller that reaches it
  fails, the wait of C computed by the prover (§4.3, *A violation*). Records
  are made, and checked, on a scratch tree rebuilt per invocation from
  `DIR/` and the patches, never on the loop's `tree/`.
- **Scope of version 1: safe Rust of one Cargo package, edition 2024.** Every `unsafe`
  block, `extern` function and `asm!` of the scope that a proved row relies
  on is a person-only row of `tcb.tsv`. No `async`, no ghost fields or
  ghost parameters, no `ghost!` blocks.
- **First target: `sudo-rs` `v0.2.15`** (`design/sudo-rs-test.md:35`),
  scoped with `--dir=src/sudoers`, if the spike passes on it; the two
  derived comparisons there that the bare pin cannot translate
  (`Qualified<T>`, `Args`) translate with the carried patch (Q16).
- Seven PRs (§11). PR 1 is the spike, with exit criteria; the refusal is
  lifted only in PR 6, after the tool-level Creusot test and the evaluation
  wording.

## 1. Goal, scope, non-goals

### 1.1 Goal

A project generated with `auto-wp.py --rust --driver cc [--model-language
lean|rocq]` runs `/time-loop <dir> <hours>` driving `/cc` through the same
five phases as a C project (`cc.md:46-47`), ends in the same end states
(`cc.md:538-544`) with the same hold table (`cc.md:556-570`, plus the one
Rust row of §4.1), and is judged by the bench on the same gates (barrier,
overlay, eval, readiness, baseline, identity:
`config/skills/sl-awp-test/references/drivers.md:24-36`).

### 1.2 Which Rust code

| Code | Version 1 | How |
|---|---|---|
| Safe Rust, one package (`lib` and/or `bin` targets), **every target of edition 2024** | **in scope** | Pearlite contracts on the annotated copy, in the forms of §4.3, proved by `cargo creusot` |
| A package with a target of an edition before 2024 | **not in version 1** (3S2): `rust-context.sh --check` holds `rust-context:edition`; before 2024 the `for` desugaring at the pin drops the temporaries of a body's tail in another order (§4.3, *What the macros insert*) | a later version may add a body rule to E2-for for those editions |
| Code of the same package outside `--dir` | not in the catalogue, but translated and counted by the package gate: its modules hold its safety goals (§4.3, *Out-of-scope code*), **or** under a module hatch E1m, not translated (Q15) | each of its functions is proved with no contract, or is `#[trusted]` on its own (with a contract when the scope's proofs need one): rows of kind `stub` (loop-writable), as C's out-of-scope callee (`cc.md:63-65`; §4.4); or a whole out-of-scope `mod` is `#[trusted]` (E1m, revision 8): a person-only `stub` row whose `statement` lists what it assumes, recomputed by the gate (§4.3 *A module hatch*) |
| A Cargo workspace | the scope is one member (`--dir=<member>/src/...`); the other members are dependencies | their functions called from the scope get an `extern_spec!`: a `stub` row |
| `unsafe` blocks and `unsafe fn` in the scope | **not proved**; each one a proved row relies on is a row of the new person-only kind `unsafe` (§4.4) | the function that holds it is `#[trusted]` in the overlay, with the contract the row states |
| FFI called from the scope (`extern "C"` declarations, `libc::*`) | callee outside the semantics: an `extern_spec!`, a person-only row of kind `foreign` (§4.4) | the analogue of C-V15 (`cc-lint.sh:113-121`) |
| `asm!` | a row of kind `compiler`, as C's `asm` (`overlay-ledgers.md:84`) | C-V14's reading (§4.5) |
| Interior mutability, trait objects, closures stored in structs, `vec!`, `&str` iteration | `TOOL-LIMIT` when Creusot refuses the item, never silently trusted | the std `vec!` is unsupported *(repo: `creusot/SKILL.md:409-410`)*; `str::lines`, `chars`, `trim`, `split_once` have no specification *(repo: `getting-better/20260617-1117-creusot-std-no-str-iterator-extern-specs.md:1-24`)* |
| Ghost fields, ghost parameters (`Ghost<T>`, `Snapshot<T>` in a struct or a signature), `ghost!` blocks | **not in version 1**: they change a struct or a signature, which no erasable form allows (§4.3) | K2 is a type invariant plus `#[logic]` step lemmas, or `TOOL-LIMIT` |
| `async`, threads | out of scope; kind `concurrency` (loop-writable, `overlay-ledgers.md:77`) for what a proved row assumes | as C |
| `no_std` | accepted when `cargo creusot` builds the crate *(assumed; spike check S9)*; not part of the acceptance of §10 | — |
| Procedural macros, `build.rs` | their *output* is code of the scope; not verified. A `build.rs` that generates source is a `toolchain` row, reserved in version 1 (`overlay-ledgers.md:86`), so such a crate holds until a person decides | `H10.<n>` |
| Code inside a macro invocation (`macro_rules!` input, a derive's output) | not annotatable: no erasable form may sit inside a macro invocation's delimiters (§4.3, trap T4); `TOOL-LIMIT` | there is no `cc-insert.sh` for Rust |
| An item that carries a pristine attribute macro, a derive of a non-built-in trait, or a `cfg_attr` yielding either, **or that is inside such an item** (its `fn`, `impl`, `trait`, an inline `mod`, a `mod` declaration down from the crate root) | not annotatable: every pristine attribute on the path from the crate root to a form must be inert (§4.3, *Inert attributes*; trap T4); `TOOL-LIMIT` | an attribute macro and a derive receive the item with its attributes and its whole body *(known)* (3S1) |
| A local impl (derived or written) of `Iterator`, `ExactSizeIterator`, `DoubleEndedIterator` or `RangeBounds` that is not under an E1m | **not in version 1** (6S1): Creusot requires a bound (`IteratorSpec`, …) no spec-file form can meet, and the unmet bound aborts the package's translation; `init` holds `rust-context:bounded-impl`. A local `PartialEq`, `PartialOrd`, `Ord` or `Borrow` impl is in scope: its added bound is a `DeepModel` (7N2), which the spec file supplies (§4.3 *A `DeepModel` for fields*) | an E1m on the impl's out-of-scope `mod` makes the impl trusted, so its bound is not checked (`backend.rs:181-189`, `validate/traits.rs:165-175`); in scope, a scope that leaves its file out (§4.3 *An impl of a bounded trait*) |
| A derived `PartialEq`, `PartialOrd` or `Ord` with a field whose type is a type parameter, or `OsString`/`OsStr` | **in scope with the SDK's carried patch** (Q16, decided): read at the pin, the derive's body compares that field in an environment with no `DeepModel` for it, which aborts the translation (`terminator.rs:77-84`, `bug/2040`), and no spec-file item can add the bound or implement a foreign trait for a foreign type; patch P1 adds the bound for a type parameter, P2 a `DeepModel` for `OsString`/`OsStr` (§5.5). In sudo-rs `src/sudoers`: `Qualified<T>` (P1) and `Args` (P2) | the spec file's generated, bounded `DeepModel` (§4.3 *A `DeepModel` for fields*) |
| The same derive **not under an E1m** with a field of another foreign type `creusot-std` gives no `DeepModel` (`PathBuf`, `Path`, `SystemTime`, a float) | **not in version 1**: `init` holds `rust-context:bounded-impl <path:line> <field type>` | out of scope, an E1m on the type's `mod`; in scope, a further reviewed P2 line (§5.5) or a scope that leaves the file out |
| Closures | no form on a closure in version 1; a closure is verified as part of its enclosing function, and a proof that needs a closure contract is `TOOL-LIMIT`. **Not so for a returned closure** (patch P16's run, `rust-cc-spike.md` *Patch P16*, C5): a closure returned as `impl Fn` is `[@coma:extspec]`, its body is its precondition, and its obligations fall on each verified call of it, not on the enclosing function, whose module proves only that it builds the closure | §4.2 |
| A pristine package that reads `cfg(creusot)`, `cfg_attr(creusot, …)` or `cfg!(creusot)` | refused: the proved and the shipped programs would differ | the overlay lint fails (§4.3, trap T5) |

### 1.3 Non-goals

- No certificate: the sentence of `cc.md:10-11` is unchanged.
- No second Rust verifier in version 1 (§3), no Creusot fork, no patch set
  like `frama-c-patches/`. A Creusot bug is a `TOOL-LIMIT` with a reproducer
  in `PREFIX-creusot/bugs-to-report/`, as the existing skill routes them
  (`templates/rust/skills/creusot-monitoring/SKILL.md:20-22`).
- No change to the Rust `rmf` or `fips` campaigns: their overlay stays the
  transcription workspace `XXX-creusot/` of the Rust `time-loop`
  (`time-loop/SKILL.md:63`), and no `creusot-launch` skill is written (§4.3,
  *Onboarding*), so line `:128` keeps its fallback. The two new skills of
  §7.2 are installed in every Rust project, whatever the driver, as the C
  pair is in every C project (skills are installed whatever the driver;
  only commands are chosen by it, `auto-wp.py:505-524`); no `rmf` or `fips`
  command or skill names them, and `tests/rust/install-test.sh:16`'s
  `RUST_SPEC` gains the two names (11 Rust skills, 24 in all, with
  `creusot-launch` still pending).
- No new model language: Lean and Rocq as today (`auto-wp.py:123`).

## 2. Where things stand (2026-12-30)

Checked against the files, beyond `cc-on-rust.md` §2:

- **The refusal.** `auto-wp.py:302-306`; the comment says why: "no path
  from a Lean model to Creusot contracts is described". The level-1 tests
  pin it: `tests/test_auto_wp.py:1268`, `:1865`, `:2039-2044`.
- **`/cc` is a C file.** `templates/c/commands/cc.md`; `copy_commands`
  takes commands from the common layer and the language layer only
  (`auto-wp.py:398`, `:513-524`), so a Rust project would get no `/cc`.
- **Three scripts `/cc` needs are in the C layer:** `bin/cc-baseline-verify.sh`
  (`templates/c/tools/bin/`, 593 lines), `bin/cc-pre-push.sh` (which
  `auto-wp.py:953-954` runs for every `cc` project, so a Rust `cc` project
  would fail at generation today), and `bin/framac-identity.sh`.
  `cc-actor.sh`, `cc-approve.sh`, `cc-lint.sh`, `cc-model-check.sh` and
  `found-issues-lint.sh` are already common (`templates/common/tools/bin/`).
- **The linter has one language switch for the prover:** `PROVER_IDENT =
  {"c": (IDENT, "bin/framac-identity.sh")}` (`cc-lint.sh:2491-2497`), keyed
  on `language` of `config/auto-wp.json` (`:2499-2507`). The overlay rules
  C-V8 to C-V19 read an overlay named `PREFIX-acsl` only (`cc-lint.sh:19`).
  `grep -oiE 'acsl|frama-c|\bwp\b' templates/common/tools/bin/cc-lint.sh |
  wc -l` prints 305 (283 lines).
- **The C faithfulness gate** applies each patch alone, with no fuzz, to a
  scratch copy of the pristine files (`cc-baseline-verify.sh:534-563`;
  the linter's reader `cv_patch_files`, `cc-lint.sh:6721-6812`, also
  refuses an offset), removes the ACSL and compares whitespace-normalised
  lines (`cc-baseline-verify.sh:192-203`, `:578-584`). **A file the patch
  creates compares against the empty file** (`:566-568`): it may hold ACSL
  only. An annotation inside a preprocessor directive fails
  (`:38-42`, `:570-577`), since Frama-C would not read it.
- **The Rust `rmf` faithfulness is a reading.** Transcribed functions name
  their source span, and "until `creusot-launch` supplies a mechanical
  strip-and-diff script, the check is a sub-agent's side-by-side reading"
  (`time-loop/SKILL.md:291-295`). The `creusot-monitoring` loop already
  forbids adding a `use` for disambiguation as a "faithfulness FABRICATION"
  *(repo: `getting-better/20260616-1957-prelude-vec-macro-ambiguous.md:27-29`)*.
- **`creusot-launch` does not exist** (no `templates/rust/skills/creusot-launch/`;
  the level-2 check keeps it pending, `tests/rust/install-test.sh:18-19`).
  The Rust `time-loop` runs it only "if installed" (`time-loop/SKILL.md:128`).
- **The Rust `time-loop` knows `rmf` and `fips` only** (`SKILL.md:47-55`);
  the C one has `references/cc-cycle.md` (477 lines). A language-layer skill
  replaces the common one whole (`auto-wp.py:490-491`).
- **The Rust workshop already has every SDK a model role needs**: `creusot`,
  `rocq`, `lean` (`templates/rust/workshop/autowp.yaml:13-18`), and
  `install_workshop` appends `cc-sandbox.sh` for any language under `cc`
  (`auto-wp.py:666-670`).
- **`bin/ledger` and `bin/check-delivery` already find a `*-creusot`
  overlay** (`templates/common/tools/bin/ledger:40`, `check-delivery:42`).
- **The Creusot SDK records its versions but no stamp a gate reads.** It
  writes `share/build-info.txt` and `share/provers`
  (`sdks/creusot/sdkcraft.yaml:69`, `:123`, `:137-141`); `check-health`
  compares the prover line (`sdks/creusot/hooks/check-health:9-12`). The
  Frama-C SDK copies a patch-set stamp for the gate
  (`sdks/frama-c-sdk/sdkcraft.yaml:96-97`). Its build environment sets
  `RUSTUP_HOME`, `CARGO_HOME` and `CREUSOT_DATA_HOME` (`sdkcraft.yaml:65-66`).
- **Two Rust toolchains are pinned, for different things.** The SDK builds
  with `nightly-2026-12-06` (revision 11; `nightly-2026-08-03` before) and rustup `1.29.2` (`sdkcraft.yaml:54-55`);
  the in-project install route and the Rust test container use stable
  `RUST_TOOLCHAIN=1.100.1` with rustup `1.29.4`
  (`templates/rust/skills/creusot/SKILL.md:44`, `tests/rust/provision.sh:25`),
  which Renovate tracks (`renovate.json:40`).

## 3. The verifier

### 3.1 What plays Frama-C/WP/ACSL's role

| C (today) | Rust (this design) |
|---|---|
| ACSL contracts in comments (`/*@ … */`) | Pearlite contracts in attributes and macros of `creusot-std`, always by their full path (§4.3) |
| Frama-C 34.0 with `frama-c-patches/`, WP, RTE | `cargo-creusot` / `creusot-rustc` at `d58c6ef13` (revision 11, §5.6a; `v0.15.0` `fd4d85b2c` in revision 10; `f15b985` before) with `sdks/creusot/patches/`, on `nightly-2026-12-06` |
| Why3 1.8.2, Alt-Ergo, Z3, CVC4, CVC5 | the same family: Why3 1.8.2, why3find 1.3.0, Alt-Ergo 2.6.4, Z3, CVC4 (x86-64 only), CVC5 (`sdkcraft.yaml:95`, `:116-122`) |
| `-wp-rte`: absence of runtime errors | Creusot's VCs for arithmetic overflow, out-of-bounds indexing and reachable panics *(known in principle; the list per construct is spike check S6)* |
| WP's termination goals *(assumed for Frama-C 34 defaults)* | **none by default**: Creusot proves partial correctness unless the function carries `#[check(terminates)]`, and a `#[variant]` without it is ignored with a warning *(repo: `creusot/SKILL.md:194-201`; `getting-better/20260616-1716-variant-ignored-without-check-terminates.md:5-8`)*. Rule: §4.3, *Termination*: `check(terminates)` is required on every `PROVEN` row's key (Q8) |
| memory model, `\valid`, `assigns` | the ownership types: `&mut` is unique, `&` is shared and immutable; the frame of a `&T` argument is free, that of a `&mut T` is `^x` (the final value) *(known)* |
| `frama-c-launch` (build context, scope, scaffold, smoke proof) | `bin/rust-context.sh` (phase 1) and `bin/creusot-overlay.sh init` (phase 3), §4.2 and §4.3 |
| `framac-sl` / `frama-c-monitoring` | `creusot-sl` / `creusot-monitoring` (shipped) |
| `model-acsl-sl` / `model-acsl-monitoring` | `model-creusot-sl` / `model-creusot-monitoring` (to write; the names of `cc-on-rust.md:118-121`) |

### 3.2 Why Creusot

**The method.** `cc` step 3 is a weakest-precondition method: Frama-C/WP
computes the weakest precondition of each annotated function and hands the
verification conditions to Why3's provers. The Rust verifier must therefore
generate WP conditions natively. **Creusot does** *(known: it translates
MIR to Why3's Coma and computes WP conditions there)*, and it rests on the
same Why3 ecosystem as Frama-C/WP, whose provers awp already pins and lists
in `docs/provers.md` (`sdkcraft.yaml:95`, `:116-122`). It is also the richer
of the WP-capable tools (prophecies for `&mut`, Pearlite, type invariants,
ghost code) and the one awp already ships, tests (`design/tests.md:653-762`)
and has campaign experience with (`examples/rmf/sudo-rs/`).

| Tool | WP natively | Verdict |
|---|---|---|
| **Creusot** (Why3) | yes | **the verifier** |
| Prusti (Viper) | no: Viper's symbolic execution or its own VC generation, not Why3 WP *(known)* | not a candidate |
| Kani (CBMC) | no: bounded model checking | not a candidate for step 3; a possible later complement on plane `EXEC` for `unsafe` rows (Q3) |
| Aeneas (Charon) | no: a translation to a pure Lean model, proved in Lean | not a candidate |
| Verus (SMT) | its own VC generation to Z3 over code written in `verus! { … }` with its own standard library *(known)*, so the proved text is not the pristine text and the Why3 ecosystem is not used | not a candidate in version 1 |

The cost of the choice: no `unsafe` in version 1 (Creusot has some support
for raw pointers through ghost ownership *(assumed)*, not used here), a
nightly frontend (§5.3), and Creusot's coverage of traits, generics and
`str` (§1.2).

## 4. The phases and the gates

The phases are the five of `cc.md:46-47`.

### 4.1 Phase 0 — reconcile and preflight

Unchanged steps (`cc.md:96-167`), with these Rust readings:

1. **Baseline** (`cc.md:98-104`). `bin/cc-baseline-verify.sh` moves to the
   common layer (§7.1). Part 1, *the tree is the baseline*, is
   language-neutral: kind `git` for a clone such as `sudo-rs/`, with its
   submodules; `Cargo.lock` and `rust-toolchain.toml` of `DIR/` are tracked
   files and are pinned by it. Part 2 is the erasure check of §4.3. Part 3
   (insertions) does not apply: a Rust overlay has no `insertions/`, the
   script refuses one in a Rust project, and its call of `bin/cc-insert.sh`
   (`cc-baseline-verify.sh:357`) runs only when `language` is `c`. Part 4 is
   the Rust run record of §4.3, *Banked runs*.
2. **Push guard** (`cc.md:111-114`). `bin/cc-pre-push.sh` moves to the
   common layer unchanged; it reads `DECISIONS.md`, not code.
3. **Preflight checks** (`cc.md:139-144`). In a Rust project:

   | Check | Needed by | Hold reason when it fails |
   |---|---|---|
   | `bin/rust-context.sh --check` exits 0 (the SDK's nightly and its rustdoc answer; §4.2) | `extract`, `enforce` | `rust-context:<reason>` (new) |
   | `bin/creusot-identity.sh` exits 0 (§5) | `enforce`; `evaluate` without `--readiness-only` | `tool-identity:<suffix>`, unchanged |

   The hold table (`cc.md:556-570`) gains the row `PREFLIGHT-HOLD` /
   `rust-context:<reason>` / "the Rust context of phase 1 cannot be
   computed" / "the Creusot SDK installed, or a crate that builds" /
   "extract, and everything after it". `tool-identity` keeps its name, so
   the bench's reading of that hold is unchanged; the identity is still not
   needed before phase 3, and `overlay_dir` stays `null` until phase 3
   (`toe-profile.md:71`). `cc-specs/` is installed for every `cc` project
   already (`auto-wp.py:558-633`).

### 4.2 Phase 1 — English extraction

- **The build context** is computed first, by `bin/rust-context.sh` (Rust
  layer, new): on a copy of `DIR/` with `--target-dir` outside the project
  (the rule of `time-loop/SKILL.md:81-84`: cargo rewrites `Cargo.lock`), it
  records in `PREFIX-cc7/repro/rust-context.tsv` the package, its targets,
  the features (`--no-default-features` or not), the target triple, the
  `overflow-checks`, `debug-assertions` and `panic` settings of the analysed
  profile, the rustdoc `format_version`, the digest of `Cargo.lock`, the
  `edition` of each target (a target before 2024 fails `--check` with
  `rust-context:edition`, §1.2), and the source files of the build, read
  from the dep-info (`.d`) files rustc writes for it, whatever their
  extension (the file list N1 reads, 3N3). `--check` also fails with
  `rust-context:cargo-config` when a `.cargo/config.toml` or `.cargo/config`
  sits in an ancestor of `DIR/` (cargo would read it from there, and the
  scratch tree of §4.3 is elsewhere), and with `rust-context:why3find-json`
  when the pristine package has a `why3find.json` at the root `cargo
  creusot` reads (§4.3, *Banked runs*), and with `rust-context:creusot-dep`
  when a dependency carries Creusot specifications of its own (§5.4 A3).
  (Creusot itself compiles with `-Cpanic=abort -Coverflow-checks=off`,
  *repo: `creusot@f15b985:creusot-args/src/lib.rs:4-17`*; what that means
  for the shipped profile is §5.3.) A crate whose build needs system
  libraries for linking only (sudo-rs needs `libpam0g-dev`,
  `design/sudo-rs-test.md:37`) is documented and translated without them
  if rustdoc and `cargo creusot` do not link *(assumed; spike check S1)*;
  otherwise the package goes in the project's `.workshop/autowp-packages/`
  (`templates/rust/workshop/autowp.yaml:18`), not in the sandbox's list.
  It writes no overlay. A crate that does not build fails it, and the run
  holds `rust-context:build` in phase 1, where a C crate would not hold:
  rustdoc needs a building crate.
- **The function list** comes from rustdoc's JSON, as decided in
  `cc-on-rust.md:78-90`: `bin/rust-functions.sh` (Rust layer, new) runs
  `cargo +nightly-2026-12-06 rustdoc --document-private-items --
  -Z unstable-options --output-format json` with that context, keeps every
  function and method with a body under the scope, and writes
  `PREFIX-cc7/repro/functions.txt` (`LC_ALL=C sort`) and
  `functions.spans.tsv` (key, file, first and last line, from rustdoc's
  `span`). Rules:
  - The key is rustdoc's path **with the generic arguments of the trait and
    of the type**: `module::Type::method`, `<module::Type<A> as
    module::Trait<B>>::method`. Two impls of `From<A>` and `From<B>` for one
    type are two keys.
  - **A duplicate key fails the script**; it never merges (`sort -u` is not
    used).
  - Functions nested in a body and closures are not listed by rustdoc
    *(known)*; they belong to the key of their enclosing function. No form
    sits on a closure in version 1 (§1.2): Creusot reasons about a closure
    from its body inside the enclosing proof *(assumed; spike check S6)*.
    **Counter-evidence for a returned closure** (patch P16's run, C5): a
    closure returned as `impl Fn` (`match_user`, `match_group_alias`,
    `match_group`) is `[@coma:extspec]`: its whole body is its
    precondition, so nothing in it is verified in the enclosing function's
    module, which proves only that it builds the closure; the body's
    obligations fall on every verified call (in S1 run (3) `find_item`'s
    generic call, which fails) or under the callers' E1 rows. A key whose
    module proves this way is in no proved share (C5, confirmed by the
    person 2027-01-01). E-b1 meets the same shape
    in `match_group`. **Open item for the SDK's design** (implementation
    review 2, n6): nothing computes this yet; a count of proved modules
    includes such keys (S1 run (3): 136 proved files against 134). A gate
    must read `[@coma:extspec]` on a returned closure before it counts a key
    as proved.
  - Methods of a derived impl (`#[derive(Clone)]`) are listed by rustdoc
    *(assumed; spike check S10)*; their body is macro output, which no
    erasable form can annotate (§4.3, T4), so the script writes them to
    `functions-excluded.txt` (`cc.md:261-264`) with the reason `derived`.
  - The script pins the `format_version`s it reads and fails on another
    (the value for the SDK's nightly is spike check S10).
  - A fixture per rule (§10.1).

  In phase 1 of the C driver the coordinator runs ctags (`cc.md:249-264`);
  a Rust project runs this script instead, and `cc-sandbox.sh` keeps
  installing Universal Ctags (harmless). `cfg`'d-out items do not appear in
  rustdoc's output for the recorded features, so the list is the build's.
- **The outline rules** C-O0 to C-O5 keep their text. Only C-O5's `::`
  count (`cc-lint.sh:962-964`) is meaningless for Rust; it is INFO, so it
  needs no change, and the counts it prints for Rust are documented as such.
- **The barrier rule C-B2** fails an architecture that names a function of
  the outline: a key with an underscore as a whole word, or any key
  followed by `(` (`cc-lint.sh:1215-1232`, `barrier.md:2083`). With keys
  that are rustdoc paths the whole key never occurs in prose. In a Rust
  project C-B2 also matches, for each key, its last path component and its
  `Type::method` suffix, with the same two tests (an underscore, or `(`
  after it); a last component that is a common word (`new`, `from`,
  `parse`, `default`, `fmt`, the list in the rule) stays WARN. A T17 case
  where an architecture naming `parse_command` fails (§10.1).
- **Sources of intent.** The allow-list is by extension
  (`templates/common/skills/cleanroom-sl/references/barrier.md:74-77`,
  `cc-lint.sh:738`): `.rs` files, doc comments included, are never sources,
  and neither is `Cargo.toml` (not on the list, contrary to the remark of
  `cc-on-rust.md:105`). A crate's `README*`, `docs/*.md` and man pages are.
  That sudo-rs ships man pages as Markdown under `docs/` is *(assumed)*,
  checked in PR 7 before the campaign. A person may add a source under
  `PREFIX-intent/` with a `human:` row, as today.
- **Intent approval** (`cc.md:284-325`): unchanged, including the simulated
  AO: `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated`
  reads the architecture and `DECISIONS.md` only
  (`intent-approval-gate.md:228-257`); its row `human:agent-simulated`
  keeps cap `H2` (`R-INTENT`).

### 4.3 Phase 3 — enforcement

**Onboarding.** No `creusot-launch` skill is written in version 1 (it would
change every Rust `rmf` campaign, which runs it "if installed",
`time-loop/SKILL.md:128`). The `cc` onboarding is a step of
`model-creusot-monitoring` that runs `bin/creusot-overlay.sh init PREFIX`:
it copies `PREFIX-cc7/repro/rust-context.tsv` to `PREFIX-creusot/build.tsv`,
writes the `Cargo.toml` patch (one dependency line), materializes `tree/`,
runs `cargo creusot` on the whole package, and
prints the scope map (amenable, `TOOL-LIMIT`, out of plane) of
`creusot-monitoring`'s Phase 0 (`creusot-monitoring/SKILL.md:162-190`) plus
the translation errors of out-of-scope items, each to become a `#[trusted]`
of §4.4. The Rust `rmf` and `fips` campaigns are untouched.

**The overlay `PREFIX-creusot/`**, as `PREFIX-acsl/` (`cc.md:80`):

| Path | Content |
|---|---|
| `patches/` | unified diffs against `DIR/`, at most one per file, in the forms of the grammar below; a patch may create `__awp_spec.rs` files and nothing else |
| `tree/` (ignored by git) | the materialized annotated package, `DIR/` plus `patches/`, rebuilt by `bin/creusot-overlay.sh build`: the loop's working copy; no banked record is made or checked in it (the scratch tree of *Banked runs*, 3S4) |
| `build.tsv` | the context of §4.2, copied at `init`; C-V16 checks it is the current one |
| `catalogue.tsv`, `tcb.tsv`, `verdicts.tsv` | the schemas of `overlay-ledgers.md:9-10`, `:72-74` and `:102-108`, unchanged; `unit` is the `.rs` file relative to `DIR/` |
| `logs/` | the banked runs (below, *Banked runs*), the `translate-<key>.log` of each in-scope `cannot-translate` row, and `probe-<key>/`, the probe records of each `cannot-prove` row and each `VIOLATION` |
| `probes/H10.<n>/` | the probe and its twin of a person-only proposal (§4.4) |
| `why3find.json` | one per overlay, with the provers of `prover_set` (`auto-wp.py:153-157`); `build` copies it to the root of each tree it makes, where `cargo creusot` reads it, and the gate compares that copy (*Banked runs*) |
| `scripts/` | `phi-canary.py` and `tcb-check.py`, copied from the skill as the C pair does (`model-acsl-monitoring/SKILL.md:155`) |
| `bugs-to-report/` | as the Rust skills route them |

The name follows `-acsl`'s rule (the annotation language) and matches the
globs of `bin/ledger` and `bin/check-delivery` (§2). A Rust `rmf` overlay is
`XXX-creusot/` too; the two never coexist, since a project has one driver.

#### The faithfulness design: a closed erasure grammar

**Why not the transcription of `rmf`.** A transcription workspace
(`time-loop/SKILL.md:63`) can be proved but not mechanically tied to the
shipped text: its faithfulness is a reading (`:291-295`). EAL7's ADV_IMP
needs the proved text to be the shipped text, so `cc` keeps C's shape:
patches over the pristine tree, stripped back to it by a gate.

**Why token equality alone is not enough in Rust (reviews 1B2, 2B1, 2S1).**
The C gate is sound because an ACSL comment cannot change the meaning of
the C around it. A Rust annotation can, in six ways, and the grammar closes
each one by construction rather than by inspection:

| Way an added token changes the meaning of unchanged tokens | Closed by |
|---|---|
| **Name resolution**: a `use` (glob or named), a new item, a `let`, an `extern crate` brings a name into a scope where a pristine path is resolved. The `creusot_std` prelude glob re-exports `Clone` and `vec!` *(repo: `getting-better/20260616-1739-prelude-clone-derive-ambiguous.md:4-7`, `20260616-1957-prelude-vec-macro-ambiguous.md:5-14`)* | no `use` in a pristine file except E8; every Creusot name written `::creusot_std::…`; the only names a form binds are reserved (`__awp_spec`, `__awp_s<n>`) or are N3's `snapshot`, and N1 keeps every one of them out of the **pristine package** |
| **Method resolution**: a trait brought into scope, or an inherent `impl` that adds a method | no trait import in a pristine file; no inherent `impl` anywhere; the only `impl`s are of `creusot_std` traits, in `__awp_spec.rs`, whose methods a pristine file cannot call without the trait in scope *(known: trait methods are candidates only where the trait is in scope)*. The `x@` of a spec needs no import: it expands to a stub method whose trait is imported `as _` inside the spec's own block, with mixed-site hygiene *(repo: `creusot@f15b985:creusot-std-proc/src/creusot/pretyping.rs:97-110`, `:582-591`)* |
| **Macro input, bang macros**: an attribute or a comment inside a macro invocation is input the macro may use (`stringify!`); a doc comment is a token (`#[doc]`) | no form inside the delimiters of a macro invocation or a `macro_rules!` body (T4); doc comments are kept as tokens, so a patch cannot add one; non-doc comments are not tokens at all |
| **Macro input, attribute and derive macros (2S1, 3S1)**: an attribute macro receives the item with its other attributes and its whole body, so the forms inside it too, a derive the item with all of them *(known)*; Creusot's macros re-emit the item with added `#[doc]`, `#[creusot::…]` and `#[allow(unused)]` attributes *(repo: `creusot@f15b985:creusot-std-proc/src/creusot/specs.rs:28-32`, `:66-75`, `:196-204`; `creusot.rs:229-241`)* | *Inert attributes*, below: a form sits only where every pristine attribute on its path from the crate root (the item or loop itself and every node enclosing it) is an inert built-in and every derive is of a built-in trait |
| **Configuration**: `cfg(creusot)` makes the analysed program differ from the built one; an added dependency can unify features of a shared dependency | no `cfg` form at all (T5); `Cargo.toml` gains one dependency line, and the lock and feature check of *The lock* |
| **The annotation macros themselves (2B1)**: an attribute macro rewrites the item it sits on, and may bind names with the hygiene of the user's code | the expansion at `f15b985` is read and listed (*What the macros insert*, below); the names they bind or resolve with user hygiene are table N3, which the gate keeps out of the code they wrap; the rest is tool assumption A2 (§5.4), re-read on every Creusot bump |

**What the macros insert, at `f15b985` and unchanged at `v0.15.0`** (§5.6: no
file of `creusot-std-proc/src` differs) *(repo: read in
`creusot@f15b985:creusot-std-proc/src/`; to be confirmed on the fixture by
spike check S5(a))*:

- `requires`, `ensures` (`creusot/specs.rs:24-86`, `:92-271`, the item
  built by `fn_spec_item`, `:407-435`): as the first statement of the body,
  `let _ = #[creusot::no_translate] #[creusot::spec] |result: T| -> bool {
  … };` (a closure that binds `_` only; its parameter `result` is visible to
  the spec term alone); on the item, `#[creusot::clause::…= "<tag>"]`,
  `#[doc]` attributes, and `#[allow(unused)]` on each parameter
  (`creusot.rs:229-241`). The tag is `<fn name>_<uuid v4>`
  (`creusot.rs:244-251`), so **the expansion is not deterministic**. On a
  trait method with no body, a companion associated `fn <name>_<uuid>` with
  a default body returning `PhantomData` is added to the trait
  (`specs.rs:45-64`).
- `maintains` becomes `requires` plus `ensures`, by their full paths
  (`specs.rs:519-532`); `check(terminates)` and `bitwise_proof` add one
  `#[creusot::…]` attribute (`specs.rs:279-331`); `trusted` adds
  `#[creusot::decl::trusted]` and `#[allow(creusot::experimental)]`
  (`creusot.rs:44-61`).
- `proof_assert!` becomes `{ let _ = #[creusot::spec] || -> bool {…}; }`;
  `snapshot!(e)` becomes `::creusot_std::__stubs::snapshot_from_fn(
  #[creusot::spec] || {…})` (`creusot/proof.rs:22-54`).
- `invariant`/`variant` on `while c b`: `loop { if c b else { break; } }`,
  each clause a `let _ = #[creusot::spec] || {…};` at the head of the body,
  the loop wrapped in `{ let _ = #[creusot::before_loop] || {}; … }`
  (`creusot/invariant.rs:170-205`). On `loop`, the same without the `if`.
- **On `for pat in e body`** (`invariant.rs:207-275`):

  ```
  { let mut iter = ::core::iter::IntoIterator::into_iter(e);
    let iter_old = snapshot! { iter };
    let mut produced; { produced = snapshot! { Seq::empty() }; }
    let _ = { #[creusot::before_loop] || {} };
    'lbl: loop { <invariants>
      match ::core::iter::Iterator::next(&mut iter) {
        Some(__creusot_proc_iter_elem) => { produced = snapshot! {…};
                                            let pat = __creusot_proc_iter_elem; body },
        None => break } } }
  ```

  `iter`, `iter_old` and `produced` are made with `Ident::new(…,
  for_span)`, the span of the user's `for` token (`:218-220`), so they have
  the user's hygiene and are in scope in `pat` and `body`; only the element
  binding is `def_site` (`:239`). The three `snapshot!` calls are written
  bare (`:253`, `:256`, `:267`): they resolve, with the same hygiene, to
  whatever `snapshot` macro is in scope at the loop.
- A second clause written with a full path is not grouped with the first:
  the macro collects further clauses only when the attribute path is the
  bare ident `invariant` or `variant` (`invariant.rs:129-135`), so a second
  full-path attribute stays on the generated `loop` and expands there.
- Upstream `master`, as review 2 read it (not checked here, so
  *assumed*), binds `iter` through a `match` instead of a `let`, with the
  same names and hygiene. This note is written against `f15b985`, not
  `master`.

Three facts follow, and the grammar answers each. **A capture**: a pristine
`iter` (or `iter_old`, `produced`) used in the body of an annotated `for`
resolves to the macro's binding in the analysed program
(`let mut iter = a.iter(); for x in b { iter.next(); }` type-checks when
the two iterators have one type, and advances the loop's own). Rule N3
refuses it. **A desugaring that is not rustc's**: rustc lowers `for` to
`match IntoIterator::into_iter(e) { mut iter => loop { … } }`, whose
temporaries of `e` live to the end of the loop *(known: the Rust Reference,
"Iterator loops")*; at `f15b985` they are dropped at the end of the `let`
statement *(known: temporaries of a `let` initializer)*, so a temporary of
`e` with a destructor runs it at another point. Rule E2-for refuses an
iterable that can have such a temporary. **A second difference, in the
body (3S2)**: the pattern is bound by `let pat = elem;` in a block that
then holds `body` (`invariant.rs:265-268`), where rustc binds it in the
arm, `Some(pat) => body`. Before edition 2024 the temporaries of a block's
tail expression live to the end of the enclosing temporary scope *(known:
the Reference, "Temporary scopes")*, so under Creusot's block a tail
temporary of `body` would outlive the bindings of `pat`, and under rustc
not *(assumed, not executed)*; in edition 2024 a block's tail temporaries
are dropped at the end of the block, before its locals *(known: the
edition guide, "Tail expression temporary scope")*, so the two orders
agree. Version 1 therefore takes edition-2024 packages only (§1.2,
recorded and checked by `rust-context.sh`, §4.2), and A2 is stated for
that edition. The `while` and `loop` desugarings are rustc's own lowering
*(known: the Reference, "Predicate loops")*, which A2 trusts.

**The grammar, and the tool that decides it (review 2S2).** The forms are
defined by syntactic positions (an attribute on a `fn` item, a statement of
a block, the last item of a module), which a lexer cannot decide. The gate
is therefore a parser: **`awp-rust-erase`**, a small Rust program of awp
(`sdks/creusot/rust-erase/`, a Cargo crate with a committed `Cargo.lock`)
on `syn` 2 with its `full` and `visit` features and `proc-macro2` — the
versions `creusot-std-proc` itself locks at the pin (`syn 2.0.119`,
`proc-macro2 1.0.107`, *repo: `creusot@f15b985:Cargo.lock:420-428`,
`:1043-1044`, `:1357-1358`*), so the gate and the annotation macros parse
with the same parser. It is built by the Creusot SDK, which installs
`bin/awp-rust-erase` and records its source digest in the stamp (§5.1). It
runs on the stable toolchain too, so its own tests run in CI without the
SDK (§10.1). Part 2 of `cc-baseline-verify.sh` applies each patch alone,
with no fuzz and no offset, to a scratch copy of the pristine files (the
reader `cv_patch_files` of `cc-lint.sh:6721-6812`, already
language-neutral), then runs `awp-rust-erase compare <pristine> <patched>`,
which:

1. parses both files with `syn::parse_file` (a file that does not parse
   fails; `proc-macro2`'s lexer is rustc's token grammar, so raw strings,
   nested comments and byte strings are not a separate concern, and
   non-doc comments are not tokens, doc comments are `#[doc]` attributes);
2. walks the patched tree, removes each node that is a form at its
   position (the table below), and fails on a node that names `creusot_std`
   or an `__awp` name anywhere else;
3. compares the token trees of the result and of the pristine file
   (delimiters, punctuation spacing, identifiers and literals; spans
   ignored); a failure names the patch, the file and the first differing
   token with its line;
4. checks N1 and N3 over the package and prints, for the linter, the list
   of forms it removed (`file`, line, form, enclosing item, argument text).

syn does not parse the inside of a macro invocation, so a form written in
macro input is never a node the gate removes: it stays, and the comparison
fails (T4 by construction). When the gate and rustc disagree about a
position, rustc is the backstop: the annotated tree is compiled by `cargo
creusot`, so a form the gate accepted where rustc refuses fails there. A
pristine file syn 2.0.119 cannot parse (syntax newer than it) fails the
gate, closed; whether sudo-rs parses is spike check S8. Where removing a
form changes how rustc reads the tokens around it while leaving them equal
(the tail case), the position rule of the form refuses it. Path notation:
`P::x` stands for
`::creusot_std::macros::x` (every macro is in `macros` at the pin, *repo:
`creusot@f15b985:creusot-std/src/lib.rs:84-650`*); the list of names is
generated from that module at the stamp, never written by hand (S3).

**Inert attributes (2S1, 3S1).** An attribute is *inert* when it is in the
fixed list `doc`, `inline`, `cold`, `must_use`, `track_caller`, `allow`,
`warn`, `deny`, `forbid`, `expect`, `deprecated`, `repr`,
`non_exhaustive`, `cfg`, `cfg_attr` whose yielded attributes are all in
the list, and `derive` naming only `Clone`, `Copy`, `Debug`, `Default`,
`PartialEq`, `Eq`, `PartialOrd`, `Ord`, `Hash` (the std derives, which read
the item's shape and their own helper attribute `default` only *(known)*;
the `creusot_std` derives of the same names are never in scope, since no
prelude is imported, *repo: `creusot@f15b985:creusot-std-proc/src/lib.rs:92-114`*).
A form is accepted only when **every pristine attribute, outer or inner, on
its path from the crate root is inert**: the attributes of the item or loop
it sits on, and those of every node that encloses it — the `fn` of an E2,
E3 or E4, the `impl` or `trait` of a method, each inline `mod`, each
statement or expression on the way down, the file's inner attributes and
the `mod` declarations from the crate root to the file. An attribute macro
on any of them receives the form as input *(known)*. The forms of an item
come first, before its pristine attributes (an order the parser can check;
no rustc rule is needed for it). Any other pristine attribute on the path —
`#[test]`, `#[instrument]`, a dispatch macro, a derive of a dependency —
fails the gate for every form under it, and the function is `TOOL-LIMIT`
(trap T4); S8 counts such functions with their ancestors.

In a **pristine file** (a file of `DIR/`):

| Form | Exact shape | Where (syntactic position, decided by the parser) |
|---|---|---|
| E1 | outer attributes `#[P::requires(…)]`, `ensures(…)`, `maintains(…)`, `variant(…)`, `bitwise_proof`, `check(terminates)` (the one argument accepted), and `trusted` **with no argument** (2S3) | on an `Item::Fn`, an `ImplItem::Fn` or a `TraitItem::Fn`, before its pristine attributes, which are inert; `trusted` also on an `Item::Struct`/`Item::Enum` (a type recursive under `Vec` needs it, *repo: `getting-better/20260616-2230-illegal-recursive-type-needs-trusted.md`*) |
| E1m | the outer attribute `#[P::trusted]`, no argument (revision 8, Q15) | on an `Item::Mod`, a declaration `mod m;` or an inline `mod m { … }`, **outside the scope**: no file and no item under it is in `--dir`, and it is not an ancestor of the scope; before its pristine attributes, which are inert, as is every attribute on its path from the crate root; under the conditions of §4.3 *A module hatch*. The macro re-emits its input after two attributes (*repo: `creusot@f15b985:creusot-std-proc/src/creusot.rs:44-55`*); that rustc hands a non-inline module to it under `proc_macro_hygiene`, which `cargo creusot` enables (`creusot-args/src/lib.rs:10`), is *(assumed; S7(c))* |
| E2 | one outer attribute `#[P::invariant(…)]` (several facts are one conjunction `&&`), and on a `while` or `loop` at most one `#[P::variant(…)]` after it | on an `Expr::ForLoop`, `Expr::While` or `Expr::Loop` itself; on a `for`, also E2-for and N3 below |
| E3 | a statement `P::proof_assert!(…);` or `P::proof_assert! { … }` | a `Stmt::Macro` of a block; **when it is the block's last statement, the statement before it is a `Stmt::Local`, a `Stmt::Item`, a `Stmt::Expr` with `;` or a `Stmt::Macro` with `;`, or there is none** (a positive list: removing the form must not make the statement before it the tail, 2S2; a braced `m! { … }` without `;` is a `Stmt::Macro`, not a `Stmt::Expr` *(assumed: syn 2's statement parser; a T6 canary)*, 3S2). The same rule applies to a run of trailing forms |
| E4 | a statement `let __awp_s<n> = P::snapshot!(…);`, `<n>` decimal, no `mut`, no type, no other pattern | a `Stmt::Local` of a block, under E3's tail rule; `<n>` unique in the file |
| E5 | the item `mod __awp_spec;`, no visibility, no attribute | the last item of a file module, or of an inline `mod` at module level; never in a function body, never in a module whose declaration or an ancestor's carries a pristine `#[path]` (2N2) |
| E9 | the outer attribute `#[P::check(ghost)]` plus a per-impl contract (the person's decisions of 2026-12-31, revision 11): in scope a structural `#[P::ensures(…)]` proved from the body (`Hostname`: `*result == self.0`); under an E1m `#[P::ensures(true)]`; a stronger one only where an in-scope proof needs it, per impl, listed and approved by a person | only on an `ImplItem::Fn` named `deref` in an `impl … Deref for …`, or `deref_mut` in an `impl … DerefMut for …` (the trait path's last segment), before its pristine attributes, at most once; nowhere else: in scope and out of scope alike |
| E8 | `use ::creusot_std::macros::snapshot;` | the first item of a module (after its inner attributes) that holds an E2 `for`, at most once per module; it binds the macro name the `for` expansion calls bare, which N1 keeps out of the pristine package |
| — | a `//` or `/* */` comment, such as `// model: <name>` and `// tcb: <id>` | anywhere: non-doc comments are not tokens, so they are not macro input either (2N6) |

Forms E6 (`extern crate creusot_std;` and crate features) and E7 (a trait
imported `as _`) of revision 2 are **withdrawn**: at the pin, `cargo
creusot` passes `-Zcrate-attr=feature(stmt_expr_attributes)`,
`feature(proc_macro_hygiene)` and the other features itself *(repo:
`creusot@f15b985:creusot-args/src/lib.rs:4-17`)*, a Cargo dependency is in
the extern prelude so `::creusot_std::…` resolves with no `extern crate`
*(known, edition 2018 and later)*, and `x@` needs no trait in scope (table
above). Spike checks S2 and S4 confirm both on the fixture; if either
fails, the note is revised before PR 2 (X3). Form E1m of revision 5
(`#[P::trusted]` on an out-of-scope `mod`), withdrawn in revision 6
(5B1), is **back in revision 8** by the maintainer's decision Q15, with
the checks 5B1 asked for: a trusted `mod` makes every item under it
trusted (`is_trusted_item`, *repo:
`creusot@f15b985:creusot/src/backend.rs:174-192`*: the walk up from an
impl or a method stops at the first trusted `Mod`), the impls included,
so no `__refines` module is written for them (`translation.rs:88-97`
filters the impl itself), their added bounds are not checked
(`validate/traits.rs:165-175`), the type invariants of what they return
are assumed (`ty_inv.rs:318-350`), and a clause or a lemma under it would
be assumed with no row. Each of the four is now listed in the E1m row or
refused, and recomputed by the gate (*Out-of-scope code*, *A module
hatch*).

**E2-for, the iterable at the pin (3S3).** A temporary is created only
where a value expression is used in a place context *(known: the
Reference, "Temporaries")*. So the rule is: **no value expression other
than a literal sits in a place context of `e`**. `awp-rust-erase` decides
it over `syn::Expr`:

- `e` and each of its subexpressions is one of `Path`, `Lit`, `Paren`,
  `Field`, `Index`, `Unary` (`*`, `-`, `!`), `Reference`, `Range`, `Cast`,
  `Binary` (no assignment operator), `Call` (whose function is a `Path`)
  and `MethodCall`; any other variant (a block, `if`, `match`, a closure, a
  macro, `try`, a struct literal) fails;
- the operands in a place context — the receiver of a `MethodCall`, the
  operand of `&`/`&mut` and of `*`, the base of a `Field` or `Index`, the
  operands of a comparison operator (which takes them by reference
  *(known)*) — are each a *place*: a single-segment path naming a binding
  of the enclosing function (a parameter, `self`, a `let`, a pattern of an
  enclosing `for`, `match` or `if let`, which the parser tracks), a
  literal, or a `Field`, `Index` or `*` of a place, in parentheses or not.
  A path to a `const` or `static` is not a place here (a `const` of a type
  with a destructor gives a temporary);
- every other operand (a `Range` bound, a `Call` or `MethodCall` argument,
  a `Cast` or arithmetic operand, an `Index` index) is any expression of
  the first item, recursively.

Decided cases (each a T7 canary): `0..n`, `0..v.len()`, `a..=b - 1`,
`v.iter()`, `&self.items`, `self.map.keys()`, `v[i].iter()` are accepted;
`make().iter()` and `CONST.iter()` are refused, and so are
`v.iter().enumerate()` and `(0..n).rev()` (4N5), whose receivers
`v.iter()` and the parenthesised range are values in a place context: the
syntax cannot tell a by-value `self` (no temporary is kept) from an
auto-referenced one, so they are refused, and S8 counts these loops, the
`.rev()` ones apart (R5). Such an `e` creates no temporary with a destructor other than the
iterator itself, so the early drop of the desugaring above changes
nothing. Any other `e` fails the gate for that loop: its invariant
is `TOOL-LIMIT` until a Creusot bump whose `for` desugaring keeps `e`'s
temporaries (as `master`'s `match` does) lifts the rule after the re-read
of §5.4.

In a **file the patch creates**: its name must be `__awp_spec.rs`, at the
path rustc reads for the `mod __awp_spec;` of E5 *(known: the 2018
module-path rule)*: `src/__awp_spec.rs` for the crate root (`lib.rs`; a
package with both a `lib` and a `bin` target puts E5 in the `lib` root only,
since `lib.rs` and `main.rs` would both map to that one file);
`src/a/__awp_spec.rs` for `src/a.rs` or `src/a/mod.rs`; `src/a/b/__awp_spec.rs`
for an inline `mod b` of `src/a.rs`. The whole file must erase to nothing,
as a new file under C must strip to nothing (`cc-baseline-verify.sh:566-568`).
Its erasable items are: inner attributes `#![allow(…)]` (the spec module may
silence `dead_code` and `unused` for its own items, 2N3); any `use` (the
`creusot_std` prelude glob is fine here: no pristine token is resolved in
this module); a `fn` carrying `#[P::logic]` or `#[P::logic(prophetic)]`
(with its own `requires`/`ensures`/`variant`), and the hatches of §4.5
(`#[P::logic(opaque)]`, `#[P::logic(law)]`, a `#[P::trusted]` logic `fn`),
each with its `// tcb:` comment (C-V10; the tags at the pin,
*repo: `creusot@f15b985:creusot-std-proc/src/creusot/logic.rs:245-250`*;
`open`, `sealed`, `inline` and `indirect` are not accepted in version 1);
an `impl` of `::creusot_std::model::View`, `::creusot_std::model::DeepModel`,
`::creusot_std::resolve::Resolve` or `::creusot_std::invariant::Invariant`
for a type of the package, by that path or by a name the spec file's own
`use` brings in, where every item is such a logic `fn` or an associated
`type` (*repo: `creusot@f15b985:creusot-std/src/model.rs:14`, `:53`,
`resolve.rs:23`, `invariant.rs:80`*; 3N9), its generics those of the type
and, on a `DeepModel` impl only, each type parameter bounded by
`::creusot_std::model::DeepModel` and nothing else (the `DeepModel` of a
type with a derived comparison is the generated one of *A `DeepModel` for
fields*, byte for byte); a `P::extern_spec! { … }`;
comments, doc comments included. Anything else — an inherent `impl`, an
`impl` of another trait, a program `fn`, a `struct`, `enum`, `static`,
`const`, `mod`, `macro_rules!` — fails. A child module sees the private
items of its ancestors *(known)*, so a `View` of a type with private fields
is written in the `__awp_spec` of the type's module.

**Name rules.** N1 (package-wide, every source file of the pristine build
as its dep-info lists it, `.rs` or not, so a `#[path]` or `include!` target
is read too, 3N3; read by the parser; checked once at `init` and by every
gate run): no identifier starts with `__awp` or `__creusot`; none is
`creusot_std` or `snapshot`; none has the shape `<ident>_<8 hex>_<4 hex>_<4 hex>_<4 hex>_<12 hex>`
of the macros' generated names; no `extern crate … as core` (the `for`
expansion names `::core`, N3); and the pristine `Cargo.toml` has no
`creusot-std`. (The trait items of the spec traits, `view`, `deep_model`,
`resolve`, `invariant` and the associated types `ViewTy`, `DeepModelTy`,
*repo: `creusot@f15b985:creusot-std/src/model.rs:14-18`, `:53-56`*, need no
rule: with E7 withdrawn no pristine file has those traits in scope, and a
pristine method of the same name is resolved as before.) N1 reads source
files only: code from `include!` of `OUT_DIR` or from a procedural macro is
not read,
which is why §1.2 holds a crate with a source-generating `build.rs` and
leaves procedural macro output unverified (2N5). N2 of revision 2, which
confined E7, is withdrawn with it (2N1).

**N3, the names the macros bind with user hygiene (2B1).** A table, per
Creusot commit, in `templates/rust/tools/creusot-pins.txt` (section
`macro-bindings`, with a `read-at <commit>` line), never generated by a
regex over source:

| Form | Name | Bound or resolved where | Rule |
|---|---|---|---|
| E2 on `for` | `iter`, `iter_old`, `produced` | `let` bindings around `pat` and `body` (`invariant.rs:218-220`, `:252-256`) | the loop's pattern and body hold none of the three as an identifier that could resolve to a local — outside macro input, a method name (`x.iter()`), a field name and a path segment after the first are exempt, since they are not resolved as locals *(known)* (3N2); inside macro input every occurrence counts — nor as a word inside a string literal (the implicit arguments of `format!("{iter}")` take the literal's span *(known)*); every macro the body invokes is a std macro of a fixed list (`format!`, `write!`, `writeln!`, `print!`, `println!`, `eprint!`, `eprintln!`, `panic!`, `assert!`, `assert_eq!`, `assert_ne!`, `debug_assert!`, `debug_assert_eq!`, `debug_assert_ne!`, `unreachable!`, `todo!`, `unimplemented!`, `matches!`, `vec!`) or a `macro_rules!` of the package whose own body invokes only such macros (a `macro_rules!` body names locals with def-site hygiene and cannot see `iter` *(known)*; a procedural macro could emit call-site identifiers) |
| E2 on `for` | `snapshot` (a macro) | called bare at the loop (`:253`, `:256`, `:267`) | E8 imports it; N1 keeps `snapshot` out of the package, so neither a pristine `macro_rules! snapshot` (textual scope wins over imports *(known)*) nor a pristine call can meet it |
| E2 on `for` | `Some`, `None`, `::core` | the `match` arms and the iterator calls (`invariant.rs:252`, `:264-265`, `:271`), at the `for` token's span | `Some`/`None`: none needed, fails closed: a pristine `Some` or `None` in scope at the loop (an imported variant of another enum) makes the match ill-typed, and the annotated tree does not compile (3N1). `::core`: N1 refuses an `extern crate … as core`, the one way to rebind it |
| E1 `requires`/`ensures` | `result` | the parameter of the spec closure (`specs.rs:136-138`) | none needed: visible to the spec term only; the spec author is told that `result` shadows a parameter of that name in a clause |
| E1 on a bodiless trait method | `<name>_<uuid>` | a companion associated fn (`specs.rs:45-64`) | N1's uuid shape |

The pattern `pat` itself is bound by `let pat = elem;` inside the arm: it
may shadow the three names in the body, and N3 refuses the identifiers
anyway. The iterable `e` is evaluated before `iter` is bound and may name
anything. A canary per row (T7).

**Why this is sound by construction.** Erase the forms from the patched
file: what is left equals the pristine tokens, so the program text is the
shipped text. Each name a form binds is reserved or kept out of the
pristine package (N1), and each name a form's *macro* binds around pristine
code is kept out of that code (N3), so no pristine path resolves
differently; no form adds a trait to the scope of a pristine call; no form
sits inside the input of a bang macro, and an attribute or derive macro
never sees a form, since every pristine attribute on a form's path from the
crate root is inert; no form is a `cfg`; E2-for removes the desugaring
difference of the iterable, and the edition-2024 scope the one of the
body's tail. A spec file is a new module that no
pristine token names (N1), so its contents are visible to proofs only.
What remains is trusted of the tool and named: that Creusot gives ghost and
spec code no effect on the program it analyses (A1), and that its loop
desugarings, with the insertions listed above, are equivalent to rustc's
for the programs the grammar admits (A2) (§5.4). And the grammar needs no
list of what is forbidden: a ghost field, a ghost parameter, a `ghost!`
block, a `derive`, a `use` of a name, `let original = snapshot!(…)` with a
free name, `#[P::trusted(terminates)]`, a contract on a closure — none is a
form, so each leaves tokens the pristine file does not have, and the gate
fails. A snapshot name used by program code survives the erasure, and since
no pristine identifier starts with `__awp`, the comparison fails there too.

**Behaviour the added lines change.** The annotated file has more lines, so
`line!()`, `column!()` and `Location::caller()` differ in the analysed
program *(known)*. The shipped crate is the pristine one, so nothing
shipped changes, but no proved property may depend on them: the linter
WARNs on an outline key whose body names one of them, and the row's
contract may not mention its result (2N4).

**What this costs.** Annotations are verbose (full paths; long specs move
into `__awp_spec` predicates). A file whose code uses the std `vec!`, a
`str` iterator or a derive Creusot cannot translate gets no help from the
prelude's replacements: those functions are `TOOL-LIMIT` with a reproducer,
never a rewrite of code. The spike counts them (S8).

**Out-of-scope code of the same package (review 1B3).** `cargo creusot`
translates the whole crate, and one untranslatable item aborts it *(repo:
`getting-better/20260616-1858-println-in-main-untranslatable.md:8-18`; the
upstream remedy is `#[trusted]` on the function, `:22-24`)*. The overlay
handles that as C handles out-of-scope callees (`cc.md:63-65`), one
function at a time (revision 6), or, since revision 8, a whole
out-of-scope `mod` at a time under the checks of *A module hatch* (Q15):

- **Out-of-scope code is translated and counted, unless a module hatch
  takes it out.** Within the package nothing leaves the translation by
  scope: Creusot translates every body owner and every local trait impl
  (`translation.rs:72-98`), and the package gate counts their modules. An
  out-of-scope function with no clause has a module with its safety goals
  (overflow, indexing, panics, the callees' preconditions) under the
  default contract `true`; when it proves, nothing about it is assumed, an
  impl of it included (its `__refines` is a module like any other). Two
  things keep code out: the crate boundary, and an E1m (below). A
  dependency that does not name `creusot_std` is compiled without
  contracts and its functions get `requires(false)` unless an
  `extern_spec!` states them (*repo:
  `creusot@f15b985:creusot-rustc/src/main.rs:69-86`,
  `translation/specification.rs:429-436`*). So a workspace member as the
  scope keeps the other members out, as C's out-of-scope files are; inside
  one crate, only an E1m does.
- **A function.** When an out-of-scope function's module does not prove,
  does not translate, or a proof needs its contract, the patch puts E1
  (`trusted`, with `requires`/`ensures` when a proof needs them, and
  `check(terminates)` for a `check(terminates)` caller, *Termination*) on
  that function. Each one is a `stub` row whose `statement` is its
  contract, under the discipline below (what it assumes of panics, `^x`
  and type invariants, rules 1 and 6). A `#[trusted]` impl method keeps
  its `__refines` module: refinements are collected per impl item with no
  test of the item's trust (*repo: `translation/traits.rs:55-92`*; the
  impl itself is the one `should_translate` filters, `translation.rs:88-97`),
  so a trusted method of a trait with a contract must state a contract
  that refines it, or that module stays open (S7 confirms it on the
  fixture).
- **A module hatch (E1m, revision 8, maintainer's decision Q15).** The
  patch may put `#[P::trusted]` on an out-of-scope `mod` (the E1m row of
  the grammar) instead of filing its functions one by one. Nothing under
  it is translated: no function module, no `__refines`, no check of an
  added bound (`backend.rs:174-192`, `translation.rs:72-98`,
  `validate/traits.rs:165-175`). Review 5B1 listed four things such a
  hatch assumes with no row; each is now refused or listed, and **the
  gate recomputes every list after macro expansion, not by syntax** (9B2:
  syn sees an item-position macro invocation, an attribute macro or a
  non-built-in derive as tokens, so a `make_impl!(S, 7);` under an E1m
  would build an impl no syntactic list holds). Two independent sources,
  both of the pristine package as compiled: (A) the **rustdoc JSON** that
  `rust-functions.sh` already builds with private items (§4.2), whose
  module tree lists, under the E1m's `mod`, every function and every
  `impl` block after expansion, macro-built and derived ones included,
  with its trait path, its `for` type and each function's signature; and
  (B) the **expanded source** of the same build (`-Zunpretty=expanded`
  through `cargo creusot` on the pinned nightly), parsed by
  `awp-rust-erase forms --expanded`, which prints per E1m the same impls
  and signatures and **the callee names of each body** (the one thing
  rustdoc does not hold; the tokens of a macro invocation left in the
  expansion, such as `format_args!`, are read as rule 4 reads `unsafe`).
  The gate **fails closed when (A) and (B) disagree** on the set of
  impls or functions under an E1m, when (B) does not parse (the E1m is
  then refused and must be narrowed), and when the row's lists differ
  from them in either direction; the syntactic `forms` output is used
  only to place the E1m and the forms. (A) placing an item by its module
  in the tree, not by its span, is *(assumed; S7(c))*. The lists:
  1. **Clauses and spec files.** Under an E1m the gate refuses E1 but for
     a bare `#[P::check(terminates)]` (item 4), every E2, E3, E4, E8, and
     every spec-file item but the generated `DeepModel` impls of *A
     `DeepModel` for fields* (no lemma, no `View`, `Resolve` or
     `Invariant` impl, no `extern_spec!`). Such a `DeepModel` is a logic
     definition with no `ensures`; under the trusted `mod` it is not
     translated (`translation.rs:72-78`), so it is an uninterpreted
     function *(assumed: that a logic function under a trusted `mod` is
     opaque to an in-scope module; S7(c))*, which assumes nothing alone;
     with item 2's "assumed to refine `PartialEq`" the pair assumes that
     the type's `eq` is the kernel of a function, so an equivalence (and,
     for `Ord`, a total order), and the row says so (9N5). So no clause
     under an E1m is assumed: every function under it has the default
     contract `true`.
  2. **Impls.** The row's `statement` lists each `impl <Trait> for <Ty>`
     under it whose trait has a contract: a trait of the package with an
     E1 on one of its items, or a trait `share/creusot-std-trusted.tsv`
     lists as extern-specified (`PartialEq`, `PartialOrd`, `Ord`, `Clone`,
     `Default`, `Iterator`, …), derived impls included, each as "assumed to
     refine `<Trait>`". An impl under an E1m of a trait **declared in the
     scope** fails the gate: its refinement is an in-scope obligation.
  3. **Type invariants.** The row lists, as "invariant of `<T>`
     (assumed)", each type with an `impl P::Invariant` in a spec file that
     a function under it returns, or takes by `&mut`, by syntax (rule 6;
     the ST's line covers a type behind another name). **A fixed note, not
     a recomputed list** (patch P16's loop, `creusot-logging-spec-4.md` Q5 in
     the bench repo): the type invariant of every constant an in-scope body
     uses is assumed in that body's module (Creusot's `axiom const_<X>_spec`;
     A6, *every constant's type invariant*); `scripts/const-invariants.sh`
     lists such constants at each S1 run (S1 run (3) with patch P16: none).
  4. **Termination.** A function under an E1m is `TrustedTerminates` only
     with a bare `#[P::check(terminates)]` (`purity.rs:54-58`, which tests
     `is_trusted_item`), the one E1 accepted there; the row lists each such
     function as "terminates (assumed)", and every `PROVEN` row that calls
     it cites the E1m row (rule 3).
  
  And it **never hides an in-scope item or an in-scope callee's
  obligation**: (a) its `mod` holds no file and no item of the scope and
  is not an ancestor of it; (b) no impl of an in-scope trait (item 2); (c)
  a body under it that names an in-scope key (last path component, as
  C-V11 reads names; over-inclusive by design) fails the gate when that
  key has an E1 `requires` other than `true`, since the trusted body's
  call is no goal (`translation.rs:37-39`); the E1m is then narrowed to
  leave the caller out, where its module proves the call or it is filed
  on its own; and the row lists the in-scope keys its bodies name, which
  the ST shows with those keys; (d) a body under it that names a key filed
  `requires(false)` fails C-V15 as item (1) of *Callers that have no
  module* says, and the E1m is narrowed the same way. Every function
  under it is assumed to return, without panic, some value of its type,
  and to leave each `&mut` argument some value of its type ("`^x`
  unspecified"); its row's `statement` starts `module-hatch <path>` and
  says so. That is an assumption about each trusted function an in-scope
  proof calls, not a fact about the module: for the E1m on sudo-rs's `log`
  it is **false for some inputs** (FI-1 of
  `design/rust-cc-spike/sudo-rs-found-issues.md`: `SudoLogger::log` to
  `Sink::AuthLog` panics on a message with a write that fills the 960-byte
  syslog buffer exactly, also after a line break, followed by more text,
  or with an interior NUL; `into_global_logger` panics once the logger is
  set). **A fixed note of the E1m row on `log`** (person-only row; the gate
  does not recompute it): those counterexamples, and the statics an
  in-scope body reads under it, `log::LOGGER` (patch P16; equal to S1 run
  (3)'s computed `statics-read.txt`). After patch P16 no in-scope proof
  rests on `log`'s no-panic assumption: the only calls into `log` from
  `src/sudoers` are the three logging sites, each a bare `{false}` at the
  unspecified `OnceLock::get`, inside closures returned as `impl Fn`; a
  returned closure's body is its precondition (`[@coma:extspec]`), so that
  `{false}` is the closure's precondition on its logging branch, and no
  verified call discharges it (`find_item` fails; the other callers are
  under E1 rows). In implementation review 1's wording, confirmed by the person 2027-01-01: translated; each function's own module proves only that it builds a closure; the closure's body is its precondition, false on the logging branches; no verified call discharges it (`find_item` fails), and the two functions are in no proved share. **The row is person-only** (an `H10.<n>` proposal decided by
  the run's person, never by the simulated AO, as `open-goal`, §4.4), and
  X7 reports, per E1m, what it hides (§11.1). Canaries (T8): review 5B1's
  four cases (the `Tr`/`S`/`g`/`h` impl under an E1m not listed; an
  `Invariant` on a type returned under it not listed; `ensures(false)`
  alone on a function under it; a lemma in a spec file under it), an impl
  of an in-scope trait under it, and a body under it naming an in-scope
  key with a `requires`: each fails the gate; and, for 9B2, a
  `macro_rules!` impl of an in-scope trait under an E1m, a macro-built
  function returning an invariant type under it not listed, and a
  macro-built body naming an in-scope key with a `requires`: each fails
  through (A) or (B).
- **An impl of a bounded trait (6S1).** `creusot-std` specifies
  `PartialEq`, `PartialOrd`, `Ord`, `Borrow`, `Iterator` (and
  `ExactSizeIterator`, `DoubleEndedIterator`, `RangeBounds`) with added
  supertrait bounds: `PartialEq<Rhs>: DeepModel` with `Rhs:
  DeepModel<DeepModelTy = Self::DeepModelTy>`, `PartialOrd:
  DeepModel<DeepModelTy: PartialOrdLogic>`, `Ord: DeepModel<DeepModelTy:
  OrdLogic>`, `Borrow: DeepModel` alone, `Iterator: IteratorSpec` (*repo,
  review 6 and 7: `creusot@f15b985:creusot-std/src/std/cmp.rs:13`,
  `:23-24`, `:62`, `std/borrow.rs:12`, `std/iter.rs:119`*). Creusot checks
  those bounds on **every local trait impl**, derived or written, in scope
  or not, unless the impl itself is trusted (`validate/traits.rs:52-54`,
  `:168-175`; an impl under an E1m is), and an unmet bound is an E0277
  that aborts the translation of the whole package before any module is
  written (`translation.rs:64-65`; Creusot's test
  `tests/should_fail/bug/2254`). It is not an open `__refines`, and no E1
  removes it (`#[trusted]` on the method or the type does not make the impl
  trusted, `backend.rs:174-192`). The rule: `creusot-overlay.sh init`
  lists every local impl of these traits not under an E1m (a `derive` or
  `cfg_attr` derive active in the build, or a written `impl`). **For the
  comparison traits and `Borrow`** the patch adds, before the first
  translation, the spec-file `DeepModel` of *A `DeepModel` for fields*
  (below); a written `PartialEq<Rhs>` also needs `Rhs`'s `DeepModelTy` to
  be the same type (7N2: for `impl PartialEq<str> for SudoString`,
  `common/string.rs:112`, the model of `SudoString` is a `Seq<char>`, the
  model of `str`, `std/string.rs:14-16`; revision 11: `SudoString`'s inner
  string carries a trailing NUL, `common/string.rs:19-27`, which its
  `Deref` and comparisons strip, so a model built from the inner string's
  does not agree with the written comparison), and its `__refines` is proved
  only when the written `eq` carries an E1 `ensures` that implies
  `creusot-std`'s (`translation/traits.rs:120-163`: a refinement compares
  contracts, not bodies). **For the iterator traits and `RangeBounds`** no
  form meets the bound (`IteratorSpec` is not among the four spec-file
  traits): a package with a local impl of one that no E1m covers is **not
  in version 1**; `init` holds it with `rust-context:bounded-impl
  <path:line>`; out of scope an E1m on its `mod` removes it, in scope only
  a scope that leaves its file out (§1.2).
- **A `DeepModel` for fields (7B1, maintainer's decision of 2026-12-30).**
  A `DeepModel` on the type removes the error on the impl only. The body
  of a **derived** comparison is translated like any body
  (`translation.rs:72-85`; nothing reads `automatically_derived`) and
  compares each field with `==` or `partial_cmp`/`cmp`; each such call is
  checked against the added bounds of `creusot-std`'s specification in the
  impl's own environment, and a failure is fatal (*repo, review 7:
  `translation/function/terminator.rs:77-84`*, `check_additional_predicates`
  at `translation/traits.rs:96-117`; Creusot's test `bug/2040`). So a
  derived comparison translates only when **every field type has a
  `DeepModel`** there. The decision: the patch supplies one for every
  type the fields need.
  - **Where it lives.** In the spec file of the type's module (`__awp_spec.rs`,
    *In a file the patch creates*), never in a pristine file: an `impl<P1:
    ::creusot_std::model::DeepModel, …> ::creusot_std::model::DeepModel for
    T<P1, …>`, with the type's own generics, each type parameter bounded by
    `DeepModel` and by nothing else (the bounded `T: DeepModel` of the
    decision), one `type DeepModelTy` and one `#[P::logic] fn
    deep_model(self) -> Self::DeepModelTy` with no `requires`, `ensures`
    or `variant`. `init` writes one for each type with a derived
    comparison or `Borrow`, and for each package type reachable from such
    a type's fields through `Option`, `Vec`, `Box`, `Rc`, `Arc`, `Result`,
    a reference, a pair, an array or a slice, transitively; **and
    (revision 11) for each package type, under an E1m or not, whose
    comparison impl is called from the scope.**
  - **Out of scope** (revision 11): no model is generated for a derived
    type under an E1m except the types the clauses above name; the crash
    an inherited contract caused there is P4's (§5.5, the person's
    decision (b') of 2026-12-31). Generated models for the other ones
    (`awp-rust-erase deep-model-derived`) stay a fallback only.
  - **The listing rule (revision 11):** a model for a type under an E1m
    makes every **written** comparison impl of that type an assumed
    contract: at `d58c6ef13` a contract-less written `eq` inherits
    `creusot-std`'s `result == (self.deep_model() == rhs.deep_model())`,
    and under the E1m it is not checked. The gate lists each such impl for
    a person, who confirms that the written comparison agrees with the
    model before the model is accepted (the spike's `SudoString` case,
    where it does not: its inner string carries a trailing NUL that
    `Deref` strips, `common/string.rs:19-27`, `:90-96`, `:112-124`). With
    a **written** model, the type's **derived** comparisons are assumed
    too (their inherited contract, under the E1m), and so is each impl's
    provided `ne`; the gate lists them with the written ones.
  - **Its exact form: generated, not written.** `awp-rust-erase
    deep-model <type>` prints it from the pristine definition, and the
    gate fails a `DeepModel` impl of a type with a derived comparison whose
    text differs from that output, **except a model a person wrote and
    approved with its E1m row** (revision 11: `SudoString`); the gate then
    compares its text to the approved one. For a struct with fields `f1 … fn`,
    `DeepModelTy` is `M1` (one field), `(M1, M2)`, `(M1, (M2, M3))` and so
    on, right-nested pairs, `Mi` being `<Fi as DeepModel>::DeepModelTy`
    (`creusot-std` gives `OrdLogic` to pairs, not to longer tuples,
    `logic/ord.rs:333-347`), and `Int` for no field; `deep_model` returns
    the pairs of the fields' `deep_model()`s in declaration order. For an
    enum, `DeepModelTy` is `(Int, R)`, the `Int` the variant's index in
    declaration order and `R` the right-nested pairs of an
    `Option<…>` per variant that has fields, `Some` of its fields' model
    for the active variant and `None` for the others; `Int` alone when no
    variant has a field. An enum with explicit discriminants and a derived
    `PartialOrd` or `Ord` is refused (`rust-context:bounded-impl
    <path:line> explicit-discriminant`), since the derive orders by the
    discriminant's value; with `PartialEq` alone the index serves, as
    `src/sudoers`' `= HARDENED_ENUM_VALUE_<n>` enums need.
  - **How the faithfulness gate erases and accepts it.** The spec file is
    a new file that must erase to nothing (§4.3): the impl is one of its
    erasable items, accepted by the generator comparison above. It cannot
    change behaviour: the module is compiled under `cfg(creusot)` only, no
    pristine token names it (N1), `deep_model` is a logic function with no
    runtime existence, and `DeepModel` is in scope of no pristine call
    (only Creusot's added bounds and specifications name it). The shipped
    crate is the pristine one.
  - **What its model must satisfy, and who checks it.** For `PartialEq`:
    `a == b` exactly when `a.deep_model() == b.deep_model()`; for
    `PartialOrd`/`Ord`: `partial_cmp`/`cmp` equal to `partial_cmp_log`/`cmp_log`
    of the models; that is `creusot-std`'s contract of these methods
    (`std/cmp.rs:13-28`, `:62-63`). For a derived impl the property holds
    by construction: the derive's `eq` is the equality of the
    discriminants and the conjunction of the fields' `==` (in an order the
    expansion chooses: for `struct S<T> { a: T, b: u8 }` it tests `b`
    first, 9N3), and its `partial_cmp`/`cmp` the discriminant then the
    fields in declaration order; the generated model is equality, and that
    lexicographic order, on the fields' models, so it holds when it holds
    for each field type, which is a generated model again, a `creusot-std`
    one (A3), or a package type with a **written** comparison, whose own
    row the `open-goal` row then cites (9N6; none in `src/sudoers`). It is **not
    proved in the campaign**: Creusot's refinement of the derived `eq`
    compares its contract, which is `true`, with `creusot-std`'s
    (`translation/traits.rs:120-163`), so that `__refines` module cannot
    prove at the pin, and no E1 can be put inside a derive's output (T4).
    In scope it is an `open-goal` row, decided by the run's person with
    the argument above and the twin of S1(c) as evidence; out of scope it
    is listed in its E1m row (item 2) or is a `stub` module row (§4.4).
    *(to revise after the `#[logic(open)]` and twin runs, spike review round 1 finding 16)* At `d58c6ef13` a derived method without a contract inherits
    `creusot-std`'s (`inherited_spec`, `translation/specification.rs:428-455`,
    `:497-523`): there is no separate `__refines`, and the method's own
    module carries the goal (spike S1(c)). The
    derived method's own module (its safety goals) is proved as any
    module: for an enum with two or more variants only from `v0.15.0` on,
    which specifies the `discriminant_value` its body calls (at the old pin
    its precondition was `false`, 9B1, §5.6).
  - **When the pin alone cannot write one, and the carried patch (Q16,
    decided 2026-12-30: patch Creusot).** Two cases, read at the pin:
    (i) **a foreign type** that `creusot-std` gives no `DeepModel` (it has
    40 such impls at the pin, none for `OsString`, `OsStr`, `PathBuf`,
    `Path`, `SystemTime` or a float): the package cannot implement a
    foreign trait for a foreign type (the orphan rule, E0117 *(known)*);
    (ii) **a type parameter**: the derive's environment is the one rustc
    gives it, `T: PartialEq` (*known*), so its field calls ask `T:
    DeepModel` there, and the spec file's bound sits on the `DeepModel`
    impl, not in that environment. At the pin no spec-file item adds a
    bound to a local item's environment: `ctx.param_env` adds bounds only
    for an item with an `extern_spec!` (`ctx.rs:572-587`), and an
    `extern_spec!` of a local item is refused ("the extern_spec mechanism
    should not be used on items in crates verified by Creusot",
    `ctx.rs:640-648`); a blanket `impl<T> DeepModel for T` is E0210
    *(known)*; and the bounded form alone also fails the impl-level check
    of the derive (`Q<T>: DeepModel` asks `T: DeepModel` in that same
    environment). **No upstream version lifts either** (§5.5: read to
    `master` at `7d781eca0`, 2026-12-29, through releases `v0.15.0` and
    `v0.16.0`), so the SDK carries a minimal patch to the pinned commit
    (§5.5): **P1** adds to the environment of a derived comparison impl and
    of its methods, for each type parameter, the bounds `creusot-std`'s
    specification of the trait adds (`P: DeepModel`, and
    `P::DeepModelTy: PartialOrdLogic`/`OrdLogic` for `PartialOrd`/`Ord`),
    the bounds Creusot's own derive writes
    (`creusot-std-proc/src/creusot/derive/partial_eq.rs:35-43`); with it,
    the spec file's bounded `T: DeepModel` satisfies the impl-level check
    and the body's field calls. **P2** adds to the SDK's `creusot-std` a
    `DeepModel` for `OsString` and `OsStr`, of model `Seq<u8>` through an
    opaque logic function. What stays out is a **named limitation of
    version 1** (§1.2), held by `init` with `rust-context:bounded-impl
    <path:line> <field type>` when a derived comparison not under an E1m
    has such a field (by syntax; an alias or a field type it cannot
    classify falls to the translation, which fails closed): a field of a
    foreign type other than `OsString`/`OsStr` with no `creusot-std` model
    (`PathBuf`, `Path`, `SystemTime`, a float); out of scope an E1m on its
    `mod` removes it; in scope only a further P2 line, reviewed as P2 is,
    would. The bounded form also serves every use at a concrete type: `a
    == b` on a `Qualified<Meta<Identifier>>` needs
    `Qualified<Meta<Identifier>>: DeepModel`, which the bounded impl gives
    from the generated models of `Meta` and `Identifier`.
  - **sudo-rs `v0.2.15`** (*read in the public source at `e4cfa9cf`, not
    built*). In `src/sudoers`, 8 derived `PartialEq` in the non-test build,
    no `PartialOrd`/`Ord`, no written impl (the other derives there are
    `cfg_attr(test, …)`):

    | Type | Fields | Outcome, with the carried patch |
    |---|---|---|
    | `Span` (`basic_parser.rs:31`) | `(usize, usize)` twice | generated model `((Int, Int), (Int, Int))` |
    | `Authenticate`, `EnvironmentControl`, `ExecControl` (`ast.rs:81`, `:93`, `:105`) | none | generated model `Int` |
    | `ChDir` (`tokens.rs:429`) | `SudoPath` (`common/path.rs:14`, `inner: String`) | generated models for `ChDir` and `SudoPath` |
    | `Tag` (`ast.rs:118`) | `Authenticate`, `Option<ChDir>`, `EnvironmentControl`, `Option<String>`, `ExecControl`, `Vec<Span>` | generated model |
    | `Qualified<T>` (`ast.rs:13`) | `T` | generated bounded model; translates by **P1** (at the bare pin: held, case (ii)) |
    | `Args` (`tokens.rs:174`) | `Box<[OsString]>` | generated model `(Int, (Option<Seq<Seq<u8>>>, Option<Seq<Seq<u8>>>))`; translates by **P2** (at the bare pin: held, case (i)) |

    So the first target stays **`--dir=src/sudoers`** (Q16): nothing there
    is held at `init` with the patched SDK *(read, not run; S1(c))*. Out of
    `src/sudoers`, among others (review 7, *read*), `NameOrId<'a, T>`
    (`common/resolve.rs:16`) translates by P1 and `SuOptions`
    (`su/cli.rs:182`, `Option<OsString>`) by P2, while `User`
    (`system/mod.rs:359`, `PathBuf`) and `TouchResult`
    (`system/timestamp.rs:311`, `SystemTime`) stay out of P2 and need an
    E1m on their module, or the package does not translate. Out of
    scope there are also 3 written `PartialEq` (`TermSize`, `SudoString`
    twice, against `str` and `&str`), 8 types deriving `PartialOrd` and
    `Ord` (`system/interface.rs`, `system/time.rs`, `exec/event.rs`,
    `log/mod.rs`) and further derived `PartialEq`; **no local impl of an
    iterator trait** in the package (its `impl Iterator` are return and
    argument types, which are not impls).

Each row's reducibility is `HARD`: extending the scope removes it. The
function-level forms E2 to E4 are not used outside the scope. An
untranslatable item outside the scope that is not a `fn`, a `struct` or an
`enum` (a `static`, a `const` initializer, an `impl` as a whole, a
function a macro builds, *assumed possible*; S1 lists the errors by kind of
item) is removed only by an E1m on a `mod` that holds it; one at the crate
root, or in a `mod` that is an ancestor of the scope, has no form that
removes it, and such a crate fails exit criterion X1b (§11.1). The price
of translating out-of-scope code is the number of modules the gate
counts, and the price of an E1m is what its row assumes; X7 measures both
(§11.1).

**The discipline of a stub contract (review 2S4)**, the Rust reading of
C's (`model-acsl-monitoring/references/overlay-ledgers.md:1495-1507`,
C-V15), in `model-creusot-sl` and checked by the linter where it can be:

1. A `stub` contract on a function with a `&mut` parameter states the
   final value of each one (`ensures(^x == …)`) or its `statement` says
   "`^x` unspecified" for it; its `statement` says whether the function may
   panic. (Ownership is the frame: a `&T` parameter has none to state.)
2. Step 3 never writes a stub that says more than the callee's model
   contract; when a proof needs more, it writes a gap document with a
   `**Keys:**` line naming the callee, as under C (`:1503-1507`). A stub
   contract whose `ensures` is the literal `false`, or a `requires` the
   caller cannot meet, fails the linter (C-V15's Rust reading), except the
   `requires(false)` of *A violation* below, which is not a stub; the rest
   is Gate Φ's review of a stub, kept for Rust (`overlay-ledgers.md:961`).
3. A `PROVEN` row whose function calls an in-scope `#[trusted]` function
   cites that function's row in its `tcb` cell, so the catalogue reads
   "proved under `<id>`" (C-V3 and C-V11's Rust reading, §4.5).
4. **The kind of an in-scope `#[trusted]` is decided by the linter, not
   claimed**: a function whose span (from `functions.spans.tsv`) holds an
   `unsafe` token is kind `unsafe` (person-only, a `H10.<n>` proposal); any
   other is `stub`. So the loop cannot file `unsafe` code as merely
   untranslatable. The linter does not parse Rust: `awp-rust-erase forms`
   prints, per function, whether its span holds an `unsafe` token, in the
   syntax tree or in the tokens of a macro invocation, and whether it
   invokes a `macro_rules!` of the package whose body holds one; either
   makes the kind `unsafe`. An `unsafe` that a procedural macro emits is not
   seen, as §1.2 leaves procedural macro output unverified (3N4).
5. **An in-scope `#[trusted]` `stub` has one of two reasons, each a word
   its `statement` starts with and each with its evidence (5S1, 5N5).**
   `cannot-translate`: the row cites the banked translation error of that
   function without its `#[trusted]`: `bin/creusot-overlay.sh
   translate-probe <key>` builds a scratch tree with that one `#[trusted]`
   removed and keeps the error in `logs/translate-<key>.log`, digest in the
   `statement`; the linter fails a row with no such log, or a log whose
   error does not name the function's span. `cannot-prove`: the row cites a
   banked module record of that function **without** its `#[trusted]`,
   under the row's own contract, with a non-zero status: `prove-probe
   <key>` builds the scratch tree with that one `#[trusted]` removed,
   translates, proves the key's modules with `--no-cache` and keeps the
   records in `logs/probe-<key>/`, the module's `.coma` digest in the
   `statement`; the linter fails a row with no such record, or one whose
   status is 0. The contract is the model contract and nothing more (rule
   2). Its verdict is `TOOL-LIMIT` in the Rust reading "a goal the loop
   could not prove at the banked probe", weaker than C's (`overlay-ledgers.md:32`
   asks a filed bug or a ceiling, and Rust has no `no_ceiling_gate.py`); the
   ST says so, and lists these keys. **Bound**: the linter prints
   `in-scope trusted: <k> of <n> keys (<t> cannot-translate, <p>
   cannot-prove)`, the evaluation states it, and C-V18 fails phase 4 when
   fewer than 25% of the in-scope keys (numerator and denominator defined
   there, 6S4; not X2's share, which counts reach, 7N4) are `VERIFIED`
   untrusted with a contract row and `check(terminates)`, so that a closed package is not a trusted one. The probe
   is evidence only when its translation succeeded and its non-zero status
   is the proof stage's (a translation error makes the row
   `cannot-translate`); it is void, and the row fails, when the stub's
   contract or the contract of a callee its module copies changes: the
   linter compares the probe module's goal digest (§4.3 part 4) with that
   of a fresh `prove-probe` translation, which the gate re-runs for such
   rows (6N3). A key whose code breaks its
   contract is not `cannot-prove`: it is *A violation*, below.
6. **Type invariants (5B1).** At every call Creusot adds the user type
   invariant of each argument to the callee's preconditions and that of
   its result to its postconditions, trusted callee or not (*repo:
   `creusot@f15b985:creusot/src/backend/ty_inv.rs:318-350`,
   `backend/module_context/elaborator.rs:218-232`*), and the final value
   of a `&mut` argument is a value of its type too *(known)*. So every
   hatch that returns or mutates a value of a type with an `impl
   P::Invariant` — a `stub`, an `unsafe` or `foreign` row, an
   `extern_spec!` — is assumed to establish that invariant, and an outline
   key assumes the invariants of its arguments from an outside caller. The
   linter prints the package's invariant types (`INFO C-V3 invariants:
   <types>`) and the ST states, once, with the hatch set, that every hatch
   is assumed to establish them on what it returns or mutates (the complete
   statement), and lists with each key's `requires` the invariants of its
   parameter types; a hatch row whose signature names such a type (by
   syntax, from the forms list) says `invariant of <T> (assumed)` in its
   `statement`, or the linter fails it (a reading aid: a type that contains
   `T` behind another name is covered by the ST's line, not by this check).
   Values built by out-of-scope code are built by translated bodies, whose
   modules prove the invariant or are stubs under this rule.

**Termination (review 2S3; required, maintainer's decision Q8 of
2026-12-30).** A `#[P::variant]` on a function without
`#[P::check(terminates)]` fails the overlay lint (the trap of §3.1).
**Every `PROVEN` row's key carries `#[P::check(terminates)]`**, so its
module holds the variant goals of its loops and recursion
(`validate/terminates.rs:76-150`), and the package gate asks them proved;
the overlay lint fails a `PROVEN` row whose key lacks it (C-V18). The
`partial-correctness` row of revisions 2 to 7 is gone as a path to
`PROVEN`. A function with `check(terminates)` may call only terminating
functions *(repo: `creusot/SKILL.md:198-199`)*: callees with
`check(terminates)`, `TrustedTerminates` hatches, logic and ghost code
(`purity.rs:63-72`).

**A key whose termination is not proved** is never `PROVEN`. Either (a)
it keeps no `check(terminates)`: its module proves its other goals and
counts as proved for the package gate (it has no variant goal), and its
row is `TOOL-LIMIT` with `notes` `termination not proved` and the
evidence of a `prove-probe <key>` run with `check(terminates)` added
(non-zero on a variant goal, or the purity refusal in its log, which
names the callee); its `check(terminates)` callers cannot call it, so they
are not `PROVEN` either unless (b) is taken; or (b) it is an in-scope
stub (rule 5: `cannot-prove`, or, when its `translate-probe` with
`check(terminates)` added fails on the purity check, the reason word
**`purity-refused`** with that log, 9S1: a body that would prove its
safety goals is then trusted to buy its callers a `PROVEN`, and the ST
lists such keys as "safety goals not proved") carrying `#[P::trusted]
#[P::check(terminates)]`, its `statement` saying "terminates (assumed)":
its callers' own termination is then proved and the callee's is assumed
and cited (rule 3), as any stub's contract is; its row is `TOOL-LIMIT`,
never `PROVEN`. A key meant not to return (a server loop) is not `PROVEN`
in version 1. Neither path blocks the package gate, which counts
modules, not rows; X7 counts the keys of each path apart, and C-V18's
floor counts neither (§4.5).

**What termination costs at the pin** *(pin, read; measured by S13)*: the
purity check resolves a trait call to its impl and asks the callee's
purity (`purity.rs:300-320`), and a method with no `check` attribute is
`Impure` (`translation/specification.rs:356-361`). `creusot-std`'s
`PartialEq::eq`, `PartialOrd` and `Ord` specifications carry no
`check(terminates)` (`std/cmp.rs:10-75`), a derived method cannot carry
one (T4), and an impl item of a foreign type inherits the trait's
specification (`translation/specification.rs:371-391`, `:413-422`). So a
`check(terminates)` key is refused at the pin (and at `v0.15.0`, §5.6)
on **three kinds of call** (9S1): (1) a comparison, with `==` or an
ordering operator, of anything but a primitive (whose comparison is an
operator, not a call) *(assumed for the inherited case)*: a `String ==
&str`, a comparison of a package type, a generic `User: PartialEq<User>`
(7N5); (2) **`?` on a `Result`**: `FromResidual<Result<Infallible, E>>
for Result<T, F>::from_residual` has no `check` (`std/ops.rs:732-742`;
the `Option` one is `check(ghost)`, `:702-709`), and `src/sudoers`'
`Parsed<T>` is a `Result` (`basic_parser.rs:29`); (3) **a `for` over any
iterator but a slice's**: `Iterator::next` has no `check`
(`std/iter.rs:119-124`), `Range` specifies only `size_hint`
(`std/iter/range.rs:38-50`), and `next` is `check(ghost)` for
`slice::Iter` and `IterMut` only (`std/slice.rs:845-853`); `std/cmp.rs`
and the files of `std/iter/` and `std/collections/` carry no
`check(terminates)` (review 9, counted). Review 9's rough count over the
167 non-test functions of `src/sudoers`: 47 use `?`, 17 a `for`, 35 an
`==`/`!=` (primitives over-counted); 93 use none of the three, 59 of them
three lines or fewer; callers of a refused key are refused in turn unless
it is a stub. The parser's cost is therefore mostly (2), not (1). **The carried patch does not change this**
(§5.5: P1 adds bounds, not purity; P2 adds models), and no upstream
version does either (`std/cmp.rs` at `master` `7d781eca0` still has no
`check(terminates)`); marking derived methods terminating would not help
alone, since their own field calls go through the same specifications.
Such a key takes path (a) or (b), and counts as follows: its row is
`TOOL-LIMIT`, never `PROVEN` and never an `open-goal` (its modules prove;
what is missing is a claim, not a goal), outside C-V18's numerator and
inside its denominator, and its `check(terminates)` callers take path (a)
or cite it under (b); the package gate is not affected. Q17 holds the
patch that would lift it. The cost is the
spike's to measure before PR 2 (S13, X2), not this note's to guess.

**Assumed termination.** At the pin, a function that
is `#[trusted]` and `#[check(terminates)]` is given the purity
`TrustedTerminates`, exactly as `#[trusted(terminates)]` *(repo:
`creusot@f15b985:creusot/src/validate/purity.rs:54-58`)*, and trusted items
are left out of the termination call graph (`validate/terminates.rs:91-96`,
`:532-540`): **termination is then assumed, not proved**. `trusted(…)` with
an argument (`ghost`, `terminates`, `positive(…)`, `creusot.rs:44-61`,
`:63-99`) is not a form. `#[P::trusted] #[P::check(terminates)]` is
accepted only on a stub (in or out of scope), and its row's `statement`
says "terminates (assumed)"; every `PROVEN` row under `check(terminates)`
that calls it cites it (rule 3 above), so the assumption is never silent.
A canary: a `check(terminates)` caller of such a stub whose row does not
cite it fails (T8).

**What a `check(terminates)` row rests on (4B1).** Creusot refuses a call
from a `check(terminates)` function to one that is not: the purity check
allows a program call only to a callee of equal or greater purity
(`can_call`, `purity <= purity2`, *repo:
`creusot@f15b985:creusot/src/validate/purity.rs:63-72`*), and a trusted
callee counts as terminating only with `check(terminates)` (`:54-58`). So
every callee of such a row, contract-less or not, carries
`check(terminates)` or is a cited `TrustedTerminates` stub; a callee's loop
and recursion variants are goals of its own module
(`validate/terminates.rs:76-150`), and the package gate (*Banked runs*)
requires every module proved. The caller's module need not name the callee
for its variant to count; revision 4's span closure missed exactly that.
Tool-level canary (§10.3): a `check(terminates)` caller of a contract-less
`check(terminates)` callee whose loop has a wrong `variant` fails every row.

**A violation (5B2).** Finding that the code breaks its contract is what a
campaign is for, so it must end with a row, not with a package that never
closes. As under C, the catalogue row is `VIOLATION`, "the code breaks the
property; reported in `PREFIX-found-issues.md`" (`overlay-ledgers.md:31`),
its `evidence` `PREFIX-found-issues.md#FI-<n>` (`cc.md:444`, `:502-505`),
ruled as C rules it (`CODE-DIFFERS` from a `differs` row, or step 3's
finding with its counterexample), and checked by C-C23. Its module cannot
be proved, and its contract must not stay one that other modules are
proved under. So:

- **The record.** The row cites a `prove-probe <key>` record (rule 5) of
  the function under the contract it breaks, non-zero status, `.coma`
  digest in the FI's evidence: the finding is tied to the code it was
  found on.
- **The filing.** The patch replaces the function's clauses with
  `#[P::trusted] #[P::requires(false)]` (plus `#[P::check(terminates)]`
  when a `check(terminates)` caller needs it to compile, *Termination*),
  E1 attributes that already exist: no new form. The function then writes
  no module (trusted), and **nothing about it is assumed**: a call to it
  is a goal `false`, so a module that can reach it fails and one that
  proves passes only where the call is unreachable. This is C's wait,
  "`OPEN` and `VIOLATION` never satisfy the wait" (`overlay-ledgers.md:1457`),
  computed by the prover instead of by names, and it needs no call graph.
- **Closed with a finding.** The package gate counts such a function as
  closed with a finding, not as open. A caller that does reach it is filed
  the same way, its row `OPEN` with `waits: FI-<n>` in its `notes`, up to
  the roots; every other row goes on. C-V15 accepts `trusted` with
  `requires(false)` only on a `VIOLATION` row with its probe record or on
  an `OPEN` row whose `notes` cite a `VIOLATION` row's `FI-<n>`, never on
  `PROVEN`, `CONFORMS` or `TOOL-LIMIT`; the ST lists these keys as not
  proved. The loop cannot abuse the filing to make a row proved: it only
  removes rows. The clauses the filing removes are kept in the FI's
  evidence (the probe tree holds them), for the day the code is fixed
  (6N5).
- **Callers that have no module (6S2).** A trusted body is not translated
  (*repo, review 6: `creusot@f15b985:creusot/src/translation.rs:37-39`*), so a call in it is no goal and the
  prover finds no caller there. The linter computes that wait by names,
  as C does (`overlay-ledgers.md:1450-1457`), from the callee names
  `awp-rust-erase forms` already prints for C-V11 (last path component):
  (1) a `#[P::trusted]` function (in-scope `cannot-prove` or
  `cannot-translate` stub, out-of-scope stub) whose body names a key filed
  `requires(false)` fails C-V15 unless it is itself filed `requires(false)`
  with `waits: FI-<n>`, or its row's `notes` say why the call is
  unreachable (the ST lists those rows); (2) a `stub` module row (§4.4) is
  refused when its `.coma` text calls a function whose precondition is the
  literal `false`; (3) the reverse abuse: a row with `waits: FI-<n>`
  names, in its body, a key filed for that `FI-<n>`, and cites its own
  evidence, so a hard function cannot be taken off the frontier by citing
  an unrelated finding. **The one honest filing per kind of caller
  (7S1)**: an in-scope caller that translates without its `#[trusted]`
  (a reaching caller, or a `cannot-prove` stub) is an `OPEN` catalogue
  row citing a non-zero `prove-probe` record of its own key; an in-scope
  `cannot-translate` stub, which has no proof stage, is an `OPEN`
  catalogue row citing its `translate-<key>.log` (rule 5) instead; an
  out-of-scope stub, which has no catalogue row, is refiled in its
  `tcb.tsv` row, whose `statement` then starts `waits: FI-<n>`: it is a
  `stub` row no longer, assumes nothing (its clauses are `requires(false)`),
  and counts with the keys the ST lists as not proved. A body under an E1m
  that names a filed key has no filing: the E1m is narrowed to leave it
  out (*A module hatch*, (d)). The `notes` sentence "why the call is
  unreachable" is for a call that is unreachable, and the ST lists it.
- **Through a trait (6N1, 6N2).** On a trait impl method, the impl's
  `__refines` module is written and open whenever the trait method's
  precondition is not the literal `false` (a local trait with no contract
  included: its precondition `true` does not imply `false`, *repo, review 6:
  `translation/traits.rs:150-163`, `backend/traits.rs:26-28`*), and the
  callers through the trait cannot be found by the prover: a generic
  caller is proved under the trait's contract. That module is closed with
  a finding too, but it **blocks every row**: part 4 then fails every
  `PROVEN` and `CONFORMS` row with `banked: finding through <Trait>
  (FI-<n>)`, until the code changes; a narrower `--dir` does not remove
  the module (out-of-scope code is counted), and a function with an
  `FI-<n>` gets no `stub` row. Conservative, and stated. For an in-scope
  trait a finer filing exists: `#[P::requires(false)]` on the trait method
  too, so that every refinement of it is skipped (`backend/traits.rs:26`)
  and only the callers through the trait fail, by the prover (spike check
  S7(b); S8 counts the in-scope keys that are trait impl methods).

Canaries (§10.3): a mutant so filed leaves its caller's row not `PROVEN`
and an unrelated row `PROVEN`; a mutant in an impl method of a contracted
trait, and of a contract-less local trait, blocks every row;
`requires(false)` on a `PROVEN` row fails C-V15; (x) a `cannot-prove` stub,
a `cannot-translate` stub and an out-of-scope stub that each call a filed
mutant fail C-V15 until each is filed as (3) says for its kind, and pass
once it is, and their callers' rows are not `PROVEN`; an `OPEN` row with `waits: FI-<n>` whose body names no filed key
fails.

**The lock (review 1S7).** `bin/creusot-overlay.sh build` seeds
`tree/Cargo.lock` from the pristine lock and lets cargo add the entries of
`creusot-std` and its closure (no `--locked`; `--offline` once the SDK's
registry is seeded, `sdkcraft.yaml:164-178`). The gate fails unless every
package of the pristine lock is in the tree's lock with the same version and
checksum, and unless the features cargo resolves for each pristine
dependency (`cargo metadata`) are those of the pristine build. The SDK's
global `[patch]` may add a `[[patch.unused]]` stanza
(`time-loop/SKILL.md:81-83`); it is ignored by the comparison. The tree's
lock digest goes in every banked record. `Cargo.toml` is patched with one
`creusot-std` dependency line, the SDK's, and nothing else.

**The traps the gate closes**, each with canaries of §10.1 (the accepted
form passes, its abuse fails):

- T1 *name capture*: a glob `use P::prelude::*`, a named
  `use P::prelude::Clone`, `let original = P::snapshot!(…)`, a spec file
  that declares `fn parse` (an inherent `impl` or a program `fn`).
- T2 *snapshot leak*: `let __awp_s1 = P::snapshot!(x);` then
  `__awp_s1` in program code.
- T3 *spec file holding code*: an `impl View for T` with a non-logic `fn`;
  an `impl Clone for T`.
- T4 *macro input*: an E1 inside a `macro_rules!` invocation; an added
  `///` anywhere; an E1 on a `fn` that also carries a pristine attribute
  macro (`#[test]`, a fixture `#[trace]`), in either order; an E1 `trusted`
  on a `struct` with `#[derive(serde::Serialize)]`; a pristine
  `#[cfg_attr(feature = "x", trace)]` on the annotated item; an E3 in the
  body of a `fn` that carries a pristine attribute macro; an E1 on a method
  of an `impl` that carries one; an E1 inside an inline `mod` that carries
  one (3S1). A `#[repr(C)]` struct with an E1 `trusted` passes.
- T5 *configuration*: an added `#[cfg(creusot)]`, `cfg_attr(creusot, …)`,
  `cfg!(creusot)`; a pristine package that has one (refused, §1.2); a second
  dependency; a changed lock entry.
- T6 *parsing*: code hidden in a raw string `r#"…"#`, a nested block
  comment, a byte string; an E3 that turns a tail `if … else …` into a
  statement (`{ if c { a() } else { b() } P::proof_assert!(…); }`, 2S2);
  the same after a braced `m! { … }` without `;` (3S2), which fails, and
  after `m! { … };`, which passes; an E3 after a final `for`, `while` or
  `if` with no `;` (`{ for x in v { } P::proof_assert!(…); }`), which fails
  by the positive list, sound but a cost S8 counts (4N4); an E2 on a closure's body expression; an
  E5 inside a function body; a fixture package of edition 2021, which
  `rust-context.sh --check` holds with `rust-context:edition`.
- T7 *macro bindings (N3)*: `let mut iter = a.iter(); #[P::invariant(…)]
  for x in b { iter.next(); }` fails; the same with `produced`, with
  `iter_old`, with `println!("{iter}")` in the body, with a procedural
  macro invoked in the body, and with a pristine `macro_rules! snapshot`
  anywhere in the package; the accepted twin (the outer iterator named
  `it`) passes the gate and Creusot, and so does a body that calls
  `x.iter()` (3N2). E2-for, the decided cases of its rule: `0..n`,
  `0..v.len()`, `v.iter()`, `&self.items` pass; `make().iter()`,
  `CONST.iter()`, `v.iter().enumerate()` and `(0..n).rev()` fail (3S3,
  4N5).
- T8 *hatches*: `#[P::trusted(terminates)]`, `#[P::trusted(ghost)]` fail;
  a `#[P::trusted] #[P::check(terminates)]` stub not cited by its
  `check(terminates)` caller fails; an in-scope `#[trusted]` holding
  `unsafe` filed as `stub` fails; a `cannot-translate` row without its
  `translate-<key>.log` fails; a `cannot-prove` row without its probe
  record, or with a status-0 one, fails; an E1m on a `mod` that holds a
  file of the scope or is an ancestor of it fails the gate, and so do the
  six E1m canaries of *A module hatch*; a generated `DeepModel` edited by
  hand fails the gate; a stub returning a type with an `impl
  Invariant` whose `statement` does not say `invariant of <T> (assumed)`
  fails the linter; `requires(false)` on a row other than a `VIOLATION` or
  an `OPEN` row waiting on an `FI-<n>` fails.

The escape hatches (`#[trusted]`, `assume!`, `extern_spec!`, opaque logic,
laws) vanish under erasure by design; they are counted by C-V10 (§4.5),
not by this gate.

**Banked runs (part 4, reviews 1S1, 2S6, 3B1, 3S4, 4B1, 4S1, 4S2, 4S4).**
What `cargo creusot` does at the pin *(repo:
`creusot@f15b985:cargo-creusot/src/main.rs:23-50`,
`why3find_wrapper.rs:15-42`, `:70-115`)*: with no subcommand it translates
the package to Coma and then proves (`--only coma|prove` selects one stage);
`prove` is no longer a subcommand but would be read as a pattern, with a
warning (`why3find_wrapper.rs:118-124`), so the `cargo creusot prove` of the
Rust skills (`creusot/SKILL.md:70`, `time-loop/SKILL.md:289`) is not the
command banked here. The proof stage runs `why3find prove -j <n>
[--no-cache] --summary
--no-autodetect --no-autoload <--why3find-arg values> <files>` (at
`v0.15.0`, `why3find_wrapper.rs:88`; `--no-autodetect-provers` at the old
pin, §5.6), where the files
are the `.coma` files of the targets under `verif/`, or those its patterns
select (`name`, `name::*`, `m/*/f`, a path `verif/a/b.coma`), and it exits
non-zero when `why3find prove` does. The summary text is why3find's, not a
format Creusot defines, and whether it lists every goal is *(assumed)*; so
**the record does not parse it**. The evidence is the exit status of the
proof of one `.coma` file, a Coma module, at a time, and the gate over them
is the whole package.

**The decision of revision 5: a package gate, not a per-row closure.**
Revisions 3 and 4 computed, per row, the modules its proof rests on, from
the spans a module's declarations carry. Review 4 showed two obligations no
module assumes and therefore no span names: a trait impl's conformance, a
module `<impl item>__refines` of its own with one goal
(`creusot@f15b985:creusot/src/backend/traits.rs:11-43`), and the variant
of a contract-less callee, a goal of the callee's own module; to which a
third belongs, the safety goals of a contract-less callee (a callee with no
clause leaves no span in its caller, `spans.coma:182-189`, yet its panics
are its caller's panics). Each fix would add a reading of the Coma text
whose completeness is again *(assumed)*. Revision 5 drops the closure:

- **The rule.** No `PROVEN` or `CONFORMS` row passes part 4 unless **every
  `.coma` file the fresh translation writes** has a valid module record
  with exit status 0 (below), or is the object of a module row of
  `tcb.tsv` whose goal digest is that file's (an accepted `open-goal` row
  in scope, a `stub` module row out of scope, §4.4); a function filed as
  *A violation* writes no module and is closed with a finding. The set is read from the fresh translation's own
  output, a `verif/` that did not exist before it ran, never from the
  records: function modules, `__refines` modules, logic functions with a
  verification condition, constants with a contract, variant goals, every
  target the translation builds. What writes no module has no goal: a
  logic function whose condition is trivially true
  (`backend/logic.rs:109-111`), a refinement whose precondition is false or
  postcondition true (`backend/traits.rs:26-28`), a constant without
  contract or invariant (`backend/program.rs:66-77`), a declaration without
  a body (`:62-64`); a trusted item, whose body is not translated
  (`translation.rs:36-50`); an `extern_spec!` and an opaque logic item,
  whose clauses are assumed. Every one of those that assumes something is a
  hatch form, which C-V10 makes cite its `tcb.tsv` row (§4.5); so the
  package's assumptions are exactly its `tcb.tsv` rows (a person-only one
  only when C-V12 accepts it), A1 to A5
  (§5.4) and `rust-safety` (§4.4).
- **Why it is sound.** Each Coma module is proved under the declarations it
  carries, its callees' contracts and its lemmas' statements, copied into it
  (`filter_positive.coma:158-169`). When every module of the package is
  proved, every such contract and statement that is not a hatch is itself a
  proved goal somewhere: a lemma in its module, an impl method against the
  trait in its `__refines`, a callee's body against its contract (the
  default `true`, panics included) in its module, a variant in the module of
  the function that carries it. A cycle of program modules is partial
  correctness's usual induction, and termination is each variant's own goal
  *(known in principle)*; for logic functions the induction rests on
  Creusot's termination check of recursive logic items, which is a
  validation error before any module is written (`validate/terminates.rs`,
  `translation.rs:64-68`), not a goal (5N6). A function of another crate (`std` included) that neither
  `creusot-std` nor an overlay `extern_spec!` specifies gets the
  precondition `false`, with the lint
  `contractless_external_function` (*repo:
  `creusot@f15b985:creusot/src/lints/contractless_external_function.rs:3-11`*),
  so its caller's module fails: closed. The rule reads no span, so it needs
  no claim that spans are complete (4S2), and a dependency with no module
  needs no record (4S1).
- **Per row.** The gate says nothing about which row rests on what; per
  row it asks only that the row's **own** contract is among the proved
  goals: the fresh translation writes at least one module for the row's
  key (*The key-to-module mapping*), the key is not under a `#[trusted]`
  (its row is then `TOOL-LIMIT`, a stub, `VIOLATION` or `OPEN`, never
  `PROVEN`), and the row's
  clauses are in the forms list (C-V10). Its `tcb` cell names the hatches
  C-V11's reading finds in its text, as under C, a reading aid; **every
  `PROVEN` row is proved under the whole hatch set of the package**, which
  the ST and the evaluation list once (C-V3, §4.5).
- **How it compares with C.** Under the C driver a function is `VERIFIED`
  by its own banked WP run, and a row waits, by names in its text, for the
  contract rows of the outline keys it calls (C-V11,
  `model-acsl-monitoring/references/overlay-ledgers.md:1432-1468`); a
  `lemma`, an `axiom` or the contract of a function that is not an outline
  key is a hatch by the first word of its clause (C-V10, `:1478-1500`),
  never "proved because its module proved". That is a per-row closure by
  names, and it works for C because a C call names its callee. A Rust call
  does not (methods, traits, generics, refinement), which is why three
  rounds of per-row closure failed. The package gate is stronger than C's
  rule: a row that passes it passes every per-row reading.
- **What it costs, and how a campaign makes progress.** One open goal
  anywhere in the translation keeps every row from `PROVEN`. Progress is
  per module, and is kept: a module record stays valid while its `.coma`
  text is unchanged (below), `verdicts.tsv` marks a function `VERIFIED` when
  every module of its key has a valid status-0 record, and a catalogue row
  whose verdict rows are all `VERIFIED` stays `OPEN` with C-V7's WARN, which
  in a Rust project names the open modules it waits for, exactly as a C row
  waiting on C-V11 (`overlay-ledgers.md:1464-1468`). The linter prints the
  frontier, `banked: <k> of <n> modules proved; open: <files>`, which is the
  loop's work queue; each open module is printed with its header span and
  its impl comment (`translation.rs:164-183`), so the loop finds the item,
  and a module with no span is visibly one no form reaches (5N4). An open
  module leaves the frontier in one of six ways, each with its evidence:
  (1) its goals are proved; (2) it is an out-of-scope function, and an E1
  `trusted` takes it out of the translation (a `stub` row; *Out-of-scope
  code*); (3) it is an in-scope function the loop cannot translate or
  cannot prove, and an E1 `trusted` makes it a stub whose row is
  `TOOL-LIMIT` with the evidence and under the bound of rule 5 of the stub
  discipline, its callers "proved under" it, as C's C-V11 exit
  (`overlay-ledgers.md:1454-1457`); (4) its code breaks its contract, and
  it is filed as *A violation*: closed with a finding, its `FI-<n>`
  recorded; (5) it is a lemma, filed `logic(opaque)` with an
  `idealization` row; (6) no form reaches it (a derived method, a function
  a macro builds, one under a pristine attribute macro): when its header
  span is in a file outside the scope, a loop-writable `stub` **module
  row** names its path and goal digest, as C trusts an out-of-scope callee
  (§4.4); in scope, either a narrower `--dir` puts its file out of scope or
  a person accepts an `open-goal` row (§4.4). A module with no header span
  counts as in scope. The translation builds the target the scope belongs
  to (`--lib`, or `--bin <name>`, below); for `--bin <name>` cargo also
  compiles the package's `lib` as a primary package, so the `lib`'s
  modules are written (`creusot-args/src/options.rs:147`, *known: cargo
  sets `CARGO_PRIMARY_PACKAGE` for every target of the selected package*)
  and counted, as out-of-scope code when the scope is in the `bin` (5N1).
  Another package's modules never count. The spike measures the frontier
  on sudo-rs before any PR (X7, §11.1).

The mechanics:

- **The scratch tree (3S4, 4S4, 4N6).** `tree/` is ignored by git and
  written by the loop, and `cargo` skips `creusot-rustc` for a package it
  finds fresh in its target directory (`CARGO_TARGET_DIR` defaults to
  `<root>/target/creusot`, *repo: `creusot@f15b985:cargo-creusot/src/main.rs:173-174`*),
  so a `.coma` file edited in `tree/verif/` would be proved as it stands.
  No record is made or checked there. **Each invocation** of
  `bin/creusot-overlay.sh prove` and of part 4 builds **its own** scratch
  tree from `DIR/` and `patches/` with the code of `build` (the lock of
  *The lock* included), with no `target/` and no `verif/`, in a new
  directory `mktemp -d /tmp/awp-creusot.<uid>/run.XXXXXXXX`, outside
  `$HOME` and the project, and removes it when done; two invocations never
  share a tree, so a gate that runs during a `prove` neither deletes the
  tree under `why3find` nor hashes a half-written translation.
  `/tmp/awp-creusot.<uid>/` is created mode 0700; an invocation fails when
  it exists as a link, with another owner or with a wider mode (5N2). Each
  run directory holds a lock its invocation keeps (`flock`) and is removed
  on exit and on `INT`, `TERM` and `HUP` (a `trap`); a stale one (its lock
  free, after a `kill -9` or a reboot) is removed by the next invocation.
  Every run directory has the same depth, so a span into `creusot-std`,
  written `../`-relative from the tree (`backend.rs:117-125`), is the same
  string in every run on one SDK layout. The
  translation runs with `--span-mode relative`
  (`creusot-args/src/options.rs:15-20`, `:161-172`): every span is written
  relative to the output directory (`backend.rs:106-129`), spans into `std`
  are dropped, and the run directory's own name never appears in a `.coma`
  file, so a module's digest does not depend on where the tree is, and a
  record is portable to another host with the same SDK layout (4N2).
  Whether two translations of one tree at two run directories give
  byte-equal `.coma` files (the uuid tags of the macros, §4.3, included) is
  *(assumed)*: spike check S12(d). If uuid-shaped names appear, the digest
  is taken over the text with each N1 uuid shape replaced by its order of
  first occurrence, which renames consistently and changes no goal *(known:
  α-renaming)*. If anything else differs with the path, `prove` and part 4
  fall back to one fixed path, `/tmp/awp-creusot.<uid>/tree/`, under an
  exclusive `flock` on `/tmp/awp-creusot.<uid>/lock` held for the whole
  run; a part 4 that cannot take it within 10 minutes exits `banked: busy`,
  which the bench reads as "not evaluated", never as a failure. `build`
  writes the overlay's `why3find.json` at the tree's root, the workspace
  root `cargo creusot` reads it from (`why3find_wrapper.rs:58-68`, `:115`),
  and the gate compares that copy with the template and `prover_set` (time
  limit and provers included); a pristine `why3find.json` there is refused
  in phase 1 (§4.2). The run also writes `verif/` (the Coma files and
  `proof.json`), `target/creusot/` and `_creusot_erasure/`
  (`--erasure-check` defaults to `warn`, `options.rs:42-44`, and the
  directory is then made at the root, `main.rs:86-89`), all inside its
  tree.
- **Two commands, per Coma module (3B1).** In the scratch tree, under
  `env -i` with only `PATH`, `HOME`, `RUSTUP_HOME`, `CARGO_HOME` and
  `CREUSOT_DATA_HOME`, each set to the SDK's value (`sdkcraft.yaml:65-68`),
  `PATH` exactly `<sdk>/bin:$CARGO_HOME/bin:/usr/bin:/bin`, `<sdk>` the
  SDK's root (`/opt/creusot` in the build, `:49-51`, linked at run time),
  and `HOME` the run directory (4N6), `prove` runs exactly `cargo creusot
  --only coma --span-mode relative -- <target>` once (the translation;
  `<target>` is `--lib`, or `--bin <name>` when the scope's files belong to
  that target only, as `rust-context.tsv` records, cargo flags being passed
  after `--`, `main.rs:158`, `:278-279`), then, for each Coma module file `M` it
  proves, `cargo creusot --only prove --no-cache -j <n> verif/<M>.coma`
  (`--only` selects the stage, `main.rs:37-49`; a whole path is a pattern,
  `why3find_wrapper.rs:40`). Creusot writes one file per Coma module
  (`creusot/src/translation.rs:147`), and a `#[logic]` function with a
  contract is a module of its own with its own goals
  (`tests/should_succeed/filter_positive.rs:58-76` gives `module
  M_lemma_num_of_pos_increasing` and `M_lemma_num_of_pos_strictly_increasing`
  apart from `M_m`, `filter_positive.coma:1`, `:52`, `:88`). So each module
  has its own record and its own exit status. `prove <file>` proves the
  modules whose header span lies in `<file>`; `prove --open` proves every
  module of the fresh translation with no valid record, `__refines` and
  derived modules included.
- **The positive list**: those two argument vectors and no other (no
  `--replay`, `--why3find-arg`, `--ide*`, `--dry-run-why3find`, no other
  `--span-mode`, no cargo flag but the one target selection); no
  `RUSTFLAGS`, `CARGO_ENCODED_RUSTFLAGS`, `RUSTC_WRAPPER`, `CARGO_BUILD_*`,
  `CARGO_TARGET_*` or `CREUSOT_*` from the caller. Cargo reads
  `.cargo/config.toml` and the legacy `.cargo/config` in the directory it
  runs in and in each ancestor, and in `$CARGO_HOME` *(known)*: `prove` and
  part 4 fail on any such file on the scratch tree's path other than those
  inside the tree (copied from `DIR/`, so pristine) and the SDK's
  `$CARGO_HOME/config.toml`, and record the digest of each. The run
  directory is under `/tmp`, so a developer's `$HOME/.cargo/config.toml`
  is not an ancestor (4N6). A `PREFIX-creusot/.cargo/config.toml` is not on
  that path either (an ancestor of `DIR/` holding one is refused in phase
  1, §4.2).
- **The records.** The translation record: the argument vector and the
  environment, the identity line (§5), the run directory, the digest of the
  tree's sorted file list and contents, of each patch, of the tree's
  `Cargo.lock`, of `why3find.json` and of each cargo config file, and the
  path and sha256 of every `.coma` file it wrote. A module record: the
  argument vector and the environment, the identity line, the digest of
  `why3find.json`, the sha256 of its `.coma` file before and after the
  proof stage (equal, or the record is void), the exit status, and the
  sha256 of the captured output on the `cc-out:` line. **A module record is
  valid** when its argument vector and environment are on the positive
  list, its identity line and `why3find.json` digest are the current ones,
  its output digest matches, and its `.coma` digest equals the one the
  fresh translation of part 4 writes for that path. A Coma module is proved
  from its own text, the Why3 and prelude theories it `use`s, which the
  SDK ships and the identity binds, and the provers `why3find.json` names
  *(known)*; so the tree and patch digests are kept in the translation
  record for the reader, and are not a second lock on a module record
  (4N1): an edit of one patch voids only the records of the modules whose
  text it changes. The `proof.json` files are replay scripts, not results
  *(known)*: before the proof stage `prove` seeds the scratch `verif/` with
  those of `PREFIX-creusot/logs/proof/` and, where newer, of the loop's
  `tree/verif/`; after it, it copies the ones the run wrote to
  `PREFIX-creusot/logs/proof/<path of the .coma file>.json`; their digests
  are recorded and they are not evidence (4N7). That why3find takes a
  seeded `proof.json` as a strategy under `--no-cache`, proving every goal
  again, is *(assumed; spike check S12(c))*.
- **The key-to-module mapping (4S2).** Each per-module file starts with its
  header span and the impl it belongs to as comments, `(* #"<file>" <l>
  <c> <l> <c> *)` then `(* <impl subject> *)` (`translation.rs:165-183`
  prints a module's `attrs` and `meta` as `Decl::Comment`,
  `why3/src/printer.rs:337`; the span is the item's `def_span`,
  `backend/program.rs:100`, and for `__refines` the impl item's,
  `backend/traits.rs:34`; a monolithic test file such as
  `tests/should_succeed/spans.coma:1` shows it inline as `[#…]`). That
  span is the **head** only, a line-and-column pair (`17 4 17 27` for `fn
  foo(&self) -> u32`), in the **patched** file, whereas a key's span in
  `functions.spans.tsv` is rustdoc's whole item in the **pristine** file:
  the two are never equal for an annotated function, and an E1 shifts the
  lines of every function below it (5S2). So the mapping goes through the
  patch, by the parser that already reads both files: `awp-rust-erase
  forms` prints, per function-like node of each patched file (`fn`, impl
  and trait methods, nested `fn`s), the patched line and column of its
  head and the pristine line of the same node, the node being matched
  through the erasure (the patched tree minus its forms is the pristine
  tree). Part 4 maps a header span to a node by exact equality of file
  (relative to the tree root) and start line and column; which column the
  head starts at (the visibility, a qualifier or `fn`) and whether columns
  count from 0 or 1 is fixed by S12(a) on the annotated fixture. The node's
  pristine line then gives the key whose rustdoc span contains it, the
  innermost one, so a nested `fn` maps to its enclosing key as §4.2 says.
  The modules of a key are **all** files that map to it: the function
  module and, for an impl method of a trait with a contract, its
  `__refines` (4B1 item 2). A module with no header span, a span that
  matches no node, or a head two keys share (functions a `macro_rules!`
  builds) maps to **no key**: it still counts in the package gate, and no
  row gets it. This is the only span the gate reads, and it reads it per
  key: a key the mapping cannot place has no module, so its row cannot be
  `PROVEN` (closed), and no claim about all modules is needed. S12(a)
  measures on sudo-rs and on the annotated fixture how many in-scope keys
  it places.
- **Part 4 of the gate** builds its scratch tree, runs the translation
  command, and fails every `PROVEN` or `CONFORMS` row unless (a) every
  `.coma` file of that translation has a valid module record with exit
  status 0 or is the object of a module row (an accepted `open-goal`, or
  an out-of-scope `stub` module row) whose goal digest is that file's, and
  no `__refines` closed with a finding blocks every row (*A violation*),
  and (b) each such row's key has at least one module in that translation,
  all of them with valid status-0 records. The **goal digest** of a module
  is the sha256 of its text with every span attribute `[#"…" l c l c]` and
  every comment removed and the uuid shapes renamed as above: spans label
  goals and change no goal *(known: Why3 position attributes)*, so a patch
  that shifts lines leaves it unchanged, while a change of a callee's
  contract, which the module copies, changes it, as it changes the goals
  (5S3). Module records keep the exact digest. The same check, read from
  the records, is C-V18. A part 4 that fails (a) prints the frontier and
  fails all rows with one line, `banked: package open (<n> modules)`; the
  C-V7 WARNs say which rows are otherwise done.
- Level-1 canaries (fixture records): a module record without `--no-cache`
  fails; one with an extra `--why3find-arg` fails; one with `RUSTFLAGS` in
  its environment fails; an edited output fails; a row whose key has no
  module record fails; **a row whose own module is proved while another
  module of the translation has no record fails, and passes once that
  module has one**; a `.coma` file edited in the loop's `tree/verif/`
  changes nothing a record says, and a record whose `.coma` digest is not
  the fresh translation's fails; a `.cargo/config.toml` in an ancestor of
  the scratch tree fails; an edit of one patch voids the records of the
  modules it changes and no other. Tool-level canaries (§10.3, real
  Creusot): (i) a spec file with `#[P::logic] #[P::ensures(false)] fn __l()
  {}` used in a `proof_assert!` of a row's function: the row's module
  proves, `__l`'s does not, and part 4 fails every row; the same `__l` filed
  as `logic(opaque)` with an `idealization` row passes; (ii) review 4's
  refinement case, `trait Tr { fn foo(&self) -> u32; }`, `impl Tr for S {
  fn foo(&self) -> u32 { 7 } }`, `fn g<T: Tr>(t: &T) -> u32 { t.foo() }`,
  `fn h(s: &S) -> u32 { g(s) }`, with `ensures(result@ < 5)` on `Tr::foo`,
  `g` and `h`: `M_impl_Tr_for_S__foo__refines` stays open and `h` is not
  `PROVEN`; (iii) the `check(terminates)` caller of a contract-less callee
  with a wrong loop variant fails (*Termination*); (iv) a contract-less
  in-scope callee that can overflow keeps its caller's row, and every
  other, from `PROVEN`; (v) a
  definition-only predicate (a `View` with no contract) writes no module
  and needs no record; (vi) two `prove` runs started together and a part 4
  during a `prove` all finish with the records a lone run makes; (vii)
  review 5's case moved out of scope: the same `Tr`/`S`/`g`/`h` with `impl
  Tr for S` in a file outside `--dir`: the `__refines` is written and
  open, and `h` is not `PROVEN`; a `#[P::trusted]` on that file's `mod`
  fails the gate; (viii) a type with `impl Invariant` (`self.uid@ != 0`)
  returned by an out-of-scope function: untrusted, its module must prove
  the invariant; trusted, its row must say `invariant of <T> (assumed)` and
  the ST's line lists `T`; (ix) the two mutants of *A violation* (a caller
  blocked, an unrelated row `PROVEN`; through a trait, contracted or not,
  every row blocked); (x) a `cannot-prove` stub calling a filed mutant
  (6S2): C-V15 fails, its caller's row is not `PROVEN`.

**Skills.** `model-creusot-sl` (one unit) and `model-creusot-monitoring`
(the crate), thin deltas over `creusot-sl` and `creusot-monitoring`, as the
C pair is over `framac-sl` and `frama-c-monitoring`
(`proove-with-rocq.md:976-989`). They carry:

- `references/obligation-kinds.md` for Pearlite, keeping K1 to K6
  (`templates/c/skills/model-acsl-sl/references/obligation-kinds.md:3-10`):
  K1 a `#[logic]` mirror in `__awp_spec` and `#[P::ensures(result ==
  __awp_spec::spec(…))]`; K2 a type invariant (`impl P::Invariant` in
  `__awp_spec`) and `#[logic]` step lemmas (no ghost state in version 1;
  the ghost-fiat trap is the same); K3 an `extern_spec!` or a `#[trusted]`
  stub whose clauses are `tcb.tsv` rows; K4 `#[P::ensures(^x == *x)]` and
  shared references; K5 a build-time fact (features, `overflow-checks`),
  never a runtime object; K6 out of plane. Each with the form of the grammar
  it uses, including E4 for the initial value in a loop invariant.
- `references/model-lean.md` and `references/model-rocq.md`: Pearlite's
  `Int` is unbounded like Lean's `Int`; `x@` is the model view *(repo:
  `creusot/SKILL.md:130`)*; Rust `/` and `%` truncate toward zero (as C, and
  as `Int.tdiv`/`Int.tmod`, `Z.quot`/`Z.rem`, not `Int.div`/`Z.div`); `usize`
  subtraction panics (in Creusot, a VC) where Lean `Nat` truncates at zero.
- **The spec author is blind to bodies**, as in C (`model-acsl-sl/SKILL.md`,
  Lever 1, where it gets prototypes): the Rust spec author gets each key's
  signature from the rustdoc JSON of phase 1, never the `.rs` file.
- **The comment that names the symbol of the model** keeps its form
  `// model: <qualified name>` on the line before each transcribed clause
  (`obligation-kinds.md:20-33`); `phi-canary.py` gets a Rust reader. Gate Φ
  is the same two halves.
- `references/overlay-ledgers.md`: the Rust kinds of §4.4 and the hatch
  table of §4.5, pointing to the C file for the shared columns (Q6).

**DONE of phase 3** (`cc.md:505-509`): `bin/cc-lint.sh --overlay
PREFIX-creusot --model PREFIX-formal` exits 0, `bin/cc-baseline-verify.sh
PREFIX` exits 0, `bin/creusot-identity.sh` exits 0, and no open gap
document is addressed to `model-creusot-monitoring`.

**`differs` rows and `H9.<n>`.** Unchanged: the coordinator rules neither
`CODE-DIFFERS` nor `MODEL-INPUT` from a `differs` row
(`barrier.md:1391-1410`, `cc.md:441-448`); the table's wording "on the C"
becomes "on the code". A `CODE-DIFFERS` writes `PREFIX-found-issues.md#FI-<n>`
(`cc.md:502-505`), checked by C-C23. No agent decides an `H9.<n>` row; the
simulated AO does not either (`intent-approval-gate.md:259-263`).

### 4.4 `tcb.tsv` kinds for Rust

The ten kinds stay (`overlay-ledgers.md:76-90`; `stub` is loop-writable,
`:77-78`). Three are added, all person-only (an `H10.<n>` proposal a person
decides, C-V12):

| Kind | A row says | `reducibility` |
|---|---|---|
| `unsafe` | the contract a proved row assumes of one `unsafe` block or `unsafe fn` of the scope (its path and span), which the overlay marks `#[trusted]` | `HARD` (a later Kani pass on plane `EXEC` could test it: Q3) or `IRREDUCIBLE` |
| `foreign` | what an `extern` function called from the scope does, as its `extern_spec!` states it | `IRREDUCIBLE` |
| `open-goal` (revisions 5, 6) | the goals of one Coma module **whose header span is in the scope** (or that has none) that the package gate counts and no form can take out of the translation (a derived method, a function a macro builds, one under a pristine attribute macro, §4.3 *Banked runs*): the `.coma` file's path under `verif/` and its goal digest (§4.3, part 4), the item it belongs to, and why no form reaches it. Every `PROVEN` row is proved under it; a change of the goal digest voids the acceptance, and only a change of the goals does | `HARD` (a narrower `--dir`, or a Creusot that translates the item) |

**Who decides an `open-goal` (5S3).** A person, through an `H10.<n>`
proposal, as every person-only kind (C-V12 asks `DECIDED` by a person,
`overlay-ledgers.md:515`). **No agent decides one, the simulated AO
included**: it decides the intent approval only (§4.2), as it decides no
`H9.<n>` (§4.3). A bench run with the simulated AO therefore closes its
package only when its scope has no in-scope module no form reaches, or
when the run's person decides the proposals (§10.5). The goal digest keeps
an acceptance from churning when a patch only shifts lines; a module that
copies the contract of an in-scope key whose contract the loop is still
writing changes its goals with it, so the skill has the loop settle those
contracts before it proposes the row, and X7 counts such modules (§11.1).

**Out-of-scope module rows.** A module no form reaches whose header span
is in a file outside the scope and under no E1m (a derived `PartialEq` of
an out-of-scope type, once its spec-file `DeepModel` lets the package
translate, §4.3 *An
impl of a bounded trait*: its `__refines` against `creusot-std`'s contract
of `eq` may not prove, the derived `eq` having none, *repo:
`creusot@f15b985:creusot-std/src/std/cmp.rs:13-15`*) is a `stub` row,
loop-writable, of the same shape as an `open-goal` row (path, goal digest,
item, reason), its `statement` starting `module`: out-of-scope code is
assumed under C too, and the row states exactly what is assumed, the
module's goals.

`compiler` keeps `asm!`; `toolchain` (reserved in v1) also covers a
`build.rs` that generates source. A function of the same package outside
the scope, even one that holds `unsafe` or calls FFI, is a `stub` (§4.3),
as an out-of-scope C callee is: only what the scope itself contains is
person-only. Every campaign also has one loop-writable `idealization` row
`rust-safety`, which every `PROVEN` row cites: `unsafe` code outside the
scope and in the dependencies keeps Rust's safety invariants (the
assumption of every safe-Rust proof). Q2 is decided: `unsafe` and
`foreign` rows stay person-only (2026-12-30). An E1m row is person-only
too (Q15), though out of scope. The kind of an in-scope `#[trusted]` function is
decided by the linter from its span (§4.3, *The discipline of a stub
contract*, rule 4).

**The probe and its twin (2N7).** The Rust reading of
`model-acsl-monitoring/SKILL.md:139-145`: under `PREFIX-creusot/probes/H10.<n>/`,
copies of the unit's patch with the proposed statement as the contract of
the `#[trusted]` function or `extern_spec!` and its `// tcb: <object>`
citation, proved by `creusot-overlay.sh prove` into the probe's own `logs/`;
and a twin, the same run with the goal replaced by a
`P::proof_assert!(false)`-like assertion naming the statement's symbols at
the call point, that must stay unproved. Creusot has no option like
`-wp-smoke-tests` *(assumed)*, so the twin is the only vacuity check. A
probe changes no ledger and no rule reads it, as under C.

### 4.5 The overlay rules C-V0 to C-V19 in a Rust project

| Rule | Rust reading |
|---|---|
| C-V0 to C-V7 | unchanged: they read the ledgers, not the code |
| C-V8 | the profile follows the overlay: extended to `PREFIX-creusot` (today `PREFIX-acsl` only, `cc-lint.sh:19`) |
| C-V9 | today it returns nothing for an overlay not named `-acsl` (`cc-lint.sh:4557-4558`) and reads `PREFIX-acsl/frame/`. Rust: the members half is unchanged (the depth report of the model and the catalogue), keyed on `-creusot`; the frame half is replaced by the check that the function of each K2 row takes its state as `&mut T` or returns `T`, and that `T` has an `impl P::Invariant` in a `__awp_spec.rs` (ownership is the frame; there is no `frame/`). T17 case: a K2 row over a `&T` fails |
| C-V10 | the positive list of what is proved is read on Rust forms: the attribute path of E1/E2 and the macro of E3 (`requires`, `ensures`, `maintains`, `invariant`, `variant`, `proof_assert`, `logic` without `opaque`/`law`); a `logic` item is proved when the package gate passes (every module of the translation, its own included when it has one, §4.3 *Banked runs*); every form of the hatch table below cites its `tcb.tsv` row with a `// tcb: <id>` comment on the line before |
| C-V3 | unchanged; with the Rust readings below: every id of a `tcb` cell is a row, and, since the package gate proves every `PROVEN` row under the whole hatch set, the linter prints that set once (`INFO C-V3 hatches: <ids>`) for the ST, with the package's invariant types (`INFO C-V3 invariants: <types>`, rule 6 of the stub discipline); a row's own `tcb` cell names what C-V11 finds in its text, a reading aid (2S4, 3B1, 4B1) |
| C-V11 | reads names, as a reading aid (soundness is the package gate's, §4.3): a Rust reader replaces `CvFile` (`cc-lint.sh:6485-6488`), using the forms list `awp-rust-erase` prints (§4.3), which lists per function the path calls and method names of its body as syntax gives them (4N8); a name is matched to an in-scope `#[trusted]` key by its last path component, so a method call may match several keys, all of which the row then cites. T17 case: a row calling an in-scope `#[trusted]` by a path, without citing it, fails. Revision 4's case "a row whose callee has no contract fails" is withdrawn: a contract-less callee's module is a goal of the package gate |
| C-V12 | unchanged, with the kinds `unsafe`, `foreign` and `open-goal` (whose sheet's object names the module's path and goal digest, which must be the fresh translation's, and whose header span must be in the scope or absent; an out-of-scope one is a `stub` module row); `DECIDED` by a person only, never by the simulated AO (5S3) |
| C-V13 | not applicable (no allocator freshness: ownership); `INFO` |
| C-V14 | an `asm!` in the scope has a `compiler` row |
| C-V15 | an `extern` function called from the scope has an `extern_spec!` and a `foreign` row; a `#[trusted]` has a row of the kind the hatch table gives, `unsafe` when its span holds an `unsafe` token; a `stub` contract states `^x` or "unspecified" for each `&mut` parameter and says whether it may panic, and no `ensures` is the literal `false`; a stub whose signature names a type with an `impl Invariant` says `invariant of <T> (assumed)`; an in-scope `#[trusted]` row's `statement` starts `cannot-translate` (with its `translate-<key>.log`) or `cannot-prove` (with its non-zero probe record); `trusted` with `requires(false)` only on a `VIOLATION` row with its probe record, or on a row waiting on a `VIOLATION`'s `FI-<n>` whose body names a key filed for that `FI-<n>` and that cites its own evidence by kind of caller: an `OPEN` row with a non-zero probe record when the caller translates without its `#[trusted]`, an `OPEN` row with its `translate-<key>.log` for a `cannot-translate` stub, a `tcb.tsv` row whose `statement` starts `waits: FI-<n>` for an out-of-scope stub (§4.3, *A violation*, 7S1); a `#[trusted]` whose body names a key filed `requires(false)` is itself so filed or its row's `notes` say why the call is unreachable, and a `stub` module row's `.coma` calls no function whose precondition is the literal `false` (6S2); no E1 `requires` of an untrusted key is the literal `false` (6N4); a `stub` or `foreign` contract of a function called from a `check(terminates)` function carries `check(terminates)` and its statement says "terminates (assumed)" |
| C-V16 | the build context: `build.tsv` equals `PREFIX-cc7/repro/rust-context.tsv`, and every banked record used its features, target and profile |
| C-V17 | `wrapping_*`, `overflowing_*` and a profile without `overflow-checks` are listed with a disposition |
| C-V18 | the run records of §4.3 *Banked runs* (the lint side of part 4): every module of the last translation record has a valid status-0 record or a module row with its goal digest, no `__refines` closed with a finding blocks the package, and each `PROVEN` row's key has its modules among them; it prints the frontier and `in-scope trusted: <k> of <n> keys`. **The floor (6S4)**: share = (in-scope keys with a contract row in the catalogue, untrusted, and `VERIFIED`) / (in-scope keys of `functions.txt` minus those filed for an `FI-<n>`: the `VIOLATION` rows and the `OPEN` rows waiting on one); `cannot-translate` keys stay in the denominator, derived keys (`functions-excluded.txt`) are in neither. It prints that share and the same share over numerator keys that cite no `cannot-prove` stub; a numerator key carries `check(terminates)` (Q8), and a `PROVEN` row whose key lacks it fails. **The phase (7N3)**: the overlay lint takes `--phase=<n>`, which the cycle passes from the phase it runs (`cc-cycle.md`), and reads no file for it; with `--phase=4` or later a share below 25% **fails**; without the flag, or before phase 4, it prints. So that a missing flag cannot hide it, the evaluation lint, which infers the phase from `ETR.md` (`cc-lint.sh:14`, `:2931`), runs the overlay lint with `--phase=4` whenever it finds phase 4 or later. An E1m row's lists (§4.3 *A module hatch*) are recomputed from `awp-rust-erase forms` and compared here too |
| C-V19 | unchanged in form; the clause that restricts a runtime object is read in the annotated source |

**The escape hatches** (review 1S4), one table in
`model-creusot-monitoring/references/overlay-ledgers.md`:

| Form | Proved or assumed | `tcb.tsv` kind | Loop-writable |
|---|---|---|---|
| `#[trusted]` on an in-scope `fn` whose span holds `unsafe` (decided by the linter) | assumed | `unsafe` | no |
| `#[trusted]` on any other in-scope `fn` Creusot cannot translate: `statement` `cannot-translate …`, with its `translate-<key>.log` | assumed; its row is `TOOL-LIMIT`, never `PROVEN` | `stub` (`HARD`) | yes |
| the stage-1 rows of this form (spec `creusot-opaque-iterator-spec-6.md` §10.1, the spike's `scripts/run3-e1-stage1.txt`; each names the patch that removes it and is **deleted, not edited**, when that patch is built): functions 1 `<Entry as Display>::fmt` and 2 `<Verbose as Display>::fmt`, `cannot-translate`: `.rev()` on the revealed `Map<slice::Iter<usize>, _>`, no `DoubleEndedIteratorSpec for Map` (E0277), removed by none (P9 dropped; the reasoning is decision 12 of `rust-cc-spike.md`); 12 `matching_user_specs`, `.filter_map` on `Flatten<…>`, no `Flatten` model (E0277), removed by P10; 8 `check_list_permission`, `request.inspected_user != invoking_user`, a comparison on the generic `User` with no `DeepModel` (E0277, class E-b2), removed by E-b2, then [inferred] the `Flatten` behind function 12's opaque type (P10 with P11, function 12 untrusted); 9 and 10 `check_validate_permission`, `check_permission`, a specified call on the `Flatten` behind function 12's opaque type (E0277), removed by P10 with P11 and function 12 untrusted; 5 `matching_entries`, `cmd_specs` (function 12's opaque type) has no `IteratorSpec` at P8's call-site check (E0277), removed by P10 with P11 and function 12 untrusted. **The rows are the C1 probe's** (review 1, M1: one run per row with that row removed, its `translate-<key>.log` in the spike's `run18-review1-fixes/probe/`): function 7's row of the spec (`.map` on `FromFn`, removed by P12) is **deleted**, since with it untrusted the whole scope translates at stage 1, and function 8's statement is its real first stop | as the row above: assumed, `TOOL-LIMIT` | `stub` (`HARD`) | yes |
| `#[trusted]` with `#[check(terminates)]` on a stub (in scope, a `cannot-prove` stub whose termination is not proved, §4.3 *Termination* (b)) | assumed, termination included (`TrustedTerminates`, *repo: `creusot@f15b985:creusot/src/validate/purity.rs:54-58`*); cited by every `check(terminates)` caller | `stub` | yes |
| `#[trusted(terminates)]`, `#[trusted(ghost)]`, `#[trusted(positive(…))]`, `#[check(ghost)]` anywhere but E9 | — | none: **not a form** in version 1 (the gate fails) | — |
| E9: `#[check(ghost)]` and a per-impl contract on a `Deref::deref` or `DerefMut::deref_mut` impl method (revision 11) | in scope **proved**: the structural `ensures` is a goal of the method's own module, checked as ghost code; under an E1m `ensures(true)`, which assumes nothing beyond the E1m row; that row lists the seven `deref`/`deref_mut` methods, assumed to return without panic and to be ghost-pure (now that they are callable these assumptions are live; for `SudoString` this rests on the invariant of its comparison row: an empty `inner` would underflow at `string.rs:93-96`). Without a contract the method would inherit upstream's `#[requires(false)]` (`creusot-std/src/std/ops.rs:221-231`, through `inherited_spec`, `translation/specification.rs:428-463`, `:500-523`), and every call through it would be the goal `false`. **Its cost:** a body that is not pure enough for ghost code fails the purity check, and the impl then needs a narrower scope; an E1m cannot remove it (the purity check of `validate_impls` runs on every impl) | none | yes |
| `#[trusted]` on an out-of-scope `fn` of the package | assumed: its contract, and the invariants of what it returns or mutates (rule 6) | `stub` | yes |
| E1m: `#[trusted]` on an out-of-scope `mod` (revision 8, Q15) | assumed: every function under it returns, without panic, some value of its type (`^x` unspecified); the trait contracts of the impls its row lists; the invariants it lists; the terminations it lists (§4.3 *A module hatch*); each list recomputed by the gate | `stub`, `statement` `module-hatch <path>` | **no** (a person, never the simulated AO) |
| a value of type `dyn Fn(…)` or `dyn FnOnce(…)` (P3, revision 11) | assumed: no invariant, an opaque resolution and, for `Fn`, upstream's seven trusted laws (A6, satisfiable); a call through it proves only under a contract stating its `precondition`/`postcondition` | none | — |
| `SudoString`'s comparisons under the E1m on `common`, with its written model (revision 11, the person's approval of 2026-12-31) | assumed: the inherited `result == (self.deep_model() == rhs.deep_model())` of `PartialEq<str>`, `PartialEq<&str>` and the derived `PartialEq`, and each impl's provided `ne` (A6) | E1m row (person) | no |
| a local `#[trusted]` static read by an in-scope body (patch P16, `creusot-logging-spec-4.md` with the answers K1-K6 of 2027-01-01) | assumed: one uninterpreted constant `static_<NAME>` per static, the same value at every read; nothing about its value; **no type-invariant axiom** (A6). In a campaign only under an E1m: the E1 grammar takes no `static` (K1) | the E1m row's fixed note (person): the statics read, equal to S1 run (3)'s `statics-read.txt` (K2) | no |
| every constant's type invariant (Creusot at the pin, §5.6a) | assumed in each module that uses the constant; at the pin the constant's own check assumes it too (circular), **fixed upstream in `7d781eca0` (#2503, 2026-12-29), after the pin**; a trusted constant's is never checked (A6) | none; item 3's fixed note | — |
| a derived comparison under an E1/E1m whose inherited contract does not normalise (P4, revision 11) | nothing new: an `ensures`-only inherited contract is dropped for that trusted item only (A6); the item's trust is its E1/E1m row's | none | — |
| the generated `DeepModel` of a type with a derived comparison, in a spec file | a definition: nothing assumed; the agreement with the derived comparison is the derived `__refines`, an `open-goal` row in scope (§4.3 *A `DeepModel` for fields*) | none | yes (generated) |
| `#[trusted]` on an in-scope `fn` whose goals the loop cannot prove: `statement` `cannot-prove …`, with its non-zero `prove-probe` record, under the model contract, within the bound of rule 5 | assumed; its row is `TOOL-LIMIT`, never `PROVEN`, its callers "proved under" it | `stub` (`HARD`) | yes |
| `#[trusted] #[requires(false)]` on a function whose row is `VIOLATION` (or `OPEN` waiting on its `FI-<n>`) | nothing assumed: every call to it is a goal `false` (§4.3, *A violation*) | none; the row cites its `FI-<n>` | yes |
| an `open-goal` row: an in-scope module no form takes out of the translation | assumed (its goals, by goal digest) | `open-goal` | no (a person, never the simulated AO) |
| a `stub` module row: an out-of-scope module no form reaches | assumed (its goals, by goal digest) | `stub` | yes |
| `impl P::Invariant` in a spec file | proved where a translated body makes or changes the value; assumed of what every hatch returns or mutates, and of an outline key's arguments from an outside caller (rule 6) | none; the ST's line of invariant types | — |
| `#[trusted]` on a type | assumed (its invariant and model) | `stub` | yes |
| `extern_spec!` of an FFI function | assumed | `foreign` | no |
| `extern_spec!` of a Rust function of a dependency or of `std` | assumed | `stub` | yes |
| `#[logic(opaque)]` with an `ensures`; a `#[trusted]` logic function; `#[logic(law)]`/`#[law]` without a proof | assumed (an axiom) *(repo: `creusot/SKILL.md:250-251`, `:325`)* | `idealization` | yes |
| `#[trusted]` on a `proof_assert!`; `assume!`/`proof_assume!` *(repo: `creusot/SKILL.md:316-320`)* | assumed | none: **forbidden** in version 1 (FAIL) | — |
| `#[P::requires]` on an outline key, and the invariants of its parameter types | proved at every call site in the scope, assumed for the outside caller | none; listed in the ST as the key's precondition, as C-V10 reads it for C | — |
| everything `creusot-std` states: its specifications of `std` (`Vec`, `Option`, …) and its own trusted, opaque and law items and unproved-here lemmas | assumed | not a row: tool assumption A3 (§5.4), its trusted occurrences listed in a hand-checked file whose digest is in the stamp (§5.1) | — |

One canary per assumed form without its row (§10.1).

Implementation: the C-specific readers stay; the Rust readers live in the
same file behind `project_language()` (`cc-lint.sh:2499`). A separate Rust
linter would split the one home of the formats (`cc-lint.sh:6-11`). The
Rust readers do not parse Rust themselves: they read the forms list that
`awp-rust-erase forms <file>` prints (form, line, enclosing item, argument
text), so the linter and the gate share one parser. Without the binary (no
SDK) the Rust rules fail closed with `rust-erase: not installed`.

### 4.6 Phases 4 and 5 — the evaluation

As `cc-on-rust.md:154-180` says, with one correction: plane `PROOF` is
already language-neutral (`cc-lint.sh:2492-2494`), so C-C10 needs only the
entry `"rust": (CREUSOT_IDENT, "bin/creusot-identity.sh")` of
`PROVER_IDENT` and its regex. The `toe.json` key `oracles.wp`
(`templates/common/skills/cc7-sl/references/toe-profile.md:54`, `:72`) keeps
its name and means "the proof recipes of step 3" (Q5). `toe-profile.md:44`,
`:49`, `:70-71` name the overlay and the identity script by language (PR 6,
before the lift). The CEM work units do not change; ADV_ARC.1 lists every
`unsafe` block, AVA_VAN.5 adds `unsafe`, FFI, panics, integer conversions
and `Cargo.lock` (`cargo audit` is not in the SDK: a flaw hypothesis the
evaluator checks by reading), ALC names both toolchains (§5.3) and the tool
assumptions (§5.4) with `share/creusot-std-trusted.tsv` as A3's list, ATE
takes `cargo test` on a copy. The ST states once that every `PROVEN` row is
proved under the package's whole hatch set (C-V3's `INFO` line, §4.5),
since the package gate (§4.3 *Banked runs*) is what makes a row proved.

### 4.7 The gates the bench judges, in a Rust run

| Gate | C command | Rust command |
|---|---|---|
| `barrier` | `bin/cc-lint.sh --barrier <prefix>` | the same |
| `overlay` | `bin/cc-lint.sh --overlay <prefix>-acsl [--model …]` | `bin/cc-lint.sh --overlay <prefix>-creusot [--model …]` |
| `eval` | `bin/cc-lint.sh <prefix>-cc7` | the same |
| `readiness` | `bin/cc-lint.sh --phase R <prefix>-cc7` | the same |
| `baseline` | `bin/cc-baseline-verify.sh <prefix>` | the same script, Rust parts 2 and 4 |
| `identity` | `bin/framac-identity.sh` | `bin/creusot-identity.sh` |

A run's end-of-CC gate (`LOOP-DONE` with enforcement DONE and these six
PASS) keeps its definition.

## 5. Identity and the trusted base of the tools

### 5.1 The stamp (the analogue of TS-5)

The Frama-C gate checks an installed stamp against a digest the project
computes from its own files (`framac-identity.sh:9-16`, `:64-73`). Rust gets
the same pair, per architecture:

- **In the SDK (PR 4, 3S5).** A new step of `sdkcraft.yaml`, after its checks (step
  6, `:115`), builds `awp-rust-erase` and writes `share/awp-creusot.stamp`:
  `arch <x86_64|aarch64>`, `creusot <base commit>+awp.<n>` (`<n>` the
  number of carried patch files, §5.5; `fd4d85b2c+awp.2` in revision 10, `d58c6ef13+awp.<n>` from revision 11),
  one line `creusot-patch <file name> <sha256 of the file>` per file of
  `sdks/creusot/patches/`, in name order (9S2), `rust <nightly> rustup
  <version>`, `why3 <version>`, `why3find <version>`, one line per prover of
  that architecture's `share/provers` (no CVC4 on arm64,
  `sdkcraft.yaml:56-57`, `:95-107`), `creusot-std <sha256 of its source
  tree>`, `creusot-std-trusted <sha256 of share/creusot-std-trusted.tsv>`
  and `coma-prelude <sha256 of the prelude files the SDK installs>` (4S3,
  §5.4 A3), `rustdoc-format <n>`, `awp-rust-erase <sha256 of its source tree
  and lock>`, `creusot-rustc-args <sha256 of the CREUSOT_RUSTC_ARGS list>`
  (*repo: `creusot@f15b985:creusot-args/src/lib.rs:4-17`*), then the sha256
  of those lines. The build
  already checks the Creusot commit and the provers (`:116-122`); the
  nightly, the rustup version and the `creusot-std` digest are written from
  the build's own variables (`:53-55`) and computed by the step. **The
  order of the step (9S2)**: checkout of the base commit; `git apply` of
  each patch file in name order (a failure fails the build); then, all on
  the **patched** tree, the `creusot-std` source digest, the §5.1 pattern
  and its comparison with the committed `creusot-std-trusted.tsv` (which
  therefore holds P2's lines), and the build. The pins test (level 1)
  compares the base commit with `sdkcraft.yaml` and the `creusot-patch`
  lines with the files of `sdks/creusot/patches/` (names and digests); a
  tool-level canary changes one byte of a patch file and checks that the
  stamp changes and identity fails. What `cargo creusot version` prints
  from a patched tree is *(assumed)*: spike check X6 records it, and the
  identity line of `tool_identity` is built from the stamp, not from that
  output, if they differ.
  **The trusted list of `creusot-std` (5S4).** Revision 5 had a syn-based
  `awp-rust-erase trusted-set` list it by item; it is **withdrawn**: syn
  does not parse inside a macro invocation, and at the pin all 97
  `extern_spec!` blocks are macro invocations and 33 `macro_rules!` build
  trusted items per type (*repo, read in review 5:
  `creusot@f15b985:creusot-std/src/std/num.rs:26-55`, `:222-250`,
  `:303-330`*). The list is instead a committed, hand-checked file,
  `sdks/creusot/creusot-std-trusted.tsv`, one line per **occurrence**, not
  per item: file, line and matched text of every match of one fixed pattern
  over the text of `creusot-std/src` (6S3), the extended regular expression
  `#!?\[.*(trusted|opaque|law|builtin|intrinsic)|extern_spec` matched as a
  substring (`grep -rnE`, never `-w`: as a word match it loses the 25
  `trusted_trivial_if_param_trivial` lines, `_` being a word character,
  7N1), so that a line that holds an attribute opener `#[` or `#![` and,
  after it, one of `trusted`, `opaque`, `law`, `builtin`, `intrinsic`, or
  a line that holds `extern_spec`, is matched (review 7 found no attribute
  at the pin whose opener and word are on two lines), and
  `#[opaque]`, `logic(opaque, prophetic)`, `logic(law, prophetic)`, a
  full-path `#[::creusot_std::macros::logic(law)]` in a `macro_rules!`
  body, a `cfg_attr(…, builtin(…))`, `#[intrinsic("…")]` and
  `#[creusot::trusted_trivial_if_param_trivial]` are all matched (a text
  search sees macro bodies and `extern_spec!` inputs as any other line,
  and over-includes comments and prose, which the reading marks); then by
  hand the kind (`trusted`, `opaque`, `law`, `builtin`, `intrinsic`,
  `trivial-if-param`, `extern-spec`, `comment`) and the enclosing macro
  when there is one. Revision 6's narrower regex gave 873 lines at the
  pin and missed 49 occurrences of its own kinds, 60 `#[intrinsic(` and
  25 `trusted_trivial_if_param_trivial` (review 6, counted by `grep -rE`;
  revision 6's per-kind figures summed to 883, not 873). **No count is
  fixed here**: the committed file's line count is the count, and X6(b)
  checks the pattern against Creusot's own expansion. Among the lines are
  `FMap::empty`, `len_logic` and `add` (*repo:
  `creusot@f15b985:creusot-std/src/logic/fmap.rs:42-66`*).
  The SDK step re-runs the pattern, fails when its three first columns differ
  from the committed file (so a bump cannot skip the reading), and installs
  the file as `share/creusot-std-trusted.tsv`, its digest in the stamp.
  Lemmas (a `#[logic]` with an `ensures`, which `creusot-std`'s own build
  proves and the SDK does not, `sdkcraft.yaml:129-156` proving a smoke
  project only) are not listed one by one: A3 covers them through the
  `creusot-std` source digest. That no item is made trusted, opaque,
  a law, a builtin or an intrinsic by a spelling the pattern misses (an
  attribute a `macro_rules!` assembles from fragments, `#[$attr]`, none at
  the pin per review 6, or one a proc macro emits) is not assumed: spike
  check X6(b) compares the list with the expansion.
- **In the project.** `templates/rust/tools/creusot-pins.txt` holds one
  section per architecture, each the lines and the digest of that
  architecture's stamp. It is **generated by the SDK build** (an artefact of
  `sdks/creusot/`, committed in the same change as the SDK revision), not by
  Renovate, which cannot compute a digest; a level-1 test checks that the
  commit, nightly, rustup and prover versions of each section are those of
  `sdkcraft.yaml`, that its `awp-rust-erase` line is the digest of
  `sdks/creusot/rust-erase/` in the same commit (a change of the gate's
  source without a new SDK fails), and that the `read-at` commit of its
  `macro-bindings` section (N3, §4.3) is the stamp's `creusot` commit.
- **The gate.** `bin/creusot-identity.sh` (Rust layer) prints one line and
  exits 0 only when the installed stamp equals the project's section for
  the host's architecture and each line is confirmed live where the tool can
  answer: `cargo creusot version` gives `cargo-creusot 0.17.0-dev` only (at `d58c6ef13`; `0.15.0-dev` at the revision-9 pin)
  (`sdkcraft.yaml:118`), so **the commit is attested by the stamp alone**;
  the provers answer their versions; `rustup run <nightly> rustc -V`
  answers:

  ```
  cargo-creusot 0.17.0-dev (d58c6ef13+awp.<n>)+nightly-2026-12-06+x86_64+awp-creusot-<12 hex>
  ```

  It fails closed with `+UNKNOWN` (no `cargo-creusot`, no stamp) or
  `+DIRTY` (another stamp, a component that does not answer), the suffixes
  of `framac-identity.sh:18-27`, so the hold reads `tool-identity:UNKNOWN`
  or `:DIRTY` as today. It also checks that the overlay's `why3find.json`
  lists exactly the provers of `prover_set`. As for C, the gate attests what
  the install step wrote: a stamp copied by hand passes.
- **In the bench** (outside this repository; for the bench's maintainer):
  TS-5 (`config/skills/sl-awp-test/references/acceptance.md:23`) runs the
  script of the run's language, in the environment the SDK sets
  (`RUSTUP_HOME`, `CARGO_HOME`, `CREUSOT_DATA_HOME`, `sdkcraft.yaml:65-66`),
  and twice in two environments as it does for C; `drivers.md:68-70` gets a
  line `tools cc-rust: env bash python3 git cargo cargo-creusot rustup
  rustc awp-rust-erase sha256sum cut head tr awk dirname patch cat nice
  ionice timeout`, tested against the shims as A11 is. `cargo`, `rustup` and
  `rustc` on `PATH` are rustup proxies *(known)*, so TS-5 hashes, besides the
  files the line resolves to, the files they dispatch to: under
  `$RUSTUP_HOME/toolchains/nightly-2026-12-06-<triple>/bin/` `rustc`,
  `rustdoc` and `cargo`, and in the SDK `bin/` `cargo-creusot`,
  `creusot-rustc` and `awp-rust-erase` (2S8). §8 lists the rest of the
  bench's side.
- **The Store revision (2S8, 3S5).** The pins equal the stamp of an SDK
  built with the new step. The step, the stamp and the first publication
  are in **PR 4**, the PR that creates `sdks/creusot/rust-erase/`, so the
  stamped tool exists in the commit that stamps it; PR 3 holds only
  `creusot-identity.sh`, tested on fake stamps and shims. PR 4's merge to
  `main` starts `sdks.yml`, which builds the `.sdk` files and keeps them as
  workflow artifacts; it does not upload (`.github/workflows/sdks.yml:1-8`,
  `:20-22`). The maintainer tests the artifacts of that run (amd64 and
  arm64, `sdks/test-sdk.sh` and `sdks/creusot/tests/`) and runs `sdkcraft
  upload <file>.sdk --release latest/edge`, the channel the template tracks
  (`templates/rust/workshop/autowp.yaml:12-13`); the pins are generated by
  the same recipe and committed in PR 4 (a reproducible stamp: its lines are
  versions and source digests, no build path or date), so the merged
  commit and the uploaded revision agree, which the lift checks (4N3). **Any change under
  `sdks/creusot/rust-erase/`** (in PR 5, or a later fix) changes the
  stamp, so it is a new SDK revision, published, with new pins in the same
  commit (the pins test fails otherwise). **The lift (PR 6) waits for the
  Store revision whose stamp equals the pins at the commit of the lift**,
  not for a revision named by PR number. Until the Store answers, a
  workshop has no stamp and `creusot-identity.sh` prints `+UNKNOWN`;
  nothing is reachable, since the refusal stands until PR 6, and the
  level-2 identity check of §10.2 runs only in PR 6, where a missing stamp
  is a **failure**, not a skip (3N7).

### 5.2 Pinning

Creusot commit, nightly, rustup and the provers are pinned by the SDK
(`sdkcraft.yaml:43`, `:54-55`) and by the stamp, with the carried patch
files of §5.5 (`sdks/creusot/patches/`, each digested in the stamp,
the build named `d58c6ef13+awp.<n>`, §5.1). The crate's own
dependencies are pinned by its `Cargo.lock` inside the baseline, and the
tree's lock is checked against it (§4.3, *The lock*).

### 5.3 Two compilers

Creusot proves the MIR of `nightly-2026-12-06`'s frontend; the crate ships
with whatever `rust-toolchain.toml` or the integrator chooses (sudo-rs: its
`rust-version` 1.85, `design/sudo-rs-test.md:36`). The difference is a
statement of the ST and ALC, and a row of kind `compiler` when a proved row
depends on a construct whose meaning changed between the two (Q7).
`RUST_TOOLCHAIN=1.100.1` of the in-project route is not the verifier's
toolchain and is not in the stamp.

What Creusot compiles differs from the shipped build in more ways, fixed by
its own rustc arguments at the pin *(repo: `creusot@f15b985:creusot-args/src/lib.rs:4-17`)*,
each a statement of the ST and ALC:

- `-Coverflow-checks=off` and `-Cpanic=abort`: the analysed MIR has
  unchecked arithmetic and no unwinding. Creusot's own VCs for overflow and
  for reachable panics are what makes a proved function free of both
  *(assumed per construct; spike check S6)*, so its behaviour is the same
  under the shipped profile's `overflow-checks` and `panic` settings, which
  `rust-context.tsv` records (§4.2) for C-V16 and C-V17.
- `-Znext-solver=globally`: trait and method selection by the next trait
  solver, not the shipped compiler's. Tool assumption A5.
- extra language features (`stmt_expr_attributes`, `proc_macro_hygiene`,
  `rustc_attrs`, `unsized_fn_params`, `register_tool(creusot)`): they make
  rustc accept more programs and give no new meaning to a program the
  shipped compiler accepts *(known in principle)*; the pristine package
  builds with the shipped compiler, and the annotations are the only added
  text.
- An edition-2024 crate (sudo-rs, `design/sudo-rs-test.md:36`) is accepted
  by the nightly *(known: edition 2024 is stable since 1.85)*; that
  Creusot at the pin translates one is *(assumed; spike check S1)*.

### 5.4 Tool assumptions

What every Rust proof trusts of the tool, written once in the ST and ALC,
tied to the stamp's digest, and not `tcb.tsv` rows (as Frama-C's own
soundness is not one):

- **A1** Creusot gives the spec closures, the `snapshot_from_fn` calls and
  the `#[creusot::…]` attributes its macros insert no effect on the program
  it analyses (its separation of ghost and program code, *known in
  principle; assumed at `f15b985`*).
- **A2** (restated for review 2B1) Under `cfg(creusot)`, the expansion of
  each form at `f15b985` is the pristine item plus the closed set of
  insertions listed in §4.3 *What the macros insert* (spec closures,
  snapshot stubs, `#[creusot::…]`, `#[doc]` and `#[allow]` attributes, a
  companion `fn` on a bodiless trait method), and, for loops, a desugaring
  whose meaning is rustc's for the programs the grammar admits, **in
  edition 2024** (the only one version 1 takes, §1.2): `while` and `loop`
  exactly rustc's lowering; `for` rustc's except the drop point of `e`'s
  temporaries, which E2-for removes, and the `let pat` in a block around the
  body, whose tail temporaries edition 2024 drops before `pat`'s bindings
  as rustc's arm does (3S2); with the macro's names kept apart by N3. The insertions are read from the source (*repo*); **the
  equivalence of the desugarings is trusted of the tool**, and is what a
  Creusot bump re-reads.
- **A5** The next trait solver (`-Znext-solver=globally`) selects the same
  impls and methods as the shipped compiler for a program both accept
  *(assumed)*.
- **A3** (restated for 4S3) **Everything `creusot-std` states at the
  stamped `creusot-std` digest is true**: its specifications of `std`
  items (its `extern_spec!`s, `View`, `DeepModel`, `Resolve` and
  `Invariant` impls), its own `#[trusted]` items, `logic(opaque)` items with
  their `ensures`, laws and axioms, its lemmas, which its upstream build
  proves and the SDK does not re-prove, and the Coma prelude the SDK ships
  (`prelude-generator/prelude.coma`, `int.in.coma`, `slice.in.coma`,
  `float.coma` at the pin). Its trusted, opaque, law, builtin, intrinsic,
  trivial-if-param and `extern_spec!` occurrences are listed, by file and line with their
  enclosing macro, in `share/creusot-std-trusted.tsv`, hand-checked and
  regenerated by a fixed pattern at each SDK build (§5.1, 5S4, 6S3), and pinned
  with the source tree by the stamp's `creusot-std`, `creusot-std-trusted`
  and `coma-prelude` digests, so the ST and ALC cite a list, not a
  description. No other dependency can add to it: a
  contract-less function of another crate has the precondition `false`
  (*repo: `creusot@f15b985:creusot/src/lints/contractless_external_function.rs:3-11`*),
  so it is either a cited `extern_spec!` stub or unprovable, and a
  dependency that carries its own Creusot specifications is refused in
  phase 1: `rust-context.sh --check` holds `rust-context:creusot-dep` when
  the pristine lock already holds `creusot-std`, or when a dependency source
  file the dep-info lists names `creusot_std`, `cfg(creusot)` or a
  `creusot::` tool attribute.
- **A4** Why3 and the provers, as for C.
- **A6** (revisions 9 to 11, Q16, 9S3) The SDK's carried patch on
  `d58c6ef13` (§5.5, §5.6a): P1 adds to a derived comparison's verification
  environment, and to the environment its refinement is normalised in,
  `T: DeepModel` for each type parameter `T`, **for a derived `PartialEq`
  only** (the person's decision of 2027-01-02: derived ordering on a
  generic type is refused as at the pin, E0277, since with these bounds it
  stopped with an ICE; §5.5).
  At a call these are not asked directly: the call asks `Q<X>: DeepModel`,
  and `X: DeepModel` follows only through the model impl's own bound
  (§5.5; *creusot-sdk-tree-review-1.md* m2 (a)). P1 also makes the
  inherited contract of a **trusted** generic derived comparison normalise,
  so under an E1m that contract is **assumed**, where P4 alone would drop
  it: a hatched generic type whose written model its derived `eq` does not
  match (the `SudoString` shape, generic) gives in-scope callers a false
  contract, so **the E1m row lists each such contract** (m2 (b)). P2 assumes **one order-embedding of `OsStr` into
  `Seq<u8>`, the platform's bytes, the same for `OsString` through
  `as_os_str`**, the last stated by P2's trusted specification of
  `OsString::as_os_str` (`check(terminates)`, `ensures(result.deep_model()
  == self.deep_model())`; the person's decision of 2026-12-31), and through
  it every specification it activates:
  equality of each type and across the two, `PartialOrd`/`Ord` as the
  lexicographic order of `Seq<u8>`, `Borrow<OsStr> for OsString`, and
  `HashMap`/`HashSet` keyed by either (§5.5, the list re-derived on each
  bump; **re-derived at `d58c6ef13` on 2027-01-02**, m3 of the tree review:
  `grep -rn DeepModel creusot-std/src/std/` with P2 applied, every
  specification bounded by `DeepModel`/`OrdLogic` that `OsString` or
  `OsStr` meets: the four above (`std/cmp.rs:21`, `:31`, `:70`;
  `std/borrow.rs:12`; `std/collections/hash_map.rs`, `hash_set.rs`), and,
  not in the `v0.15.0` list, `cmp::max`/`cmp::min` (`cmp.rs:114`, `:123`),
  `Reverse<T>`'s model (`cmp.rs:258`), `[T]::binary_search`
  (`slice.rs:536`), the `RangeBounds` family and `contains`
  (`ops.rs:276-584`, `RangeInclusive::new`, `ops.rs:658`) and `From` of
  `RangeInclusive` (`range.rs:43`); each follows from the same embedding,
  so the assumption is the one stated; the containers' models (`Vec`,
  `Option`, tuples, `Box`, `Rc`, `Arc`, arrays) compose it. The
  regenerated `creusot-std-trusted.tsv` is S1's); Linux only (the stamp's `arch`), the `as_os_str` statement
  included. Read in `design/creusot-patches.md`, tested by `cc-derive/`
  (case (5) for `as_os_str`), digested in the
  stamp (§5.1); dropped when upstream has an equivalent. **P3** (revision
  11, the person's decisions of 2026-12-31) assumes that a value of type
  `dyn Fn(…)` or `dyn FnOnce(…)` has no type invariant (Creusot's rule for
  every opaque `dyn` type, `backend/ty_inv.rs:89`); its resolution is an
  opaque predicate; and, for `dyn Fn(…)`, **upstream's seven trusted
  laws** (`postcondition_mut_hist_inv`, `hist_inv_refl`, `hist_inv_trans`,
  `fn_mut_once`, `fn_mut`, `fn_once`, `fn_hist_inv`; `ops.rs:138-197`,
  added by `expand_laws`, `elaborator.rs:807-820`), instantiated at the
  `dyn` type. They are satisfiable for any `precondition`, `postcondition`
  and `resolve`: take `hist_inv(a, b) = (a == b)`, `postcondition_mut(s,
  args, s', r) = postcondition(s, args, r) && s' == s` and
  `postcondition_once(s, args, r) = postcondition(s, args, r) &&
  resolve(s)`; each law then holds by its own text. `dyn FnOnce(…)` gets no
  law (`FnOnceExt` has none). Nothing is assumed about what the closure
  does: a call has a bodiless precondition and postcondition, so it proves
  only under a contract that states them. Not platform-specific; tested by
  `cc-dyn/` (§5.5). **P4** assumes nothing: it drops, for a `#[trusted]`
  item only, an `ensures`-only inherited contract that does not normalise
  (one with a `requires` keeps the delayed bug, so callers never skip a
  precondition); that item's trust is the E1/E1m row's, already listed.
  **P5** and **P6** assume nothing. **E9's per-impl contracts** add nothing beyond
  the E1m rows: in scope they are proved; under an E1m they are
  `ensures(true)`, and the E1m row lists the seven `deref`/`deref_mut`
  methods, assumed to return without panic and to be ghost-pure (for
  `SudoString` this rests on the invariant of its comparison row: an empty
  `inner` would underflow at `src/common/string.rs:93-96`). **`SudoString`'s E1m row** (the person's
  approval of 2026-12-31): its written model is `inner`'s model without the
  last character (`self.inner@.subsequence(0, self.inner@.len() - 1)`,
  `#[logic(open(super))]`: open only in `common::string`, since it names the
  private `inner`), and under the E1m on `common` the contracts its
  comparisons inherit are assumed: for `PartialEq<str>` and
  `PartialEq<&str>` (`src/common/string.rs:112-124`), `result ==
  (self.deep_model() == rhs.deep_model())`; for the derived
  `PartialEq` (`:15`) the same with `SudoString` on both sides; and, for
  each of the three impls, the provided `ne`'s inherited `result ==
  (self.deep_model() != rhs.deep_model())`. They hold
  under the type's invariant "every `inner` ends with exactly one NUL",
  which the two constructors keep on the private field: `new` pushes it
  after refusing a string that holds one (`:21-28`), and `default`
  (`:45-50`); `Deref` strips exactly it (`:90-96`). The two written
  comparisons are true under the model by their bodies (`:93-96`,
  `:113-123`); the derived one, which compares `inner` field-wise, holds
  only under that invariant.
  **Stage 1 of the opaque-iterator enhancement** (`design/creusot-opaque-iterator-spec-6.md`
  §10.1; the person's decision of 2026-12-31 to start phase 2 with stage 1). **P7, decided
  behaviour:** opacity is given up for local opaque types whose defining function is not trusted
  (and whose hidden type holds no trusted or foreign closure): a caller sees the hidden type and
  its impls, a body Creusot verifies. Upstream's `tests/should_fail/impl_trait.rs` changes side
  (it proves), the decided change; the scope is one crate verified at one SHA, re-run whole on
  every change. A trusted definer's opaque type stays opaque. **P8, stated hypothesis:** "each
  elaborated function is proved for type arguments with the elaborated `…Spec` instances"; it is
  discharged at every translated call (P8's check), and holds unchecked only for callers Creusot
  does not translate (trusted or out-of-scope code); the list of elaborated functions is P8's
  output, `p8-list.txt` of each S1 run (3). **For the four untrusted, in-scope elaborated
  functions it is mostly unchecked, and in part known unmet** (review 1, M2; callers read at
  sudo-rs `e4cfa9cf`):
  - **`write_spec`** (`entry.rs:232`, function 3): its callers other than its own recursive call
    (`:287`, checked) are sites 1 and 2 (`entry.rs:95`, `entry/verbose.rs:38`), both under E1, so
    **P8's check never runs for it**; and what they pass, `cmd_alias.iter().rev()`, a
    `Rev<Map<slice::Iter<usize>, _>>`, has **no** `IteratorSpec` at the pin (`Rev<I>` needs
    `I: DoubleEndedIteratorSpec`, `creusot-std/src/std/iter/rev.rs:35`): the hypothesis is **known
    unmet** for every call in the program. A proof of `write_spec` would be about type arguments the
    program never passes. (`write_spec` translated without P8 too, spec §1.3.)
  - **`peeking_take_while`** (`mod.rs:361`, function 6): its only call (`mod.rs:385`) is inside
    the closure that function 7 passes to `std::iter::from_fn`, and **that closure is never
    translated** (review 2, N1): Creusot translates a closure only when something names it, and
    `from_fn` is unspecified, so nothing does; and function 7's body is cut at that call: it calls
    `cmnd_specs.peekable()` normally (`s1`), then meets `from_fn`, whose `requires` is `false`
    (`s2 = {false} any` in `group_cmd_specs_per_runas.coma`, the spike's
    `run18-review1-fixes/coma-n1/`; review 3, p1). So **the check never runs for it** either. (`peeking_take_while`'s own body is cut at `from_fn`, the same way:
    `bb0 = {false} any`.)
  - **`group_cmd_specs_per_runas`** (`mod.rs:368`, function 7, elaborated and untrusted at stage 1):
    its only caller is function 5 (`mod.rs:296`, the `flat_map` closure), under E1, so **the check
    never runs for it**; and the type argument, `cmd_specs` (function 12's opaque type, with the
    `Scan` behind `distribute_tags`), has no `IteratorSpec`: **known unmet**. It is exactly P8's
    refusal in the probe's run with function 5's row removed (`probe/translate-matching_entries.log`,
    `mod.rs:300`). So the check never runs for three of the four functions;
  - **`find_item`** (`mod.rs:564`, function 11): **checked** at its translated callers,
    `specify_host_user_runas` (`:126`, `:127`, `:132`, inside two closures that its body calls,
    so they are translated: `find_item_*` calls at lines 1047, 1188 and 1202 of
    `coma-n1/sudoers_impl_Sudoers_specify_host_user_runas.coma`), `specify_command`
    (`:156`) and `get_aliases` (`:702`, `:704`); **unchecked** at function 12 (`:279`, `:284`, a
    `&SpecList`, whose `slice::Iter` has an instance) and function 10 (`:513`, `:516`, the same;
    and `:525`, `allowed_commands`, a `FilterMap<Flatten<…>, _>`, **with no instance: unmet**).
  No proof rests on these today: the four functions fail (C4). **A condition of validity
  (review 1, m1; review 2, n2): the hypothesis holds only while the verified scope is one crate.**
  P8 elaborates and checks local items only, so a downstream crate's call of an elaborated
  function is translated and not checked; no in-scope call is affected today.
  **Closures are translated on demand** (review 2, N1): a closure that only an unspecified
  function receives (here `from_fn`'s, in function 7) is never translated, so no check, P7's or
  P8's or Creusot's own, runs in its body, and no stop there can show; the function's goal is the
  unspecified call's `false` precondition, so nothing is proved through it. **Termination**
  (review 2, n5; §5.5): a `check(terminates)` or `check(ghost)` claim does not cover a call made
  through another function's opaque type, since the termination graph is built on the unrevealed
  bodies (a pre-existing gap, with and without P7). No new trusted model. **P14** adds nothing: a trusted
  constant's value is hidden, as `#[trusted]` already states (its type invariant stays assumed:
  patch P16's *existing assumptions* (i), below). All three are
  platform-independent. **P15** (the `str` iterators, `creusot-str-iterator-spec-3.md` §3.1, §6.2),
  every item platform-independent (`core::str`):
  - **A**, the opaque accessors `View for Chars` (the chars still to come) and `pending()` on
    `Split<'a, P>` and `RSplitN<'a, P>` (the views of the pieces still to come), with no contract;
  - **B**, `Chars::next`, `Split<'_, char>::next` and `RSplitN<'_, char>::next` behave as the
    three `IteratorSpec` impls say (the trait's `next` contract at these types): `produces` is
    `self@ == visited.concat(o@)` for `Chars`, and for the two others the visited items' views
    are the first pending pieces and `o.pending()` the rest; `completed` is "nothing pending,
    before and after" (no `resolve`);
  - **C**, the trait-level `size_hint` contract at the three types (`Chars`:
    `(len.div_ceil(4), Some(len))` in bytes; the two others: the default `(0, None)`);
  - **D**, `str::chars`: `ensures(result@ == self@)`; it rests on the `str` invariant (valid
    UTF-8), kept at the pin by `from_utf8_unchecked`'s `requires` (`std/string.rs:196-199`);
  - **E**, `str::split`: `ensures(result.pending() == pat.split_pieces(self@))`, with the sealed
    `P: PatternSpec` (only `char`, for which `split_pieces` is `split_char`);
  - **F**, `str::rsplitn`: `ensures(result.pending() == pat.rsplitn_pieces(self@, n@))`, the same
    bound (`rsplitn_char`);
  - **G**, `#[check(ghost)]` on D, E and F (they only build a struct);
  - **existing assumptions newly reached:** `Skip`'s `nth` as `n` calls of `next`, now at `Chars`,
    whose `advance_by` std overrides; and `Fuse`'s `completed` (`(^self)@ == None`) at the three
    types, for which std's `FusedIterator` specialisation keeps the exhausted inner iterator
    (the same empty future, a different state).
  The open logic (`split_char`, `join_char`, `rsplitn_char`) and its lemmas are proved, not
  trusted.
  **Patch P16** (a trusted static is an opaque constant, `creusot-logging-spec-4.md` §4.1, §7.2),
  every item platform-independent:
  - **A**, a shared reference to a local, `#[trusted]`, non-`mut`, non-`extern`, non-thread-local,
    non-nested static, at offset 0, of type `static_ptr_ty`, is one uninterpreted constant
    `static_<NAME>` of the static's type: no definition, no setter, no contract, **no type-invariant
    axiom** ("the value is not examined by Creusot"). In a campaign only under an E1m (K1). The
    exception is rustc's: a value rustc evaluates into a pattern is the compiler's;
  - **B**, every read of the same static is that constant (two statics are unrelated); sound while
    no model makes an interior-mutable type's logic value depend on content mutable through `&self`
    (the standing check of §5.6a);
  - **C**, the read is allowed in `ghost` and `terminates` code (a constant term);
  - **existing assumptions, now stated:** (i) **every constant's type invariant**, trusted or not, is
    an axiom in each module that uses it (`axiom const_<X>_spec`), and at the pin the constant's own
    check assumes that axiom (circular; confirmed by proof, C11; **fixed upstream in `7d781eca0`,
    #2503, 2026-12-29, after the pin**); until the fix is carried or the pin moves this stands in
    full, after it for trusted constants (never checked); P14's trusted constants rely on it, so P14
    cites this item. **Its interplay with patch P16** (implementation review 1, m3): an untrusted
    constant that refers to a trusted static (`const DX: &Never = &m::X`) gets
    `axiom const_DX_spec: inv … const_DX` and a setter `const_DX = static_X`, so at the pin the
    static's type invariant comes in through this gap (test N4d proves a false assertion at the pin;
    with upstream's fix DX's own module fails at `DX result type invariant`); K5's grep does not see
    it, K5b does (no such module in S1 run (3)), and no in-scope code has the shape; (ii) the **E1m on `log`**'s "returns without panic" is false for some inputs
    (FI-1 of `design/rust-cc-spike/sudo-rs-found-issues.md`; the row's fixed note); no in-scope
    proof rests on it after patch P16: the three logging sites are in closures returned as `impl Fn`,
    whose bodies are their preconditions, false on the logging branches at the unspecified `get`,
    and no verified call discharges them (`find_item` fails); each of the two functions' own modules proves only that it builds a closure, and the two keys are in no proved share (C5's wording, confirmed by the person 2027-01-01).
  **A6 as the first SDK carries it** (`creusot-sdk-plan.md` R2, the person's answer to Q-A of
  2027-01-01: P1-P7, P14 and patch P15, `…-awp.9`; *creusot-sdk-tree-review-1.md* m10): P1 to P7,
  P14 and patch P15 as above; **P8's paragraph does not apply** (its hypothesis is not the SDK's
  until its increment) **nor patch P16's** items A to C (its increment); and **item (i) stands on
  its own under P14**, as a tool assumption of the pin: every constant's type invariant, trusted
  or not, is an axiom in each module that uses it, and at the pin an untrusted constant's own check
  assumes it (circular; upstream's fix `7d781eca0` is after the pin); P14's trusted constants rely
  on it. Its patch-P16 interplay (`const DX: &Never = &m::X`) does not arise without patch P16.
  The SDK's copy of A6 (`templates/rust/tools/creusot-patches/README.md`, `share/` of the SDK)
  is this cut.

The compiler-side erasure test of revision 1 (`-Zunpretty=expanded` of the
annotated copy against the pristine crate) stays dropped as a campaign gate,
and so does review 2's proposal of a MIR comparison of each campaign
function with its pristine twin: at the pin the `for` desugaring is not
rustc's by construction (a `let`, the snapshot stub calls, the `before_loop`
closures are program-level MIR), so equality of MIR would need a normaliser
as large as what it checks. What is checked instead, on the fixture only,
is S5 (§11.1): (a) the expansion of every form, compared with a committed
golden expansion, and (b) Creusot's own `#[erasure(…)]` check, which asks
that a function with ghost code erase to a named one *(repo:
`creusot@f15b985:creusot-std/src/lib.rs:590-627`,
`creusot-args/src/options.rs:42-47`)*, applied to each annotated fixture
function against its pristine copy; whether that check sees through the
loop desugaring is *(assumed)*, and its use as a campaign gate is Q13.

**How a Creusot upgrade is re-checked.** A bump of the SDK's commit
(R2) changes the stamp, so no project passes identity until its pins
change, and the pins cannot change without:

1. a reading, committed with the bump as `design/creusot-bump-<commit>.md`,
   of `git diff <old>..<new> -- creusot-std-proc/ creusot-args/
   cargo-creusot/src/` against §4.3 *What the macros insert*, N3, A2, the
   positive list of *Banked runs* and §5.3, and of the old and new
   `sdks/creusot/creusot-std-trusted.tsv` against A3 (the pattern re-run on
   the new source; each added or moved occurrence read, macro bodies
   included, and each `macro_rules!` body checked for an attribute it
   assembles), updating each and the
   `macro-bindings` section of `creusot-pins.txt` (whose `read-at` must
   equal the new commit, a level-1 check);
2. the golden expansion of the SDK tool-level test (§10.3,
   `sdks/creusot/tests/cases/cc-expand/`): `cargo creusot` on the fixture
   with `-Zunpretty=expanded,hygiene` *(assumed to work through
   creusot-rustc; S5)*, uuid tags normalised, compared with the committed
   file; any difference fails the SDK build until the reading updates the
   file;
3. the canaries T1 to T8 and the tool-level test passing on the new SDK,
   then a level-3 re-run (R2).

A bump to a commit whose `for` desugaring keeps the temporaries of `e` (as
upstream `master`'s `match` does) may lift E2-for in the same reading.

### 5.5 The carried patch to Creusot (Q16, decided 2026-12-30)

**The search for a version that needs none** *(read in Creusot's public
history, not run)*. From the pin `f15b985` (2026-10-27) to `master` at
`7d781eca0` (2026-12-29), 339 commits, through the releases `v0.15.0`
(`fd4d85b2c`, 2026-11-10) and `v0.16.0` (`bd2a1c607`, 2026-12-02), the
last tag: `check_additional_predicates` is unchanged and still runs in the
caller's own environment (`master:creusot/src/translation/traits.rs:103-125`,
`function/terminator.rs:79-85`); `ctx.param_env` still adds bounds only for
an item with an `extern_spec!` (`master:creusot/src/ctx.rs:576`), and a local
`extern_spec!` is still refused (`ctx.rs:650`); `creusot-std` gains no
`DeepModel` for `OsString`. **No version translates these derives
without a patch.** But revision 9 looked only for what would remove the
patch, not for what the old pin lacks for the derives to **prove**: at
`f15b985` `core::intrinsics::discriminant_value`, which every derived
comparison of an enum with two or more variants calls, has no
specification, so its precondition is `false` (`translation/specification.rs:429-436`;
review 9B1), and it arrived one day after the old pin, `7cefc714b`
"implement type discriminant", merged as `940b54246` (#2333) and released
in `v0.15.0`. **So the pin moves to `v0.15.0` and P1 and P2 are carried
on it** (§5.6, which re-grounds every rule). Two later commits, in no
release, bear on this note and are left for a later bump (§5.4 *How a
Creusot upgrade is re-checked*): `cc7011e58` ("Inherit trait
method specs", after `v0.16.0`), under which a local impl method with no
contract inherits the trait's specification, so a derived `eq` would be
proved against `creusot-std`'s `ensures` and its `__refines` would close
(the `open-goal` rows of §4.3 *A `DeepModel` for fields* would go); and
`3ae9be56c` ("Compare values through their deep model in programs"),
which changes how primitive comparisons translate. Neither lifts the
bound; neither is taken in version 1.

**The patch.** Two parts, each a file of `sdks/creusot/patches/`, applied
by the SDK step with `git apply` after the checkout of the pin and before
the build; the stamp digests each file and names the build
`d58c6ef13+awp.<n>` (§5.1), so a project made with another patch set fails
identity.

- **P1, the derive's bounds** (revision 11, at `d58c6ef13`:
  `sdks/creusot/patches/0001-…`, as the spike's
  `design/rust-cc-spike/patches/0001-derived-comparison-bounds.patch`: a
  new `pub(crate)` method `derived_comparison_predicates` of about 55 lines
  in `creusot/src/ctx.rs`, called from `param_env`'s `else` branch, plus a
  hunk in `translation/traits.rs` `logic_refinement_term`; sha256
  `2c993e7822f2771f9139c5a1a71e7175eaed1e16967dfd6ff637d8744f21f6bc` since
  2027-01-02, `d17b403ea7e4…` before). **Derived equality only** (the
  person's decision of 2027-01-02, "Narrow P1 to PartialEq";
  `creusot-sdk-plan-answers.md`, bench repo): the trait is matched by its
  diagnostic item `PartialEq`, and by `lang_items().eq_trait()` as before
  (on `nightly-2026-12-06` `PartialEq` is no longer that lang item). **That
  second disjunct names `Eq`, not `PartialEq`** (the `eq` lang item is
  `Eq`'s; *creusot-p1-narrowed-review-1.md* m1): it is **inert at the pin**,
  since no item of `Eq` has a `creusot-std` specification that asks a bound
  (the generic `Ord` crate's first error is at `PartialOrd`, not at `Eq`,
  job 100; the generic `#[derive(PartialEq, Eq)]` crate translates, job
  101), so P1 adds nothing to a derived `Eq`. **The bump reading re-checks
  it**, and the disjunct is dropped at P1's next change (no new file now);
  the patch's comment calling it `PartialEq`'s lang item is wrong in the
  same way.
  **Derived equality on generic types is supported when its model is
  written in the crate** (the fixture's `cfg(creusot)` spec-module layout
  is still open, below); **a generic type deriving `PartialOrd` or `Ord`
  stops the crate with E0277, as at the pin.** **Why equality:** derived
  equality on a generic type is shown at level B
  (the derived `eq` proves its inherited contract, an in-scope caller gets
  `result == (a.deep_model() == b.deep_model())`, a wrong model is caught;
  spike jobs 97-98), and it adds no trusted item; with the same bounds a
  derived `PartialOrd` on a generic type made Creusot stop with an ICE,
  "failed to normalize trait ref" (delayed at
  `creusot/src/validate/terminates.rs:927`), so **derived ordering
  (`PartialOrd`, `Ord`) on a generic type is left as at the pin**: refused
  with E0277 `T: DeepModel`, a clean refusal naming the bound, and a proof
  that needs it is not available. The ICE's crate is kept as evidence
  (`checks/cc-derive-1-ord.rs`); ordering may join later, with its own fix
  and review (an increment, `creusot-sdk-plan.md` §8). Non-generic derives
  are unaffected (no type parameter: P1 adds nothing). For a local item
  that is an impl carrying `#[automatically_derived]` of `core`'s
  `PartialEq`, or a method of one, the environment Creusot uses (not
  rustc's, `tcx.param_env`, which is untouched) gains, for each type
  parameter `P` of the impl, the additional predicates of `PartialEq`'s
  `creusot-std` specification instantiated at `Self = Rhs = P` (`P:
  DeepModel`, `std/cmp.rs:21-30` at `d58c6ef13`), the same predicates `ctx.param_env` already adds for an
  extern-specified item (`ctx.rs:570-585` at `d58c6ef13`) and the bounds Creusot's own
  derive writes (`creusot-std-proc/src/creusot/derive/partial_eq.rs:35-43`).
  At least five readers take that environment (9N2), and the patch record
  lists them: the impl-level check through `ctx.param_env(impl_item)`
  (`validate/traits.rs:168-175`), the body's calls through
  `ctx.typing_env` (`translation/function.rs:144`), the refinement
  (`translation/traits.rs:134`, P1's second hunk), the normalisation of an
  inherited contract in `contract_of` (`translation/specification.rs:~515`,
  at `d58c6ef13`), and the termination
  graph (`validate/terminates.rs:356`, `:468`, `:478-479`), where more
  bounds can only resolve more calls and so add edges, never remove one
  *(assumed; case (4) runs `tests/should_fail/terminates/`)*. **Which
  impls the gate treats as derived (9N1)**: P1 keys on
  `#[automatically_derived]`, which a derive crate's output may also
  carry; the gate treats an impl P1 widens as derived only when its item
  carries a built-in `derive` of that trait (the inert list of §4.3), so
  for any other impl `init` writes no generated model and the "by
  construction" argument of §4.3 does not apply: it is a written impl
  (`rust-context:bounded-impl` unless the loop writes and proves its
  model). A field whose type is a projection (`T::A`) gets no bound from
  P1 and fails closed; S1(c) has both shapes.
- **P2, two foreign models** (`creusot-std/src/std/`, a new `ffi.rs`):
  `impl DeepModel for OsString` and `for OsStr`, `type DeepModelTy =
  Seq<u8>`, `deep_model` a `#[logic(opaque)]` function; and (revision 11)
  the trusted specification of `OsString::as_os_str` below. Each line matches
  the pattern of §5.1 and is read into `creusot-std-trusted.tsv`. The file
  is gated by `feature = "std"` only: the Linux limit of A6 is the SDK's
  build platform and the stamp's `arch`, not a `cfg` in the file.
- **P3, `dyn Fn` and `dyn FnOnce` as opaque types** (revision 11, the
  person's decisions of 2026-12-31; `sdks/creusot/patches/0003-…`, as the
  spike's `design/rust-cc-spike/patches/0003-dyn-fn-opaque.patch`, sha256
  `e5b02af1d0357308a5a14b374960940d1884bd3061b911e1c37f64f975e90a27`, two
  hunks). **Hunk 1:** two entries, `core::ops::function::Fn` and
  `core::ops::function::FnOnce`, in Creusot's list of logically
  dyn-compatible traits (`DYN_COMPATIBLE`,
  `backend/module_context/elaborator.rs:651-662` at `d58c6ef13`, which
  holds `Any`, `Error`, `Debug`, `Display`, `fmt::Write`, `io::Write`).
  Without it a `Box<dyn Fn(…)>` stops the translation ("forbidden dyn
  type", `:628`); sudo-rs has `Modifier = Box<dyn Fn(&mut Tag)>` in scope
  (`src/sudoers/ast.rs:335`, held by `CommandSpec`) and `SettingsModifier
  = Box<dyn FnOnce(&mut Settings)>` out of scope (`src/defaults/mod.rs:2`,
  used in scope by `Directive::Defaults(Vec<defaults::SettingsModifier>,
  ConfigScope)`). **Hunk 2:** in `backend/resolve.rs` `structural_resolve`
  (`:185`), a `dyn` value's resolution is `Unknown`, an opaque predicate
  that assumes nothing, as for a type parameter; it covers every `dyn`
  type, the six upstream admits included (the first P3 build crashed at
  `unreachable!`, `resolve.rs:187`, reached through the laws below, not
  only through a drop). **Why a call cannot prove by itself:** `m(x)` on
  a `&Box<dyn Fn>` keeps `Fn::call`'s specification
  (`creusot-std/src/std/ops.rs:215-218`), and `precondition_term` and
  `postcondition_term` have no case for a `dyn` value (their `_ => None`
  arms, `elaborator.rs:1158`, `:1063`), so `precondition`/`postcondition`
  are bodiless (the spike's `neg-apply.coma`). **The laws:** the type gets
  upstream's seven trusted laws of `ops.rs:138-197` (`expand_laws`,
  `elaborator.rs:807-820`), listed in A6; they are satisfiable for any
  `precondition`, `postcondition` and `resolve` (A6 gives the witness),
  and upstream's `tests/should_fail/unsound_dyn.rs` is the case that a
  `dyn` type must not prove. **`FnOnce`:** `call_once` takes the closure by
  value, so Rust itself rejects a use after the call (E0382);
  `FnOnceExt` has no laws (`ops.rs:102-118`), and `call_once`'s
  specification (`ops.rs:203-206`) keeps both predicates opaque for a
  `dyn` value. `FnMut` is not admitted: not needed at the time, not
  tested. **The cost:** no code can discharge `m.precondition(..)` for a
  `Box<dyn Fn>` it built itself (the closure's body is not visible through
  the `dyn`), so each in-scope call site (`src/sudoers/mod.rs:1011`; `:143`
  and `:158` for `FnOnce`) needs a `requires` its callers cannot prove.
  Upstream has no equivalent (`DYN_COMPATIBLE` is the same at `master`
  `7d781eca0`, 2026-12-29), so it is carried; upstreaming preferred.
  **Tested** (`cc-dyn/`, the spike's `checks/s-dyn-*.rs`,
  `scripts/s-dyn.sh`): for `Fn` and for `FnOnce`, a struct with a
  `Vec<Box<dyn …(&mut u32)>>` field translates and its store, move and
  drop functions prove; a call with no contract fails; for a by-value
  argument (`dyn Fn(u32) -> u32`), a call under
  `requires(m.precondition((x,)))` proves, and the same with an
  over-strong `ensures(result == x)` fails, and with `ensures(false)`
  fails (with a `&mut u32` argument the contract must quantify over the
  reborrow, `requires(forall<b: &mut u32> *b == *x ==> m.precondition((b,)))`:
  the call passes a reborrow of `x`, not `x`); building a
  closure and calling it fails; the `for modifier in modifiers { modifier(..) }` loop
  of `src/sudoers/mod.rs:142-143` translates; a second `call_once` is
  rustc's E0382.
- **P4, no inherited contract for a trusted item that cannot take it**
  (revision 11, the person's decision (b') of 2026-12-31;
  `sdks/creusot/patches/0004-…`, as the spike's
  `0004-trusted-inherited-contract.patch`, sha256
  `39b6bbb564bb47f5e859714526dd917c5c2f4e45ef7543fb3242dfdba6f62578`, one
  hunk in `translation/specification.rs` `contract_of`, `:515-521` at
  `d58c6ef13`). At this pin a contract-less local impl method inherits the
  trait's contract (`inherited_spec`); when that contract does not
  normalise (a derived comparison of a type with no `DeepModel`) Creusot
  records a delayed bug, expecting `validate_impls` to report the missing
  bound, which it skips for a `#[trusted]` item (`validate/traits.rs:171`):
  the run ends as an ICE ("Failed to normalize inherited contract", 46
  sites on sudo-rs, all under E1ms). P4: for an item under `#[trusted]`
  (`backend::is_trusted_item`: itself, or an enclosing `fn`, method or
  `mod`), an `ensures`-only inherited contract that does not normalise is
  dropped (the empty contract) without the delayed bug; **every other item,
  and every inherited contract with a `requires`, keeps the delayed bug**.
  Not covered: `#[trusted]` on an `impl` block, which `is_trusted_item`
  does not see (`backend.rs:174-192`). It assumes nothing: the item's body is not verified
  (E1/E1m), and an empty contract gives callers nothing. **Tested**
  (`cc-trusted-inherit/`, the spike's `scripts/s7-p4.sh`): a generic and a
  non-generic derived `PartialEq` with no `DeepModel` under an E1m
  translate with no ICE; the same type outside `#[trusted]` still errors;
  from scope, a hatched generic type with its model compared by `fn f(a:
  &Q<u32>, b: &Q<u32>) -> bool { a == b }` proves with no contract and
  fails with `ensures(result)` or `ensures(false)`, and a hatched type
  with no model compared from scope is E0277.
  An upstream issue is drafted (`design/rust-cc-spike/upstream/`).
- **P5, a `&str` constant as a valtree** (revision 11, the person's
  decision of 2026-12-31; `sdks/creusot/patches/0005-…`, as the spike's
  `0005-str-valtree-constant.patch`, sha256
  `71f23017073fdec83736aa1e249171aab666a741604d8cb574a0f171c0f16a17`, one
  arm in `translation/constant.rs` `valtree_to_term`, `:237-270` at
  `d58c6ef13`). A string pattern (`"ALL"` in `src/sudoers/ast.rs:649`)
  reaches Creusot as a branch valtree of type `&str`, which had no case
  ("Unsupported constant expression", `backend/term.rs:639`). P5 gives it
  the same `Literal::String` term as a string literal expression
  (`value_to_term`, `constant.rs:59-65`), from
  `ty::Value::try_to_raw_bytes` and `str::from_utf8`; anything else (a
  byte string, bytes that are not UTF-8) still gets no term. It assumes
  nothing: the term is the constant's value. **Tested** (`cc-str-pattern/`,
  the spike's `checks/s-str*.rs`, `scripts/s-str.sh`): `matches!(s, "ALL")`
  translates and its `.coma` uses the same string constant as `s ==
  "ALL"`; `ensures(result)` on it fails; a multi-arm `match` with an
  or-pattern (the shape of `ast.rs:703-706`, and of `MetaOrTag::parse`'s
  twenty arms, `:354-402`) translates and a false claim on it fails; a
  byte-string pattern is refused earlier, by upstream's `span_bug` on
  slice patterns (`backend/projections.rs:249`), with or without P5; P5's
  `None` remainder is not reachable from a pattern (a separate upstream
  issue is drafted). P5 also changes evaluated `&str` const items, which
  reach `valtree_to_term` from `constant.rs:191-193`.
  An upstream issue is drafted (`design/rust-cc-spike/upstream/`).
- **P6, `match` on `char`** (revision 11, the person's decision of
  2026-12-31; P-numbers name carried patches only, so the `fn`-pointer
  proposal, an upstream draft, has none; `sdks/creusot/patches/0006-…`, as
  the spike's `0006-char-switch.patch`, sha256
  `0a19d1faae0e25ed4a625b7dad97eef87ca473500ca5df5b8f7f84d3ce54ab23`, two
  hunks). In `make_switch` (`translation/function/terminator.rs:228-273` at
  `d58c6ef13`), a `char` discriminant goes to `Branches::Uint`, as an
  unsigned one, instead of "match on char is currently unsupported"
  (sudo-rs `src/sudoers/char_stream.rs:23`, `CharStream::next_if`); in the
  `Branches::Uint` lowering (`backend/program.rs:1024-1051`), each branch
  constant of a `char` switch is `Char.of_int <value>`, the term of a
  `char` literal expression (`backend/term.rs:561-562`), in place of a
  typed integer literal. It assumes nothing: the constant is the literal's
  own term. The `terminator.rs` hunk applies at `master` (`:286`); the
  `program.rs` hunk does not (`Branches::Uint` moved to `:1171`), so it is
  rebased for upstream. **Tested** (`cc-char-switch/`, the spike's
  `checks/s-char*.rs`, `scripts/s-char.sh`): `matches!(c, '\n')` with
  `ensures(result == (c == '\n'))` proves, as do the three-char or-pattern
  of `tokens.rs:404` with its disjunction, `match c { 'a' => 1, _ => 0 }`
  with `ensures(c != 'a' ==> result == 0u8)`, and the `'é' | '😀'`
  pattern; `next_if`'s `Some('\n') / Some(_) / _` shape translates;
  `ensures(result)`, `ensures(result == (c == 'x'))` on the `'\n'` match
  and `ensures(result == 0u8)` on the default fail; the `.coma` holds the
  same `Char.of_int 10` as `c == '\n'`; a range pattern `'a'..='z'` gives
  the same result with and without P6. An upstream draft is in
  `design/rust-cc-spike/upstream/`.
- **P7, the reveal of local opaque types** (stage 1 of the Creusot enhancement loop,
  `design/creusot-opaque-iterator-spec-6.md` §3, the person's "start phase 2 with stage 1" of
  2026-12-31; the spike's `0007-reveal-local-opaque-types.patch`, sha256
  `cb9eb3125f43a8de89945bd7ff4e12d1c48a3854f7da79a270ee61cdf51fdaed` (review 2; `2a9294477586…` after review 1, `044b9509b871…` before), a new `translation/reveal.rs` and hunks in
  `analysis.rs`, `backend.rs`, `backend/module_context.rs`, `backend/module_context/elaborator.rs`,
  `backend/projections.rs`, `backend/term.rs`, `backend/ty.rs`, `translation.rs`,
  `translation/function.rs` and `validate/traits.rs`). An opaque type `Alias(Opaque, def)` is
  replaced by its hidden type, normalised in the using item's environment, if and only if `def` is
  local, it is the return type of a function that is neither a trusted item nor a logic or
  specification item (review 2, n3, below), and the revealed type
  holds no closure or coroutine of a trusted or foreign item, **nor one whose module the using
  item is not in** (the closure's module or a descendant: review 1, m7, a narrowing beyond the
  spec's text, fail-closed, for the person to accept); every other opaque type stays
  rigid, so the original error stays (fail-closed). Without the module condition a closure inlined
  in a sibling module names a private field that module cannot name, and Creusot writes
  `ERROR_UNBOUND_<field>`, a `.coma` Why3 cannot parse, which stops the proof of the whole crate
  (`checks/s-iter-twomod.rs`, `run17-review1/s-iter/twomod.log`); with it that caller keeps the
  original E0277, and a caller in a descendant module is still revealed (`s-iter-twomod-sub.rs`). The fold is applied to a clone of each MIR body
  before fMIR (the resolve analysis reads the clone with the original borrow facts), in
  `translate_ty` and `Namer::dependency` (with a check in the base `raw_dependency`, an internal
  error in every build, not a `debug_assert!`: review 1, m4; a
  key the reveal changes that names a trait item is resolved again at the revealed substitution),
  and to the substitutions of the backend's `resolve_item` calls and of
  `check_additional_predicates`; the validation passes and the typing modes are unchanged. **It
  gives up opacity** for local, untrusted opaque types (upstream's `should_fail/impl_trait.rs`
  proves with P7, a decided change, A6); it assumes nothing: a caller sees a body Creusot verifies.
  The written checks (S1.2) are `design/rust-cc-spike/stage1-s1.2.md`. **The pre-existing gap**
  (spec §3.1): `expand_closure` (`elaborator.rs:240-262`, `:739-740`) inlines any closure type it
  meets, with no trusted check; today a closure type reaches another function only as a type
  parameter, and no in-scope sudo-rs function instantiates a trusted function's closure. P7 does
  not fix that gap and does not open it: its rule 2 reveals no trusted definer (test N8) and its
  rule 3 refuses a revealed type with a trusted or foreign closure. Rule 3 has no test (review 1,
  m6): with rules 1 and 2 met, a closure in a hidden type is defined in the defining function's
  body, so no program reaches rule 3 without a type-alias `impl Trait`, which P7 does not admit;
  it is a fail-closed guard. **A pre-existing gap in the termination check, not P7's** (review 1,
  M3): `validate/terminates.rs` builds its graph on the unrevealed bodies, so a call through
  another function's opaque type is the trait method at the opaque type, with no edge to the
  hidden type's impl. In programs, `#[check(terminates)] fn c() { mk().go() }` with
  `impl Go for S { #[check(terminates)] fn go(&self) { c() } }` and `fn mk() -> impl Go { S }` is
  accepted, with P7 and without it (`checks/s-iter-m3-terminates.rs`, the P1-P6 side build): the
  call reaches `S::go` at run time either way, and nothing proves that `c` terminates. In logic,
  the same shape (`#[logic] fn l() -> Int { mk().m() }`, `S::m = l() + 1`) was refused by
  Creusot's cycle check at translation ("encountered a cycle during translation":
  `s-iter-m3-logic.rs`, review 1); but with a contract on `l` (`#[logic(opaque)]`,
  `ensures(result == mk().m())`, `s-iter-m3-logic-contract.rs`, review 2, n3) the cycle runs
  through the item being translated, and the elaborator panicked ("not found [Item(l)]",
  `module_context.rs:596`), an internal error where P1-P6 translates. **So P7 now admits no logic
  or specification definer** (`is_pearlite`, the guard review 1 proposed; fail-closed): a logic
  function's `impl Trait` stays opaque, as before P7. **Checked directly** (review 3, p3): both
  forms give the same `.coma` with stage 1, with P1-P6 and with the bare pin `d58c6ef13` (up to
  line wrapping; `run20-review3/s-iter/*.coma-all.txt`, `*-not-revealed`). That output is
  ill-typed at the bare pin already (`constant mk: opaque = ()`, a logic function returning
  `impl Trait`), and Why3 rejects the file, so nothing proves (`boom` included): a pre-existing
  upstream bug, fail-closed. The internal error P7 gave before the guard is kept
  (`mac-2026-12-31-review2-n3/`). sudo-rs has no
  logic function, so no in-scope reveal is lost. The program gap is for upstream (`upstream/creusot-reveal-local-opaque-types.md`). **Tested** (the spike's
  `checks/s-iter-*.rs`, `scripts/s-iter.sh`, `u1.sh`; results in `rust-cc-spike.md`).
  Upstream: an opt-in (`design/rust-cc-spike/upstream/creusot-reveal-local-opaque-types.md`).
- **P8, bound elaboration with a call-site check** (stage 1, spec §4; the spike's
  `0008-iterator-bound-elaboration.patch`, sha256
  `e4118afadbcc1ac2566e867818be72650e80e1b18843b870808608a3375b0a94` (review 1; `80876c18fe20…` before), a new `translation/bound_elaboration.rs`, hunks in
  `ctx.rs` (`param_env`, next to P1's `else` branch: the two meet in that branch, and no item gets
  both, since P1's are trait-impl items and P8's are not), `translation.rs`,
  `translation/function.rs`, `translation/function/terminator.rs`, `translation/traits.rs`,
  `contracts_items/intrinsics.rs`, and two `#[intrinsic]` names in `creusot-std/src/std/iter.rs`).
  In a local free function or inherent method (not a logic or specification item, nothing in a
  trait or a trait impl), and in its closures, each own predicate `T: Iterator`,
  `T: DoubleEndedIterator` or `τ: IntoIterator` on a type parameter adds `T: IteratorSpec`,
  `T: DoubleEndedIteratorSpec` or `<τ as IntoIterator>::IntoIter: IteratorSpec` to Creusot's
  environment. At each `Call` of such an item the added predicates, instantiated with the call's
  (revealed) substitution, are proved in the caller's environment; any other mention of the item
  in a body (a function item as a value, a `ReifyFnPointer` cast, a generic argument) is refused.
  **What it assumes** (A6): each elaborated function is proved for type arguments that have the
  elaborated instances, and a caller Creusot does not translate (trusted or out of scope) is not
  checked; the list of elaborated functions is P8's output (`CREUSOT_AWP_P8_LIST=<file>`, written
  by S1 run (3) as `p8-list.txt`). The hypothesis brings an abstract instance and the trusted
  trait-level contracts of `next`, `size_hint`, `next_back` and `len` at `T`, so soundness rests on
  the call-site check. The readers of `ctx.param_env` and whether each sees P8's clauses are in
  `stage1-s1.2.md`. **Tested** as P7. Upstream: a proposal for discussion, since it refuses a
  caller that passes an unspecified iterator, which translates today
  (`upstream/creusot-iterator-bound-elaboration.md`).
- **P14, trusted constants are opaque** (the person's decision of 2026-12-31, "yes, carry the
  trusted-constant fix as a patch"; numbered after the spec's P7 to P13 to avoid a clash; the
  spike's `0014-trusted-const-opaque.patch`, sha256
  `f686f0d051cb9785c1062afff6f1a5b867b04315d62844abff9fbf5293b0ebae` (review 1; `31a9f6de2016…` before), one hunk). In `expand_constant`
  (`backend/module_context/elaborator.rs:500-560` at `d58c6ef13`), a constant that is a trusted
  item (`is_trusted_item`, on the resolved item) is declared as an opaque `constant` with no setter,
  as one with a user contract already is. Without it, a constant under an E1m whose value builds a
  type with a field that is not visible where it is used got a setter that names that field, and
  Creusot wrote `ERROR_UNBOUND_f0`, a `.coma` Why3 cannot parse (sudo-rs `UserId::ROOT`,
  `src/system/interface.rs:14`; the diagnostic run's `root_runas.coma`). **Rule-9 tool work that
  adds no trusted item**: it only stops revealing a value that `#[trusted]` already hides; a
  caller can prove nothing it could not before, and now cannot use the value of a trusted
  constant (except where rustc evaluates it into a pattern: the value is then the compiler's, patch
  P16's record), and its type invariant stays assumed in each module that uses it (A6, patch P16's
  *existing assumptions* (i)). **It also removes the setter's replay of the constant's body** in each module that
  uses the constant (review 1, m8), and with it any obligation that body raised there; that is
  consistent with `#[trusted]`, whose bodies are not verified. P14 uses Creusot's own notion of a
  trusted item (`is_trusted_item`): `#[trusted]` on the constant, or on an enclosing `mod`, `fn`
  or closure; **not** an enclosing `#[trusted] impl`, whose items Creusot translates and verifies,
  so a constant of such an impl stays visible as its methods do (test `kc`). **Tested** (`checks/s-const-p14.rs`, `scripts/s-const.sh`). Upstream:
  `upstream/creusot-trusted-const-setter-unbound.md`.
- **P15, the `str` iterators** (the person's decisions of 2026-12-31: direction (a) and the
  recommendations of `creusot-str-iterator-spec-3.md` §8; the spike's
  `0015-creusot-std-str-iterators.patch`, sha256
  `c47abed90c84ba58c76191775cf2cbf9071c9b7606223b23135dcb7b9b98fd14` since 2027-01-01, the person's
  answer to Q-B of `creusot-sdk-plan.md` ("Rework P15's hints": `proof_assert!` hints only in
  `join_concat`, `rsplitn_shape`, `join_cons_head` and the two `pending` `produces_trans` laws, the
  goldens of those five re-blessed, and the 14 proof files regenerated with Alt-Ergo, Z3 and CVC5
  only, so that they replay from a fresh cache under the SDK's amd64 and arm64 prover sets;
  `dc2ac4ab4790bd7194023cd98909083f84feabf4321c70b8fb0a0f61bc3e2acb` from implementation review 1
  to then, its proofs using Colibri2 once and CVC4 five times; recorded in full in
  `rust-cc-spike.md` *P15* and *The first SDK's tree*). `creusot-std` only, no file of
  `creusot/`: a module `std/str_iter.rs` under `cfg(creusot)`, one gated `mod` line in `std.rs`,
  `pattern` in `lib.rs`'s `cfg_attr(creusot, feature(…))` list, and the module's golden `.coma`
  files under `tests/creusot-std/`, its 14 proof files in `tests/why3find.proofs/` (so that upstream's why3 suite replays) and the new `tests/should_fail/bug/603.stderr` golden (the help text counts three more `IteratorSpec` implementors). It adds the open logic `split_char`, `join_char` and
  `rsplitn_char` (Pearlite, not trusted) with proved lemmas (`split_join`, `split_no_sep`,
  `rsplitn_shape`, and the helpers `join_cons_head`, `join_cons_empty`, `join_concat`);
  `View for Chars` and `IteratorSpec for Chars`; the opaque `pending()` of `Split<'a, P>` and
  `RSplitN<'a, P>` and `IteratorSpec` for `Split<'a, char>` and `RSplitN<'a, char>`, whose
  `completed` claims no `resolve(self)` (`RSplitN` changes its count on the `None` it returns);
  a sealed `PatternSpec`, implemented for `char` only; and the extern specs of `str::chars`,
  `split` and `rsplitn` (`#[check(ghost)]`, the added bound `P: PatternSpec` on the last two).
  Every law and lemma is proved (14 files, why3find's default strategy at 1 s a goal, no session,
  no `#[trusted]`); the helper lemmas and the laws carry `proof_assert!` hints, none in a contract. The trusted items are A6's (spec-3 §3.1, items A to G). **Tested**
  (`checks/s-str-iter-*.rs`, `checks/s-str-iter-x/`, `scripts/s-str-iter.sh`). Upstream:
  `upstream/creusot-std-str-iterators.md`, and the observation
  `upstream/creusot-extern-spec-bound-fn-value.md`.
- **Patch P16, a trusted static is an opaque constant** (rule 10, `design/creusot-logging-spec-4.md`
  in the bench repo, final after three Fable reviews; the person's answers of 2027-01-01, with the
  conditions K1 to K6; enhancement E-c, the logging macros' static read; the spike's
  `0016-trusted-static-opaque.patch`, sha256
  `88dab43217862e91c0252eac90d48015d27ea95e48869ee5fa8ad7f160cc6cf2`; "patch P16", never a bare
  "P16", which is also a person item). `creusot/` only, five files, nothing under `creusot-std/` (K3):
  `translation/constant.rs` (`value_to_term`: a pointer whose allocation is a static is taken by
  the new rule or gets the clean "Unsupported constant value", and never reaches the byte-array arm,
  which fixes the ICE `expected memory, got Static` of a `&[u8; N]` static; a new typing-environment
  argument, the environment of the body being translated), `backend/module_context/elaborator.rs`
  (a `DefKind::Static` dependency goes to `expand_constant`, which declares it as a `val` constant
  with no contract and **never** calls `sig_add_type_invariant_spec` for it), `translation/
  specification.rs` (`pre_sig_of`: no input, the static's type normalised as for a constant, no
  contract, the default purity `Impure`, so the static's initialiser is validated as before; a
  read is a constant term, not a call), `backend/dependency.rs` and `naming.rs` (the name is always
  `static_<NAME>`, K2). **The rule** (spec-4 §3 hunk 1): a shared reference to a static is its
  constant when the operand type is `&T`, the static is `Static { mutability: Not, nested: false }`,
  not foreign and not thread-local, local (`def_id.is_local()`), a trusted item
  (`is_trusted_item`), at offset 0 (defensive, its own error text "awp P16: a pointer into a static
  at a non-zero offset": no program reaches another offset before MIR optimisation, spec-4 §5 F4),
  and of type `tcx.static_ptr_ty(def_id, typing_env)` with regions erased (so `<u8 as Tr>::A` and
  `[u8; LEN]` statics are covered). Otherwise the clean error; `item_type` is unchanged, so an
  untrusted static still stops the crate at its item. **In a campaign the only trusted static an
  in-scope body can read is one under an E1m** (the E1 grammar takes no `static`; K1); the E1m row's
  fixed note lists the statics read (K2). **The exception that is rustc's:** a constant used as a
  pattern is evaluated by rustc into the MIR, so its value is the compiler's (a constant that refers
  to an interior-mutable static cannot be a pattern: refusal R11). **An interplay at the pin** (A6
  (i)): an untrusted constant that refers to a trusted static brings the static's type invariant in
  through the constant-invariant gap (N4d, K5b). **Its stated cost** (Q4): no invariant axiom, so
  an array static's length `N`, a conjunct of the array invariant (`creusot-std/src/std/array.rs:8-12`),
  is unknown and its indexing's bounds goal fails (T5, T14; a P14 constant array has the axiom and
  proves, T5c). **Its purity** is `Impure` (the spec said `Ghost`): a ghost purity made Creusot
  validate the static's initialiser as ghost code; a read is a term, so T7 proves. **Tested**
  (`checks/s-static/`, `checks/s-static-x/`, `scripts/s-static.sh`; `rust-cc-spike.md` *Patch P16*).
  Upstream: `upstream/creusot-trusted-static-opaque.md` (not filed).

**Why it cannot affect soundness.** Neither part touches rustc's
compilation: the shipped crate is built without Creusot, and the patched
items are in the verifier and in `creusot-std` under `cfg(creusot)`. P1
only **adds hypotheses** to the verification of a derived impl: it proves
the body under more assumptions, never fewer goals. (Revision 11: P1 also
gives the derived impl's refinement, `translation/traits.rs`
`logic_refinement_term`, Creusot's environment for the items P1 covers;
without it the refinement is normalised in rustc's environment and
`<Q<T> as DeepModel>::DeepModelTy` fails to normalise, a rustc ICE seen
by the spike's S1(c).) Those hypotheses are
discharged wherever the body is used: every translated call to the
derived method is a call to the trait method, and Creusot checks the
trait's added predicates at it, `Self: DeepModel` included
(`terminator.rs:77-84`); for `Q<X>` that asks the spec file's bounded
`impl<T: DeepModel> DeepModel for Q<T>`, so `X: DeepModel`, which is P1's
hypothesis. A call from an untranslated body is under a hatch with its
row, as before. The predicates are the ones Creusot already asks of every
extern-specified item and of its own derive, so P1 extends an existing
mechanism to one more kind of item; a user impl written with
`#[automatically_derived]` gets the same treatment, and the argument does
not depend on who wrote the body. P2 is a definition with an opaque body,
which assumes nothing by itself, but it **switches on every specification
bounded by `DeepModel` for these two types** (9S3), and A6 states all of
them: (1) `PartialEq` of each type, and the cross-type `PartialEq<OsStr>
for OsString` and its reverse, which ask that **one** function serve both:
a logic function cannot call `as_os_str`, so P2's two models are opaque
and P2 states, as a trusted specification of `OsString::as_os_str`
(`#[check(terminates)] #[ensures(result.deep_model() ==
self.deep_model())]`, the person's decision of 2026-12-31), that the model
of `s.as_os_str()` is the model of `s`; so there is one order-embedding of
`OsStr` into `Seq<u8>`, the platform's bytes;
(2) `PartialOrd`/`Ord` of each, through `Seq<u8>: OrdLogic`, the
lexicographic order with a prefix smaller (`logic/seq.rs:603-650`); (3)
`Borrow<OsStr> for OsString` (`std/borrow.rs:11-13`: the borrowed model
equals the owner's); (4) `HashMap` and `HashSet` keyed by either
(`std/collections/hash_map.rs:16-31`; sudo-rs has `HashMap<OsString,
OsString>` out of scope, `sudo/env/environment.rs:16`). Each is the trait's
specification inherited by the foreign impl
(`translation/specification.rs:371-391`), and each holds on Linux with the
bytes *(known: Unix `OsString` and `OsStr` compare, order and hash their
bytes)*; the order claim is platform-specific, so the stamp's `arch` and
the SDK's Linux build limit A6 to Linux. The list is re-derived on every
bump (a `grep` for `DeepModel` bounds in `creusot-std/src/std/`, read), and
a further P2 line (`PathBuf`, `Path`) carries its own list.

**How it is reviewed.** Each patch file is reviewed as a change of this
note: its diff, the reading above re-done against it, and the record in
`design/creusot-patches.md` (one section per file: what, why, the lines
it touches, the test that shows it). A patch file changes only with that
record, and a level-1 test checks that each file in
`sdks/creusot/patches/` has its section and that the stamp lists the same
files.

**How it is tested** (the SDK's tool-level test, §10.3,
`sdks/creusot/tests/cases/cc-derive/`): (1) **rewritten on 2027-01-02
from the level-B job** (*creusot-sdk-tree-review-1.md* §4 and m1; spike
jobs 97 and 98, `checks/cc-derive-1*.rs`, `scripts/cc-derive-1.sh`, both
prover sets): `#[derive(PartialEq)] enum Q<T>` with the generator's model
made `#[logic(open)]`, and its non-generic twin `Qn` (`PartialEq`,
`PartialOrd`), translate; the derived `vc_eq_Q_T`, `vc_eq_Qn` and
`vc_partial_cmp_Qn` prove, and so does an in-scope caller
`f(a, b) = a == b` with `ensures(result == (a.deep_model() ==
b.deep_model()))` on `Q<u32>`, while the same with `ensures(result)`
fails; with a wrong model of `Q` (`A(x)` and `B(x)` mapped to one value)
`vc_eq_Q_T` fails. The bare pin refuses the generic derive (E0277
`T: DeepModel`). **A generic type deriving `PartialOrd` or `Ord` stops the
crate with E0277, as at the pin** (P1 narrowed to `PartialEq`, 2027-01-02;
`cc-derive-1-ord.rs`, spike jobs 99 and 100, and `-ordtotal.rs`, job 100,
each with the bare pin's build as its control): with P1 as it was (`d17b403ea7e4…`) the
`PartialOrd` crate stopped with an ICE, "failed to normalize trait ref"
(delayed at `creusot/src/validate/terminates.rs:927`), jobs 97 and 98, and
that crate is kept as the evidence of the narrowing. The fixture's `s1c` c2,
where the generated models are plain `#[logic]` in a `cfg(creusot)` spec
module, still fails its 13 comparison goals (`vc_eq_Q_T` among them); the
same model written plainly in the crate proves (job 97, `eq-plain`), so the
difference is the fixture's and is not explained yet; (2) a struct with an `OsString` field and
`Args`'s shape translate; (3) **the patch is narrow**: Creusot's own
`bug/2040` (`fn f<T: Eq>(x: T) -> bool { x == x }`, no derive) still
fails with its E0277, a hand-written `impl<T: PartialEq> PartialEq for
Q<T>` still fails, and `a == b` on a `Q<X>` whose `X` has no `DeepModel`
still fails at the call; (4) the whole SDK test suite and Creusot's own
`tests/should_succeed` and `should_fail` run on the patched build
unchanged, which the SDK step records; (5) P2's `as_os_str` specification: a function
`fn view(s: &OsString) -> &OsStr { s.as_os_str() }` with
`ensures(result.deep_model() == s.deep_model())` proves, and the same with
`!=` does not (the specification is not vacuous).

**How it is re-applied on a bump.** The bump reading (§5.4) gains a
section *carried patches*: `git apply --check` of each file at the new
commit (a failure fails the SDK build), the reading of the patched
functions' diff, and the test of case (4) run **without** the patch: when
the cases pass without it, upstream has an equivalent and the file is
dropped in the same bump.

**Upstreaming is preferred.** The same change is offered upstream (an
issue with the `Q<T>` case and P1 as a pull request; P2 as a pull request
to `creusot-std`); once merged, the pin moves to that commit by the bump
procedure and the patch files go. Until then, the carried patch is tool
assumption A6 (§5.4).

### 5.6a The pin moves to `d58c6ef13` (revision 11, 2026-12-31)

*Rows of the re-check that stay open until S5 and S12 run on the new
pin: E2-for, N3 and *What the macros insert*, and the banked-runs mapping.*

**Why.** The spike's S1 run (1) met a Creusot ICE before any translation:
`creusot::ctx::gather_params_open_inv` calls `Attribute::get_normal_item`
on the synthetic attribute that `#[cfg]`/`#[cfg_attr]` leave on a function
parameter (`contracts_items/attributes.rs:252-259` at `fd4d85b2c`). It
walks the whole crate's AST, so no `--dir` and no E1m avoids it; sudo-rs
has two such parameters, `src/system/audit.rs:382-383`. Upstream fixed it
in `d58c6ef13` (2026-12-18), in no release. **The person chose a newer pin
over carrying the backport (then called P3; not adopted, so P3 now names the `dyn Fn` patch below)**: the pin is `d58c6ef13`, the first commit
with the fix (its parent `8d926278f` still crashes; the spike's
`pin-proof.sh` shows both on one nightly). **Its age:** committed
2026-12-18T13:06:46Z, on `master` from 14:18:24Z by the merge `63c9df9ca`
(#2451; `d58c6ef13` is that PR's head commit, not a first-parent commit of
`master`); 13 days old on 2026-12-31; no older commit has the fix; nothing
built on it ships, and the spike PR is not merged, before
2027-01-01T13:06Z.

**P3 and P4** (the person's decisions of 2026-12-31): no upstream commit
admits `dyn Fn`/`dyn FnOnce` (`DYN_COMPATIBLE` unchanged to `master`
`7d781eca0`) or skips the inherited-contract delayed bug for trusted (at
`master` the delayed bug is still there, moved to `specification.rs:525-532`)
items (`contract_of` unchanged there), so both are carried patches on
this pin (§5.5). Their re-check: **P3 hunk 1** (the `Fn`/`FnOnce`
entries) against `backend/ty_inv.rs:89` (no invariant for `dyn`), the
laws at `creusot-std/src/std/ops.rs:138-197` and upstream's
`tests/should_fail/unsound_dyn.rs`; **P3 hunk 2** (the `Unknown` arm)
against `resolve.rs:71` (`dyn` is not trivially resolved), `:185-187`,
`:246-252` and `elaborator.rs:1472-1494`; **P4** against
`specification.rs:497-523` (`inherited_spec`), `validate/traits.rs:171`
and `backend.rs:174-190` (`is_trusted_item`); **P5** against
`constant.rs:59-65` (the string literal of an expression),
`backend/term.rs:639` (the error a `None` gives) and `constant.rs:191-193`
(evaluated `&str` const items, which now translate too); **P6** against
`backend/term.rs:561-562` (the `char` literal's `Char.of_int`) and the
prelude's `Char` module (`of_int` over the scalar values).

**P7, P8 and P14** (stage 1 of the enhancement loop, and the person's decision on trusted
constants, 2026-12-31): no upstream commit to `master` `7d781eca0` reveals another function's
opaque type (`check_additional_predicates` still in `non_body_analysis`), elaborates iterator
bounds, or makes a trusted constant opaque in `expand_constant`, so the three are carried patches
on this pin (§5.5). Their re-check against `d58c6ef13`, hunk by hunk: **P7** `reveal.rs` against
`backend.rs:174-194` (`is_trusted_item`) and rustc's `opaque_ty_origin`; the body clone
(`translation/function.rs`, `with_context`) against `callbacks.rs:76-81` (`BorrowckBody`) and
`analysis.rs:303-324` (`Analysis::new`, now given the MIR and the facts apart), the move-path
lookup by projection kind (`rustc_mir_dataflow/src/move_paths/mod.rs:357-366`); `Namer::dependency`
against `module_context.rs:209-213` and the three `raw_dependency(` calls (`:212`, `:471`,
`elaborator.rs:87`, re-grepped after the patch); `translate_ty` against `backend/ty.rs:97-160`;
the backend `resolve_item` calls (`backend.rs:155`, `term.rs:571`, `projections.rs:389`,
`elaborator.rs:172`, `:342`, `:491`, `:846`, `:1084`, `:1178`), with `ty_inv.rs:298` and
`resolve.rs:292` left unrevealed because their callers decide on the same type
(`ty_inv.rs:29-60`, `resolve.rs:70`; `stage1-s1.2.md`); `validate/traits.rs:172`. **P8** against
`ctx.rs:570-592` (`param_env`, P1's `else` branch), `translation/traits.rs:103-125`
(`check_additional_predicates`, whose body is now shared), `function/terminator.rs:78-85`,
`contracts_items/intrinsics.rs` (the list and its "missing items" check) and
`creusot-std/src/std/iter.rs:38`, `:87`. **P14** against `elaborator.rs:500-560`
(`expand_constant`'s `opaque` condition, after the trait resolution).

**P15** (the `str` iterators, 2026-12-31): no upstream commit to `master` `7d781eca0` models a `str`
iterator, so it is a carried patch on this pin. Its re-check against `d58c6ef13`, hunk by hunk:
`creusot-std/src/std.rs:1-27` (the module list; P2's line is before P15's), `lib.rs:60-80` (the
`cfg_attr(creusot, feature(…))` list), and the new module against `std/string.rs:5-12`
(`View for str`, an opaque `Seq<char>`), `:174-214` (`as_bytes`, `to_bytes`, `from_utf8_unchecked`),
`std/iter.rs:117-260` (the trait-level specs, of which only `size_hint` meets an override of the
three types), `std/slice.rs:695-725` (the form of `slice::Iter`'s model), `iter/skip.rs:46-91`
(`Skip`'s `nth` assumption) and `iter/fuse.rs:25-30` (`Fuse`'s `completed`); std's code at
`nightly-2026-12-06` as spec-3 §3 quotes it (the differential tests X1 and X2 run it).
**A standing check, for every later carried patch** (review 2 of the str-iterator spec, S1): an
extern spec's added bound is not checked when the function is reached as a value through
`F::call_once` (`check_additional_predicates` runs only at a `Call` of the function itself,
`function/terminator.rs:78`, and at impls, `validate/traits.rs:172`); **a bound that gates a
trusted claim must be named by the contract**, so that the contract cannot be used without an
instance. P15's are (`split_pieces`, `rsplitn_pieces`): `str::split::<&str>` passed as an
`F: FnOnce` is refused with no `.coma` (`checks/s-str-iter-n15a.rs` to `n15d.rs`). The evidence is
review 2's two-case table (`creusot-str-iterator-spec-3.md` §4 F7).
**Patch P16** (a trusted static is an opaque constant, 2027-01-01): no upstream commit to `master`
`7d781eca0` supports statics (`value_to_term` has the same arms there), so it is a carried patch on
this pin. Its re-check against `d58c6ef13`, hunk by hunk: `translation/constant.rs:21-70`
(`mirconst_to_operand`, `value_to_term`: the byte-array arm `:52-57` and `get_bytes`'s
`unwrap_memory` `:72-80`, now never reached by a static pointer; `try_const_to_term`'s
`trivial_const` call `:197`, the one other caller); `backend/module_context/elaborator.rs:486-560`
(`expand_constant`, after P14's hunk; the static's early return precedes
`sig_add_type_invariant_spec`) and `:722-745` (`expand`'s dispatch, a static arm before `item_type`);
`translation/specification.rs:611-624` (`pre_sig_of`, beside `ConstParam`'s case);
`backend/dependency.rs:83-85` (the names); `backend.rs:74-77` (the untrusted static item, unchanged),
`:174-194` (`is_trusted_item`); rustc's `static_ptr_ty` (`rustc_middle/src/ty/util.rs:755-769`) and
`trivial_const` (`rustc_mir_transform/src/trivial_const.rs:46-113`) at `nightly-2026-12-06`. **The
term's type** (spec-4 R13): the term has the operand's type `&T`, which every consumer of the
operand reads; the declared constant has type `T`; both translate to the same Why3 type
(`backend/ty.rs:129-135`), and the pearlite `ConstItem` is lowered by name only (`backend/term.rs:235`).
**The standing check on added bounds** (above) is met trivially: patch P16 adds no extern spec and no
bound, and a static is not a function value. **A new standing check, for every later carried patch
and model** (spec-4 C8): a model, in `creusot-std`, a carried patch or a spec file, that gives an
interior-mutable type a logic value depending on content mutable through `&self` breaks patch P16's
claim B (every read of a static is one value). None exists at the pin: `creusot-std`'s `PCell` and
atomics keep their content in `Perm` tokens whose `ward()` is the object, `PredCell`'s view is a fixed
predicate, and no `OnceLock`, `Cell`, `RefCell`, `Mutex`, `RwLock`, `OnceCell` or `LazyLock` model
exists; P2's and P15's models are of `Freeze` types; the spec files hold `DeepModel`s of data types.
**The constant-invariant gap** (spec-4 §9.2, C11): at the pin every constant's type invariant is an
axiom in each module that uses it, and the constant's own check assumes it (circular); confirmed by
proof on `win` (`rust-cc-spike.md` *Patch P16*, C11) and **fixed upstream in `7d781eca0` (#2503,
2026-12-29)**, after the pin; carrying it (not before 2027-01-12) or waiting for a pin move is the
person's choice (spec-4 Q5).

**What moves.** The nightly, to `nightly-2026-12-06`; 216 commits from
`fd4d85b2c`; P1 rebased (the same rule, the new `param_env` form, and the
refinement environment above); P2 rebased, with the `as_os_str`
specification. The rule-by-rule re-check is
`design/rust-cc-spike.md` *§5.6 rule by rule, re-read at `d58c6ef13`*:
every cited file changed; the changes that bear on this note are the
`for` expansion (`creusot-std-proc/src/creusot/invariant.rs`, a `match`
on the iterator; E2-for and N3 are re-measured by S5(a)), the move of the
`macros` module to `creusot-std/src/macros.rs` (paths unchanged),
inherited trait specifications (`cc7011e58`: `inherited_extern_spec`
serves crates Creusot does not verify, so P1 stays; and `inherited_spec`
gives every local impl method without a contract the trait's contract, so
a derived comparison's own module now carries `creusot-std`'s goal, and the
written ones too, spike S1(c)), purity (`322fe9c43`) and the `#[unspecified]`
skip in `translation.rs:38`. Each is measured by the S-check named there
before X1 to X8 are judged. The text of §5.6 below is the record of the
revision-10 move.

### 5.6 The pin moves to `v0.15.0` (revision 10, 9B1, Q16)

**Which release, and why** *(read in Creusot's public history, not
run)*. The two releases that hold `7cefc714b` are `v0.15.0` (`fd4d85b2c`,
2026-11-10, 51 commits after `f15b985`) and `v0.16.0` (`bd2a1c607`,
2026-12-02, 197 commits). **`v0.15.0` is taken**: it is the nearest
release with the specification the derives need; it keeps the nightly
(`rust-toolchain` is `nightly-2026-08-03` at both `f15b985` and
`v0.15.0`, `nightly-2026-10-26` at `v0.16.0`), so every rule grounded in
rustc's behaviour stays as read (the edition-2024 tail, the temporaries
of a `for` iterable, rustdoc's `format_version`, A5's next solver, the
built-in derive expansions); and its 51 commits can be read in full,
which is what the bump procedure asks. `v0.16.0` adds nothing this note
needs: it holds neither `cc7011e58` (inherited specifications) nor a
terminating `std/cmp.rs`, `ops.rs` or `iter.rs`, and it would add a
nightly move and 146 commits to re-read. It is a candidate for the next
bump, with `cc7011e58` once released.

**What the move changes in Creusot** (`git diff --stat f15b985 v0.15.0`,
tests, examples and proof files left out): `cargo-creusot/src/why3find_wrapper.rs`;
`creusot-std-proc/Cargo.toml` (a version number only; **no file of
`creusot-std-proc/src` and none of `creusot-args` changes**);
`creusot-std/src/` `cell.rs`, `cell/permcell.rs` renamed `cell/pcell.rs`,
`ghost/shared.rs`, `lib.rs`, `logic/ops.rs`, `std/intrinsics.rs`,
`std/mem.rs`, `std/rc.rs`, `std/sync.rs` split into `std/sync/arc.rs`,
`stubs.rs`; `creusot/src/` `backend/dependency.rs`, `backend/logic/vcgen.rs`,
`backend/module_context.rs`, `backend/module_context/elaborator.rs`,
`backend/optimization/{invariants,remove_dead_locals}.rs`,
`backend/program.rs`, `backend/term.rs`, `contracts_items/intrinsics.rs`,
`translation/fmir.rs`, `translation/function/statement.rs`,
`translation/pearlite/from_thir.rs`. The commits: the discriminant
(`7cefc714b`, `511f58ef7`, `a27ff56bc`, `08d37eb1d`, merged as
`940b54246`), Pearlite closures' VCGen (`a0f415351`), `DerefLogic` for
`Rc`/`Arc` with their view operator removed (`1457ef3b0`), `permcell`
renamed (`934b86e0b`), why3find's flags (`d3aed83d7`, `18ba7b712`,
`781937550`), the release.

**Each rule grounded at the old pin, re-grounded** (read at `v0.15.0`):

| Rule | Grounded in | At `v0.15.0` |
|---|---|---|
| N3, E8 and *What the macros insert* (2B1); A2 | `creusot-std-proc/src/creusot/invariant.rs`, `specs.rs`, `creusot.rs` | **unchanged**: no file of `creusot-std-proc/src` differs |
| E2-for, the iterable rule (3S3) | the `for` expansion (`invariant.rs:218-275`) and rustc's temporaries | **unchanged**: same file, same nightly |
| E6, E7 withdrawn; the features `cargo creusot` passes | `creusot-args/src/lib.rs:4-17` | **unchanged** |
| The `creusot-std` trusted list and the §5.1 pattern (6S3, 7N1) | the text of `creusot-std/src` | **re-run, not unchanged**: `std/intrinsics.rs` gains an `extern_spec!` item and an `#[intrinsic("discriminant_value_logic")]` line, both matched; `lib.rs`, `logic/ops.rs`, `std/mem.rs`, `std/rc.rs`, `std/sync.rs`, `std/sync/arc.rs`, `ghost/shared.rs`, `cell/pcell.rs` change; the committed file is rebuilt and the changed files' lines read by hand (no count is fixed, §5.1), P2's lines included |
| The impl-of-a-bounded-trait rule (6S1) and the call-site rule (7B1) | `validate/traits.rs:52-178`, `translation.rs:60-100`, `translation/traits.rs:96-117`, `function/terminator.rs:77-84`, `std/cmp.rs` | **unchanged**: none of those files differs |
| P1's hook and the refusal of a local `extern_spec!` | `ctx.rs:572-587`, `:640-648` | **unchanged**: P1 applies as written (`git apply --check`, §5.5) |
| The module hatch E1m; `#[trusted]` items | `backend.rs:174-192`, `translation.rs:30-55` | **unchanged** |
| Purity and termination (Q8, 9S1) | `translation/specification.rs:350-440`, `validate/purity.rs`, `validate/terminates.rs`, `std/cmp.rs`, `std/ops.rs`, `std/iter.rs`, `std/slice.rs` | **unchanged**; `discriminant_value` is `check(ghost)` (`std/intrinsics.rs`, new lines), so a derived comparison's discriminant calls are callable from any purity |
| Type invariants (5B1, rule 6) | `backend/ty_inv.rs:318-350`, `backend/module_context/elaborator.rs:218-232` | `ty_inv.rs` unchanged; `elaborator.rs` gains the discriminant's logic term (after `:1260`) and one import, so the cited range is **`:219-233`**, its content unchanged |
| Banked runs: one module per item, the span mapping (4S2, 5S2) | `translation.rs:120-215`, `backend.rs:58-87`, `backend/program.rs:50-105`, `creusot-args/src/options.rs` | **unchanged** in those lines (`program.rs` changes after `:941`); `backend/dependency.rs` loses `Dependency::Discriminant`, which names no module; S12 measures the mapping at the new pin as before |
| `cargo creusot prove`, `--no-cache`, `--summary` | `cargo-creusot/src/why3find_wrapper.rs:40`, `:58-68`, `:115-140` | lines unchanged but `:88`: why3find is called with `--no-autodetect --no-autoload` in place of `--no-autodetect-provers`, so **the SDK's why3find pin moves** to a why3find that accepts them (the version Creusot's own `nix/deps/why3find.nix` names at `v0.15.0`); the command line of §4.3 *Banked runs* reads accordingly; S12(b) re-checks `--summary` |
| `creusot-std/src/lib.rs:84-650` (the `macros` module), `:590-627` (`erasure`) | that file | one line added at `:71`: **`:85-651`** and **`:591-628`**, content unchanged |
| Contracts the loop may write | `std/rc.rs`, `std/sync/arc.rs` | **changed**: `Rc`/`Arc` lose their view operator `@` (`55f70572e`); a contract uses `DerefLogic` instead; the skill's template says so |
| Proof outcomes of Pearlite closures | `backend/logic/vcgen.rs` | **changed** VCGen (`a0f415351`); no rule rests on it; no campaign record exists yet to re-prove |
| Version string, stamp, `sdkcraft.yaml:43`, `:118` | the SDK | `cargo-creusot 0.15.0` (not `-dev`); the stamp's `creusot fd4d85b2c+awp.2` (§5.1); PR 4 changes `sdkcraft.yaml` |

So the move fixes 9B1 (the derived enum modules can prove, *assumed until
S1(c)*: the `_ => unreachable()` arm of `Qualified<T>` and `Args` is
unreachable once the two discriminants are equal, which
`discriminant_value_logic`'s per-variant term gives) and breaks nothing
this note rests on; that is why the move is taken rather than a third
carried part backporting `7cefc714b`, which touches 16 compiler and
backend files and would weigh more in review than the 51 commits read
here. Every `*(repo)*` citation of Creusot below this revision is valid
at `fd4d85b2c` with the shifts above.

## 6. `auto-wp.py`

| Line | Change |
|---|---|
| `:2-5`, `:42` | docstring and `LANGUAGES` unchanged |
| `:43-49`, `:261` | the comment and `--driver` help: `cc` is no longer "a C driver" |
| `:302-308` | drop the refusal (PR 6); keep "`--driver cc` without a language sets C" (a Rust `cc` needs `--rust` said) |
| `:394`, `:458-459` | unchanged: `model_language` is recorded for `cc` whatever the language |
| `:513` | unchanged: `/cc` is found once `cc.md` is in the common layer |
| `:666-670` | unchanged: `cc-sandbox.sh` is appended for Rust too |
| `:856` | unchanged |
| `:882-890`, `CC_NOTE` `:173-196` | the README note names `PREFIX-creusot/` and `bin/creusot-identity.sh` in a Rust project (a Rust `CC_NOTE`) |
| `:913-920` | the scope sentence: same text |
| `:953-970` | unchanged, once `cc-pre-push.sh` is common |

No new option. `--prover-set no-alt-ergo` applies to the overlay's
`why3find.json` as for the Rust `rmf` campaigns (`auto-wp.py:153-157`).

## 7. Files

### 7.1 Moved to the common layer

- `templates/c/commands/cc.md` → `templates/common/commands/cc.md`, with
  a section *Language* that holds what differs: the function-list command
  (`:249-264`), the enforcement pair and its onboarding (`:18`,
  `:490-509`), the overlay name (`:80-83`), the preflight and hold rows
  (`:139-144`, `:556-570`), the identity script (`:142`, `:507`, `:569`),
  `--machdep` and `--no-coq` (C only; refused in a Rust project with a
  message).
- `templates/c/tools/bin/cc-baseline-verify.sh` and `cc-pre-push.sh` →
  `templates/common/tools/bin/`. Parts 2 to 4 of the baseline check branch
  on `language`; the `cc-insert.sh` call is C only.
- `templates/c/skills/time-loop/references/cc-cycle.md`: copied to
  `templates/rust/skills/time-loop/references/cc-cycle.md` with the overlay
  and skill names substituted; a level-1 test keeps the two equal outside
  the marked language lines (Q1).

### 7.2 New

| File | Layer | What |
|---|---|---|
| `templates/rust/skills/model-creusot-sl/` (`SKILL.md`, `references/obligation-kinds.md`, `model-lean.md`, `model-rocq.md`) | Rust | §4.3 |
| `templates/rust/skills/model-creusot-monitoring/` (`SKILL.md` with the onboarding step, `references/overlay-ledgers.md`, `references/scripts/phi-canary.py`, `tcb-check.py`) | Rust | §4.3 to §4.5 |
| `templates/rust/tools/bin/rust-context.sh`, `rust-functions.sh` | Rust | §4.2 |
| `templates/rust/tools/bin/creusot-overlay.sh` | Rust | `init`, `build` (materialize `tree/`, the lock, `why3find.json`), `prove <file>` and `prove --open` (each on its own scratch tree: one translation record and one record per Coma module it proves), `translate-probe <key>` and `prove-probe <key>` (each on its own scratch tree with that key's `#[trusted]` removed, §4.3 stub discipline rule 5 and *A violation*) |
| `templates/rust/tools/bin/creusot-identity.sh`, `templates/rust/tools/creusot-pins.txt` | Rust | §5.1 |
| `sdks/creusot/rust-erase/` (`Cargo.toml`, `Cargo.lock`, `src/`, `tests/` with the canaries) | SDK | `awp-rust-erase compare`, `forms` (the latter also prints the patched and pristine heads of §4.3 *The key-to-module mapping*, and, with `--expanded` on the expanded source, per E1m the impls, signatures and callee names its lists are recomputed from, compared with the rustdoc JSON's, §4.3 *A module hatch*; `trusted-set` is withdrawn, §5.1) and `deep-model <type>` (the generated `DeepModel` of §4.3 *A `DeepModel` for fields*): the parser-based gate of §4.3 (syn 2.0.119, proc-macro2 1.0.107), built and installed by the SDK step, shared by the gate and C-V10/C-V11 |
| `tests/fixtures/cc-rust/` | tests | a toy crate, its outline, a Lean and a Rocq model, an overlay with patches, the canaries of §10.1 |
| `sdks/creusot/patches/0001-derived-comparison-bounds.patch`, `0003-dyn-fn-opaque.patch`, `0004-trusted-inherited-contract.patch`, `0005-str-valtree-constant.patch`, `0006-char-switch.patch` (revision 11), `0002-creusot-std-osstring-deep-model.patch`, and `design/creusot-patches.md` | SDK | the carried patch P1, P2 and its review record (§5.5, Q16) |
| `sdks/creusot/` new step (build `awp-rust-erase`, apply the carried patches `0001` to `0006`, write the stamp), `sdks/creusot/tests/cases/cc-*` (with `cc-expand/`, the golden expansion, `cc-derive/`, `cc-dyn/`, `cc-trusted-inherit/`, `cc-str-pattern/` and `cc-char-switch/`) | SDK | the stamp, the pins, the tool-level test of §10.3 |
| `.github/workflows/tests.yml` job `rust-erase` | CI | `cargo test --locked` in `sdks/creusot/rust-erase/` on the stable `RUST_TOOLCHAIN` the Rust route pins (`tests/rust/provision.sh:25`); the level-1 jobs have no Rust today (`tests.yml:33-50`) |

### 7.3 Changed

- `templates/common/tools/bin/cc-lint.sh`: `PROVER_IDENT["rust"]`, the
  overlay rules of §4.5, C-B2's Rust reading, `tool_identity` advice
  (`:2703-2717`) by language, the three `tcb.tsv` kinds.
- `templates/rust/skills/time-loop/SKILL.md`: a `cc` column in the driver
  table (`:47-55`) that hands the cycle to `references/cc-cycle.md`; the
  `rmf` and `fips` text unchanged.
- `templates/common/skills/cc7-sl/`, `cc-eal7/`: wording that names ACSL,
  Frama-C or "the C" (17 lines in `cc7-sl/references/` and
  `cc-eal7/SKILL.md`) says "the contracts", "the verifier", "the code";
  `toe-profile.md:44-49`, `:70-71` name both overlays and both identity
  scripts.
- `templates/common/harness/cc-sandbox.sh`: the comment names rustdoc for
  Rust; packages unchanged.
- `templates/rust/README.md`: the `{{CC_NOTE}}` placeholder.
- `docs/usage.md`, `docs/limitations.md` (§1.2, §5.3, §5.4),
  `docs/glossary.md`, `docs/provers.md`, `design/cc-on-rust.md` (status:
  superseded by this note for §3.4, §4 and `creusot-launch`),
  `design/cc-driver-impl.md:1680-1684` (§11.2), `CHANGELOG.md`.

The sandbox of the code-blind roles needs no change: model roles see only
the Lean or Rocq toolchain and their stage (`cc-actor.sh:233-243`), never
Rust.

## 8. The bench and the atlas

Outside this repository; listed so that the awp PRs and the bench's change
can be ordered:

- `resolve.py` (the line `raise Refusal("cc-rust", …)`) drops the `cc-rust` refusal for an awp revision
  that accepts it (the generator's answer is the oracle: heuristic H-014,
  `config/skills/sl-awp-atlas/references/heuristic-checks/H-014.json`,
  flips its `inside S` case to `accepted`); `source-facts.tsv:56` is
  re-read.
- The atlas's frozen matrix counts 30 `refused(cc-rust)` cells
  (`config/skills/sl-awp-atlas/references/acceptance.md:17`): they become
  valid cells, so CA1's figures and the frozen sha256 change.
- `drivers.md`: a `cc` (Rust) gate table (§4.7), the tool line of §5.1, the
  hold `rust-context:<reason>` (§4.1), and the `check-delivery`/
  `memwatch-kills` paths already read `-creusot` for Rust
  (`drivers.md:55-57`); under `cc` the Rust overlay is `<prefix>-creusot`
  where `<prefix>` is the campaign prefix, not the example name.
- **The Creusot stamp at resolve time (2S8)**, the analogue of A71/A72
  (`config/skills/sl-awp-test/references/acceptance.md:940-985`, Q56): a
  registry `references/creusot-sdk-stamps.tsv` (channel, platform, Store
  revision, stamp digest) and its test twin; for a Rust `cc` cell,
  `resolve.py` computes the expected digest from `./awp/templates/rust/tools/creusot-pins.txt`
  for the VM's architecture, and a Store stamp that differs is `refused
  (creusot-stamp)` before any VM, a missing row a WARN (`unknown`), as for
  Frama-C. There is **no local Creusot SDK option** in version 1:
  `--framac-sdk` stays refused for a Rust example (A72), and no
  `--creusot-sdk` is added; a Rust `cc` cell waits for the Store revision
  of §5.1. The files TS-5 hashes for the Rust tool line are those of §5.1.
- **The first target:** `/awp-test sudo-rs cc --model-language=lean`, with
  `--dir=src/sudoers` (the parser of the policy, the untrusted-input surface
  `design/sudo-rs-test.md:45-50` names; that it holds no FFI and no
  `unsafe` is *(assumed)*, spike check S8), on an x86-64 host (CVC4 is
  absent on arm64, `sdkcraft.yaml:56-57`), if the spike passes on it
  (§11.1). `proofs/sudoers.mlw` of sudo-rs is code-side material: it is
  **not** a source of intent (not on the allow-list) and the model author
  never sees it; step 3 may read it. Then `rocq` on the same scope.
- **The simulated AO and `open-goal` (5S3).** The bench's simulated AO
  clears the intent approval only. An `H10.<n>` proposal of kind
  `open-goal` (like every person-only kind, and like `H9.<n>`) is left to
  the person of the run's role lines; the run holds on it, which the
  supervisor reports as waiting on a person, not as a stall. The bench's
  skill states this exception to "the agent acts as the AO".

## 9. Risks and open questions

Each with a recommendation; the maintainer decides. The verifier is decided
(§3.2) and is not among them. **Decided on 2026-12-30** (recorded in the
appendix of review 7): Q2, Q8, Q14, Q15, the `DeepModel` for fields of
7B1 (§4.3), then Q16 (patch Creusot) and Q8 again (termination stays
required), after revision 8's reading. Q17 is new.

| # | Question | Recommendation |
|---|---|---|
| Q1 | `cc-cycle.md`: a copy in each `time-loop` kept equal by a test, or a common `cc-cycle` skill both time-loops read | the copy and the test: no new installation rule (`auto-wp.py:490-491`) |
| Q2 | `unsafe` rows person-only (this note) or loop-writable `stub` | **decided (2026-12-30): person-only**, `unsafe` and `foreign` (FFI) rows alike, as recommended: an EAL7 claim over code whose `unsafe` the loop trusted on its own is the coherent-and-wrong case the rigor rule forbids (`cc-cycle.md:77`); whether `src/sudoers` has any is spike check S8 |
| Q3 | a later complement for the `unsafe` rows on plane `EXEC` (Kani, bounded) | its own design after the first campaign; it never replaces step 3 |
| Q4 | a Lean-side cross-check of the model against an Aeneas translation of the code | not before the first campaign; it would change the barrier's Lean side; it is never the verifier of step 3 |
| Q5 | rename `oracles.wp` to `oracles.proof` | no: the rename touches every C campaign record; document the meaning instead |
| Q6 | one `overlay-ledgers.md` for both languages, or one per enforcement pair | one per pair, the Rust one stating its differences and pointing to the C one for the shared columns; a level-1 test checks the shared headers are equal |
| Q7 | the nightly frontend versus the shipped compiler (§5.3) | state it in ST/ALC; no gate in v1; revisit if Creusot moves to a stable toolchain |
| Q8 | `#[check(terminates)]` required for every `PROVEN` row, rather than the `partial-correctness` row of §4.3 | **decided (2026-12-30): required in v1**, against the earlier recommendation. Every `PROVEN` row proves its key's termination; the `partial-correctness` row is gone; a key whose termination is not proved is `TOOL-LIMIT` (kept without `check(terminates)`) or a `cannot-prove` stub with termination assumed, and blocks no module of the package gate (§4.3 *Termination*); C-V18's floor counts only keys with `check(terminates)`; S13 measures the cost, which the pin makes high for comparisons (§4.3 *What termination costs*) |
| Q9 | workspaces with several members in scope | v1: one member; the others are dependencies with `stub` rows |
| Q10 | Creusot's coverage of trait-heavy and string code: many `TOOL-LIMIT` rows | the spike's exit criteria bound it before any PR is built (§11.1); a campaign with no `PROVEN` row fails the acceptance (§10.5) |
| Q11 | arm64 hosts: no CVC4 | the pins have one section per architecture (§5.1); a campaign is judged on its own stamp |
| Q12 | rustdoc JSON's `format_version` moves with the nightly | it is a line of the stamp and the pins; an SDK bump updates both or `rust-functions.sh` fails closed |
| Q13 | Creusot's own `#[erasure(…)]` check as a campaign gate (each annotated function against its pristine twin), turning part of A2 into a check | not in v1: it needs the pristine functions in the analysed crate; decide after S5(b) shows what it sees through |
| Q14 | the package gate (§4.3 *Banked runs*): one open module keeps every row from `PROVEN` | **decided (2026-12-30): kept**, as recommended: taken for soundness; X7 bounds the frontier before PR 2; revisit only with a per-row reading whose completeness is checked, not assumed. A defect found closes its module with a finding (§4.3 *A violation*), so a campaign that finds one still ends |
| Q15 | out-of-scope code of the same crate is translated and counted (E1m withdrawn, 5B1): many out-of-scope `stub` rows on a crate such as sudo-rs | **decided (2026-12-30): a whole-`mod` hatch comes back** (E1m, §4.3 *A module hatch*), meeting 5B1: its row lists, and the gate recomputes, the impls whose trait contracts it assumes, the invariant types and the terminations it assumes; no clause, lemma or spec file under it but generated `DeepModel`s; never an in-scope item, an impl of an in-scope trait, or a call to an in-scope key with a `requires`; person-only; X7 reports what each hides. Translating and counting stays the default for what no E1m covers |
| Q16 | (7B1) a derived comparison on a generic type, or with a field of a foreign type without a `DeepModel`, in scope: no spec-file item reaches it at the pin (§4.3 *A `DeepModel` for fields*, (i) and (ii)) | **decided (2026-12-30): upgrade or patch Creusot.** No upstream version lifts it (read to `master` `7d781eca0`, §5.5), so the SDK carries P1 (the derive's bounds) and P2 (`OsString`/`OsStr` models), reviewed, tested, re-applied on bumps, upstreaming preferred (§5.5, A6); and, by the same decision applied to 9B1, **the pin moves to `v0.15.0`** for `discriminant_value`'s specification (§5.6). The first target stays `sudo-rs --dir=src/sudoers` |
| Q17 | (Q8, widened by 9S1) a `check(terminates)` key cannot, at the pin or at `v0.15.0`, compare non-primitives, use `?` on a `Result`, or loop `for` over a non-slice iterator: those `creusot-std` specifications are not terminating, and a derived method cannot be marked so (§4.3 *What termination costs*) | not patched in v1: a further patch adding `check(terminates)` to the `std/cmp.rs`, `Result::from_residual` and `Iterator::next` specifications would assume the termination of every such impl Creusot does not translate (dependencies, `std`) and require it of every local impl; decide after S13 counts the keys each kind costs, and before PR 2 when X8 fails. Until then such keys are `TOOL-LIMIT` (path (a)) or stubs with termination assumed (path (b)) |
| R1 | the annotation macros at `f15b985` insert something §4.3 does not list, or bind another name with user hygiene | read from the source for revision 3; S5(a) confirms it on the fixture against a golden expansion; a difference revises N3 and A2 (X3) |
| R2 | Creusot at a development commit (`f15b985`, `cargo-creusot 0.15.0-dev`, `sdkcraft.yaml:118`) until revision 10; the release `v0.15.0` in revision 10 (§5.6); **reopened in revision 11**: the pin is again a development commit, `d58c6ef13` (`0.17.0-dev`, untagged, §5.6a), with the carried patch of §5.5, until a release holds the fix | pin, stamp, and bump only with the re-read of §5.4 *How a Creusot upgrade is re-checked*, the tool-level test and a level-3 re-run |
| R3 | phase 1 needs a building crate (rustdoc) | the `rust-context` hold of §4.1, with the build error |
| R4 | the full-path forms make annotations long and error-prone for the agent | `__awp_spec` predicates keep contracts short; the skill gives a template per form; the gate's message names the form expected |
| R5 | `iter` is a common name, and E2-for refuses a chained receiver (`v.iter().enumerate()`, `(0..n).rev()`): many `for` invariants may be refused | `.iter()` calls are exempt from N3 (3N2); S8 counts the loops of `src/sudoers` N3 or E2-for refuses, chained receivers apart; a refused loop's invariant is `TOOL-LIMIT`, never a rewrite of code; a later revision may accept a fixed list of by-value std adaptors if S8 shows the cost |

## 10. Tests and acceptance

### 10.1 Level 1 (`make test`)

- `tests/test_auto_wp.py` (**PR 6**, after the lift, 2S7): `--rust
  --driver cc` is accepted; the manifest holds `language rust`, `driver
  cc`, `model_language`; `/cc`, the scripts, `cc-specs/`, the push guard
  and `cc-sandbox.sh` are installed, and no `creusot-launch`; `--rust
  --driver cc --model-language rocq` adds the Rocq note; the three refusal
  tests of §2 are inverted. Before PR 6 these tests still pin the refusal.
  For C (**PR 2**), the existing `TestCcDriver` (`tests/test_auto_wp.py:1744`)
  passes unchanged, and a new test generates a C `cc` project before and
  after PR 2 and compares the trees: every file byte-equal except
  `.claude/commands/cc.md` (equal outside its *Language* section) and the
  two moved scripts (equal outside their `language` branches).
- `tests/test_templates.py` (PRs 3 to 5; they need no generated Rust `cc`
  project: the Rust scripts and rules run on `tests/fixtures/cc-rust/`, a
  hand-built project skeleton, as T17 already does for C): T14 for the two
  new skills; T17 on the Rust skeleton (every overlay rule of §4.5 with one
  failing case each, including the C-V9 `&T` case, the C-V11 uncited
  in-scope `#[trusted]`, a `#[P::trusted]` on a `mod`, an `open-goal` row whose
  goal digest is not the module's, an `open-goal` row whose module is out of
  scope, a `cannot-prove` row without its probe record, a stub returning an
  invariant type without `invariant of <T> (assumed)`, `requires(false)` on a
  `PROVEN` row, a goal digest unchanged by a patch that only shifts lines; C-B2 naming `parse_command`;
  C-C10 with a Creusot line; `tool_identity` advice); `TestCcBaseline` on
  Rust patches, with `awp-rust-erase` replaced by a shim that replays a
  recorded forms list and verdict (the real tool is tested in the
  `rust-erase` job below and in §10.3): a code token changed, a second
  dependency, a pristine lock entry changed, a feature unified differently,
  a `#[variant]` without `check(terminates)`, a `#[trusted]` without its
  row, a forbidden `assume!`, the canaries of T8, and the part-4 canaries of
  §4.3 *Banked runs*; `TestCcIdentity` for `creusot-identity.sh` with fake
  shims (stamp missing, stamp other, other architecture, prover missing);
  `rust-functions.sh` on a captured rustdoc JSON (inherent and trait
  methods, `From<A>`/`From<B>` as two keys, a duplicate key failing, a
  nested function and a closure under their parent, a derived method
  excluded, a `cfg`'d-out one, an unknown `format_version`); the
  pins/`sdkcraft.yaml` test of §5.1 (PR 4: versions, the `awp-rust-erase`
  source digest, the `read-at` commit); `rust-context.sh` on a fixture of
  edition 2021 and on one with a `.cargo/config.toml` above `DIR/`; the
  `cc-cycle.md` equality test of Q1.
- **The `rust-erase` CI job** (PR 4; `cargo test --locked`, stable Rust,
  no SDK): every canary of T1 to T7 and the grammar half of T8, each as an
  accepted form and its abuse, run by the real parser on pristine/patched
  file pairs under `sdks/creusot/rust-erase/tests/`.
- `tests/test_docs.py` (PR 6): the documents of §7.3 mention the Rust `cc`.

### 10.2 Level 2 (`make test-l2`, PR 6)

`tests/rust/install-test.sh` gains R2.x for `--driver cc`, in PR 6 after
the lift (`install-test.sh:57` generates with `auto-wp.py --rust`, which
refuses `--driver cc` until then): the skills count with the two new ones
(§1.3, for every driver), `/cc` present, `bin/creusot-identity.sh` prints
the identity line in the workshop with the Store SDK — **a failure, not a
skip**, when the Store's SDK has no stamp or another one (3N7): PR 6 lifts
only once the Store revision of §5.1 answers, so a missing stamp there is
a defect —, `bin/rust-context.sh --check` exits 0,
`bin/cc-actor.sh sandbox model-author` prints `sandbox: yes` (TS-3's check)
and the Lean and Rocq toolchains answer. The `creusot-launch` pending skip
(`install-test.sh:18-19`) stays.

### 10.3 Tool level, no harness (`sdks/creusot/tests/cases/`, PR 4)

The carried patch's own cases, `cc-derive/` (§5.5: the patched derives
translate, and `bug/2040`, a hand-written generic impl and a call at a
type with no `DeepModel` still fail), run first, on the patched build.
The credential-free analogue of the C e2e's two mutants
(`tests/e2e/run.sh:179-191`), run on the built SDK against the fixture
crate directly (no generated project): `creusot-overlay.sh build` and
`prove` prove the fixture's K1, K2 and K4 functions and the gate passes;
each of two code mutants (applied to the pristine fixture, the patches
unchanged) makes a proof fail; the overlay lint fails a vacuous
`#[ensures(true)]` on an outline key and a `#[trusted]` without a row; a
cached replay is refused by part 4; the package-gate canaries (i) to (x)
of §4.3 *Banked runs* (the `ensures(false)` lemma, the `Tr`/`S`/`g`/`h`
refinement in and out of scope, the contract-less `check(terminates)`
callee with a wrong variant, the contract-less overflowing callee, the
definition-only predicate, concurrent runs, the invariant returned by
out-of-scope code, the two filed violations) behave as stated there; a
`#[trusted]` impl method of a contracted trait still writes its
`__refines` (S7); the key-to-module mapping places every key of the
annotated fixture (S12(a)); the T7 canaries' accepted twins pass
Creusot; `cc-expand/` compares the expansion of every form with the golden
file (§5.4). It also checks that the stamp is written and matches
`creusot-pins.txt`.

### 10.4 Level 3 and e2e (PR 6)

- `tests/rust/cc-toy-test.sh` (new, PR 6 after the lift): `/cc toy` on the
  fixture crate with its adopted model (`--from=enforce`), then the full
  cleanroom with a harness; acceptance: `LOOP-DONE`, the six gates of §4.7
  PASS, at least one `PROVEN` row per kind K1, K2, K4, each with
  `check(terminates)` and its variant goals proved (Q8; the fixture's K1,
  K2 and K4 functions compare only primitives, use no `?` on a `Result`
  and no `for` over a range or a non-slice iterator, so that none of the
  three purity costs of §4.3 *Termination* applies, 9S1), and both seeded
  mutants end `VIOLATION` with an `FI-<n>`, filed as §4.3 *A violation*
  says (`#[P::trusted] #[P::requires(false)]`, closed with a finding). The
  mutants are in free functions that no K1, K2 or K4 function reaches, so
  the package closes with those rows `PROVEN` and the mutants' callers, if
  any, `OPEN` waiting on the `FI-<n>` (5B2): satisfiable by construction
  of the fixture, and checked first at tool level (§10.3, canary (ix)).
- A Rust twin of `tests/e2e/run.sh` on a public image is not planned: no
  image with Creusot at the pinned commit is known *(assumed)*. §10.3
  carries the credential-free Rust proof route.

### 10.5 Acceptance of the feature

1. Levels 1 and 2 pass on CI; the tool-level test of §10.3 passes; level 3
   toy passes once.
2. `/awp-test sudo-rs cc` (§8) reaches at least phase 4 with the six gates
   evaluated, **at least one `PROVEN` row on `src/sudoers` with its banked
   `--no-cache` record, a contract stronger than `true` and
   `check(terminates)` with its variant goals proved (Q8)** (so the
   package gate of §4.3 has closed: every module proved, filed as a
   hatch with its row, closed with a finding, or a module row), C-V18's
   floor met (at least 25% of the in-scope keys, as C-V18 defines them,
   `VERIFIED` untrusted with a contract row and `check(terminates)`; a
   gate from phase 4 on, 5S1, 6S4, 7N3), the intent approved by the simulated AO and
   reported as such, **every `open-goal` row decided by the run's person,
   never by the simulated AO** (5S3), as is every E1m row (Q15); the
   number of `open-goal` rows expected is X7's count of in-scope modules
   no form reaches for the chosen scope (the in-scope derived comparisons'
   `__refines` among them, §4.3 *A `DeepModel` for fields*), and the E1m
   rows expected are X7's list, both written in
   `design/rust-cc-spike.md` before the run; the scope is chosen so that it
   is 0 where X7 allows, and otherwise the person named in the run's role
   lines decides the `H10.<n>` proposals during the run (the run holds on
   them until then), `tool_identity` a
   Creusot line, and no `cc-rust` refusal anywhere in the bench's records.
3. No C campaign record changes meaning: a C project generated before and
   after PR 6 lints the same on the `cc` fixtures.

## 11. Phased plan of PRs

| PR | Content | Tests it adds or runs (2S7) | Behaviour change |
|---|---|---|---|
| 1 | **Spike, no shipped change** (§11.1): its results written into this note and `design/rust-cc-spike.md`; **exit criteria X1 to X8 decide whether PR 2 starts** | none in CI; the spike's canary results are committed (§11.1) | none |
| 2 | Move `cc.md`, `cc-baseline-verify.sh`, `cc-pre-push.sh` to the common layer with the *Language* section; guard the `cc-insert.sh` call by language; still refused for Rust | `tests/test_templates.py` (the paths of the moved files), the C before/after tree test of §10.1, every Rust-project test that counts `bin/` (a Rust project now gains the two common scripts) | none for C |
| 3 | `bin/creusot-identity.sh` and the stamp format, C-C10's Rust entry; no SDK change (3S5) | `TestCcIdentity` on fake stamps and shims, C-C10's T17 case | none (not reachable yet) |
| 4 | `rust-context.sh`, `rust-functions.sh`, `awp-rust-erase` (in the SDK, with its CI job), `creusot-overlay.sh`, the Rust parts 2 and 4; **the SDK step that builds `awp-rust-erase` and writes the stamp, the SDK revision built and published to `latest/edge`, and the pins per architecture committed from it** (§5.1) | the `rust-erase` job, `TestCcBaseline` on Rust patches, the `rust-functions.sh` cases, the pins test, the tool-level test of §10.3 | none (not reachable yet; `rmf` untouched) |
| 5 | `model-creusot-sl`, `model-creusot-monitoring`, the overlay rules of §4.5, C-B2's Rust reading, the three `tcb.tsv` kinds, the Rust `cc-cycle.md` | T14, T17 on `tests/fixtures/cc-rust/`, the Q1 equality test (level 1 only: no generated Rust `cc` project yet) | none (still refused) |
| 6 | Wording of `cc7-sl`, `toe-profile.md`, `cc-eal7`, docs, the README note; **first commit: lift the refusal in `auto-wp.py`** (once the Store answers with the revision whose stamp equals the pins at that commit, §5.1); then the acceptance tests of `test_auto_wp.py`, `test_docs.py`, level 2 R2.x and the level-3 toy test; `CHANGELOG.md` | §10.1 `test_auto_wp.py` and `test_docs.py`, §10.2, §10.4 | `--rust --driver cc` accepted |
| 7 | The first campaign, `sudo-rs cc` on `src/sudoers` (the bench's change of §8 lands with it), watched as Pouch was for C (`cc-on-rust.md:212-214`); its result recorded in `CHANGELOG.md` | the campaign | none |

PRs 2 and 3 are independent; 4 needs 2 and 3 (the identity script reads
the stamp PR 4's SDK writes); 5 needs 4; 6 needs 5. A PR after 4 that
changes `sdks/creusot/rust-erase/` publishes a new SDK revision and new
pins with it (§5.1). PR 6 is not merged until its level-2 and
level-3 tests pass, so the lift ships with the tests that cover it.

### 11.1 The spike: checks and exit criteria

Run on an x86-64 host with the Creusot SDK at `d58c6ef13` (revision 11, §5.6a; `v0.15.0` `fd4d85b2c` before) with the carried patch (§5.5, §5.6a), on sudo-rs
`v0.2.15` (commit `e4cfa9cf…`, `design/sudo-rs-test.md:35`) and on the
fixture crate of §7.2, with a first version of `awp-rust-erase`. **Where its
results go (2N10)**: `design/rust-cc-spike.md` (each check's answer, the
counts, the verdict on X1 to X8) and `design/rust-cc-spike/` (the
prototype's source, the fixture, each canary's pristine/patched pair with
the gate's and Creusot's output, the golden expansion), committed on this
branch in PR 1, so that PR 4 is checked against them. Checks:

- **S1** `cargo creusot` on pristine sudo-rs plus the one `Cargo.toml`
  line: does the package translate (edition 2024 included, 2N9; with or
  without `libpam0g-dev`, §4.2); the list of translation errors **by kind
  of item** (`fn`, function built by a macro, `struct`/`enum`, other:
  `static`, `const`, `impl`, closure outside a function), by file; and the
  pristine lint attributes (`#![deny(warnings)]`, `unused_extern_crates`,
  `dead_code`, `#![forbid(unsafe_code)]`) that refuse the annotated tree,
  each with the remedy (an `#![allow]` in the spec file, or `TOOL-LIMIT`)
  (2N3). **Expected (6S1, 7B1)**, in three runs. (1) On the pristine
  package plus the line alone: an E0277 `…: DeepModel is not satisfied` on
  the first local `PartialEq`/`PartialOrd`/`Ord` impl, and no module. (2)
  With `--dir=src/sudoers`, the generated `DeepModel`s `init` lists (§4.3
  *A `DeepModel` for fields*: for `Span`, `Authenticate`,
  `EnvironmentControl`, `ExecControl`, `ChDir`, `SudoPath`, `Tag`, and
  the bounded one of `Qualified<T>`, and `Args`) and an E1m on each
  out-of-scope `mod` that holds a held type (`User`, `TouchResult`, as
  `init` lists them), on the **bare** pin: an E0277 whose span is in the
  derive's output of `Qualified<T>` (`ast.rs:13`) or `Args`
  (`tokens.rs:174`) *(read at the pin, not run)*, recorded as the reason
  for the patch. (3) The same on the **patched** SDK (§5.5): no
  `bounded-impl` error and no E0277 in a derive *(assumed)*, and the error
  list above is that third run's. (b) On the
  fixture, which gains a derived `PartialEq`, a written `PartialOrd`, a
  written `PartialEq<str>` (7N2) and a local `impl Iterator`: the E0277 of
  each, its removal by the spec-file `DeepModel` for the first three
  (with a `DeepModelTy` that has `PartialOrdLogic`, and `Seq<char>` for
  the third), and `rust-context:bounded-impl` for the fourth. (c) (7B1)
  The fixture gains `#[derive(PartialEq)] enum Q<T> { A(T), B(T) }`, a
  struct with an `OsString` field, and a derived `PartialEq`/`PartialOrd`
  struct and enum whose fields are package types, each with its generated
  `DeepModel`: on the bare pin the E0277 with its span for the first two
  (with the bounded `T: DeepModel` for `Q`) and their removal by an E1m on
  their `mod`; on the patched SDK the translation of all of them, the
  derived modules proved, and the derived `__refines` open *(to revise after the `#[logic(open)]` and twin runs, spike review round 1 finding 16)* (the pin has no
  inherited trait specification, §5.5), checked for a fieldless enum, an
  enum with one fieldless variant (its last arm `_ => true`) and `Q<T>`
  (its last arm `unreachable()`), each of whose own modules must prove
  (9B1); a projection field (`T::A`) and a derive-crate impl carrying
  `#[automatically_derived]` (9N1), refused as §5.5 says; and an
  **agreement twin** per generated shape: a copy of the type with a
  written impl whose body is **the pinned nightly's** `-Zunpretty=expanded`
  output of the derive (9N3), and whose E1 `ensures` is `creusot-std`'s
  contract, which must prove (the evidence a person reads when deciding
  the derived `__refines` `open-goal` rows). For an enum the twin calls
  `core::intrinsics::discriminant_value`, so the fixture crate carries
  `#![feature(core_intrinsics)]` (it is ours and built on the pinned
  nightly; the pristine package is not touched), and the twin proves
  through the specification the pin gives it (`v0.15.0` on; at
  `d58c6ef13` *to revise after the `#[logic(open)]` and twin runs*:
  derived methods there inherit `creusot-std`'s contract, spike S1(c)).
- **S2** that `::creusot_std::macros::…` resolves with the Cargo
  dependency alone, no `extern crate`, and that no crate feature is needed
  beyond those `cargo creusot` passes (*repo:
  `creusot@f15b985:creusot-args/src/lib.rs:4-17`*): E6 stays withdrawn.
- **S3** the full path of each name of E1 to E5 and E8 in `creusot-std` at
  the stamp (`macros::…`, *repo: `creusot-std/src/lib.rs:84-650`*), and that
  every form proves on the fixture written that way, with no `use` in the
  annotated file but E8; that a second E2 clause with a full path is not
  grouped (`invariant.rs:129-135`), and that one `invariant` then one
  `variant` on a `while` and a `loop` gives the goals of the bare-ident
  form; the accepted argument forms of each attribute (`trusted`: none
  accepted in v1; `check`: `terminates` only) (2S3).
- **S4** that `x@` in an attribute needs no trait in scope (*repo:
  `pretyping.rs:97-110`*): E7 stays withdrawn.
- **S5** (rewritten for 2B1) (a) the expansion of each form on the fixture
  (`-Zunpretty=expanded,hygiene` through `cargo creusot`), with the
  inserted names, their syntax contexts and the inserted statements
  listed, compared with §4.3 *What the macros insert* and table N3 (the
  `let pat = …;` around a `for` body and the `Some`/`None`/`::core` names
  included, 3S2, 3N1); it becomes the golden file of §10.3. (b) Creusot's `#[erasure(…)]` check of
  each annotated fixture function against its pristine copy, for E1, E3,
  E4 and E2 on `while` and `loop`, and what it reports on an E2 `for`
  (informative for `for`, whose difference is known). (c) Built-in derives
  at the nightly ignore the Creusot attributes on a `#[P::trusted]` type
  (2S1).
- **S6** the VCs per construct (overflow, indexing, `unwrap`, `panic!`,
  division) on the fixture, under Creusot's `-Coverflow-checks=off`; how
  a closure in a body is reasoned about.
- **S7** the contract Creusot gives a `#[trusted]` function without one,
  and that a `check(terminates)` caller of a `#[trusted]` without
  `check(terminates)` is refused while one with it is accepted
  (`purity.rs:54-58`). That a `#[trusted]` impl method of a trait with a
  contract still gets its `__refines` module (read at the pin,
  `translation/traits.rs:55-92`; confirmed on the fixture), and that
  `#[trusted] #[requires(false)]` makes a reaching caller's module fail and
  an unreaching one prove (*A violation*). (Revision 5's E1m checks are
  dropped with the form.) (b) (6N1) `#[P::requires(false)]` on an
  in-scope trait method skips every refinement of it and makes the callers
  through the trait fail; (c) (Q15) that `#[P::trusted]` on a `mod m;`
  and on an inline `mod` compiles under `cargo creusot` (the
  `proc_macro_hygiene` of `creusot-args/src/lib.rs:10`), that nothing
  under it writes a module, that a derived `PartialEq` under it raises no
  E0277, and that a bare `check(terminates)` under it makes a function
  `TrustedTerminates`; (9B2) that the rustdoc JSON's module tree and the
  expanded source list the same impls and functions under an E1m on the
  fixture, a `macro_rules!`-built impl and function included, and where
  rustdoc places a macro-built item; (9N5) that a logic function under a
  trusted `mod` is opaque to an in-scope module; and (6N4) whether the vacuity twin (a
  `P::proof_assert!(false)` at the head of each key's body, which must stay
  unproved) is cheap enough to run per key.
- **S8** on `src/sudoers`: the number of functions; how many reach VC
  generation after S1's `#[trusted]`s; the count of `unsafe`, `extern`,
  `vec!`, `str` iterator calls and derives Creusot cannot translate; the
  `for` loops N3 or E2-for refuses (with `v.iter().enumerate()` and
  `(0..n).rev()` counted apart, 4N5); the places where an E3 would follow a
  final `for`, `while` or `if` with no `;` (4N4); the functions under a non-inert pristine attribute,
  on the item or on an enclosing `fn`, `impl`, `trait` or `mod` (3S1); the
  edition of each target; (7N5) the in-scope functions that compare, with
  `==` or an ordering operator, a value whose type has no `DeepModel` in
  their environment (the generic `User: UnixUser + PartialEq<User>`
  functions of `src/sudoers/mod.rs:103`, `:164`, `:190`, `:234`, `:267`,
  `:289`, `:299`, `:494` among them), and those that call a method of an
  `impl Iterator` argument, counted apart before X1a and X2 are judged;
  (7B1) for each candidate scope inside `src/sudoers` that leaves `ast.rs`
  and `tokens.rs` out (`policy.rs` alone, `policy.rs` with `entry.rs`, …),
  the counts above and the E1ms it needs; that every file of the package parses with syn 2.0.119; N1
  over the package (no `__awp`, `__creusot`, `creusot_std`, `snapshot`,
  uuid-shaped name, no `cfg(creusot)`).
- **S9** `no_std` on a small crate (informative; not an exit criterion).
- **S13** (Q8) the cost of termination on the chosen scope: with
  `#[P::check(terminates)]` on every in-scope key, the purity refusals by
  kind of callee (a comparison through `PartialEq`/`PartialOrd`/`Ord`, a
  `creusot-std` specification without `check(terminates)`, an out-of-scope
  function, a function under an E1m, a trait method, a closure); whether a
  `String == &str` from a `check(terminates)` function is refused (the
  inherited specification, *assumed*); the loops and recursive functions
  that need a variant, and how many of those variants the default
  strategy proves with `--no-cache`; the keys left for path (a) and path
  (b) of §4.3 *Termination*, by reason (each of the three kinds of 9S1
  apart, the costs Q17 would remove), and the share of `src/sudoers` keys
  that can carry `check(terminates)` at all, written in the spike's notes
  before X2 is judged.
- **S10** rustdoc's `format_version` for the nightly; whether derived
  methods are listed; key uniqueness on sudo-rs.
- **S11** the lock and feature comparison of §4.3 on sudo-rs's tree.
- **S12** (2S6, rewritten for 4S2) properties a run can establish, each
  over a finite set: (a) **the mapping**: for every in-scope key of
  `functions.spans.tsv` on sudo-rs and on the fixture, the number of
  `.coma` files the mapping of *The key-to-module mapping* places on it,
  through the patched heads `awp-rust-erase forms` prints (one function
  module, plus one `__refines` for an impl method of a trait with a
  contract), reported key by key, **on the annotated fixture and on an
  annotated copy of `src/sudoers`** (an E1 on every key), so that the
  shifted lines are exercised (5S2); which head column `def_span` starts
  at and the column base; a key with none is listed with its kind; (b) that a whole-path pattern selects exactly one module file, that
  `why3find prove` exits non-zero when a goal of the listed file is not
  proved, and what `--summary` prints; (c) that a seeded `proof.json` is a
  strategy only under `--no-cache` (every goal re-proved, its digest
  unchanged in meaning); (d) that two translations of one tree at two run
  directories under `--span-mode relative` give byte-equal `.coma` files,
  or the uuid-normalised digests of *Banked runs* are equal, and that the
  goal digest of part 4 is unchanged by a patch that only adds lines above
  a function and changed by a change of a callee's contract; (e) on the
  fixture, the package-gate canaries (i) to (x) of *Banked runs*; (f) the
  wall time of one part 4 on sudo-rs from an empty `target/` (it
  recompiles `creusot-std` and every dependency), and the bench cadence of
  the baseline gate it allows, written in the spike's notes (5N3). The gate does
  not rest on any universal claim about spans: S12 measures (a), and a key
  it cannot place is a row that cannot be `PROVEN`.

**Exit criteria.** PR 2 starts only when all hold:

- **X1a (in scope)** at most 10% of the functions of `src/sudoers` need an
  E1 `trusted` to translate (each a `TOOL-LIMIT` row with its
  `translate-<key>.log`). The reason for 10%: X2 needs a quarter of the
  scope to reach VC generation, and a scope where more than one function in
  ten cannot even be translated leaves the campaign its proofs only around
  holes the loop cannot narrow. A derived comparison held by `init` in the
  scope (§4.3 *A `DeepModel` for fields*, (i) or (ii)) fails X1a for that
  scope outright, since no E1 reaches a derive's output: the scope then
  changes as *When a criterion fails* says (7B1).
- **X1b (out of scope)** every S1 error on an item outside the scope is
  removed by an E1m on a `mod` that holds it (a person-only row, Q15), or
  is the purity error of a `deref`/`deref_mut` impl method removed by E9
  (revision 11; the gate accepts E9 only where `awp-rust-erase` places
  it: the method named `deref`/`deref_mut` of an impl whose trait path ends
  in `Deref`/`DerefMut`, the attribute erased by name and argument), or
  is on a `fn`, a `struct` or an `enum` and removed by an E1 `trusted`, a
  `stub` row with its `where_used`, **or is the E0277 of a local
  `PartialEq`/`PartialOrd`/`Ord`/`Borrow` impl removed by its generated
  `DeepModel`** (6S1, 7B1); an error in a derive's output (7B1) is removed
  only by an E1m, and one under no `mod` the scope can hatch (at the crate
  root, or in an ancestor of the scope) fails X1b, as does a local impl of
  an iterator trait or `RangeBounds` under no E1m (none at `v0.2.15`,
  *read, not run*); no cap on their number (the revision-2 cap of 60 is
  dropped: what the design needs is that each one is a row, not that they
  are few).
- **X2 (reach)** at least 20 functions of `src/sudoers`, and at least 25%
  of them, reach VC generation untrusted; at least 3 are proved with
  `--no-cache` under a contract stronger than `true` **and
  `check(terminates)`** (Q8; S13), each refuted by one code mutant; the
  spike also records how many of the reaching functions are proved under
  a contract (7N4: X2's share counts reach, C-V18's floor counts proofs). (20 and 3: enough for the acceptance of §10.5 to be met
  with a margin; 25%: below it, the campaign's evaluation would be about
  its `TOOL-LIMIT` rows.)
- **X8 (the floor is reachable, 9S1)** S13's share of in-scope keys of
  the chosen scope that can carry `check(terminates)` **untrusted**, with
  every callee terminating or a cited stub, and whose module proves or
  reaches VC generation, is at least **30%**: C-V18's 25% floor (§4.5,
  §10.5 item 2) plus a margin of 5 points set now, so that the spike
  cannot tune it. When it fails: the scope narrows by S13's table, or Q8
  and Q17 go back to the maintainer, before PR 2. (X2 asks for three such
  proofs; X8 asks that the acceptance's share is within reach.)
- **X3 (soundness of the grammar)** S5(a) gives a closed list of insertions
  and user-hygiene names equal to §4.3 and N3 (or this note is revised to
  the list it gives), S5(b) passes for the forms it covers, S2, S3 and S4
  confirm the withdrawal of E6 and E7, and every canary of T1 to T8 behaves
  (accepted forms pass Creusot and the gate; abuses fail the gate).
- **X4 (lock)** S11 passes: no pristine lock entry and no pristine feature
  set changes.
- **X5 (function list)** S10: keys are unique on sudo-rs and the
  `format_version` is known.
- **X6 (identity and evidence)** the stamp's lines can be produced in the
  SDK build (each value available to the new step); the pattern of §5.1
  over `creusot-std/src` gives exactly the lines of the hand-checked file,
  each with a kind, and its counts per kind are written in the spike's
  notes; **X6(b)** (6S3): `creusot-std` expanded under `cfg(creusot)`
  (`-Zunpretty=expanded` through `creusot-rustc`), its
  `creusot::decl::trusted`, `decl::trusted_ghost`,
  `decl::trusted_terminates`, `decl::trusted_positive`, `decl::opaque`,
  `decl::law`, `creusot::trusted_trivial_if_param_trivial`,
  `creusot::builtin` and `creusot::intrinsic` attributes counted (7N1;
  `creusot-std-proc/src/creusot.rs:105-107`), and each
  traced to a listed line, directly or through a listed line inside the
  `macro_rules!` or the proc macro that emitted it
  (`creusot-std-proc/src/creusot.rs:51`, `:105-107`, `:140`, `:187`,
  `:197`; `creusot/logic.rs:378`); an expanded occurrence with no listed
  source fails X6; S12(a) places every key that S8 counts as
  reaching VC generation; S12(b) and (c) hold; S12(d) holds, or the
  fallback of *Banked runs* (one fixed path under a lock) is taken, which
  needs no revision.
- **X7 (the package gate can close)** on pristine sudo-rs plus the
  generated `DeepModel`s and the E1ms of S1's third run (without them
  nothing translates, 6S1, 7B1), measured twice: with no contract, and **with contracts** (5S3), an E1 `ensures`
  on every in-scope trait method, an E1 `requires` and
  `check(terminates)` on every in-scope key (Q8; a key the purity check
  refuses with it is counted apart, by S13's kinds), so that every `__refines` a trait contract adds (derived and
  macro-built impls included, `translation/traits.rs:55-92`) and every
  module that copies an in-scope contract is written. The translation's
  modules are counted and each is proved with `--no-cache` or not; the open
  ones are classified as in-scope functions (a contract or an E1 `trusted`
  can address them), out-of-scope functions (an E1 `trusted`), lemmas,
  out-of-scope modules no form reaches (`stub` module rows), and in-scope
  modules no form reaches (`open-goal`); for each of the last two, whether
  it copies the contract of an in-scope key (its acceptance then waits for
  that contract to settle). *(to revise after the `#[logic(open)]` and twin runs, spike review round 1 finding 16)* The modules of built-in derives are counted
  apart, by trait (6N7): the `__refines` of a derived `PartialEq` or
  `PartialOrd` against `creusot-std`'s contract (`std/cmp.rs:13-15`),
  which exists only once its `DeepModel` is written and which, read at
  the pin, cannot prove (the derived method's contract is `true`,
  `translation/traits.rs:120-163`; §4.3 *A `DeepModel` for fields*; no
  release closes it, §5.5): each in-scope one is an `open-goal` against
  the cap below (in `src/sudoers` at `v0.2.15`, all 8 with the carried
  patch, which leaves at most 2 for everything else; at the old pin the
  six enum derives' own modules would have been open too, 14 in all,
  which is why the pin moved, 9B1, §5.6), the
  derived `fmt` (resting on `creusot-std`'s `Formatter` specifications,
  `std/fmt.rs:6-111`) and the derived `clone` (resting on each field's);
  S8 counts them before X7 is judged. X7 holds when the in-scope
  modules no form reaches, in the run with contracts, are at most 5% of
  the translation's modules and at most 10: each needs a person's
  `open-goal` decision, and more would make the AO the prover. The
  out-of-scope classes are reported, with no cap, as X1b. **What each E1m
  hides** is reported with them (Q15): per E1m, its functions, the impls
  whose trait contracts it assumes (by trait), the translation errors it
  removes, the invariant types and the terminations it assumes, and the
  in-scope keys its bodies name; and the keys of §4.3 *Termination* paths
  (a) and (b). (The numbers are set before the spike, so that it cannot
  tune them.)

**When a criterion fails.**

- X7: the target changes first to a narrower `--dir` chosen from the
  classification (the files that hold the unreachable modules leave the
  scope, their modules then loop-writable `stub` module rows, or under a
  person-approved E1m), then to a
  scope at a crate boundary (the extracted scope crate below), then to
  another declared crate.
- X3, X4 or X6: the faithfulness, identity or evidence design does not
  hold as written; Rust `cc` stays refused, this note is revised, and the
  alternative studied is an *extracted scope crate*: the scope's files
  copied byte for byte into a crate of their own, with each out-of-scope
  item it names declared as a `#[trusted]` stub whose signature is checked
  against the pristine rustdoc JSON. (It uses the same macros, so N3,
  E2-for and the inert-attribute rule apply to it unchanged.)
- **X1b**, or an untranslatable item of a kind no form removes: the design
  stands and the target changes, not the `--dir` (a narrower scope leaves
  the out-of-scope errors as they are or adds to them; an E1m removes only
  what is under a `mod` the scope can hatch, which X1b already admits):
  first the extracted
  scope crate on sudo-rs, then another Rust crate the bench declares in
  `testing-parameters.json`; the spike is re-run on it.
- X1a by a held derived comparison in scope (7B1; with the carried patch,
  only a foreign field type outside P2): a further P2 line, reviewed as
  §5.5 says, or the scope narrows to the S8 candidate that leaves the held
  type's file out under an E1m, with X1a, X2 and X7 re-judged on it.
- X1a or X2 on sudo-rs only: the design stands and the target changes,
  first to a narrower `--dir` inside sudo-rs chosen from S8's reach table
  (re-checking X1b, which it cannot improve), then to another declared
  crate; the spike is re-run on it.
- X5: the key format of §4.2 is revised before PR 4.

## Appendix: answers to review 1

| Finding | Answer | Where |
|---|---|---|
| 1B1 erasure list incomplete (`snapshot!` lets, `impl View`, ghost fields) | **fixed differently**: not a widened word list but a closed grammar; `let __awp_s<n> = P::snapshot!(…);` is form E4; `View`/`DeepModel`/`Resolve`/`Invariant` impls go in `__awp_spec.rs`, which must erase to nothing; ghost fields, parameters and `ghost!` are forbidden in v1 by not being forms, and K2 is a type invariant plus lemmas | §4.3 grammar, §1.2, K2 |
| 1B2 token equality unsound with `use creusot_std::prelude::*` | **fixed**: no `use` in a pristine file (E7 only, under N2), full `::creusot_std` paths, reserved names absent from the pristine package (N1), no inherent impls; the five ways a token can change meaning, each closed; doc comments are tokens; the prelude may be used only in spec files | §4.3 *Why token equality alone…*, N1, N2, T1, T4 |
| 1B3 in-place annotation unverified | **fixed**: whole-package translation stated *(repo)*; same-package out-of-scope code is E1 `trusted` with a `stub` row, as C's out-of-scope callees; the string-parser reach is measured; the spike has exit criteria X1 to X6 and named alternatives | §4.3 *Out-of-scope code*, §4.4, §11.1 |
| 1S1 part 4, banked proof not bound to a fresh run | **fixed**: `creusot-overlay.sh prove` with `--no-cache`, digests, result lines bound by sha256; one `proof.json` per function, not evidence; canaries | §4.3 *Banked runs*, §10.1 |
| 1S2 C-V9 and C-V11 read C | **fixed**: Rust readings and a T17 case each | §4.5 |
| 1S3 C-B2 empty for Rust keys | **fixed**: last component and `Type::method`, common words WARN, T17 case | §4.2 |
| 1S4 escape hatches incomplete, C-V10's reading | **fixed**: one table (form, proved/assumed, kind, loop-writable); `creusot-std`'s own specs are tool assumption A3; `assume!` and trusted `proof_assert!` forbidden | §4.5, §5.4 |
| 1S5 termination | **fixed**: `#[variant]` without `check(terminates)` fails; a `partial-correctness` idealization row otherwise; row in §3.1 | §3.1, §4.3 *Termination*, Q8 |
| 1S6 compiler-side test wrong pair | **fixed**: test dropped; the property is tool assumptions A1/A2, A2 checked by the spike; R1's `binding` row gone | §5.4, §9 R1 |
| 1S7 `Cargo.lock` and `--locked` | **fixed**: tree lock seeded from pristine, no `--locked`, version, checksum and feature comparison, lock digest in records | §4.3 *The lock*, §5.2 |
| 1S8 `creusot-launch` in two phases, two overlays | **fixed differently**: no `creusot-launch` in v1 (so `rmf` is untouched); phase 1 uses `rust-context.sh` with its own hold, phase 3 uses `creusot-overlay.sh init`; hold and preflight rows given | §4.1, §4.2, §4.3, §1.3 |
| 1S9 pins on two architectures, Renovate | **fixed**: one section per architecture, generated by the SDK build; level-1 test against `sdkcraft.yaml`; commit attested by the stamp only | §5.1 |
| 1S10 function-list key merging | **fixed**: generic arguments in keys, duplicates fail, nested functions and closures belong to the parent, derived methods excluded; fixtures | §4.2, §10.1 |
| 1S11 acceptance without a proof; no credential-free proof test; "byte for byte" | **fixed**: tool-level test with two mutants; acceptance requires a `PROVEN` row; the C comparison stated | §10.1, §10.3, §10.5 |
| 1S12 refusal lifted before the evaluation speaks Rust | **fixed**: lift in PR 6 after the wording and the tool-level test; PR 2 lists the tests that change and guards `cc-insert.sh` | §11, §4.1 |
| 1S13 the reason for the verifier | **fixed**: §3.2 opens with the WP method, then Why3, then what awp ships; "WP natively" column; Q3/Q4 reworded as complements | §3.2, §9 |
| 1N1 `src/sudoers` "pure, no FFI" | **fixed**: marked *(assumed)*, spike check S8 | §8 |
| 1N2 attribute names by hand | **fixed**: names and paths generated from `creusot-std` at the stamp (S3) | §4.3 |
| 1N3 "Creusot does not reach `unsafe`" | **fixed**: "not used in version 1" | §3.2 |
| 1N4 the safe-Rust assumption | **fixed**: the `rust-safety` idealization row | §4.4 |
| 1N5 `debug_assertions`, panic strategy, `cfg!` | **fixed**: in `rust-context.tsv`; `cfg!(creusot)` refused (T5) | §4.2, §4.3 |
| 1N6 the gate's environment | **fixed**: the three variables, TS-5 run twice | §5.1 |
| 1N7 `scripts/` | **fixed**: `phi-canary.py` and `tcb-check.py` | §4.3, §7.2 |
| 1N8 the spec author's input | **fixed**: signatures from rustdoc JSON | §4.3 *Skills* |
| 1N9 the count of ACSL names | **fixed**: the command and its result (305) | §2 |

The rows above describe revision 2; where revision 3 changed the answer
(E6, E7 and N2 withdrawn, the lexer replaced by a parser, A2 restated), the
table below says so.

## Appendix: answers to review 2

| Finding | Answer | Where |
|---|---|---|
| 2B1 the macros bind names and rewrite loops; A2 false as worded | **fixed against the pinned source**: Creusot read at `f15b985` (not `master`): `for` binds `iter`, `iter_old`, `produced` with the `for` token's span and calls `snapshot!` bare (`invariant.rs:218-220`, `:252-267`); the inserted statements and attributes of every form listed; new rule N3 (a per-commit table in the pins: the names stay out of the annotated loop's pattern and body, string literals and invoked macros included; `snapshot` out of the package, imported by the new form E8); the drop-order difference of the pinned `let`-based `for` closed by E2-for; A2 restated as "pristine item plus a listed set of insertions, desugarings trusted"; S5 rewritten as (a) a golden expansion with hygiene and (b) Creusot's own `#[erasure]` check on the fixture; X3 rewritten; a Creusot bump re-reads the macros and fails the SDK test on any changed expansion; canary T7. MIR comparison as a campaign gate considered and not taken (Q13) | §4.3 *What the macros insert*, N3, E2-for, E8; §5.4 A2 and *How a Creusot upgrade is re-checked*; §11.1 S5, X3; §9 R1, Q13 |
| 2S1 attribute and derive macros as macro input | **fixed**: E1/E2 only on items and loops whose pristine attributes are inert built-ins and whose derives are std derives; forms first; anything else `TOOL-LIMIT`; T4 extended; S5(c) | §4.3 *Inert attributes*, §1.2, T4 |
| 2S2 the gate described as a lexer | **fixed with a parser**: `awp-rust-erase`, a small syn-based awp tool (syn 2.0.119, the version `creusot-std-proc` locks), built by the SDK and stamped, tested in a CI job without the SDK; each form defined by its syntax-tree node; the tail case refused (E3/E4 after a final unterminated expression); rustc as backstop; no form on closures in v1 | §4.3 *The grammar*, §1.2, §4.2, §7.2, §10.1, T6 |
| 2S3 `#[trusted(…)]` with arguments | **fixed**: `trusted` takes no argument, `check` only `terminates`; `trusted`+`check(terminates)` is `TrustedTerminates` at the pin (`purity.rs:54-58`): a hatch-table row, its statement says "terminates (assumed)", cited by every `check(terminates)` caller; canaries T8; S3, S7 | §4.3 *Termination*, §4.5 hatch table |
| 2S4 stub contracts less bounded than C; kind not mechanical | **fixed**: `^x` or "unspecified" per `&mut`, panics stated, `ensures(false)` refused, never more than the model contract (gap document), callers cite in-scope `#[trusted]` rows (C-V3/C-V11), kind `unsafe` forced by an `unsafe` token in the span, "cannot translate" evidenced by `translate-<key>.log`, Gate Φ's review of a stub kept | §4.3 *The discipline of a stub contract*, §4.4, §4.5 |
| 2S5 X1 failure path; items no form can trust | **fixed**: X1a (in scope, 10%, reason given) and X1b (out of scope: every error on a `fn`/`struct`/`enum` and a `stub` row, no cap); X1b failure goes to the extracted scope crate or another crate, never a narrower `--dir`; S1 by kind of item; reasons for X2's thresholds | §11.1, §4.3 *Out-of-scope code* |
| 2S6 banked runs on unmarked facts | **fixed**: `cargo creusot` read at the pin (no `prove` subcommand; `why3find prove … --summary`), so the record does not parse the summary: exit status over the named `.coma` files with their digests; a positive argument and environment list, `.cargo/config.toml` digests; key-to-`.coma` mapping is S12 (in X6) | §4.3 *Banked runs*, §11.1 S12, X6 |
| 2S7 tests before the lift need a refused project | **fixed**: `test_auto_wp.py` acceptance, `test_docs.py`, level 2 and level 3 move to PR 6, after its first commit lifts the refusal; PRs 3–5 test on the hand-built `tests/fixtures/cc-rust/` and in the SDK; a column says which tests each PR runs | §10, §11 |
| 2S8 Store SDK, bench stamp check | **fixed**: PR 3 publishes the SDK revision on `latest/edge`; level 2's identity check skips with a reason until it answers; the bench gets a Creusot stamp registry and `refused (creusot-stamp)`, no local Creusot SDK option in v1; TS-5 hashes the files behind the rustup proxies and the SDK binaries | §5.1, §8, §10.2 |
| 2N1 N2 per file, associated types | **moot**: E7 and N2 withdrawn (`x@` needs no import at the pin, `pretyping.rs:97-110`); the associated type names noted | §4.3 *Name rules* |
| 2N2 `__awp_spec.rs` location | **fixed**: per crate root, file module and inline module; `lib` root only when both targets; not under `#[path]`, not in a function body | §4.3 E5 and *In a file the patch creates* |
| 2N3 pristine lint denials | **fixed**: S1 lists them; the spec file may `#![allow]` its own items | §11.1 S1, §4.3 |
| 2N4 `line!()` and friends | **fixed**: stated; a WARN on an outline key whose body names one | §4.3 *Behaviour the added lines change* |
| 2N5 N1 and generated code | **fixed**: N1 relies on §1.2's hold, stated | §4.3 N1 |
| 2N6 the comment row | **fixed**: comments anywhere; they are not tokens | §4.3 grammar |
| 2N7 the H10 probe and twin | **fixed**: a Rust probe under `probes/H10.<n>/` and a false-goal twin; no smoke-test option | §4.4 |
| 2N8 skills for `rmf`/`fips`; skill count | **fixed**: installed for every Rust driver, as C's pair; 11 Rust skills, 24 in all | §1.3 |
| 2N9 edition 2024, `libpam0g-dev` | **fixed**: S1 checks both; the package goes to the project's packages if needed, not the sandbox | §4.2, §5.3, S1 |
| 2N10 where the spike's notes go | **fixed**: `design/rust-cc-spike.md` and `design/rust-cc-spike/`, committed in PR 1 | §11.1 |
| 1B1, 1B2, 1S4, 1S6, 1S12 (partly fixed in revision 2) | their remainders are 2S2; 2B1 and 2S1; 2S3 and 2S4; 2B1; 2S7, answered above | — |

The rows above describe revision 3; where revision 4 changed the answer
(2S1's attribute rule extended to the ancestors, 2S6's records made per
module and on a scratch tree, 2S8's publication moved to PR 4), the table
below says so.

## Appendix: answers to review 3

| Finding | Answer | Where |
|---|---|---|
| 3B1 banked records cover the unit's functions only; an unproved `__awp_spec` lemma makes rows provable; one open goal blocks a whole file | **fixed**: one record per Coma module (`cargo creusot --only coma` once, then `--only prove --no-cache verif/<M>.coma` per module; one file per module and a logic function with a contract is its own module, *repo* `translation.rs:147`, `filter_positive.{rs,coma}`); the dependencies of a module are the local items whose spans its span table names (Creusot copies the contracts and definitions it uses into the module rather than `use`ing their modules, `filter_positive.coma:88-94`, `:158-169`); a row passes part 4 only when its module and every dependency in its closure has a status-0 record or is a hatch with a `tcb.tsv` row C-V12 accepts and the row cites; C-V3, C-V10, C-V18 read the same; the reviewer's proposed `use`-based closure does not apply at the pin, hence spans; the reading is *(assumed)* and is S12 in X6; canaries: the `ensures(false)` lemma, a wrong `variant`, one open goal keeps the other rows | §4.3 *Banked runs*, §4.5, §10.3, §11.1 S12, X6 |
| 3S1 a macro on an enclosing item receives the form | **fixed**: every pristine attribute, outer or inner, on the form's path from the crate root (the item, its `fn`, `impl`/`trait`, inline `mod`s, statements, the file and the `mod` declarations) must be inert; T4 canaries for a `fn` and an `impl`; S8 counts the ancestors | §4.3 *Inert attributes*, §1.2, T4, S8 |
| 3S2 `let pat` before edition 2024; a braced macro before a tail form | **fixed**: version 1 takes edition-2024 packages only (recorded per target in `rust-context.tsv`, hold `rust-context:edition`), A2 stated for 2024; E3/E4 as a last statement need the statement before to be a `let`, an item, or end with `;` (a positive list, which covers `m! { … }`); T6 canaries; S5(a) shows the `let pat` | §1.2, §4.2, §4.3 *What the macros insert*, E3, §5.4 A2, T6, S5 |
| 3S3 E2-for not decidable | **fixed**: a grammar over `syn::Expr` variants with the place-context condition (receivers, `&`/`*` operands, field/index bases, comparison operands are places: a local binding, a literal, a field, index or deref of one); `0..n`, `0..v.len()`, `v.iter()` accepted; `make().iter()`, `CONST.iter()`, `v.iter().enumerate()` refused, said why, counted by S8 (R5) | §4.3 E2-for, T7, §9 R5 |
| 3S4 records not bound to `DIR/` plus the patches | **fixed**: `prove` and part 4 each rebuild a scratch tree from `DIR/` and the patches with no `target/` or `verif/`, at a fixed path outside the project, tree digest in the record; cargo config files over the scratch tree's ancestors and `$CARGO_HOME`, legacy `config` included, any unrecorded one fails, an ancestor of `DIR/` holding one holds in phase 1; `why3find.json` copied to the tree's root and compared there, a pristine one refused; canaries for an edited `verif/` file and an ancestor config | §4.3 *Banked runs*, the overlay table, §4.2 |
| 3S5 PR 3 stamps a tool PR 4 writes | **fixed**: the SDK step, stamp, publication and pins move to PR 4; PR 3 keeps the identity script on fake stamps; any change under `rust-erase/` is a new revision with new pins; the lift waits for the Store revision whose stamp equals the pins at the lift's commit | §5.1, §11 |
| 3N1 `Some`, `None`, `::core` | **fixed**: N3 row; `Some`/`None` fail closed; N1 refuses `extern crate … as core` | §4.3 N1, N3 |
| 3N2 `iter` as a method name | **fixed**: method and field names and later path segments exempt outside macro input | §4.3 N3, T7 |
| 3N3 non-`.rs` files | **fixed**: N1 reads the dep-info file list of the pristine build | §4.2, §4.3 N1 |
| 3N4 who finds `unsafe` | **fixed**: `awp-rust-erase forms` prints it per function, macro input and package `macro_rules!` bodies included; procedural macro output not seen, stated | §4.3 stub discipline rule 4 |
| 3N5 absolute spans | **fixed**: fixed scratch path, a record valid at its path only (`banked: path`) | §4.3 *Banked runs* |
| 3N6 `_creusot_erasure/` | **fixed**: listed among what the run writes | §4.3 *Banked runs* |
| 3N7 level-2 skip after the lift | **fixed**: in PR 6 a missing stamp is a failure | §5.1, §10.2 |
| 3N8 the `derive` reason; `repr`, `non_exhaustive`, `forbid` | **fixed**: reason dropped, the three added | §4.3 *Inert attributes* |
| 3N9 trait paths, logic tags | **fixed**: the four trait paths at the pin; `logic`, `logic(prophetic)` and the three hatches accepted, the other tags not | §4.3 *In a file the patch creates* |
| 3N10 `resolve.py` line | **fixed**: cited by its text | Summary, §8 |

The rows above describe revision 4; where revision 5 changed the answer
(3B1's per-row closure replaced by the package gate, 3S4's and 3N5's fixed
scratch path by one tree per invocation with relative spans), the table
below says so.

## Appendix: answers to review 4

| Finding | Answer | Where |
|---|---|---|
| 4B1 the closure misses `__refines` goals and contract-less `check(terminates)` callees | **fixed by dropping the per-row closure**: no row is `PROVEN` until every `.coma` file of the fresh translation has a valid status-0 record or an accepted `open-goal` row, `__refines` and variant goals included; per row, only the key's own modules (all files with its header span, the `__refines` too) are asked for. Sound because each module is proved under declarations that are, when all modules are proved, proved goals or hatches; a contract-less external callee has the precondition `false` (`lints/contractless_external_function.rs:3-11`); a `check(terminates)` caller can call only `check(terminates)` callees (`purity.rs:63-72`). Judged against C: C's per-row wait by names (C-V11) and its lemmas-as-hatches (C-V10) work because a C call names its callee; the package gate is stronger. Cost: one open module blocks every row; progress per module (`verdicts.tsv` `VERIFIED`, C-V7's WARN naming the open modules, the printed frontier), six exits for an open module (proof, E1m, E1 `trusted` out of scope, in-scope `#[trusted]` as `TOOL-LIMIT`, `logic(opaque)`, narrower `--dir` or a person's `open-goal`), translation of the scope's target only; new form E1m (`#[trusted]` on an out-of-scope `mod`, `backend.rs:174-192`, `translation.rs:36-50`); new person-only kind `open-goal`; X7 bounds the unreachable modules before PR 2 (5%, 10); Q14. Canaries (i) to (vi), the review's two among them | §4.3 *Banked runs*, *Out-of-scope code*, *Termination*, E1m; §4.4; §4.5; §9 Q14; §10.3; §11.1 S7, S12, X6, X7 |
| 4S1 a dependency with no module fails its users | **moot**: the gate reads the module set of the fresh translation, and an item with no module has no goal (`logic.rs:109-111`, `traits.rs:26-28`, `program.rs:62-77`); canary (v) a definition-only predicate needs no record; level-1 canary: a row whose module is proved while another module has no record fails | §4.3 *Banked runs* |
| 4S2 spans with no item, inline `[#…]`, S12 universal | **moot for the gate**, which reads no span but each key's header span; in a per-module file that span is the first comment `(* #"…" … *)` (`translation.rs:165-183`, `printer.rs:337`), inline `[#…]` only in a monolithic file such as `spans.coma`; a key it cannot place cannot be `PROVEN` (closed); out-of-scope stubs and E1 on trait methods are hatch forms C-V10 makes cite their rows; S12 rewritten as five finite measurements, (a) the mapping counted key by key | §4.3 *Banked runs*, §11.1 S12, X6 |
| 4S3 A3 narrower than what proofs rest on | **fixed**: A3 is everything `creusot-std` states, trusted, opaque, laws, axioms, its lemmas not re-proved by the SDK, and the Coma prelude; the SDK step writes `share/creusot-std-trusted.tsv` (via `awp-rust-erase trusted-set`) and the stamp carries its digest and the prelude's; another dependency's unspecified function has `requires(false)` (repo), and one carrying Creusot specifications holds in phase 1 (`rust-context:creusot-dep`); a bump reads the diff of the list | §5.1, §5.4 A3, §4.2, §4.5 hatch table |
| 4S4 two runs share the scratch path | **fixed**: each `prove` and each part 4 builds its own tree in `mktemp -d /tmp/awp-creusot.<uid>/run.XXXXXXXX` and translates with `--span-mode relative`, so digests do not depend on the directory (S12(d), with uuid normalisation if needed); fallback if S12(d) fails: one fixed path under an exclusive `flock`, `banked: busy` after 10 minutes, read by the bench as not evaluated; canary (vi) | §4.3 *Banked runs*, §11.1 S12, X6 |
| 4N1 the tree digest voids every record | **fixed**: a module record is valid by its `.coma` digest, identity, `why3find.json`, argument vector, environment and output; tree and patch digests stay in the translation record for the reader only; canary: one patch edit voids only the modules it changes | §4.3 *Banked runs* |
| 4N2 `--span-mode relative` | **adopted** (`options.rs:15-20`, `:161-172`, `backend.rs:106-129`): records portable to a host with the same SDK layout | §4.3 *Banked runs* |
| 4N3 who uploads | **fixed**: the merge of PR 4 runs `sdks.yml`, which keeps artifacts only (`sdks.yml:1-8`); the maintainer tests them and runs `sdkcraft upload … --release latest/edge`; the stamp is reproducible, so the committed pins equal the uploaded revision's | §5.1 |
| 4N4 E3 after a final `for`/`while`/`if` | **counted**: T6 canary, S8 count; the rule stays | §4.3 T6, §11.1 S8 |
| 4N5 `(0..n).rev()` | **fixed**: a decided refused case, T7 canary, counted apart in S8 and R5 | §4.3 E2-for, T7, §9 R5, §11.1 S8 |
| 4N6 `$HOME/.cargo/config.toml`, `PATH` | **fixed**: run directories under `/tmp`, not `$HOME`; `PATH` exactly `<sdk>/bin:$CARGO_HOME/bin:/usr/bin:/bin`, `HOME` the run directory | §4.3 *Banked runs* |
| 4N7 where `proof.json` is kept | **fixed**: copied to `PREFIX-creusot/logs/proof/`, and seeded with the loop's `tree/verif/` ones into the next scratch `verif/`, as strategies under `--no-cache` (S12(c)); never evidence | §4.3 *Banked runs* |
| 4N8 C-V11's callee set | **fixed**: path calls and method names of a body as `awp-rust-erase forms` prints them, matched by last component (a method may match several keys, all cited); C-V11 is a reading aid, soundness is the package gate's, and the contract-less-callee T17 case is withdrawn | §4.5 C-V11, §10.1 |

The rows above describe revision 5; where revision 6 changed the answer
(4B1's exit through E1m withdrawn, 4S2's span equality replaced by a
mapping through the patch, 4S3's `trusted-set` replaced by a hand-checked
list), the table below says so.

## Appendix: answers to review 5

| Finding | Answer | Where |
|---|---|---|
| 5B1 E1m assumes more than its row states (no `__refines` under it, type invariants of trusted bodies, E1 clauses and spec files under it) | **fixed by removing the mechanism**: E1m is withdrawn, and a `#[P::trusted]` on a `mod` fails the gate. Out-of-scope code of the same crate is translated and counted like the scope (`translation.rs:72-98`), so its impls write their `__refines` and its clauses and lemmas are goals; only the crate boundary keeps code out (`creusot-rustc/src/main.rs:69-86`), as C's out-of-scope files. An out-of-scope function is proved with no contract or filed `#[trusted]` on its own; a trusted impl method keeps its `__refines` (`translation/traits.rs:55-92`, S7); an out-of-scope module no form reaches is a loop-writable `stub` module row by goal digest. The type-invariant assumption, which every hatch makes (`ty_inv.rs:318-350`, `elaborator.rs:218-232`), is stated: rule 6 of the stub discipline, the ST's line of invariant types, a word in each stub's `statement`, the invariants of a key's parameters with its `requires`. Cost: more out-of-scope rows (X7 reports them, Q15). Canaries (vii), (viii), T8 | §4.3 *Out-of-scope code*, stub discipline rule 6, *Banked runs*; §4.4; §4.5; §1.2; §9 Q15; §11.1 S7, X1b, X7 |
| 5B2 no exit for a function that is wrong | **fixed, mirroring C**: a `VIOLATION` catalogue row with its `FI-<n>` (`overlay-ledgers.md:31`, `cc.md:444`) and a non-zero `prove-probe` record; the function is filed `#[P::trusted] #[P::requires(false)]` (existing E1 attributes), which assumes nothing: a caller that reaches it fails, the C wait (`overlay-ledgers.md:1457`) computed by the prover; the gate counts it closed with a finding; reaching callers are filed the same way, `OPEN` with `waits: FI-<n>`; C-V15 allows the filing only there; through a contracted trait the `__refines` blocks every row (conservative). §10.4 states the mutants are filed so, in free functions no K1/K2/K4 function reaches: satisfiable, checked by canary (ix) | §4.3 *A violation*, *Banked runs* exits, part 4; §4.5; §10.3; §10.4; §10.5 |
| 5S1 in-scope "cannot prove" exit | **fixed**: `statement` word `cannot-prove`, evidence a banked `prove-probe <key>` record without the `#[trusted]`, under the model contract, non-zero status, `.coma` digest in the row; verdict `TOOL-LIMIT` in a stated weaker Rust reading; bound: `in-scope trusted: <k> of <n>` printed and in the evaluation, and §10.5 asks at least 25% of in-scope keys `VERIFIED` untrusted | §4.3 stub discipline rule 5; §4.5; §10.5 |
| 5S2 key-to-module span equality fails for annotated functions | **fixed through the patch**: `awp-rust-erase forms` prints each function node's patched head (line, column) and pristine line; a header span maps by exact head equality to a node, then to the rustdoc key containing its pristine line (innermost); no span, no match or a shared head maps to no key; S12(a) runs on the annotated fixture and an annotated `src/sudoers` and fixes the head column and base | §4.3 *The key-to-module mapping*; §11.1 S12(a) |
| 5S3 `open-goal`: who decides, how long, X7 | **fixed**: a person only, never the simulated AO (C-V12, `overlay-ledgers.md:515`; §8 bench note); an acceptance binds the **goal digest** (spans, comments removed, uuids renamed), so line shifts do not void it and a callee-contract change, which changes the goals, does; `open-goal` is in scope only (out of scope: a `stub` module row); X7 measured with contracts, with per-module "copies an in-scope contract" and the derived `PartialEq`/`PartialOrd` refinements counted apart; §10.5 names the expected number and who decides | §4.4; §4.3 part 4; §4.5 C-V12; §8; §10.5; §11.1 X7, S12(d) |
| 5S4 `creusot-std` trusted list not computable by syn | **fixed by removing the mechanism**: `trusted-set` withdrawn; a committed hand-checked `sdks/creusot/creusot-std-trusted.tsv`, one line per occurrence of a fixed regex over the source text (873 at the pin: 325 `#[trusted`, 144 `logic(opaque`, 212 law, 105 `#[builtin(`, 97 `extern_spec!`, counted for this revision), kind and enclosing macro by hand; the SDK step re-runs the regex and fails on a difference; digest in the stamp; a bump reads the diff and the `macro_rules!` bodies; X6 checks the counts | §5.1; §5.4 A3 and the bump reading; §11.1 X6 |
| 5N1 `--bin` also builds the `lib` | **stated**: its modules are written (`options.rs:147`) and counted, as out-of-scope code | §4.3 *Banked runs*, exits |
| 5N2 `/tmp` run directories | **fixed**: parent 0700, refused if a link, another owner or a wider mode; a lock per run directory, removed on exit and on signals, a stale one removed by the next run; every run directory at the same depth, so `../` spans into `creusot-std` are stable | §4.3 *The scratch tree* |
| 5N3 recompilation per part 4 | **measured**: S12(f), the time of one part 4 on sudo-rs and the cadence it allows | §11.1 S12 |
| 5N4 frontier entries | **fixed**: each with its header span and impl comment | §4.3 *Banked runs* |
| 5N5 two in-scope `#[trusted]` rows | **fixed**: `statement` words `cannot-translate` and `cannot-prove`, each with its evidence | §4.3 stub discipline rule 5; §4.5 |
| 5N6 induction for logic functions | **fixed**: rests on Creusot's termination check of recursive logic items, a validation error | §4.3 *Why it is sound* |
| 5N7 the summary's E1m | **moot**: E1m withdrawn; the summary says out-of-scope code is translated and counted | Summary |

The rows above describe revision 6; revision 7 revises 5S1's floor (6S4) and
5S4's regex and counts (6S3), as the table below says.

## Appendix: answers to review 6

| Finding | Answer | Where |
|---|---|---|
| 6S1 a local `PartialEq`/`PartialOrd`/`Ord`/`Iterator` impl is a fatal E0277, not an open `__refines` | **fixed**: the behaviour is stated (bounds checked on every local trait impl, abort before any module, `bug/2254`); `init` lists the impls; for the comparison traits the patch writes a spec-file `DeepModel` (an existing form, a definition) before the first translation, whose `__refines` is then a counted module; a local impl of an iterator trait, `Borrow` or `RangeBounds` is **not in version 1** (`rust-context:bounded-impl`; a narrower `--dir` cannot help), a named limitation in §1.2. sudo-rs `v0.2.15` read in its public source: 8 derived `PartialEq` in `src/sudoers` (non-test), none of `PartialOrd`/`Ord`; out of scope 3 written `PartialEq`, 8 `PartialOrd`/`Ord` derives; no local iterator impl. S1 states its expected E0277 and a second run with the `DeepModel`s; S1(b) on the fixture; X1b admits the E0277 removed by a `DeepModel` and fails on an iterator impl; X7 runs with the `DeepModel`s and counts derive modules by trait | §4.3 *An impl of a bounded trait*; §1.2; §4.4; §11.1 S1, X1b, X7 |
| 6S2 the wait on a `VIOLATION` misses callers with no module | **fixed by names**, as C (`overlay-ledgers.md:1450-1457`), from the callee names `forms` prints: a `#[trusted]` whose body names a filed key is filed too or says why the call is unreachable; a `stub` module row whose `.coma` calls a `requires(false)` function is refused; an `OPEN` row with `waits: FI-<n>` cites its own non-zero probe and names a filed key. C-V15 checks all three; canary (x) | §4.3 *A violation*; §4.5 C-V15; *Banked runs* canaries |
| 6S3 the regex misses listed kinds; counts sum to 883 | **fixed**: one wider pattern (attribute opener plus `trusted`, `opaque`, `law`, `builtin`, `intrinsic`, or `extern_spec`), kinds `intrinsic` and `trivial-if-param` added; no count claimed (the committed file is the count); X6 requires the pattern to give exactly the file, and **X6(b)** traces every `decl::trusted`/`opaque`/`law`/`builtin`/`intrinsic` of the expansion to a listed line | §5.1; §5.4 A3 and the bump reading; §11.1 X6 |
| 6S4 the 25% floor is not a gate, terms undefined | **fixed as a gate**: defined once in C-V18 (numerator: in-scope keys with a contract row, untrusted, `VERIFIED`; denominator: in-scope keys of `functions.txt` minus those filed for an `FI-<n>`, so a finding does not push a run below it); C-V18 prints the share and the share without `cannot-prove` dependencies, and fails from phase 4 on when below 25% | §4.5 C-V18; §4.3 rule 5; §10.5 |
| 6N1 the trait sentence | **fixed**: any trait method whose precondition is not the literal `false`; canary (ix) adds a contract-less trait; the finer filing on an in-scope trait method is S7(b); S8 counts trait impl keys | §4.3 *A violation*; §11.1 S7 |
| 6N2 "until the scope changes" | **fixed**: a narrower `--dir` does not remove the module; a function with an `FI-<n>` gets no `stub` row | §4.3 *A violation* |
| 6N3 the probe's validity | **fixed**: translation succeeded, the non-zero status is the proof stage's; void when the stub's or a copied callee's contract changes, by goal digest against a fresh probe | §4.3 rule 5 |
| 6N4 a vacuous `requires` on an untrusted key | **fixed in part**: C-V15 refuses a literal `false` `requires` on any untrusted key; the per-key vacuity twin is measured by S7(b) | §4.5 C-V15; §11.1 S7 |
| 6N5 where the removed clauses go | **fixed**: kept in the FI's evidence (the probe tree) | §4.3 *A violation* |
| 6N6 "two `tcb.tsv` kinds" | **fixed**: three, in §7.3 and the PR 5 row | §7.3; §11 |
| 6N7 count derive modules by trait | **fixed**: X7 counts the modules of each built-in derive apart, by trait (`PartialEq`, `PartialOrd`, `fmt`, `clone`) | §11.1 X7 |

## Appendix: answers to review 7

**Maintainer decisions of 2026-12-30**, recorded here and in §9: (1) for
7B1, **supply a `DeepModel` for fields** (spec-file impls, a bounded `T:
DeepModel` for a generic field, never in pristine code); (2) Q2,
`unsafe` and FFI rows person-only; (3) Q8, **termination required** in
v1; (4) Q14, the package gate kept; (5) Q15, **a whole-`mod` hatch
back**, meeting 5B1. Creusot and the package gate are not reopened.

**What the pin says of decision (1)** *(read for this revision at
`f15b985`, not run)*: the form is defined and generated, and it makes
every derived comparison whose fields are package types, primitives or
types `creusot-std` models translate. Two cases stay out, and are
recorded as a limitation and a new question rather than as working: a
foreign field type, since the orphan rule forbids the impl (as the
decision expected); and a **type-parameter** field, since the bound the
spec file writes sits on the `DeepModel` impl and never enters the
derive's environment, the one mechanism that would add it (a local
`extern_spec!`) being refused at the pin (`ctx.rs:572-587`, `:640-648`).
The bounded impl still serves every concrete use. Q16 puts the choice to
the maintainer.

| Finding | Answer | Where |
|---|---|---|
| 7B1 a derived comparison's body aborts on a field with no `DeepModel` | **answered by decision (1), as far as the pin allows**: the text says the `DeepModel` on the type removes the impl-level error only, and that the derived body is checked field by field (`terminator.rs:77-84`, `bug/2040`); `init` generates, and the gate compares byte for byte, a `DeepModel` (right-nested pairs, `(Int, …)` for enums, a `DeepModel` bound on each type parameter) for every type with a derived comparison and every package type its fields reach; it erases with its spec file, has no runtime existence and is named by no pristine token; it must agree with the type's comparison (`creusot-std`'s contract), true by construction for a derive, not provable at the pin (a refinement compares contracts, and the derived one is `true`), so each in-scope derived `__refines` is an `open-goal` row decided by a person, with S1(c)'s agreement twin as evidence. A foreign field type with no `creusot-std` model, and a type-parameter field, are a named v1 limitation (`rust-context:bounded-impl`), out of scope removed by an E1m. sudo-rs `src/sudoers` read in the source at `e4cfa9cf`: `Span`, `Authenticate`, `EnvironmentControl`, `ExecControl`, `ChDir` (with `SudoPath`), `Tag` get generated models; `Qualified<T>` and `Args` are held, so `--dir=src/sudoers` is held and the spike judges a scope that leaves `ast.rs` and `tokens.rs` out. S1 states three runs and their expected outcome, S1(c) the fixture, X1a/X1b say what a derive-body error means, X7 runs with the models and E1ms and expects the derived `__refines` open | §4.3 *An impl of a bounded trait*, *A `DeepModel` for fields*; §1.2; §9 Q16; §11.1 S1, S8, X1a, X1b, X7 |
| 7S1 the two C-V15 clauses contradict for a `cannot-translate` or out-of-scope caller | **fixed**: one honest filing per kind of caller: a caller that translates without its `#[trusted]` cites its non-zero probe; a `cannot-translate` stub cites its `translate-<key>.log`; an out-of-scope stub is refiled in its `tcb.tsv` row as `waits: FI-<n>`, no longer a `stub`, counted with the keys not proved; a body under an E1m narrows the E1m. The "unreachable" note is for unreachable calls only. Canary (x) gains a `cannot-translate` and an out-of-scope stub | §4.3 *A violation*; §4.5 C-V15 |
| 7N1 the pattern in prose | **fixed**: the regex is given, matched as a substring, never `-w`; X6(b) lists `trusted_ghost`, `trusted_terminates`, `trusted_positive`, `trusted_trivial_if_param_trivial` | §5.1; §11.1 X6 |
| 7N2 `Borrow`; the right-hand type | **fixed**: `Borrow` asks a `DeepModel` alone and joins the comparison traits; a written `PartialEq<Rhs>` needs `Rhs`'s `DeepModelTy` (`Seq<char>` for `SudoString` against `str`); S1(b) gains a written `PartialEq<str>` | §4.3 *An impl of a bounded trait*; §1.2; §11.1 S1 |
| 7N3 how the overlay lint knows the phase | **fixed**: a `--phase=<n>` flag the cycle passes; without it the share is printed; the evaluation lint, which infers the phase from `ETR.md`, runs the overlay lint with `--phase=4` | §4.5 C-V18 |
| 7N4 "X2's share" | **fixed**: the cross-reference is dropped; X2 records how many of its functions are proved under a contract | §4.3 rule 5; §11.1 X2 |
| 7N5 comparisons with no `DeepModel` in scope | **fixed**: S8 counts them, the generic `User` functions named, and the `impl Iterator` argument calls, before X1a and X2; with Q8 the same functions also meet the purity cost of termination (S13) | §11.1 S8, S13; §4.3 *Termination* |
| Q8 (decision) termination required | **applied**: every `PROVEN` key carries `check(terminates)` with its variant goals proved; the `partial-correctness` row is gone; a key whose termination is not proved is `TOOL-LIMIT` without `check(terminates)` (its module still counts for the package gate) or a `cannot-prove` stub with termination assumed and cited; C-V18's floor and §10.4/§10.5 ask `check(terminates)`; X7 counts both paths. Read at the pin: comparisons through `PartialEq`/`PartialOrd`/`Ord` are `Impure` (`std/cmp.rs` has no `check(terminates)`; a derived method cannot get one), so a terminating key cannot compare non-primitives; S13 measures it | §4.3 *Termination*; §4.5 C-V18; §10.4; §10.5; §11.1 S13, X2, X7; §9 Q8 |
| Q15 (decision) a whole-`mod` hatch | **applied, under 5B1's four checks**: E1m on an out-of-scope `mod` only; under it no clause but a bare `check(terminates)`, no lemma, no spec-file item but generated `DeepModel`s; its row lists, and the gate recomputes from `forms`, the impls whose trait contracts it assumes, the invariant types, the assumed terminations; it fails on an impl of an in-scope trait, on a body naming an in-scope key with a `requires`, and on a body naming a filed key; person-only; X7 reports what each hides; S7(c) checks the mechanics; six canaries | §4.3 *A module hatch*, grammar; §4.5 hatch table; §1.2; §9 Q15; §11.1 S7, X1b, X7 |
| Q2, Q14 (decisions) | **recorded** as recommended: person-only `unsafe`/`foreign` rows; the package gate kept | §9; §4.4 |

**Revision 9: the maintainer's decisions on revision 8's reading**
(2026-12-30).

| Decision | Answer | Where |
|---|---|---|
| Q16: upgrade or patch Creusot | **applied as a patch**, since no version needs none: Creusot's public history read from the pin to `master` `7d781eca0` (339 commits, releases `v0.15.0`, `v0.16.0`): the additional-predicate check, `param_env` and the refusal of a local `extern_spec!` are unchanged, and `creusot-std` gains no `OsString` model. The pin stays, so N3/E8, E2-for, the §5.1 pattern, the E0277 rule and the span mapping are unchanged. The SDK carries P1 (a derived comparison's verification environment gains the bounds `creusot-std`'s specification asks for each type parameter, as Creusot's own derive writes them) and P2 (an opaque `DeepModel` of `OsString`/`OsStr`): sound because P1 only adds hypotheses that every translated call already discharges, and P2 is a definition whose use is an A3-class statement; reviewed in `design/creusot-patches.md`, tested by `cc-derive/` (narrowness cases included), checked with `git apply --check` and re-tested without the patch on each bump, digested in the stamp, A6; upstreaming preferred. `Qualified<T>` and `Args` translate, and the first target stays `--dir=src/sudoers`. Other foreign field types with no model stay a named limitation | §5.5; §5.2; §5.4 A6; §4.3 *A `DeepModel` for fields*; §1.2; §9 Q16; §10.3; §11.1 S1, X7 |
| Q8: termination stays required | **kept**: the patch changes no purity, and no upstream version makes `creusot-std`'s comparisons terminating, so a terminating key cannot compare non-primitives; such a key is `TOOL-LIMIT` (never `PROVEN`, never `open-goal`), outside C-V18's numerator, or a stub with termination assumed (`cannot-prove`, or `cannot-translate` on the purity refusal); the package gate is unaffected; S13 counts these keys apart and the share that can carry `check(terminates)`; the patch that would lift it is Q17, not taken | §4.3 *Termination*; §9 Q8, Q17; §11.1 S13 |
| derived `__refines` that cannot prove | **kept as person-decided `open-goal` rows**, after checking for a new pin: none, since only the unreleased `cc7011e58` (inherited trait specifications) would close them; all 8 of `src/sudoers` are expected open, which leaves 2 under X7's cap of 10 | §4.3 *A `DeepModel` for fields*; §5.5; §11.1 X7 |

## Appendix: answers to review 9

The maintainer's decision Q16 ("upgrade or patch Creusot") is applied to
9B1 as an upgrade: the pin moves to `v0.15.0`, and P1 and P2 are carried
on it.

| Finding | Answer | Where |
|---|---|---|
| 9B1 at the pin `discriminant_value` has no specification, so derived enum comparisons cannot prove (14 open modules on `src/sudoers`) | **fixed by moving the pin** to `v0.15.0` (`fd4d85b2c`), the nearest release with `7cefc714b`, which keeps the nightly `nightly-2026-08-03` and is 51 commits from the old pin; `v0.16.0` is not taken: a nightly move and 146 more commits, and nothing this note needs (no `cc7011e58`, no terminating `std` specifications). Every rule grounded at `f15b985` is re-grounded in a table: N3/E8, A2, E2-for, E6/E7, the bounded-impl and call-site rules, P1's hook, E1m, purity and termination unchanged; the trusted list re-run (`std/intrinsics.rs` and eight other `creusot-std` files change); `elaborator.rs:218-232` becomes `:219-233` and `creusot-std/src/lib.rs` shifts by one line; why3find's flags change (`--no-autodetect --no-autoload`), so the SDK's why3find pin moves; `Rc`/`Arc` lose `@`. A P3 backport is rejected: 16 compiler and backend files outweigh the 51 commits read. X7 expects 8 open `__refines` (14 at the old pin); S1(c) and case (1) of `cc-derive/` check the three enum shapes; the enum twin uses `#![feature(core_intrinsics)]` in the fixture and the pinned nightly's expansion | §5.6; §5.5; §4.3 *A `DeepModel` for fields*; §11.1 S1, X7; header |
| 9B2 the E1m lists, recomputed by syntax, miss macro-built items | **fixed**: the lists come from two sources after expansion, the rustdoc JSON's module tree and the expanded source (`forms --expanded`, which alone gives callee names), and the gate fails closed when they disagree, when the expansion does not parse, or when the row differs; syntax only places the forms. Three new canaries (a `macro_rules!` impl of an in-scope trait, a macro-built function returning an invariant type, a macro-built body naming an in-scope key with a `requires`); S7(c) checks rustdoc's placement | §4.3 *A module hatch*; §7.2; §11.1 S7 |
| 9S1 termination costs `?` on `Result` and `for` over non-slice iterators too; no criterion tests the floor | **fixed**: the three kinds are listed with their lines and review 9's counts on `src/sudoers`; Q17 is widened to them; new exit criterion **X8**: at least 30% of in-scope keys can carry `check(terminates)` untrusted (25% plus a margin set now), or the scope narrows or Q8/Q17 return to the maintainer before PR 2; the fixture's K1/K2/K4 use none of the three; path (b) on a purity refusal has its own word `purity-refused`, listed in the ST as "safety goals not proved" | §4.3 *Termination*; §9 Q17; §10.4; §11.1 S13, X8 |
| 9S2 the patch is not in §5.1's stamp | **fixed**: `creusot <base>+awp.<n>` and one `creusot-patch <file> <sha256>` line per file in name order; the step's order (checkout, `git apply`, then the `creusot-std` digest, the pattern and the build on the patched tree); the pins test compares base and patch lines; a one-byte canary; X6 records what `cargo creusot version` prints | §5.1; §5.2 |
| 9S3 A6 states less than P2 activates | **fixed**: one order-embedding of `OsStr` into `Seq<u8>`, the same for `OsString` through `as_os_str`; the list of specifications it activates (equality within and across the two types, the `Seq<u8>` order, `Borrow`, `HashMap`/`HashSet`), re-derived on each bump; Linux only | §5.4 A6; §5.5 |
| 9N1 `automatically_derived` from derive crates; projection fields | **fixed**: an impl P1 widens counts as derived only with a built-in `derive` of that trait; a projection field fails closed; both shapes in S1(c) | §5.5 P1; §11.1 S1 |
| 9N2 a third reader of the environment | **fixed**: the termination graph is listed; more bounds only add edges *(assumed)*; case (4) runs `tests/should_fail/terminates/` | §5.5 P1 |
| 9N3 field order of the derive | **fixed**: "the conjunction of the fields' `==`", the order the expansion's; the twin takes the pinned nightly's expansion | §4.3 *A `DeepModel` for fields*; §11.1 S1 |
| 9N4 `Tag` has no `Vec<Span>` | **not changed**: `Tag` has six fields, the sixth `pub(super) ignored: Vec<Span>` at `ast.rs:126` (*sudo-rs*, read at `e4cfa9cf`); review 9 read `:116-124` | §4.3 table |
| 9N5 the generated model under an E1m with "refines `PartialEq`" | **fixed**: the row says the pair assumes `eq` is the kernel of a function (an equivalence; a total order for `Ord`); the opacity under a trusted `mod` is *(assumed)*, S7(c) | §4.3 *A module hatch* item 1; §11.1 S7 |
| 9N6 a field with a written comparison | **fixed**: the `open-goal` row cites that impl's row; none in `src/sudoers` | §4.3 *A `DeepModel` for fields* |
