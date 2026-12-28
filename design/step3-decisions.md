# Step-3 proposals: a row, a sheet and an answer path for what only a person may take

**Status: specification, written 2026-12-26, revised after review round 3.
Implemented by this branch.** The maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source,
called **src**, and how facts were checked),
`templates/common/skills/cc7-sl/references/decisions.md`,
`templates/common/skills/cc7-sl/references/report-format.md`
(*`DECISIONS.md`*),
`templates/c/skills/time-loop/references/cc-cycle.md` (*Standing rules*,
residue classes) and
`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`
(`tcb.tsv`).


## Summary

- Step 3 of `--driver cc` sometimes needs something the loop must not take:
  a new kind of trusted statement, or a requirement on the configuration.
  Today no row of `DECISIONS.md` holds such a request. A campaign wrote
  eight of them in a file of its own and asked for the answer in the
  conversation (src, introduction).
- This specification adds one row family, `H10.<n>`, "a proposal of step 3",
  with one **sheet** per row in a fixed form under the overlay, a command
  that prints the pending proposals with what each blocks, computed from the
  ledgers, and the rule that the answer is a `DECIDED` row a person writes.
- It adds five kinds to `tcb.tsv` (`compiler`, `allocator`, `toolchain`,
  `binding`, `configuration`). A row of one of these kinds exists only under an
  accepted `H10.<n>` (one exception: a configuration requirement the
  architecture states, §3.2), and each kind is required by a rule that finds its
  construct in the overlay.
- `--delta` sees a rewritten row of `tcb.tsv` and any change of a decided
  row, not only new ids.
- It says where a diagnostic run that uses a proposed clause lives, so that
  a probe is never counted as a result.


## 1. The problem

### 1.1 What the campaign did

src lists eight decisions "separate from the formal rows of `DECISIONS.md`".
For each it gives where it bites, the problem, the choices and a
recommendation. It says the loop keeps the goals open and "will not choose".
It asks the person to reply with numbers and letters, and says the agent
will record the reply in the loop's state file, in a `DECISIONS.md` row
"where one fits", and in the note itself.

The content of each section is good. Three things about the form are not.

1. The decisions are outside the one file the linter and the push guard
   read. Nothing checks them, nothing makes them stale, and the evaluation
   cannot see them.
2. The answer is typed in a conversation and copied by an agent. For every
   other decision the driver says the opposite: "The loop never writes
   `DECIDED`" (`decisions.md`), and rule C-C17 refuses a `By` cell that is a
   word an agent signs with (`report-format.md`).
3. What each decision blocks is counted by hand in the note, in figures of
   the form "n goals of one function" or "k of m rows".

### 1.2 What auto-wp has today

- `DECISIONS.md` holds `H1`, `H2`, `H3.<n>`, `H4` to `H8`, `H9.<n>`, `L#`
  and `O#` rows (`report-format.md`, `decisions.md`). `O#` rows are "items
  prepared for the human and not performed"; they are used for outward acts.
  `L#` rows are decisions the loop took by the rigor rule.
- The rigor rule ends with: "A new trust-adding axiom is never taken by the
  loop" (`cc-cycle.md`, *Standing rules*). It does not say where the
  proposal goes.
- `tcb.tsv` has five columns and five kinds: `idealization`, `stub`,
  `frame`, `concurrency`, `other` (`overlay-ledgers.md`; `bin/cc-lint.sh`,
  the vocabulary test of C-V1; `tcb-check.py`, `KINDS`, test T0). A row has
  no acceptance state.
- `bin/cc-lint.sh --delta PREFIX` prints `new-trust <id>` for a row of
  `tcb.tsv` whose id `HEAD` does not have, and calls it `named` when any
  table line of `DECISIONS.md` or any open gap document holds the id
  (`print_delta` in `templates/common/tools/bin/cc-lint.sh`). An `L#` row
  signed `rigor-rule` is enough. So the linter accepts today what the rigor
  rule forbids. A row whose id is kept and whose kind or statement is
  rewritten prints nothing (for `IDEALIZATIONS.md`, by contrast, a
  rewritten home line is already `new-trust`).
- An idealization of the model has the right shape already: one `H3.<n>`
  row per home line, bound by a digest (`sha256` of the line, first 12 hex
  digits, printed by `--state` as `idealization I<n>:`), with a cap while
  it is not accepted. Trust that step 3 adds at the level of the C has
  nothing like it.
- No rule today stops the loop from rewriting a `DECIDED` row: its digest,
  its outcome, or the object the digest binds, all at once. This holds for
  `H3.<n>` and `H9.<n>` as well (§3.9 closes it for every `H#` row).


## 2. Terms

- **Proposal.** A request by step 3 for something of §3.1. It has an id
  `H10.<n>`, a row in `DECISIONS.md` and a sheet.
- **Sheet.** The file `PREFIX-acsl/decisions/H10.<n>.md` (§3.3).
- **Person-only kind.** A kind of `tcb.tsv` whose rows need an accepted
  proposal (§3.2).
- **Current.** An `H10.<n>` row is *current* when it is `DECIDED`, its
  outcome starts with `accepted`, and it is not stale (§3.1).
- **Probe.** A WP run made to show what a proposal would close (§3.5).


## 3. The change

### 3.1 The row family `H10.<n>`

One row per proposal. `<n>` is given at creation and never reused, as for
`H9.<n>`. The loop creates the row `PENDING`.

| Cell | Content |
|---|---|
| `ID` | `H10.<n>` |
| `Decision` | `step-3 <class> <object> [<12 hex digits>]`, pasted from the `proposal H10.<n>:` line of `--state` (§3.4). `<class>` is `trust` or `configuration`. `<object>` is the id the proposal would add to `tcb.tsv`; its grammar is `[A-Za-z0-9][A-Za-z0-9_.-]*` (no space, no `[`, `]` or `\|`). The digest is that of the sheet's `Statement` (§3.3) |
| `Outcome` | of a `DECIDED` row: starts with the word `accepted` or `rejected`; free text may follow |
| `Status` | `PENDING` or `DECIDED`. **Never `ASSUMED`**: the loop applies no default that takes the proposal |
| `By`, `Date` | as for every `H#` row: a person, never a word an agent signs with |

**The default while not decided is the side of rigor: nothing is taken.**
The row of `tcb.tsv` is not written, the clause is not in the overlay, the
option is not in `verify.sh`. The goals stay open: the verdict rows are
`RESIDUE(B)` with `waits: H10.<n>` in their `notes` cell (§3.4), and the
catalogue rows stay `OPEN`. Class B of `cc-cycle.md` is "rows that wait for
an `H#` or `O#` item": the loop spends no budget on them and works on other
rows. It does not wait.

**A `rejected` proposal stays a row.** A new proposal whose `Statement` has
the digest of a rejected one is refused by the linter (C-C17). This is a
guard against accident only: a statement changed by one character passes
it. A proposal that resembles a rejected one says so in its sheet (§3.3,
`Why step 3 cannot close it`), and whether it is the same request in other
words is for the person to judge.

