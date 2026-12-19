# Building the Frama-C toolchain, and actionable dependency blockers

Consult this file in Phase-order step 0 of `SKILL.md` when the Frama-C **toolchain itself** is
absent or broken (no `frama-c` on `PATH`, the switch gone, WP failing to load), or when the
**target's** build stops on a missing dependency and you must write the hard-blocker report. The
conformance rules this recipe serves (patched build mandatory, PATH shim, `bin/heavy` resource
guard, Coq before Why3) are in `SKILL.md` §0 item 2.

## The toolchain is absent — install/build it

**If the Frama-C TOOLCHAIN ITSELF is absent** (`frama-c` not on `PATH`, or the switch is gone, or
`-wp-list-provers`/`-wp-timeout` report "unknown option" = the WP plugin failed to Dynlink-load against a
missing switch's libs), first check for the SDK: if `FRAMA_C_SDK_SWITCH` is set, the toolchain is
the `frama-c-sdk` SDK (`SKILL.md` §0 item 2) and a failing `frama-c` there is an SDK health problem to report
(`workshop info` on the host), not something to rebuild. Otherwise do NOT stop at
`DEPENDENCY-UNMET` — **INSTALL/BUILD it** (this is opam-local,
reversible with `opam switch remove`, no `sudo`; verified working recipe, mbedtls 2026-07):
- **Provers first (cheap, from opam):** `opam install alt-ergo` into the switch; `z3` is usually the
  system `/usr/bin/z3` or `opam install z3`. Then **register them with why3**: `why3 config detect`
  (WP calls provers *through* why3 — an installed alt-ergo that why3.conf doesn't know is "not found
  in why3.conf"; `-wp-list-provers` will list only what why3 registered). Re-run `-wp-list-provers` → must list
  `Alt-Ergo` + `Z3`.
- **Frama-C 34.0 (Selenium) is NOT in the public opam repo yet** (2026-12-15), and a stock opam
  binary is never a conformant toolchain anyway (`SKILL.md` §0 item 2 MANDATORY: it is unpatched). The
  *dependency base* comes from the patched tree's own `opam` file: `opam install -y --deps-only ./`
  in `framac-src/` (after `bin/fetch-sources.sh`). The switch is OCaml **5.4.1** (34.0 needs ≥ 5.2;
  Coq 8.20.1 needs < 5.5). Requires the apt dep `sudo apt-get install -y libgraphviz-dev graphviz`
  (the GTK packages went with the GUI in Frama-C 33.0). **Also note:** `opam install coq` now gives Rocq 9.x, not 8.20.1 —
  the Coq-escalation path may be degraded; SMT-only (alt-ergo + z3) still works. See
  `references/learned-prober.md` for the full confirmed recipe.
- **REQUIRED (not merely a fallback): build from the `framac-src` source tree** (the 34.0 archive
  `bin/fetch-sources.sh` unpacks) into the switch that has the right base (ocaml 5.4.1 + coq 8.20.1 +
  why3 ≥ 1.8.2 < 1.9 + dune) — this is the ONLY
  way to get the `frama-c-patches/` fixes into the running binary (`SKILL.md` §0 item 2). Air-gapped environments
  have no other option; networked environments still need it for the patches:
  1. `opam install -y --deps-only ./` in `framac-src/` (the tree's own `opam` file), then any OCaml
     dep still missing — the recurring set is **`yaml ppx_deriving_yaml
     ocamlgraph ppx_inline_test unionFind`** (`unionFind` is the lib `region`/`alias`/`wp` link — WP
     will not load without it; `frama-c-wp` also link-needs `frama-c-eva.core`, so build/install eva's
     lib even though you never RUN eva — that is not an EVA-analysis use and does not break "no EVA").
  2. **APPLY ALL `frama-c-patches/` BEFORE building** (MANDATORY — `SKILL.md` §0 item 2): `bin/fetch-sources.sh`
     does it when it creates `framac-src/` (the numbered patches through `apply.sh`, the
     `cabs2cil-c23-auto` patch, the `wp-cbits-bound-lemmas` axioms and realization); a tree it did not
     create must get the same steps, in the same order; verify each hunk landed (`git status`/`grep` for the added axioms). Skipping
     this yields a source binary that is still missing the fixes — the same inert-patch trap as the
     stock opam binary.
  3. **Build the WHOLE project:** `dune build @install` (dev profile, ALL packages). **Do NOT scope with
     `-p <pkg>` / `--only-packages`** — that release-mode scoping silently omits the dune-site *plugin*
     `.cmxs` (you get `frama-c` core but `-wp-list-provers` stays "unknown"; the giveaway is `_build` having
     only kernel/boot `.cmxs`). Iterate on any "Library X not found" by `opam install`-ing X, then
     re-run.
  4. **Install into the switch:** `dune install --prefix "$(opam var prefix)" frama-c frama-c-wp
     frama-c-rtegen frama-c-region frama-c-server qed` (name the packages — a blanket `dune install`
     fails if optional plugins alias/region/volatile lack `.install`). The wp plugin must land in
     `$PREFIX/lib/frama-c/plugins/wp/`.
  5. **Install the patch stamp:** `cp framac-src/.awp-patches.sha256 "$(frama-c -print-share-path)/awp-patches.sha256"`
     — the tool-identity gate `bin/framac-identity.sh` reads this installed copy (`frama-c -version`
     prints the stock version whether or not the patches are applied).
- **macsl (Plane H)** builds on top: `dune build` in the `macsl/` submodule → `macsl.cmxs`; smoke it with
  `frama-c -no-autoload-plugins -load-module <macsl.cmxs> -macsl-list-contexts`. **Rebuild macsl after
  every rebuild of the Frama-C kernel** (a new patch, a changed `framac-src/` file): a `macsl.cmxs`
  built against the previous kernel no longer loads (seen in the Pouch campaign, 2026-12-11, after
  patch 0015). Re-run the smoke line each time.
- **Gate before proceeding:** `frama-c -wp-list-provers` lists both provers **and** a trivial `-wp -wp-rte`
  proof discharges (e.g. `set42`/`add` → all `Valid`) **AND the running binary is the PATCHED
  `framac-src` build** (`SKILL.md` §0 item 2) — confirm with a patch-liveness probe: `land_le_l` present in the
  live `cbits.mlw`, `-wp-model bytes` does not abort on `extern int t[]; int*g(){return &t[0];}`, and
  `which frama-c` / the `verify.sh` shim resolves to the patched build, not `~/.opam/*/bin/frama-c`.
  Record the built switch + versions **+ the patch set applied** in the onboarding package's TOOLCHAIN
  provenance. (Known secondary gap: `why3 config detect` may report
  "Coq found but no Why3 libraries compiled for it" — the Coq escalation path is then unavailable; pure
  WP+SMT still works, so only deep bitmask/Zbits residues that need Coq are affected — note it, do not
  block on it.)

## The hard-blocker report for a missing build dependency

**The hard-blocker report MUST be ACTIONABLE when the cause is a missing build dependency** (a
`pkg-config` module not found, an absent `-dev` header, a build tool like `meson`/`ninja`/`bear` not
on `PATH`) — do NOT just say "BLOCKED: deps missing". Emit the exact remediation command the user
must run (the user installs it; the loop does not, since this needs `sudo`):
- **If the target `XXX` is a known Debian/Ubuntu source package** (verify with `apt-cache showsrc XXX`
  — non-empty output): instruct **`sudo apt-get build-dep XXX`**. This pulls the *entire* declared
  build-dependency set in one shot and is the preferred form.
- **Otherwise** (a vendored lib, an upstream tarball, or a target with no source package): resolve each
  missing dependency to its `-dev` package and emit an explicit **`sudo apt-get install <pkg> …`**
  line. Map the failing signal to the package: a missing `pkg-config` module `foo-N.M` → the
  `libfoo-…-dev` package (confirm with `apt-cache search 'libfoo.*-dev'` / `apt-file search
  foo-N.M.pc`); a missing tool → its package name (e.g. `meson`, `ninja-build`, `bear`). List ALL the
  missing deps on one line so the user fixes it in a single command.
- **`apt-get source XXX` is NOT a fix** — it only unpacks source trees; it installs no headers, no
  `pkg-config` files, and no tools, so `pkg-config`/the build still fail. Never tell the user to run
  `apt-get source` to unblock a build; that lifts a class-A residue only for the *slice* approach
  (modeling an API by contract, headers consulted for confirmation), not for a real compile.
- Re-run the build oracle after the user reports the install done; only then proceed (un-built ≠ done).
