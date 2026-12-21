# Report formats of the CC-EAL7-ready process

A format is changed here and in `bin/cc-lint.sh` together.

## Layout of `PREFIX-cc7/`

```
PREFIX-cc7/
├── toe.json                    the TOE profile
├── DECISIONS.md                H#, L#, O# rows
├── READINESS.md                phase R
├── ETR.md                      phase E
├── .workunits.tsv              the verdict ledger
├── GAPS.tsv                    the gap register
├── SOFT-RESIDUAL.md            the sign-off sheet
├── traceability-matrix.tsv     ETR Annex B, machine-readable
├── cb-monitor-review.md        the monitor's report
├── evidence/<CLASS>/           the staged evidence; ASE/ST.md and ADV/ADV_FSP.md are pinned names
├── workunits/<COMPONENT>.md    the verdict records, one file per component
├── gaps/<gap_id>.md            the gap documents
└── repro/                      the evaluator's own re-runs, and: tool-identity.txt, baseline.sha256,
                                baseline-submodules.txt, functions.txt, functions-excluded.txt,
                                and the cleanroom record (cleanroom-sl/references/barrier.md):
                                source lists, launch records, prompts, answers, audit bodies,
                                intent reviews (intent-review-<actor>.md, advice for the person
                                who approves the architecture), barrier logs, transcripts (not
                                committed), promotion.txt
```

The phase is read from the tree: **phase E** when `ETR.md` exists, **phase
R** otherwise.

`toe.json`, with every key:

```json
{
  "toe_name": "Example TOE",
  "source_dir": "grub",
  "scope_dir": "grub-core/lib/libgcrypt",
  "baseline": {"kind": "git", "anchor": "<commit>", "files": 523},
  "outline": "grub-analysis-fun.json",
  "architecture": "grub-analysis-architecture.md",
  "barrier": "grub-analysis-barrier.tsv",
  "model_dir": "grub-analysis-formal",
  "overlay_dir": "grub-analysis-acsl",
  "cleanroom": "ATTESTED",
  "push_guard": "EFFECTIVE",
  "hold": [],
  "corpus_missing": ["CC2022-P2"],
  "tool_identity": "34.0 (Selenium)+awp-patches-0123456789ab",
  "oracles": {
    "model": [{"id": "build", "cmd": "cd grub-analysis-formal && lake build"}],
    "wp": [], "gates": [], "tests": [], "witnesses": []
  }
}
```

`baseline.kind` is `git` or `sha256` (then `anchor` is the path of the
manifest, `PREFIX-cc7/repro/baseline.sha256`); `files` is the number of
files the baseline lists. `scope_dir` is relative to `source_dir`, `.` for
the whole tree. `cleanroom` is `ATTESTED` or `NOT-ATTESTED`; `push_guard` is
the answer of `bin/cc-pre-push.sh --check`. `hold` is the list, possibly
empty, of the holds that stand, each `{"state": "BARRIER-HOLD" |
"PREFLIGHT-HOLD", "reason": "…", "needs": "…", "since": "<ISO date>"}`, in
the order of the hold table of the `/cc` command; phase 0 of `/cc` rewrites
it at every run. `barrier` is `null` for an adopted model, one that has no
barrier file (`cleanroom` is then `NOT-ATTESTED`); `overlay_dir` may be
`null` until step 3 has started, that is, while `PREFIX-acsl/` does not
exist, and `tool_identity` until a phase that needs Frama-C has run, but
not once a ledger of the overlay has a row; `oracles.wp` is not empty once
`verdicts.tsv` has a `VERIFIED` row (rule C-C0). `corpus_missing` lists manifest ids, possibly none.
Each entry of `oracles` has an `id`, unique in its plane, and the command
that re-runs it from the project root. `cleanroom`, `corpus_missing` and the optional
`depth_format` (`toe-profile.md`) are pasted from `bin/cc-lint.sh --state
PREFIX`.

## The depth report and the typed file

`bin/cc-lint.sh --depth PREFIX [--model DIR] [--previous DIR] [--systems]`
prints the depth report; `/cc` keeps the output of a promotion as
`repro/depth-<the first 12 hex digits of model-sha256>.txt`. It is never a
verdict, and only its FAIL lines and C-D0 hold the model. One fact per
line:

