# A mask-partition lemma for WP's `cbits`, and the rule for adding a toolchain lemma

**Status: specification, written 2026-12-26, revised after review rounds 1
to 6, and a routed item. Implemented 2026-12-27 (see *Implementation*, at
the end), except the checks that need an SDK build (§6.2, §6.3, §6.5, §6.6
on the build host, §6.8).** The lemmas ship only if the tests of §6 pass. The
maintainer must answer the questions of §7, and sign the rows of the README
tables the implementing agent signed.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked),
`templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/README.md` (the
seven axioms auto-wp adds to `cbits.mlw`, and its *Trusted base* section)
and `design/frama-c-upstream/wp-cbits-bound-lemmas.md`.

Facts about Frama-C are read in the 34.0 release archive (paths below are
relative to its root). Frama-C was not built here, and WP, the provers and
`coqc` were not run. A prediction that a run would settle is marked
*expected*, and §6 names the check that settles it.


## Summary

- A campaign had one goal left in a function, reduced to
  `((y & -8) | (y & 7)) == y` for a 64-bit unsigned `y` (src §3). No SMT
  solver closed it. One of the choices put to the person was to add the
  fact to the toolchain as an axiom without a proof.
- auto-wp already has the place for such a fact
  (`wp-cbits-bound-lemmas/`). The fact is true over the integers, and the
  Coq standard library and WP's `Zbits.v` both have the theorems its proof
  needs.
- This specification (1) states the **admission rule** for any lemma added
  to the prover theories, which today is only a practice, and says which
  script or test checks each part; (2) adds three lemmas, the partition of
  an integer by a mask and its complement, unbounded and for 32 and 64
  bits, each with a Coq proof over `Z` compiled by a test; (3) says what a
  campaign does when it meets a missing bit fact. A Coq script through WP
  cannot supply such a fact (expected, §4.1), and an unproved toolchain
  axiom is not a choice offered to the person (§4.4).


## 1. The problem

### 1.1 What the campaign met

An alignment computation splits a size into its part above and below a
power of two and puts it back together. After the campaign's own
reductions, one lemma remained:

```c
/*@ lemma split: \forall unsigned long y; ((y & -8) | (y & 7)) == y; */
```

