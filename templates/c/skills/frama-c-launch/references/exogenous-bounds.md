# Exogenous upper bounds for the attack-surface ranking

Consult this file in §1 / Phase-order step 1 of `SKILL.md` when an EBIOS RM study, a NIST RMF
assessment, a FIPS 140-3 requirement study, or (under `driver: cc`) a code-blind model exists for
the target: it says which one is the exogenous `U` for the ranking, which crosswalk joins it to
translation units, and the exogeneity rule each must satisfy.

- **Exogenous risk bound for the ranking (when present): an EBIOS RM study.** The architect's
  attack-surface *ranking* is otherwise read off the code (endogenous — self-consistency, not
  conformance). When an EBIOS Risk Manager study exists (the `ebios-risk-manager` skill), it is the
  **exogenous** upper bound on *what to verify first*: the ranking key becomes the EBIOS **risk
  level** (severity × likelihood) per supporting asset, joined to translation units through
  `templates/ebios-crosswalk.md`. This is the `sl-monitoring-sl` remedy ("supply an exogenous
  bound") for the endogenous ranking. Sound only if the EBIOS scenarios were authored **without
  reading the implementation** (W1–W3); otherwise it is endogenous in disguise — flag and discount.
  Produce it with the **`ebios-sl`** loop (`../ebios-sl/SKILL.md`) — a code-disjoint peer that runs
  *first*, never inside this loop — and consume its report here; that separation is what keeps the
  bound exogenous.
  - **Or a NIST RMF assessment (the equivalent exogenous bound).** Instead of EBIOS, the ranking may
    come from a NIST Risk Management Framework assessment produced by the **`rmf-sl`** loop
    (`../rmf-sl/SKILL.md`, the code-disjoint sibling of `ebios-sl`, grounded in SP 800-30/37/53 +
    STRIDE), joined through `templates/rmf-crosswalk.md`; the verdict→risk return half is
    `references/rmf-feedback.md` (landing on the 800-37 *Monitor* step). Same exogeneity rule: sound
    only if R1–R4 were authored **without reading the implementation**. EBIOS and RMF are
    interchangeable peer sources of the exogenous ranking — use whichever the engagement mandates.
  - **Or a FIPS 140-3 requirement study (the third exogenous bound).** The ranking may come from a
    FIPS 140-3 requirement study produced by the **`fips-sl`** loop (`../fips-sl/SKILL.md`, the
    FIPS-instantiated sibling, grounded in the FIPS 140-3 corpus in `specs/` + the module's public
    description + the manifest's target level), joined through `templates/fips-crosswalk.md`; the
    verdict→requirement return half is `references/fips-feedback.md` (landing on the Ann. 13
    residual-risk acknowledgment). Same exogeneity rule: sound only if F1–F4 were authored
    **without reading the implementation**. The ranking key is the study's **`VO#` priority
    `P1`–`P3`** (Plane W = the `zeroize`/`no-plain-ssp-out` obligations; Plane H = the six
    system-level classes; `approved-only` is a call-graph check outside both planes). EBIOS, RMF
    and FIPS are interchangeable peer sources of the exogenous ranking — use whichever the
    engagement mandates (the project's `driver` key in `config/auto-wp.json` names the default).
  - **Or a code-blind model (the `cc` driver).** Under `driver: cc` the exogenous bound is
    the model `PREFIX-formal/` (Lean, or Rocq under `--model-language rocq`), written
    code-blind by the `cleanroom-sl` loop from the outline and the architectural intent; the queue is ranked by `PREFIX-acsl/catalogue.tsv`,
    which the Phase-0 architect writes (`model-acsl-monitoring/references/overlay-ledgers.md`)
    and `model-acsl-monitoring` works. The build runs out of tree or on a copy of `DIR/`, never
    in place: an in-tree build that touches a tracked file fails `bin/cc-baseline-verify.sh` and
    holds the campaign. There is no crosswalk and no feedback packet; the return path is the gap
    documents of `PREFIX-cc7/gaps/`, and a model change is a gap addressed to `cleanroom-sl`.
