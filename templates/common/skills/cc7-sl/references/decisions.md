# Decisions, defaults and caps

## The decisions that belong to a human

`PREFIX-cc7/DECISIONS.md` holds them. **The loop never writes `DECIDED`.**

| ID | Decision | Default while not decided | Bound to |
|---|---|---|---|
| `H1` | the TOE boundary | the full boundary: everything in scope under the shipped configuration. The ST author may *propose* a smaller TOE; the proposal waits for the human | — |
| `H2` | the architectural intent is accepted | none for the review itself: the barrier gate requires a `human:` row for the architecture's current digest, and without it the run is at `BARRIER-HOLD`, `intent-unreviewed` (`cleanroom-sl/references/barrier.md`, rule C-B5), as it is with no usable file. Once the row is there the file is used, and while this row is not `DECIDED` cap `H2` applies | the architecture's digest, through a `human:` barrier row |
| `H3.<n>` | idealization `I<n>` of `IDEALIZATIONS.md`: `accepted` as an environment assumption of the ST, or `rejected` | carried as an assumption, never as a proof; cap `H3.<n>` applies | the home line, by the digest in the `Decision` cell |
| `H4` | the scope of ALC: this repository's process, or the upstream developer's as well | this repository's process only, and the ETR says so in §2 and in the ALC subsection | — |
| `H5` | Gate Φ: the transcriptions are faithful | not accepted: residual `R-PHI` | a commit of the project: the outcome is `accepted <commit>` |
| `H6` | pushing the campaign's repository to a remote: `push` or `no-push` | `no-push` (`time-loop/references/cc-cycle.md`) | — |
| `H7` | other outward acts: disclosing a finding, landing a fix, merging a pull request | nothing is sent, published or landed; each prepared act is an `O#` row | — |

There is one row `H3.<n>` per home line of `IDEALIZATIONS.md`, and no plain
`H3` row.

## Defaults and staleness

**The loop does not wait.** When a decision is not `DECIDED`, the loop
applies the default, marks the row `ASSUMED`, lists it in `SOFT-RESIDUAL.md`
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
`phi` `ACCEPTED` is written only for a row whose patches do not differ. A
stale row keeps its text, its cap applies again, and the linter warns. A
`DECIDED` `H3.<n>` with outcome `rejected` keeps its cap and makes the
coordinator raise a gap addressed to `cleanroom-sl`: the model must do
without the idealization.

## Caps

A default is not free: while it stands, the components it governs cannot be
PASS. The roll-up applies the caps and the linter recomputes them.

| Cap id | Active while | Components capped at INCONCLUSIVE | Residual |
|---|---|---|---|
| `H2` | row `H2` is not `DECIDED`, or is stale | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-INTENT`: no decision of a human that the intent the model formalises is accepted is on record (for a model of record a person approved the text, by the `human:` row the barrier requires; the decision itself is row `H2`) |
| `H3.<n>` | row `H3.<n>` is not `DECIDED` with outcome `accepted`, or is stale | ADV_SPM.1 | — (the row is in §C of the sheet) |
| `R-CLEANROOM` | `toe.json` has `"cleanroom": "NOT-ATTESTED"` | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-CLEANROOM`: nothing attests that the model was written code-blind |
| `R-SANDBOX` | the model of record has a barrier record, and the launch record of its model author or of its model auditor does not say `sandbox: yes` (`--audit` prints `sandbox: no`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-SANDBOX`: a model session (Lean or Rocq) that built the model, or audited it, ran without the sandbox, so nothing attests what the code it built or compiled could read; names the actor and the reason of its launch record |
| `R-USERFILES` | the model of record has a barrier record, and the launch record of an actor behind it (its model author, its model auditor, the screener and the intent author of the current rows of its two inputs) holds a `user-instructions:` line whose value is neither `none` nor `not-exposed` (`--audit` prints `records: … R-USERFILES`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-USERFILES`: a session behind the model ran without the sandbox while instruction or settings files of the user's account existed; the harness loads them without a call, so nothing attests what they told the session; names the actor and the `user-file:` lines of its launch record |
| `R-STAGE` | as above, with a `stage-changed:` line (`--audit` prints `records: … R-STAGE`) | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-STAGE`: the stage of a session behind the model was not, when it was collected, what its launch recorded, so nothing attests what the session was given; names the actor and what changed |
| `R-CORPUS` | `corpus_missing` contains `CC2022-P2` | ASE_REQ.2, ASE_ECD.1, ASE_CCL.1 | `R-CORPUS`: names the missing document |
| `R-SITE` | always, in version 1 | ALC_DVS.2 | `R-SITE`: no site was observed and no evaluation authority was consulted, which ALC_DVS.2-4 asks for |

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