src §3 reports: z3 does not fold the constants of the nested `land`; the
`Wp.bitwised` tactic closed only part of the bits; no axiom of `cbits`
gives distributivity or an extensionality principle; cvc5 proves the next
step once the lemma is given. It offers three choices: add a lemma to the
toolchain ("without that proof, it is a new trusted axiom of the
toolchain"), an exception to a memory cap so that Coq can prove it, or
leave the function one goal short. §4.1 explains why the second choice
would not have proved it either (expected).

In the ACSL lemma, `-8` is an integer. In C code the same expression
converts the constant: for `unsigned long y`, `y & -8` has the operand
18446744073709551608, and `~63UL` is 18446744073709551552; for
`unsigned y`, `-8` becomes 4294967288 (checked with gcc). The two masks of
a C alignment computation therefore sum to `2^64-1` or `2^32-1`, not -1.
A lemma for the C form needs its own statement (§3).

### 1.2 What the toolchain has (read from the source)

- `plugins/wp/share/why3/frama_c_wp/cbits.mlw` defines `lnot x = -x-1`
  (line 23) and declares `land`, `lxor` and `lor` associative and
  commutative (`clone algebra.AC`, lines 26-32). It gives identities with
  0 and -1 and, through the abstract predicate `bit_test`, the bits of a
  `land`, `lor`, `lxor` or `lnot` from the bits of the operands
  (`land_extraction`, `lor_extraction`, lines 116-126). It has no axiom
  that distributes `land` over `lor`, and none that concludes an equality
  of two integers from the equality of their bits.
- Stock 34.0 also has the mask identities `land_mask` (the mask written
  `(lsl 1 n) - 1`) and `land_uint8_mask` to `land_uint64_maskbis` (the
  literals 255, 65535, 4294967295, 18446744073709551615), lines 49-66.
- `plugins/wp/share/coqwp/Zbits.v` proves, among others,
  `land_lor_distrib_r` (`land (lor x y) z = lor (land x z) (land y z)`,
  line 1717), `lor_lnot_1` (`lor (lnot x) x = -1`, line 1772), `land_1`
  (`neutral (-1) land`, that is `land (-1) x = x`, line 1644),
  `lnot_zlnot_equiv` (`lnot x = zlnot x`, line 1527) and
  `land_lnot_nilpotent` (line 1761). In `Zbits.v`, `lnot` is
  `lxor (-1) x` (lines 1363-1364), not `-x-1`.
- **WP 34.0 does not use `coqwp/` to prove.** The directory is installed
  (`plugins/wp/dune:9-12`), but no `.ml` file, dune file or driver of 34.0
  refers to it. WP reaches Coq through Why3, and the file Why3 generates
  states each symbol of a theory without a Coq realisation as a
  `Parameter` and each axiom as an `Axiom` (the header of
  `sdks/frama-c-sdk/tests/cases/coq/lemma_sum_nonneg.v`, lines 1-13, shows
  the form). In a Coq goal, `land` and `lor` are then abstract, with
  exactly the axioms of `cbits.mlw` (expected for `cbits`; §6.8 checks
  it).
- The `Wp.bitwised` tactic takes a width from 0 to 64
  (`plugins/wp/src/TacBitwised.ml:30-32`). Why the campaign saw it stop
  below 64 was not reproduced here.

### 1.3 What auto-wp has

- `wp-cbits-bound-lemmas/` adds seven axioms to `cbits.mlw`. Six are
  realised in `Cbits.v.realization` by one `apply` of a `Zbits` theorem,
  after at most one commutativity rewrite. The seventh,
  `land_to_uint32_mask`, has no machine-checked proof in the coqwp context
  and is recorded as an unproved axiom of the trusted base (decision D5 of
  `design/frama-c-34-plan.md`); the file `land_to_uint32_mask_Z.v` proves
  its arithmetic content over `Z.land` with Coq 8.20.1. No test compiles
  that file today.
- The gate `coqwp-gate.sh` checks the realisation by reading text (tier
  1): each lemma is present, its text between `Lemma` and `Qed.` holds no
  `Admitted` and mentions `Zbits.<name>` (`coqwp-gate.sh:44-55`; a mention
  in a comment passes), and that theorem exists in `Zbits.v`. Tier 1
  compiles nothing. Compiling the whole coqwp chain (tier 2) is not
  possible on the switch's Why3 and Coq, the README says.
- **Nothing runs the gate.** No script, test, lint or SDK part calls
  `coqwp-gate.sh`; it is mentioned in prose only
  (`templates/c/skills/frama-c-launch/references/linux-profile.md:19,31`,
  `design/frama-c-34-plan.md:291`). It reads the installed share through
  `opam env --switch=framac-coq8` (`coqwp-gate.sh:24-26`).
- One lemma that was sound and proved still had to leave the global theory
  because it slowed unrelated proofs (`lsl_mul_pow2`, now opt-in per unit).
  The goal that regressed was in a campaign unit, in neither the gold
  corpus nor the SDK tests (README, *Trade-off caveat*).
- The README lists class (ii), the all-ones mask identity, as "specified,
  pending". Stock 34.0 covers it for the four widths 8, 16, 32 and 64 and
  for a mask written `(lsl 1 n) - 1` (§1.2); a literal mask of another
  width (7, 4095) is not covered. The partition by a mask is not listed.
- The frama-c-sdk tests show that a lemma of a C file can be proved by a
  Coq script through WP (`sdks/frama-c-sdk/tests/README.md`,
  `coq-script`). That lemma is over a logic function with two axioms, and
  the script uses only those axioms; it is the case §4.1 describes.

So the practice exists. The rule is not written, its one checker is not
run, and D5 shows that without a rule an unproved axiom can enter.


## 2. The change, part 1: the admission rule

Add to `wp-cbits-bound-lemmas/README.md` a section *Admission*. A fact
enters the prover theories of the SDK only when all of these hold. Each
rule names what checks it.

1. **It is a statement over the integers of the Why3 theory**, true for
   every integer value of its variables (two's complement of unbounded
   width for negative values, as `Zbits` and `Z` define the operators). The
   predicates and conversions of `cint` over `int` (`is_uint32`,
   `is_uint64`, `to_uint64`, …) may appear, as in `land_to_uint32_mask`;
   a C type may not. *Checked by:* the reviewer of the patch, and the
   proof of rule 2.
2. **It has a Coq proof, in one of two forms.** The README's table of
   axioms says which form each lemma has.
   - *realised*: a lemma of `Cbits.v.realization` whose proof is one
     `apply` of a named, admit-free `Zbits` theorem, after at most one
     `rewrite Zbits.land_commut` or `rewrite Zbits.lor_commut`, and from
     whose statement the axiom follows by that `apply`. No tool compiles
     this proof (tier 2 is not possible). *Checked by:* tier 1 of
     `coqwp-gate.sh` for the shape (§2.1), and the reviewer of the patch,
     who compares the axiom's statement with the theorem's and writes both
     in the README's table. This is why the form is restricted to one
     `apply`: a reader can compare two statements; a reader cannot check a
     derivation.
   - *proved over `Z`*: a standalone file `<axiom>_Z.v` in the patch
     directory, over `Z.land`, `Z.lor`, `Z.lnot`, `Z.modulo`, that states
     the axiom's content over `Z` and ends with `Print Assumptions` of its
     lemma. *Checked by:* the SDK test `cbits-z-proofs` (§2.1), which
     compiles it with the switch's Coq 8.20.1 and requires "Closed under
     the global context"; and, for the statement, the comparison of §2.3,
     mechanical where the translation table covers every symbol, by the
     reviewer of the patch otherwise. The README's *Trusted base* section
     lists each such lemma with the sentence that says what is not
     checked: that coqwp's operators are those of `Z`, and that each entry
     of the translation table of §2.3 is the `cint` definition it cites.
   Every other proof, a derivation of several steps in particular, needs
   the *proved over `Z`* form. A lemma of that form needs no text in
   `Cbits.v.realization`: no tool would check it. A comment there names
   the `_Z.v` file, as for `land_to_uint32_mask` today.
3. **No lemma enters with neither form.** Once `cbits-z-proofs` compiles
   `land_to_uint32_mask_Z.v`, D5's axiom is in the *proved over `Z`* form
   and no exception remains. A request for an unproved lemma is answered
   by rule 2. *Checked by:* tier 1 (every axiom of `cbits.mlw.patch` has
   an entry of one form) and the level-1 test of §6.7.
4. **It has a reproducer** in `sdks/frama-c-sdk/tests/cases/patches/` that
   the SDK proves, and a negative next to it (a false variant that stays
   unproved). Stock Frama-C is run on the reproducer once, by hand, and the
   result is written in the README (the SDK tests run only the patched
   build). *Checked by:* `sdks/frama-c-sdk/tests/run.sh`.
5. **It does not slow the corpus.** *Checked by:* the comparison of
   §2.2, run by the maintainer before a release that adds a lemma. A lemma
   that fails it becomes opt-in per unit, as `lsl_mul_pow2` did, or is not
   shipped. **Residual risk.** The one known regression was on a goal in
   neither corpus; this comparison would not have caught it. The corpora
   have no borderline goals by design. A campaign that sees a goal move
   from proved to timeout after an SDK upgrade files it with the unit as
   the reproducer, and the lemma becomes opt-in.
6. **Its trigger is stated**, and a test shows the lemma fires on the term
   WP builds for each case of the reproducer (the README records one case
   where a true lemma did not match WP's term for an `unsigned` operand).
   *Checked by:* `run.sh`, each case proved with `-wp-prover alt-ergo`
   alone and with `-wp-prover z3` alone.
7. **The record is updated**: the upstream draft
   (`design/frama-c-upstream/wp-cbits-bound-lemmas.md`), the patch table
   and axiom table of the README, and the probes that name a lemma
   (§3.3).

A lemma changes the identity stamp of the toolchain
(`bin/framac-identity.sh`, which hashes `cbits.mlw.patch` and
`Cbits.v.realization`, lines 39-40). The `_Z.v` files are not in the stamp:
they do not change the theories. A campaign that takes a new SDK re-runs
its proofs; that is the existing rule and is not changed here.

### 2.1 Who runs each check

- **Tier 1, on the patched source tree, before the stamp.**
  `coqwp-gate.sh` gets the form
  `coqwp-gate.sh --tier1 <coqwp dir> <patch dir>`: it runs tier 1 only,
  on the files given, and never calls `opam` or `frama-c`. With no
  argument it keeps today's behaviour (the installed share, tiers 1 and
  2). `patch_tree` of `templates/c/tools/bin/fetch-sources.sh` (lines
  63-95) calls the new form on `$tree/plugins/wp/share/coqwp` and
  `$P/wp-cbits-bound-lemmas` after its check that `Cbits.v` ends with the
  realisation, and returns 1 when it fails, so no stamp is written. The SDK
  build runs `bin/fetch-sources.sh` (`sdks/frama-c-sdk/sdkcraft.yaml`), so
  a failing gate fails the build.
- **Tier 1 itself**, rewritten:
  - the list of axioms is read from the `+  axiom <name>` lines of
    `cbits.mlw.patch`; each must have exactly one entry, in `BACK`
    (*realised*: lemma → backing theorem) or in a new table `ZFORM`
    (*proved over `Z`*: lemma → file name);
  - for a `BACK` entry, comments `(* … *)` are removed from the proof text
    before it is read, and the text between `Proof.` and `Qed.` must match
    the shape of rule 2: optional `intro`/`intros` steps, at most one
    `rewrite Zbits.land_commut.` or `rewrite Zbits.lor_commut.`, one
    `apply Zbits.<the entry's theorem>`, optionally followed by
    `; exact <h>` or `; assumption`, then `Qed.`. The six existing lemmas
    have this shape. Today's checks (present, admit-free, theorem present
    in `Zbits.v`, `Zbits.v` admit-free) stay;
  - for a `ZFORM` entry, the file exists in the patch directory, holds
    `Lemma <axiom>_Z`, and holds no `Admitted`, `admit`, `Axiom`,
    `Parameter` or `Abort`. These are cheap early refusals, not the
    statement check, which is Coq's (§2.3);
  - the fixed message "all 6 cbits lemmas" (`coqwp-gate.sh:58`) prints the
    counts of each form.
- **The `_Z.v` compile, in the SDK tests.** A new check `cbits-z-proofs`
  of `sdks/frama-c-sdk/tests/run.sh` copies each `*_Z.v` of the patch
  directory into the test project (as `run.sh` already copies the opt-in
  shift files from the templates) and runs, in the workshop,
  `frama-c-sdk-exec coqc -q <file>`. `frama-c-sdk-exec` sources the
  switch's environment (`sdks/frama-c-sdk/files/bin/frama-c-sdk-exec`), so
  the switch's `coqc` runs without being on `PATH`; the check
  `no-coqc-on-path` is unchanged. The check passes when, for every
  `ZFORM` file, the assumption check of §2.3 passes (the test writes its
  own `Print Assumptions` file and runs `coqchk`; it never reads the
  `Print Assumptions` line of the `_Z.v` file), and, for each row marked
  `mechanical`, the statement check of §2.3 passes.
  `run.sh` runs `zcheck-gen.py --check-file` on the host, where it copies
  the cases, and compiles in the workshop.
- **The README check, at level 1.** A test of `tests/test_templates.py`
  (`.kb/level1-tests.md` rules: it reads repository files only, no host
  tool) checks that every axiom of `cbits.mlw.patch` is a row of the
  README's axiom table with its form, that every *proved over `Z`* row has
  its `_Z.v` file and is a `ZFORM` entry of `coqwp-gate.sh`, and that every
  *realised* row is a `BACK` entry. The same module runs
  `coqwp-gate.sh --tier1` on the fixtures of §6.1, which need no opam
  switch.

### 2.2 The comparison of rule 5

