# The C dialect of the build: from compiler flags to Frama-C options, per unit

**Status: specification, written 2026-12-26, revised the same day (rounds
1 to 3); implemented 2026-12-28 (version 1, §9).** The questions of §7 were
answered under the maintainer's rigor guidance; the maintainer may revise.
In version 1 no function is banked in wrap mode (Q1): the record, the probe
and the machine part are in force, and the wrap-mode checks are implemented
and reserved.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked), [`step3-decisions.md`](step3-decisions.md),
`templates/c/skills/frama-c-launch/SKILL.md` (the onboarding package, item
1), `templates/c/skills/frama-c-launch/references/build-context.md` and
`templates/c/skills/model-acsl-sl/references/obligation-kinds.md` (K5).


## Summary

- A build's flags do two things. Some choose headers and macros (`-I`,
  `-D`, `-include`). Others change what the C means: `-fwrapv`,
  `-fno-strict-overflow`, `-funsigned-char`, `-fshort-enums`. auto-wp
  carries the first group to Frama-C with care. It drops the second.
- A campaign then had a goal that holds only under the dialect the build
  selects (src §5), and asked its person whether to turn off one of
  Frama-C's checks for a file, for one run, or never.
- This specification derives a **dialect record** per translation unit from
  the recorded compilation. The record holds the **effective** setting of
  each family of flags (overflow, `char`, enumerations, `wchar_t`, target,
  language standard), computed left to right as the compiler does. A shipped
  table maps each flag to a Frama-C option or says that it cannot. Every
  flag that the table does not know is `unknown`, and under the cc driver
  it blocks the unit. `verify.sh` and the linter follow the record.
- Flags that change the **machine model** are applied to every unit, and a
  compile-time probe with the unit's own compiler and flags checks the
  generated machine model. Ignoring them is unsound. Flags that **define**
  what ISO leaves undefined are applied only to the functions that need
  them: ISO is the stricter reading and stays the default.
- It adds one small Frama-C patch, numbered 0018: under
  `-no-warn-signed-overflow`, stock Frama-C also drops the check of
  `INT_MIN / -1`, which no wrapping flag defines. The patch adds a new RTE
  option, `-rte-signed-div-guard` (off by default), that keeps the check;
  a wrap-mode run sets it, and no stock option changes its effect (Q4).
- Wrap mode waits for a person's acceptance (Q1). Version 1 of
  `step3-decisions.md` has no class to carry it, so in version 1 every
  function stays in ISO mode and a function whose proof needs the build's
  wrapping stays open, its guards listed.


## 1. The problem

### 1.1 What src asked

src §5 is about a goal of `-wp-rte` that holds only under the dialect the
build selects: a signed operation that the build defines as wrapping. src
offers Frama-C's `-no-warn-signed-overflow` for every unit built with the
flag, for one run only, or not at all, and notes that the option applies
to a whole Frama-C run. A typical case, invented here, is a
saturation test that adds two `int` values and checks the sign of the sum
(test 18 of §6).

### 1.2 What auto-wp does today

- The onboarding package records, per unit, the `-cpp-extra-args` set
  ("`-I`/`-D` + the feature defines for the chosen profile +
  force-includes") and the `-machdep`
  (`frama-c-launch/SKILL.md`, deliverable 1;
  `templates/c/skills/frama-c-launch/templates/onboarding-package.md` §1).
  The build oracle insists that these come from a real compilation.
- The parse oracle of `templates/c/tools/bin/framac-onboard.sh:121-127`
  keeps only `-I`, `-D`, `-include` and `-isystem` from the database, and
  splits a `command` string on single spaces. Nothing else reads the other
  flags of the compilation database.
- A search of `templates/` for `fwrapv`, `fno-strict-overflow`,
  `funsigned-char` and `char_is_unsigned` finds one sentence, in a learning
  note of the time-loop skill
  (`getting-better/20260719-1445-classA-storebloat-proving-twin.md`), that
  calls one signed-overflow alarm "kernel-semantics-benign" under
  `-no-warn-signed-overflow`. That is a disposition an agent applied by
  judgement. It is not a rule.
- K5 says "only the production configuration is verified" and that
  `verify.sh` records the exact `-cpp-extra-args`
  (`obligation-kinds.md`). The dialect is part of the production
  configuration and is not recorded.
- No awp document defines what a recipe log contains. The catalogue row's
  `evidence` cell names it (`overlay-ledgers.md`, `catalogue.tsv`); the
  skeleton uses `PREFIX-acsl/logs/T<n>.log`.

### 1.3 What the tools do (read from the source, or checked)

Frama-C 34.0:

- Its own reader of a compilation database keeps `-I`, `-idirafter`,
  `-include`, `-imacros`, `-isystem`, `-D`, `-U` and `-std=`, and nothing
  else (`src/kernel/services/ast_queries/json_compilation_database.ml:26-37`).
- `-warn-signed-overflow` is on by default
  (`src/kernel/services/plugin_entry_points/kernel.ml:1628-1637`). The RTE
  plug-in reads it (`plugins/rte/src/flags.ml:110`) and under it generates
  the overflow assertion for signed `+`, `-`, `*`
  (`plugins/rte/src/visit.ml:264-272`), for unary minus (`:285-294`), for a
  signed left or right shift (`:256-261`), **and for signed division and
  modulo** (`:227-236`; a `%` is rewritten to the `Div` expression for the
  check, and the alarm is `Alarms.Overflow (Signed, …, Upper_bound)`,
  `plugins/rte/src/rte.ml:230`). The negative-left-operand assertion of a
  shift has its own option, `-warn-left-shift-negative`, on by default
  (`kernel.ml:1654-1660`).
- WP reads the same option for the value of an operation
  (`plugins/wp/src/Cint.ml:24-27`, `:388-395`): with the option on, the
  result is the mathematical one (the assertion guards it); with it off,
  the result is reduced into the type's range. So
  `-no-warn-signed-overflow` gives WP a wrapping `+`, `-`, `*`: for these
  three it is the exact counterpart of `-fwrapv`. WP prints the option in
  the header of its run (`plugins/wp/src/register.ml:856-857`).
- The machine model is a YAML file. `-machdep` takes a name or a path
  (`kernel.ml:915-926`). The file has `char_is_unsigned`
  (`share/machdeps/machdep_gcc_x86_64.yaml:14`, false), the type of
  `wchar_t` (`:589`), sizes and alignments, and a `custom_defs` map of
  predefined macros that includes `__WCHAR_MAX__`, `__WCHAR_MIN__`,
  `__WCHAR_TYPE__`, `__WCHAR_WIDTH__` and `__SIZEOF_WCHAR_T__`
  (`:341`, `:386-389`). `__CHAR_UNSIGNED__` is generated from
  `char_is_unsigned` (`src/kernel/internals/runtime/machdep.ml:551-554`),
  so for `char` the one field is enough. The `cpp_arch_flags` field
  (`:16-17`) is read into the machine record but used by no part of 34.0
  (`src/kernel/services/ast_data/machine.ml:211` is its only reader, and
  nothing calls it). Enumerations have their own option, `-enums`, with
  the value `gcc-short-enums` (`kernel.ml:1304-1322`).
- Frama-C ships `share/machdeps/make_machdep/make_machdep.py`, which builds
  a machdep from a real compiler (`--compiler`, `--cpp-arch-flags`,
  `--compiler-flags`) by compiling probe files and reading `-dM -E`.
- Frama-C's `-std` option takes `c11` (default), `c17`, `c23` or `c2y`
  (`kernel.ml:1083-1099`). Frama-C passes the matching `-std=` to a GCC or
  Clang preprocessor, and warns (`pp_double_std`) when the extra arguments
  hold another `-std=`; the last one on the line wins
  (`src/kernel/services/ast_queries/file.ml:455-470`, `:489-524`).

GCC 15.2.0 and Clang 21.1.8, x86_64, checked for this specification:

- With `-O2 -fno-strict-overflow` and `volatile` operands, `INT_MAX + 1`
  prints `-2147483648`, and `INT_MIN / -1` and `INT_MIN % -1` end the
  program with SIGFPE. GCC documents `-fwrapv` for addition, subtraction
  and multiplication. No flag defines the division.
- **The last spelling wins** for `-fwrapv`/`-fno-wrapv`,
  `-fno-strict-overflow`/`-fstrict-overflow`,
  `-fsigned-char`/`-funsigned-char`/`-fno-signed-char`/`-fno-unsigned-char`
  and `-fshort-enums`/`-fno-short-enums`, in both compilers (GCC:
  `-Q --help=common,c`; Clang: the `-cc1` line of `-###`). `-fstrict-overflow`
  after `-fwrapv` turns wrapping off in both.
  `-fno-strict-overflow -fno-wrapv` keeps `-fwrapv-pointer` on.
- **`-ftrapv` does not combine the same way.** In GCC the last of
  `-ftrapv` and `-fwrapv` wins. In Clang `-ftrapv -fwrapv` still traps:
  the program built with it ends with an illegal instruction on
  `INT_MAX + 1`.
- `-fshort-wchar` makes `wchar_t` an `unsigned short` in both, with
  `__WCHAR_MAX__` `0xffff`, `__WCHAR_MIN__` `0`, `__WCHAR_WIDTH__` `16`,
  `__SIZEOF_WCHAR_T__` `2`; `wint_t` stays `unsigned int`.
- A signed `<<` that overflows: Clang 21.1 emits a plain `shl` with and
  without `-fwrapv`, and `-fsanitize=shift` reports `0x40000000 << 1`
  without `-fwrapv` and is silent with it (the program prints
  `-2147483648`).
- Without `-std`, GCC 15's standard is `gnu23` (`__STDC_VERSION__`
  202311) and Clang 21's is `gnu17` (201710), not Frama-C's `c11`.
- `-fno-strict-overflow` means `-fwrapv -fwrapv-pointer` in GCC from
  version 8 on; before, it only disabled some optimisations. In Clang 21
  it passes `-fwrapv -fwrapv-pointer`.

### 1.4 Two kinds of flag, two kinds of risk

- **A flag that changes the machine model** (`-funsigned-char`,
  `-fshort-enums`, `-fshort-wchar`, `-fpack-struct`, `-m32`, `-mabi=`,
  `-malign-double`, `-mlong-double-64`). Under the wrong model WP proves
  facts about a different program: a comparison of a plain `char` with a
  negative constant, the size of a struct with an enum field. Ignoring
  such a flag is **unsound**. Nothing in a proof shows it.
- **A flag that defines what ISO C leaves undefined** (`-fwrapv`,
  `-fno-strict-overflow`, `-fno-delete-null-pointer-checks`,
  `-ftrivial-auto-var-init=`). ISO is stricter. A function proved under
  ISO, overflow guards included, is correct under the flag too, because no
  overflow happens. Ignoring such a flag is **sound and incomplete**: code
  that relies on the defined behaviour cannot be proved. Applying it to
  code that does not need it gives up a check for nothing.

src's three choices are all about the second kind. The first kind was not
raised by src and is the more serious gap.