**A narrower form of a rejected request is the same request.** The same
statement for one goal, one call site or one function only is not caught
by the digest. The loop does not make it. Two tests of C-C17 tell it
from a new request:

- **The statement.** A new proposal whose normalised `Statement` contains,
  or is contained in, the normalised `Statement` of a `rejected` row of
  the same class, or whose `acsl` block (§3.2, C-V12 (f)) is that row's,
  fails. It passes only when the rejected row's outcome holds the word
  `narrower`, as a whole word anywhere after the outcome's fixed words
  (`rejected narrower`, `rejected property-stands; narrower`): a person
  asked for the narrower form.
- **The rows.** A new proposal of the same class whose computed `Blocks`
  shares a row with the frozen `Blocks` of a `rejected` row is not refused:
  another statement for the same rows is a legitimate exit (below), and so
  is an unrelated proposal for a row that needs two facts. Its sheet must
  name that rejected row on a `Resembles: H10.<m>` line (C-C17 fails it
  otherwise), and `--proposals` prints `resembles H10.<m> (rejected)` on
  its line. Whether it is the same request in other words is the person's
  to judge.

**What is not a proposal.** An exception to a resource limit (the memory
cap of `bin/heavy`, the Coq profile) is neither of the two classes: it adds no
trust and no requirement, it changes what the host may run. It is never an
`H10.<n>`. It is the person's setting of `config/heavy.conf` (proposed by that specification), and a goal
it blocks carries the `BLOCKED-BY-POLICY` tag of
`heavy-cap-and-ceiling-gate.md` (§2.1, §2.5). The fidelity of a Gate Φ
binding is not a proposal either: it is `H5`'s. Only a link WP does not
prove is trust, a row of kind `binding`.

**After `rejected`, the route is the class's.** A class may fix the words
its outcome starts with; C-C17 then refuses any other for that class. For
class `configuration` they are `accepted`, `rejected property-stands` and
`rejected intent-corrected` (`configuration-requirements.md` §3.3, which
gives the action of each).

- `trust`: the catalogue rows stay `OPEN`, their verdict rows stay
  `RESIDUE(B)` with `waits: H10.<n>`, and `--proposals` keeps a `rejected`
  line for them (§3.4), so the block stays visible. DONE is not reached
  while they are `OPEN`. The exits are the existing ones for a true goal
  the tool cannot prove: `TOOL-LIMIT` with a filed bug and its reproducer,
  or a ceiling that passed `no_ceiling_gate.py` (`overlay-ledgers.md`,
  catalogue statuses); the tool change the sheet names under `What would
  remove the need`; or a new proposal with another statement.
- `configuration`: the action of the outcome word in
  `configuration-requirements.md` §3.3 (a gap document ruled
  `CODE-DIFFERS` towards a `VIOLATION`, or a gap document to
  `cleanroom-sl` for a corrected intent). The generic `trust` route above
  does not apply.

**Staleness.** A `DECIDED` row is stale when the digest of the sheet's
`Statement` differs from the one in the `Decision` cell, or the sheet is
missing. A stale `accepted` row accepts nothing. The loop never edits the
`Statement` of a sheet whose row is `DECIDED`; staleness is therefore an
edit someone must account for, and `--delta` shows it (§3.9).

**Two classes, one family.** They differ in what acceptance allows:

| Class | Acceptance allows | Kinds | Specified in |
|---|---|---|---|
| `trust` | one row of a person-only kind in `tcb.tsv`, with exactly the statement of the sheet | `compiler`, `allocator`, `toolchain`, `binding` | this file; `wp-allocation-freshness.md`, `compiler-level-trust.md`, `build-dialect.md`, `gate-phi-object-bindings.md` |
| `configuration` | one row of kind `configuration` in `tcb.tsv`, and the matching objective for the environment in the Security Target | `configuration` | `configuration-requirements.md` |

A class `method` (the use of a named overlay method in a campaign) is not
part of version 1. Nothing would check that a method is in use, and a
method's name binds nothing about what it does. It is question Q7.

**An accepted row with no `tcb.tsv` row is allowed.** When the trust is
later removed (a tool change makes the statement a theorem, as
`wp-allocation-freshness.md` foresees), the `tcb.tsv` row leaves and the
`H10.<n>` row stays as history. `--proposals` prints nothing for it.

### 3.2 Five kinds of `tcb.tsv`, and which kinds are person-only

The header of `tcb.tsv` does not change. The `kind` vocabulary grows:

| Kind | A row of this kind says | Person-only | `reducibility` |
|---|---|---|---|
| `idealization`, `stub`, `frame`, `concurrency`, `other` | as today | no (unchanged) | as today |
| `compiler` | what the compiler does for a construct Frama-C gives no meaning: an `asm` statement, a builtin the sources declare, the behaviour of a dialect flag that has no Frama-C mapping (class `defines-unmapped`, `build-dialect.md` §3.10) and that the campaign relies on | yes | `HARD` or `IRREDUCIBLE` |
| `allocator` | a named function returns null or a new block, another than every block live when the call is made (the fixed form of `wp-allocation-freshness.md` §3.2) | yes; **reserved in version 1** until the reproducer of `wp-allocation-freshness.md` (its SDK test 18) is in the SDK | `HARD` |
| `toolchain` | a fact that a banked WP run takes from a file or an option of the overlay (a Why3 theory, a WP driver, a Coq script, a prover option) and that no machine-checked proof backs. Its row names that file or option in `where_used`. A campaign cannot change the SDK's theories, so the SDK's own files are never the object; a fact over the integers about `land`, `lor`, `lxor`, `lnot`, `lsl` or `lsr` is never a proposal and enters only by the admission rule of `wp-cbits-mask-partition.md` §2 | yes; **reserved in version 1**: no row is accepted (Q8) | `HARD` |
| `binding` | "the ghost `<ghost>` equals `<lifted>` of `<unit>` at the entry and the exit of every function of the scope, and no function writes the object except `<function>` and the functions that receive its address": the link of a Gate Φ binding that WP does not prove | yes | `HARD` |
| `configuration` | a runtime value the operator must keep | yes | `IRREDUCIBLE` |

A flag that an option maps exactly adds no trust and needs no row
(`build-dialect.md` §3.5 and §3.6). Only reliance on a `defines-unmapped`
flag gives a `compiler` row, used by an `//@ admit` that cites it, with the
statement form of `build-dialect.md` §3.10. Never a row: a
`machine-unmapped` flag (the unit is carved out), an exact mapping, the
`INT_MIN / -1` guard (always a goal), an `approx` target or standard (a
stated limit of the scope), an `unknown` flag (a table row or a
carve-out). A `compiler` statement says what the
compiler does, never a property of the code under evaluation: a fact a
WP goal can state (an `assert` before the construct) is a goal to prove,
not trust to accept.

