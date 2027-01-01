---
name: cleanroom-sl
description: >-
  Run steps 1 and 2 of the Three-Step Cleanroom Methodology (English extraction of a C code base, then a code-blind Lean 4 model written from the outline and the architectural intent only), only in a project generated with `--driver cc`. It specifies the outline PREFIX-fun.json, the architectural intent PREFIX-architecture.md, the Lake project PREFIX-formal/ with its contracts, grades, idealizations and audit, the gates of step 2, and the barrier that keeps the author of the model from ever seeing the C: code-blind actors are headless sessions started by bin/cc-actor.sh, never sub-agents, and every input crosses the barrier only with a recorded approval. Use it when /cc runs its phases extract and model, when a model change is ruled MODEL-INPUT, or when asked to write, screen or audit the outline, the intent or the formal model of a cc campaign ("start a code-blind actor", "review the architecture", "why is the run at BARRIER-HOLD", "promote the model").
---

# cleanroom-sl — the outline, the intent and the code-blind model

Steps 1 and 2 of the Three-Step Cleanroom. Step 3 (enforcement, ACSL and
WP) is `model-acsl-monitoring`; the evaluation is `cc7-sl`. `/cc` runs this
skill in its phases `extract` (step 1) and `model` (step 2);
`config/commands/cc.md` gives the order, the reuse decisions and the end
states.

`PREFIX` and `DIR` are the placeholders of `/cc`: the artifact prefix and
the source directory. Every file lives at the project root, never in `DIR/`.

## Rules that hold in every phase

The value of the model comes from one barrier: **the author of the model
never sees the code**, so the model cannot restate a bug as if it were the
specification. The barrier policy has one home,
`references/barrier.md`: **the cleanroom barrier holds; when it cannot be
met, or a breach is detected, the run holds.** The holds, what raises each
and what a human supplies are the hold table of the `/cc` command
(`config/commands/cc.md`).

**No agent writes a `human:` row of the barrier file or sets a decision to
`DECIDED`.** Only a person does, or, for the intent only, a simulated AO the
person instructed, through `bin/cc-approve.sh PREFIX intent-unreviewed
--as-agent-simulated` run outside the campaign: its `human:agent-simulated`
row lifts the hold `intent-unreviewed` and keeps cap `H2`
(`references/barrier.md`, *The simulated AO*). Every run and every handoff
lists the `human:` rows on record, a simulated AO's as such.

**A person reviews the architectural intent before any model is built from
it.** Whoever wrote `PREFIX-architecture.md`, the gate of step 1 fails until
a `human:<name>` row approves the digest the file has now (rule C-B5), and
`/cc` holds with the reason `intent-unreviewed`. To help that person, the
coordinator starts an *intent review* of the text: a code-blind session on
a Fable-class model (`CC_REVIEW_MODEL`, default `claude-fable-5-2`) that
compares the text with its sources. The review is encouraged, not
required, and it approves nothing (`references/barrier.md`, *The intent
review*).

## 1. Step 1 — English Extraction (code visible, no math)

| Product | Author | Format |
|---|---|---|
| `PREFIX-cc7/repro/functions.txt` | the coordinator, mechanically (for example `ctags`), never Author A | one function name per line, `sort -u`, functions defined in files under the scope |
| `PREFIX-fun.json`, the *outline* | Author A, who reads `DIR/` | `references/outline-format.md` |
| `PREFIX-architecture.md`, the *architectural intent* | the intent author, a code-blind actor, from the admissible sources only; or a human | `references/architecture-outline.md` |

The outline describes what each function **does**, in English, never what it
ought to do; oddities are recorded with their location and without a
verdict. Its gate is `bin/cc-lint.sh --outline PREFIX-fun.json --functions
PREFIX-cc7/repro/functions.txt` (with `--exclude
PREFIX-cc7/repro/functions-excluded.txt` once the build has shown the names
it leaves out). Then a code-blind *screener* reads it and accepts it or
returns entries to rewrite.

