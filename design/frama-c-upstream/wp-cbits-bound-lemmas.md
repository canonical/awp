# wp-cbits-bound-lemmas: WP: the `cbits` theory gives SMT solvers no bound for bitwise and, or, not, and no link between `<<` and `*`

- **Status:** draft. Not filed; nothing has been sent to Frama-C.
- **Class:** prover incompleteness
- **Affected version:** Frama-C 32.1 (Germanium), reproduced on the stock
  image `framac/frama-c:32.1` (digest `sha256:4f0b7a2b…`, pinned in `tests/e2e/run.sh` until 2026-12-15;
  Alt-Ergo 2.5.4, no Z3).
- **Upstream `master`:** not fixed, as far as reading goes. `plugins/wp/share/why3/frama_c_wp/cbits.mlw` has changed a lot since 32.1 (156 lines added) but states none of these facts: no `land x y <= x`, no `x <= lor x y`, no `land x (lnot x) = 0`, no `lsl`/multiplication lemma. Checked by reading the source of
  `f796548e` (`VERSION` 35~dev, committed 2026-12-11); `master` was not built or run.
- **Patch carried here:** `templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/` (`cbits.mlw.patch`, `Cbits.v.realization`): seven axioms (ten since the mask partition, below). Six (`land_le_l`, `land_le_r`, `land_lnot_zero`, `land_lnot_zero_bis`, `lor_ge_l`, `lor_ge_r`) were realised in Coq from a `Zbits` theorem each (since 2026-12-29 four are: `land_lnot_zero` and `land_lnot_zero_bis` are proved over `Z`, in `land_lnot_zero_Z.v` and `land_lnot_zero_bis_Z.v`, because Why3's `lnot x` is `-x-1` and that of `Zbits.land_lnot_nilpotent` is `lxor (-1) x`, equal only by `Zbits.lnot_zlnot_equiv`: one `apply` did not give the axiom); the seventh, `land_to_uint32_mask` (`is_uint32 m -> land (to_uint64 z) m = land z m`), had no machine-checked proof (it is proved over `Z` since 2026-12-27, below) and is not part of what this report would propose (corrected 2026-12-15: the draft said six). With the patch, `a & ~a == 0` is proved for an `int a` but still times out for an `unsigned a`, where WP writes `~a` as `to_uint32(lnot a)` (measured on the 32.1 SDK, 2026-12-15). The shift fact (`lsl x n = x * 2^n` for `0 <= n`) is kept apart, in `templates/c/tools/frama-c-patches/lsl-mul-pow2-regression/mitigation-1-optin/`, loaded per unit with `-wp-driver`: stated globally it made an unrelated goal time out. That directory records a regression of this local lemma, not an upstream defect, and has no report of its own.
- **The mask partition (added 2026-12-27, `design/wp-cbits-mask-partition.md`):** three more
  axioms, `land_lor_partition` (`a + b = -1 -> lor (land a x) (land b x) = x`) and
  `land_lor_partition_u32`, `_u64` (`0 <= a`, `0 <= b`, `a + b = 2^n - 1`, `is_uint<n> x`), the
  partition of an integer by a mask and its complement. Stock 34.0 has the all-ones mask
  identities for the widths 8 to 64 (`land_uint8_mask` … `land_uint64_maskbis`, `land_mask`) but
  no axiom that distributes `land` over `lor` and none of bit extensionality, so neither SMT nor a
  Coq script through WP (where `land` and `lor` are `Parameter`s) proves the partition. The
  three, and now `land_to_uint32_mask`, are proved over `Z` in a `_Z.v` file each (Coq 8.20.1,
  checked by `coqchk`); what this would propose upstream is the axioms with a realisation in
  `Cbits.v`, which those proofs do not provide (the link from coqwp's operators to `Z` is not
  machine-checked here). The reproducer is `sdks/frama-c-sdk/tests/cases/patches/partition.c`;
  it was not run, on stock 34.0 or on the patched SDK. The statement and translation rows are
  signed by a maintainer listed in the patch's `SIGNERS` file.

## Reproducer

```c
/*@ ensures and_le: \result <= a; */
unsigned and_le(unsigned a, unsigned b) { return a & b; }
/*@ ensures nil: \result == 0; */
unsigned nil(unsigned a) { return a & ~a; }
/*@ ensures or_ge: a <= \result; */
unsigned or_ge(unsigned a, unsigned b) { return a | b; }
/*@ ensures shl: \result == x * 256; */
unsigned shl(unsigned char x) { return (unsigned)x << 8; }
```

## Observed on stock 32.1

`frama-c -wp -wp-prover alt-ergo -wp-timeout 10 cbits.c` (exit 0):

```
$ frama-c -wp -wp-prover alt-ergo -wp-timeout 10 cbits.c
[wp] Warning: Missing RTE guards
[wp] 4 goals scheduled
[wp] [Timeout] typed_shl_ensures_shl (Qed 4ms) (Alt-Ergo)
[wp] [Timeout] typed_nil_ensures_nil (Qed 4ms) (Alt-Ergo)
[wp] [Timeout] typed_or_ge_ensures_or_ge (Qed 7ms) (Alt-Ergo)
[wp] [Timeout] typed_and_le_ensures_and_le (Qed 6ms) (Alt-Ergo)
[wp] Proved goals:    8 / 12
  Terminating:     4
  Unreachable:     4
  Qed:             0 (4ms-7ms)
  Timeout:         4
(exit 0)
```

Output trimmed: blank lines, the `Parsing` line, OCaml backtrace frames and `wp:pedantic-assigns` warnings are left out.

This is Alt-Ergo 2.5.4 alone, with a 10 s timeout: the stock image has no Z3.

## Expected

The four postconditions are proved. The facts are theorems of WP's own `Zbits.v`; `cbits.mlw` does not state them as lemmas.

## Soundness impact

None on stock. For the patch: the lemmas are sound only with their Coq realisation; the directory's README says the mechanical recompilation of the `coqwp` chain was still pending when it was written.

## Not verified here

The results with the patch applied (in the patch header) were measured in the campaign that wrote the patch, on a patched build with Alt-Ergo and Z3. They were not run again for this draft: only the stock behaviour was. Whether Z3 or a newer Alt-Ergo proves the four goals on stock 32.1 was not measured.
