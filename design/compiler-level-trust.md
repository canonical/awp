# Trust in the compiler: inline assembly, calls with no semantics, and their rows

**Status: specification, written 2026-12-26, revised in rounds 1 and 2.
Nothing is implemented.** The maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked), [`step3-decisions.md`](step3-decisions.md)
(proposals, the kind `compiler`, rule C-V12),
`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`
(*Callees*, rules C-V10 and C-V11) and
the specification of patch 0016 (not on `main` when this was written),
which treats three GCC builtins and is not repeated here.


## Summary

- Frama-C writes a contract for every extended `asm` statement that has
  none. WP uses its `assigns` as a hypothesis. Nothing in the overlay names
  that assumption. For a pointer input the generated `assigns` has an
  unbounded range and WP aborts on it.
- WP reads **only** the `assigns` of a statement contract on an `asm`
  statement. An `ensures` there is dead text, and a `requires` is never
  checked.
- Frama-C also accepts a call to a function it has no contract for, with a
  warning, and gives it default clauses. C-V10 and C-V11 do not see the
  case when the function is not an outline key and the overlay has no
  annotation for it.
- A campaign met both (src §1, §4). It asked its person to accept one
  contract for an `asm` statement and one for a builtin, as "compiler-level"
  entries of the trusted base, a kind `tcb.tsv` did not have.
- This specification: every banked run passes `-no-asm-contracts`, so that
  Frama-C writes no contract and the only `asm` trust is a written one; a
  written contract is `assigns` only, cites a row of kind `compiler`, and is
  textually the row's; two linter rules check this from the overlay text and
  the recipe log; and patch 0017 rewrites the one `asm` form that executes
  nothing and copies a value between types whose C conversion keeps the
  bits, so that it needs no trust at all. Patch 0019 makes Frama-C warn
  when it generates the clauses of a builtin, as for any declaration, so
  that the run itself says whether a written contract reached it.


## 1. The problem

### 1.1 Inline assembly

Invented, in the style of a common kernel idiom that hides a pointer from
the optimiser:

```c
#define launder(p) ({ unsigned long __v; \
	__asm__("" : "=r"(__v) : "0"((void *)(p))); (typeof(p))__v; })
```

The template is empty: no instruction is emitted. The constraint `"0"` ties
the input to the output's register. On a target where a pointer and an
`unsigned long` have the same size, `__v` afterwards holds the bits of the
pointer.

What Frama-C 34.0 does (`src/kernel/internals/typing/asm_contracts.ml`):

- `-asm-contracts` is on by default
  (`src/kernel/services/plugin_entry_points/kernel.ml:1410-1418`). For each
  extended `asm` statement with no statement contract of its own, it adds
  one: `assigns <outputs> \from <inputs>` (lines 108-158, 185-192).
- For an input of pointer type it adds the pointed-to memory as both
  written and read, with **no bounds**: `*(p + (..))` (`access_ptr_elts`,
  lines 64-75, and lines 111-113). A `void *` input is cast to `char *`.
- A `"memory"` clobber changes nothing but a warning: "Assuming no side
  effects beyond those mentioned in operands" (lines 127-135).
- A statement that already has a contract keeps it, and each of its
  behaviours **without** an `assigns` receives a generated one (lines
  207-221).
- A basic `asm` (no operands) is skipped with a feedback message (lines
  226-229).

What WP 34.0 does:

- For an `asm` statement it reads the `assigns` of the statement contracts
  and nothing else (`plugins/wp/src/cfgCalculus.ml:357-359`,
  `plugins/wp/src/cfgAnnot.ml:374-398`). A statement contract on an `asm`
  statement is skipped by the reader of code annotations without even the
  warning it gives elsewhere (`cfgAnnot.ml:426`). WP dropped statement
  contracts in 23.0 (`plugins/wp/Changelog:208`). So an `ensures` is never
  a hypothesis, and a `requires` is never a goal while the `assigns` is
  still assumed.
- On an unbounded range it stops:
  `Wp_parameters.abort "Invalid infinite range"`
  (`plugins/wp/src/MemTyped.ml:1079-1082`; the same in `MemBytes.ml:356`
  and `MemLoader.ml:508`). src §4 reports exactly that on the idiom above.
- With no `assigns` at all (`-no-asm-contracts` and no written contract) the
  statement writes everything, locals included (`cfgAnnot.ml:398`,
  `mk_stmt_any_assigns_info`).

So one of three things happens to a function that reaches an `asm`
statement: WP aborts; or WP loses all memory; or WP proves the function
under an `assigns` Frama-C wrote, which nobody reviewed and no ledger names.
The third is the dangerous one, and it is what happens for every `asm`
whose inputs are not pointers (an atomic exchange on a register operand, a
flags save). The second is sound: it assumes nothing.

### 1.2 Calls with no semantics

- A call to an undeclared function gets an implicit prototype. Frama-C warns
  "Calling undeclared function … Old style K&R code?", or "… is a compiler
  builtin, …" for a builtin of another compiler, under one warning key
  (`src/kernel/internals/runtime/special_hooks.ml:252-276`), and prints the
  declaration with `/* missing proto */`
  (`src/kernel/services/ast_printing/cil_printer.ml:2223`).
- awp already closes that case. Every generated `verify.sh` passes
  `-kernel-warn-key typing:implicit-function-declaration=error`
  (`templates/c/skills/frama-c-launch/SKILL.md:126-131`; the SDK tests do
  the same, `sdks/frama-c-sdk/tests/run.sh:342`). Under it both messages are
  errors and no banked run holds an implicit prototype. `phi-canary.py`
  passes it too
  (`templates/c/skills/model-acsl-monitoring/references/scripts/phi-canary.py:404,461`).
  Nothing checks that a banked log came from a run with the key.
- A function with no body gets generated clauses for what its contract
  lacks (`src/kernel/internals/typing/populate_spec.ml:820-847`). Two
  messages, one key (`annot:missing-spec`):
  - "Neither code nor specification for function `<f>`, generating default
    `<clauses>`" when it has no contract;
  - "Neither code nor explicit `<clauses>` for function `<f>`, generating
    default clauses…" when its contract lacks a clause, typically the
    `assigns` (any of `exits`, `assigns`, `requires`, `allocates`,
    `terminates` that the mode generates, lines 866-872).

  WP then proves the caller under the generated clauses. The text is laid
  out by `Format.pp_print_text` and may break at any space. WP asks for
  `exits`, `terminates` and `assigns` of every body-less callee of its
  targets, and for `exits` and `terminates` only of a callee with a body
  (`plugins/wp/src/wpTarget.ml:62-68`). So a stub whose contract has an
  `assigns` and no `exits` or `terminates` prints the second message, for
  those two clauses.
- C-V10 rule 3 already asks a row for a written contract on a prototype
  (`overlay-ledgers.md:325-330`), and C-V11 reads outline keys. What remains
  unseen: a function that is not an outline key, has no body in the unit,
  and has **no** contract, or a contract that lacks a clause. The second
  case is the subtle one: a row whose statement says "this effect and no
  other: `<contract>`" then does not state the contract WP used.

- A builtin Frama-C declares **itself** gets no warning at all. Frama-C
  34.0 declares the GCC builtins of `share/machdeps/gcc_builtins.json` (a
  template instantiated per type), those of
  `share/machdeps/compiler_builtins.json` and a few special ones
  (`src/kernel/services/ast_queries/cil_builtins.ml:47-50`, `:394-399`),
  and the `Frama_C_*` builtins (`src/kernel/services/ast_queries/ast_info.ml:428-457`,
  and the `FC_BUILTIN` functions of `share/libc/__fc_builtin.h`). For a
  body-less callee that is one of these, `populate_spec.ml:246`
  (`has_body || is_frama_c_builtin kf -> Generated g, None`) generates the
  missing clauses and prints nothing. Checked on 34.0 with the banked options
  and `-wp -wp-prover none`: `__builtin_memcpy(d, s, 4)` with no contract
  gives no kernel warning, and WP proves the caller's `exits` and
  `terminates` under the generated `exits \false; terminates \true`. The
  print shows no specification of a builtin either (`printer.ml`,
  `vdecl`), so nothing in the output of a run says whether a written
  contract reached it. Patch 0019 (§3.6) makes Frama-C print the warning
  for a builtin as for any declaration; rule 2 and rule 5 of C-V15 (§3.3)
  then read it.

src §1 is this case for a GCC builtin. Patch 0016 removes it for three
builtins. The class remains.

### 1.3 What the campaign asked

For the `asm` statement: accept `assigns __v \from p;` as an irreducible
compiler-level entry, so that a contract that was assumed for a whole
function could be proved from the bodies down to that one statement (src
§4). What the proof needed was the frame: that the statement writes `__v`
and nothing else. The loop was right not to take it alone, and auto-wp had
no place to put the request or the result.


