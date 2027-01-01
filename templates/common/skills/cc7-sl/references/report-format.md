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
├── environment-requirements.tsv  the configuration rows a banked row rests on, for the ST author (C-C24)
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

**Depth format 2.** A report of a format-2 model has these lines in place
of, or beside, those above (a format-1 report keeps its lines byte for
byte):

```
component C3 stateful members 25 establishes 1 refines 12 writes 8 performs 4 functional 9 relates 5 codes 6 opaque 5
shape C3 <system> members 25 action-sets 9 unbounded 3
property P4 C3 safety invariant thm - audit:faithful nature:input-keyed
carriers P4 C3 members 25 performs 4 unbounded 3 implies 1 differs 0 unlinked 1 none 0 audit:follows 4 empty 1
assumes I2 C3 A1 audit:faithful rests P4 P7
stands-for C3 model <System>.<constructor> rests P4
INFO C-D7 inputs relates 312 Toy.Mode 300 Prod Nat Nat 4 …
INFO C-D7 inputs performs 4 Unit 2 Bool 1 …
DEBT C-D10 P4 no-carrier | no-relation | empty-carrier <key>
INFO C-D11 P14 <key> <theorem> | gone
DEBT C-D13 C3 abstracted 2
```

- `unbounded` counts the members whose `result` line says so. The two
  `INFO C-D7 inputs` lines give, per form, the count and the five most
  frequent input types: three hundred contracts over one type show at a
  glance, and no list of suspect types is kept.
- `nature:` is the system auditor's `nature` line of the property, and
  `audit:` of an `assumes` line its `assumption` line; `audit:follows <n>
  empty <m>` counts the model auditor's `carrier` lines; `audit:-` without
  an audit body of this model. The bodies of this model are those of the
  collected model auditors whose `staged-model:` is the digest of the
  model, read together (one per component, or one); the same union is the
  one `--audit` reads.
