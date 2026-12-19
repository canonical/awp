---
name: sl-builder
description: >-
  Interview a human and design a concrete Squeeze Loop: deliverable, normative upper bound, executable lower bound, disjoint actor pairs, context barriers, counterexample handling and completion gates. Use when building a new SL workflow: "draft an SL plan", "design a squeeze loop for my problem", "SL validation plan for C code with Frama-C", "an SL that monitors another SL", or verifying/auditing an existing system with an SL.
---

# SL Builder — interview a human, then draft a Squeeze Loop plan

Interview a human who wants to build a Squeeze Loop (SL) for their problem, then draft a concrete, structured plan. Elicits the deliverable, the upper bound (soft normative authority — spec/standard/policy/contracts), the lower bound (executable oracle — prover/checker/tests/runtime/reference impl), the actors and their disjoint (U,L) pairs, the context barriers, the gates (A editorial / B machine / C coverage-no-blend), the coherent-and-wrong failure to guard, and the stabilizers/collapse modes to pre-empt — then turns the answers into a roles+bounds+barriers+gates+loop-steps plan. Use when the user says any of: "draft a plan to generate a squeeze loop", "draft an SL validation plan", "build an SL strategy for X", "design a squeeze loop for my problem", "help me set up a squeeze loop", "SL validation plan for C code with Frama-C", "an SL that monitors another SL", "nested squeeze loop / monitor of a monitor". Action-oriented: figure out what is known, ASK the missing interview questions, then OUTPUT a plan in the template.

This skill turns a vague wish ("I want correctness for X") into a concrete
**Squeeze Loop (SL)** plan. It does two things, in order:

1. **Interview.** Ask the structured questions below that the human has *not*
   already answered, to elicit the SL design.
2. **Draft.** Synthesize the answers into a plan using the template in
   *How to draft the plan*.

Be action-oriented. When invoked: read the request, mark each interview slot as
KNOWN or MISSING, ASK only the MISSING ones (batched, grouped), then DRAFT. If
the human is impatient or under-specifies, draft with explicit `ASSUMPTION:`
markers and a short list of open questions appended — never stall.

Throughout this skill, `§N` means section N of the plan template in *How to draft
the plan* (e.g. §8 = execution order, §9 = the SL-1.0 representation, §10 =
packaging).

## Background (so this skill stands alone)

A **squeeze loop** holds every actor between an **upper bound** `U` — a citable,
normative **soft** truth (a spec/standard/policy/contract in natural or
semi-formal language; the strongest claim an actor may make) — and a **lower
bound** `L` — an executable **hard** truth (a runnable oracle whose verdict the
actor cannot alter: a test passes or fails, a proof obligation discharges or it
does not). A deliverable is **in-band** iff it is a reading of `U` that `L` does
not refute. **Coherent-and-wrong** is the dominant enemy: a plausible reading of
`U` that `L` contradicts (or an artifact that passes the hard check while
betraying the soft intent). The load-bearing rule is **disjointness**: every
actor answers to a *different* `(U,L)` pair, chosen so the **intersection** of
all in-band sets is the correct deliverable while **no single actor's evidence
base certifies it** — so each actor's blind spot is caught by another actor that
cannot share it. Barriers are **physical** (in the delegation context), not
honorary. **Done** is gate-defined, never self-declared.

