# Frama-C 34.0 (Selenium): migration plan for the C toolchain

**Status: executed on the integration branch `frama-c-34`, 2026-12-15;
the switch to `main` (step 9) is the maintainer's. Written 2026-12-14 as a
plan for review; decisions in §7, execution, checks and what is left in
§9.**

This document plans the move of auto-wp's C toolchain from Frama-C 32.1
(Germanium) to Frama-C 34.0 (Selenium). Sections 1 to 8 are the plan as it
was reviewed, written before any change: their present tense ("no patch is
ported", "not established") is that of 2026-12-14, and the decisions of §7
carry the date they were taken. §9 records what was done on the
integration branch, and corrects the plan where the work proved it wrong.

Read first:
[`templates/c/tools/frama-c-patches/README.md`](../templates/c/tools/frama-c-patches/README.md)
(the patch set) and [`design/frama-c-upstream/`](frama-c-upstream/) (one
draft report per patch, with a reproducer), on `main` since #18. This plan
uses its reproducers.

## Summary

- **No patch can be dropped.** Every defect the patches fix is still in
  34.0. Each reproducer was run on the stock `framac/frama-c:34.0-beta`
  image and still shows the defect. The beta and the final release have
  identical kernel, WP and libc sources (§1.1), so the result holds for
  34.0.
- **The patch set does not port by itself.** With the new paths, `patch`
  applies nine of the ten numbered patches, but most with fuzz, and the
  result does not compile: 34.0 renamed kernel modules the patches use
  (`Integer` is now `Z`, `Extlib.last` is gone, the `source` argument of the
  log functions changed). One fuzzed hunk of 0015 lands in the wrong match
  arm and the file no longer parses.
- **Two items need a new design**, not a port: 0012 (34.0 no longer
  generates the RTE goal the patch was written to prove) and the opt-in
  shift lemma of `lsl-mul-pow2-regression/` (34.0 removed the driver syntax
  it uses).
- **The build moves to OCaml 5.** 34.0 needs OCaml 5.2 or later; the SDK
  builds with 4.14.2. Coq 8.20.1 accepts OCaml below 5.5.
- **`-wp-detect` no longer exists** (now `-wp-list-provers`). 28 files of
  this repository call or cite it, among them the SDK's `check-health`.
- **macsl at the pinned commit does not compile** against 34.0, and its
  repository has no branch for 34.0.
- **The two running campaigns take their SDK from `latest/edge`.** A 34.0
  SDK released there reaches them at their next `workshop refresh`. A 32
  track must exist first (§6).

## 1. What 34.0 is

### 1.1 The release

| | Commit | Date | opam | Docker Hub `framac/frama-c` |
|---|---|---|---|---|
| 32.1 (Germanium) | `3fd8ce95` | 2026-03-16 | `frama-c.32.1` | `32.1`, digest `sha256:4f0b7a2b…` (pinned in `tests/e2e/run.sh` until step 7) |
| 33.0 (Arsenic) | `bae4d27e` | 2026-07-23 | `frama-c.33.0` | `33.0` |
| 34.0-beta | `9838dc80` | 2026-11-13 | `frama-c.34.0~beta` | `34.0-beta`, pushed 2026-11-26, digest `sha256:fcafa413e658a296d494318b85dd1b5c4a1fd2806b7fa3492b42c7779199d506` |
| 34.0 (Selenium) | `aefb3e9a` | 2026-12-14 13:39 +0100 | **none yet** | `34.0`, pushed 2026-12-15T00:10:56Z, digest `sha256:592fe7451fa13ff977d741d37127ec885e55778e5b69b7b01cb9085508418037` (read 2026-12-15; pinned in `tests/e2e/run.sh` since step 7) |

The commit ids are those of `git ls-remote --tags
https://git.frama-c.com/pub/frama-c.git`, read on 2026-12-14. The Docker
images are amd64 only.

**The release archive exists**, although opam does not list it yet:
`https://www.frama-c.com/download/frama-c-34.0-Selenium.tar.gz`, 9 865 045
bytes, `Last-Modified: Mon, 14 Dec 2026 15:18:12 GMT`. Its sha256, computed
here from one download, is

```
173af10e7f42f3a614b606c8a1c239cc47b769ce15041b25f606a2b8769c0617
```

Nobody else has published this value. Its content is the tree of tag
`34.0`, file for file, without 31 entries of `doc/` that the archive leaves
out (`diff -rq` of the unpacked archive against the clone: no file
differs).

**Beta against final.** The beta archive (checksum of opam's
`frama-c.34.0~beta`, verified) and the final archive differ in 29 files.
None is under `src/`, `plugins/wp/src/`, `plugins/wp/share/` or `share/`.
One is `plugins/wp/doc/manual/wp_plugin.tex`, which patch 0009 also
changes. So a result obtained on the beta image holds for 34.0 as far as
the kernel, WP and the libc are concerned.

**The source tree was reorganised in 34.0**, not in 33.0. The tree of tag
`33.0` still has `src/kernel_internals`, `src/kernel_services`,
`src/libraries` and `src/plugins/wp` (GitLab tree listing of ref `33.0`).
In 34.0:

| 32.1 and 33.0 | 34.0 |
|---|---|
| `src/kernel_internals/` | `src/kernel/internals/` |
| `src/kernel_services/` | `src/kernel/services/` |
| `src/libraries/` | `src/lib/` |
| `src/plugins/wp/*.ml` | `plugins/wp/src/*.ml` |
| `src/plugins/wp/share/` | `plugins/wp/share/` |
| `src/plugins/wp/doc/` | `plugins/wp/doc/` |

The installed share directory keeps its layout
(`<share>/wp/why3/frama_c_wp/cbits.mlw`, `<share>/wp/coqwp/`,
`<share>/wp/wp.driver`; seen in the beta image). The files
`membytes_be.driver` and `membytes_le.driver` are no longer installed.

### 1.2 Changes that matter here

From `Changelog` and `plugins/wp/Changelog` of the 34.0 clone, between 32.1
and 34.0. The WP changelog has no entry for 32.x.

**No entry fixes a defect of the patch set.** Neither changelog mentions
the Bytes or Typed model, RefUsage, `calls` or dyncall, `strndup`, void
pointers, `\valid_function` as a feature, atomics, `__alignof` or C23
`auto`.

Entries that change how the patches or the campaigns behave:

| Release | Entry | Consequence |
|---|---|---|
| 34.0, Kernel 2026-07-24 | "New minimal OCaml version: 5.2" | The SDK switch moves from OCaml 4.14.2 (§1.3). |
| 34.0, WP 2026-06-19 | "Redesigned Why3/WP drivers" | The driver grammar keeps only `type`, `ctor`, `logic`, `predicate` (`plugins/wp/src/drvlexer.mll:32-35`, `driver.ml:157-199`). `library …:` and `why3.import +=` are gone. `shift_lemmas.driver` no longer loads (§2). |
| 34.0, WP 2026-06-19 | "Refactored Qed backend to Why3 (wp/share)" | The Why3 tasks WP writes change. WP caches and sessions recorded under 32.1 are not replayed as they are; proof rates must be measured again (§5, step 8). Effect on Coq scripts: not established. |
| 34.0, Kernel 2026-06-25, 06-22, 06-11 | `Log` functions take a location as `source`; `Fileloc.t` abstract; unknown locations removed (`gen_loc` of `Plugin.S`); type functions moved to `Ast_types.C` and `Ast_types.Acsl`, old names deprecated | The patches and macsl use the old names (§2, §3). |
| 34.0, Kernel 2026-09-29 | "Remove the implicit conversion of an array to a pointer in the case of comparison operations" | May change the typing of existing annotated units. To watch in step 8. |
| 34.0, ACSL 2026-09-10 | Empty named behaviors are now forbidden; `terminates` and `decreases` may be written between `requires` and behaviors | An existing contract with an empty named behavior is now refused. To watch in step 8. |
| 34.0, Rte 2026-09-29 | Fix of the option hooks of `rte-initialized` | WP's RTE generation was rewritten with it (`plugins/wp/src/wpRTE.ml`). |
| 33.0, WP 2026-05-06 | "Warnings for unsupported RTEs" | `-wp-rte` no longer generates the `function_pointer` guard: `wpRTE.ml:129-138` sets `pointer_call = false` and prints `Skipped RTE guards: invalid function pointer calls (\valid_function not supported)`. This is the goal patch 0012 proves (§2). |
| 33.0, WP 2026-02-04 | `-wp-list-provers` replaces `-wp-detect`; new `-wp-why3-detect` (from `$PATH`, on by default) and `-wp-why3-config` | `-wp-detect` is refused: `option `-wp-detect' is unknown` (beta image). 28 files here use it (§4). |
| 33.0, WP 2026-05-06, 04-22 | `-wp-qed` replaces `-wp-let`, `-wp-subst` replaces `-wp-simpl` (old names kept as hidden aliases, `wp_parameters.ml:452,462`); `-wp-cache-env` removed | No file of this repository uses them. |
| 33.0, Kernel 2025-10-22 | Module `Integer` renamed `Z`; `shift_right` now takes an `int` (`src/lib/zarith/z.mli:166-171`) | Patches 0013 and 0015 use `Integer`. |
| 33.0, Kernel 2026-04-06 | `Pif`/`Tif` conditions are predicates | Touches `RefUsage.ml`, outside the hunks of 0010. |
| 33.0, Gui 2026-01-07 | GTK GUI removed; `lablgtk3` is no longer a dependency | The SDK's GTK build packages can go. |
| 33.0, Kernel 2026-02-11 | "Natively support bool keywords for C23" | The only C23 entry. C23 `auto` is still refused (§2). |
| 34.0, Kernel 2026-10-26 | Partial support of GCC `__attribute__((mode(…)))` | New frontend coverage; no patch concerned. |

The complete option difference of `frama-c -wp-h` between the two stock
images: removed `-wp-cache-env`, `-wp-detect`, `-wp-let`, `-wp-simpl`;
added `-wp-list-provers`, `-wp-qed`, `-wp-subst`, `-wp-why3-config`,
`-wp-why3-detect`. Of the 47 `-wp-*` options this repository names in its
scripts, tools, skills and tests, `-wp-detect` is the only one 34.0 refuses.

### 1.3 Dependencies

`opam` at the root of the 34.0 clone, `dune-project`, and opam's
`frama-c.34.0~beta` (same `depends` as the clone), against
`sdks/frama-c-sdk/sdkcraft.yaml`:

| | SDK today (32.1) | 34.0 requires | What to do |
|---|---|---|---|
| OCaml | `ocaml-base-compiler.4.14.2` | `>= 5.2.0` (`opam`, `depends`) | Move the switch to OCaml 5. `coq-core.8.20.1` requires `ocaml < 5.5`, so 5.2 to 5.4 while Coq stays 8.20.1. The beta image uses 5.5.2, without Coq. |
| dune | as resolved | `> 3.15.0` (`dune-project`: `lang dune 3.15`) | `coq-core.8.20.1` requires `dune < 3.24`: a window, not a conflict. |
| Why3 | `>= 1.8.0`, `< 1.9` | `>= 1.8.2`, `< 1.9.0` (same as 32.1) | The solver takes 1.8.2. Tighten the bound for clarity. |
| Alt-Ergo | `alt-ergo.2.6.4`, pinned | `alt-ergo-free` or `alt-ergo`; `= 2.6.4` for the development setup | No change. |
| Coq | `8.20.1`, pinned | not a dependency of Frama-C | No forced change. Whether WP's Coq output and the `coqwp` library still work as under 32.1 is not established (§8). |
| Z3 | opam `z3` | none | No change. |
| GTK | `libgtk-3-dev`, `libgtksourceview-3.0-dev` as build packages | `lablgtk3`, `lablgtk3-sourceview3`, `conf-gtksourceview3` removed from `depends` | Remove the two build packages, if nothing else in the switch needs them. |
| PPX | as resolved | `ppx_deriving >= 6.0.2` (new bound) | None expected. |

Rocq is not concerned: the `rocq` SDK is separate.

## 2. The patches

### 2.1 How each line of the table was obtained

- **Applies.** Two measures on the 34.0 clone, with the paths of each patch
  mapped to the new layout. (1) `git apply --check`, which is what
  `apply.sh --check` runs: it accepts no fuzz. (2) `patch -p1 -F3`, in the
  order of `apply.sh`, on a scratch copy. The earlier figure "0013 fails 3
  of 8 hunks" came from 0013 applied alone; after 0008, as `apply.sh` does,
  all its hunks apply.
- **Compiles.** The scratch copy, with 0011's rejected hunks ported by
  hand, was built with the toolchain of the beta image (OCaml 5.5.2, `dune
  build --release @install`). The errors are quoted below. This was a
  measurement in `/tmp`, discarded; it is not a port and was not reviewed.
- **Fixed in 34.0?** The reproducer of the draft report, run on the stock
  image `framac/frama-c:34.0-beta` (digest of §1.1), unpacked and run with
  bubblewrap as `tests/e2e/run.sh` does. **It is the beta, not the final
  release**; §1.1 says why the result carries over. The code was also read
  in the 34.0 clone, at the lines cited.
- **A limit of the image.** It ships `alt-ergo-free` 2.4.3 and no Z3. Why3
  does not recognise its version (`-wp-list-provers` prints `[Alt-Ergo:]`),
  and it answers `[Failure]` on goals the 32.1 image's Alt-Ergo 2.5.4 timed
  out on. So an unproved goal on this image says little. The verdicts used
  below do not depend on the prover: a crash, a frontend error, a warning,
  or a false property reported `Valid`.

### 2.2 The table

Actions: **PORT** (same fix, rewritten for 34.0), **REWORK** (needs a new
fix), **DROP** (fixed upstream). No patch is DROP.

| Patch | What it fixes | Applies to 34.0 | Stock 34.0-beta | Action |
|---|---|---|---|---|
| 0001 | `-wp-model bytes` aborts on an unknown-size array (crash) | `git apply`: clean. `patch`: 1 hunk, offset -25 | **Not fixed.** `p0001.c:2: Failure: Sizeof unknown-size array`, exit 4. `plugins/wp/src/MemBytes.ml:176-179` still guards only the opaque struct; `ctypes.ml:519` raises | PORT, mechanical. Compiles |
| 0002 | GNU zero-length array in a non-final field refused as a flexible array member (frontend) | `git apply`: fails. `patch`: 3 files, `cabs2cil.ml` with fuzz 3, `cil.ml` offset -452 | **Not fixed.** `non-final field `vendor' declared with a type containing a flexible array member`, exit 1. `src/kernel/services/ast_queries/cil.ml:5596-5608`, `cabs2cil.ml:5137-5140` | PORT by hand. Does not compile: `Extlib.last` is unbound (34.0 writes `List.last`, `cil.ml:5605`); `Ast_types.unroll_skel` is deprecated |
| 0008 | `calls` cannot bind an indirect call hoisted out of a cast or an `if` condition (precision) | `git apply`: fails. `patch`: 3 hunks, one with fuzz 2 | **Not fixed.** `no 'calls' specification for statement(s) at p0008.c:13 and p0008.c:11`; `K` not proved | PORT by hand, with 0013 (same file) |
| 0009 | **Soundness.** A `const` global initialised with `&x`: WP proves `x` unchanged after `*p = 1` | `git apply`: fails. `patch`: `Factory.ml` fuzz 1; manual hunk offset -7 | **Not fixed.** `[  Valid  ] Post-condition 'bad' by Wp.typed (v1)`. `plugins/wp/src/Factory.ml:131-134`: `is_init` unchanged | PORT. `Factory.ml` compiles. Re-run the whole evidence bundle of the header, not only the reproducer |
| 0010 | **Soundness.** A by-value global kept unchanged across a callee whose `assigns` may write it | `git apply`: fails. `patch`: 6 hunks, the last with fuzz 3 | **Not fixed.** `[  Valid  ] Assertion 'keep'` on both files, `by Wp.typed (v1)`. `RefUsage.ml:580` (`cfun_code`), `:719` (`compute_usage`) | PORT. `RefUsage.ml` compiles; the fuzzed hunk must be read. `RefUsage.ml` differs from the patched 32.1 file by 115 lines: re-run the whole bundle |
| 0011 | **Soundness.** `-wp-model bytes`: `void *` arithmetic with a 4-byte stride proves false facts | `git apply`: fails. `patch`: `ctypes.ml`, `ctypes.mli` apply; **3 of 5 hunks fail** (`CodeSemantics.ml` 1, `LogicSemantics.ml` 2) | **Not fixed.** `[  Valid  ] Check 'stride_false'` and `[  Valid  ] Check 'oob'`, `by Wp.bytes (v1)`. `ctypes.ml:316-318` still maps `TVoid` to `C_int (c_int IInt)` | PORT by hand, small. The hunks fail on renamed context only (`Ast_types.C.direct_pointed`, `CodeSemantics.ml:219`; `Ast_types.Acsl.direct_pointed_ctype`, `LogicSemantics.ml:407`). The change is the same eight substitutions of `object_of` by `object_of_stride`: `CodeSemantics.ml:220,224,228`, `LogicSemantics.ml:408,413,418,787,793`. `ctypes.ml` and `CodeSemantics.ml` compile with them. Check that 34.0 has no new stride site |
| 0012 | `\valid_function` not implemented: the RTE `function_pointer` goal cannot be proved (missing feature) | `git apply`: fails. `patch`: 2 hunks, one with fuzz 2 | **Not fixed, and changed.** `LogicSemantics.ml:876-879` still says `not yet implemented`. With `-wp-rte`, 34.0 no longer generates the goal: `Skipped RTE guards: invalid function pointer calls (\valid_function not supported)`, 4 goals instead of 5. With `-rte -then -wp` the goal is generated and is `Degenerated`, as on 32.1 | **REWORK, small.** The translation ports (one compile error: `Lang.generated_p` now takes a format string). A new hunk in `wpRTE.ml:129-138` must keep `pointer_call`, or every `-wp-rte` run stops checking function pointers. See decision D4 |
| 0013 | `calls` with several indirect calls in a statement: WP aborts (`has no result`); wrong bindings; `if` binds its branches | `git apply`: fails. `patch`, after 0008: all 8 hunks, 3 with fuzz | **Not fixed.** `Failure: Function 'log_m' has no result`, exit 4 | PORT by hand. Does not compile: `Integer` is unbound (`cil.mli`, `cabs2cil.ml`, `dyncall.ml`); `Kernel.warning ~source` has a new type (`dyncall.ml`) |
| 0014 | libc: `strndup` requires a C string | `git apply`: clean. `patch`: offset +20 | **Not fixed.** `share/libc/string.h:603`: `requires valid_string_s: valid_read_string(s);`. The goal `call_strndup_requires_valid_string_s` is still generated | PORT, mechanical |
| 0015 | Frontend: GCC `__atomic_*_n`, `__builtin_clz*` in constants, `__alignof` | `git apply`: fails. `patch`: 7 hunks, 4 with fuzz | **Not fixed.** `Calling undeclared function __atomic_load_n`; `Call to __builtin_clzl in constant`; `__alignof is a MSVC extension`; exit 1 each. `clexer.mll:185,199`; no `__atomic_*_n` in `cabs2cil.ml` | PORT by hand, the largest (241 added lines). The fuzzed hunk 6 lands inside the `\| _ ->` arm: `cabs2cil.ml`, line 7309, `Syntax error`. Then: `Integer` unbound, `Integer.shift_right` is now `Z.shift_right_z`, `bytesSizeOf` unbound |
| `cabs2cil-c23-auto/` | Frontend: C23 `auto`, `return` of a void expression, `offsetof` with a runtime index | Paths of 32.1 (`-p0`). Mapped: 5 of 6 hunks, 2 with fuzz; **hunk 4 fails** | **Not fixed.** The three reproducers are refused, `c23a.c` also with `-std c23`. `cabs2cil.ml:4180` (`Cabs.AUTO -> NoStorage`), `:10434-10436`, `cil.ml:3653` | PORT by hand. Hunk 4 fails because 34.0 writes `Cil.SizeOfError` (`cabs2cil.ml:6976`). Not compiled here |
| `wp-cbits-bound-lemmas/` | WP's `cbits` theory states no bound for `&`, `\|`, `~` (prover incompleteness) | `cbits.mlw.patch`: 2 hunks, one with fuzz 2. `Cbits.v.realization` is appended to `plugins/wp/share/coqwp/Cbits.v`, which still exists | **Not fixed.** `cbits.mlw` has none of the six lemmas. 34.0 adds the mask identities `land_mask`, `land_uint8_mask` … `land_uint64_maskbis` (`cbits.mlw:49-66`), the "all-ones" class the README lists as pending. The four goals time out, on a weaker prover than the SDK's | PORT, with two open points: D5 and §8 |
| `lsl-mul-pow2-regression/` | Records why `lsl_mul_pow2` is not global; ships it as an opt-in driver (`mitigation-1-optin/`) | Not a source patch | **Broken by 34.0.** `m1/shift_lemmas.driver:14: User Error: (Driver Error) Unexpected entry (at 'library')`. The same command works on the 32.1 image | **REWORK.** A new way to add one Why3 theory per unit is needed (candidate: the Why3 module importer of the WP manual, section "Importing Why3 Modules"). Size unknown until tried. See decision D6 |

### 2.3 What the port must deliver

- New patch files, generated against the unpacked 34.0 archive, so that
  `apply.sh --check` reports `would apply CLEAN` for each, with no fuzz.
- `apply.sh` recognises the new layout: today it stops with `not a Frama-C
  source tree (no src/plugins/wp)`.
- `fetch-sources.sh` uses `plugins/wp/share/…` for the two `cbits` steps
  and a `-p1` or remapped C23 patch.
- Each patch header says "Frama-C 34.0" and keeps the 32.1 provenance.
- One regression test per patch (§5, step 1). Today the SDK tests cover two
  of the thirteen items (`patch-gnu-zero-length-nonfinal`,
  `patch-return-void-expr`).

## 3. macsl

- **Pinned:** `MACSL_COMMIT=b7a472e2b6b944ffb2f70e66802ad5e162d74605`
  (2026-06-28) in `templates/c/tools/bin/fetch-sources.sh`. The SDK builds
  it with `dune build` and ships `macsl.cmxs`, loaded with `-load-module`.
- **Upstream** (`github.com/canonical/macsl`, read 2026-12-14): `master` at
  `d8a8187` (2026-07-21), 11 commits after the pin, and one other branch,
  `stateful-ni-stage1`. No tag, no branch for 34.0. `dune-project` on
  `master` still says `(frama-c (= 32.1))`.
- **Against 34.0 the pinned commit does not compile.** `dune build ./src`
  in the beta image:

  ```
  File "src/macsl.ml", line 143: Error (alert deprecated): Frama_c_kernel.Cil_types.location
  File "src/macsl.ml", line 522: Error (alert deprecated): Frama_c_kernel.Ast_types.is_void
  File "src/macsl.ml", line 528: Error: Unbound module Cil_datatype.Location
  ```

  `Cil_datatype.Location.unknown` is used four times (lines 528, 594, 717,
  752); 34.0 gives each plug-in a `gen_loc` instead
  (`src/kernel/services/plugin_entry_points/plugin.mli:24`). The compiler
  stops at the first error, so later ones are not known. The other kernel
  functions macsl calls were found in the 34.0 interfaces by name
  (`Cil.*`, `Logic_utils.*`, `Logic_typing.append_*_label`,
  `Acsl_extension.register_global`, `Boot.Main.extend`); their types were
  not compared.
- **The directory move itself does not concern macsl:** it depends on the
  installed library `frama-c.kernel`, not on source paths. The renamed and
  removed modules do.
- **Plan step** (§5, step 4): a branch in `canonical/macsl` for 34.0, from
  the pinned commit or from `master` (decision D7), that replaces the
  removed and deprecated names and sets `(frama-c (= 34.0))`; its own tests
  pass on a patched 34.0 build; then the new commit id goes into
  `fetch-sources.sh`. macsl is a single file of 1 114 lines; the port is
  expected to be small, but that is an estimate until it compiles.

## 4. Everything else pinned to 32.1

`git grep -n "32\.1"` finds 81 files on `main` (`e9eef50`); the figure 102
is that of the branch `stack-22`. Four more files pin the version as the
escaped pattern `32\.1` and are missed by that search
(`sdks/frama-c-sdk/hooks/check-health`, `sdks/frama-c-sdk/tests/run.sh`,
`sdks/test-sdk.sh`, `tests/c/identity-test.sh`). Total: 85 files.

### 4.1 By class

| Class | Files | Handling |
|---|---|---|
| **A. Pins that decide or check the version** | 16 | Must change, with their tests |
| **B. Example identity strings** of the `cc7-sl` skeleton | 4 | Change with the identity script (the test `tests/test_templates.py:1342` substitutes the string) |
| **C. Current documentation** | 7 | Update |
| **D. Specifications under `design/`** | 5 | Update with the code (CONTRIBUTING, "Specifications first") |
| **E. Skills and commands** | 24 | Two treatments, §4.3 |
| **F. The patch set** | 16 | Rewritten by the port (§2.3) |
| **G. SDK test cases** (comments in two `.c` files) | 2 | Update the comments |
| **H. Dated records** | 11 | Stay |

**A, the pins:**

| File | What |
|---|---|
| `templates/c/tools/bin/fetch-sources.sh` | `FRAMAC_VERSION`, `FRAMAC_URL`, `FRAMAC_SHA256`, the three `src/plugins/wp/share/…` paths, `MACSL_COMMIT` |
| `templates/c/tools/bin/framac-identity.sh` | The `case "$version" in 32.1\|32.1\ *)` test and its message. The line it prints becomes `34.0 (Selenium)+awp-patches-<12 hex>` |
| `sdks/frama-c-sdk/sdkcraft.yaml` | `version`, `summary`, `description`, the OCaml compiler, `grep -q '^32\.1'`, `src/frama-c-32.1`, the `framac-src/src/plugins/wp/…` check, the GTK packages |
| `sdks/frama-c-sdk/hooks/check-health` | `grep -q "^32\.1"` and `frama-c -wp-detect` |
| `sdks/frama-c-sdk/files/frama-c-sdk.profile` | `FRAMA_C_SDK_SRC=/opt/frama-c-sdk/src/frama-c-32.1` |
| `sdks/frama-c-sdk/tests/run.sh`, `sdks/test-sdk.sh` | Version checks, `-wp-detect`, prover names |
| `sdks/frama-c-sdk/mcp/framac_mcp/report.py` | A parser "pinned from a 32.1 fixture": capture the fixture again under 34.0 |
| `tests/e2e/run.sh`, `.github/workflows/e2e.yml` | `IMAGE_DIGEST`, `FRAMAC_VERSION`, the note on Alt-Ergo 2.5.4, `-wp-detect` |
| `tests/c/provision.sh` | `opam install --deps-only frama-c.32.1`, OCaml 4.14.2, the version check |
| `tests/c/gzip-test.sh`, `mbed-tls-test.sh`, `identity-test.sh` | Version and path checks (W.3), `-wp-detect` |
| `tests/test_templates.py` | The stub `frama-c` and the expected identity line (lines 1268, 1342, 3901, 3914) |
| `templates/c/workshop/autowp.yaml` | The comment, and the channel (decision D2) |
| `templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/coqwp-gate.sh` | Counted in F |

The linter needs no change: `IDENT` in
`templates/common/tools/bin/cc-lint.sh:1440` accepts any version and code
name.

**H, the records that stay:** `CHANGELOG.md` (the 0.11.0 entry),
`design/gzip-test.md` (marked "Historical record"), the four dated notes
under `templates/c/skills/frama-c-monitoring/getting-better/`, the four
files of `examples/fips/mbedtls/mbed-tls-fips-compliance/` (evidence of a
run made with 32.1), and
`tests/fixtures/cc-actor-workshop/claude/probe-dont-ask.jsonl` (a captured
transcript; `.kb/cc-corpus.md` §6 forbids changing more than the neutral
values).

### 4.2 What a search for "32.1" does not find

| Coupling | Extent | Handling |
|---|---|---|
| `-wp-detect` | 28 files, 61 lines: `check-health`, `framac-onboard.sh`, the SDK tests, `tests/c/*.sh`, `tests/e2e/run.sh`, 12 skill files, 4 design files | Replace by `-wp-list-provers` in every script and skill; check that the output parsed is the same (`[wp] Prover …` lines) |
| Old source paths (`src/plugins/wp`, `kernel_internals`, `kernel_services`) | 20 files, 88 lines, 14 of them in the patch set | Scripts: change. Skills: §4.3 |
| OCaml `4.14.2` in the `framac-coq8` switch | `sdkcraft.yaml`, `tests/c/provision.sh`, the install references of the skills | Change the compiler; keep the switch name, which scripts and tests read |
| Prover names (`Alt-Ergo:2.6.4`, `Z3:5.1.0`, `Coq:8.20.1`) | SDK tests | Should not change; verify on the new SDK |
| WP's output | The report now says `by Wp.typed (v1)`; new lines `[wp] [Cache] …`; new warnings (`Skipped RTE guards …`, `Unsupported allocates/frees clause`) | Check `bin/framac-smoke.sh`, the framac-mcp report parser and any skill that reads WP's output |
| `.frama-c/` WP caches and sessions in projects | per project | Not reused across the two versions (§6) |

### 4.3 The skills

Two kinds of text, handled differently:

1. **Instructions an agent executes**: the build recipe of
   `frama-c-launch/SKILL.md` (`opam source frama-c.32.1`, `grep -q
   '^32\.1'`), `frama-c/references/install.md`, the commands with
   `-wp-detect`, the `-wp-driver` recipe of the shift lemma. **Update, and
   run each command on the new SDK before merging.**
2. **Grounded investigation records**: `frama-c-internals/SKILL.md` ("every
   source line cited was read in `framac-src`", with a file and line map
   for 32.1), `references/cast-region-trail.md`, `bitwise-smt-trail.md`,
   `c23-frontend-trail.md`, and the `frama-c-api` references. **Do not
   renumber them by search and replace.** Add one line at the top of each:
   "Describes Frama-C 32.1; paths and line numbers were not re-read on
   34.0", and give the path mapping of §1.1. Re-ground a section when a
   campaign needs it, by reading the 34.0 source. A dated line number is
   better than a wrong one.

`frama-c-api/SKILL.md` already says the plug-in API is not stable across
versions. For 34.0 the statement has content: §1.2 lists the renamed
modules. The skill's examples must compile against 34.0 or carry the same
"describes 32.1" line.

## 5. Migration steps

Each step is one pull request (CONTRIBUTING.md), with its tests. Steps 2 to
7 change files that only work together: a `main` whose patches are for
34.0 while the Store's SDK is 32.1 fails the identity gate in every new
project. So they go to an integration branch, and one pull request brings
the branch to `main` at step 9 (decision D8).

| # | Step | Tests | Waits for |
|---|---|---|---|
| 0 | Done: `design/frama-c-upstream/` is on `main` (#18) | — | — |
| 1 | **Regression tests for the patch set, on 32.1.** Add the reproducers of the drafts to `sdks/frama-c-sdk/tests/cases/patches/`, each with its expected result on the patched build (and, for the three soundness patches, the false property unproved). To `main` | `make test-sdks` on the 32.1 SDK | nothing |
| 2 | **Port the patch set** (§2.3), the three soundness patches first. `apply.sh` and its layout check | `apply.sh --check` clean on the 34.0 archive; `dune build @install` in an OCaml 5 switch; the tests of step 1 on that build; the bundles named in the headers of 0009, 0010, 0011, if the maintainer has them (§8) | D4, D5, D6 |
| 3 | **`fetch-sources.sh` and the identity.** Version, URL, checksum, paths; `framac-identity.sh` expects 34.0; the `cc7-sl` example strings | `make test` (the identity tests of `tests/test_templates.py`), `make check-scripts`, `make identity-c` | D1 (the checksum) |
| 4 | **macsl.** A 34.0 branch upstream (§3), then the new commit id | macsl's own tests; the `macsl-*` and `neg-macsl` cases of the SDK tests | D7; step 2 for a build to test on |
| 5 | **The SDK recipe.** `sdkcraft.yaml` (version `34.0`, OCaml 5, no GTK), `check-health`, the profile, the SDK tests, the framac-mcp fixture | `make sdk-framac` on amd64, both bases (`ubuntu@24.04`, `ubuntu@26.04`); `sdks/test-sdk.sh frama-c-sdk` on each; the arm64 platforms by the workflow `SDKs` run by hand on the branch | steps 2, 3, 4 |
| 6 | **Scripts, skills and documents** (§4): `-wp-detect`, the install references, the "describes 32.1" lines, the specifications under `design/`, `docs/`, the READMEs | `make test`, `make lint`, `make check-scripts`, `make test-l2` | step 5 for the commands to run |
| 7 | **The e2e image.** `IMAGE_DIGEST` and `FRAMAC_VERSION` in `tests/e2e/run.sh` | `make e2e` with each engine available | **the image `framac/frama-c:34.0`** (D3) |
| 8 | **Validation** (below) | | step 5 |
| 9 | **The switch.** Publish a 32.1 revision on the `32` track first (D2). Merge the integration branch to `main`. Upload the 34.0 SDKs. `CHANGELOG.md`, a release | The level 2 tests on `main` after the upload | the maintainer: uploads are his |
| 10 | **Afterwards.** Run the drafts of `design/frama-c-upstream/` again on 34.0 and correct their "Affected version" and outputs; the maintainer decides what to file | | step 9 |

**Step 8, validation, in this order:**

1. `make test-sdks` and `make identity-c` on the new SDK.
2. `make test-l2`.
3. The proof-rate comparison. The measure of 2026-12-14 on the 32.1 SDK
   (`docs/provers.md`, with `tests/c/provers-measure.sh`, both on `main`) is the baseline: `sum.c` 17 of 17,
   `unzip.c` 164 of 171, `unlzh.c` 43 of 45, `unpack.c` 200 of 215, with
   `alt-ergo,z3`. Run the same script on the 34.0 SDK. The goal counts may
   differ (34.0 skips the function-pointer RTE unless D4 restores it;
   `sum.c` already gives 17 of 17 on the stock beta). Report goals lost and
   gained by name, not only totals.
4. One level 3 run: the gzip campaign with `GZIP_HOURS=1`
   (`make smoke-c-gzip-ws`). It costs a harness session and is the
   maintainer's to launch.

**Maintainer actions:** the `sdkcraft upload` commands, the Store tracks,
the release, the level 3 run, and any pull request to `canonical/macsl`.

**What must wait:** step 7 for the final Docker image. Step 3 for the
opam checksum only if D1 says to wait. Steps 0, 1, 2, 4 and 6 wait for
nothing outside this repository.

## 6. Risks and compatibility

- **Running campaigns keep 32.1.** Pouch (`~/git/pouch-cc`) and snapd
  (`~/git/snapd`) were not touched and must not be. Both list `frama-c-sdk`
  with `channel: latest/edge` in their `.workshop/autowp.yaml`. Pouch's
  `framac-src` is a symbolic link to `/opt/frama-c-sdk/src/frama-c-32.1`.
  If a 34.0 SDK is released to `latest/edge` and one of them runs `workshop
  refresh`, its Frama-C becomes 34.0, the link dangles, and
  `bin/framac-identity.sh` prints `+DIRTY`: the campaign stops. It fails
  closed, it does not produce wrong evidence; but it stops.
- **A campaign cannot change version mid-run.** The `cc` driver records the
  tool identity in `toe.json` and `repro/tool-identity.txt` (rule C-C10)
  and re-runs every oracle under it. Evidence produced under `32.1
  (Germanium)+awp-patches-…` is not evidence under `34.0 (Selenium)+…`. A
  project that moves to 34.0 is regenerated and its proofs are run again.
- **An existing project is tied to its patch set.** Its `frama-c-patches/`
  is a copy; its identity digest is that of the SDK it was generated for.
  No SDK refresh can move it to 34.0: only a new project made by a newer
  `auto-wp.py`.
- **Proof results may change.** The Why3 output of WP was refactored
  (§1.2). Goals proved on 32.1 may time out on 34.0 and the reverse. WP
  caches, sessions and proof scripts recorded under 32.1 are not to be
  trusted under 34.0. Step 8 measures this before the switch.
- **RTE coverage drops silently** if 0012 is ported without its new hunk:
  `-wp-rte` would no longer ask for function-pointer validity, and nothing
  in a report says so except one warning line.
- **A fuzzed patch is not a ported patch.** §2 shows a hunk of 0015 that
  `patch` applied in the wrong place. The three soundness patches apply
  with fuzz too. Their acceptance is their tests, never the patch tool's
  exit status.
- **Two prover stacks at once.** OCaml 5 changes the build of Why3,
  Alt-Ergo and Coq as well. A prover that behaves differently when built
  with OCaml 5 would show in step 8.
- **Checksum of our own making** (D1): pinning the value of §1.1 trusts one
  download from `frama-c.com` over TLS. If the archive is replaced upstream
  before opam publishes it, `fetch-sources.sh` fails closed, which is the
  wanted behaviour.
- **arm64 is built, not tested** (`sdks/README.md`). The 34.0 SDK inherits
  that state.

**Keeping 32.1 available.** The specification already plans it:
`design/workshop-autowp-c-base-spec.md` says "Store tracks follow it
(`32/stable` for Frama-C 32.x); `latest/edge` gets every build", and the
comment in every generated `autowp.yaml` names `32/stable`. `sdks/README.md`
says the stable channels come later; whether a `32` track exists on the
Store was not checked. How a project would choose:

- a project generated before the switch sets `channel: 32/stable` (or
  `32/edge`) for `frama-c-sdk` and keeps working;
- a project generated after the switch gets 34.0, from `34/…` or
  `latest/edge` according to D2.

The 32.1 revision to release on the `32` track must be the one whose
patch-set stamp matches the projects in flight (`docs/provers.md` names revision 12, `ubuntu@24.04`, amd64). Which revision each
campaign runs was not checked here.

## 7. Decisions for the maintainer

**D1. The checksum of the 34.0 archive.**
- (a) Wait for `frama-c.34.0` in opam-repository and copy its checksum.
  Consequence: step 3 waits for an unknown time; the header comment of
  `fetch-sources.sh` ("checksum of opam's package") stays true.
- (b) Pin `173af10e…0617` now, and compare with opam's value when it
  appears. Consequence: nothing waits; the comment must say the value is
  ours until then. If opam publishes another value, stop and find out why.
- Suggested: (b), on the integration branch only; the merge to `main`
  (step 9) requires the comparison if opam has published by then.
- **Decided 2026-12-15: (b).** The value was checked by two independent
  downloads (`curl -4` from `www.frama-c.com`, `wget` from `frama-c.com`):
  both `173af10e…0617`, 9 865 045 bytes. It is pinned in
  `bin/fetch-sources.sh` with a comment saying it is ours. When
  `frama-c.34.0` appears in opam-repository, compare its checksum with it
  (404 on 2026-12-15); if they differ, stop and find out why.

**D2. Store tracks.**
- (a) Release the current 32.1 revision to `32/stable`, tell the running
  projects to set that channel, then release 34.0 to `34/edge` and
  `latest/edge`. Consequence: one more channel to maintain; nothing breaks
  on a refresh.
- (b) Only `latest/edge`, as today. Consequence: the first refresh of a
  32.1 project after the switch stops its campaign.
- Suggested: (a). It needs a change in `~/git/pouch-cc` and `~/git/snapd`
  (one line of `autowp.yaml` each), which is the maintainer's to make.
- Open under (a): whether new projects name `34/edge` or `latest/edge` in
  `templates/c/workshop/autowp.yaml`.
- **Decided 2026-12-15: (a), a `32` track** for the 32.1 SDK before 34.0
  reaches `latest/edge`. Store actions are the maintainer's; the commands,
  the revisions and the one-line change of each running project are in
  §9. New projects keep `latest/edge` in `templates/c/workshop/autowp.yaml`
  (its comment names `32/stable` for projects generated before the move).
  The switch to `main` is conditional on the track (description of the
  final pull request).

**D3. The e2e check until `framac/frama-c:34.0` exists.**
- (a) Keep the 32.1 image until the final image exists. Consequence: for a
  while `main` proves its e2e unit on a version the campaigns no longer
  use. The script runs `-wp-detect` only to write a log, so it keeps
  working either way.
- (b) Pin the `34.0-beta` digest now. Consequence: the test runs on 34
  earlier; the pin is a beta, with `alt-ergo-free` 2.4.3 (§2.1); `sum.c`
  proves 17 of 17 there.
- (c) Hold the switch (step 9) until the final image exists.
- Suggested: (a) on the branch, and step 7 as soon as the image is pushed.
- **Decided 2026-12-15: (a).** `tests/e2e/run.sh` stays on the 32.1 image
  until `framac/frama-c:34.0` is published (an early check of Docker Hub
  on 2026-12-15 showed `34.0-beta` as the newest tag). Step 7 was prepared
  in §9; no beta is pinned.
- **Superseded 2026-12-15: the image exists.** `framac/frama-c:34.0` was
  pushed at 2026-12-15T00:10:56Z (amd64, digest
  `sha256:592fe7451fa13ff977d741d37127ec885e55778e5b69b7b01cb9085508418037`;
  the earlier check missed it). Step 7 is applied (§9 "Step 7").

**D4. Patch 0012 and the function-pointer RTE.**
- (a) Port the translation and add the `wpRTE.ml` hunk that keeps the
  guard. Consequence: same coverage as 32.1; a second place where we
  diverge from upstream, in the RTE generation.
- (b) Port the translation only. Consequence: `-wp-rte` no longer checks
  function pointers; a campaign that wants the guard runs `-rte` first.
  Every skill that says `-wp-rte` covers it must be corrected.
- (c) Drop 0012. Consequence: as (b), and the goal is `Degenerated` when
  asked for.
- Suggested: (a). Losing an RTE class without a visible trace is the worst
  of the three for an evaluation.
- **Decided 2026-12-15: (a).** 0012 carries a second hunk in
  `plugins/wp/src/wpRTE.ml` that keeps `-rte-pointer-call`'s flag. Its
  reproducer is `sdks/frama-c-sdk/tests/cases/patches/p0012.c` (goal
  generated and proved) with the negative `p0012neg.c` (goal generated,
  unproved).

**D5. `wp-cbits-bound-lemmas`: six lemmas or seven.**
`cbits.mlw.patch` adds seven axioms. The README, the upstream draft and
`Cbits.v.realization` give six lemmas with a Coq proof. The seventh,
`land_to_uint32_mask`, has only an argument in a comment of
`Cbits.v.realization` ("Machine-checked Qed … is the remaining rigor
step"). It is in every SDK today. This is not a 34.0 matter, but the port
rewrites the file.
- (a) Port the seven as they are, and record the seventh as an unproved
  axiom in the README and in the trusted base.
- (b) Prove the seventh in Coq before the port ships it.
- (c) Remove it, and measure what the campaigns that used it lose.
- No suggestion: it depends on which campaigns rely on it.
- **Decided 2026-12-15: (a).** Seven axioms ported; `land_to_uint32_mask`
  is recorded as an unproved axiom of the trusted base (the patch README,
  the upstream draft's counts corrected, `docs/limitations.md`). In a time
  box its arithmetic content was proved in Coq 8.20.1 over `Z.land` and
  `Z.modulo` (`wp-cbits-bound-lemmas/land_to_uint32_mask_Z.v`); the link to
  coqwp's `Cint` definitions is not machine-checked, so it stays in the
  trusted base.

**D6. The opt-in shift lemma (`lsl_mul_pow2`).**
- (a) Rework it for 34.0 (a new way to load one Why3 theory per unit).
  Consequence: unknown effort; needs a trial.
- (b) Ship 34.0 without it, and say so in the skills. Consequence: the
  `byte << k` overflow goals the lemma closed stay open in shift-heavy
  units.
- (c) Put the lemma back in the global theory. Not advised: this is the
  regression the directory documents.
- Suggested: try (a) for a bounded time during step 2; fall back to (b),
  documented.
- **Decided 2026-12-15: (a), time-boxed to one working day; done well
  within it.** The 32.1 driver is refused by 34.0. Replacement:
  `mitigation-1-optin/shift_optin.h` (an ACSL import of `CbitsShift` and
  `lemma shift_optin: CbitsShift::optin(0);`, `optin` being `true`) with
  `-wp-library`. The import alone does nothing (WP takes a theory only for
  a goal that uses one of its symbols); with the lemma the shift goals
  close (5/7 lean, 8/8 opt-in; a shift-free unit with the opt-in 104/104).
  The OpenTitan measurements of the directory were not re-run (campaign
  workspace not in this repository).

**D7. macsl: from which commit.**
- (a) Port the pinned commit `b7a472e`. Consequence: the smallest change;
  the 11 later commits of `master` stay out, as today.
- (b) Port `master` (`d8a8187`). Consequence: new macsl features arrive
  with the version change; two changes at once in the campaigns.
- Suggested: (a), and move to `master` later, as its own change.
- **Decided 2026-12-15: (a).** No fork or repository is created: the port
  is `templates/c/tools/frama-c-patches/macsl/0001-frama-c-34.0.patch`
  (`git format-patch` of `b7a472e` + the port), which `bin/fetch-sources.sh`
  applies with `git apply` after the checkout. Besides the renames of §3,
  34.0 refuses a plug-in name without an uppercase initial (`Macsl`; the
  options stay `-macsl…`). macsl's own suite: 69 passed, 0 failed on 34.0.

**D8. 32.1 and 34.0 side by side in the repository.**
- (a) No. An integration branch until step 9; then `main` is 34.0 only,
  and 32.1 lives in the tag `v0.11.0`, in the Store's `32` track and in
  the projects already generated. Consequence: one patch set to maintain;
  a fix needed by a 32.1 campaign is made in that project.
- (b) Yes, for a while: a patch directory per version and a `--frama-c`
  option of `auto-wp.py`. Consequence: two patch sets, two identity forms,
  two SDK recipes and every C test twice.
- Suggested: (a).
- **Decided 2026-12-15: (a).** One integration branch, `frama-c-34`; each
  step is a pull request into it, and one final pull request brings it to
  `main`.

**D9. When to switch.** The port can start now. The switch (step 9) can
wait for the final Docker image, for opam's checksum, and for the end of
the Pouch and snapd campaigns, or for none of them given D1, D2 and D3.
The maintainer sets the condition.
- **Decided 2026-12-15:** the switch happens when the maintainer merges the
  final pull request; the agent that did the port never merges into
  `main`. The final pull request states the conditions (D1 comparison if
  opam has published, D2 track in place).

## 8. Not established

- **No patched 34.0 was built.** "PORT" means the same fix is expected to
  work once rewritten; no ported patch was run. The scratch build stopped
  at the first error of each file, so more errors may follow those quoted.
- **The final image was not run** when this was written. The beta image
  was; §1.1 gives the reason the results carry over, by comparison of the
  two archives. (Since step 7, the e2e check runs on the final image.)
- **Prover-level results on 34.0** (proof rates, the four `cbits` goals
  with Alt-Ergo 2.6.4 and Z3): the beta image has neither. Step 8.
- **Coq under 34.0.** Whether `-wp-prover coq`, the `coqwp` library and the
  SDK's `coq-script` test work unchanged after the refactoring of WP's
  Why3 output, and whether 34.0 still compiles `coqwp` at build time (no
  `dune` rule of `plugins/wp` names it; the directory is installed as
  data). This decides how `Cbits.v.realization` is checked.
- **The evidence bundles** the patch headers cite (`bugs-to-report/…`,
  `strongswan-analysis-acsl/…`) are not in this repository. The
  reproducers of the drafts are smaller. For the soundness patches the
  bundles should be run if the maintainer still has them.
- **Whether 34.0 has new places** where the defects of 0009, 0010 and 0011
  appear (a new stride computation, a new by-value path). The table checks
  the old places only.
- **macsl beyond its first compile error**, and the types of the kernel
  functions it calls.
- **The dates** of tags 32.1, 33.0 and 34.0-beta are those given with the
  task; only the commit ids and the date of `34.0` were read here.
- **Which SDK revision** Pouch and snapd run.
- **Frama-C's own test suite** on a patched 34.0 tree: not run on 32.1
  either, as far as the patch headers say.

## 9. Execution (2026-12-15)

The steps were done on the integration branch `frama-c-34`, each as a pull
request into it (D8). The final pull request brings the branch to `main`;
its description states the conditions of the switch (D9).

| Step | Pull request into `frama-c-34` |
|---|---|
| 0 | plan committed as the first commit of the branch |
| 1 | #30, one SDK regression test per patch |
| 2 | #34, the patch set ported (D4, D5, D6) |
| 3 | #36, `fetch-sources.sh` and the identity gate (D1) |
| 4 | #38, macsl ported, as a patch (D7) |
| 5 | #40, the SDK recipe; #42, the macsl health check |
| 6 | #41, scripts, skills and documents |
| 7 | #43, "Step 7, prepared" below (D3) and the decisions of §7; applied in #51 |
| 8 | #45, "Validation" below, `docs/provers.md` and `CHANGELOG.md` |
| fixes | #51, the findings of the independent check (fail-open patching, the e2e image of step 7, SDK tests) |
| merge | #52, `main` (Rocq models, #39) merged into the branch; the Rocq skeleton twin's tool identity is 34.0 |

### Dated notes on the plan (2026-12-15)

- **Step 1 went to the integration branch**, not to `main` (D8 as decided).
- **The unsigned `a & ~a == 0` of the cbits draft is not closed by the
  patch** on 32.1 nor on 34.0: WP writes `~a` as `to_uint32(lnot a)`,
  which the trigger of `land_lnot_zero` does not match. The test uses
  `int`; the draft is corrected.
- **`apply.sh --check` is cumulative.** 0013 builds on 0008 and 0015 on
  0013, so a per-patch `git apply --check` on the pristine tree cannot
  report CLEAN for them (§2.3 asked for CLEAN on each); `--check` now
  applies the patches in order to a scratch copy.
- **macsl needed one more change than §3 found**: 34.0 refuses a plug-in
  name without an uppercase initial (`Macsl`; options unchanged).
- **A 32.1 Coq script is not replayed by WP 34.0** (§8 "Coq under 34.0"):
  the goal is renamed `wp` (was `wp_goal`) and the preamble shrank;
  `-wp-interactive update` keeps the old proof as an "Unused content"
  comment, from which it is moved by hand. `-wp-prover coq` itself works
  with Coq 8.20.1 (SDK checks `coq-script`, `coq-and-smt`).
- **WP 34.0 adds an `exits` goal** for a call of a libc function with an
  `allocates` clause (`strndup` in the 0014 reproducer); Alt-Ergo and Z3
  do not prove it at 10 s, on stock and patched 34.0 alike.
- **`frama-c -load-module X -version` exits 0 on 34.0 when X does not
  load**: the SDK's health check now loads macsl with
  `-macsl-list-contexts` (#42).
- **34.0's `frama-c-gui` builds Ivette** (needs Node): the SDK ships no
  `frama-c-gui` wrapper and no GTK libraries.
- **`bin/fetch-sources.sh` stamped an unpatched tree in a project**
  (found by an independent check of the branch, fixed in #51 here; #49, the
  same fix for `main`, was closed as superseded by #46, where the bug is the same for 0008 to 0014): inside a git
  repository, `git apply` run from `framac-src.tmp/` skips every path of a
  `diff --git` patch and exits 0. Every `git apply` now runs with
  `GIT_CEILING_DIRECTORIES` at the tree's parent, and the stamp is written
  only after `apply.sh --verify`. Reproduced and checked with the 34.0
  archive in a scratch committed repository: before, nothing patched and
  the stamp written; after, the tree identical to one patched outside any
  repository. The SDK builds were not affected (their reproducers pass).
  `apply.sh` is part of the stamp, which is now `688e8bd0165a…` (was
  `ae6f54a45c6c…`); the SDK of §9 "Validation" was rebuilt for it.
- **Three SDK checks added after the independent check** (#51):
  `shift-optin-lean` / `shift-optin` (D6: the two-function unit of
  `mitigation-1-optin/README.md`, 5/7 lean with `typed_shl_ensures` and
  `typed_ov_assert_rte_signed_overflow` unproved, 8/8 with `shift_optin.h`
  and `-wp-library`, the files copied from the templates), `health-script`
  / `neg-health-macsl` (the hook's own script fails with a missing or a
  truncated `macsl.cmxs`), and `patch-0012-0013-calls-and-guards` (`p0013.c`
  without `-rte-no-pointer-call`: the two `function_pointer` goals of 0012
  are generated and, with 0013's bindings, 9/9). On the SDK of the fix
  branch (run 49501665956, amd64, `ubuntu@24.04`): `run.sh` **58/58**.
- **`make test-l2`**: C2.7 fails on `main` as well (it expects the cc
  driver line without ", simulated"); not a 34.0 matter.

### Validation (step 8)

**The patch set on 34.0.** Stock 34.0 against patched 34.0, both built in
an LXD container from the archive with the SDK's toolchain, every
reproducer of `design/frama-c-upstream/` (table in #34): each defect is
present in stock 34.0 and gone with the patch; the false properties of
0009, 0010 and 0011 are proved by stock 34.0 and unproved with the patches.

**The SDK.** Built by CI from the branch (`sdks.yml`, `workflow_dispatch`
works on a branch), tested in a workshop as `try-frama-c-sdk`:
run 49444977796 (branch `fc34/step5b-health`, the SDK content of the
integration branch), the four platforms packed (`noble`, `resolute`,
`noble-arm64`, `resolute-arm64`); the sha256 of the four `.sdk` are in
the final pull request. `sdks/test-sdk.sh frama-c-sdk`: 6/6 on `ubuntu@24.04` and 6/6 on
`ubuntu@26.04` (health, versions and provers, WP, macsl, no `coqc` on
`PATH`). `sdks/frama-c-sdk/tests/run.sh` on `ubuntu@24.04`: **52/52**,
among them every patch reproducer (step 1), the Coq script, macsl, the
licence files. In a project generated from the branch, in that workshop,
`bin/framac-identity.sh` prints `34.0 (Selenium)+awp-patches-ae6f54a45c6c`
(exit 0), and the toolchain checks of `frama-c-launch` (§0 recipe) pass.
arm64 is built, not tested in a workshop (no arm64 host).

**The SDK to upload (rebuilt after #51, which changed `apply.sh` and so the
stamp):** `sdks.yml` run **49513607698**, from `frama-c-34` at `f9276e7`,
the four platforms, success:

```
d5f21749670acd466de363a679460c217574c75b05c05ae1dd6178c8b167b56d  frama-c-sdk_amd64_ubuntu@24.04.sdk
cd738372894542ed7e4899ad5da6e588ade5016f4b951feb2768de0f3add86c3  frama-c-sdk_amd64_ubuntu@26.04.sdk
398798fb0b1c04ce5b0e89f97e0db42039afb6a5fa1a99f5381e7d1ce9f10518  frama-c-sdk_arm64_ubuntu@24.04.sdk
125edfc0dd16544a99d8b86dd41ce77f7b003625e15d80e66a87995f8a19c55c  frama-c-sdk_arm64_ubuntu@26.04.sdk
```

`sdks/test-sdk.sh frama-c-sdk` on its amd64 `ubuntu@24.04` SDK, in a
workshop: **6/6**; in that workshop `bin/framac-identity.sh` of the
branch's templates prints `34.0 (Selenium)+awp-patches-688e8bd0165a`
(exit 0). `sdks/frama-c-sdk/tests/run.sh`: 58/58 on the SDK of the fix
branch (run 49501665956), whose SDK content is the same. Run 49444977796
(above) is superseded: its stamp `ae6f54a45c6c…` is that of the old
`apply.sh`.

**The proof rate** (§5 step 8.3): `docs/provers.md`, "Frama-C 34.0 against
32.1". Same goal counts on the four units; 34.0 proves two goals more
(`typed_lemma_lor16` of `unzip.c`, `typed_getbits_ensures_2` of `unlzh.c`)
under each of the three lists, and loses none.

**Other checks.** `make test`, `make lint`, `make e2e` (the 34.0 image since
#51, 5/5; "Step 7" below),
`make test-l2` (C2.7 fails as on `main`). macsl's own suite on 34.0: 69
passed. Not run: `make identity-c` (it needs `autowp-c-base` rebuilt, hours;
the gate was run on a project generated from the branch, in the workshop of
the SDK, above), the level 3 gzip run (a harness session: the
maintainer's).

**§8, now established:** a patched 34.0 was built and run; the 34.0 SDK
prover results (above); Coq under 34.0 (works; 32.1 scripts must be moved,
§9 notes; `coqwp/` is file for file that of 32.1 and is still not
compiled at build time); macsl beyond its first error (one more change:
the plug-in name); no new stride site for 0011 (the `object_of` calls of
the seven WP files are as many as in 32.1). Still not established: new
places of the defects of 0009 and 0010 in 34.0, the evidence bundles of
the patch headers, Frama-C's own test suite on the patched tree, arm64 in a
workshop.

### Step 7, the e2e image (D3)

Prepared in #43 and applied on 2026-12-15, once `framac/frama-c:34.0` was
found on Docker Hub (pushed 2026-12-15T00:10:56Z; the check that said it
did not exist was wrong):

1. Its digest, from `https://hub.docker.com/v2/repositories/framac/frama-c/tags/34.0`:
   `sha256:592fe7451fa13ff977d741d37127ec885e55778e5b69b7b01cb9085508418037`,
   amd64 only; `fetch_rootfs` checks the manifest against it (55 layers).
2. `tests/e2e/run.sh`: the comment above `IMAGE_NAME`, `IMAGE_DIGEST`,
   `FRAMAC_VERSION=34.0`, the note on the image's provers, and one
   `-wp-list-provers` line whose log is `wp-list-provers.log`. **The image's
   provers:** `alt-ergo-free` 2.4.3 (its opam switch), no Z3; Why3 1.8.2
   does not recognise that version, so `-wp-list-provers` prints
   `[Alt-Ergo:]` and the reports `Alt-Ergo :`. WP runs it all the same:
   `E2E_PROVER` stays `alt-ergo`.
3. `.github/workflows/e2e.yml` and the e2e rows of `design/tests.md`: "STOCK
   34.0".
4. `make e2e` with bubblewrap (the engine of this host): **5/5**, `sum.c`
   17/17, the mutants 14/17 and 16/17, the figures of the 32.1 image.
   `examples/mini-c/out/` was regenerated from that run (the reports now
   say `by Wp.typed (v1)`, `[Cache] found`, and the two `Skipped RTE
   guards` warnings of stock 34.0) and its README and test follow.
5. The 32.1 image was deleted from `~/.cache/auto-wp/e2e/`.

### Maintainer actions (none was done by the port)

**D2, the `32` track, before the switch.** The Store revisions of
`frama-c-sdk` on `latest/edge` on 2026-12-15 (`sdk info frama-c-sdk`,
`--arch arm64`) are all 32.1, built 2026-12-12:

| Base | amd64 | arm64 |
|---|---|---|
| `ubuntu@24.04` | 12 | 14 |
| `ubuntu@26.04` | 13 | 15 |

Their patch-set stamp is `a346b8572f3f…` (read in a workshop of revision
12), which is also the digest of `main`'s `frama-c-patches/` and of the
`frama-c-patches/` of both running campaigns (`~/git/pouch-cc`,
`~/git/snapd`, read only; snapd's workshop runs revision 10, which has the
same version and is older). Commands:

```sh
sdkcraft create-track frama-c-sdk --track 32     # needs a guardrail for "32"
for r in 12 13 14 15; do sdkcraft release frama-c-sdk "$r" 32/stable,32/edge; done
sdk info frama-c-sdk                              # 32/stable lists 12 and 13
sdk info frama-c-sdk --arch arm64                 # 32/stable lists 14 and 15
```

Then, in each running project, one line of `.workshop/autowp.yaml`
(`~/git/pouch-cc`, `~/git/snapd`), followed by `workshop refresh` when
the campaign allows it:

```yaml
  - name: frama-c-sdk
    channel: 32/stable        # was latest/edge
```

**Then the switch:** merge the final pull request; upload the four 34.0
`.sdk` of the CI run named in it (49513607698) (`bin/download-sdk-from-github.sh
RUN_ID`, then `sdkcraft upload <file>.sdk --release latest/edge`, and
`34/edge` if a `34` track is wanted); a release with `CHANGELOG.md`.

**D1:** when `frama-c.34.0` appears in opam-repository, compare its
`url { checksum }` with `173af10e…0617` (`bin/fetch-sources.sh`).

**Also yours:** a pull request to `canonical/macsl` with
`frama-c-patches/macsl/0001-frama-c-34.0.patch`; the level 3 gzip run
(`make smoke-c-gzip-ws`, `GZIP_HOURS=1`); filing the drafts of
`design/frama-c-upstream/` (step 10: re-run them on 34.0 first; the
stock-34.0 outputs are in the description of #34).

## Appendix: how to reproduce the measurements

All of it is read-only for this repository.

- **Sources.** Tag `34.0` cloned from `git.frama-c.com/pub/frama-c`; the
  two archives from `www.frama-c.com/download/` (`frama-c-34.0-Selenium`,
  `frama-c-34.0-beta-Selenium`).
- **Patches.** `sed` the three path prefixes of §1.1 in a copy of each
  patch, then `git apply --check` and `patch -p1 --dry-run -F3` from the
  root of the 34.0 tree, in the order of `apply.sh`.
- **Image.** The steps of `fetch_rootfs` in `tests/e2e/run.sh` with
  `IMAGE_DIGEST` set to the beta digest of §1.1 (55 layers, each checked),
  then `fc_run`. It is unpacked in
  `~/.cache/auto-wp/e2e/fcafa413…/rootfs` (2.7 GB) and can be removed.
- **Reproducers.** The files and commands of `design/frama-c-upstream/`,
  unchanged. `frama-c -version` in the image prints `34.0~beta
  (Selenium)`.
- **The driver.** `frama-c -wp -wp-driver shift_lemmas.driver -wp-library
  wp-library <file>.c`, with the two files of `mitigation-1-optin/`, on
  each image.
- **macsl.** `git archive b7a472e`, then `dune build ./src` in the image.
