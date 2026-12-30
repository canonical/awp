# The `cc` driver on Rust — design specification

**Status: design note, written 2026-12-30 on the branch `design/rust-cc`
(from `origin/main` at `dd3d4fd`). Nothing here is implemented.** A line
number cited here is the one of that commit. A statement marked
*(unverified)* could not be checked in this repository: it is about a tool
awp does not ship the sources of, or about a crate awp does not vendor, and
is a task of the spike of §11, PR 1.

Read with [`cc-on-rust.md`](cc-on-rust.md) (the plan of 2026-12-11, whose
three decisions this note keeps), [`cc-driver-impl.md`](cc-driver-impl.md)
(the C driver), [`proove-with-rocq.md`](proove-with-rocq.md) (the last
language extension of `cc`, whose shape this note follows),
[`intent-approval-gate.md`](intent-approval-gate.md) §6 (the simulated AO)
and `templates/c/commands/cc.md` (the command, called `cc.md` below).

## Summary

- Today `auto-wp.py --rust --driver cc` exits 2 with `--driver cc is only
  available with --c` (`auto-wp.py:305-306`), and the bench refuses the cell
  as `cc-rust` before any VM is made
  (`config/skills/sl-awp-test/scripts/resolve.py:716-717`, outside this
  repository). Yet `sudo-rs` already declares `cc` among its drivers in the
  bench's `config/testing-parameters.json:122-129`.
- **The verifier is Creusot**, the one awp already ships for Rust (the
  `creusot` SDK at `f15b985`, `sdks/creusot/sdkcraft.yaml:1-43`; the
  `creusot`, `creusot-sl` and `creusot-monitoring` skills). Verus, Kani,
  Prusti and Aeneas are weighed in §3 and not taken for version 1.
- **Phases 0, 1 (its gates), 2, 4 and 5 keep their mechanics.** The model
  stays Lean or Rocq, the barrier, the sandbox, the intent approval with its
  simulated AO, the found-issues ledger, `H9.<n>` and the evaluation do not
  read C. What changes is phase 1's function list (rustdoc JSON, not
  ctags), phase 3 (Creusot instead of Frama-C/WP), the baseline's overlay
  check (an erasure check over Rust tokens, not an ACSL strip), and the
  identity gate (`bin/creusot-identity.sh` over a stamp the SDK writes).
- **The overlay is an annotated copy of the real crate**, held as patches
  over the pristine tree exactly as under C (`PREFIX-creusot/patches/`), not
  the transcription workspace of the Rust `time-loop`
  (`templates/rust/skills/time-loop/SKILL.md:63`), whose faithfulness is a
  sub-agent's reading (`:291-295`). A transcription cannot be checked
  mechanically; EAL7's ADV_IMP needs the proved text to be the shipped text.
- **Scope of version 1: safe Rust of one Cargo package**, with every
  `unsafe` block, `extern` function and `asm!` the scope relies on a
  person-only row of `tcb.tsv`. No `async`; `no_std` accepted only when the
  spike shows Creusot builds it.
- **First target: `sudo-rs` `v0.2.15`** (`design/sudo-rs-test.md:35`),
  scoped with `--dir=src/sudoers`.
- Seven PRs (§11). The first is a spike with no change of behaviour; the
  refusal is lifted only in PR 5, when every gate a `cc` run is judged on
  has a Rust reading.

## 1. Goal, scope, non-goals

### 1.1 Goal

A project generated with `auto-wp.py --rust --driver cc [--model-language
lean|rocq]` runs `/time-loop <dir> <hours>` driving `/cc` through the same
five phases as a C project (`cc.md:46-47`), ends in the same end states
(`cc.md:538-544`) with the same hold table (`cc.md:556-570`), and is judged
by the bench on the same gates (barrier, overlay, eval, readiness, baseline,
identity: `config/skills/sl-awp-test/references/drivers.md:24-36`).

### 1.2 Which Rust code

| Code | Version 1 | How |
|---|---|---|
| Safe Rust, one package (`lib` and/or `bin` targets) | **in scope** | Pearlite contracts on the annotated copy, proved by `cargo creusot` |
| A Cargo workspace | the scope is one member (`--dir=<member>/src/...`); the other members are callees outside the scope | as C's out-of-scope callees: a stub with a contract, a `tcb.tsv` row (`cc.md:61-66`) |
| `unsafe` blocks and `unsafe fn` in the scope | **not proved**; each one a proved row relies on is a row of the new person-only kind `unsafe` of `tcb.tsv` (§4.4) | the function that holds it is `#[trusted]` in the overlay, with the contract the row states |
| FFI (`extern "C"` declarations, `libc::*`, PAM in sudo-rs) | callee outside the semantics: an `extern_spec!` or a `#[trusted]` wrapper, a `compiler`-like person-only row (kind `foreign`, §4.4) | the analogue of C-V15 (a call with no semantics has a row, `cc-lint.sh:113-121`) |
| `asm!` | a row of kind `compiler`, as C's `asm` (`overlay-ledgers.md:84`) | C-V14's reading (§4.5) |
| Interior mutability (`Cell`, `RefCell`, atomics), trait objects, closures stored in structs | `TOOL-LIMIT` when Creusot refuses the item, never silently trusted | the catalogue status of `overlay-ledgers.md:32` |
| `async`, threads | out of scope; kind `concurrency` (loop-writable, `overlay-ledgers.md:77`) for what a proved row assumes | as C |
| `no_std` | accepted when `cargo creusot` builds the crate *(unverified: the spike checks it on a small `no_std` crate)*; not part of the acceptance of §10 | — |
| Procedural macros, `build.rs` | their *output* is code of the scope; they are not verified. A `build.rs` that generates source is a `toolchain` row, reserved in version 1 (`overlay-ledgers.md:86`), so such a crate holds until a person decides | `H10.<n>` |
| Code generated by `macro_rules!` | annotated where the expansion has a function the attribute can sit on; otherwise `TOOL-LIMIT` | there is no `cc-insert.sh` for Rust (§4.3) |

