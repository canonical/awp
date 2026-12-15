# The overlay ledgers

## `PREFIX-acsl/catalogue.tsv`

The enforcement ledger. Tab-separated, this header, one row per property of
the model that step 3 targets. The architect writes the rows in the Phase-0
audit; the loop updates `status`, `tcb`, `phi` and `evidence`.

```
id	theorem	module	grade	kind	unit	status	tcb	phi	evidence
```

| Column | Values |
|---|---|
| `id` | `T<n>`, unique |
| `theorem` | the qualified name of the symbol in `PREFIX-formal/` (`model-acsl-sl/references/model-lean.md`) |
| `module` | the file of the model that declares it, relative to `PREFIX-formal/`. A promotion of the model reopens rows by module and rewrites this cell (`cleanroom-sl/references/barrier.md`); rule C-V1 checks it |
| `grade` | `thm`, `def` or `assumed` |
| `kind` | `K1` to `K6` (`model-acsl-sl/references/obligation-kinds.md`) |
| `unit` | the translation unit, relative to `DIR/`; `-` for `K6` |
| `status` | `OPEN`, or a terminal status of the table below |
| `tcb` | the ids of `tcb.tsv` the row relies on, space-separated, or `-` |
| `phi` | Gate Φ: `-`, `CHECKED` (the mechanical half passed) or `ACCEPTED` (a human confirmed; only when `H5` is `DECIDED`) |
| `evidence` | a path: the recipe log of the proof, the entry of `PREFIX-found-issues.md`, the report under `PREFIX-acsl/bugs-to-report/`, or the document for `OUT-OF-PLANE`. For an `OPEN` row: `-`, or the gap document that opened it |

| Status | Meaning | Allowed for |
|---|---|---|
| `PROVEN` | WP-green on the pristine C, Gate Φ at least `CHECKED` | grade `thm` |
| `CONFORMS` | the C matches a definition; Lean proved nothing | grade `def` |
| `ASSUMED` | a named assumption, never proved of the C | grade `assumed`, kind `K3` |
| `VIOLATION` | the code breaks the property; reported in `PREFIX-found-issues.md` | grades `thm`, `def` |
| `TOOL-LIMIT` | a true goal the tool cannot prove: a filed bug with a reproducer, or a ceiling that passed `no_ceiling_gate.py` | grades `thm`, `def` |
| `OUT-OF-PLANE` | not a WP goal | kind `K6` |

A Timeout is unfinished work: the row stays `OPEN`. The status words are not
CEM verdicts and never appear in a CC report.

**What must have a row.** Every name that `PREFIX-formal/README.md` grades
`[thm]` or `[assumed]` and that the model declares has at least one row, with
that grade: the helper lemmas the README does not grade need none. A theorem
about the model alone (a count, a non-vacuity theorem) gets a `K6` row,
`OUT-OF-PLANE`, whose evidence says so; no graded theorem is left out
silently. A `[def]` gets its row when a unit is checked against it. A row of
grade `thm` or `assumed` names a property the README grades so, and a row
whose name the README grades carries that grade. Rule C-V6 checks all of
this; a README it cannot read fails it. It reads the README this way: a
grade tag is `[thm]`, `[def]` or `[assumed]`, in a code span or not; a name
is a code span that holds one Lean name; in a list item, paragraph or table
cell that starts with a tag, a tag grades the names up to the next tag; in
one that starts with a name, a tag grades the names since the previous tag.
A graded `[thm]` name counts when a `theorem` or `lemma` of the model has
its last component, an `[assumed]` name when a declaration or a structure
field has; two names are the same when one is the other or ends with `.` and
the other. A known limit, the same for a Lean and a Rocq model: rule C-V1
checks a row's `theorem` against the declarations of its `module` file and
does not read structure or record fields, so the row C-V6 asks for a field
graded `[assumed]` fails C-V1. That failure is the linter's; the grade
stays what the model says.

**The catalogue is the record of enforcement.** The evaluation, Gate Φ and
DONE read `catalogue.tsv`, never `verdicts.tsv`: a function that is
`VERIFIED` in `verdicts.tsv` and bears no catalogue id proves nothing the
evaluation can cite. The coordinator updates the catalogue row in the cycle
in which a verdict that concerns it lands (`status`, `tcb`, `phi`,
`evidence`), and writes the row's id in the `SA#` cell of the verdict row.

## `PREFIX-acsl/tcb.tsv` and `verdicts.tsv`

`tcb.tsv`: tab-separated, this header, one row per trusted item.

```
id	kind	statement	where_used	reducibility
```

`id` is unique and has no space. `kind` is `idealization`, `stub`, `frame`,
`concurrency` or `other`. `reducibility` is `LOOP-DISCHARGEABLE` (the loop
can prove or remove it: unfinished work), `HARD` (reducible with bounded
engineering) or `IRREDUCIBLE` (an idealization of the model, or a property
of the environment).

