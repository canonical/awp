# Campaign close — crosswalk, reporting rules, canaries, lower-bound integrity, EBIOS W5

Moved verbatim from `../SKILL.md` (§5 steps 10–11, §8b, §8c, §8d, §8e). The section stubs, the
§8b precondition and the §8d No-EVA rule stay in `../SKILL.md`. Paths are relative to the skill
folder (`references/…`) or the repo root (`bin/…`).

## §5 steps 10–11 — crosswalk and W5 at campaign close

10. **Emit the crosswalk (campaign close — Move 5).** Once the verdict log is final and the architect
    has filled `<prefix>-acsl/stride-ledger.tsv` (the §3 STRIDE coverage assessment) — or, under a
    **fips** campaign (`PREFIX-fips-report.md` exists), `<prefix>-acsl/fips-ledger.tsv` (the FIPS
    ledger, one row `VO#<TAB>AR#<TAB>class<TAB>cell` per obligation) — generate the
    threat↔verification join as a first-class deliverable: `bin/crosswalk-gen.sh <prefix>` detects
    the kind (rmf, ebios or fips) from which report exists and writes
    `<prefix>-crosswalk.md` from the code-blind report (§1/§2/§5) + `verdicts.tsv` (§4) +
    `stride-ledger.tsv` (§3; the FIPS ledger under fips). The generator machine-checks every `PROVED` cell against the verdicts
    (a fabricated PROVED fails), bootstraps the `bin/ledger-ratchet.sh` baseline on first run, and is gated
    by `make stride-ci` (G4 = drift, G1 = ratchet). Do NOT hand-write the crosswalk. See
    `references/crosswalk-generation.md`. The W5/feedback step below draws its deltas from this crosswalk.
    **Under `driver: cc` this step is skipped:** a `cc` campaign has no study report, so
    `bin/crosswalk-gen.sh` would exit 2; its coverage roll-up is `PREFIX-acsl/catalogue.tsv`
    (`model-acsl-monitoring`), and `bin/ledger-ratchet.sh` already skips without a ledger.
11. **EBIOS W5 risk-feedback (campaign close — only if an EBIOS RM study + a filled
    `../frama-c-launch/templates/ebios-crosswalk.md` exist).** Turn the final verdict log into
    EBIOS workshop-5 treatment evidence per `../frama-c-launch/references/ebios-feedback.md`:
    PROVED → a SCIP security measure + a *proposed* likelihood reduction (memory-safety steps,
    amenable surface only); PARTIAL/BLOCKED → a citable residual risk routed to non-formal
    treatment. The coordinator *proposes* the W5 delta; the **EBIOS risk owner adjudicates** it
    (the human terminus — see §8e). Skip cleanly when there is no risk study.
    **Artifact convention — the W5 feedback is NUMBERED, one per cycle.** Write it as
    `<prefix>-W5-ebios-feedback-NN.md` (zero-padded; next index after the highest existing one — start
    at `-01`); **never overwrite a prior numbered W5 file** — the sequence *is* the
    continuous-improvement history the risk owner reviews (risk evolution over cycles). This is the
    one per-cycle artifact; the rest — `<prefix>-ebios-report.md` (W1–W4), `<prefix>-found-issues.md`,
    `<prefix>-ebios-gaps.md`, the overlay — are **consolidated** (single file, updated in place to hold
    current truth).

## §8b — what `bin/framac-gen-report.sh` fixes

- **One count convention, stated once:** `N/M = proved/total` WP goals (RTE included); coverage is a
  fraction of the **amenable attack surface**, never the whole tree.
- **A summary table** `(unit, verdict, proved/total, residual-classes, guarantee-kind)` that stands
  on its own; every residual classified into the fixed taxonomy (alloc/`\fresh`, `+cast`-frame,
  crypto-oos, termination, libc-init, cast-residual, spec-incomplete, faithfulness).