## 2. Terms

- **Recorded database.** `PREFIX-acsl/dialect-db.json`: the entries of the
  recorded compilation database for the units of the scope, as read (§3.1).
- **Flag table.** The shipped table that classifies flags (§3.3).
- **Family.** A set of flags that set one property: `overflow`,
  `pointer-overflow`, `char`, `enums`, `wchar`, `target`, `std`. A flag of
  no family is classified alone.
- **Effective setting.** The value of a family for a unit after every
  argument of its compile command has been read, left to right (§3.4).
- **Dialect record.** `PREFIX-acsl/dialect.tsv` (§3.4), derived from the
  recorded database, the flag table and the probe record.
- **Probe record.** `PREFIX-acsl/dialect-probe.tsv` (§3.2): what the unit's
  own compiler says, written where the compiler exists.
- **ISO mode, wrap mode.** A Frama-C run with `-warn-signed-overflow`
  (default), respectively `-no-warn-signed-overflow`.


## 3. The change

### 3.1 The recorded database

`bin/framac-dialect.sh PREFIX` (new) reads the compilation database the
onboarding package names and writes `PREFIX-acsl/dialect-db.json`: a JSON
list of the entries of the units of the scope, each with `directory`,
`file` and `arguments` (a list), sorted by `file`. It is committed. The
onboarding package records the path and the sha256 of the original
database beside it, so that the copy can be traced to the build.

- **`command` or `arguments`.** An entry with `arguments` is copied. An
  entry with `command` is split by the POSIX shell word rules (quotes and
  backslashes), not on spaces, and stored as `arguments`.
- **Response files.** An argument `@<file>` is replaced by the arguments of
  that file (read relative to the entry's `directory`, a nested one too, as
  GCC and Clang read it; split as GCC's `buildargv` splits it, a backslash
  escaping inside quotes too; recursively). When the file cannot be read,
  the argument stays as written and the unit gets an `unknown` row for it
  (§3.4). This expansion is what the table reads; the entry also keeps
  `raw`, the command as recorded, which the probe runs, so that the
  compiler does its own expansion (§3.2).
- **Several entries for one file.** The record of §3.4 is computed for
  each. When they differ in any row other than `preprocess` and `neutral`
  ones, `framac-dialect.sh` exits 1 and names the file and the two
  differing rows: the build is ambiguous, and the onboarding fails for that
  unit (Gate B_launch). When they agree, the first entry in database order
  is kept.
- **The compiler word.** The first argument is the compiler. A wrapper
  named `ccache`, `distcc` or `sccache` is skipped and the next argument is
  the compiler.

The dialect record is derived from this copy, so the linter can recompute
it without the build tree. A `framac-onboard.sh` that keeps splitting a
`command` on spaces is a defect of today's parse oracle that this change
fixes by sharing the splitter.

### 3.2 The probe record

