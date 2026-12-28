# The preprocessed overlay: annotations where a macro builds the code

**Status: specification, written 2026-12-26, revised once (§9). Nothing is
implemented.** The maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked), [`step3-decisions.md`](step3-decisions.md),
`templates/c/tools/bin/cc-baseline-verify.sh` (its header) and
`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`
(*Callees*, *DONE*).


## Summary

- The overlay of `--driver cc` is a set of patches that add ACSL comments
  to source files. `bin/cc-baseline-verify.sh` checks that each patched
  file, with its ACSL removed, is the pristine file.
- ACSL cannot be attached to code that a macro builds. With Frama-C's
  default preprocessing (`gcc -C -E -I.`), a comment inside a `#define` is
  not passed into the macro's expansions, so it never reaches the parser.
  A loop that comes from a macro can carry no invariant, a statement that
  comes from a macro no contract.
- A campaign went round this by inserting annotations in the preprocessed
  file with a script of its own, and checking the result itself (src §6).
  It then asked its person to accept the mechanism, because the driver had
  no check for it.
- This specification makes it a second form of the overlay: an **insertion
  file** per unit. One shipped script, `bin/cc-insert.sh`, obtains from
  Frama-C the text it would parse, applies the insertions, checks the
  result with a second, independent routine, runs Frama-C and records the
  digests. The gate rebuilds the same text with the same script and
  compares it with the record. No row of `tcb.tsv` is added. What is
  trusted is shipped, tested code, as for the patches: what Frama-C reads
  is the text it would have parsed from the patched unit, plus comments.


## 1. The problem

### 1.1 The case

Invented:

```c
#define FILL(dst, n, expr) do {                  \
	for (unsigned __i = 0; __i < (n); __i++) \
		(dst)[__i] = (expr);             \
} while (0)

int load(struct tab *t, const struct hdr *h)
{
	FILL(t->lo, h->n_lo, decode16(h, __i));
	FILL(t->hi, h->n_hi, decode32(h, __i));
	return 0;
}
```

WP needs a loop invariant and a `loop assigns` on each `for`, and the two
need different bounds. There is no place for them in the source: a loop
annotation written before `FILL(…)` attaches to the outer `do … while (0)`,
not to the inner `for`; written inside the `#define`, it is dropped by the
preprocessor. The code under evaluation is read-only, so the macro cannot
be changed.

The same holds for a statement contract on an `asm` statement that a macro
builds ([`compiler-level-trust.md`](compiler-level-trust.md) §3.2), and for
an instance of a fresh allocation where the call is inside a macro
([`wp-allocation-freshness.md`](wp-allocation-freshness.md) §3.4).

### 1.2 What the campaign did

It preprocessed the unit with the real build's command, inserted one fixed
annotation text in front of each of the two expansions of the loop header,
gave the result to Frama-C, and checked that the file minus the annotation
is byte for byte the preprocessed file. The check was the campaign's own
script and its own log line. It presented the mechanism to its person as a
new kind of overlay that needed explicit acceptance (src §6).

### 1.3 What auto-wp has today

- `bin/cc-baseline-verify.sh` reads `<overlay_dir>/patches/` only: unified
  diffs against files of `source_dir`. "Every regular file under
  `patches/`, at any depth and whatever its name, is a patch"
  (`cc-baseline-verify.sh:28-29`). When `patches/` is absent it prints
  `overlay: no patches` and stops (`:203-206`).
- Rules C-V10 and C-V11 read the `.c` and `.h` files of the overlay and the
  text the patches leave. They know nothing of a preprocessed file.
- Frama-C does not preprocess a file whose name ends in `.i`
  (`src/kernel/services/ast_queries/file.ml:105-107`, `NoCPP`). It also
  skips, for such a file, its second pass, which expands macros inside
  annotations (`file.ml:646-652` against `:668-693`).
- DONE of step 3 requires `bin/cc-baseline-verify.sh` to pass. A unit
  verified from a hand-made `.i` passes it trivially: the gate does not
  look at the file Frama-C read.
- awp ships no `verify.sh`: the Scaffolder writes a skeleton
  (`frama-c-launch/SKILL.md:213,334`). The recipe log has no defined
  format; the linter checks only that the evidence path is a file.

The fourth point is the defect. The campaign's check was sound, as far as
its description goes. But the driver's gate could not see whether it was.

### 1.4 What Frama-C parses

For a `.c` file, Frama-C 34.0 does two passes:

1. It runs the preprocessor with its own implicit arguments added to the
   command and to `-cpp-extra-args`: `-I<generated machdep dir>
   -I<share>/libc -U… -D__FRAMAC__ -dD -nostdinc -undef -imacros
   __fc_builtin_macros.h -std=…` (`file.ml:527-600`; the expected command in
   `tests/syntax/cpp-command.t/run.t:22`). `-dD` keeps the `#define` lines
   in the output.
2. With a GNU-like preprocessor and annotations read (the default),
   `Logic_preprocess.file` (`file.ml:668-693`) takes that output, removes
   the `#define` and `#undef` lines, runs the preprocessor again on the
   annotations with those definitions, and writes the result to a
   temporary file `<basename>XXXXXX.pp`
   (`kernel/internals/parsing/logic_preprocess.mll:515-531`). The parser
   reads that file.

The `.pp` file is the text Frama-C parses. Its annotations, those of the
source patches, of the overlay headers and of Frama-C's libc (for example
`share/libc/stdio.h:149`, `\result == EOF`), have their macros expanded.
awp relies on that expansion: a K5 lemma such as `lemma toy_max_frame:
TOY_MAX_FRAME == 64` names a macro of the build
(`model-acsl-sl/references/obligation-kinds.md:204-209`).

The output of the preprocessor alone is not that text. It holds `#define`
lines, which the C lexer refuses in a `.i` (`clexer.mll:756`), and its
annotations are not expanded. A `.i` built from it would make every
annotation of the unit mean something else, or fail to parse. So Q (§2)
is taken from Frama-C itself, not rebuilt beside it.

Temporary files are kept with `-keep-temp-files` (`temp_files.ml:13-14`,
`kernel.ml:2000-2004`) and are created by `Filename.temp_file`
(`lib/utils/filesystem.ml:138-139`), so in `$TMPDIR`. A parse-only run with
`TMPDIR` set to a fresh, empty directory therefore leaves exactly one
`.pp` file there: Q. `-print-cpp-commands` (`kernel.ml:1018-1022`) gives
the first pass's command only, and is not used.

This is read from the 34.0 sources; nothing was run. SDK tests 15 to 17
(§6) check it on the tool.


## 2. Terms

- **Patched view**: a scratch tree that is `source_dir` with every patch
  of `<overlay_dir>/patches/` applied (§3.2).
- **Q**, the preprocessed unit: the `.pp` file Frama-C 34.0 writes when it
  parses the unit of the patched view with the unit's parsing options
  (§1.4, §3.2). When the second pass does not run (`-no-pp-annot`, or a
  preprocessor that is not GNU-like), Q is the single `<basename>XXXXXX.i`
  file the first pass writes.
- **Insertion.** One annotation placed before one occurrence of an anchor
  in Q.
- **R**: Q with the insertions applied, written as a `.i` file. Frama-C
  reads R.
- **Insertion file.** `<overlay_dir>/insertions/<unit path>.ins` (§3.1).
- **Parsing options** of a unit: its row of `<overlay_dir>/pp-args.tsv`
  (§3.2).
- **Canonical form** of Q or R: the text with every line whose first
  non-blank character is `#` removed and every occurrence of the patched
  view's root path replaced by the text `$VIEW`. It does not depend on the
  work directory.


## 3. The change

### 3.1 The insertion file

One per unit, at the unit's path under `<overlay_dir>/insertions/` with
`.ins` appended. A sequence of blocks:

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
- The anchor is read as a sequence of C preprocessing tokens. White space
  between its tokens does not matter.
- `anchor=<k>/<N>`: within that function's body in Q, the anchor occurs
  exactly `N` times in code (I3), and the annotation goes immediately
  before occurrence `k`. `k` may be `*`: before each occurrence.
- `at=after` (optional): the annotation goes immediately after the last
  token of the occurrence instead of before its first. It is the form for
  an `admit` that follows a statement a macro builds, an `asm` statement
  for example (below). The character of Q right after that token is not
  `/`, or the applier refuses the block, so that the checker's walk stays
  exact (§3.3).
- `macro`: the macro whose expansion produces the anchor. It is the reason
  the insertion is not a patch.

**The inserted text.** For an annotation of one line: the annotation and
one space. For an annotation of several lines: the annotation, a newline,
a line marker `# <L> "<F>"`, and a newline. `<L>` and `<F>` are the line
and the file of the insertion point in Q: the file of the last line marker
before it, verbatim, and its line plus the newlines between it and the
insertion point. Flags 3 and 4 of that marker are copied; flags 1 and 2 are not.
Frama-C's locations after the annotation then stay those of the unit, and
so do the lines that Gate Φ's reader and C-V14 show. The annotation's own
location is the anchor's line.

An insertion can hold a statement annotation only: `assert`, `check`,
`admit`, a statement contract, loop annotations, ghost statements. It
cannot hold a function contract, a global annotation (`lemma`,
`axiomatic`, `predicate`, `logic`, a global ghost declaration) or anything
outside a function body (I4). A function contract on a function written
in the source is reached by a patch; a function that a macro builds is
out of scope (§5).

A statement contract before an `asm` statement has an anchor that holds
the whole statement, from `asm`, `__asm` or `__asm__` to the `;` that ends
it at parenthesis depth 0 (`compiler-level-trust.md` §3.3, C-V14): the
anchor is then that statement, which C-V14 reads in `<log>.ins.c`. An annotation that follows an
`asm` statement (an `admit` on its effect) uses the same anchor, the whole
statement, with `at=after`: it starts right after the statement's `;`. The
applier refuses a block whose anchor starts with one of these words and
does not end with that `;`, whatever its `at`.

A text format with anchors, not a diff of the `.i`: a preprocessed kernel
unit has tens of thousands of lines, an expansion is one long line, and the
line markers hold absolute paths. An anchor is the same on every machine.

### 3.2 How Q and R are produced: `bin/cc-insert.sh`

A new shipped script, `templates/c/tools/bin/cc-insert.sh`. It is the only
builder of the patched view, of Q and of R. The gate calls it; `verify.sh`
calls it. Neither builds them by other code.

**The parsing options.** `<overlay_dir>/pp-args.tsv`, tab-separated, this
header, one row per unit:

```
unit	args
```

`unit` is relative to `source_dir`. `args` is a JSON array of strings, on
one line: the Frama-C options that decide what is parsed and how it is
typed. Only these are allowed in it: `-cpp-extra-args`,
`-cpp-frama-c-compliant` and its negation, `-frama-c-stdlib` and its
negation, `-machdep`, `-enums`, `-pp-annot` and its negation, `-c11` and
`-std`. Each is one element, in the form `-opt` or `-opt=value`. `-enums`
does not change the text of Q; it is here because it decides how the
parsed enumerations are typed, as `-machdep` decides the sizes
(`build-dialect.md` writes both from its record). A path under
`source_dir` is written with the prefix `${SRC}`; paths outside it (the
build tree of an out-of-tree build, which holds the generated headers) are
written as they are. `-json-compilation-database` is refused: its entries
hold absolute source paths, which cannot be moved to the view. The
onboarding's prober writes the file from the compilation database or the
hand-built flags, in the same step that records them in the onboarding
package (`frama-c-launch/templates/onboarding-package.md`, §1). A unit
without a row has no parsing context for this script.