A new person-only kind is added only by amending this table, with the rule
that requires it.

A person-only row is never `LOOP-DISCHARGEABLE`: the loop cannot remove
what it may not add. It is `IRREDUCIBLE` exactly when the sheet's `What
would remove the need` starts with `nothing:` (a property of the
environment); otherwise `HARD`, and that section names the tool change or
the proof. Rows of class B (`HARD`, `IRREDUCIBLE`) are not budget
(`cc-cycle.md`, residue classes), and *Trusted-base minimisation* still
lists them.

**`other` stays loop-writable.** It is the catch-all, and existing
campaigns use it. What stops a person-only statement from being written
under `other` or `stub` is not the kind cell, which the loop writes, but
two things below: the rule of each kind that finds its construct, and test
(c) of C-V12.

**Each person-only kind has a rule that requires it.** A kind the loop
chooses itself would be only a label. For each person-only kind, a rule of
the linter finds the construct in the overlay or in Frama-C's output and
fails unless it cites a row of that kind:

| Kind | Construct | Rule |
|---|---|---|
| `compiler` | an `asm` statement | C-V14 (`compiler-level-trust.md`) |
| `compiler` | a builtin or a call Frama-C gives no semantics | C-V15 (`compiler-level-trust.md`) |
| `compiler` | a trusted statement that names a flag of the dialect table of a class other than `neutral` or `preprocess` | C-V16 (h) (`build-dialect.md`) |
| `allocator` | a freshness clause for the result of a call: an allocation trusted other than through an allocator row | C-V13, parts 3 to 5 (`wp-allocation-freshness.md`) |
| `configuration` | a restriction on a runtime configuration object | C-V19 (`configuration-requirements.md`) |
| `binding` | a catalogue row that relies on a binding whose `link` is not `proved` | C-V20, rule 4 (`gate-phi-object-bindings.md`) |
| `toolchain` | a theory, driver or prover option a banked WP run loads and the SDK of `tool_identity` does not ship | none: the kind is reserved in version 1 (Q8) |

Until a kind's rule ships, a statement of that kind can be written under a
loop-writable kind without a failure other than test (c) of C-V12, which
only catches a statement already proposed. The implementation order of §4
says so.

**Rule C-V12 (`bin/cc-lint.sh --overlay`, FAIL).** Six tests.

(a) A row of `tcb.tsv` of a person-only kind needs a current row `H10.<n>`
of `DECISIONS.md` whose `<object>` is the row's id, whose class is
`configuration` for kind `configuration` and `trust` for the four others,
and whose sheet's `Statement` equals the row's `statement` cell after the
white-space normalisation of §3.3. Its id matches the grammar of
`<object>`, and its `reducibility` follows the table above. In version 1 a
row of kind `toolchain` fails whatever its `H10.<n>` says: the kind is
reserved (Q8, decided). A row of kind `allocator` fails in the same way
until the reproducer of `wp-allocation-freshness.md` (its SDK test 18,
with its four answers pinned) is in the SDK; the change that adds that
test opens the kind and states the result in the sheet's `Choices`.
C-V13 ships with the first change: its refusals add no trust.

  **The one exception** is case (a) of `configuration-requirements.md`
  §3.3, in depth format 2: a `configuration` row whose `statement` cell
  has the form `I<k> (A<n>): …` needs no proposal when the checks of that
  section hold (`I<k>` an assumption of source `A<n>` with its `ok` line,
  `A<n>` a line of the architecture of record, the citing catalogue rows
  in the `rests` list of `I<k>`): a person approved the `A<n>` line with
  the architecture. **In depth format 2 an `H10.<n>` row alone never
  accepts a `configuration` row**: there test (a) is met by the exception
  only. What `accepted` of class `configuration` means in depth format 2
  is decided by Q7 of `configuration-requirements.md` (answer (ii):
  `accepted` is refused there, no person-supplied `A<n>` line, and a
  requirement enters only from a source, by `rejected intent-corrected`);
  no `H10.<n>` row satisfies this rule in format 2. In depth format 1 and legacy a
  `configuration` row needs a current `H10.<n>`. The checks of the
  exception read the typed file and the architecture of record: without
  `--model`, a row of the `I<k> (A<n>):` form fails (`needs --model`),
  never passes on the form of its cell. No other exception exists; one is
  added only by amending this rule here.

(b) A row whose id is the `<object>` of any `H10.<n>` row, in any state, is
of a person-only kind of that row's class.

(c) A row of a loop-writable kind whose `statement`, normalised, equals the
normalised `Statement` of any sheet under `decisions/`, in any state, fails.

(d) A `// tcb: <id>` citation under the overlay's `src/`, `patches/` or
`insertions/` (`preprocessed-overlay.md`) whose `<id>` is the `<object>` of an `H10.<n>` row that is not current
fails. `probes/` is not read.

(e) A verdict row whose `notes` cell holds `waits:` names only `H10.<n>`
rows that exist; its verdict is `RESIDUE(B)`; the catalogue rows of its
`SA#` cell are `OPEN`. A `waits:` naming a current row is a WARN (the next
cycle re-runs the unit).

(f) **The cited text is the accepted text.** When the sheet's `Statement`
holds a fenced block whose info string is `acsl`, that block is the
contract or clause to be trusted, and the prose around it is not. Every
annotation block that cites the row by `// tcb: <id>` equals the `acsl`
block after the citation comments are removed and white space is
normalised as in §3.3. The unit is one annotation block as C-V10 delimits
it (`overlay-ledgers.md`, *Callees*): a `/*@ … */` comment, or a run of
consecutive `//@` lines, in a file under `src/`, in the added lines of a
patch under `patches/`, or in an insertion block (the text
`preprocessed-overlay.md` writes to `<log>.ins.c` beside a recipe log), so
that an inserted `asm` contract is compared too; a patch that adds several blocks is read block by
block, and only the citing ones are compared. The whole citing block is
compared: a clause that is proved, not trusted, goes in another block.
The test runs on every citing block, not on the first. A `Statement` without an `acsl` block (an allocator statement in
prose, a configuration requirement) is compared by test (a) only; a
specification that gives its kind a contract form says that the block is
required (`compiler-level-trust.md` does for `asm` and builtins).

**Where C-V12 finds the decisions.** It reads
`PREFIX-cc7/DECISIONS.md` for an overlay named `PREFIX-acsl`, and the
architecture of record of that campaign for the exception, as C-V8 to C-V11
find their campaign. The sheets are under the overlay itself. When the
overlay is not named `PREFIX-acsl`, or `PREFIX-cc7/` or `DECISIONS.md` is
absent, every row of a person-only kind fails (`no decision file accepts
it`), the exception included: C-V12 never skips.

