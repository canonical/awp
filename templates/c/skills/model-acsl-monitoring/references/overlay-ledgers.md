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
| `evidence` | a path: the recipe log of the proof, the entry of `PREFIX-found-issues.md`, written `PREFIX-found-issues.md#FI-<n>` (`config/skills/sl-monitoring-sl/references/found-issues-format.md`), the report under `PREFIX-acsl/bugs-to-report/`, or the document for `OUT-OF-PLANE`. For an `OPEN` row: `-`, or the gap document that opened it |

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
silently. A `[def]` gets its row when a unit is checked against it, and
when a row waits for it (C-V11, *Callees*). A row of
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

`id` is unique and has no space. `kind` is one of ten words. Five are
loop-writable: `idealization`, `stub`, `frame`, `concurrency`, `other`.
Five are **person-only** (`design/step3-decisions.md` §3.2): a row of one of
them exists only under a current proposal `H10.<n>` a person accepted
(*Proposals of step 3* below), with one exception for `configuration`:

| Kind | A row says | `reducibility` |
|---|---|---|
| `compiler` | what the compiler does for a construct Frama-C gives no meaning: an `asm` statement, a builtin the sources declare, a function with no C body in the analysis, the behaviour of a dialect flag of class `defines-unmapped` the campaign relies on (*Trust in the compiler* below) | `HARD` or `IRREDUCIBLE` |
| `allocator` | a named function outside the scope returns null or a new block (*Fresh allocations* below); **reserved**: C-V12 accepts no row until SDK test 18 of `design/wp-allocation-freshness.md` is in the SDK | `HARD` |
| `toolchain` | a fact a banked WP run takes from a file or an option of the overlay that no machine-checked proof backs; **reserved in version 1** (Q8, decided): C-V12 accepts no row, whatever its `H10.<n>` says | `HARD` |
| `binding` | the link of a Gate Φ binding that WP does not prove (`design/gate-phi-object-bindings.md`) | `HARD` |
| `configuration` | a runtime value the operator must keep (*Configuration requirements* below) | `IRREDUCIBLE` |

A person-only row is never `LOOP-DISCHARGEABLE`, and it is `IRREDUCIBLE`
exactly when its sheet's `What would remove the need` starts with
`nothing:`, otherwise `HARD` (C-V12). A `compiler` statement says what the
compiler does, never a property of the code: a fact a WP goal can state is a
goal to prove. `other` stays loop-writable; what keeps a person-only
statement out of it is the rule of each kind that finds its construct
(C-V13 to C-V15, C-V19) and test (c) of C-V12.
`reducibility` is `LOOP-DISCHARGEABLE` (the loop
can prove or remove it: unfinished work), `HARD` (reducible with bounded
engineering) or `IRREDUCIBLE` (an idealization of the model, or a property
of the environment).

`verdicts.tsv` keeps the schema the common tools pin (`unit`, `SA#`,
`function`, `verdict`, `goals`, `notes`). Under `cc` the `SA#` cell holds
the catalogue ids the row bears, separated by `/` (`T3/T7`), or `-`: no
other id (rule C-V7). It is the working ledger of the Frama-C loop, per
function; the record is the catalogue. A verdict row that waits for
proposals of step 3 is `RESIDUE(B)` and ends its `notes` cell with
`waits: H10.<n>[ H10.<m>…]`; its catalogue rows stay `OPEN` (C-V12 (e)).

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

## The preprocessing context and the insertion file

An overlay has two forms of annotation: a patch of the source text, under
`PREFIX-acsl/patches/`, and an insertion into the preprocessed text, under
`PREFIX-acsl/insertions/`. A patch is the form wherever the annotation's
place exists in the source. An insertion is for a place that a macro builds:
a loop inside a macro's expansion, the statement an `asm` macro expands to.
Q is the preprocessed unit that Frama-C parses (the `.pp` file a
parse-only run writes, after both passes: annotations macro-expanded); R
is Q with the insertions, written as a `.i` file, which Frama-C does not
preprocess again. `bin/cc-insert.sh` builds both; nothing else does.

### `PREFIX-acsl/pp-args.tsv` and `pp-pins.tsv`

`pp-args.tsv` holds the parsing options of each unit, written by the
prober of `frama-c-launch` (header `unit	args`; `args` is one JSON array of
strings). `${SRC}` stands for the source tree (at a run, the view of that
run) and `${ROOT}` for the project root. A row holds parsing options only,
from the `pp` set of `bin/cc-run-options.txt`: `-cpp-extra-args`,
`-[no-]cpp-frama-c-compliant`, `-[no-]frama-c-stdlib`, `-machdep`, `-enums`,
`-[no-]pp-annot`, `-c11`, `-std`, each once (an option with its negation
counts as twice). No `-cpp-command`: the preprocessor is the one Frama-C
names. The value of `-cpp-extra-args` passes a character scan
(no quote left open, no `$`, backquote, `;`, `|`, `&`, `<`, `>`, `\,`, no
non-ASCII character), is split as Frama-C splits it (each `,` is a word
break, then the shell's words), and each word is one of the `cpp` forms of
`bin/cc-run-options.txt`: `-D`, `-U`, `-I`, `-iquote`, `-isystem`,
`-idirafter`, `-include`, `-imacros`, `-std=`, `-nostdinc`, `-undef`. A
directory or a file is absolute, `${SRC}/…` or `${ROOT}/…`. A force-included
file (`-include`, `-imacros`) is a file of the source tree that the
baseline lists (through a symbolic link of the tree only when it does not
reach a patched file), a file under the overlay, a shipped opt-in that a
`load` line of `bin/cc-run-options.txt` pins, or a file that `pp-pins.tsv`
pins.

`pp-pins.tsv` (header `path	sha256	why`) pins a force-included file
outside those places, a generated header of the build for example, by the
absolute path of the file and its sha256. A pinned file whose content
changed is refused until it is re-pinned. The gate prints an `INFO
pp-args:` line for every pinned file, for every include directory outside
the tree, and for every row with `-no-frama-c-stdlib` (with its count of
`-D` and whether it has `-nostdinc`).

### The insertion file

One per unit, at `PREFIX-acsl/insertions/<unit>.ins`, a sequence of blocks:

```
@@ insert function=<name> anchor=<k>/<N> macro=<NAME> [at=after]
<the anchor: one line of text>
@@ text
/*@ loop invariant 0 <= __i <= h->n_lo;
    loop assigns __i, t->lo[0 .. h->n_lo - 1];
    loop variant h->n_lo - __i; */
@@ end
```

- `function`: the function whose body holds the anchor.
- The anchor is a sequence of C preprocessing tokens; white space between
  its tokens does not matter.
- `anchor=<k>/<N>`: within the body of `function` in Q, the anchor occurs
  exactly `N` times in code, and the annotation goes immediately before
  occurrence `k`; `k` may be `*`, before each occurrence.
- `at=after`: the annotation goes right after the last token of the
  occurrence. The character of Q after it is not `/`.
- `macro`: the macro whose expansion produces the anchor, the reason the
  insertion is not a patch.

The inserted text is, for an annotation of one line, the annotation and
one space; for an annotation of several lines, the annotation, a newline,
a line marker `# <L> "<F>"` (the line and the file of the insertion point,
flags 3 and 4 of the marker before it copied, flags 1 and 2 not) and a
newline. A `// tcb:` or `// model:` comment of an insertion is on its own
line inside the block, as in a multi-clause annotation of a patch;
`tcb-check.py`, `phi-canary.py`, C-V10 and C-V11 read it there.

An insertion holds a statement annotation only (`assert`, `check`, `admit`,
a statement contract, loop annotations, ghost statements). A function
contract on a function of the source is a patch. A statement contract
before an `asm` statement, and an `admit` after one (`at=after`), have an
anchor that holds the whole statement, from `asm`, `__asm` or `__asm__` to
the `;` that ends it at parenthesis depth 0.

The rules, checked by the applier and the checker of `bin/cc-insert.sh`:

| Rule | What holds |
|---|---|
| I1 | The annotation is one ACSL block comment: it starts with `/*@`, ends with `*/`, and holds no other `*/`; `bin/cc-insert.sh` also refuses a line of it that starts with `#` (a line marker to the reader of R) and a global annotation (`lemma`, `axiomatic`, `predicate`, `logic`, a global `ghost` declaration) |
| I2 | The anchor is one non-empty line. Its first token does not start with `/` |
| I3 | Occurrences are counted in the code of Q, as preprocessing tokens (identifiers, pp-numbers, string and character literals with their prefixes, punctuators by longest match): comments are not code, and a line whose first non-blank character is `#` (a line marker, a `#pragma`) is not code. An occurrence is a run of consecutive code tokens equal to the anchor's tokens (`i < n` does not match `mini < n`; `++b` does not match `a+++b`, read `a ++ + b`) |
| I4 | Inside the body of `function` in Q, found by the one rule C-V11 uses for a definition (*Callees*, C-V11 item 2), the number of occurrences is `N`. A function with no or several such definitions in Q fails |
| I5 | R is Q with, before (or, with `at=after`, after) each occurrence chosen by a block, exactly the inserted text, and nothing else, byte for byte. The checker walks Q and R together and names the first offset where they differ otherwise |
| I6 | No two insertions share an offset. Taken in the order of their offsets in Q, the insertions come from the blocks in the order of the file. Without Q (the gate without a context) the order of the blocks is checked only |
| I7 | `macro` is the name of a macro defined in a file of `source_dir`, of the overlay, or of the include path of the parsing options |

The gate reads every regular file under `insertions/` as an insertion
file: keep nothing else there. Its lines end at a newline only: a carriage
return or another control character is refused, so that every reader
(`bin/cc-insert.sh`, C-V10, `tcb-check.py`, `phi-canary.py`) reads the
same blocks. A unit path, like the project root, holds no white space and
no shell character.

### `bin/cc-insert.sh`

- `bin/cc-insert.sh run PREFIX <unit> --log <log> [--keep] -- <analysis options>`:
  the one way a run is banked. It builds the view, Q and R (the view only
  for a unit without an insertion file), checks R, writes the records of
  *The run record* to `<log>`, runs Frama-C and appends its output. The
  log is not under `source_dir`. The print, the insertion text and (for a
  call with `-wp`) the report beside the log are removed before anything
  is written, and again when Frama-C fails: a failed run leaves no output
  that a check could read.
- `bin/cc-insert.sh check PREFIX <unit> <R>`: rebuilds Q and checks a
  given R against it (I5).
- `bin/cc-insert.sh build PREFIX <unit> --insertions <file> --out <dir>`:
  a probe. `<file>` and `<dir>` are under `PREFIX-acsl/probes/`; it writes
  R and no record, and a probe is no evidence.
- `bin/cc-insert.sh digest PREFIX <unit>` and `lint PREFIX`: the readers of
  the gate (the `i-overlay:` line without `r=`; the checks that need no
  compiler).

**The view.** Each call builds `<work>/view`, a copy of `source_dir` by hard
links (`.git` left out at any depth, a symbolic link copied as a link),
with every file a patch names replaced by a real copy and the patches
applied to it. A symbolic link of the tree that reaches a patched file
stops the run. Q comes from a parse-only run with `-keep-temp-files` in a
fresh `TMPDIR`; exactly one `.pp` (or, with `-no-pp-annot`, one `.i`) is
taken, any other count stops the run.

**The environment.** Every Frama-C call runs under `env -i` with a fixed
environment, the `env` set of `bin/cc-run-options.txt`: `PATH` (the
directory of `frama-c`, then `/usr/local/bin:/usr/bin:/bin`), `HOME` from
the password database, `USER`, `LOGNAME`, `LANG=C`, `LC_ALL=C`, `TMPDIR`,
and `HEAVY_SLOT` and `HEAVY_DEPTH` when they are set; no `FRAMAC_*`,
`WHY3*`, `CPP` or `CPATH` reaches it. It starts in a fresh empty working
directory, removed after the call, so that the `-I.` of the preprocessor
names nothing. The project root, the work root and the view hold no white
space and no shell character, or `bin/cc-insert.sh` refuses them.

**The analysis options are closed.** Every analysis option is one element,
`-opt` or `-opt=value`, whose name is on the `option` list of
`bin/cc-run-options.txt`, with the value the list allows: `-wp-session` is
`PREFIX-acsl/sessions` (written absolute); `-wp-prover` names the provers
of `bin/framac-provers.sh` (no `script`, no interactive prover);
`-wp-library` and `-wp-driver` name a shipped opt-in whose sha256 the
`load` lines pin, so an edited copy cannot bank; the form of a `load` path
says which option may name it (a directory `-wp-library`, a `.driver` file
`-wp-driver`, a `.h` file a force-include). Nothing that preprocesses,
loads code, turns a check off, changes the memory model's soundness or uses
a cache is listed (`-cpp-extra-args` among the analysis options,
`-load-script`, `-wp-no-rte`, `-rte-no-mem`, `-wp-cache`,
`-wp-check-memory-model`, `-main` …). `-wp` without `-wp-rte` is refused,
and `run` sets `-wp-cache=none`, `-print`, `-ocode=<log>.print.c` and, with
`-wp`, `-wp-report-json=<L>.wp.json`.

### The run record

The record of a Frama-C call, in a recipe log, written by `bin/cc-insert.sh
run` and by nothing else, in this order:

1. `cc-unit: unit=<unit> root=<project root> view=<view> src-sha256=<hex> frama-c=<path>:<sha256> gcc=<path>:<sha256> fc-patches=<hex>`;
   `fc-patches` is the stamp of the installed Frama-C (the first word of
   `$(frama-c -print-share-path)/awp-patches.sha256`, `-` when there is
   none), which C-V15 and the gate compare with the digest of the
   project's `frama-c-patches/` as `bin/framac-identity.sh` computes it;
   `src-sha256` is the sha256 of the canonical form of the text Frama-C
   reads (R, or Q for a unit without an insertion file): every line whose
   first non-blank character is `#` dropped and the view's path replaced
   by `$VIEW`. Two calls of one function read the same text when their
   `src-sha256` are equal;
2. for a unit with an insertion file,
   `i-overlay: unit=<unit> ins-sha256=<hex> insertions=<n> q-canon=<hex> r-canon=<hex> ins-c=<hex> reads=<hex> r=<path of R>`;
   `ins-c` is the digest of the canonical form of `<log>.ins.c`, `reads`
   that of the array of the `cc-read:` line, both rebuilt by the gate with
   Q and R;
3. one `cc-load: <path> sha256=<hex>` line for each shipped opt-in that
   the call loads (`-wp-library`, `-wp-driver`, a force-included opt-in
   header) and for each pinned force-included file;
4. `cc-read: <JSON array>`: the files the preprocessor read, as the line
   markers of Q name them (run builds Q for a unit without an insertion
   file too), and the row's `-include` and `-imacros` files, each resolved
   while the view exists (every link followed, a file of the view named as
   the file of source_dir at its path, the machdep header Frama-C writes
   in its TMPDIR left out; its sha256 is the `reads` of the `i-overlay:`
   line). Run refuses a marker name that is not absolute (other than
   `<built-in>`, `<command-line>`), one under `/proc`, `/dev` or `/sys`
   (`/dev/shm` excepted) as written or through a link whose target is
   there at any step (so a project, a `--work` root or a TMPDIR under
   `/dev`, other than `/dev/shm`, is refused for every unit), one that
   names no file, and an `#embed` in any file read (GCC writes no
   marker for the file it opens);
5. `frama-c-run: <JSON array>`: the argument vector it then executes,
   program first, as one JSON array of strings on one line. This line is
   the one record of a Frama-C call for every rule that reads one.

The vector is `frama-c <the row of pp-args.tsv, ${SRC} and ${ROOT}
replaced> <analysis options> -wp-cache=none [-wp-report-json=<L>.wp.json]
-print -ocode=<log>.print.c <source>`. Its last element is the **source**:
R, or `<view>/<unit>` for a unit without an insertion file. A log may hold
several records, each with its `cc-unit:` line; at most one of its calls
runs WP (`run` with `-wp` refuses a log that already holds a WP record).
After Frama-C's output, when it exits 0, `run` appends
`cc-out: print-sha256=<hex> wp-json-sha256=<hex>`, the sha256 of
`<log>.print.c` and of the WP report `<L>.wp.json` (`-` when the call does
not run WP or wrote no report). Before anything else, `run` removes the
print, `<log>.ins.c` and `<L>.wp.json` left by an earlier run, the report
also when the call does not run WP: the files beside a log are always the
last record's.

**Logs banked before `cc-read:` and `fc-patches=`.** Such a log has a
C-V14 and a C-V15 line and the gate fails it: run the row again **into a
new log, or remove the old one first** (run appends, every record of a
log is read, and run refuses a second WP record in one log). Any later
change of `frama-c-patches/` makes the gate fail every banked log until it
is run again with the Frama-C rebuilt from the new set.

**The outputs, verified.** `<log>.print.c` and `<log>.ins.c` are outputs of
a run, not files of the overlay, only when: the log is a recipe log of a
`PROVEN` or `CONFORMS` row with a unit, C-V18 accepts every record of it,
and, for its last record, the print has the `print-sha256` of the `cc-out:`
line after it and `<log>.ins.c` (a unit with an insertion file only) the
`ins-c` of its `i-overlay:` line. Any other file of these names is read as
a file of the overlay, and the inserted text is then not read (a C-V14
line). Nothing may reach an output: a file of a record's `cc-read:` line
that is a verified output (by path or as the same file), or ends in
`.print.c` or `.ins.c` under `logs/` or a directory of recipe logs, is a
line of C-V14 and C-V15, and so is a record without `cc-read:`; so is a
`-include` or `-imacros` value of `pp-args.tsv` (`${SRC}` as source_dir,
`${ROOT}` as the project root, links followed) or of a record (its view
path read as source_dir) that is such a file, an element of a record
(other than the `-ocode` run sets) or a link of the overlay that names a
file ending in `.print.c` or `.ins.c`; `run` refuses such a
force-included file. The scan of the preprocessor lines of the files read
(trigraphs, line splices, comments across lines, `%:`) is an early
warning only (WARN); an `#include`, `#include_next`, `#import` or `#embed`
whose operand is not a literal `"…"` or `<…>` is a line of both rules in a
file of the overlay, a warning in a patched source. The print's binding rests on the log, as every rule that reads a
log does (the gate rebuilds `ins-c`, not the print); the **first**
`cc-out:` line after a record is the one read.

**The files beside a recipe log `<log>`**, all written by the banked run
itself:

- `<log>.print.c`: Frama-C's `-print` of the run, the text Gate Φ reads;
- `<log>.ins.c`, for a unit with an insertion file: for each function that
  a block names, its text in R by the rule of I4, line markers removed,
  preceded by `// function <name>`; each inserted annotation verbatim, its
  `// tcb:` and `// model:` comments included;
- `<L>.wp.json`, where `<L>` is the log's path with its last extension
  removed: the WP report of the log's last record, when that call runs WP,
  bound by the `wp-json-sha256` of its `cc-out:` line. A missing or unbound
  report fails the rule that needs it; nothing under `probes/` counts.

### The logs of a row

The recipe logs of a catalogue row are its evidence log `<L>.log` and,
beside it, the wrap log `<L>.wrap.<f>.log` of each function `<f>` of the
row banked in wrap mode (`<L>` is the evidence path without its last
extension). A verdict row whose `notes` say `dialect: wrap` asks for the
wrap log of its function. C-V18 and the gate read every one of these logs;
each is written by `bin/cc-insert.sh run`.

### The WP report of a row

The WP report of a run is the file of `-wp-report-json` that
`bin/cc-insert.sh run` passes when the call runs WP: for a recipe log `L`,
the file beside it with the last extension of `L` replaced by `.wp.json`
(`logs/T3.log` → `logs/T3.wp.json`). In batch mode WP prints a goal line
only for a goal that is not passed, so the log cannot tell a proved goal
from one never generated; a rule that needs a goal proved reads the report.

- **The report is the last record's.** A report counts only when its log
  is one C-V18 accepts, the log's last record runs `-wp` with
  `-wp-report-json=` naming the report, and the `cc-out:` line after that
  record holds the report's sha256 (`wp-json-sha256=`). The gate
  (`bin/cc-baseline-verify.sh`, item 4) fails a report of a banked row that
  is not so bound, and a last record that runs WP without its report.
- **The report of a catalogue row** is found by the same rule applied to
  the part before `#` of its `evidence` path. For a `PROVEN` or `CONFORMS`
  row that is the recipe log, so the report is the one the banked run
  wrote. For a `TOOL-LIMIT` row the evidence is the bug report under
  `PREFIX-acsl/bugs-to-report/` or the ceiling document; the coordinator
  may keep beside it, under that name (`bugs-to-report/wp-fresh-assigns.md`
  → `bugs-to-report/wp-fresh-assigns.wp.json`), the report of the run that
  shows the open goal, for the reader. It is bound to no run record, so no
  rule reads it as evidence: a goal of a function named by a `TOOL-LIMIT`
  row counts as passed only in the bound report of a `PROVEN` or
  `CONFORMS` row that names the same function.
- **A function banked in wrap mode** (its verdict row says `dialect:
  wrap`) is read in the wrap report `<L>.wrap.<f>.wp.json`, `<L>` the part
  before `#` of the evidence path without its last extension; no goal of
  the ISO run counts for it.
- **A record** holds `goal`, `property`, `function`, `smoke`, `passed` and
  `verdict`. A goal is passed when at least one record has the function,
  `smoke` false and the goal's exact `property` (for a `check` labelled
  `<label>` of function `<f>`: `<f>_check_<label>` on Frama-C 32.1; SDK
  test 15 of `design/wp-allocation-freshness.md` pins the 34.0 spelling),
  and every such record (WP may split a goal) has `passed` true. The `file` and `script` fields hold
  absolute paths and are not read.
