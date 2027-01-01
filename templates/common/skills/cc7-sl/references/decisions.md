# Decisions, defaults and caps

## The decisions that belong to a human

`PREFIX-cc7/DECISIONS.md` holds them. **The loop never writes `DECIDED`.**
`H2` has one more writer, outside the loop: a simulated AO, through
`bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated`, sets it
`DECIDED` with `By` `agent-simulated`. That lifts the barrier hold and not
cap `H2`, and the reports say it was agent-simulated. No other decision has
that writer. An `H9.<n>` row has one writer besides a person, also outside
the loop: the bench, with `By` `agent-simulated` (*Agent-simulated `H9.<n>`
rows*, below). `H6` also takes the bench AO's `push` signed `agent-simulated`,
as the push guard always has. Every other `H#` row, `H10.<n>` among them, is
a person's: the lint fails `agent-simulated` on it (C-C17), and no cap lifts
and no acceptance rests on it.

| ID | Decision | Default while not decided | Bound to |
|---|---|---|---|
| `H1` | the TOE boundary | the full boundary: everything in scope under the shipped configuration (for a build-time object, the shipped value; for a runtime object, every value, unless a row of `tcb.tsv` of kind `configuration` restricts it: `design/configuration-requirements.md`). The ST author may *propose* a smaller TOE; the proposal waits for the human | — |
| `H2` | the architectural intent is accepted | none for the review itself: the barrier gate requires a `human:` row for the architecture's current digest, and without it the run is at `BARRIER-HOLD`, `intent-unreviewed` (`cleanroom-sl/references/barrier.md`, rule C-B5), as it is with no usable file. Once the row is there the file is used, and while this row is not `DECIDED` cap `H2` applies | the architecture's digest, through a `human:` barrier row |
| `H3.<n>` | idealization `I<n>` of `IDEALIZATIONS.md`: `accepted` as an environment assumption of the ST, or `rejected` | carried as an assumption, never as a proof; cap `H3.<n>` applies | the home line, by the digest in the `Decision` cell |
| `H4` | the scope of ALC: this repository's process, or the upstream developer's as well | this repository's process only, and the ETR says so in §2 and in the ALC subsection | — |
| `H5` | Gate Φ: the transcriptions are faithful | not accepted: residual `R-PHI` | a commit of the project: the outcome is `accepted <commit>` |
| `H6` | pushing the campaign's repository to a remote: `push` or `no-push` | `no-push` (`time-loop/references/cc-cycle.md`) | — |
| `H7` | other outward acts: disclosing a finding, landing a fix, merging a pull request | nothing is sent, published or landed; each prepared act is an `O#` row | — |
| `H8` | the statements of the model are faithful: each `thm` row of `PROPERTIES.tsv` says what its `P<n>` line says, and each system models its component's `state` line | not accepted: cap `H8`, residual `R-STATEMENT` | the system layer and the identified lines of the architecture, by their digests: the outcome is `accepted <systems-sha256> <identified-sha256>` (`bin/cc-lint.sh --state` prints it as `h8-accept:`; a change of either makes the row stale), or `rejected P<n> …` |
| `H9.<n>` | depth format 2: a `differs` row of `RELIES.tsv`: what the outline says a function does and a property disagree. `intent-stands`: the property is what is wanted, and the behaviour is a defect if the C has it. `code-stands`: the behaviour is accepted, and the property is to be corrected by a new architecture a person approves. `row-gone`, only for a row whose `differs` row has left the model: the person has read why and accepts it. A row may also be `DECIDED` by the bench, `agent-simulated` (*Agent-simulated `H9.<n>` rows*, below) | neither side is taken: no `VIOLATION` is recorded from the row, the key is scheduled first in step 3, and the `differs` cap of `R-DEPTH` applies | the row and its theorem, by the digest of the row in the `Decision` cell: `differs P<n> <key> [<12 hex digits>]`, which `bin/cc-lint.sh --state` prints as `differs:` from the `relies` line of the typed file |
| `H10.<n>` | a proposal of step 3 (`design/step3-decisions.md`): class `trust`, one row of a person-only kind of `tcb.tsv` (`compiler`, `allocator`, `toolchain`, `binding`) with exactly the statement of the sheet; class `configuration`, one row of kind `configuration` and its objective for the environment in the ST. `accepted` or `rejected` (class `configuration`: `accepted`, `rejected property-stands` or `rejected intent-corrected`; no `accepted` in depth format 2) | **nothing is taken**: no row of `tcb.tsv`, no clause, no option; its verdict rows are `RESIDUE(B)` with `waits: H10.<n>`, its catalogue rows stay `OPEN`, and the loop works on other rows. Never `ASSUMED` | the `Statement` of the sheet `PREFIX-acsl/decisions/H10.<n>.md`, by the digest in the `Decision` cell: `step-3 <class> <object> [<12 hex digits>]`, which `bin/cc-lint.sh --state` prints as `proposal H10.<n>:` |

