# Phase 0 — the architectural audit (full procedure)

Moved verbatim from `../SKILL.md` "Phase 0" (the stub there keeps the three outputs and the
Gate A_top rules). Section references (§4b, §5, §Phase 0) point into `../SKILL.md`; paths are
relative to the skill folder, as in `../SKILL.md`.

**Before delegating any unit, run a generic architectural audit of the target so the loop
is aimed, not blind.** If the target was onboarded by **`frama-c-launch`** (`../frama-c-launch/SKILL.md`), this audit + the scope map + attack-surface ranking arrive in its **onboarding package** (`../frama-c-launch/templates/onboarding-package.md`) — *consume* it rather than re-deriving, but still **re-judge** it at Gate A_top against the *verification* guidance (a launch PASS certifies the setup, not the units). With no onboarding package, run the audit here from scratch. Fan out read-only sub-agents (one per subsystem/module — the
`sl-monitoring-sl` sub-agent isolation keeps the coordinator's context clean), each
deep-reading its area, then synthesize one **architecture report**. The audit produces the
three things the rest of the loop runs on:

1. **An upper bound (`U`).** The report's **claims** — the properties the system asserts
   about itself ("these parsers bounds-check and never overflow", "this allocator never
   returns aliasing pointers") — become part of `U`. The loop's job becomes *check those
   claims hold*, per unit, rather than the vaguer "specify thoroughly."
2. **A scope map.** Which units are WP-amenable (pure-ish, bounded, in-scope memory) vs
   genuinely hard for WP (inline asm, true concurrency / data races, arbitrary function
   pointers, `setjmp`/`longjmp`, float where the model is weak). The loop concentrates on the
   amenable set and *records* the rest — never failing on, or faking, what WP cannot model.
   **GROUNDING RULE (load-bearing): "BLOCKED / out of scope / out of WP's reach" is a
   *verifiable* claim, not an assumption.** Confirm before marking it — much that is *assumed*
   unreachable is not: Frama-C's **ACSL libc** (`$(frama-c -print-share-path)/libc`) specifies
   the string / IO / **syscall** / socket functions (`string.h`, `unistd.h`, `sys/socket.h`),
   and variadics (`snprintf`/`sscanf`) go through the **Variadic** plugin — so libc/syscall-heavy
   code is reachable via those (coarse) contracts. Check the share dir, or run a one-file probe;
   **never assert a negative capability claim from memory** (two were filed wrong here — the
   system-property tool wrongly called a "no-op" (an invocation-order error, since fixed by macsl
   instrumenting in place) and "main.c is out of WP's reach"; see `getting-better/`).
   **Inline asm and calls with no semantics, listed (under `--driver cc`;
   `design/compiler-level-trust.md` §3.5).** From one `-print` and one log per unit, both
   with `-no-asm-contracts -kernel-warn-key=typing:implicit-function-declaration=error`,
   list: the `asm` statements of the scope that patch 0017 does not rewrite (the print keeps
   them; the rewritten ones carry the feedback `empty assembly template: rewritten`), and the
   functions with no body or an incomplete contract (every `annot:missing-spec` warning of
   the log, attributed to a catalogue row or not: rule C-V15 sees only a function named in
   the text of a row, so this list is where a callee reached through a header macro is seen),
   and the names of `bin/cc-builtins.txt` that occur in the print (a builtin Frama-C
   declares itself gets generated clauses and no warning; the print shows the names after
   macros and token pasting, a generic `__sync_*` call as its typed instance).
   Each is a `compiler` or `stub` row to propose at the start of step 3
   (`model-acsl-sl/references/obligation-kinds.md`, *Inline assembly and builtins*), not when
   a proof stops on it. That print and that log are working files of the audit, not evidence.
   **The register of configuration objects (under `--driver cc`;
   `design/configuration-requirements.md` §3.1).** The audit writes
   `PREFIX-acsl/configuration.tsv`, as it writes the catalogue: every object, field, macro or
   accessor whose value the operator, the build or the boot sets and the scope reads, `build`
   or `runtime` (a module parameter, a sysctl, a boot option, a field of a configuration file
   is runtime, even when read once at start), with its `set_by` name, default, `where` and
   `evaluated` `all` (the format is in `model-acsl-monitoring/references/overlay-ledgers.md`,
   *Configuration requirements*). A campaign that does not bank through `bin/cc-insert.sh run`
   fails C-V19 once it has a register: the rule reads the verified print of each banked run. The register cannot be proved complete: the architecture
   report lists what was searched (the registration macros and tables of the code base:
   parameter declarations, sysctl tables, option parsers, the build's configuration file), and
   Gate Φ checks it. A property that holds for some values of a runtime object is never made
   to pass by a `requires`, a `-main` or a `-D` (rule C-V19): it is a proposal of class
   `configuration`, or, in depth format 2, an `A<n>` line a source states.
3. **A value/risk ranking that focuses the schedule.** Leaf-first order is *refined by
   importance*: for a security audit, rank by **input-exposure** so the parsers of
   untrusted input (the attack surface) are proven first, and coverage is reported as a
   fraction of the *high-value* surface, not of the whole tree.

**Gate A_top** then judges the audit + the resulting `U`/scope/ranking before any unit is
delegated. The architecture report is a first-class output (alongside the verdicts).

**Also at Gate A_top: write the squeeze table (WS2).** Before any delegation the coordinator fills
the per-campaign `(U,L)` table from `templates/squeeze-table.md` — each actor's upper
bound, lower bound, **denied evidence**, and **provider** — and `bin/framac-squeeze-audit.sh` must pass
(C1 pairwise-distinct pairs; C3 every judge — property-author, verifier, completeness oracle,
monitor — denies the implementation/annotation; providers recorded). The table is pasted row-by-row
into each sub-agent prompt, so an actor learns from fresh context which authorities bind it and, by
omission, which evidence it is denied. A campaign that has not passed the squeeze audit is not
`APPROVED`.

**Honesty — endogenous vs exogenous `U`.** The audit reads the *implementation*, so any
*functional* claims it extracts are an **endogenous** upper bound: verifying them is a
**self-consistency** check, not conformance to an external spec — *unless* a `framac-gold/`
reference or an external requirement supplies an independent intent. **Safety/robustness**
properties the audit *motivates* (no overflow / div-by-zero / out-of-bounds for **any**
input, via `-wp-rte`) are **exogenous** — universal, not derived from the code — so proving
those is genuinely sound. The audit's load-bearing jobs are to **focus** the loop and
**surface scope**; functional claims are self-consistency unless `framac-gold` or an
external requirement is also supplied.
