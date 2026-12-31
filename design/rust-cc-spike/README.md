# design/rust-cc-spike/

The material of the rust-cc spike (`design/rust-cc.md` §11.1). The results
are in `../rust-cc-spike.md`.

| Path | What |
|---|---|
| `patches/0001-derived-comparison-bounds.patch` | P1 (§5.5) at the pin `d58c6ef13` (revision 11): compiled and used on `win` (`awp.4`); the version at `fd4d85b2c` is in `patches/at-fd4d85b2c/` |
| `patches/0002-creusot-std-osstring-deep-model.patch` | P2 (§5.5), the same |
| `fixture/` | the fixture crate of S1(b)/(c) and the E1–E5 targets |
| `scripts/setup.sh` | provisions Creusot v0.15.0 + P1/P2 and sudo-rs v0.2.15 on x86-64 Ubuntu (in an sl-awp-test Q63 spike slot: the packages come from `spike-packages`, no sudo) |
| `scripts/versions.sh` | the version record, setup.sh's last step |
| `evidence/win-2026-12-31/` | the first runs on `win`: setup, versions, S1 run (1) with its ICE reports, the fixture |
| `scripts/s1.sh` | S1's runs |
| `scripts/s8-grep.sh` | grep pre-counts for S8 (not the record) |
| `options/p3-cfg-param-attrs.patch` | **not adopted**: P3, the backport of upstream `d58c6ef13` (the ICE of S1 run (1)) to the pin, for the person's choice "P3 or a newer pin"; `scripts/p3-try.sh` builds it in a side worktree as evidence only |
| `repro/upstream-cfg_param.rs` | upstream's regression test of `d58c6ef13`, variant E of `s1-repro.sh` |
| `rust-erase/` | the first `awp-rust-erase`: `deep-model <file> <Type>...` (§4.3 *A `DeepModel` for fields*) and `parse <file>...` (S8's syn check), syn 2.0.119; `tests/run.sh` is its golden test on the fixture |
| `checks/` | the sources of S2, S3, S4, S6, S7, S9 |
| `scripts/s1-repro.sh` | the ICE's trigger: variants A to G2 |
| `scripts/s1c.sh` | S1(b)/(c) with the generated `DeepModel`s |
| `scripts/p3-try.sh` | evidence for the P3 option (a second `creusot-rustc`, the SDK unchanged) |
| `scripts/s2.sh` … `s11.sh`, `lib.sh`, `rustdoc-keys.pl` | S2, S3, S4, S6, S7, S9, S10, S11; `rustdoc-keys.pl` builds §4.2's keys from rustdoc JSON |
| `scripts/pin-proof.sh` | the pin move's proof: the fix's parent crashes on the reproducer, the fix does not |
| `scripts/s1-run3.sh` | S1 run (3): `--dir=src/sudoers`, the generated models, the E1ms |
| `scripts/s-os.sh`, `checks/s1c-os.rs` | P2's `as_os_str` specification |
| `scripts/p1-debug.sh`, `options/p1-debug.patch` | a diagnosis build (P1 at `awp.3` did not fire) |
| `scripts/batch1.sh` … `batch5.sh` | one spike job each (the slot runs one at a time); 4 and 5 are the new pin |
| `evidence/win-2026-12-31/` | the old pin: the first session, batch1 to batch3 |
| `evidence/win-2026-12-31-pin-d58c6ef13/` | the new pin: `run1-p1-awp.3/`, then `run2-p1-awp.4/` (the record) |
| `evidence/` | raw outputs, one file per check and run |