### 1.3 Non-goals

- No certificate: the sentence of `cc.md:10-11` is unchanged.
- No second Rust verifier in version 1 (§3), no Creusot fork, no patch set
  like `frama-c-patches/`. A Creusot bug is a `TOOL-LIMIT` with a reproducer
  in `PREFIX-creusot/bugs-to-report/`, as the existing skill already routes
  them (`templates/rust/skills/creusot-monitoring/SKILL.md:20-22`).
- No change to the Rust `rmf` or `fips` campaigns: their overlay stays the
  transcription workspace `XXX-creusot/` of the Rust `time-loop`.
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
  The file names ACSL, Frama-C or WP 314 times.
- **`creusot-launch` does not exist** (no `templates/rust/skills/creusot-launch/`;
  the level-2 check skips it, `tests/rust/install-test.sh:49`). The Rust
  `time-loop` runs it only "if installed" (`templates/rust/skills/time-loop/SKILL.md:128`).
- **The Rust `time-loop` knows `rmf` and `fips` only** (`SKILL.md:47-55`);
  the C one has `references/cc-cycle.md` (477 lines). A language-layer skill
  replaces the common one whole (`auto-wp.py:490-491`), so the cycle cannot
  be shared by merging directories.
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
  Frama-C SDK, by contrast, copies a patch-set stamp to the share directory
  for the gate (`sdks/frama-c-sdk/sdkcraft.yaml:96-97`).
- **Two Rust toolchains are pinned, for different things.** The SDK builds
  with `nightly-2026-08-03` and rustup `1.29.2`
  (`sdks/creusot/sdkcraft.yaml:54-55`); the in-project install route and
  the Rust test container use stable `RUST_TOOLCHAIN=1.100.1` with rustup
  `1.29.4` (`templates/rust/skills/creusot/SKILL.md:44`,
  `tests/rust/provision.sh:25`), which Renovate tracks (`renovate.json:40`).

## 3. The verifier

### 3.1 What plays Frama-C/WP/ACSL's role

| C (today) | Rust (this design) |
|---|---|
| ACSL contracts in comments (`/*@ … */`) | Pearlite contracts in attributes and macros of `creusot-std` (`#[requires]`, `#[ensures]`, `#[invariant]`, `#[variant]`, `#[logic]`, `proof_assert!`, `snapshot!`, `ghost!`) |
| Frama-C 34.0 with `frama-c-patches/`, WP, RTE | `cargo-creusot` / `creusot-rustc` at `f15b985`, on `nightly-2026-08-03` |
| Why3 1.8.2, Alt-Ergo, Z3, CVC4, CVC5 | the same family: Why3 1.8.2, why3find 1.3.0, Alt-Ergo 2.6.4, Z3, CVC4 (x86-64 only), CVC5 (`sdkcraft.yaml:95`, `:116-122`) |
| `-wp-rte`: absence of runtime errors | Creusot's own VCs for arithmetic overflow, out-of-bounds indexing and reachable panics *(the exact list per construct: unverified, checked in the spike on the fixtures of §10.1)* |
| memory model, `\valid`, `assigns` | the ownership types: `&mut` is unique, `&` is shared and immutable; the frame of a `&T` argument is free, that of a `&mut T` is `^x` (the final value) |
| `frama-c-launch` (build context, scope, scaffold, smoke proof) | `creusot-launch` (to write, §7.2) |
| `framac-sl` / `frama-c-monitoring` | `creusot-sl` / `creusot-monitoring` (shipped) |
| `model-acsl-sl` / `model-acsl-monitoring` | `model-creusot-sl` / `model-creusot-monitoring` (to write; the names of `cc-on-rust.md:118-121`) |

### 3.2 The alternatives

| Tool | What it proves | Fit with awp | Verdict |
|---|---|---|---|
| **Creusot** (Why3) | functional correctness of safe Rust, absence of panics and overflow; deductive, unbounded | shipped: SDK, three skills, an MCP (`sdks/creusot/README.md:12-50`), the `sudo-rs` campaign (`examples/rmf/sudo-rs/`); the same prover family as WP; annotations sit on the real code | **taken** |
| Verus (Z3, SMT) | functional correctness, also of some `unsafe` through its own permission model | not shipped; its code is written inside `verus! { … }` with its own syntax and standard library *(unverified for the release a campaign would pin)*, so the pristine crate is not what is proved without a rewrite: the overlay would be a transcription | not in v1 |
| Kani (CBMC) | bounded model checking: panics, overflow, UB in `unsafe`, up to an unwinding bound | not shipped; a bound is not a proof, so a Kani result is not plane `PROOF` but a test of plane `EXEC`; it reaches `unsafe`, which Creusot does not | **open question Q3**: a later complement for the `unsafe` rows, not v1 |
| Prusti (Viper) | functional correctness of safe Rust | not shipped; pinned to an old nightly, little activity upstream *(unverified: no Prusti in the repo to check)* | no |
| Aeneas (Charon) | translates safe Rust to a pure Lean model; proofs in Lean | not shipped; attractive because the `cc` model is in Lean already, but the translation (Charon + Aeneas) is a new trusted base, the code side becomes Lean proofs a model author would write against the code (blurring the code-blind barrier on the Lean side), and there is no Rocq route in v1 of this design | **open question Q4**, a later study |

