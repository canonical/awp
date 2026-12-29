# wp-cbits-bound-lemmas — expose WP's bitwise bound/nilpotence lemmas to SMT

**Frama-C:** 34.0 Selenium (opam switch `framac-coq8`), ported 2026-12-15 from 32.1 Germanium: the
seven axioms it then had are unchanged (the three mask-partition axioms were added later); `cbits.mlw.patch` is regenerated against 34.0's
`plugins/wp/share/why3/frama_c_wp/cbits.mlw`, where they now follow the mask identities 34.0 adds
(`land_mask`, `land_uint8_mask` … `land_uint64_maskbis`); `Cbits.v.realization` is unchanged (34.0's
`coqwp/` is file for file that of 32.1). Verified on 34.0 (2026-12-15, Alt-Ergo 2.6.4 and Z3 5.1.0,
`-wp-timeout 10`): `cbits.c` of the frama-c-sdk tests (`a & b <= a`, `a <= (a | b)` on `unsigned`,
`a & ~a == 0` on `int`) is 6/9 on stock 34.0 (the three ensures time out) and 9/9 with the patch.
For an `unsigned a`, `a & ~a == 0` still times out with the patch (WP writes `~a` as
`to_uint32(lnot a)`, which the trigger of `land_lnot_zero` does not match). The text below is the
32.1 record. **Pairs with:**
`bugs-to-report/wp-bitwise-smt-incompleteness/` (filed item) and
`config/skills/frama-c-internals/references/bitwise-smt-trail.md`.
**Upstream status:** local; candidate for upstream (the lemmas already exist in `Zbits.v`).

## What & why
WP's `cbits` theory (`share/wp/why3/frama_c_wp/cbits.mlw`) axiomatizes `land`/`lor`/`lnot`
with AC + `0`/`-1` constants only — it does **not** expose the monotonicity/bound or
`land/lnot` nilpotence facts, so Alt-Ergo/Z3 reliably fail `(a&b)<=a`, `a&~a==0`,
`a<=(a|b)` (the `wp-bitwise-smt-incompleteness` gap). These facts are **already proven
theorems** in `share/wp/coqwp/Zbits.v`; they are simply not surfaced as Why3 axioms.