- One `carriers` line, and the C-D10 lines, per `safety` property of grade
  `thm` or `assumed`; `members` counts its member carriers (the keys whose
  typed form is a member form of the system of an `invariant` row), and the
  `members` line of a system lists `performs:` after `writes:`. `assumes`
  is one line per `assumption` row of `ABSTRACTIONS.tsv`, its `rests` the
  `abstraction` line of the typed file; `stands-for` one per `input` row,
  its `rests` the `invariant` rows of the system whose `action` line names
  the constructor (of the row's component for a field). The lines come in
  this order: `component`, `shape`, `share`, `property`, `members`,
  `carriers`, `assumes`, `stands-for`, `INFO C-D7 inputs`, then the debts
  as above, then `DEBT C-D10`, `INFO C-D11`, `DEBT C-D13`.
- A missing `abstraction` line of the typed file is a `FAIL C-D12` and a
  missing `relies` line a `FAIL C-D14`, as a missing `pair` line is C-D1.
  C-D15 fails a file of the model that holds what its list does not name
  (`cleanroom-sl/references/model-authoring.md`, *Depth format 2*).
- With `--systems`: the `property`, `assumes` and `stands-for` lines and
  C-D12, C-D13, C-D15; none of the others, since a line of the contract
  layer names an outline key.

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
lakefile.lean: …`). The typed file of a format-2 model starts with
`depth-typed 2`.

### The typed reader

**The typed reader is a program that does not import the model, and it
asks the kernel again.** That holds in every depth format and in both
languages (`design/better-formal-model-for-cc-6.md` §3, Part A):

- **A1, a positive answer.** Every line of the typed file is written only
  from an answer its own question produced. A model that cannot be loaded
  ends the run with one `FAIL C-D9` that quotes the prover's message, cut
  to one line, and no other line.
- **A2, the model is data.** Lean: a program, `CcReader.lean`, compiled by
  `lean --run` of the model's toolchain with the toolchain's own search
  path and nothing else, loads the compiled modules of the model with
  `importModules` (no initializer and no extension of the model runs) and
  answers through the API, with its own walk for the axioms and its own
  printer for a type. Rocq: a probe file `DepthCheck.v` `Require`s the
  model's modules and never `Import`s one; each answer is a term the probe
  file defines, with absolute names, `@` and no notation, that the kernel
  checks, with `Print Assumptions` of that term; one `Redirect` file per
  answer, never standard output. The closure of format 2 is computed by
  an Ltac2 module, `CcReader.v`, compiled before and without the model.
- **A3, the kernel again.** Lean: the program replays every constant of
  the model's modules in a kernel environment that holds only the
  toolchain's modules (`FAIL C-D9 replay: …`). Rocq: `rocqchk -silent -o
  -norec` on every module of the model before the probe file is compiled
  (`FAIL C-D9 rocqchk: …`).
- **A4, the project files have an exact shape**, checked before anything is
  built. Lean: `lakefile.toml` holds `name`, `defaultTargets` and
  `[[lean_lib]]` tables that hold `name` only, no library is named `Lean`,
  `Init`, `Std` or `Lake`, and `lean-toolchain` is one line. Rocq:
  `_RocqProject` is the line `-Q theories <Root>` and then one source path
  per line. Anything else is a `FAIL C-D9`.
- **A5, two things are not answers.** The texts of the pairs file (a type,
  a printed declaration) come from a second run that loads the model's
  extensions: they are copied under a heading and never searched for a
  line. The `law` mark runs a short tactic script over the model: `trivial`
  is its answer, `says` the absence of one, and nothing rests on a `says`.
  In depth format 2, rule C-D15 keeps both honest.

This is the one home of the grammar of every typed line, for both
languages:

| Typed line | Format | Grammar |
|---|---|---|
| `typed` | 1 and 2 | `typed <key> <form> <component> <system \| ->` |
| `pair` | 1 and 2 | `pair P<n> ok` |
| `law` | 1 and 2 | `law P<n> trivial \| foreign \| says` |
| `bodiless` | 1 and 2 | `bodiless <name> …` |
| `result` | 2 | `result <key> void\|among\|unbounded`, or `result <key> typed <input type> \| <result type>` for a `relates` or a `performs`; the types by the reader's own printer |
| `action` | 2 | `action <system> <constructor> <arity>`, or `action <system> - -` when the system's `Action` is not an inductive type of the model |
| `abstraction` | 2 | `abstraction I<n> ok rests P<a> P<b> …`, or `rests -` |
| `relies` | 2 | `relies P<n> <key> implies\|differs ok <12 hex>` |

`rests` lists the properties whose closure holds the predicate of the
assumption (for a witness `axiom`, those whose theorem lists the axiom);
the `<12 hex>` of a `relies` line is the digest of the row, which the
`Decision` cell of its `H9.<n>` row repeats (`decisions.md`). Both are
computed by the reader's program, never listed by an author.

**The pairs file** `repro/properties-<12 hex>.md` shows, under each `P<n>`,
its statement and its theorem; in depth format 2 also its `nature` line,
the rows of `ABSTRACTIONS.tsv` it rests on, and its rows of `RELIES.tsv`
with the type of each theorem. The person who decides `H8` or an `H9.<n>`
reads it (an `H9.<n>` may also be decided by the bench, `agent-simulated`:
`decisions.md`, *Agent-simulated `H9.<n>` rows*); its texts come from the
second run of rule A5.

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

A format-2 model adds, for the properties of components inside the
boundary (format 2 only):

```
carriers: none <P<n> … | ->; no relation <P<n> … | ->; empty <P<n>:<key> … | ->
differs: <P<n>:<key>:<H9 status or outcome>[(agent-simulated)] … | ->
inputs of source model: <n>
keys ruled MODEL-INPUT once: <n>
```

`carriers:` is read from the `DEBT C-D10` lines. In `differs:`, each
`differs` row of the model of record is followed by what its `H9.<n>` row
says: the first word of the outcome of a row `DECIDED` on the current
digest (`intent-stands`, `code-stands`), followed by `(agent-simulated)` when
the row's `By` is `agent-simulated` (the bench decided it from outside the
campaign: `decisions.md`, *Agent-simulated `H9.<n>` rows*), `stale` when it
was decided on another digest, its status (`PENDING`) otherwise, `missing` without a row;
an `H9.<n>` row whose `differs` row has left the model and that is not
`DECIDED` `row-gone` adds `P<n>:<key>:gone`, and one whose `row-gone` the
bench wrote (`By` `agent-simulated`) adds `P<n>:<key>:row-gone(agent-simulated)`:
both keep the cap. `inputs of source model`
sums the `DEBT C-D13` lines. The last part counts the outline keys ruled
`MODEL-INPUT` under the once-per-key exception, a gap of members or a
carrier gap (`cleanroom-sl/references/barrier.md`); `--state` prints the
same keys as `model-input-keys: <n> <key> …` in every format, and in depth
format 2 one line `differs: differs P<n> <key> [<12 hex>]` per `differs`
row of the model of record, read from its `relies` line: the `Decision`
cell of its `H9.<n>` row. The caps of these parts are in `decisions.md`
(*Caps*, `R-DEPTH`).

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
is about, or, for a carrier gap (the widening the user decided on
2026-12-21), the callee keys whose model contract is too thin, and nothing
else: a document of step 3 whose proof needs more of a callee than the
callee's model contract says carries it, naming that callee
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
barrier requires for the architecture is on record, and while the intent is
approved by a simulated AO only (`human:agent-simulated`, or `H2` `DECIDED`
by `agent-simulated`: the text says so),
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
  that names a person; only a human writes it, but for three rows that an
  agent outside the campaign may write, each with `By` `agent-simulated`:
  `H2` (the simulated AO), `H6` (the bench AO's `push`) and an `H9.<n>` (the
  bench: `decisions.md`, *Agent-simulated `H9.<n>` rows*). On every other
  row C-C17 fails that word. The `Decision` cell of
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
- `H10.<n>` rows, the proposals of step 3 (`design/step3-decisions.md`
  §3.1, §3.3). The `Decision` cell reads
  `step-3 <trust|configuration> <object> [<12 hex>]` (the object of the
  grammar `[A-Za-z0-9][A-Za-z0-9_.-]*`), pasted from the `proposal H10.<n>:`
  line of `bin/cc-lint.sh --state`; the digest is that of the `Statement` of
  the sheet `PREFIX-acsl/decisions/H10.<n>.md` (the overlay is
  `overlay_dir` of `toe.json`, else `PREFIX-acsl`; with none the row fails,
  its sheet does not exist). `Status` is `PENDING` or `DECIDED`, never
  `ASSUMED`; a `DECIDED` row has a person in `By`, a date, and an outcome
  that starts with `accepted` or `rejected` (class `configuration`:
  `accepted`, `rejected property-stands` or `rejected intent-corrected`,
  then free text that does not continue the last word; `accepted` is
  refused in depth format 2, `configuration-requirements.md` Q7). A
  `PENDING` row's digest is that of its sheet; a `DECIDED` row with another
  one, or without its sheet, is stale (a WARN; it accepts nothing, and
  `SOFT-RESIDUAL.md` §C names it). At most one row per object is not
  `DECIDED` `rejected`; no row has the digest of another row that is
  `DECIDED` `rejected`; a proposal not yet decided, whatever its number, of
  the same class whose normalised
  `Statement` contains, or is contained in, that of a rejected row, or has
  its `acsl` block, fails unless the rejected row's outcome holds the word
  `narrower` after its fixed words (between two decided rows, only a rejected
  row of a lower number counts); a proposal not yet decided of the same class
  whose
  `Blocks` shares a row with a rejected row's names it on a line
  `Resembles: H10.<m>` of `Why step 3 cannot close it`. An `L#` row that
  rules on a gap whose document names an `H10.<n>` that is not `DECIDED`
  fails: no ruling while the proposal is pending.

  **The sheet.** Its first line is
  `# H10.<n> — step-3 <class> <object>[ — <one line>]` (the em dash; the
  number, class and object those of the row); then the seven sections
  `## Statement`, `## Blocks`, `## Why step 3 cannot close it`,
  `## Evidence`, `## Choices`, `## What would remove the need`,
  `## Recommendation (advisory)`, each once, in this order, each with a
  line that is not blank (a `## ` line inside a fenced block starts no
  section); no HTML comment or tag (`<` followed by a letter, `/`, `!` or
  `?`: write `<` followed by a space in ACSL). The `Statement` is its lines
  taken raw, fence marker lines kept; normalised, every run of white space
  is one space and the ends are stripped (case, `_` and `*` kept); the
  digest is the first 12 hex digits of the sha256 of that text. `Blocks`
  holds catalogue ids `T<n>`, one per line: while the row is `PENDING`,
  exactly what `bin/cc-lint.sh --proposals` computes (the `SA#` ids of the
  verdict rows that are not `VERIFIED` and whose `notes` end with
  `waits: … H10.<n> …`); once `DECIDED`, frozen, each a row of the
  catalogue. Each line of `Evidence` is a relative path, with no `..`, of a
  regular file of the project. Nothing of the sheet is copied into
  `DECISIONS.md`; the actors of stage 2 read neither the sheets nor
  `probes/`.

## `environment-requirements.tsv` and the ST

(`design/configuration-requirements.md` §3.4.) The ST author does not read
`PREFIX-acsl/`. The coordinator writes `PREFIX-cc7/environment-requirements.tsv`,
tab-separated, header `id	set_by	statement	origin`, one line per row of
`tcb.tsv` of kind `configuration` that a `PROVEN` or `CONFORMS` catalogue
row names in its `tcb` cell: `id` is `I<k>` for a row `I<k> (A<n>): …` of
depth format 2 and the row's id otherwise; `set_by` the operator's name of
its object, from the register `PREFIX-acsl/configuration.tsv` (the row
whose `evaluated` cell names it); `statement` the row's `statement` cell
(for a row of format 1 and legacy, the sheet's `Statement`, which C-V12
makes equal to it); `origin` `A<n>` or `evaluation`. Nothing else of a
sheet is copied. **The pinned heading**: `evidence/ASE/ST.md` has a
heading that holds, case-folded, `objectives for the operational
environment` (`## Security objectives for the operational environment`);
the section under it, to the next heading of the same or a higher level,
holds the `id` of each line of the file and its `set_by` name (the C
identifier is neither required nor accepted in its place). For a row of
origin `evaluation` the ST says that the requirement comes from the
evaluation and not from the developer's documentation. The guidance
(AGD_OPE) must state it too; when the developer's documentation does not,
that is a gap of the guidance class, which accepting the proposal does not
close. The ETR lists the configuration rows with the idealizations: the
values the evaluation covers, per object.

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
| C-C17 | `DECISIONS.md`, read as a reader sees it (no row from an HTML comment or a fenced block); each `H#` id on one row; the one form of the file (above: one table from `|` to `|` with its header and delimiter row, no `|` outside it, no escaped pipe, no HTML tag, no comment left open); one line only that reads as a row `H6`, and a row `H6` with as many cells as the header; the `H10.<n>` rows (*`DECISIONS.md`*) |
| C-C18 | `traceability-matrix.tsv` (phase E) |
| C-C19 | `cb-monitor-review.md` (phase E) |
| C-C24 | `environment-requirements.tsv` is what the ledgers give, line for line (a missing file when a line is due, a missing line, another `statement` or an extra line fail); the section of `evidence/ASE/ST.md` under the pinned heading holds the `id` and the `set_by` name of each line (phase E; *`environment-requirements.tsv` and the ST*) |

A format is changed here and in `bin/cc-lint.sh` together, and the canaries
of `skeleton/CANARIES.md` are updated with it.