- **Guarantee kind** tagged per verdict — `by-construction (hard)` vs `disjoint-authority (soft,
  human-pending)` vs `self-corrected (NOT a disjointness result)` vs `authored-authority` — so
  self-correction is never miscounted as a disjoint catch.
- **The attribution line** (required, top of report): *Frama-C/WP delivers the robustness/defect
  result; the squeeze adds trustworthiness-by-construction (faithfulness gate) + disjoint
  adjudication of the soft residual.*
- **Headline discipline:** a coverage/robustness headline may never appear without its denominator +
  residual taxonomy in the same sentence. `bin/framac-gen-report.sh --lint REPORT.md` enforces this
  (rejects "end-to-end robust" / "fully verified" without the caveat, and a missing attribution
  line); run it on any hand-written report before shipping.
- Body order is **scope → verdicts → soundness**; tooling lore goes to `references/wp-gotchas.md`,
  not interleaved with results.
- **Status legend at the top of `<prefix>-found-issues.md` (MANDATORY, emit it every time).** The file
  name says "found issues" but it records *both* the bugs **and** the positive-assurance results
  (proven-safe units), so a reader/AO must not mistake a `WITNESSED` heading for a bug. Prepend a short
  legend block before the first section that fixes the per-section status vocabulary — only **FINDING /
  `FI-*`** sections are defects; **latent** is a real-but-unreachable weakness; **WITNESSED** is a
  *discharged proof → proven safe, NOT a bug*; **REVIEWED-CAREFUL** is safe-by-inspection;
  **DISCHARGED-by-delegation** is safe-because-it-calls-a-WITNESSED-primitive. **Enforced:**
  `bin/framac-gen-report.sh --lint <file>` fails (exit 1) on any file whose name contains `found-issues`
  that lacks this legend near the top (and, for such files, it correctly does **not** require the
  report-only attribution/count lines). The same vocabulary keys the `…-kit/reviewed-alarms.tsv`
  `disposition` column, so the legend and the ledger agree by construction. The `FINDING / FI-*`
  sections themselves have one format, `config/skills/sl-monitoring-sl/references/found-issues-format.md`:
  an Index after the legend, one `## FI-<n> — <title>` section per finding, numbered once and never
  renumbered, with a `Status:` word (CANDIDATE, CONFIRMED, REFUTED) and a History that a later cycle
  extends in place; the positive results keep their sections under their legend status.
- **Methodology tagline — target-conditional, never "PURE WP, NO EVA".** Write the toolset
  *positively*, naming only the tools that **actually ran on this target**: **"PURE WP and MACSL"**
  **only** when a macsl/HAPPY Plane-H system property was driven **in-situ** on the target (i.e. Plane H
  was a live plane, not N/A); otherwise **"PURE WP"** alone (the WP Plane-W RTE result — e.g. when Plane H
  is N/A by construction, as with a target that has no in-process authorization gate). Do **not** use
  "PURE WP, NO EVA" as the headline either way: the positive form already implies no EVA, and the no-EVA
  discipline stays enforced by the gates regardless (it is not the place of the headline). A standalone
  "no smuggled axioms" soundness note is fine. *(Rule of thumb: the tagline must not advertise macsl on a
  target where macsl never fired — that would misrepresent what was done.)*
- **No vendor name in a kit.** Describe a verification kit purely by its structure (a "verification kit"),
  **never** "TrustInSoft", "TIS", "tis-interpreter", or "PolarSSL-kit". (See `time-loop` §6.)

## §8c — the two canaries

Run **`bin/framac-canary.sh`** once per campaign (self-contained — no corpus needed) and **open the
report with its table**. It seeds two coherent-and-wrong artifacts and asserts the gates *fire*
(catchability as a consistency check, paper §synthesis — not an efficacy rate):
- **faithfulness (hard side):** a fabricated proof — executable C edited so WP discharges a false
  `ensures`. WP is green; the **faithfulness gate** (strip-ACSL == pristine) must revert it. This
  is the repeatable, self-contained form of the natural `ssl_ticket_parse` catch.
