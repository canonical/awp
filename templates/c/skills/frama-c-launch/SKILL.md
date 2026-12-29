---
name: frama-c-launch
description: >-
  Onboard a heterogeneous C/C++ codebase for Frama-C verification: derive per-unit preprocessing context, validate dependencies and smoke proofs, and hand an evidence-backed onboarding package to frama-c-monitoring. Use before a whole-codebase WP campaign, or when asked to onboard a library/directory for verification, find a target's Frama-C build flags or compile_commands.json, confirm or build the patched Frama-C toolchain, run the Phase-0 scope/attack-surface audit, or scaffold a <target>-acsl/ overlay.
---

# frama-c-launch — a Squeeze Loop that onboards a codebase for `frama-c-monitoring`

A top-level Squeeze Loop that ONBOARDS a heterogeneous C/C++ codebase for Frama-C verification and hands a validated "onboarding package" to the frama-c-monitoring loop (which it sits on top of). Given a mission like "onboard the library xxx in directory yyy for verification", it derives the per-unit preprocessing context (configure/build -> compile_commands.json or a hand-built -cpp-extra-args + feature defines + force-includes + -machdep), confirms the toolchain (frama-c -wp-list-provers + the framac-coq8 opam switch) — installing/building it from source into the switch when absent (§0 recipe: provers via opam + `why3 config detect`, frama-c 34.0 via `bin/fetch-sources.sh` + `dune build @install`, macsl), runs/owns the Phase-0 architectural audit (the WP-amenability scope map + the attack-surface ranking), scaffolds the durable <target>-acsl/ overlay (the setup.sh/verify.sh/patches/harness/sessions layout, with the faithfulness baseline pinned to the right pristine commit), and proves ONE leaf unit end-to-end as a feasibility smoke proof. It is itself a squeeze loop MONITORING the prep work (sl-monitoring-sl): a disjoint onboarding-monitor squeezes the prober's flag-set and the architect's scope map against the SHIPPED build configuration and the real attack surface, catching the coherent-and-wrong an onboarding script cannot — a config that parses but selects the wrong feature set, a scope map that silently drops an attack-surface module, or a faithfulness baseline pinned to the wrong commit/submodule. Use to set up a NEW codebase for the frama-c-monitoring/framac-sl loops, to discover a target's Frama-C build flags, to run the Phase-0 scope/attack-surface audit, to scaffold a <target>-acsl/ overlay, or when onboarding many heterogeneous codebases repeatedly and the build/scope/baseline judgment needs disjoint cross-checking.

`frama-c-launch` is the **launch / onboarding** loop. It sits **on top of**
`frama-c-monitoring` (`../frama-c-monitoring/SKILL.md`): it prepares a heterogeneous
C/C++ target and emits a validated **onboarding package** that `frama-c-monitoring`
consumes at its Phase-0/Gate-A_top, then `frama-c-monitoring` drives `framac-sl`
per unit. It is built with the `sl-builder` methodology and monitored with the
`sl-monitoring-sl` meta-pattern. Run it **unsupervised or interactively**; the
onboarding monitor runs the prep agents as **sub-agents** (the delegation boundary
is the barrier — the monitor sees only returned onboarding artifacts, never a prober's
rationale).

> Drafted with `sl-builder`; monitoring discipline from `sl-monitoring-sl`. Slots the
> mission did not fix are marked `ASSUMPTION:`; run the C1/C2 checks before trusting an
> instance. Downstream loop: `frama-c-monitoring`; base ACSL reference: `frama-c`.

