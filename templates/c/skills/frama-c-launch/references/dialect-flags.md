# The dialect table: what each flag of a build does to the meaning of the C

`dialect-flags.tsv`, beside this file, classifies the arguments of a compile
command (`design/build-dialect.md` §3.3). `bin/framac-dialect.sh` reads it
to write the dialect record `PREFIX-acsl/dialect.tsv`, and rule C-V16 of
`bin/cc-lint.sh` reads it to recompute that record. This file gives the
reason and the source of each row.

## How a row is read

- **Key.** A row is keyed by (spelling, family). `-fno-strict-overflow` and
  `-fstrict-overflow` set two families each, so each has two rows.
- **Spelling.** An exact spelling, or a prefix: a spelling that ends in `=`
  (`-std=`, `-mabi=`) matches that text followed by any value; a spelling
  that ends in `…` (`-W…`, `-g…`, `-I…`) matches that text followed by a
  non-empty rest. The exact spelling wins, then the longest prefix. A rest
  that holds a comma matches only a prefix that holds one, so `-Wp,-DX=1`
  is not a warning option (`-W…`).
- **Words a compiler hands on are read.** The words of `-Wp,a,b,…` and the
  argument of `-Xpreprocessor` are preprocessor words, read one by one: a
  dependency option with its file (`-MD,x.d`) is neutral, a `-D` or `-U` is
  a `preprocess` row whose `frama_c` cell is `cpp:<word>` (the unit's row of
  `pp-args.tsv` must hold the word in `-cpp-extra-args`), any other word is
  read with this table (`-Wp,-funsigned-char` is the `char` row), and a path
  option (`-I`, `-include`) is `unknown`. The argument of `-Xclang` is read
  with this table; one in no row is `unknown`, with both words.
- **The parse is an early reading; the compiler is the authority.** The
  probe runs the build's exact command and compares the record with what the
  compiler answers (`char`, the size of an enumeration, the standard, the
  overflow mode, the fields of the machdep): a difference fails the unit
  (`design/build-dialect.md` §3.2, §9).
