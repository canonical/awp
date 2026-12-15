# The `cc` driver on Rust — plan

Status: proposal, 2026-12-11. Nothing here is implemented. The `cc` driver
is specified in [`cc-driver-impl.md`](cc-driver-impl.md) and implemented for
C only.

## 1. Should it?

**Yes, but not as the next step.** The method transfers well, and in one
respect better than to C; the missing piece is the Rust verification loop
the `cc` driver would drive, which does not exist yet (§2).

- **What carries over unchanged.** Phases 1 and 2 of the Three-Step
  Cleanroom Methodology, the code-blind Lean model and everything that
  guards it (the barrier, the sandbox, the screener, the barrier log), and
  most of the CC-EAL7-ready evaluation (`cc-eal7`, `cc7-sl`, the
  denominator, the caps, the reports). None of them reads C: they read an
  outline, documentation, a Lean model and the evaluation's own records.
- **Where Rust is a better target.** Step 3 enforces the Lean model on the
  code. Creusot proves functional properties of safe Rust in a language of
  contracts (Pearlite) that is closer to Lean's than ACSL is to C, and Rust's
  type system already gives what WP spends much of its effort on in C
  (memory safety, absence of aliasing between `&mut` references, no use
  after free). The Lean-to-code translation of a property should be more
  direct, and Gate Φ (the fidelity of the contract to the Lean theorem)
  easier to judge.
- **Where Rust is harder or different.** Creusot does not cover everything
  Rust can express: `unsafe` code, interior mutability, `async`, and parts
  of trait and generic code need trusted specifications or are out of
  reach. The evaluation's view of the implementation changes too (§3.5):
  the vulnerability analysis looks at `unsafe` blocks, panics, integer
  arithmetic, FFI and the crate's dependencies rather than at memory errors
  in the whole code base.
- **Why not now.** The C driver has not finished its first real campaign
  (Pouch, December 2026), and its lessons should be absorbed first. The Rust
  layer has no onboarding loop (`creusot-launch`, §2), and step 3 cannot be
  built without one.

## 2. Where things stand (2026-12-11)

- `auto-wp.py --rust --driver cc` is refused: `--driver cc is only available
  with --c` (cc-driver-impl.md §2, §11.2).
- The Rust layer (`templates/rust/`) has the skills `creusot`, `creusot-sl`
  (per-unit proofs) and `creusot-monitoring` (crate-wide campaigns), the
  shared `sl-*` skills and its own `time-loop`, and one command,
  `/time-loop`. It has no campaign command such as `/cc`, and its `tools/`
  holds only a `.gitignore`.
- **`creusot-launch` does not exist.** It is the Rust counterpart of
  `frama-c-launch` (onboarding: build context, scope map, overlay layout, a
  first smoke proof). `auto-wp.md` §4.3.7 lists it as roadmap step 1, and the
  Rust `time-loop` already refers to it (`templates/rust/skills/time-loop/
  SKILL.md:98`). Every Rust campaign depends on it, not only `cc`.
- The Rust workshop (`templates/rust/workshop/autowp.yaml`) already has the
  `creusot` SDK (Creusot `f15b985`, its Rust nightly, Why3, why3find,
  Alt-Ergo, Z3, CVC4, CVC5), `rocq` and `lean`.
- The common layer already installs the `cc` skills `cleanroom-sl`,
  `cc-eal7` and `cc7-sl` in a Rust project, unused.

## 3. What needs to be done, phase by phase

### 3.1 The generator

- Accept `--driver cc` with `--rust`; record `"driver": "cc"` and the
  language in the manifest, as for C.
- **One `/cc` command for both languages** (decided 2026-12-11), moved from
  `templates/c/commands/cc.md` to the common layer, with a language section
  where C and Rust differ: the function list of phase 1, the build context,
  phase 3 (Frama-C/WP or Creusot) and the tool-identity gate. The phases,
  holds and end states are shared. `/time-loop`'s `cc` cycle
  (`cc-cycle.md`) follows the same pattern.
- The Rust workshop hook gets the `cc` packages (bubblewrap, Universal
  Ctags, poppler-utils), through the same `cc-sandbox.sh` snippet.
- `cc-specs/` installed as for C; the README note for `cc` written for
  Rust's file names.

### 3.2 Phase 1: English extraction