`verdicts.tsv` keeps the schema the common tools pin (`unit`, `SA#`,
`function`, `verdict`, `goals`, `notes`). Under `cc` the `SA#` cell holds
the catalogue ids the row bears, separated by `/` (`T3/T7`), or `-`: no
other id (rule C-V7). It is the working ledger of the Frama-C loop, per
function; the record is the catalogue.

The overlay may also keep prose notes; they are not ledgers and no CC report
cites them as evidence.

## Conventions

Paths in the ledgers are relative to the project root; `unit` is relative to
`DIR/`; `module` is relative to `PREFIX-formal/`.

The `verdict` column of `verdicts.tsv` takes one of the five values of the
schema the common tools pin (the `time-loop` skill, `bin/crosswalk-gen.sh`):
`VERIFIED`, `PARSE-BLOCKED`, `RESIDUE(A)`, `RESIDUE(B)`, `RESIDUE(C)`. A
violation, a tool limit or an out-of-plane obligation is a status of the
catalogue, not a verdict; the row's `notes` say the rest.

No ledger of the overlay has comment lines: a line that starts with `#` is a
row, and fails the cell count or the vocabulary. A row is removed by the
procedure that removes it, never commented out.

## Rules of `bin/cc-lint.sh --overlay`

`bin/cc-lint.sh --overlay PREFIX-acsl [--model PREFIX-formal]` reads the
three ledgers, with `--model` the files of the model (the `.lean` files of a
Lean model, the `.v` files under `theories/` of a Rocq model) and the `README.md` of the
model, and `PREFIX-cc7/toe.json` when it exists.

| Rule | Checks | Severity |
|---|---|---|
| C-V0 | the three files exist with their headers and cell counts | FAIL, precondition |
| C-V1 | vocabulary and ids: the enumerations of the two ledgers; unique ids; the `verdict` values of `verdicts.tsv`. With `--model`: the file of each `module` cell exists and declares the row's theorem, that is, holds a line where `theorem`, `lemma`, `def`, `abbrev`, `structure`, `inductive`, `instance`, `axiom` or `opaque`, possibly after modifiers and attributes, is followed by the last component of the name, outside a Lean comment. When several files declare it, the recorded one is kept if it is one of them, otherwise the first under `LC_ALL=C`. For a Rocq model (`model_language` `rocq`): the `module` cell is `theories/….v`; the file declares the name by a sentence (ended by a `.` followed by white space) that starts with one of the keywords of `model-acsl-sl/references/model-rocq.md` (after attributes and `Local`, `Global`, `Polymorphic`, `Monomorphic`, `Program`), outside a `(* *)` comment and a string literal, each name of an assumption's binders counted, a `Module` (also `Module Type`, `Module Import`, `Module Export`, `<:` or `:` with `with … :=` clauses, the name possibly on the next line) adding its name until its `End`, a module alias (`:=` outside a `with` clause) adding none, a `Section` adding none; and the `theorem` cell starts with the module's name, `<Root>` of `_RocqProject` then the path under `theories/`. A file with a sentence the reader does not read (a functor, an assumption binder without a name and a type, a control prefix such as `Time` or `Fail`, `Include`, `Declare`, `Let`, an obligation command, an `Instance` without a name, a theorem with a second statement by `with`) declares nothing, and C-V6 fails on it | FAIL |
| C-V2 | grade caps: each terminal status only for the grades and kinds the status table allows; a `PROVEN` or `CONFORMS` row has `phi` other than `-` | FAIL |
| C-V3 | trust: every id in a `tcb` cell is a row of `tcb.tsv`; every `ASSUMED` row and every `K3` row names at least one | FAIL |
| C-V4 | evidence: every terminal row has an `evidence` path that names a regular file of the project (relative, no `..`; the part before a `#` is the file), and so has an `OPEN` row whose `evidence` is not `-`; every `PROVEN` or `CONFORMS` row is named in the `SA#` cell of at least one row of `verdicts.tsv`, and every row that names it is `VERIFIED` | FAIL |
| C-V5 | done: the catalogue has at least one row and no row is `OPEN`; the counts of `OPEN` rows and of `LOOP-DISCHARGEABLE` items are reported | FAIL for an empty catalogue or an `OPEN` row, INFO for the counts |
| C-V6 | coverage, with `--model`: every name `README.md` of the model grades `[thm]` or `[assumed]`, and the model declares, has a catalogue row (for a Rocq model a theorem is a sentence of `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property` closed by `Qed`, and a name graded `[thm]` that the model declares only otherwise fails); a row of grade `thm` or `assumed` names a property graded so, and a row whose name is graded has that grade (*What must have a row*). A missing `README.md`, or one that grades no such name, fails. Not run on an empty catalogue, which C-V5 fails | FAIL; INFO for the counts, and for the `[def]` names without a row |
| C-V7 | the working ledger names the record: every id in an `SA#` cell of `verdicts.tsv` is a row of the catalogue. An `OPEN` row with evidence `-` whose naming verdict rows are all `VERIFIED` is reported, and so is the count of `VERIFIED` rows that bear no catalogue id. Not run on an empty catalogue | FAIL; WARN for the `OPEN` row; INFO for the count |
| C-V8 | the profile follows the overlay: when `DIR` is `PREFIX-acsl` and `PREFIX-cc7/toe.json` exists, the profile checks of rule C-C0 (`config/skills/cc7-sl/references/toe-profile.md`, *What the linter checks*) pass: `overlay_dir`, `tool_identity`, `oracles.wp`, `cleanroom`, `corpus_missing` | FAIL |