**No `-cpp-command`.** awp generates none: no template, script or SDK file
of awp passes one. Frama-C then uses its built-in command,
`gcc -C -E -I.` (`system_config.mli:75-80`), unless the variable `CPP` is
set at run time (`system_config.ml.in:71-75`), and `run` clears it (*The
cache and the environment*). A command is executed through the shell,
and its first word decides which program preprocesses. Any value of
`-cpp-command` is therefore refused in version 1. A target whose build
needs another preprocessor (a cross compiler) cannot be banked in version 1 (§7, Q11).

**The value of `-cpp-extra-args`.** Frama-C pastes it into the
preprocessing command and runs that command through the shell
(`Sys.command`, `file.ml:663`; `replace_in_cpp_cmd`, `:390-408`). A shell
expands what a split into words does not see: `$(…)`, a backquote or
`$VAR` can produce an `-include` that no word shows, and `;` or `|` can
run a second command or rewrite the output. A word that GCC accepts can
also change what preprocesses (`-wrapper`, `-B`, `-fplugin=`) or where it
looks (`--sysroot=`, `-iprefix`). The rules below are positive: what they
do not name is refused. `cc-insert.sh` applies them in every run and in
the gate, and C-V18 applies them to the record.

1. **The characters, on the raw value, before any split.** The literal
   text `${SRC}` and `${ROOT}` is set aside. The scan has two states, *unquoted* and *in
   single quotes*, and starts unquoted. Unquoted, a character must be an
   ASCII letter, an ASCII digit, a space, a tab, or one of `-` `_` `=` `.`
   `,` `/` `:` `+` `%`. A `'` opens a single-quoted segment. In single
   quotes, any character but a newline is allowed, and a `'` closes the
   segment. The shell expands nothing in single quotes. The value must end
   unquoted. A double quote is refused outside single quotes, so no
   double-quoted string exists in which `$` or a backquote would expand:
   `-DX="'$(id)'"` is refused at its first `"`. Single quotes carry
   everything a double-quoted string could: `-DNAME='"a b"'`, `-D'F(x)=x'`.
2. **The words.** The accepted value is split with `shlex` under POSIX
   rules. For this character set, that is exactly what the shell does,
   since nothing is left to expand. Each word, or each pair of words for
   a separate argument, must have one of the forms of the table. The table
   is part of `cc-run-options.txt`, beside the analysis options:

   | Form | Allowed argument |
   |---|---|
   | `-D<name>`, `-D<name>=<value>`, `-D <name>[=<value>]` | `<name>` an identifier, optionally followed by a parameter list; any value |
   | `-U<name>`, `-U <name>` | an identifier |
   | `-I<dir>`, `-I <dir>`, `-iquote <dir>`, `-isystem <dir>`, `-idirafter <dir>` (attached forms too) | a directory; not `-` (`-I-`), and not starting with `=` (sysroot-relative) |
   | `-include <file>`, `-imacros <file>` (attached forms too) | a file, under the rule of *Force-included files* |
   | `-std=<value>` | `c89`, `c90`, `c99`, `c11`, `c17`, `c18`, `c23`, `c2x`, and their `gnu` forms |
   | `-nostdinc`, `-undef` | none |

   Every other word is refused. That includes `-f…`, `-m…`, `-W…`, `-O…`,
   `-w`, `@<file>`, `-Wp,…`, `-Xpreprocessor`, `-Xclang`, `-specs=`,
   `-wrapper`, `-B…`, `--sysroot=`, `-isysroot`, `-iprefix`, `-iwithprefix`,
   `-iwithprefixbefore`, `-imultilib`, `-include-pch`, and every `--`
   long form. These are what awp keeps today. The parse oracle of
   `bin/framac-onboard.sh` keeps only `-I`, `-D`, `-include` and
   `-isystem` (`framac-onboard.sh:121-127`), and so does
   `bin/framac-queue.sh` (`:27-35`). A machine or dialect flag of the build
   (`-m64`, `-funsigned-char`, `-O2`) can change Q only through the
   macros the compiler predefines for it (`__CHAR_UNSIGNED__`,
   `__OPTIMIZE__`, the size macros). With Frama-C's libc (the default),
   Frama-C passes `-nostdinc -undef` and its own machdep macros
   (`file.ml:545-575`, §1.4), so those macros are not defined and the
   flags have no effect on Q. `build-dialect.md` maps the flags to
   Frama-C options instead. With `-no-frama-c-stdlib` (a kernel-style
   target), Frama-C adds none of the three. The host compiler's
   predefined macros would then be defined, at the host's defaults, not
   the build's. So a row with `-no-frama-c-stdlib` must hold `-undef` in
   its `-cpp-extra-args`, or it is refused, and each predefined macro the
   build relies on is given by a `-D`, which the prober derives from the
   recorded build. The gate prints, for such a row, `INFO pp-args:
   -no-frama-c-stdlib <unit> (<n> -D, nostdinc yes|no)`. A form that a
   spec needs is added to the table in the same change, with its reason.
3. **The directories.** Every directory of `-I`, `-iquote`, `-isystem`,
   `-idirafter` that resolves outside `source_dir` and `<overlay_dir>` is
   printed once by the gate, `INFO pp-args: include path <dir> (<n>
   units)`. A person then sees the build tree and nothing else. Such a
   directory can shadow a header, and the gate cannot tell a build tree
   from another directory.

**Force-included files.** A file given by `-include` or `-imacros` is read
before the unit, so any ACSL in it (an axiom, a lemma, an `import`, a
contract) enters Q. Its path is checked with `${SRC}` replaced by
`source_dir`, not by the view, and then resolved (`realpath`: `..` and
every symbolic link followed). `run`, the gate and C-V18 resolve the same
way, so the three agree even after the view is deleted. The view copies
links as links, so a relative link resolves to the same relative path in
both trees. An absolute link of the tree that points into `source_dir`
resolves into `source_dir` too. It is accepted under the first case below
if the file it reaches is listed by the baseline and no patch names it (a
link to a patched file already stops the run, *The patched view*). The
**resolved** file must be one of:

- a file of `source_dir` listed by the baseline: tracked at the anchor
  (kind `git`, `git ls-tree`) or a line of the manifest (kind `sha256`).
  The view's copy is then the pristine content, or the pristine content
  with its patches, which the gate checks. A file the baseline does not
  list (a build product written into `source_dir`) is not accepted by
  this case;
- a file under the resolved `<overlay_dir>`. C-V10 and C-V11 already read
  it, since they read every `.c` and `.h` file of the overlay
  (`overlay-ledgers.md`, *Callees*, *What is read*);
- a file listed with its sha256 in `cc-run-options.txt` (a shipped opt-in,
  by its path relative to the project root, resolved), or in the
  campaign's `<overlay_dir>/pp-pins.tsv` (`path`, `sha256`, `why`: a
  generated header of the build tree, such as a configuration header).
  Such a file gets a `cc-load:` line, and C-V18 compares it (*The loaded
  libraries*). The path of a row of `pp-pins.tsv` is an absolute path of
  the build tree, so it is host-specific. On another host the row matches
  only if the path resolves there to a file with the same sha256. If it
  does not, `run` refuses it and the row is re-pinned. C-V18 compares the
  records with the table and reads no file of the build tree. The gate
  prints each row, `INFO pp-args: pinned force-include <path> sha256
  <hex>`, for a person to see.

Any other file is refused by `run`, fails the gate, and fails C-V18. So a
path that leaves the tree through `..` (`${SRC}/../x.h`) is refused, and so
is a link under the tree or the overlay that points outside them.

The shipped opt-in of `frama-c-patches/lsl-mul-pow2-regression/` is a
library and a header (`shift_optin.h`, which holds the `import` and the
lemma). Both are listed in `cc-run-options.txt` with their sha256, so an
edited copy of either cannot bank.

**The patched view.** `cc-insert.sh` makes a fresh directory under its work
root (option `--work`, default a new directory under `$TMPDIR`; never under
`source_dir` or `<overlay_dir>`) and fills it with a hard-link copy of
every regular file of `source_dir`, build products included (`cp -al`; a
full copy when the work root is on another file system). Entries named
`.git`, at any depth, are left out: the repository's store and index are
not read by a preprocessor. A symbolic link is copied as a link. A link
that resolves, through any number of links, to a file that a patch names
stops the run: the view would read the pristine file there, not the
patched one. Any other link reads the same text in the view as in the
tree. Each file that a
patch names is then replaced by a real copy before any patch is applied,
so the pristine inode is never written. Every patch of `patches/` is then
applied, in the byte order of its path, the order the gate checks them in,
with the same strip rule as the gate (`cc-baseline-verify.sh:243-244`). The
cost is one directory entry per file of the tree and one copy per patched
file; for a tree of the size of a kernel, seconds. In `${SRC}` of the
parsing options, the view's root is substituted.

**Q.** `cc-insert.sh` runs `frama-c <parsing options> -keep-temp-files
<view>/<unit>`, with no plugin option, with `TMPDIR` set to a fresh empty
directory, and with the `frama-c` that `verify.sh` uses (`$FRAMA_C`, else
the first on `PATH`). Q is the single `*.pp` file of that directory; when
there is none, the single `<basename>*.i` file. Any other count stops the
run, and so does a failed preprocessor (Frama-C then writes no `.pp`) or
the message `Can't preprocess annotation` (the second pass then keeps
annotations unexpanded, `logic_preprocess.mll:90-96, 160-167`). A failure
**after** the `.pp` is written (typing, which runs on the unit without its
insertions) does not stop it: the `.pp` is complete before the parser
reads it (`logic_preprocess.mll:523-530`), and the run on R is the one that
must type. So a source patch may use a ghost variable that an insertion
declares.

**R.** The applier reads the insertion file, checks I1 to I4, I6 and I7
(§3.3), and writes R as `<work>/r/<unit path, suffix replaced by .i>`.

**The check.** A second routine of the same script, written separately from
the applier, checks I5 from Q, R and the insertion file only (§3.3). It is
also an entry point: `cc-insert.sh check PREFIX <unit> <R>` rebuilds Q and
checks a given R against it.

**The run.** `cc-insert.sh run PREFIX <unit> --log <log> -- <analysis
options>` builds the view, Q and R (the view and Q when the unit has no
insertion file: Q then for its line markers only), checks R, then writes
to `<log>`, in this order:

1. one line `cc-unit: unit=<unit> root=<project root> view=<view root> src-sha256=<hex> frama-c=<path>:<hex> gcc=<path>:<hex> fc-patches=<hex>`,
   where `root` is the absolute project root of the run (§3.2, *The
   working directory and the guard*)
   (`frama-c` and `gcc`: *The cache and the environment*; `fc-patches`
   the stamp of the installed Frama-C, the first word of
   `$(frama-c -print-share-path)/awp-patches.sha256`, `-` when there is
   none, which C-V15 and the gate compare with the project's patch-set
   digest, `compiler-level-trust.md` §3.3),
   where `src-sha256` is the sha256 of the canonical form (§2) of the
   source the call reads: R, or `<view>/<unit>`. For R it equals
   `r-canon`. Two calls of one function (an ISO run and a wrap run,
   `build-dialect.md`) read the same text when their `src-sha256` are
   equal;
2. for a unit with an insertion file, one line
   `i-overlay: unit=<unit> ins-sha256=<hex> insertions=<n> q-canon=<hex> r-canon=<hex> ins-c=<hex> reads=<hex> r=<path of R>`,
   where `ins-sha256` is the sha256 of the insertion file, `q-canon` and
   `r-canon` those of the canonical forms of Q and R, `ins-c` that of the
   canonical form of the text run writes to `<log>.ins.c`, `reads` that of
   the JSON array of the `cc-read:` line;
