# Oracle B: the nondet harness and alarm-completeness

Load before writing, running or judging a WP-over-nondet-harness (Oracle B), before recording
an Oracle-B GREEN, and before declaring the ledger CLOSED.
Section numbers (§0–§8), Gate names and coherent-and-wrong letters refer to `../SKILL.md`; the §7
stabilizers are in `stabilizers.md`. The text below was moved verbatim from SKILL.md.

## From §1 — Oracle B items 1–3

    1. **WP-over-nondet-harness (PRIMARY, pure WP).** Write a driver that builds the entry's inputs
       with `Frama_C_make_unknown` / `Frama_C_interval` / `Frama_C_nondet_*` constrained by a
       `requires` envelope = the **deployment admissible-input contract**, then analyze the entry's
       **body** under that envelope with `-wp -wp-rte`. WP discharges the RTE POs **for ALL inputs the
       nondet precondition admits**, not just the per-unit contract's — pure WP, **no EVA**. This is
       alarm-completeness over the admissible space.
       **VACUOUS-HARNESS TRAP (coherent-and-wrong h — the load-bearing Oracle-B gotcha; zk37-verified).**
       In modular WP, `-wp-fct driver` proves the driver's body under the **callees' contracts, not their
       bodies** — a contract-less entry is havoc, so a driver that merely *calls* the entry passes
       **VACUOUSLY**. Two ways to fall in: (i) no inlining at all; (ii) `-inline-calls=<X>` with the WRONG
       `X` — **`-inline-calls=F` inlines calls *TO* F (the callee), NOT calls *within* F**, so inlining the
       *driver* is a no-op. Concrete (zk37): `ft_msgq_put` → "2/2" both bare and with
       `-inline-calls=ft_msgq_put` (wrong dir), while the real `z_impl_k_msgq_put` body has **24** RTE goals.
       **THE FIX:** `-inline-calls=<the entry>` (the callee) so the driver's nondet `requires` flow into the
       body's POs — then `ft_msgq_put` emits all **24** (15 discharged, 9 = pre-ledgered cast-wall/swap_data
       GAP). **EVIDENCE GATE (mandatory before any Oracle-B GREEN):** the driver's emitted goal count on the
       entry MUST equal the entry's **direct `-wp-fct <entry>`** count. A driver matching the trivial-call
       count analyzed NOTHING → REJECT. *(Caveat: many syscall entries are THIN dispatchers whose
       direct count is genuinely small — e.g. `z_impl_k_condvar_signal`/`k_heap_alloc` = 2 entry-local, real
       alarms leaf-delegated to `sys_heap_*`/`z_unpend_*`; there a 2==2 match is FAITHFUL, and the leaf
       callees need their own harnesses. The gate is count==direct, NOT count>large.)*
       **NON-VACUITY MASKING (second gotcha):** a seeded out-of-contract input only witnesses non-vacuity if
       the goal it breaks is **PROVED in the compliant run**. If that goal is already in the carried residue
       (cast-wall/GAP Timeout), the attack is **masked** — same verdict either way, no discrimination (zk37
       `ft_msgq_put_ATTACK` = 15/24 = compliant, masked). And if the compliant count equals the envelope-FREE
       direct count, the envelope is **not load-bearing** (the body self-guards) — also no non-vacuity witness
       on that entry. A clean discriminating witness needs an entry with an **envelope-dependent provable
       goal** (the pilot `oracle_b_pilot.c`: in-envelope all-Valid, widen → `requires_envelope` Unproved).
       The harness's distinct value over a hand-written per-goal precond is that the envelope is ONE
       deployment-faithful space grounded in a concrete separated backing store (demonstrably satisfiable =
       not vacuous, demonstrably not-narrower = not a smuggled axiom), discharging the WHOLE alarm set at
       once rather than per-goal preconds tuned to land each.
    2. **Concrete corroboration (secondary, OUT of the proof TCB).** A `clang -fsanitize=…`
       UBSan/ASan run of the same harness on seeded boundary inputs — corroborates, never substitutes,
       the WP verdict; recorded as test evidence, not a discharge.
    3. **Coverage accounting.** Which entries have a nondet harness vs which are still per-contract
       only (the latter are NOT alarm-complete — log them, never count them as covered).

## From §6 — closure requires BOTH oracles

**Closure requires BOTH oracles (§1 two-oracle squeeze) — discharge-complete is NOT alarm-complete.** A
ledger where every *generated* PO is DISCHARGED/REVIEWED-FALSE/CARRIED is only **discharge-complete** — it
answers "every alarm I emitted is resolved." Closure additionally requires **alarm-completeness**: for every
Tier-1 untrusted-input entry in scope, the alarm set was **emitted by Oracle B** (a WP-over-nondet-harness
over the deployment admissible-input envelope — §1), not merely by the entry's hand-written contract. An
in-scope entry that has **only** an Oracle-A per-contract pass and **no nondet harness** is **NOT covered** —
it is a **class-C completeness row** (the harness is the missing, closeable lever; build it), and a class-C
row blocks closure. The kit therefore ships `…-kit/formal-tests.tsv` (one row per entry: harness path ·
admissible envelope · Oracle-B WP verdict · non-vacuity seed caught Y/N · UBSan corroboration) alongside the
reviewed-alarms ledger; an entry absent from BOTH the harness table and the OUT-OF-SCOPE statement is the
silent-completeness-gap coherent-and-wrong. (`frama-c-monitoring` builds the harnesses + runs Oracle B;
`rmf-sl`/`ebios-sl` authors the admissible-input envelope **code-blind**, as a deployment-contract risk
decision; `time-loop` checks every in-scope Tier-1 entry is harnessed-or-OUT-OF-SCOPE before declaring the
ledger CLOSED.)