There is one row `H3.<n>` per home line of `IDEALIZATIONS.md`, and no plain
`H3` row.

**`H1` may name the components of the boundary.** The outcome of a
`DECIDED` `H1` may start with `components: C1 C3` (then free text): the
`C<n>` lines of the architecture of record inside the boundary (C-C17 fails
an id that is no such line). While `H1` is not `DECIDED`, or its outcome has
no such list, every component is inside. Debt of a component outside is
printed by `--depth` and reaches no cap and no C-C22 test: this is the exit
from a permanent `R-DEPTH`, and only a person takes it.

**`H8` is optional in `DECISIONS.md`**: absent means not decided, so C-C17
does not fail a campaign that predates it. Only a person sets it, after
reading the pairs file (`repro/properties-<12 hex>.md`). It is stale when
the system layer of the model of record has another digest (a contract
change does not stale it). `rejected` keeps the cap and names the
properties in the residual; the remedy is a rebuild a person asks for
(`--fresh --from=model`): nothing typed by the person is staged for a
code-blind session. As for `H5`, the loop does not wait. It is never asked
of a legacy model.

**`H9.<n>`, one row per `differs` row** of the model of record (depth
format 2). The promotion adds it, `<n>` given by the promotion and never
reused (`cleanroom-sl/references/barrier.md`, *Promoting a model*). **A row
is `PENDING` until it is decided**: the loop never sets it `ASSUMED`,
unlike the other rows. `DECIDED` by a person, or by the bench from outside
the loop with `By` `agent-simulated` (*Agent-simulated `H9.<n>` rows*,
below), never by a session of the campaign (C-C17: a date, a `By`
that is no word an agent of the campaign signs with, an `Outcome` that starts with
`intent-stands`, `code-stands` or `row-gone`); stale when the digest of the
row differs from the one in its `Decision` cell; named in `SOFT-RESIDUAL.md`
§C while not `DECIDED`. **A decision does not lift the cap**: it says what
is done next (`barrier.md`, *A `differs` row in step 3*). "Decide later" is
a `PENDING` row; "the code is right" is `code-stands`, and the cap stays
until the corrected architecture is of record and the person has written
`row-gone` for the row that left the model (the bench's `row-gone` keeps the
cap: below). **No agent of
the campaign rules on a `differs` row, and no agent act lifts its cap.**

**Agent-simulated `H9.<n>` rows** (decided by the user on 2026-12-30, for
the bench and its atlas). The person may let an agent of the bench decide
an `H9.<n>` row in their place. That agent is not one of the campaign's: the
bench writes the row from outside the campaign's sessions, `Status`
`DECIDED`, `By` `agent-simulated`, a date, and an `Outcome` that is the
outcome word (`intent-stands`, `code-stands` or `row-gone`) and the marker,
`<word> (agent-simulated)`, with no free text (C-C17 fails any other
outcome on such a row). No session of the campaign writes or changes such a
row, and `bin/cc-approve.sh` never sets one. **The campaign acts on it as
decided**: the table of `barrier.md`, *A `differs` row in step 3*, reads it
as it reads a person's row; every report that prints the row (the handoff,
the `differs:` part of `R-DEPTH`, the list of phase 5, the ETR and
`SOFT-RESIDUAL.md`) shows `agent-simulated` beside its outcome; and the
campaign does not hold, ask or stop on who wrote it. It is still a decision
and not a proof, and **it lifts no cap**, `row-gone` included: the bench's
`row-gone` lets the campaign go on after a `code-stands`, and the `differs:`
part prints `P<n>:<key>:row-gone(agent-simulated)`, which caps ADV_SPM.1
until a person's `row-gone` replaces it, as cap `H2` stays on the simulated
AO's approval. **The word is a label, not provenance**: awp does not verify
who wrote the row (any session with a shell could write the same bytes).
What reads it is the lint (C-C17, the `differs:` part, the cap), the table
of `barrier.md` and the reports; what verifies the writer is the bench's own
record of each decision, outside the campaign, which is why no cap lifts on
it. A stale row signed `agent-simulated` is not decided, as any stale row. A
person's later edit of the row replaces it. This holds for the `H9.<n>`
rows alone: `H2` has the simulated AO above, `H6` the bench AO's `push`, and
every other `H#` row, `H10.<n>` among them, is `DECIDED` by a person only.