3. the `cc-load:` lines, then one line `cc-read: <JSON array>`: the files
   Q's line markers name and the row's `-include` and `-imacros` files,
   each resolved while the view exists (every link followed, a file of the
   view named as the file of source_dir at its path, the files Frama-C
   writes for the call under the work root left out), sorted
   (`compiler-level-trust.md` §3.3);
4. one line `frama-c-run: <JSON array>`: the argument vector it then
   executes, program name first, as one JSON array of strings on one
   line. This is the one record of a Frama-C call in a recipe log, for
   C-V14, C-V15 (`compiler-level-trust.md`), C-V16 (`build-dialect.md`) and
   C-V18; this specification adds its definition to
   `model-acsl-monitoring/references/overlay-ledgers.md`, which is its
   normative home. Its last element is the **source**: R, or
   `<view>/<unit>` for a unit without an insertion file.

It then runs exactly that vector, `frama-c <parsing options> <analysis
options> -print -ocode=<log>.print.c <source>`, and appends Frama-C's
output to `<log>`. When Frama-C exits 0 it then appends one line
`cc-out: print-sha256=<hex> wp-json-sha256=<hex>`, the sha256 of
`<log>.print.c` and of the WP report `<L>.wp.json` (`-` if it was not
written; the report is `-` for a call without `-wp`): the `cc-out:` line
after a record binds the print and the report to it. C-V13, C-V14 and
C-V15 read a print, or skip it as a file of the overlay, only when its
bytes have that digest (`compiler-level-trust.md` §3.3, *The outputs of a
run, verified*); C-V13 part 6 and the gate read a report only when it is
the last record's, so bound (`wp-allocation-freshness.md` §3.4). Before
anything else, run removes the print, `<log>.ins.c` and `<L>.wp.json` left
by an earlier run, the report also when the call does not run WP. The print is `<log>.print.c` beside the recipe log, the
one name every spec uses (`gate-phi-object-bindings.md`, its `evidence`
column). It comes from the banked run itself, not from a second run. For
R, the parsing options are passed again: `-machdep` and `-enums` matter to
a `.i`, and the others are inert.

**The analysis options are closed.** Frama-C takes every argument that is
not an option as a source file, whatever its suffix, and preprocesses as C
any file whose suffix is not `.i` and is not claimed by a plugin
(`file.ml:105-125`). A `stubs.txt` among the options would be a second
unit, with any contract in it, outside what C-V10 reads. So:

- every analysis option is one element, in the form `-opt` or
  `-opt=value`; `run` refuses an element that does not start with `-`;
- `run` accepts an element only if its name (the text before the first
  `=`) is, **exactly**, a name of the allow-list below, and its value is
  one the list allows for that name. There are no prefixes: a name not in
  the list is refused, whatever it starts with;
- the allow-list is a shipped file, `templates/c/tools/bin/cc-run-options.txt`,
  one line per name with its allowed values and its reason. It is read by
  `cc-insert.sh` and by C-V18, so that the two cannot disagree.

The reason for the list is that a banked run proves what the overlay says,
and nothing less: an option is allowed if it selects work, sets a resource,
adds goals or makes a message stricter. An option that adds a hypothesis,
removes a class of goals, or changes what a prover or a cached verdict is,
is refused. The list, for Frama-C 34.0 (names checked in
`plugins/wp/src/wp_parameters.ml`, `plugins/rte/src/options.ml`,
`kernel.ml:1635-1753`, `lib/utils/log.ml:779-787`):

