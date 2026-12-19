# The coherent-and-wrong catalogue (a)–(j)

Load when judging a cycle's claim against a named failure, or when a letter cited in SKILL.md
(e.g. *coherent-and-wrong (f)*) needs its full definition and discriminator.
Section numbers (§0–§8), Gate names and coherent-and-wrong letters refer to `../SKILL.md`; the §7
stabilizers are in `stabilizers.md`. The text below was moved verbatim from SKILL.md.

- **Dominant coherent-and-wrong:** (a) **EXEMPT-BUCKET RELABELING** — a cycle reporting
  exhaustive/converged while hard in-scope **class-C** work was reclassified residual/PARSE-BLOCKED/
  COQ-NEEDED **without** the refutation probe; (b) **budget-burning** — spending cycles re-grinding
  class-A (tool ceiling) / class-B (BLOCKED) to look productive when the high-value class-C thread is
  exhausted (the diminishing-returns trap the triage exists to prevent); (c) an **endogenous U** —
  an RMF report contaminated by reading the implementation; (d) **PLANE-BLINDNESS** — terminating on
  Plane W (Tier-1 RTE) exhaustion while Plane H (Tier-3 HAPPY/authorization) leverage remains
  un-driven, i.e. treating the authorization-logic plane as out-of-scope rigor when an EoP property is
  a finding; (e) **DRIVER-FOR-IN-SITU BLEND** — a HAPPY `\prop` proven on the macsl abstraction
  reported as if proven on the shipped kernel; (f) **PREMATURE-CONVERGENCE / STOP-AND-ASK** — treating
  "no finding-bearing class-C left" as the terminus, or **asking the user whether to spend remaining
  budget on rigor-completion / on the out-of-plane residual, instead of just doing both by default**.
  Findings first, THEN rigor-completion, THEN scoped out-of-plane routing is the **expected quality of
  an N-hour run** — deliver it within budget; a menu is not a deliverable; (g) **OUT-OF-PLANE ABSORPTION**
  — a flagged risk that NEITHER plane can express (liveness/availability/DoS — see the residual class)
  silently counted as "covered/exhausted" instead of named, scoped to the right tool, and routed to the AO;
  (h) **SINGLE-GATE COMPLACENCY** (the intra-plane form of plane-blindness) — driving ONE HAPPY `\prop`
  and treating Plane H as exhausted while other tractable, **distinct** authorization gates remain
  un-driven, justified by a coordinator "low marginal value" / "complex host RTE" self-judgment. A
  distinct authorization gate (one whose policy would FAIL on the already-proven site) is high-value by
  definition and is **not** subject to the (b) budget cut; parking it is the same exempt-bucket relabel
  as (a), one plane down. (The discriminator: re-proving the *same* policy on a redundant site is
  correctly cut by (b); a gate on a *different sensitive resource* is not.)
  (i) **TCB-FIXED-POINT / TRUSTING-A-VERIFIABLE-BODY** — assembling the kit / declaring terminus while a
  **REDUCIBLE** trusted-base element (a callee `assigns`/`ensures`, or a Plane-H establishing-oracle ghost
  model, whose body is **in-scope C**) sits TRUSTED, when verifying that body would move it TRUSTED→PROVEN
  and shrink the TCB. The trusted base is soft/extensible (like the Frama-C ceiling); treating it as a fixed
  boundary is the exempt-bucket relabel one layer below class-A — a lever (verify the leaf body) declared
  absent where it exists. Especially acute at the **security core**: a gate proven only against a *ghost
  model* of its leaf primitive (`sc_privs_drop`) is weaker than one proven against the leaf's *verified
  body*; leaving the model in place when the body is verifiable is (i). (Discriminator: an IRREDUCIBLE leaf
  — foundational base, out-of-scope/Go body, real external syscall — is correctly a declared TCB entry, not
  (i); a leaf with an in-scope verifiable body parked as trusted IS (i).)
  (j) **RECORD-FROM-ARTIFACT / MONITOR OVER-CLAIM** — recording a closure/verdict (a class-C goal marked
  CLOSED/PROVEN, a CEILING confirmed) by **INFERRING from a mid-run on-disk ARTIFACT** — the overlay / session
  file a verifier sub-agent is still writing — **before that verifier has DELIVERED its final report**. A
  verdict may be recorded ONLY from (1) the verifier's DELIVERED final report, or (2) the coordinator's OWN
  independent re-run — NEVER from a premature peek at a partial artifact while the run is live. The observed
  relapse: a class-C goal was booked CLOSED off the overlay-file-on-disk, then the verifier's real report
  **REFUTED** it (the added contract closed ZERO goals). This is a **monitor-discipline break** — the
  monitor's whole job is to judge DELIVERED verdicts, not to front-run them from disk residue — caught by
  **Gate T item 6** (verdict-provenance, §3) and the §7 verdict-provenance stabilizer.
