# Snapshot: the Lean model of a `cc` campaign on OpenSSL ML-DSA

This directory is a copy of the code-blind Lean 4 model of record of a
campaign that AWP generated with `--driver cc --model-language lean` and
ran as `/time-loop openssl-mldsa 48 --dir=crypto/ml_dsa`. The target is
`crypto/ml_dsa` of OpenSSL at commit `7c7d4fdd966d`.

**The campaign was still running when this snapshot was taken.** The
model is cleanroom step 2: the campaign was in step 3, enforcing it
with Frama-C/WP.

| Item | Value |
|---|---|
| AWP commit that generated the project | `62e130c` |
| Campaign start | 2026-12-27 08:40 UTC |
| Campaign deadline | 2026-12-29 08:40 UTC (48 h budget) |
| Campaign project commit | `42484c6` (2026-12-28 12:43 UTC) |
| Snapshot taken | 2026-12-28 12:51 UTC |

Every file except this one is as the campaign wrote it, byte for byte,
so the hashes in `AUDIT.md` still apply. `README.md` is the model's own
module map and property list; `AUDIT.md` is the model auditor's record
(`barrier: HELD`, `sandbox: yes`, `Auditor: PASS`). Names such as
`outline-counts.txt` or the architecture refer to files of the campaign
project, which are not part of this snapshot.

The Lake project has no dependencies. With `elan` installed:

    lake build

builds it with the toolchain of `lean-toolchain`, with no `sorry`. It
is 1820 lines of Lean, 1587 without the `Cleanroom.lean` prelude.
