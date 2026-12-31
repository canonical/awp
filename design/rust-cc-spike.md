# The rust-cc spike (PR 1): results

Date: 2026-12-31. This is the results note of the spike of
`design/rust-cc.md` §11.1: each check's answer, the counts, and the
verdict on X1 to X8. The prototype, the fixture, the patches and the raw
evidence are in `design/rust-cc-spike/`.

**State: started (2026-12-31).** The spike now runs on `win`, in a spike
slot of sl-awp-test Q63: a run slot with no campaign, whose one key runs
only the digest-checked scripts of this folder (*Where the spike runs*).
- **Done:** Creusot v0.15.0 is built there with P1 and P2, and S1 has
  run: run (1) and the fixture. Both are failing results, recorded below.
- **Not done:** S2 to S13 have not run. **No exit criterion is judged**,
  and PR 2 does not start.

## Where the spike runs

The run is on `win`, in the spike slot `awp-spike-rust-cc-pr1`: the user
`r261231-spike-rust-cc-pr1` of the shared distro `awp-runs`, an x86-64
WSL2 Ubuntu 26.04 with 12 CPUs. sl-awp-test Q63 (its spec §5.9, hosts.md
B.15) made it:
- **The key:** the slot's one key runs `awp-spike`, which runs only the
  scripts of a tree whose MANIFEST digest it checks. It installs nothing
  else.
- **Packages:** they come from the slot's fixed list (`spike-packages`,
  as root), so `setup.sh` no longer calls `sudo`.
- **Jobs:** `nice 19`, `ionice idle`, 3 build jobs, so the `openssl fips`
  run on the same distro keeps its CPU.
- **The record:** each run's MANIFEST digest is recorded, and the raw
  output is in `design/rust-cc-spike/evidence/win-2026-12-31/`.
  `MANIFEST-of-the-last-run` is the tree of the last S1 run, digest
  `5438430890ef…`.

**The script changes the first runs needed**, all in this folder:
- `setup.sh` checks the packages instead of installing them. A rerun
  starts from the pins (`reset --hard`, `clean`).
- **Five packages were missing.** opam's system dependencies of Creusot's
  `why3-ide` were not in the first list: `autoconf libcairo2-dev
  libexpat1-dev libgtk-3-dev libgtksourceview-3.0-dev`. Without them the
  first `./INSTALL` stopped at the opam switch.
- **A new `versions.sh`.** `cargo creusot --version` is refused by
  v0.15.0 (`unexpected argument '--version'`); the version record is now
  `versions.sh`, best effort per line.
- **`s1.sh`:**
  - it keeps every `rustc-ice-*.txt` a run leaves, with `RUST_BACKTRACE=1`;
  - it makes the fixture copy writable (the installed tree is read-only);
  - it adds one `extern crate creusot_std;` line to the fixture (S1 below).

## Results so far (win, 2026-12-31)

- **Creusot with P1 and P2 builds** (`evidence/win-2026-12-31/setup.log`,
  `versions.txt`).
  - **Pins:** the HEAD is `fd4d85b2c237…`, with the patched files
    `creusot/src/ctx.rs` (P1), `creusot-std/src/std.rs` and the new
    `creusot-std/src/std/ffi.rs` (P2).
  - **Toolchain:** `nightly-2026-08-03`, rustc `1.99.0-nightly
    (11177f223 2026-08-02)`, Why3 `1.8.2+git`, why3find `1.3.0+dev`.
  - **Provers:** Alt-Ergo 2.6.4, Z3 5.3.2, CVC4 1.8 and CVC5 1.4.1, as
    `./INSTALL` installs them.
  - **sudo-rs:** at `e4cfa9cf…`.
  - **What this shows:** P1 and P2 compile. Whether they are *right* is
    S1(b)/(c) and S2 to S7, still to do.