`bin/framac-dialect.sh --probe PREFIX` runs at onboarding, where the build's
compiler exists (Gate B_launch requires it). **The compiler is the
authority; the table is an early reading.** For each distinct recorded
command it runs the unit's compiler (the absolute path of the database's
first word, or of `--compiler NAME=PATH` for a bare name) in the entry's
`directory`, on the build's exact command (`raw`: response files as
written), except that the source file, `-c`, `-o <file>`, `--output
<file>`, `--output=<file>`, the `-M*` dependency options and the
dependency words of `-Wp,` are removed (so
`-Werror`, `-include` and every other word stay, and nothing is written
into the build tree). A response file that names an output option, or a
source file not named on the command, is a probe `error`. The database
does not hold the environment: the probe runs in the build's environment
and refuses to run when `CCC_OVERRIDE_OPTIONS`, `GCC_EXEC_PREFIX`,
`COMPILER_PATH`, `CPATH`, `C_INCLUDE_PATH`, `CPLUS_INCLUDE_PATH`,
`OBJC_INCLUDE_PATH`, `DEPENDENCIES_OUTPUT`, `SUNPRO_DEPENDENCIES`,
`GCC_COMPARE_DEBUG`, `SDKROOT`, `MACOSX_DEPLOYMENT_TARGET`, `CL` or `_CL_`
is set, and it is an `error` when Clang reads a configuration file. Each
command runs in a bwrap sandbox, without network, the file system
read-only but for the probe's scratch directory, and the entry's directory
is compared before and after: a word that writes (an output option the
probe does not know, Clang's `-MJ`, a side file) fails the probe, naming
the file and the word. Without a working bwrap the probe refuses to run
under the cc driver; under the other drivers it runs with a WARN, and the
comparison covers the entry's directory recursively and the directory of
every path the command names. A GCC or a Clang that cannot answer the
overflow question (stage 1, item 3) is an `error` naming the reason. An answer of `-dM -E` without `__STDC__` (nothing preprocessed to
standard output) is an `error`, never a compiler of kind `other`. It
works in two stages, in this order.

**Stage 1: what the compiler says.** Before the record exists:

1. `-dM -E` on an empty input gives the identity of the compiler
   (`__clang__` and `__clang_major__`/`__clang_minor__`, else `__GNUC__`
   and `__GNUC_MINOR__`), the byte order (`__BYTE_ORDER__`), the
   signedness of plain `char` (`__CHAR_UNSIGNED__` defined or not), the
   language standard (`__STDC_VERSION__`, and `__STRICT_ANSI__` defined or
   not), and the `wchar_t` macros;
2. three `-fsyntax-only` compiles of a one-line file,
   `typedef char probe_enum[(sizeof(enum { E1 = 1 }) == <n>) ? 1 : -1];`
   for `<n>` 1, 2 and 4, give the size of a small enumeration: the `<n>`
   whose compile succeeds. Every check of the probe is such a
   negative-size array, not `_Static_assert`, so that a unit built with
   `-std=c89` or `c99` and `-pedantic-errors` accepts it. A control file
   `typedef char probe_ok[1];` is compiled first; when it fails, the probe
   is `error …` (the compiler's message), never a layout failure;
3. the overflow mode, from the compiler: GCC's `-Q --help=common` (the
   states of `-fwrapv` and `-ftrapv`), Clang's `-cc1` line of `-###`
   (`-fwrapv`, `-ftrapv`); `-` for another compiler, where the parse
   decides and an unclear case is `unknown`;
4. `-E` of the unit on the build's command, and a search of the whole
   output, literals included (no lexing, so a digit separator `1'000`
   cannot hide a word), for any `optimize` or `__optimize__` identifier
   token (so every attribute syntax: `__attribute__`, `__attribute`,
   `[[gnu::…]]`, `[[__gnu__::…]]`, any spacing; and `#pragma GCC
   optimize`), `#pragma GCC push_options` and `#pragma clang optimize`,
   gives the `optimize` mark. It fails closed: the whole unit is marked.

The record and the machdep of §3.4 and §3.5 are then computed from the
recorded database, the table and these values.

**Stage 2: the record and the generated machdep are checked.** The
record's `char`, size of an enumeration, standard and overflow setting are
compared with the stage-1 answers, and a difference is `fail <field>`
(`probe fails <field> (record X, compiler Y)`). Then one `-fsyntax-only` compile
of a probe file that `framac-dialect.sh` generates from the unit's machdep:
one negative-size array typedef per compared field (table of §3.5), named
`probe_<field>`, so that the compiler's message names the field. The probe measures
as the machdep fields are defined:

- `sizeof_*` with `sizeof`;
- `alignof_*` with the offset of the member in `struct { char c; T m; }`
  (`__builtin_offsetof`). With `gcc -m32`, `_Alignof(double)` and that
  offset are 4 while `__alignof__(double)` is 8 (checked; the stock
  `gcc_x86_32` machdep has `alignof_double: 4` and `gcc_alignof_double:
  8`). The `gcc_alignof_*` fields are not compared, and `-malign-double`
  changes `alignof_double` and `alignof_longlong` only;
- `char_is_unsigned` with `((char)-1 < 0)`;
- the size of a small enumeration with `sizeof(enum { E1 = 1 })`;
- `wchar_t` with `sizeof(__WCHAR_TYPE__)` and `((__WCHAR_TYPE__)-1 < 0)`,
  so that a freestanding or `-nostdinc` build, which has no `<stddef.h>`,
  is measured too.

The file uses no header and declares nothing else, so that it compiles
without warning under the unit's own `-W` options.

It writes `PREFIX-acsl/dialect-probe.tsv`:

```
unit	compiler	version	path	id	byte_order	char	enum_size	std	overflow	optimize	probe	digest
```

| Column | Values |
|---|---|
| `unit` | the translation unit, relative to `DIR/` |
| `compiler` | `gcc`, `clang` or `other` (from the macros, not from the name) |
| `version` | `<major>.<minor>`, or `-` for `other` |
| `path` | the absolute path of the compiler that ran (`fixture` for the level-1 tests' answers, which C-V16 always refuses); `--check` refuses a row whose path is not the compiler it runs |
| `id` | the first 12 hex digits of the sha256 of its `--version` output |
| `byte_order` | `little`, `big` or `-` |
| `char` | `signed` or `unsigned` |
| `enum_size` | `1`, `2`, `4` or `-` (no compile succeeded) |
| `std` | `<c or gnu><year>` from `__STDC_VERSION__` (201112 gives 11, 201710 gives 17, 202311 or 202000 gives 23; 199901 gives 99; absent gives 89) and `__STRICT_ANSI__` (`c` when defined, `gnu` otherwise) |
| `overflow` | `iso`, `wrap`, `trap`, `mixed`, or `-` when the compiler does not say |
| `optimize` | `yes` or `no` |
| `probe` | `pass`; or `fail <field> …` (the fields whose assertion failed); or `error <first line of the compiler's message>` when a compile of stage 2 fails for another reason |
| `digest` | the first 12 hex digits of the sha256 of the row's other cells: a careless hand edit fails C-V16 (a). It is an integrity check, not authentication; the evaluator's re-run of the gate binds the file to the compiler |

`fail` and `error` both fail Gate B_launch for the unit. The probe record
is written by a program, never by hand. The linter cannot recompute it (it
needs the compiler), but it recomputes everything derived from it. It is an
oracle of `toe.json` (`oracles.gates`, `{"id": "dialect-probe", "cmd":
"bin/framac-dialect.sh --probe --check PREFIX"}`): the evaluator re-runs it
where the build exists, and `--check` exits 1 when the result differs from
the committed file.

**Why not `make_machdep.py` as the generator.** It is the right tool to
build a machdep for a target Frama-C does not ship, and a person may use it
to choose the base machdep. It is not the generator here, for two reasons:
its output depends on the compiler, so the linter could not recompute the
machdep at level 1; and it would replace the base machdep that a person
pinned with `--machdep=` (`frama-c-launch/SKILL.md:55-62`). The probe uses
the same method (compile-time assertions with the real compiler and flags)
as an oracle.

### 3.3 The flag table

`templates/c/skills/frama-c-launch/references/dialect-flags.tsv`, with a
short `dialect-flags.md` beside it that gives the reason and the source of
each row:

```
flag	arity	family	class	setting	frama_c	exact	note
```

| Column | Values |
|---|---|
| `flag` | the spelling. A trailing `=` or `…` marks a prefix (`-std=`, `-mabi=`) |
| `arity` | `0`, or `1` when the flag takes the next argument (`-x`, `-target`, `-Xclang`, `--param`, `-MF`, `-MT`, `-MQ`, `-o`, `-I`, `-D`, `-include`, `-isystem`, `-idirafter`, `-imacros`, `-iquote`, `-U`) |
| `family` | a family of §2, or `-` |
| `class` | one of the eight classes below |
| `setting` | the value the flag gives its family, or `-` |
| `frama_c` | the Frama-C option or the machdep fields and custom defines the flag maps to, or `-` |
| `exact` | `yes`, `approx` or `-` |
| `note` | for `approx`: what differs. For an `-unmapped` class: what is not modelled |

The classes:

| Class | Meaning | What happens |
|---|---|---|
| `preprocess` | chooses headers and macros | carried in `-cpp-extra-args`, as today |
| `neutral` | no effect on the meaning of the C | nothing; not in the record |
| `machine` | changes the machine model, and Frama-C can express it | applied to every unit (§3.5) |
| `machine-unmapped` | changes the machine model, and Frama-C cannot express it | the unit is carved out (§3.5) |
| `defines` | defines an undefined behaviour, and Frama-C has the counterpart | ISO first, wrap mode per function (§3.6) |
| `defines-unmapped` | defines an undefined behaviour, and Frama-C has no counterpart | ignored, which is sound; one line of the scope statement (§3.10) |
| `language` | the language standard | §3.5, *The language standard* |
| `unknown` | in no row of the table | blocks the unit under the cc driver (§3.10) |

**Every argument is classified.** An argument that is not the compiler
word, not the source file, and is in no row (by spelling, or by prefix for
a prefix row) is `unknown`, whatever it starts with. So are `-EB`, `-EL`,
`-ansi`, `-traditional`, `-specs=` and `-x <lang>` until they get a row.
A flag of arity 1 takes the next argument with it; the pair is one
`unknown` row when the flag is unknown. **Words handed on are read:** each
word of `-Wp,a,b,…` and the argument of `-Xpreprocessor` is a preprocessor
word (a dependency option with its file is neutral; a `-D` or `-U` is a
`preprocess` row whose `frama_c` cell `cpp:<word>` must be in the unit's
`-cpp-extra-args`; a path option is `unknown`; any other word is read with
the table, so `-Wp,-funsigned-char` is the `char` row), and the argument of
`-Xclang` is read with the table (`unknown`, with both words, when it has
no row). `-pthread` is a `preprocess` row carrying `-D_REENTRANT`. The
`-g` rows are the forms the GCC and Clang manuals document, each named;
another `-g` word is `unknown`.

First content (GCC and Clang spellings). The negative spellings are rows of
their own.

| Flag | Family | Class | Setting | Frama-C | Exact |
|---|---|---|---|---|---|
| `-funsigned-char`, `-fno-signed-char` | `char` | `machine` | `unsigned` | `char_is_unsigned: true` | yes |
| `-fsigned-char`, `-fno-unsigned-char` | `char` | `machine` | `signed` | `char_is_unsigned: false` | yes |
| `-fshort-enums` | `enums` | `machine` | `short` | `-enums=gcc-short-enums` | yes |
| `-fno-short-enums` | `enums` | `machine` | `int` | none (the default) | yes |
| `-fshort-wchar` | `wchar` | `machine` | `short` | `wchar_t: unsigned short`; custom defines `__WCHAR_MAX__ 0xffff`, `__WCHAR_MIN__ 0`, `__WCHAR_TYPE__ short unsigned int`, `__WCHAR_WIDTH__ 16`, `__SIZEOF_WCHAR_T__ 2`; `wint_t`, `weof` unchanged | yes |
| `-fno-short-wchar` | `wchar` | `machine` | `int` | none (the base machdep's) | yes |
| `-m16`, `-m32`, `-mx32`, `-m64`, `-mabi=…`, `--target=…`, `-target <t>`, `-march=…`, `-mcpu=…` | `target` | `machine` | the spelling | the base machdep; the probe must pass (§3.5) | yes, or the onboarding fails |
| `-malign-double` | - | `machine` | - | `alignof_double: 8`, `alignof_longlong: 8` | yes |
| `-mlong-double-64`, `-mlong-double-80`, `-mlong-double-128` | - | `machine` | - | `sizeof_longdouble`, `alignof_longdouble` (8/8, 16/16, 16/16 on x86_64; the probe checks) | yes |
| `-fpack-struct[=n]`, `-mms-bitfields`, `-mno-ms-bitfields`, `-fms-extensions`, `-funsigned-bitfields`, `-fsigned-bitfields` | - | `machine-unmapped` | - | - | struct layout or bit-field signedness differs; no option |
| `-fwrapv`, `-fno-strict-overflow` | `overflow` | `defines` | `wrap` | `-no-warn-signed-overflow`, per function (§3.6) | yes with patch 0018 (§3.7); `approx` without it (division) |
| `-fno-wrapv`, `-fstrict-overflow` | `overflow` | `defines` | `iso` | ISO mode | yes |
| `-ftrapv` | `overflow` | `defines` | `trap` | ISO mode | yes (overflow is an error either way) |
| `-fno-trapv` | `overflow` | `defines` | clears `trap` | - | yes |
| `-fwrapv-pointer`, `-fno-strict-overflow` | `pointer-overflow` | `defines-unmapped` | `wrap` | - | WP has no wrapping pointer arithmetic |
| `-fno-wrapv-pointer`, `-fstrict-overflow` | `pointer-overflow` | `defines` | `iso` | - | yes |
| `-fno-strict-aliasing` | - | `defines-unmapped` | - | - | see below |
| `-fno-delete-null-pointer-checks` | - | `defines-unmapped` | - | - | see below |
| `-ftrivial-auto-var-init=…` | - | `defines-unmapped` | - | - | WP gives an uninitialised local any value, which includes the one the flag writes |
| `-std=…` | `std` | `language` | the value | §3.5 | per value |
| `-O*`, the documented `-g` forms, `-W*` (no comma), `-fstack-protector*`, `-fno-omit-frame-pointer`, `-fno-common`, `-pipe`, `-c`, `-o`, `-MD`, `-MMD`, `-MF`, `-MT`, `-MQ`, `-MP` and their kin, each named | - | `neutral` | - | - | - |
| `-I`, `-D`, `-U`, `-include`, `-imacros`, `-isystem`, `-idirafter`, `-iquote`, `-nostdinc` | - | `preprocess` | - | `-cpp-extra-args` | - |

`-fno-strict-overflow` is in two families: it sets both. "And their kin"
in the `neutral` row is not a rule: each neutral spelling is a row of the
TSV, with its reason.

- **`-fno-strict-aliasing`.** WP's typed model does not let an `int` cell
  and a `float` cell overlap, and refuses the casts that would show it.
  `frama-c-launch/SKILL.md:74` discourages `+cast` ("never `+cast`") for
  the default model and offers the `bytes` model per unit for code that
  reinterprets memory (*Memory-model selection*). The row says that the
  unit may reinterpret memory; the table does not claim an option exists.
- **`-fno-delete-null-pointer-checks`.** The flag says that address 0 may
  hold an object. WP's memory models take the null pointer as invalid and
  distinct from every object, so an access to an object at address 0 is
  not provable. That is sound (the proof fails), and the scope statement
  names the flag.
- The table is where a campaign's discovery of a new flag ends up. A flag
  is added with its reason, its source and a test, by a change to auto-wp.

### 3.4 The dialect record

`framac-dialect.sh PREFIX` also writes `PREFIX-acsl/dialect.tsv`:

```
unit	family	setting	class	flags	frama_c	exact	note
```

| Column | Values |
|---|---|
| `unit` | the translation unit, relative to `DIR/` |
| `family` | a family of §2; or `flag` for a row of a flag that has no family; or `compiler` |
| `setting` | the effective setting of the family (below); for `flag`, the flag; for `compiler`, `<compiler> <version>` from the probe record |
| `class` | the class of the family's flags in the table; for a `flag` row, the flag's class, or `unknown` for an argument in no row of the table or an unread response file |
| `flags` | the arguments that set the family, in order, space-separated |
| `frama_c` | what `verify.sh` passes for this row, or `-` |
| `exact` | `yes`, `approx` or `-` |
| `note` | as in the table |

A unit has one `compiler` row, one row per family that at least one of its
arguments sets, and one `flag` row per argument of a class other than
`preprocess` and `neutral` that has no family. It is derived, never edited:
the linter recomputes it and compares (C-V16). A unit with no entry in the
database has no row and fails the build oracle as today.

**The effective setting** is computed left to right over the full argument
list (after response files), each flag setting its family:

- `char`, `enums`, `wchar`, `std`, `pointer-overflow`: the last flag of
  the family wins. Without a flag, `char`, `enums` and `std` take the
  compiler's default from the probe record (columns `char`, `enum_size`,
  `std`; note `target default` or `compiler default`, §3.5); `wchar` and
  `pointer-overflow` take the base machdep's and `iso`.
- `target`: the list of the family's flags, in order. Its check is the
  probe's.
- `overflow`: the last of the `wrap` and `iso` spellings gives `wrap` or
  `iso` (default `iso`). Then: when no `wrap` spelling occurs, `-ftrapv`
  not cleared by a later `-fno-trapv` gives `trap`. When a `wrap` spelling
  and `-ftrapv` or `-fno-trapv` both occur, the setting is `unknown`:
  GCC and Clang read that mix differently (§1.3). When the setting would
  be `wrap`, it is also `unknown` when the `compiler` row is `other`, or
  `gcc` before 8.0 and `-fno-strict-overflow` is the flag that gives
  `wrap`, or a compiler and version that `dialect-flags.md` does not list
  as checked (GCC from 8.0, Clang 21.1 at first). Without a `wrap`
  spelling, the compiler and its version do not matter.
- The `overflow` setting is also `unknown` when an argument of the unit is
  an unread response file (which is itself an `unknown` row).

**An `unknown` setting and an `unknown` row are different.** An `unknown`
setting of the `overflow` family only refuses wrap mode: the unit is
verified in ISO mode, which is the sound side, and its row keeps the class
`defines`. An `unknown` row (class `unknown`: an argument in no row of the
table, or an unread response file) blocks the unit under the cc driver
(§3.10, C-V16 (f)).

It is written at onboarding and again whenever the recorded database
changes. **A changed record reopens.** C-V16 compares the Frama-C call of
every banked function (its `frama-c-run:` record, §3.8) with the current
record: the machdep path (whose name is the digest of its content, §3.5),
`-enums`, `-std` and the overflow mode. When the record changes, a call
made under the old one no longer matches, C-V16 fails for each catalogue
row of the unit, and the functions of the unit are re-run before the rows
can be `PROVEN` or `CONFORMS` again. A change that alters no option (a new
`unknown` row, an `optimize` mark) is caught by the checks of the current
record itself (§3.11 (c), (f)).

### 3.5 `machine` flags: applied to every unit, or the unit is not onboarded

**The generated machdep.** For each distinct set of `machine` rows (the
settings of `char`, `enums`, `wchar` and the `flag` rows of class
`machine`), `framac-dialect.sh` writes `PREFIX-acsl/machdep/<digest>.yaml`:
the base machdep (the pinned `--machdep=`, else the one derived as today)
with exactly the fields and custom defines that the table lists for those
rows, and nothing else changed. `<digest>` is the first 12 hex digits of
the sha256 of the file's content, so a file that was edited no longer
matches its name. That path is the `-machdep` of the units of the set,
and `-enums=gcc-short-enums` is passed when the set has `enums` `short`.
A set with no row uses the base machdep's own file, which is copied the
same way, so every unit has a path. Both are parsing options: they go into
the unit's row of `pp-args.tsv` (`preprocessed-overlay.md` §3.2), which
the prober writes from the record, and every banked call reads them from
there through `cc-insert.sh run`. A `pp-args.tsv` option is one element
with its value (`-machdep=<path>`, `-enums=gcc-short-enums`,
`-std=c17`), and C-V16 reads that one-element form only.
The machdep path is written `${ROOT}/PREFIX-acsl/machdep/<digest>.yaml`
(or absolute): `pp-args.tsv` refuses a relative path. Dialect flags are
mapped to Frama-C options and never belong in `-cpp-extra-args`, whose
words are a positive table in `templates/c/tools/bin/cc-run-options.txt`
(`preprocessed-overlay.md` §3.2). The one exception is the unit's own
`-std=`, which that table allows and which is written in its canonical
spelling (`c1x` as `c11`, `gnu1x` as `gnu11`).

**The probe must pass.** The probe of §3.2 compares, for each unit, the
generated machdep with what the unit's compiler says, on these fields:

| Field | Compared |
|---|---|
| `sizeof_short`, `sizeof_int`, `sizeof_long`, `sizeof_longlong`, `sizeof_ptr` | always |
| `alignof_short`, `alignof_int`, `alignof_long`, `alignof_longlong`, `alignof_ptr`, `alignof_double` | always |
| `sizeof_longdouble`, `alignof_longdouble` | always |
| `little_endian` | always (from `__BYTE_ORDER__`) |
| `char_is_unsigned` | always |
| `sizeof(enum { E1 = 1 })` | always |
| `wchar_t` (size and signedness) | always |

- A failed field fails Gate B_launch for the unit, and
  `framac-dialect.sh --probe` exits 1 with the line `dialect: <unit>: probe
  fails <field> (machdep <value>, compiler <value>)`.
- **`char` and enumerations with no flag.** The target's default is the
  compiler's, and stage 1 of the probe records it (columns `char` and
  `enum_size`). When no flag of the family occurs and the base machdep
  disagrees, the record takes the probe's value: the unit's `char` row has
  setting `unsigned` (or `signed`), or its `enums` row has setting
  `short` (from `enum_size` 1), with flags `-` and note `target default`;
  the generated machdep and `-enums=gcc-short-enums` follow. Two cases:
  the proxy `gcc_x86_32` pinned for 32-bit ARM
  (`frama-c-launch/SKILL.md:58-60`) has a signed `char` where ARM's is
  unsigned; and bare-metal ARM ABIs use short enumerations by default,
  with no flag. Both are corrected, and stage 2 then passes. An
  `enum_size` of 2, or `-`, is a layout Frama-C cannot express: the unit
  fails the probe. These two fields, and `std`, are the ones taken from
  the probe; every other disagreement fails.
- **A pinned proxy.** `--machdep=<name>` of `/cc` still pins the base.
  When the base is a proxy (the build's compiler targets another
  architecture), the probe compares the fields above and nothing else: a
  proxy passes when they agree. The `target` row is then `approx`, with the
  note `proxy <name>; not compared: floating-point formats, custom defines,
  max_align_t`. A real `--target=arm-none-eabi` or `-mabi=aapcs` build
  with the ARM proxy passes, with this row.
- **A contradicted base** (`-m32` under `gcc_x86_64`) fails the probe on
  `sizeof_long` and `sizeof_ptr`. The person chooses another base.
- **`machine-unmapped`.** A unit with a flag of this class is recorded in
  the onboarding package as carved out, with the flag as the reason. It is
  not verified under a model known to be wrong.

**The language standard.** The `std` family maps as follows. `c11`,
`gnu11`, `c1x`, `gnu1x` give Frama-C `-std=c11`; `c17`, `c18`, `gnu17`,
`gnu18` give `-std=c17`; `c23`, `c2x`, `gnu23`, `gnu2x` give `-std=c23`;
each `exact: yes`. The unit's row of `pp-args.tsv` holds the Frama-C
`-std` and also the unit's own `-std=` in `-cpp-extra-args`, last, so that
the preprocessor defines the build's `__STDC_VERSION__` and
`__STRICT_ANSI__`. Frama-C then warns under the key `pp:extra-args-std`
(`src/kernel/services/plugin_entry_points/kernel_log.ml:345`). The warning
is expected and stops nothing, so it is left as it is. `c89`,
`c90`, `gnu89`, `c99`, `gnu99` and their aliases
give `-std=c11`, `exact: approx`. Note: integer constants too large for
`long` have another type before C99, and `gnu89` gives `extern inline`
its GNU meaning (an inline-only definition). A function declared `extern
inline` in a unit of `gnu89` (or with `-fgnu89-inline`, a `flag` row of
the same class) is not banked: the definition that is linked may be
another one. **Without `-std`**, the setting is the probe's `std` column
(note `compiler default`), mapped by the same table: GCC 15's default is
`gnu23` (`__STDC_VERSION__` 202311, checked), Clang 21's is `gnu17`
(201710, checked). The unit's preprocessor gets that `-std=` appended as
if the build had written it, so the mapping is exact. Frama-C's own
default `c11` is never assumed.

This part has no decision for a person: the flag is in the recorded build,
the mapping is exact or the unit fails, and not applying it is wrong.

### 3.6 `defines` flags: ISO by default, wrap mode per function

1. **Every function is first verified in ISO mode.** A function with all
   its goals proved there is `VERIFIED` with no dialect mark.
2. **When wrap mode is licensed.** `verify.sh` may run a function
   (`-wp-fct=<f>`) with `-no-warn-signed-overflow` only when all of these hold;
   C-V16 checks each:
   - the effective `overflow` setting of its unit is `wrap`;
   - the probe record of the unit has `optimize` `no`. A `#pragma GCC
     optimize("no-wrapv")` or an `optimize` attribute could make the
     compiler treat the function as ISO. Ignoring the attribute
     `optimize("wrapv")` would be sound, but the scan does not tell them
     apart;
   - a person accepted wrap mode for the campaign (Q1). Version 1 has no
     class of `step3-decisions.md` for that acceptance, so the condition
     never holds in version 1 (`WRAP_MODE_RESERVED` of `cc-lint.sh`);
   - patch 0018 (§3.7) is in the tool that ran (§3.8), and the run passes
     its option `-rte-signed-div-guard`. This is a hard
     condition, with no alternative. Without the patch, wrap mode drops the
     guard of `INT_MIN / -1`, and a test of the function's text for `/` or
     `%` would miss an operator inside a macro (`DIV_ROUND_UP(a, b)`).
     Under the cc driver the tool identity is already the project's whole
     patch set (`bin/framac-identity.sh`), so a project without 0018 is one
     generated by an older auto-wp, and it stays in ISO mode, which is
     sound;
   - signed left shift needs no condition of its own. Under the option RTE
     also drops the overflow assertion of a signed `<<` (§1.3). GCC
     documents that it does not treat signed left shift as undefined. For
     Clang 21.1, `int f(int a, int n) { return a << n; }` compiles to a
     plain `shl` (no `nsw`) with and without `-fwrapv`, and
     `-fsanitize=shift` reports `0x40000000 << 1` without `-fwrapv` and is
     silent with it: with `-fwrapv`, Clang treats the shift as defined,
     like GCC. `dialect-flags.md` records this for the checked versions,
     and an unchecked version gives no wrap mode at all (§3.4);
   - **a function defined in a header.** When the definition of the
     function is not in the unit's own `.c` file (read by the definition
     rule of C-V11, step 2), every unit of the recorded database has the
     effective `overflow` setting `wrap`. A `static inline` function is
     compiled in every unit that includes its header; the record says
     which flags each unit has, not which units include the header, so the
     rule asks it of every unit.
