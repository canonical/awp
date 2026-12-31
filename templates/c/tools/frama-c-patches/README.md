# frama-c-patches — out-of-tree patches to Frama-C / WP

Local source patches to **Frama-C** that we depend on but that are **not (yet) upstream**. Kept here so
they can be re-applied to a fresh checkout, audited, and **re-based as Frama-C evolves** — if a patch is
backported upstream, drop it from this directory; if not, port its hunk to the new version.

These patch the Frama-C *source tree* (the `framac-src` dev build), **not** this repo. `framac-src` is a
vendored, untracked checkout (`opam source frama-c.<ver>`), so its edits cannot live in this repo's git;
this directory is how they survive and travel.

> **Provenance.** The paths cited here and in the patch headers
> (`../bugs-to-report/<item>/`, `spec-to-do/`, `23-0545-*.md`,
> `strongswan-analysis-acsl/`) belong to the campaign workspaces where the
> defects were found. Those workspaces are **not distributed** with auto-wp.
> Each patch header states its rationale and verification, so it can be
> reviewed on its own. **Numbering:** 0003–0007 are left out on purpose (see
> the end of the table). The numbers are kept so that cross-references stay
> stable. **Upstream:** none of these patches has been submitted to Frama-C
> yet. A draft report for each one, with a reproducer run on the stock
> Frama-C 32.1, is in the auto-wp repository under
> `design/frama-c-upstream/` (not copied into a generated project). Every
> defect is still in stock Frama-C 34.0: the reproducers were run on the
> stock `34.0-beta` image, whose kernel, WP and libc sources are those of
> 34.0 (`design/frama-c-34-plan.md` §2).