atlas-CP1-A: agent-simulated H9 rows are recognised

**`H10.<n>`, one row per proposal of step 3.** Step 3 creates it
`PENDING`, `<n>` given at creation and never reused, with its sheet under
the overlay (the fixed form of `report-format.md`, *`DECISIONS.md`*), when
it needs what the loop may not take: a new kind of trusted statement, or a
requirement on the configuration. The rigor rule's "a new trust-adding
axiom is never taken by the loop" is this row. **Only a person decides it**,
as every `H#` row; a reply in the conversation is not a decision (the agent
answers with the row to edit, and changes nothing). `bin/cc-lint.sh
--proposals PREFIX` prints what each pending or stale proposal blocks,
computed from `verdicts.tsv`: the person reads that first. On `accepted`
the next cycle writes the row of `tcb.tsv` and re-runs the units of
`Blocks`; on `rejected` the route is the class's (`trust`: the rows stay
`OPEN` until a tool limit, a ceiling, a tool change or another statement;
`configuration`: `configuration-requirements.md` §3.3). A rejected row stays
a row: a new proposal with its digest, or with a statement that contains or
is contained in it, fails C-C17 unless the person wrote `narrower` in the
outcome; one that blocks a row it blocked names it (`Resembles: H10.<m>`).
An accepted row with no `tcb.tsv` row (the trust later removed) stays as
history. A resource exception (the memory cap of `bin/heavy`) is never an
`H10.<n>`: it is the person's setting of `config/heavy.conf`.

## Defaults and staleness

**The loop does not wait.** When a decision is not `DECIDED`, the loop
applies the default, marks the row `ASSUMED` (an `H9.<n>` or `H10.<n>` row
stays `PENDING`), lists it in `SOFT-RESIDUAL.md`
§C, and continues. A human edits the row to `DECIDED`; the next cycle
re-evaluates what the decision touches. The default is always the side of
rigor: the larger boundary, the assumption not counted as a proof, the
exemption not granted, nothing published. The loop holds in two cases only:
the barrier, because there is no rigorous default for an intent that does
not exist or that no person has read, and a failed preflight check.

**`H2` is the one decision with a gate behind it.** The person's review of
the architecture is enforced by the barrier, not assumed by the loop: no
model is built from a text without a `human:` row for its digest. Row `H2`
records the decision that goes with the row (the intent is accepted), and
the two are written together: the gate prints the row and reminds of
`H2`. A campaign can therefore be past the gate with `H2` still `PENDING`
or `ASSUMED` (the person appended the row and did not record the
decision): the linter warns (C-C17) and cap `H2` stays. An *intent review*
by a code-blind session helps the person and decides nothing: it lifts no
cap and sets no row.

**A decision does not outlive what it decided.** A `DECIDED` row is *stale*
when its object changed: `H2` when the architecture is not approved by a
`human:` row for its current digest; `H3.<n>` when the recorded digest
differs from that of the current home line; `H5` when, for some catalogue
row with `phi` `ACCEPTED`, a patch of `<overlay_dir>/patches/` that concerns
the row's `unit` (one of its `+++` lines ends with that path) differs from
the commit the outcome names (`git diff --quiet <commit> -- <patch>` fails).
`phi` `ACCEPTED` is written only for a row whose patches do not differ;
`H10.<n>` when the digest of its sheet's `Statement` differs from the one in
its `Decision` cell, or the sheet is missing (a stale `accepted` row accepts
nothing, and its `Blocks` stays frozen). **A decided row does not change
silently**: the loop never edits a `DECIDED` `H#` row nor the `Statement`
or `Blocks` of a decided sheet; `bin/cc-lint.sh --delta` prints
`changed-decision <id> UNNAMED` for any such edit since the last commit, and
the line clears only when a person commits or reverts the edit (which is how
a person re-decides a stale row). A
stale row keeps its text, its cap applies again, and the linter warns. A
`DECIDED` `H3.<n>` with outcome `rejected` keeps its cap and makes the
coordinator raise a gap addressed to `cleanroom-sl`: the model must do
without the idealization. In depth format 2 only an assumption of source
`model` and an axiom have a home line, hence an `H3.<n>` row and its cap;
an assumption of source `A<m>` is the `A<m>` line of the architecture,
approved with it.

