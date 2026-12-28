# Draft reports for Frama-C

One draft per patch carried in
[`templates/c/tools/frama-c-patches/`](../../templates/c/tools/frama-c-patches/README.md).
**None is filed.** Nothing here has been sent to Frama-C, and whether and
when to file is the maintainer's decision. When a report is filed, its
link goes into the "upstream reference" column of the patch table.

The drafts live here, not next to the patches: everything under
`templates/c/tools/frama-c-patches/` is copied into each generated project
and into the `frama-c-sdk`.

| Draft | Defect | Class |
|---|---|---|
| [0001](0001.md) | WP, `-wp-model bytes`: internal error on an unknown-size array | crash (robustness) |
| [0002](0002.md) | Frontend: a GNU zero-length array in a non-final field is rejected as a flexible array member | frontend (valid GNU C rejected) |
| [0008](0008.md) | `calls` cannot bind an indirect call that CIL hoists out of a cast or an `if` condition | precision (annotation cannot be used) |
| [0009](0009.md) | WP proves a false postcondition when a `const` global is initialised with the address of another global | **soundness** |
| [0010](0010.md) | WP keeps a by-value global unchanged across a callee whose `assigns` may write it | **soundness** |
| [0011](0011.md) | WP, `-wp-model bytes`: GNU `void *` arithmetic uses a 4-byte stride and proves false facts | **soundness** |
| [0012](0012.md) | WP: `\valid_function` is not implemented, so the RTE `function_pointer` goal can never be proved | missing feature |
| [0013](0013.md) | `calls` with several indirect calls in one statement: WP aborts with "has no result" | crash, and wrong bindings |
| [0014](0014.md) | libc: `strndup` requires a C string, although it reads at most `n` bytes | libc contract too strong |
| [0015](0015.md) | Frontend: GCC `__atomic_*_n` builtins, `__builtin_clz*` in constant expressions, and `__alignof` | frontend (valid GNU C rejected) |
| [0016](0016.md) | Frontend and libc: GCC's type-generic `__builtin_{add,sub,mul}_overflow` get a wrong flag for mixed types with the libc, no semantics without it | **soundness** |
| [0017](0017.md) | Kernel: a generated contract for an empty-template `asm` that WP refuses; no way to treat a tied empty template as a copy | crash (robustness), and precision |
| [0018](0018.md) | RTE: `-no-warn-signed-overflow` also drops the guard of `INT_MIN / -1`, which no compiler flag defines | **soundness** (of a use) |
| [0019](0019.md) | Kernel: a builtin with no body gets generated clauses and no `missing-spec` warning | diagnostics (a hidden assumption) |
| [cabs2cil-c23-auto](cabs2cil-c23-auto.md) | Frontend: C23 `auto`, `return` of a void expression, `offsetof` with a runtime index | frontend (C23 and GNU C rejected) |
| [wp-cbits-bound-lemmas](wp-cbits-bound-lemmas.md) | WP: the `cbits` theory gives SMT solvers no bound for bitwise and, or, not, and no link between `<<` and `*` | prover incompleteness |

0009, 0010, 0011 and 0016 are the soundness defects: stock Frama-C 32.1
(34.0 for 0016) reports a false property as `Valid`. The others are crashes, valid code refused by
the frontend, missing features or lost precision.

`lsl-mul-pow2-regression/` has no draft: it records a regression of a
lemma of ours, described in
[wp-cbits-bound-lemmas](wp-cbits-bound-lemmas.md).

## How each draft was checked (2026-12-14)

- **Stock 32.1.** Every reproducer was run in the image
  `framac/frama-c:32.1` at the digest pinned in `tests/e2e/run.sh` until
  2026-12-15 (`sha256:4f0b7a2b…`; the e2e check is on 34.0 since), with
  bubblewrap as that script does (`fc_run`). The outputs in the drafts are
  copied from those runs. The image has Alt-Ergo 2.5.4 and no Z3.
- **Upstream `master`.** The source of `f796548e` (`VERSION` 35~dev, committed 2026-12-11) was read for the code each
  patch changes. It was not built: "not fixed" means the defective code is
  still there, not that the reproducer was run on it. Run it on a current
  build before filing.
- **The patched build.** Not run for these drafts. The figures "stock to
  patched" in the patch headers come from the campaigns that wrote the
  patches.

A reproducer is the smallest file that showed the defect here; the patch
headers cite larger bundles (`bugs-to-report/…`) that are not in this
repository.