3. **The run.** Every goal of the function is taken from the wrap-mode
   run: the values differ, so no goal of the ISO run is reused. The command
   line keeps `-wp-rte` and the division checks and adds
   `-rte-signed-div-guard`: it holds neither `-wp-no-rte` nor
   `-rte-no-div`, since the option of patch 0018 keeps the guard only
   while division checks are on. `-warn-left-shift-negative` stays on: the
   dialect licenses no other option.
4. **A function banked in wrap mode says so.** The `notes` cell of its
   verdict row holds `dialect: wrap`, its wrap-mode run has the log of
   §3.8, and `PREFIX-acsl/dialect-wraps.tsv` lists the signed operations
   whose ISO guard was not proved (§3.9).
5. **Callers are not affected.** A caller is verified in its own mode
   against the callee's contract, which is over mathematical integers.
6. **Without the record, no wrap mode.** A unit whose effective setting is
   not `wrap` is ISO only. Turning the option off by hand is refused by the
   linter (C-V16).

**The machine record of a header function.** The same holds for `machine`
rows. A verdict row and a catalogue row cover a function as compiled in
their `unit`. For a function defined in a header, when the units of the
recorded database have more than one machdep digest (or `-enums` value),
C-V16 asks one `VERIFIED` row of that function per distinct pair, each in a
unit that has it. Otherwise the claim would hold for one model and be read
for all.

The first use of wrap mode in a campaign needs a person (Q1). Once patch 0018 is in, the mapping adds no trust for `+`,
`-`, `*`, unary minus and the division guard: the flag is the build's, and
the option means the same thing.

### 3.7 Patch 0018: a new option keeps the division guard

Patch `0018-rte-signed-div-guard.patch` to `plugins/rte/src/options.ml`,
`options.mli` and `visit.ml` (numbers: 0016 is the overflow builtins, 0017
the empty-template `asm` patch of `compiler-level-trust.md`; the two touch
other files). It adds the RTE option `-rte-signed-div-guard`, off by
default (`Options.SignedDivGuard`, a `False` parameter beside `-rte-div`),
and the condition of the signed division and modulo guard (`visit.ml:233`)
becomes:

```
(self#do_signed_overflow ()
 || self#do_div_mod () && Options.SignedDivGuard.get ())
&& Cil.isSigned kind
```

No stock option changes its effect (Q4): without `-rte-signed-div-guard`
the guard is generated exactly as by stock 34.0. A wrap-mode run passes
it (§3.6 (3)), `bin/cc-run-options.txt` allows it, and C-V16 (c) requires
it in a wrap record. A Frama-C without the patch rejects the option as
unknown, so a wrap run on an unpatched tool stops instead of dropping the
guard.

