# The bitwise-SMT incompleteness trail (true-but-hard, bitmask sub-case)

A durable companion to the filed item `bugs-to-report/wp-bitwise-smt-incompleteness/`. Read
this when a WP goal over `&`/`|`/`~` won't discharge and you need to know whether to fight it,
trust it, or route it.

> **Describes Frama-C 32.1; paths and line numbers were not re-read on 34.0.** The project now
> pins 34.0 (Selenium), whose source tree moved (`src/plugins/wp/*.ml` → `plugins/wp/src/*.ml`,
> `src/kernel_internals/` → `src/kernel/internals/`, …): the full mapping is in `../SKILL.md`.

## What it is (and is NOT)
- **Residue class: (2) true-but-hard** — the goal is valid, has no counter-model, and is closed
  by Coq or the `wp:bitrange` tactic. It is **prover-automation incompleteness**, *not*
  unsoundness and *not* a model-limitation. Distinct from the `wp-cast-region-soundness` trail
  (class 3): there the fact is *discarded by the encoding*; here it is *present but unfound*.
- **Encoding:** WP lowers `&`/`|`/`~` to Why3 `land`/`lor`/`lnot` (axiomatized, **not** native
  bitvectors). Z3's BV theory is therefore never engaged on these goals.

## The discriminator (which facts fail)
Verified on Frama-C 32.1, Alt-Ergo 2.6.3 + Z3 4.13.3 (`reproducers/bitwise_lemmas.c`):
- **Discharge (OK):** anything with the constants `0`/`~0` (`a&0==0`, `0|a==a`, `a&~0==a`),
  commutativity (`a|b==b|a`), and the shift/div bridge (`a>>1 == a/2`).
- **Reliably FAIL:** monotonicity/bound + composition — `(a&b) ≤ a`, `a & ~a == 0`,
  `d < m ⟹ (d & ~m) < 2^63` (the `tnum_step` shift-safety case).
- **FLAKY** (prove on some runs only; solver/tactic-order nondeterminism, so unsafe to gate on):
  `(a&b) ≤ b`, `(a&b)&~a == 0`, `m ≥ 2^63 ⟹ ~m < 2^63`.

## What to do when you hit it
1. **Confirm the class** with the refutation probe (supply the negation antecedent — it does not
   flip to `Valid`, and there is no counter-model → not class 1).
2. **Avoid it if you can** — reformulate to a `~`-free / constant-anchored form (e.g. use
   `cap_combine`/`cap_intersect` `|`/`&` algebra and the `0`/`~0` identities, not `cap_issubset`'s
   `& ~`); or express the measure arithmetically (the `>>1 == /2` bridge turns a bitwise loop
   variant into `a/2`, which *does* discharge — this is how `tnum_mul` termination was closed).
3. **If unavoidable:** `wp:bitrange,wp:split` (sound bit-blast) closes most of them but is slow
   (~64 subgoals/word) and order-flaky — usable for a one-off proof, not a routine gate. Else
   demote the op to a *Specified* stub whose faithful contract is trusted, and **ledger it**
   (loud residual; never `\trusted`/`Admitted`/lemma-as-axiom).

## A missing theory fact: no Coq route (Frama-C 34.0)
Rules of `design/wp-cbits-mask-partition.md` §4. Some true bit facts are not consequences of
WP's `cbits` theory at all, and neither SMT nor Coq proves them through WP.

- **What a Coq script through WP sees.** WP reaches Coq through Why3; the generated file declares
  `land`, `lor`, `lxor`, `lsl`, `lsr` and `bit_test` as `Parameter`s and the axioms of
  `cbits.mlw` (with the SDK's patch) as `Axiom`s; WP 34.0 does not use `coqwp/` (the SDK test
  `coq-cbits-abstract` checks the `Parameter`s). A script proves what follows from those axioms
  and arithmetic, never a fact that needs distributivity of `land` over `lor` or bit
  extensionality: no axiom gives either. The partition `((y & -8) | (y & 7)) == y` is such a
  fact. The axioms `land_lor_partition{,_u32,_u64}` state it; their Coq proofs over `Z` are
  checked, but they do not ship until the WP checks, the comparison on the corpus and a person's
  signatures are done (the README of `wp-cbits-bound-lemmas/`, *Not yet done*). Until an SDK
  carries them, the partition is a missing theory fact.
