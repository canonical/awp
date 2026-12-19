# Loop-scope nesting: forwarding the self-description, and why loops nest

Loaded on demand from `../SKILL.md` (sl-monitoring-sl). `Gate S` below is the
skill-consistency check defined there.

## Forwarding the self-description — the cross-loop source-of-truth check

A monitor's disjointness from its base loop is, at bottom, a **claim about sources**:
the monitor must judge from `U_top`/`L_top` and the base's *returned outputs*, never
from a source the base produced or read off its own artifact. SL-1.0 (see
`sl-internal`) makes that claim *checkable* — but only if the controlling loop can see
the base's **source registry** (the ids, types, provenances and `produced_by` of the
base's sources), without seeing the sources' *contents*. That registry is exactly what
the base coordinator owns: it owns the base loop's `*.sl.json` (see `sl-builder`).

- **On request from the controlling loop, the base coordinator forwards its
  `*.sl.json`.** It is request/response: the base coordinator *chooses* to expose its
  self-description; nothing crosses unbidden. If it declines or cannot, the monitor
  records the cross-loop disjointness as **asserted, not verified** — never a silent
  PASS.
- **Only the registry crosses, never the artifacts.** The forwarded JSON carries
  source *metadata* (id, type, provenance, `produced_by`, bounds-by-id) — not the
  implementation, not the deciding actor's rationale. The monitor's forbidden move
  (reading the base's implementation or rationale) is preserved intact: it learns
  *that* the base owns source `X` produced by actor `Y`, never *what `X` contains*.
- **The controlling loop then runs the cross-loop source-of-truth check.** Holding
  both registries, the monitor's coordinator verifies the two evidence bases do not
  collide:
  - `M.bound_sources ∩ B.internal_sources = ∅`, where `B.internal_sources` are base
    sources with `produced_by != null` or `provenance ∈ {endogenous, internal}`. A
    non-empty intersection means the monitor is bounding itself on something the base
    *produced* — the cross-level form of self-certification / blend. The **only**
    sanctioned base→monitor channel is the `sub_loop` bridge row (`expands_to:
    <base-id>`) whose returned outputs `L_top` references — a mediated link, not a
    direct read of base-internal sources.
  - Any **shared source id** whose `(type, provenance, produced_by)` disagree across
    the two registries is a genuine *conflict in the sources of truth* — the same name
    denoting two different things across levels — and is flagged. A shared id is
    legitimate **only** when it denotes the genuinely-same **exogenous** authority both
    levels cite (e.g. one global spec); a shared *internal* id never is.

This is the no-blend rule at loop scope: a *claimed* cross-level separation may never
stand in for a *checked* one. The same check is run at build time by `sl-builder` when
it drafts a nested design, so the conflict is caught before the loops ever run.

## Why a loop is nested at all: the un-squeezed coordinator (and where the regress stops)

Skills are the most visible soft output a monitor audits, but they are not the deepest
reason a loop is nested inside another. **Every squeeze loop has exactly one actor it does
not itself squeeze: its coordinator's *editorial* judgment** — the soft-side approval
(Gate~A) of whether a deliverable is a faithful reading of `U`. No disjoint `(U,L)` pair is
held over it; inside its own loop the coordinator is the judge of last resort. So the *soft
half* of every loop funnels through an un-squeezed judge — a structural hole the loop's own
apparatus cannot close, because closing it would require an actor the loop does not contain.
(The *hard half* — Gate~B/C against the executable `L` — has no such hole: it is mechanical.)

**This is the reason to nest.** Wrapping a base loop in a monitor loop is the general move;
auditing the base loop's *skills* (the rest of this skill) is one case of it. The monitor
holds a disjoint `(U,L)` over the base loop's **soft outputs as a class** — its learned
skills *and* the editorial readings its coordinator accepted — squeezing them against the
base loop's own `U` and `L` from outside the base loop's actors. Gate~S (one skill) is the
per-skill instance; auditing the base coordinator's accepted readings is the same pattern at
loop scope.

**How nesting closes the hole, and where the regress stops — be honest about this.**
Nesting **closes** each inner loop's soft-side hole: the base coordinator, the judge of last
resort *inside its own loop*, is squeezed from outside by the monitor — an authority it does
not hold. What nesting does **not** do is make the closure mechanical (judge-free) the way
the hard `L` is; it closes by **disjoint authority**, and that authority must itself come from
somewhere. So the recursion must **terminate**, and it terminates at a **human or external
reviewer** who squeezes the top coordinator — a reviewer who holds true
context-independence. That terminal squeeze is what actually closes the soft side; more
*automated* loops alone cannot reach it. So a monitor must say where the terminus sits: "the
top coordinator is squeezed by an external reviewer, and that is the closure" is the correct,
loud statement. A silent claim that the automation closed the soft side by itself is itself
coherent-and-wrong (the very failure the squeeze exists to catch).