**`tcb-check.py` (T0) only widens `KINDS`.** Acceptance is checked by
`bin/cc-lint.sh` alone, which reads `DECISIONS.md`; the per-TOE script
reads the overlay only.

**`--delta`.** §3.9.

**What stays with the loop.** A `stub` row that transcribes an `[assumed]`
field of the model, a `frame` row of an `assumed` line and the rows the
depth format asks for are not proposals. They are trust the model or the
frame rule already names. Whether a `stub` row for a callee outside the
scope should also become person-only is question Q1.

### 3.3 The sheet

`PREFIX-acsl/decisions/H10.<n>.md`, written by the coordinator of step 3
from what a disjoint actor reported. It is under the overlay because it
holds overlay content: the exact ACSL, probe logs, possibly a finding about
the code (§3.8).

```
# H10.<n> — step-3 <class> <object> — <one line>

## Statement
<the exact text to be trusted, or the exact requirement; nothing else>

## Blocks
<catalogue ids, one per line: T<n>. Pasted from `--proposals`.>

## Why step 3 cannot close it
<the obstacle, named as the ceiling gate asks: the term or the missing
hypothesis, not "timeout". A proposal that resembles a rejected one names
it here: `Resembles: H10.<m>`.>

## Evidence
<paths, one per line, each to a file of the project: the reproducer, the
probe log with the statement, the probe log of the twin, the smoke run>

## Choices
<one paragraph per choice. Each says: what enters `tcb.tsv` or the Security
Target; what closes; what stays open; whether it can be undone later.>

## What would remove the need
<the tool change or the proof that would make the statement a theorem, or
"nothing: a property of the environment">

## Recommendation (advisory)
<the coordinator's, with its reason. It decides nothing.>
```

**The form (C-C17 reads it).**

- The first line matches
  `^# H10\.([1-9][0-9]*) \u2014 step-3 (trust|configuration) ([A-Za-z0-9][A-Za-z0-9_.-]*)( \u2014 .+)?$`
  (`\u2014` is the em dash, as in a home line of `IDEALIZATIONS.md`). Its
  number is the file's, and its class and object are those of the row's
  `Decision` cell.
- The seven `## ` headings follow, each once, in this order, spelled as
  above. Each section holds at least one line that is not blank.
- The sheet holds no HTML comment and no HTML tag (as `decisions_form`
  refuses them in `DECISIONS.md`: a reader cannot tell what they hide).
- A line that starts with `## ` inside a fenced block (` ``` ` or `~~~`,
  read as `decisions_form` reads fences) does not start a section.
- Every path of `Evidence` is a relative path with no `..` that names a
  regular file of the project (the test C-V4 applies to `evidence`).

**The `Statement` text and its digest.** The text is the lines after
`## Statement` up to the line before the next heading of the form above,
taken raw: `#`, back-quotes and every other character are kept. The marker
lines of a fenced block are kept too, with the lines inside: after
normalisation they are the words `` ```c ``, `` ```acsl `` and `` ``` ``,
which say which words of the statement are the trusted contract and which
the statement it is attached to (`compiler-level-trust.md` §3.2; rules C-V14
and C-V15 read them in the `statement` cell). A sheet that moves a fence, or
writes `c` for `acsl`, has another digest. The
**normalised** text replaces every run of white space (space, tab, line
end) by one space and strips both ends; nothing else changes (unlike
`norm_statement`, no `_` or `*` is removed and the case is kept, because
both matter in ACSL). The **digest** is the first 12 hex digits of the
`sha256` of the normalised text in UTF-8. C-V12 compares the normalised
text with the normalised `statement` cell, which is one line of a TSV file.

**`Blocks`.** While the row is `PENDING`, `Blocks` equals the set §3.4
computes (the linter recomputes it; a difference is a FAIL, so the list is
never hand-written). From the moment the row is `DECIDED`, whatever the
outcome, `Blocks` is frozen, and it stays frozen when the row goes stale:
it is the record of what the person was told the decision would close.
C-C17 then checks only that each id is a row of the catalogue. After
`accepted` those rows become `PROVEN` or `CONFORMS` (a contract row) with
the recipe log as evidence;
after `rejected` they stay `OPEN`. `--delta` reports a change of the
frozen list (§3.9).

**C-C17 for `H10.<n>` rows**, in addition to the form above. C-C17 is a
rule of the evaluation-directory lint; it finds the overlay as `print_delta`
does: `overlay_dir` of `toe.json`, else `PREFIX-acsl`. With no overlay, an
`H10.<n>` row fails (its sheet does not exist).

- the `Decision` cell matches
  `^step-3 (trust|configuration) ([A-Za-z0-9][A-Za-z0-9_.-]*) \[([0-9a-f]{12})\]$`
  and the sheet exists;
- `Status` is `PENDING` or `DECIDED` (`ASSUMED` fails); a `DECIDED` row has
  a `By` that is no word of `NOT_A_PERSON`, a date, and an outcome whose
  first word is `accepted` or `rejected`;
- a `PENDING` row's digest is the current digest of its sheet, so the
  person decides on the text the cell binds (a `DECIDED` row with another
  digest is stale: a WARN, as for the other rows);
- at most one row per `<object>` is not `DECIDED` `rejected`;
- no row has the digest of another row that is `DECIDED` `rejected`;
- the loop never edits the `Decision` cell, nor any other cell, of a
  `DECIDED` row. The linter cannot see who edited a file; `--delta` sees
  that a decided row changed (§3.9).

The rows not `DECIDED`, or stale, are listed in `SOFT-RESIDUAL.md` §C by the
existing test (every `H#` row; `report-format.md`).

**One proposal, one statement.** A sheet that offers "a clause per call
site" is as many proposals as there are clauses, unless a specification
gives the statement a general form (as `wp-allocation-freshness.md` does
for allocators).

### 3.4 `bin/cc-lint.sh --proposals PREFIX`, and `--state`

**What a proposal blocks** is computed from `verdicts.tsv`, not from the
catalogue's `evidence` cell (which stays as it is: `-` or a gap document for
an `OPEN` row). A verdict row that waits for proposals ends its `notes`
cell with `waits: H10.<n>[ H10.<m>…]`. A row may wait for several
proposals; a blocker that is a gap document stays in the free text.

- The **blocked catalogue rows** of `H10.<n>`: the ids of the `SA#` cells
  of the verdict rows that are not `VERIFIED` and whose `waits:` names
  `H10.<n>`.
- The **open goals**: over those verdict rows, one count per distinct
  (`unit`, `function`) pair, taken from the row with the largest total when
  two rows name the same pair. A `goals` cell `<valid>/<total>` counts
  `total - valid`; an empty cell (WP did not run) counts nothing and is
  reported apart.
- The **functions**: the number of distinct pairs.

**Output.** One line per `H10.<n>` row that is `PENDING` or stale (a stale
row with its frozen `Blocks` and the word `stale`), most
blocking first (more catalogue rows, then more open goals, then the lower
`<n>`):