## 2. Terms

- **Compiler row.** A row of `tcb.tsv` of kind `compiler`
  (`step3-decisions.md` §3.2): person-only, entered through an accepted
  proposal `H10.<n>` of class `trust`.
- **The logs of a row.** The recipe logs of the row as
  `preprocessed-overlay.md` §3.2 (*The logs of a row*) defines them: the
  evidence log `<L>.log` and the wrap log `<L>.wrap.<f>.log` of each
  function `<f>` of the row banked in wrap mode. C-V14 and C-V15 read every
  one; "the log of the row" below means each of them, and a wrap log that a
  verdict row asks for and that is missing fails.
- **The run records of a log.** The lines of the log that start with
  `frama-c-run: `, one per Frama-C call, each a JSON array of strings: the
  argument vector of the call, program name first. The record is defined
  once, in `model-acsl-monitoring/references/overlay-ledgers.md`, where
  `preprocessed-overlay.md` §3.2 puts it; this specification only reads it
  (§3.3, *What the rules read in a run record*).
- **`<log>.ins.c`.** For a unit with an insertion file, the text in R of
  each function a block names, written beside the log by `cc-insert.sh run`
  (`preprocessed-overlay.md`).
- **The text of a row.** As C-V11 step 3 defines it (the definitions of the
  row's functions, annotations included, and the replacement texts of the
  macros they name), plus the blocks of the unit's insertion file
  ([`preprocessed-overlay.md`](preprocessed-overlay.md) §3.1) whose
  `function` is a function of the row.
- **A statement contract.** An annotation inside a function body (as C-V10
  rule 3 tells inside from outside; every block of an insertion file is
  inside) whose first clause word, after `behavior <name>:` and
  `for <names>:` are removed, is one of `requires`, `assigns`, `ensures`,
  `exits`, `allocates`, `frees`, `assumes`, `complete`, `disjoint`,
  `decreases`, `terminates`, `behavior`.
- **An `asm` statement.** A statement whose first word is `asm`, `__asm` or
  `__asm__`, basic or extended, up to the `;` that ends it at parenthesis
  depth 0. Its text is read with strings kept and comments blanked.


## 3. The change

### 3.1 The mode: `-no-asm-contracts` in every banked run

Every banked Frama-C call passes `-no-asm-contracts`, beside
`-kernel-warn-key=typing:implicit-function-declaration=error` (one argument,
as the run record writes every option: `-opt` or `-opt=value`). The
generated `verify.sh` gives both after `"$@"`, as it gives `-wp-par 2`, so
that a caller's arguments cannot take them back. A call without them is not
a banked call (C-V14 rule 1, C-V15 rule 1).

Why this mode and not the default:

- Under `-no-asm-contracts` Frama-C writes no contract. An `asm` statement
  with no written contract writes everything (§1.1): WP assumes nothing, and
  a proof past it fails unless the statement is the `asm` of patch 0017 or
  has a written contract.
- A written contract with an `assigns` is used by WP in both modes. So the
  only `asm` trust left is written text in the overlay, which the linter
  reads. It never has to tell a generated contract from a written one.
- The default mode is what C-V14 would otherwise have to audit in the
  print: a generated `assigns` per statement, with no citation possible.

`-no-asm-contracts` may be left out of a probe (`step3-decisions.md` §3.5)
to see what the stock contract would give. Such a run banks nothing.

### 3.2 A compiler row and its statement

What a compiler row may be about:

- an `asm` statement (the first form below);
- a function that the sources declare and that has no C body in the
  analysis: a function written in assembly, or a builtin that a file of the
  sources declares (the second form).

Reducibility is `IRREDUCIBLE` for what only the compiler's or the
processor's documentation can say (an instruction's effect, a function
written in assembly), and `HARD` for what a tool change would remove (a
builtin or a library function whose effect a Frama-C patch could model).

A builtin that nothing in the sources declares cannot have a compiler row:
the overlay may not declare it (C-V15 rule 3), so no annotation can carry
its contract. Its route is a Frama-C patch that declares and types it, as
patch 0016 does for three builtins, reviewed as the patch set is. Until
then a call to it fails C-V15 rule 2 and the row is not banked.

The `Statement` section of the sheet has one of two forms. Each holds
fenced blocks: one `c` block and one `acsl` block for an `asm` statement,
one `acsl` block for a function. The `acsl` block is required for both
forms; it is the block that C-V12 test (f) (`step3-decisions.md` §3.2)
compares with every annotation that cites the row. The `c` block is read
from the row's `statement` cell, which is the section after white-space
normalisation (C-V12): it is the text that follows the word "```` ```c ````"
up to the next "```` ``` ````", trimmed. A cell with no `acsl` block, or with
more than one block of either kind, fails C-V14.

**An `asm` statement:**

~~~
The asm statement below, as it occurs in <function> [through the macro
<name>], has the effect of the contract below and no other. Its clobbers
are part of it.

```c
<the asm statement, verbatim, from its first word to its `;`>
```

```acsl
assigns <locations> \from <locations>;
```

Source: <the compiler's or the processor's documentation, by title and
section>.
~~~

**A function with no body in the analysis:**

~~~
<name>, declared in <file>, called with arguments of types <types>, has
the effect of the contract below and no other.

```acsl
<the function contract, verbatim>
```

Source: <documentation, by title and section>.
~~~

Rules:

- **One row, one text.** The `acsl` block is the whole annotation block
  that cites the row: the whole statement contract, or the whole function
  contract, or the whole `admit`. It is compared by C-V12 test (f) with
  every annotation that cites the row. A clause that is proved, not
  trusted, goes in a separate annotation block that cites no compiler row. For an `asm` row, C-V14 also
  compares the row's `c` block with the `asm` statement the annotation is
  attached to (below), by **one** normalisation for both sides: every run
  of white space, inside strings too, becomes one space, and the ends are
  trimmed. This is the normalisation of the `statement` cell, so a template
  with two consecutive spaces matches its own row. Two templates that differ
  only in white space inside a string compare equal; an assembler reads
  them alike. The text compared is the overlay's (the patched source, or
  for an insertion `<log>.ins.c`), before Frama-C renames anything, so
  `__v` is `__v` and not `__v_0`.
- **Which statement.** A statement contract is attached to the `asm`
  statement that follows it, white space only between. A value fact (below)
  is attached to the `asm` statement that ends directly before it, white
  space only between.
- **A statement contract on an `asm` statement is `assigns` only.** One or
  more clauses `assigns <locations> \from <locations>;`, in the default
  behaviour, with no `behavior` and no `for`. Any other clause is refused:
  WP does not read it (§1.1), and a `requires` would be a condition nobody
  checks.
- **A value fact.** If one is needed, it is a separate annotation directly
  after the statement (`//@ admit …;`) and a separate row, with its own
  sheet: its `acsl` block is the `admit` and its `c` block the same `asm`
  statement. An inserted value fact is a block with `at=after`
  (`preprocessed-overlay.md` §3.1) whose anchor is the whole `asm`
  statement: the annotation starts right after its `;`.
- **Placement.** The contract is directly before the `asm` statement: a
  source patch puts it on the line before, and when the statement comes
  from a macro the contract is an insertion of `preprocessed-overlay.md`
  whose anchor holds the whole `asm` statement (from its first word to its
  `;`). C-V14 reads the inserted contract, its citation and the statement
  in `<log>.ins.c`.
- **Clobbers.** The clobber list is part of the `c` block. A `"memory"`
  clobber means the instruction may touch memory the operands do not name.
  With no contract the statement writes everything, which is sound. A
  contract on such a statement must name at least one memory location (a
  term with `*`, `->` or `[`, or a global variable): that is the linter's
  floor, and any `*p` meets it. The control is the person's reading of the
  sheet and of its source.
- **One construct per row.** The key of a row is the pair (`c` block,
  `acsl` block). Fifty expansions of one macro with one argument text are
  one row, and C-V14 counts the uses. Expansions with different argument
  texts are different `c` blocks, so different rows (Q4).
- **A function contract under a compiler or a stub row has explicit
  `assigns` (with its `\from`), `exits` and `terminates` clauses**, in the
  default behaviour, so that Frama-C generates none of them (Q6, decided).
  For a body-less callee 34.0 would otherwise generate `exits \false` and
  `terminates \true` (`terminates \false` for a `noreturn` function)
  (`populate_spec.ml:296-305`, `679-691`), and WP uses them as hypotheses
  of the caller's own `exits` and `terminates` goals: they are assumptions
  that no row would state. SDK test 9 pins that a prototype with the three
  clauses prints no `missing-spec` warning.

### 3.3 The linter: compiler trust

Two rules of `bin/cc-lint.sh --overlay`. Both read the overlay text,
`<log>.ins.c` for an insertion, and the logs of the row. C-V15 rule 5 reads
the print `<log>.print.c` too, for the names Frama-C elaborated; for
everything else the print is not read: it holds no citation comment, and
under §3.1 nothing generated needs to be found in it.