> **A campaign never writes in this directory.** In a generated project it is an input of the
> gates (`bin/fetch-sources.sh` applies it, `bin/framac-identity.sh` digests `apply.sh` and
> `0*.patch`). A campaign's new or changed patch goes to `frama-c-patches.proposed/` at the
> project root, and only a person promotes it here (`frama-c-internals` skill, "Persist source
> patches").

## Why these patches exist

They come out of the **cast/region soundness investigation** (`../bugs-to-report/wp-cast-region-soundness/`,
`../23-0545-consistency-*.md`): validating WP's byte-level memory model (`-wp-model bytes`) as a path to
verifying pointer-cast / CONTAINER_OF / intrusive-container code. Evaluating `bytes` at scale surfaced
robustness/precision defects that block or distort that evaluation; each patch here fixes one, with a
filed report + reproducer under `../bugs-to-report/`.

We carry them because **adopting `bytes` (even opt-in, per cast-heavy unit) requires it to not abort on
ordinary kernel code**. Until the fixes land upstream, every `bytes` run in this project assumes them.

## Pinned version

- **Frama-C 34.0 (Selenium)**, opam switch `framac-coq8` (OCaml 5.4, Why3 1.8.2, Alt-Ergo 2.6.4 and
  Coq 8.20.1, both pinned; Z3 as opam installs it, not pinned), as the `frama-c-sdk` builds it. The
  diffs are generated against the release archive `frama-c-34.0-Selenium.tar.gz` and apply with
  `git apply`, without fuzz. Each patch header starts with a "Frama-C 34.0" paragraph (what the port
  changed, and what was run on 34.0), then keeps the 32.1 record as it was written: its paths and line
  numbers are those of 32.1. Some 32.1 headers name Alt-Ergo 2.6.3 and Z3 4.13.3: the versions of the
  campaign that measured them.
- **The 34.0 layout.** 34.0 moved the sources: `src/kernel_internals/` is `src/kernel/internals/`,
  `src/kernel_services/` is `src/kernel/services/`, `src/libraries/` is `src/lib/`, and WP's
  `src/plugins/wp/*.ml` is `plugins/wp/src/` (its `share/` and `doc/` are `plugins/wp/share/` and
  `plugins/wp/doc/`). The table below names the files in the 34.0 layout. The installed share keeps its
  layout (`<share>/wp/why3/frama_c_wp/cbits.mlw`, `<share>/wp/coqwp/`).
- **0012 has a second hunk since 34.0**, in `plugins/wp/src/wpRTE.ml`: from 33.0 on, `-wp-rte` no longer
  generates the `function_pointer` guard (`Skipped RTE guards: invalid function pointer calls`), and the
  hunk restores it (decision D4 of the migration plan).
- **0016, 0017, 0018 and 0019 have no 32.1 record.** They were written for 34.0 (2026-12-25,
  2026-12-27 and 2026-12-28): their headers have only the 34.0 record.
- **The port to 34.0 was verified with the reproducers of the drafts** (one per patch,
  `sdks/frama-c-sdk/tests/cases/patches/` of the auto-wp repository), not with the evidence bundles the
  32.1 headers cite, which are not in this repository. The Frama-C 32.1 patch set is the one of the tag
  `v0.11.0` of auto-wp.

## Patches

| # | file | component | what it fixes | upstream status | upstream reference | drop when |
|---|---|---|---|---|---|---|
| 0001 | `0001-membytes-unknown-size-array-sizeof.patch` | `plugins/wp/src/MemBytes.ml` | `-wp-model bytes` aborts with a **fatal internal error** (`Failure: Sizeof unknown-size array`) on extern / flexible / linker-section arrays; `protected_sizeof_object` doesn't guard the unknown-size `C_array` case that `Ctypes.sizeof_object` raises on. Degrade like `MemTyped` (max_int / recoverable `Warning.error`). Compilation-only, no new axiom. | not submitted — report at `../bugs-to-report/wp-cast-region-soundness/REPORT-membytes-sizeof.md` | - | `-wp-model bytes` no longer aborts on `extern int tbl[]; int *g(void){ return &tbl[0]; }` |
| 0002 | `0002-cabs2cil-gnu-zero-length-array-non-final-field.patch` | `src/kernel/internals/typing/cabs2cil.ml`, `src/kernel/services/ast_queries/cil.{ml,mli}` | A **GNU zero-length array** (`T x[0];`) in a **non-final** struct field is hard-rejected as if it were a C99 flexible array member (`T x[];`), aborting the whole TU at parse time. `cil.ml:6052` folds the two constructs together; `cabs2cil.ml:5134` then applies the C99 final-position rule to both. Adds `Cil.has_unsized_flexible_array_member` (only `TArray(_,None)`) and uses it as the guard, leaving `has_flexible_array_member` byte-for-byte unchanged. A **true** non-final C99 `[]` is still rejected. Typing-stage acceptance widening only, no new axiom. | not submitted — report at `../bugs-to-report/frama-c-frontend-fam-non-final-field/README.md` | - | a GNU `T x[0];` in a non-final field is accepted under a GCC machdep |
| 0008 | `0008-dyncall-structured-calls-binding.patch` | `src/kernel/services/ast_queries/dyncall.ml` (independent of 0001-0007; ported unchanged from the strongSwan campaign patch set) | `//@ calls` cannot bind an indirect call that CIL hoists out of an `if` condition with `&&`/`\|\|` or out of a cast/expression statement (`x = (u32) o->get_spi(o)`) at function top level; the unbound call is `WritesAny` in WP and havocs ALL memory incl. ghosts and non-address-taken locals (blocks strongSwan G1 build_r/process_i). Inside a `{}` block the stock rule over-binds (earlier siblings, then-branch, loop body: G19/G20 product split, x509 DBG2 mis-bound). **Fix:** a `calls` annotation on an If/Block/UnspecifiedSequence binds the indirect calls of its sub-tree, on a Loop only the CIL-hoisted condition prefix; innermost annotation wins (a nested annotated statement keeps its own calls). **Soundness:** binding selection only -- every bound call still gets its `call_point` goal and the listed targets' preconditions are checked; unbound calls keep stock havoc-any; nothing new is assumed (option (b) "havoc ~call:true for unbound calls" deliberately not taken). **Twins** (`strongswan-analysis-acsl/units/planeH-G1/r6/`, stock vs patched): pos 1/7 -> 9/9 (local K + ghost A survive); neg_ghost (target assigns gh) A still fails; neg_ptr (target writes k via &k) K still fails; wrong target list -> call_point fails; g19 per-call single-target lists; loop condition-only binding without `loop unfold`. Build: out-of-place `/project/framac-src-p0008`, wrapper `units/planeH-G1/r6/frama-c-p0008`. | not submitted -- reports at `../bugs-to-report/wp-unbound-call-havoc/`, `../bugs-to-report/wp-callpoint-ignores-wp-prop/` | - | upstream binds a `calls` annotation to the indirect calls hoisted out of a cast or an `if` condition (0013 is rebased or dropped with it) |
| 0009 | `0009-wp-refusage-init-const-alias.patch` | `plugins/wp/src/Factory.ml`, WP manual | **Soundness.** With default options a global whose address is taken only in a `const` global's initializer (`int * const p = &x;`) was modelled by value while `-wp-init-const` assumed `p == &x`, so `*p = 1` never reached `x` and a false `ensures x == \old(x)` proved. Initializer aliasing (RefUsage `u_init`) is now merged whenever `-wp-init-const` is on (spec alternative (b)); manual default of `-wp-alias-init` corrected. Moves variables to the heap only, no axiom. Bundle false claims (typed, +cast, ghost const, const aggregate, array decay) all unproved; `t1c`/`t1` 2/3 -> 3/3. | spec `wp-refusage-init-alias-unsound` (strongSwan campaign) | - | the false `ensures x == \old(x)` of the draft's reproducer is no longer proved with default options |
| 0010 | `0010-wp-refusage-byvalue-global-frames.patch` | `plugins/wp/src/RefUsage.ml` | **Soundness.** A callee frame `assigns {*p \| void **p}` (or `assigns *gp` with `gp = &g` stored elsewhere) was applied to the heap only, so a caller modelling global `g` by value proved `g` unchanged (false). Now (1) a global whose address is taken in any function's code is by-address everywhere, (2) a function calling (directly or via `calls`) a callee whose assigns has a set comprehension models all its globals by address. Per-chunk havoc keeps unrelated-type globals (`int h`) and locals. Moves variables to the heap only, no axiom. `unsound.c`/`proto.c`/`byname.c`/new `gen_gp.c`: false `keep` now unproved; controls unchanged. | spec `wp-byvalue-global-comprehension-frame` | - | the false `keep` assertions of the draft's two reproducers are no longer proved |
| 0011 | `0011-wp-void-pointer-stride.patch` | `plugins/wp/src/ctypes.{ml,mli}`, `CodeSemantics.ml`, `LogicSemantics.ml` | **Soundness.** `-wp-model bytes` shifted GNU `void* + k` by 4k bytes (`void` stood for `int`) and Qed proved C-false equalities and an out-of-bounds validity. New `Ctypes.object_of_stride` (1-byte object for `void` when `sizeof(void)==1`) used only for pointer strides/extents. Typed/+cast unchanged (1 cell per scalar). `twin_stride` bytes: false checks unproved, true checks Valid; `twin_r6` bytes 3/5 -> 5/5; new out-of-bounds negative unproved. | spec `wp-bytes-void-pointer-arith` | - | under `-wp-model bytes`, `(char*)(p+1) == (char*)p + 4` for a `void *p` is no longer proved |
| 0012 | `0012-wp-valid-function.patch` | `plugins/wp/src/LogicSemantics.ml`, `wpRTE.ml` | `\valid_function` was "not yet implemented" (RTE `function_pointer` goals Degenerated). Translated as `(/\ is_function_k(&f) for declared f of compatible type) -> is_function_k(t)` with an uninterpreted per-type predicate: equivalent in the intended model in any polarity, open-world as a hypothesis. `twin_lever` 7/8 -> 8/8 (typed, +cast); NULL / incompatible function / data object / hypothesis-only negatives stay unproved. Since 34.0 the patch also keeps `-wp-rte`'s `function_pointer` guard (`wpRTE.ml`), which stock 33.0 and later skip. | spec `wp-valid-function-unsupported` | - | WP translates `\valid_function` (no "not yet implemented") |
| 0013 | `0013-dyncall-per-call-targets-if-condition.patch` | `dyncall.ml`, `cil.{ml,mli}`, `cabs2cil.ml` (on top of 0008) | `calls` binding: (a) a listed target is a case of a call only if its function type is compatible with the call's (strict return type); a call with no fitting target stays unbound with a warning (fixes the `has no result` abort, the ill-typed Why3 task and wrong bindings of multi-call statements); (b) cabs2cil marks condition-evaluation statements (`fc_condition` stmt attribute, not printed) so an annotation on an `if` binds only its condition's calls, not the branches'. Binding selection only: call_point disjunctions only shrink, unbound calls keep havoc-any. Multi-call twin: abort -> 10/10; if-twin: no Doomed, `ctl_inner` 13/13. | specs `wp-calls-multi-indirect-statement`, `wp-calls-malformed-vc`, `wp-calls-if-binds-nested` | - | a statement with two indirect calls and `calls log_m, get_m` no longer aborts, and an `if` annotation binds its condition only |
| 0014 | `0014-libc-strndup-bounded-read.patch` | `share/libc/string.h` | `strndup` required a NUL-terminated string; it now requires `valid_read_nstring(s, n)` (n readable initialized bytes, or a string) and its `\from` reads `s[0 .. strnlen(s,n)-1]`. Postconditions and logic `strnlen` unchanged. `strndup_slice` 2/3 -> 3/3; short / uninitialized negatives unproved. | spec `wp-libc-strndup-requires-string` | - | the libc contract of `strndup` requires `valid_read_nstring(s, n)` or weaker |
| 0015 | `0015-cabs2cil-gcc-atomic-n-bitscan-const-alignof.patch` | `src/kernel/internals/typing/cabs2cil.ml`, `src/kernel/internals/parsing/clexer.mll` | Zephyr frontend gaps (found in the Pouch cc campaign, 2026-12-11; pouch: 15/18 units blocked at parse). (1) GCC type-generic `__atomic_{load,store,exchange,compare_exchange}_n`, pointer forms `__atomic_store`/`__atomic_compare_exchange`, and `__atomic_fetch_OP`/`__atomic_OP_fetch` are typed by the pointee T of the first argument as GCC does (T *ptr, T values, T *expected, result T) and elaborated into their sequential effect (statement expression, no `_N` builtin, no pointer cast, no contract; fetch/op arithmetic in the unsigned type of sizeof(T)); rejected: T not integral/pointer, sizeof(T) not 1/2/4/8, `expected` not T*, weak flag not 0, volatile T needing a temporary. Removes the 32-unit `atomic_builtin.h` incompatible-types-call/int-conversion warnings. (2) `__builtin_clz/ctz{,l,ll}` folded in integer constant expressions only, only for a nonzero in-range constant (machdep widths); clz/ctz(0), runtime or out-of-range args still hit "Call in constant"; their arguments are elaborated as constants there so a `?:` on `sizeof` folds. (3) `__alignof` = `__alignof__` under GCC machdeps (MSVC unchanged). No axiom, no contract. pouch sweep 3/18 -> 18/18, also without `-D__alignof=__alignof__`; merged sweep 37/37 with no atomic warning; WP smoke atomic_cas/get/add 41/41, attack 4 goals fail. | not submitted | - | the three reproducers of the draft parse under a GCC machdep |
| 0016 | `0016-cabs2cil-gcc-overflow-builtins.patch` | `src/kernel/internals/typing/cabs2cil.ml`, `share/libc/__fc_gcc_builtins.h` | **Soundness** (spec `design/frama-c-builtin-add-overflow.md`, draft `design/frama-c-upstream/0016.md`). GCC's type-generic `__builtin_{add,sub,mul}_overflow(a, b, res)`: with Frama-C's libc, the `_Generic` macros of `__fc_gcc_builtins.h` dispatch on the type of `a` alone, so with mixed types stock 34.0 proves a flag GCC does not compute (`int`+`int` into `long`: `\result == 1` proved, GCC gives 0); without it (the kernel case) the name gets an implicit prototype and a default `assigns`, and a second type combination in the same unit is converted to the first one's prototype (a FALSE "`*q` unchanged" proved). Under a GCC machdep, cabs2cil elaborates the three arguments once, checks them as GCC does (User Error otherwise, in GCC's words), and calls `__fc_OP_overflow_KA_KB_KR(KA a, KB b, KR *res)` (promoted operand kinds, pointee kind), declared once per unit with a generated contract over mathematical integers: `\valid(res)`, `terminates \true`, `exits \false`, `assigns \result, *res \from a, b`, `\initialized(res)`, `*res == (KR)(a OP b)` and the flag `\result == 0` exactly when `a OP b` is in the range of KR. The three macros leave the header (its 18 typed builtins stay). Any binding of a generic name other than `_Bool name()` is refused, and so is a declaration of a generated name that differs from the generated one. The contract is trusted (it is GCC's definition, not proved from C); it is checked against GCC by the differential grid. Verified on 34.0 (OCaml 5.5.2, Alt-Ergo 2.6.4, Z3 4.13.3): the four reproducers, the positives under six configurations, the refusals and declarations, and the differential grid against GCC 15.2.0: `gcc_x86_64` 29 781 cases, 148 905 / 148 905 goals proved; `gcc_x86_32` 29 709 cases, 148 545 / 148 545 (36 files each, at most 285 s and 216 MiB per file; see the header). One symbolic goal stays unproved (the `%` form `s_b0_mod`, 60 s, both provers): a record, the contract form is proved. The reduced `table_size()`: without `ALIGN` proved (`s_table_bytes`); with the kernel's `ALIGN` 21/22, `aligned` unproved (the bitwise `& ~7`, outside 0016). Not run: the SDK's whole test suite in a workshop (only its 0016 section). | not submitted | - | `p0016b.c` (`int`+`int` into `long`) and `p0016d.c` (two combinations, no libc) give GCC's flag and value on stock Frama-C |
| 0017 | `0017-asm-contracts-empty-template-copy.patch` | `src/kernel/internals/typing/asm_contracts.ml` | An extended `asm` statement whose templates are all empty emits no instruction, so its tied output holds its input's bits; stock 34.0 gives it a generated contract (`-asm-contracts`, the default) whose unbounded range for a pointer input stops WP ("Invalid infinite range") when the function has an `assigns`, or, under `-no-asm-contracts`, lets it write everything, so no frame fact is proved past it (spec `design/compiler-level-trust.md` §3.4, draft `design/frama-c-upstream/0017.md`). A second code transformation, before the asm contracts and whatever `-asm-contracts` says, rewrites one output `"=r"` tied to one input `"0"` into `out = (To)in;` and one output `"+r"` with no input into nothing, with a feedback message (`empty assembly template: rewritten as an assignment` / `as no operation`), only for two integer types of the same kind, two pointers, or a pointer and an unsigned non-`_Bool` integer of a pointer's size, the output at most a pointer's size; never for `asm goto`, a clobber other than `"cc"`, a statement contract, a `volatile` or bit-field operand, an enum, a float or an aggregate. Nothing is generated or assumed. Verified on a reduced build of 34.0 (see the header): the reproducer's frame proved and its twin not, the refused pairs keep the `asm`. | not submitted | - | upstream treats an empty template with tied operands of one size as a copy: `p0017a.c` proves `frame` on stock Frama-C with `-no-asm-contracts` |
| 0018 | `0018-rte-signed-div-guard.patch` | `plugins/rte/src/options.ml`, `options.mli`, `visit.ml` | Under `-no-warn-signed-overflow` stock 34.0 also drops the guard of a signed `INT_MIN / -1` (and `%`), which no compiler flag defines (`-fwrapv` defines `+`, `-`, `*`, unary minus and `<<`; the division traps on x86 and AArch64 returns a value): a wrap-mode run of `design/build-dialect.md` would prove a function that traps. The patch adds the RTE option `-rte-signed-div-guard`, off by default: with it, the guard is generated whenever division is annotated (`-rte-div`, the default), whatever `-warn-signed-overflow` says. No stock option changes its effect, so no stock oracle changes; a build without the patch rejects the option (spec `design/build-dialect.md` §3.7, Q4; draft `design/frama-c-upstream/0018.md`). See the header for what was built and run. | not submitted | - | upstream keeps the guard of `INT_MIN / -1` under `-no-warn-signed-overflow`: `sdks/frama-c-sdk/tests/cases/dialect/div.c` gives the `signed_overflow` goal of `dv` with `-no-warn-signed-overflow` alone |
| 0019 | `0019-populate-spec-warn-builtins.patch` | `src/kernel/internals/typing/populate_spec.ml` | A builtin Frama-C declares itself (the builtin tables, a typed instance, the special builtins, `FC_BUILTIN`) with no body gets generated `exits`, `assigns` and `terminates` like any declaration, but stock 34.0 prints no `annot:missing-spec` warning for it, and the print never shows a builtin's specification: no output of a run says whether a written contract reached the proof (spec `design/compiler-level-trust.md` §3.3 rule 5, draft `design/frama-c-upstream/0019.md`). One condition: the warning is withheld for a definition only, so it fires exactly when a clause is generated, with the stock text. A message only: nothing generated, assumed or proved changes. Verified on a build of 34.0 (see the header): a builtin called with no contract, or under a contract the preprocessor removed (`#if 0`, `#define`/`#undef`, an empty macro, an include guard), gets the warning; one under a complete contract, an elaborated one and the `va_*` builtins do not. | not submitted | - | upstream warns when it generates the clauses of a body-less builtin: `sdks/frama-c-sdk/tests/cases/print/builtin-nospec.c` gives the `missing-spec` warning on stock Frama-C |

Patches 0009-0014 implement the strongSwan campaign's WP improvement specs (`spec-to-do/`,
evidence bundles in `bugs-to-report/`); 0008 is ported unchanged from that campaign's patch set,
0013 builds on it. 0003-0007 of that set (frontend widenings for strongSwan) are not needed here.