- **S1 run (1): pristine sudo-rs plus the `creusot-std` line. A Creusot
  ICE**, the same on 4 runs (`evidence/win-2026-12-31/s1/1-pristine.log`,
  `1-pristine.rustc-ice-*.txt`).
  - **Where:** `rustc_ast/src/attr/mod.rs:65`, "entered unreachable
    code", in `Attribute::get_normal_item`. It is called from
    `creusot::contracts_items::attributes::is_open_inv_param`, reached
    from `creusot::ctx::gather_params_open_inv` in
    `translation::before_analysis`, which runs before any translation.
  - **Not P1's.** P1 changes `ctx.rs`'s param-env code, not this visitor.
  - **Upstream at the pin:** `is_open_inv_param` skips doc comments and
    calls `get_normal_item` on every other attribute of a parameter.
  - **The likely trigger:** sudo-rs's only attributed parameters, two
    `#[cfg(…)]` attributes on `forbidden_user` in
    `src/system/audit.rs:382-383`. Those lines are **outside**
    `src/sudoers`. **Not yet confirmed**: S1 run (2) with
    `--dir=src/sudoers` and a one-file reproducer will tell.
  - **For the design:** Creusot does not get past the expansion of the
    whole sudo-rs package at the pin. That bears on §5.6 (the pin) and
    on X1: either a carried patch P3 (skip attributes that are not
    `Normal`), or a newer pin.
- **S1(b) on the fixture: 16 errors, as §4.3 predicts**
  (`evidence/win-2026-12-31/s1/fixture.log`).
  - **One source line is needed.** v0.15.0 refuses a crate that does not
    use `creusot_std` ("The `creusot_std` crate is not loaded"), so the
    Cargo.toml line alone is not enough.
  - **The prelude glob does not work.** `use creusot_std::prelude::*`
    makes every std derive ambiguous (E0659 on `Clone`, `PartialEq`,
    …), because the prelude exports derives of the same names. So the
    line is `extern crate creusot_std;`. §4 should say which line the
    generator adds.
  - **The 16 errors:**
    - 15 are E0277 (`<T>: creusot_std::model::DeepModel` is not
      satisfied) on every derived and written comparison of the fixture's
      types: `Span`, `Version`, `Name`, `Q<T>`, `WithOs`, `Level`,
      `Tagged`, `Flag`, `Maybe`, `Proj<T>`;
    - 1 is E0271 (`<str as DeepModel>::DeepModelTy == <Name as
      DeepModel>::DeepModelTy`).
  - **What they mean:** these are the errors the generated `DeepModel`s
    of §4.3 exist to remove. Runs (2) and (3), and S1(c), wait for those
    (`awp-rust-erase deep-model`).

## What was done locally (Mac, no Creusot build)

- **The pin.**
  - `v0.15.0` resolves to `fd4d85b2c237ef93147e99f6a0c04acfc89a6a17`
    (2026-11-10), as §5.6 says.
  - Its `rust-toolchain` is `nightly-2026-08-03`, as §5.6 says.
- **P1** (`patches/0001-derived-comparison-bounds.patch`, sha256
  `f29e0c75…`):
  - It is drafted on `creusot/src/ctx.rs` at the pin. `param_env`
    gains a branch that adds the predicates for a local impl carrying
    `#[automatically_derived]` of `PartialEq`, `PartialOrd` or `Ord`
    (lang items `eq`, `partial_ord`, diagnostic item `Ord`), or for a
    method of one.
  - The predicates are the `additional_predicates` of each trait
    method's extern spec, instantiated with every type parameter at
    `P`.
  - `git apply --check` passes at `fd4d85b2c`.
  - **It has not been compiled.** It calls rustc APIs at
    `nightly-2026-08-03` (`is_automatically_derived`,
    `GenericArgs::for_item`, `mk_param_from_def`, `generics_of(…).own_params`)
    whose exact names are checked only by the build, on the spike host.
  - §5.6 cites the hook at `ctx.rs:572-587`. At the pin `param_env`
    starts at line 572, so the citation holds.
- **P2** (`patches/0002-creusot-std-osstring-deep-model.patch`, sha256
  `5e3d7155…`):
  - It adds `creusot-std/src/std/ffi.rs`, with `DeepModel` for
    `OsStr` and `OsString`. Each has `DeepModelTy = Seq<u8>` and an
    opaque `deep_model`, under `feature = "std"`.
  - `git apply --check` passes, together with P1.
  - **One point is left open:** §5.5 says P2 defines `OsString`'s
    model as the model of `self.as_os_str()`. A logic function cannot
    call `as_os_str`, so the draft makes the two models independent
    and opaque. As drafted, P2 does not state that the cross-type
    `PartialEq<OsStr> for OsString` uses one embedding. Either a
    trusted `ensures` on `as_os_str` is added to P2 and listed in A6,
    or §5.5 is revised. This goes to the reviewer of the patch record.