## When to run this loop — repeated / heterogeneous onboarding, NOT a one-off build
The onboarding squeeze is *assurance machinery for the SETUP*, not a build script. Its cost
(≈4 prep roles + the disjoint monitor) is justified **only** when a wrong-but-plausible
onboarding is expensive — and it is, because a bad onboarding **silently corrupts the entire
downstream verification campaign** (you prove the wrong program, or under-cover the attack
surface, or rest every faithfulness check on the wrong baseline). That payoff is real when
(a) you onboard **many heterogeneous codebases repeatedly** (each new build/config maze can be
plausibly-but-wrongly set up — the user's stated case); (b) the target's feature configuration
is non-trivial (`#ifdef`/`configure`/`user_settings.h` mazes, submodules, callback conventions);
and (c) the verification must be trusted without re-auditing the setup by hand. **For a single,
well-understood target with an obvious build, a plain onboarding *script* (`bin/framac-onboard.sh`)
is the right call — skip the squeeze.** Reach for the full loop deliberately.

## 0. Mission & deliverable
- **Mission shape:** `onboard the library <xxx> in directory <yyy> for verification` +
  **guidance** (the upper bound — §1): which **deployment/feature profile** to verify (the
  as-shipped config, a named build profile, or a specific `user_settings.h`), which subsystems
  are in scope, and the verification target the downstream loop will pursue (e.g. RTE-robustness
  on the untrusted-input parsers).
- **Deliverable — the onboarding package** (the handoff contract; template in
  `templates/onboarding-package.md`):
  1. **Preprocess context** — `compile_commands.json` *or* a per-unit `{file, flags}` queue with
     the `-cpp-extra-args` set (`-I`/`-D` + the **feature defines for the chosen profile** +
     force-includes) and the `-machdep`. **This MUST be derived from a real compilation of the
     target for the chosen profile** — an actual `configure`/CMake/`make`/`west build` run that
     emits `compile_commands.json` and the **build-generated headers** (syscall tables, `autoconf.h`,
     devicetree, version, offsets, …). Hand-synthesised flags / hand-written stand-in headers / a
     guessed config are NOT a substitute: a unit whose generated dependencies were never produced is
     *not* onboarded, it is **un-built**, and the loop **fails** rather than recording it BLOCKED and
     falling back to a lifted leaf driver (see the build oracle in §1 and Gate B_launch in §4).
     - **Under `--driver cc`, the prober also writes `PREFIX-acsl/pp-args.tsv`**, in the same step
       that records the flags in the onboarding package, from the compilation database or the
       hand-built flags: header `unit<TAB>args`, one row per unit, `args` a JSON array on one line of
       the parsing options only (`-cpp-extra-args`, `-[no-]cpp-frama-c-compliant`,
       `-[no-]frama-c-stdlib`, `-machdep`, `-enums`, `-[no-]pp-annot`, `-c11`, `-std`), each one
       element `-opt` or `-opt=value`. A path under the source tree is written `${SRC}/…`, a file of
       the project (a machdep, a frame header) `${ROOT}/…`, any other path absolute; never a relative
       path. No `-cpp-command`, no `-json-compilation-database`. A row with `-no-frama-c-stdlib`
       holds `-undef` in its `-cpp-extra-args` and a `-D` for each predefined macro the build relies
       on. A generated force-included header of the build tree (a configuration header) is pinned in
       `PREFIX-acsl/pp-pins.tsv` (`path<TAB>sha256<TAB>why`). `bin/cc-insert.sh` and
       `bin/cc-baseline-verify.sh` refuse any other form (`model-acsl-monitoring/references/overlay-ledgers.md`).
     - **`-machdep` override — the one preprocess value the caller may PIN (`--machdep=<name>` via `/rmf`, `/fips` or `/cc`).**
       When `/rmf`, `/fips` or `/cc` forwards `--machdep=<name>`, pin `-machdep` to it for the campaign (record it in the
       onboarding package and the generated `verify.sh`; do **not** re-derive it from the build). This is
       the sanctioned override for **cross/embedded** targets Frama-C has no exact machdep for: `<name>`
       must be one `frama-c -machdep help` lists, and the ABI-faithful proxies are **`gcc_x86_32` for
       32-bit ARM** (Cortex-M / Zephyr `mps2_an385`: ILP32, 4/4/4 int/long/ptr, little-endian) and
       **`macos_arm` for AArch64** (LP64). Only the width/alignment model is pinned — the `-I`/`-D`/
       force-includes + build-generated headers still come from the real compilation (a pinned machdep is
       **not** a licence to skip the real build). With no flag, derive and pin it from the build as today
       (default `gcc_x86_64`).
     - **Memory-model selection is an onboarding decision (this loop's, NOT `frama-c-monitoring`'s).**
       The default is `Typed`. When the target has **cast/region residue** (pointer-cast loads/stores,
       `*(void**)`/`*(char**)`, CONTAINER_OF, intrusive containers) that times out under `Typed`,
       add an **opt-in `-wp-model bytes` SEPARATE-PASS profile** as an onboarding-package amendment: a
       `verify-bytes.sh` sibling that runs the cast-heavy units under `bytes` on the patched dev build
       (the byte model needs `frama-c-patches/0001` — the unknown-size-array sizeof fix — or it aborts;
       see the `frama-c-internals` skill). `Typed` stays the default `verify.sh`; the model is
       **whole-program**, so this is genuinely *per-unit separate passes*, not a per-function flag.
       `frama-c-monitoring` then RUNS the profile and banks verdicts (tag `bytes`-banked vs `Typed`-banked,
       never double-count); it does not change the model itself. Sound opt-in only — never `+cast`
       (vacuity risk). Evidence this pays off: a byte-model pass banks the recast-pointer derefs +
       some byte-range `\valid` that `Typed` severs, but NOT the nonlinear core — and `bytes` is itself
       *less* complete than `Typed` on a few byte-range `\valid`-at-call-site preconditions, so it is a
       **different slice, not a superset**. Scope it honestly.
     - **The dialect of the build (`design/build-dialect.md`).** The flags of the build also change
       what the C means: the machine model (`-funsigned-char`, `-fshort-enums`, `-fshort-wchar`,
       `-m32`) or a behaviour ISO leaves undefined (`-fwrapv`). Run
       `bin/framac-dialect.sh --db <compile_commands.json> --base <machdep>[ --proxy] PREFIX` in the
       same step as `pp-args.tsv` (it copies the database to `PREFIX-acsl/dialect-db.json`, writes the
       record `PREFIX-acsl/dialect.tsv`, the generated machdeps `PREFIX-acsl/machdep/<digest>.yaml`
       and the `-machdep`, `-enums` and `-std` of each row of `pp-args.tsv`), then, where the build
       exists, `bin/framac-dialect.sh --probe PREFIX`, which runs each unit's own compiler on the
       build's exact command (the recorded words, response files as written, in the entry's
       directory, without its outputs) and asks it for the sizes, alignments, byte order,
       signedness of `char`, size of an enumeration, standard, overflow mode and optimize marks;
       the record and the machdep must equal its answers, and any difference fails the unit
       (`PREFIX-acsl/dialect-probe.tsv`). The flag table is an early reading; the compiler is the
       authority. **The compilation database does not hold the environment:** run the probe in the
       build's environment; it refuses to run when a variable that changes the compiler is set
       (`CCC_OVERRIDE_OPTIONS`, `GCC_EXEC_PREFIX`, `COMPILER_PATH`, `CPATH`, `C_INCLUDE_PATH`, …) and
       when Clang reads a configuration file. Each command runs in a bwrap sandbox, with the file
       system read-only but for a scratch directory, and a write into the build tree fails the probe.
       Under `--driver cc` the probe refuses to run without a working bwrap; under the other drivers
       it runs with a WARN and compares the entry's directory (recursively) and the directories the
       command names before and after each command. The probe runs without network: a compiler that
       needs it (a licence server, a remote wrapper) gets a probe error. A database that names the compiler without its path (`gcc`) needs
       `--compiler gcc=/abs/path`, recorded in the probe row, at `--probe --check` too: the check
       never takes the path from the committed row. The table of
       flags is `references/dialect-flags.tsv`, its reasons `references/dialect-flags.md`. Record in
       the onboarding package the *Dialect* item: the `dialect-db:` line (path and sha256 of the
       original database), the base and whether it is a proxy, the probe result, each scope
       sentence the script prints, and the carved-out units. A flag of class `unknown` blocks its
       unit under `--driver cc` (rule C-V16) until the table has a row for it (a change to auto-wp)
       or the unit is carved out; under `/rmf`, `/fips` and `/ebios` it is a WARN whose scope sentence
       goes into the package. **A pinned proxy** (`--machdep=gcc_x86_32` for 32-bit ARM, …): the
       probe compares it with the real compiler, and the person who pins it is offered Frama-C's
       `share/machdeps/make_machdep/make_machdep.py` run with the target's compiler, which writes an
       exact machdep; the person decides, and the package records the decision.
     - **`verify.sh` stays in ISO mode** (`-warn-signed-overflow`, the default) for every function in
       version 1. A function whose proof needs the build's wrapping stays `OPEN`, with its overflow
       guards listed by `bin/framac-dialect.sh --wraps`; wrap mode waits for a person's acceptance
       (`design/build-dialect.md` Q1). When it is allowed, a wrap run is its own log
       `<L>.wrap.<f>.log` with `-wp-fct=<f>`, `-no-warn-signed-overflow` and `-rte-signed-div-guard`
       (patch 0018), never `-no-warn-left-shift-negative`.
  2. **Toolchain confirmation** — `frama-c -wp-list-provers` output + the `framac-coq8` switch present
     (Coq needed for the recurring bitmask/induction residue).
     - **In a workshop with the `frama-c-sdk` SDK (`FRAMA_C_SDK_SWITCH` is set): the SDK IS the
       conformant toolchain — do NOT build.** It is Frama-C 34.0 built from the release archive with
       every `frama-c-patches/` patch applied by `bin/fetch-sources.sh` itself, in a read-only
       `framac-coq8` switch under `/opt/frama-c-sdk` (no opam root of the user's: never run
       `opam switch`/`opam env`; the wrappers `frama-c`, `why3`, `alt-ergo`, `z3` are on `PATH` and
       `frama-c-sdk-exec <cmd>` runs any other command of the switch). Confirm it with the SDK's own
       health checks and record the result as the TOOLCHAIN provenance (`FRAMA_C_SDK_SWITCH`,
       `FRAMA_C_SDK_SRC`, `FRAMA_C_SDK_MACSL`, `frama-c -version`):
       ```sh
       frama-c -version | grep -q '^34\.0'
       frama-c -wp-list-provers 2>&1 | grep -qi alt-ergo && frama-c -wp-list-provers 2>&1 | grep -qi z3 \
         && frama-c -wp-list-provers 2>&1 | grep -qi coq
       grep -q land_le_l "$(frama-c -print-share-path)/wp/why3/frama_c_wp/cbits.mlw"   # patch-liveness
       grep -q land_lor_partition_u64 "$(frama-c -print-share-path)/wp/why3/frama_c_wp/cbits.mlw"  # not an older patch
       frama-c -no-autoload-plugins -load-module "$FRAMA_C_SDK_MACSL" -macsl-list-contexts  # Plane H
       ```
       All four pass → toolchain confirmed, skip the rest of this item. `$FRAMA_C_SDK_SRC` is the
       patched source tree (`bin/fetch-sources.sh` links `framac-src` to it) for the skills that read
       Frama-C's source. The build recipe below is for a plain container without the SDK.
     - **MANDATORY — a GIT/SOURCE Frama-C checkout MUST exist and EVERY patch in `frama-c-patches/`
       MUST be applied to it; a plain `opam install frama-c` build is NOT a conformant toolchain.**
       The stock opam binary is missing the local WP/frontend fixes this project depends on
       (`0001-membytes` unknown-size-array sizeof — else `-wp-model bytes` *aborts* on extern/flexible
       arrays; `wp-cbits-bound-lemmas` — the bitwise bound/nilpotence axioms without which `land`/`lor`/
       `lnot` goals reliably fail SMT; `cabs2cil-c23-auto` — the C23 frontend fixes). Running the
       campaign on the unpatched binary means those patches are **inert** and every "class-A bitwise
       ceiling" / "bytes-model abort" verdict is really a *self-inflicted, un-enriched-toolchain*
       artifact (the `frama-c-patches/README.md` + each subdir README are the source of truth). Setup:
       ```sh
       # 1+2. the Frama-C 34.0 release archive (sha256 checked; opam has no frama-c.34.0 yet)
       #      with ALL of frama-c-patches/ applied, plus macsl/ with its 34.0 patch:
       bin/fetch-sources.sh                                 # keeps an existing ./framac-src as it is
       # 3. the dependencies from the tree's own opam file, then REBUILD
       #    (WP is a dynamic plugin — dune build @install is REQUIRED to relink it):
       cd framac-src && eval $(opam env --switch=framac-coq8 --set-switch)
       opam install -y --deps-only ./ && dune build @install
       ```
       **VERIFY the patches are LIVE, not just present** (the exact trap): `grep -q land_le_l`
       and `grep -q land_lor_partition_u64` on `framac-src/plugins/wp/share/why3/frama_c_wp/cbits.mlw` and confirm the `MemBytes.ml`/
       `cabs2cil.ml` hunks are in the tree; a directly-installed dev binary that crashes
       (`Failure("hd")`) means run it via `dune exec --root framac-src -- frama-c …` instead.
     - **The generated `verify.sh` (and every bare `frama-c` invocation) MUST resolve to the PATCHED
       build, or the toolchain confirmation is vacuous.** Put a PATH shim ahead of the opam binary — a
       `frama-c` wrapper that `exec dune exec --root <framac-src> -- frama-c "$@"` (or point at the
       rebuilt `$PREFIX/bin/frama-c`) — and record which binary is live in the onboarding package's
       TOOLCHAIN provenance.
     - **The generated `verify.sh` MUST run under the machine-wide resource guard (time-loop R6).**
       Its frama-c line is `exec <repo>/bin/heavy frama-c … "$@" -wp-par 2`: through `bin/heavy`
       (slot pool shared by all agents, per-process memory cap, `oom_score_adj=1000`, process-group
       cleanup, recursion guard), with `-wp-par 2` AFTER `"$@"` so a caller cannot raise it, and with
       `-kernel-warn-key=typing:implicit-function-declaration=error` (an undeclared builtin otherwise gets
       an invented `int` prototype and WP proves false facts about its result) and `-no-asm-contracts`
       (Frama-C otherwise writes an `assigns` for every `asm` statement and WP assumes it), both AFTER
       `"$@"` too, each one element, and no `-then*` word anywhere: rules C-V14 and C-V15 of
       `bin/cc-lint.sh --overlay` read them in every `frama-c-run:` record of a banked log (the record of
       `model-acsl-monitoring/references/overlay-ledgers.md`, *The run record*). The patched-frama-c
       wrapper ends in `exec <repo>/bin/heavy "<built binary>" "$@"` — it execs the BUILT BINARY by
       absolute path, never its own name or a PATH lookup that can resolve back to itself; a wrapper
       that calls itself is a fork bomb (the 2026-11-15 OOM crash). Any parse sweep uses
       `xargs -P2` and calls frama-c through `bin/heavy`. Never default `-wp-par` to `nproc`.
       On every **class-A retry** (the ceiling is soft/extensible), re-confirm the
       patched build is the one running — a bitwise/bytes residue re-tested on the stock binary has not
       actually been retried against the enriched toolchain.
     - **Install order is load-bearing: Coq *before* Why3** — the `why3` opam package builds its Coq realizations (the
       `$(why3 --print-libdir)/coq/*.vo` that `-wp-prover coq` inlines) only when Coq is already in
       the switch; verify `BuiltIn.vo` exists there. If a campaign treats coq greens as load-bearing,
       the realization library `coqwp` is the TCB and should be vendored + hardened + CI-gated (the
       `frama-c` skill's `references/coqwp-trust-root.md`; the GitHub-Actions gate runs `coqwp/check.sh`
       and reproduces this Coq-before-Why3 order).
  3. **Scope map + attack-surface ranking** — WP-amenable units vs BLOCKED (asm/syscall/crypto/
     concurrency/float), ranked by input exposure (Phase 0).
  4. **The `<target>-acsl/` overlay scaffold** — `setup.sh`/`verify.sh`/`patches/`/`harness/`/
     `sessions/`/`README.md`/`verdicts.tsv` (mbedtls-acsl layout), with the **faithfulness
     baseline** pinned to the correct pristine commit(s) (clone HEAD, and *each submodule's* HEAD).
  5. **A feasibility smoke proof** — one leaf unit carried to WP all-`Valid` end-to-end, proving
     the Frama-C→WP→(SMT|Coq) pipeline composes on *this* target.
- **Dominant coherent-and-wrong to guard** (the reason this is a squeeze, not a script):
  - **Wrong-but-parsing config.** Flags chosen so WP *parses*, but selecting a different feature
    set than the target ships/deploys → the downstream loop proves dead or wrong code paths. The
    build oracle says "parses" (green) while it is the wrong program.
  - **Silent attack-surface miss.** The scope map omits a parser/boundary module → the whole
    campaign under-covers while *looking* complete.
  - **Wrong faithfulness baseline.** The pristine baseline is pinned to a dirty/patched/wrong
    commit — or, classically, to the **parent repo when the file lives in a submodule** — so every
    downstream `strip-ACSL == git HEAD` check is vacuous.
  - **Endogenous scope.** The scope map's *functional* claims read off the code are
    self-consistency, not conformance (flagged, per `sl-monitoring-sl`).
  - **Smoke-proof skipped.** Onboarding declared ready without proving the pipeline composes →
    `frama-c-monitoring` fails on unit 1.

## 1. Bounds
- **Upper bound `U` (soft, normative):** the onboarding must be **faithful to the shipped/named
  build profile** and **complete over the attack surface**. The citable authority is the target's
  own build documentation + `configure` defaults / the deployment profile the mission names + the
  mission guidance (which subsystems, which config). The strongest claim a prep output may make is
  "a reading the build docs + guidance do not refute." A `framac-gold/` or an external requirement,
  if present, is a second concrete upper bound on scope completeness.
  - **Exogenous risk bound for the ranking (when present).** The architect's attack-surface
    *ranking* is otherwise read off the code (endogenous — self-consistency, not conformance). When
    an **EBIOS RM** study (`ebios-sl`, `templates/ebios-crosswalk.md`), a **NIST RMF** assessment
    (`rmf-sl`, `templates/rmf-crosswalk.md`) or a **FIPS 140-3** requirement study (`fips-sl`,
    `templates/fips-crosswalk.md`) exists — or, under `driver: cc`, the code-blind model
    `PREFIX-formal/` — it is the **exogenous** upper bound on *what to verify first*. Each is sound
    only if authored **without reading the implementation**; otherwise it is endogenous in disguise —
    flag and discount. The full rules (ranking keys, crosswalks, feedback halves, exogeneity
    conditions, the `cc` out-of-tree build) are in `references/exogenous-bounds.md`.
- **Lower bound `L` (executable, ground truth):** the onboarding **oracles**, which no prep actor
  can argue with:
  0. **Build oracle (precedes all others)** — the target **actually compiled** for the chosen
     profile: the build ran (`configure`/CMake/`make`/`west build`) and produced
     `compile_commands.json` + the build-generated headers the units `#include`. The check is
     physical: the generated artifacts exist on disk and the in-scope units appear as real TU
     entries. **If no build was done, the onboarding FAILS here** — it does not proceed to the parse
     oracle on synthesised flags, and it does not record the un-built units as BLOCKED. ("BLOCKED" is
     for units WP cannot reason about — asm/crypto/float — *after* they build; it is never a synonym
     for "I could not build it.") The final ELF need not link (a board-specific link error downstream
     of header generation does not fail this oracle — the generated headers + `compile_commands.json`
     are what onboarding consumes), but the **compile** of the in-scope TUs must have succeeded.
  1. **Parse oracle** — `frama-c [flags] file.c` preprocesses + parses with **no dropped-annotation
     warnings** (`unbound logic function` / "ignoring" reads as benign but means a stripped type
     chain → fix the force-includes), on a representative unit and ideally the whole queue.
  2. **Toolchain oracle** — `frama-c -wp-list-provers` lists the provers; the `framac-coq8` switch exists
     (in a workshop: the `frama-c-sdk` SDK's, confirmed as in §0 item 2, not an opam root of the user's).
  3. **Faithfulness round-trip** — strip-ACSL == `git HEAD` on the (in-place) clone, **per repo
     and per submodule**; `setup.sh` applies *and reverses* cleanly (`git apply --reverse --check`).
  4. **Smoke proof** — ≥1 leaf unit reaches WP all-`Valid` (the feasibility gate).
  5. **TU-correspondence** — each `compile_commands.json` entry maps to a real translation unit.

## 2. Actors and their disjoint `(U,L)` pairs
The canonical `sl-builder` cast, instantiated for **onboarding** (the implementer is a *prober*:
it derives setup, it does not write proofs). The downstream proving cast lives in `framac-sl`.

| Actor | Builds | U (above) | L (below) | Forbidden move | Must NOT see |
|---|---|---|---|---|---|
| **Launch coordinator** | the onboarding plan; Gate approvals; the handoff of the onboarding package to `frama-c-monitoring`; gap-doc adjudication | the mission + build docs + the named profile | the aggregated onboarding oracles (parse/toolchain/faithfulness/smoke) | edit source/ACSL; declare onboarding done on a prober's say-so; pick a profile not in the guidance | a prober's rationale |
| **Build/toolchain prober** (configurator) | the preprocess context (`compile_commands.json` / per-unit flags + feature defines + force-includes + `-machdep`); the toolchain confirmation | the target's **documented build for the chosen profile** (configure defaults, README, `user_settings.h`) | the **parse oracle** + `-wp-list-provers` (does it actually preprocess/parse + are the provers present) | pick flags that merely make it parse regardless of whether they match the shipped profile; declare a unit BLOCKED to dodge a flag problem | the proof annotations (n/a yet); the architect's ranking rationale |
| **Architect / auditor** (Phase 0) | the **scope map** (WP-amenable vs BLOCKED, with reasons) + the **attack-surface ranking** | the mission + the system's *documented* intent + **an EBIOS RM study if present (the exogenous risk bound)** | the actual source (read-only) | edit the target; verify anything; assert a claim it did not read out of the code; rank by raw input-exposure when an EBIOS risk level is available (use risk = severity × likelihood instead) | — |
| **Scaffolder** | the `<target>-acsl/` overlay (`setup.sh`/`verify.sh` skeleton/`patches/`/`harness/`/`README`/`verdicts.tsv`); the **faithfulness baseline pin** | the mbedtls-acsl layout (the durable-overlay convention) | the **faithfulness round-trip** (setup applies+reverses; strip-ACSL==HEAD per repo+submodule) | pin the baseline to a dirty/patched commit; track the vendored clone itself; alter the source | — |
| **Onboarding monitor** (`sl-monitoring-sl`) | per-onboarding verdicts on the prober's flag-set, the architect's scope map, and the baseline pin — **PASS / CARVE-OUT / REJECT** | `U` (shipped profile + attack-surface gold + guidance) | `L` (the parse/faithfulness/smoke oracles), as a differential comparator | edit the prober's/architect's work; read a prep agent's rationale; accept an onboarding it has not gated; fake a PASS for an un-runnable oracle | the prep agents' private notes |
| **Probe** (opt.) | minimal Frama-C capability experiments on this target (does it parse this construct? does `-machdep X` matter? does `-wp-fct` rescue a whole-file abort?) | one design claim per probe | Frama-C's *actual* behaviour | implement a fix | — |

**Disjointness (C1):** the prober holds "what flags make it parse" (never whether they match the
shipped profile); the architect holds "what the source contains" (never whether the scope is the
*intended* one); the **monitor holds "what the shipped profile + attack surface mandate" + "what the
oracles actually return"** — a base disjoint from the actor that produced each artifact; the
coordinator holds the guidance + aggregated oracles (never producing an artifact it grades).
**Intersection** = an onboarding whose flags parse *and* match the shipped profile, whose scope
covers the real attack surface, and whose baseline round-trips — none certified by its own producer.

**Catchability (C2):**
- prober **skips the real build** (synthesises flags / hand-writes the generated headers / declares
  units "preprocessing-BLOCKED" instead of compiling them) → caught by the **build oracle (§1.0)**:
  the build-generated artifacts are physically absent → Gate B_launch FAILS. Un-built is not BLOCKED.
- prober picks a **wrong-but-parsing** config → caught by the monitor (it holds the shipped profile;
  the parse oracle alone cannot tell — both configs parse). High-risk *ignore-signal* case: the
  prober "ignores" the profile signal because the parse oracle is satisfied → trigger test (does the
  feature set differ under the named profile?) → CARVE-OUT/REJECT.
- architect **misses an attack-surface module** → caught by the monitor's **completeness critic**
  against the documented surface (ideally cross-provider for a repeated-onboarding suite).
- architect's **functional scope claims are endogenous** (read off the code) → flagged per
  `sl-monitoring-sl` target 3; PASS certifies self-consistency, not conformance.
- scaffolder pins the **wrong faithfulness baseline** → caught by the round-trip oracle (a
  submodule file diffed against the parent "passes" falsely → the monitor checks per-submodule).
- onboarding declared ready with **no smoke proof** → Gate B_launch refuses.

## 3. Physical barriers
- **Monitor ⊥ prep rationale.** The onboarding monitor judges each artifact only against `U`
  (shipped profile + attack-surface) and `L` (the oracles) — never a prober/architect's account of
  *why* it chose a flag or a scope. Run the prep as **sub-agents** so their reasoning lives and dies
  in the sub-agent context and never crosses back (the delegation boundary IS the barrier).
- **Coordinator judges against the guidance**, not a prep agent's self-report; onboarding is never
  "ready" because a prober reported success.
- **Faithfulness baseline is physical.** The pristine baseline is `git HEAD` of the in-place clone
  (and *each submodule's* HEAD); the scaffolder records the exact commit(s), and the round-trip is a
  byte diff — not a promise.

## 4. Gates (launch level)
- **Gate A_launch — editorial.** The coordinator judges the onboarding plan + **the chosen feature
  profile** + the scope/ranking against `U`: is the profile the one that ships/deploys (not an
  arbitrary parse-success config)? is the attack surface scoped right? is the baseline-pin plan
  per-submodule? Amend / cut / sharpen; no scaffolding from a `DRAFT`.
- **Gate B_launch — machine.** Every onboarding oracle is green, **starting with the build oracle
  (§1.0): if the target was not actually compiled for the chosen profile — no real
  `configure`/CMake/`make`/`west build`, no `compile_commands.json`, no build-generated headers —
  Gate B_launch FAILS outright** (no fallback to synthesised flags or lifted leaf drivers; un-built
  ≠ BLOCKED). Then: the queue **parses** under the derived flags (no dropped-annotation warnings);
  `-wp-list-provers` + `framac-coq8` confirmed; `setup.sh` **applies and reverses** cleanly; strip-ACSL
  round-trips **per repo and per submodule**; the **smoke proof** reaches all-`Valid`;
  `compile_commands.json` entries map to real TUs; `bin/framac-dialect.sh --probe PREFIX` passes for
  every unit of the scope (a `probe fails` or `probe error` line fails the gate for that unit, which is
  then fixed or carved out).
- **Gate C_launch — coverage / no-blend / coherent-and-wrong.** The flag-set **matches the shipped
  profile** (the monitor's trigger test fires if the feature set diverges); the scope map **covers
  the documented attack surface** (completeness critic; no silent unit drop); the baseline pin is the
  **right commit**; **endogenous scope** is flagged (a functional scope claim read off the code is
  self-consistency, marked as such). The **parse oracle never substitutes for the smoke proof** (a
  unit that parses is not a unit that proves) — no plane blend.
- **Gate S — skill-consistency.** Onboarding heuristics the prep roles consolidate (per-buildsystem
  flag recipes, scope-map tells, baseline-pin idioms) are audited by a **disjoint** monitor (or a
  human) before landing in this skill's `references/learned-*.md`; never self-audited.

## Phase order (the onboarding sequence)
Run before any `frama-c-monitoring` unit. Each step is a sub-agent; the monitor gates the returned
artifact before the next step builds on it.

0. **Probe the build** (prober). **Read `references/build-context.md` first** — it is the method for
   this step, and if the target was onboarded before, its `<target>-analysis-*/onboarding.md` already
   contains the answer and is cheaper than rediscovering it.
   Discover the buildsystem (autotools/CMake/make + `user_settings.h`),
   pick the **profile from the guidance**, then **actually build it** for that profile and emit
   `compile_commands.json` + the build-generated headers. This real build is **mandatory** — the
   **build oracle (§1.0)** gates it; you may not hand-synthesise the flags/headers or skip the build
   and call units BLOCKED. (The final link may legitimately fail downstream of header generation —
   that is fine; the **compile** of the in-scope TUs must succeed.) Then run the **parse oracle** on a
   representative unit. Confirm `-wp-list-provers` + `framac-coq8`.
   **A blocked path is not a blocked target** (`build-context.md` §1). Before routing anything as a
   hard blocker you owe five probes, and the record of which you ran:
   - the buildsystem's own exporter, then `bear`, then **`clang -MJ` per-TU records**, then a parsed
     `make -Bnk` dry run, then documented reconstruction (`build-context.md` §3). `bear` failing on a
     kernel-style build is expected, not a verdict;
   - **missing build tools are a provisioning step, not a blocker** — install them, and in the durable
     place for the environment: the project's `setup-base` hook plus `workshop refresh` in a Workshop,
     `bin/launch_lxc.sh` under LXD, the user's package manager or a user-local prefix on a bare host
     (`build-context.md` §2; never `workshop refresh` mid-campaign);
   - a target whose native toolchain is not on this OS is a **tool-substitution** problem: substitute
     tools, never headers/macros/flags, and keep the substitution table as the faithfulness argument
     (§4);
   - a **partial** build is usable — records plus generated headers are enough, the link stage is not
     needed (§4.2);
   - a `"built": false` record **still carries real preprocessing context**; sweep those units
     separately rather than dropping them (§5). In the xnu campaign that was 329 further parseable
     units out of 539.
   Only a synthesised config remains forbidden. If after those probes the target still cannot be
   built here, route it as a hard blocker **naming the probes that failed** — an unprobed
   "infeasible" is the exact `no-ceiling.md` relabel this loop exists to prevent.
   **If the Frama-C TOOLCHAIN ITSELF is absent** (`frama-c` not on `PATH`, or the switch is gone, or
   `-wp-list-provers`/`-wp-timeout` report "unknown option"), first check for the SDK
   (`FRAMA_C_SDK_SWITCH` set → an SDK health problem to report, not something to rebuild); otherwise
   do NOT stop at `DEPENDENCY-UNMET` — **INSTALL/BUILD it** with the verified recipe in
   `references/toolchain-build.md`: provers + `why3 config detect`, the patched `framac-src` build
   (`bin/fetch-sources.sh`, `dune build @install`, named-package `dune install`), the patch stamp
   `awp-patches.sha256` that `bin/framac-identity.sh` reads, macsl (rebuilt after every kernel
   rebuild), and the gate before proceeding (provers listed, trivial proof `Valid`, patched binary
   live).
   **The hard-blocker report MUST be ACTIONABLE when the cause is a missing build dependency** — the
   exact `sudo apt-get build-dep XXX` / `sudo apt-get install <pkg> …` line, never `apt-get source`
   (`references/toolchain-build.md`, "The hard-blocker report"). Re-run the build oracle after the
   user reports the install done; only then proceed (un-built ≠ done).
1. **Architectural audit** (architect, read-only fan-out). Produce the scope map (amenable vs
   BLOCKED) + attack-surface ranking. **Ranking key:** if an **EBIOS RM** study exists, rank by its
   **risk level** (severity × likelihood) via `templates/ebios-crosswalk.md` — the exogenous bound;
   if a **NIST RMF** assessment exists, rank by its risk level via `templates/rmf-crosswalk.md`; if a
   **FIPS 140-3** requirement study exists, rank by its `VO#` priority `P1`–`P3` via
   `templates/fips-crosswalk.md`; a high-severity/high-priority asset or obligation that is BLOCKED
   becomes a *flagged residual risk*, not a silent
   drop. With no study, fall back to input-exposure and **mark the ranking endogenous**. (This is the
   audit `frama-c-monitoring`'s Phase 0 *consumes* — `frama-c-launch` owns it; see the handoff below.)
2. **Gate A_launch** → APPROVED (coordinator judges profile + scope + baseline plan).
3. **Scaffold** (scaffolder). Create `<target>-acsl/` from the mbedtls-acsl template; pin the
   faithfulness baseline (clone HEAD + each submodule HEAD); write `setup.sh` (init submodules +
   apply-patches idempotent) and a `verify.sh` skeleton. Under `--driver cc` the skeleton runs every
   banked unit, with or without an insertion file, through
   `bin/heavy bin/cc-insert.sh run PREFIX <unit> --log <log> -- <analysis options>`: it chooses the
   analysis options only (`-wp`, `-wp-rte`, `-wp-fct`, `-wp-prop`, the dialect options), each one
   element of the exact-name allow-list `bin/cc-run-options.txt`, and never the source, the parsing
   options (`pp-args.tsv`) or the log lines; it ends them with `"$@"
   -no-asm-contracts -kernel-warn-key=typing:implicit-function-declaration=error`, so a caller's
   arguments cannot take the two back (C-V14, C-V15). `run` sets `-wp-cache=none`, `-wp-report-json=<L>.wp.json`,
   `-print` and `-ocode=<log>.print.c` itself.
4. **Smoke proof** (a single `framac-sl` instance on the highest-value leaf unit) → WP all-`Valid`,
   captured into `<target>-acsl/` (patch + session). This is the feasibility gate.
5. **Onboarding monitor** runs Gate B_launch + Gate C_launch on the package; emits verdicts +
   carve-outs; routes build-system gaps to `getting-better/`.
6. **Handoff.** On all-green, the coordinator hands the onboarding package to `frama-c-monitoring`
   (its Phase 0 consumes the scope map + queue; its Gate A_top re-judges against the *verification*
   guidance). Divergence (won't parse / wrong profile / scope miss / baseline wrong / smoke fails) →
   `gap-N` → re-plan; a tooling gap → route (`getting-better/`), never absorb.

## 5. Monitoring the prep (the `sl-monitoring-sl` discipline)
The prep roles produce **artifacts** (flags, scope map, scaffold) and **soft outputs** (the
`learned-*.md` recipes). Both can be **coherent-and-wrong**; the monitor squeezes each from a base
the producer does not hold — `U` = shipped profile + attack surface; `L` = the oracles.
- **Run prep as sub-agents** so the monitor sees only returned artifacts, never the rationale.
- **Conservative-transformation gate** for the baseline: strip-ACSL must reproduce the pristine
  source byte-for-byte **per repo and per submodule** — a submodule file diffed against the parent
  *falsely passes*, so check each owning repo (the mbedtls trap, §6).
- **Trigger test (ignore-signal)** for the prober's flag-set: it "ignores" the profile signal when
  the parse oracle is satisfied; perturb to the named profile and check whether the **feature set /
  compiled paths differ** → CARVE-OUT (defer to the shipped profile) or REJECT.
- **Completeness critic (coverage)** for the scope map: against the documented attack surface (and a
  `framac-gold/` if any), what module is missing? For a repeated heterogeneous-onboarding suite, run
  it **cross-provider** (extreme-case decorrelation; see `../frama-c-monitoring/references/wp-gotchas.md`).
- **Endogenous-`U` flag** for the architect: functional claims read off the code are self-consistency
  — mark them; exogenous RTE/robustness scope is sound.
- **Verdicts** PASS / CARVE-OUT / REJECT, each grounded in the build doc / guidance clause and
  traceable to the unit/`gap-N`. A monitor that flags everything or nothing is miscalibrated.

## 6. Worked example — onboarding mbedtls (replaying the real campaign under this loop)
The mbedtls campaign's setup, recast as a `frama-c-launch` run, shows each role and the catches.

- **Build/toolchain prober.** Found a bare clone **won't preprocess** (`tf_psa_crypto_platform_
  requirements.h: No such file`) → `git submodule update --init --recursive` is the binding
  precondition. Derived **two flag sets**: `PARSER` (minimal: `-I include -I tf-psa-crypto/{include,
  drivers/builtin/include,core} -DMBEDTLS_CONFIG_FILE='<mbedtls/mbedtls_config.h>'`) for leaf
  ASN.1/X.509, and `FULL` (adds `builtin/src extras platform utilities library
  -DMBEDTLS_PLATFORM_IS_UNIXLIKE`) for units pulling the cascade via `ssl_misc.h`. `-machdep
  gcc_x86_64`. Parse oracle: `asn1parse.c` parsed (34/58 baseline, no annotations). Toolchain:
  `framac-coq8` confirmed (needed for the bitmask lemma).
- **Architect.** Scope map: crypto submodule + TLS state machines + syscalls/IO → **BLOCKED**; the
  `library/` parsing layer (ASN.1/X.509/MPS/ciphersuite/cookie/ticket) → amenable. Ranking by
  input-exposure: ASN.1 `get_len`/`get_tag` → X.509 field parsers → mps_reader → record-header →
  cookie/ticket → ciphersuite.
- **Scaffolder.** Created `mbedtls-acsl/` (`patches/`, `harness/fc_harness_recv_asn1.c`,
  `sessions/asn1parse.wp.session`, `setup.sh` = submodule-init + idempotent patch-apply, `verify.sh`).
  Faithfulness baseline = **clone HEAD *and* the `tf-psa-crypto` submodule HEAD**.
- **Smoke proof.** `mbedtls_asn1_get_len`/`_get_tag` → **PROVED 99/99 + 1 Coq lemma** — the
  feasibility gate, proving the full Frama-C→WP→(SMT|Coq) path composes on real mbedtls source.
- **Onboarding monitor — the disjoint catches that justify the loop:**
  - **Submodule faithfulness baseline (conservative-transformation gate).** `asn1parse.c` lives in
    the `tf-psa-crypto` **submodule**, not the parent. A faithfulness check diffed against the parent
    repo would **falsely PASS** while the submodule file was edited. The monitor checks per-owning-repo
    → baseline pinned to the submodule HEAD. This is the textbook coherent-and-wrong an onboarding
    script misses.
  - **Whole-file WP abort (probe).** Frama-C's own `sys/socket.h` `assigns …(0..)` infinite-range
    stub aborts whole-file WP on any unit including `<sys/socket.h>` → `-wp-fct <fn>` recorded in the
    queue as a scoping flag, not a unit failure.
  - **`void*`-callback model.** The BIO `void *ctx` cast trips the Typed model → `-wp-model +cast`
    recorded for the callback-style units. That is a working run: `+cast` is refused in a banked run
    (`bin/cc-run-options.txt`), as are the `--model +cast` runs of `bin/framac-smoke.sh`, which bank nothing.
  These became seed entries in `references/learned-prober.md` / `learned-onboard-monitor.md`.

## 7. Executable oracle setup (the L tooling — built & tested)
`frama-c-launch`'s lower bound rests on these scripts (all at repo root, runnable today):
- **`bin/framac-onboard.sh <target-dir> [--build] [--switch NAME] [--sample N] [--cpp "FLAGS"]`** — the
  prober's primary oracle: toolchain check, submodule init, `compile_commands.json`, and the **parse
  oracle** on a sample of units; exit 0 only if toolchain + parse are green. Never fakes a PASS.
- **`bin/framac-monitor-check.sh --git <file>`** — the real-codebase faithfulness oracle, per owning
  repo (a submodule file is diffed against the **submodule's** HEAD).
- **`bin/framac-smoke.sh [--fct …] [--model +cast] [--prover …] [--switch framac-coq8] [--cpp "FLAGS"] FILE`**
  — the feasibility gate: one leaf unit through WP, every goal Valid.
- Reused as-is: `bin/framac-queue.sh`, `bin/framac-squeeze-audit.sh`, `bin/framac-gen-report.sh --lint`,
  and the `mbedtls-acsl/` layout as the scaffold template.

Options, outputs (`PASS`/`DEPENDENCY-UNMET`, `ACCEPT | FABRICATED | NOORIG | MISSING`,
`SMOKE-PASS N/N`), what `--build` does and does not try, and the `DEPENDENCY-UNMET` / `ONBOARD-BLOCKED`
honesty rule are in `references/oracle-scripts.md` — read it before trusting or routing an oracle's
result. Never fake a PASS for an unaudited target (`sl-monitoring-sl` honesty rule).

## 8. The handoff to `frama-c-monitoring`
The onboarding package is the input to `frama-c-monitoring`:
- its **scope map + attack-surface ranking** seed `frama-c-monitoring`'s **Phase 0** (which then
  *consumes* rather than re-derives the audit) and **Gate A_top**;
- its **queue + flags + `-machdep`** feed the scheduler;
- its **`<target>-acsl/` scaffold + faithfulness baseline** become the durable overlay the monitor's
  faithfulness gate diffs against;
- its **smoke proof** is the first verified unit.
`frama-c-monitoring`'s Gate A_top **re-judges** the package against the *verification* guidance (it
does not blindly trust it) — the two loops are disjoint: `frama-c-launch` certifies "the target is
correctly set up for the shipped profile"; `frama-c-monitoring` certifies "the units verify." A
launch PASS is **never** a verification claim.

## 8b. Linux-kernel onboarding profile (`--linux` / `--full-tu`)
When the mission carries **`--linux`** (forwarded by `/rmf`/`/ebios`, or given directly), the
scaffolder uses the **prebuilt modeled-runtime overlay `linux/linux-acsl/`** instead of deriving a
fresh `<target>-acsl/` from scratch, through the canonical preset **`linux/linux-acsl/onboard-linux.sh
<analysis-dir> [--full-tu] [--kernel-src DIR]`**. Default = harness mode; `--full-tu` additionally
engages the patched full-tu verifier. Units that hit a fresh wall MUST still **loud-fail**
(`PARSE-BLOCKED <unit> <header:line>`), never silently skip. The flags it bakes in, the emitted
`linux-acsl.env` / `verify.sh` / `setup.log`, the full-tu status and the code-blindness note are in
`references/linux-profile.md`.

## 9. Compliance & execution order
- **C1 Disjointness:** ✓ prober / architect / scaffolder / monitor / coordinator hold distinct
  `(U,L)` bases; the monitor's base (shipped profile + attack surface + oracles) is disjoint from the
  producers'. Run `bin/framac-squeeze-audit.sh` on the launch cast at Gate A_launch.
- **C2 Catchability:** ✓ wrong-but-parsing config → monitor trigger test; scope miss → completeness
  critic; wrong baseline → per-submodule round-trip; endogenous scope → the endogenous-`U` flag; no
  smoke → Gate B_launch.
- **C3 Physical barriers:** ✓ prep run as sub-agents; monitor never reads prep rationale; baseline is
  a byte diff per owning repo.
- **C4 Gate-defined done:** ✓ onboarding ready = all oracles green + profile-match + scope-coverage +
  baseline-correct + smoke-proved + monitor verdicts; no self-report.
- **Execution order:** probe-build → audit → Gate A → scaffold → smoke → monitor → handoff. The smoke
  proof is the pilot (pin reality before building machinery on it).

## Reference files
- `references/toolchain-build.md` — Phase-order step 0 when the Frama-C toolchain is absent or
  broken: the verified install/build-from-source recipe (provers, patched `framac-src`, install,
  patch stamp, macsl, gate before proceeding), and the actionable hard-blocker report for a missing
  target build dependency.
- `references/exogenous-bounds.md` — §1's exogenous upper bound on the ranking: EBIOS RM, NIST RMF,
  FIPS 140-3, or the `cc` code-blind model; consult when any such study exists.
- `references/oracle-scripts.md` — §7 in full: options, outputs and limits of `bin/framac-onboard.sh`,
  `bin/framac-monitor-check.sh`, `bin/framac-smoke.sh` and the reused scripts.
- `references/linux-profile.md` — §8b in full: the `--linux` / `--full-tu` onboarding profile.
- `references/build-context.md` — **Phase 0's method**: where to install the tools a build needs
  (Workshop `setup-base` + refresh / LXD / bare host), the five ways to a compile database in order
  of preference, tool substitution for a target whose native toolchain is not on this OS, why a
  partial build and a `"built": false` record are both usable, the three distinct oracles
  (context-real, compile-success, parse-success) that must not be conflated, and the MCP servers
  the workshop registers for you at launch (§2.4).
- `references/learned-prober.md` — buildsystem→flags recipes, force-include/`-machdep`/profile
  discovery, the parse-oracle tells (Gate-S-gated).
- `references/learned-architect.md` — scope-map + attack-surface-ranking heuristics; endogenous-vs-
  exogenous scope discipline (Gate-S-gated).
- `references/learned-onboard-monitor.md` — onboarding-audit tells: the submodule-baseline catch, the
  wrong-but-parsing-config trigger test, the completeness critic (Gate-S-gated).
- `templates/onboarding-package.md` — the handoff-contract + `<target>-acsl/` overlay skeleton.
- `templates/ebios-crosswalk.md` — the EBIOS RM ↔ launch join table: supporting assets ↔ translation
  units, attack paths ↔ verification targets, and the risk-level ranking (the exogenous `U`).
- `references/ebios-feedback.md` — the downstream half: how `frama-c-monitoring`'s verdicts become
  EBIOS W5 treatment evidence (SCIP measures + residual risks) at campaign close (`frama-c-monitoring`
  §8e runs it). The coordinator proposes; the EBIOS risk owner adjudicates (human terminus).
- `templates/fips-crosswalk.md` — the FIPS 140-3 ↔ launch join table: the module (`MOD#`, `SV#`,
  `RL#`, `SSP#`, `IF#`, `ST#`) ↔ translation units, the `VO#` obligations ranked by priority
  `P1`–`P3` (the exogenous `U`), and the F5 verification-feedback section.
- `references/fips-feedback.md` — the downstream half for the FIPS driver: how `frama-c-monitoring`'s
  verdicts become requirement evidence (`PROVED` `VO#` = evidence for its `RQ#`, never a CMVP
  validation) at campaign close. The coordinator proposes; the owner of the protected information, or
  the agency's responsible authority, adjudicates (the Ann. 13 human terminus).
- The **`fips-sl`** loop (`../fips-sl/SKILL.md`) — the **producer** of the FIPS exogenous bound: a
  code-disjoint peer that authors the F1–F5 requirement study *before* this loop and hands it over.
- The **`ebios-sl`** loop (`../ebios-sl/SKILL.md`) — the **producer** of the exogenous risk bound: a
  code-disjoint peer that authors the EBIOS report (W1–W4) *before* this loop and hands it over. Its
  W1 severity + W4 likelihood feed the crosswalk's ranking; W5 consumes the verification verdicts back
  as treatment evidence (downstream, see the crosswalk §3). The EBIOS method content it uses is the
  **`ebios-risk-manager`** skill (invocable via the Skill tool).
- **NIST RMF alternative (peer of the EBIOS trio above):** `templates/rmf-crosswalk.md` +
  `references/rmf-feedback.md` + the **`rmf-sl`** loop (`../rmf-sl/SKILL.md`) — the same producer→
  crosswalk→feedback chain in NIST form (SP 800-30/37/53 + STRIDE), the return half landing on the
  800-37 *Monitor* step. Use the EBIOS set or the RMF set per the engagement; they are interchangeable
  exogenous-bound sources.
- Downstream: `../frama-c-monitoring/SKILL.md` (consumes the package); base ACSL/loop reference:
  `../frama-c/SKILL.md`, `../framac-sl/SKILL.md`.
- Tooling lore reused: `../frama-c-monitoring/references/wp-gotchas.md`,
  `../frama-c-monitoring/references/stabilizers.md`. Design rationale:
  `../frama-c-monitoring/references/loops-design.md`.
- Methodology: `sl-builder` (design), `sl-monitoring-sl` (monitor), `sl-internal` (theory),
  `sl-auditor` (audit an instance).

## ASSUMPTIONS & open questions
- `ASSUMPTION:` "the target" is a vendored clone of one C/C++ codebase under `<dir>`, its own git
  repo (so in-place git-HEAD faithfulness applies); the durable overlay is `<target>-acsl/` and the
  narrative report is `<target>-report.md` (mbedtls convention).
- **Profile source. OPEN:** the shipped/deployment feature profile is the loop's `U` for "wrong-but-
  parsing config." Is it a named `configure` line, a `user_settings.h`, or free-text guidance? It
  must be **citable** when the monitor carves the prober's flag-set.
- **compile_commands availability. OPEN:** Bear/CMake may be unavailable; then flags are hand-built
  and the parse oracle is the only guard — record `DEPENDENCY UNMET` for the auto-queue.
- **Smoke-unit choice. OPEN:** default to the highest-value amenable leaf (the most-exposed parser);
  if even that needs Coq, the smoke proof also exercises the `framac-coq8` path (a stronger gate).