**Why Creusot.** It is the only one awp ships, tests (levels 2 and 3:
`design/tests.md:653-762`) and has campaign experience with; its contracts
are attributes on the real functions, so the C overlay's shape (patches over
the pristine tree, stripped back to it by a gate) carries over; and its
provers are those whose versions awp already pins and lists in
`docs/provers.md`. The cost: no `unsafe` (§1.2), a nightly frontend (§5.3),
and Creusot's coverage of traits and generics.

## 4. The phases and the gates

The phases are the five of `cc.md:46-47` (the bench and some notes say
"stages"; the numbering here is `cc.md`'s).

### 4.1 Phase 0 — reconcile and preflight

Unchanged steps (`cc.md:96-167`), with three language readings:

1. **Baseline** (`cc.md:98-104`). `bin/cc-baseline-verify.sh` moves to the
   common layer (§7.1). Part 1, *the tree is the baseline*, is
   language-neutral: kind `git` for a clone such as `sudo-rs/`, with its
   submodules; `Cargo.lock` and `rust-toolchain.toml` of `DIR/` are tracked
   files and are pinned by it. Part 2 gets the Rust erasure check of §4.3.
   Part 3 (insertions) does not apply: a Rust overlay has no
   `insertions/` and the script refuses one in a Rust project.
2. **Push guard** (`cc.md:111-114`). `bin/cc-pre-push.sh` moves to the
   common layer unchanged; it reads `DECISIONS.md`, not code.
3. **Preflight checks** (`cc.md:139-144`): the row `bin/framac-identity.sh
   exits 0` reads `the identity script of the language exits 0`, which is
   `bin/creusot-identity.sh` in a Rust project (§5); the hold keeps its name
   `tool-identity:<suffix>` (`cc.md:569`), so the bench's hold reading is
   unchanged. `cc-specs/` is installed for every `cc` project already
   (`auto-wp.py:558-633`).

### 4.2 Phase 1 — English extraction

- **The function list** comes from rustdoc's JSON, as decided in
  `cc-on-rust.md:78-90`: a new `bin/rust-functions.sh` (Rust layer) runs
  `cargo +nightly-2026-08-03 rustdoc --document-private-items --
  -Z unstable-options --output-format json` **on a copy of `DIR/`, with
  `--target-dir` outside the project** (the rule of
  `templates/rust/skills/time-loop/SKILL.md:79-84`: cargo rewrites
  `Cargo.lock`), keeps every function and method with a body under the
  scope, and writes `PREFIX-cc7/repro/functions.txt`, `LC_ALL=C sort -u`.
  The key format is rustdoc's path (`module::Type::method`, `<module::Type
  as module::Trait>::method`). The script pins the `format_version`s it
  reads and fails on another *(the value for the SDK's nightly: unverified,
  read in the spike)*. In phase 1 of the C driver the coordinator runs ctags
  (`cc.md:249-264`); a Rust project runs this script instead, and
  `cc-sandbox.sh` keeps installing Universal Ctags (harmless).
- **Excluded names** (`functions-excluded.txt`, `cc.md:261-264`): `cfg`'d-out
  items do not appear in rustdoc's output for the features used, so the list
  is closer to the build than ctags' is. The features and target of the
  run are those `creusot-launch` pins (§4.3), recorded in the launch file.
- **The outline rules** C-O0 to C-O5 keep their text. Only C-O5's `::`
  count (`cc-lint.sh:962-964`) is meaningless for Rust; it is INFO, so it
  needs no change, and the counts it prints for Rust are documented as
  such.
- **Sources of intent.** The allow-list is by extension
  (`templates/common/skills/cleanroom-sl/references/barrier.md:74-77`,
  `cc-lint.sh:738`): `.rs` files, doc comments included, are never sources,
  and neither is `Cargo.toml` (not on the list, contrary to the remark of
  `cc-on-rust.md:105`). A crate's `README*`, `docs/*.md` and man pages are.
  sudo-rs ships man pages as Markdown under `docs/` *(unverified at
  `v0.2.15`: checked in PR 7 before the campaign)*. A person may add a
  source under `PREFIX-intent/` with a `human:` row, as today.
- **Intent approval** (`cc.md:284-325`): unchanged, including the simulated
  AO: `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated`
  reads the architecture and `DECISIONS.md` only
  (`intent-approval-gate.md:228-257`); its row `human:agent-simulated`
  keeps cap `H2` (`R-INTENT`). The bench's AO acts on a Rust run exactly as
  on a C one.

### 4.3 Phase 3 — enforcement

**Onboarding: `creusot-launch`** (Rust layer, new; `cc-on-rust.md:48-52`).
It writes the build context `PREFIX-creusot/build.tsv` (package, targets,
features, `--no-default-features`, target triple, `overflow-checks` of the
release profile, the rustdoc `format_version`), makes the overlay scaffold,
runs `cargo creusot` on one smoke function of the scope, and prints the
scope map (amenable, `TOOL-LIMIT`, out of plane) that `creusot-monitoring`'s
Phase 0 already produces (`creusot-monitoring/SKILL.md:162-190`). It serves
the `rmf` campaigns too (§2).

**The overlay `PREFIX-creusot/`**, as `PREFIX-acsl/` (`cc.md:80`):

| Path | Content |
|---|---|
| `patches/` | unified diffs against `DIR/`, one per file, that add Creusot annotations, the `creusot-std` dependency line of `Cargo.toml` and `use creusot_std::prelude::*;` lines; nothing else |
| `tree/` (ignored by git) | the materialized annotated copy, rebuilt from `DIR/` plus `patches/` by `bin/creusot-overlay.sh build` |
| `catalogue.tsv`, `tcb.tsv`, `verdicts.tsv` | the schemas of `overlay-ledgers.md:9-10`, `:72-74` and `:102-108`, unchanged; `unit` is the `.rs` file relative to `DIR/` |
| `logs/` | the recipe logs: the `cargo creusot prove` command, the identity line (§5), the digest of the `proof.json` it left |
| `why3find.json` | one per overlay, with the provers of `prover_set` (`auto-wp.py:153-157`) |
| `bugs-to-report/` | as the Rust skills route them |

The name follows `-acsl`'s rule (the language's annotation language) and
matches the globs of `bin/ledger` and `bin/check-delivery` (§2). A Rust
`rmf` overlay is `XXX-creusot/` too; the two never coexist in one project,
since a project has one driver.

**The faithfulness check: erasure, not a reading.** The C gate strips ACSL
comments and compares (`cc-baseline-verify.sh:25-29`). Rust annotations are
attributes and macros, so the Rust part 2 of `cc-baseline-verify.sh`:

1. applies each patch to a scratch copy of the pristine file;
2. lexes the result as Rust tokens (strings, raw strings, char literals,
   nested block comments, lifetimes) and removes, by a **positive list**:
   the outer attributes whose path is a Creusot contract or mode attribute
   (`requires`, `ensures`, `maintains`, `invariant`, `variant`, `trusted`,
   `logic`, `predicate`, `law`, `open`, `opaque`, `check`, `bitwise_proof`,
   bare or under `creusot_std::`), with their balanced argument; the macro
   calls `proof_assert!`, `snapshot!`, `ghost!`, `pearlite!`, `seq!`,
   `extern_spec!` with their balanced argument (and the `;` of a statement
   macro); the whole item for a `#[logic]`/`#[predicate]`/`#[law]` function
   and for an `impl … Invariant for …` block the patch added; `use
   creusot_std::…;`; and comments;
3. compares the token stream with the pristine file's, comments removed.
   Equal, or fail with the first differing token and its line.

`Cargo.toml`: the patch may add exactly one dependency `creusot-std` (with
the SDK's path or version) and nothing else; `Cargo.lock` is never patched
(the overlay build writes its own, outside the tree).

**Three soundness traps the check closes**, each a test of §10.1:

- **`cfg(creusot)`.** An item under `#[cfg(creusot)]`, `#[cfg(not(creusot))]`
  or `cfg_attr(creusot, …)` makes the proved code differ from the built
  code. A patch may not add one (FAIL); one already in the pristine scope
  is printed (`WARN`) and its function gets a `tcb.tsv` row of kind
  `binding`.
- **Ghost code that is not erased.** The positive list removes `ghost!`
  blocks; whether `creusot-std` also erases them in a stock build is
  checked by the second, compiler-side test: the annotated copy built with
  stable `cargo` without Creusot must give the same `-Zunpretty=expanded`
  output as the pristine crate, `creusot_std` paths apart *(that
  `creusot-std`'s macros expand to nothing outside Creusot: unverified; the
  SDK's own smoke runs `cargo test` on an annotated project,
  `sdks/creusot/sdkcraft.yaml:156`, which shows it builds, not that it
  erases)*. If the spike shows it is not reliable, the compiler-side test is
  dropped and the token check alone is the gate, as the ACSL strip is for C.
- **Escape hatches.** `#[trusted]`, `assume!`/`proof_assume`, an
  `extern_spec!` and an `#[ensures(false)]` vanish under erasure, so the
  check cannot see them; the Rust reading of C-V10 (§4.5) requires a
  `tcb.tsv` row for each, as the skill already demands
  (`templates/rust/skills/creusot/SKILL.md:314-330`).

**Skills.** `model-creusot-sl` (one unit) and `model-creusot-monitoring`
(the crate), thin deltas over `creusot-sl` and `creusot-monitoring`, as the
C pair is over `framac-sl` and `frama-c-monitoring`
(`proove-with-rocq.md:976-989`). They carry:

- `references/obligation-kinds.md` for Pearlite, keeping K1 to K6
  (`templates/c/skills/model-acsl-sl/references/obligation-kinds.md:3-10`):
  K1 a `#[logic]` mirror and `#[ensures(result == spec(…))]`; K2 a type
  invariant or a ghost state mirror and its step lemmas (the ghost-fiat trap
  is the same); K3 an `extern_spec!` or a `#[trusted]` stub whose assumed
  clauses are `tcb.tsv` rows; K4 `#[ensures(^x == *x)]` and shared
  references; K5 a build-time fact (features, `overflow-checks`), never a
  runtime object; K6 out of plane.
- `references/model-lean.md` and `references/model-rocq.md`: Pearlite's
  `Int` is unbounded like Lean's `Int`; `x@` is the model view; Rust `/` and
  `%` truncate toward zero (as C, and as `Int.tdiv`/`Int.tmod`, `Z.quot`/
  `Z.rem`, not `Int.div`/`Z.div`); `usize` subtraction panics (in Creusot, a
  VC) where Lean `Nat` truncates at zero.
- **The comment that names the symbol of the model** keeps its form
  `// model: <qualified name>` on the line before each transcribed clause
  (`obligation-kinds.md:20-33`); `phi-canary.py` gets a Rust reader. Gate Φ
  is the same two halves.
- `references/overlay-ledgers.md`: the C file with the Rust kinds of §4.4,
  or a pointer to it plus a Rust section (Q6).

**DONE of phase 3** (`cc.md:505-509`): `bin/cc-lint.sh --overlay
PREFIX-creusot --model PREFIX-formal` exits 0, `bin/cc-baseline-verify.sh
PREFIX` exits 0, `bin/creusot-identity.sh` exits 0, and no open gap
document is addressed to `model-creusot-monitoring`.

**`differs` rows and `H9.<n>`.** Unchanged: the coordinator rules neither
`CODE-DIFFERS` nor `MODEL-INPUT` from a `differs` row
(`barrier.md:1391-1410`, `cc.md:441-448`); the table's wording "on the C"
becomes "on the code". A `CODE-DIFFERS` writes `PREFIX-found-issues.md#FI-<n>`
in the common format (`cc.md:502-505`), checked by C-C23. No agent decides
an `H9.<n>` row; the simulated AO does not either
(`intent-approval-gate.md:259-263`).

### 4.4 `tcb.tsv` kinds for Rust

The ten kinds stay (`overlay-ledgers.md:76-90`). Two are added, both
person-only (an `H10.<n>` proposal a person decides, C-V12):

| Kind | A row says | `reducibility` |
|---|---|---|
| `unsafe` | the contract a proved row assumes of one `unsafe` block or `unsafe fn` of the scope (its path and span), which the overlay marks `#[trusted]` | `HARD` (a later Kani or Verus pass could discharge it: Q3) or `IRREDUCIBLE` |
| `foreign` | what an `extern` function (FFI, `libc`) does, as its `extern_spec!` states it | `IRREDUCIBLE` |

`compiler` keeps `asm!`; `toolchain` (reserved in v1) also covers a
`build.rs` that generates source. Q2 asks whether `unsafe` should rather be
loop-writable.

### 4.5 The overlay rules C-V0 to C-V19 in a Rust project

| Rule | Rust reading |
|---|---|
| C-V0 to C-V7 | unchanged: they read the ledgers, not the code |
| C-V8 | the profile follows the overlay: extended to `PREFIX-creusot` (today `PREFIX-acsl` only, `cc-lint.sh:19`) |
| C-V9, C-V11 | unchanged (the model and the catalogue) |
| C-V10 | the first word of each clause against a positive list of Pearlite forms; every escape hatch of §4.3 cites a `tcb.tsv` row |
| C-V12 | unchanged, with the kinds `unsafe` and `foreign` |
| C-V13 | not applicable (no allocator freshness: ownership); `INFO` |
| C-V14 | an `asm!` in the scope has a `compiler` row |
| C-V15 | an `extern` function called from the scope has an `extern_spec!` and a `foreign` row; no `#[trusted]` without a row |
| C-V16 | the build context: `build.tsv` is what `creusot-launch` computed, every banked log used its features and target |
| C-V17 | `wrapping_*`, `overflowing_*` and a release profile without `overflow-checks` are listed with a disposition |
| C-V18 | the run record: every log of a `PROVEN` or `CONFORMS` row names the identity line, the patch digests and the `proof.json` digest it banked |
| C-V19 | unchanged in form; the clause that restricts a runtime object is read in the annotated source |

Implementation: the C-specific readers stay; the Rust readers live in the
same file behind `project_language()` (`cc-lint.sh:2499`). A separate Rust
linter would split the one home of the formats (`cc-lint.sh:6-11`).

### 4.6 Phases 4 and 5 — the evaluation

As `cc-on-rust.md:154-180` says, with one correction: plane `PROOF` is
already language-neutral (`cc-lint.sh:2492-2494`), so C-C10 needs only the
entry `"rust": (CREUSOT_IDENT, "bin/creusot-identity.sh")` of
`PROVER_IDENT` and its regex. The `toe.json` key `oracles.wp`
(`templates/common/skills/cc7-sl/references/toe-profile.md:54`, `:72`) keeps
its name and means "the proof recipes of step 3" (Q5). The CEM work units
do not change; ADV_ARC.1 lists every `unsafe` block, AVA_VAN.5 adds `unsafe`,
FFI, panics, integer conversions and `Cargo.lock` (`cargo audit` is not in
the SDK: a flaw hypothesis the evaluator checks by reading, *unverified
whether a workshop can install it offline*), ALC names both toolchains
(§5.3), ATE takes `cargo test` on a copy.

### 4.7 The gates the bench judges, in a Rust run

| Gate | C command | Rust command |
|---|---|---|
| `barrier` | `bin/cc-lint.sh --barrier <prefix>` | the same |
| `overlay` | `bin/cc-lint.sh --overlay <prefix>-acsl [--model …]` | `bin/cc-lint.sh --overlay <prefix>-creusot [--model …]` |
| `eval` | `bin/cc-lint.sh <prefix>-cc7` | the same |
| `readiness` | `bin/cc-lint.sh --phase R <prefix>-cc7` | the same |
| `baseline` | `bin/cc-baseline-verify.sh <prefix>` | the same script, Rust part 2 |
| `identity` | `bin/framac-identity.sh` | `bin/creusot-identity.sh` |

A run's end-of-CC gate (`LOOP-DONE` with enforcement DONE and these six
PASS) keeps its definition.

## 5. Identity and the trusted base of the tools

### 5.1 The stamp (the analogue of TS-5)

The Frama-C gate checks an installed stamp against a digest the project
computes from its own files (`framac-identity.sh:9-16`, `:64-73`). Rust gets
the same pair:

- **In the SDK.** `sdkcraft.yaml` step 6 writes `share/awp-creusot.stamp`:
  one line per component, `creusot <commit>`, `rust <nightly> rustup
  <version>`, `why3 <version>`, `why3find <version>`, one line per prover of
  `share/provers`, `creusot-std <sha256 of its source tree>`, then the
  sha256 of those lines. Every value is one the build already checks
  (`sdkcraft.yaml:116-122`). An SDK change and a rebuild, as P2 was for C
  (`cc-on-rust.md:146-149`).
- **In the project.** `templates/rust/tools/creusot-pins.txt` holds the
  same lines for the SDK revision the generator expects; Renovate keeps it
  in step with `sdkcraft.yaml` (a regex manager like `renovate.json:40`).
- **The gate.** `bin/creusot-identity.sh` (Rust layer) prints one line and
  exits 0 only when the installed stamp equals the project's pins and each
  line is confirmed live (`cargo creusot version`, the provers it lists, the
  nightly `rustup run` answers):

  ```
  cargo-creusot 0.15.0-dev (f15b985)+nightly-2026-08-03+awp-creusot-<12 hex>
  ```

  It fails closed with `+UNKNOWN` (no `cargo-creusot`, no stamp) or
  `+DIRTY` (another stamp, a version that does not answer), the suffixes of
  `framac-identity.sh:18-27`, so the hold reads `tool-identity:UNKNOWN` or
  `:DIRTY` as today. It also checks that the overlay's `why3find.json` lists
  exactly the provers of `prover_set`. As for C, the gate attests what the
  install step wrote: a stamp copied by hand passes.
- **In the bench** (outside this repository; for the bench's maintainer):
  TS-5 (`config/skills/sl-awp-test/references/acceptance.md:23`) runs the
  script of the run's language; `drivers.md:68-70` gets a line `tools
  cc-rust: env bash python3 git cargo cargo-creusot rustup sha256sum cut
  head tr awk dirname patch cat nice ionice timeout`, tested against the
  shims as A11 is.

### 5.2 Pinning

Creusot commit, nightly, rustup and the provers are pinned by the SDK
(`sdkcraft.yaml:43`, `:54-55`) and by the stamp. The crate's own
dependencies are pinned by its `Cargo.lock` inside the baseline; the overlay
build runs with `--locked` and `--offline` once `creusot-launch` has
fetched (the SDK seeds its registry, `sdkcraft.yaml:164-178`).

### 5.3 Two compilers

Creusot proves the MIR of `nightly-2026-08-03`'s frontend; the crate ships
with whatever `rust-toolchain.toml` or the integrator chooses (sudo-rs: its
`rust-version` 1.85, `design/sudo-rs-test.md:36`). The difference is a
statement of the ST and ALC, and a row of kind `compiler` when a proved row
depends on a construct whose meaning changed between the two *(whether
`-Zunpretty=expanded` of both toolchains can show such a change: unverified,
Q7)*. `RUST_TOOLCHAIN=1.100.1` of the in-project route is not the
verifier's toolchain and is not in the stamp.

## 6. `auto-wp.py`

| Line | Change |
|---|---|
| `:2-5`, `:42` | docstring and `LANGUAGES` unchanged |
| `:43-49`, `:261` | the comment and `--driver` help: `cc` is no longer "a C driver" |
| `:302-308` | drop the refusal; keep "`--driver cc` without a language sets C" (a Rust `cc` needs `--rust` said) |
| `:394`, `:458-459` | unchanged: `model_language` is recorded for `cc` whatever the language |
| `:513` | unchanged: `/cc` is found once `cc.md` is in the common layer |
| `:666-670` | unchanged: `cc-sandbox.sh` is appended for Rust too |
| `:856` | unchanged |
| `:882-890`, `CC_NOTE` `:173-196` | the README note names `PREFIX-creusot/` and `bin/creusot-identity.sh` in a Rust project (a `{{OVERLAY}}`-like substitution, or a Rust `CC_NOTE`) |
| `:913-920` | the scope sentence: same text |
| `:953-970` | unchanged, once `cc-pre-push.sh` is common |

No new option. `--prover-set no-alt-ergo` applies to the overlay's
`why3find.json` as for the Rust `rmf` campaigns (`auto-wp.py:153-157`).

## 7. Files

### 7.1 Moved to the common layer (no change of behaviour for C)

- `templates/c/commands/cc.md` → `templates/common/commands/cc.md`, with
  a section *Language* that holds what differs: the function-list command
  (`:249-264`), the onboarding skill and the enforcement pair (`:18`,
  `:490-509`), the overlay name (`:80-83`), the identity script (`:142`,
  `:507`, `:569`), `--machdep` and `--no-coq` (C only; refused in a Rust
  project with a message).
- `templates/c/tools/bin/cc-baseline-verify.sh` and `cc-pre-push.sh` →
  `templates/common/tools/bin/`. Part 2 and part 3 of the baseline check
  branch on `language`.
- `templates/c/skills/time-loop/references/cc-cycle.md`: copied to
  `templates/rust/skills/time-loop/references/cc-cycle.md` with the overlay
  and skill names substituted; a level-1 test keeps the two equal outside
  the marked language lines (Q1).

### 7.2 New

| File | Layer | What |
|---|---|---|
| `templates/rust/skills/creusot-launch/SKILL.md` | Rust | the onboarding of §4.3 (for `cc` and `rmf`) |
| `templates/rust/skills/model-creusot-sl/` (`SKILL.md`, `references/obligation-kinds.md`, `model-lean.md`, `model-rocq.md`) | Rust | §4.3 |
| `templates/rust/skills/model-creusot-monitoring/` (`SKILL.md`, `references/overlay-ledgers.md`, `scripts/phi-canary.py`) | Rust | §4.3, §4.4 |
| `templates/rust/tools/bin/rust-functions.sh` | Rust | §4.2 |
| `templates/rust/tools/bin/creusot-overlay.sh` | Rust | `build` (materialize `tree/`), `prove <unit>` (a banked run and its log) |
| `templates/rust/tools/bin/creusot-identity.sh`, `templates/rust/tools/creusot-pins.txt` | Rust | §5.1 |
| `tests/fixtures/cc-rust/` | tests | a toy crate, its outline, a Lean and a Rocq model, an overlay with patches, the canaries of §10.1 |
| `sdks/creusot/` step 6 | SDK | the stamp |

### 7.3 Changed

- `templates/common/tools/bin/cc-lint.sh`: `PROVER_IDENT["rust"]`, the
  overlay rules of §4.5, `tool_identity` advice (`:2703-2717`) by language,
  the two `tcb.tsv` kinds.
- `templates/rust/skills/time-loop/SKILL.md`: a `cc` column in the driver
  table (`:47-55`) that hands the cycle to `references/cc-cycle.md`.
- `templates/common/skills/cc7-sl/`, `cc-eal7/`: wording that names ACSL,
  Frama-C or "the C" (17 lines in `cc7-sl/references/` and
  `cc-eal7/SKILL.md`) says "the contracts", "the verifier", "the code";
  `toe-profile.md:44-49` names both overlays and both identity scripts.
- `templates/common/harness/cc-sandbox.sh`: the comment names rustdoc for
  Rust; packages unchanged.
- `templates/rust/README.md`: the `{{CC_NOTE}}` placeholder.
- `docs/usage.md`, `docs/limitations.md` (the `unsafe`/FFI limits of §1.2,
  the two compilers of §5.3), `docs/glossary.md`, `docs/provers.md`,
  `design/cc-on-rust.md` (status: superseded by this note for §3.4 and §4),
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
- `drivers.md`: a `cc` (Rust) gate table (§4.7), the tool line of §5.1, and
  the `check-delivery`/`memwatch-kills` paths already read `-creusot` for
  Rust (`drivers.md:55-57`); under `cc` the Rust overlay is `<prefix>-creusot`
  where `<prefix>` is the campaign prefix, not the example name.
- **The first target:** `/awp-test sudo-rs cc --model-language=lean`, with
  `--dir=src/sudoers` (the parser of the policy: untrusted input, pure, no
  FFI; `design/sudo-rs-test.md:45-50`), on an x86-64 host (CVC4 is absent
  on arm64, `sdkcraft.yaml:56-57`). `proofs/sudoers.mlw` of sudo-rs is
  code-side material: it is **not** a source of intent (not on the
  allow-list) and the model author never sees it; step 3 may read it.
  Then `rocq` on the same scope.

## 9. Risks and open questions

Each with a recommendation; the maintainer decides.

| # | Question | Recommendation |
|---|---|---|
| Q1 | `cc-cycle.md`: a copy in each `time-loop` kept equal by a test, or a common `cc-cycle` skill both time-loops read | the copy and the test: no new installation rule, and `copy_skills` stays as it is (`auto-wp.py:490-491`) |
| Q2 | `unsafe` rows person-only (this note) or loop-writable `stub` | person-only: an EAL7 claim over code whose `unsafe` the loop trusted on its own is the coherent-and-wrong case the rigor rule forbids (`cc-cycle.md:77`); sudo-rs's `sudoers` has none *(unverified at v0.2.15)*, so the first campaign does not pay for it |
| Q3 | Kani for `unsafe` rows (plane `EXEC`, bounded) | later, as its own design; v1 records `unsafe` as trust |
| Q4 | Aeneas (Rust to Lean) as a second route | a study after the first Rust campaign; it changes the barrier's Lean side |
| Q5 | rename `oracles.wp` to `oracles.proof` | no: the rename touches every C campaign record; document the meaning instead, as `WP` → `PROOF` was done for planes only |
| Q6 | one `overlay-ledgers.md` for both languages, or one per enforcement pair | one per pair, the Rust one stating only its differences and pointing to the C one for the shared columns; a level-1 test checks the shared headers are equal |
| Q7 | the nightly frontend versus the shipped compiler (§5.3) | state it in ST/ALC; no gate in v1; revisit if Creusot moves to a stable toolchain |
| Q8 | the token strip versus the compiler erasure check (§4.3) | the token strip is the gate; the compiler check is added only if the spike shows it is deterministic |
| Q9 | workspaces with several members in scope | v1: one member; the others are callees with rows |
| Q10 | Creusot's coverage of trait-heavy code: many `TOOL-LIMIT` rows could make `LOOP-DONE` empty of proofs | accept: `TOOL-LIMIT` with a reproducer is an honest residual; pick scopes like `src/sudoers` |
| Q11 | arm64 hosts: no CVC4 (`sdkcraft.yaml:56-57`) | the stamp lists the provers of the architecture; a campaign is judged on its own stamp, not on x86's |
| Q12 | rustdoc JSON's `format_version` moves with the nightly | the pin is part of `creusot-pins.txt`; an SDK bump updates both or the script fails closed |
| R1 | `creusot-std` macros not erased in a stock build | caught by the compiler test of the spike; then the token strip alone, and a `binding` row per `ghost!` the proof relies on |
| R2 | Creusot at `f15b985` is a development version (`cargo-creusot 0.15.0-dev`, `sdkcraft.yaml:118`) | pin, stamp, and bump only with a level-3 re-run of the fixtures |
| R3 | phase 1 needs a building crate (rustdoc), so a crate that does not build holds in phase 1, where a C crate would not | `creusot-launch` runs before the function list in a Rust project; its failure is a `PHASE-INCOMPLETE:extract` with the build error |

## 10. Tests and acceptance

### 10.1 Level 1 (`make test`)

- `tests/test_auto_wp.py`: `--rust --driver cc` is accepted; the manifest
  holds `language rust`, `driver cc`, `model_language`; `/cc`, the three
  scripts, `cc-specs/`, the push guard and `cc-sandbox.sh` are installed;
  `--rust --driver cc --model-language rocq` adds the Rocq note; the three
  refusal tests of §2 are inverted; C output unchanged byte for byte (the
  existing `TestCcDriver`, `tests/test_auto_wp.py:1744`).
- `tests/test_templates.py`: T14 for the two new skills and `creusot-launch`;
  T17 on the Rust skeleton `tests/fixtures/cc-rust/` (every overlay rule of
  §4.5, C-C10 with a Creusot line, `tool_identity` advice); `TestCcBaseline`
  on Rust patches with **canaries that must fail**: a patch that changes one
  token of code, adds `#[cfg(creusot)]`, adds a `#[logic]` that shadows a
  real function name, hides code in a raw string the lexer must not
  misread, adds a second dependency to `Cargo.toml`; `TestCcIdentity` for
  `creusot-identity.sh` with fake `cargo-creusot` shims (stamp missing,
  stamp other, prover missing); `rust-functions.sh` on a captured rustdoc
  JSON (inherent and trait methods, a private function, a `cfg`'d-out one,
  an unknown `format_version`); the `cc-cycle.md` equality test of Q1.
- `tests/test_docs.py`: the documents of §7.3 mention the Rust `cc`.

### 10.2 Level 2 (`make test-l2`)

`tests/rust/install-test.sh` gains R2.x for `--driver cc`: the skills count
with the new ones, `/cc` present, `bin/creusot-identity.sh` prints the
identity line in the workshop with the Store SDK, `bin/cc-actor.sh sandbox
model-author` prints `sandbox: yes` (TS-3's check) and the Lean and Rocq
toolchains answer.

### 10.3 Level 3

- `tests/rust/cc-toy-test.sh` (new): `/cc toy` on the fixture crate with
  its adopted model (`--from=enforce`), then the full cleanroom with a
  harness; acceptance: `LOOP-DONE`, the six gates of §4.7 PASS, at least
  one `PROVEN` row per kind K1, K2, K4, and both seeded mutants (as the
  e2e's, `design/tests.md:59-65`) end `VIOLATION` with an `FI-<n>`.
- The SDK test (`sdks/creusot/tests/`) checks the stamp is written and
  matches `creusot-pins.txt`.

### 10.4 e2e

A Rust twin of `tests/e2e/run.sh` is not possible on a public image with
Creusot at the pinned commit *(no such image known: unverified)*; the e2e
stays C. The level-1 erasure canaries and the level-3 toy campaign carry
the Rust side.

### 10.5 Acceptance of the feature

1. Levels 1 and 2 pass on CI; level 3 toy passes once.
2. `/awp-test sudo-rs cc` (§8) reaches at least phase 4 with the six gates
   evaluated, the intent approved by the simulated AO and reported as such,
   `tool_identity` a Creusot line, and no `cc-rust` refusal anywhere in the
   bench's records.
3. No C campaign record changes meaning: a C project generated before and
   after PR 5 lints the same on the `cc` fixtures.

## 11. Phased plan of PRs

| PR | Content | Behaviour change |
|---|---|---|
| 1 | **Spike, no shipped change:** on the SDK, check every *(unverified)* item of this note (Creusot's VCs per construct, `creusot-std` erasure, `no_std`, rustdoc `format_version`, sudo-rs's `docs/` and `unsafe` in `src/sudoers`); record the answers in this file | none |
| 2 | Move `cc.md`, `cc-baseline-verify.sh`, `cc-pre-push.sh` to the common layer with the *Language* section; still refused for Rust | none for C (tests unchanged) |
| 3 | SDK stamp, `creusot-pins.txt`, `bin/creusot-identity.sh`, C-C10's Rust entry, their tests | none (not reachable yet) |
| 4 | `creusot-launch`, `bin/rust-functions.sh`, `creusot-overlay.sh`, the Rust part 2 of the baseline, the canaries | `rmf` Rust campaigns gain `creusot-launch` |
| 5 | `model-creusot-sl`, `model-creusot-monitoring`, the overlay rules of §4.5, the two `tcb.tsv` kinds, the Rust `cc-cycle.md`; **lift the refusal in `auto-wp.py`**; the README note; level 1 and level 2 | `--rust --driver cc` accepted |
| 6 | Wording of `cc7-sl`, `cc-eal7`, docs, `CHANGELOG.md`; the level-3 toy test | documentation |
| 7 | The first campaign, `sudo-rs cc` on `src/sudoers` (the bench's change of §8 lands with it), watched as Pouch was for C (`cc-on-rust.md:212-214`); its result recorded in `CHANGELOG.md` | none |

PRs 2 and 3 are independent and can be reviewed in parallel; 4 needs 2; 5
needs 3 and 4.