The canonical cast (five roles; add a role only for a *new evidence base*):
**coordinator** (judge/sequencer; never edits source or rubber-stamps; **owns the
loop's machine-checkable SL-1.0 `*.sl.json` representation** — see `sl-internal`),
**property/spec author** (writes `U` from the requirement; never sees the
implementation), **implementer** (builds the artifact to satisfy `U`; never
touches the acceptance evidence), **exerciser/verifier** (authors acceptance
evidence from the spec+surface only; never reads the implementation),
**probe** (one experiment, one recorded verdict; writes verdicts, never fixes).

---

## When invoked — operating procedure

1. Parse the request; mark each interview slot (Groups 1–8) KNOWN or MISSING.
   When the target is an existing system, also run Phase 0 (below) before
   finalizing the interview/draft.
2. If the request matches Example A or B (see *Worked examples*), use it as the
   scaffold and ask only what diverges from it.
3. **ASK** the MISSING questions, grouped, with one-line rationale each. If the
   human wants the plan now, proceed with `ASSUMPTION:` markers.
4. **DRAFT** the plan in the template (*How to draft the plan*), and emit the
   coordinator-owned SL-1.0 `<id>.sl.json` (§9) encoding the same
   actors/bounds/barriers.
5. Run the two checks before delivering: **(C1) disjointness** (no shared pair;
   no actor relieves its own constraint) and **(C2) catchability** (every blind
   spot has a catcher) — mechanically via
   `sl-internal/scripts/sl_disjointness_check.py <id>.sl.json`. For a **nested**
   design, also run the **cross-loop source-of-truth check** (§9) between the
   controlling and controlled `*.sl.json` — no shared base-internal sources, no
   conflicting shared ids. Surface any unmet check as an `OPEN QUESTION:`.
6. **Specify packaging (§10).** The plan must name the SL's four delivery
   artifacts — the `config/skills/<name>/` skill dir, the `<name>.sl.json`, the
   `docs/<name>.md` companion, and both `docs/img/<name>.{png,svg}` renderings —
   with the `sl2plantuml.py` commands that produce the diagrams. This is the
   standing convention for *every* new SL, single or nested.

## Scope

Do not run git or commit. This skill produces a *plan* (plus the coordinator-owned
`<id>.sl.json` it is asked to emit), not the loop's implementation. When the human
moves from plan to build, the deliverable is packaged per §10: as a skill with its
`.sl.json` and its `docs/<name>.md` companion carrying both the SVG and PNG.

---

## The interview — questions to elicit an SL design

Group the questions; explain *why* each matters; ask only what is MISSING.

### Group 1 — The deliverable and "correct"
- **What is the deliverable?** (verified C, a paper, an agent policy, a dataset…)
- **What does "correct" mean for it, operationally?** Push for a definition that
  could in principle be *checked*, not admired. ("Reads well" is what the
  dominant failure looks like.)
- **What is the dominant failure you fear?** Name the *coherent-and-wrong*
  specific to this problem (see Group 7).

### Group 2 — The upper bound `U` (soft normative authority)
- **What is the authority every claim answers to?** Spec, standard, policy,
  requirement, contracts (e.g. ACSL), a CFP, a global interface spec.
- **Does it exist externally, or must it be authored?** This sets the **terrain
  archetype**:
  - **A — transcription:** an external written spec already exists; `U` is on
    disk; dominant failure is unfaithful transcription/improvisation.
  - **B — authored authority:** no external spec; `U` must be *authored upstream*
    by someone who never sees the implementation; dominant failure is
    coherent-and-wrong, and **author independence is the entire soundness
    argument**.
  - **C — split planes:** correctness divides across two+ planes, each with its
    own `(U,L)` and a precedence rule; dominant failure is **blending** (one
    plane's weak check standing in for the other's strong claim).
- **If it must be authored — who authors it, and from what?** (the requirement,
  a standard, the upstream interface).

### Group 3 — The lower bound `L` (executable oracle)
- **What runnable process renders a verdict the actor cannot argue with?**
  A prover/checker (Frama-C/WP discharge), a test suite, a runtime, a reference
  implementation, gold tests, a measure, a type checker, link/integration tests.
- **Does it exist or must it be built first?** If it must be built, it is the
  *first work item* (pilot before machinery; pin reality before building on it).
- **Is the verdict mechanical and interpretation-free?** If not, it is not yet
  an `L` — sharpen it until it is (a VC discharges or it does not).

### Group 4 — The actors and their disjoint `(U,L)` pairs
- **Who are the actors?** Start from the canonical cast; add a role only for a
  *new evidence base*. Two actors with identical `(U,L)` are one actor.
- **For each actor, what is its `(U,L)` pair?**
- **Disjointness check (C1):** do any two actors share a pair? Does any actor's
  `(U,L)` let it relieve *its own* constraint (e.g. the implementer also writes
  the tests, or the spec author reads the code)? If yes, the design is not yet
  compliant — split or rebarrier.
- **Catchability check (C2):** for each actor's characteristic blind spot, *which
  other actor catches it*? If none, you are missing a role or a pair.

### Group 5 — Context barriers (physical, not honorary)
- **What must each actor NOT see?** Most importantly: who must be denied the
  implementation? (The exerciser/verifier and the spec author must not see it.)
- **How is each barrier enforced in the delegation context?** Barriers live in
  *what is in the prompt* (fresh context; surface + acceptance lines only), not
  in an instruction to refrain. An actor with the internals in context will use
  them.

### Group 6 — Gates and "done"
- **Gate A (editorial):** the coordinator's *judgment* approval of the plan
  against `U` (amend / cut / sharpen — never a rubber stamp). No source edit
  from a `DRAFT`. What does Gate A check here?
- **Gate B (machine):** the executable acceptance check against `L` — positives
  pass; negatives fail *at the named site* violating the *named clause*; standing
  invariants green; nothing smuggled in (no added axioms/assumptions). What runs?
- **Gate C (coverage / no-blend / coherent-and-wrong):** each obligation clause
  maps to a passing check, and *the theorem proved is the property intended*
  (guard against vacuous/trivial passes and plane-blending). What is the map?
- **Done (C4):** "done" = which fixed set of machine-checked gates passes? No
  actor's self-report counts.

### Group 7 — The coherent-and-wrong failure specific to this problem
- **What would a plausible-but-wrong deliverable look like that passes the naive
  check?** (e.g. a contract so weak it is vacuously true; a proof of an adjacent
  weaker property; an abstract that over-claims the body.) Name it; it tells you
  what Gate C and the catchability pairing must target.

### Group 8 — Stabilizers / collapse modes to pre-empt
Walk the collapse modes and pick the ones this problem is prone to:
- **Self-judging** (an actor edits/authors its own acceptance) → forbidden moves
  + physical barriers.
- **Shared evidence** (two actors, one pair) → the (C1) disjointness audit.
- **Self-declared done** → gate-defined done.
- **Coherent-and-wrong / weakened clause** → Gate C + "where authority is
  authored, independence is the soundness argument" + "strictness has a safe
  direction" (stricter than `U` is legitimate; weaker is a bug).
- **Relabel-to-exempt** (a producer meets a principle by parking in-scope work in an
  exempt bucket — `residual`/`out-of-scope`/`BLOCKED`/`PARTIAL`/"tool limitation") →
  enumerate the exempt buckets each problem offers and make each evidence-bearing via
  the **refutation probe** (supply the claimed-impossible piece, re-run the oracle;
  verdict flips ⇒ REJECT). An exemption verdict without attached probe evidence is a
  gate failure.
- **Emergent obligation absorbed by the residue bucket** (the producer's move-set is
  all *local* moves, so a cross-cutting obligation that must be invented and threaded
  across many items has no move and gets exempted) → name the emergent obligation
  class explicitly as a first-class move in the producer's move-set before dispatch.
- **Absorbed surprise** → route surprises to a gap document, never patch locally.
- **Rubber-stamp approval** → Gate A must amend/cut/sharpen.
- **Unpinned reality / unspecified base** → pilot first; transcribe the de facto
  base before extending it.
- **Unsequenced parallelism** → sequence by mechanism reuse; parallelize only
  across true independence.
- **Un-squeezed coordinator (the soft-side hole)** → the coordinator's *editorial*
  judgment (Gate A) is the one actor nothing holds a disjoint `(U,L)` over; the hard
  side (Gate B/C against `L`) has no such hole. If soft-side soundness matters,
  **nest** the loop under a monitor SL (`sl-monitoring-sl`) that squeezes the
  coordinator's *accepted readings* — and any learned skills — against `U`/`L` from
  outside. Nesting **closes** the inner coordinator's hole — it is now squeezed by an
  authority it does not hold — but by *disjoint authority*, not mechanically, so the
  closure must terminate somewhere. The plan must NAME who supplies the **terminal**
  check — an external reviewer or a human with true context-independence — and never
  claim the automation alone closed the soft side. (This is *why* nested SLs exist: the
  monitor of a monitor is the answer to "who squeezes the coordinator?", with external
  review as the terminus that actually closes it.)

---

## Phase 0 — architectural audit (when the target is an existing system)

When the deliverable is to **verify, audit, or reduce the risk of an existing system** (a crate,
a service, a codebase) rather than build something new, run a **generic architectural audit
before finalizing the interview/draft** — a read-only survey (fan out one reader per subsystem,
then synthesize a short report). It supplies three inputs to the plan and *focuses* it:

1. **A seed for `U`.** The system's own **claims** — what it asserts about itself ("these parsers
   bounds-check", "auth is centralized here") — become citable obligations the loop must *check*,
   sharpening a vague upper bound into per-unit ones (feeds Group 2).
2. **A scope map** — which units the oracle `L` can actually reach vs. which are out of reach;
   the loop concentrates on the reachable set and *records* the rest rather than failing on it.
3. **A value/risk ranking** that focuses **execution order** (§8 of the draft): process the
   highest-value, most-exposed units first (e.g. untrusted-input / attack-surface code for a
   security audit), and report coverage as a fraction of the *high-value* surface, not the whole.

**Honesty — endogenous vs exogenous `U` (load-bearing).** Because the audit *reads the
implementation*, the claims it extracts are an **endogenous** upper bound: verifying them is a
**self-consistency** check, not conformance (this is Group 2's terrain-archetype-B independence
caveat). Safety/robustness properties the audit merely *motivates* — universal, true for any
input, not read off the code — are **exogenous** and sound. So the audit's load-bearing jobs are
to **focus** the loop and **surface scope**; treat its functional claims as self-consistency
unless you also supply an external requirement. (The monitor's dual — "flag an endogenous `U`" —
is in `sl-monitoring-sl`.)

---

## How to draft the plan (template)

Once the slots are filled, emit the plan in this shape, **plus the SL-1.0
`<id>.sl.json`** that encodes the same actors/bounds/barriers machine-checkably
(§9). The `*.sl.json` is **owned by the coordinator** — it is one of the
coordinator's build products, alongside approvals and gate verdicts. Keep
`ASSUMPTION:` and `OPEN QUESTION:` markers where the human under-specified.

```markdown
# SL Plan: <deliverable>

## 0. Deliverable & correctness
- Deliverable: ...
- "Correct" means (checkable): ...
- Terrain archetype: A / B / C (and why)
- Dominant coherent-and-wrong to guard: ...

## 1. Bounds
- Upper bound U: <the soft authority> — exists externally / authored upstream by <who>
- Lower bound L: <the executable oracle> — exists / must be built as item E-0

## 2. Actors and their disjoint (U,L) pairs
| Actor | Builds | U (above) | L (below) | Forbidden move | Must NOT see |
|-------|--------|-----------|-----------|----------------|--------------|
| coordinator | approvals, sequencing, gate verdicts, **the loop's SL-1.0 `*.sl.json`** | binding spec sections | gate machine output | edit source; rubber-stamp | — |
| spec author | ... | <U_spec> | <L_spec> | read the implementation | the implementation |
| implementer | ... | <U_impl> | <L_impl> | touch acceptance evidence | acceptance evidence |
| exerciser/verifier | ... | <U_exer> | <L_exer> | read the implementation/diff | the implementation |
| probe (opt.) | ... | design claim | tool's actual behaviour | implement a fix | — |

Disjointness (C1): <no two pairs equal; intersection = correct deliverable>
Catchability (C2): <blind spot → who catches it> for each actor.

## 3. Gates
- Gate A (editorial): coordinator judges the plan against U — <checks>.
- Gate B (machine): <oracle runs; positives pass, negatives fail at named site;
  invariants green; no smuggled axioms/assumptions>.
- Gate C (coverage / no-blend): <clause→check map; the proved theorem IS the
  intended property; vacuity/blend guard>.

## 4. Loop steps (per item)
1. coordinator delegates item (U sections + barriers + acceptance lines)
2. implementer writes spec-N plan @ STATUS: DRAFT
3. Gate A → APPROVED (judge/amend/cut)
4. implementer implements + runs standing invariant
5. exerciser/verifier authors acceptance evidence from spec+surface only
6. Gate B (machine) → Gate C (coverage/no-blend)
7. item DONE → next; any divergence → gap-N doc → re-plan (N:=N+1)

## 5. Executable oracle setup
<how L is invoked; what "a verdict" is; what must be built first (pilot)>

## 6. Done criteria
<the fixed gate set; nothing self-reported>

## 7. Stabilizers engaged
<the chosen collapse-mode defenses from Group 8>

## 8. Execution order
<pilot/oracle first; sequence by mechanism reuse; parallel only across independence>

## 9. SL-1.0 representation (coordinator-owned)
- Emit `<id>.sl.json` conforming to `sl-internal/references/sl-schema-1.0.json`:
  a `sources[]` registry (every U/L authority, artifact, rationale, terminus) +
  one `actors[]` row per actor above (each with `upper_bound.sources`,
  `lower_bound.sources`, `must_not_see`, `produces`) + the `disjointness` block.
- **Owner: the coordinator.** It is the coordinator's build product and the
  artifact a downstream `sl-auditor` / `sl-monitoring-sl` monitor reads. The
  coordinator authoring the loop's *self-description* is NOT self-certification:
  the JSON is not a bound any actor judges its deliverable against — it is checked
  from a disjoint base (the auditor/monitor), exactly as self-description drift is
  routed in `sl-internal`.
- Validate it with `sl-internal/scripts/sl_disjointness_check.py <id>.sl.json`
  before delivering (this is the C1/C2/C3 + endogeneity set-algebra check).
- **Nested designs (a controlling SL over a base SL):** disjointness extends
  *across levels*. The controlling coordinator requests the base coordinator's
  `*.sl.json` (request/response; only the registry crosses, never the base's
  implementation or rationale) and runs the **cross-loop source-of-truth check**
  (see `sl-monitoring-sl`): `controlling.bound_sources ∩ base.internal_sources = ∅`
  (base-internal = `produced_by != null` or `provenance ∈ {endogenous, internal}`;
  the only sanctioned base→controller link is a `sub_loop` bridge row), and no
  shared source id carries a conflicting `(type, provenance, produced_by)`. A
  shared id is legitimate only for the genuinely-same exogenous authority both
  levels cite. Flag any collision as an `OPEN QUESTION:` — a controller bounding
  itself on base-internal evidence is not disjoint.

## 10. Packaging — ship the SL as a skill (standing convention)
Every new SL is delivered as a **skill**, not a loose plan. The convention has
four artifacts, all carrying the same kebab-case `<name>` = the loop `id`:
- **Skill directory.** `config/skills/<name>/SKILL.md` — the SL written up as a
  triggerable skill (the `.claude/skills/<name>` and `.opencode/skills/<name>`
  paths are symlinks into
  `config/skills/`, so author under `config/skills/` only).
- **SL-1.0 self-description.** `<name>.sl.json` — the §9 coordinator-owned
  registry, validated by `sl_disjointness_check.py` before delivery.
- **Companion doc.** `docs/<name>.md` with three sections: (1) the **rationale**
  behind the SL (the deliverable, the dominant coherent-and-wrong it guards, why
  the bounds are what they are); (2) the **graphical representation**, embedding
  the SVG as `img/<name>.svg`; (3) a **Disjointness at a glance** section — the
  disjointness hypothesis, the load-bearing barrier, the catchability table (each
  blind spot → the *other* actor that catches it), and the terminus.
- **Both renderings in `docs/img/`.** Generate a PNG *and* an SVG from the
  `.sl.json`, written to the `docs/img/` directory (the standing convention for all
  SL diagrams):
      python sl-internal/scripts/sl2plantuml.py <name>.sl.json -o docs/img/<name>.png
      python sl-internal/scripts/sl2plantuml.py <name>.sl.json --svg -o docs/img/<name>.svg
  (add `--direction tb` for large, dense loops). Embed the SVG in `docs/<name>.md`
  as `img/<name>.svg` (scalable, zoom-lossless); keep the PNG for renderers that do
  not display SVG.
```

---

## Worked examples

Two full designs live in `references/worked-examples.md`; load it when the
request matches one of them (operating procedure, step 2):

- **Example A — Frama-C C validation (single SL).** Requirement + ACSL contracts as
  `U`, Frama-C/WP discharge + tests as `L`; the dominant coherent-and-wrong is a
  **vacuously-true contract**.
- **Example B — Nested SL (a monitor of a monitor).** Example A instantiated once
  per compilation unit (base SL), under a top-level SL that propagates contracts
  bottom-up (leaf functions first) and monitors the base SLs' inferred/strengthened
  contracts with the `sl-monitoring-sl` meta-pattern.

## Reference files

- `references/worked-examples.md` — Worked example A (Frama-C C validation, single
  SL) and Worked example B (nested SL, a monitor of a monitor): full bounds, actor
  tables, gates, loop steps and done criteria. Consult when the request matches
  either scaffold, or when you need a complete filled-in plan to imitate.