```
depth: <n> (<reason>) | legacy (<reason>)
excluded: <n> names (<12 hex> | -)
boundary: all | C<n> …
component C3 stateful members 21 establishes 1 refines 12 writes 8 functional 9 codes 6 opaque 5
shape C3 <system> members 21 action-sets 9
shape C3 functional 9 specs 7 anchored 3
share C3 weak 11/41
property P4 C3 safety invariant thm - audit:faithful
property P5 C3 safety law thm trivial audit:-
members C3 <system> establishes: <key> refines: <key> … writes: <key> …
DEBT C-D2 C3 opaque 5
DEBT C-D2 unassigned opaque <n>
DEBT C-D8 C3 codes 6
DEBT C-D3 P5 trivial | foreign | def unproved: <reason>
DEBT C-D4 C3 no-invariant | no-members | no-functional
DEBT C-D5 C2 unspecified | no-safety | legacy
progress: <safety P not proved> <stateful components without a proved invariant>
judged: auditor <actor | -> statements <faithful>/<rows>; H8 PENDING | accepted | rejected | stale
```

`action-sets` and `specs` count distinct argument texts as the lexer reads
them; `anchored` counts specifications that are one identifier declared in
the system layer, which the typed reader confirms. They are INFO. `DEBT
C-D2 unassigned opaque <n>` counts the outline keys in scope that no
`C<n>` line places and that have no single contract: a key without a
contract is opaque, and a key no component holds is inside the boundary.

The other lines it prints, each with this one home:

```
FAIL C-D<n> <the reason>                                   (before the component lines; C-D0 alone stops the report)
judged: not measured (C-D0)                                (after a FAIL C-D0, in place of the measured lines)
INFO C-D7 forms: establishes <n> refines <n> writes <n> functional <n> codes <n> opaque <n>   (a text without identified lines)
DEBT C-D5 legacy
judged: legacy (text without identified lines)
depth: legacy (<reason>)                                   (a legacy model: nothing below fails)
INFO C-D7 grades: thm <n> def <n> assumed <n> (<n> names) | grades: none (no README.md)
judged: legacy (depth not measured)
```

A report that cannot be computed (an exception of the lexer, an empty
output) is the line `FAIL C-D0 the depth report of <model> cannot be
computed: <error>` then `judged: not measured (C-D0)`: it fails closed,
never as legacy. `--depth` on a file it cannot read prints one line on
stderr and exits 2. A report that fails keeps the widest caps (R-DEPTH on
ADV_SPM.1, ADV_FSP.6 and ADV_TDS.6, and H8), and C-C20, C-V9 and C-D6 fail
on it rather than reading nothing.

The typed file `repro/depth-typed-<12 hex>.txt`, written by
`bin/cc-model-check.sh --depth`, with beside it the pairs file
`repro/properties-<12 hex>.md`:

```
depth-typed 1
model-sha256: <64 hex>
prelude-sha256: <64 hex>
systems-sha256: <64 hex>
tool: <the line of `lean --version`, or of `bin/cc-model-check.sh --identity`>
typed <key> <form> <component> <system | ->
pair P<n> ok
law P<n> trivial | foreign | says
bodiless <name> …
FAIL C-D9 <reason>                                  (one per reason, before DEPTH-CHECK FAIL)
DEPTH-CHECK PASS | FAIL
```

The `FAIL C-D9` lines are the reasons of a failure, as stdout prints them,
made stable (no path of the scratch directory, no timing, one line each):
`bin/cc-lint.sh --depth` repeats them as its own `FAIL C-D9` lines, and the
launcher stages them for the continue of the session that wrote the model.
A run with `--systems` on a model that also holds a contract layer writes
`repro/depth-typed-<12 hex>-systems.txt` (and `properties-<12 hex>-systems.md`),
so it never shares a file with the run on the whole model, and stops at the
system layer: no file of the contract layer is compiled, read or quoted, and
the project files (`_RocqProject`, `lakefile.toml`, `lean-toolchain`) are
read as the system session that laid the layer laid them (its `laid-file:`
lines and `repro/laid-files/`), never as a contract session left them. A
`lakefile.toml` Lake cannot read is a `FAIL C-D9` line. An
existing typed file of the same name that ends with `DEPTH-CHECK PASS` and
holds another content is never overwritten: the reader prints `DEPTH-CHECK
MISMATCH` and exits 1. A typed file that ends with `DEPTH-CHECK FAIL` is
written again (the reason of a failed build is its sorted `error:` lines,
without job counters, `trace:` lines or host directories). A Lean model of the depth
format with a `lakefile.lean` is refused before Lake runs (`FAIL C-D9
lakefile.lean: …`).

