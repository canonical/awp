# Linux-kernel onboarding profile (`--linux` / `--full-tu`)

Detail for `SKILL.md` §8b. Consult it when the mission carries `--linux` (forwarded by
`/rmf`/`/ebios`, or given directly) or `--full-tu`.

Spec: repo-root `linux-analysis.md`. When the mission carries **`--linux`** (forwarded by
`/rmf`/`/ebios`, or given directly), the scaffolder uses the **prebuilt modeled-runtime
overlay `linux/linux-acsl/`** instead of deriving a fresh `<target>-acsl/` from scratch.
Implementation is the canonical preset **`linux/linux-acsl/onboard-linux.sh <analysis-dir>
[--full-tu] [--kernel-src DIR]`** — it bakes the registration contract into the analysis dir
(no manual `-cpp-extra-args`):
- toolchain `-std c23 -machdep gcc_x86_64`; overlay includes **FIRST** (`hdr-overlay`,
  `asm-overlay`, `include`) so modeled headers shadow real ones; force-include
  `framac_kernel_shim.h`; apply `frama-c-patches/wp-cbits-bound-lemmas` (idempotent);
- emits `linux-acsl.env` (sourceable flags, incl. `ACSL_FRAMAC`/`ACSL_FRAMAC_TU` verifier
  binaries and the `framac_kernel_tcb.h` include), a `verify.sh` honoring the `*_good.c`/`*_bad.c`
  non-vacuity convention (and, in full-tu, the annotated-unit faithfulness gate + per-unit
  verdicts), and a `setup.log` provenance ledger (overlay / cbits patch / **c23 frontend patch** /
  machdep / std / baseline / **full-tu verifier status** / coqwp-gate result). Verified: a
  capability harness discharges through it with zero manual flags; `linux/linux-acsl/verify.sh`
  stays 17/17.
- **Default = harness mode** (verify drivers that `#include` the modeled runtime — works now).
  **`--full-tu`** additionally engages the kernel-TU parse compat layer and the **patched full-tu
  verifier binary** (the C23 frontend fixes `frama-c-patches/cabs2cil-c23-auto/` built with WP;
  the installed campaign frama-c cannot parse C23 kernel TUs). `onboard-linux.sh` resolves/probes
  it (`--framac-src`/`$FRAMAC_SRC`) and emits `ACSL_FRAMAC_TU`. **Status: reaches WP** — e.g.
  `security/commoncap.c` parses fully and its capability hooks WP-verify on the real TU
  (`linux-acsl/units/commoncap.c` + `verify-commoncap.sh`; `VERIFIED <proved/total>` in
  `verdicts.tsv`). Units that hit a fresh wall MUST still **loud-fail** (`PARSE-BLOCKED <unit>
  <header:line>`), never silently skip. Soundness: the cbits axioms are sound-by-correspondence;
  `coqwp-gate.sh` is the mechanical gate (TIER 1 GREEN in-env, TIER 2 full-chain `coqc` CI-only) —
  `setup.log` records its status.
- **Code-blindness:** this profile configures only the *verification* onboarding; the upstream
  `rmf-sl`/`ebios-sl` risk study stays barriered from source (its W1–W3/R1–R4 disjointness is
  untouched — see those skills).