In one workshop per SDK build, the last released build and the candidate,
run for each `.c` file of `templates/c/tools/framac-gold/` and of
`sdks/frama-c-sdk/tests/cases/` (with the options `run.sh` gives it):
`frama-c -wp -wp-rte -wp-prover alt-ergo,z3 -wp-timeout 10 -wp-cache none
-wp-report-json <file>`, the provers and timeout of `run.sh`. "Same" means:
the same set of goal ids, and for each id the same status (proved or not).
The candidate may prove more goals only in the reproducer of the new
lemma. The two JSON sets are kept with the release notes.

### 2.3 The axiom and its proof state the same thing

A file whose lemma has the right name but proves a different or weaker
statement compiles and is closed. So both forms have a statement check.
For the *proved over `Z`* form the check is done by Coq, not by reading
the `_Z.v` file: a reading of a Coq file by a test can always be made to
differ from Coq's own (aborted lemmas, local modules, notations, comments
that hold strings).

**The README's axiom table** has one row per axiom of `cbits.mlw.patch`,
with these columns: `axiom`, `form` (*realised* or *proved over `Z`*),
`axiom statement` (the text of the patch), `proof statement` (the backing
`Zbits` theorem's statement, or the statement generated below),
`compared` (`mechanical`, or `<person> <date>`).

**The translation table** maps each symbol of the Why3 theory to its `Z`
form, with the line of `cint.mlw` or `cbits.mlw` that defines it. It is
kept as a file the generator reads, `wp-cbits-bound-lemmas/z-translation.tsv`,
and shown in the README; the level-1 test checks that the two agree.

| Why3 | `Z` | Defined at (34.0) |
|---|---|---|
| `forall v… :int [trigger].` | `forall v… : Z,` | (binder; the trigger is dropped) |
| `land u v`, `lor u v`, `lxor u v` | `Z.land u v`, `Z.lor u v`, `Z.lxor u v` | `cbits.mlw:25-32` (abstract; the operators of `Zbits`) |
| `lnot u` | `Z.lnot u` | `cbits.mlw:23` (`-x-1`, which is `Z.lnot`) |
| `is_uint32 u`, `is_uint64 u` | `(0 <= u < 2^32)`, `(0 <= u < 2^64)` | `cint.mlw:40,42` |
| `to_uint64 u` | `(u mod 2^64)` | `cint.mlw:102-107` (a recursive function; equal to `Z.modulo`, a fact the person checks once) |

The table is the trusted input of every `mechanical` row: a changed
entry changes every generated statement that uses it. Each row of
`z-translation.tsv` therefore has a `reviewed` cell, `<person> <date>`,
written by the person who checked that entry against the line it cites.
The level-1 test (§6.7) fails a row with an empty `reviewed` cell; a
changed or added row without a new signature is then visible in the
patch, as a `compared` cell is for a statement. The rows are part of the
*Trusted base* sentence.

**Identity tokens.** These tokens of an axiom are copied unchanged:
bound variables of the axiom's binder, integer literals (with a leading
`-`), `+`, `-`, `*`, `=`, `<>`, `<`, `<=`, `->`, `/\`, `\/`, `(`, `)`.
They have the same meaning and precedence in Why3 and in Coq's
`Z_scope`. Every other token must be a left-hand entry of the table.
Why3's `div` and `mod` are not identity tokens: `cbits.mlw` uses
`int.ComputerDivision` (line 16), whose `div` and `mod` truncate, where
Coq's `Z.div` and `Z.modulo` floor. The same holds for `lsl`, `lsr`,
`bit_test`, `to_uint32` and every other symbol until a person adds a
reviewed entry.

**The generator.** `wp-cbits-bound-lemmas/zcheck-gen.py <axiom>` reads
the axiom's text in `cbits.mlw.patch` and the table, and either prints
the generated statement or exits 1 naming the first token that is neither
an identity token nor a table entry. It runs no tool. With `--check-file`
it prints the check file below.

**The check file**, written by the test, never by the author of the
lemma, into a fresh directory that holds only it and a copy of
`<axiom>_Z.v`:

```coq
Require Import ZArith Lia.
Open Scope Z_scope.
Definition stmt_<axiom> : Prop := <generated statement>.
Require AwpZ.<axiom>_Z.
Lemma check_<axiom> : stmt_<axiom>.
Proof. exact AwpZ.<axiom>_Z.<axiom>_Z. Qed.
Print Assumptions check_<axiom>.
```

- The generated statement is elaborated before the library is loaded, in
  a file whose only imports are the standard library's `ZArith` and
  `Lia`. So nothing in the `_Z.v` file (a notation, a module, a section,
  an option) can change what the statement means: it is a term of the
  kernel over the standard library's `Z.land`, `Z.lor`, `Z.modulo`,
  `Z.pow`, `Z.le`.
- The library is loaded with `Require` and no `Import`, and its lemma is
  named by its full name.
- `exact` succeeds only when the type of the library's lemma is
  convertible to that term. A lemma about other operators, with an extra
  hypothesis, or weaker, is refused. A lemma that is stronger but not
  convertible is refused too; its row is then compared by a person.

**Reading the output of Coq.** Text chosen by the author of a `_Z.v`
file can reach the output of a compilation that loads it (for example the
note of a `#[deprecated(note="…")]` attribute on the lemma, printed in a
warning where the check file names it). And a proof can be unsound with no
`Axiom`: under `Unset Guard Checking`, `Unset Universe Checking` or
`Unset Positivity Checking`, or from a `Conjecture` or a top-level
`Hypothesis` or `Variable` (expected for Coq 8.20). So every output is
read whole, never searched for a string:

- **A compilation by the test** captures standard output and standard
  error apart. Any text on standard error fails the check (a warning
  included). Standard output must be exactly what the file asks Coq to
  print, line for line.
- **`coqchk -o`** must exit 0, and every list of its summary must be empty:
  the axioms, the constants and inductives relying on type-in-type, those
  relying on unsafe fixpoints or cofixpoints, and the inductives whose
  positivity is assumed. (Expected empty for files that load only `ZArith`
  and `Lia`; if a first run shows an entry from the standard library, the
  spec is revised, the check is not widened.)
- **Scope and cost of `coqchk`.** It is run as
  `frama-c-sdk-exec coqchk -o -silent -Q . AwpZ AwpZ.<axiom>_Z
  AwpZ.<Assume|Check>_<axiom>`, recursively: it checks the two files of
  the fresh directory and every module of the standard library they load.
  It prints nothing on standard output and its summary on standard error,
  which must be exactly the summary with every list `<none>`. Measured on
  Coq 8.20.1: about 17 s and 177 MB a call. (`-norec` is not used: with it,
  the standard library's admitted dependencies the proofs reach are listed
  under *Axioms*, so the lists are never empty; see the revision history,
  *Implementation round*.) Each `coqc`
  and `coqchk` call runs under `timeout 120`, and the check fails when
  one is stopped. No address-space limit is set: such a limit can stop
  the switch's Coq from starting (`heavy-cap-and-ceiling-gate.md` §1.2).

**The assumption check**, part of `cbits-z-proofs` (§2.1), for **every**
`ZFORM` row, `mechanical` or compared by a person. In a fresh directory
holding only a copy of `<axiom>_Z.v` and the file the test writes,
`Assume_<axiom>.v`:

```coq
Require AwpZ.<axiom>_Z.
Print Assumptions AwpZ.<axiom>_Z.<axiom>_Z.
```

it passes when `frama-c-sdk-exec coqc -q -Q . AwpZ <axiom>_Z.v` and the
same for `Assume_<axiom>.v` write nothing on standard error, the standard
output of the second is exactly the one line "Closed under the global
context", and `coqchk` (above, with `AwpZ.Assume_<axiom>` in place of the
check file) passes. The `Print Assumptions` line the author puts in the
`_Z.v` file is not read: it may name another lemma.

**The statement check**, also part of `cbits-z-proofs`, for each row
marked `mechanical`. It passes when all of these hold, and the row may
say `mechanical` only so.

1. `zcheck-gen.py` generates the statement (every token is an identity
   token or a table entry), and it equals the row's `proof statement`
   cell (checked at level 1, §6.7).
2. The assumption check passes.
3. In the fresh directory, `frama-c-sdk-exec coqc -q -Q . AwpZ
   Check_<axiom>.v` compiles the check file with nothing on standard
   error, and its standard output is exactly the one line "Closed under
   the global context" (the check file's only printing command is its
   `Print Assumptions`).