**C-C17 in depth format 2, two more tests.** A catalogue row `VIOLATION`
whose theorem is the property or the contract of a `differs` row fails
while its `H9.<n>` is not `DECIDED` `intent-stands`, or is stale. An
`H9.<n>` whose `differs` row is gone and that is not `DECIDED` `row-gone` is
a warning.

**`H8` in depth format 2.** A property the system auditor calls
`definitional` or `input-keyed` is accepted as what it is, not as an
independent guarantee; an input is not an assumption of the environment.

## Caps

A default is not free: while it stands, the components it governs cannot be
PASS. The roll-up applies the caps and the linter recomputes them.

**No component verdict changes in version 1 of the depth format**
(`design/more-proofs-4.md` §3.9): the depth of the model reaches a verdict
only through the caps `R-DEPTH` and `H8` below (computed from the depth
report of the model of record, their components lists not constants), the
residuals they name, and rule C-C22. C-D8 (`codes`) activates nothing; it is
listed in the residual text and the depth table.

**C-C22 is the first rule about what was examined.** It flags a `PASS` of
`ADV_TDS.6.8C` or `ADV_FSP.6.2C` that the derived method itself calls a
FAIL (a component inside the boundary with a floor or C-D5 line; a TSFI
whose only formal description is an `opaque` contract; a depth report that
prints a FAIL), unless the row's `attest` column is `ATTESTED:human`. It chooses no
verdict. Until the user decides it (`design/more-proofs-4.md` §8,
question 1) it ships as a WARN.

| Cap id | Active while | Components capped at INCONCLUSIVE | Residual |
|---|---|---|---|
| `H2` | row `H2` is not `DECIDED`, or is stale, or is `DECIDED` by `agent-simulated`, or the only `human:` row for the architecture's current digest is `human:agent-simulated` (a simulated AO: `cleanroom-sl/references/barrier.md`, *The simulated AO*) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-INTENT`: no decision of a human that the intent the model formalises is accepted is on record (for a model of record a person approved the text, by the `human:` row the barrier requires; the decision itself is row `H2`) |
| `H3.<n>` | row `H3.<n>` is not `DECIDED` with outcome `accepted`, or is stale | ADV_SPM.1 | — (the row is in §C of the sheet) |
| `R-CLEANROOM` | `toe.json` has `"cleanroom": "NOT-ATTESTED"` | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-CLEANROOM`: nothing attests that the model was written code-blind |
| `R-SANDBOX` | the model of record has a barrier record, and the launch record of its model author or of its model auditor does not say `sandbox: yes` (`--audit` prints `sandbox: no`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-SANDBOX`: a model session (Lean or Rocq) that built the model, or audited it, ran without the sandbox, so nothing attests what the code it built or compiled could read; names the actor and the reason of its launch record |
| `R-USERFILES` | the model of record has a barrier record, and the launch record of an actor behind it (its model author, its model auditor, the screener and the intent author of the current rows of its two inputs) holds a `user-instructions:` line whose value is neither `none` nor `not-exposed` (`--audit` prints `records: … R-USERFILES`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-USERFILES`: a session behind the model ran without the sandbox while instruction or settings files of the user's account existed; the harness loads them without a call, so nothing attests what they told the session; names the actor and the `user-file:` lines of its launch record |
| `R-STAGE` | as above, with a `stage-changed:` line (`--audit` prints `records: … R-STAGE`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-STAGE`: the stage of a session behind the model was not, when it was collected, what its launch recorded, so nothing attests what the session was given; names the actor and what changed |
| `R-CORPUS` | `corpus_missing` contains `CC2022-P2` | ASE_REQ.2, ASE_ECD.1, ASE_CCL.1 | `R-CORPUS`: names the missing document |
| `R-SITE` | always, in version 1 | ALC_DVS.2 | `R-SITE`: no site was observed and no evaluation authority was consulted, which ALC_DVS.2-4 asks for |
| `R-DEPTH` | the model of record is legacy | ADV_TDS.6 | `R-DEPTH`: `legacy: depth not measured`. Lifted only by a model built in a project of depth format 1: no act in this campaign |
| | its depth report fails (a FAIL line, no typed file, an error of the lexer): it is not read as legacy | ADV_SPM.1, ADV_FSP.6, ADV_TDS.6, and cap `H8` | `R-DEPTH`: `not measured: the depth report fails`. C-C20 fails while it lasts |
| | (a measured model) a `safety` `P<n>` of a component inside the boundary is not proved (C-D3) | ADV_SPM.1 | the ids, in two sets: cited by an SFR of the matrix, cited by none. A `liveness` property is listed and never activates the cap |
| | (a measured model) C-D4 or C-D5 on a component inside the boundary | ADV_TDS.6 | the lines. For a project whose intent states no safety property this is lifted only by a source that states one, or by the boundary |
| | (a measured model) an `opaque` contract of a component inside the boundary, or an outline key in scope with no single contract (a key no `C<n>` line places is inside), unless its function has a `VERIFIED` verdict row whose `SA#` cell names a catalogue row (C-D2) | ADV_FSP.6 | three numbers: `opaque` in the boundary; of those under a `keys:` cell; TSFI lines without a `keys:` cell |
| | (a measured model of depth format 2) a `P<n>` cited by an SFR of the matrix has a `differs` row in the model of record, **whatever its `H9.<n>` says**; or has an `H9.<n>` row whose `differs` row is gone and that is not `DECIDED` `row-gone` | ADV_SPM.1 | `differs: …`. **No agent act lifts it**: the model holds a proved counterexample between a property an SFR cites and the formal description of a function, and ADV_SPM.1.6C and 1.8C (work units ADV_SPM.1-9 and 1-11) ask that the properties proved for the model hold for the functional specification. An accepted configuration requirement does not lift it either: no outcome of an `H10.<n>` changes an `H9.<n>` or the cap; in depth format 2 the requirement enters the model by a rebuild, and if the rebuilt model has no `differs` row for the property its `H9.<n>` waits for the person's `row-gone`, as before (the bench's `row-gone`, `agent-simulated`, keeps the cap) |
| | (a measured model of depth format 2) a `safety` `P<n>` cited by an SFR has a C-D10 line | none: residual text only | `carriers: …` |