The intent must **not** come from the code at all. It is written from the
list `bin/cc-lint.sh --sources PREFIX` prints (documentation of the pristine
tree on the allow-list, or files a human approved), by an actor that never
opens a source file. Author A is never asked to write it. When no admissible
source states a security intent, section 6 holds `Not stated in the
documentation.` and the run holds: a human supplies documentation or writes
the page.

**The gate of step 1** is `bin/cc-lint.sh --barrier PREFIX`: rules C-B0 to C-B7
(`references/barrier.md`). Step 2 does not start unless it exits 0, and it
exits 0 only for an architecture a person approved: while the `human:` row
is missing the gate prints it as a `ROW` line, with the intent reviews of
that text (`PREFIX-cc7/repro/intent-review-<actor>.md`) or the command
that starts one, `bin/cc-actor.sh start intent-reviewer PREFIX`.

## 2. Step 2 — Code-Blind Formalization (code forbidden, math only)

Author B reads **only** the outline and the architecture, staged under
neutral names, and writes `PREFIX-formal/`, a Lake project in pure Lean 4
(`references/model-authoring.md`), or, in a project whose `model_language` is
`rocq`, a Rocq 9.2 development with `_RocqProject` and `theories/`
(`references/model-authoring-rocq.md`, the `-rocq` prompts):

| Part | Content |
|---|---|
| one module per architecture section | typed models and proved invariants |
| `Contracts/` | one `Contract` value per outline function, and a theorem that the catalogue has as many entries as the outline |
| `Oddities.lean` | the oddities of the outline, collected and labelled |
| `README.md` | the module map, and for each property its grade: `[thm]` (Lean proved it), `[def]` (Lean only states it), `[assumed]` (an abstract field step 3 will assume) |
| `IDEALIZATIONS.md` | one home line per idealization, `- I<n> — <name>: <statement>`; each is decision `H3.<n>` of `PREFIX-cc7/DECISIONS.md`, carried as an environment assumption, never counted as a proof about the TOE. In depth format 2 it is part of the system layer |
| `ABSTRACTIONS.tsv` | depth format 2, system layer: one row per assumption on the environment (`I<n>`, from an `A<n>` line of the architecture or of source `model`) and per declared input that stands for the outcome of a mechanism the model does not hold |
| `RELIES.tsv` | depth format 2, contract layer: what the contract session adds to the computed carriers of a property, `implies`, `differs`, `unlinked` or `none` rows; a `differs` row says that an outline entry and a property disagree |
| `AUDIT.md` | the head computed by `bin/cc-lint.sh --audit`, then the model auditor's body |

The result leaves the stage only as `PREFIX-formal.next/`, after the breach
gate, and becomes `PREFIX-formal/` only by the promotion procedure of
`references/barrier.md`.

**The gates of step 2**, run on the staged model before promotion:

- **Machine.** `lake build` is green with no `sorry`; `#print axioms` on
  every `[thm]` shows only `propext`, `Classical.choice`, `Quot.sound` and
  the axioms named in `IDEALIZATIONS.md`. For a Rocq model:
  `bin/cc-model-check.sh PREFIX-formal` prints `MODEL-CHECK PASS` (the build
  from the sources, `Print Assumptions` on every `[thm]` and `rocqchk`, with
  no axiom but the idealizations).
- **Coverage.** Every outline function has a contract; every architecture
  section has a module.
- **Audit.** A code-blind model auditor re-runs the oracles; its body starts
  `Auditor: PASS`; `bin/cc-lint.sh --audit PREFIX --model
  PREFIX-formal.next --actors "model-author-<n> model-auditor-<m>"` (exactly
  one id of each role; any other form is exit 2) prints a head with no breach and no
  mismatch, and after promotion `bin/cc-lint.sh --audit PREFIX` exits 0.
- **Gate S.** A learned note is squeezed by a disjoint reader before it is
  cited as a reason, as in the other squeeze loops. It is never staged for a
  code-blind actor.