- **Reason.** No flag of the table defines `INT_MIN / -1`. On the common
  targets it traps (§1.3).
- **Effect.** With the option, in wrap mode with division checks on, the
  guard is still a goal. In ISO mode nothing changes: the guard was already
  generated there, with or without `-rte-no-div` and with or without the
  option. In wrap mode with `-rte-no-div` nothing changes either (no
  guard), which is why §3.6 refuses that option. Without the option,
  nothing changes anywhere.
- **Measured on Frama-C 32.1** (the host's build; the stock behaviour the
  patch keeps): `int f(int a, int b) { return a / b; }` under `requires b
  != 0`, and the same for `%`: by default the `signed_overflow` guard is a
  goal, unproved; with `-rte-no-div` it is still generated; with
  `-no-warn-signed-overflow` no guard is generated for `/` or `%` (only
  `division_by_zero`). The 34.0 source has the same condition
  (`plugins/rte/src/visit.ml:233`).
- **The alarm is the same** `Alarms.Overflow (Signed, …, Upper_bound)` on
  the `Div` expression (`rte.ml:230`), so a `%` is covered as today and
  WP names the goal as today.
- **The per-function status.** With the option, the guard is produced
  under either generator. When only `-rte-div` is on, `Generator.Div_mod`
  is marked computed and `Generator.Signed_overflow` is not (`visit.ml:37`,
  `:52`, `:459-489`). A later request of signed overflow checks on the same
  function then visits it again and generates the guard a second time;
  `Alarms.register` keeps one annotation for an alarm already registered
  at the statement (`src/kernel/services/ast_data/alarms.ml:716-728`).
  Expected, and covered by SDK test 21.
- **Stock oracles.** No stock test passes `-rte-signed-div-guard`, so no
  stock oracle changes.
- The patch follows the patch set's rules (header, reproducer, README row,
  upstream draft `design/frama-c-upstream/0018.md`). The draft argues it as
  a report: the help of `-warn-signed-overflow` says "signed operations
  that overflow", and turning it off silently drops a check for an
  operation that no compiler flag makes wrap. It proposes the option as
  carried, and, as the alternative upstream may prefer, the guard
  regardless of the option.

### 3.8 The recipe log: what the linter reads

C-V16 and C-V17 read the recipe log as the other rules of the series do.
They add no line to it. The shared definitions, whose normative home is
`overlay-ledgers.md`:

- **The call record.** `frama-c-run: <JSON array>`, one per Frama-C call,
  written by `bin/cc-insert.sh run` (introduced by
  `preprocessed-overlay.md` §3.2), program name first, the source last.
  It holds the parsing options of the unit's row of `pp-args.tsv`
  (`-machdep`, `-enums`, `-std`, `-cpp-extra-args`) and the analysis
  options `verify.sh` chose. A `cc-unit:` line before it names the unit.
- **The WP report.** The report of a recipe log `L` is the
  `-wp-report-json` file named after `L` (for an `evidence` cell, the part
  before `#`) with its last extension replaced by `.wp.json`; a missing report fails the rule that needs it; nothing
  under `probes/` counts (introduced by `wp-allocation-freshness.md`).
  Since one log has one report, each WP call writes its own log.

What this specification fixes on top:

- **Which logs.** The recipe log of a catalogue row is the file its
  `evidence` cell names (`PREFIX-acsl/logs/T<n>.log`): the ISO-mode run.
  The wrap-mode run of a function `<f>` of that row has its own log,
  `<L>.wrap.<f>.log` beside it (with `<L>` the evidence path, the part before `#`, without its
  last extension), and so its own report `<L>.wrap.<f>.wp.json`. **Each
  wrap log is a recipe log of the catalogue row, as the evidence log is**:
  it is written by `cc-insert.sh run` and starts, like every recipe log,
  with a `cc-unit:` line and, for a unit with insertions, an `i-overlay:`
  line; every rule that binds a recipe log of a banked row (C-V13,
  C-V14, C-V15, C-V18 and the
  overlay gate of `preprocessed-overlay.md`) reads the evidence log and
  each wrap log of the row. C-V16 and
  C-V17 key on catalogue rows `PROVEN` or `CONFORMS` whose unit is not
  `-`, and on the `verdicts.tsv` rows that name them in `SA#`. A
  `VERIFIED` row that bears no catalogue id proves nothing the evaluation
  can cite and is not checked (C-V7 already counts such rows).
- **What C-V16 compares in a call record.** Exactly one `-machdep`, at
  most one `-enums`, at most one of `-warn-signed-overflow` and
  `-no-warn-signed-overflow`, and no `-then`, `-then-on`, `-then-last` or
  `-then-replace` (after them, the options read are not those of the
  run). The refusals of §3.11 (c), (d) are a positive list: any other
  option, `-no-asm-contracts` and `-kernel-warn-key` included, is not this
  rule's business.
- **The tool.** Whether patch 0018 was in the Frama-C that ran is read
  from `toe.json` `tool_identity`, the line of `bin/framac-identity.sh`
  that DONE re-establishes (`overlay-ledgers.md`, DONE; `toe-profile.md`),
  compared with the project's `frama-c-patches/` (§3.11 (e)).
- **Same text.** The ISO run and the wrap run of one function read the same
  annotated text: C-V17 compares the `src-sha256` of their `cc-unit:`
  lines, which `preprocessed-overlay.md` §3.2 defines (the sha256 of the
  canonical form of the source the call reads). A wrap log whose
  `src-sha256` differs from its ISO log's fails C-V17.
- The proof recipes the evaluator re-runs (`toe.json` `oracles.wp`,
  `cc7-sl/references/toe-profile.md`) are the same `verify.sh` lines,
  with the same `pp-args.tsv` row and per-function mode: `verify.sh` reads
  the mode from `dialect.tsv`, never from its caller.

### 3.9 The list of wraps

`bin/framac-dialect.sh --wraps PREFIX <unit> <function> <report>` writes
the lines of one function into `PREFIX-acsl/dialect-wraps.tsv`. `<report>`
is the WP report of the ISO-mode log of the function's catalogue row
(§3.8). WP writes one record per goal with `goal`, `property`, `file`,
`line`, `function`, `passed` and `verdict`
(`plugins/wp/src/register.ml:290-333`).

```
unit	function	goal	line	verdict
```

A line is a record of the report whose `function` is the function, whose
`property` holds `rte_signed_overflow`, and whose `passed` is false. The
file is written by this script only, and C-V17 recomputes it.

**Who reads it.** These are the places where the code relies on the flag,
or where it overflows without meaning to; only a reader of the code can
tell which. The disjoint monitor of the unit reads the list and writes one
disposition per line in `PREFIX-acsl/dialect-wraps-review.tsv` (`unit`,
`function`, `goal`, `disposition`): `relied-on`, or `finding` with the
entry of `PREFIX-found-issues.md`. A function with a line that has no
disposition is not banked in wrap mode (C-V17).

**The catalogue says so.** For a catalogue row whose functions include one
banked in wrap mode, the linter prints `INFO C-V17 catalogue <id>: proved
under dialect wrap (<n> operations)`, as C-V11 prints "proved under", and
the ETR lists these rows in the section that `step3-decisions.md` Q4
names.

### 3.10 `defines-unmapped`, `machine-unmapped` and `unknown` flags

- Each distinct flag of these classes in a unit of the scope is one line of
  the onboarding package (§1 of the template, a new item *Dialect*) and of
  the scope statement the evaluation reads.
- `bin/cc-lint.sh --state` prints `dialect: <m> machine, <d> defines, <u>
  unmapped, <c> carved out, <k> unknown` and `dialect-flags: <flag> … |
  none` (the distinct flags of classes `machine`, `defines`,
  `defines-unmapped`, `machine-unmapped`, `language` of the scope).
- **`unknown` blocks the unit under the cc driver.** A catalogue row of a
  unit with an `unknown` row is not `PROVEN` or `CONFORMS` (C-V16 FAIL),
  until the flag has a row in the shipped table or the unit is carved out.
  Under `/rmf`, `/fips` and `/ebios` an `unknown` flag is a WARN of the
  onboarding, and the scope statement carries, per unit, the sentence
  "The proof of `<unit>` does not cover the effect of `<flag>` on the
  meaning of the code." A count is not enough.
- No proposal is created for these flags by default: there is nothing to
  accept, only something to know.
- **When a campaign relies on an unmapped behaviour** (a `defines-unmapped`
  flag: an object at address 0, wrapping pointer arithmetic, a type-punned
  access), it writes a proposal of class `trust` for a row of kind
  `compiler` (`step3-decisions.md` §3.2), and the clause that uses it is an
  `//@ admit` that cites the row. The row's statement has this form:
  "Under `<flag>`, `<compiler>` from `<version>` gives `<construct>` at
  `<file>`, function `<function>`, this meaning: `<meaning>`. Source:
  `<section of the compiler's manual>`." The flag is the row's subject, so
  C-V16 (h) can tell such a row: **a row of `tcb.tsv` whose statement
  names a flag of the table of a class other than `neutral` and
  `preprocess` is of kind `compiler`**, and so person-only (C-V12). A
  `machine-unmapped` flag is never such a row: a wrong machine model is
  not a fact a row can add; the unit is carved out.
- **What is not a row.** Wrap mode for a `defines` flag with patch 0018 is
  exact and needs no row (§3.6). Without the patch, no statement about
  `INT_MIN / -1` is ever trusted: the function stays in ISO mode, where the
  guard is a goal like any other (§3.6 (2)). The `approx` rows of the
  `target` and `std` families (a pinned proxy, a standard before C11) are
  limits that the scope statement names; a proof never rests on them
  through an option, so they are not trust a row could carry.

### 3.11 The linter