This patch adds them as `cbits.mlw` axioms (so Alt-Ergo E-matches them), each with a Coq proof
(so they are **sound, not bare axioms**): the four bounds are realised in `Cbits.v` from the
existing `Zbits` theorem, the two nilpotence axioms are proved over `Z` (see *Admission*; in
`Zbits.v` the theorem is about another definition of `lnot` than Why3's).

## Files
- `cbits.mlw.patch` — **ten axioms**: the 4 bound axioms (`land_le_l/r`, `lor_ge_l/r`),
  *realised* in `Cbits.v.realization`; the 2 nilpotence axioms `land_lnot_zero(_bis)`, the
  mask axiom `land_to_uint32_mask` and the three mask-partition axioms `land_lor_partition`,
  `land_lor_partition_u32`, `land_lor_partition_u64` (design/wp-cbits-mask-partition.md),
  *proved over `Z`* (see *Admission*).
- `land_lnot_zero_Z.v`, `land_lnot_zero_bis_Z.v`, `land_to_uint32_mask_Z.v`,
  `land_lor_partition_Z.v`, `land_lor_partition_u32_Z.v`, `land_lor_partition_u64_Z.v` — the
  proofs over `Z` (not applied, not in the identity stamp).
- `z-translation.tsv`, `zcheck-gen.py` — the translation table and the generator of the statement
  a `_Z` lemma must have (see *Admission*).
- `cbits.mlw.stock.sha256` — the sha256 of 34.0's `cbits.mlw`, the stock file the gate requires.
- `SIGNERS` — the logins that may sign a `compared` or `reviewed` cell (one login: the
  maintainer who signed the cells of the two tables).
- `coqwp-gate.sh` — tier 1 of the gate; `fetch-sources.sh` runs `coqwp-gate.sh --tier1` on the
  patched tree before it writes the stamp. It reads the patch whole (any text before the
  `--- ` header, or that is not a hunk, refuses it) and checks that the patched `cbits.mlw` is
  byte for byte what the hunks it read make of the stock file, and what GNU `patch` makes of it.
  The stock file is derived: the patched file with the patch reversed. Its sha256 must be the
  one pinned in `cbits.mlw.stock.sha256` (34.0's `cbits.mlw`), so a line that was in the tree
  before the patch, in a `--patch-tree` directory or an installed share, is refused too.
- **The SHIFT-class axiom `lsl_mul_pow2`** (`0<=n -> lsl x n = x * power 2 n`) closes the `byte<<k`
  signed-overflow class (crc16/xmodem/packet assembly). **It is NOT applied globally** — doing so
  regressed the shift-free ecdsa `loop_invariant_xform_preserved` goal (Alt-Ergo search-space
  enlargement; see the trade-off caveat below). Since **2026-07-14 it ships as OPT-IN mitigation M1**
  (`../lsl-mul-pow2-regression/mitigation-1-optin/`): a separate why3 theory pulled in per unit, for
  shift-heavy units only. On Frama-C 34.0 a unit opts in with the header `shift_optin.h`
  (`-cpp-extra-args="-include …/shift_optin.h"`) and `-wp-library=…/wp-library`; the 32.1
  `-wp-driver` file is refused by 34.0 (decision D6 of `design/frama-c-34-plan.md`). `apply.sh` now keeps the global `cbits` theory
  **lean** (and strips any stale global `lsl_mul_pow2` it finds).
- `Cbits.v.realization` — the realization Lemmas to merge into `coqwp/Cbits.v` (one-line
  `apply Zbits.{uint_land_range,uint_lor_inf}` for the 4 bounds; a comment that names the `_Z.v`
  file for each axiom proved over `Z`; a short rewrite derivation, in a comment, from
  `Zbits.lsl_pos + lsl_arithmetic_shift + two_power_nat_correct` for `lsl_mul_pow2`).

## Trusted base (decision D5 of `design/frama-c-34-plan.md`, revised by design/wp-cbits-mask-partition.md)
Of the ten axioms the patch adds, four are *realised* (`Cbits.v.realization`, one `apply` of an
admit-free `Zbits` theorem each; no tool compiles that proof: tier 2 is not possible on the switch,
and each statement is compared by a person, column `compared` of the axiom table: the four cells
are signed by a maintainer listed in `SIGNERS`). The six others are
*proved over `Z`*: `land_lnot_zero` and `land_lnot_zero_bis` (realised until 2026-12-29: their
`lnot` is Why3's `-x-1`, that of the `Zbits` theorem is `lxor (-1) x`, so they never had the
realised form, see the note under the axiom table), `land_to_uint32_mask` (D5's axiom, until
2026-12-27 an unproved axiom of the trusted base; its exception ends with the compiled
`land_to_uint32_mask_Z.v`), `land_lor_partition`,
`land_lor_partition_u32` and `land_lor_partition_u64`. For each, the SDK test `cbits-z-proofs`
compiles the `_Z.v` file with the switch's Coq 8.20.1, checks that the lemma is closed under the
global context, that its type is convertible to the statement `zcheck-gen.py` generates from the
axiom, and runs `coqchk -o` on it. **What is not checked:** that coqwp's `Cint.land`, `Cint.lor`,
`Cint.lnot`, `Cint.to_uint 64` and the `cint` predicates are the operators of `Z` the proof uses,
and that each entry of the translation table below is the `cint`/`cbits` definition it cites (each
row is signed in its `reviewed` cell by a maintainer listed in `SIGNERS`). A proof that WP reports with one of these
axioms among its hypotheses depends on that. See also `docs/limitations.md` of the auto-wp
repository.

**Not yet done (the lemmas do not ship until each is).**

- *Checked:* the six `_Z.v` proofs compile with Coq 8.20.1; the assumption check, the statement
  check and `coqchk -o` (recursive) pass on each; the fixtures of `cases/zcheck/` give their
  expected results; the patch applies to the `cbits.mlw` of the 34.0 release archive and the tier 1
  of `coqwp-gate.sh` is green on its `coqwp/` once the rows are signed.
- *Not run:* the WP checks of design/wp-cbits-mask-partition.md: the reproducer (§6.2), the
  negatives (§6.3) and the campaign form (§6.8), on the SDK's patched 34.0; the run of the same
  units on stock 34.0; the before/after comparison of §6.5 (Admission rule 5). They need a built
  34.0 SDK.
- *Signed:* every `compared` cell of a realised row and every `reviewed` cell of the
  translation table is signed by a maintainer listed in `SIGNERS`. The release path accepts only
  a signature `<login> <YYYY-MM-DD>` whose login is in `SIGNERS` and whose date is a real one,
  not after today; it refuses everything else (`PENDING-PERSON`, the state of a row no person has
  checked, included), naming the rows: `coqwp-gate.sh --tier1` (so `bin/fetch-sources.sh`
  writes no stamp), and the SDK test `cbits-z-proofs`. For a new row, a maintainer checks it, adds
  their login as a line of `SIGNERS` if it is not there and replaces the cell with that login and
  the date.
- *The §6.5 load to measure:* the trigger `lor (land a x) (land b x)` has three free variables under
  two associative-commutative symbols, and it is added three times (unbounded, `_u32`, `_u64`). An
  SMT solver matches it modulo AC against every `lor` of two `land`s of a goal: that is the kind of
  instantiation load that sent `lsl_mul_pow2` to opt-in (below). The §6.5 comparison measures it;
  if it costs goals or time outside the reproducer, the three axioms go opt-in the same way.

**Coq in banked runs.** These Coq checks run when the SDK is built and tested, never in a
campaign. A banked run (`bin/cc-insert.sh run`) refuses `-wp-prover` `coq`, `rocq`, `script` and
`tip` in version 1 (design/preprocessed-overlay.md, Q10; SDK test `ppov-coq-admitted`: a Coq script
that ends in `Admitted.` is reported proved by WP). The axioms above reach a campaign as Why3
axioms that Alt-Ergo and Z3 use; their Coq proofs are checked by the form of check Q10 names as
the sound one (the statement elaborated with no author byte, the proof loaded by `Require`, the
types compared by the kernel, `coqchk` as the verdict), on files of this directory, not on a
campaign's script.

## Admission
A fact enters the prover theories of the SDK only when all of these hold. Each rule names what
checks it.

1. **A statement over the integers of the Why3 theory**, true for every integer value of its
   variables (two's complement of unbounded width for negative values, as `Zbits` and `Z` define
   the operators). The predicates and conversions of `cint` over `int` (`is_uint32`, `is_uint64`,
   `to_uint64`, …) may appear; a C type may not. *Checked by:* the reviewer of the patch, and the
   proof of rule 2.
2. **A Coq proof, in one of two forms** (column `form` of the axiom table).
   - *realised*: a lemma of `Cbits.v.realization` whose proof is one `apply` of a named, admit-free
     `Zbits` theorem, after at most one `rewrite Zbits.land_commut` or `rewrite Zbits.lor_commut`,
     and from whose statement the axiom follows by that `apply`. The form is only for an axiom
     whose operators the Why3 theory leaves abstract (`land`, `lor`: coqwp reads them as those of
     `Zbits`). An axiom that uses a symbol the Why3 theory defines needs the other form: Why3's
     `lnot x` is `-x-1` (`cbits.mlw:23`) where `Zbits.lnot x` is `lxor (-1) x`, so a `Zbits`
     theorem about `lnot` gives the axiom only through `Zbits.lnot_zlnot_equiv`, a second step.
     *Checked by:* tier 1 of `coqwp-gate.sh` for the shape, and the reviewer of the patch, who
     compares the two statements and signs the row (`compared`). A reader can compare two
     statements; a reader cannot check a derivation.
   - *proved over `Z`*: a file `<axiom>_Z.v` of this directory, over `Z.land`, `Z.lor`, `Z.lnot`,
     `Z.modulo`, whose lemma `<axiom>_Z` states the axiom's content over `Z`. *Checked by:* the SDK
     test `cbits-z-proofs` (the assumption check for every row; the statement check for a row
     `mechanical`), and, for a row compared by a person, that person. Such a lemma has no text in
     `Cbits.v.realization`, only a comment that names the file.
   Every other proof, a derivation of several steps in particular, needs the *proved over `Z`*
   form.
3. **No lemma enters with neither form.** A request for an unproved lemma is answered by rule 2.
   *Checked by:* tier 1 (every axiom of `cbits.mlw.patch` has exactly one entry, `BACK` or
   `ZFORM`) and the level-1 test of the axiom table.
4. **A reproducer** in `sdks/frama-c-sdk/tests/cases/patches/` that the SDK proves, and a negative
   next to it (a false variant that stays unproved). Stock Frama-C is run on it once, by hand, and
   the result written here. *Checked by:* `sdks/frama-c-sdk/tests/run.sh`.
5. **It does not slow the corpus.** Before a release that adds a lemma, the maintainer runs, in
   one workshop per SDK build (the last released one and the candidate), each `.c` file of
   `templates/c/tools/framac-gold/` and of `sdks/frama-c-sdk/tests/cases/` with
   `frama-c -wp -wp-rte -wp-prover alt-ergo,z3 -wp-timeout 10 -wp-cache none -wp-report-json <file>`
   (with the options `run.sh` gives it). The same set of goal ids and, for each, the same status;
   the candidate may prove more goals only in the reproducer of the new lemma. The two JSON sets
   are kept with the release notes. A lemma that fails it becomes opt-in per unit, as
   `lsl_mul_pow2` did, or is not shipped. **Residual risk:** the one known regression was on a goal
   in neither corpus; a campaign that sees a goal move from proved to timeout after an SDK upgrade
   files it with the unit as the reproducer, and the lemma becomes opt-in.
6. **Its trigger is stated**, and the reproducer shows the lemma fires on WP's term for each case.
   *Checked by:* `run.sh`, each case proved with `-wp-prover alt-ergo` alone and with
   `-wp-prover z3` alone.
7. **The record is updated:** `design/frama-c-upstream/wp-cbits-bound-lemmas.md`, the tables of
   this README, and the probes that name a lemma (`bin/framac-identity.sh`, `apply.sh`, the SDK's
   `sdkcraft.yaml`).

A lemma changes the identity stamp (`bin/framac-identity.sh` hashes `cbits.mlw.patch` and
`Cbits.v.realization`); the `_Z.v` files, `z-translation.tsv` and `zcheck-gen.py` are not in it:
they do not change the theories. A campaign that takes a new SDK re-runs its proofs.

### The statement check
A `_Z.v` file whose lemma has the right name but proves another statement compiles and is closed.
So the comparison is Coq's, never a reading of the file: `zcheck-gen.py <axiom>` translates the
axiom's text by the translation table (the identity tokens — bound variables, integer literals
with a leading `-`, `+ - * = <> < <= -> /\ \/ ( )` — are copied; any other token must be a table
entry, or the generator exits 1 naming it: Why3's `div` and `mod` truncate where `Z.div` and
`Z.modulo` floor, so they are not identity tokens). `cbits-z-proofs` writes, in a fresh directory
holding only it and a copy of the `_Z.v` file, the check file `zcheck-gen.py --check-file <axiom>`
prints: the generated statement is elaborated with only `ZArith` and `Lia` loaded, the library is
loaded by `Require` with no `Import`, and `exact AwpZ.<axiom>_Z.<axiom>_Z` must be accepted. Every
output is read whole: nothing on standard error (a warning, which may carry the author's text,
fails), standard output exactly the one line `Closed under the global context`, and `coqchk -o`
exits 0 with nothing on standard output and the summary with every list empty (axioms,
type-in-type, unsafe fixpoints, assumed positivity). The assumption check (a `Print Assumptions`
file the test writes) runs for every *proved over `Z`* row. Fixtures that each layer refuses:
`sdks/frama-c-sdk/tests/cases/zcheck/`.

### Axiom table
| axiom | form | axiom statement | proof statement | compared |
|---|---|---|---|---|
| `land_le_l` | realised | `forall x y:int [land x y]. 0 <= x -> land x y <= x` | `Zbits.uint_land_range: forall (x y: Z), 0 <= x -> 0 <= land x y <= x` | fderepas 2026-12-29 |
| `land_le_r` | realised | `forall x y:int [land x y]. 0 <= y -> land x y <= y` | `Zbits.uint_land_range: forall (x y: Z), 0 <= x -> 0 <= land x y <= x`, after `rewrite Zbits.land_commut` | fderepas 2026-12-29 |
| `land_lnot_zero` | proved over `Z` | `forall x:int [land x (lnot x)]. (land x (lnot x)) = 0` | `forall x : Z, (Z.land x (Z.lnot x)) = 0` | mechanical |
| `land_lnot_zero_bis` | proved over `Z` | `forall x:int [land (lnot x) x]. (land (lnot x) x) = 0` | `forall x : Z, (Z.land (Z.lnot x) x) = 0` | mechanical |
| `land_to_uint32_mask` | proved over `Z` | `forall z m:int [land (to_uint64 z) m]. is_uint32 m -> (land (to_uint64 z) m = land z m)` | `forall z m : Z, (0 <= m < 2^32) -> (Z.land (z mod 2^64) m = Z.land z m)` | mechanical |
| `lor_ge_l` | realised | `forall x y:int [lor x y]. 0 <= x -> 0 <= y -> x <= lor x y` | `Zbits.uint_lor_inf: forall (x y: Z), 0 <= x -> 0 <= y -> x <= lor x y` | fderepas 2026-12-29 |
| `lor_ge_r` | realised | `forall x y:int [lor x y]. 0 <= x -> 0 <= y -> y <= lor x y` | `Zbits.uint_lor_inf: forall (x y: Z), 0 <= x -> 0 <= y -> x <= lor x y`, after `rewrite Zbits.lor_commut` | fderepas 2026-12-29 |
| `land_lor_partition` | proved over `Z` | `forall x a b:int [lor (land a x) (land b x)]. a + b = -1 -> lor (land a x) (land b x) = x` | `forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x` | mechanical |
| `land_lor_partition_u32` | proved over `Z` | `forall x a b:int [lor (land a x) (land b x)]. 0 <= a -> 0 <= b -> a + b = 4294967295 -> is_uint32 x -> lor (land a x) (land b x) = x` | `forall x a b : Z, 0 <= a -> 0 <= b -> a + b = 4294967295 -> (0 <= x < 2^32) -> Z.lor (Z.land a x) (Z.land b x) = x` | mechanical |
| `land_lor_partition_u64` | proved over `Z` | `forall x a b:int [lor (land a x) (land b x)]. 0 <= a -> 0 <= b -> a + b = 18446744073709551615 -> is_uint64 x -> lor (land a x) (land b x) = x` | `forall x a b : Z, 0 <= a -> 0 <= b -> a + b = 18446744073709551615 -> (0 <= x < 2^64) -> Z.lor (Z.land a x) (Z.land b x) = x` | mechanical |

For a *realised* row the axiom is not always the theorem word for word: `lor_ge_l` is; `lor_ge_r`
is it with `lor x y` commuted; `land_le_l` is the right half of the conjunction the theorem
concludes, and `land_le_r` that half with `land x y` commuted. The person who signs compares
these. The rows `land_lnot_zero` and `land_lnot_zero_bis` are *proved over `Z`* because
`Zbits.land_lnot_nilpotent` (`land (lnot x) x = 0`) speaks of `Zbits.lnot`, not of Why3's `lnot`
(rule 2). Their statement is compared by Coq; what a person reviews for them is the rows `land`
and `lnot` of the translation table.

A `compared` cell that is not `mechanical`, and every `reviewed` cell below, is a signature
`<login> <YYYY-MM-DD>`: the login matches `[a-z0-9][a-z0-9-]{0,38}` (ASCII, no colon)
and is a line of `SIGNERS`, the date is a real date not after today. Anything else
(`PENDING-PERSON`, an `agent:` signer, a look-alike) is refused by
`coqwp-gate.sh --tier1`, by `bin/fetch-sources.sh` through it, and by the
SDK test `cbits-z-proofs` (`zcheck-gen.py --signatures` names each such row). The maintainer
compares each statement, checks each translation against the line it cites, and signs. The check
shows that a listed login signed, not who the person is: anyone who can edit this directory can
add a login and sign in the same change (as they can edit the gate's tables). The control is the
review of every change to `SIGNERS`; the level-1 test `test_signers_listed` prints each login of
the file, so a new one appears in the test output of that change.

### Translation table
`z-translation.tsv` is the file the generator reads; the level-1 test checks that this table is
the same. Line numbers are those of the 34.0 release archive (`plugins/wp/share/why3/frama_c_wp/`).

| Why3 | Z | Defined at | Reviewed |
|---|---|---|---|
| `forall v… :int [trigger].` | `forall … : Z,` | binder; the trigger is dropped | fderepas 2026-12-29 |
| `land u v` | `Z.land u v` | cbits.mlw:25-26 (abstract; the operator of Zbits) | fderepas 2026-12-29 |
| `lor u v` | `Z.lor u v` | cbits.mlw:31-32 (abstract; the operator of Zbits) | fderepas 2026-12-29 |
| `lxor u v` | `Z.lxor u v` | cbits.mlw:28-29 (abstract; the operator of Zbits) | fderepas 2026-12-29 |
| `lnot u` | `Z.lnot u` | cbits.mlw:23 (-x-1, which is Z.lnot) | fderepas 2026-12-29 |
| `is_uint32 u` | `(0 <= u < 2^32)` | cint.mlw:40 (0 <= x < max_uint32, cint.mlw:26 = 0x100000000) | fderepas 2026-12-29 |
| `is_uint64 u` | `(0 <= u < 2^64)` | cint.mlw:42 (0 <= x < max_uint64, cint.mlw:28 = 0x10000000000000000) | fderepas 2026-12-29 |
| `to_uint64 u` | `(u mod 2^64)` | cint.mlw:102-108 (a recursive function; equal to Z.modulo, a fact the person checks once) | fderepas 2026-12-29 |

## Soundness status
- **Established by correspondence (the four realised axioms):** each follows by one `apply`,
  after at most one commutativity rewrite, from a named `Theorem` (not `Admitted`) in the
  shipped, CI-verified `Zbits.v` — statements read and cited in `Cbits.v.realization`;
  `Cint.land ≡ Zbits.land`. Only `lor_ge_l` restates its theorem word for word (see the note
  under the axiom table). The six other axioms are proved over `Z` and checked by Coq
  (*Trusted base*).
- **Mechanical recompile (gold standard): PENDING the build harness.** Hand-compiling the
  coqwp chain (`Qed→Qedlib→Bits→Zbits→Cint→Cbits`) needs the full Why3 Coq realization lib,
  which is only *partially* prebuilt in this opam install (`int.ComputerOfEuclideanDivision.vo`
  absent). The proper gate is Frama-C's own dune rule for the coqwp library; run it upstream/CI.
- **Not bare axioms:** the realization Lemmas are provided; do not ship `cbits.mlw` without
  merging `Cbits.v.realization` (else the theory has unrealized axioms).
- **Necessary, not sufficient (BearSSL cycle-4 finding) — one of three further classes now ADDED.**
  The 6 *bound* facts close the linux-api capability-lattice idioms but NOT: (i) the `byte<<k`
  **shift-overflow** class, (ii) the `(a & 0xFFFFFFFF)` **all-ones normaliser**, (iii) the `(q|−q)>>31`
  **sign-bit** constant-time comparators.
  - **(i) SHIFT — DONE (this addendum, `lsl_mul_pow2`), sound + realized + tested.** WP does not reduce
    `lsl(x,k)` to `x*2^k`, so a `<<`-by-a-larger-constant is opaque where the equivalent `*` is
    transparent; `lsl_mul_pow2` supplies exactly that reduction. Verified: `uint8_t x; x<<8` 4/5→5/5;
    OpenTitan `crc16 c^=*p<<8` 6/6; no regression (bitwise_lemmas 9/10). Backed by admit-free
    `Zbits.lsl_pos + lsl_arithmetic_shift`.
  - **(ii) all-ones mask identity** (`0<=a<2^n -> a & (2^n−1) == a`): stock 34.0 covers it for the
    widths 8, 16, 32 and 64 (`land_uint8_mask` … `land_uint64_maskbis`, literal masks) and for a mask
    written `(lsl 1 n) - 1` (`land_mask`); a literal mask of another width (7, 4095) is not covered
    (out of scope of design/wp-cbits-mask-partition.md). The partition of an integer by a mask and
    its complement is the object of `land_lor_partition{,_u32,_u64}`: proved over `Z`, the Coq
    checks done; it is covered once the WP checks, the §6.5 comparison and the signatures above
    are done (*Not yet done*).
  - **(iii) `>>`-sign-bit extensionality** (`(q|−q)>>31==0 iff q==0` — the OpenTitan ECDSA sigverify
    2's-complement saturation `diff|=~diff+1; diff|=~(diff>>31)+1`): **ROOT-CAUSED (2026-07-14 deep run,
    see REPORT.md §2).** The three atomic facts it needs are all SOUND and individually reachable — the
    hard "head" (`p≠0 ⟹ bit31(p|(−p)) set`) even has a matching axiom `lor_negself_bit31` that FIRES.
    But they **don't compose**: WP represents the bit-31 slice in multiple non-normalized forms
    (`lsr x 31` as a shift operand vs `land (−2³¹) x` in a comparison), so a lemma in one form won't
    E-match a goal term in another. The fix is a **WP-level bit-slice normalization pass**, not an SMT
    lemma; the only sound lemma-free route is a whole-VC WP→Coq proof (headless-blocked). NOT shipped
    (the firing axiom is goal-shape-specific and doesn't close the target — a fragile near-bare axiom).
    Stays status-3 (root-caused).
  See `bugs-to-report/wp-bitwise-smt-incompleteness/REPORT.md` §"Requested next lemmas".

## Effect (verified, this install)
- Reproducer `bugs-to-report/wp-bitwise-smt-incompleteness/reproducers/bitwise_lemmas.c`:
  7/10 → **9/10** on plain SMT (`(a&b)<=a`, `a&~a==0` now discharge; `andnot_hi` composite
  still needs a guided case-split).
- `linux/linux-acsl` capability monotonicity (`cap_issubset(cap_intersect(a,b), a)` — the
  no-privilege-escalation invariant, previously a documented residual): **26/26, Valid.**
- No regression: `linux/linux-acsl/verify.sh` still **17/17**.
- **SHIFT addendum (`lsl_mul_pow2`, 2026-07-13):** `uint8_t x; x<<8` signed-overflow **4/5 → 5/5**;
  OpenTitan `crc16 c^=*p<<8` (the real campaign residual) **6/6**; `bitwise_lemmas.c` still 9/10 (no
  regression). Validated via `-wp-share` with the axiom (`-machdep gcc_x86_32 -wp -wp-rte`, alt-ergo+z3).
  NB the OpenTitan ECDSA saturation `(q|−q)>>31` stays 4/5 — it needs class (iii), not the shift lemma.

## Apply
```sh
SHARE=$(frama-c -print-share-path)
patch "$SHARE/wp/why3/frama_c_wp/cbits.mlw" < cbits.mlw.patch     # runtime axioms (effective immediately)
# merge Cbits.v.realization into $SHARE/wp/coqwp/Cbits.v (and the framac-src source),
# then rebuild the coqwp Coq library via Frama-C's build to discharge the realization.
```
`./apply.sh [--check]` automates the `.mlw` part against the installed share.

## land_to_uint32_mask (added — RS8 securebits locked-state)
`is_uint32 m -> land (to_uint64 z) m = land z m`. Sound: a uint32 mask only sees bits 0..31,
where `to_uint64 z` (= `z mod 2^64`) agrees with `z`. It bridges WP's unsigned-`~` representation
(`to_uint64 (lnot arg2)`) so the SMT solvers close the locked-state goal directly — Z3, 49 ms, no
Coq script. Realization argument in `Cbits.v.realization` (a bit-extensionality derivation from the
realized `to_uint64_extraction_inf` + `land_extraction`, not a single-theorem apply).

**Note (corrects earlier §7 framing):** WP's Coq prover *does* work in this switch (Coq 8.20.1 is
detected and discharges nonlinear goals). The §7 `coqwp-gate.sh` TIER-2 failure was an artifact of
compiling the *stale static* `coqwp/*.v` (omega/`set_def`) directly, NOT WP's real why3-generated
Coq path. So Coq discharge is available in-switch; RS8 just turned out to need only the SMT axiom.

## Applied to framac-src (2026-06-26, run-2, user-approved)
The bound-lemmas (`land_le_l/r`, `land_lnot_zero(_bis)`, `lor_ge_l/r`) are now merged into the
**framac-src** dev tree used by the full-TU recipe (previously only `land_to_uint32_mask` was
there; the full set was only in the installed switch):
  - `src/plugins/wp/share/why3/frama_c_wp/cbits.mlw` — the 6 axiom declarations.
  - `src/plugins/wp/share/coqwp/Cbits.v` — the 6 realization Lemmas (each `apply`-ing a named
    admit-free `Zbits` theorem: `uint_land_range`, `uint_lor_inf`, `land_lnot_nilpotent`).
After editing, propagate to the dune build: `touch` the .mlw then
`dune build _build/install/default/share/frama-c/share/wp/why3/frama_c_wp/cbits.mlw`.
Soundness: coqwp-gate TIER-1 GREEN against framac-src (all present, admit-free, cited, backed;
Zbits.v + Cbits.v admit-free). Effect: variable-mask bounds (e.g. `x & m <= m` for symbolic m)
now discharge — unlocks bloom_filter hash() bound (h<=bitset_mask, 8/8) and the variable-mask
class generally. NOT smuggled: realized + audited.

## Trade-off caveat for `lsl_mul_pow2` (2026-07-14, measured) — RESOLVED via M1 opt-in
Adding `lsl_mul_pow2` to the shared `cbits.mlw` theory has a **measured side effect**: it enlarges
Alt-Ergo's axiom/E-matching search space for *every* WP goal, which can push a BORDERLINE unrelated goal
over its timeout. Confirmed instance: OpenTitan `ecdsa_verify_sa2auth.c` `sigverify_encoded_message_check`
`loop_invariant_xform_preserved` (an XOR-transform invariant, no shift terms) **proves 2/2 without the
axiom but TIMES OUT with it** (isolated, `-wp-cache none`, even at 60 s / z3-first). The regression is real
and lands on a security-relevant (authorization) goal.

**Resolution (adopted 2026-07-14):** the axiom is no longer global. Three mitigations were explored and
independently re-verified in a quiet environment (`../lsl-mul-pow2-regression/VERIFICATION.md`); **M1 —
a separate opt-in `CbitsShift` theory imported only by shift-heavy units** — was the only clean fix (M2
timeout-tuning was invalid; M3 invariant-rewrite traded `xform` for a `diff_match` regression). M1 is now
operational on the live switch (measured 2026-07-14, real lean share):
- shift-free `ecdsa` back to **72/79** with `xform` AND `diff_match` proved (no regression);
- shift units close via the opt-in driver — `crc16` 20/21→**21/21**, `xmodem_recv_frame` 53/55→**54/55**.
Wiring (32.1): pass `$OT_SHIFT_OPTIN` (defined in `opentitan-analysis-acsl/onboard-flags.sh` =
`-wp-driver=…/shift_lemmas.driver -wp-library=…/wp-library`) to shift-heavy units only. On Frama-C
34.0 the driver is refused; the opt-in is `-wp-library=…/wp-library
-cpp-extra-args="-include …/shift_optin.h"` (`../lsl-mul-pow2-regression/mitigation-1-optin/README.md`).