When a gate fails, the staged model is kept as work in progress and `/cc`
ends at `PHASE-INCOMPLETE:model`; the next run continues it.

**The order of step 2 in a campaign of depth format 1** whose architecture
has identified lines (`references/model-authoring.md`, *The two layers*):

1. the system session (`bin/cc-actor.sh start model-author PREFIX
   --systems`), then the build, `bin/cc-model-check.sh --depth
   PREFIX-formal.next --systems` and `bin/cc-lint.sh --depth PREFIX --model
   PREFIX-formal.next --systems`;
2. the depth loop, on system sessions only, while the `progress:` pair
   falls and `CC_DEPTH_SESSIONS` is not spent;
3. the system audit (`model-auditor --systems`); on `FAIL`, a continue of
   step 1 with its findings;
4. one contract session, with the gates above and C-D0, C-D1, C-D9 of
   `bin/cc-lint.sh --depth`; a continue only for a FAIL;
5. the model auditor, then promotion with the debt that remains.

**Depth format 2** keeps that order. The architecture may hold `A<n>`
lines (section 4: what the sources say the environment or another mechanism
guarantees); the system session also writes `ABSTRACTIONS.tsv` and the home
lines of `IDEALIZATIONS.md`, the system auditor judges `nature`, `input`,
`assumption` and `data` lines, the contract session writes `RELIES.tsv`
and the notes for step 3, and the model auditor writes a `carrier` line
per row and per `performs` contract (`references/model-authoring.md`,
*Depth format 2*). Rules C-D10 to C-D15 and C-B8 with five kinds apply.

The depth report (`cc7-sl/references/report-format.md`) states debt; only
its FAIL lines and C-D0 hold the model.

## 3. The actors

| Actor | Sees | Never sees | Produces |
|---|---|---|---|
| coordinator | gate outputs, file digests, barrier logs | the deliberation of the code-blind actors | the schedule, the calls of `bin/cc-actor.sh`, rows of the barrier file that carry no actor and the `rejected:<n>` rows, pasted printer output. No outline, intent, Lean or prompt text; never a `human:` row |
| Author A, extractor | `DIR/` | Lean, ACSL, proofs, the architecture, gap documents | `PREFIX-fun.json` |
| screener (code-blind) | the outline | everything else | `answer.md` |
| intent author (code-blind) | the admissible sources | everything else | `architecture.md` |
| Author B, model author (code-blind) | the outline, the architecture, its own model | everything else | `model/` |
| model auditor (code-blind) | the outline, the architecture, the staged model | everything else | `audit-body.md` |
| intent reviewer (code-blind, advisory) | the architecture and the admissible sources | everything else: no outline, no model | `review.md`, for the human reviewer; no row, no approval |
| human reviewer | the architecture, its intent reviews, the logs | — | the `human:` row of the architecture, which the gate requires; decision `H2`; the other `human:` rows |

**A code-blind actor is never a sub-agent of the running session**, which
works in the project and is handed its instruction files and git status. It
is a headless session started, watched and collected by the launcher, and by
no other way:

```text
bin/cc-actor.sh start ROLE PREFIX [--candidate] [--no-model] [--systems]
bin/cc-actor.sh status ACTOR PREFIX [--wait SECONDS]
bin/cc-actor.sh collect ACTOR PREFIX
```

The launcher stages exactly the files of the role in a directory outside
the project, with the prompt of `references/prompts/<role>.md` taken from
the commit that installed the skills (the *skill pin*), a scrubbed
environment, and a harness configuration that confines the session.
`collect` reduces the transcript to tool calls, writes the barrier log, and
copies the product out only when the log shows no breach. A breach is a
gate: the product is never used, and two in a row hold the run.

A session can last hours. `/cc` waits with `bin/cc-actor.sh status … --wait
540`; under `/time-loop` a later cycle collects it. A phase starts no
session while a launch record of that role is not collected.

## 4. Changing the model