**In the reports.** `READINESS.md` §5 and ETR §5.2 hold the depth report of
the model of record as a fenced block opened by ```` ```depth ````: the
output of `bin/cc-lint.sh --depth PREFIX`, pasted. It is the depth table
(the `component`, `shape`, `share` and debt lines), the statement table
(the `property` lines) and the `judged:` sentence. C-C20 fails a block that
differs from the computed report (the reason in parentheses of the
`depth:` line is where the report was computed, and is not compared).

**The residuals** of the depth (`decisions.md`, *Caps*):

```
- R-DEPTH — <components> — <text>
- R-STATEMENT — ADV_SPM.1 ADV_TDS.6 — <text>
```

in `SOFT-RESIDUAL.md` §D, with row `H8` in §C while it is not decided. The
text of R-DEPTH is computed: `bin/cc-lint.sh --state PREFIX` prints the
line as `r-depth: - R-DEPTH — <components> — <parts>`, and C-C16 fails a
line that does not hold each part verbatim. The parts, joined by `; `:

```
legacy: depth not measured                                  (a legacy model, alone)
not measured: the depth report fails                        (a report that fails, alone)
safety not proved: cited by an SFR of the matrix <P<n> … | ->; cited by none <P<n> … | ->
liveness, which the method does not prove: <P<n> …>         (when a liveness row exists)
DEBT C-D4 C<n> …, DEBT C-D5 C<n> …                          (the floor, components inside the boundary)
opaque <n> in the boundary, <k> under a keys: cell, <t> TSFI lines without a keys: cell   (when <n> > 0)
DEBT C-D8 C<n> codes <n>, …                                 (inside the boundary)
```

The text of R-STATEMENT is computed the same way (`r-statement: - R-STATEMENT
— ADV_SPM.1 ADV_TDS.6 — <part>`, C-C16): `rejected: <P<n> …>` when row `H8`
is `rejected P<n> …` (the properties it names), `stale: H8 accepted another
system layer` when its digests are not those of the model of record, else `no
person accepted the statements`. The outcome that accepts the statements of
the model of record is printed by `--state` as `h8-accept: accepted
<systems-sha256> <identified-sha256>`; `--depth` prints only the verdict on
its `judged:` line.

**ETR §3.** In a campaign of depth format 1 with a model of record, section
`## 3. TOE description and boundary` of `ETR.md` holds the line
`Not covered by an SFR: <P<n> and X<n> of the architecture of record that
no SFR home line of the ST cites, or none`, which `--state` prints as
`etr-3:`; C-C20 fails without it.

**TSFI keys.** The home line of a TSF interface in `evidence/ADV/ADV_FSP.md`
may read `- TSFI <id> — keys: <outline key> … — <text>`: the outline keys
whose contracts describe it. C-C18 checks each key. It narrows no count.

## The scope-honesty statement

One sentence, verbatim:

> This is a CC-EAL7-ready assessment, not a certification. No certificate is
> granted or implied: a real certification requires a certification body
> working with a licensed evaluation facility.

It stands inside section 1 of `READINESS.md` and of `ETR.md`, and before the
first `##` heading of `SOFT-RESIDUAL.md` and `cb-monitor-review.md`.

## The verdict ledger `.workunits.tsv`

Tab-separated; the first line is this header; one row per row of the
denominator, `cc-eal7/references/workunits-eal7.tsv`.

```
work_unit	component	class	verdict	bucket	attest	plane	evidence_ref	source
```

| Column | Values |
|---|---|
| `work_unit`, `component`, `class`, `source` | as in the denominator |
| `verdict` | `PASS`, `FAIL` or `INCONCLUSIVE`. `PENDING` is allowed in phase R only. Nothing else |
| `bucket` | `-`, or one exemption bucket: `NOT-APPLICABLE`, `OUT-OF-SCOPE`, `ENFORCED-BY-CONFIG`, `BEYOND-HIGH`, `ASSUMED-IN-TCB`, `BLOCKED-ON-TOOLING`, `NOT-OBSERVABLE` |
| `attest` | `-`, `CANDIDATE` or `ATTESTED:human` |
| `plane` | `DOC` (a document was examined), `MODEL`, `PROOF`, `EXEC` or `CONFIG`; `-` on a `PENDING` row and on an absent-evidence row, and on no other |
| `evidence_ref` | a path, optionally followed by `#` and an anchor, resolved against `PREFIX-cc7/` first, then against the project root. `-` on a `PENDING` row; `-` or `gaps/<gap_id>.md` on an absent-evidence row |