- **The function list comes from `rustdoc`'s JSON output** (decided
  2026-12-11): `cargo +nightly rustdoc -- -Z unstable-options
  --output-format json` describes every item with its full path, `impl`
  blocks and trait impls, and follows the crate's `cfg` and features. The
  nightly toolchain is already in the Creusot SDK. A script
  (`bin/rust-functions.sh`, Rust layer) reads that JSON and writes
  `PREFIX-cc7/repro/functions.txt`: every function and method that has a
  body, private ones included (`--document-private-items`), one qualified
  name per line, `LC_ALL=C sort -u`. Universal Ctags was set aside: in a
  test crate its names were unqualified (`Frame::new` and `Block::new` both
  came out as `new`), a trait's bodiless declaration was listed like a
  definition, and its JSON scope does not tell a trait method implemented
  for a type from an inherent method of that type.
  - **The key format** of `PREFIX-fun.json` for Rust: the path `rustdoc`
    gives, `module::Type::method` for an inherent method and
    `<module::Type as module::Trait>::method` for a trait method, so that
    rule C-O3 compares the outline against exactly the names of the list.
  - **Open points**: the JSON format of `rustdoc` is unstable and versioned
    (`format_version`), so the script pins the versions it reads and fails
    on another; functions generated by macros, and items of other crates of
    a workspace, need a rule; `rustdoc` must be able to build the crate,
    which ties phase 1 to a working build context (`creusot-launch`).
- **The outline format** (`outline-format.md`) is language-neutral except
  for its examples and the code-artefact counts of rule C-O5, which treat
  `::` as a sign of code: in Rust `::` belongs to every qualified name.
- **Sources of intent** (barrier.md, the allow-list): doc comments (`///`,
  `//!`) live in `.rs` files and are therefore source, not documentation;
  the crate's `README`, `docs/` and the `description` of `Cargo.toml` remain.
  Generated `rustdoc` HTML is excluded by the existing rule for generated
  pages. Many crates document their intent mainly in doc comments, so
  `BARRIER-HOLD` (no admissible intent) may be more frequent than in C; a
  person can still approve a source (`PREFIX-intent/`, a `human:` row).

### 3.3 Phase 2: the Lean model

Unchanged. The model author sees only the outline and the intent.

*Note, 2026-12-15.* The model's language is independent of the target
language: the `cc` driver gains `--model-language lean|rocq`
([`proove-with-rocq.md`](proove-with-rocq.md)), and the enforcement skills of
C were renamed `model-acsl-sl` and `model-acsl-monitoring` (its phase 1). The
Rust pair is therefore `model-creusot-sl` and `model-creusot-monitoring`,
and a Rocq model on Rust needs nothing beyond that plan's phase 1 and this
one.

### 3.4 Phase 3: enforcement (the main work)

The C driver enforces the model with `model-acsl-sl` (one unit) and
`model-acsl-monitoring` (the code base), on an ACSL overlay proved by
Frama-C/WP. Rust needs the same pair on Creusot:

- **`model-creusot-sl` and `model-creusot-monitoring`**, built on
  `creusot-sl` and `creusot-monitoring` as the C pair is built on
  `framac-sl` and `frama-c-monitoring`: a Lean theorem becomes Pearlite
  contracts (`#[requires]`, `#[ensures]`, `#[logic]` functions, invariants,
  `#[trusted]` and extern specifications for what Creusot cannot reach), and
  Creusot with its provers discharges them.
- **The obligation kinds** (`obligation-kinds.md`) rewritten for Pearlite,
  and **Gate Φ** (the fidelity of each contract to its Lean theorem) for
  Pearlite text.
- **The overlay**: an annotated copy of the crate next to the pristine one,
  with the pristine tree as the faithfulness baseline. `cc-baseline-verify.sh`
  already handles git trees and submodules; a Cargo workspace and vendored
  dependencies need a look.
- **The ledgers** (`catalogue.tsv`, `tcb.tsv`) and the DONE rule
  (`cc-lint.sh --overlay`) keep their form; their rules that name ACSL, WP
  or Frama-C get a Creusot variant, and the trusted base lists `#[trusted]`
  items and extern specs instead of ACSL stubs.