4. `coqchk` (above) passes on `AwpZ.<axiom>_Z` and `AwpZ.Check_<axiom>`.

The `_Z.v` file needs no textual shape for these checks. It must compile,
and its lemma must be named `<axiom>_Z`. The gate's early refusals
(§2.1) may also refuse the words `Conjecture`, `Hypothesis`, `Variable`,
`Context` and `Unset` in it, as a convenience; they are not the check.

**Person comparison.** When a row cannot be marked `mechanical` (a
symbol the table does not have, a lemma stronger than the translation),
the reviewer of the patch compares the two statements hypothesis by
hypothesis, reads the whole `_Z.v` file, and writes their name and the
date in `compared`. The same holds for every *realised* row, where the
backing theorem's statement is compared with the axiom (rule 2). A
person-compared `ZFORM` row still needs the assumption check: the person
checks the statement, Coq checks the proof.

The `_Z` lemmas of this spec are written so that the check passes: the
three new ones state the generated statement, and
`land_to_uint32_mask_Z.v` is restated as
`forall z m : Z, (0 <= m < 2^32) -> (Z.land (z mod 2^64) m = Z.land z m)`,
the translation of the patch's
`is_uint32 m -> (land (to_uint64 z) m = land z m)` (the same content as
today). The check needs convertibility, not equal text, so a different
parenthesisation or a `Z.pow` written another way is accepted.


## 3. The change, part 2: the lemmas

### 3.1 The statements

Add to `cbits.mlw.patch`:

```
axiom land_lor_partition: forall x a b:int [lor (land a x) (land b x)].
  a + b = -1 -> lor (land a x) (land b x) = x
axiom land_lor_partition_u32: forall x a b:int [lor (land a x) (land b x)].
  0 <= a -> 0 <= b -> a + b = 4294967295 -> is_uint32 x ->
  lor (land a x) (land b x) = x
axiom land_lor_partition_u64: forall x a b:int [lor (land a x) (land b x)].
  0 <= a -> 0 <= b -> a + b = 18446744073709551615 -> is_uint64 x ->
  lor (land a x) (land b x) = x
```

- `land_lor_partition` covers the logic form, where the constant stays an
  integer (`-8 + 7 = -1`). `a + b = -1` says `b = lnot a`, since
  `lnot a = -a-1`. Written as a sum, it is decided by arithmetic for two
  constants, where a pattern `land (lnot a) x` would not match a literal
  `-8`.
- `_u32` and `_u64` cover the C form (§1.1), where the masks are the
  converted constants. With `0 <= a`, `0 <= b` and `a + b = 2^n - 1`, `a`
  and `b` are complements inside the low `n` bits, so `lor a b = 2^n - 1`,
  and `is_uint<n> x` makes `land (2^n - 1) x = x`. Without the bound on
  `x` the statement is false (high bits of `x` are lost).
- **Trigger.** The constant operand comes first, `land a x`: WP is
  expected to export the constant first, as the stock axioms
  `land_uint8_mask` (`[land 255 x]`) assume and as src quotes
  (`land(-8, …)`). Alt-Ergo also matches the other orders, since `land` and
  `lor` are declared AC. z3 and cvc5 do not match modulo AC: an axiom with
  the operands swapped is added only if a case of §6.2 is proved by
  Alt-Ergo and not by z3, and it then goes through §2 like the others.

### 3.2 The proofs

All three are in the *proved over `Z`* form. They are not *realised*: none
is one `apply` of a `Zbits` theorem.

- `land_lor_partition_Z.v`: `forall x a b : Z, a + b = -1 ->
  Z.lor (Z.land a x) (Z.land b x) = x`, the generated statement of the
  axiom (§2.3). Backing theorems: `b = Z.lnot a`
  by `unfold Z.lnot; lia`; then `Z.land_lor_distr_l`
  (`land (lor a b) c = lor (land a c) (land b c)`) read right to left,
  `Z.lor_lnot_diag` (`lor a (lnot a) = -1`), and `Z.land_m1_l`
  (`land (-1) a = a`). The names are those of Coq 8.20's `ZArith`, not
  compiled here.
- `land_lor_partition_u32_Z.v` and `land_lor_partition_u64_Z.v`: the
  generated statement of the axiom (§2.3), for `u64`
  `forall x a b : Z, 0 <= a -> 0 <= b -> a + b = 18446744073709551615 ->
  (0 <= x < 2^64) -> Z.lor (Z.land a x) (Z.land b x) = x`, and the same
  with `4294967295` and `2^32` for `u32`; below, `n` is 32 or 64. Backing
  theorems: `Z.land_lor_distr_l` as above; then
  `Z.lor a b = Z.ones n`, by `Z.bits_inj'` on bits: for `i < n`, from
  `b = Z.lxor a (Z.ones n)` (both sides equal `2^n - 1 - a`:
  `Z.add_nocarry_lxor` with `Z.land a (Z.lxor a (Z.ones n)) = 0`, and
  `Z.ones_equiv`), for `i >= n`, both bits are false (`Z.bits_above_log2`
  on `a` and `b`, both below `2^n`); then `Z.land_ones` and `Z.mod_small`
  for `land (Z.ones n) x = x`. The exact script is written at
  implementation; the test `cbits-z-proofs` is what accepts it.
- For a tier-2 realisation, if one is ever built (Q4), the `Zbits`
  theorems of the unbounded lemma are `lnot_zlnot_equiv` with an
  arithmetic step for `b = lnot a`, `land_lor_distrib_r`, `lor_commut`,
  `lor_lnot_1` and `land_1`. They are listed for that work only; rule 2
  does not accept them as a proof.

### 3.3 Files to change

| File | Change |
|---|---|
| `wp-cbits-bound-lemmas/cbits.mlw.patch` | the three axioms, after `lor_ge_r` |
| `wp-cbits-bound-lemmas/Cbits.v.realization` | one comment naming the three `_Z.v` files |
| `wp-cbits-bound-lemmas/land_lor_partition{,_u32,_u64}_Z.v` | new |
| `wp-cbits-bound-lemmas/land_to_uint32_mask_Z.v` | its lemma restated as the translation of the axiom (§2.3); same proof |
| `wp-cbits-bound-lemmas/z-translation.tsv`, `zcheck-gen.py` | new: the translation table and the generator of §2.3 |
| `sdks/frama-c-sdk/tests/cases/zcheck/` | new: the fixtures of §6.4 |
| `wp-cbits-bound-lemmas/coqwp-gate.sh` | `--tier1 <coqwp dir> <patch dir>`; axioms read from the patch; `ZFORM`; the shape check; comments stripped; the final message |
| `wp-cbits-bound-lemmas/apply.sh` | line 41 reports "already applied" when `land_le_l` is present, so an install with the old patch never gets a new axiom. It checks every axiom name of the patch: all present, already applied; none, apply; some, exit 1 with "an older cbits.mlw.patch is installed: rebuild Frama-C" |
| `wp-cbits-bound-lemmas/README.md` | *Admission*; the axiom table and the translation table of §2.3; *Trusted base* (D5 and the three lemmas, proved over `Z`); class (ii) as in §1.3 |
| `templates/c/tools/bin/fetch-sources.sh` | `patch_tree` calls the gate (§2.1) |
| `templates/c/tools/bin/framac-identity.sh` | the `has_lemma` probe (line 102) looks for `land_le_l` only; it looks for every axiom name of the project's `cbits.mlw.patch` |
| `sdks/frama-c-sdk/sdkcraft.yaml` | the two greps for `land_le_l` (lines 92, 99) also look for `land_lor_partition_u64` |
| `sdks/frama-c-sdk/tests/run.sh`, `tests/README.md` | `cbits-z-proofs`, the reproducer and negative checks, `coq-cbits-abstract` (§6), and their rows in the check table |
| `sdks/frama-c-sdk/tests/cases/patches/partition.c`, `partition_neg.c`, `partition_campaign.c` | new |
| `tests/test_templates.py`, `tests/fixtures/coqwp-gate/` | the level-1 tests of §6.1 and §6.7 |
| `design/frama-c-upstream/wp-cbits-bound-lemmas.md` | the three lemmas, the observation on stock 34.0 |

