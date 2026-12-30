# The `cc` driver on Rust — design specification

**Status: design note, revision 2 of 2026-12-30 on the branch
`design/rust-cc` (from `origin/main` at `dd3d4fd`). Nothing here is
implemented.** Revision 2 answers review 1 (`design/rust-cc-review.md`,
commit `cf02036`: 3 blockers, 13 should-fix, 9 nits); the appendix maps
each finding to its answer. A line number cited here is the one of
`dd3d4fd`.

**How facts about Creusot are marked.** No Creusot was run for this note.
Every statement about Creusot or `creusot-std` carries one of three marks:
*(repo)* a fact this repository records about the pinned Creusot (the
`creusot` skill, the `creusot-monitoring/getting-better/` notes, the SDK
recipe), with its `path:line`; *(known)* general knowledge of Creusot's or
rustc's design; *(assumed)* a recollection not checked at `f15b985`. Every
*(assumed)* item is a numbered check of the spike (§11, PR 1, §11.1), which
has pass/fail exit criteria; no later PR starts before it passes.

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
  as `cc-rust` before any VM is made
  (`config/skills/sl-awp-test/scripts/resolve.py:716-717`, outside this
  repository). Yet `sudo-rs` already declares `cc` among its drivers in the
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
  gate erases a *closed grammar* of annotation forms and requires the
  remaining tokens to equal the pristine ones. The forms write every
  Creusot name as a full `::creusot_std::…` path, bind only reserved
  `__awp_` names absent from the pristine package, add no `use` to a
  pristine file, and put every logic item in new `__awp_spec.rs` files that
  must erase to nothing, as a new file under C must strip to nothing. No
  added token can then change what a pristine token resolves to, and
  anything outside the grammar fails the gate by itself.
- **The whole package is translated, as C onboards the whole build**
  (`cc.md:63-65`): an out-of-scope function of the same package the
  translation or a proof needs is `#[trusted]` in the overlay, a `stub` row
  of `tcb.tsv`, exactly as C's out-of-scope callee. Whether sudo-rs
  translates that way is *(assumed)* and is the spike's first exit
  criterion.
- **Scope of version 1: safe Rust of one Cargo package.** Every `unsafe`
  block, `extern` function and `asm!` of the scope that a proved row relies
  on is a person-only row of `tcb.tsv`. No `async`, no ghost fields or
  ghost parameters, no `ghost!` blocks.
- **First target: `sudo-rs` `v0.2.15`** (`design/sudo-rs-test.md:35`),
  scoped with `--dir=src/sudoers`, if the spike passes on it.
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
| Safe Rust, one package (`lib` and/or `bin` targets) | **in scope** | Pearlite contracts on the annotated copy, in the forms of §4.3, proved by `cargo creusot` |
| Code of the same package outside `--dir` | translated, not proved | a function the scope calls, or one the translation refuses, is `#[trusted]` (with a contract when the scope's proofs need one): a row of kind `stub` (loop-writable), as C's out-of-scope callee (`cc.md:63-65`; §4.4) |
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
  *Onboarding*), so line `:128` keeps its fallback.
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
  with `nightly-2026-08-03` and rustup `1.29.2` (`sdkcraft.yaml:54-55`);
  the in-project install route and the Rust test container use stable
  `RUST_TOOLCHAIN=1.100.1` with rustup `1.29.4`
  (`templates/rust/skills/creusot/SKILL.md:44`, `tests/rust/provision.sh:25`),
  which Renovate tracks (`renovate.json:40`).

## 3. The verifier

### 3.1 What plays Frama-C/WP/ACSL's role

| C (today) | Rust (this design) |
|---|---|
| ACSL contracts in comments (`/*@ … */`) | Pearlite contracts in attributes and macros of `creusot-std`, always by their full path (§4.3) |
| Frama-C 34.0 with `frama-c-patches/`, WP, RTE | `cargo-creusot` / `creusot-rustc` at `f15b985`, on `nightly-2026-08-03` |
| Why3 1.8.2, Alt-Ergo, Z3, CVC4, CVC5 | the same family: Why3 1.8.2, why3find 1.3.0, Alt-Ergo 2.6.4, Z3, CVC4 (x86-64 only), CVC5 (`sdkcraft.yaml:95`, `:116-122`) |
| `-wp-rte`: absence of runtime errors | Creusot's VCs for arithmetic overflow, out-of-bounds indexing and reachable panics *(known in principle; the list per construct is spike check S6)* |
| WP's termination goals *(assumed for Frama-C 34 defaults)* | **none by default**: Creusot proves partial correctness unless the function carries `#[check(terminates)]`, and a `#[variant]` without it is ignored with a warning *(repo: `creusot/SKILL.md:194-201`; `getting-better/20260616-1716-variant-ignored-without-check-terminates.md:5-8`)*. Rule: §4.3, *Termination* |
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
  profile, the rustdoc `format_version`, and the digest of `Cargo.lock`.
  It writes no overlay. A crate that does not build fails it, and the run
  holds `rust-context:build` in phase 1, where a C crate would not hold:
  rustdoc needs a building crate.