- **The tool-identity gate**: `framac-identity.sh` checks a patch-set stamp
  in the Frama-C SDK. A `creusot-identity.sh` would check the Creusot
  commit, its nightly toolchain, Why3 and the provers, from a stamp the
  `creusot` SDK writes (an SDK change and a rebuild, as P2 was for C).
- **Prerequisite: `creusot-launch`** (§2), which onboards the crate (build,
  features, scope map, first smoke proof) and which step 3 calls first, as
  the C driver calls `frama-c-launch`.

### 3.5 Phases 4 and 5: the evaluation

Mostly unchanged. To adapt:

- **Planes.** Leaf claims carry a plane tag `MODEL`, `PROOF`, `EXEC` or
  `CONFIG`. The plane `WP` was generalised to `PROOF` on 2026-12-11 (§5): a
  machine proof of the code against its contracts, whatever the tool. A
  Creusot proof therefore uses the plane `PROOF`, and the no-blend rules
  (C-C11) and the report formats keep their text. What remains for Rust is
  rule C-C10, which is keyed on the project's language (`language` of
  `config/auto-wp.json`) and today knows only the Frama-C identity: Rust adds
  the form of the Creusot identity line (§3.4) to it.
- **ADV_IMP.2** (the mapping of the implementation to the design): Rust
  modules, `impl` blocks and traits.
- **ADV_ARC.1** (security architecture): the type system's guarantees
  stated, and every `unsafe` block listed with its justification.
- **AVA_VAN.5** (vulnerability analysis), whose flaw hypotheses change:
  `unsafe` and FFI, panics (`unwrap`, indexing, arithmetic overflow, which
  depends on the build profile), integer conversions, and the dependency
  tree (`Cargo.lock`, `cargo audit`).
- **ALC** (life cycle): the pinned toolchain (`rust-toolchain.toml`),
  `Cargo.lock`, and the build reproducibility of a crate.
- **ATE** (tests): `cargo test` and the crate's own test suites as the
  developer tests.

The evaluator's knowledge in `cc-eal7` and the CEM work units do not
change; the skills' examples and their C wording do.

### 3.6 `/time-loop`

The Rust `time-loop` has a driver table for `rmf` and `fips` only. It needs
a `cc` column and the `cc` cycle the C one has (`references/cc-cycle.md`),
with the Rust phase 3.

### 3.7 Tests

The same structure as for C: the generator with `--rust --driver cc`
(`TestCcDriver`), the new skills (T14), the outline rules on Rust keys
(T17), captured Lean-role sessions in a Rust workshop (the sandbox paths
differ: the Creusot SDK, not Frama-C's), a level-2 install check (`R2.x`),
and one real campaign on a small crate.

## 4. Order of work

1. **`creusot-launch`**, as its own piece of work: every Rust campaign
   needs it, with or without `cc`.
2. **The evaluation on an adopted model** (`/cc --from=evaluate`): the
   generator change and the single `/cc` with its language section (§3.1),
   the plane and wording changes of §3.5, the tests.
   This works for a Rust crate whose Lean model and Creusot proofs were made
   elsewhere, and exercises the evaluation early.
3. **The cleanroom on Rust** (§3.2): `bin/rust-functions.sh` over
   `rustdoc` JSON and the key format, rules C-O3 and C-O5, the intent
   sources. Moving `/cc` to the common layer with its language section
   (§3.1) belongs to step 2, since the evaluation needs it first. Phases 1
   and 2 then run on a Rust crate.
4. **Enforcement** (§3.4): `model-creusot-sl`, `model-creusot-monitoring`,
   the obligation kinds, Gate Φ, the identity gate and its SDK stamp.
5. **A first campaign** on a small crate with a documented security
   property (a parser, a codec, a small protocol state machine), watched,
   as Pouch is for C.

## 5. Decisions to take

- **Now or later.** This plan suggests after the Pouch campaign and after
  `creusot-launch`.
- ~~The function list~~: **decided 2026-12-11, `rustdoc` JSON** (§3.2).
- ~~One `/cc` command or one per language~~: **decided 2026-12-11, one
  `/cc` with a language section** (§3.1).
- ~~`WP` generalised to `PROOF`, or a new `CREUSOT` plane~~: **decided
  2026-12-11: `WP` generalised to `PROOF`** (§3.5), done in the C driver.
- **Scope of version 1**: safe Rust only (every `unsafe` block a trusted
  item and a finding), or also `unsafe` code through extern specifications.