**Unfinished or inconsistent.** A `FAIL C-V5 catalogue T<n>: OPEN` line is
unfinished work: it stands until step 3 is DONE. Every other `FAIL` line is
an inconsistency of the records, and is repaired before any other work of
the cycle. `bin/cc-lint.sh --state PREFIX` prints the same split in one
line: `overlay: PREFIX-acsl consistent`, or `overlay: PREFIX-acsl
INCONSISTENT <rule>:<count> …`, which leaves the `OPEN` rows out.

A format is changed here and in `bin/cc-lint.sh` together.

## DONE

`model-acsl-monitoring` is DONE when `bin/cc-lint.sh --overlay PREFIX-acsl
--model PREFIX-formal` exits 0 (in particular no catalogue row is `OPEN`),
`bin/cc-baseline-verify.sh PREFIX` exits 0, `bin/framac-identity.sh` exits 0
and no open gap document is addressed to it. The state is computed, not
declared. Rows of `tcb.tsv` tagged `LOOP-DISCHARGEABLE` do not block DONE,
and DONE does not end a `/time-loop` campaign.

**What `bin/cc-baseline-verify.sh` takes for a patch.** Every regular file
under `PREFIX-acsl/patches/`, at any depth and whatever its name, is checked
as a patch, so keep nothing else there: a `README.md` in `patches/` fails
the check with "names no file". A patch is a unified diff whose paths are
relative to the source tree, with git's `a/` and `b/` prefixes or none. The
check refuses, before it writes anything, a target that is absolute or holds
`..`, and an added `//@` line that ends in a backslash or in the trigraph
`??/` (the comment would continue over the next line of C). A symbolic link
under `patches/` fails it. `--pin` is refused once a baseline is recorded in
`toe.json` or `repro/baseline.sha256` or `repro/baseline-submodules.txt`
exists.

## The two per-TOE scripts of `PREFIX-acsl/scripts/`

Both are shipped as templates in `references/scripts/` of this skill, first
written by the Pouch campaign (2026-12): the Phase-0 audit copies
`phi-canary.py` and `tcb-check.py` into `PREFIX-acsl/scripts/`, where each
finds the overlay as the parent of `scripts/` and the model as
`PREFIX-formal/` beside it. The copy of `phi-canary.py` **replaces its
`CASES`** with contracts that mirror the TOE's own statements of the model
(the shipped ones show their statement in the model's language, Lean or Rocq); the
shipped cases are placeholders, which an auditor who has seen this file would
recognize. `phi-canary.py make` runs `$FRAMA_C` (default `frama-c`; use the
overlay's `verify.sh` wrapper when the patched build is not first on
`PATH`).

- `tcb-check.py [PREFIX-acsl]` — rules T0 (the ledger's format and
  vocabulary), T1 (an axiom without `// tcb: <id>`), T2 (an assumed clause
  of a stub without one), T3 (a cited id with no row), T4 (a row cited by
  nothing). Exit 0, 1 on a finding, 2 when the overlay or the ledger is
  missing.
- `phi-canary.py check <unit>...` — the mechanical half of Gate Φ: P1 every
  assumed or ensured clause carries a `// model:` or `// tcb:` comment (the
  former tag `// lean:` is read too), P2 every `model:` name is declared by
  the model, P3 every `tcb:` id is a row,
  P4 every catalogue row of the unit is cited. `make <outdir>` builds the
  shuffled packet and its key; `score <outdir> <flags.tsv>` passes only when
  the auditor flagged exactly the seeds.

What each must do, whatever the copy becomes:

- **The Gate Φ canary.** It seeds at least three contracts that are green
  under WP and mis-transcribed from their statement in the model (a dropped
  hypothesis, a weakened operator, a swapped conclusion), and at least three
  clean controls, then runs the fidelity auditor on them. It fails unless the
  auditor flags exactly the seeded ones: a missed seed means the auditor
  cannot be trusted with `CHECKED`, a flagged control means it rejects at
  random.
- **The trusted-base check.** Every ACSL `axiom` of the overlay and every
  assumed clause of a stub contract is named in `tcb.tsv` (by the id cited in
  the clause's comment). It fails on any axiom or assumed clause that no row
  names, and on a row that names nothing in the overlay.
