# design/rust-cc-spike/

The material of the rust-cc spike (`design/rust-cc.md` §11.1). The results
are in `../rust-cc-spike.md`.

| Path | What |
|---|---|
| `patches/0001-derived-comparison-bounds.patch` | P1 (§5.5), drafted at Creusot `fd4d85b2c`; applies, not compiled yet |
| `patches/0002-creusot-std-osstring-deep-model.patch` | P2 (§5.5), the same |
| `fixture/` | the fixture crate of S1(b)/(c) and the E1–E5 targets |
| `scripts/setup.sh` | provisions Creusot v0.15.0 + P1/P2 and sudo-rs v0.2.15 on x86-64 Ubuntu (in an sl-awp-test Q63 spike slot: the packages come from `spike-packages`, no sudo) |
| `scripts/versions.sh` | the version record, setup.sh's last step |
| `evidence/win-2026-12-31/` | the first runs on `win`: setup, versions, S1 run (1) with its ICE reports, the fixture |
| `scripts/s1.sh` | S1's runs |
| `scripts/s8-grep.sh` | grep pre-counts for S8 (not the record) |
| `evidence/` | raw outputs, one file per check and run |