**The outputs of a run, verified.** `<log>.print.c` and `<log>.ins.c` are
not read as files of the overlay only when they are what the run wrote, and
no name the author writes decides it: the log is a recipe log of a
row C-V18 checks (`PROVEN` or `CONFORMS`, a unit), C-V18 accepts its every
record, and of the last record `<log>.print.c` has the `print-sha256` of the
`cc-out:` line run appends after Frama-C's output, `<log>.ins.c` (only for a
unit with an insertion file) the `ins-c` digest of the record's `i-overlay:`
line, which the gate rebuilds from Q and R (`preprocessed-overlay.md` §3.4).
Any other file of those names is read as a file of the overlay, and the
text of an insertion is then not read (a C-V14 line). A verified output is
not read as text, so nothing may reach it, and the preprocessor says what
it read: Q, the one `.pp` of a parse-only run (`preprocessed-overlay.md`
§3.2), carries a line marker naming every file the preprocessor opened
for its text, by the name GCC built for it (from the directory it found the
file in: through Frama-C's `-I.`, the empty working directory of the call,
a name `./…`). `#embed` is the exception: GCC 15 writes no marker for the
file it opens, and what it gives is a list of integers, so no clause comes
from it; `run` refuses an `#embed` in any file the preprocessor read
(read through the translation phases: CR LF and a lone CR as line ends,
trigraphs only when the run's dialect replaces them (Frama-C passes its
`-std`, `c11` by default, before the words of `-cpp-extra-args`, and GCC
keeps the last `-std`: `c89` to `c18` replace trigraphs, the `gnu` forms
and `c23` do not; both readings when the dialect is not known), splices
with trailing blanks, comments, with string and character literals and the
`<…>` header name of an `#include` kept; not GCC's own lexer, so a spelling it missed would
add a file's integers to Q and R, never a clause, and the digests of Q and
R cover them).
`__has_include` opens nothing that reaches the text.
`bin/cc-insert.sh run` builds Q for every banked run (for a unit without an
insertion file too, for its markers only) and writes, before the
`frama-c-run:` line, a `cc-read:` line: the JSON array of the files Q's
markers name and of the row's `-include` and `-imacros` files, each
resolved while the view exists (every link followed; a file of the view
named as the file of source_dir at its path; a file Frama-C writes for the
call under the work root, its machdep header in a new directory of TMPDIR,
left out so the list rebuilds); for a unit with an insertion
file the `i-overlay:` line holds its digest `reads=`, which the gate
rebuilds with Q, and the linter checks that the `cc-read:` line has that
digest (a line of both rules otherwise); the gate fails an `i-overlay:`
line without `reads=` in a record that has the stamp. A marker name is
read as the bytes of the file system (Q is Latin-1, a byte a character;
GCC's escapes undone), and `run` refuses, failing closed: a name that is
not absolute other than `<built-in>` and `<command-line>` (a real Q has
none: the unit, the machdep header and the libc headers are named by
absolute paths); a name under `/proc`, `/dev` or `/sys` (`/dev/shm`, a
plain tmpfs, excepted), as written, lexically normalised, or reached
through a link whose target, at any step, is there: the name is followed
one component at a time, each link read and its target tested before it
is followed, so a link to `/proc/self/cwd` or `/dev/fd` is refused whatever
it resolves to in `run`'s process (such a name means another file in
GCC's process); no step depends on a working directory (the name is
absolute, a relative link target is read from its link's directory); more
than 40 links is refused too; a name that
does not resolve to an existing file (the preprocessor opened it, so it
was read wrongly). GCC names an `-imacros` file and the files it includes in
the markers too (their tokens are dropped, the markers stay: checked with
GCC 15), and the path check below covers the value itself. Each path of
`cc-read:`, resolved again, that is a verified output (by its path, or the
same file under another name), or any file whose name ends in `.print.c` or
`.ins.c` under `logs/` or a directory of recipe logs, is a line of both
rules, and a record without a `cc-read:` line is one too: every log
banked before this rule has none, and no `fc-patches=` stamp, so C-V14 and
C-V15 give it a line and the gate fails it; it is run again **into a new
log, or after the old one is removed** (run appends, the rules read every
record of a log, and run refuses a second WP record in one log). Any later
change of `frama-c-patches/` makes the gate fail every banked log until it
is run again with the rebuilt Frama-C.
This holds however the include was spelt: a digraph `%:include`, a
trigraph `??=include`, a form feed or vertical tab before or after the
`#`, a computed name, a link of source_dir or of an include directory. (A
comment that spans lines does not start a directive on its last line under
the `gcc -E -C` that Frama-C runs, so that spelling reads nothing.) A cell
of `pp-args.tsv` whose `-include` or `-imacros` value, with `${SRC}` read as
source_dir and `${ROOT}` as the project root and every link followed, is
such a file, the same value in a record's element (its view path read as
source_dir), an element of a record (other than the `-ocode` run sets) or a
link of the overlay that names a file ending in `.print.c` or `.ins.c` is a
line of both rules; `run` refuses such a force-included file before it
starts.

The scan of the preprocessor lines of the files read is an early warning
only (WARN, with `--callees` too): trigraphs replaced, line splices
joined, comments removed across lines, `%:` read as `#`, a line that names
a file ending in `.print.c` or `.ins.c`. An `#include`, `#include_next`,
`#import` or `#embed` whose operand is not a literal `"…"` or `<…>` (a name
the preprocessor builds) is a line of both rules in a file of the overlay,
whose author can write the name, and a warning in a patched source, which
cannot be repaired there: what it read is in the record.

