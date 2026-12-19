# Verification depth ladder — breadth, risk classes, failure shift, ghost-fiat audit

Continuation of `../SKILL.md` §4b (the three tiers and "Climb by risk" stay there). Moved here
verbatim; section references (§4b, §6, §8b, §8e) point into `../SKILL.md`, and paths are
written relative to the skill folder, as in `../SKILL.md`.

## Breadth: a SLICE witnesses the class; the DEFAULT deliverable is the WHOLE-FUNCTION in-situ proof
The ladder above is the *depth* axis (what property); this is the *breadth* axis (how much of the unit).
A **guarded-site slice** — a small driver modeling one site (an E2BIG bound, a `sh_link<sec_cnt` check, a
`vlen` member walk) with the site's envelope as `requires` — is a legitimate **WITNESS of the
memory-safety class** at that site, and it settles the anti-vacuity question (remove the guard => the
access goes Unproved). **But a slice is NOT the terminus. By DEFAULT drive every in-scope unit to
WHOLE-FUNCTION IN-SITU on the real TU** — all paths, the full body, the actual callees (contracted
leaf-first) — not a slice. A function proven **only** at slice-level, with its full body store-bloated or
deferred, is **class-C unfinished work** (the whole-function in-situ proof is the missing lever), never
"done"; record it class-C, and carry the slice in `formal-tests.tsv` as the **interim witness**. The
slice's second, diagnostic job: **localize a residual** — slice proves AND full-body times out => the
residual is a **store-bloat artifact blocking rigor, not a safety gap** (see [[no-ceiling-gate]]); slice
*also* fails => a real gap. When the whole-function proof store-bloats, the required closure ladder is:
**Typed-vs-bytes model split · `-simplify-cfg` · a proven region/derivation LEMMA fired at the site ·
checkpoint-slice · context reduction · Coq-clear escalation** — never relabeling the slice as the
deliverable. (Worked: libbpf `relo_core`/`linker`/`btf_dump` guarded sites are slice-WITNESSED for the
memory-safety class but stay **class-C until whole-function in-situ**; the `btf_validate_type` member-walk
slice proves the *same* walk that store-bloats in-situ, so the store-bloat blocks the whole-function
rigor, not the safety — the closure is the envelope-carry-across-switch store-bloat.)

## The ladder retires the EBIOS risk classes in order (no-blend, operationalized)
**Tier 1 retires the memory-safety class** (OOB/overflow on parse bytes — e.g. wolfSSL OS1/OS2);
**Tiers 2–3 retire the logic / policy class** (path validation, signature acceptance, downgrade — wrong
accept/reject decisions in well-typed, in-bounds code, which RTE *cannot* reach). A campaign must
**never** report a Tier-1 result as covering a Tier-3 risk — that is the no-blend violation the
crosswalk and §8e guard.

## The dominant failure shifts as you climb — and the catcher must too
At Tier 1 the coherent-and-wrong is a **missing guard**; at Tiers 2–3 it becomes a **missing case /
incomplete meta-property** ("we never modelled renegotiation"). So the refinement that adds use cases
and behaviours you did **not** first imagine is **not ad hoc** — it is the **operational cycle**
(gap-doc → re-plan), and it must be **driven by the disjoint completeness catchers** (Gate C′ / the
completeness critic / the EBIOS reviewer surfacing an omitted scenario), never by whoever happens to
notice. Higher tiers raise the human-terminus stakes: only a person reading the requirement/policy can
finally say "a behaviour is missing."

## The ghost-fiat antecedent (continues §4b "The ghost-fiat trap")

**But a GREEN Tier-3 result has a failure mode the base gates (§6) must probe: the ghost-fiat
antecedent.** A HAPPY property is typically proved as `ghost ⟹ property`, the ghost established by a
model function (`//@ ghost sc_model_*();`) whose `ensures` asserts the needed fact. If that `ensures`
is **postulated, not derived from a real contract**, the proof is **semantically vacuous** — it proves
`ghost ⟹ property` soundly while *nothing proves `ghost`*. This is distinct from **structural** vacuity
(zero instrumented asserts): here the asserts DO expand and discharge, so **macsl's own non-vacuity gate
does not catch it**, and neither does Gate C's *code* mutation (the ghost is set by fiat regardless of
the body). It is a **Gate-B-adjacent smuggled behavioural assumption wearing a ghost's clothes.** The
per-unit Tier-3 gate therefore adds:

- **Ghost-antecedent audit (on any all-`Valid` Tier-3 result).** For every HAPPY property, trace its
  antecedent to either (a) a **derived** leaf `ensures` a real callee/`G_kernel` contract discharges,
  **non-vacuity-witnessed** (restore the weak/empty leaf frame → the dependent conclusions redden), or
  (b) a **NAMED, source-auditable axiom** (a `GA_*` gluing / `SB_*` behavioural assumption) in the TCB.
  A ghost model function with a postulated `ensures` and no such backing is a **semantic-vacuity FAIL** —
  classify it exactly like a smuggled Gate-B axiom (assumed, never proved), **never PROVEN**. And the
  property must be closed as a **universal over all its vectors** (each PROVED or explicitly
  CARVED/REFUTED — never silently green). *Worked reference: snapd RS1 "root unrecoverable" —
  `sc_model_drop_complete` fiat → derived leaf `ensures` → 8-vector closure (6 proved, 2 refuted); see
  `the-snap-story.md`, `recover-root.md`, `ghost-fiat-pattern.md`.*