| Name | Allowed values | Reason |
|---|---|---|
| `-wp` | none | runs WP |
| `-wp-rte` | none | adds the run-time-error goals; **required** in every record that holds `-wp` (C-V18) |
| `-wp-fct` | a comma list of function names | selects functions (see below) |
| `-wp-prop` | a comma list of property names and categories | selects properties (see below) |
| `-wp-model` | `Typed` or `bytes`, compared without case | the models of `frama-c-launch/SKILL.md` (`Typed` by default, `bytes` as a separate pass). Never `+cast`, `+raw`, `+nat`, `+ref` or any other selector: they change the memory or integer model under the proof |
| `-wp-prover` | a comma list of names, each printed by `bin/framac-provers.sh` (the one source of the project's provers; `run` calls it with `AUTOWP_PROVERS` removed), except `coq`, `rocq`, `script` and `tip`, which are refused in a banked run (*Interactive proofs*, below) | which automatic prover runs. What a prover is belongs to the tool's identity |
| `-wp-timeout`, `-wp-steps`, `-wp-par`, `-wp-max-split`, `-wp-memlimit`, `-wp-smoke-timeout`, `-wp-time-extra`, `-wp-time-margin` | a positive integer | resources; a goal that runs out is not proved |
| `-wp-fct-timeout` | a comma list of `<function>:<positive integer>` | a resource per function |
| `-wp-split`, `-wp-smoke-tests`, `-wp-smoke-dead-assumes`, `-wp-smoke-dead-code`, `-wp-smoke-dead-call`, `-wp-smoke-dead-local-init`, `-wp-smoke-dead-loop`, `-wp-dynamic` | none | more goals, or a goal for a `calls` clause |
| `-wp-skip-fct`, `-wp-bhv` | a comma list of names | selection, as `-wp-fct` (see below) |
| `-wp-auto` | a strategy name | WP's own tactics. WP is part of the tool; each leaf goal a tactic leaves is proved by a listed prover |
| `-wp-session` | exactly `<root>/<overlay_dir>/sessions`, absolute (`run` writes it so) | where WP writes its session. Nothing in it is read back by a banked run: the cache is off (`-wp-cache=none`) and no script prover is allowed |
| `-wp-init-const`, `-wp-no-init-const` | none | the positive form is the default (`wp_parameters.ml:283-287`): WP uses the initializers of `const` globals, a fact C gives (a `const` object is never written). The negation removes that fact, which can only make a goal harder |
| `-lib-entry` | none | the initial values of the globals are not assumed (`kernel.ml:1587`), which can only make a goal harder. `-main`, which makes them a hypothesis of the entry point, is refused |
| `-wp-library`, `-wp-driver` | a path that `cc-run-options.txt` lists, with its sha256 | loads a shipped opt-in from `frama-c-patches/` (`lsl-mul-pow2-regression/`); see below |
| `-rte`, `-rte-div`, `-rte-shift`, `-rte-mem`, `-rte-float-to-int`, `-rte-pointer-call`, `-rte-trivial-annotations`, `-rte-warn` | none | positive forms only: they add or keep goals |
| `-rte-initialized` | a comma list of function names | adds goals |
| `-warn-signed-overflow`, `-warn-unsigned-overflow`, `-warn-left-shift-negative`, `-warn-right-shift-negative`, `-warn-signed-downcast`, `-warn-unsigned-downcast`, `-warn-pointer-downcast`, `-warn-invalid-bool`, `-warn-invalid-pointer`, `-warn-unaligned-pointer` | none | positive forms only: they add or keep guards |
| `-warn-special-float` | `non-finite` | the strictest value |
| `-no-warn-signed-overflow` | none | the one negative form allowed, because `build-dialect.md` (C-V16) polices it: only in a licensed wrap log |
| `-kernel-warn-key`, `-wp-warn-key` | a comma list of `<category>=<status>`, each status `error`, `err`, `error-once`, `err-once` or `abort` | only to make a category stricter. `annot-error=active` and every other weaker status are refused. A `-once` status is refused for a category that covers `typing:implicit-function-declaration` or `annot:missing-spec` (categories read as Frama-C reads them: split at `:`, empty parts and a last `*` dropped), whose every warning C-V15 reads (`compiler-level-trust.md` §3.3) |
| `-kernel-msg-key`, `-wp-msg-key`, `-verbose`, `-kernel-verbose`, `-wp-verbose` | any | output only |
| `-asm-contracts`, `-no-asm-contracts` | none | `compiler-level-trust.md` (C-V14) decides which a banked run holds |

Everything else is refused. In particular:
- every parsing option, in its own row of `pp-args.tsv` and nowhere else
  (`-cpp-*` including `-cpp-extra-args-per-file`, `-json-compilation-database`,
  `-machdep`, `-enums`, `-std`, `-c11`, `-frama-c-stdlib`, `-pp-annot`,
  `-read-annot` and their negations);
- what loads code or a saved state (`-load`, `-load-*`, `-add-path`,
  `-autoload-plugins`), `-then` and its variants, `-save`, and `-print`,
  `-ocode`, `-wp-report-json`, `-wp-cache` (`run` sets them);
- what weakens the proof: `-wp-unalias-vars`, `-wp-ref-vars`,
  `-wp-context-vars`, `-wp-alias-vars`, `-wp-alias-init`,
  `-wp-extern-arrays`, `-wp-no-volatile`, `-wp-weak-int-model`,
  `-wp-no-warn-memory-model`, `-wp-no-check-memory-model`, `-wp-no-rte`,
  every `-rte-no-*`, `-rte-select`, every `-no-warn-*` but
  `-no-warn-signed-overflow` (so `-no-warn-left-shift-negative`, which
  `build-dialect.md` also refuses);
- what changes a prover, a cache or a working directory: `-wp-why3-config`,
  `-wp-why3-extra-config`, `-wp-why3-opt`, `-wp-why3-detect`,
  `-wp-cache-dir`, `-wp-out`, `-wp-log`, `-wp-gen`, `-wp-script`,
  `-wp-interactive`, `-wp-interactive-timeout`;
- `-wp-check-memory-model`, left out on purpose: it adds the memory-model
  hypotheses to the contract of the function proved, and checks them only
  at calls that are themselves verified (`wp_parameters.ml:1068-1075`,
  "experimental").

A new option that a spec needs is added to the list in the same change,
with its values and its reason. **This specification owns the run-time
error options** (`-wp-rte`, `-rte*`) and the warning options other than
the dialect's: `build-dialect.md` polices only `-no-warn-signed-overflow`
and the RTE options of a wrap record. Its refusals (`-wp-no-rte` and
`-rte-no-div` in a wrap record, `-no-warn-left-shift-negative` always) are
all refusals of this list too.

**Selection.** `-wp-fct` and `-wp-prop` shrink the set of goals of a call.
That is their purpose (one function per call in wrap mode), and a goal
that was not generated is not in the report. What a verdict row may claim
from a report is the business of the rules that read the report, not of
this list.

**The cache and the environment.** WP reads cached verdicts by default
(`-wp-cache` defaults to `update`), from the session directory or from
`FRAMAC_WP_CACHEDIR`, and the mode can be set by `FRAMAC_WP_CACHE`
(`wp_parameters.ml:655-687`, `Cache.ml:51-62`). A cache seeded by hand
replays its verdicts. So `run` passes `-wp-cache=none` itself.

The environment does more than the cache. Frama-C reads `FRAMAC_*`
variables (`FRAMAC_DEVONLY_OPTIONS_PRE`/`_POST` add options,
`FRAMAC_MACHDEP`, `FRAMAC_PLUGIN`, `FRAMAC_WP_OUT`) and `CPP`, which
replaces the preprocessing command (`system_config.ml.in:71-75`). Why3
reads `WHY3CONFIG`, `WHY3LIB` and `WHY3DATA`. GCC reads `CPATH`,
`C_INCLUDE_PATH`, `CPLUS_INCLUDE_PATH`, `OBJC_INCLUDE_PATH`,
`GCC_EXEC_PREFIX`, `COMPILER_PATH`, `LIBRARY_PATH`,
`DEPENDENCIES_OUTPUT`, `SUNPRO_DEPENDENCIES` and `GCC_COMPARE_DEBUG`.
Each of these shadows a header, replaces a program or adds an option,
with no word in any record. A deny list of variables would be open, as
the options were.

So `run` starts Frama-C, and with it the preprocessor and the provers,
under `env -i` with a fixed set. The set is the one of the self-check
probe of `heavy-cap-and-ceiling-gate.md` (§2.2), with no difference:

- `PATH=<dir of frama-c>:/usr/local/bin:/usr/bin:/bin`, where `frama-c`
  is the one `verify.sh` uses (`$FRAMA_C`, else the first on the caller's
  `PATH`), resolved once before the call. `env -i` drops the variables of
  an opam switch, so a Frama-C installed in one is named by `$FRAMA_C`
  pointing to a wrapper that sets the switch's environment and then runs
  it, as the `frama_c` key of `heavy-cap-and-ceiling-gate.md` allows;
- `HOME=<home>`, the home directory of the user in the password database
  (`getent passwd`), not the caller's `HOME`; `USER` and `LOGNAME` from
  `id -un`;
- `LANG=C`, `LC_ALL=C`, `TMPDIR` (which `run` sets), and `HEAVY_SLOT` and
  `HEAVY_DEPTH` when `run` was started under `bin/heavy`.

The list is part of `cc-run-options.txt`. An installation that needs
another variable to start is a defect of the toolchain, and SDK test 15
checks that Frama-C starts under this set.

Two inputs remain that the set does not close.

- The fixed `PATH` still decides which `gcc` the built-in command runs
  (the first in the directory of `frama-c` or the system directories).
  `run` writes the
  resolved path of `frama-c` and of `gcc` and the sha256 of each on its
  `cc-unit:` line (`frama-c=<path>:<hex> gcc=<path>:<hex>`), and the gate
  prints them in an `INFO` line.
- `HOME` gives Why3 the `~/.why3.conf` of the user in the password
  database, which says which binary a
  prover name runs. Nothing in this specification binds that file to the
  tool's identity: `bin/framac-identity.sh` checks Frama-C and its
  patches, and `bin/framac-provers.sh` gives prover names, not binaries.

Both are limits, the same as for every run today.

The cost of `-wp-cache=none` is that a banked run never reuses a prover
result: every goal is proved again. A cache stays available to working
runs, which do not go through `run`.

**The loaded libraries.** `cc-run-options.txt` lists each path that
`-wp-library` or `-wp-driver` may name, relative to the project root, with
the sha256 of its content (for a directory, the sha256 of its
`sha256sum` listing, sorted under `LC_ALL=C`). `run` refuses a path that is
not listed, or whose content has another digest. Before the
`frama-c-run:` line, it writes one line `cc-load: <path> sha256=<hex>` per
such path. The tool's identity (`bin/framac-identity.sh`) covers only the
patches applied to the sources (`framac-identity.sh:11-12, 37-39`), so
this digest is what binds a loaded library, or a force-included header
listed there, to the shipped one.

**Interactive proofs.** A banked run uses automatic provers only:
`-wp-prover` refuses `coq`, `rocq`, `script` and `tip` (decided, §7).
A Coq script is the proof itself, not a hint that a prover checks. WP
34.0 has no Coq driver of its own: Coq is an interactive Why3 prover,
and its verdict is the exit code of `coqtop` (Why3's Coq driver says
`valid 0`). Nothing looks for `Admitted.`, `Abort` or an added
`Hypothesis`, and the merge of an old script keeps agent text around and
inside the proof. So a script that ends in `Admitted.` is reported proved
by Coq. SDK test 22 pins this. A sound check exists, but appending
`Print Assumptions` to WP's file is not one: the script controls the
environment the appended command runs in, and the allowed axioms differ
for each goal, because they include the goal's own task. The sound form
elaborates the goal in a file that holds no agent byte, loads the proof by
`Require` with no `Import`, makes the kernel compare the two types, and
lets `coqchk` decide, as `wp-cbits-mask-partition.md` §2.3 does for its
lemmas. It needs a new sub-command, a new record, and a change to every
rule that reads the WP report. It is left to a specification of its own.
`script` and `tip` are refused with Coq in version 1. Whether a WP script
can run a prover that is not in `-wp-prover` has not been traced to the
end. A goal that only Coq proves is not banked by this mechanism: the row
stays `OPEN`, or is `TOOL-LIMIT` by the existing rules.

**The working directory and the guard.** Frama-C's built-in command is
`gcc -C -E -I.`, and Frama-C adds its own directories and the row's after
it (`file.ml:407-408`; `run.t:22`), so `.` is searched first, before
Frama-C's libc and before every directory of the row. A `stdlib.h` or
`linux/<x>.h` in the working directory would replace the real header with
no word of any record. So every Frama-C call that `cc-insert.sh` makes
(the parse run that yields Q, the banked run of `run`, `build`, and the
gate's rebuild) starts in a fresh, empty working directory. `cc-insert.sh`
creates that directory under the work root and removes it after the call,
so `-I.` names nothing. For that, every path on the command line is
absolute:

- `cc-insert.sh` makes the paths it passes absolute itself: the source,
  `--log`, `-ocode`, `-wp-report-json`, `-wp-session`, and the `-wp-library`
  and `-wp-driver` paths of `cc-run-options.txt`;
- in a row of `pp-args.tsv`, each directory of `-I`, `-iquote`, `-isystem`,
  `-idirafter`, each file of `-include`, `-imacros`, and the `-machdep`
  path is absolute, or starts with `${SRC}` (the source tree) or `${ROOT}`
  (the project root, for a file of the overlay such as a machdep of
  `build-dialect.md` or a frame header). `cc-insert.sh` substitutes both
  with absolute paths, and the checks of §3.2 see the substituted paths.
  A relative path (`-Iinc`, `-I.`, `-include x.h`) is refused by `run`, by
  the gate and by C-V18. A `-machdep` value without `/` is a stock machdep
  name (`-machdep=gcc_x86_64`) and is accepted as such; a value with `/` is
  a file under this rule.
- the substituted paths are pasted into the command that the shell runs
  (rule 1 of *The value of `-cpp-extra-args`*). So `cc-insert.sh` refuses
  to start, with a message that names the path, when the project root,
  the work root, the view's root or `source_dir`, resolved, holds a
  character outside the unquoted set of rule 1. It does not quote them:
  a refusal is simpler than a second quoting rule, and a checkout path
  with a space is rare and can be moved.

The project root is the directory `verify.sh` runs in. `cc-insert.sh` is
started there, and it resolves `PREFIX` and the overlay from there before
it changes directory. It does not call
`bin/heavy` itself. `verify.sh` starts it under the machine-wide guard, as
it starts any heavy job: `bin/heavy bin/cc-insert.sh run PREFIX <unit>
--log <log> -- <analysis options>`, with no profile option. The only
profile of `heavy-cap-and-ceiling-gate.md` is the Coq one, and a Coq job
does not bank (*Interactive proofs*). The options after `--`
are those of the record.

**What is not a banked run.** Only `cc-insert.sh run` writes a record, and
only a record banks. These runs are bound by no list:

- the SDK tests of the Frama-C patches and of the specifications
  (`wp-cbits-mask-partition.md` §2.2 and §6.8, `wp-allocation-freshness.md`
  test 15);
- the self-check probe of `heavy-cap-and-ceiling-gate.md` §2.2 (a fixed
  argument vector with `-wp-why3-config` and `-wp-session`). It proves
  nothing about the evaluated code;
- the probes of `step3-decisions.md` §3.5;
- working runs: exploration, the smoke proof of the onboarding
  (`bin/framac-smoke.sh`, which offers `--model +cast`;
  `frama-c-launch/SKILL.md:392`, which shows `-wp-model +cast` for a cast
  case), Coq attempts, and every run whose result is not banked. Those stay
  as they are.

A probe that needs R uses `cc-insert.sh build PREFIX <unit> --insertions
<file> --out <dir>`. It builds the view, Q and R from the given insertion
file, runs the applier and the checker, and writes no record. `<file>` and
`<dir>` must be under `<overlay_dir>/probes/`, or the command is refused.

`verify.sh` runs every banked unit, with or without an insertion file,
through `cc-insert.sh run`. It chooses the analysis options (`-wp-fct`,
`-wp-prop`, the dialect options of `build-dialect.md`); it never chooses
the source, the parsing options or the log lines. A run of several
functions in separate invocations (`build-dialect.md` §3.6, wrap mode per
function) is several calls, one record each.

**The WP report.** When the analysis options hold `-wp`, `run` adds
`-wp-report-json=<L>.wp.json`, where `<L>` is the log's path with its last
extension removed: the shared rule of `overlay-ledgers.md` (introduced by
`wp-allocation-freshness.md`) names the report of a recipe log so, a
missing report fails the rule that needs it, and nothing under `probes/`
counts. A log may hold several `frama-c-run:` records (several calls),
each with its `cc-unit:` line. But one log has one report, so at most one
of its calls runs WP: `run` with `-wp` refuses a log that already holds a
record with `-wp`. The WP calls of a wrap-mode proof therefore write their
own logs. C-V18 does not read the report.

**The logs of a row.** The recipe logs of a catalogue row are its evidence
log `<L>.log` and, beside it, the wrap log `<L>.wrap.<f>.log` of each
function `<f>` of the row banked in wrap mode (`<L>` is the evidence path
without its last extension). `build-dialect.md` owns the wrap-log name.
The definition goes into `overlay-ledgers.md` beside the record and the
report, and C-V18 and the gate read every one of these logs. Each is
written by `cc-insert.sh run`.

Q is never committed, and the view and R are deleted after the run unless
`--keep` is given. The canonical digests are portable across machines that
have the same Frama-C, the same build tree and the same overlay. A path of
the build tree inside a string (`__FILE__` of a generated header) still
differs between machines; the gate then fails (§3.4) and the unit is run
again.

### 3.3 The rules of an insertion

The applier checks I1 to I4, I6 and I7 when it builds R; the checker
checks I5. The gate runs both (§3.4). Any failure stops the run of the
unit.

| Rule | Statement |
|---|---|
| I1 | The annotation is one ACSL block comment: it starts with `/*@`, ends with `*/`, and holds no other `*/` |
| I2 | The anchor is one non-empty line. Its first token does not start with `/` |
| I3 | Occurrences are counted in the code of Q, as preprocessing tokens: Q is cut into tokens (identifiers, pp-numbers, string and character literals with their prefixes, punctuators by longest match), comments are not code, and a line whose first non-blank character is `#` (a line marker, a `#pragma`) is not code. An occurrence is a run of consecutive code tokens equal to the anchor's tokens. The insertion point is therefore always between two tokens of Q |
| I4 | Inside the body of `function` in Q, found by the one rule C-V11 uses for a definition (the name at brace depth 0, one parenthesis group, then possibly `__attribute__((…))`, then `{`, to the matching `}`; `overlay-ledgers.md`, *Callees*, C-V11 item 2), the number of occurrences is `N`. A function with no or several such definitions in Q fails |
| I5 | R is Q with, before (or, with `at=after`, after) each occurrence chosen by a block, exactly the inserted text of §3.1, and nothing else, **byte for byte** |
| I6 | No two insertions share an offset. Taken in the order of their offsets in Q, the insertions come from the blocks in the order of the file: a block's insertions all come before the next block's |
| I7 | `macro` is the name of a macro defined in a file of `source_dir`, of the overlay, or of the include path of the parsing options |

**How the checker checks I5.** It does not search for anchors. It walks Q
and R from the start together. Where they differ, R must continue with the
next expected inserted text (the next block's annotation, then one space,
or a newline and the line marker it computes itself from Q at that
offset); that text is skipped in R, and Q at that offset must start with
the block's anchor tokens (with `at=after`: Q before that offset must end
with them). Any other difference fails and names the byte offset in Q and
in R. At the end of both, the number of insertions skipped must equal the
number the applier recorded. Rule I2 and the `/` rule of `at=after` are
what make the walk exact: an inserted text starts with `/`, and Q at an
insertion point never does.

I5 is stronger than the rule for patches, which compares after removing
ACSL and normalising white space: here nothing is normalised.

**An insertion is for what a patch cannot reach.** The linter warns
(`source-reachable`) when the anchor's tokens occur in the body of
`function` in the unit's source text: the statement is then written in the
source and a patch can carry the annotation. It is a WARN because the test
is textual.

**An annotation inside a `#define` is refused.** With Frama-C's default
preprocessing it is dropped (§1.1), so a patch that adds one makes the
overlay say something Frama-C never reads. The hunk alone cannot show it:
the `#define` may lie above the hunk's context. So
`bin/cc-baseline-verify.sh` tests it on the patched text of the scratch
copy it already builds for each patch, after `patch` and before the
comparison. An annotation (`/*@ … */` or `//@`) of the patched file that
the pristine file does not have, and that lies on a logical line (after
joining backslash continuations) starting with `#`, fails the check. The
pristine tree is never written, as today. This is a new FAIL for an
existing overlay. The annotation it refuses was inert, so no proof changes,
and the fix is to remove it.

**The `-CC` route, weighed and not taken.** With `-CC`, GCC passes the
comments of a macro definition into each expansion, so a patch could write
the annotation inside the `#define` (checked by the triage on GCC 15.2.0).
It is rejected:

- the macro's parameters are not substituted inside the comment, so the
  annotation can name only what the expansion names, as an insertion does,
  and it cannot mention `n` as `h->n_lo`;
- one text goes into every expansion of the macro, in every unit, so the
  two loops of §1.1, which need different bounds, cannot both be served;
- `-CC` changes the preprocessing of every unit and of Frama-C's libc: every
  comment of every macro reaches the code, and a `/*@` comment in a header
  of the code base becomes an annotation where nobody wrote one;
- the gate could no longer say, per call site, what was added.

### 3.4 The gate

`bin/cc-baseline-verify.sh [--no-rebuild] PREFIX`. The usage check
(`cc-baseline-verify.sh:44-48`) gains the case `--no-rebuild) [ $# -eq 2 ]
|| usage`. The gate builds nothing that Frama-C reads; `cc-insert.sh`
does. The gate checks that what `cc-insert.sh` builds today is what the
banked runs recorded.

Check 2 no longer stops when `patches/` is absent: it then checks
`insertions/` alone. The third part, for each insertion file:

- every regular file under `insertions/`, at any depth and whatever its
  name, is an insertion file, as every file under `patches/` is a patch;
  a file that does not parse as one (a README) fails;
- a symbolic link under `insertions/` fails, as under `patches/`;
- the unit it names (its path under `insertions/`, `.ins` removed) is a
  regular file of `source_dir`; a path that is absolute or holds `..` is
  refused before anything is written;
- I1, I2, I6 (the order of blocks only) and I7 hold; these need no
  compiler;
- when the preprocessing context is available (the unit has a row of
  `pp-args.tsv`, every directory its options name exists, and `frama-c`
  resolves): `cc-insert.sh` rebuilds the view, Q and R in a work directory
  of the gate's own, the applier's rules and the checker's I5 hold, and,
  for each catalogue row `PROVEN` or `CONFORMS` of that unit, every
  `i-overlay:` line of every recipe log of the row (the evidence log and
  its wrap logs, §3.2) has `q-canon`, `r-canon` and `insertions` equal to
  the rebuilt ones, and `ins-c` and `reads` when the line has them (a
  record written before `ins-c` existed has none; its `<log>.ins.c` is
  then read as a file of the overlay). A difference fails and names the
  row: the proof read another text than the overlay and the build give
  today. Every `cc-unit:` line of a recipe log of a banked row has the
  `fc-patches` stamp equal to the project's patch-set digest (that of
  `bin/framac-identity.sh`), or the gate fails;