| Rule | Checks | Severity |
|---|---|---|
| C-V16 | (a) `dialect-db.json` exists, and `dialect.tsv` equals what `framac-dialect.sh` computes from it, the shipped table and `dialect-probe.tsv`; each machdep file under `PREFIX-acsl/machdep/` equals what the script computes, and its name is its digest; the unit's row of `pp-args.tsv` holds that machdep path, the `-enums` and `-std` of the record. (b) For each catalogue row `PROVEN` or `CONFORMS` with a unit, and each verdict row naming it: the ISO log (the row's evidence) has a `frama-c-run:` record whose `cc-unit:` is the unit; when the verdict row says `dialect: wrap`, the wrap log `<L>.wrap.<f>.log` exists and has one such record with `-wp-fct=<f>`. In every such record, the parsing options (the elements `cc-insert.sh run` takes from the unit's row of `pp-args.tsv`) hold the unit's machdep path as the one `-machdep`, and the unit's `-enums` and `-std`; and the record has no `-then*`. (c) A record holds `-no-warn-signed-overflow` only in a wrap log, and a wrap log has it; every condition of §3.6 (2) holds for the current record (in version 1 the condition of a person's acceptance never holds, Q1); a wrap record has `-wp-rte` and `-rte-signed-div-guard`, and neither `-wp-no-rte` nor `-rte-no-div`. (d) No banked record holds `-no-warn-left-shift-negative`. C-V16 sets and refuses only these dialect-implied options. Which other analysis options a banked call may hold (`-rte-*`, the other `-warn-*` and `-no-warn-*`, `-no-asm-contracts`, `-kernel-warn-key`) is decided by the exact-name allow-list `templates/c/tools/bin/cc-run-options.txt` of `preprocessed-overlay.md` §3.2, which `cc-insert.sh run` and C-V18 apply. (e) The patch condition, for every wrap record: the suffix of `toe.json` `tool_identity` equals the first 12 hex digits of the patch-set digest the linter computes from the project's `frama-c-patches/` (the rule of `framac-identity.sh`), and that directory holds a file named `0018-rte-signed-div-guard.patch` that `apply.sh` applies. The content is bound by the patch-set digest; the linter holds no copy of it. (f) The unit has no row of class `unknown` (an argument in no row of the table, or an unread response file), its probe is `pass`, and it is not carved out (a `machine-unmapped` row). An `unknown` setting of the `overflow` family is not such a row: it only refuses wrap mode, through (c). (g) The header-function rules of §3.6. (h) A row of `tcb.tsv` whose statement names a flag of the table of a class other than `neutral` and `preprocess` has kind `compiler`. (i) A function declared `extern inline` in a unit whose standard is `gnu89` (or that has `-fgnu89-inline`) is not banked: GCC compiles the unit's body nowhere, and the callers link another definition | FAIL |
| C-V17 | `dialect-wraps.tsv` equals what `framac-dialect.sh --wraps` computes from the WP reports of the ISO logs of the wrap-mode functions; each such report exists (the shared rule: a missing report fails); the `src-sha256` of the ISO log's `cc-unit:` line equals the wrap log's; every line has a disposition in `dialect-wraps-review.tsv`; every line names a function with the mark. Prints the `INFO` line of §3.9 | FAIL |

**Migration.** A campaign onboarded before this change has no
`dialect-db.json`. When the overlay has a banked row, the linter then
prints one line, `WARN C-V16 no recorded database
(PREFIX-acsl/dialect-db.json): no dialect record; the build's flags are not
checked; run bin/framac-dialect.sh PREFIX at onboarding` (the two texts of
round 3 joined), and nothing else for C-V16 and C-V17, as `configuration-requirements.md` (test 11) does for its
rule. Every other output is unchanged. Running `framac-dialect.sh` turns
the rules on.

**The other drivers.** The record and the probe are written for `/rmf`,
`/fips` and `/ebios` too (same onboarding). No rule of theirs polices wrap
mode, so **wrap mode is not available there**: their `verify.sh` runs ISO
mode only, until a check exists in `bin/framac-monitor-check.sh` or a
linter of theirs. The machine part (generated machdep, probe, carve-out)
applies to them as it does to `cc`.

### 3.12 K5 and the evaluation

- `obligation-kinds.md`, K5: one sentence is added, and the rest of K5
  is kept as it is (including the sentence of
  `configuration-requirements.md` that a K5 row is never about a runtime
  object). The added sentence: the configuration of a proof is the
  `-cpp-extra-args` and the dialect of its unit; the dialect is the
  unit's rows of `dialect.tsv`, which the `-machdep` path (named by its
  digest), `-enums`, `-std` and the overflow mode of the call record
  carry, and which C-V16 compares; the catalogue row's `evidence` names
  the log, as today.
