# SL-1.0 — the compact representation in detail

Read this when writing, validating, rendering or auditing a `*.sl.json` file:
it holds the registry design, the three-part shape, the validator predicates,
the special rows the schema supports and the file conventions. The overview,
the run-vs-bound-source rule and the C4 boundary stay in `SKILL.md`
("Compact representation (SL-1.0)"); the machine-readable schema is
`references/sl-schema-1.0.json`.

## The one design decision that matters

Every **source of truth** — an authority, an executable oracle, a produced
artifact, a producer's rationale, or a human terminus — is declared once in a
`sources[]` registry with a stable `id`. Each actor then references sources **by
id** in its bounds (`upper_bound.sources`, `lower_bound.sources`), its barriers
(`must_not_see`), and what it authors (`produces`). Disjointness stops being prose
and becomes set algebra over ids — exactly what an audit (the disjointness and
barrier conditions) and a monitor need in order to verify that no actor reads from
a source it should not.

A source carries a `type` — `soft_authority` (upper-bound material) ·
`executable_oracle` (lower-bound material) · `artifact` (a thing produced or under
test) · `rationale` (a producer's private reasoning a judge must never read) ·
`human_judgment` (a terminus) — and a `provenance` — `exogenous` (independent of
the artifact under test; the gold case) · `endogenous` (read off the artifact
under test; a disjointness violation *at the bound level*) · `authored` ·
`external_tool` · `human` · `internal`. `produced_by` records which actor authors
the source inside the loop. An optional `subtype` records a finer kind within a
type: for `executable_oracle`, `subtype: "invariant"` marks a **standing-invariant /
regression baseline** re-run each cycle for zero regression (the conservation-law
ground truth — "did anything previously true change?") as distinct from the default
**point/recompute** oracle ("does *this* claim hold when re-executed?"); both are
lower bounds but answer different questions.

## The three-part shape (the same table, made relational)

1. `description` — the short paragraph: what the loop delivers and the dominant
   coherent-and-wrong it guards.
2. `actors[]` — one object per table row, carrying the five rows of the canonical
   table — `builds`, `upper_bound`, `lower_bound`, `forbidden_moves`,
   `must_not_see` — plus `produces` (which sources it authors), so
   self-certification is detectable.
3. `disjointness` — `rationale` + `load_bearing_barrier` + `catchability[]` (the
   catchability condition made explicit: each blind spot and the *other* actor
   that catches it) + `endogeneity_flags` + `terminus`.

## What a validator checks (the executable lower bound of an audit)

The representation turns the compliance conditions into set operations a tool runs
over the registry:

| check | condition | predicate over the registry |
|---|---|---|
| registry integrity | all | every id an actor references is declared in `sources[]`, once, with a `type` from the schema's enum; an undeclared or untyped bound source also fails barrier consistency, since it cannot be shown not to be a `rationale` |
| self-certification | C1 | `(produces ∪ {s : s.produced_by = actor}) ∩ (U.sources ∪ L.sources) = ∅` for every actor |
| shared evidence | C1 | no two actors hold an identical `(U.sources, L.sources)` pair |
| single-pair-suffices | C1 | no substantive actor's bound sources *strictly superset* every other actor's (structural floor; confirm manually) |
| barrier consistency | C3 | `must_not_see ∩ (U.sources ∪ L.sources) = ∅`; no bound reads a `rationale` source |
| missing-required barrier | C3 | every `property_author` / `exerciser` lists each `implementer`-produced artifact in `must_not_see` (else honorary-by-omission) |
| endogenous upper bound | bound-level disjointness | an `upper_bound` source with `provenance: endogenous` must be *declared* in `endogeneity_flags` — declared ⇒ PASS certifies self-consistency, not conformance; undeclared ⇒ fail |
| terminus | the irreducible limit | a `human_terminus` / `disjoint_base` carries **no** executable `L` |
| catchability | C2 | every declared blind spot is `caught_by` a *different* actor |
| cross-loop sources | C1 across levels | a monitor's bound sources are disjoint from its base's *internal* sources, and any shared id is the same exogenous authority (two-file / nested mode) |

## Special rows the schema supports

- **human terminus / disjoint base** — `lower_bound.sources: []` plus an
  `absent_reason`; `role: human_terminus | disjoint_base`. The missing oracle is
  the point — it is where the soft side is closed by a disjoint reviewer, not by a
  machine.
- **borrowed / invoked actor** — `invokes: {loop, row}` with bounds
  `borrowed_from` the observed loop (e.g. a skill sub-monitor that *is* the monitor
  row of a monitoring loop, invoked rather than re-derived).
- **bridge row** — `role: sub_loop`, `expands_to: "<loop-id>"`: an entire base
  loop collapsed to a single row inside its monitor; the base loop's real cast
  lives in its own document, and the monitor's `L` references this row's returned
  outputs.
- **endogeneity** — when a loop seeds its upper bound by reading the very artifact
  it will later judge (an architectural audit of the implementation, an inferred
  specification), mark those authorities `provenance: endogenous` so the
  endogenous-upper-bound check fires automatically and the PASS is recorded as
  self-consistency rather than conformance.

## Conventions

- File suffix `*.sl.json`; one loop per file; `id` matches the filename stem.
- A loop family (a base loop, its monitor, its onboarding loop) is a directory of
  `*.sl.json` files; a monitor links down via `monitors` and via a `sub_loop`
  bridge row whose `expands_to` names the base file.