The text of the `R-DEPTH` line is computed (`report-format.md`, *The
residuals*): `bin/cc-lint.sh --state` prints it as `r-depth:`, and C-C16
checks that the line holds each of its parts.
| `H8` | row `H8` is absent, not `DECIDED` with `accepted <systems-sha256> <identified-sha256>` (the `h8-accept:` line of `bin/cc-lint.sh --state`), or stale; never for a legacy model | ADV_SPM.1, ADV_TDS.6 | `R-STATEMENT`: no person accepted that the proved statements say what the intent says; names the `rejected` properties |

`cleanroom` is `ATTESTED` when the barrier gate passes on the current files
and `bin/cc-lint.sh --audit` shows no mismatch and prints their digests with
`barrier: HELD`, `prompts: TEMPLATE`, `sandbox: yes` and `records: clean`;
otherwise it is
`NOT-ATTESTED`. `R-SANDBOX` is never active alone: without the sandbox the
head is never `barrier: HELD`, so `R-CLEANROOM` is active too, on the same
components. It is a cap of its own because the remedy is its own: run the
two model roles (Lean or Rocq) again where `bwrap` works, instead of
looking for a breach. `R-USERFILES` and `R-STAGE` (decided by the user on
2026-12-09) are of the same kind: never active without `R-CLEANROOM`, on
the same components, and each names a cause with its own remedy. For `R-USERFILES`: run the role
again in the sandbox, or with the named files moved out of the account; a
launch is never refused for them. For `R-STAGE`: run the role again and
leave its stage alone until it is collected. They are two ids because the
two causes have nothing in common: the first is a state of the user's
account, known at `start`, that reaches any role; the second is an act on
the stage during the session, found at `collect`. Unlike `R-SANDBOX` they
count the screener and the intent author too: a harness loads the user's
files into any session that keeps `HOME`.
That is also the case of an adopted model: nothing shows that it was written
code-blind, so the components that rest on the intent are capped as if the
intent were not accepted. A model with a detected breach is not capped: it
is not evaluated at all (`cleanroom-sl/references/barrier.md`).

A cap reaches further than its own components through the dependency map.
ASE_REQ.2 capped also keeps ASE_CCL.1, ASE_TSS.1 and ADV_SPM.1 from PASS.
ALC_DVS.2 capped keeps 15 more from PASS, through ALC_CMC.5 and ADV_IMP.2;
the ten others can pass. **The overall verdict of a version-1 run is
therefore FAIL or INCONCLUSIVE, never PASS**, and the roll-up computes this:
it is the honest result of a readiness process.