- when it is not available: the gate prints
  `overlay: <n> insertion files NOT REBUILT (no preprocessing context)` and
  exits 1, unless called with `--no-rebuild`, in which case it prints the
  same line, exits 0 if nothing else fails, and its pass line says
  `<i> insertions unchecked`. DONE of step 3 runs it without that option;
- for every catalogue row `PROVEN` or `CONFORMS`, with or without an
  insertion file, the WP report of each recipe log of the row has a
  `cached` count of zero for every goal. A cached result fails and names
  the row. This is a second check, beside the `-wp-cache=none` of the
  record (C-V18), that the run really used no cache.

The overlay part of the pass line, in the four cases:

| `patches/` | `insertions/` | Pass line, after `baseline: PASS …;` |
|---|---|---|
| absent | absent | `overlay: no patches` (unchanged) |
| present | absent | `overlay: <p> patches add ACSL only` (unchanged) |
| absent | present | `overlay: no patches; <i> insertions add ACSL only` |
| present | present | `overlay: <p> patches add ACSL only; <i> insertions add ACSL only` |

With `--no-rebuild`, `add ACSL only` after `<i> insertions` becomes
`unchecked`. `<i>` counts insertions (a `*` block counts each occurrence),
not files, and `1 insertion` is singular, as `1 patch` is.

**Rule C-V18, the run record** (`bin/cc-lint.sh --overlay`). For each
catalogue row `PROVEN` or `CONFORMS` whose `unit` is not `-`, every recipe
log of the row (§3.2, *The logs of a row*) is read. A wrap log that a
verdict row asks for and that is missing fails. In each log:

1. It holds at least one `frama-c-run:` line and, before each, a
   `cc-unit:` line whose `unit` is the row's.
2. Each `frama-c-run:` line holds one JSON array of strings. Every element
   but the first (the program) and the last (the source) starts with `-`.
   The elements after the program begin with the unit's row of
   `pp-args.tsv` as `run` passes it: each element of the row, with every
   occurrence of the text `${SRC}` replaced by the `view` of the
   `cc-unit:` line before the record and every occurrence of `${ROOT}` by
   its `root`, and nothing else changed. Every other
   element is accepted by the allow-list of `cc-run-options.txt`, by the
   rule `run` applies, or is one of the options `run` sets
   (`-wp-cache=none`, `-wp-report-json=<L>.wp.json`, `-print`,
   `-ocode=<log>.print.c`). Every path that `run` sets or checks is read
   as `<root>/<path relative to the project root>`, with the `root` of
   that same `cc-unit:` line and never with the linter's own directory:
   `-ocode`, `-wp-report-json`, the log itself, `-wp-session` (which must
   be `<root>/<overlay_dir>/sessions`), and the `-wp-library`,
   `-wp-driver` and `cc-load:` paths of the shipped opt-ins. So the
   records still check when the overlay and its logs are copied to
   another directory or host. A record that holds `-wp` holds `-wp-rte`. Each
   `-wp-library` or `-wp-driver` path, and each force-included file that
   is pinned (neither a file of the view listed by the baseline nor a file
   under `<overlay_dir>`), has its `cc-load:` line before the record, whose
   sha256 is the one `cc-run-options.txt` or `pp-pins.tsv` lists. The row
   holds no `-cpp-command`. The value of its `-cpp-extra-args` passes the
   character scan and the word forms of §3.2, each force-included path is
   resolved with `${SRC}` replaced by `source_dir` (not by the deleted
   view) and `${ROOT}` by the current project root, since that check is
   about the files as they are now, and a force-included
   file whose resolved path is in none of the three places fails.
3. For a unit with an insertion file: an `i-overlay:` line of the same
   unit lies between the `cc-unit:` and the `frama-c-run:` lines; its `r`
   is the source; the source ends in `.i`; and its `ins-sha256` is the
   sha256 of the insertion file now. An insertion file whose annotation
   text or anchor was edited after the proof, with the same count, fails
   here.
4. For a unit without an insertion file: the source is `<view>/<unit>`,
   with `<view>` the `cc-unit:` line's `view`, or `<source_dir>/<unit>`; it
   does not end in `.i`; and no `i-overlay:` line names the unit. A
   preprocessed file named `x.c`, or under any other path, fails.

Severity: FAIL for a unit with an insertion file. For a unit without one,
item 1 is a WARN (`no run record`), FAIL with `--callees`, and FAIL when
C-V10 and C-V11 become FAIL: a campaign whose `verify.sh` does not yet go
through `cc-insert.sh run` gets WARN lines and no new FAIL. Items 2 and 4
are FAIL whenever a record exists.

**The limit.** C-V18 reads a log. The lines are written by `cc-insert.sh`,
but a log edited by hand is not detected by a linter. The defence is that
the proof recipe of `toe.json` `oracles.wp` is `verify.sh` on the unit,
which re-runs through `cc-insert.sh run`, and that the gate rebuilds Q and R
from the overlay and compares the digests.

### 3.5 The other readers

Each reader of the overlay, and what it does with an insertion.