- **The function list** comes from rustdoc's JSON, as decided in
  `cc-on-rust.md:78-90`: `bin/rust-functions.sh` (Rust layer, new) runs
  `cargo +nightly-2026-08-03 rustdoc --document-private-items --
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
    *(known)*; they belong to the key of their enclosing function, and a
    contract on a closure is part of that function's row.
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
writes the `Cargo.toml` patch and the crate-root patch of the forms E5/E6
below, materializes `tree/`, runs `cargo creusot` on the whole package, and
prints the scope map (amenable, `TOOL-LIMIT`, out of plane) of
`creusot-monitoring`'s Phase 0 (`creusot-monitoring/SKILL.md:162-190`) plus
the translation errors of out-of-scope items, each to become a `#[trusted]`
of §4.4. The Rust `rmf` and `fips` campaigns are untouched.

**The overlay `PREFIX-creusot/`**, as `PREFIX-acsl/` (`cc.md:80`):

| Path | Content |
|---|---|
| `patches/` | unified diffs against `DIR/`, at most one per file, in the forms of the grammar below; a patch may create `__awp_spec.rs` files and nothing else |
| `tree/` (ignored by git) | the materialized annotated package, `DIR/` plus `patches/`, rebuilt by `bin/creusot-overlay.sh build` |
| `build.tsv` | the context of §4.2, copied at `init`; C-V16 checks it is the current one |
| `catalogue.tsv`, `tcb.tsv`, `verdicts.tsv` | the schemas of `overlay-ledgers.md:9-10`, `:72-74` and `:102-108`, unchanged; `unit` is the `.rs` file relative to `DIR/` |
| `logs/` | the banked runs (below, *Banked runs*) |
| `why3find.json` | one per overlay, with the provers of `prover_set` (`auto-wp.py:153-157`) |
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

**Why token equality alone is not enough in Rust (review 1B2).** The C
gate is sound because an ACSL comment cannot change the meaning of the C
around it. A Rust annotation can, in five ways, and the grammar closes each
one by construction rather than by inspection:

| Way an added token changes the meaning of unchanged tokens | Closed by |
|---|---|
| **Name resolution**: a `use` (glob or named), a new item, a `let`, an `extern crate` brings a name into a scope where a pristine path is resolved. The `creusot_std` prelude glob re-exports `Clone` and `vec!` *(repo: `getting-better/20260616-1739-prelude-clone-derive-ambiguous.md:4-7`, `20260616-1957-prelude-vec-macro-ambiguous.md:5-14`)* | no `use` in a pristine file (except E7); every Creusot name written `::creusot_std::…`; the only names a form binds are reserved (`__awp_spec`, `__awp_s<n>`, and `creusot_std` at the crate root), and the gate fails when any identifier of the **pristine package** starts with `__awp` or equals `creusot_std` (N1) |
| **Method resolution**: a trait brought into scope, or an inherent `impl` that adds a method | no trait import in a pristine file (E7 is the one exception, under N2); no inherent `impl` anywhere; the only `impl`s are of `creusot_std` traits, in `__awp_spec.rs`, whose methods a pristine file cannot call without the trait in scope *(known: trait methods are candidates only where the trait is in scope)* |
| **Macro input**: an attribute or a comment inside a macro invocation is input the macro may use (`stringify!`); a doc comment is a token (`#[doc]`) | no form inside the delimiters of a macro invocation or a `macro_rules!` body (T4); doc comments are kept as tokens, so a patch cannot add one; only `//` line comments are erased |
| **Configuration**: `cfg(creusot)` makes the analysed program differ from the built one; an added dependency can unify features of a shared dependency | no `cfg` form at all (T5); `Cargo.toml` gains one dependency line, and the lock and feature check of *The lock* |
| **The annotation macros themselves**: an attribute macro may rewrite the item it sits on | a property of `creusot-std`, attested by the stamp: tool assumption A2 of §5.4 |

**The grammar.** The Rust part 2 of `cc-baseline-verify.sh` applies each
patch alone, with no fuzz and no offset, to a scratch copy of the pristine
files (the reader `cv_patch_files` of `cc-lint.sh:6721-6812`, already
language-neutral), lexes both texts as Rust tokens (strings, raw strings,
byte strings, char literals, lifetimes, nested block comments; doc comments
are tokens), erases from the patched text the forms below and nothing else,
erases `//` and `/* */` non-doc comments from both, and requires equal token
streams; a failure names the patch, the file and the first differing token
with its line. Path notation: `P::x` stands for the full path of item `x`
in `creusot-std` at the stamped commit, written with a leading `::`
(`::creusot_std::macros::requires`, say; the exact module of each name is
spike check S3, and the list of names is generated from `creusot-std`'s
exports at the stamp, never written by hand).

In a **pristine file** (a file of `DIR/`):