- `toe.json` gains the computed key `dialect_flags`, pasted from `--state`
  (`dialect-flags:`), a list of flag spellings. The ST author is kept from
  `PREFIX-acsl/` (`cc7-sl/SKILL.md`, §4, actor 2), so it does not read
  `dialect.tsv`: it reads this key, which holds flags and no proof detail,
  and the Security Target's description of the evaluated configuration
  names them. `cc7-sl/SKILL.md` (the ST author's upper bound) and
  `cc7-sl/references/toe-profile.md` (the key) say so.
- `toe.json` `oracles.gates` holds the probe check of §3.2.


## 4. Files touched

| File | Change |
|---|---|
| `templates/c/tools/bin/framac-dialect.sh` | new: the copy of the database, the record, the machdeps, `--probe`, `--probe --check`, `--wraps` |
| `templates/c/tools/bin/framac-onboard.sh` | the parse oracle uses the shell-word splitter of `framac-dialect.sh` |
| `templates/c/skills/frama-c-launch/references/dialect-flags.tsv`, `dialect-flags.md` | new |
| `templates/c/skills/frama-c-launch/SKILL.md`, `templates/c/skills/frama-c-launch/templates/onboarding-package.md`, `templates/c/skills/frama-c-launch/references/build-context.md` | deliverable 1 gains the dialect, the database copy and its digest; Gate B_launch runs the probe and fails a failed field or an ambiguous build; the *Dialect* item |
| the `verify.sh` the launch generates, and the prober's `pp-args.tsv` | per-unit machdep, `-enums`, `-std` in `pp-args.tsv`; per-function wrap mode, each wrap run in its own log `<L>.wrap.<f>.log` |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | the wrap-log name of §3.8, beside the shared call record and WP report; `dialect-db.json`, `dialect.tsv`, `dialect-probe.tsv`, `dialect-wraps.tsv`, `dialect-wraps-review.tsv`; C-V16, C-V17 |
| `templates/c/skills/model-acsl-sl/references/obligation-kinds.md` | K5 |
| `templates/common/tools/bin/cc-lint.sh` | C-V16, C-V17, the `dialect:` and `dialect-flags:` lines of `--state` |
| `templates/common/skills/cc7-sl/SKILL.md`, `references/toe-profile.md` | the ST author reads `dialect_flags`; the key; the probe oracle |
| `templates/c/tools/bin/cc-run-options.txt` | the option `-rte-signed-div-guard` |
| `templates/c/tools/frama-c-patches/` (`0018-rte-signed-div-guard.patch`, `apply.sh`, `README.md`), `templates/c/tools/bin/framac-identity.sh` (the patch is in the digest's file list by its `0*.patch` glob), `sdks/frama-c-sdk/tests/`, `design/frama-c-upstream/` | patch 0018 |
| `tests/` (level-1 tests and fixtures: databases, tables, records, logs, reports) | the tests of §6 |
| `templates/c/skills/time-loop/getting-better/20260719-1445-classA-storebloat-proving-twin.md` | the sentence that calls an alarm "kernel-semantics-benign" points to this rule |

One new script, `framac-dialect.sh`. The record, the probe and the machine
part are not specific to `cc`: `/rmf`, `/fips` and `/ebios` use the same
onboarding. Wrap mode and the linter rules are `cc`'s (§3.11).


## 5. Out of scope

- A wrapping model of pointer arithmetic.
- A Frama-C model of struct packing and bit-field layout options (the
  units are carved out).
- Floating-point flags (`-ffast-math`, `-frounding-math`): they are
  `unknown` until someone gives them rows.
- Compilers other than GCC and Clang: their units are ISO only, and their
  machine part rests on the probe.
- Proving that the compiler implements its flags.
- Options that weaken other checks (`-rte-no-mem`, `-no-warn-invalid-bool`
  and the like). They are owned by the exact-name allow-list of analysis
  options of `preprocessed-overlay.md` §3.2
  (`templates/c/tools/bin/cc-run-options.txt`). This specification sets
  only the dialect-implied options (`-no-warn-signed-overflow` under a
  `wrap` setting) and refuses only those of §3.11 (c), (d).


## 6. Tests and acceptance criteria

Each can fail.

Level 1 (no Frama-C, no compiler: the probe record is a fixture), on a
temporary compilation database:

1. A unit with `-funsigned-char`: a `char` row `unsigned`; the generated
   machdep differs from the stock one in `char_is_unsigned` only, and its
   name is its digest.
2. A unit with `-m32` under a pinned `gcc_x86_64`, with a probe fixture
   that fails `sizeof_long sizeof_ptr`: `framac-dialect.sh --probe`
   (fixture mode) exits 1 and prints `dialect: <unit>: probe fails
   sizeof_long …`; the onboarding gate fails on that line.
3. A unit with `-fno-strict-overflow` and a GCC 15.2 compiler row: an
   `overflow` row `wrap` and a `pointer-overflow` row `wrap` of class
   `defines-unmapped`. With a GCC 7.5 compiler row: `overflow` `unknown`.
4. A unit with `-fsome-new-flag`, one with `-EB`, one with `-Xclang
   -fnative-half-type`: one `unknown` row each (the last holds both
   words). With `-O2 -Wall -g`: no row but the `compiler` row and the
   `std` row, which always exists to carry Frama-C's `-std` (note
   `compiler default` without a `-std` flag).
5. The three pairs, last wins: `-fwrapv -fno-wrapv` gives `iso`;
   `-funsigned-char -fsigned-char` gives `signed`; `-fshort-enums
   -fno-short-enums` gives `int`; `-fwrapv -fstrict-overflow` gives `iso`.
   `-fwrapv -ftrapv` and `-ftrapv -fwrapv` give `unknown`; `-ftrapv`
   alone gives `trap`.
6. A database with `command` (with a quoted `-DNAME="a b"`) and one with
   `arguments` for the same unit give the same record. A response file is
   expanded; an unreadable one gives an `unknown` row. Two entries for one
   file that differ in `-fwrapv` make the script exit 1.
7. A pinned `gcc_x86_32` proxy with a probe-record fixture of an ARM
   compiler (`char` `unsigned`, `enum_size` `4`, stage 2 `pass`): the
   generated machdep has `char_is_unsigned: true`, the `char` row says
   `target default`, the `target` row is `approx` with its note. The same
   with `enum_size` `1` (bare-metal ARM): the `enums` row is `short` with
   `target default`, and `pp-args.tsv` holds `-enums=gcc-short-enums`.
   With `enum_size` `2`: the unit fails. A fixture with `std` `gnu23` and
   no `-std` flag gives Frama-C `-std=c23` and `-std=gnu23` last in
   `-cpp-extra-args`, `exact: yes`. A fixture with `probe` `error …`
   fails the onboarding gate.
8. C-V16 (b), (c), (d): a `frama-c-run:` record with
   `-no-warn-signed-overflow` for a unit whose setting is `iso` fails; for
   a unit with `wrap` and a verdict row without `dialect: wrap` fails; in
   the ISO log rather than a wrap log fails; in a wrap log, with the mark
   and every other condition, fails in version 1 (the reserve of Q1, with
   its own message) and passes in a copy of the linter whose reserve is
   lifted (`WRAP_MODE_RESERVED = False`), as the tests of the reserved
   kind `allocator` do. A wrap record without `-rte-signed-div-guard`
   fails. The same with the probe's `optimize`
   `yes` fails. A wrap record with `-rte-no-div`, or without `-wp-rte`,
   fails. A record with a second `-machdep`, or with `-then`, fails. A
   record with `-no-warn-left-shift-negative` fails; one with
   `-warn-unsigned-overflow`, `-no-asm-contracts` or
   `-kernel-warn-key=typing:implicit-function-declaration=error` passes.
   After a change of the record that changes the unit's machdep digest,
   the old record fails.
9. C-V16 (a): a hand-edited `dialect.tsv` fails; a machdep yaml edited by
   one field fails; a `pp-args.tsv` row with another `-machdep` fails; a
   missing `dialect-db.json` prints the line of §3.11. C-V16 (h): a `tcb.tsv`
   row of kind `other` whose statement names `-fwrapv-pointer` fails; of
   kind `compiler`, passes C-V16 (C-V12 then asks the person).
10. C-V16 (e): with a project whose `frama-c-patches/` lacks patch 0018,
    every wrap record fails: a function with `/`, a function with no `/`
    or `%` in its text, and a function whose only division is inside a
    macro (`#define DIV(a, b) ((a) / (b))`). With the patch and a matching
    `toe.json` `tool_identity`, the three pass; with the patch and an
    identity of another digest, they fail (all with the reserve lifted, as
    in test 8). A Clang 21.1 unit with `-fwrapv`
    and a function with `<<` passes; a Clang 18 unit with `-fwrapv` has the
    `overflow` setting `unknown`, and its wrap record fails, while the same
    unit without a `wrap` spelling has the setting `iso` and no `unknown`
    row.
11. C-V16 (g): a function defined in a header, banked in wrap mode, in a
    database where another unit's setting is `iso`, fails. A header
    function in a database with two machdep digests and one verdict row
    fails; with one row per digest passes.
12. C-V16 (f): a `PROVEN` row of a unit with an `unknown` row fails. A
    `PROVEN` row of a unit with `-fwrapv -ftrapv` (setting `unknown`, no
    `unknown` row) banked in ISO mode passes; the same with a wrap record
    fails (c).
13. C-V17: a wrap-mode function with no line in `dialect-wraps.tsv`
    fails; a list with one line where the ISO report has three fails; a
    line with no disposition fails; a missing `<L>.wp.json` fails; an ISO
    log whose `cc-unit:` `src-sha256` differs from the wrap log's fails. The `INFO` line is printed for a
    catalogue row with a wrap-mode function.
14. Migration: a layout with no `dialect-db.json` prints exactly the one
    WARN line, and every other line of the linter's output is unchanged.
15. The table has no duplicate key (spelling, family): `-fno-strict-overflow`
    and `-fstrict-overflow` each have one row per family. Every row has a
    reason and a source in `dialect-flags.md`, and every spelling of §3.3
    is a row.

Frama-C SDK tests (where Frama-C may run):

16. `char c = -1; //@ assert c < 0;`: proved under the stock machdep,
    unproved under the generated one with `char_is_unsigned: true`. The
    reverse for `c == 255`.
17. `enum e { A = 1 }; //@ assert sizeof(enum e) == 1;`: unproved without
    `-enums=gcc-short-enums`, proved with it. `//@ assert sizeof(wchar_t)
    == 2;` and `//@ assert (wchar_t)-1 > 0;`: proved under the machdep
    generated for `-fshort-wchar`, unproved under the stock one; the
    `__WCHAR_MAX__` of the preprocessed unit is `0xffff`.
18. A saturation test that relies on a wrapping `int` addition (invented):
    one RTE goal unproved in ISO mode; every goal proved in wrap mode; the
    `\false` twin unproved in both.
19. `int f(int a, int b) { return a / b; }` with `requires b != 0`: in wrap
    mode without `-rte-signed-div-guard` (stock behaviour) no overflow
    guard is generated; with it (patch 0018) the guard is generated and is
    unproved; with `requires a > INT_MIN || b !=
    -1` it is proved. The same three for `a % b`.
20. Test 19 in ISO mode, with and without `-rte-no-div`: the guard is
    generated in both, with and without `-rte-signed-div-guard`, and the
    goal list is the same with and without it. In wrap mode with
    `-rte-no-div`: no guard, with and without it.
21. A run that annotates with `-rte-div` only (under
    `-no-warn-signed-overflow -rte-signed-div-guard`) and then asks signed
    overflow checks on the same function: one guard annotation, not two.
22. A function that is correct only if an addition does **not** wrap (a
    bound that the wrapped value breaks): unproved in wrap mode. This is
    the check that wrap mode still catches a wrap that matters.

Compiler checks (where GCC and Clang exist; the probe itself):

23. `--probe` on a unit with `-funsigned-char` passes; on the same unit
    with a generated machdep edited back to `false` fails on
    `char_is_unsigned`. With `-m32` under `gcc_x86_64` it fails on
    `sizeof_long`.


## 7. Questions, answered

The questions were answered on 2026-12-28 under the maintainer's rigor
guidance ("maximize rigor"); the maintainer may revise. Each answer is
recorded after the question.

- **Q1. Who allows wrap mode?** Proposed: the loop, when §3.6 (2) holds,
  with the mark, the list and the dispositions of §3.9. src put the
  question to the person because nothing said the loop could. A stricter
  form is a future option: version 1 of `step3-decisions.md` has no class
  `method` (its Q7 parks it); if that class is added, wrap mode would be
  one proposal per campaign named `dialect-wrap`, which the person accepts
  once. Answer "loop": wrap mode is used as soon as §3.6 (2) holds, and
  the person sees it in the ETR (§3.9). Answer "person": wrap mode waits
  for the class `method`, and until then every function stays in ISO
  mode, which is sound and leaves its wrap goals open.
  **Answer: "person"** (answered under the maintainer's rigor guidance;
  the maintainer may revise). Version 1 of `step3-decisions.md` has no
  class `method`, and this change does not add it: every function stays
  in ISO mode until that class exists. The record and every check of wrap
  mode are implemented, so that wrap mode is ready but gated: the constant
  `WRAP_MODE_RESERVED` of `cc-lint.sh` makes C-V16 (c) fail every wrap
  record with "wrap mode waits for a person's acceptance", and the level-1
  tests lift it in a copy of the linter to test the other conditions. A
  function whose proof needs the build's wrapping stays `OPEN`, its
  guards listed by `--wraps`.
- **Q2. Per function, or per unit?** src recommends the narrowest use. Per
  function keeps ISO's checks wherever the code does not need the flag, at
  the price of a second run for those functions. Per unit is simpler and
  matches the build exactly. Proposed: per function.
  **Answer: per function, as proposed** (answered under the maintainer's
  rigor guidance; the maintainer may revise). It applies once wrap mode is
  allowed (Q1).
- **Q3. `unknown` as a failure.** Decided here: FAIL under the cc driver,
  WARN with the scope sentence elsewhere (§3.10). A real kernel build has
  dozens of `-f` and `-m` flags, so the first table must be seeded wide,
  from the flags of the build systems auto-wp has met. If the table update
  is too slow for a running campaign, the alternative is a campaign-local
  table whose every row is accepted by a person (an `H10.<n>` proposal).
  Is that wanted?
  **Answer: as decided** (answered under the maintainer's rigor guidance;
  the maintainer may revise). The table is seeded wide from the flags of
  the build systems that auto-wp's skills and references describe (a Linux
  kernel build for x86 and ARM, autotools and CMake libraries, Zephyr for
  Cortex-M, Clang's driver), never from a campaign; `dialect-flags.md`
  lists the flags deliberately left without a row. A campaign-local row
  would be accepted only through an `H10.<n>` proposal decided by a
  person; the classes of version 1 of `step3-decisions.md` (`trust`, a
  `tcb.tsv` row of a person-only kind; `configuration`) cannot carry a row
  of the table without a new class or a new meaning, so the campaign-local
  table is **future work** and not implemented.
- **Q4. Patch 0018 changes a stock option's effect.** Is that acceptable in
  the SDK, or should the guard be a new option that `verify.sh` sets? A new
  option is not upstreamable as a fix.
  **Answer: a new option** (answered under the maintainer's rigor
  guidance; the maintainer may revise). No stock option changes its
  effect: patch 0018 adds `-rte-signed-div-guard`, which a wrap-mode run
  sets (§3.7 is rewritten for it). The Frama-C behaviour this spec depends
  on was measured on Frama-C 32.1 on the host; the patch targets the SDK's
  34.0 (§9 says what was built and run).
- **Q5. Shifts and Clang: answered.** Under the option, RTE also drops the
  overflow assertion of a signed left shift. GCC documents that it does not
  treat signed left shift as undefined. Clang 21.1 with `-fwrapv` emits a
  plain `shl` and its shift sanitizer is silent (checked, §3.6 (2)), so it
  treats the shift as defined too. The mapping is exact for both checked
  compilers, and an unchecked Clang version gets no wrap mode. A later
  Clang is added to `dialect-flags.md` after the same two checks.
- **Q6. Where does the record live for the other drivers?** `PREFIX-acsl/`
  is the overlay of every C driver; the path is proposed for all.
  **Answer: `PREFIX-acsl/` for every C driver** (answered under the
  maintainer's rigor guidance; the maintainer may revise).
- **Q7. `make_machdep.py` for the base.** Should the onboarding offer it to
  the person who pins a proxy, so that the base machdep is the target's own
  and the `target` row becomes `exact`?
  **Answer: yes** (answered under the maintainer's rigor guidance; the
  maintainer may revise). The onboarding offers `make_machdep.py` to the
  person who pins a proxy, and the person decides; the onboarding package
  records the decision (`frama-c-launch/SKILL.md`, the *Dialect* item).


## 8. Revision history

- **Round 1 (2026-12-26).** §1.1 rewritten in general terms, with an
  invented example; the Summary no longer states a property of the code
  under evaluation. The record holds effective settings per family,
  computed left to right, with the compiler from a probe; negative
  spellings added; `-ftrapv` mixes are `unknown` (GCC and Clang differ).
  Every unclassified argument is `unknown`, and `unknown` blocks a unit
  under `cc`. New probe record (compile-time assertions with the unit's
  compiler) as the oracle of the generated machdep; machdep named by
  digest; per-flag fields and custom defines listed (`-fshort-wchar`);
  agreement with a pinned proxy defined, with the ARM `char` case. New
  classes `machine-unmapped`, `defines-unmapped`, `language`, `preprocess`;
  `-std` handled. Header functions. Without the patch, no wrap mode for a
  function with `/` or `%`; patch presence read from the tool identity;
  `-rte-no-div` and `-wp-no-rte` refused. Recipe-log lines defined.
  `dialect-wraps.tsv` written by a script from the ISO report, bound by
  digests, with dispositions. Patch numbered 0018, its condition written.
  Shifts under Clang. `-fno-delete-null-pointer-checks` reclassed. Optimize
  pragmas and attributes. Migration and the other drivers. Tests added.
  The ST author reads `toe.json`, not `dialect.tsv`. The `compiler` row
  form for an unmapped flag.
- **Round 1, coordinated changes (same day).** The linter reads the shared
  call record `frama-c-run:` and the shared WP report `<L>.wp.json`
  (`preprocessed-overlay.md`, `wp-allocation-freshness.md`); this spec adds no log line. A wrap run
  has its own log `<L>.wrap.<f>.log`. The machdep, `-enums` and `-std` are
  parsing options in `pp-args.tsv`. Patch presence is read from `toe.json`
  `tool_identity`. C-V16 (h): a `tcb.tsv` row about a dialect flag is of
  kind `compiler`. Q1's `method` form is a future option (no class
  `method` in version 1). K5 is extended by one sentence, and the rest is
  kept. Patch number 0018 confirmed. `-no-asm-contracts` and
  `-kernel-warn-key` explicitly allowed.
- **Round 2 (2026-12-26).** Wrap mode needs patch 0018, with no
  alternative: the lexical `/` and `%` test is gone, since a macro hides
  the operator. Q5 answered from a Clang 21.1 check (a signed `<<` is
  defined under `-fwrapv`), so the `<<` condition is gone. The probe has two
  stages; stage 1 records `char`, `enum_size` and `std` in new columns of
  `dialect-probe.tsv`, from which the record and the machdep are computed,
  so the linter can recompute them. Bare-metal short enumerations and the
  compiler's default standard (GCC 15: `gnu23`) are taken from the probe.
  The probe measures alignment by struct offset, `wchar_t` by
  `__WCHAR_TYPE__`, runs in the entry's directory, and has a value
  `error`. An `unknown` overflow setting only refuses wrap mode; only an
  `unknown` row blocks a unit, and the compiler-version clause applies only
  to a `wrap` spelling. The table's key is (spelling, family). The
  `pp-args.tsv` options are written as one element. The stale requests to
  `preprocessed-overlay.md` (`-enums`, `src-sha256`) are removed, since
  that spec now has both. C-V16 (e) relies on the patch-set digest and
  the file name. §1.1 wording and test numbers fixed. The WP report of an
  `evidence` cell is named from the part before `#`.
- **Round 2, coordinated changes (same day).** The RTE and `-warn-*`
  options are owned by the analysis-option allow-list of
  `preprocessed-overlay.md` (§5 and C-V16 (d) point to it). The
  build-dialect spec sets only the dialect-implied options. Options are written in the
  one-element form (`-wp-fct=<f>`, `-kernel-warn-key=…`). The parsing
  options of a call are read from the unit's `pp-args.tsv` row.
- **Round 3 (2026-12-26).** The probe's checks are negative-size array
  typedefs, accepted under `-std=c89`/`c99` with `-pedantic-errors`, with a
  control compile so that a probe error is never read as a layout failure.
  Options are spelt in the one-element form throughout. §1.1 reflowed.
- **Round 3, coordinated changes (same day).** The machdep path in
  `pp-args.tsv` is `${ROOT}/PREFIX-acsl/machdep/<digest>.yaml` or
  absolute; dialect flags never go into `-cpp-extra-args`, except the
  unit's canonical `-std=`.
- **Round 3, consistency review.** The `pp:extra-args-std` warning is
  expected and left on (the analysis-option allow-list accepts only
  stricter warning statuses). C-V16 reads options in the one-element form
  only. The migration rule cites test 11 of `configuration-requirements.md`.
- **Consistency round 2.** The rules that read each wrap log as a recipe
  log of its row now name C-V13, C-V14 and C-V15 beside C-V18 and the
  overlay gate.
- **Maintainer decision.** Patch 0016 is cited by its number only.
- **Questions answered (2026-12-28).** The questions of §7 were answered
  under the maintainer's rigor guidance; the maintainer may revise. Q1
  "person": wrap mode waits for a person's acceptance; version 1 has no
  class `method`, so every function stays in ISO mode, and the wrap-mode
  checks are implemented and reserved (`WRAP_MODE_RESERVED`). Q2 per
  function. Q3 as decided; the table seeded wide from the build systems of
  the repository's skills and references; the campaign-local table is
  future work (no class of version 1 carries it). Q4 a new option: patch
  0018 adds `-rte-signed-div-guard`, §3.7 rewritten, §3.6 and C-V16 (c)
  require it. Q6 `PREFIX-acsl/` for every C driver. Q7 yes, the person
  decides. Test 4 keeps the `std` row; tests 8, 10, 19 to 21 follow the
  reserve and the option. The two texts of the missing database are one
  line. C-V16 (f) also blocks a failed probe and a carved-out unit; C-V16
  (i) added. §9 records the implementation.
- **Implementation review, round 1.** A parse of the flags cannot be made
  complete, so the compiler is the authority (§3.2): the probe runs the
  build's exact command (`raw`, response files as written), the record's
  `char`, enumeration size, standard and overflow mode must equal the
  compiler's answers, and the probe row records the compiler's path, the
  digest of its `--version` and a digest of the row. The words of `-Wp,`,
  `-Xpreprocessor` and `-Xclang` are read (§3.3); a nested response file is
  read relative to the entry's directory (§3.1). The optimize mark fails
  closed on any `optimize` identifier of the build's `-E`. The probe
  refuses an environment that changes the compiler. `-pthread` carries
  `-D_REENTRANT`; the `-g` rows are the documented forms. C-V16 compares
  the `-machdep` path resolved and reads the `PATCHES` list of `apply.sh`.
- **Implementation review, round 2.** The probe removes `--output` too,
  runs each command with the tree read-only (bwrap) and fails on any write
  into the entry's directory; an empty `-dM -E` answer is an error. The
  optimize mark lexes nothing: any `optimize` token of the `-E` output
  marks the unit. C-V16 refuses a fixture row whatever the environment;
  `--check` takes no compiler path from the committed row.
- **Implementation review, round 3.** An identified GCC or Clang that
  cannot answer the overflow question is a probe error. Without bwrap the
  probe refuses under the cc driver and warns under the others, where the
  comparison is recursive and covers the directories the command names.
  The skill says the probe runs without network.


## 9. Implementation notes (version 1, 2026-12-28)

What the implementation decided where the text above left a choice, and
where it departs from it.

- **The base machdep** is copied to `PREFIX-acsl/machdep/base.yaml`, first
  line `# awp-base: <name> native|proxy` (`--base NAME|PATH [--proxy]`), so
  the linter recomputes the generated machdeps from committed files.
- **`dialect-db.json`** holds, beside `directory`, `file` and `arguments`,
  the key `unit` (the path relative to `source_dir`) by which the record and
  `pp-args.tsv` name it.
- **Matching.** An exact spelling wins, then the longest prefix; a `…`
  prefix needs a non-empty rest, and a rest that holds a comma matches only
  a prefix that holds one (`-Wp,` words are read one by one, §3.3).
- **The table** has, beyond §3.3, rows for `-fplan9-extensions`,
  `-fno-isolate-erroneous-paths-dereference`, `-mthumb`, `-marm`,
  `-mbig-endian` and `-mlittle-endian`. `-mlong-double-*` is `exact`
  `approx`: the machdep gets the size and alignment, and the `__LDBL_*`
  macros of the base are kept. Floating-point, sanitizer, `-x`, an `-Xclang` argument in no row,
  `-specs`, `-EB`, `-EL`, `--sysroot` and `-ansi` are deliberately left
  `unknown` (`dialect-flags.md`).
- **The `std` row always exists**, with the note `compiler default` when no
  `-std` flag sets it: it carries Frama-C's `-std`. When the probe errors,
  the target-default `char` and `enums` rows are not written and the `std`
  row has the setting `-`, so a failed probe never shows as a carve-out.
- **`pp-args.tsv`.** `framac-dialect.sh` writes the `-machdep`, `-enums` and
  `-std` elements and the trailing `-std=` of `-cpp-extra-args` into each
  existing row; the prober writes the rest of the row as before.
- **The probe** compiles its checks at file scope with `__extension__`
  (`__extension__ typedef char probe_x[(expr == v) ? 1 : -1];`), measures
  alignment by the offset of a member after a `char`, and runs `-E` of the
  unit on the build's command for the optimize scan. It removes the output
  words (`-o`, `--output`, `-c`, `-M*` with their files, `-save-temps`, the
  dependency words of `-Wp,`): GCC 15 refuses a second `-o`, and
  `-Wp,-MD,x.d` writes `x.d` into the build directory. A word it does not
  know that writes is caught by the read-only tree and the before-and-after
  comparison, not by a longer list. A bare compiler name resolves only
  through `--compiler NAME=PATH`, never through `PATH`, and `--check` never
  reuses the path of the committed row. `--answers FILE` reads the compiler's answers from a JSON
  fixture instead of a compiler, only with `AWP_DIALECT_FIXTURE=1` (the
  level-1 tests); its rows have the path `fixture`, which C-V16 always
  refuses, so the tests of an accepted row run the host's compiler (and
  are skipped without one). The oracle `dialect-probe` is
  `bin/framac-dialect.sh --probe --check PREFIX`.