- A missing, linked or unreadable report, or one under `PREFIX-acsl/probes/`,
  fails the rule that needs it; it is never a pass. Rows of `verdicts.tsv`
  have no evidence path: the rule keys on the catalogue row, and a function
  named by several catalogue rows is checked in each of their reports.

C-V13 part 6 reads it today; `design/build-dialect.md` (C-V16) and
`design/preprocessed-overlay.md` (C-V18) refer to this rule.

### The run record, checked (C-V18)

C-V18 reads, for each `PROVEN` or `CONFORMS` row whose `unit` is not `-`,
every log of *The logs of a row*. In each log:

1. at least one `frama-c-run:` line and, before each, a `cc-unit:` line
   whose `unit` is the row's;
2. each `frama-c-run:` line holds one JSON array of strings; every element
   but the program and the source starts with `-`; the elements after the
   program begin with the unit's row of `pp-args.tsv` as `run` passes it
   (`${SRC}` replaced by the `view` of the `cc-unit:` line, `${ROOT}` by its
   `root`, nothing else changed); every other element is accepted by the
   allow-list, by the rule `run` applies, or is one of the options `run`
   sets. Every path that `run` sets or checks is read under the `root` of
   that `cc-unit:` line, never under the linter's own directory, so the
   records still check when the overlay and its logs are copied elsewhere.
   A record that holds `-wp` holds `-wp-rte`. Each load and each pinned
   force-included file has its `cc-load:` line with the sha256 that
   `bin/cc-run-options.txt` or `pp-pins.tsv` lists. The row of today passes
   the rules of *`pp-args.tsv`*, its force-included files resolved with
   `${SRC}` as `source_dir` and `${ROOT}` as the current root;
3. for a unit with an insertion file: an `i-overlay:` line of the unit lies
   between the `cc-unit:` and the `frama-c-run:` lines, its `r` is the
   source, the source ends in `.i`, and its `ins-sha256` is the sha256 of
   the insertion file now (an annotation edited after the proof fails
   here);
4. for a unit without one: the source is `<view>/<unit>` or
   `<source_dir>/<unit>`, does not end in `.i`, and no `i-overlay:` line
   names the unit.

Severity: FAIL for a unit with an insertion file. For a unit without one,
item 1 is a WARN (`no run record`), FAIL with `--callees`: a campaign whose
`verify.sh` does not yet go through `bin/cc-insert.sh run` gets WARN lines
and no new FAIL. Items 2 to 4 FAIL whenever a record exists.

**The limit.** C-V18 reads a log, and a log edited by hand is not detected
by a linter. The defence is that the proof recipe of `toe.json`
`oracles.wp` is `verify.sh` on the unit, which re-runs through
`bin/cc-insert.sh run`, and that the gate rebuilds Q and R from the overlay
and compares their digests with the records.

**Insertions in C-V10 and C-V11.** With `--model`, C-V10 reads the
annotation of each block as it reads a patched annotation (the clause and
ghost rules, the cited ids), with the place
`insertions/<unit>.ins:<line> (block <n>)`; not the rule of a function
contract nor the rule of a macro with `;` (an insertion is inside a body,
and it is not preprocessed). Two lines are always WARN: an annotation that
names a macro a file read defines (it is not expanded), and
`source-reachable`, when the anchor's tokens occur in the body of the
function in the source text (a patch can then carry the annotation).
C-V11 counts the words and cited ids of a block in the text of its
function.

## Rules of `bin/cc-lint.sh --overlay`

`bin/cc-lint.sh --overlay PREFIX-acsl [--model PREFIX-formal [--frame] [--callees]]` reads the
three ledgers, with `--model` the files of the model (the `.lean` files of a
Lean model, the `.v` files under `theories/` of a Rocq model) and the `README.md` of the
model, and `PREFIX-cc7/toe.json` when it exists; for C-V10 and C-V11 also
the C files of *Callees* and the insertion files; for C-V18 the recipe logs
of the banked rows, `pp-args.tsv`, `pp-pins.tsv` and `bin/cc-run-options.txt`;
for C-V14 and C-V15 the C files of *Callees*, the insertion files, the
recipe logs of the banked rows, their verified `<log>.ins.c` and
`<log>.print.c`, and the `.c` and `.h` files of `source_dir` (*Trust in the
compiler*).