| Reader | With an insertion |
|---|---|
| C-V10 (`cc-lint.sh`) | The annotations of an insertion file belong to the text of `function`, as the annotations of a patch do; citations (`// tcb:`, `// model:`) are read in the insertion file, where they are written. The clause rules apply unchanged. Rule 4 (a macro named in an annotation) does not apply: an inserted annotation is not preprocessed. The linter instead warns when an identifier of the annotation is the name of a macro a file read defines: it will not be expanded |
| C-V11 (`cc-lint.sh`) | The annotations of the insertion file are added to the text of the row of `function`. The text of the function is still read from the source, as today, with the macro's replacement text added by rule 3 |
| C-V18 (`cc-lint.sh`) | §3.4 |
| `tcb-check.py`, `phi-canary.py` | Read insertion files as they read patched units: a `// tcb:` or `// model:` comment inside the block, on its own line, as today's multi-clause annotations do |
| Gate Φ | The fidelity auditor reads the function in `<log>.print.c`, the print of the run on R, where the annotation sits on the expanded code |
| C-V14 (`compiler-level-trust.md` §3.3) | Reads an inserted statement contract before an `asm` statement, its citation and the statement from `<log>.ins.c` (below), as `compiler-level-trust.md` and `step3-decisions.md` say. The annotation there is the block's, verbatim, `// tcb:` comment included, and the textual comparison with the `tcb.tsv` statement uses it. The block's anchor holds the **whole** `asm` statement: it starts with `asm`, `__asm` or `__asm__` and ends with the `;` that ends the statement at parenthesis depth 0, so that the statement C-V14 reads in `<log>.ins.c` after the contract is the whole one, template, operands and clobbers. The applier refuses an anchor that starts with one of these words and does not end so |
| C-V13 (`wp-allocation-freshness.md` §3.4) | An insertion block holds one annotation (I1) and two blocks never share an offset (I6), so the window is not inserted whole: the ghost and the `check` are written in the source overlay (or a patch), before the statement that holds the call, and one `admit` is inserted after the call, with `at=after`, its anchor the whole call statement; an inserted instance covers one caller pointer (the maintainer's choice). C-V13 reads the window in the print of the run, `<log>.print.c`, verified by its digest; the inserted `admit`'s citation is read in `<log>.ins.c`, which `cc-insert.sh run` writes beside the log: for each function that a block names, its text in R by the rule of I4, line markers removed, preceded by `// function <name>`, each inserted annotation verbatim, its `// tcb:` and `// model:` comments included. Its goals are read from the WP report `<L>.wp.json` of the log's last record, bound by `wp-json-sha256`, by the shared rule (`wp-allocation-freshness.md`, home `overlay-ledgers.md`) |
| Gate Φ's object bindings, M1 (`gate-phi-object-bindings.md` §3.4) | An insertion cannot hold M1's annotation: it is a function contract, outside the body (I4). It is written by a patch on the function, even when the object's declaration comes from a macro |
| Probes (`step3-decisions.md` §3.5) | May use insertion files under `probes/`, through `cc-insert.sh build` (§3.2, *What is not a banked run*), which writes no record; the gate does not read them |

### 3.6 Is a person's acceptance needed?

The campaign asked for one because the driver had no such gate. With §3.2
to §3.4, the mechanism is built by shipped code, checked by a second
routine, rebuilt by the gate and bound to the record of each run. It adds
no row to the trusted base: the argument that Q is the code of the build is
the one the driver already makes for every unit (the parsing options come
from the real build), and Q is the text Frama-C itself would parse.

Proposed: no decision per campaign. The maintainer's acceptance of this
specification replaces it. `step3-decisions.md` has no class `method` in
its first version (its open question Q7). If that class is added later, a
proposal `step-3 method preprocessed-overlay`, accepted once per campaign,
is the alternative, and C-V18 would then also require it; until then
C-V18 cannot. This is question Q1.


**One text, two places.** An inserted annotation is the same text in the
insertion file and in `<log>.ins.c`: I5 makes R equal to Q plus the
block's annotation verbatim, and `<log>.ins.c` is an excerpt of R. The
readers that check the overlay itself (C-V10, C-V11, `tcb-check.py`)
read the block, because the overlay is the object they check and needs no
run. The readers that need the code around the annotation read
`<log>.ins.c`, because the surrounding code exists only in R: C-V13 (the
statements around a call) and C-V14 (the `asm` statement after its
contract).


## 4. Files touched

| File | Change |
|---|---|
| `templates/c/tools/bin/cc-run-options.txt` (new) | the allow-list: exact names, values, reasons; the loadable paths and force-included headers with their sha256 (§3.2) |
| `<overlay_dir>/pp-pins.tsv` (new, per campaign) | the pinned generated force-included headers (§3.2) |
| `templates/c/tools/bin/cc-insert.sh` (new) | the view, Q, R, the applier (I1 to I4, I6, I7, the `asm` anchor), the checker (I5), `check`, `run`, the `cc-unit:`, `i-overlay:` and `frama-c-run:` lines, `-wp-report-json`, `<log>.print.c`, `<log>.ins.c` |
| `templates/c/tools/bin/cc-baseline-verify.sh` | the insertion check, the refusal of an annotation in a directive, `--no-rebuild` and its usage case, the pass lines of §3.4 |
| `templates/common/tools/bin/cc-lint.sh` | C-V10/C-V11 read insertion files; C-V18; the two WARN lines (`source-reachable`, an unexpanded macro name) |
| `templates/c/skills/frama-c-launch/SKILL.md`, `templates/onboarding-package.md`, `bin/framac-smoke.sh` (unchanged: a working run) | the prober writes `pp-args.tsv`; the Scaffolder's `verify.sh` skeleton runs every unit through `bin/cc-insert.sh run`; the package's "per-unit scoping" line drops `-wp-model +cast`, which the list refuses (and `SKILL.md:74` already forbids) |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | the `frama-c-run:` record (its normative home), the logs of a row, `<log>.print.c`; `pp-args.tsv`, the insertion file, I1 to I7, the run record, C-V18, *What `bin/cc-baseline-verify.sh` takes for an insertion* |
| `templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py`, `phi-canary.py` | read insertion files |
| `templates/c/skills/model-acsl-sl/SKILL.md`, `framac-sl/SKILL.md` | when to use an insertion; the faithfulness baseline has two forms |
| `templates/c/commands/cc.md` | `PREFIX-acsl/insertions/`, `pp-args.tsv` and `pp-pins.tsv` in the artifact table; the `--no-coq` row (`:56`) says that under the decision of Q10 a goal proved by Coq is not banked in version 1, and the row stays `OPEN` or `TOOL-LIMIT` |
| `templates/c/skills/frama-c-monitoring/SKILL.md` (`:61-62`, the Coq escalation), `templates/c/skills/time-loop/SKILL.md` (`:337`, `:489`), `templates/c/skills/framac-sl/SKILL.md` (`:73`) | the same sentence, for the catalogue rows of `--driver cc`: the escalation to Coq stays a working run, and its result is not banked in version 1 |
| `tests/test_templates.py` (T20) | §6 |

No Frama-C patch is needed if SDK test 15 confirms §1.4. If it does not, a
numbered patch that adds an option writing the parsed text to a given path
takes the place of `-keep-temp-files`.


## 5. Out of scope

- Changing the code under evaluation, or a copy of it, so that a patch can
  reach (rewriting the macro as a function). The pristine tree is the
  object of the evaluation.
- Inserted annotations that must be preprocessed (that use a macro of the
  code). An insertion names what the expansion names. The annotations of
  the patches, of the overlay headers and of the libc are expanded as
  today (§1.4).
- A function contract or a global annotation by insertion (§3.1), and so a
  function that a macro builds.
- A `.i` produced by anything but `cc-insert.sh` (a build system's saved
  `.i`, a hand-edited one). C-V18 refuses it.
- `-json-compilation-database` in the parsing options (§3.2).
- The other drivers. The check lives in a `cc` script; the insertion tool
  can be shared later.
- A build product reached by an ordinary `#include`: the view copies the
  files of `source_dir` that the baseline does not list (`cc-baseline-verify.sh:21-23`),
  and a header written there after the pin is read as the build would
  read it. Only a force-included file is confined (§3.2). This is the
  existing limit of the baseline for every unit, not a new one.
- Whether the words of a `pp-args.tsv` row are those of the build.
  The word table bounds the form of a word, not its origin: `-Dstatic=`
  or `-D'check(x)=0'` is a valid form and rewrites the code under
  evaluation. Nothing in this specification compares the `-D`, `-U`, `-I`
  and `-include` words of a row with the recorded compilation database.
  That comparison belongs to the onboarding: the prober writes the row
  from the recorded build, and `frama-c-launch`'s onboarding monitor
  (Gate B_launch, the parse oracle against the shipped build) checks it.
  `build-dialect.md`'s record of the database (`dialect-db.json`) is where
  a mechanical comparison would read the build's side, if one is added.
- Whether Q is what the compiler compiled. That is the build oracle's
  subject and is unchanged; Q differs from the compiler's input by
  Frama-C's own implicit arguments (§1.4), as it does for every unit today.


## 6. Tests and acceptance criteria

Level 1, hermetic: `frama-c` is a stand-in script first on `PATH`, which
writes into `$TMPDIR` a `<basename>XXXXXX.pp` made from the unit by text
substitution of one macro, with line markers, so no compiler is needed.
Where a real preprocessor is used, it is probed and the test is skipped
with its reason. Each can fail.

1. The example of §1.1, one fixture: two blocks `function=load`, each
   `anchor=1/1`, with anchors `for (unsigned __i = 0; __i < (h->n_lo)` and
   `for (unsigned __i = 0; __i < (h->n_hi)`: the gate passes and its line
   says `2 insertions add ACSL only`. A second fixture for `*`: a macro
   expanded twice with the same bound, one block `anchor=*/2`: `2
   insertions`.
2. I1: an annotation `/*@ assert x; */ y = 0; /*@ … */`: refused. An
   annotation that does not start with `/*@`: refused.
3. I3: an anchor that occurs once in code and once inside a string literal
   of the function, with `N=2`: refused; with `N=1`: accepted, inserted
   before the code occurrence only.
4. I3 tokens: an anchor `i < n` in a function that also holds `mini < n`
   and `i < nn`: neither is an occurrence. An anchor `++b` in `a+++b`: not
   an occurrence. The anchor's text on a `#pragma` line of the body: not
   counted. An anchor written `__i<(h->n_lo)` matches `__i < (h->n_lo)`.
5. I4: `N` wrong by one: refused. The same anchor in another function: not
   counted. A `function` that Q defines twice: refused. A definition with
   `__attribute__((…))` before `{`: found.
6. I5, aimed at the checker: `cc-insert.sh check` given an R made by a
   test double that also changes one byte of Q elsewhere: fails and names
   the offset. Given an R whose annotation is followed by two spaces:
   fails. Given an R with the insertions of two blocks swapped: fails. Given
   the R that `run` wrote: passes.
7. A file under `insertions/` that is not an insertion file (a README):
   the gate fails. A symbolic link under `insertions/`: fails.
8. The gate without a preprocessing context: exit 1 and the `NOT REBUILT`
   line; with `--no-rebuild`: exit 0 and `insertions unchecked`.
   `--no-rebuild` with no `PREFIX`, or with two: exit 2.
9. C-V18: a `PROVEN` row whose unit has an insertion file and whose log has
   no `i-overlay:` line: FAIL. An `ins-sha256` that differs from the file's
   (one character of an annotation changed, same count): FAIL. A unit with
   no insertion file whose record's `source` is a `.i`: FAIL; is
   `<dir>/x.c` holding a hand-made preprocessed text: FAIL; is
   `<view>/<unit>`: no line. A `frama-c-run:` array with a second `.c`
   element: FAIL. A `frama-c-run:` line that is not a JSON array of
   strings: FAIL. `run` with `-wp` on a log that already holds a record:
   refused; the report is at `<L>.wp.json`.
   A record with a `stubs.txt` element: refused by `run`, FAIL C-V18. A
   record with `-cpp-extra-args-per-file=…`, `-load-script=…` or
   `-wp-driver=<a path outside frama-c-patches/>`: refused by `run`, FAIL
   C-V18. `-wp-fct=f` and `-no-asm-contracts`: accepted. A record whose
   elements after the program do not begin with the unit's `pp-args.tsv`
   row: FAIL. A row with `${SRC}` in a `-cpp-extra-args`, and a record
   that holds it with the view substituted: no line; the same record with
   another `-cpp-extra-args`: FAIL. Refused by `run` and FAIL C-V18, each:
   `-wp-model=Typed+cast`, `-wp-unalias-vars=x`, `-rte-no-mem`,
   `-rte-select=f`, `-no-warn-left-shift-negative`, `-wp-no-rte`,
   `-kernel-warn-key=annot-error=active`, `-wp-warn-key=pedantic=inactive`,
   `-wp-cache=offline`, `-wp-why3-detect`, `-wp-timeoutx=1` (a name that
   only starts like an allowed one). Accepted: `-wp-model=bytes`,
   `-no-warn-signed-overflow`,
   `-kernel-warn-key=typing:implicit-function-declaration=error`,
   `-wp-timeout=10`. A record with `-wp` and without `-wp-rte`: FAIL. A
   `-wp-library` path whose content differs from its listed sha256:
   refused, and FAIL on a record whose `cc-load:` digest differs. With
   `FRAMAC_WP_CACHE=offline` and `FRAMAC_DEVONLY_OPTIONS_PRE=-wp-no-rte` in
   the environment, a stand-in `frama-c` that prints its environment and
   arguments sees neither, and sees `-wp-cache=none`; the same with
   `WHY3CONFIG` set. Accepted: `-lib-entry`, `-wp-no-init-const`,
   `-wp-memlimit=4000`, `-wp-session=<overlay_dir>/sessions`. Refused:
   `-main=f`, `-wp-session=/elsewhere`, `-wp-prover=coq`,
   `-wp-prover=alt-ergo,script`, `-wp-check-memory-model`, a prover name
   that `bin/framac-provers.sh` does not print. Force-included files: the
   opt-in with an edited `shift_optin.h`: refused by `run`, and FAIL on a
   record whose `cc-load:` digest differs; `-include /tmp/x.h`: refused, and
   the gate fails; `-include ${SRC}/include/config.h`: accepted;
   `-include <overlay_dir>/frame/x.h`: accepted. Each of these words of
   `-cpp-extra-args` is refused by `run`, by the gate and by C-V18:
   `@flags.rsp`, `-Wp,-include,x.h`, `-wrapper ./w.sh,--`, `-B/tmp/b`,
   `-fplugin=/tmp/p.so`, `-Xclang -include -Xclang /tmp/x.h`,
   `--sysroot=/tmp/r`, `-iprefix /tmp/`, `-I=/inc`, `-I-`, `-m64`,
   `-std=c11x`, `-Iinc`, `-I.`, `-include x.h` (relative). A row with
   `-no-frama-c-stdlib` and no `-undef`: refused; with `-undef`: accepted,
   with its `INFO pp-args: -no-frama-c-stdlib` line. The working directory:
   a `stdlib.h` in the project root that gives a false contract to a
   function the unit calls; the banked run's print shows Frama-C's own
   contract, and the goal that needed the false one is unproved; the stand-
   in `frama-c` sees an empty working directory that is gone after the
   call. Portability of the record: a row with
   `-machdep=${ROOT}/PREFIX-acsl/machdep/m.yaml` and the record of its
   run: no line; the same overlay and logs copied to another directory and
   linted there: no line; a record whose `-wp-session` is
   `<root>/elsewhere`: FAIL; `-machdep=gcc_x86_64`: accepted. A project
   root whose name holds a space: `cc-insert.sh` refuses to start and names
   the path. Accepted: `-DX=1 -UY -I${SRC}/include -isystem /usr/include
   -std=gnu11 -nostdinc`. Any `-cpp-command` in a row: refused. An `-I`
   outside both trees: one `INFO pp-args: include path` line. The raw value,
   refused by `run`, by the gate and by C-V18: `-DX $(cat ${SRC}/o)`, a
   backquote, `-DX $EXTRA`, `-DX ; true`, `-DX | sed s/a/b/`, `-DX="a"`,
   `-DX="'$(id)'"`, an unclosed `'`, an unclosed `"`, a non-ASCII letter.
   Accepted: `-DNAME='"a b"'` and `-D'F(x)=x'`. The environment: with
   `CPP`, `CPATH`, `GCC_EXEC_PREFIX`, `FRAMAC_DEVONLY_OPTIONS_PRE` and
   `WHY3CONFIG` set, a stand-in `frama-c` that prints its environment sees
   only the fixed set, and the `cc-unit:` line holds the resolved `frama-c`
   and `gcc` with their sha256. Resolution: an absolute link of the tree
   to an unpatched file listed by the baseline, force-included: accepted
   by `run`, and by C-V18 after the view is deleted; the same link to a
   patched file: the run stops. A `pp-pins.tsv` row whose path resolves to
   another sha256 on this host: refused. Paths: `-include ${SRC}/../x.h`: refused; a link
   under the overlay to a file outside: refused; `-include
   ${SRC}/gen/config.h` where the file is not listed by the baseline:
   refused, and accepted once it is a row of `pp-pins.tsv` with the right
   sha256, with its `INFO pp-args: pinned force-include` line; the same row
   with another sha256: refused. `cc-insert.sh build` with an insertion file outside
   `probes/`: refused; inside: R built, no record. A log with two records of which one ran WP: accepted; a
   second `-wp` call into it: refused by `run`. A block whose anchor starts
   with `__asm__` and stops before the statement's `;`: refused.
   A log with no record, for a unit without an insertion file: WARN, FAIL
   with `--callees`.
10. C-V10 on an insertion whose annotation starts with `admit` and cites
    no row: the existing C-V10 line, naming the insertion file and the
    block.
11. An existing overlay with no `insertions/`, with and without `patches/`:
    the gate's output is byte for byte the same as before; T20's current
    tests, including the assertion of `overlay: no patches`
    (`tests/test_templates.py:6329`), are unchanged. An overlay with
    `insertions/` and no `patches/`: `overlay: no patches; 1 insertion add
    ACSL only`.
12. The gate's binding: an evidence log whose `r-canon` differs from the
    rebuilt one (the insertion file changed after the run, with the record
    kept): the gate fails and names the row. The same in a wrap log
    `<L>.wrap.<f>.log` of the row, the evidence log being right: the gate
    fails. A wrap log whose source is not R: FAIL C-V18. A wrap log that a
    verdict row asks for and that is missing: FAIL C-V18. Two calls with the
    same `src-sha256` on two views of the same overlay: equal.
13. A multi-line annotation: R holds the line marker after it, with the
    anchor's line and file and without flags 1 and 2; the checker accepts
    it; a marker with a wrong line: the checker fails.
14. A patch that adds `/*@ … */` on a continuation line of a `#define`:
    the gate fails, and the pristine tree is unchanged. The same with the
    continuation line more than three lines below its `#define`, so that
    the `#define` is outside the hunk's context: fails.
    `at=after` with the whole `asm` statement as anchor: the annotation
    starts right after its `;`, and the checker accepts it; the same with
    a `/` right after the `;` in Q: refused; an anchor that starts with
    `__asm__` and stops before the `;`, with `at=after`: refused.
    `<log>.ins.c` holds the `// tcb:` comment of an inserted `admit`. `cc-insert.sh run` with
    `-cpp-extra-args` among the analysis options: refused.

20. (Level 1; numbered after the SDK tests, which other sections cite.)
    The view: a `.git` directory of the tree is absent from the view; a
    symbolic link to a patched file stops the run; a link to an unpatched
    file is kept.

Frama-C SDK tests, on 34.0 (where Frama-C may run):

15. The definition of Q: for a unit with a source patch, `frama-c -print`
    of the unit by the normal flow and `frama-c -print` of Q copied to a
    `.i` give the same text, except for file names in locations. The
    `TMPDIR` of the parse run holds exactly one `.pp` file.
16. A K5 lemma: a patch adds `lemma toy_max_frame: TOY_MAX_FRAME == 64;`
    to a unit that has an insertion file, with `-DTOY_MAX_FRAME=64` in the
    parsing options: R holds the lemma with the macro expanded, and WP
    proves it.
17. A unit that calls `getchar` and compares the result with `EOF`, with
    an insertion: R parses, and the contract of `getchar` from Frama-C's
    libc (`\result == EOF` expanded) is the one WP uses: the same goals as
    the unit without the insertion are proved.
18. The example of §1.1 through `verify.sh`: without the insertions the
    loop goals are unproved; with them every goal is proved; the `\false`
    twin is unproved.
19. GCC with Frama-C's default command: an annotation added inside a
    `#define` does not appear in the print of the unit. This is the fact
    behind the refusal of §3.3.
21. A source patch whose annotation uses a ghost variable that an
    insertion declares: the parse run that yields Q fails typing, Q is
    still taken, and the run on R types and proves.
22. The reason for refusing Coq: on 34.0, a WP goal whose Coq script ends
    in `Admitted.` is reported proved by Coq in the WP report. The test
    fails the day WP or Why3 stops accepting it, and the refusal is then
    reviewed. A gate test with it: a report of a banked row with a
    `cached` count of one fails the gate.

## 7. Open questions

- **Q1. A decision per campaign, or none?** (§3.6.) Proposed: none. With
  "none", nothing changes when `step3-decisions.md` adds a class `method`.
  With "one", C-V18 waits for that class (base Q7) and gains a line that
  requires the accepted proposal.
- **Q2. Should the gate always rebuild Q?** Rebuilding needs Frama-C, the
  preprocessor and the build tree, which the other checks of
  `cc-baseline-verify.sh` do not. Proposed: yes at DONE and in the cycle's
  gate list; `--no-rebuild` exists for a machine that holds only the
  records, and its pass line says so.
- **Q3. The `source-reachable` warning** is textual and will be wrong in
  both directions. Is `macro=` plus Gate Φ's reading enough, with no
  warning?
- **Q4. Names after expansion.** A macro's hygiene names (`__i`, `__ptr`)
  appear in the annotations and are not the code's own vocabulary. Should
  the fidelity auditor's packet show the macro definition next to the
  expanded function? Proposed: yes; it is already in the C-V11 text of the
  row.
- **Q5. Per-function R.** Should R hold insertions for several functions
  of a unit at once (proposed), or one function per run, which keeps the
  blast radius of a bad anchor smaller?
- **Q6. One record for three specs.** Settled: the
  `frama-c-run:` line of §3.2 is the one record, at home in
  `overlay-ledgers.md`; `compiler-level-trust.md` and `build-dialect.md`
  read it.
- **Q7. Reusing the view.** A view is built per run. Should a view be
  reused between runs when the baseline and the patches are unchanged? A
  reused view could be edited between runs; the gate's rebuild would still
  find it for a unit with insertions, not for the others. Proposed: no.
- **Q8. The opt-in libraries and the tool's identity.** Settled in this
  change (§3.2, *The loaded libraries*): `cc-run-options.txt` pins the
  sha256 of each loadable path, `run` refuses another content, and C-V18
  compares the `cc-load:` line. The consequence of this answer: a shipped
  library that changes needs its digest updated in the same change, and a
  campaign that edits its copy cannot bank with it. The other answer (no
  digest) would leave a library under `frama-c-patches/` that an agent can
  edit loaded by a banked run, with no record of what it held.


**Decided.**

- **Q9. Cached verdicts in banked runs: never.** §3.2 sets
  `-wp-cache=none`. A WP cache key is the MD5 of the task file WP writes
  plus the prover's name and version as strings, and an entry holds a
  verdict tied to nothing else. So a hand-written entry is a hit, and an
  entry made by another binary with the same version string is a hit too.
  The only check of a cached verdict is to run the prover again. Cost
  cannot make a cache sound. Working runs may keep one. The gate also
  fails a banked report whose `cached` count is not zero (§3.4).
- **Q10. Coq in banked runs: refused in version 1.** `coq`, `rocq`,
  `script` and `tip` are refused (§3.2, *Interactive proofs*). A goal that
  only Coq proves is not banked through `run`, and a `/cc` campaign that
  escalates to Coq keeps such rows `OPEN` or `TOOL-LIMIT`. Appending
  `Print Assumptions` to WP's file and comparing it with a list of axioms
  is not a sound check. The sound check (statement elaborated with no
  agent byte, proof loaded by `Require`, types compared by the kernel,
  `coqchk` as the verdict) is left to a specification of its own, which
  must also teach the rules that read the WP report to read its record.
  `script` and `tip` without Coq could be allowed later, once a test shows
  that a script leaf never runs a prover outside `-wp-prover`.
- **Q11. Another preprocessor: refused in version 1.** `-cpp-command` is
  refused, so the preprocessor is Frama-C's built-in `gcc -C -E -I.`. A
  unit whose build needs a cross preprocessor cannot be banked through
  `run`. The conditions of a later allowance: the first word is an
  absolute path; there is no `%` form; the other words come from the
  positive table; the sha256 of the driver **and of its `cc1`**
  (`-print-prog-name=cc1`) is on the `cc-unit:` line and compared by the
  gate; `-cpp-frama-c-compliant` is given explicitly (`kernel.ml:1009`; with
  a custom command Frama-C cannot tell whether it is GNU-like); and one decision of a person
  per campaign. That last condition **needs the class `method`** of
  `step3-decisions.md`, which is not in version 1.

## 8. Cross-references

`step3-decisions.md` (class `method`, its Q7); `build-dialect.md` §3.6 (runs
per function) and C-V16; `compiler-level-trust.md` §3.1, §3.2;
`wp-allocation-freshness.md` §3.4; `gate-phi-object-bindings.md` §3.4.


## 9. Revision history

- **Round 1 (2026-12-26).** Q is now the `.pp` file that Frama-C itself
  writes after both of its passes, obtained by a parse-only run with
  `-keep-temp-files` in a fresh `TMPDIR` (§1.4, §2), so the annotations of
  the patches, the overlay headers and the libc stay expanded. One shipped
  script, `bin/cc-insert.sh`, builds the patched view, Q and R for both
  `verify.sh` and the gate; parsing options are in `pp-args.tsv`. I5 is
  checked by a separate routine with its own entry point. The run record
  (`cc-unit:`, `i-overlay:` with `ins-sha256` and canonical digests,
  `frama-c-run:` with the argument vector) is
  defined, C-V18 checks the source argument in positive form, and the gate
  compares the rebuilt digests with the record. I3 counts preprocessing
  tokens and skips directive lines; I4 uses C-V11's words; I6 fixes the
  order. A multi-line annotation is followed by a line marker. The gate's
  four pass lines, the link and path rules and the usage of `--no-rebuild`
  are given. §3.5 lists every reader of the other specs and what an
  insertion cannot hold. The `-CC` route is weighed and rejected; the gate
  refuses an annotation added inside a `#define`. Tests 1, 4, 6, 9, 11 are
  fixed; tests 12 to 19 added. The former Q3 (comments kept) is dropped:
  Frama-C's default command already keeps them, and Q now comes from
  Frama-C. Campaign figures and the quotation of src are removed. After
  the review of the other specs: `frama-c-run: <JSON array>` is the one
  record of a Frama-C call for every spec, at home in `overlay-ledgers.md`;
  `run` writes the WP report by the shared rule; an `asm` anchor holds the
  whole statement; `<log>.print.c` is the one print name; class `method`
  is a future option.
- **Round 2 (2026-12-26).** The analysis options are closed. Every option
  is one element, `-opt` or `-opt=value`. A shipped allow-list
  (`cc-run-options.txt`), read by `cc-insert.sh` and C-V18, refuses any
  other argument, every parsing option and every option that loads code, a
  state, logic or a prover configuration. C-V18 and the gate read every
  recipe log of a row, the wrap logs of `build-dialect.md` included. The
  `cc-unit:` line gains `src-sha256`, and `pp-args.tsv` allows `-enums`.
  The view leaves out `.git` and states its rule for links. Q is taken even
  when typing fails after the `.pp` is written. The refusal of an
  annotation inside a `#define` is made on the patched text, and it is a
  new FAIL. The gate prints each `-cpp-command`. A paragraph says that
  `<log>.ins.c` and the insertion block hold the same text, and which
  readers use which. The C-V13 row is corrected. Tests 9, 12 and 14 are
  extended; tests 20 and 21 added. Also: a block may say `at=after` (an
  `admit` after an `asm` statement, whose anchor is the whole statement);
  a log may hold several records, at most one with WP; `<log>.ins.c` keeps
  the citation comments.
- **Round 3 (2026-12-26).** The allow-list is a positive list of exact
  names, each with its allowed values and its reason; no prefix is
  accepted. `-wp-model` is limited to `Typed` and `bytes`; the warn-key
  options only make a category stricter; the options that add a
  hypothesis, drop a class of goals, or change a prover, the cache or a
  working directory are refused by name; `-no-warn-signed-overflow` stays
  allowed for `build-dialect.md`. This specification owns the run-time
  error options, and C-V18 requires `-wp-rte` with `-wp`. `run` sets
  `-wp-cache=none` and removes every `FRAMAC_*` variable from the
  environment. Loaded libraries are pinned by sha256 in the list and
  recorded on a `cc-load:` line (former Q8, now settled). C-V18 compares
  the `pp-args.tsv` row after substituting the view for `${SRC}`.
  `-wp-share`, not an option of 34.0, is dropped. Test 9 extended; Q9
  added.
- **Round 4 (2026-12-26).** A force-included file (`-include`,
  `-imacros`) must be under the source tree, under the overlay (where C-V10
  reads it), or pinned by sha256 in `cc-run-options.txt`. Options that hide
  one are refused, and include directories outside both trees are printed
  for a person. Coq, `script` and `tip` are refused in banked runs for
  version 1 (new Q10, with the check that would allow them). `-wp-session`
  is allowed at one fixed directory. The working directory and the
  `bin/heavy` form are stated. The prover names come from
  `bin/framac-provers.sh`. Added to the list: `-lib-entry`,
  `-wp-no-init-const`, `-wp-memlimit` and the other resource and smoke
  options, `-wp-skip-fct`, `-wp-bhv`. `-wp-check-memory-model` is left out,
  with its reason. The `WHY3*` variables are removed, and the Why3
  configuration file is stated as a limit. The runs that are not banked are
  listed (SDK tests, the heavy-cap self-check probe, probes, working runs,
  among them the `+cast` uses of the launch skill and `bin/framac-smoke.sh`).
  Probes get `cc-insert.sh build`, which writes no record.
- **Round 5 (2026-12-26).** The preprocessing values go through a shell,
  so `-cpp-extra-args` and `-cpp-command` are now checked on the raw value
  first: a fixed character set outside single quotes, `${SRC}` set aside.
  Only then are they split into words. A force-included path is checked
  after `${SRC}` is substituted and the path is resolved (`..` and links).
  A file under the source tree must be listed by the baseline; a generated
  one is pinned in the new `pp-pins.tsv` and printed by the gate. §5
  states the residual limit for ordinary includes of build products. §4
  lists the texts on Coq escalation that must say a Coq result does not
  bank in version 1. The banked job form is `bin/heavy bin/cc-insert.sh
  run …`, with no profile. The reason given for `-wp-session` is
  corrected.
- **Round 6 (2026-12-26).** The preprocessing rules are now closed
  families, as the analysis options are. The character scan has two
  states, and a double quote is refused outside single quotes. The words
  of `-cpp-extra-args` must have one of the forms of a positive table
  (`-D`, `-U`, `-I`, `-iquote`, `-isystem`, `-idirafter`, `-include`,
  `-imacros`, `-std=` with listed values, `-nostdinc`, `-undef`). These are
  what awp's onboarding keeps; every other word is refused. `-cpp-command`
  is refused (new Q11). `run` starts Frama-C under `env -i` with a fixed
  set of variables, and records the resolved `frama-c` and `gcc`.
  Force-included paths are resolved against `source_dir` in `run`, the
  gate and C-V18 alike, and an absolute link into the tree is accepted
  only for an unpatched file listed by the baseline. `pp-pins.tsv` paths
  are host-specific: a row matches only on a host where its digest
  holds.
- **Round 7 (2026-12-26).** Every Frama-C call of `cc-insert.sh` starts in
  a fresh, empty working directory, so the built-in `-I.` names nothing.
  Every path on the command line is absolute, and a relative directory or
  file in a row is refused. A row with `-no-frama-c-stdlib` must hold
  `-undef`, and the gate prints it; the reason given for refusing machine
  and dialect flags is corrected, since it held only with Frama-C's libc.
  §5 says that nothing here compares a row with the recorded compilation
  database, and names the onboarding as the owner of that check A
  `${ROOT}` placeholder names the project root in a row.
- **Round 8 (2026-12-26).** The `cc-unit:` line gains `root=`. C-V18
  substitutes `${ROOT}` by it, as it substitutes `${SRC}` by `view`, and
  reads every path that `run` sets as relative to that root, so a correct
  record with `${ROOT}` passes and records copied to another directory
  still check. `cc-insert.sh` refuses a project root, work root, view or
  source tree whose path holds a character outside the unquoted set
  (chosen over quoting). A `-machdep` value without `/` is a stock name.
- **Consistency pass (2026-12-26).** C-V14 reads an inserted `asm`
  contract from `<log>.ins.c`, as the other specs say. The `admit` of an
  allocation instance is `at=after` only. Section references are
  corrected (`build-dialect.md` §3.6, `compiler-level-trust.md` §3.2). The
  `env -i` set of `run` is now the self-check probe's, with no difference:
  a fixed `PATH`, and `HOME` from the password database.
- **Decisions (2026-12-26).** Q9, Q10 and Q11 are decided and moved to
  §7, *Decided*. Q9: never a WP cache in a banked run, and the gate fails
  a report whose `cached` count is not zero. Q10: Coq, `script` and `tip`
  are refused in version 1. The sketched `Print Assumptions` check is
  removed as unsound and replaced by the conditions of a sound one, left
  to a future specification. SDK test 22 pins the reason (`Admitted.` is
  reported proved). Q11: `-cpp-command` is refused in version 1. Its later
  conditions name the driver and its `cc1`, and the class `method`.
- **Consistency pass 2 (2026-12-26).** The two sentences that had C-V14
  read the `asm` statement from the anchor now say `<log>.ins.c`. A
  Frama-C in an opam switch is named by `$FRAMA_C`, pointing to a wrapper
  that sets the switch's environment.
- **Compiler-level-trust review 1 (2026-12-27).** The allow-list of
  `-kernel-warn-key` and `-wp-warn-key` refuses a `-once` status for a
  category that covers `typing:implicit-function-declaration` or
  `annot:missing-spec`: `error-once` prints the first warning only, and
  C-V15 reads every one.
- **Compiler-level-trust review 2 (2026-12-27).** The record binds the
  outputs of the run: the `i-overlay:` line holds `ins-c`, the digest of
  the canonical form of `<log>.ins.c`, which `cc-insert.sh digest` prints
  and the gate compares; after Frama-C exits 0, run appends
  `cc-out: print-sha256=<hex>`. A rule skips or reads these files as run
  outputs only when the digests hold.
- **Compiler-level-trust review 4 (2026-12-27).** Run builds Q for a unit
  without an insertion file too and writes `cc-read:`, the files Q's line
  markers name and the force-included files, resolved; the `i-overlay:`
  line holds its digest `reads`, which `cc-insert.sh digest` prints and
  the gate compares. The `cc-unit:` line holds `fc-patches`, the stamp of
  the installed Frama-C, which the gate compares with the project's
  patch-set digest. A force-included file whose name ends in `.print.c`
  or `.ins.c` is refused.
- **Compiler-level-trust review 5 (2026-12-27).** A marker name of Q is
  read as file-system bytes; run refuses a relative name other than
  `<built-in>` and `<command-line>`, a name under `/proc`, `/dev` or
  `/sys`, a name that names no file, and an `#embed` in a file read. The
  gate fails an `i-overlay:` line without `reads=` in a record with
  `fc-patches=`, and its INFO line marks a `frama-c` under the project
  root. Logs banked before review 4 are run again into a new log.
- **Wp-allocation-freshness review 1 (2026-12-27).** The `cc-out:` line
  also holds `wp-json-sha256=`, the digest of the WP report of the call
  (`-` without `-wp`), and run removes `<L>.wp.json` before every run,
  with or without `-wp`; the gate fails a report of a banked row that is
  not the last record's so bound. The C-V13 row of §3.5 states the
  inserted form the maintainer chose (the ghost and the `check` in the
  source, one `admit` inserted `at=after` the call) and that C-V13 reads
  the window in the print. Logs banked before this change have no
  `wp-json-sha256=`: their reports fail the gate until the unit is run
  again into a new log.