| Form | Exact shape | Where |
|---|---|---|
| E1 | an outer attribute `#[P::requires(…)]`, `ensures`, `maintains`, `check(terminates)`, `variant`, `trusted`, `bitwise_proof`, with its balanced argument | on a `fn` item or an associated `fn`; `trusted` also on a `struct`/`enum` (a type recursive under `Vec` needs it, *repo: `getting-better/20260616-2230-illegal-recursive-type-needs-trusted.md`*) |
| E2 | an outer attribute `#[P::invariant(…)]` or `#[P::variant(…)]` | immediately before `for`, `while` or `loop` (or its label) |
| E3 | a statement `P::proof_assert!(…);` or `P::proof_assert! { … }` | a statement position of a block |
| E4 | a statement `let __awp_s<n> = P::snapshot!(…);`, `<n>` decimal, no `mut`, no type, no pattern | a statement position; `<n>` unique in the file |
| E5 | the item `mod __awp_spec;`, no visibility, no attribute | the last item of a module (file or inline `mod`) |
| E6 | at the crate root only: `extern crate creusot_std;`, and the inner attributes `#![feature(…)]` of a fixed list, if spike check S2 shows Creusot needs either | the crate root file (`lib.rs`, `main.rs`) |
| E7 | `use P::Trait as _;` for a trait of the fixed list (`View`, `DeepModel`), if spike check S4 shows `x@` needs it in scope | the head of a pristine file, under N2 |
| — | a `//` comment line, such as `// model: <name>` and `// tcb: <id>` | anywhere outside a macro invocation |

In a **file the patch creates**: its name must be `__awp_spec.rs`, in the
directory rustc reads for the `mod __awp_spec;` of E5 *(known: the 2018
module-path rule)*, and the whole file must erase to nothing, as a new file
under C must strip to nothing (`cc-baseline-verify.sh:566-568`). Its
erasable items are: any `use` (the `creusot_std` prelude glob is fine here:
no pristine token is resolved in this module); a `fn` carrying `#[P::logic…]`
(with its own `requires`/`ensures`/`variant`); an `impl P::Trait for T`
where `Trait` is one of `View`, `DeepModel`, `Resolve`, `Invariant` and
every item is a `#[P::logic…]` `fn` or an associated `type`; a
`P::extern_spec! { … }`; comments, doc comments included. Anything else —
an inherent `impl`, an `impl` of another trait, a program `fn`, a `struct`,
`enum`, `static`, `const`, `mod`, `macro_rules!` — fails. A child module
sees the private items of its ancestors *(known)*, so a `View` of a type with
private fields is written in the `__awp_spec` of the type's module.

**Name rules.** N1: no identifier of any `.rs` file of the pristine package
starts with `__awp`, none is `creusot_std`, and the pristine `Cargo.toml`
has no `creusot-std` (checked once at `init` and by every gate run). N2: an
E7 import is allowed only in a pristine file none of whose identifiers is a
method name of that trait (`view`, `deep_model`, generated from
`creusot-std` at the stamp); an underscore import binds no name *(known)*,
and N2 removes the one way it could still change a method call.

**Why this is sound by construction.** Erase the forms from the patched
file: what is left equals the pristine tokens, so the program text is the
shipped text. Each form binds only a name N1 keeps out of the pristine
package, so no pristine path resolves differently; no form adds a trait to
the scope of a pristine call except E7, which N2 confines to files that
cannot call its methods; no form sits inside a macro input; no form is a
`cfg`. A spec file is a new module that no pristine token names (N1), so its
contents are visible to proofs only. What remains is trusted of the tool:
that Creusot gives ghost and spec code no effect on the program it analyses,
and that its attribute macros leave the item they sit on unchanged (§5.4,
A1 and A2). And the grammar needs no list of what is forbidden: a ghost
field, a ghost parameter, a `ghost!` block, a `derive`, a `use` of a name,
`let original = snapshot!(…)` with a free name — none is a form, so each
leaves tokens the pristine file does not have, and the gate fails. A
snapshot name used by program code survives the erasure, and since no
pristine identifier starts with `__awp`, the comparison fails there too: the
"no remaining use" rule of the review is a consequence, not a check.

**What this costs.** Annotations are verbose (full paths; long specs move
into `__awp_spec` predicates). A file whose code uses the std `vec!`, a
`str` iterator or a derive Creusot cannot translate gets no help from the
prelude's replacements: those functions are `TOOL-LIMIT` with a reproducer,
never a rewrite of code. The spike counts them (S8).