```
H10.<n> <class> <object> blocks <k> catalogue rows (<ids>) and <g> open goals of <f> functions[, <e> without a count][; shared with H10.<m> …]; sheet <path>
```

The `shared with` part names the other proposals a blocked row also waits
for: accepting this one alone does not close those rows. Then one line per
`DECIDED` `rejected` row whose `Blocks` still holds an `OPEN` row:

```
H10.<n> rejected: <ids> stay OPEN (<class> route, §3.1)
```

The last line is `proposals: <p> pending, <s> stale, <r> rejected`.

`bin/cc-lint.sh --proposals PREFIX --statement H10.<n>` prints the raw
`Statement` text (fence marker lines kept) of a current row and exits 0; for
any other row it prints nothing and exits 1. It is the one part of a sheet
that may leave the overlay (§3.8).

**`--state`** prints, per sheet under `<overlay>/decisions/`, the line the
`Decision` cell is pasted from, and the last line of `--proposals`:

```
proposal H10.<n>: step-3 <class> <object> [<12 hex>]
proposals: <p> pending, <s> stale, <r> rejected
```

These lines come after the `differs:` lines, and only when the overlay has
a sheet or `DECISIONS.md` has an `H10.<n>` row. A campaign with neither
prints exactly what it prints today (test 9; `tests/test_depth.py` and
`tests/test_templates.py` read `--state`).

This output is what the person reads first. The campaign's hand-written
summary table is replaced by it.

### 3.5 Probes

A probe is a WP run with the proposed statement added, made before any
decision, to show that the statement is the only missing fact.

- A probe lives in `PREFIX-acsl/probes/H10.<n>/`: **copies of the overlay
  files of the unit** (not of the pristine C) with the statement and its
  `// tcb: <object>` citation added; for each copy, `<file>.diff`, its
  difference with the overlay file, which holds the statement and the
  citation only; and the logs. Its logs are the sheet's evidence.
- A probe has a twin: the same copies, provers, timeout and options, with
  the goal replaced by a false goal that names the symbols of the
  statement at a concrete point (`framac-consistency-probe.sh` explains
  why a bare `\false` misses a quantified inconsistency). The twin must
  stay unproved, and the probe run also uses `-wp-smoke-tests` (a WP 34.0
  option, `plugins/wp/src/wp_parameters.ml`). The twin is **necessary, not
  sufficient**: an unproved twin shows that no contradiction was found
  within the time limit, not that the statement is consistent. A probe
  without its twin is not evidence.
- Probes run WP, so they run under `bin/heavy`, as every heavy job does
  (`templates/common/tools/bin/heavy`).
- A probe changes no ledger. `verdicts.tsv` and `catalogue.tsv` are those
  of the overlay without the statement.
- `bin/cc-baseline-verify.sh` reads `<overlay>/patches/` and
  `tcb-check.py` walks `<overlay>/src/`, each also `insertions/` once
  `preprocessed-overlay.md` is in; neither reads `probes/` nor
  `decisions/`; C-V10, C-V11, test (d) of C-V12 (which reads `src/`,
  `patches/` and `insertions/`), and every rule that
  reads the overlay's annotations (C-V19 and the register checks of
  `configuration-requirements.md` included) do not either. Test
  7 holds that.

### 3.6 The answer path

- **A person edits the row**, as for every `H#` row: `Status` `DECIDED`, an
  `Outcome` that starts with `accepted` or `rejected`, a name and a date,
  and commits the edit. The next cycle acts on it: on `accepted` of class
  `trust`, or of class `configuration` in depth format 1 or legacy, it
  writes the row of `tcb.tsv` (the normalised `Statement` as its
  `statement` cell), re-runs the units of `Blocks`, and banks what is then
  proved. In depth format 2 an `accepted` of class `configuration` writes
  no row, and the outcome does not exist there: C-C17 refuses it
  (`configuration-requirements.md` Q7, decided, answer (ii)). On `rejected` it follows
  the route of the class (§3.1).
- **A reply in the conversation is not a decision.** When the person types a
  choice to the agent, the agent answers with the row to edit (or the
  command of Q2) and changes nothing. This is the rule the driver already
  has for `H2` and for a `human:` row; `design/intent-approval-gate.md` says
  what a file can and cannot prove about who wrote it, and this
  specification adds nothing to that.
- **The agent never writes the person's name.** C-C17 already refuses its
  own words in `By`. It cannot refuse a real name typed by an agent; the
  provenance question is the one of `intent-approval-gate.md`, with the same
  limits.

### 3.7 What an accepted proposal does to the evaluation

- The catalogue rows proved under an accepted `trust` or `configuration`
  row name its id in their `tcb` cell, as for every trusted row (rule C-V3).
  The catalogue then reads "proved under `<id>`".
- No new cap in the first version. A pending proposal already keeps its
  rows `OPEN`, and `OPEN` rows are absent evidence in the roll-up. Whether
  an accepted `compiler` or `allocator` row should cap a component, as
  `H3.<n>` caps ADV_SPM.1 until accepted, is question Q3.
- The ETR lists the accepted person-only rows of `tcb.tsv` with their
  statements, next to the idealizations. Where exactly is question Q4.

### 3.8 Who reads a sheet

"The stages do not blend" (`cc-cycle.md`): the actors of stage 2 stay
barriered from the overlay, and the ST author's barred inputs are
`PREFIX-acsl/`, `DIR/` and the submission (`cc7-sl/SKILL.md`). The sheets
are under `PREFIX-acsl/` and follow the overlay's rule:

- the coordinator of step 3, the actors of step 3, the fidelity auditor and
  the person read them;
- no actor of stage 2 reads them, nor `probes/`;
- `DECISIONS.md`, under `PREFIX-cc7/`, holds the row only: the class, the
  object id and the digest. Nothing of the sheet is copied into it.

**What of an accepted `configuration` proposal reaches the ST author:** the
`Statement` only, as `--proposals --statement` prints it for a current row.
Never `Evidence`, `Why step 3 cannot close it`, `Choices` or
`Recommendation`. The coordinator copies it into the `statement` cell of
`PREFIX-cc7/environment-requirements.tsv`, the one file the ST author
reads for it, and C-C24 recomputes that file from `--proposals
--statement` (`configuration-requirements.md` §3.4). A `trust` proposal sends nothing to
stage 2.

### 3.9 What `--delta` sees

Three changes to `print_delta`. A commit by a person resets `HEAD`, so
`--delta` sees what changed in the working tree since the last commit,
which is the work of the cycle.

1. **A rewritten row is new trust.** `new-trust <id>` is printed for a row
   of `tcb.tsv` whose id `HEAD` does not have, **or** whose `kind` or
   `statement` differs from the row of the same id at `HEAD`, as a
   rewritten home line of `IDEALIZATIONS.md` already is.