- **soft side (the more dangerous half):** a *valid-but-wrong-question* spec (`ensures ordered`
  only, no permutation); a zero-fill **trivial witness** also proves green. WP is green on **both**
  bodies and cannot tell — the catch belongs to **Gate C′ / the disjoint completeness oracle**.
A campaign whose soft canary is "caught" only by re-running WP (not by the trivial-witness probe /
a disjoint actor) is flagged as **not exercising disjointness**. `bin/framac-canary.sh` exits non-zero
if either gate fails to fire — treat that as a broken loop, not a unit failure.

## §8d — consistency probe, stub over-promise, cost

The gate rests on an executable ground truth — but that ground truth (WP + authored
stubs/axioms) can itself be coherent-and-wrong (paper §10). Three checks keep it honest:
- **Consistency probe (mandatory for any `axiomatic`)** — `bin/framac-consistency-probe.sh`: an
  inconsistent axiom set proves everything, so every green is vacuous. The probe lemma **must
  reference the axiom symbols** at a concrete point (e.g. `lemma p: gcd(a,0)==a+1;`); a bare
  `lemma \false;` is **insufficient** — SMT won't instantiate quantified axioms without a trigger
  (verified). The script enforces that an axiomatic carries such a probe and that it is *not*
  provable.
- **Stub over-promise (Gate B)** — an authored callee stub `ensures` (or `axiom`) is squeezed by a
  disjoint actor holding the callee's *documented surface*, not the caller's need: a stub stronger
  than the surface is unsound. Structural backstop (leaf-first): a stubbed callee with a definition
  in scope must **prove** its stub (the proven callee `ensures` implies the assumed stub).
- **Cost telemetry** — `bin/framac-cost.sh` records per-unit role-invocations / tokens / wall-clock and
  reports the structural multiple + the H4 amortization (one-time proof cost vs near-zero replay
  via `verify.sh`-style WP re-run — amortizes on long regression horizons, a dead loss on one-shot
  tasks).

## §8e — EBIOS W5 risk-feedback

- **What it produces:** crosswalk §3 — per scenario, `PROVED` → a **SCIP security measure** +
  a *proposed* likelihood reduction; `PARTIAL`/`BLOCKED` → a **residual risk** citable to its
  scenario ID and routed to non-formal treatment (pentest/fuzzing/baseline). The full mapping is
  `../frama-c-launch/references/ebios-feedback.md`.
- **No-blend (mandatory):** the WP verdict is **hard**; EBIOS severity/likelihood are **soft**. A
  verdict *informs* the likelihood, never *sets* it; severity is never changed by a verdict. The
  step writes a **proposed** delta + evidence — it does not rewrite the risk level.
- **Honest reduction:** a `PROVED` retires the memory-safety class of attack steps on the amenable
  surface of **one** asset — not logic/crypto/state-machine/BLOCKED parts. Name what is left.
- **Human terminus (MACHINE-DONE → DONE):** the coordinator *proposes*; the **EBIOS risk owner**
  (who accepts residual risk) *adjudicates and signs*. Emit the proposed delta inside the
  soft-residual packet (`bin/framac-soft-residual.sh`); the sign-off is the campaign's DONE. Coverage
  check: every high-severity W1 feared event maps to ≥1 verified-or-residual scenario, else iterate.
- **Numbered, one per cycle (NOT consolidated):** persist each cycle's W5 proposal as
  `<prefix>-W5-ebios-feedback-NN.md` (zero-padded; next index after the highest existing — start
  `-01`). **Never overwrite a prior numbered W5 file** — the sequence is the continuous-improvement
  history (risk evolution across cycles; the W5-doctrine "residual mapping per SCIP milestone"). By
  contrast the report / found-issues / gaps / overlay are **consolidated** (single file, current
  truth). The forward-half proposal carries evidence for the risk owner; its return-safe, code-free
  projection (for a future code-blind `ebios-sl`) follows `ebios-feedback.md` § "The return half".