**Out-of-scope code of the same package (review 1B3).** `cargo creusot`
translates the whole crate, and one untranslatable item aborts it *(repo:
`getting-better/20260616-1858-println-in-main-untranslatable.md:8-18`; the
upstream remedy is `#[trusted]` on the function, `:22-24`)*. The overlay
handles that as C handles out-of-scope callees (`cc.md:63-65`): the patch
may put E1 (`trusted`, with `requires`/`ensures` when a proof needs them) on
any function of the package outside the scope. Each one is a `tcb.tsv` row
of kind `stub` (loop-writable), whose `statement` is its contract (or
"returns, without panic, some value of its type" for a contract-less
`#[trusted]`, *assumed to be Creusot's default contract; spike check S7*)
and whose `where_used` lists the rows that call it, or `-` when it is there
for the translation only. Its reducibility is `HARD`: extending the scope
removes it. The function-level forms E2 to E4 are not used outside the
scope.

**Termination.** A `#[P::variant]` on a function without
`#[P::check(terminates)]` fails the overlay lint (the trap of §3.1). A
`PROVEN` row whose function lacks `check(terminates)` cites one
`idealization` row `partial-correctness` (loop-writable,
`LOOP-DISCHARGEABLE`), and the ST says that such rows are proved for partial
correctness. A function with `check(terminates)` may call only terminating
functions *(repo: `creusot/SKILL.md:198-199`)*, so its out-of-scope callees
carry it too, inside their `stub` row.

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
  `///` anywhere.
- T5 *configuration*: an added `#[cfg(creusot)]`, `cfg_attr(creusot, …)`,
  `cfg!(creusot)`; a pristine package that has one (refused, §1.2); a second
  dependency; a changed lock entry.
- T6 *lexing*: code hidden in a raw string `r#"…"#`, a nested block
  comment, a byte string, that a naive lexer would misread.

The escape hatches (`#[trusted]`, `assume!`, `extern_spec!`, opaque logic,
laws) vanish under erasure by design; they are counted by C-V10 (§4.5),
not by this gate.

**Banked runs (part 4, review 1S1).** A banked log is written only by
`bin/creusot-overlay.sh prove <unit>`, which runs `cargo creusot prove` with
`--no-cache` (`time-loop/SKILL.md:289`, `:329`) on the materialized tree,
and appends one record: the argument vector, the identity line (§5), the
digest of each patch, of the tree's `Cargo.lock` and of `why3find.json`,
and one result line per function and goal (`valid`, the prover, its time)
taken from Creusot's output, whose sha256 is the record's `cc-out:` line.
A `proof.json` is a replay script, not a result *(known)*, and there is one
per function; it is kept but not evidence. Part 4 of the gate fails, for
each `PROVEN` or `CONFORMS` row, a log whose last record lacks
`--no-cache`, has a stale patch or lock digest, an output whose digest
differs, or a function of the row not listed with every goal valid. A
level-1 canary: a record without `--no-cache` fails; a record whose result
lines are edited fails.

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
`:77-78`). Two are added, both person-only (an `H10.<n>` proposal a person
decides, C-V12):

| Kind | A row says | `reducibility` |
|---|---|---|
| `unsafe` | the contract a proved row assumes of one `unsafe` block or `unsafe fn` of the scope (its path and span), which the overlay marks `#[trusted]` | `HARD` (a later Kani pass on plane `EXEC` could test it: Q3) or `IRREDUCIBLE` |
| `foreign` | what an `extern` function called from the scope does, as its `extern_spec!` states it | `IRREDUCIBLE` |

`compiler` keeps `asm!`; `toolchain` (reserved in v1) also covers a
`build.rs` that generates source. A function of the same package outside
the scope, even one that holds `unsafe` or calls FFI, is a `stub` (§4.3),
as an out-of-scope C callee is: only what the scope itself contains is
person-only. Every campaign also has one loop-writable `idealization` row
`rust-safety`, which every `PROVEN` row cites: `unsafe` code outside the
scope and in the dependencies keeps Rust's safety invariants (the
assumption of every safe-Rust proof). Q2 asks whether `unsafe` should
rather be loop-writable.

### 4.5 The overlay rules C-V0 to C-V19 in a Rust project

| Rule | Rust reading |
|---|---|
| C-V0 to C-V7 | unchanged: they read the ledgers, not the code |
| C-V8 | the profile follows the overlay: extended to `PREFIX-creusot` (today `PREFIX-acsl` only, `cc-lint.sh:19`) |
| C-V9 | today it returns nothing for an overlay not named `-acsl` (`cc-lint.sh:4557-4558`) and reads `PREFIX-acsl/frame/`. Rust: the members half is unchanged (the depth report of the model and the catalogue), keyed on `-creusot`; the frame half is replaced by the check that the function of each K2 row takes its state as `&mut T` or returns `T`, and that `T` has an `impl P::Invariant` in a `__awp_spec.rs` (ownership is the frame; there is no `frame/`). T17 case: a K2 row over a `&T` fails |
| C-V10 | the positive list of what is proved is read on Rust forms: the attribute path of E1/E2 and the macro of E3 (`requires`, `ensures`, `maintains`, `invariant`, `variant`, `proof_assert`, `logic` without `opaque`/`law`); every form of the hatch table below cites its `tcb.tsv` row with a `// tcb: <id>` comment on the line before |
| C-V11 | reads names: a Rust reader replaces `CvFile` (`cc-lint.sh:6485-6488`), using the lexer of the gate; a key is found in annotation text by its last path component plus the `impl` it sits in, and a definition is located by `functions.spans.tsv` (§4.2), not by a C definition rule. T17 case: a row whose callee has no contract fails |
| C-V12 | unchanged, with the kinds `unsafe` and `foreign` |
| C-V13 | not applicable (no allocator freshness: ownership); `INFO` |
| C-V14 | an `asm!` in the scope has a `compiler` row |
| C-V15 | an `extern` function called from the scope has an `extern_spec!` and a `foreign` row; a `#[trusted]` has a row of the kind the hatch table gives; a `stub` or `foreign` contract of a function called from a `check(terminates)` function carries `check(terminates)` |
| C-V16 | the build context: `build.tsv` equals `PREFIX-cc7/repro/rust-context.tsv`, and every banked record used its features, target and profile |
| C-V17 | `wrapping_*`, `overflowing_*` and a profile without `overflow-checks` are listed with a disposition |
| C-V18 | the run record of §4.3 *Banked runs* (the lint side of part 4) |
| C-V19 | unchanged in form; the clause that restricts a runtime object is read in the annotated source |

**The escape hatches** (review 1S4), one table in
`model-creusot-monitoring/references/overlay-ledgers.md`:

