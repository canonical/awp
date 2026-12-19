---
name: sl-builder
description: >-
  Interview a human and design a concrete Squeeze Loop: deliverable, normative upper bound, executable lower bound, disjoint actor pairs, context barriers, counterexample handling and completion gates, emitted as a plan plus the coordinator-owned SL-1.0 *.sl.json. Use when building a new SL workflow, or when the user says "draft a plan to generate a squeeze loop", "draft an SL validation plan", "build an SL strategy for X", "design a squeeze loop for my problem", "help me set up a squeeze loop", "SL validation plan for C code with Frama-C", "an SL that monitors another SL", or "nested squeeze loop / monitor of a monitor".
---

# SL Builder — interview a human, then draft a Squeeze Loop plan

Interview a human who wants to build a Squeeze Loop (SL) for their problem, then draft a concrete, structured plan. Elicits the deliverable, the upper bound (soft normative authority — spec/standard/policy/contracts), the lower bound (executable oracle — prover/checker/tests/runtime/reference impl), the actors and their disjoint (U,L) pairs, the context barriers, the gates (A editorial / B machine / C coverage-no-blend), the coherent-and-wrong failure to guard, and the stabilizers/collapse modes to pre-empt — then turns the answers into a roles+bounds+barriers+gates+loop-steps plan. Action-oriented: figure out what is known, ASK the missing interview questions, then OUTPUT a plan in the template.

This skill turns a vague wish ("I want correctness for X") into a concrete
**Squeeze Loop (SL)** plan. It does two things, in order:

1. **Interview.** Ask the structured questions below that the human has *not*
   already answered, to elicit the SL design.
2. **Draft.** Synthesize the answers into a plan using the template in
   §2 *How to draft the plan*.

Be action-oriented. When invoked: read the request, mark each interview slot as
KNOWN or MISSING, ASK only the MISSING ones (batched, grouped), then DRAFT. If
the human is impatient or under-specifies, draft with explicit `ASSUMPTION:`
markers and a short list of open questions appended — never stall.

## One-paragraph background (so this skill stands alone)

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

## When invoked — operating procedure

1. Parse the request; mark each interview slot (Groups 1–8) KNOWN or MISSING.
2. If the request matches Example A or B (`references/worked-examples.md`), use it
   as the scaffold and ask only what diverges from it.
3. **ASK** the MISSING questions, grouped, with one-line rationale each. If the
   human wants the plan now, proceed with `ASSUMPTION:` markers.
4. **DRAFT** the plan in the §2 template, and emit the coordinator-owned SL-1.0
   `<id>.sl.json` (§9) encoding the same actors/bounds/barriers.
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

---

## 1. The interview — questions to elicit an SL design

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
  gate failure. Corollary: **"not addressable by our tool" is a category error until
  proven so** — by construction the inability to discharge in-scope work is, by default,
  the producer's own unfinished work, not an intrinsic limit (the Curry–Howard form: a
  proposition no oracle closes is *non-entailed* — a defect in the stated obligation —
  not a "tool limitation").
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

## 2. How to draft the plan (template)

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
```

### 10. Packaging — ship the SL as a skill (standing convention)

(Numbered §10 to follow the template's plan sections 0–9; other skills and
`sl-internal/scripts/sl2doc.py` cite it as "sl-builder §10".)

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

  ```bash
  python sl-internal/scripts/sl2plantuml.py <name>.sl.json -o docs/img/<name>.png
  python sl-internal/scripts/sl2plantuml.py <name>.sl.json --svg -o docs/img/<name>.svg
  ```

  (add `--direction tb` for large, dense loops). Embed the SVG in `docs/<name>.md`
  as `img/<name>.svg` (scalable, zoom-lossless); keep the PNG for renderers that do
  not display SVG.

## Output boundary

Do not run git or commit. This skill produces a *plan* (plus the coordinator-owned
`<id>.sl.json` it is asked to emit), not the loop's implementation. When the human
moves from plan to build, the deliverable is packaged per §10: as a skill with its
`.sl.json` and its `docs/<name>.md` companion carrying both the SVG and PNG.

## Reference files

- `references/worked-examples.md` — the two scaffolds to imitate, verbatim: **Example A**
  (Frama-C C validation, single SL: bounds, actor table, the SL-1.0 encoding note on
  verifier/probe source ids, Gates A/B/C, loop steps, oracle setup, done, stabilizers) and
  **Example B** (nested SL / monitor of a monitor: base SL per compilation unit, top-level
  cross-CU contract coordination, the two-level actor map, the monitor's discipline, the
  bottom-up audit procedure, the two-level soundness argument and termination). Read it
  when the request matches either example (operating procedure step 2) or when you need a
  filled-in plan to model a new one on.
