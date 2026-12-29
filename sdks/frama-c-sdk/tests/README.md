# frama-c-sdk tests

Real Frama-C/WP verification work in a throwaway workshop that uses the
`frama-c-sdk` SDK: positive cases that must prove completely, negative cases
whose named goal must stay unproved, each prover on its own, a Coq proof
script driven through WP, a macsl (HAPPY) meta-property, and the patched
frontend. `sdks/test-sdk.sh frama-c-sdk` only smoke-tests one `inc`.

## Run

```sh
cd sdks/frama-c-sdk && ./prepare.sh && sdkcraft try   # packs try-frama-c-sdk (both bases)
sdks/frama-c-sdk/tests/run.sh                          # ubuntu@24.04
BASE=ubuntu@26.04 sdks/frama-c-sdk/tests/run.sh
KEEP=1 ...          # keep the workshop (framac-tests) for inspection
LOGDIR=/some/dir ...  # save every check's output as <check>.log
SDK=frama-c-sdk ... # test a store SDK instead of try-frama-c-sdk
```

The script creates a temporary project with `.workshop/framac-tests.yaml`
(base `$BASE`, SDK `try-frama-c-sdk`), copies `cases/` into it (mounted at
`/project`), launches the workshop, runs each check in a fresh copy of the
cases, prints `PASS:`/`FAIL:` per check and a `SUMMARY:` line, and removes the
workshop (unless `KEEP=1`). Exit status 0 only if every check passed. The
launch takes several minutes (the SDK's `setup-base` installs packages).

WP runs as the `frama-c` skills run it: `frama-c -wp -wp-rte -wp-timeout 10`,
with `-wp-cache none` so no cached verdict can mask a prover.

A positive check passes only if frama-c exits 0, prints no error, and reports
`Proved goals: N / N` with N > 0. A negative check passes only if frama-c exits
0 with no error (so a parse error or a crash is a FAIL), reports fewer proved
goals than goals, **and** lists the expected goal as unproved.

## Checks

| check | what it proves |
|---|---|
| `launch`, `health` | the workshop launches and reaches `ready` (the SDK's `check-health`) |
| `versions` | Frama-C 34.0, Why3 1.8, Alt-Ergo 2.6.4, Z3, CVC5 1.2.0 on `PATH` |
| `wp-list-provers` | `frama-c -wp-list-provers` (which replaced `-wp-detect` in 33.0) lists Alt-Ergo 2.6.4, Z3, CVC5 1.2.0 and Coq 8.20.1 |
| `why3-provers` | `why3 config list-provers` has Coq 8.20.1, Alt-Ergo, Z3, CVC5 1.2.0, nothing partial |
| `no-coqc-on-path` | the switch's Coq is not exported (it would shadow rocq) |
| `patched-sources` | `$FRAMA_C_SDK_SRC` holds the patched sources; WP's `cbits.mlw` has `land_le_l` |
| `health-script`, `neg-health-macsl` | the script of `hooks/check-health`, extracted from the hook by `run.sh`, passes as the workshop user; with `FRAMA_C_SDK_MACSL` naming a missing file, then a truncated copy of `macsl.cmxs`, it fails (a macsl that does not load fails the hook; `frama-c -load-module X -version` alone exits 0 on 34.0) |
| `alt-ergo-licence` | `share/licenses/alt-ergo/` has `LICENSE.md` and `OCamlPro-Non-Commercial-License.txt` (spec open point 11) |
| `cvc5-licence` | `share/licenses/cvc5/` has `COPYING`, `GPL-3.0.txt` and `NOTICE.md` |
| `why3-prove` | `why3 prove -P alt-ergo`, `-P z3` and `-P cvc5` on `cases/why3/arith.mlw`, without Frama-C |
| `arrays` | `cases/arrays.c`: find max, linear search, binary search on a sorted array (overflow-safe midpoint), memset, a bounded sum; loop invariants, loop assigns, variants, behaviors |
| `pointers` | `cases/pointers.c`: swap and a caller, `\valid`, `\separated` arrays and scalars, struct fields, `assigns` |
| `rte` | `cases/rte.c`: array bounds, division (`INT_MIN / -1` excluded), `INT_MIN` negation, overflow-free sums and midpoints, an unsigned shift, unsigned wrap |
| `behaviors` | `cases/behaviors.c`: named behaviors with `complete`/`disjoint` |
| `rte-goals`, `behavior-goals` | `frama-c -rte` really emits signed-overflow, index-bound, division-by-zero and shift assertions on `rte.c`; WP's JSON report (`-wp-report-json`) has the `complete`/`disjoint` goals of both functions of `behaviors.c` |
| `prover-alt-ergo`, `prover-z3` | `pointers.c behaviors.c` proved by `-wp-prover alt-ergo` alone, then `z3` alone; WP's summary credits only that prover (`arrays.c` is not used: Z3 5.1.0 alone times out on a `binary_search` invariant at 10 s, which Alt-Ergo proves) |
| `prover-why3` | `pointers.c` with the exact Why3 prover names `-wp-list-provers` prints (`Alt-Ergo:2.6.4,Z3:5.1.0,CVC5:1.2.0`); WP runs every prover through Why3, and the skills use the project's list |
| `machdep-x86_64` | `arrays.c pointers.c` with `-machdep gcc_x86_64`, as the skills run kernel units |
| `neg-wrong-post` | `cases/neg/wrong_post.c`: `ensures wrong_post` (off by one) unproved |
| `neg-wrong-post-right-proved` | the correct `ensures right_post` of the same file is proved |
| `neg-off-by-one` | `cases/neg/off_by_one.c`: the loop writes `s[n]`; `rte_mem_access` unproved |
| `neg-missing-loop-assigns` | `cases/neg/missing_loop_assigns.c`: `loop assigns i` only; the loop assigns goal unproved |
| `neg-overflow` | `cases/neg/overflow.c`: unbounded `a + b`; `rte_signed_overflow` unproved |
| `neg-not-separated` | `cases/neg/not_separated.c`: no `\separated(p, q)`; `ensures q_unchanged` unproved |
| `neg-not-complete`, `neg-not-disjoint` | `cases/neg/behaviors.c`: behaviors missing `x == 0`, and overlapping at `x == 5` |
| `config-one-restricted`, `neg-config-one-honest` | `cases/config/one.c` (`design/configuration-requirements.md`, test 18): with `requires allow_reopen == 0` (`-DRESTRICT`) every goal is proved, without it `ensures never_reopened` is unproved: WP alone cannot tell a restricted contract from an honest one (rule C-V19 and Gate Φ do) |
| `config-two`, `config-two-smoke-dead-lax`, `config-two-smoke-honest` | `cases/config/two.c`: the two-behaviour form is proved; under the restricting `requires`, `-wp-smoke-tests` reports behaviour `lax` doomed; without it, no doomed goal |
| `macsl-list-contexts` | `frama-c -load-module "$FRAMA_C_SDK_MACSL" -macsl-list-contexts` |
| `macsl-instrumented` | `-macsl-print` on `cases/macsl.c` shows a `no_tamper: meta:` assertion at every write site (the non-vacuity gate of the `frama-c-monitoring` skill) |
| `macsl-prove` | `cases/macsl.c`: the `\writing` meta-property "nobody but `set_secret` writes `secret_reg`" proved by WP, run as the skill runs it (`-no-autoload-plugins -load-module … -load-plugin wp -macsl -wp`) |
| `neg-macsl` | `cases/neg/macsl.c`: `tamper()` writes `secret_reg`; its `no_tamper` assertion unproved, `set_pub`'s proved (the mandatory negative control) |
| `coq-smt-alone-fails` | `cases/coq/sum.c`: the lemma `sum_nonneg` needs induction; Alt-Ergo and Z3 cannot prove it |
| `coq-script` | the script `cases/coq/lemma_sum_nonneg.v` (induction with `natlike_ind`), copied into the WP session's `interactive/`, proves it with `-wp-prover coq` alone (the switch's Coq 8.20.1, through Why3); WP credits Coq with 1 goal |
| `coq-and-smt` | the whole file with `alt-ergo,z3,coq`: the lemma by Coq, `triangle` (which needs it) by SMT |
| `neg-coq-bad-script` | the same script with every `lia.` replaced by `idtac.` does not prove the lemma (the green above comes from the script) |
| `patch-0001-bytes-unknown-size-array` | `cases/patches/p0001.c`: `-wp-model bytes` on `extern int tbl[]` runs to its summary (0001; stock aborts with `Sizeof unknown-size array`) |
| `patch-gnu-zero-length-nonfinal` | `cases/patches/zero_length_nonfinal.c` parses (0002; stock aborts) |
| `patch-0008-calls-hoisted` | `cases/patches/p0008.c`: the `calls` annotations bind the calls hoisted out of a cast and an `if` condition; every goal proved (0008; stock leaves `K` unproved) |
| `patch-0009-sound-init-const` | **soundness** `cases/patches/p0009.c`: the false `ensures bad` is unproved (0009; stock proves it) |
| `patch-0010-sound-comprehension`, `patch-0010-sound-stored-address` | **soundness** `cases/patches/p0010.c`, `p0010b.c`: the false `assert keep` is unproved (0010; stock proves it) |
| `patch-0011-sound-void-stride` | **soundness** `cases/patches/p0011.c`, `-wp-model bytes`: the false `stride_false` and `oob` are unproved, the true `stride_true` is proved (0011; stock proves the two false ones) |
| `patch-0012-valid-function` | `cases/patches/p0012.c`: `-wp-rte` generates the `function_pointer` goal and WP proves it (0012; stock 32.1 says `\valid_function not yet implemented`, stock 34.0 does not generate the goal) |
| `patch-0012-null-pointer` | `cases/patches/p0012neg.c`: the pointer may be `NULL`; the `function_pointer` goal is generated and unproved |
| `patch-0013-calls-two-indirect` | `cases/patches/p0013.c`: two indirect calls in one statement under one `calls`; every goal proved (0013; stock aborts with `has no result`) |
| `patch-0012-0013-calls-and-guards` | `cases/patches/p0013.c` without `-rte-no-pointer-call`: the `function_pointer` goals of 0012, one per indirect call (two), are generated (WP's JSON report) and, with 0013's bindings, every goal is proved (9/9; 7/7 without the guards) |
| `patch-0014-strndup` | `cases/patches/p0014.c`: a call of `strndup` on `n` initialised bytes; the precondition of the call is proved (0014; stock requires a C string). The `exits` goal that 34.0 adds for this call is not proved at 10 s and is not checked |
| `patch-0015-atomic-load-n`, `patch-0015-clzl-constant`, `patch-0015-alignof` | `cases/patches/p0015a.c`, `p0015b.c`, `p0015c.c` parse under `gcc_x86_64` (0015; stock rejects each) |
| `patch-0016-repro-a-kernel` | `cases/patches/p0016a.c`, no libc (the kernel case): `__builtin_add_overflow(1UL, 2UL, &s)` stores 3 (0016; stock: implicit prototype, default `assigns`, `sum` unproved) |
| `patch-0016-repro-b-sound-mixed`, `patch-0016-repro-c-sound-sub`, `patch-0016-repro-d-sound-two-calls` | **soundness** `cases/patches/p0016b.c`, `p0016c.c` (with the libc: `int`+`int` into `long`, `0u-1u` into `int`) and `p0016d.c` (no libc, two combinations in one unit): the FALSE claim is unproved and its true twin proved in the same run (0016; stock proves each false claim) |
| `patch-0016-default`, `-x86_32`, `-typed-cast`, `-bytes`, `-warn-all`, `-no-warn-signed` | `cases/patches/p0016pos.c`, `p0016eval.c`, `p0016neg.c` in the default configuration (`gcc_x86_64`, Typed) and each other one: every `c_*` goal and every call's `valid_res` proved, every false claim `n_*` unproved, the constant twins `t_*` proved; in the default configuration also every `s_*` goal but `s_b0_mod`, the symbolic twins, `t_term` and the contract of the kernel helper `__must_check_overflow` (the other configurations print the symbolic results as `INFO`); in each configuration but the default one, `patch-0016-<config>-ts` runs `p0016ts.c` (`s_table_bytes`, `n_table_bytes`): the false claim unproved, the twin's result printed as `INFO` |
| `patch-0016-b0-mod-60s` | run only when `s_b0_mod` (`*r == (a * b) % 2^64`) is unproved in `patch-0016-default`: it alone at `-wp-timeout 60`; proved is a PASS, still unproved an `INFO` record (the way out of the spec's §10.4; `s_b0_form` and `s_table_bytes` stay gated) |
| `patch-0016-no-rte-goal` | with the four `-warn-*` options, no overflow or downcast RTE goal in a `c_*` function (WP's JSON report) |
| `patch-0016-term` | `t_term` (`terminates \true; exits \false`) proved, and no default clause generated (no `missing-spec` warning, no "Neither code nor ..." for a `__fc_*_overflow_*` function, lines joined) |
| `patch-0016-table-size` | `cases/patches/p0016ts.c`: the size helper `table_size()` of the spec's §1.1 without `ALIGN` (`s_table_bytes`) proved, its false twin `n_table_bytes` unproved; the kernel body with `ALIGN` is printed as `INFO` (informative) |
| `patch-0016-smoke` | `-wp-smoke-tests` on `p0016pos.c` and `p0016ts.c`: no `Doomed` goal |
| `patch-0016-no-implicit`, `patch-0016-print-eval`, `patch-0016-print-ts`, `patch-0016-canonical` | no implicit declaration (`implicit-function-declaration=error`); `-print` shows no `missing proto` and no declaration of the generic name, each argument expression of `p0016eval.c` exactly as often as in the source (and the `sizeof` operand not evaluated), the two declarations of `table_size` with their contracts, and one function for `size_t`, `unsigned long` and `const unsigned long` operands (`p0016canon.c`) |
| `patch-0016-two-units`, `patch-0016-round-trip`, `patch-0016-round-trip-int128` | `p0016tu1.c p0016tu2.c` link with one declaration and one copy of each clause, and prove; `p0016pos.c` printed with `-ocode` parses again and proves the same goals (all but `s_b0_mod`); `p0016i128.c` (a 128-bit result whose contract keeps the cast) printed with `-ocode`: whether it parses again is printed as `INFO` (it does not: the ACSL lexer has no `__int128`, spec Deviation 13) |
| `patch-0016-refused-1` … `-15` | `cases/patches/p0016err.c`, one `-DCASE=n` each: what GCC refuses (non-integer operands, a result pointer to `_Bool`, an enum, `const`, `volatile`, a non-integer, 0 to 2 and 4 arguments, a ghost call, a call in a file-scope initializer) is a User Error with GCC's words |
| `patch-0016-redecl-1` … `-16`, `-17-accepted-warned`, `-18-accepted-c17` | `cases/patches/p0016redecl.c`: every binding of a generic name but `_Bool name()` is a User Error (prototype at file and block scope and through a typedef, definitions, a function pointer at file scope, as a local and as a parameter, an object, another return type, `static`, a ghost variable, a typedef name, an enumeration constant); `_Bool name()` is accepted, with a warning if it has a contract, and gives GCC's C17 result |
| `patch-0016-fcname-1` … `-6`, `-9` … `-12`, `-7-accepted`, `-8-accepted`, `patch-0016-fcname-unit-without-call` | `cases/patches/p0016fcname.c` and `p0016fcname_tu{1,2}.c`: a declaration of a generated name with another contract (before or after the call, at block scope), the generated contract text with swapped formals (case 4; its unswapped twin, case 8, is accepted), an invalid combination, a definition, the generated declaration with an attribute (`noreturn`, `_Noreturn`, `warn_unused_result`, one on a formal: cases 9 to 12), or in a unit that calls nothing, is a User Error; the declaration `-print` shows is accepted |
| `patch-0016-libc-header` | the installed `__fc_gcc_builtins.h` keeps `__builtin_sadd_overflow` and has no `#define __builtin_{add,sub,mul}_overflow` |
| `patch-0016-macsl` | `p0016ts.c` with `-macsl` (no policy) parses and prints the generated calls |
| `patch-0016-grid`, `patch-0016-grid-planted` | `cases/patches/p0016grid.c`: the fixed sample of 66 cases of the differential grid (GCC's values, from `grid/p0016_grid.py`) proved; `p0016grid_planted.c`, the same with one stored value off by one: exactly that assertion unproved |
| `patch-0017-1-abort`, `patch-0017-2-no-asm-contracts` | `cases/patches/p0017s.c`: the idiom of `p0017a.c` with a template of one space, which 0017 leaves, so the statement stock 34.0 sees: default options, WP stops with `Invalid infinite range` (the generated contract, checked against the function's `assigns`); `-no-asm-contracts`, `frame` unproved (design/compiler-level-trust.md §6, tests 1 and 2) |
| `patch-0017-3-print`, `patch-0017-3-wp`, `patch-0017-3-smoke` | `cases/patches/p0017a.c` with `-no-asm-contracts`: the print has `__v = (unsigned long)((void *)p);` three times, no `asm`, three feedback messages `empty assembly template: rewritten as an assignment`; `frame` proved, `frame_false` and `same` (`launder(p) == p`) unproved; no doomed goal (test 3) |
| `patch-0017-4-7-print`, `patch-0017-4-copy`, `patch-0017-7-keep`, `patch-0017-5-widen` … `-schar` | `cases/patches/p0017b.c` with `-no-asm-contracts`: the accepted pairs are an assignment (seven, one with the clobber `"cc"`) or nothing (the keep form, two), every refused pair and every form left as is keeps its `asm` (an `asm goto` copy, an enumerated input and a float included); the integer copy and the keep form proved, their twins unproved; the goal of the C conversion unproved for each refused pair (tests 4 to 7) |
| `patch-0017-8-statement-contract` | `cases/patches/p0017c.c`: a written contract on a non-empty `asm`: a location outside its `assigns` keeps its value, what only its `ensures` gives is unproved, its `requires` is no goal (test 8; stock and patched alike) |
| `patch-0017-9-nospec` … `-long_name`, `-known_builtin`, `patch-0017-9-undeclared-error`, `-warning` | `cases/patches/p0017msg/`: the warning and error messages of the kernel for each case equal its `.expected` file, line for line (the texts C-V15 of `bin/cc-lint.sh --overlay` reads; the level-1 tests read the same files); `known_builtin`: a builtin Frama-C declares itself, called with no contract, gets the warning under patch 0019 (stock 34.0 prints none) (test 9) |
| `print-sync-instance`, `print-instance-refused`, `print-fc-builtin`, `print-va-translated`, `print-builtin-no-spec` | `cases/print/`: what C-V15 rule 5 reads in the print (design/compiler-level-trust.md §3.3): a generic `__sync_fetch_and_add` call is printed as its typed instance `__sync_fetch_and_add_int32_t`, a builtin as a comment `/* compiler builtin: … */`; a non-variadic prototype of the typed instance is refused (`different vararg specifiers`); `FC_BUILTIN` under any underscores is printed `__attribute__((__FC_BUILTIN__))` and, under patch 0019, each function gets the `missing-spec` warning; the `__builtin_va_*` calls are translated away; the contract of a declared builtin is not printed |
| `patch-0019-nospec`, `patch-0019-if0`, `-defundef`, `-emptymacro`, `-guard`, `patch-0019-quiet-*`, `patch-0019-instance-used`, `patch-0019-sync` | `cases/print/`, patch 0019 (design/compiler-level-trust.md §3.3 rule 5): a builtin called with no contract, or under a contract the preprocessor removes (`#if 0`, a `#define` of the name before the declaration and `#undef` after, a macro that expands to nothing, an include guard defined before the include), gets `Neither code nor specification for function <name>`; no `missing-spec` warning for the contract included normally (`written.c`), a complete contract (`builtin-full.c`), the elaborated builtins (`elab.c`), a variadic prototype of a typed instance under a complete contract (`instance-variadic.c`, whose contract is used: the caller's goals are not all proved), the `va_*` builtins (`va.c`); a generic `__sync_*` call: the warning names the typed instance |
| `patch-c23-auto`, `patch-return-void-expr`, `patch-c23-runtime-offsetof` | `cases/patches/c23a.c` (C23 `auto`; the printed type is `unsigned long * const`), `return_void.c`, `c23c.c` parse (`cabs2cil-c23-auto`; stock rejects each) |
| `patch-cbits-bound-lemmas` | `cases/patches/cbits.c`: `a & b <= a` and `a <= (a \| b)` (unsigned), `a & ~a == 0` (int) proved (`wp-cbits-bound-lemmas`; stock times out) |
| `cbits-z-proofs` | design/wp-cbits-mask-partition.md §2.3 and §6.4: for each *proved over `Z`* row of the README of `wp-cbits-bound-lemmas/` (copied by `run.sh` from `templates/c/tools/frama-c-patches/`), `cases/zcheck/zcheck-run.sh` runs the switch's `coqc` and `coqchk` through `frama-c-sdk-exec`: the assumption check (a `Print Assumptions` file the test writes prints exactly `Closed under the global context`, nothing on standard error) and, for a row compared `mechanical`, the statement check (the check file `zcheck-gen.py --check-file` writes on the host: the generated statement, then `exact` of the library's lemma loaded by `Require`); `coqchk -o`, recursive over the standard library, lists no axiom, no type-in-type, no unsafe fixpoint, no assumed positivity. A copy whose proof is `Admitted.` fails; each fixture of `cases/zcheck/cases.tsv` (an extra hypothesis, a weaker lemma, an aborted lemma with a local `Module Z`, a `Notation` for `=`, a `Section` hypothesis, a module hidden between comments that hold strings, a `Conjecture` and an unguarded fixpoint each with a deprecation note that copies the expected output; two harmless variants that pass) gives its expected result at its expected step and layer (the `reason` column: the exit status, standard error, standard output or the coqchk summary). The test fails, naming the rows, while a `reviewed` cell of `z-translation.tsv` or a `compared` cell of the axiom table is not `<login> <YYYY-MM-DD>` with the login in `wp-cbits-bound-lemmas/SIGNERS` and a real date not after today (`zcheck-gen.py --signatures`; `PENDING-PERSON` is refused; the cells shipped are signed) |
| `partition-c-alt-ergo`, `partition-c-z3`, `partition-logic-alt-ergo`, `partition-logic-z3` | `cases/patches/partition.c` (`-machdep gcc_x86_64`): the C form (`(y & -8) \| (y & 7)` and `(y & ~63UL) \| (y & 63)` for `unsigned long` and `unsigned`, `ensures \result == y`) and, with `-DLOGIC`, the logic form (`((y & -64) \| (y & 63)) == y` over `integer`), every goal by Alt-Ergo alone and by Z3 alone (`land_lor_partition{,_u32,_u64}`); `partition-*-cvc5` is printed as `INFO` |
| `partition-neg-neg_mask3`, `-neg_plus1`, `-neg_width` | `cases/patches/partition_neg.c`, one `-DNEG=n` each: masks that do not cover the bits, the wrong value, masks of 32 bits on a 64-bit value: each lemma unproved |
| `partition-campaign-alt-ergo`, `-z3`, `-cvc5` | `cases/patches/partition_campaign.c`: the campaign's lemma for `unsigned long` and `unsigned`, whose terms carry WP's conversion masks; printed as `INFO`, not required (spec §3.4) |
| `coq-cbits-abstract` | `campaign64` of `partition_campaign.c` with `-wp-prover coq -wp-session sess -wp-interactive update`: WP writes the Why3-generated Coq file to `sess/interactive/`; in it `land` and `lor` are `Parameter`s and no realisation of `frama_c_wp` or `Cbits` is required (spec §4.1: the partition is not provable by a Coq script through WP) |
| `shift-optin-lean`, `shift-optin` | `cases/patches/shift_optin.c`, the two-function unit of `lsl-mul-pow2-regression/mitigation-1-optin/README.md` (decision D6): lean, `typed_shl_ensures` and `typed_ov_assert_rte_signed_overflow` stay unproved (5/7); with `-wp-library` and `-include shift_optin.h` (copied by `run.sh` from `templates/c/tools/frama-c-patches/`), every goal is proved, the lemma `shift_optin` among them (8/8) |
| `ppov-q-definition` | `cases/ppov/fill.c` (design/preprocessed-overlay.md §6, test 15): a parse-only run with `-keep-temp-files` in a fresh `TMPDIR` leaves exactly one `.pp` file (Q), and the `-print` of Q copied to a `.i` is the `-print` of the unit, file names aside |
| `ppov-run` | `cases/ppov/project.sh` lays a small cc project (the shipped `bin/cc-insert.sh`, `cc-run-options.txt`, `cc-baseline-verify.sh`, `cc-lint.sh`, copied by `run.sh` from `templates/`), whose `verify.sh` runs `bin/cc-insert.sh run` (tests 15 and 18): under `FRAMAC_WP_CACHE=offline`, `FRAMAC_DEVONLY_OPTIONS_PRE=-wp-no-rte` and `WHY3CONFIG=/nonexistent`, Frama-C starts under the fixed set and proves every goal of `fill.c` with its insertion file; the record holds `-wp-cache=none` and `insertions=2`; the gate rebuilds Q and R and passes (`2 insertions add ACSL only`, an `INFO tools:` line); C-V18 prints no line |
| `ppov-cwd` | `cases/ppov/cwd.c` (test 15): a `stdlib.h` with an `#error` in the project root stops a plain `frama-c` started there (its `-I.`), and not the banked run, which starts in an empty directory |
| `ppov-comma` | `cases/ppov/comma.c`: `-print-cpp-commands` shows `-cpp-extra-args=-DTOY_A=1,-DTOY_B=2` passed as two words, and the banked run of a row that holds it parses and proves (the comma rule of `cc-run-options.txt` relies on it) |
| `ppov-k5-lemma` | `cases/ppov/k5.c` (test 16): with `-DTOY_MAX_FRAME=64` in its row and an insertion, the banked run's print holds `lemma toy_max_frame: 64 == 64`, and every goal is proved |
| `ppov-libc-eof` | `cases/ppov/eof.c` (test 17): every goal is proved on the unit and on its banked run with an insertion (the libc contract of `getchar`, `\result == EOF`, expanded in Q) |
| `ppov-fill-bare`, `ppov-fill-twin` | test 18: the banked run of `fill.c` without its insertion file leaves the loop goals unproved; `twin.c` (`-DTWIN=1` in its row), with the insertions, leaves an `ensures` unproved |
| `ppov-define-drops` | `cases/ppov/define.c` (test 19): an annotation inside a `#define` does not appear in the print |
| `ppov-ghost` | `cases/ppov/ghost.c` (test 21): the unit fails typing (it uses a ghost that its insertion declares); the banked run takes Q all the same, and R types and proves |
| `ppov-cached` | a report of a WP run replayed from a cache (`-wp-cache update`, then `replay`) holds `"cached": <n>` on its goals, the key the gate reads, and the gate fails a banked row whose report holds it |
| `ppov-coq-admitted` | `cases/ppov/admitted.c` and `admitted.v` (test 22): a Coq script that ends in `Admitted.` is reported proved by Coq; the reason `bin/cc-insert.sh run` refuses `-wp-prover=coq`. The check fails the day this stops (or if the script is not read), and the refusal is then reviewed |

**The `ppov-*` checks have not run on the SDK's Frama-C 34.0.** They were
run against a Frama-C 32.1 outside the SDK (all but `ppov-coq-admitted`,
which could not run there). Run `run.sh` on the SDK before a release relies
on `bin/cc-insert.sh`. Two of the facts they pin would not fail closed if
34.0 behaved otherwise: the comma split of `-cpp-extra-args` (`ppov-comma`;
without it a word could be checked as one file and read as another) and
the `cached` key of a WP report (`ppov-cached`; without it the gate's
second cache check reads nothing, and only `-wp-cache=none` in the record
remains).

The reproducers are those of `design/frama-c-upstream/`, one per patch
(the "stock" behaviour is the one the drafts record). They do not replace the
evidence bundles the patch headers cite.

The `alt-ergo-licence` check fails on SDKs built before the licence files were
added to `files/share/licenses/alt-ergo/`; rebuild with `sdkcraft try`.