The bindings rest on the log. The gate rebuilds `ins-c` from Q and R when
it has the preprocessing context; it cannot rebuild the print, so
`print-sha256` holds as far as the log is the output of the run, which
every rule that reads a log assumes (one who edits the log can as well
delete a warning; nothing in awp binds a log's bytes). A rule reads the
**first** `cc-out:` line after a record, the one run writes after
Frama-C's output, so a line appended later changes nothing.

Scope of both: each catalogue row `PROVEN` or `CONFORMS` whose `unit` is
not `-`. WP proves a function from its own body and the contracts of its
callees; an `asm` statement in a callee's body is not used by the caller's
proof (the callee's contract is, and C-V11 makes the caller wait for it). So
the text of the row is all C-V14 reads, and no closure over callees is
needed.

**What the rules read in a run record.** The record is a JSON array of
strings (§2), in which every option is one element, `-opt` or
`-opt=value` (`overlay-ledgers.md`). The two-word form
`-kernel-warn-key <value>` is refused by C-V18 rule 2
(`preprocessed-overlay.md`), so these rules never meet it. A log with no run record fails both
rules. A rule reads **every** record of the log, and each must pass. In a
record:

- no word starts with `-then` (`-then`, `-then-on`, `-then-last`,
  `-then-replace`): after one, other options apply, and the rule could not
  say to which analysis an option belongs;
- `-no-asm-contracts` is a word and `-asm-contracts` is not;
- the kernel warning status of `typing:implicit-function-declaration` is
  `error`: the value of each element `-kernel-warn-key=<value>` (the text
  after the first `=`) is split at `,` into items `<key>=<status>` (an item
  with no `=` is a key alone), and the
  **last** item, over the record in order, whose key is
  `typing:implicit-function-declaration`, `typing`, or holds a `*`, is
  `typing:implicit-function-declaration=error`. A later item that names
  `typing` or a wildcard takes the status back, so it fails.

**C-V14, `asm` trust is as accepted.** For each row in scope:

1. Every run record of every log of the row has `-no-asm-contracts` and no
   `-asm-contracts`, and no `-then*` word.
2. Every statement contract in the text of the row is directly before an
   `asm` statement. Otherwise it fails: WP 34.0 skips it.
3. Every statement contract before an `asm` statement (basic or extended)
   has only `assigns … \from …` clauses in the default behaviour (§3.2) and
   cites a row. The cited row is of kind `compiler`; a citation of a row of
   any other kind fails. C-V10 rule 5 then asks the id in the row's `tcb`
   cell, and C-V12 test (f) compares the contract with the row's `acsl`
   block.
4. Every annotation that cites a compiler row and is attached to an `asm`
   statement (§3.2, *Which statement*) has that statement equal to the
   row's `c` block. An annotation that cites a compiler row whose
   `Statement` has a `c` block and is attached to no `asm` statement fails.
5. A contract before an `asm` statement whose clobbers hold `"memory"` names
   at least one memory location (§3.2, *Clobbers*).
6. For an insertion, the anchor of a contract holds the whole `asm`
   statement.
7. The `statement` cell of a compiler row has exactly one `acsl` block, and
   at most one `c` block (§3.2). The rule holds a row whose statement has a
   fenced block, and every row an annotation of a file read or of an
   insertion file cites (a function contract included); a prose compiler
   row nothing cites is a build-dialect row and is left alone.

A basic `asm` with no contract, and an extended one with none, need no row:
under rule 1 WP assumes nothing about them. The line `INFO C-V14 <row>:
<n> asm statements, <m> under rows` lists them, with each row id and its
number of uses.

**C-V15, a call with no semantics has a row.** For each row in scope:

1. Every run record of every log of the row has the warning status of §3.3, *What the
   rules read*, for `typing:implicit-function-declaration`, and no `-then*`
   word. This is awp's existing rule (`frama-c-launch/SKILL.md:126-131`);
   C-V15 checks that the banked calls followed it. As a backstop a line
   "Calling undeclared function" or "is a compiler builtin" in the log
   fails.
2. Each warning of key `annot:missing-spec` in the log, of either form of
   §1.2, whose `<f>` occurs as a word in the text of the row, fails,
   whatever its clause list (Q6, decided). A warning is read with its continuation lines (the indented
   lines up to the next line that starts with `[`) joined and white space
   normalised, so the layout of `pp_print_text` does not matter. The clause
   list is the text after "generating default " (first form) or between
   "Neither code nor explicit " and " for function" (second form), split at
   ", " and " and ".
3. No `.c` or `.h` file of the overlay (under `PREFIX-acsl/`, not
   `patches/`) declares a function that no file read from `source_dir`
   declares or defines: a declarator at brace depth 0, a name, one
   parenthesis group, then `;`. An overlay header declares predicates and
   types (`frame/<system>.h`, `overlay-ledgers.md:169-172`), not callees: a
   prototype the overlay invents gives a callee a type the build never
   checked, which is what the warning key of rule 1 exists to prevent.
4. A function contract that cites a compiler or stub row has explicit
   `assigns` (each with its `\from`, unless it is `assigns \nothing`),
   `exits` and `terminates` clauses in its default behaviour
   (§3.2). A function contract on a
   function whose name starts with `__builtin_` cites a row of kind
   `compiler`; a citation of a row of another kind fails.
5. **Builtins Frama-C knows** (§1.2), read in the **print** of each
   recipe log of the row, verified as above: Frama-C's own printed AST,
   after the preprocessing (macros, token pasting, the `-D` words of
   `pp-args.tsv`), ghost code and `calls` clauses included, and with each
   call of a generic `__sync_*` builtin renamed to its typed instance
   (`cabs2cil.ml:6989-7013`). A log of the row with a record and no
   verified print fails the rule. In the print (string literals left out,
   comments and annotations read: a builtin is printed as a comment
   `/* compiler builtin: … */`, `cil_printer.ml:1839`), a word that names a
   function Frama-C 34.0 declares itself is read as follows. **The
   evidence that a written contract reached it is the run's**: under patch
   0019 (§3.6) a builtin whose clauses are generated gets the
   `annot:missing-spec` warning, so a warning of a log of the row on that
   name fails (rule 2 already fails it when the text of the row spells the
   name; rule 5 takes the names the text does not spell, a pasted one or a
   typed instance). The print shows no contract of a builtin
   (`printer.ml`, `vdecl`: "not for built-ins"), and the source text cannot
   say whether the preprocessor kept a declaration (`#if 0`, a `#define`
   of the name, a macro that expands to nothing, an include guard), so no
   reading of the source accepts a contract. The name also needs a row: a
   file read declares it under a function contract that cites a row of
   kind `compiler` (rule 7 of C-V14 then asks that row's `acsl` block, and
   C-V12 test (f) compares the two); otherwise a line. The warning is
   evidence only for a run of a Frama-C that holds patch 0019: `run`
   writes in the record's `cc-unit:` line the stamp of the installed
   Frama-C (`fc-patches=`, the first word of
   `$(frama-c -print-share-path)/awp-patches.sha256`, `-` when there is
   none), and rule 5 computes the project's patch-set digest as
   `bin/framac-identity.sh` does (the sha256 of `sha256sum` over
   `frama-c-patches/apply.sh`, `0*.patch` and the three files of the other
   patches): a record with no stamp, or another, is a line. C-V8 fails a
   `tool_identity` that does not end with `+awp-patches-` and the first 12
   digits of that digest, and the gate fails a record whose stamp is not
   the digest. Rule 5 also gives a line when `frama-c-patches/` holds no
`0019-*.patch` (the digest says the set is the project's, not that patch
0019 is in it), and the gate's INFO line of the tools marks a `frama-c`
under the project root. The names are a list shipped as data,
   `bin/cc-builtins.txt`, derived from the 34.0 sources with the patch
   set, each line with the `file:line` it comes from. Its kinds: `table`
   (the builtin tables and the special builtins of `cil_builtins.ml`),
   `prefix` (every name that starts with `__builtin_`, which is the rule's
   own reach, and with `Frama_C_`), `generic` (the 16 generic `__sync_*`
   names: a call never reaches them, so a contract on one is never used,
   and the name in the print is a line), `instance` (their typed
   instances, `__sync_fetch_and_add_int32_t` and so on: always a line. A
   non-variadic prototype of an instance is refused, "different vararg
   specifiers", but a variadic one, `int
   __sync_fetch_and_add_int32_t(int volatile *, int, ...)`, is accepted and
   its contract is used; the rule still accepts none, because the source
   calls another name, the one a person reviewing the row reads. The
   repair is code that calls a function with a contract, or a Frama-C
   patch), `variadic` (`__builtin_va_start`, `_arg`, `_end`, `_copy`,
   `__builtin_c23_va_start`: the variadic translation replaces them in
   every variadic function before any analysis,
   `variadic/generic.ml:111-114`, and no option of the allow-list turns it
   off, so the print holds none; one that remains is held like `table`),
   then three exemptions: `elaborated` (the frontend leaves no call to the
   name: `__builtin_expect`, `__builtin_constant_p`, `__builtin_offsetof`,
   `__builtin_types_compatible_p`, `__builtin_choose_expr`,
   `__builtin_va_arg_pack`, `cabs2cil.ml:6911-7660`, and the three overflow
   builtins of patch 0016, which become calls with a generated contract),
   `libc` (declared with a contract in the shipped `__fc_gcc_builtins.h`;
   a clause that contract lacks gets the `missing-spec` warning of rule 2,
   and without the libc the name is undeclared, an error under rule 1) and
   `type` (`__builtin_va_list`). No name of the two builtin tables has a
   contract in the shipped libc, so the libc exemption covers only names
   outside the tables. A word, not a call, is read: a function pointer to a
   builtin, its use in a `calls` clause or in ghost code are held to the
   rule. The attribute `FC_BUILTIN` fails, under any leading and trailing
   underscores (Frama-C trims them, `cabs2cil.ml`, `check_attribute_name`;
   the print spells it `__FC_BUILTIN__`), in the print and in every file
   read and insertion block (under patch 0019 such a function also gets
   the warning). A list that cannot be read is a line. A Frama-C upgrade
   derives the list again.

Rule 1 reads the warning keys as Frama-C does (`src/lib/utils/log.ml`,
`split_joker`): a key is split at `:`, its empty parts dropped and a last
`*` dropped, so `typing::implicit-function-declaration` is the leaf. An
item whose key covers the leaf (is a prefix of it) and comes last decides;
it must be the leaf itself with the status `error` (or `err`). An item whose
key covers `annot:missing-spec` with a status other than `error`, `err` or
`abort` fails C-V15: `inactive` removes the warnings rule 2 reads, and
`error-once` prints the first only. C-V18 rule 2 refuses the statuses that
make a key less strict and, for a key that covers either of the two, a
`-once` status; C-V15 does not depend on it.

Rule 3 needs `source_dir`: when `toe.json` names none, or a path that is
not a directory, and the overlay declares a function, that is a line.
Rule 3 reads declarations only (a definition in an overlay file is C-V10's
business), and a declaration through a function typedef (`fn_t
__builtin_foo;`) is not one it sees; rule 5 still sees the name.

**What rule 2 does not see.** "Occurs as a word in the text of the row" has
the limit C-V10 and C-V11 already have (`overlay-ledgers.md`, *What is
read*): a function called through a macro whose definition is in no file
read (a header outside `source_dir` and the overlay) is no word of the text,
and its warning is not attributed to the row; nor is a name built by token
pasting. Under a machdep that is not a GCC one, a generic `__atomic_*` call
is renamed to its sized instance of `__fc_gcc_builtins.h`
(`cabs2cil.ml:7036-7056`), and the warning names `__atomic_fetch_add_4`,
which is no word of the text: rule 2 attributes a warning on
`__atomic_<op>_<n>` (`n` of 1, 2, 4, 8, 16) to a row whose text holds
`__atomic_<op>`. Under a GCC machdep patch 0015 elaborates these calls and
no warning remains. The Phase-0 audit (§3.5) lists every `missing-spec`
warning of each unit's log, and the names of `bin/cc-builtins.txt` found in
each unit's print, so such a callee is still seen once, by a person.

**What rule 5 does not see.** The print is the whole unit, so a builtin a
function outside the row uses is a line of the row too (stricter than
needed). The row a contract cites is found by name in the files read; that
the contract Frama-C used is the one that cites it is the business of C-V12
test (f), which compares the contract with the row's `acsl` block. A run
of a Frama-C without patch 0019 prints no warning for a builtin, so its
absence proves nothing there: the record's stamp, compared with the
project's patch-set digest (rule 5 and the gate), is what excludes such a
run; the stamp is the installed Frama-C's word, so a Frama-C installed by
another recipe with a copied stamp is not excluded (as for
`bin/framac-identity.sh`).

The repair for a rule-2 line is a complete contract (§3.2) on the
declaration of `<f>` that cites a row: `stub` for an ordinary function
outside the scope (the row the driver already asks for), `compiler` for a
builtin or a function written in assembly. The contract is a source patch
on the declaration in a file of the sources or a header the unit includes.
A patch adds annotation lines only (`bin/cc-baseline-verify.sh` refuses any
other line, `overlay-ledgers.md:304-306`), and rule 3 refuses a declaration
in an overlay file, so the declaration must already be in the sources. If it
is not, the route is the Frama-C patch of §3.2.

**Severity.** WARN at first, FAIL with the option `--callees`, as C-V10 and
C-V11 are today, and FAIL when they become FAIL. Rule 5 is new in the
implementation's first review and follows the same schedule. C-V12 test (f)
is not implemented with these rules (`step3-decisions.md`): until it is,
nothing compares a citing contract with the row's `acsl` block, and
`--callees` must not be read as making C-V14 complete.

### 3.4 Patch 0017: an `asm` that copies a value

A new numbered patch, **0017** (the triage's numbering: 0016 is the
overflow builtins, 0018 the division guard of
`build-dialect.md` §3.7; they touch different files). It adds to
`src/kernel/internals/typing/asm_contracts.ml` a second code transformation,
registered in its own category before the `asm contracts` one and run
whatever `-asm-contracts` says. The templates are the second argument of
the `Asm` instruction (`src/kernel/services/ast_data/cil_types.ml:1332-1336`);
the stock visitor ignores them.

**When it applies.** All of these hold, or the statement is left as it is:

- the statement is an extended `asm` (`Some ext`) with no `asm_gotos`
  (`asm goto` is never rewritten);
- every template string is the empty string (a space, a newline or an
  assembler comment is not empty);
- `asm_clobbers` is empty or is `["cc"]`; a `"memory"` clobber makes the
  statement a compiler barrier, which is the business of the kind
  `concurrency`;
- the statement has no statement contract (a written one is kept, and the
  statement stays an `asm`);
- the operands are one of two forms:
  - **copy**: one output of constraint exactly `"=r"`, one input of
    constraint exactly `"0"`;
  - **keep**: one output of constraint exactly `"+r"`, no input. Its type,
    after unrolling, is an integer type (`TInt`, `_Bool` included) or a
    pointer type, of size at most a pointer, and is not a bit-field, an
    enumerated type, a floating type or an aggregate. One lvalue is read and
    written in one type, so no conversion occurs;
- no operand's type is `volatile`-qualified, and no operand is a
  bit-field: neither the output lvalue nor the input expression (under its
  casts) is an lvalue whose last offset is a field with a bit width. The
  type of a bit-field is a `TInt` whose size is not the size of the stored
  object, so the rule never depends on how a size is computed;
- for the copy form, the output's type `To` and the type `Ti` of the input
  expression (as written, after its own casts: `void *` for
  `"0"((void *)(p))`) are, after unrolling, one of:
  - two integer types (`TInt`) of the **same integer kind** (`ikind`). So
    `_Bool` (`IBool`) only with `_Bool`, `char` only with `char`, never
    `unsigned char` with `_Bool` nor `char` with `signed char`;
  - two pointer types;
  - a pointer type and an integer type of an unsigned kind other than
    `IBool`, whose size is the size of a pointer;

  an enumerated type (`TEnum`), a floating type, a structure, a union or an
  array is never accepted;
- and the size of `To` is at most the size of a pointer (one register).

The `asm` statement's attributes (`volatile`) do not change the condition:
an empty template emits nothing either way.

**What it does.** The copy form becomes the assignment
`<output> = (To)<input>;` (`Set`, with a cast only if `Ti` differs from
`To`). The keep form becomes `Skip`. A feedback message is printed for each,
at the default verbosity: `empty assembly template: rewritten as an
assignment` (or `as no operation`). Nothing is generated, assumed or marked
valid: the statement is ordinary C afterwards, and WP keeps the frame.

**Why this is not trust.** With an empty template the compiler emits no
instruction between placing the input in the tied register and reading the
output from it. The bits of the output are the bits of the input. The
assignment says the same thing only when the C conversion from `Ti` to `To`
keeps the bits:

- two integer types of the same integer kind are one type up to
  qualifiers: they have the same values and the same representation, and
  the conversion is the identity;
- between pointers, and between a pointer and an integer of the same size,
  GCC documents that "the bits are unchanged" (GCC manual, *C
  Implementation-Defined Behavior*, *Arrays and pointers*).

Every other pair is refused, because the copy and the conversion differ, or
may. Checked on GCC 15.2.0, x86_64, at `-O0` and `-O2`:

- with `int x = -1`, `unsigned long v; __asm__("" : "=r"(v) : "0"(x));`
  gives `0xffffffff`, while `(unsigned long)x` is `0xffffffffffffffff`.
  GCC loads a tied input of a smaller type without the extension the C
  conversion makes, and documents no value for the bits the types do not
  share. A narrowed copy happened to match the conversion in the same
  check, which is the register layout of one target and not a promise, so
  it is refused too;
- with `unsigned char x = 2`, `_Bool v; __asm__("" : "=r"(v) : "0"(x));`
  leaves `(int)v == 2`, while `(_Bool)x` is `1`. Same size and the same
  signedness are not enough: in Frama-C 34.0 `IBool` is an unsigned kind of
  size 1 (`src/kernel/services/ast_queries/cil.ml:2338`, `2384-2385`), and
  the conversion to `_Bool` does not keep the bits. This is why the rule
  asks the same kind;
- with a 3-bit unsigned bit-field as the output and `13` as the input, the
  field reads `13` at `-O2` (and `5` at `-O0`), while the conversion gives
  `5`. Bit-fields are refused;
- an enumerated output happened to keep the value; its range depends on
  `-enums`, so it is refused to keep the rule free of that option.

Same size and different signedness would be a modulo conversion that GCC
defines too; it is refused to keep the rule to the conversions above, and
stays on the trust path (it is rare in an idiom of this kind).

**What it does not do.** It changes nothing for a non-empty template, for a
`"memory"` clobber, for `asm goto`, for operands that are not of the two
forms, or for other operand types. Those stay `asm` statements: under §3.1
they write everything unless a written contract with a row says otherwise.
Nothing changes in WP. The abort on an unbounded range can still happen
with a written contract that names one; that is the writer's to fix.

**Effect on the idiom of §1.1 (expected, not run).** The statement becomes
`__v = (unsigned long)((void *)p);`. No contract, no abort, no row. WP keeps
every location the statement does not name, which is the frame src §4
needed. It does **not** prove `launder(p) == p`: `(int *)__v` is
`addr_of_int` of `int_of_addr p` taken modulo 2⁶⁴ (`MemTyped.ml:940-941`),
and WP gives `addr_of_int (int_of_addr p) = p` only under
`statically_allocated p.base`
(`plugins/wp/share/why3/frama_c_wp/memaddr.mlw:143-145`). For an integer
operand (`unsigned long x` copied to `unsigned long v`) the value is the
input's and `v == x` is proved.

The patch follows the patch set's rules: a header with its rationale and
verification, reproducers under `sdks/frama-c-sdk/tests/cases/patches/`, a
row in the README's table with its "drop when" (upstream treats an empty
template with tied same-size operands as a copy), and a draft under
`design/frama-c-upstream/`. The draft reports two things separately: the
abort on a generated contract (a robustness defect: Frama-C generates a
contract its own plug-in refuses), and the proposal for empty templates.

### 3.5 The skills

- `model-acsl-sl/references/obligation-kinds.md`, a section *Inline
  assembly and builtins*: the mode of §3.1 and why; that WP reads only the
  `assigns` of an `asm` contract; the two statement forms; patch 0017 and
  its limits; and the route for the rest: reproduce, propose, wait.
- `frama-c-launch/SKILL.md`: the generated `verify.sh` passes
  `-no-asm-contracts` and the warning key after `"$@"`, and no `-then*`
  (§3.1, §3.3). The `frama-c-run:` record it leaves is the one of
  `overlay-ledgers.md`.
- `frama-c-monitoring` Phase 0 (`references/phase0-audit.md:18`, and the
  same sentence in `SKILL.md:215`; both list "inline asm" among what is hard
  for WP): the audit lists the `asm` statements of the scope that patch 0017
  does not rewrite, and the functions with no body or an incomplete
  contract (every `missing-spec` warning, attributed to a row or not), from
  one `-print` and one log per unit, so that the proposals are written at
  the start of step 3 and not when a proof stops on them. That print is a
  working file of the audit, not evidence.


### 3.6 Patch 0019: a builtin's generated clauses are announced

`templates/c/tools/frama-c-patches/0019-populate-spec-warn-builtins.patch`
(`src/kernel/internals/typing/populate_spec.ml` only; draft
`design/frama-c-upstream/0019.md`; 0018 is reserved by
`build-dialect.md`). In `Make.get_default` the condition
`has_body || is_frama_c_builtin kf` withholds the `annot:missing-spec`
warning for a builtin; the patch withholds it for a definition only
(`has_body`). The text, the key, the generated clauses and their statuses
are unchanged, so it is a message only. It fires exactly when a clause is
generated: measured on 34.0 with the patch set, the warning for a builtin
called with no contract, for a contract the preprocessor removes (`#if 0`,
a `#define` of the name before the declaration and `#undef` after, a macro
that expands to nothing, an include guard defined before the include), for
a typed instance of a generic `__sync_*` call, and for each `FC_BUILTIN`
function; none for a builtin under a complete contract, for the contract
included normally, for the elaborated builtins (`__builtin_expect`,
`__builtin_constant_p`, `__builtin_offsetof`, the overflow builtins of
patch 0016) and the `va_*` builtins the variadic translation removes (no
call remains), and for a variadic prototype of a typed instance under a
complete contract. The libc builtins of `__fc_gcc_builtins.h` are not
kernel builtins and had the warning already. SDK checks `patch-0019-*`
(`sdks/frama-c-sdk/tests/README.md`). Every campaign that uses a builtin
with no contract now sees the warning; a campaign that read it as noise
must give the builtin a contract under a compiler row instead.

## 4. Files touched

| File | Change |
|---|---|
| `templates/c/tools/frama-c-patches/` | patches 0017 and 0019, their README rows; `apply.sh` gains them in their numbered order; `bin/fetch-sources.sh` names them |
| `sdks/frama-c-sdk/tests/cases/patches/`, `sdks/frama-c-sdk/tests/README.md` | reproducers, the message fixtures, expectations (§6, tests 1-9) |
| `design/frama-c-upstream/` | the drafts 0017 and 0019 |
| `templates/common/tools/bin/cc-lint.sh` | C-V14, C-V15; the reading of `frama-c-run:` records of §3.3 |
| `templates/c/tools/bin/cc-builtins.txt` | the builtins of C-V15 rule 5, derived from the 34.0 sources |
| `templates/c/tools/bin/cc-insert.sh`, `cc-lint.sh` (C-V18 rule 2) | no `-once` status for a key that covers `typing:implicit-function-declaration` or `annot:missing-spec` |
| `templates/c/tools/bin/cc-insert.sh`, `templates/c/tools/bin/cc-baseline-verify.sh`, `design/preprocessed-overlay.md` | the `cc-out:` line and the `ins-c` digest that bind the outputs of a run (§3.3, *The outputs of a run, verified*); the gate rebuilds `ins-c`; the `cc-read:` line and `reads=` digest (the files Q's markers name) and the `fc-patches=` stamp of the record, compared by the gate (§3.3) |
| `tests/fixtures/cc-insert/frama-c`, `sdks/frama-c-sdk/tests/cases/ppov/project.sh` | the stand-in answers `-print-share-path` and, with `STANDIN_GCC`, preprocesses with `gcc -E -C`; the ppov project holds `frama-c-patches/` |
| `tests/test_depth.py` (where the C-V10 and C-V11 tests are), `tests/fixtures/` | level-1 tests 10-18 and their fixtures (overlay texts, sheets, `tcb.tsv`, logs); prints recorded from Frama-C 34.0 with the patch set (`tests/fixtures/cc-insert/prints/`), which the stand-in frama-c writes as the print of a run |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | the two rules (the `frama-c-run:` record itself is added there by `preprocessed-overlay.md`); *Callees* and C-V10 rule 3: the statement of a stub row holds the three clauses `assigns`, `exits`, `terminates` (Q6) |
| `templates/c/skills/model-acsl-sl/references/obligation-kinds.md` | §3.5 |
| `templates/c/skills/frama-c-monitoring/references/phase0-audit.md`, `templates/c/skills/frama-c-monitoring/SKILL.md` | the Phase-0 list |
| `templates/c/skills/frama-c-launch/SKILL.md` (the `verify.sh` it generates) | `-no-asm-contracts` and the warning key after `"$@"` |


## 5. Out of scope

- Proving anything about an `asm` statement that patch 0017 does not
  rewrite. Its contract is trust, by a row.
- The semantics of atomics and of concurrency, compiler barriers included.
  `tcb.tsv` has the kind `concurrency` for that, and patch 0015 covers GCC's
  `__atomic_*` builtins in the frontend.
- A WP change that degrades an unbounded `assigns` range to "this whole
  memory chunk" instead of aborting. It is the natural upstream fix for the
  abort; it is named in the draft and not specified here.
- A pattern form of the `c` block that would cover every expansion of a
  macro whatever its argument (Q4).
- The three builtins of patch 0016.


## 6. Tests and acceptance criteria

Each can fail.

Frama-C SDK tests (where Frama-C may run). Each WP goal has its `\false`
twin, which must stay unproved.

1. Stock 34.0 on the idiom of §1.1, default options, with a goal after it:
   the run stops with "Invalid infinite range". Recorded as the reproducer.
2. Stock 34.0, the same file, `-no-asm-contracts`: no abort; the frame goal
   (`*q == 1` after `*q = 1; r = launder(p);`) is not proved.
3. Patched, `-no-asm-contracts`: the print shows
   `__v = (unsigned long)((void *)p);` and no `asm`; the log has the
   feedback message; the frame goal is proved; the smoke run is clean.
   `launder(p) == p` is not proved (expected, §3.4).
4. Patched, an integer copy (`unsigned long x` into `unsigned long v`):
   `ensures \result == x` is proved.
5. Patched, operands of different sizes or signedness, each with the goal
   the conversion would give (`\result == (unsigned long)x` for `int x` into
   `unsigned long v`; `\result == (int)x` for `unsigned long x` into
   `int v`; `\result == (unsigned)x` for `int x` into `unsigned v`;
   `\result == 1` for `unsigned char x = 2` into `_Bool v`;
   `\result == (char)x` for `signed char x` into `char v`): the print
   keeps the `asm`, and none of the goals is proved.
5b. Patched, accepted pairs: `_Bool` into `_Bool`, `char *` into
   `void *` (pointer into pointer), a pointer into `unsigned long`,
   `unsigned long` into a pointer: the print shows the assignment.
6. Patched, not applied, the print keeps the `asm`: a non-empty template
   (`"incl %0"`, tied); a template of one space; a `"memory"` clobber; an
   `asm goto` with an empty template; untied operands (`"=r"` and `"r"`); a
   `volatile` operand; a bit-field output (`"=r"(s.f)`, `f` of width 3) and
   a bit-field input; an enumerated output; a written statement contract on
   an empty-template copy.
7. Patched, the keep form (`__asm__("" : "+r"(x))`): rewritten to nothing;
   `x` keeps its value (proved).
8. A written statement contract before a non-empty `asm`, with
   `-no-asm-contracts`, stock and patched: a location outside its `assigns`
   keeps its value (proved); a goal that only its `ensures` would give is
   not proved; its `requires`, false at that point, makes no goal fail.
   This pins §1.1.
9. Message fixtures, recorded verbatim from 34.0 with their line layout: a
   call to a body-less function with no contract; one whose contract lacks
   `assigns`; a call to an undeclared function, with the warning key and
   without; a body-less function whose contract has an `assigns` and
   nothing else (expected: the second message, for `exits` and
   `terminates`, §1.2); a prototype with explicit `assigns`, `exits` and
   `terminates` (expected: no `missing-spec` warning), and the same for a
   `noreturn` prototype; a function name long enough that the message
   wraps. The level-1 tests read these files, so the patterns are tested against the
   tool's output and not against a hand-written form.

Level 1 (no Frama-C), on fixture overlays, sheets and logs:

10. A `PROVEN` row whose log has two `frama-c-run:` records, one without
    `-no-asm-contracts`: `C-V14`. A log with no record: `C-V14` and
    `C-V15`. A record with `-no-asm-contracts` and, later,
    `-asm-contracts`: `C-V14`. A record with a `-then` word: `C-V14` and
    `C-V15`. Review 6: a link to `/proc/self/cwd` placed so the name
    exists on both sides (`--work` under the root), a link to
    `/proc/self/cwd` and to `/dev/fd`: refused; a source under `/dev/shm`:
    accepted; `#embed` after a `/*` in a string, split by a splice with a
    trailing blank, with CR LF line ends, after a lone CR: refused.
10b. A row whose evidence log is clean and whose wrap log
    `<L>.wrap.<f>.log` has a record with `-asm-contracts` after
    `-no-asm-contracts`: `C-V14`. The same wrap log without the warning
    key: `C-V15`. A verdict row in wrap mode whose wrap log is missing:
    `C-V14` and `C-V15`.
11. A statement contract before an `asm` statement in the text of a
    `PROVEN` row, citing an accepted compiler row named in the `tcb` cell,
    whose text and `asm` statement equal the row's blocks: no line. The
    same with: no citation; an extra clause; an `ensures`; a
    `behavior b:` prefix; one more clobber in the `asm` statement than in
    the `c` block: `C-V14` each. Only the citation comments differ: no line.
12. A statement contract before a statement that is not `asm`: `C-V14`.
13. A `"memory"` clobber whose contract's `assigns` names only a local
    variable: `C-V14`.
14. An insertion whose anchor stops before the `asm` statement's `;`:
    `C-V14`.
15. The fixtures of test 9: the first or the second message for `f`, where
    `f` occurs in the text of a `PROVEN` row: `C-V15`; where `f` occurs in
    no row's text: no line; the wrapped message: still `C-V15`.
16. A record without
    `-kernel-warn-key=typing:implicit-function-declaration=error`:
    `C-V15`. A record with it and, later, `-kernel-warn-key=typing=active`:
    `C-V15`. A record with it and, later, `-kernel-warn-key=*=feedback`:
    `C-V15`. A record with a later item for another key
    (`annot:missing-spec=error`): no line.
16b. The fixture of test 9 for a contract with `assigns` only, where the
    function occurs in the text of a `PROVEN` row: `C-V15`. The fixture
    with the three clauses, and the `noreturn` one with the three clauses:
    no line. A stub contract in the overlay with `assigns` and `exits` but
    no `terminates`: `C-V15` (rule 4).
16c. An overlay header that declares `__builtin_foo`, which no file of the
    sources declares: `C-V15`. A contract on a declaration of
    `__builtin_bar` in the sources that cites a `stub` row: `C-V15`.
17. A function contract citing a compiler row, whose text differs from the
    row's `acsl` block: `C-V12` (test (f)). A compiler row whose `statement`
    has two `acsl` blocks, or none: `C-V14`. A statement contract before an
    `asm` that cites a `stub` row: `C-V14`. A template with two consecutive
    spaces in the overlay and in the `c` block: no line.
17b. An inserted contract: the citation, the contract and the `asm`
    statement are read in the fixture's `<log>.ins.c`; one character of
    the template changed there: `C-V14`. A value fact `admit` directly
    after the `asm` statement, citing a row whose `c` block is that
    statement: no line; whose `c` block is another statement: `C-V14`.
    A `<log>.ins.c` edited by hand is not the one the record binds: the
    inserted text is not read, a `C-V14` line.
18. Every existing fixture: no new FAIL without `--callees`.
19. The outputs of a run (implementation review 2). A `<name>.ins.c`
    beside the evidence of an `OPEN` row holding `frama-c-run: junk`, a
    hand-written `<log>.ins.c` of a unit with no insertion file, a
    hand-written `<log>.print.c`, a log with no `cc-out:` line: each file
    is read as a file of the overlay, and rule 5 has no print (`C-V15`).
    An `#include`, a row of `pp-args.tsv` or a link that names an output:
    `C-V14` and `C-V15`. Rule 5 on prints recorded from 34.0 with the
    patch set (`tests/fixtures/cc-insert/prints/`): a generic `__sync_*`
    call (its typed instance and the generic declaration, `C-V15`), a
    function pointer with a `calls` clause and a ghost call, token
    pasting, `FC_BUILTIN` in four spellings: `C-V15`; a variadic function:
    no line; a builtin declared under a compiler contract: no line. The sized `__atomic_fetch_add_4` warning of a machdep that is
    not a GCC one is attributed to the row: `C-V15`. SDK checks `print-*`
    pin what the print shows (`sdks/frama-c-sdk/tests/README.md`).
20. The evidence from the run (implementation review 3). A builtin
    declared under a compiler contract that the preprocessor removes
    (`#if 0`, `#define`/`#undef` of the name, an empty macro, an include
    guard defined before the include), with the recorded patch-0019
    warning in the log: `C-V15`; a pasted name with that warning:
    `C-V15` (rule 5); the contract that reaches Frama-C, no warning: no
    line. An include cut by a line splice, a computed include, an
    `#include_next` or `#embed` of a macro: `C-V14` and `C-V15`; a literal
    include: no line. A `cc-out:` line appended after the record changes
    nothing. A K&R definition before `typedef int o;`: `o` is not a
    global. SDK checks `patch-0019-*` on the patched build.
21. What the preprocessor read (implementation review 4), with the
    stand-in preprocessing by `gcc -E -C` (skipped without GCC): a
    pristine source that includes the print of another log by `%:include`,
    `%:include` of a computed name, `??=include` under `-std=c99`, a form
    feed before `#`, a vertical tab after it, a vertical tab and a space
    before it: `C-V14` and `C-V15`; a comment that spans lines before
    `#include`: GCC under `-C` reads nothing, no line; a link of
    source_dir, and a link in an include directory outside it, to the
    print: `C-V14` and `C-V15`; an `-imacros` file that includes the print:
    both names in `cc-read:`, `C-V14` and `C-V15`; a record without
    `cc-read:`: both. A cell `-include,${ROOT}/…` or `-imacros,${SRC}/…`
    whose file is a link to the print: `run` refuses it, and the cell is a
    line; a record element naming a file of the (gone) view that is a link
    to the print: a line. A computed include in a patched source: WARN
    only; in a file of the overlay: FAIL with `--callees`. The stamp: none,
    another: `C-V15` and the gate fails; the project's: no line; a
    `tool_identity` with other digits: `C-V8`. `void h(void) NOTHROW;`
    before `typedef struct { int a; } o;`: `o` is not a global; before
    `unsigned long o;`: it is.
22. The names of Q's markers (implementation review 5), with
    `gcc -E -C -I.`: an include through `-I.` with `..`, through
    `/proc/self/cwd`, `/proc/self/root`, a link to `/proc/self`, and a
    forged marker naming no file: `run` refuses, no record; a name with a
    byte above 127 through a link to the print: the print in `cc-read:`,
    `C-V14` and `C-V15`; `#embed`, `%:embed`, `# /* */ embed`: refused. A
    `cc-read:` line edited after the run: both rules; an `i-overlay:` line
    without `reads=`: the gate fails. A patch set without `0019-*.patch`:
    `C-V15`.


## 7. Open questions

- **Q1. Is patch 0017 wanted, or should every `asm` be a row?** The patch
  removes a person's decision for the commonest idiom. The argument
  against: it puts a piece of GCC's operand model into the frontend, and a
  reviewer may prefer to see it in `tcb.tsv`. Proposed: the patch, with
  each rewrite still **listed** by C-V14 as INFO from the feedback message
  (`asm: empty template, rewritten`).
- **Q2. A statement contract that is not before an `asm`.** WP 34.0 skips it
  with a warning. C-V14 fails it (rule 2), which may break overlays written
  before this rule. Proposed: FAIL, under the same `--callees` schedule.
- **Q3. The message texts.** C-V15 matches two warning texts of 34.0,
  pinned by SDK test 9. A Frama-C upgrade re-pins them; the alternative is
  a small plug-in on the AST (the frama-c-sdk MCP server could list
  functions with generated clauses). Proposed: the texts, re-pinned with
  the version.
- **Q4. One row per expansion, or a pattern?** A macro used in fifty places
  with fifty argument texts gives fifty `c` blocks. Proposed: the exact key
  of §3.2 now; a pattern form only if a campaign needs it, as a new
  specification.
- **Q5.** Answered in round 1: a `"memory"` clobber with no contract writes
  everything under §3.1, which is the sound default. ACSL has no
  `\everything`; a contract is trust by a row and must name memory.

### Decided

- **Q6. Generated `exits` and `terminates` of a stub.** Decided by the
  maintainer: a stub or compiler contract carries explicit `assigns`,
  `exits` and `terminates`, and a generated clause of any kind fails
  C-V15. Reason: the kernel generates `exits \false` and `terminates \true`
  for a body-less callee (`populate_spec.ml:296-305`, `679-691`), and WP
  uses them as hypotheses of the caller's own `exits` and `terminates`
  goals. Migration: existing stubs with an `assigns` only get the WARN of
  C-V15 at first and FAIL with `--callees`, as for every line of the rule;
  each must gain the two clauses before `--callees` is on.


## Revision history

- Round 1. The tied-operand rule was unsound for operands of different
  sizes (checked on GCC 15.2.0: a widened `int` gives `0xffffffff`, not the
  conversion's value). Patch 0017 (number from the triage) no longer
  generates an `ensures`, which WP would not read anyway: it rewrites an
  empty-template `asm` with tied operands into an assignment, only for the
  type pairs whose C conversion keeps the bits, and never for `asm goto`, a
  `"memory"` clobber, or a written contract. Every banked run passes
  `-no-asm-contracts`, so no generated contract exists; a written `asm`
  contract is `assigns` only. C-V14 and C-V15 read the overlay text and the
  log, not the print; the statement has fenced `c` and `acsl` blocks that
  the linter compares (one row, one text). C-V15 cites the existing
  `-kernel-warn-key` rule, checks it, matches both `missing-spec` messages
  with their line layout, has no dead exception, and says where a
  declaration may live. The `frama-c-cmd:` line of the recipe log is
  defined here for C-V14 to C-V18. New SDK tests pin the messages and WP's
  reading of an `asm` contract; negative tests for widening, narrowing and
  signedness; level-1 tests and their files are listed. Q2, Q3 and Q5
  answered or replaced; `\everything` removed.
- Round 2. Patch 0017 accepts two integer types only of the same integer
  kind: same size and signedness admitted `unsigned char` into `_Bool`,
  which does not keep the bits (checked on GCC 15.2.0: the copy leaves 2,
  the conversion gives 1). Bit-field operands and enumerated types are
  refused (a 3-bit field output read 13 at `-O2` where the conversion gives
  5). The recipe log is read through the `frama-c-run:` record of
  `overlay-ledgers.md`; the `frama-c-cmd:` line is
  withdrawn. Every record must pass; no `-then*`; `-asm-contracts` may not
  follow `-no-asm-contracts`; the last `-kernel-warn-key` item that names
  `typing` or a wildcard decides. The print stays out of both rules, except
  an INFO count; inserted contracts are read in `<log>.ins.c`. The
  `acsl` block is required and compared by C-V12 test (f); C-V14 compares
  the `c` block with one normalisation for both sides and fails a citation
  of a row of another kind. The value fact's placement and statement are
  stated. C-V15: rule 3 refuses a function declaration in an overlay file;
  a builtin's contract cites a `compiler` row; the function form is for a
  function the sources declare, an undeclared builtin goes the patch route;
  the limit of the word reading is stated; only a generated `assigns`
  fails (Q6). Tests added for each.
- Round 3. The type condition of the keep form (`"+r"`) is stated in §3.4;
  test 5b adds a pointer-into-pointer pair; the revision history no longer
  cites internal decision labels.
- Round 3, routed items. The warning key is written as one argument,
  `-kernel-warn-key=…`, as the run record writes every option; an inserted
  value fact uses the block field `at=after`; the `acsl` block is the whole
  citing annotation block, and proved clauses go in a separate block.
- Round 4. §3.3 says that the two-word form `-kernel-warn-key <value>` is
  refused by C-V18 rule 2 of `preprocessed-overlay.md`.
- Consistency pass. "The log of a row" is every recipe log of the row (the
  evidence log and each wrap log, `preprocessed-overlay.md` §3.2), and
  C-V14 and C-V15 read every one; test 10b added; patch 0018 is
  `build-dialect.md` §3.7.
- Maintainer decisions. Q6 decided and moved to *Decided*: a contract under
  a stub or compiler row has explicit `assigns`, `exits` and `terminates`,
  and a `missing-spec` warning for a function named in a row fails for any
  clause list (the INFO case is removed); tests 9 and 16b updated (a
  passing case with the three clauses, a `noreturn` case); the change to
  `overlay-ledgers.md` (*Callees*, C-V10 rule 3) is listed. Patch 0016 is
  cited as "the specification of patch 0016", with no file name and no
  pull request number.
- Implementation review 1 (2026-12-27). C-V15 rule 5 added: a builtin
  Frama-C 34.0 declares itself prints no `missing-spec` warning
  (`populate_spec.ml:246`), so a call to one with no contract was proved
  under generated clauses with no row and no line. The names are a list
  shipped as data, `bin/cc-builtins.txt`, derived from the 34.0 sources;
  §1.2 states the case. Rule 1 reads keys as Frama-C normalises them, and
  a key that covers `annot:missing-spec` may not be silenced or set to a
  `-once` status; rule 3 without `source_dir` is a line; rule 4 asks the
  `\from` of each `assigns`. The severity paragraph says that C-V12
  test (f) is not yet implemented.
- Implementation review 2 (2026-12-27). The outputs of a run are verified
  before a rule skips them: C-V18 accepts the log's records, the print has
  the digest of the `cc-out:` line run now writes, `<log>.ins.c` the
  `ins-c` digest of the `i-overlay:` line, which the gate rebuilds; any
  other file of those names is a file of the overlay, and nothing may
  reach a verified output. Rule 5 reads the print, so token pasting, ghost
  code, `calls` clauses and the renaming of a generic `__sync_*` call are
  seen; the declaration with the contract is read in the unit or a header
  it includes; the kinds `generic`, `instance` and `variadic` are added to
  `bin/cc-builtins.txt`; `FC_BUILTIN` is refused under any underscores.
  Rule 2 attributes the sized `__atomic_*` warning of a machdep that is not
  a GCC one; the memory floor of C-V14 rule 5 no longer counts a struct
  tag or the name of `typedef struct { … } name;`.
- Implementation review 3 (2026-12-27). Rule 5 takes the evidence that a
  contract reached a builtin from the run: patch 0019 (§3.6) makes Frama-C
  print the `missing-spec` warning for a body-less builtin whose clauses
  are generated, and a warning on a builtin name of the print fails; no
  reading of the source accepts a contract any more (a contract the
  preprocessor removes was accepted), so the limits about includes are
  gone and the row is found by name in the files read. Line splices are
  joined in a preprocessor line, and an include whose operand is not a
  literal is a line. The binding of the print rests on the log (stated),
  and the first `cc-out:` line after a record is the one read. `instance`:
  a variadic prototype of a typed instance is accepted and its contract
  used; the line stays, with that reason. The memory floor reads K&R
  definitions.
- Implementation review 4 (2026-12-27). §3.3: the reach of an output is
  read from what the preprocessor read, not from the spelling of a
  directive: `run` builds Q for every banked run and records the files its
  line markers name, and the force-included files, resolved (`cc-read:`,
  `reads=` rebuilt by the gate); a verified output, or a `.print.c` or
  `.ins.c` under the logs, among them is a line of both rules. The
  `-include` and `-imacros` values are compared by real path with `${SRC}`
  and `${ROOT}` substituted and a view path read as source_dir; `run`
  refuses a force-included output. The directive scan stays as an early
  warning (digraphs, trigraphs, form feed and vertical tab, comments across
  lines); a computed include is a line in a file of the overlay only.
  Rule 5: the record holds the installed Frama-C's patch stamp, compared
  with the project's patch-set digest by rule 5 and the gate, and C-V8
  compares `tool_identity`'s digits; the two sentences that said C-V8
  attested patch 0019 are corrected. The memory floor ends a declaration
  at its `;` after a word that follows a parameter list, unless K&R
  parameter declarations run on to a `{`.
- Implementation review 5 (2026-12-27). §3.3: a marker name is read as
  the file system's bytes, and `run` refuses a relative name (an include
  through `-I.` that `..` leaves), a name under `/proc`, `/dev` or `/sys`
  (before or after resolving any part of it) and one that does not
  resolve; `#embed` writes no marker and is refused in any file read. The
  `cc-read:` line is bound to `reads=` (lint), and the gate fails a
  stamped record without `reads=`. The text says that every earlier log is
  run again into a new log, and that a later change of the patch set fails
  every banked log at the gate. Rule 5 asks for a `0019-*.patch` in the
  set; the gate's INFO line marks a `frama-c` under the project root.
- Implementation review 6 (2026-12-27). §3.3: a marker name is followed
  one component at a time, each link's target tested before it is
  followed, so a link to `/proc/self/cwd` or `/dev/fd` is refused
  (realpath ended elsewhere); `/dev/shm` is allowed. The `#embed` scan
  reads the translation phases (line ends, splices with trailing blanks,
  comments and literals), and the text says what a missed spelling could
  add.
- Implementation review 7 (2026-12-27). §3.3: the `#embed` scan replaces
  trigraphs only when the run's dialect does (Frama-C's `-std`, then the
  row's last `-std`), and reads the `<…>` of an `#include` as a header
  name, not as the start of a comment. Tests pin the limit of 40 links and
  a link loop.