Each patch carries its own rationale + verification in its header (`git`-style `From:/Subject:` block).

**The two last columns.** *Upstream reference* is the Frama-C issue or merge request, `-` until one
exists. *Drop when* is the upstream behaviour that makes the patch unnecessary: check it with the
reproducer of the draft `design/frama-c-upstream/<nnnn>.md` (auto-wp repository) on the new release,
then delete the patch. On 2026-12-14 none of these was fixed in Frama-C's `master` (35~dev), by
reading its source, nor in 34.0, by running the reproducers on the stock `34.0-beta` image; the drafts
give the detail.

### Unnumbered directories

`apply.sh` applies only `0*.patch`. Four directories hold work that is applied another way, or
not at all. The patch files of the first two are part of the identity stamp
(`bin/framac-identity.sh`), with `apply.sh` and `0*.patch`; this README is not.

| directory | what it holds | applied by | upstream status | upstream reference | drop when |
|---|---|---|---|---|---|
| `cabs2cil-c23-auto/` | `cabs2cil.ml`: C23 `auto` type deduction, `return` of a void expression in a void function, `offsetof` with a runtime array index | the build recipe (`bin/fetch-sources.sh`, the `frama-c-sdk`), with `git apply` after the numbered patches | not submitted; draft `cabs2cil-c23-auto.md` | - | the three reproducers of the draft parse on stock Frama-C |
| `wp-cbits-bound-lemmas/` | ten axioms in `cbits.mlw`: four bound lemmas for `land`/`lor`, each realised in Coq from a `Zbits` theorem, and six proved over `Z` (the nilpotence lemmas `land_lnot_zero(_bis)`, the mask lemma `land_to_uint32_mask`, the mask partition `land_lor_partition{,_u32,_u64}`; `_Z.v` files checked by the SDK test `cbits-z-proofs`); the admission rule is in its README | the build recipe (`bin/fetch-sources.sh`), on the source tree; its own `apply.sh` patches an installed share | not submitted; draft `wp-cbits-bound-lemmas.md` | - | upstream `cbits.mlw` states these facts (the four bounds are theorems of `Zbits.v`; for the nilpotence the `Zbits` theorem is about another definition of `lnot` than Why3's) |
| `macsl/` | macsl's port to Frama-C 34.0 (`0001-frama-c-34.0.patch`), applied to the macsl checkout of the pinned commit, not to Frama-C | `bin/fetch-sources.sh`, with `git apply`, after `git checkout $MACSL_COMMIT` | not a Frama-C patch; macsl has no branch for 34.0 | - | `canonical/macsl` has a commit for 34.0: pin it and delete the directory |
| `lsl-mul-pow2-regression/` | the record of a regression caused by stating `lsl x n = x * 2^n` globally, and the opt-in that replaced it (`mitigation-1-optin/`: on 34.0 a header, `shift_optin.h`; the 32.1 driver is refused by 34.0) | per unit, with `-wp-library` and `-include shift_optin.h` | not an upstream defect: no report | - | upstream gives SMT solvers the link between `<<` and `*`, or the units that load the driver no longer need it |

## Specs not implemented here (scoped notes)

From the strongSwan campaign's WP improvement specs (`spec-to-do/`). Each note says what is
missing and the smallest sound next step.

- **Allocation model: items 2, 6, 13, 14** (`wp-loop-assigns-fresh-block`, `wp-freeable-unsupported`,
  `wp-assigns-fresh-alloc-exemption`, `...-malloc-freshness-loop-invariant`). Not started; too large
  for one session. `\fresh`/`\freeable`/`\allocable` cannot be translated soundly while the
  allocation table `T_alloc` is the same before and after a call: as hypotheses they contradict
  the table (`malloc`'s `\fresh` would assume `alloc(b) = 0 /\ alloc(b) >= n`). A sound design needs,
  in one change: (1) a call rule that havocs `T_alloc` at the bases named by `allocates`/`frees`
  (all other bases keep their size), (2) "not allocated before" taken only from an assumed `\fresh`,
  never from `allocates` alone, (3) `frees` setting the base to 0 (so `free(m); a = malloc(n)` may
  reuse `m`'s base), (4) a per-base `dyn` attribute for `\freeable`, false for globals, formals,
  locals and literals, (5) a loop rule that havocs `T_alloc` with a frame keeping every base
  allocated at loop entry unless freed, (6) a byte-to-cell size rule for `void*` results in
  MemTyped, (7) `\fresh` as a goal stated on two tables (`A_pre[base] = 0`). The spec's negative
  tests (review notes a, b, e, g of item 2) are the acceptance gate.
  Until it exists, auto-wp's interim rule is one person-accepted `allocator` row per allocator and
  a checked instance per call site (`design/wp-allocation-freshness.md`, rule C-V13 of
  `bin/cc-lint.sh --overlay`; `frama-c-internals/references/wp-allocation-notes.md`).
- **Item 5** (`wp-smoke-vcgen-stall`): root cause not located (no profile); needs a profile of
  `twin8n.c` before any change.
- **Items 3, 8** (`wp-typed-malloc-cast-separation`, `tbarray-r3-memcpy-pointer-copy`): Typed/+cast
  keep one table per C type; a sound fix needs writes through a byte view to havoc the other
  tables at the same addresses (the link item 4's spec calls missing). Not designed here.
- **Item 4** (`wp-typed-cast-local-charview-validity`, soundness): not shipped. A tried fix
  (Typed+cast: block size of a non-byte-celled object only bounded from below, so the char view
  of a `uint16_t` local is no longer refuted) removes the false `!\valid((unsigned char*)&len+1)`
  and the vacuous `\false` after the call, but the spec's negative test 4 (`len == 5` after a
  callee writes its bytes) still proves (also on stock): Typed+cast keeps `uint16_t` and byte
  values in separate tables. Needs the byte/typed-table link of items 3 and 8.
- **Item 10** (`wp-assigns-default-path`): not shipped. The spec's lead (the `switch` state
  omits the default branch's memory domain, `cfgWP.ml` `switch`) was tried and does not change
  the result (still 15/16); root cause not found.
- **Item 9** (`tbmsg13-r7-label-old-in-callee-post`): P4, nothing waiting; not attempted.

## Apply

```sh
# point at your framac-src checkout (default: ../framac-src)
FRAMAC_SRC=../framac-src ./apply.sh            # applies, then checks each patch is in the tree
FRAMAC_SRC=../framac-src ./apply.sh --check    # leaves the tree as it is; exit 1 on a conflict
FRAMAC_SRC=../framac-src ./apply.sh --verify   # exit 1 unless every patch is in the tree
```
or by hand, from the Frama-C source root, as `apply.sh` does (`pwd -P`, not `$PWD`: under a
symbolic link git would find the enclosing repository and apply nothing), then check each one:
```sh
cd framac-src
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
for p in /path/to/frama-c-patches/0*.patch; do
    GIT_CEILING_DIRECTORIES="$(dirname "$(pwd -P)")" git apply "$p"
done
for p in /path/to/frama-c-patches/0*.patch; do   # each must reverse exactly: exit 0
    GIT_CEILING_DIRECTORIES="$(dirname "$(pwd -P)")" git apply --check --reverse "$p" || echo "NOT APPLIED: $p"
done
```

**Never a bare `git apply` inside a git repository.** A generated project is one, and its
`framac-src` is a subdirectory: run from there, `git apply` skips every path of a `diff --git`
patch (all of ours) as outside the directory, and exits 0 having changed nothing.
`GIT_CEILING_DIRECTORIES` set to the tree's parent stops git's search for a repository, so it
patches the tree as GNU `patch` would. `apply.sh` and `bin/fetch-sources.sh` do so for every
`git apply`, and `fetch-sources.sh` writes the stamp `.awp-patches.sha256` only after
`apply.sh --verify` (each patch, the C23 one included, reverses exactly in a scratch copy) and
the checks of the `cbits` lemma and the `Cbits.v` realization. Until 2026-12-15 they did not, and
a `bin/fetch-sources.sh` run at the root of a generated project stamped an unpatched tree. The
SDK was not affected: its tests run a reproducer of each patch (`sdks/frama-c-sdk/tests/cases/patches/`).

## Rebuild after applying (IMPORTANT)

WP is a **dynamically-loaded plugin**: `dune exec frama-c` alone does **not** relink it after a `.ml`
edit — it keeps running the stale plugin. Use:
```sh
cd framac-src
eval $(opam env --switch=framac-coq8 --set-switch)
dune build @install            # required: relinks the dynamic plugin
dune exec --root . -- frama-c -wp -wp-model bytes ...
```
Tell that you're on a stale plugin: an error backtrace cites the *old* line numbers even though you
inserted lines. To drive an overlay's `verify.sh` (which calls bare `frama-c`) with the dev build, put a
PATH shim ahead: a `frama-c` script that execs `dune exec --root <framac-src> -- frama-c "$@"`.

## Rebasing onto a new Frama-C release

1. `opam source frama-c.<newver> --dir=framac-src`.
2. For each patch: `git apply` (or `patch -p1`, then read every fuzzed hunk: in the 34.0 port one landed
   in the wrong match arm); on reject, port the hunk by hand to the new code
   (the patch header says exactly which function and why).
3. Re-run the verification that justified it (see each patch's `Verified` section and the linked report)
   — e.g. for 0001: the minimal repro `extern int tbl[]; int *g(void){ return &tbl[0]; }` must no longer
   abort under `-wp-model bytes`, and `mem_slab.c` must complete.
4. If the defect is fixed upstream in `<newver>`, **delete the patch** and note it here.