Step 3 and the evaluation never edit the outline, the architecture or the
model. A finding that asks for a model change is a gap document addressed to
`cleanroom-sl`; the coordinator rules it `CODE-DIFFERS` (the code is wrong;
the model is untouched) or `MODEL-INPUT` (a fact is missing from an input),
and in the second case runs the transaction on candidates described in
`references/barrier.md`. A failing proof is never by itself a reason for
`MODEL-INPUT`; an unclear case is `CODE-DIFFERS`. The specification is never
bent toward the code.

**A `differs` row** (depth format 2) is no ruling. The contract session
writes it when an outline entry describes an outcome a property refuses;
the promotion adds a decision row `H9.<n>`, `PENDING`, that **no session of
the campaign decides** (`intent-stands`, `code-stands`, or `row-gone` once the
row has left the model): a person decides it, or the bench does from outside
the campaign with `By` `agent-simulated` (`cc7-sl/references/decisions.md`,
*Agent-simulated `H9.<n>` rows*), and the campaign acts on such a row as
decided, prints it with the marker and does not hold on who wrote it. The
coordinator rules neither `CODE-DIFFERS` nor
`MODEL-INPUT` from the row itself: what happens when step 3 raises a gap
about its key or its property depends on the contract row of the key and on
the decision (`references/barrier.md`, *A `differs` row in step 3*). No
agent act lifts the cap the row puts on ADV_SPM.1 (`cc7-sl`).

**A campaign of depth format 1 stays in format 1.** No command advances a
skill pin. To build a format-2 model of the same code: generate a new
project with `--driver cc` from the current templates, give it the same
sources, run step 1 again so that a new intent (with its `A<n>` lines) is
written and **approved by a person** (its own `human:` row; an approval of
the old text does not carry over), then step 2. The format-1 campaign and
its records are left as they are.

## 5. Reference files

| File | Consult when | Content |
|---|---|---|
| `references/barrier.md` | launching or collecting an actor, a breach or hold, a promotion, a model change, a barrier-file row | the barrier policy: the rule, admissible sources, the launcher, breaches, holds, actors, promotion (the `H9.<n>` rows of depth format 2), model changes (a `differs` row in step 3, the once-per-key exception), the record; rules C-B0 to C-B7 and C-B11 |
| `references/depth-format`, `references/depth-format-3-revision` | reading or writing the depth format of a campaign | the two markers, read at the skill pin (`barrier.md`, *The depth format*); the generator writes the first and keeps the second in a project of format 3 only |
| `references/outline-format.md` | writing, linting or screening the outline | the outline and the screener's answer; rules C-O0 to C-O5 |
| `references/architecture-outline.md` | writing or reviewing the architectural intent | the six sections of the intent, the identified lines (the `A<n>` lines of depth format 2); rules C-B1, C-B2, C-B8 to C-B10 |
| `references/model-authoring.md` | building, grading or auditing a Lean model | the Lake project, grades, idealizations, axioms, the auditor's body, `AUDIT.md`; *Depth format 2*: the eight forms, the closure, `ABSTRACTIONS.tsv`, `RELIES.tsv`, rules C-D10 to C-D15, the lines of the two auditors |
| `references/model-authoring-rocq.md` | the project's `model_language` is `rocq` | the same for a Rocq model: `_RocqProject`, `theories/`, the two `Require` forms, grades by keyword, no allowed axiom, the four logical axioms as idealizations; *Depth format 2* with the Rocq names |
| `references/prompts/<role>.md` | checking what a code-blind role is told | the prompts of the five code-blind roles (`screener`, `intent-author`, `intent-reviewer`, `model-author`, `model-auditor`); `{{STAGE}}` is their only placeholder. `model-author-rocq.md` and `model-auditor-rocq.md` are the prompts of the two model roles of a Rocq project; `model-systems.md` and `system-auditor.md` (and their `-rocq` forms) are those of the two model roles under `--systems` |

The `getting-better/` notes are dated field reports on the launcher
(`bin/cc-actor.sh`) under OpenCode; read them when a code-blind session
breaches, changes its stage or dies before producing its product.