2. **Naming a person-only row.** When the row's kind is person-only now,
   or was at `HEAD`, the line is `named` only by a current `H10.<n>` row
   whose `<object>` is the id. A row that leaves a person-only kind is
   always `UNNAMED` (removing the row prints nothing: less trust needs no
   name). An `L#` row no longer names any of these. A `configuration` row
   of the `I<k> (A<n>):` form is `named` when the checks of the C-V12
   exception hold, by the same function; when they cannot be read (no
   model of record), it is `UNNAMED`. For a row of the five old kinds on
   both sides: a new id is named as today; a **rewritten** row is named
   only by a table line of `DECISIONS.md` or an open gap document that
   `HEAD` does not have, since the line written when the row was first
   added still holds the id.
3. **A decided row does not change silently.** `changed-decision <id>
   UNNAMED` is printed for every `H#` row (`H1` to `H10.<n>`) that is
   `DECIDED` at `HEAD` and that is absent now or has another cell now (cells
   compared after stripping), and for every `H10.<n>` row `DECIDED` at
   `HEAD` whose sheet's digest or `Blocks` section differs from the sheet
   at `HEAD`, or whose sheet is gone. Such a line is never named, and the exit
   is 1.

A `changed-decision` line is not work the loop can do. The loop does not
revert the edit and does not commit it: its cycle commit leaves
`DECISIONS.md` and `decisions/` out while the line stands, and it works on
other rows. The line clears when a person commits or reverts the edit. This
is also how a person re-decides a stale `H3.<n>`, `H9.<n>` or `H10.<n>`
row: they edit and commit it.

The gate text of `cc-cycle.md` (*Gates re-checked every cycle*, the
`--delta` bullet) is amended: a person-only row is named by its current
`H10.<n>` row only; a `changed-decision` line waits for a person.


## 4. Files touched

| File | Change |
|---|---|
| `templates/common/skills/cc7-sl/references/decisions.md` | the `H10.<n>` row in the table; a paragraph like the one for `H9.<n>`; *Defaults and staleness*: "(an `H9.<n>` or `H10.<n>` row stays `PENDING`)", and the staleness of `H10.<n>` |
| `templates/common/skills/cc7-sl/references/report-format.md` | `DECISIONS.md`: the `H10.<n>` form and the C-C17 additions. The layout of `PREFIX-cc7/` does not change. `decisions_form` does not change: an `H10.<n>` row is a row of the same table, and its cell grammar is C-C17's |
| `templates/c/tools/bin/cc-pre-push.sh` | nothing, since `decisions_form` does not change; if an implementation changes it, here too (the same text, `tests/test_templates.py` compares them) |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | the five kinds and their `reducibility`; C-V12; the `waits:` token of `notes`; the two directories `decisions/` and `probes/`, which hold no ledger |
| `templates/c/skills/model-acsl-monitoring/SKILL.md`, `model-acsl-sl/SKILL.md` | when to write a proposal instead of a stub, an axiom or an option; the probe and its twin |
| `templates/c/skills/time-loop/references/cc-cycle.md` | the rigor rule names the proposal; stage 3 lists pending proposals from `--proposals`, not by hand; the `--delta` gate bullet (§3.9); class B names a verdict row that waits for an `H10.<n>` |
| `templates/common/tools/bin/cc-lint.sh` | C-C17 (`H10.<n>`, the sheet), C-V12, the `kind` vocabulary of C-V1, `--proposals`, `--delta` (§3.9), `--state` |
| `templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py` | `KINDS` (T0) |
| the skeleton under `templates/common/skills/cc7-sl/references/skeleton/` | a new directory `proposals/`, a copy of the toy (no depth format of record, so the format-1 and legacy form of `configuration-requirements.md` §3.3 (b) applies): one accepted `trust` proposal whose blocked row is `PROVEN` or `CONFORMS`, and one pending `configuration` proposal, with its register row, that blocks one row. That row is `OPEN` and its verdict `RESIDUE(B)`, so the fixture's expected lint output holds `FAIL C-V5 catalogue T<n>: OPEN` (unfinished work, not an inconsistency). `toy`, `depth`, `depth2` and `rocq` are not edited, and their expected outputs do not change |
| `tests/test_templates.py`, or a new `tests/test_proposals.py` | the tests of §6 |
| `.kb/cc-corpus.md` | a law: a row of a person-only kind of `tcb.tsv` exists only under a current `H10.<n>` a person decided; the loop never edits a decided row |

**Order.** This specification is implemented first; the rules that require
each kind (§3.2) come with the specifications that define them. Until
then, test (c) of C-V12 and `--delta` are the only guards against a
person-only statement written under a loop-writable kind.


## 5. Out of scope

- Who typed a `DECIDED` row (`design/intent-approval-gate.md`). §3.9 is
  about a decided row that changes after the decision, which is another
  question.
- The content of each kind's statement. The other specifications of this
  series give it.
- `H9.<n>` rows. A `differs` row is not a proposal: it has its own rule and
  its own cap. Only §3.9 (3) applies to them.
- A user interface. The sheet is a Markdown file and the row is edited by
  hand.


## 6. Tests and acceptance criteria

Level-1 tests, on the skeleton and on temporary copies (no host variable,
`.kb/level1-tests.md`). Each can fail.

1. A `tcb.tsv` row of kind `compiler` with no `H10.<n>` row: `--overlay`
   prints `FAIL C-V12` and exits 1. With a `PENDING` row: the same. With a
   `DECIDED` `rejected` row: the same. With a `DECIDED` `accepted` row and
   the matching sheet: no C-V12 line. The accepted case on an overlay
   copied to a directory not named `PREFIX-acsl`, and on a campaign with
   no `DECISIONS.md`: `FAIL C-V12`.
2. The same accepted row after one character of the sheet's `Statement`
   changes: `FAIL C-V12`, and `--state` prints `proposals: 0 pending, 1
   stale, 0 rejected`. After a change of white space only: no C-V12 line.
3. The `statement` cell of the row differs from the sheet's `Statement`:
   `FAIL C-V12`. A `Statement` holding a fenced block with a line `## x`
   and back-quotes: the section is not cut there, and the digest is the one
   computed by hand in the test.
4. A row `H10.<n>` with `Status` `ASSUMED`: `FAIL C-C17`. With `By`
   `rigor-rule` or `coordinator`: `FAIL C-C17`. A `PENDING` row whose
   digest is not its sheet's: `FAIL C-C17`. An object holding `]` or `|`:
   `FAIL C-C17`. A sheet with an HTML comment, or a missing section:
   `FAIL C-C17`.
5. `--delta` on a commit that adds a `compiler` row named only by an `L#`
   row: `new-trust <id> UNNAMED`, exit 1. The same for a `stub` row:
   `named` (unchanged behaviour). An existing accepted `compiler` row
   re-kinded to `other` with the same id: `new-trust <id> UNNAMED`. An
   existing `stub` row whose statement is rewritten, with only its old
   `L#` row: `new-trust <id> UNNAMED`; with a new `L#` row that names it:
   `named`. A `configuration` row `I2 (A3): …` whose exception checks
   hold: `named`; the same cell with `A9`: `UNNAMED`.