- **sudo-rs.**
  - `v0.2.15` resolves to `e4cfa9cf7b71e287dd5046633c0f5276072d147d`.
  - Its edition is `2024` and its `rust-version` is `1.85`, as §11.1
    S1 expects.
  - The two derive spans of §11.1 S1 are where the note says:
    `ast.rs:13` (`#[derive(Clone, PartialEq)]` on `enum Qualified<T>`)
    and `tokens.rs:174` (`#[derive(PartialEq)]` on `enum Args`, whose
    variants hold `Box<[OsString]>`). Both are `#[repr(u32)]` with
    explicit discriminants, which S1(c)'s twins must also cover.
- **S8 pre-count** (grep, not the record; `evidence/s8-grep-v0.2.15.txt`):
  - `src/sudoers` has 9 source files outside `test/`, with 3,774 lines.
  - There are 183 lines that start a `fn`, which includes trait
    declarations and in-file test modules.
  - `unsafe` and `extern` appear 0 times.
  - There are 19 `vec!` and 22 `for` loops. `mod.rs` has 13 of the
    loops and `entry.rs` 6.
  - **N1** finds no match over `src/` (no `__awp`, `__creusot`,
    `creusot_std`, `snapshot` or `cfg(creusot)`).
  - The S8 figures of record come from rustdoc JSON and
    `awp-rust-erase` on the spike host.
- **The fixture crate** (`design/rust-cc-spike/fixture/`):
  - It has the S1(b)/(c) shapes:
    - a derived `PartialEq` struct;
    - a written `PartialOrd`;
    - a written `PartialEq<str>`;
    - a local `impl Iterator`;
    - `enum Q<T>`;
    - a struct with an `OsString` field;
    - derived `PartialEq`/`PartialOrd` struct and enum over package
      types;
    - a fieldless enum;
    - an enum with one fieldless variant;
    - a projection field (`T::A`).
  - It also has three small functions for the E1 to E5 forms.
  - `cargo check` passes on stable Rust.
  - The agreement twins and `#![feature(core_intrinsics)]` are added on
    the pinned nightly, not in this file.

## The checks

| Check | State | What exists |
|---|---|---|
| S1 | partly run (win) | Run (1): a Creusot ICE in `is_open_inv_param`, likely on `src/system/audit.rs:382` (outside `src/sudoers`). The fixture without generated `DeepModel`s: 16 errors, 15 of them `DeepModel` bounds. Runs (2) and (3) and S1(c) wait for the annotated tree, the generated `DeepModel`s and E1ms of §4.3, which `awp-rust-erase deep-model` writes (not written yet). |
| S2 to S7 | not run | fixture targets only |
| S8 | pre-count only | grep counts above; the record needs rustdoc JSON and syn |
| S9 | not run | informative |
| S10 | not run | needs rustdoc on the nightly |
| S11 | not run | |
| S12 | not run | |
| S13 | not run | |

## The exit criteria

| Criterion | Verdict |
|---|---|
| X1a | not judged |
| X1b | not judged |
| X2 | not judged |
| X3 | not judged |
| X4 | not judged |
| X5 | not judged |
| X6 | not judged |
| X7 | not judged |
| X8 | not judged |

PR 2 does not start until every criterion is judged as §11.1 says.

## Next

1. **Confirm the trigger of the ICE.** Write a one-file reproducer: a
   function with a `#[cfg(…)]` attribute on a parameter. Then run S1 run
   (2) with `--dir=src/sudoers`. If the trigger is confirmed, draft P3
   (skip the parameter attributes that are not `Normal`) or try a newer
   Creusot pin, and record which.
2. **Write the first `awp-rust-erase deep-model`** (syn 2.0.119). With
   it, run S1 runs (2) and (3), S1(c), and then S2 to S13 in the same
   spike slot: `/awp-test spike install|run|fetch rust-cc-pr1`.
3. **Record and judge.** Record every answer here, and the raw output
   under `design/rust-cc-spike/evidence/`. Then judge X1 to X8, and have
   a Fable check of the verdicts against the evidence, written to
   `design/rust-cc-spike-review.md`.
