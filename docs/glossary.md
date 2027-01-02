# Glossary

The terms this repository and the generated projects use. Each entry says
where the term is defined in full. Back to the [README](../README.md).

Paths under `templates/` are copied into a generated project, where the
skills are under `config/skills/` and the tools under `bin/`.

## Squeeze Loop

A way to organise agents so that a plausible but wrong result is caught.
Each actor works between an **upper bound**, a specification or norm in
natural language that fixes the strongest claim it may make, and a **lower
bound**, an executable check (a prover, a test) whose verdict it cannot
change. Each actor has a different pair of bounds, and an actor that
judges a piece of work does not see how it was made, so one actor's blind
spot is caught by another. "Done" is decided by gates, not by an actor's
own report. See [canonical/squeeze-loop](https://github.com/canonical/squeeze-loop)
and `templates/common/skills/sl-internal/SKILL.md`.

## Campaign

One unattended run of `/time-loop <repo> <hours>` in a generated project:
a risk or requirement study written without reading the code, then cycles
of specification and proof until the deadline, with a checkpoint commit
per cycle (`templates/c/skills/time-loop/SKILL.md`,
`templates/rust/skills/time-loop/SKILL.md`). The campaign tests are in
[campaign-tests.md](campaign-tests.md).

## Driver

The study a campaign starts from, chosen with `--driver`: `rmf` (a NIST
RMF risk study, the default), `fips` (FIPS 140-3 requirements) or `cc` (a
cleanroom model in Lean or Rocq and a simulated CC:2022 EAL7 evaluation). The last
two are experimental ([usage.md](usage.md), "Drivers").

## Harness

The agent program that runs the campaign in the container: Claude Code,
OpenCode, GitHub Copilot CLI or Google Antigravity CLI (`agy`), chosen with
`--harness`; `none` leaves its installation to you
([`design/choose-harness.md`](../design/choose-harness.md)).

## SDK

A [Workshop](https://ubuntu.com/workshop/docs/) SDK: a prebuilt toolchain
that Workshop installs in the project's container. This repository builds
four: `frama-c-sdk`, `creusot`, `rocq` and `lean`
([`sdks/README.md`](../sdks/README.md)).

## Ledger

`verdicts.tsv` in the campaign's directory (`<repo>-analysis-acsl/` for C,
`<repo>-creusot/` for Rust): one row per unit or per function, with the
columns `unit`, `SA#`, `function`, `verdict`, `goals` and `notes` (under
the `fips` driver the second is headed `VO#`). It is
the campaign's single record of what is proved. `bin/ledger` queries it
and never writes it. The skills also call other append-only records
ledgers: the findings (`<repo>-analysis-found-issues.md`, one `FI-<n>`
section per finding in the format of
`templates/common/skills/sl-monitoring-sl/references/found-issues-format.md`)
and the trusted base (`trusted-base.md`). The schema is in
`templates/c/skills/time-loop/SKILL.md`.

## Verdict

The `verdict` cell of a ledger row. It is one of `VERIFIED` (every goal
of the row is proved), `PARSE-BLOCKED` (the tool could not read the unit)
or `RESIDUE(A)`, `RESIDUE(B)`, `RESIDUE(C)`. The `goals` cell gives the
proved and total goals of the row, for example `131/136`. A campaign ends
only when every goal is proved, reported as a violation in the code, or
filed as a bug of the tool; until then the open rows are residues.

## Residue

A goal, or a ledger row, that is not proved. The loop sorts each residue
into a class at every cycle:

- **A**: a limit of the tool or the provers. The class must be shown with
  evidence, not asserted.
- **B**: blocked by design (cryptography, entropy, side channels, supply
  chain), never a WP goal.
- **C**: unfinished contract work, such as a missing precondition, callee
  contract or loop invariant. This is the class the campaign's time is
  spent on.

## Gates

The checks that decide whether an item is done
(`templates/common/skills/sl-internal/SKILL.md`, "The gates"):

- **Gate A**, editorial: the coordinator judges the plan or the
  specification against the upper bound before anything is built. It must
  amend, cut or sharpen, not only approve.
- **Gate B**, machine: the executable check passes. For C, every WP goal
  is `Valid`; the cases that must fail do fail, where they should.
- **Gate C**, coverage: each clause of the property maps to a check that
  passes, and what was proved is the property that was meant, not a weaker
  one next to it. A mutation probe shows that the contract is not vacuous.
- **Gate C′**, completeness (C): the contract ensures every intended
  property, compared with the requirement or a reference specification
  (`templates/c/skills/framac-sl/SKILL.md`).
- **Gate S**, skill consistency: a rule the loop learned from its own
  errors is checked by a separate monitor before it is kept. The result is
  pass, carve-out or reject.
- **Gate Φ**, fidelity (`cc` driver): each ACSL clause mirrors the
  statement of the model (Lean or Rocq) it cites. A fidelity auditor checks it mechanically, then a
  person confirms it (`templates/c/skills/model-acsl-sl/SKILL.md`).

The `time-loop` skill defines gates of its own, for example Gate T, the
check that the campaign has reached its end.

## Gate-A volume

In the `fips` driver, the number of requirement items Gate A expects in
the requirement study. See *FIPS level budget*.

## `RQ#`

A requirement item of the `fips` driver's study, numbered `RQ1`, `RQ2`, …
Each belongs to one of the eleven requirement areas and cites its source
([`design/fips-skill-spec.md`](../design/fips-skill-spec.md) §4).

## FIPS level budget

What `--level 1` to `4` sets for a `fips` project: which requirement items
belong in the report, and the Gate-A volume, about 1–3 `RQ#` per
applicable area at level 1, rising to 3–6 at level 4. These numbers are
placeholders: they are not taken from FIPS 140-3
([`design/fips-skill-spec.md`](../design/fips-skill-spec.md) §4.6, open
point 3; [limitations.md](limitations.md)).

## Cleanroom and barrier log

In the `cc` driver, the sessions that write the intent and the model (Lean
or Rocq) are started without the code, in a sandbox. Their tool calls are logged,
and each session is judged `HELD` (no forbidden access was found),
`UNVERIFIED` (the log cannot tell) or `NOT-HELD` (a breach was found)
([usage.md](usage.md), "cc"; `templates/common/skills/cleanroom-sl/references/barrier.md`).

## Test levels

Level 1: program and template tests on the host. Level 2: the install
steps in a fresh LXD container. Level 3: a short campaign or a tool-level
regression. Level 4: a 72-hour campaign and a resume run
([`design/tests.md`](../design/tests.md) §2).