6. `--proposals` on a fixture with two pending proposals, one blocking two
   catalogue rows and one blocking one, and one of the rows waiting for
   both: the order, the ids, the counts and the `shared with` part are
   those of the fixture's ledgers; a function named by two verdict rows is
   counted once; an empty `goals` cell gives `1 without a count`. Editing
   the sheet's `Blocks` to another list: `FAIL C-C17`. An accepted row
   whose blocked rows are `PROVEN` or `CONFORMS` and whose `Blocks` lists
   them: no C-C17
   line.
7. A `// tcb: <id>` comment in an overlay patch whose `<id>` is the object
   of a pending proposal: `FAIL C-V12`. The same text under `probes/`: no
   line. A copy of an overlay source under `probes/H10.<n>/`:
   `bin/cc-baseline-verify.sh` and `tcb-check.py` give the same output as
   without it.
8. A second proposal whose `Statement` has the digest of a `rejected` one:
   `FAIL C-C17`.
9. Every existing fixture and every existing campaign layout (no
   `decisions/` directory, no `H10.<n>` row, no person-only kind) gives
   the same output as before, line for line, for `--overlay`, `--state`,
   `--delta` and the evaluation-directory lint.
10. The `Statement` of an accepted `compiler` sheet written as a row of
    kind `other` under another id: `FAIL C-V12` (test (c)). The row of the
    object id written as kind `stub`: `FAIL C-V12` (test (b)).
11. A `DECIDED` `H10.<n>` row whose `Decision` cell, sheet `Statement` and
    `tcb.tsv` statement are all rewritten together in the working tree:
    no C-V12 line, and `--delta` prints `changed-decision H10.<n> UNNAMED`
    and exits 1. The same for an `H3.<n>` row whose digest is rewritten.
    After a commit of the edit: no line.
12. Depth format 2: a `configuration` row `I2 (A3): …` with the checks of
    `configuration-requirements.md` §3.3 (a) met and no `H10.<n>`: no
    C-V12 line. With `A9`, which is no line: `FAIL C-V12`. A
    `configuration` row with a current `H10.<n>` and no `I<k> (A<n>):`
    form: `FAIL C-V12`. In depth format 1, the same row with a current
    `H10.<n>`: no line. A class `configuration` outcome `rejected` with no
    second word: `FAIL C-C17`. The first row, linted by `--overlay`
    without `--model`: `FAIL C-V12` (`needs --model`).
13. A person-only row tagged `LOOP-DISCHARGEABLE`, or a `configuration`
    row tagged `HARD`: `FAIL C-V12`.
14. A verdict row with `waits: H10.7` and no row `H10.7`, or with verdict
    `RESIDUE(C)`: `FAIL C-V12`.
15. `--proposals --statement` on a current row prints the `Statement` and
    exits 0; on a pending, rejected or stale row it prints nothing and
    exits 1.
16. A new proposal whose `Statement` is a rejected one followed by "for
    the function f only": `FAIL C-C17`. The same when the rejected row's
    outcome is `rejected narrower …`, or `rejected property-stands;
    narrower` for class `configuration`: no C-C17 line. A rejected
    statement, then another statement for the same rows: without a
    `Resembles:` line, `FAIL C-C17`; with `Resembles: H10.<m>`, no C-C17
    line, and `--proposals` prints `resembles H10.<m> (rejected)`. A
    decided sheet whose `Blocks` is edited: `--delta` prints
    `changed-decision H10.<n> UNNAMED`; a stale formerly accepted row
    keeps its `Blocks` and has no C-C17 line for it.
17. A sheet whose `Statement` holds an `acsl` block, and two annotations
    citing the row: one equal to the block, the other with one more
    `ensures`: `FAIL C-V12` for the second only. The first with its
    `// tcb:` comment on another line and other white space: no line.
18. A `tcb.tsv` row of kind `binding` without a current `H10.<n>`:
    `FAIL C-V12`.
19. A `tcb.tsv` row of kind `toolchain` with a current `H10.<n>` of class
    `trust` and the matching sheet: `FAIL C-V12` (reserved in version 1).
20. The same for a row of kind `allocator`: `FAIL C-V12` (reserved). The
    reserve is a constant of `bin/cc-lint.sh`; the change that adds SDK
    test 18 removes it and turns this test into the accepted case.


## 7. Open questions

- **Q1. Is a `stub` row for a callee outside the scope person-only?** Today
  the loop writes it. Making it person-only is the stricter reading of
  "discharge over trust", but a real scope has many such callees, and each
  would be a row for the person. Proposed: no, but the ETR lists them.
- **Q2. Should `bin/cc-approve.sh` learn `H10.<n>`?** It would print the
  sheet, ask for the choice, and write the row, so that nobody hand-edits
  the table. It is a scribe for barrier gates today. Proposed: yes, as a
  second step, once the provenance record of `intent-approval-gate.md`
  exists, so that both share it.
- **Q3. A cap for accepted `compiler` and `allocator` rows?** None is
  proposed. If one is wanted: which components, and does `accepted` lift it?
- **Q4. Where does the ETR list them?** Proposed: the section that lists the
  idealizations and the residuals, one line per row.
- **Q5. (Withdrawn.)** The id is `H10.<n>`: every row a person decides is an
  `H#` row. The alternative letter of the first draft clashed with the
  `P<n>` properties of the architecture.
- **Q6. Migration.** A campaign that already holds assumed builtin or
  allocator clauses under `stub` rows: are they re-kinded, which makes them
  fail C-V12 until a person accepts them (for allocator clauses: while the
  kind is reserved, whatever a person decides; once it is opened, until a
  person accepts them)? Proposed: yes, with a WARN for
  one release, then FAIL. This is the one statement of the migration. For
  allocator clauses it is C-V13 part 3's severity: WARN, FAIL with
  `--callees` (as C-V10), except the contradictory pair (the quantified
  freshness clause together with `\valid(\result`), which fails at once.
  What finds them is the rule of each kind (§3.2): for allocator clauses
  C-V13 part 3 of `wp-allocation-freshness.md`, for builtins C-V15 of
  `compiler-level-trust.md`, which fails any generated clause (`assigns`,
  `exits`, `terminates`).
- **Q7. A class `method`?** It would let a person accept, once per
  campaign, a way of building the overlay (`preprocessed-overlay.md` Q1,
  `build-dialect.md` Q1). Before it is
  added, it needs: a rule that computes when a method is in use and fails
  without a current row; a vocabulary of method names; and a `Statement`
  that says what the method does, so that the digest binds it. Proposed:
  not in version 1.