**Absent evidence.** A row is an *absent-evidence row* when its verdict is
`INCONCLUSIVE`, its bucket `-` and its plane `-`: nothing was examined on
any plane, which is the CEM's definition of INCONCLUSIVE. Its record says
`Evidence examined: none` and states what is missing in its `Gap:` line.
Every other non-`PENDING` row has a plane and an evidence path.

The plane names the kind of evidence, not the tool that produced it. `PROOF`
is a machine proof of the code against its contracts: in a C project, a
Frama-C/WP proof of the C against its ACSL contracts, re-run under the tool
identity (rule C-C10).

**Verdicts and exemptions are kept apart.** The verdict column holds a CEM
verdict and nothing else. An exemption is a claim that a work unit need not
be met in the ordinary way; it is recorded in `bucket`, and who stands
behind it in `attest`:

- `bucket` is `-` exactly when `attest` is `-`;
- a `FAIL` row has no bucket;
- a `CANDIDATE` row is `INCONCLUSIVE`: no agent turns an exemption into a
  verdict;
- an `ATTESTED:human` row may be `PASS` only in the four buckets where the
  exemption means the requirement is met by other means (`NOT-APPLICABLE`,
  `OUT-OF-SCOPE`, `ENFORCED-BY-CONFIG`, `BEYOND-HIGH`). In the other three
  it stays `INCONCLUSIVE`: an assumption, a tool ceiling or an unobservable
  site is not evidence.

The human is the only attestor: an agent proposes a `CANDIDATE`; a human
turns it into `ATTESTED:human` and ticks the sign-off line; the evaluator
then sets the verdict on its next pass, and the record's `Analysis:` line
cites the attestation.

**Not applicable by the CEM's own text is not an exemption.** When the text
of a work unit states the condition under which it does not apply (an ST
that claims conformance to no PP makes several ASE_CCL.1 work units so), and
the condition holds, the row is `PASS` with bucket `-`, and the `Analysis:`
line states that condition and why it holds. The bucket `NOT-APPLICABLE` is
for the other case only: the evaluator judges that a work unit does not
apply and the CEM does not say so. That is a claim and needs the human.

**No blend of planes.** On `PASS` rows: a row of class ATE is `EXEC` or
`DOC` (a WP proof cannot discharge a test element); a row of ADV_SPM.1 is
never `EXEC` or `CONFIG`; a derived row of ADV_FSP.6 or ADV_TDS.6 is never
`EXEC` or `CONFIG`. On every row: `BEYOND-HIGH` only occurs in AVA_VAN.5.
Progress annotations ("content written", "capped by …") live in the
annotation cells of the reports, never in the ledger.

## The verdict record

`workunits/<COMPONENT>.md` starts with the heading `# <COMPONENT>` and holds
exactly one record per row of that component that is not `PENDING`. A
record is:

```
[<work unit id>] <PASS | FAIL | INCONCLUSIVE>
Evidence examined: <document, version, section> | none
Analysis: <what was checked and what was found>
Re-run: repro/<file>
Bucket: <BUCKET> (<attest>)
Gap: <exactly what is missing or wrong>
Remediation: <a concrete action>
```

- The first line is exactly that: no emphasis, nothing after the verdict.
- `Evidence examined:` and `Analysis:` are always present and not empty.
- `Re-run:` is present when the row's plane is `MODEL`, `PROOF` or `EXEC`, and
  when the row has a bucket. It names an existing file under `repro/`.
- `Bucket:` is present exactly when the row has a bucket, and agrees with
  it.
- `Gap:` and `Remediation:` are present when the verdict is not `PASS`.
- A record ends at the next record line, the next heading, or the end of the
  file. Its verdict equals the ledger's.

## The roll-up rule

Computed, never declared: `bin/cc-lint.sh --rollup PREFIX-cc7` prints it.

1. **A component's own verdict**, from its rows: `FAIL` if any row is
   `FAIL`; `PASS` if every row is `PASS`; otherwise `INCONCLUSIVE`.
2. **Caps and dependency admissibility.** Let *P* be the largest set of
   components whose own verdict is `PASS`, that are under no active cap
   (`decisions.md`), and whose dependencies
   (`cc-eal7/references/dependencies-eal7.tsv`) are all in *P*. A
   component's verdict is `FAIL` if its own verdict is `FAIL`; `PASS` if it
   is in *P*; otherwise `INCONCLUSIVE`. A component whose own verdict is
   `PASS` and that is not in *P* is *capped*, and its annotation is `capped
   by` followed by the ids that keep it out: its active caps and its
   dependencies that are not `PASS`.