| Rule | Checks | Severity |
|---|---|---|
| C-V0 | the three files exist with their headers and cell counts. An overlay that holds none of them is not yet written (`CC-LINT NOT-YET-WRITTEN`, exit 3, no rule runs); one present and another missing is this FAIL | FAIL, precondition |
| C-V1 | vocabulary and ids: the enumerations of the two ledgers; unique ids; the `verdict` values of `verdicts.tsv`. With `--model`: the file of each `module` cell exists and declares the row's theorem, that is, holds a line where `theorem`, `lemma`, `def`, `abbrev`, `structure`, `inductive`, `instance`, `axiom` or `opaque`, possibly after modifiers and attributes, is followed by the last component of the name, outside a Lean comment. When several files declare it, the recorded one is kept if it is one of them, otherwise the first under `LC_ALL=C`. For a Rocq model (`model_language` `rocq`): the `module` cell is `theories/….v`; the file declares the name by a sentence (ended by a `.` followed by white space) that starts with one of the keywords of `model-acsl-sl/references/model-rocq.md` (after attributes and `Local`, `Global`, `Polymorphic`, `Monomorphic`, `Program`), outside a `(* *)` comment and a string literal, each name of an assumption's binders counted, a `Module` (also `Module Type`, `Module Import`, `Module Export`, `<:` or `:` with `with … :=` clauses, the name possibly on the next line) adding its name until its `End`, a module alias (`:=` outside a `with` clause) adding none, a `Section` adding none; and the `theorem` cell starts with the module's name, `<Root>` of `_RocqProject` then the path under `theories/`. A file with a sentence the reader does not read (a functor, an assumption binder without a name and a type, a control prefix such as `Time` or `Fail`, `Include`, `Declare`, `Let`, an obligation command, an `Instance` without a name, a theorem with a second statement by `with`) declares nothing, and C-V6 fails on it | FAIL |
| C-V2 | grade caps: each terminal status only for the grades and kinds the status table allows; a `PROVEN` or `CONFORMS` row has `phi` other than `-` | FAIL |
| C-V3 | trust: every id in a `tcb` cell is a row of `tcb.tsv`, or the catalogue id of a contract row (grade `def`) that is `TOOL-LIMIT`, the exit of C-V11; every `ASSUMED` row and every `K3` row names at least one row of `tcb.tsv` (a catalogue id is no trust id) | FAIL |
| C-V4 | evidence: every terminal row has an `evidence` path that names a regular file of the project (relative, no `..`; the part before a `#` is the file), and so has an `OPEN` row whose `evidence` is not `-`; every `PROVEN` or `CONFORMS` row is named in the `SA#` cell of at least one row of `verdicts.tsv`, and every row that names it is `VERIFIED` | FAIL |
| C-V5 | done: the catalogue has at least one row and no row is `OPEN`; the counts of `OPEN` rows and of `LOOP-DISCHARGEABLE` items are reported | FAIL for an empty catalogue or an `OPEN` row, INFO for the counts |
| C-V6 | coverage, with `--model`: every name `README.md` of the model grades `[thm]` or `[assumed]`, and the model declares, has a catalogue row (for a Rocq model a theorem is a sentence of `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property` closed by `Qed`, and a name graded `[thm]` that the model declares only otherwise fails); a row of grade `thm` or `assumed` names a property graded so, and a row whose name is graded has that grade (*What must have a row*). A missing `README.md`, or one that grades no such name, fails. Not run on an empty catalogue, which C-V5 fails | FAIL; INFO for the counts, and for the `[def]` names without a row |
| C-V7 | the working ledger names the record: every id in an `SA#` cell of `verdicts.tsv` is a row of the catalogue. An `OPEN` row with evidence `-` whose naming verdict rows are all `VERIFIED` is reported, with the outline keys it waits for (C-V11) when there are, and so is the count of `VERIFIED` rows that bear no catalogue id. Not run on an empty catalogue | FAIL; WARN for the `OPEN` row; INFO for the count |
| C-V8 | the profile follows the overlay: when `DIR` is `PREFIX-acsl` and `PREFIX-cc7/toe.json` exists, the profile checks of rule C-C0 (`config/skills/cc7-sl/references/toe-profile.md`, *What the linter checks*) pass: `overlay_dir`, `tool_identity`, `oracles.wp`, `cleanroom`, `corpus_missing` | FAIL |
| C-V9 | members and the frame, with `--model` on a model the depth report measures (*Members and the frame*): (1) a K2 row of grade `thm` whose theorem is an `invariant` row of `PROPERTIES.tsv` is `PROVEN` only when every member row of its system and its frame row are `CONFORMS`; (2) the functions of `frame/<system>.tsv` are exactly the outline keys minus the excluded names, its `member` lines exactly the members; every `link` function is `VERIFIED` in a row of `verdicts.tsv` that names the frame row; an `assumed` line needs a `tcb` id of kind `frame` on the frame row, an `entry` member one of kind `other`; (3) the footprint has a `ghost` and a `field` line, one `link` and one `frame` line, both predicates declared in `frame/<system>.h`, and each `evidence` cell names a file (`-` on an `assumed` line only); (4) the row of the theorem of an `invariant` row is K2, of a `law` row K1 or K4; a member row is K2 and `def`. C-V9 reads the overlay named `PREFIX-acsl`, as C-V8 does; when the depth report of the model fails, it prints one FAIL, that it cannot check | WARN; FAIL with `--frame` (advisory on campaigns until the measurement of `design/more-proofs-4.md` §7, stage 3b) |
| C-V10 | an assumption has a row, with `--model` (*Callees*): the first word of each clause of an annotation is one of the positive list, or the clause cites a row; a ghost annotation holds declarations, assignments and `if` only, or cites a row; a function contract is on the definition of an outline key, or cites a row or the model contract it transcribes; a macro named in an annotation has a replacement text without `;`, or the annotation cites a row; every id cited in the text of a `PROVEN` or `CONFORMS` row is in its `tcb` cell; every cited id is a row of `tcb.tsv`, every `// model:` name one the model declares | WARN; FAIL with `--callees` |
| C-V11 | a row waits for the functions its text names, with `--model` (*Callees*): a `PROVEN` or `CONFORMS` row whose `unit` is not `-` names no outline key, other than its own functions and the key whose contract it is, whose contract row is not `CONFORMS` (or `TOOL-LIMIT` and named in its `tcb` cell). On a `legacy` model no contract is read: one WARN that the rule cannot check | WARN; FAIL with `--callees` |
| C-V12 | a row of a person-only kind is accepted (*Proposals of step 3*): (a) it needs a current `H10.<n>` of `PREFIX-cc7/DECISIONS.md` (`DECIDED` by a person with a date, outcome `accepted`, the sheet in its form and its digest that of the cell) of class `configuration` for kind `configuration` and `trust` for the four others, whose object is the row's id (of the grammar `[A-Za-z0-9][A-Za-z0-9_.-]*`) and whose sheet's `Statement`, white space normalised, is the `statement` cell; the `reducibility` of the kinds table, and `IRREDUCIBLE` exactly when the sheet says `nothing:`; kinds `allocator` (`ALLOCATOR_RESERVED`) and `toolchain` (`TOOLCHAIN_RESERVED`) are reserved: no row of them is accepted; the one exception is a `configuration` row `I<k> (A<n>): …` in depth format 2, accepted by its checks (*Configuration requirements*; without `--model`, `needs --model`), and in depth format 2 an `H10.<n>` alone never accepts a configuration row; no decision file (an overlay not named `PREFIX-acsl`, no `DECISIONS.md`) accepts nothing; (b) the object of an `H10.<n>` in any state is a row of a person-only kind of its class; (c) no row of a loop-writable kind holds the `Statement` of a sheet under `decisions/`, in any state; (d) no `// tcb:` citation in `src/`, `patches/`, `insertions/` or another `.c` or `.h` file of the overlay names the object of a proposal of which no row is current (`probes/` and `decisions/` are not read); (e) a verdict row whose `notes` hold `waits:` ends them with `waits: H10.<n>[ H10.<m>…]`, names rows that exist, is `RESIDUE(B)`, and its catalogue rows are `OPEN`; (f) when the current sheet's `Statement` holds an `acsl` block (one, closed), every annotation block that cites the row (a file of the overlay, the file each patch leaves as `patch` leaves it, alone on the pristine files, and the file of the view of `bin/cc-insert.sh` (every patch in turn), as C-V10 reads them, an insertion block; a citing patch whose file cannot be computed fails; never `probes/` nor `decisions/`) equals it, an annotation left open failing, the citation comments and the margin `@` removed and white space normalised. Read with or without `--model`, under `--state` too | FAIL; WARN for a `waits:` naming a current row (the next cycle re-runs the unit) |
| C-V13 | an allocation is trusted only through an allocator row, with `--model` (*Fresh allocations*); parts 2 to 5 read in the verified print of each banked run (a banked log with a record and no verified print fails), the source text an early WARN whose `// tcb:` citations are bound to the print: (1) the row's `statement` is the fixed form, its id `AL<k>`, its function not an outline key; (2) the printed contract of that function is on a prototype and holds only the clauses of the allocator's contract (cells counted exactly), with the explicit `assigns`, `exits \false;` and `terminates \true;`, and no `allocates` or `frees`; each of its source clauses cites that row alone; (3) no `ensures` of a contract that is not an outline key's (on its definition, or on a declaration of it in the file that defines it) states a freshness fact for `\result`; (4) every `admit` that states a freshness fact (any `\base_addr` included), or that follows a call to an allocator and names its result, is an instance citing a row of kind `allocator`; (5) such an admit is in a window of the instance, and no other annotation names `live_AL` or `fresh_AL`; (6) the bound WP report of every `PROVEN` or `CONFORMS` row records each check of the instances of its functions as passed (a `TOOL-LIMIT` row through such a row). INFO: the instances of each row, and each call a print shows to a libc function whose contract holds `\fresh` (`AL_LIBC_FRESH`). Not read by `--state` | FAIL; part 3 WARN, FAIL with `--callees`, and FAIL at once beside a `\valid` of `\result` in the same contract; part 6 WARN for a `VERIFIED` row with `SA#` `-` whose function holds an instance, and for a function with an instance that no banked row names; a log with no run record WARN, FAIL with `--callees`, when no row is of kind `allocator` (its source text then FAILs the pair of part 3 and the freshness admits of part 4) |
| C-V14 | `asm` trust is as accepted (*Trust in the compiler*): for each `PROVEN` or `CONFORMS` row whose `unit` is not `-`, every run record of every log of the row has `-no-asm-contracts`, no `-asm-contracts` and no `-then*` word; every statement contract in the text of the row is directly before an `asm` statement, has only `assigns … \from …` clauses in the default behaviour, and cites a row of kind `compiler`; an annotation that cites a compiler row and is attached to an `asm` statement has that statement equal to the row's `c` block, and one attached to none cites no row with a `c` block; a `"memory"` clobber's contract names a memory location; an inserted contract's anchor holds the whole statement; a compiler row's `statement` has one `acsl` block and at most one `c` block; no file a record's `cc-read:` line names (what the preprocessor read), no `-include` or `-imacros` value and no link of the overlay is an output of a run, and every record has `cc-read:` (with C-V15). WARN (with `--callees` too): the directive scan's early warnings. INFO: the `asm` statements of the row, those under rows, and the rewrites of patch 0017. Read independently of `--model`, for the campaign of an overlay named `PREFIX-acsl` (its `toe.json`), as C-V18 | WARN; FAIL with `--callees` |
| C-V15 | a call with no semantics has a row (*Trust in the compiler*): every run record of every log of the row makes `typing:implicit-function-declaration` an error and has no `-then*` word, and the log has no line "Calling undeclared function" or "is a compiler builtin"; no `annot:missing-spec` warning of the log names a function that occurs as a word in the text of the row; no `.c` or `.h` file of the overlay declares a function that no file of `source_dir` declares or defines; a function contract that cites a `stub` or `compiler` row has explicit `assigns` (with its `\from`), `exits` and `terminates` in its default behaviour, and the contract of a `__builtin_*` function cites a row of kind `compiler` only; a builtin Frama-C knows (`bin/cc-builtins.txt`) named in the verified print of each log of the row has no `missing-spec` warning in the log (Frama-C patch 0019) and a declaration in a file read under a contract that cites a `compiler` row, and no `FC_BUILTIN` attribute (any underscores) in the print, a file read or an insertion block; no key covering `annot:missing-spec` is silenced or `-once`; every record's `fc-patches` stamp is the project's patch-set digest. Read as C-V14 | WARN; FAIL with `--callees` |
| C-V16 | the dialect of the build (*The dialect of the build*): (a) `dialect-db.json` exists, and `dialect.tsv` equals what `bin/framac-dialect.sh` computes from it, the shipped table `config/skills/frama-c-launch/references/dialect-flags.tsv`, `dialect-probe.tsv` and `machdep/base.yaml`; each `machdep/<digest>.yaml` is what the script computes and its name is its digest; each row of `dialect-probe.tsv` matches its digest and names a compiler by its absolute path (a row of the tests' fixture answers is refused, whatever the environment); the unit's row of `pp-args.tsv` holds that machdep path as its one `-machdep`, the record's `-enums` and `-std`, every `cpp:` word of the record (a `-D` the build passes through `-Wp,` or `-Xpreprocessor`, the `-D_REENTRANT` of `-pthread`) in `-cpp-extra-args`, and the unit's own `-std=` last in `-cpp-extra-args`; (b) for each `PROVEN` or `CONFORMS` row with a unit and each verdict row naming it, every log of the row has a `frama-c-run:` record of the unit, and each record holds exactly one `-machdep` (the current record's file, compared by resolved path), the record's `-enums` and `-std`, at most one of `-warn-signed-overflow` and `-no-warn-signed-overflow`, and no `-then*`; (c) `-no-warn-signed-overflow` only in a wrap log, which has it with `-wp-fct=<f>`, `-wp-rte`, `-rte-signed-div-guard` (patch 0018), no `-wp-no-rte` and no `-rte-no-div`, for a unit whose overflow setting is `wrap` and whose probe has `optimize` `no`, under a verdict row that says `dialect: wrap`; and, in version 1, never (wrap mode waits for a person's acceptance, `WRAP_MODE_RESERVED`); (d) no `-no-warn-left-shift-negative`; (e) for a wrap record, `toe.json` `tool_identity` ends with the patch-set digest of `frama-c-patches/`, which holds `0018-rte-signed-div-guard.patch` and an `apply.sh` whose `PATCHES=(…)` list names it; (f) the unit has no row of class `unknown`, its probe is `pass`, and it is not carved out; (g) a function defined in a header: banked in wrap mode only when every unit of the database is `wrap`, and with one `VERIFIED` row per distinct machdep and `-enums` pair of the database; (h) a row of `tcb.tsv` whose statement names a flag of the table of a class other than `neutral` and `preprocess` has kind `compiler`; (i) a function declared `extern inline` in a unit of `gnu89` inline is not banked. INFO: each unit whose build defines signed overflow. Read independently of `--model`, for the campaign of an overlay named `PREFIX-acsl` (its `toe.json`), as C-V18 | FAIL; one WARN `no recorded database` for a campaign with a banked row and no `dialect-db.json`, and nothing else of C-V16 and C-V17 |
| C-V17 | the list of wraps: for each function banked in wrap mode, the WP report of the ISO log exists, `dialect-wraps.tsv` holds the lines `bin/framac-dialect.sh --wraps` computes from it (at least one), the `src-sha256` of the two `cc-unit:` lines is the same, every line has a disposition in `dialect-wraps-review.tsv` (`relied-on`, or `finding <entry>` with an entry of `PREFIX-found-issues.md`), and every line names a function with the mark. INFO: `catalogue <id>: proved under dialect wrap (<n> operations)` | FAIL |
| C-V18 | the run record (*The run record*): for each `PROVEN` or `CONFORMS` row whose `unit` is not `-`, every recipe log of the row (*The logs of a row*) holds a `frama-c-run:` line and, before each, a `cc-unit:` line of the row's unit; each record is one JSON array of strings whose elements between the program and the source start with `-`, begin with the unit's row of `pp-args.tsv` as `run` passes it, and are otherwise accepted by the allow-list of `bin/cc-run-options.txt` or set by `run`; `-wp` comes with `-wp-rte`; every load and pinned force-include has its `cc-load:` line; for a unit with an insertion file an `i-overlay:` line names R as the source and the insertion file's sha256 now; for one without, the source is `<view>/<unit>` or `<source_dir>/<unit>`. A wrap log that a verdict row asks for and that is missing fails. Read independently of `--model` | FAIL for a unit with an insertion file; for one without, `no run record` is a WARN, FAIL with `--callees`; the other items FAIL whenever a record exists |
| C-V19 | configuration requirements, with `--model` (*Configuration requirements*): the register (part R), its build objects in every verified print; the clauses read in the verified print of each banked run (`<log>.print.c`; a banked row without one fails): every clause that restricts a runtime object, directly or through the closure of the logic definitions, cites a row of kind `configuration` of that object's `evaluated` cell (bound by owner to the citations of the files read), and each banked row that rests on it, through its callees, names it in its `tcb` cell and is covered by it; an `assumes` on it sits in a contract with `complete behaviors` (and gives an `INFO` line); no `-main`, no `-D` of a runtime object or naming one, no `#define` of one; the source scan gives early `WARN` lines | FAIL; WARN `no configuration register` for a campaign without one (FAIL once a configuration row or an `H10.<n>` of class `configuration` exists), WARN for the early reading of the source and for a restriction one call away (a callee with an assumed constant-false `ensures`, an `admit`, a `\false` or non-plain ghost code); INFO for each contract with behaviours on a runtime object, each bound clause, each reach widened to the whole print |

More than 20 WARN lines of C-V10, or of C-V11, print as the first 20 and one line `WARN C-V1x and <n> more WARN C-V1x lines (<total> in all; CC_LINT_ALL_WARN=1 prints them all)`, so that they do not push the FAIL lines out of a capped record; `CC_LINT_ALL_WARN=1` prints every line. FAIL lines, and the lines of every other rule, are never shortened.

## Proposals of step 3 (C-V12)

(`design/step3-decisions.md`.) What step 3 may not take itself, a new kind
of trusted statement or a requirement on the configuration, it **proposes**:
a row `H10.<n>` of `PREFIX-cc7/DECISIONS.md`, `PENDING`, its `Decision`
cell `step-3 <trust|configuration> <object> [<12 hex>]` pasted from the
`proposal H10.<n>:` line of `bin/cc-lint.sh --state`, and a sheet
`PREFIX-acsl/decisions/H10.<n>.md` in the fixed form of
`cc7-sl/references/report-format.md` (*`DECISIONS.md`*). A person decides
it; the loop never writes `DECIDED`, never edits the `Statement` of a
decided sheet, and never edits a decided row (`--delta` prints
`changed-decision <id> UNNAMED` for such an edit).

**While it is pending, nothing is taken.** The row of `tcb.tsv` is not
written, the clause is not in the overlay (a `// tcb:` citation of its
object fails C-V12 (d)), the option is not in `verify.sh`. The verdict rows
are `RESIDUE(B)` with `waits: H10.<n>` at the end of their `notes`, the
catalogue rows stay `OPEN`, and the loop works on other rows.
`bin/cc-lint.sh --proposals PREFIX` prints what each proposal blocks,
computed from `verdicts.tsv`, and the sheet's `Blocks` is that list while
the row is `PENDING` (C-C17), frozen once it is `DECIDED`.

**On `accepted`** (class `trust`, or class `configuration` in depth format
1 and legacy) the next cycle writes the row of `tcb.tsv` with the sheet's
normalised `Statement` as its `statement` cell, re-runs the units of
`Blocks`, and banks what is proved; the catalogue rows name the row in
their `tcb` cell. When the `Statement` holds an `acsl` block, each
annotation that cites the row is that block (C-V12 (f)): a clause that is
proved goes in another block. **On `rejected`** the route is the class's
(`design/step3-decisions.md` §3.1): for `trust`, the rows stay `OPEN`; the
exits are a `TOOL-LIMIT` with a filed bug, a ceiling that passed the gate,
the tool change of `What would remove the need`, or a new proposal with
another statement (a narrower form of the same statement is refused unless
the person wrote `narrower`; one that blocks a row the rejected one blocked
names it on a `Resembles: H10.<m>` line).

**Two directories hold no ledger.** `decisions/` holds the sheets;
`probes/H10.<n>/` the probes: copies of the overlay files of the unit with
the statement and its citation added, for each copy `<file>.diff` (its
difference with the overlay file: the statement and the citation only),
and the logs. A probe is a WP run under `bin/heavy`, with `-wp-smoke-tests`
where the Frama-C has it (WP 34.0; Frama-C 32.1 has it too), and a **twin**:
the same files, provers, timeout and options with the goal replaced by a
false goal that names the symbols of the statement at a concrete point
(`bin/framac-consistency-probe.sh`). The twin must stay unproved; it is
necessary, not sufficient. A probe changes no ledger, and no rule reads
`probes/` or `decisions/` as text of the overlay (C-V10 to C-V15, C-V19,
`tcb-check.py`, `bin/cc-baseline-verify.sh`). The actors of stage 2 read
neither; of an accepted `configuration` proposal only the `Statement`
reaches the ST author, through `environment-requirements.tsv`.

## The dialect of the build (C-V16, C-V17)

(`design/build-dialect.md`; the table and its reasons are
`frama-c-launch/references/dialect-flags.tsv` and `dialect-flags.md`.) A
build's flags choose headers and macros, and some also change what the C
means: the machine model (`-funsigned-char`, `-fshort-enums`,
`-fshort-wchar`, `-m32`), or a behaviour ISO leaves undefined (`-fwrapv`,
`-fno-strict-overflow`). The record says, per unit, what the build selects,
and every banked call follows it.

**The files**, all under `PREFIX-acsl/`, all committed, all written by
`bin/framac-dialect.sh` (`frama-c-launch`, onboarding) and never by hand:

| File | What |
|---|---|
| `dialect-db.json` | the entries of the units of the scope from the recorded compilation database: `directory`, `file`, `raw` (the command as recorded: `arguments`, or a `command` split by the shell's word rules; what the probe runs), `arguments` (the same with response files expanded, a nested one read relative to `directory`, as the compiler reads it; what the table reads) and `unit`, one per file, sorted. The onboarding package records the path and the sha256 of the original database |
| `machdep/base.yaml` | the base machdep (the pinned `--machdep=`, else the one derived from the build), first line `# awp-base: <name> native\|proxy` |
| `machdep/<digest>.yaml` | the base with exactly the fields and custom defines of the unit's `machine` rows; `<digest>` is the first 12 hex digits of its sha256, so an edited file no longer matches its name |
| `dialect-probe.tsv` | what the unit's own compiler says on the build's exact command (`unit compiler version path id byte_order char enum_size std overflow optimize probe digest`: `path` the compiler's absolute path, `id` the digest of its `--version`, `digest` that of the row's other cells, so a careless hand edit fails C-V16), written by `--probe` where the build exists; the record must equal its answers (`probe fails <field>` otherwise). The digest is an integrity check, not authentication: anyone can recompute it. What binds the file to the compiler is the evaluator's re-run of the gate `dialect-probe` of `toe.json` (`--probe --check`, with `--compiler NAME=PATH` for a database that names the compiler without a path), which refuses a row whose compiler path is not the one it ran |
| `dialect.tsv` | the record: `unit family setting class flags frama_c exact note`, a `compiler` row, a row per family the build sets (`overflow`, `pointer-overflow`, `char`, `enums`, `wchar`, `target`, `std`; `char` and `enums` also when the target's default differs from the base, note `target default`; `std` always, note `compiler default` without a flag), a `flag` row per other argument of a class other than `preprocess` and `neutral` |
| `dialect-wraps.tsv` | `unit function goal line verdict`: the signed-overflow guards a wrap-mode function's ISO run left open (`--wraps`) |
| `dialect-wraps-review.tsv` | `unit function goal disposition`: the disjoint monitor's reading of each line, `relied-on` or `finding <entry of PREFIX-found-issues.md>` |

**The parsing options.** The prober's row of `pp-args.tsv` holds
`-machdep=${ROOT}/PREFIX-acsl/machdep/<digest>.yaml`,
`-enums=gcc-short-enums` when the record has short enumerations, the
Frama-C `-std=` the record maps the standard to, and the unit's own
`-std=` (canonical) last in `-cpp-extra-args`; `bin/framac-dialect.sh` writes
these elements into each existing row. A dialect flag is never a word of
`-cpp-extra-args`.

**Classes.** `machine`: applied to every unit, and the probe must pass;
`machine-unmapped`: the unit is carved out; `defines`: ISO mode first, wrap
mode per function; `defines-unmapped`: ignored, which is sound, and a line
of the scope statement; `language`: the standard; `unknown` (an argument in
no row, an unread response file): it blocks the unit under the cc driver
(C-V16 (f)) until the table has a row or the unit is carved out, and is a
WARN of the onboarding with its scope sentence under `/rmf`, `/fips` and
`/ebios`. An `unknown` **setting** of the overflow family (a mix of `-fwrapv`
and `-ftrapv`, an unchecked compiler) only refuses wrap mode.

**ISO mode and wrap mode.** Every function is verified in ISO mode
(`-warn-signed-overflow`, the default). **In version 1 no function is
banked in wrap mode**: wrap mode waits for a person's acceptance, which
needs a class `method` of `design/step3-decisions.md` that version 1 does
not have (`design/build-dialect.md` Q1). Until it exists, a function whose
proof needs the build's wrapping stays `OPEN` with its overflow guards open,
and `bin/framac-dialect.sh --wraps PREFIX <unit> <function> <report>` lists
them. When wrap mode is allowed, a wrap run is its own log
`<L>.wrap.<f>.log` (*The logs of a row*) with `-wp-fct=<f>`,
`-no-warn-signed-overflow` and `-rte-signed-div-guard` (Frama-C patch 0018:
without it the option drops the guard of `INT_MIN / -1`, which no flag
defines), keeps `-wp-rte` and the division checks, takes every goal of the
function from the wrap run, and its verdict row says `dialect: wrap`; the
list of wraps and its dispositions are then required (C-V17). A caller is
verified in its own mode.

**A changed record reopens.** C-V16 compares the machdep path (named by its
digest), `-enums`, `-std` and the overflow mode of every banked record with
the current record: after a change, the functions of the unit are run
again.

**What is not a row.** An exact mapping adds no trust. Only reliance on a
`defines-unmapped` flag gives a row, of kind `compiler`, used by an
`//@ admit` that cites it, with the statement "Under `<flag>`, `<compiler>`
from `<version>` gives `<construct>` at `<file>`, function `<function>`,
this meaning: `<meaning>`. Source: `<section of the compiler's manual>`."
C-V16 (h) gives kind `compiler` to any row whose statement names a flag of
the table of a class other than `neutral` and `preprocess`, so it is
person-only (C-V12).

**A campaign without the record** (onboarded before it) gets one line,
`WARN C-V16 no recorded database (PREFIX-acsl/dialect-db.json): …`; running
`bin/framac-dialect.sh` turns the rules on.

## Trust in the compiler (C-V14, C-V15)

(`design/compiler-level-trust.md`.) Frama-C writes a contract for every
extended `asm` statement that has none, and WP proves a function under
its `assigns`; it gives a function with no body default clauses for what
its contract lacks, with an `annot:missing-spec` warning. Neither is named
by a row unless these rules ask for one.

**The mode.** Every banked call passes `-no-asm-contracts` and
`-kernel-warn-key=typing:implicit-function-declaration=error`, each one
element; the generated `verify.sh` gives both after `"$@"`
(`frama-c-launch`). Under `-no-asm-contracts` an `asm` statement with no
written contract writes everything, which assumes nothing; the only `asm`
trust left is a written contract that cites a row. A probe may leave the
option out to see the stock contract; it banks nothing.

**What the rules read in a run record.** Every `frama-c-run:` record of
every log of the row (*The logs of a row*; a wrap log a verdict row asks
for and that is missing fails both rules, and so does a log with no
record). No word starts with `-then`. `-no-asm-contracts` is a word and
`-asm-contracts` is not. The value of each `-kernel-warn-key=<value>` is
split at `,` into items `<key>=<status>` (an item with no `=` is a key
alone). A key is read as Frama-C reads it: split at `:`, the empty parts
and a last `*` dropped (`typing::implicit-function-declaration` is the
leaf). The **last** item, over the record in order, whose key covers
`typing:implicit-function-declaration` (is a prefix of it) is that leaf
with the status `error` (or `err`). An item whose key covers
`annot:missing-spec` has the status `error`, `err` or `abort`: `inactive`
removes the warnings C-V15 reads, and `error-once` prints the first only.
C-V18 refuses a status that makes a key less strict and, for a key that
covers either of the two, a `-once` status; C-V15 checks the statuses
itself.

**The text of a row** is the text of C-V11 item 3, plus the blocks of the
unit's insertion file whose `function` is a function of the row. A
function an insertion file names is read in `<log>.ins.c` (the text in R,
with the inserted annotations, before Frama-C renames anything); the
others in the overlay's text (the patched source). A **statement
contract** is an annotation inside a function body (every block of an
insertion file is inside) whose first clause word, after `behavior
<name>:` and `for <names>:` are removed, is one of `requires`, `assigns`,
`ensures`, `exits`, `allocates`, `frees`, `assumes`, `complete`,
`disjoint`, `decreases`, `terminates`, `behavior`. An **`asm` statement**
is a statement whose first word is `asm`, `__asm` or `__asm__`, up to the
`;` that ends it at parenthesis depth 0, its text read with strings kept
and comments blanked.

**A compiler row** is about an `asm` statement or about a function the
sources declare and that has no C body in the analysis (a function written
in assembly, a builtin a file of the sources declares). Its `statement`
cell holds fenced blocks, read as words of the cell: a block is the text
after a word `` ```<info> `` up to the next word `` ``` ``, trimmed. An
`asm` row has one `c` block (the statement, verbatim, from its first word
to its `;`) and one `acsl` block (`assigns <locations> \from
<locations>;`); a function row one `acsl` block (the whole function
contract). The `acsl` block is the whole annotation block that cites the
row (`design/step3-decisions.md`, C-V12 test (f)); a clause that is proved
goes in another block. The rule on the blocks (one `acsl` block, at most
one `c` block) holds every compiler row whose statement has a fenced block
and every row an annotation cites, a function contract included; a prose
compiler row that nothing cites (a build-dialect row) is left alone. That
the citing block **equals** the `acsl` block is test (f) of C-V12
(*Proposals of step 3*): C-V14 and C-V15 do not compare it, C-V12 does,
for every block that cites the row (a file of the overlay, the file a patch
leaves as C-V10 reads it, an insertion block), not the first only; a citing
annotation left open fails.

- **Which statement.** A statement contract is attached to the `asm`
  statement that follows it, white space only between; any other
  annotation (a value fact, `//@ admit …;`, its own row) to the `asm`
  statement that ends directly before it.
- **A statement contract on an `asm` statement is `assigns` only**, in the
  default behaviour: WP 34.0 reads only the `assigns` of a statement
  contract on an `asm` statement, so an `ensures` there is never a
  hypothesis and a `requires` never a goal. A statement contract anywhere
  else is skipped by WP and fails C-V14.
- **The statement compared** with the row's `c` block is the overlay's,
  with one normalisation for both sides: every run of white space, inside
  strings too, becomes one space, and the ends are trimmed. The clobbers
  are part of it. A `"memory"` clobber asks the contract to name at least
  one memory location (a term with `*`, `->` or `[`, or a global variable).
- **Placement.** A contract is directly before its statement: a patch line,
  or, when a macro builds the statement, an insertion whose anchor holds
  the whole statement (a value fact: `at=after`, the same anchor).
- **One construct per row**: the key of a row is its `c` and `acsl` blocks.

**C-V15 and the callees.** Each `annot:missing-spec` warning of a log
(either "Neither code nor specification for function `<f>`, generating
default `<clauses>`" or "Neither code nor explicit `<clauses>` for function
`<f>`, generating default clauses…", read with its continuation lines up to
the next line that starts with `[`, white space normalised) whose `<f>`
occurs as a word in the text of the row fails, whatever its clause list.
The repair is a complete contract on the declaration of `<f>` (a source
patch: the declaration must already be in the sources) that cites a row:
`stub` for an ordinary function outside the scope, `compiler` for a builtin
or a function written in assembly. **A function contract under a stub or
compiler row has explicit `assigns` (with its `\from`), `exits` and
`terminates` clauses in its default behaviour**: otherwise Frama-C
generates `exits \false` and `terminates \true` for a body-less callee and
WP uses them for the caller. An overlay file never declares a function
(the overlay invents no prototype); a builtin that no file of the sources
declares has no row: its route is a Frama-C patch that declares and types
it. A function called through a macro whose definition is in no file read
is no word of the text: the Phase-0 audit lists every `missing-spec`
warning of each unit, so a person sees it once. Under a machdep that is
not a GCC one a generic `__atomic_<op>` call is renamed to
`__atomic_<op>_<n>`, the name the warning gives: it is attributed to a row
whose text holds `__atomic_<op>`.

**Builtins Frama-C knows.** A builtin Frama-C 34.0 declares itself (its
builtin tables, the special builtins, the `Frama_C_*` builtins) gets
generated clauses and **no** `missing-spec` warning. C-V15 reads them in
the verified print of each recipe log of the row, the AST Frama-C
elaborated: macros and token pasting expanded, ghost code and `calls`
clauses included, a generic `__sync_*` call renamed to its typed instance;
string literals are left out, comments are read (a builtin is printed as
`/* compiler builtin: … */`). A log with a record and no verified print
fails. The evidence that a written contract reached such a builtin is the
run's: under Frama-C patch 0019 a builtin whose clauses are generated gets
the `annot:missing-spec` warning, so a warning of a log of the row on a
builtin name of the print fails (the print shows no contract of a builtin,
and the source cannot say whether the preprocessor kept a declaration).
The name also needs a row: a file read declares it under a function
contract that cites a `compiler` row. The warning is evidence only from
a Frama-C of the project's patch set: a record whose `fc-patches` stamp
is absent or is not the project's patch-set digest is a line (the gate
fails it too), and C-V8 fails a `tool_identity` whose `+awp-patches-`
digits are not that digest's first 12; a patch set without a
`0019-*.patch` is a line. The names are the data
file `bin/cc-builtins.txt` (name, kind, the `file:line` of the 34.0
sources): kinds `table`, `prefix` (every name that starts with
`__builtin_` or `Frama_C_`) and `variadic` (the `va_*` builtins the
variadic translation removes; one left in the print is a line) need the
row; `generic` (a generic `__sync_*` name, never called) and `instance`
(its typed instances: a variadic prototype of one is accepted and its
contract used, but the source calls another name, so the rule accepts
none; the repair is code that calls a function with a contract, or a
Frama-C patch) are lines whatever the source holds; `elaborated` (the frontend
leaves no call: `__builtin_expect`, `__builtin_constant_p`,
`__builtin_offsetof`, the overflow builtins of patch 0016, …), `libc`
(declared with a contract in the shipped libc; a clause it lacks gets the
warning above) and `type` do not. The attribute `FC_BUILTIN`, under any
leading and trailing underscores (the print spells it `__FC_BUILTIN__`),
fails in the print, in a file read and in an insertion block: it silences
the warning for any function. A list that cannot be read is a line.

**What rule 5 does not see.** The print is the whole unit, so a builtin a
function outside the row uses is a line of the row too. The row a contract
cites is found by name; that it is the contract Frama-C used is C-V12
test (f).

**Limits of the declaration rule.** It needs `source_dir`: with none in
`toe.json`, or a path that is not a directory, a function the overlay
declares is a line. It reads declarations, not definitions, and does not
see a declaration through a function typedef (`fn_t __builtin_foo;`; the
builtin rule still sees the name in the print). A stub or compiler contract's `assigns`
has its `\from` (`assigns \nothing` needs none).

**Migration.** Both rules are WARN, FAIL with `--callees`, as C-V10 and
C-V11. An existing stub contract with an `assigns` only gets the WARN of
C-V15 and must gain `exits` and `terminates` before `--callees` is on.

**Unfinished or inconsistent.** A `FAIL C-V5 catalogue T<n>: OPEN` line is
unfinished work: it stands until step 3 is DONE. Every other `FAIL` line is
an inconsistency of the records, and is repaired before any other work of
the cycle. `bin/cc-lint.sh --state PREFIX` prints the same split in one
line: `overlay: PREFIX-acsl consistent`, or `overlay: PREFIX-acsl
INCONSISTENT <rule>:<count> …`, which leaves the `OPEN` rows out.

A format is changed here and in `bin/cc-lint.sh` together.

## Fresh allocations (C-V13)

(`design/wp-allocation-freshness.md`; the forms are in
`model-acsl-sl/references/obligation-kinds.md`, *A fresh allocation*.)
WP 34.0 has no allocation model: `\fresh` is not translated, an
`allocates` or `frees` clause on a callee makes every call "assigns
everything", and a callee's result gets no new base. Until it has one, the
trust in an allocation is one row of kind `allocator` per allocator
function, accepted once by a person, and a fixed instance at each call
site, whose `check` WP proves. The kind is reserved (C-V12) until the
reproducer is in the SDK; the rule ships first, so that no allocation is
trusted in another form meanwhile.

**What is read.** Parts 2 to 5 read the print of each banked run,
`<log>.print.c`, verified as C-V15 rule 5 reads it (*The outputs,
verified*): what Frama-C elaborated after the preprocessing (a macro in an
annotation expanded), with the ghost code, the insertions and every
contract of a function merged on its one declaration. A recipe log of a
`PROVEN` or `CONFORMS` row with a record and no verified print fails (a
log with no run record, in an overlay with no row of kind `allocator`, is
WARN, FAIL with `--callees`, as C-V18 reads it; such a log's run has no
print, so the contradictory pair of part 3 and the freshness admits of
part 4 FAIL in its source text). The print is read in the spelling of the
source (its Unicode logic symbols as ASCII, the `;` after a code
annotation, `assigns X; assigns X \from Y;` as one clause, `\old(p)` of a
formal as `p`). The symbols are the whole table of the printer of Frama-C
32.1 (`≤` `≥` `≡` `≢` `∧` `∨` `¬` `⇒` `⇔`, `⊻` for `^^`, `∈` for `\in`, `∀`
`∃`, `𝔹` `ℤ` `ℝ`, `π` for `\pi`); another character left in an annotation
fails in an overlay with an allocator row or a freshness fact, and is no
finding in any other. The print holds no comment: the `// tcb:` citations
are read in the text of *Callees* (the overlay's files, the text the
patches leave, the pristine files read, a function that an insertion file
names in the verified `<log>.ins.c` of a banked row, the insertion blocks;
never `probes/`) and bound to the print: the allocator's contract by its
name, an instance by its function and label (`fresh_AL<k>_<i>` cited
`AL<k>` alone in the source; an admit of the source that cites `AL<k>` is
an instance of the print of every run that defines its function). What
cannot be bound fails. The same source text is read for parts 2 to 5 as
an early warning (WARN `early, in the source text …`); an instance of a
function that no banked run defines is read there only (WARN). Part 6
reads the WP reports (*The WP report of a row*). Strings and plain
comments are blanked; preprocessor lines are kept, so a directive in a
window breaks it. `--state` does not read C-V13 (it has no C reader); it
reads the reserve of the kind (C-V12).

1. **The row.** Its `statement` is the fixed form (one function, its
   parameters as names, the size expression, the optional zero-size and
   zeroed sentences, the fixed sentences on returning and on released
   blocks), its id `AL<k>`, its function not an outline key (the
   outline's `fun` keys minus the excluded names); an outline that cannot
   be read fails.
2. **The allocator's contract**, as printed (every contract of every
   declaration of the function, merged), is on a prototype (not a
   definition) and holds `terminates \true;`, `assigns \result \from <the
   row's parameters>;` (or `assigns \nothing;`), `exits \false;`, each
   once; at most the validity `ensures` (typed for a typed result, its
   cell count exactly the row's size in cells of the pointed type, the
   size written `<cells> * sizeof(<type>)`, the reverse, or
   `sizeof(<type>)`, the product at the top; for `void *` the `char` view
   over the row's size; the size and the bounds read as expressions of C,
   with its precedence, over `?:`, `<<` `>>`, `+` `-`, `*` `/` `%`, unary
   `-` `+`, parentheses, `sizeof(T)`, names and integers, and compared as
   normalised trees; what the reader does not take fails)
   and, for a zeroing row, the content `ensures` (the same count); nothing
   else (no `requires`, behaviour, `allocates`, `frees`). In the source,
   the clauses are written in the order `terminates`, `assigns`, `exits`,
   `ensures`; each clause of a contract read on a declaration of the
   function cites the row and no other, one such contract at least, and a
   contract on a declaration that names the function but is not read as
   its prototype fails. The prototype's parameter names are the row's.
3. **No freshness `ensures`.** An `ensures` of a contract that is not the
   contract of an outline key (a prototype in any spelling, or a
   definition whose body is not proved against a model contract; a
   contract on a declaration of a key in the print that defines it is the
   key's; in the source text these skips hold only for the early WARN:
   with no verified print every contract of the source is read, a key's
   definition included, the preprocessor alone deciding what is a
   definition) that
   holds `\result` and one of `\separated`, `\fresh`, `\allocable`,
   `\freeable`, `\dangling`, a `\base_addr`, or a `\valid` or `\valid_read`
   under `\old`, under `\at` or with a label other than `Here` and `Post`.
   FAIL when the same contract also ensures a clause that holds `\result`
   and a `\valid` or `\valid_read` read in the post-state (`\let r =
   \result;` and `\at(…, Post)` included: the pair is expected to be
   contradictory; in the source text, FAIL when a recipe log of a banked
   row has no verified print, else an early WARN); otherwise WARN, FAIL
   with `--callees` (the migration of
   `design/step3-decisions.md` Q6). The print does not hold the contracts of
   Frama-C's own library (it prints `#include "stdlib.h"` in their place):
   a library `\fresh` is not read; a copy of one in the files read is.
   The reason: WP 34.0 translates neither `\fresh` nor `allocates` (a call
   to the libc's `malloc` assigns everything; where the contract has no
   `allocates`, as `realpath`'s, the `\fresh` clause alone is refused), so a library freshness
   clause reaches no proof; this rests on a reading of WP's source until
   the libc case of SDK test 18 of the spec measures it. The limit ends
   when WP gains an allocation model that uses `\fresh`; that change also
   decides about `\freeable(\result)` (`realloc`, `reallocarray`) and the
   `allocates` clauses without `\fresh` (about 30 functions). Meanwhile each
   call a print shows to a libc function whose contract holds `\fresh`
   (the table `AL_LIBC_FRESH`, from 34.0's `share/libc/`) is an INFO line,
   no WARN or FAIL.
4. **An instance cites an allocator row.** An `admit` (anywhere, a global
   annotation and an annotation nested in a ghost included) that holds
   `\separated`, `\fresh`, `\allocable`, `\freeable`, `\dangling` or any
   `\base_addr` (every comparison of bases: `!=`, `!(… == …)`, `… == … ==>
   \false`, either side), or that follows, in the same function, a call to
   an allocator of a row and names the variable the call's result is
   stored in, is an instance: `admit fresh_AL<k>_<i>: …`, citing the row
   `AL<k>` alone. An admit nested in a ghost is never one. In the source
   text, a freshness admit that cites another row (or none) fails, the
   citation being read there only.
5. **The window.** An `admit` labelled or cited as an instance is in a run
   of admits that directly follows a call statement (`L = f(args);`, `T *L
   = f(args);`, a cast of the call allowed; one statement, no label, no
   directive), preceded directly by a run of checks `check
   live_AL<k>_<i>: \valid_read(o_AL<k>_<i>);`, preceded directly by a run of
   ghosts each declaring one `T *o_AL<k>_<i> = obj;`, as many of each, in
   the same order, one annotation per check and per admit; `f` is the
   row's function (in the source, no macro); each admit is `admit
   fresh_AL<k>_<i>: L != \null ==> \base_addr(L) != \base_addr(o_AL<k>_<i>);`;
   `L` is `x` or `x->m`, `x` declared in the function as a local or a
   formal and whose address the function's text does not take (`&x` after
   a cast included); `obj` is a pointer to an object, not `void *`, with no
   call, assignment or comma, and not `&x` of a local whose address the C
   does not take; an index `<k>_<i>` once per function text; no other
   annotation of the function names `live_AL<k>` or `fresh_AL<k>`.
6. **The checks are proved.** For each catalogue row `PROVEN` or
   `CONFORMS`, and each function of a verdict row naming it that holds an
   instance, the bound WP report of the row's recipe log for that function
   records `live_AL<k>_<i>` as passed (the exact property
   `<function>_check_<label>` on Frama-C 32.1, the spelling SDK test 15
   pins for 34.0). A `TOOL-LIMIT` row's report is bound to no run: the
   function's checks are shown by a `PROVEN` or `CONFORMS` row that names
   it, else the `TOOL-LIMIT` row fails. A function with an instance that
   no such row names: WARN.

**The limit.** The rule reads the printed text. A freshness fact in a form
it does not know is not found: `\result != p`, a predicate or logic
function defined elsewhere that holds one, a fact in an `axiomatic` block
or an `axiom`, a block returned through an out-parameter. C-V10 still asks
such a clause to cite a row. The review of a stub (step 3 review, Gate Φ)
stands behind the rule for those forms.

## Configuration requirements (C-V19)

(`design/configuration-requirements.md`.) A runtime switch (a module
parameter, a sysctl, a boot option, a field of a configuration file) under
which the code does less can make a property hold for some of its values
only. A restriction of such a switch is an **assumption on the
environment**: only a person, or the intent a person approved, puts it into
the evaluation, and it reaches the Security Target and the guidance.

**The register** `PREFIX-acsl/configuration.tsv`, written in the Phase-0
audit (`frama-c-monitoring/references/phase0-audit.md`), tab-separated:

```
object	time	set_by	default	where	evaluated
```

| Column | Content |
|---|---|
| `object` | a C identifier (a global or a macro); `struct <tag>.<member>` for a field of every object of that type, optionally `&<mask>` (a macro or a literal) for a bit of a flags word; or `<function>()` for an accessor, a function whose result is the switch's value |
| `time` | `build` (the compilation fixes it: a `-D`, a symbol of the build's configuration, an enumerator, a `const` object with an initialiser) or `runtime` (otherwise, even when read once at start) |
| `set_by` | how the operator sets it, by the name the operator sees |
| `default` | the value of the shipped configuration, or `-` |
| `where` | `<file>:<line>` of the definition relative to `DIR/` (for an accessor, its definition or its declaration); `pp-args.tsv:<line>` (or, before `bin/cc-insert.sh run`, `verify.sh:<line>`) of the overlay for an object only a `-D` defines |
| `evaluated` | `runtime`: `all`, or the ids of the configuration rows that restrict it, one space between; `build`: `-` |

Every value of a runtime object is evaluated until a person says otherwise
(`all`). **A configuration row** of `tcb.tsv` (kind `configuration`,
`IRREDUCIBLE`) has one of two statements, and names its object by its
`set_by` name only, never by its C identifier:

- depth format 2, from the intent only: `I<k> (A<n>): the operator keeps
  <set_by> at <values>.` It needs no proposal: C-V12 accepts it when `I<k>`
  is an assumption row of `ABSTRACTIONS.tsv` of source `A<n>`, the typed
  file holds its `abstraction I<k> ok` line, `A<n>` is a line of the
  architecture of record, and every catalogue row whose `tcb` cell names it
  is the row of a theorem of a `P<m>` of the `rests` list of `I<k>`. An
  `H10.<n>` alone never accepts a configuration row in depth format 2, and
  `accepted` of class `configuration` does not exist there (C-C17).
- depth format 1 and legacy, under a current `H10.<n>` of class
  `configuration` whose sheet's `Statement` is the cell: `The operator keeps
  <set_by> at <values>. For another value this evaluation claims nothing
  about <catalogue ids>.`

**Rule C-V19** (`--overlay PREFIX-acsl --model PREFIX-formal`, FAIL):

- **R, the register.** The header and the cell counts; `time` `build` or
  `runtime`; `object` of a form above and unique; `set_by` not `-`. The
  line `where` names exists and holds the identifier (a field: the member
  inside the definition of `struct <tag>`). A `build` row's line is an
  object-like `#define` of it whose replacement is a constant (numbers,
  operators, casts to arithmetic types, other build objects), an
  enumerator, a `const` definition with an initialiser at file scope (or
  `static`; `const` qualifying the object, not a pointee; `=` not `==`;
  one declaration) or a `-D` of it, else `not build-time`; its `evaluated`
  is `-`. **In every verified print** of the campaign a `build` object is
  absent (a macro), an enumerator never assigned, or a `const` object of
  arithmetic or enum type defined in the unit with a constant initialiser,
  whose address is never taken (in the code or in an annotation) and which
  is never written; anything else fails. Each id of
  a `runtime` row's `evaluated` cell is a configuration row C-V12 accepts;
  each configuration row is named by exactly one `evaluated` cell; its
  statement says `the operator keeps <set_by> at …` and does not name the C
  identifier (unless `set_by` holds it). No register: `WARN C-V19 no
  configuration register`, FAIL once `tcb.tsv` holds a configuration row or
  `DECISIONS.md` an `H10.<n>` of class `configuration`.
- **Where the clauses are read: the print of the run** (maintainer ruling,
  implementation review 1). A source scan cannot be made complete (a macro
  that is a clause's first word or the whole clause, a `-D` whose value
  names the switch, a force-included header, a file under `probes/`, ghost
  code, an insertion). So C-V19 reads the clauses in `<log>.print.c` of the
  run of each `PROVEN` or `CONFORMS` row, verified as C-V15 rule 5 reads it
  (the print-sha256 of the `cc-out:` line of the last record of a log
  C-V18 accepts): what Frama-C elaborated after the preprocessing. **A
  banked row one of whose recipe logs has no verified print fails C-V19**
  once the register has a row: **a campaign that does not bank through
  `bin/cc-insert.sh run` fails C-V19 once it has a register**. The source scan of
  the files read stays, as early `WARN` lines (`(the source, before the
  run)`), and gives the citations.
- **The citation of a printed clause.** The print drops the comments, so a
  clause of the print is bound to the citations (`// tcb: <id>`) of the
  annotations of the files read (C-V10's files and the insertion files;
  a citation in a file under `probes/` or `decisions/` binds no clause of
  a banked print) **with the same owner**: the contract
  of a function by the function's name (a source contract whose
  declaration holds more than one declarator, or a declarator the rule
  cannot name, fails: `int (f)(void)` is read as `f`, `int (*f(void))(void)`
  as `f`; only attributes and an asm label may follow the parameter list,
  so a macro word or call after it, `int f(void) cold;`, fails); an annotation in a body, an insertion
  block, by the function (only the citations of the body's annotations
  the source scan reads as restricting count: a clause whose first word is
  not on the positive list, ghost code); a global annotation by the name
  it declares (an axiom also by its axiomatic block). A printed clause
  that restricts with no source annotation of its owner (a name a macro
  made, a nested ghost declaration) fails: its citation cannot be read. In
  the print, while the register holds a runtime object, a contract whose
  declarator cannot be named (`int (*f(void))[2]`) fails, and so does
  a restricting annotation inside a definition that cannot be named. The
  binding is per owner: one citation in a contract covers every clause of
  it, one citation in a body every restricting annotation of it (Gate Φ
  check 4 reads them all). Each bound clause prints
  `INFO C-V19 <print>:<line>: <what> restricts <object> under <ids>`.
- **N, names.** A clause names an object when its text, with each logic
  name replaced by its definition (`predicate`, `logic`, `inductive`,
  `lemma`, `axiom`, logic `type`; a name declared in an `axiomatic` block
  by the whole block), transitively, holds the identifier as a word (in the
  source scan each macro and each `-D` word is replaced too; in the print
  nothing is left to replace; a `\let` is part of the clause); a field when
  it holds `.<member>` or `-><member>` (an over-approximation); an accessor
  when it holds the function's name.
- **The clauses** (read on the print, first word as printed). A clause
  restricts unless its first word is on a positive list: of a contract on
  the definition of an outline key that the print defines, `ensures`,
  `assigns`, `exits`, `breaks`, `continues`,
  `returns`, `decreases`, `complete`, `disjoint`, `check` (`terminates`
  is not on it: it is a hypothesis of the termination goals; nor are
  `allocates` and `frees`, for which WP generates no goal, and `loop
  allocates`, `loop frees` restrict the same way);
  of a statement annotation, `assert`, `check`, `loop`, `invariant`,
  `calls` and the same (`calls` is proved: WP gives a bound call a
  `call_point` goal, Frama-C patch 0008, and a call it does not bind uses
  no contract; a `calls` that names a function other than the real target
  passes the lint and leaves that goal unproved: WP catches it, not the
  lint); of a global annotation, the definitions `predicate`, `logic`,
  `inductive` (read through the closure) and `check`. Any other word
  restricts (`requires`, `admit`, a `requires` of a statement contract,
  `global`, `type`, `axiom`, `lemma`, `terminates`, an unknown word); a
  `terminates` other than `terminates \true` of a proved contract names
  every runtime object of the function's body (`terminates \false` over a
  loop under a branch on the switch is partial correctness of that
  branch). The lists hold for the goals the run generates. **`no_wp`**:
  WP generates no goal for a property one of whose labels is `no_wp`
  (`ensures no_wp: …`, `assert A: no_wp: …`, a callee's `requires no_wp:
  …`, whose precondition goal no call site gets), nor for a function or
  a behaviour named `no_wp`, on any run: a print that holds one proves
  nothing for C-V19 (every function read as left out, below), and the
  line names it (the exit is to remove it). **A run that selects goals**
  (the options of `cc-run-options.txt` whose reason says they select:
  `-wp-fct`, `-wp-skip-fct`, `-wp-bhv`, `-wp-prop`, compared by name, so a
  resource option such as `-wp-fct-timeout` is none): `-wp-fct=<names>`
  and `-wp-skip-fct` select by function name; a function they leave out
  proves nothing: its contract is read as assumed, each clause of its
  body as restricting, and a banked row whose reach holds it fails as
  soon as any function of that reach reads a runtime object, whether or
  not the left-out function reads one itself (`if (allow_reopen) mid();`
  with `mid` a loop that does not end): its termination, its `exits` and
  the preconditions of its calls back its callers' proof and are
  hypotheses no clause of the print shows. The line names the function;
  the exit is to name it in `-wp-fct`. A reach the rule cannot follow (a
  call through a pointer) is every function of the print. A definition is
  named through its declarator (`int (*f(void))(void)` is `f`); one the
  rule still cannot name (`int (*f(void))[2] { … }`) is, under a
  selection, a left-out member of the whole print whose body is read: it
  fails the row, the line names its print line, and the exit is a run
  without the selection. A brace at depth 0 with no name is read by the
  end of its head: one that holds `=` at depth 0 is an initialiser (a
  compound literal included), one that
  ends with `struct`, `union` or `enum` or their tag a type body, and any
  other is a definition the rule cannot name. A `calls` annotation that
  lists a function the print does not declare, or a reach that meets a
  function with no named body while the print holds an unnamed
  definition, is the whole print. Under `-wp-fct`
  or `-wp-skip-fct` WP generates no goal for any lemma (`cfgGenerator.ml`:
  lemmas are proved only when no function or behaviour is selected): its
  lemmas are hypotheses. No false pass follows: a lemma that names a
  runtime object restricts on every run, and one that names none is an
  axiom of that run, a class the rule does not read.
  **Any `-wp-prop` or `-wp-bhv` value proves nothing for C-V19**: WP then
  drops goals that are no clause of the print (termination, the
  preconditions of the call sites, the default behaviour's goals), so
  every function of the print is read as left out. A value the rule
  cannot read selects nothing too. The line says `the run selects goals
  with <options>, …: the exit is a run without that selection, or one
  that names the function (…), never a configuration row`. The
  authoritative reading is the goals present in the run's bound WP
  report: the report is now bound (`wp-json-sha256=` on the `cc-out:`
  line, *The WP report of a row*, which C-V13 reads), and the reading of
  its goals by C-V19, where a clause with no goal in the report
  restricts, is a follow-up. Every clause of a
  contract that is not on the definition of an outline key restricts, and
  **names every runtime object of its function**: those its definition
  names in the print and in the files read (with the macros), and the
  object of a register row `<function>()`. A statement annotation that
  restricts names every runtime object its function's body reads (an
  `admit \false` under a branch on the switch names nothing itself). So
  does **ghost code in a body** (the statements of a ghost block, nested
  annotations aside) that is not plain (a loop, a `goto`, a call, a nested
  annotation) or that reads a runtime object: a ghost loop that does not
  end under a branch on the switch cuts its paths. A clause nested in a
  ghost declaration at file scope restricts. An
  `assumes` that names a runtime object is no FAIL by itself, but its
  contract holds `complete behaviors` (no names, or every behaviour's
  name), and the line `INFO C-V19 <print>:<line>: behaviours on <object>`
  is printed for Gate Φ. A restricting clause that names a runtime object
  cites a row.
- **The citation.** The cited row is of kind `configuration` (`not a
  configuration row` otherwise; for an annotation of a body, which binds
  to every citation of the body, a row of another kind is not counted), in
  the `evaluated` cell of each object the clause names (and every cited
  row in that of an object it names).
- **Coverage is transitive** (maintainer ruling, implementation review 1).
  A banked row rests on the restricting clauses of the print of its run
  that it can reach: every global annotation, and the contracts and
  bodies of the functions of its verdict rows and of every function their
  bodies name, transitively (the whole print when a body calls through a
  pointer or calls a name the print does not declare, or when the row
  names no function). A cast is not a call: a parenthesised group of type
  words, `struct`/`union`/`enum` tags, typedef names of the print,
  qualifiers and `*` before `(` is read as a cast, unless it starts with
  `*` or a name follows a `*` in it (`(*name)(x)` is a call through a
  pointer, also when `name` is a typedef name a local shadows) (`(struct t *)((void
  *)0)`, `(int)((unsigned int)x + 0U)`). A call through a pointer
  (`(*fp)(x)`, `ops[0](x)`, `s->f(x)`, `s.f(x)`, a name that is not a
  function of the print) widens the reach to the whole print and prints
  `INFO C-V19 catalogue <id>: <print>: the proof rests on every function
  of the print (<function>: <why>: <expression>)`; the exit is a `calls
  f, g;` annotation right before the statement, which WP checks and which
  the reach follows. A statement with more than one `calls` annotation
  widens the reach to the whole print, with the same INFO line naming the
  statement: Frama-C 32.1 (`dyncall.ml`) keeps one of their lists by visit
  order, so the rule cannot know which one WP binds. A `(` after a parenthesised group the rule cannot
  classify widens the reach the same way (fail closed). The printed forms
  were checked on a Frama-C 32.1 print: a cast prints `(<type>)` then its
  operand, parenthesised when compound (`(struct t *)0`, `(int)((u32)(x +
  1))`); every call through a pointer prints `(*e)(args)` (`(*fp)(t)`,
  `(*(ops[0]))(t)`, `(*(t->f))(t)`), so it is read by its `*`; a `calls`
  annotation prints before a block `{ /* sequence */ … }` that holds the
  call, and covers that block only; an address is `& f`. Each configuration row such a clause cites is in the
  row's `tcb` cell and **covers** it: in depth format 2 the row's theorem
  is that of a `P<n>` of the `rests` of its `I<k>`, in format 1 and legacy
  the row's id is among the catalogue ids of its statement (`not covered
  by <id>`: a new property is a new proposal). The same cover holds for
  every catalogue row whose `tcb` cell names a configuration row.
- **The options**, when the register has a `runtime` row: no `-main` in
  `verify.sh` or in a `cmd` of `oracles.wp` (`-main` never banks;
  `-lib-entry` is the only entry option), no `-D` (or `--define-macro`) of
  a runtime object, and no `-D` whose value names one, in `pp-args.tsv`,
  `verify.sh` or `oracles.wp`; a `cmd` that is not a string fails (it
  cannot be read). A `#define` of a runtime object's name in a file read
  fails. All are read in every campaign (the stricter reading of the
  specification, which reads `verify.sh` and `oracles.wp` before
  `bin/cc-insert.sh run` only). A campaign that does not bank through
  `bin/cc-insert.sh run` fails C-V19 once it has a register (no verified
  print).

**What it does not see**, and Gate Φ checks: an alias (`*p` where `p`
points to the switch), a ghost variable that mirrors it through a function
the register lacks, a restriction of the state the switch controls instead
of the switch, an accessor whose definition no file read holds and that
the register lacks, a command `verify.sh` runs indirectly, an object
missing from the register, a ghost variable set by a plain ghost
assignment under a branch on the switch and restricted by a clause on the
ghost (`if (allow_reopen) { /*@ ghost g = 1; */ } chk();` with an assumed
`ensures g == 0;` on `chk`), and **a restriction one call away**: a clause
that names no object and cuts the paths of a branch on the switch in a
callee (an assumed `ensures \false`, an `admit \false` in the callee's
body; `if (allow_reopen) never();`). For that last class C-V19 prints
`WARN C-V19 <print>: <f> reads a runtime object of the register and calls
<g>: …` when a function whose body reads a runtime object calls a function
whose assumed contract holds a constant-false `ensures` (`\false`, `1 ==
0`, `0`, a predicate of no parameter defined so) or whose body holds an
`admit`, a `\false` or ghost code that is not plain. It reads these
literal forms only, one call deep, and does not decide which branch the
call is under: the auditor reads every assumed contract and every ghost
assignment under a branch on the switch whether or not a WARN line names
them. `bin/cc-lint.sh --state` reads the rule too (the
prints, not the early warnings), so the state counts its FAIL lines.
**Known false positives**: a `requires` on a runtime object of an internal
function whose callers test the switch (state the cases as behaviours
instead); an unrelated clause of an assumed contract of a function that
reads a switch (move the contract to the definition, or make the function
an outline key); a statement `requires`, any restricting statement
annotation or ghost code that is not plain or reads a runtime object, in
a body that reads a switch (move the clause to a proved form: an
`assert`, a `loop` clause, plain ghost code that reads no runtime object;
or cite the configuration row when the clause does restrict the switch);
a call through a pointer that widens the reach (a `calls` annotation); a
clause of a function, a behaviour or a property that the run's goal
selection leaves out, or of any function under a `-wp-prop` or `-wp-bhv` run (a run of the unit without the selection, or one
that selects it; a `-wp-fct` run per function banks each function's row
by the run that names it); a `terminates` other than `\true` in a body
that reads a switch (prove termination, `terminates \true`); a contract
on a declaration with a macro word or call after its parameter list
(write the contract on a declaration without it). The exit is never a configuration proposal written to
silence the line: a proposal is for a property that does not hold for
some value. The FAIL stands until then.

**The pending form.** When a row cannot be proved for some value, step 3
keeps the honest contract, the verdict row `RESIDUE(B)` with `waits:
H10.<n>` at the end of its `notes`, the catalogue row `OPEN` with its
`evidence` unchanged, and writes the proposal `H10.<n>` of class
`configuration` with its sheet `PREFIX-acsl/decisions/H10.<n>.md`
(`design/step3-decisions.md` §3.3). No gap document is written for the rows
while it is pending (C-C17 fails an `L#` row on a gap whose document names
an undecided `H10.<n>`).

**Gate Φ** (the fidelity auditor, on `<log>.print.c` of the banked run)
checks: (1) each `INFO C-V19` contract that transcribes a property: every
behaviour carries it, or the contract that holds the `assumes` of those
that carry it cites a configuration row (for a helper that transcribes nothing, its callers'
contracts); (2) no configuration object the code reads on the path of a
transcribed property is missing from the register, and none registered
`build` is set at run time; (3) no alias, ghost mirror, restriction of the
controlled state or unregistered accessor stands for a restriction, and no
callee reached under a branch on the switch holds an assumed `ensures
\false`, an `admit \false` or another clause that cuts the branch's paths
(each `WARN C-V19 … calls <g>` line is decided here; the auditor reads
every assumed contract and every ghost assignment under a branch on the
switch, and every `terminates` of a function whose body reads the switch:
partial correctness over a loop under that branch is a restriction); (4)
the binding of a configuration row says no more than its `A<n>` line or
its sheet's statement, and each citing clause is no stronger than its
values: every restricting clause of the owner, in the print (for a
contract, every clause of that contract; for a body, every annotation of
the body and of its insertion blocks), which the citation covers; (5) format 1 and legacy: a clause citing an accepted configuration
row is not a hypothesis added to the model contract, every other is
checked as before. `phi-canary.py` seeds each case (`one-behaviour`,
`unregistered-switch`, `runtime-as-build`, `aliased-switch`,
`ghost-mirror`, `controlled-state`, `unregistered-accessor`,
`wider-binding`, `wider-than-source`, `extra-hypothesis`, `dead-branch`,
`ghost-branch`).

## Members and the frame

For a model of the depth format (`config/skills/cleanroom-sl/references/model-authoring.md`,
*The two layers*). The row of the `theorem` of a `PROPERTIES.tsv` row is
never K6: for an `invariant` row it is K2, its `unit` the unit that declares
the ghost state; for a `law` row K1 or K4 (C-V9 fails another kind, so rule
1 cannot be left by re-kinding the row). The `excludes` theorem of an
invariant row is about the model alone and may be of any kind, K6
included.

**Member rows.** When the K2 row of an invariant is taken up, each member
of its system gets one row (grade `def`, kind K2, the contract's name; C-V9
fails a member row of another kind or grade), from
the `members` lines of `bin/cc-lint.sh --depth PREFIX`; its ACSL transcribes
`InitCall`, `RefinesCall` or `WritesCall`. A system that no `thm` invariant
covers adds no row.

**The frame row**, one per system (grade `def`, kind K2, the `System`
value's name), and three files under `PREFIX-acsl/frame/`:

`<system>.footprint`, the ghost variables (at least one `ghost` line), at
least one real field they mirror, and the names of the two predicates:

```
system <qualified name of the System value>
ghost <ghost variable>
field <struct>.<member>
link <ACSL predicate, one label>
frame <ACSL predicate, two labels>
```

`<system>.h`, the overlay header that declares the two predicates (the
*link*: the ghost state equals its abstraction of the real fields; the
*frame*: the link holds after, and the ghost state is unchanged) and makes
the footprint's struct types complete in every unit that uses it.

`<system>.tsv`, one line per function of the scope that is not excluded:

```
function	how	callers	evidence
```

`how`: `member`, `link`, `assumed`. `callers`: `verified` or `entry` on a
`member` line, `-` otherwise. `evidence`: the recipe log of the proof, a
path to a file that exists (relative to `DIR/`), or `-` for `assumed` (and
only there). A `link` function is `VERIFIED` with the frame predicate
as a postcondition under the link as a precondition, its verdict row naming
the frame row. A `member` is `entry` when it can be entered from elsewhere
than a `member` or `link` function (a public entry point, a callback, an
`assumed` caller). The frame row is `CONFORMS` when the file covers every
function; its `tcb` cell names a row of kind `frame` when any line is
`assumed` ("`<n>` functions are assumed not to write the footprint of
`<system>`") and a row of kind `other` when any member is `entry` ("the
members of `<system>` are entered only when its link and invariant hold").
`PROVEN` for the invariant then means proved under the named assumptions.

**Why a proved postcondition and not a reading of `assigns`.** A clause
`assigns *p` says nothing of where `p` points; a member may return a
pointer into the state; a unit where the struct is incomplete can still
write it through a helper. The example under
`cc7-sl/references/skeleton/depth/frame-example/` (a member that returns
`&n->term`, a helper `util_clear(int *p)` with `assigns *p`, a caller
`other_reset(n)` that passes one to the other) looks clean by its `assigns`
clauses while the state is written; with the frame predicate, `util_clear`
is proved only with `requires \separated(p, &g_node->term)`, and
`other_reset` then fails on exactly that precondition at the call. There is
no scan of what a unit can name: an `assumed` line is the honest form of
that trust.

**Gate Φ** checks what the linter cannot read: the footprint lists every
ghost and every mirrored field; each member's contract transcribes its
form; each `link` function's contract holds the frame predicate; the
`entry` cells agree with the call graph (stored beside the frame file, from
Frama-C). `phi-canary.py frame` holds the two case classes of the frame.

### A model of depth format 2

(`config/skills/cleanroom-sl/references/model-authoring.md`, *Depth format
2*.)

- **`performs` is a member form.** A `performs` contract of a system is one
  of its members for the member rows and for C-V9, like `establishes`,
  `refines` and `writes`; its ACSL transcribes `PerformsCall`: the ghost run
  always, and the relation under `pre`. A `relates` contract is no member:
  its row transcribes `RelatesCall`.
- **Each assumption and each `input` row of `ABSTRACTIONS.tsv` has a row of
  `tcb.tsv`**: the assumption `I<n>`, or the input (`<system>.<constructor>`
  or the field), bound to what the C observes (the value the C reads where
  the model has its input), cited in the `tcb` cell of the rows that rest on
  it (the `rests` list of its `abstraction` line in the typed file).
- **The order of work.** The keys of the `differs` rows of `RELIES.tsv`
  first, then the keys of its other rows, then the `performs` members, then
  the rest as before: a `differs` row waits for what the C does, and that is
  what step 3 finds out (`cleanroom-sl/references/barrier.md`, *A `differs`
  row in step 3*).
- **A `differs` row against an invariant needs no rule of its own.** Its key
  is no member, so by the frame rule above it is a `link` function of that
  system, and its frame proof fails where the C does what the entry says:
  the frame row is not `CONFORMS`, and C-V9 already keeps the invariant from
  `PROVEN`. The exit is the table of *A `differs` row in step 3*. No other
  `how` value is added.

## Callees

Two rules, C-V10 and C-V11, for a model of every depth format and both
languages: a row of step 3 waits for the functions its proof names. **No
rule recognises a stub.** Frama-C proves a caller over a ghost lemma
function, over ghost code that does not terminate, over an `admit`, over a
callee with no contract (the default `assigns`), over a callee with a body
and a false contract in the same unit, over a contract whose text a
per-unit macro changes, and over an unproved `lemma`. So C-V11 reads
names, and C-V10 reads the first word of each clause against a list of what
is proved.

**What is read.** Every `.c` and `.h` file under `PREFIX-acsl/` (not under
`patches/`); the text each patch under `PREFIX-acsl/patches/` leaves: the linter runs
`patch` itself, each patch alone on a scratch copy of the pristine files of
`source_dir` it names, as `bin/cc-baseline-verify.sh` applies it, with no
fuzz (`-F0`), as the check that each patch is exact on the pristine file;
the text of a file is the one of the view of `bin/cc-insert.sh`, the files
the build compiles: every patch applied in turn to one copy of the pristine
files, in the byte order of its path, with the command `build_view` runs
(one text in the two scripts, *patch_view*), read from that copy. So a
patch's annotations are in the text of the file's rows whatever patch holds
them, where the build has them. A patch that does not apply alone with no
fuzz, that `patch` places at another line than its own (an offset), that
names a target that is absolute or holds `..`, removes or renames a file,
writes a file it does not name, or whose pristine file is not there; a
patch that does not apply in turn to the view; and a view whose files are
not the ones the patches name, are a C-V10 line naming the patch and the
file, and that text is not read (fail closed: no other text stands in for
it).
This is stricter than `bin/cc-baseline-verify.sh`, which lets `patch` place
a hunk with fuzz or an offset: write a patch with `diff -u` or `git diff`
against the pristine file. Also read: the unit of a
row, which is the overlay's own copy of it, or the pristine file with the
hunks that name it; and the
pristine `.c` and `.h` files of `source_dir` that hold the definition of a
function of a row, or a `#define` line (these give their macros only).
Strings and plain comments are blanked. Annotations are `/*@ … */` and
`//@ …` (consecutive `//@` lines are one). A row is cited by a `// tcb:
<id>` comment (or the opening `// stub …: tcb <id>`) inside the
annotation, directly above the clause; a model contract by `// model:
<name>` (`// lean:` is read too). An outline key is a function name of
`PREFIX-fun.json`, the excluded names left out. A finding names the file
and the line of the annotation.

**C-V11, a row waits for the functions its text names.**

1. The functions of a row are the `function` cells of the rows of
   `verdicts.tsv` that name it.
2. The definition of a function is read by one rule: the name at brace
   depth 0, one parenthesis group (then possibly `__attribute__((…))`),
   then `{`. It is looked for in every file read, not in the unit only: a
   `static inline` function of a header is found in its header.
3. The text of a row is, for each of its functions, the lines from the end
   of the previous top-level `;` or `}` to the closing brace of its
   definition, annotations included. When a function of the row has not
   exactly one definition read so (a macro builds it, an `#if` holds two),
   the text is the whole unit and every `.h` file read for its text (the
   overlay's, the patched ones and the pristine ones that hold a
   definition of a function of a row), and the line says `unit+headers`.
   Added to the text, transitively: the replacement text of every macro it
   names that a file read defines.
4. **The wait.** A row `PROVEN` or `CONFORMS` whose `unit` is not `-` fails
   unless, for every outline key that occurs as a word in its text, other
   than its own functions and the key whose contract the row is: the
   catalogue holds the contract row of that key (the declaration the model
   gives it, grade `def`) and it is `CONFORMS`; or that row is
   **`TOOL-LIMIT` and the `tcb` cell of the waiting row names its id**
   (`T<n>`; C-V3 accepts it): the catalogue then reads "proved under
   `T<n>`", and the linter prints `INFO C-V11 catalogue <id>: proved under
   T<n>`. `OPEN` and `VIOLATION` never satisfy the wait. For a key with
   several definitions read (a `static` function defined in two files has
   one key), the wait also asks a `VERIFIED` row of `verdicts.tsv` of that
   key in the unit of the waiting row. The line names the row, the key,
   `function` or `unit+headers`, and one of `no contract`, `no row`, `not
   CONFORMS`.

The wait is transitive by its own rule and is a test of a final state: two
keys that name each other become `CONFORMS` in one cycle. Nothing is lost
while a row waits: `verdicts.tsv` keeps `VERIFIED` per function, an `OPEN`
row may hold `phi` and `evidence`, and the `WARN C-V7` of an `OPEN` row
whose verdict rows are all `VERIFIED` names the keys it waits for. A row
does not wait in batches: its text is its functions, not its unit. No
header is added to the overlay for this: `bin/cc-baseline-verify.sh`
refuses any line that is not an annotation.

**C-V10, an assumption has a row.** A clause ends at a `;` outside
parentheses, brackets and braces, unless a binder of the clause outside
them (`\forall`, `\exists`, `\let`, `\lambda`) has not yet taken its `;`.
The prefixes `behavior <name>:` and `for <names>:` are removed before the
first word is read; the clauses of an `axiomatic` block are read like the
others.

1. The first word of a clause is one of `requires`, `assigns`, `ensures`,
   `exits`, `allocates`, `frees`, `assumes`, `complete`, `disjoint`,
   `decreases`, `terminates`, `assert`, `check`, `loop`, `invariant`,
   `predicate`, `logic`, `type`. Any other first word (`admit`, `axiom`,
   `lemma`, an extension, a word the reader does not know) cites a row of
   `tcb.tsv`; a `lemma` that transcribes a theorem may cite it by `//
   model: <name>` instead.
2. A ghost annotation holds declarations, assignments and `if` only: no
   word followed by `(` other than `if` and `sizeof`, none of `while`,
   `for`, `do`, `goto`, and no nested annotation. Any other cites a row.
3. A function contract (an annotation outside a function body with a
   clause of the first eleven words) cites a row, or the model contract it
   transcribes (`// model: <name>`), unless the code after it is, by the
   rule of C-V11, the definition of an outline key. So a contract on a
   prototype, and a contract on a function a macro builds, are "proved
   under `<id>`", whatever builds the function. The statement of a stub
   row, and its contract, hold the three clauses `assigns` (with its
   `\from`), `exits` and `terminates` (C-V15, *Trust in the compiler*).
4. A macro named in an annotation, that a file read defines, has a
   replacement text without `;`; otherwise the annotation cites a row.
5. Every id cited in the text of a `PROVEN` or `CONFORMS` row is in its
   `tcb` cell: the catalogue then reads "proved under `<id>`".

**When a proof needs more of a callee** than its model contract says, step
3 writes a gap document with a `**Keys:**` line naming the callee
(`SKILL.md`); it never writes a stub that says more. A clause that cites a
`tcb` row states nothing about the result or the effect of a function of
the scope (`model-acsl-sl/references/obligation-kinds.md`, *The contract of
a callee*).

**What neither rule covers**: a call through a macro of a header outside
`source_dir`; a call through a function pointer (WP then asks a `calls`
clause or a `requires`, which names the callee); a call from a file given
to Frama-C by `-include`; an alias attribute; a fact about a callee
written in the caller's own `requires`; a stub stronger than what the
callee is proved against, when the callee's unit does not see that text
(Gate Φ reads `frama-c -print`; one Frama-C run over both units is a sound
witness where a campaign can afford it).

**C-V13** (*Fresh allocations*) reads the same text for its citations
and its early warnings, and the verified print of each banked run for
parts 2 to 5; it is FAIL whatever the option, but for its part 3 and its
early warnings.

**Severity.** WARN in every depth format, FAIL with the option
`--callees` (as C-V9 with `--frame`); the `legacy` line is a WARN in both.
No test was added to C-V1 or to any rule that failed before: a campaign
that copies the new `bin/` gets WARN lines and no new FAIL. **Not done
yet**: stage 6 of `design/better-formal-model-for-cc-6.md` makes both FAIL
in depth format 2 once its pilot has shown one hook terminal under the
wait (go condition 6); until then a campaign runs `--callees` to see what
its rows wait for.

## DONE

`model-acsl-monitoring` is DONE when `bin/cc-lint.sh --overlay PREFIX-acsl
--model PREFIX-formal` exits 0 (in particular no catalogue row is `OPEN`),
`bin/cc-baseline-verify.sh PREFIX` exits 0 (without `--no-rebuild`), `bin/framac-identity.sh` exits 0
and no open gap document is addressed to it. DONE is unchanged by C-V9,
which is not required on a campaign before the measurement of stage 3b,
and by C-V10, C-V11, C-V14 and C-V15, WARN until the pilot of
`design/better-formal-model-for-cc-6.md` (run `--callees` once to see what
a row waits for). C-V12 and C-V13 are FAIL (but part 3 of C-V13): an
allocator row, or a freshness fact trusted in another form, blocks DONE. The state is computed, not
declared. Rows of `tcb.tsv` tagged `LOOP-DISCHARGEABLE` do not block DONE,
and DONE does not end a `/time-loop` campaign. C-V16 and C-V17 are FAIL:
a unit whose dialect is not recorded as built, an `unknown` flag, or a
banked record that does not follow the record blocks DONE.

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

A failure names its step: `cc-baseline-verify: tree: …` when `DIR/` is not
the pinned tree (the hold `PREFLIGHT-HOLD` `baseline`), `cc-baseline-verify:
overlay: …` for a patch, an insertion or a WP report of the overlay. An
`overlay:` failure is no hold: `bin/cc-lint.sh --state PREFIX` prints
`baseline: FAIL overlay …` and `profile: INCONSISTENT …`, C-V8 fails, and
the patch is re-made from the pristine file plus its annotations and the
proofs of the units it names re-run (`SKILL.md`, *The record of
enforcement*). The `baseline:` line of `--state` is the check with
`--no-rebuild`; DONE and the cycle run the full check.

How this relates to `bin/cc-lint.sh`. The linter reads the same patches
(C-V10, *What is read*): each alone on the pristine files with `-F0`, then
the view of `bin/cc-insert.sh`. Every patch the baseline fails for not
applying is also a C-V10 line of the linter, naming the patch; the linter
is stricter in one way only: a patch that `patch` places with an offset or
fuzz passes the baseline and is a C-V10 line (`` `patch` places a hunk at
another line than its own `` or `does not apply to the pristine files with no
fuzz`). Both are the same repair, an overlay that is not faithful to the
pristine tree: re-make the patch from the pristine file plus its
annotations (`diff -u` or `git diff`). The baseline's other `overlay:`
failures (C changed, an annotation on a directive line, an insertion, a WP
report) are its own; the linter does not repeat them.

A patch that adds an annotation on a preprocessor directive line (a
`#define` and its continued lines) that the pristine file does not have
fails: the annotation would be part of the macro's text. An insertion is
the form for such a place.

**What `bin/cc-baseline-verify.sh` takes for an insertion.**
`bin/cc-baseline-verify.sh [--no-rebuild] PREFIX` checks `insertions/`
when it exists, with or without `patches/`. Every regular file under
`insertions/`, at any depth and whatever its name, is an insertion file;
one that does not parse (a README) fails, and so does a symbolic link. The
unit it names (its path, `.ins` removed) is a regular file of
`source_dir`; a path that is absolute or holds `..` is refused. I1, I2, the
order of blocks of I6 and I7 are checked without a compiler. When the
preprocessing context is available (the unit has a row of `pp-args.tsv`,
every directory its options name exists, and `frama-c` resolves), the gate
has `bin/cc-insert.sh` rebuild Q and R in a work directory of its own,
checks the applier's rules and I5, and, for each `PROVEN` or `CONFORMS` row
of the unit, compares `q-canon`, `r-canon` and `insertions` of every
`i-overlay:` line of every log of the row with the rebuilt ones: a
difference fails and names the row. Without the context it prints
`overlay: <n> insertion files NOT REBUILT (no preprocessing context)` and
exits 1; with `--no-rebuild` it prints `overlay: <n> insertion files NOT
REBUILT (--no-rebuild)` and its pass line says `<i> insertions unchecked`.
DONE runs it without `--no-rebuild`. For every `PROVEN` or `CONFORMS` row,
with or without an insertion file, a WP report `<L>.wp.json` of a log of
the row with a nonzero `cached` count fails (the key WP writes on a goal
replayed from a cache), and so does a missing report for a log whose
record runs WP. The gate prints one line
`INFO tools: frama-c=<path>:<sha256> gcc=<path>:<sha256> (<n> records)`
for each pair of tools the `cc-unit:` lines of those logs name. The pass
line:

| `patches/` | `insertions/` | Pass line, after `baseline: PASS …;` |
|---|---|---|
| absent | absent | `overlay: no patches` |
| present | absent | `overlay: <p> patches add ACSL only` |
| absent | present | `overlay: no patches; <i> insertions add ACSL only` |
| present | present | `overlay: <p> patches add ACSL only; <i> insertions add ACSL only` |

`<i>` counts insertions (a `*` block each occurrence), not files.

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

Both read the insertion files (`PREFIX-acsl/insertions/**/*.ins`, the
text of each block with the line numbers of the file) as they read the
overlay copies; `phi-canary.py check <unit>` reads the unit's insertion
file with its overlay copy, and a unit may have an insertion file and no
overlay copy.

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