- **Q8. The rule for kind `toolchain`. Decided: the kind stays reserved
  in version 1.** What finds a theory, a driver or a
  prover option that a banked WP run loads and the SDK of `tool_identity`
  does not ship (the recipe log's command line, an overlay `.mlw`, `.why`
  or `.v` file)? In version 1 the kind has no possible object: under
  `preprocessed-overlay.md` a banked run loads no overlay file of its own
  (`-wp-library` and `-wp-driver` take only the shipped paths that
  `cc-run-options.txt` pins; `-wp-why3-*` and `-wp-script` are refused;
  Coq, script and TIP provers are refused). No specification of this
  series uses the kind, and `wp-cbits-mask-partition.md` keeps integer bit
  facts out of it. **Decision: the kind is reserved; C-V12 accepts no
  `toolchain` row in version 1**, whatever its `H10.<n>` says; a fact of
  that shape stays unadmitted and its goals stay open. *The answer not
  taken:* an accepted row would add one entry to `cc-run-options.txt` (a
  `-wp-library` or `-wp-driver` path with its sha256), and since that file
  is shipped by auto-wp, the maintainer adds it, not the campaign; the
  finding rule is then defined here with an id the maintainer assigns
  (C-V12 to C-V21 are taken by this series).


## Revision history

- **Round 1 (2026-12-26).** After review round 1. Kinds: each person-only
  kind is tied to the rule that requires it (§3.2), C-V12 gains tests (b)
  to (e), the `A<n>:` exception of `configuration-requirements.md`, the
  `reducibility` rule, and fails without a campaign. `--delta` sees
  rewritten rows and any change of a decided `H#` row (§3.9, also for
  `H3.<n>` and `H9.<n>`). The digest, the `Statement` bounds, the heading
  and the `Decision` cell grammar are defined, with a `proposal H10.<n>:`
  line of `--state`. Pending goals are `RESIDUE(B)` with `waits:` in
  `notes`, which replaces the binding by the catalogue's `evidence` cell
  and allows several blockers; `Blocks` is frozen at decision. The route
  after `rejected` is the class's. The sheets move to
  `PREFIX-acsl/decisions/`, with a read rule (§3.8). Class `method` is
  withdrawn to Q7. Probes: copies of overlay files with a diff, a
  symbol-naming twin (necessary, not sufficient), `bin/heavy`. Source
  figures removed. Q5 withdrawn; Q7, Q8 added. Tests 10 to 15 added.
- **Round 1, cross-spec items (2026-12-26).** A resource exception is not
  a proposal (`BLOCKED-BY-POLICY`, `heavy-cap-and-ceiling-gate.md`); a
  narrower form of a rejected request is refused by two C-C17 tests unless
  the person wrote `narrower`. Kind `compiler` covers a dialect flag only
  for a behaviour no option gives exactly, and never a property of the
  code. C-V12 test (f): an `acsl` block of the `Statement` is compared with
  every annotation that cites the row. New person-only kind `binding`
  (`gate-phi-object-bindings.md`, class `trust`, rule C-V20). A class may
  fix a second word after `rejected`. Q6 names the rules that find old
  clauses. Tests 16 to 18 added.
- **Round 1, further cross-spec items (2026-12-26).** The C-V12 exception
  is the depth-format-2 form `I<k> (A<n>): …` of
  `configuration-requirements.md` §3.3 (a); in format 2 an `H10.<n>` never
  accepts a configuration row alone. Class `configuration` has three
  outcome words and its own actions. Probes are read by no rule that reads
  annotations. Kind `toolchain`: what its row names, the exclusion of
  integer bit facts, no sibling as user; Q8 restated. The skeleton holds a
  pending `configuration` proposal.
- **Round 2 (2026-12-26).** The narrower-request test no longer refuses a
  new statement for the same rows: the statement test (containment or the
  same `acsl` block) refuses; a shared row only requires `Resembles:` and
  is shown by `--proposals`. `narrower` is a whole word anywhere after the
  fixed outcome words. `Blocks` is frozen from `DECIDED`, whatever the
  outcome, and through staleness; `--delta` reports its change. The C-V12
  exception fails without `--model`; `--delta` names an `I<k> (A<n>):`
  row by the same checks. A rewritten row of an old kind needs a new
  name. C-V12 (f) compares one annotation block as C-V10 delimits it.
  C-C17 finds the overlay as `print_delta` does. The skeleton gets a new
  `proposals/` directory. Q8 no longer takes a rule number; Q6 is the one
  statement of the migration and names C-V13 part 3. The allocator row
  follows `wp-allocation-freshness.md` (C-V13 parts 3 to 5). Format-2
  `accepted` of class `configuration` defers to Q7 of
  `configuration-requirements.md`; §3.8 names
  `environment-requirements.tsv`.
- **Round 3 (2026-12-26).** Status line updated. The dialect-flag example
  of kind `compiler` is worded as class `defines-unmapped`
  (`build-dialect.md` §3.10), with the cases that are never a row, and its
  rule is C-V16 (h).
- **Round 3, last item (2026-12-26).** Q6 gives the severity of C-V13
  part 3 for the migration of allocator clauses (WARN, FAIL with
  `--callees`; the contradictory pair at once).
- **Round 3, compiler-level-trust item (2026-12-26).** C-V12 (f) also
  reads insertion blocks (`<log>.ins.c`); kind `compiler` says "a builtin
  the sources declare"; Q6 says C-V15 fails only a generated `assigns`.
- **Consistency review (2026-12-26).** Kind `toolchain` is reserved in
  version 1: no row is accepted, because no banked run can load an overlay
  file (Q8 states the default and the other answer). Test (d) reads
  `insertions/` too. The exact-mapping reference is `build-dialect.md`
  §3.5 and §3.6.
- **Consistency round 2 (2026-12-26).** C-V12 test (a) fails a
  `toolchain` row in version 1 (test 19); the readers sentence of §3.5
  names `insertions/`.
- **Maintainer decisions (2026-12-26).** Kind `allocator` is reserved in
  version 1 until the SDK holds the reproducer of
  `wp-allocation-freshness.md` (test 20). Q8 is decided: `toolchain` stays
  reserved. `configuration-requirements.md` Q7 is decided (answer (ii)):
  in depth format 2 `accepted` of class `configuration` does not exist.
- **Consistency round 3 (2026-12-26).** Q6: C-V15 fails any generated
  clause; re-kinded allocator clauses fail while the kind is reserved, and
  until a person accepts them once it is opened.
- **Implementation review of compiler-level-trust (2026-12-27).** The
  marker lines of a fenced block stay in the `Statement` text, and so in
  the normalised text, the digest and the `statement` cell; `--statement`
  prints them. With the markers dropped, two sheets that differ only in
  where a fence stands, or in `c` against `acsl`, had one digest, and a
  cell written by step 3 had no block for C-V14 and C-V15 to read. Spec
  text only; step 3's implementation follows.