- **What the compiler cannot say.** The overflow mode is not a macro: GCC
  gives it in `-Q --help=common` (`-fno-strict-overflow` enables `-fwrapv`
  there), Clang in the `-cc1` line of `-###`; for another compiler the
  probe's column is `-` and the parse decides, an unclear case being
  `unknown`. A macro the build passes through `-Wp,-D` is checked against
  `-cpp-extra-args` by C-V16, not by the compiler.
- **C-V16 (f)** also blocks a unit whose probe is not `pass` and a
  carved-out unit; **C-V16 (i)** refuses a banked function declared `extern
  inline` in a unit of `gnu89` inline (`-std=gnu89`, `gnu90`,
  `-fgnu89-inline`).
- **The shared block.** The table reader, the matching, the record and the
  machdep computation are one text, `dialect_rules`, in
  `framac-dialect.sh` and `cc-lint.sh`; a test compares the two, as for
  the `run_rules` of `cc-insert.sh`.
- **Measured on Frama-C 32.1 (the host's build).** `char c = -1;` gives `c
  < 0` proved and `c == 255` unproved under `gcc_x86_64`, the reverse under
  the generated `char_is_unsigned: true` machdep; `sizeof(enum e) == 1` is
  proved only with `-enums gcc-short-enums`; the `-fshort-wchar` machdep
  proves `sizeof(wchar_t) == 2` and `(wchar_t)-1 > 0`, which the stock one
  does not, and `__WCHAR_MAX__` is `0xffff`; the division guards as in
  §3.7. `-std=c17 -cpp-extra-args=-std=gnu23` gives no warning on 32.1; the
  `pp:extra-args-std` warning is in the 34.0 source
  (`src/kernel/services/ast_queries/file.ml`).
- **Patch 0018** was built on a copy of a local 34.0 build (OCaml 4.14 with
  shims for the build only) and the SDK checks `dialect-16` to
  `dialect-22` and `dialect-0018-option` were run there outside the SDK
  container: all pass, and the checks that pass the option fail on the same
  build without the patch. The SDK itself (OCaml 5.4.1) was not built, its
  container suite was not run, and Frama-C's own test suite was not run.
- **Not implemented:** the campaign-local table (Q3, future work); wrap
  mode itself, which waits for the class `method` (Q1).