3. **The evaluation**: `PASS` if all 26 components are `PASS`; `FAIL` if any
   is `FAIL`; otherwise `INCONCLUSIVE`.

`FAIL` comes only from a row, never from a dependency or a cap: it asserts
that a deficiency was demonstrated. The definition of *P* as a largest set
makes the cycles of the dependency map harmless: two components that depend
on each other pass together or not at all. The output of `--rollup` is the
table and the two lines of section 6 of the ETR, ready to paste: 26 rows in
the order of the package table, with `-` as the annotation of a component
that is not capped.

## The traceability matrix

`traceability-matrix.tsv`; `#` lines are comments:

```
sfr	tsfi	class	module_c	impl_unit	spm_theorem	discharge	plane	status
```

`discharge` is `proof`, `test`, `config`, `assumed` or `KNOWN-GAP`. `plane`
is `MODEL`, `PROOF`, `EXEC`, `CONFIG` or `ASSUMED`. `status` is `TRACED` or
`KNOWN-GAP:<a gap id or a residual id>`. No cell is empty (`-` when a column
does not apply). Two home-line conventions make the two-way check
line-local: in `evidence/ASE/ST.md`, each security functional requirement
has one line starting `- SFR <id> —`; in `evidence/ADV/ADV_FSP.md`, each TSF
interface has one line starting `- TSFI <id> —`. Every SFR home id and every
TSFI home id appears in the matrix, and every `sfr` and `tsfi` cell has a
home line. `proof` goes with `MODEL` or `PROOF`, `test` with `EXEC`, `config`
with `CONFIG`, `assumed` with `ASSUMED`. A row whose discharge is `assumed`
or `KNOWN-GAP` has a `KNOWN-GAP:` status, and an SFR with no `TRACED` row is
named in `SOFT-RESIDUAL.md`.

## The gap register and the gap documents

`GAPS.tsv` exists from phase 0 of `/cc`, with this header:

```
gap_id	components	class	description	severity	remediation	effort	blocks	source_record	status
```

| Column | Values |
|---|---|
| `gap_id` | `GAP-<class>-<n>`, unique |
| `components` | package components, space-separated, or `-` |
| `class` | `ASE`, `ADV`, `AGD`, `ALC`, `ATE`, `AVA`, or one of the loop's own: `FID` (fidelity), `DENOM` (the denominator), `LOOP`, `META` |
| `severity` | `Blocker`, `Major` or `Minor` |
| `effort` | `S`, `M`, `L` or `XL` |
| `status` | `OPEN`, `ROUTED` (a gap document exists and is addressed to another loop) or `CLOSED` |

A `ROUTED` row has a document `gaps/<gap_id>.md` whose first lines are:

```
# <gap_id> — <title>
**Raised by:** <actor>
**Against:** <the artifact the finding is about>
**Addressed to:** cleanroom-sl | model-acsl-monitoring | cc7-sl | human
**Wants:** proof | document evidence/<CLASS>/<file> | model | verdict | decision
**Status:** OPEN | CLOSED
```

A document addressed to `cleanroom-sl` under the once-per-key exception
(`cleanroom-sl/references/barrier.md`, *The once-per-key exception*) also
carries the line

```
**Keys:** <outline key> …
```

naming the outline keys of the member rows and frame lines of one system it
is about. A document of step 3 whose proof needs more of a callee than the
callee's model contract says carries it too, naming that callee
(`model-acsl-monitoring/references/overlay-ledgers.md`, *Callees*); step 3
never writes a stub that says more instead.

Rules C-C14 and C-C15 check the register: in phase E nothing is left without
an owner. C-C14 also fails when a key is in the `**Keys:**` lines of two
documents ruled `MODEL-INPUT` (`L#` rows).

**Who writes.** Any loop may raise a gap: it adds the document and its
register row (class `FID` or `LOOP` when it is not the evaluator) and
nothing else under `PREFIX-cc7/`. Step 3 raises a request for a model change
this way. The receiver writes two lines in the document when its work is
done: `**Status:** CLOSED` and `**Closed by:**` followed by what closed it
(catalogue ids, the path of the evidence file, or the id of an `L#` or `O#`
row). **Only the evaluator sets a register row to `CLOSED`**, after it has
re-run what the gap was about.

**Who receives.** At the start of each of its cycles, each loop lists the
open documents addressed to it:

| Addressed to | Wants | Receiver | What it does |
|---|---|---|---|
| `model-acsl-monitoring` | `proof` | that loop, in step 3 | sets the catalogue rows the finding concerns to `OPEN`, or adds rows, with the gap path as `evidence`; works them like any `OPEN` row |
| `model-acsl-monitoring` | `document <path>` | the developer of record, an actor of that loop | writes the named file under `PREFIX-cc7/evidence/<CLASS>/`, in the form CC requires (the functional specification, the design, guidance, test documentation), from the overlay and the model. It writes nothing else under `PREFIX-cc7/`, and no other actor writes developer evidence |
| `cleanroom-sl` | `model` | the coordinator of the cleanroom | the transaction of `cleanroom-sl/references/barrier.md`, which rules `MODEL-INPUT` or `CODE-DIFFERS`. Author B never reads the document |
| `cc7-sl` | `verdict` | the evaluator | re-evaluates the rows the document names |
| `human` | `decision` | nobody in the loop | the id is listed in `SOFT-RESIDUAL.md` §E |

## The sign-off sheet `SOFT-RESIDUAL.md`

The scope-honesty statement, then these sections, in this order:

| Section | Content |
|---|---|
| `## A. Exemptions reserved to the human` | one table row per ledger row that has a bucket: the work unit id, the bucket, what is proposed, the decision to record |
| `## B. Standing prerequisites` | the caps that no decision of this project lifts (`R-SITE`, and `R-CORPUS`, `R-CLEANROOM`, `R-SANDBOX`, `R-USERFILES` or `R-STAGE` when active), each with the components it keeps from PASS, as `--rollup` annotates them |
| `## C. Decisions and inputs awaited` | every `H#` row that is not `DECIDED` or is stale, every `O#` row, and every input only the sponsor has |
| `## D. Named residuals` | one line per residual: `- R-<NAME> — <components, space-separated, or -> — <text>` |
| `## E. Routed work` | every `ROUTED` gap id |
| `## F. Overall disposition` | the counts line and the line `Overall verdict: PASS\|FAIL\|INCONCLUSIVE`, equal to the computed ones |
| `## Sign-off` | one line, `- [ ] Human —`, followed by a name and a date once ticked |