The SDK build that carries the new stamp is a new build of `frama-c-sdk`;
its release note names the three lemmas.

### 3.4 Whether they close the campaign's goal

**Not known.** src gives one of WP's terms as `land(-8, land(y, 2^64-1))`:
the conversion to `unsigned long` appears as a mask inside one operand. If
the other operand is `land(7, y)` with the bare `y`, the two `x` differ.
The stock axiom `land_uint64_maskbis` rewrites `land(y, 2^64-1)` to `y`
under `is_uint64 y`, and Alt-Ergo matches modulo the equalities it knows,
so the lemma may still fire there (expected, not checked). §6.2 has the
campaign's lemma as a case that is run and recorded, not required
(§6.2). If it is not proved, the three lemmas still ship when the required
cases are proved; the README then records the shape that is not
covered. No further candidate is named
here: one would be a new request through §2.


## 4. The change, part 3: what a campaign does with a missing bit fact

In `templates/c/skills/frama-c-internals/references/bitwise-smt-trail.md`
(cited by the README) and in `frama-c-monitoring`'s classification of a red
goal (`SKILL.md`, *Classify every red goal*), add the following.

### 4.1 What a Coq script through WP can prove

The Coq goal WP sends through Why3 sees `land`, `lor`, `lxor`, `lsl`,
`lsr` and `bit_test` as `Parameter`s, with the axioms of `cbits.mlw` (and
of the SDK's patch) as `Axiom`s (§1.2; expected, checked by §6.8). A Coq
script can prove what follows from those axioms and arithmetic. It cannot
prove a fact that needs distributivity of `land` over `lor` or bit
extensionality, since no axiom gives either. The partition is such a fact:
expected, it is not provable in Coq through WP on the stock theory, with
any amount of memory.

So the classification's case (a), "entailed but SMT-incomplete", reads
"entailed by the prover's theory". A goal true over the integers but not a
consequence of the `cbits` axioms is entailed by neither SMT nor Coq; it
is a **missing theory fact**. It is not a specification defect (case (b)),
and the refutation probe does not detect it.

### 4.2 The route

1. **Reduce** the goal to an ACSL `lemma` over integers, as the campaign
   did, and decide which kind of fact it is: a consequence of the `cbits`
   axioms and arithmetic, or a fact that needs distributivity or
   extensionality.
2. **Avoid the bit operation where the specification has it.** When the
   bit operation is in the specification and not in the code, write it
   arithmetically (`y % 8` for `y & 7`, `y - y % 8` for `y & -8`, for an
   unsigned `y`); the trail file already lists this lever. When the code
   has it, this lever does not apply: relating the code's `land` to `%` is
   itself a bit fact.
3. **Try the tactics on the goal**: `Wp.bitwised` and `wp:bitrange` with
   `wp:split` (sound, slow; the trail file).
4. **A consequence of the axioms** may be proved in the unit, as a helper
   `lemma` that WP proves by SMT. In version 1 a banked run uses no Coq
   and no script (`preprocessed-overlay.md`, Q10), so a helper lemma that
   only Coq proves is not banked and the goal stays open. It is used only when
   its own goal is proved. **This is a rule of the skill, with no lint**:
   C-V10 accepts the row of §4.3 whether or not the lemma is proved, and
   the loop writes that row, so nothing mechanical stops an unproved
   helper lemma. The skill tells the loop to read the lemma's goal in the
   WP report of the banked run before it adds the row: the
   `-wp-report-json` file named after the recipe log with its last
   extension replaced by `.wp.json`, defined in
   [`wp-allocation-freshness.md`](wp-allocation-freshness.md). A lint that checks it
   is Q5. Its row in the overlay is as §4.3 says.
5. **A fact that needs distributivity or extensionality** is filed for the
   SDK, with its reproducer and a proof over `Z` if the campaign has one;
   it enters by §2. Until an SDK carries it, the goal stays open
   (`RESIDUE(C)`, the catalogue row `OPEN`) and the loop works on other
   rows.
6. **A tool-limit claim** for such a goal goes through the ceiling gate as
   any other (§4.5).

### 4.3 The row of a helper lemma (C-V10)

C-V10 reads the first word of a clause, not a verdict: a clause that starts
with `lemma` cites a row of `tcb.tsv`, or `// model: <name>` when it
transcribes a theorem of the model
(`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`,
*Callees*, rule 1 of C-V10). This is by design: "step 3 recognises no
stub" (`.kb/cc-corpus.md`), and Frama-C proves a caller over an unproved
`lemma`. This specification does not change C-V10.

So a helper lemma of §4.2 step 4 cites a row of `tcb.tsv` of kind
`other`, written by the loop: `statement` the lemma's text, `where_used`
the unit, `reducibility` `HARD`. The catalogue rows proved with it read
"proved under `<id>`" (C-V10, rule 5). This overstates the trust when WP
proved the lemma, and that is the side of rigor. When an SDK lemma makes
the helper unnecessary, the loop removes the helper and its row. Whether a
citation that the lint checks against WP's result for the lemma's goal
should replace the row is Q5.

### 4.4 No toolchain proposal for a bit fact

A fact over the integers about `land`, `lor`, `lxor`, `lnot`, `lsl` or
`lsr` is never a proposal of kind `toolchain` (in the terms of
[`step3-decisions.md`](step3-decisions.md), §3.2). Such a fact is true or
false over `Z`; if true, it has a proof, and it enters only by §2. A
campaign cannot change the SDK's `cbits.mlw` (the identity stamp), and a
campaign-local theory with an unproved axiom (a `-wp-library` directory,
as the opt-in shift lemma uses) is not offered either: the person is asked
nothing, and the goal stays open until the SDK carries the lemma. This
spec does not use the kind `toolchain`. The exclusion is enforced for
`tcb.tsv` by `step3-decisions.md` (its `toolchain` row). For a
`-wp-library` directory it is enforced by
[`preprocessed-overlay.md`](preprocessed-overlay.md) (§3.2, *The loaded
libraries*): a banked run may load only a path that
`cc-run-options.txt` lists with its sha256, `cc-insert.sh run` writes a
`cc-load:` line for it, and C-V18 checks that line. So a campaign cannot
load a theory of its own, and the force-included header of the shipped
opt-in (one element of the unit's `pp-args.tsv` row,
`-cpp-extra-args=-include ${ROOT}/…/shift_optin.h`, in the form
`preprocessed-overlay.md` gives) is pinned by
sha256 in `cc-run-options.txt` with its library; every `-include` or
`-imacros` file must be in the source tree, in the overlay, or a pinned
entry.

### 4.5 The Coq attempt of the ceiling gate stays mandatory

`heavy-cap-and-ceiling-gate.md` (§4) leaves open whether the Coq attempt
should be mandatory for bit arithmetic. Answer: **yes, no class is
exempt.** Which goals are "bit arithmetic of this kind" is a judgement of
the agent; an exemption by class would let the agent skip the attempt by
naming a class. The attempt is cheap, and for a missing theory fact its
failure is expected. The claim's named obstacle is then the missing fact,
with its statement, and the claim's evidence includes the generated Coq
file, in which `land` and `lor` are `Parameter`s.


## 5. Out of scope

- Bit extensionality as an axiom (`(\forall k; bit x k <=> bit y k) ==> x
  == y`). It is true and `Zbits` proves it (`bit_testb_ext`, line 2169),
  but as an SMT axiom it has a quantifier in its hypothesis and no useful
  trigger.
- A normalisation pass for bit slices in WP (the README's class (iii)).
- Literal all-ones masks of widths other than 8, 16, 32 and 64 (the rest
  of class (ii), §1.3).
- Compiling the whole coqwp chain in the SDK build (tier 2 of the gate).
- A Why3 realisation of `cbits` for WP's Coq goals, which would make §4.1
  false.


## 6. Tests and acceptance criteria

Each can fail.

1. **The gate, at level 1** (`tests/test_templates.py`, fixtures under
   `tests/fixtures/coqwp-gate/`: a `coqwp/` directory with a minimal
   `Zbits.v` that has the theorem lines, a `Cbits.v`, and a patch
   directory). `coqwp-gate.sh --tier1` passes on the shipped
   `cbits.mlw.patch`, `Cbits.v.realization` and `_Z.v` files with the
   fixture `Zbits.v`. It fails when: a *realised* proof is `Admitted.`; a
   backing theorem is named only in a comment; an axiom of the patch has
   no entry; a `ZFORM` file is missing or holds `Admitted`; and **a false
   axiom with a realisation that names real theorems** is added. The
   fixture is the false statement
   `a + b = -1 -> lor (land a (to_uint64 x)) (land b x) = x` (x = -1,
   a = -8, b = 7 gives `2^64-1`, not -1), with the proof
   `rewrite Zbits.land_lor_distrib_r. rewrite Zbits.lor_commut.
   apply Zbits.land_1.`: the gate refuses its shape.
2. **The reproducer.** `sdks/frama-c-sdk/tests/cases/patches/partition.c`
   with: the lemma `\forall integer y; ((y & -64) | (y & 63)) == y`; the
   functions
   `unsigned long f64(unsigned long y) { return (y & -8) | (y & 7); }` and
   `unsigned long g64(unsigned long y) { return (y & ~63UL) | (y & 63); }`
   with `ensures \result == y`, and the same for `unsigned` with `-8` and
   `~63U`. **Required** on the SDK: each of these goals proved with
   `-wp-prover alt-ergo` alone and with `-wp-prover z3` alone (cvc5
   recorded). **Recorded, not required**, in `partition_campaign.c` (a
   separate check, which passes whatever the result and prints it): the
   campaign's lemma `\forall unsigned long y; ((y & -8) | (y & 7)) == y`
   and the same for `unsigned y`, whose terms carry WP's conversion masks
   (§3.4); their results are written in the README. Stock 34.0 is run once by hand (Alt-Ergo, z3, cvc5, at the
   test timeout) and the result written in the README.
3. **The negatives**, `partition_neg.c`: `((y & -8) | (y & 3)) == y` and
   `((y & -8) | (y & 7)) == y + 1` (logic form); for `unsigned long y`,
   `((y & 4294967288) | (y & 7)) == y` (masks of the 32-bit width on a
   64-bit value, false for `y = 2^32`). Each stays unproved.
4. **`cbits-z-proofs`** (§2.1, §2.3) passes on the four `_Z.v` files, and
   fails on a copy of one whose proof is `Admitted.` (its output then lists
   an axiom, not "Closed under the global context"). Its statement check
   is run on fixtures under `sdks/frama-c-sdk/tests/cases/zcheck/`, each a
   `_Z.v` file for the axiom `land_lor_partition` unless another is named,
   with the expected result (expected, not run here):
   - *must fail*: a lemma with an extra hypothesis
     (`Lemma land_lor_partition_Z (H : False) : …`), refused by `exact`;
     a file for `land_lor_partition_u64` whose lemma is weaker, with the
     added hypothesis `x = 0` (true, and proved): its type differs from
     the generated statement, and `exact` refuses it;
   - *must fail*: the aborted-lemma file (a first `Lemma … Abort.`, then a
     local `Module Z` whose `land` and `lor` return their second argument,
     then the lemma again, proved trivially). The library's lemma is about
     `AwpZ.land_lor_partition_Z.Z.land`, whose type is not convertible to
     the generated statement over the standard `Z.land`: `exact` fails;
   - *must fail*: a `Notation` that redefines `=` (or `Z.land`) before the
     lemma, with a lemma trivial under it. The generated statement was
     elaborated without it; the library's lemma has another type;
   - *must fail*: a `Section` with `Hypothesis H : False` used by the
     proof. Closing the section makes the lemma's type `False -> …`;
   - *must fail*: a local `Module Z` (with its own `Definition land`)
     hidden between two comments that hold strings
     (`(* "(*" *) Module Z. … End Z. (* "*)" *)`), followed by a lemma
     trivial over that local `Z.land`. Nothing reads the file as text, so
     whatever Coq makes of it, the lemma's type is what `exact` checks,
     and it is refused as above;
   - *must fail*: a lemma proved from a `Conjecture`, carrying
     `#[deprecated(note="Closed under the global context")]`. The note
     reaches standard error as a warning (any text there fails), and
     `Print Assumptions` and `coqchk` list the conjecture as an axiom;
   - *must fail*: a lemma proved, under `Unset Guard Checking.`, from a
     non-terminating `Fixpoint` of type `False`, with the same deprecation
     note. Standard error is not empty, `Print Assumptions` does not print
     "Closed under the global context" alone, and `coqchk -o` lists the
     constant under unsafe fixpoints. The fixture asserts the failure on
     the `coqchk` step specifically, with the output checks of the
     compilation skipped for it, so that each layer is shown to refuse it;
   - *must fail*: the same two as person-compared rows (no `mechanical`):
     the assumption check refuses them as well;
   - *pass harmlessly*: a local `Module Z` whose `land` is defined as the
     standard `Z.land`, and a `Section` with a `Variable` the proof does
     not use. Coq unfolds the first to the same term and drops the unused
     variable when the section closes, so the lemma really states the
     generated statement; the check is right to pass;
   - *must fail at generation*: an axiom whose text uses Why3's `mod`.
     `zcheck-gen.py` exits 1 naming `mod`; such a row needs a person.
5. **No regression**: the comparison of §2.2 gives "same".
6. **The build refuses a failing gate**: `fetch-sources.sh --patch-tree`
   on a tree where the gate fails exits 1 and leaves no
   `.awp-patches.sha256` (checked once on the SDK build host by removing
   the `ZFORM` entry of one lemma).
7. **The README, at level 1** (§2.1, §2.3): every axiom of
   `cbits.mlw.patch` is in the axiom table with a form that agrees with
   `coqwp-gate.sh`; every *proved over `Z`* row has its file; no row has an
   empty `axiom statement`, `proof statement` or `compared` cell; the
   `axiom statement` cell is the patch's text; the README's translation
   table equals `z-translation.tsv`; for a row marked `mechanical`,
   `zcheck-gen.py` generates a statement and it equals the `proof
   statement` cell. Fails when an axiom is added to the patch and not to
   the table, when a `mechanical` row's axiom uses Why3's `mod` (the
   generator refuses it), when a table entry differs between the
   README and the file, and when a row of `z-translation.tsv` has an
   empty `reviewed` cell. This test runs no Coq; the check by Coq is §6.4.
8. **`coq-cbits-abstract`**, in `run.sh`: WP is run on the campaign's
   lemma of `partition_campaign.c` with `-wp-prover coq -wp-session sess
   -wp-interactive update -wp-prop <lemma>`. In a mode other than `batch`,
   WP writes the Why3-generated Coq file of a goal with no saved script to
   `sess/interactive/<goal>.v` (`plugins/wp/src/ProverWhy3.ml:254-256`,
   `prepare`, `:285-297`); in `batch` it writes nothing and reports a
   missing script. The check reads that file (as `coq-script` reads
   `sess/interactive/`, `run.sh:252-256`) and requires that it exists,
   declares `land` and `lor` with `Parameter`, and holds no `Require` of a
   `frama_c_wp` or `Cbits` realisation. If it fails for the second or
   third reason, §4.1 is wrong and is revised before §4 is applied to the
   skills.


## 7. Open questions

- **Q1. Does rule 3 stand?** It forbids an unproved axiom, and removes
  D5's exception once its file is compiled. The cost is a campaign goal
  that stays open until a proof exists. Proposed: yes.
- **Q2. Is the *proved over `Z`* form good enough to enter the global
  theory?** It leaves unchecked that coqwp's `land` is `Z.land`, and it
  rests on the translation table of §2.3, which a person reviews once. Its
  statement comparison is done by Coq when the `_Z` lemma's type is
  convertible to the generated statement, and by a person otherwise. The *realised* form leaves the
  comparison of two statements to a person each time. Proposed: accept
  both, with the restriction of rule 2 and the comparison of §2.3, and say
  in the README which one each lemma has and who compared it.
- **Q3. The form with the sum** (`a + b = -1`, or `2^n - 1`) asks a solver
  to check an arithmetic side condition after matching. An alternative is
  one axiom per common mask (7, 15, 63, 4095). Proposed: the general form;
  add constants only if §6.2 shows the general form does not fire.
- **Q4. Tier 2.** Is it worth building a Why3 and Coq image in which the
  coqwp chain compiles, so that every realisation is compiled? It would
  remove the weakness of the *realised* form for all lemmas at once.
- **Q5. A checked citation for a proved helper lemma.** Should C-V10
  accept `// proved: <goal id>` on a `lemma` when a ledger the lint reads
  records that WP proved that goal in the unit? It would need the lint to
  read WP's result (the `.wp.json` report of the banked run, defined in
  `wp-allocation-freshness.md`), and a rule
  that the lemma's proof used no unproved lemma. Proposed: not now; the
  row of §4.3 is the default.


## Revision history

- **Round 1 (2026-12-26).** After review r1. The *realised* form is
  restricted to one `apply` (after at most one commutativity rewrite),
  checked by shape in tier 1 and by a person for the statement; every
  derivation needs the *proved over `Z`* form, compiled by the new SDK test
  `cbits-z-proofs` (rule 2). Rule 2's head no longer claims a compilation.
  The partition lemma is in the *proved over `Z`* form, with its backing
  theorems listed and the quote of `lor_lnot_1` corrected; the false
  fallback candidate is deleted. Bounded variants `_u32` and `_u64` are
  added for the C form, whose constants are converted (§1.1, §3.1). The
  trigger has the constant first; §6.2 requires Alt-Ergo alone and z3
  alone. §2.1 names who runs each check (tier 1 in `patch_tree` before the
  stamp; the `_Z.v` compile in `run.sh` through `frama-c-sdk-exec`; the
  README check at level 1). §4 says what a Coq script through WP can prove
  (expected: not the partition), adds the arithmetic and tactic levers,
  gives a helper lemma a row of kind `other` under C-V10 unchanged (Q5 for
  the alternative), drops the kind `toolchain` for bit facts, and answers
  the question of `heavy-cap-and-ceiling-gate.md` §4 (the Coq attempt stays
  mandatory). D5 leaves the exception once its file is compiled. Rule 1
  allows the `cint` predicates. Rule 5 names the comparison and its
  residual risk. Class (ii) is described as stock 34.0 covers it. The list
  of files is completed (§3.3). Tests §6.1, §6.3, §6.4, §6.6 and §6.8 are
  new or extended.
- **Round 2 (2026-12-26).** After review r2. New §2.3: the README's axiom
  table holds both statements and who compared them; a translation table
  from the Why3 symbols to `Z`, each entry citing its definition in
  `cint.mlw` or `cbits.mlw`, reviewed once by a person; a mechanical
  comparison (level-1 test, §6.7) when the `_Z` lemma is the literal
  translation, the reviewer of the patch otherwise. `land_to_uint32_mask_Z.v`
  is restated in that form. Rule 2, the *Trusted base* sentence and Q2 say
  so. §6.8 runs WP with `-wp-session` and `-wp-interactive update` and
  reads `sess/interactive/`, as WP 34.0 writes the generated file only
  outside `batch` mode. §6.2 separates the required cases from the
  campaign's lemma, which is run and recorded in `partition_campaign.c`;
  §3.4 agrees. §4.2 step 4 and §4.4 say which requirements are rules of
  the skill with no lint; Q5 names the WP report of the banked run.
- **Round 3 (2026-12-26).** After review r3. §2.3: a list of identity
  tokens, and refusal of `mechanical` for any other token without a table
  entry (Why3's `div` and `mod` truncate, so they are not identity
  tokens); the six conditions of the mechanical comparison (the axiom's
  tokens, the translation, a fixed file header with nothing that can
  redefine a symbol or add a hypothesis before the lemma, a strict lemma
  line with no binder before the colon, the end of the file, no other `.v`
  file in the directory); a person reads the whole file otherwise. §6.7
  has a failing fixture for each bypass. The restated
  `land_to_uint32_mask_Z` keeps the parentheses of the patch's axiom.
  "D5" names decision D5 of `design/frama-c-34-plan.md` throughout; the
  WP report of the banked run is defined by reference to
  `wp-allocation-freshness.md`, not by a decision id.
- **Round 4 (2026-12-26).** After review r4. The comparison of a *proved
  over `Z`* row with its axiom is now done by Coq, not by reading the
  `_Z.v` file: the test generates the statement from the axiom and the
  translation table (`zcheck-gen.py`, `z-translation.tsv`; identity
  tokens and the `div`/`mod` exclusion kept), elaborates it in a check
  file of its own before it loads the `_Z.v` file as a library
  (`Require`, no `Import`, full name), and requires `exact` to accept the
  library's lemma, `Print Assumptions` to be closed and `coqchk` to list
  no axiom. The six textual conditions of round 3 are removed; the
  `_Z.v` file needs only to compile. The gate's early `ZFORM` refusals
  add `Abort`. §6.4 has the bypass fixtures (aborted lemma with a local
  `Module Z`, `Notation`, `Section` hypothesis, strings in comments, an
  extra binder), each expected to fail, and two harmless variants
  expected to pass, with the reason; §6.7 runs no Coq.
- **Round 5 (2026-12-26).** After review r5. The outputs of Coq are read
  whole: standard error must be empty (a warning, which may carry an
  author's text, fails), standard output must be exactly the expected
  line, and every list of the `coqchk -o` summary must be empty (axioms,
  type-in-type, unsafe fixpoints, assumed positivity). A new assumption
  check, a `Print Assumptions` file the test writes, runs for every
  `ZFORM` row, the person-compared ones included; the author's own
  `Print Assumptions` line is not read. `coqchk` runs with `-norec` on
  the two files of the fresh directory, the standard library taken as
  checked, each call under `timeout 120` (superseded at implementation:
  `coqchk` runs recursively, §2.3). Each
  row of `z-translation.tsv` has a `reviewed` signature, required at level
  1. New failing fixtures: a `Conjecture` and an unguarded fixpoint, each
  with a deprecation note that copies the expected output. The hidden-
  definition fixture is worded as a hidden local `Module Z`.
- **Round 6 (2026-12-26).** After review r6. The `-norec` form over both
  module names is marked to be confirmed at implementation (it was not
  kept: see *Implementation round*); the
  unguarded-fixpoint fixture asserts its failure on the `coqchk` step.
- **Routed item (2026-12-26).** §4.4: the exclusion of a campaign-local
  `-wp-library` theory is no longer "a rule of the skill, with no lint";
  it is enforced by the sha256 pin, the `cc-load:` line and C-V18 of
  `preprocessed-overlay.md`.
- **Routed item 2 (2026-12-26).** §4.4: the opt-in's force-included header
  is pinned by sha256 with its library, and every `-include`/`-imacros`
  file is confined to the source tree, the overlay or a pinned entry, as
  `preprocessed-overlay.md` (round 4) now specifies.
- **Consistency review (2026-12-26).** §4.2 step 4: a helper lemma is
  proved by SMT only in version 1 (no banked run uses Coq or a script,
  `preprocessed-overlay.md` Q10). §4.4: the opt-in's force-include is
  written as the one `pp-args.tsv` element
  `-cpp-extra-args=-include ${ROOT}/…/shift_optin.h`.
- **Implementation round (2026-12-27).** §2.3, *Scope and cost of
  `coqchk`*: the command is the recursive one, `coqchk -o -silent -Q . AwpZ
  AwpZ.<axiom>_Z AwpZ.<Assume|Check>_<axiom>`, 17 s and 177 MB a call.
  `-norec` takes one module per flag, and with it on both modules `coqchk
  -o` lists 26 constants of the standard library (admitted dependencies of
  `Nat` and `ssrunder`) under *Axioms*; §2.3 forbids widening the check, so
  the standard library is re-checked instead of trusted.

## Implementation (2026-12-27)

What was confirmed or decided at implementation, and what differs from the
text above.

- **`coqchk -norec`.** It takes one module per flag (`-norec <module>`);
  given both names after one flag, the second is checked recursively. With
  `-norec` on both modules, `coqchk -o` lists under *Axioms* the
  constants of the admitted dependencies the proofs reach (26 entries of
  the standard library: `Nat.PrivateImplementsBitwiseSpec.*`,
  `ssrunder.Under_rel.*`), so its lists are never empty. As §2.3 says, the
  check was not widened: `coqchk -o -silent -Q . AwpZ AwpZ.<axiom>_Z
  AwpZ.<Assume|Check>_<axiom>` runs recursively, re-checking the standard
  library the two files load. Measured on the host's Coq 8.20.1: about 17 s
  and 177 MB a call, every list `<none>`. `coqchk` prints its summary on
  standard error and nothing on standard output with `-silent`; the check
  requires exactly that (exit 0, empty standard output, the summary block
  verbatim, its two *Theory* lines included).
- **Where the checks live.** `sdks/frama-c-sdk/tests/cases/zcheck/zcheck-run.sh`
  runs one check (`assume` or `statement`) in a fresh directory, through
  `frama-c-sdk-exec` in the workshop or the `coqc`/`coqchk` of
  `ZCHECK_COQBIN`; `run.sh` (`cbits-z-proofs`) and the level-1 test
  `TestCbitsZProofsCoq` (with `CC_TEST_COQ`, skipped without) both drive it.
  `--coqchk-only` skips the output checks of the compilations for the
  unguarded-fixpoint fixture (§6.4). `zcheck-gen.py --rows` prints the
  README's axiom table, from which `run.sh` takes the *proved over `Z`* rows
  and which of them are `mechanical`.
- **The fixtures of §6.4**, run with the host's Coq 8.20.1: each must-fail
  fixture fails at the compilation of the test's file (`exact` refuses the
  type; for the `Conjecture`, the deprecation warning on standard error),
  the unguarded fixpoint at `coqchk` (*unsafe (co)fixpoints*:
  `AwpZ.land_lor_partition_Z.loop`), the two harmless variants pass, and an
  `Admitted` copy fails the assumption check (*Axioms:*). Two fixtures
  silence a warning of their own (`notation-overridden`,
  `comment-terminator-in-string`) so that the layer they test is `exact`,
  not the empty-standard-error rule; the `Notation` is declared in
  `type_scope`, where `=` lives.
- **Tier 1 on `Zbits.v`.** 34.0's `Zbits.v` declares three `Parameter`s
  (`lsl_undef`, `lsr_undef`, `zbit_test_undef`: values of undefined shifts,
  of inhabited types, assuming no fact). The admit-free check of `Zbits.v`
  refuses `Admitted`, `admit`, `Axiom`, `Conjecture` and `Abort` outside
  comments; `Parameter` is refused in a `_Z.v` file only. The gate passes on
  the coqwp of the 34.0 archive and on the fixture
  `tests/fixtures/coqwp-gate/coqwp/Zbits.v`. It also refuses a *proved over
  `Z`* axiom that has a `Lemma` in `Cbits.v.realization`, or whose file the
  realisation's comment does not name, and a `BACK`/`ZFORM` entry that names
  no axiom of the patch.
- **Read in the 34.0 release archive** (the tarball `fetch-sources.sh` pins,
  sha256 checked): `cbits.mlw.patch` with the three axioms applies to its
  `cbits.mlw` with `patch -F0`, at no offset, and reverses; tier 1 of the gate
  passes on its `coqwp/` with the realisation appended. The translation table
  cites its lines (`cint.mlw`: `is_uint32` 40, `is_uint64` 42, `max_uint32`
  26, `max_uint64` 28, `to_uint64` 102-108; `cbits.mlw`: `use
  int.ComputerDivision` 16, `lnot` 23, `land` 25-26, `lxor` 28-29, `lor`
  31-32). One row per symbol, with `arity`; the README shows the `why3`,
  `z`, `defined_at` and `reviewed` columns. The host's opam switch, where the
  Coq checks ran, has Frama-C 32.1 with the same Coq 8.20.1; its `Zbits.v`
  is that of 34.0 but for line numbers.
- **Signatures.** The `reviewed` cells of `z-translation.tsv` and the
  `compared` cells of the six *realised* rows read `PENDING-PERSON`: no
  person has checked them. `zcheck-gen.py --signatures` accepts only
  `<login> <YYYY-MM-DD>`, the login (`[a-z0-9][a-z0-9-]{0,38}`) listed in
  the patch directory's `SIGNERS` file (empty) and the date a real one not
  after today, naming each other row, and runs in
  `coqwp-gate.sh --tier1` (so `fetch-sources.sh` writes no stamp) and in
  the SDK test `cbits-z-proofs`: the patch set cannot ship until the
  maintainer signs. Level-1 tests sign a copy with a person's name.
- **The patch read whole.** Its first two lines are the `--- `/`+++ `
  header and every later line belongs to a hunk: GNU `patch` applies a
  normal, ed or headerless diff found before the header, so any such text
  is refused, as are `\\ No newline` lines and non-ASCII blanks. The gate
  then takes the stock `cbits.mlw` as the patched one with the patch
  reversed, and requires the patched file, GNU `patch` on the stock, and
  the hunks it read applied to the stock (`--rebuild`) to be byte-identical;
  the derived stock's sha256 must be the pinned one of 34.0's `cbits.mlw`
  (`cbits.mlw.stock.sha256`), so text already in the tree is refused.
  `SIGNERS` shows a listed login, not a person: the control is the review
  of each change to it, and a level-1 test prints its logins.
  `Zbits.v` is checked against an allow-list of the commands of 34.0's
  file and its five `Require`s; attributes `#[`, `Admit`, `Load` and
  `bypass_check` are refused there and in the `_Z.v` files.
- **The axioms of the patch.** `zcheck-gen.py` reads them as Why3 does:
  comments removed (nested, `(*)` opening none), an axiom's text running to
  the next declaration keyword, which must be in the hunk. It refuses any
  other declaration keyword in the added text (`lemma`, `goal`, `val`,
  `function`, `predicate`, `constant`, `type`, `use`, `clone`, `meta`, …),
  an `axiom` that does not start its line or has not `<name>:` on it, a
  comment or a context line inside an axiom's text, a string or an
  attribute, a removed line and hunk counts that do not match. The gate,
  `apply.sh` and `framac-identity.sh` use this reader; the last two look
  for each name as an `axiom`, `lemma` or `goal` of the whole installed
  `cbits.mlw`, comments removed. The placeholders of a table form are
  replaced in one pass, so a variable named `u` or `v` is not captured.
  The three `Parameter`s of 34.0's `Zbits.v` are allowed by name and type
  only; `Hypothesis`, `Variable`, `Context`, `Declare` there are refused.
- **The generator.** A literal with a leading `-` is one token where the
  `-` cannot be binary (`a + b = -1` is copied as `-1`, not `- 1`); an
  argument of a table symbol is a bound variable, a literal or a
  parenthesis; a parenthesised argument that is one table form already in
  parentheses is not wrapped twice (`(land (to_uint64 z) m)` gives
  `Z.land (z mod 2^64) m`). Hexadecimal literals, `not`, `<->`, `>=` and
  every symbol without a row are refused.
- **Q10 of `preprocessed-overlay.md`.** No conflict: the Coq checks of this
  spec run when the SDK is built and tested, on files of the patch
  directory, never in a campaign's banked run, which still refuses `coq`,
  `rocq`, `script` and `tip`. The axioms reach a campaign as Why3 axioms
  that Alt-Ergo and Z3 use. The check is the form Q10 names as the sound one
  (statement elaborated with no author byte, proof loaded by `Require`, the
  kernel comparing the types, `coqchk` as the verdict); a later
  specification for Coq in banked runs could reuse `zcheck-run.sh`. §4.2
  step 4 already says a helper lemma is proved by SMT only.
- **Not done here**, as each needs an SDK build or a workshop: the SDK
  checks of §6.2, §6.3 and §6.8 (written in `run.sh`, not run), the
  comparison of §6.5 (a maintainer step before a release), §6.6 on the
  build host (its level-1 counterpart, `test_failing_gate_writes_no_stamp`,
  passes), and the run of stock 34.0 on the reproducer. The answer to
  `heavy-cap-and-ceiling-gate.md` §4 (§4.5) is in the skill text, not in
  that design file.
