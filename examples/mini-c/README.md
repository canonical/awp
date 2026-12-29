# mini-c: what WP checks, in five minutes

A ten-line C function, its ACSL contract, the report of the proof, and two
broken variants that the same contract rejects. Nothing here needs LXD,
Workshop or a harness account.

**The contract is hand-written.** No agent and no campaign produced these
files. They show what Frama-C/WP checks and how a contract that says nothing
would be caught. They do not show what a campaign produces: for that, see
the reports under [`../rmf/`](../rmf/) and [`../fips/`](../fips/).

Every file in this directory comes from one run of
[`tests/e2e/run.sh`](../../tests/e2e/run.sh) (`make e2e`) on 2026-12-15,
with the stock Frama-C 34.0 (Selenium) of the official image and its only
prover, Alt-Ergo (the image ships `alt-ergo-free` 2.4.3 and no Z3; Why3
1.8.2 does not recognise that version, so WP lists it as `[Alt-Ergo:]`
and the reports say `Alt-Ergo :`; see
[`out/wp-list-provers.log`](out/wp-list-provers.log)). This is not the
patched SDK of the campaigns. A level-1 test (`tests/test_examples.py`)
fails when a file here no longer matches `tests/e2e/`. The figures are
those the same run gave on Frama-C 32.1 (Alt-Ergo 2.5.4) on 2026-12-14.

| File | What it is |
|---|---|
| [`sum.orig.c`](sum.orig.c) | the C alone: `sum.c` with its ACSL comments removed |
| [`sum.c`](sum.c) | the annotated unit, identical to `tests/e2e/sum.c` |
| [`mutant-bound.c`](mutant-bound.c) | `sum.c` with the loop bound off by one (`i <= n`) |
| [`mutant-init.c`](mutant-init.c) | `sum.c` with a wrong initial value (`int s = 1;`) |
| `out/<name>.smoke.log` | the output of the generated project's `bin/framac-smoke.sh` |
| `out/<name>.wp-report.txt` | the same proof run with `-then -report` |

The reports are verbatim. They name the files as `e2e/<name>.c`, the path
they have in the generated project, and their line numbers are those of the
files here. The timings in milliseconds change from one run to the next.

## 1. The code (one minute)

[`sum.orig.c`](sum.orig.c) adds the first `n` elements of an array. Two
things can go wrong at run time: `a[i]` may be read outside the array, and
`s += a[i]` may overflow an `int`. Nothing in the C says what the caller
must guarantee, nor what the function returns.

## 2. The contract (two minutes)

[`sum.c`](sum.c) adds three ACSL comments and changes no C:

- a **logic function** `sum(a, n)`, defined by recursion (no axiom): the
  mathematical sum the result is compared with;
- the **function contract**: the caller gives at most 1000 readable
  elements, each between 0 and 1000 (`requires`); the function writes
  nothing (`assigns \nothing`) and returns exactly `sum(a, n)` (`ensures`);
- the **loop annotations**: three invariants (the range of `i`, the partial
  sum, a bound on `s` that rules the overflow out), what the loop writes,
  and a variant for termination.

## 3. The proof (one minute)

`bin/framac-smoke.sh` runs `frama-c -wp -wp-rte`: WP turns the contract
into goals, and `-wp-rte` adds one goal for each possible run-time error
(here one memory access and three signed overflows).
[`out/sum.smoke.log`](out/sum.smoke.log) ends with:

```
[wp] Proved goals:   17 / 17
SMOKE-PASS 17/17
```

[`out/sum.wp-report.txt`](out/sum.wp-report.txt) says who proved what: 9
goals by Qed (WP's own simplifier), 6 by Alt-Ergo, 1 for termination and 1
for the unreachable exit. Its second half lists the 14 properties of
`array_sum`, all `Valid`. The report is a second run of the same proof:
`[Cache] found:6` says that WP took the six Alt-Ergo verdicts from its
cache. Its two warnings `Skipped RTE guards` are those of stock Frama-C
34.0, which no longer asks for `\aligned` and `\valid_function` under
`-wp-rte`; `sum.c` has no pointer call. (The campaigns' patched Frama-C
keeps the function-pointer guard, patch 0012.)

## 4. The mutants (one minute)

A proof is worth little if a wrong program passes it too. The job changes
one token of the C, never the ACSL, and requires that the proof fails.

| Mutant | Result | Goals not proved |
|---|---|---|
| `mutant-bound.c` | `SMOKE-FAIL 14/17` | the memory access `a[i]`, the preservation of the invariant `0 <= i <= n`, one signed overflow |
| `mutant-init.c` | `SMOKE-FAIL 16/17` | the establishment of the invariant `s == sum(a, i)` |

In [`out/mutant-bound.wp-report.txt`](out/mutant-bound.wp-report.txt) the
loop reads `a[n]`, one element past what `requires` makes readable. In
[`out/mutant-init.wp-report.txt`](out/mutant-init.wp-report.txt) `s` starts
at 1 while `sum(a, 0)` is 0. The properties that depend on the failed goals
are no longer `Valid` but `Partial`.

"Not proved" is the exact word: Alt-Ergo reaches its 20-second limit on
these goals (`[Timeout]` in the reports). WP gives no counter-example here.
The check is that a mutant does not pass, and a contract under which both
mutants still proved would be vacuous.

## Run it yourself

```sh
make e2e          # docker, podman, or bubblewrap with curl; a few minutes
```

The pinned Frama-C image is `linux/amd64` only.

The logs and reports go to `tests/out/e2e/`. `KEEP=1 make e2e` keeps the
generated project, with the three C files under `e2e/`.
