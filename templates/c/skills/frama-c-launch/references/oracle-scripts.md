# Executable oracle setup (the L tooling — built & tested)

Detail for `SKILL.md` §7: the options, outputs and limits of each oracle script. Consult it when
you run an oracle, read its output, or one reports `DEPENDENCY-UNMET` / `ONBOARD-BLOCKED`. The
"§0 install/build-the-toolchain recipe" named below is Phase-order step 0 of `SKILL.md`, detailed in
`toolchain-build.md`.

`frama-c-launch`'s lower bound rests on these scripts (all at repo root, runnable today):
- **`bin/framac-onboard.sh <target-dir> [--build] [--switch NAME] [--sample N] [--cpp "FLAGS"]`** — the
  prober's primary oracle. Checks the toolchain (`-wp-list-provers` provers + the `framac-coq8` switch),
  inits submodules, finds/derives `compile_commands.json` (`--build` attempts `bear -- make` /
  `cmake -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`), and runs the **parse oracle** on a sample of units
  (do they preprocess/parse with no dropped-annotation warnings?). Prints the §1/§2 onboarding-package
  rows with `PASS`/`DEPENDENCY-UNMET`; exit 0 only if toolchain + parse are green. Never fakes a PASS.
  (A `DEPENDENCY-UNMET` on the **Frama-C toolchain itself** — no `frama-c`/switch, WP won't load, provers
  absent — is not a terminal stop: run the §0 install/build-the-toolchain recipe first, then re-gate.)
  **Its `--build` tries only the two intercept/exporter paths above.** Both failing means *this
  script* could not derive the database, never that the target has none: `clang -MJ` records, a
  parsed `make -Bnk` dry run and documented reconstruction are all still open, and so is installing
  whatever tool the build stopped for (`references/build-context.md` §2–§3). Derive the database by
  hand from real build records, drop it where the script expects it, and re-gate — a hand-*derived*
  database built from the compiler's own records is conformant; a hand-*written* flag set is not.
- **`bin/framac-monitor-check.sh --git <file>`** — the real-codebase faithfulness oracle: strip-ACSL ==
  `git show HEAD:<file>` in the file's **owning repo**, resolved per file so a submodule file is
  diffed against the **submodule's** HEAD (the trap a single-repo diff falsely passes). Prints
  `ACCEPT | FABRICATED | NOORIG | MISSING`. (The original `framac/`+`framac-orig/` mirror mode is
  still the default first-arg form, for corpora that use a pristine mirror.)
- **`bin/framac-smoke.sh [--fct …] [--model +cast] [--prover …] [--switch framac-coq8] [--cpp "FLAGS"] FILE`**
  — the feasibility gate: runs one leaf unit through WP (`-wp -wp-rte`) and asserts every goal Valid;
  prints `SMOKE-PASS N/N` (exit 0) | `SMOKE-FAIL N/M` | `SMOKE-ERROR …`. Parse-green ≠ proof-green, so
  the handoff requires this, not merely a unit that parses (no-blend).
- Reused as-is: `bin/framac-queue.sh` (queue from `compile_commands.json`), `bin/framac-squeeze-audit.sh`
  (C1/C3 of the launch cast), `bin/framac-gen-report.sh --lint` (the onboarding report), and the
  `mbedtls-acsl/` layout as the scaffold template.
If an oracle's dependency is genuinely absent (no Bear/CMake → no `compile_commands.json`; no
`framac-coq8`), the scripts report `DEPENDENCY-UNMET` / `ONBOARD-BLOCKED` and the package records it —
never fake a PASS for an unaudited target (`sl-monitoring-sl` honesty rule).