| Form | Proved or assumed | `tcb.tsv` kind | Loop-writable |
|---|---|---|---|
| `#[trusted]` on an in-scope `fn` holding `unsafe` | assumed | `unsafe` | no |
| `#[trusted]` on an in-scope `fn` Creusot cannot translate | assumed; its row is `TOOL-LIMIT`, never `PROVEN` | `stub` (`HARD`) | yes |
| `#[trusted]` on an out-of-scope `fn` of the package | assumed | `stub` | yes |
| `#[trusted]` on a type | assumed (its invariant and model) | `stub` | yes |
| `extern_spec!` of an FFI function | assumed | `foreign` | no |
| `extern_spec!` of a Rust function of a dependency or of `std` | assumed | `stub` | yes |
| `#[logic(opaque)]` with an `ensures`; a `#[trusted]` logic function; `#[logic(law)]`/`#[law]` without a proof | assumed (an axiom) *(repo: `creusot/SKILL.md:250-251`, `:325`)* | `idealization` | yes |
| `#[trusted]` on a `proof_assert!`; `assume!`/`proof_assume!` *(repo: `creusot/SKILL.md:316-320`)* | assumed | none: **forbidden** in version 1 (FAIL) | — |
| `#[P::requires]` on an outline key | proved at every call site in the scope, assumed for the outside caller | none; listed in the ST as the key's precondition, as C-V10 reads it for C | — |
| `creusot-std`'s own specifications of `std` (`Vec`, `Option`, …) | assumed | not a row: tool assumption A3 (§5.4), tied to the stamp | — |

One canary per assumed form without its row (§10.1).

Implementation: the C-specific readers stay; the Rust readers live in the
same file behind `project_language()` (`cc-lint.sh:2499`). A separate Rust
linter would split the one home of the formats (`cc-lint.sh:6-11`). The
Rust lexer is one module shared by the linter and the gate.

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
assumptions (§5.4), ATE takes `cargo test` on a copy.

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

- **In the SDK.** `sdkcraft.yaml` step 6 writes `share/awp-creusot.stamp`:
  `arch <x86_64|aarch64>`, `creusot <commit>`, `rust <nightly> rustup
  <version>`, `why3 <version>`, `why3find <version>`, one line per prover of
  that architecture's `share/provers` (no CVC4 on arm64,
  `sdkcraft.yaml:56-57`, `:95-107`), `creusot-std <sha256 of its source
  tree>`, `rustdoc-format <n>`, then the sha256 of those lines. The build
  already checks the Creusot commit and the provers (`:116-122`); the
  nightly, the rustup version and the `creusot-std` digest are written from
  the build's own variables (`:53-55`) and computed by the step.
- **In the project.** `templates/rust/tools/creusot-pins.txt` holds one
  section per architecture, each the lines and the digest of that
  architecture's stamp. It is **generated by the SDK build** (an artefact of
  `sdks/creusot/`, committed in the same change as the SDK revision), not by
  Renovate, which cannot compute a digest; a level-1 test checks that the
  commit, nightly, rustup and prover versions of each section are those of
  `sdkcraft.yaml`.
- **The gate.** `bin/creusot-identity.sh` (Rust layer) prints one line and
  exits 0 only when the installed stamp equals the project's section for
  the host's architecture and each line is confirmed live where the tool can
  answer: `cargo creusot version` gives `cargo-creusot 0.15.0-dev` only
  (`sdkcraft.yaml:118`), so **the commit is attested by the stamp alone**;
  the provers answer their versions; `rustup run <nightly> rustc -V`
  answers:

  ```
  cargo-creusot 0.15.0-dev (f15b985)+nightly-2026-08-03+x86_64+awp-creusot-<12 hex>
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
  rustc sha256sum cut head tr awk dirname patch cat nice ionice timeout`,
  tested against the shims as A11 is.

### 5.2 Pinning

Creusot commit, nightly, rustup and the provers are pinned by the SDK
(`sdkcraft.yaml:43`, `:54-55`) and by the stamp. The crate's own
dependencies are pinned by its `Cargo.lock` inside the baseline, and the
tree's lock is checked against it (§4.3, *The lock*).

### 5.3 Two compilers

Creusot proves the MIR of `nightly-2026-08-03`'s frontend; the crate ships
with whatever `rust-toolchain.toml` or the integrator chooses (sudo-rs: its
`rust-version` 1.85, `design/sudo-rs-test.md:36`). The difference is a
statement of the ST and ALC, and a row of kind `compiler` when a proved row
depends on a construct whose meaning changed between the two (Q7).
`RUST_TOOLCHAIN=1.100.1` of the in-project route is not the verifier's
toolchain and is not in the stamp.

### 5.4 Tool assumptions

What every Rust proof trusts of the tool, written once in the ST and ALC,
tied to the stamp's digest, and not `tcb.tsv` rows (as Frama-C's own
soundness is not one):

- **A1** Creusot gives `proof_assert!`, `snapshot!` and spec attributes no
  effect on the program it analyses (its separation of ghost and program
  code, *known in principle; assumed at `f15b985`*).
- **A2** The attribute macros of `creusot-std` leave the tokens of the item
  they annotate unchanged under `cfg(creusot)` *(assumed; spike check S5
  reads their expansion)*.
