# Residue triage — byte-model discharge, VC-generation artifacts, store-bloat

Moved verbatim from `../SKILL.md` (§5 step 4b and §6 cases (b′)/(b″)). Read before labelling any
goal residue, a ceiling or a tooling artifact. Section references (§0, §4b, §6, §8e) point into
`../SKILL.md`; paths are relative to the skill folder, as in `../SKILL.md`; `[[...]]` names are
project-memory notes, not files in this folder.

## Second-model (byte-model) discharge (§5 step 4b)

**Second-model (byte-model) discharge — a convergence lever for cast/region residue, between
spec-authoring and Coq.** When a probe-confirmed goal is a **cast/region** case (pointer-cast
load/store, `*(void**)`/`*(char**)`, CONTAINER_OF) that times out under the default `Typed` model,
try the opt-in **`-wp-model bytes` separate pass** (the `frama-c-launch` profile / `verify-bytes.sh`
on the patched dev build) *before* concluding residue. **Banking discipline:** (i) tag each goal
**bytes-banked vs Typed-banked** and **never double-count** — key the diff by `(function, property,
line)` via `-wp-report-json` (see the `frama-c-internals` skill §6); (ii) bank only **sound** closes
(`Valid`, **no `+cast`** — vacuity risk — **no admit**); a goal that closes only at a **larger
`-wp-timeout` is still soundly Valid** (timeout is a budget cutoff, not unsoundness) — **but record the
closing `-wp-timeout` in the bank entry and raise `verify-bytes.sh`'s default to it, or the default
profile run won't reproduce the Valid** (a budget-dependent bank that isn't recorded is not
reproducible); (iii) **honest
scope** — the byte model banks the recast-pointer *derefs* and *some* byte-range `\valid`, but **not**
the nonlinear core; never report "bytes solved the cast residue." **Byte-range-`\valid` convergence
ladder** (for the byte model's own residue): **budget** (raise `-wp-timeout`) → **range→point /
range-subsumption ACSL lemma** (`{L}`-labelled; a pure-logic instantiation tautology) → **Coq**. The
residual core (pointer-difference reasoning under the byte model, `\forall`-instantiation, nonlinear
`block_size*num_blocks`-style byte ranges) is Coq territory; what stays open is **Coq-attempted**
residue. (W5 effect: a *banked* byte-model close earns a **likelihood ↓**; a byte-model pass that
merely finds 0 counterexamples on the residue is corroboration → **residual-weight ↓** only — see
`frama-c-launch/references/ebios-feedback.md`.)

## (b′) VC-generation artifacts — diagnose to a minimal reproducer (§6)

**(b′) Non-entailed AS GENERATED but the property is TRUE — a VC-generation artifact (a Frama-C
bug/normalization issue), NOT a "tool quirk" to relabel.** The counter-model probe can come back
showing the goal is *literally* unprovable — e.g. WP prints `Prove: ta_tmp = false` with `ta_tmp` a
**free, unconstrained variable** — yet the underlying property genuinely holds. This is the
**most seductive relabel**: it looks like an inherent ceiling ("WP just can't frame this"), and
parking it as class-A is the same exempt-bucket failure as a bare `COQ-NEEDED`. **The rule: a
true-but-unprovable goal is a defect to DIAGNOSE TO A MINIMAL REPRODUCER, never a ceiling to
assert.** The diagnosis is a GATE with the same rigor as the refutation probe — **bisect the
artifact**: rewrite the program structure to an equivalent (e.g. a `switch` ⇄ the byte-identical
`if`-chain), flip the model (`-wp-model bytes` ⇄ typed), or toggle a sound normalization option, on a
**6-line twin**, until one variant proves with the *same contracts*. A variant that proves with
identical specs **localizes the artifact** and refutes the ceiling claim — and usually names the fix.
Only a reproducer earns the "tooling artifact" verdict; without it you have *laziness wearing a tool's
name* (the [[framac-negative-claims-must-be-grounded]] rule). Worked instance (libbpf
`btf_type_size`): the `assigns \nothing` check on a `return callee();` in a **`switch` default**
emitted exactly that degenerate `ta_tmp = false`; the equivalent `if`-chain proved with identical
`assigns \nothing` contracts in either model ⇒ a WP **switch-framing bug**, fixed by the sound CFG
normalization **`-simplify-cfg`** — which closed not just the frame goal but the whole unit (48/56
Coq-partial → **27/27 pure SMT**, the earlier `to_sint32`/Coq "wall" exposed as a raw-switch-CFG
artifact too). **Try `-simplify-cfg` early** when a `switch`/`break`/`goto`-heavy function leaves a
frame or postcondition goal that "no prover closes". Capitalize each such finding to `getting-better/`
(it is a sound-option/Frama-C-behaviour gap, not a spec defect). See
[[wp-switch-default-return-assigns-frame-bug]].

## (b″) Store-bloat is class-C, never a ceiling (§6)

**(b″) STORE-BLOAT is class-C, never a ceiling — the specific trap, gate-enforced (`no-ceiling.md`).**
A goal that **proves 1/1 in isolation but times out inside a big function** is store-bloat, not a tool
limit: the VC carries too much accumulated context (string-literal `Init` hypotheses, memory-symbol
proliferation across a switch, an un-framed callee). It reads *exactly* like a ceiling and is the
single most-recurring premature class-A (5× in this project). **Class-C levers, in order:** the
**Coq escalation** (Coq's `clear` the irrelevant hyps + `assumption`/frame tactics are immune to the
SMT saturation that causes the blow-up — this is the mandatory lever the discipline names, and it was
skipped every time it recurred); a **checkpoint-slice** ([[wp-flag-stability-checkpoint-slice]]); or
reducing the analyzed context. **A class-A / "ceiling" label is UNWRITABLE by the producer's say-so:**
run `config/skills/sl-internal/scripts/no_ceiling_gate.py` — it REJECTS (→ class-C) any ceiling claim
that lacks a *named goal-dump* + a *non-proving minimal twin* + an *attempted-and-failed Coq residual*
+ a *not-store-bloat verdict*, and marks a bundle-complete-but-undisjointly-attested one `PENDING`
(an open class-C row). `bin/framac-gen-report.sh --lint` rejects a `CEILING-*` report row without its
bundle. "I tried several levers, it's hard" is **not** the bundle; reading the actual goal is step one.
