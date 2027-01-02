# design/rust-cc-spike/

The material of the rust-cc spike (`design/rust-cc.md` §11.1). The results
are in `../rust-cc-spike.md`.

| Path | What |
|---|---|
| `patches/0001-derived-comparison-bounds.patch` | P1 (§5.5) at the pin `d58c6ef13` (revision 11; derived `PartialEq` only since 2027-01-02, `2c993e78…`): compiled and used on `win` (second rebase); `patches/awp.3/` is the first rebase, `patches/at-fd4d85b2c/` the old pin's |
| `patches/0002-creusot-std-osstring-deep-model.patch` | P2 (§5.5) at `d58c6ef13`, with the trusted `as_os_str` specification |
| `fixture/` | the fixture crate of S1(b)/(c) and the E1–E5 targets |
| `scripts/setup.sh` | provisions Creusot at the pin `d58c6ef13` (v0.15.0 before) + P1/P2 and sudo-rs v0.2.15 on x86-64 Ubuntu (in an sl-awp-test Q63 spike slot: the packages come from `spike-packages`, no sudo) |
| `scripts/versions.sh` | the version record, setup.sh's last step |
| `evidence/win-2026-12-31/` | the first runs on `win`: setup, versions, S1 run (1) with its ICE reports, the fixture |
| `scripts/s1.sh` | S1's runs |
| `scripts/s8-grep.sh` | grep pre-counts for S8 (not the record) |
| `options/p3-cfg-param-attrs.patch` | **not adopted**: P3-cfg, the backport of upstream `d58c6ef13` (the ICE of S1 run (1)) to the pin, for the person's choice "P3 or a newer pin"; `scripts/p3-try.sh` builds it in a side worktree as evidence only |
| `repro/upstream-cfg_param.rs` | upstream's regression test of `d58c6ef13`, variant E of `s1-repro.sh` |
| `rust-erase/` | the first `awp-rust-erase`: `deep-model <file> <Type>...` (§4.3 *A `DeepModel` for fields*) and `parse <file>...` (S8's syn check), syn 2.0.119; `tests/run.sh` is its golden test on the fixture |
| `checks/` | the sources of S2, S3, S4, S6, S7, S9 |
| `scripts/s1-repro.sh` | the ICE's trigger: variants A to G2 |
| `scripts/s1c.sh` | S1(b)/(c) with the generated `DeepModel`s |
| `scripts/p3-try.sh` | evidence for the P3-cfg option (a second `creusot-rustc`, the SDK unchanged) |
| `scripts/s2.sh` … `s11.sh`, `lib.sh`, `rustdoc-keys.pl` | S2, S3, S4, S6, S7, S9, S10, S11; `rustdoc-keys.pl` builds §4.2's keys from rustdoc JSON |
| `scripts/pin-proof.sh` | the pin move's proof: the fix's parent crashes on the reproducer, the fix does not |
| `scripts/s1-run3.sh` | S1 run (3): `--dir=src/sudoers`, the generated models, the E1ms |
| `scripts/s-os.sh`, `checks/s1c-os.rs` | P2's `as_os_str` specification |
| `scripts/p1-debug.sh`, `options/p1-debug.patch` | a diagnosis build (P1 at `awp.3` did not fire) |
| `scripts/batch1.sh` … `batch8.sh`, `s1-run1.sh`, `s8-parse.sh`, `s7-e1m.sh`, `p1-nohunk.sh`, `run3-e1.txt` | one spike job each (the slot runs one at a time); 4 to 8 are the new pin; `run3-e1.txt` lists run (3)'s E1s |
| `evidence/win-2026-12-31/` | the old pin: the first session, batch1 to batch3 |
| `evidence/win-2026-12-31-pin-d58c6ef13/` | the new pin: `run1/`, `run2/`, then `run3-review1/` (the round-1 runs) |
| `patches/0003-dyn-fn-opaque.patch` | P3 (§5.5): `dyn Fn` and `dyn FnOnce` as opaque types (decisions of 2026-12-31) |
| `patches/0004-trusted-inherited-contract.patch` | P4 (§5.5): no inherited contract for a `#[trusted]` item that cannot take it (decision (b') of 2026-12-31) |
| `checks/s-dyn-*.rs`, `checks/s-dynonce-*.rs`, `scripts/s-dyn.sh` | P3's tests (positive, negative, contract, loop, use-after-call) |
| `checks/s7-e1m-*.rs`, `checks/s7-untrusted.rs`, `scripts/s7-p4.sh` | P4's tests (and the S7 E1m cases) |
| `patches/0005-str-valtree-constant.patch` | P5 (§5.5): a `&str` constant as a valtree (decision of 2026-12-31) |
| `checks/s-str.rs`, `checks/s-str-bytes.rs`, `checks/s-sudostring.rs`, `scripts/s-str.sh` | P5's tests, and `SudoString`'s model (b) |
| `checks/s7-p4-*.rs` | P4's caller-side and `requires`-keeping tests |
| `checks/s-deref.rs`, `scripts/s-deref.sh` | E9 with the per-impl `deref` contracts |
| `scripts/run3-e1.txt` | the in-scope keys under E1 `trusted` in S1 run (3) |
| `patches/0006-char-switch.patch`, `checks/s-char*.rs`, `scripts/s-char.sh` | P6 (§5.5): `match` on `char`, and its tests |
| `scripts/batch9.sh` … `batch20.sh` | the P3 to P6 builds and runs |
| `upstream/` | drafted upstream issues (the person files them) |
| `evidence/` | raw outputs, one file per check and run |
| `patches/0007-reveal-local-opaque-types.patch`, `patches/0008-iterator-bound-elaboration.patch` | P7 and P8, stage 1 of the opaque-iterator enhancement (`design/creusot-opaque-iterator-spec-6.md` in the bench repo; `rust-cc.md` §5.5) |
| `patches/0014-trusted-const-opaque.patch` | P14: a trusted constant is opaque, with no setter (the person's decision of 2026-12-31) |
| `stage1-s1.2.md` | the written checks of stage 1's criterion S1.2 |
| `checks/s-iter-*.rs`, `scripts/s-iter.sh` | the stage-1 tests (T1-T4, T1b, U3, N1, N2, N6-N11, N14, T4's literal form) |
| `checks/s-const-p14.rs`, `scripts/s-const.sh` | P14's tests (with and without P14) |
| `scripts/u1.sh`, `scripts/side-p1p6.sh`, `scripts/uicmp.py` | U1: upstream's `ui` suite with P1-P6 (a side build) and with stage 1, compared test by test |
| `scripts/run3-e1-stage1.txt`, `scripts/run3-e1-k9.txt` | the stage-1 E1 rows (spec §10.1); the diagnostic run's 9 later rounds, for the labelled diagnostic variant only |
| `scripts/batch21.sh` … `batch23.sh` | the stage-1 builds and runs (`evidence/…/run15-stage1/`, `run16-stage1-u1/`) |
| `scripts/probe.sh`, `scripts/run3-e1-stage1-spec.txt` | the C1 probe (review 1, M1): one S1 run (3) per spec stage-1 row, with that row removed; the spec's frozen eight rows |
| `checks/s-iter-m3-*.rs`, `s-iter-m3b.rs`, `s-iter-reify.rs`, `s-iter-twomod*.rs`, `scripts/u1-p14.sh` | review 1's tests (M3, m3, m7, m9) |
| `scripts/batch24.sh`, `batch25.sh` | review 1's runs (`evidence/…/run17-review1/`, `run18-review1-fixes/`) |
| `scripts/coma-n1.sh`, `checks/s-iter-m3-logic-contract.rs`, `checks/s-iter-ancestor.rs`, `scripts/batch26.sh`, `batch27.sh` | review 2 (N1 evidence, n3, n4; `evidence/…/run19-review2/`) |
| `scripts/batch28.sh`, `evidence/mac-2026-12-31-review2-n3/` | review 3 (p2, p3: the logic tests compared with P1-P6 and the bare pin, `evidence/…/run20-review3/`; the internal error before the guard) |
| `patches/0015-creusot-std-str-iterators.patch` | P15: models of `Chars`, `Split<'_, char>`, `RSplitN<'_, char>` and the specs of `str::chars`, `split`, `rsplitn` in `creusot-std` (`design/creusot-str-iterator-spec-3.md` in the bench repo), with the module's golden `.coma` files, its 14 proof files (`tests/why3find.proofs/*str_iter*`, since impl review 1, m1) and the new `tests/should_fail/bug/603.stderr` golden (n1) |
| `checks/s-str-iter-*.rs`, `checks/s-str-iter-x/`, `scripts/s-str-iter.sh` | P15's tests: L1-L10, T1-T9, N1-N19 with N4's controls, the refusals, X1 and X2 (`x1.rs`, `x2.rs`, `model.rs`: the patch's Pearlite transcribed; `review1-*.rs`, `review2-x1b.rs`: the reviewers' programs, verbatim, for comparison) |
| `scripts/run3-e1-k5.txt`, `scripts/s1-run3.sh p15`, `p15-diag` | S1 run (3) with P15 (C5), and the diagnostic variant with the k9 rows P15 does not remove (C6); `run3-e1-k9.txt` is kept for the earlier runs |
| `scripts/batch29.sh` … `batch39.sh` (and `batch38b.sh`), `checks/s-str-iter-diag.rs` | the P15 builds and runs (`evidence/…/run21-p15-batch29/` to `run31-p15-batch39/`); the diagnostic crate (T5's hints, one goal each) |
| `upstream/creusot-std-str-iterators.md`, `upstream/creusot-extern-spec-bound-fn-value.md` | P15's upstream draft, and the observation that an extern spec's added bounds are not checked through `F::call_once` (spec-3 §4 F7) |
| `patches/0016-trusted-static-opaque.patch` | patch P16: a shared reference to a local `#[trusted]` static is an opaque constant `static_<NAME>`, with no invariant axiom (`design/creusot-logging-spec-4.md` in the bench repo; enhancement E-c, the logging macros' static read) |
| `checks/s-static/`, `checks/s-static-x/`, `scripts/s-static.sh` | patch P16's tests (T, N, R, the recorded ones), K5's check, X1 (the syslog reproducer, `rustc --edition 2024`) and C11 (the constant-invariant gap at the pin, with its twin) |
| `options/c11-upstream-7d781eca0-const-invariant.patch` | **evidence only, not carried**: upstream `7d781eca0`'s three-line fix of the constant's own invariant check, rebased after patch P16, for C11's twin side build (`$WORK/creusot-c11fix`) |
| `scripts/run3-e1-k3.txt`, `scripts/s1-run3.sh p16`, `p16-diag`, `scripts/const-invariants.sh` | S1 run (3) with patch P16 (C4; K2's `statics-read.txt`, K3's `get` lint, K5, Q5's constants list) |
| `scripts/batch40.sh` … `batch45.sh` | the patch P16 builds and runs (`evidence/…/run32-p16-batch40/` to `run37-p16-batch45/`; 44 and 45 apply implementation review 1's minors) |
| `sudo-rs-found-issues.md` | the spike's findings ledger on sudo-rs (awp's found-issues format; FI-1: the syslog writer's panics) |
| `upstream/creusot-trusted-static-opaque.md`, `upstream/sudo-rs-syslog-writer-panic.md` | patch P16's upstream draft (with the byte-array static ICE), and FI-1's sudo-rs draft (neither filed) |
| `scripts/sdk9-env.sh`, `setup-sdk9.sh`, `sdk9-versions.sh`, `sdk9-provers.sh` | the first SDK's tree (`creusot-sdk-plan.md` R2: P1-P7, P14, patch P15, no P8) in an isolated HOME under `$WORK/sdk9`, and the SDK's prover sets (`regen`, `amd64`, `arm64`; Colibri2 absent) |
| `scripts/sdk9-regen.sh`, `sdk9-replay.sh`, `sdk9-labels.sh` | P15's proof files regenerated with Alt-Ergo, Z3 and CVC5; their replay under a set; the labels of each sub-goal |
| `scripts/sdk9-u1.sh`, `sdk9-s-iter.sh`, `sdk9-s-str-iter.sh`, `cc-derive.sh`, `checks/cc-derive-3b.rs`, `cc-derive-3c.rs` | U1 with the pristine `ui` run; s-iter and s-str-iter with the P8-dependent tests in their own crates; the `cc-derive` cases (3) and (5) |
| `scripts/sdk9-a.sh` … `sdk9-a5.sh`, `sdk9-b.sh`, `sdk9-c.sh`, `sdk9-d.sh`, `sdk9/` | the jobs 77 to 94 (`evidence/win-2027-01-01-sdk9/`); `sdk9/` holds the hint variants of `str_iter.rs` (`str_iter-v1.rs` … `-v5.rs`, v5 shipped), the carried one, job 77's regenerated proof files and the new P15 under its sha |
| `checks/cc-derive-1.rs`, `-wrong.rs`, `-ord.rs`, `checks/cc-derive-1v/`, `checks/s7-p4-caller-model.rs`, `scripts/cc-derive-1.sh`, `sdk9-e.sh`, `sdk9-f.sh`, `sdk9-g.sh` | after the tree review: `cc-derive` case (1) at level B (m1), the located ICE of a generic derived `PartialOrd`, s7-p4's caller with its contract (m5), s1c's goals (m7), the fresh-cache replays of patch P15 (m4); jobs 95-98 |
| `checks/cc-derive-1-ordtotal.rs`, `scripts/sdk9-h.sh`, `sdk9/0001-…2c993e7822f2.patch`, `upstream/creusot-derived-partialeq-bounds.md` | P1 narrowed to `PartialEq` (2027-01-02): the generic `Ord` crate, the reruns of jobs 99-100, the patch file under its sha, the upstream draft (not filed) |
| `checks/cc-derive-1-eq.rs`, `scripts/sdk9-i.sh` | after the step 3a review: a generic `#[derive(PartialEq, Eq)]` crate (m4), B2 asserted (m3); job 101 |