- **Classify it.** A goal true over the integers but not entailed by the `cbits` axioms is a
  **missing theory fact**: not case (a) of the classification (which reads "entailed by the
  prover's theory"), not a specification defect (case (b)); the refutation probe does not detect
  it.
- **The route.**
  1. *Reduce* the goal to an ACSL `lemma` over integers and decide which kind of fact it is: a
     consequence of the `cbits` axioms and arithmetic, or a fact that needs distributivity or
     extensionality.
  2. *Avoid the bit operation where the specification has it:* when it is in the specification
     and not in the code, write it arithmetically (`y % 8` for `y & 7`, `y - y % 8` for
     `y & -8`, for an unsigned `y`). When the code has it, this lever does not apply: relating
     the code's `land` to `%` is itself a bit fact.
  3. *Try the tactics:* `Wp.bitwised`, and `wp:bitrange` with `wp:split` (sound, slow).
  4. *A consequence of the axioms* may be proved in the unit as a helper `lemma`, **only by
     SMT**: in version 1 a banked run uses no Coq and no script (`-wp-prover` refuses `coq`,
     `rocq`, `script`, `tip`; design/preprocessed-overlay.md Q10), so a helper lemma only Coq
     proves is not banked and the goal stays open. Use the helper only when its own goal is
     proved: read the lemma's goal in the WP report of the banked run (the `-wp-report-json`
     file named after the recipe log with its last extension replaced by `.wp.json`) before you
     add its row. This is a rule of the skill, not a lint: C-V10 accepts the row either way.
  5. *A fact that needs distributivity or extensionality* is filed for the SDK, with its
     reproducer and a proof over `Z` if the campaign has one; it enters only by the *Admission*
     rule of `wp-cbits-bound-lemmas/README.md` (a Coq proof, checked by the SDK tests). Until an
     SDK carries it, the goal stays open (`RESIDUE(C)`, the catalogue row `OPEN`); work on other
     rows.
  6. *A tool-limit claim* for such a goal goes through the ceiling gate as any other.
- **The row of a helper lemma (C-V10, unchanged).** A clause that starts with `lemma` cites a row
  of `tcb.tsv`, so a helper lemma has a row of kind `other` written by the loop: `statement` the
  lemma's text, `where_used` the unit, `reducibility` `HARD`; the catalogue rows proved with it
  read "proved under `<id>`". When an SDK lemma makes the helper unnecessary, remove the helper
  and its row.
- **No toolchain proposal for a bit fact.** A fact over the integers about `land`, `lor`, `lxor`,
  `lnot`, `lsl` or `lsr` is never a proposal of kind `toolchain`, and a campaign-local theory with
  an unproved axiom (a `-wp-library` of its own) is not offered either: the person is asked
  nothing, and the goal stays open until the SDK carries the lemma. A banked run loads only the
  libraries `cc-run-options.txt` pins by sha256 (C-V18 checks the `cc-load:` line).
- **The Coq attempt of the ceiling gate stays mandatory**, for bit arithmetic as for any class:
  no class is exempt. For a missing theory fact its failure is expected; the claim's named
  obstacle is then the missing fact, with its statement, and its evidence includes the generated
  Coq file, in which `land` and `lor` are `Parameter`s.

## The fix (filed)
Add a proved `land`/`lor`/`lnot` monotonicity+bounds lemma library to the WP Why3 preamble (one
offline Coq proof each, then available to Alt-Ergo by E-matching) — would remove all three of the
campaign's bitwise residuals at once. Alternatives (BV routing, faster bitrange) in
`bugs-to-report/wp-bitwise-smt-incompleteness/REPORT.md` §"Suggested fixes".

## Provenance
Surfaced by the `linux-api` campaign (`linux/linux-acsl`): `tnum_step` shift (1 residual of 12),
the `security/` capability lattice (`cred.h` subset/drop laws), reconfirmed as a cross-subsystem
pattern. Reproducers + `verify.sh` under the filed item.