- **A3** The specifications `creusot-std` gives of `std` items (its
  `extern_spec!`s and `View` impls) state what those items do, at the
  stamped `creusot-std` digest.
- **A4** Why3 and the provers, as for C.

The compiler-side erasure test of revision 1 (`-Zunpretty=expanded` of the
annotated copy against the pristine crate) is dropped: a stable toolchain
refuses `-Z`, and the pair it compared is not the one that matters (the
shipped crate is the pristine one, which has no `creusot-std`; what must
agree with it is the program Creusot analysed, which A1 and A2 cover).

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
| `templates/rust/tools/bin/creusot-overlay.sh` | Rust | `init`, `build` (materialize `tree/`, the lock), `prove <unit>` (a banked record) |
| `templates/rust/tools/bin/creusot-identity.sh`, `templates/rust/tools/creusot-pins.txt` | Rust | §5.1 |
| `templates/common/tools/bin/rust_tokens.py` (or a section of `cc-lint.sh` the gate imports) | common | the Rust lexer and the erasure grammar, shared by the gate and C-V10/C-V11 |
| `tests/fixtures/cc-rust/` | tests | a toy crate, its outline, a Lean and a Rocq model, an overlay with patches, the canaries of §10.1 |
| `sdks/creusot/` step 6, `sdks/creusot/tests/cases/cc-*` | SDK | the stamp, the pins, the tool-level test of §10.3 |

### 7.3 Changed

- `templates/common/tools/bin/cc-lint.sh`: `PROVER_IDENT["rust"]`, the
  overlay rules of §4.5, C-B2's Rust reading, `tool_identity` advice
  (`:2703-2717`) by language, the two `tcb.tsv` kinds.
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

- `resolve.py:716-717` drops the `cc-rust` refusal for an awp revision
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
- **The first target:** `/awp-test sudo-rs cc --model-language=lean`, with
  `--dir=src/sudoers` (the parser of the policy, the untrusted-input surface
  `design/sudo-rs-test.md:45-50` names; that it holds no FFI and no
  `unsafe` is *(assumed)*, spike check S8), on an x86-64 host (CVC4 is
  absent on arm64, `sdkcraft.yaml:56-57`), if the spike passes on it
  (§11.1). `proofs/sudoers.mlw` of sudo-rs is code-side material: it is
  **not** a source of intent (not on the allow-list) and the model author
  never sees it; step 3 may read it. Then `rocq` on the same scope.

## 9. Risks and open questions

Each with a recommendation; the maintainer decides. The verifier is decided
(§3.2) and is not among them.

| # | Question | Recommendation |
|---|---|---|
| Q1 | `cc-cycle.md`: a copy in each `time-loop` kept equal by a test, or a common `cc-cycle` skill both time-loops read | the copy and the test: no new installation rule (`auto-wp.py:490-491`) |
| Q2 | `unsafe` rows person-only (this note) or loop-writable `stub` | person-only: an EAL7 claim over code whose `unsafe` the loop trusted on its own is the coherent-and-wrong case the rigor rule forbids (`cc-cycle.md:77`); whether `src/sudoers` has any is spike check S8 |
| Q3 | a later complement for the `unsafe` rows on plane `EXEC` (Kani, bounded) | its own design after the first campaign; it never replaces step 3 |
| Q4 | a Lean-side cross-check of the model against an Aeneas translation of the code | not before the first campaign; it would change the barrier's Lean side; it is never the verifier of step 3 |
| Q5 | rename `oracles.wp` to `oracles.proof` | no: the rename touches every C campaign record; document the meaning instead |
| Q6 | one `overlay-ledgers.md` for both languages, or one per enforcement pair | one per pair, the Rust one stating its differences and pointing to the C one for the shared columns; a level-1 test checks the shared headers are equal |
| Q7 | the nightly frontend versus the shipped compiler (§5.3) | state it in ST/ALC; no gate in v1; revisit if Creusot moves to a stable toolchain |
| Q8 | `#[check(terminates)]` required for every `PROVEN` row, rather than the `partial-correctness` row of §4.3 | not in v1: the row keeps the claim honest at no proof cost; revisit after the first campaign's counts |
| Q9 | workspaces with several members in scope | v1: one member; the others are dependencies with `stub` rows |
| Q10 | Creusot's coverage of trait-heavy and string code: many `TOOL-LIMIT` rows | the spike's exit criteria bound it before any PR is built (§11.1); a campaign with no `PROVEN` row fails the acceptance (§10.5) |
| Q11 | arm64 hosts: no CVC4 | the pins have one section per architecture (§5.1); a campaign is judged on its own stamp |
| Q12 | rustdoc JSON's `format_version` moves with the nightly | it is a line of the stamp and the pins; an SDK bump updates both or `rust-functions.sh` fails closed |
| R1 | A1/A2 false at `f15b985` (an annotation macro that changes its item) | spike check S5; a failure stops the design (exit criterion X3) |
| R2 | Creusot at `f15b985` is a development version (`cargo-creusot 0.15.0-dev`, `sdkcraft.yaml:118`) | pin, stamp, and bump only with the tool-level test and a level-3 re-run |
| R3 | phase 1 needs a building crate (rustdoc) | the `rust-context` hold of §4.1, with the build error |
| R4 | the full-path forms make annotations long and error-prone for the agent | `__awp_spec` predicates keep contracts short; the skill gives a template per form; the gate's message names the form expected |