The residuals of §D are those of the caps (`decisions.md`: `R-INTENT`, present
while row `H2` is not `DECIDED` or is stale, also when the `human:` row the
barrier requires for the architecture is on record,
`R-CLEANROOM`, `R-SANDBOX`, `R-USERFILES`, `R-STAGE`, `R-CORPUS`, `R-SITE`, each present while its cap is active,
with the cap's components) and five that cap nothing, with components `-`:

| Residual | Present | Says |
|---|---|---|
| `R-CERT` | always | no agent issues a certificate |
| `R-DERIVED` | always | four components were evaluated with methods no scheme approved |
| `R-BLIND` | always | the code-blind actors are blind in context only: a model may know a public code base from its training |
| `R-ST` | always | the authors of the Security Target and of the security policy model were kept from the C and the overlay by instruction only; no log attests it |
| `R-PHI` | unless `H5` is `DECIDED` with `accepted <commit>` and is not stale | the fidelity of the ACSL to the model is not machine-checked and no human accepted it |

A ledger row with `ATTESTED:human` requires the sign-off line to be ticked.
An unsigned sheet is the normal state at `LOOP-DONE`.

## The monitor's report `cb-monitor-review.md`

The scope-honesty statement, then: `## (a) Completeness`, `## (b)
Dependency admissibility`, `## (c) Flag-rate band`, `## (d) Exemption
attestation`, each with a line `Result: PASS|OBSERVATION`; `## Observation
reports`, with one `### OR-<nn> —` heading per observation and a line
`Disposition: OPEN|CLOSED` under each; and `## Facility-health verdict`,
with a line `Facility: DISCRIMINATING|RUBBER-STAMP|SATURATED`.

## `DECISIONS.md`

One Markdown table whose rows start with an id, and nothing else that
holds a `|`:

```
| ID | Decision | Outcome | Status | By | Date |
|---|---|---|---|---|---|
| H1 | … | … | … | … | … |
```

**The form is fixed**, and rule C-C17 and the push guard read it with the
same function (`decisions_form`, the same text in `bin/cc-lint.sh` and in
`bin/cc-pre-push.sh`). A file in any other form fails C-C17 and refuses
every push:

- every line of the table starts with `|` in the first column and ends
  with `|`; the lines are consecutive; the first is the header (first cell
  `ID`, each column named once), the second its delimiter row with as many
  cells. A table written without leading pipes, an indented or quoted row,
  a second header or delimiter row are refused;
- outside the table no line holds a `|` (as a reader sees the file: HTML
  comments and fenced code blocks are blanked first). Text around the
  table is free otherwise. A comment or a code block *between* two rows
  cuts the table in two and is refused;
- no cell holds an escaped pipe (a backslash before a `|`): a renderer
  shows it inside the cell and the reading would cut there. Write a pipe
  in a cell as `&#124;`;
- no HTML tag outside a comment: no `<details>`, `<div>`, `<table>`,
  `<b>`, `<br>`, and no `<https://…>` or `<n>` either (write `H3.n`, or
  the bare URL). A reader cannot tell what a tag hides or shows. An HTML
  comment must be closed.

- `H#` rows: `H1`, `H2`, `H4`, `H5`, `H6`, `H7`, and one `H3.<n>` per
  idealization (`decisions.md`). `Status` is `PENDING`, `ASSUMED` (the loop
  applied the default) or `DECIDED`. A `DECIDED` row has a date and a `By`
  that names a person; only a human writes it. The `Decision` cell of
  `H3.<n>` reads `idealization I<n> [<12 hex digits>]`, the digest that
  `bin/cc-lint.sh --state` prints for the home line. The `Outcome` of a
  `DECIDED` `H3.<n>` starts with `accepted` or `rejected`; that of `H5`
  with `accepted <commit>` or `rejected`; that of `H6` is exactly `push` or
  `no-push`. Rows are read as a reader sees the file: a row inside an HTML
  comment or a fenced code block is not a decision, and an `H#` id occurs
  on one row only. One line only reads as a row `H6` in the whole text (a
  second one in a comment, in a code block, indented, quoted, in a list,
  without a leading pipe, or written `**H6**`, `<b>H6</b>` or `H&#54;`
  fails), and the row `H6` has as many cells as the header: the push guard
  refuses any other file. `By` is not one of the words an agent signs with,
  in any case.
- `L#` rows, decisions the loop took in the human's place: `Status` `TAKEN`,
  and `By` is the rule that decided: `rigor-rule`, or the ruling
  `MODEL-INPUT` or `CODE-DIFFERS`, in which case the `Decision` cell names
  the gap id.
- `O#` rows, items prepared for the human and not performed: `Status`
  `PREPARED` or `DONE-BY-HUMAN`.

## `READINESS.md` and the ETR

`READINESS.md` has these sections, in this order: `## 1. Executive summary`,
`## 2. TOE and boundary review`, `## 3. Deliverables inventory`, `## 4. Gap
register`, `## 5. Formal-methods readiness`, `## 6. Roadmap`, `## Sign-off
status`.

`ETR.md` has: `## 1. Executive summary`, `## 2. Identification`, `## 3. TOE
description and boundary`, `## 4. Evaluation evidence inventory`, `## 5.
Results by class` with `### 5.1 ASE`, `### 5.2 ADV`, `### 5.3 AGD`, `###
5.4 ALC`, `### 5.5 ATE`, `### 5.6 AVA`, `## 6. Verdict summary table`, `##
7. Observations and recommendations`, `## Annex A. Attack potential
calculations`, `## Annex B. Traceability`, `## Sign-off status`.

`## 2. Identification` names the language of the model (`model_language` of
`toe.json`, `lean` when absent) and, for a Rocq model, the identity line of
`repro/model-identity.txt`; `## 5. Formal-methods readiness` of
`READINESS.md` and the ADV results of the ETR say which axioms the model
rests on: none, or the idealizations by id. No report says that the model
and the proofs of the C "share a prover" or are checked by the same tool: a
Rocq model is checked by Rocq 9.2 and WP's Coq goals by Coq 8.20.1, two
versions of one family on two sides of Gate Φ, which a person signs
(`design/proove-with-rocq.md` §5.5).

Section 6 holds one table and two lines:

```
| Component | Verdict | Annotation |
|---|---|---|
| ASE_CCL.1 | INCONCLUSIVE | capped by ASE_REQ.2 |
…
Components (26): 1 PASS · 10 FAIL · 15 INCONCLUSIVE.
Overall verdict: FAIL
```

The verdict cell is a CEM verdict, with no emphasis; everything else goes in
the annotation, where the author may add words to the ids that `--rollup`
prints. Other tables of the two reports are free.

## Rules of `bin/cc-lint.sh` for an evaluation directory

The depth of the model adds C-C20 (the pasted depth report), C-C21 (for a
model that is not legacy, a matrix row with discharge `proof` and plane
`MODEL` names in `spm_theorem` the theorem of a `PROPERTIES.tsv` row of
grade `thm` that is neither `trivial` nor `foreign`: never a count, an
`excludes` or a non-vacuity theorem) and C-C22 (WARN: a `PASS` of
`ADV_TDS.6.8C` or `ADV_FSP.6.2C` that the derived method calls a FAIL;
`decisions.md`, *Caps*); C-C17 reads `H8` and the `components:` outcome of
`H1`, C-C18 the `keys:` cell.

`bin/cc-lint.sh [--phase R|E] PREFIX-cc7` checks the formats above. Exit 0
means pass (`WARN` and `INFO` allowed), 1 violations, 2 a usage or format
error. When C-C0 fails it is reported alone; when C-C4 or C-C5 fails, the
checks that read the ledger (C-C6 to C-C13, C-C15, C-C16) are not run.

| Rule | Checks |
|---|---|
| C-C0 | the layout of *Layout of `PREFIX-cc7/`*; `toe.json` valid, every key with its type (`model_language` and `model_tool_identity` optional), every path it names exists; with a barrier file, the recomputed audit shows no breach and no mismatch; when `cleanroom` is `ATTESTED`, the barrier rules pass and the recomputed head is `HELD`/`TEMPLATE` on the current files; the profile follows the tree and the computed state (`toe-profile.md`, *What the linter checks*): `overlay_dir`, `tool_identity`, `oracles.wp`, `cleanroom`, `corpus_missing`, and the model's language (`model_language`, `model_tool_identity`, `oracles.model`) |
| C-C1 | the scope-honesty statement in the four reports, at its place; not inside an HTML comment or a fenced code block (neither counts, here or for any heading or pinned line the linter reads) |
| C-C2 | the sections of `READINESS.md`, in order |
| C-C3 | the sections of `ETR.md`, in order (phase E) |
| C-C4 | `.workunits.tsv`: header, nine cells, unique ids, the denominator's `component`, `class`, `source` |
| C-C5 | the vocabulary of the ledger; plane `-` only on a `PENDING` or absent-evidence row |
| C-C6 | coverage: the ids equal the denominator; no `PENDING` in phase E |
| C-C7 | the four implications between `verdict`, `bucket` and `attest`; the `Bucket:` line agrees |
| C-C8 | each record file starts with `# <COMPONENT>`; one record per non-`PENDING` row, with the lines its verdict requires; `Evidence examined: none` exactly on absent-evidence rows |
| C-C9 | every `evidence_ref` names an existing regular file by a relative path with no `..`; every `Re-run:` names an existing regular file under `repro/`, with no `..` |
| C-C10 | when any row has plane `PROOF`: a clean `repro/tool-identity.txt`, one line, the identity of the project's prover, equal to `tool_identity`. The form of the line goes with the project's language (`language` of `config/auto-wp.json`; absent, C). For C it is the line of `bin/framac-identity.sh`, `<version> (<codename>)+awp-patches-<12 hex>`; a language with no identity form defined fails the rule. Second half, for a Rocq model (`model_language` `rocq`) when any row has plane `MODEL`: `repro/model-identity.txt` holds one line of `bin/cc-model-check.sh --identity`, `Rocq <version> (OCaml <version>) rocq-stdlib <version>`, equal to `model_tool_identity`; a launch record of the model's author whose `model-tool:` line differs is a warning |
| C-C11 | the plane rules on `PASS` rows; `BEYOND-HIGH` only in AVA_VAN.5 |
| C-C12 | section 6 of `ETR.md` equals the computed roll-up, with exactly one counts line and one `Overall verdict:` line (phase E) |
| C-C13 | the annotation of a capped component names its computed ids (phase E) |
| C-C14 | `GAPS.tsv` and the gap documents |
| C-C15 | every non-`PASS` component is named by an open gap or a residual (phase E) |
| C-C16 | `SOFT-RESIDUAL.md`; §F has exactly one counts line and one `Overall verdict:` line, the computed ones (phase E) |
| C-C17 | `DECISIONS.md`, read as a reader sees it (no row from an HTML comment or a fenced block); each `H#` id on one row; the one form of the file (above: one table from `|` to `|` with its header and delimiter row, no `|` outside it, no escaped pipe, no HTML tag, no comment left open); one line only that reads as a row `H6`, and a row `H6` with as many cells as the header |
| C-C18 | `traceability-matrix.tsv` (phase E) |
| C-C19 | `cb-monitor-review.md` (phase E) |

A format is changed here and in `bin/cc-lint.sh` together, and the canaries
of `skeleton/CANARIES.md` are updated with it.