- **Arity.** `1` when the flag takes the next argument (`-o x.o`, `-I dir`).
  An argument in no row takes the next one when GCC or Clang does
  (`-x c`, `-Xclang <arg>`: the shared block's `DL_TAKES_ARG`); the pair is
  one `unknown` row.
- **`frama_c`.** What the row gives Frama-C: `field:<name>=<value>` sets a
  field of the generated machdep, `def:<name>=<value>` a custom define (written
  single-quoted), `opt:<option>` an option of the call; `-cpp-extra-args`
  for a preprocessing word, which the word table of
  `bin/cc-run-options.txt` then checks; `-` for nothing.
- **Every argument is classified.** An argument that is not the compiler, not
  the source file and in no row is `unknown`: under the cc driver it blocks
  the unit (C-V16 (f)), elsewhere it is a WARN of the onboarding with the
  scope sentence of `design/build-dialect.md` §3.10.

## Where the rows come from

The table was seeded wide from the flags of the build systems auto-wp has
met, as its skills and references describe them (`frama-c-launch/SKILL.md`,
`build-context.md`, `linux-profile.md`): a Linux kernel build (Kbuild, x86
and ARM), autotools libraries (dqlite and its dependencies), CMake libraries
(mbedtls), Zephyr's CMake for Cortex-M, and Clang's driver. The source of a
row is the compiler's manual; a row marked *checked* was compiled and run
with the two compilers named below. A campaign's discovery of a new flag
ends here: the flag is added with its reason, its source and a test, by a
change to auto-wp (`design/build-dialect.md` §3.3). A campaign-local table
is not part of version 1 (`design/build-dialect.md` Q3).

## Checked compilers

The reading of the wrapping flags (`-fwrapv`, `-fno-strict-overflow`, the
last spelling wins, `-ftrapv` mixed with a wrap spelling, a signed `<<` under
`-fwrapv`) was checked for these compilers. Under any other compiler or
version, a `wrap` setting is `unknown` (ISO mode only). The list is the
constant `DL_WRAP_CHECKED` of the shared block of `bin/framac-dialect.sh` and
`bin/cc-lint.sh`; a test compares the two. A later Clang is added after the
two checks of `design/build-dialect.md` Q5 (a plain `shl` for a signed `<<`
under `-fwrapv`, and `-fsanitize=shift` silent with it).

| Compiler | From | To |
|---|---|---|
| gcc | 8.0 | - |
| clang | 21.1 | 21.1 |

## Deliberately without a row

These stay `unknown` until a row is written with its reason, as
`design/build-dialect.md` §5 says of floating-point flags:

- `-Ofast`, `-ffast-math`, `-fno-math-errno`, `-funsafe-math-optimizations`,
  `-ffinite-math-only`, `-fno-trapping-math`, `-frounding-math`,
  `-fexcess-precision=`, `-ffp-contract=`: they change floating-point
  results.
- `-mno-sse`, `-mno-sse2`, `-mno-80387`, `-mno-fp-ret-in-387`, `-msoft-float`,
  `-mgeneral-regs-only`, `-mfloat-abi=`, `-mfpu=`, `-mfp16-format=`: they
  change how floating-point is evaluated or passed (on x86_64 without SSE,
  with excess precision). A kernel unit built with them is blocked under the
  cc driver until a row says how its (absent) floating-point code is read.
- `-fstrict-flex-arrays=`: it changes the value of `__builtin_object_size`.
- `-fsanitize=…`, `-fplugin=…`, `-specs=`, `--sysroot=`, `-ansi`,
  `-traditional`, `-EB`, `-EL`, `-x`, and an `-Xclang` argument in no row:
  each changes what is compiled or how, in a way no row states yet.
- A `-g` word that is not one of the documented forms listed below.

## The rows

| Flag | Family | Class | Reason | Source |
|---|---|---|---|---|
| `-funsigned-char` | char | machine | plain `char` is unsigned; Frama-C reads it from the machdep field | GCC 15 manual, *C Dialect Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (last spelling wins) |
| `-fno-signed-char` | char | machine | plain `char` is unsigned; Frama-C reads it from the machdep field | GCC 15 manual, *C Dialect Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (last spelling wins) |
| `-fsigned-char` | char | machine | plain `char` is signed | GCC 15 manual, *C Dialect Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (last spelling wins) |
| `-fno-unsigned-char` | char | machine | plain `char` is signed | GCC 15 manual, *C Dialect Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (last spelling wins) |
| `-fshort-enums` | enums | machine | an enumeration takes the smallest integer type that holds its values; Frama-C has the same rule under -enums=gcc-short-enums | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fno-short-enums` | enums | machine | the default: an enumeration is an int | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fshort-wchar` | wchar | machine | wchar_t is an unsigned short; the macros of <stddef.h> follow | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (the five macros, wint_t unchanged) |
| `-fno-short-wchar` | wchar | machine | the default wchar_t of the target | GCC 15 manual, *Code Gen Options* |
| `-m16` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *x86 Options* |
| `-m32` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *x86 Options* |
| `-mx32` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *x86 Options* |
| `-m64` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *x86 Options* |
| `-mabi=` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options*; GCC 15 manual, *AArch64 Options* |
| `--target=` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | Clang 21 command-line reference |
| `-march=` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *x86 Options*; GCC 15 manual, *ARM Options* |
| `-mcpu=` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options* |
| `-mthumb` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options* |
| `-marm` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options* |
| `-mbig-endian` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options* |
| `-mlittle-endian` | target | machine | selects the target, its ABI or its instruction set: the sizes, alignments and byte order are compared by the probe | GCC 15 manual, *ARM Options* |
| `-target` | target | machine | Clang's separate form of --target= | Clang 21 command-line reference |
| `-malign-double` | - | machine | double and long long are aligned on 8 bytes in structures | GCC 15 manual, *x86 Options*; the probe measures alignof_* by struct offset (§3.2) |
| `-mlong-double-64` | - | machine | the size of long double (x86_64 values; the probe checks them) | GCC 15 manual, *x86 Options* |
| `-mlong-double-80` | - | machine | the size of long double (x86_64 values; the probe checks them) | GCC 15 manual, *x86 Options* |
| `-mlong-double-128` | - | machine | the size of long double (x86_64 values; the probe checks them) | GCC 15 manual, *x86 Options* |
| `-fpack-struct` | - | machine-unmapped | no padding in structures: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fpack-struct=` | - | machine-unmapped | a maximum alignment of members: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-mms-bitfields` | - | machine-unmapped | the Microsoft layout of bit-fields: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-mno-ms-bitfields` | - | machine-unmapped | the layout of bit-fields named explicitly: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fms-extensions` | - | machine-unmapped | Microsoft extensions, among them anonymous structure members of a named type: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-funsigned-bitfields` | - | machine-unmapped | a plain bit-field is unsigned: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fsigned-bitfields` | - | machine-unmapped | a plain bit-field is signed, named explicitly: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fplan9-extensions` | - | machine-unmapped | the Plan 9 extensions of anonymous members: Frama-C has no option for it | GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fwrapv` | overflow | defines | signed +, -, * and unary minus wrap; Frama-C's counterpart is -no-warn-signed-overflow | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fno-strict-overflow` | overflow | defines | means -fwrapv -fwrapv-pointer in GCC from 8 and in Clang 21 | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fno-wrapv` | overflow | defines | signed overflow is undefined, as ISO | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fstrict-overflow` | overflow | defines | turns wrapping off in both compilers | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-ftrapv` | overflow | defines | signed overflow traps: an error either way, so ISO mode | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (GCC and Clang mix it with -fwrapv differently) |
| `-fno-trapv` | overflow | defines | clears -ftrapv | GCC 15 manual, *Code Gen Options* |
| `-fwrapv-pointer` | pointer-overflow | defines-unmapped | pointer arithmetic wraps | GCC 15 manual, *Code Gen Options* |
| `-fno-strict-overflow` | pointer-overflow | defines-unmapped | it also sets -fwrapv-pointer | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fno-wrapv-pointer` | pointer-overflow | defines | pointer overflow is undefined, as ISO | GCC 15 manual, *Code Gen Options* |
| `-fstrict-overflow` | pointer-overflow | defines | it also turns -fwrapv-pointer off | GCC 15 manual, *Code Gen Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) |
| `-fno-strict-aliasing` | - | defines-unmapped | an access through a pointer of another type is defined; WP's typed model keeps cells of different types apart | GCC 15 manual, *Optimize Options*; frama-c-launch/SKILL.md, *Memory-model selection* |
| `-fno-delete-null-pointer-checks` | - | defines-unmapped | address 0 may hold an object; WP takes the null pointer as invalid, so such an access is not provable (sound) | GCC 15 manual, *Optimize Options* |
| `-ftrivial-auto-var-init=` | - | defines-unmapped | uninitialised locals get a value | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Instrumentation Options* |
| `-fno-isolate-erroneous-paths-dereference` | - | defines-unmapped | a path with a null dereference is kept as written rather than turned into a trap | GCC 15 manual, *Optimize Options* |
| `-std=` | std | language | the language standard; mapped by §3.5 | GCC 15 manual, *C Dialect Options*; checked for build-dialect.md §1.3 (GCC 15.2.0, Clang 21.1.8) (the default standards) |
| `-fgnu89-inline` | - | language | extern inline has its GNU meaning (an inline-only definition) | GCC 15 manual, *C Dialect Options* |
| `-I` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-I…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-D` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-D…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-U` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-U…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-include` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-imacros` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-isystem` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-isystem…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-idirafter` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-idirafter…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-iquote` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-iquote…` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-nostdinc` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Directory Options* |
| `-undef` | - | preprocess | chooses headers and macros; carried in -cpp-extra-args under its word table | GCC 15 manual, *Preprocessor Options* |
| `-O` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-O0` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-O1` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-O2` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-O3` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-Os` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-Oz` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-Og` | - | neutral | an optimisation level: it changes no meaning of a defined program (-Ofast, which implies -ffast-math, has no row) | GCC 15 manual, *Optimize Options* |
| `-g` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-g0` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-g1` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-g2` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-g3` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggdb` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggdb0` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggdb1` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggdb2` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggdb3` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf-2` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf-3` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf-4` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf-5` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf32` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdwarf64` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gbtf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gctf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gctf0` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gctf1` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gctf2` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gvms` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gsplit-dwarf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-split-dwarf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gz` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gz=` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gcolumn-info` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-column-info` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gstatement-frontiers` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-statement-frontiers` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gvariable-location-views` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-variable-location-views` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ginline-points` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-inline-points` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gstrict-dwarf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-strict-dwarf` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gas-loc-support` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-as-loc-support` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gas-locview-support` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-as-locview-support` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gdescribe-dies` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-describe-dies` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-grecord-gcc-switches` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-record-gcc-switches` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gpubnames` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gno-pubnames` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-ggnu-pubnames` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gtoggle` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | GCC 15 manual, *Debugging Options* |
| `-gline-tables-only` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gline-directives-only` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gembed-source` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gno-embed-source` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gmodules` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gcodeview` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gfull` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gused` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-gno-inline-line-tables` | - | neutral | debugging information only (a -g form the manual documents; any other -g word has no row) | Clang 21 command-line reference |
| `-W…` | - | neutral | a warning option; a spelling with a comma (-Wp, -Wa, -Wl) is not this row; the words of -Wp, are read one by one as preprocessor words (a dependency file is neutral, a -D or -U is carried, any other word is read with this table) | GCC 15 manual, *Warning Options* |
| `-Wa,…` | - | neutral | an option of the assembler, which reads the compiler's output; inline asm is C-V14's | GCC 15 manual, *Overall Options* |
| `-Wl,…` | - | neutral | an option of the linker | GCC 15 manual, *Link Options* |
| `-w` | - | neutral | no warning | GCC 15 manual, *Warning Options* |
| `-pedantic` | - | neutral | diagnostics only | GCC 15 manual, *Warning Options* |
| `-pedantic-errors` | - | neutral | diagnostics only | GCC 15 manual, *Warning Options* |
| `-c` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-pipe` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-MD` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-MMD` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-MP` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-v` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-save-temps` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-nostdlib` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-nostartfiles` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-static` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-shared` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-rdynamic` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-pg` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-Qunused-arguments` | - | neutral | a driver, output or link option | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; GCC 15 manual, *Instrumentation Options* |
| `-pthread` | - | preprocess | links the thread library and defines `_REENTRANT` (shown with `-dM -E`): the -D is carried in -cpp-extra-args, and C-V16 checks that the unit's row of pp-args.tsv holds it | GCC 15 manual, *Overall Options*; GCC 15 manual, *Link Options*; checked with GCC 15.2.0 |
| `-o` | - | neutral | an output file or a dependency target | GCC 15 manual, *Overall Options*; GCC 15 manual, *Preprocessor Options* |
| `-MF` | - | neutral | an output file or a dependency target | GCC 15 manual, *Overall Options*; GCC 15 manual, *Preprocessor Options* |
| `-MT` | - | neutral | an output file or a dependency target | GCC 15 manual, *Overall Options*; GCC 15 manual, *Preprocessor Options* |
| `-MQ` | - | neutral | an output file or a dependency target | GCC 15 manual, *Overall Options*; GCC 15 manual, *Preprocessor Options* |
| `--param` | - | neutral | a tuning parameter of the optimiser | GCC 15 manual, *Optimize Options* |
| `--param=` | - | neutral | a tuning parameter of the optimiser | GCC 15 manual, *Optimize Options* |
| `-fstack-protector` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fstack-protector-strong` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fstack-protector-all` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fstack-protector-explicit` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fno-stack-protector` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fstack-clash-protection` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fno-stack-clash-protection` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fno-stack-check` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fcf-protection` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fcf-protection=` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fzero-call-used-regs=` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fpatchable-function-entry=` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fstack-usage` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fconserve-stack` | - | neutral | a hardening or instrumentation of the generated code that changes no result of a defined program | GCC 15 manual, *Instrumentation Options*; GCC 15 manual, *Code Gen Options* |
| `-fomit-frame-pointer` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-omit-frame-pointer` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-optimize-sibling-calls` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-jump-tables` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-inline` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-inline-functions-called-once` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-partial-inlining` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-ipa-cp-clone` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-ipa-sra` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-ipa-icf` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-reorder-blocks` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-reorder-functions` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-defer-pop` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-gcse` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-var-tracking-assignments` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-ffunction-sections` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fdata-sections` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-semantic-interposition` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-plt` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-functions` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-functions=` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-jumps` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-jumps=` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-loops` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-loops=` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-labels` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-falign-labels=` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fmin-function-alignment=` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-allow-store-data-races` | - | neutral | the optimiser invents no store; a sequential program has the same meaning | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-common` | - | neutral | where tentative definitions go at link time; no meaning inside a unit | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fcommon` | - | neutral | where tentative definitions go at link time; no meaning inside a unit | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-builtin` | - | neutral | a library call is not expanded inline; the library function has the same meaning | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-builtin-…` | - | neutral | a library call is not expanded inline; the library function has the same meaning | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-ffreestanding` | - | neutral | a freestanding environment (implies -fno-builtin); __STDC_HOSTED__ comes with the predefined macros the prober derives | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fno-tree-vectorize` | - | neutral | code generation or optimisation only | GCC 15 manual, *Optimize Options*; GCC 15 manual, *Code Gen Options*; GCC 15 manual, *C Dialect Options* |
| `-fPIC` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fpic` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fPIE` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fpie` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-PIC` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-pic` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-PIE` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-pie` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fvisibility=` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-ident` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fexceptions` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-exceptions` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fasynchronous-unwind-tables` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-asynchronous-unwind-tables` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-funwind-tables` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-unwind-tables` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fno-addrsig` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-faddrsig` | - | neutral | position independence, symbol visibility or unwind tables: object-file properties | GCC 15 manual, *Code Gen Options* |
| `-fmacro-prefix-map=` | - | neutral | rewrites the paths of __FILE__ or of debugging information; the strings are not read by a proof | GCC 15 manual, *Preprocessor Options* |
| `-ffile-prefix-map=` | - | neutral | rewrites the paths of __FILE__ or of debugging information; the strings are not read by a proof | GCC 15 manual, *Preprocessor Options* |
| `-fdebug-prefix-map=` | - | neutral | rewrites the paths of __FILE__ or of debugging information; the strings are not read by a proof | GCC 15 manual, *Preprocessor Options* |
| `-fdiagnostics-…` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-fno-diagnostics-…` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-fcolor-diagnostics` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-fno-color-diagnostics` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-fmessage-length=` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-ferror-limit=` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-fmacro-backtrace-limit=` | - | neutral | the form of the diagnostics | GCC 15 manual, *Diagnostic Message Formatting Options*; Clang 21 command-line reference |
| `-mtune=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mcmodel=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mno-red-zone` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mindirect-branch=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mfunction-return=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mindirect-branch-register` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mindirect-branch-cs-prefix` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mharden-sls=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mskip-rax-setup` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mpreferred-stack-boundary=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mstack-alignment=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mstack-protector-guard=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mstack-protector-guard-reg=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mstack-protector-guard-symbol=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mstack-protector-guard-offset=` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mretpoline-external-thunk` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mfentry` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mrecord-mcount` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mnop-mcount` | - | neutral | scheduling, code model, stack or branch hardening of the generated code: no C meaning | GCC 15 manual, *x86 Options* |
| `-mno-mmx` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-3dnow` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-avx` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-avx2` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-avx512f` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-sse3` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-ssse3` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-sse4` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-sse4.1` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-sse4.2` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
| `-mno-sse4a` | - | neutral | removes a vector extension from instruction selection; the floating-point evaluation of C stays SSE2's (-mno-sse and -mno-sse2 have no row) | GCC 15 manual, *x86 Options* |