## 10. Tests and acceptance

### 10.1 Level 1 (`make test`)

- `tests/test_auto_wp.py`: `--rust --driver cc` is accepted; the manifest
  holds `language rust`, `driver cc`, `model_language`; `/cc`, the
  scripts, `cc-specs/`, the push guard and `cc-sandbox.sh` are installed,
  and no `creusot-launch`; `--rust --driver cc --model-language rocq` adds
  the Rocq note; the three refusal tests of §2 are inverted. For C, the
  existing `TestCcDriver` (`tests/test_auto_wp.py:1744`) passes unchanged,
  and a new test generates a C `cc` project before and after PR 2 and
  compares the trees: every file byte-equal except `.claude/commands/cc.md`
  (equal outside its *Language* section) and the two moved scripts (equal
  outside their `language` branches).
- `tests/test_templates.py`: T14 for the two new skills; T17 on the Rust
  skeleton `tests/fixtures/cc-rust/` (every overlay rule of §4.5 with one
  failing case each, including the C-V9 `&T` case and the C-V11 contract-less
  callee; C-B2 naming `parse_command`; C-C10 with a Creusot line;
  `tool_identity` advice); `TestCcBaseline` on Rust patches, each trap of
  §4.3 (T1 to T6) with its accepted form and its abuse, a code token
  changed, a second dependency, a pristine lock entry changed, a feature
  unified differently, a `#[variant]` without `check(terminates)`, a
  `#[trusted]` without its row, a forbidden `assume!`, and the part-4
  canaries (no `--no-cache`, edited result lines); `TestCcIdentity` for
  `creusot-identity.sh` with fake shims (stamp missing, stamp other, other
  architecture, prover missing); `rust-functions.sh` on a captured rustdoc
  JSON (inherent and trait methods, `From<A>`/`From<B>` as two keys, a
  duplicate key failing, a nested function and a closure under their
  parent, a derived method excluded, a `cfg`'d-out one, an unknown
  `format_version`); the pins/`sdkcraft.yaml` test of §5.1; the
  `cc-cycle.md` equality test of Q1.
- `tests/test_docs.py`: the documents of §7.3 mention the Rust `cc`.

The canaries run the gate's lexer and grammar, which need no Creusot.

### 10.2 Level 2 (`make test-l2`)

