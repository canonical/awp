# The rust-cc spike (PR 1): results

Date: 2026-12-31. This is the results note of the spike of
`design/rust-cc.md` §11.1: each check's answer, the counts, and the
verdict on X1 to X8. The prototype, the fixture, the patches and the raw
evidence are in `design/rust-cc-spike/`.

**State: not run.** Nothing below that needs Creusot has run yet.
The spike needs an x86-64 host, and no allowed host can run it today
(*Blocked* below). This PR holds the local half: the carried patches P1
and P2 drafted against the pin, the fixture crate, the provisioning and S1
scripts, and the checks that need neither Creusot nor x86-64. **No exit
criterion is judged**, and PR 2 does not start.

## Blocked: where the spike runs

The person's decision (2026-12-31) was to run the spike on `win`. Two
things stop it there:

1. **No room.** The last `host-check win` (2026-12-30T20:11:31Z) gave
   `FAIL fit-one-vm no pool`: the Workshop pool of the shared distro
   `awp-runs` has 15.5G free of 40G, and six closed run slots hold
   their workshops in it. Freeing them is `run-delete`, which only the
   person runs, from their own PowerShell.
2. **No allowed way to run a non-`/awp-test` workload.** A `win` slot
   is a Linux user in `awp-runs`. The bench reaches it only through the
   forced commands of `awp-host.ps1` (`vm-exec` runs
   `/home/<user>/awp-run --role …`, never a free command) and the four
   role keys, which `awp-run` restricts to their requests. The only
   interactive shell is the `person` key's, which is the person's. So
   the bench gives no way to install rustup, opam and Creusot in a
   slot and run `cargo creusot` there. Building one by hand (a slot user
   made outside `run-create`, a key added to an `authorized_keys`, a
   wider `vm-exec`) would sidestep the bench's isolation, so it was not
   done.

**The smallest change that unblocks it** (a bench change, `sl-awp-test`;
the person's review):

- **Option 1, a `spike` role** (recommended). Add a fifth restricted
  role to a slot made by `run-create`. It runs one fixed script from
  the bootstrap tar (`design/rust-cc-spike/scripts/setup.sh`, then
  `s1.sh`, …) as the slot's user, in its home, and `vm-exec` names it.
  This keeps the forced-command model: no free shell, one listed program.
- **Option 2, the person runs it.** The person opens the person shell of
  an empty slot and runs `scripts/setup.sh` and the S scripts by hand.
  No code change, but the person runs every step.
- **Option 3, another host.** Any x86-64 Ubuntu machine the person
  chooses, with the same scripts. `git` is busy with `apparmor-cc-3`
  until 2027-01-01. The Mac is arm64, which the spike's x86-64
  requirement rules out.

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
| S1 | not run | `scripts/s1.sh`: run (1) and the fixture. Runs (2) and (3) wait for the annotated tree, the generated `DeepModel`s and E1ms of §4.3, which `awp-rust-erase deep-model` writes (not written yet). |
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

1. The person frees the `win` pool (`run-delete`) and chooses how the
   spike runs (*Blocked* above).
2. On the spike host:
   - run `scripts/setup.sh`;
   - **build Creusot with P1 and P2**: the first real check of P1;
   - run `s1.sh`;
   - then S2 to S13, with a first `awp-rust-erase` (syn 2.0.119)
     written for S5, S8 and S12.
3. Record every answer here and the raw output under
   `design/rust-cc-spike/evidence/`. Then judge X1 to X8, and have a
   Fable check of the verdicts against the evidence, written to
   `design/rust-cc-spike-review.md`.