`tests/rust/install-test.sh` gains R2.x for `--driver cc`: the skills count
with the new ones, `/cc` present, `bin/creusot-identity.sh` prints the
identity line in the workshop with the Store SDK, `bin/rust-context.sh
--check` exits 0, `bin/cc-actor.sh sandbox model-author` prints `sandbox:
yes` (TS-3's check) and the Lean and Rocq toolchains answer. The
`creusot-launch` pending skip (`install-test.sh:18-19`) stays.

### 10.3 Tool level, no harness (`sdks/creusot/tests/cases/`)

The credential-free analogue of the C e2e's two mutants
(`tests/e2e/run.sh:179-191`): on the fixture crate, `creusot-overlay.sh
build` and `prove` prove the fixture's K1, K2 and K4 functions and the gate
passes; each of two code mutants (applied to the pristine fixture, the
patches unchanged) makes a proof fail; the overlay lint fails a vacuous
`#[ensures(true)]` on an outline key and a `#[trusted]` without a row; a
cached replay is refused by part 4. It also checks that the stamp is
written and matches `creusot-pins.txt`.

### 10.4 Level 3 and e2e

- `tests/rust/cc-toy-test.sh` (new): `/cc toy` on the fixture crate with
  its adopted model (`--from=enforce`), then the full cleanroom with a
  harness; acceptance: `LOOP-DONE`, the six gates of §4.7 PASS, at least
  one `PROVEN` row per kind K1, K2, K4, and both seeded mutants end
  `VIOLATION` with an `FI-<n>`.
- A Rust twin of `tests/e2e/run.sh` on a public image is not planned: no
  image with Creusot at the pinned commit is known *(assumed)*. §10.3
  carries the credential-free Rust proof route.

### 10.5 Acceptance of the feature

1. Levels 1 and 2 pass on CI; the tool-level test of §10.3 passes; level 3
   toy passes once.
2. `/awp-test sudo-rs cc` (§8) reaches at least phase 4 with the six gates
   evaluated, **at least one `PROVEN` row on `src/sudoers` with its banked
   `--no-cache` record and a contract stronger than `true`**, the intent
   approved by the simulated AO and reported as such, `tool_identity` a
   Creusot line, and no `cc-rust` refusal anywhere in the bench's records.
3. No C campaign record changes meaning: a C project generated before and
   after PR 6 lints the same on the `cc` fixtures.

## 11. Phased plan of PRs

| PR | Content | Behaviour change |
|---|---|---|
| 1 | **Spike, no shipped change** (§11.1): its results written into this note; **exit criteria X1 to X6 decide whether PR 2 starts** | none |
| 2 | Move `cc.md`, `cc-baseline-verify.sh`, `cc-pre-push.sh` to the common layer with the *Language* section; guard the `cc-insert.sh` call by language; still refused for Rust. Tests that change: `tests/test_templates.py` (the paths of the moved files), the new C before/after tree test of §10.1, and every Rust-project test that counts `bin/` (a Rust project now gains the two common scripts) | none for C |
| 3 | SDK stamp and pins per architecture, `bin/creusot-identity.sh`, C-C10's Rust entry, their tests | none (not reachable yet) |
| 4 | `rust-context.sh`, `rust-functions.sh`, the Rust lexer and grammar, `creusot-overlay.sh`, the Rust parts 2 and 4, the canaries, the tool-level test of §10.3 | none (not reachable yet; `rmf` untouched) |
| 5 | `model-creusot-sl`, `model-creusot-monitoring`, the overlay rules of §4.5, C-B2's Rust reading, the two `tcb.tsv` kinds, the Rust `cc-cycle.md`, level 1 and level 2 | none (still refused) |
| 6 | Wording of `cc7-sl`, `toe-profile.md`, `cc-eal7`, docs, the README note; the level-3 toy test; then **lift the refusal in `auto-wp.py`**; `CHANGELOG.md` | `--rust --driver cc` accepted |
| 7 | The first campaign, `sudo-rs cc` on `src/sudoers` (the bench's change of §8 lands with it), watched as Pouch was for C (`cc-on-rust.md:212-214`); its result recorded in `CHANGELOG.md` | none |

PRs 2 and 3 are independent; 4 needs 2; 5 needs 3 and 4; 6 needs 5.

### 11.1 The spike: checks and exit criteria

Run on an x86-64 host with the Creusot SDK at `f15b985`, on sudo-rs
`v0.2.15` (commit `e4cfa9cf…`, `design/sudo-rs-test.md:35`) and on the
fixture crate of §7.2, with a prototype of the lexer and grammar (kept in
the spike's notes, not shipped). Checks:

- **S1** `cargo creusot` on pristine sudo-rs plus the one `Cargo.toml` line
  (and E6 if S2 needs it): does the package translate; the list of
  translation errors, by file and item.
- **S2** whether Creusot needs `extern crate creusot_std;` or crate
  features when no `use creusot_std::…` is present (the repo records a
  refusal without the prelude, `getting-better/20260616-1957-prelude-vec-macro-ambiguous.md:5-7`;
  whether a full path or `extern crate` suffices is *(assumed)*).
- **S3** the full path of each name of E1 to E6 in `creusot-std` at the
  stamp, and that every form proves on the fixture written that way, with
  no `use` in the annotated file.
- **S4** whether `x@` in an attribute needs `View` in scope (then E7).
- **S5** the expansion of each attribute macro under `cfg(creusot)`: the
  annotated item's tokens unchanged (A2).
- **S6** the VCs per construct (overflow, indexing, `unwrap`, `panic!`,
  division) on the fixture.
- **S7** the contract Creusot gives a `#[trusted]` function without one,
  and whether callers of it in a `check(terminates)` function are refused.
- **S8** on `src/sudoers`: the number of functions; how many reach VC
  generation after S1's `#[trusted]`s; the count of `unsafe`, `extern`,
  `vec!`, `str` iterator calls and derives Creusot cannot translate; N1
  (no `__awp`, no `creusot_std`, no `cfg(creusot)` in the package).
- **S9** `no_std` on a small crate (informative; not an exit criterion).
- **S10** rustdoc's `format_version` for the nightly; whether derived
  methods are listed; key uniqueness on sudo-rs.
- **S11** the lock and feature comparison of §4.3 on sudo-rs's tree.

**Exit criteria.** PR 2 starts only when all hold:

- **X1 (translation)** sudo-rs translates with no change to code, every
  S1 error removed by an E1 `trusted`: at most 60 on items outside
  `src/sudoers`, and at most 10% of the functions of `src/sudoers` (each of
  those a `TOOL-LIMIT` row).
- **X2 (reach)** at least 20 functions of `src/sudoers`, and at least 25%
  of them, reach VC generation untrusted; at least 3 are proved with
  `--no-cache` under a contract stronger than `true`, each refuted by one
  code mutant.
- **X3 (soundness of the grammar)** S3 and S5 pass (A2 holds), S2 and S4
  have an answer within E5 to E7, and every canary of T1 to T6 behaves
  (accepted forms pass Creusot and the gate; abuses fail the gate).
- **X4 (lock)** S11 passes: no pristine lock entry and no pristine feature
  set changes.
- **X5 (function list)** S10: keys are unique on sudo-rs and the
  `format_version` is known.
- **X6 (identity)** the stamp's lines can be produced in the SDK build
  (each value available to step 6).

**When a criterion fails.** X3, X4 or X6: the faithfulness or identity
design does not hold; Rust `cc` stays refused, this note is revised, and the
alternative studied is an *extracted scope crate*: the scope's files copied
byte for byte into a crate of their own, with each out-of-scope item it
names declared as a `#[trusted]` stub whose signature is checked against
the pristine rustdoc JSON. X1 or X2 on sudo-rs only: the design stands and
the target changes, first to a narrower `--dir` inside sudo-rs chosen from
S8's reach table, then to another Rust crate the bench declares in
`testing-parameters.json`; the spike is re-run on it. X5: the key format
of §4.2 is revised before PR 4.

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
