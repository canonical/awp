# Provers, and `--provers no-alt-ergo`

Back to the [README](../README.md).

## The prover list

A generated C project has one prover list, the `provers` key of
`config/auto-wp.json`. `bin/framac-provers.sh` prints it, and the
`bin/framac-*.sh` scripts and the skills take it from there. A Rust project
has no list of its own: Creusot's provers are those of each crate's
`why3find.json`, which `cargo creusot new` writes during the campaign.

```sh
./auto-wp.py --c --harness claude --provers all|no-alt-ergo foobar
```

| | `--provers all` (the default) | `--provers no-alt-ergo` |
|---|---|---|
| C | `alt-ergo,z3` | `z3,cvc5,coq` |
| Rust | every prover of `why3find.json` (Alt-Ergo, Z3, CVC5, CVC4) | the Creusot skills remove Alt-Ergo from each `why3find.json` before the first proof |

`no-alt-ergo` is a configuration choice with a descriptive name. Alt-Ergo
2.6.4 is under the OCamlPro Non-Commercial Purpose License
([licensing.md](licensing.md)); the option lets a project run without it,
and that is all it does:

- **It makes no legal claim and polices nothing.** A program cannot tell
  under which licence a binary is used.
- **Alt-Ergo is still installed in the SDKs.** The option sets what the
  tools and skills of the project use, not what an agent can call. The
  SDK's health check still requires Alt-Ergo, Z3, CVC5 and Coq.
- **The choice is fixed when the project is generated.** Changing it during
  a campaign mixes verdicts of two prover lists, and replays WP caches and
  sessions (Creusot: `proof.json` files) recorded under the other one.
  Generate a new project instead.
- **CVC5** is in `frama-c-sdk` (1.2.0, the last version Why3 1.8.2
  recognises) and is a WP prover. In `no-alt-ergo` it is a second SMT solver
  beside Z3. It ships as the upstream `static-gpl` binary under GPL-3.0
  ([licensing.md](licensing.md)).
- **Coq** is in `frama-c-sdk` and is a WP prover. In the list it runs on the
  goals the SMT solvers leave, and it proves a goal only where a proof script
  exists.

## What leaving Alt-Ergo out costs

Measured on 2026-12-14 in a workshop of a generated project, with
`frama-c-sdk` from `latest/edge` (revision 12, `ubuntu@24.04`, amd64):
patched Frama-C 32.1, Alt-Ergo 2.6.4, Z3 5.1.0, Coq 8.20.1, before CVC5 was
added to the SDK. The stock Frama-C image of the e2e check has no Z3, so it
cannot show this.

Each unit was run once per list with
`frama-c -machdep gcc_x86_64 -wp -wp-rte -wp-prover <list> -wp-timeout 10 -wp-par 4`,
on a 12-CPU host, by [`tests/c/provers-measure.sh`](../tests/c/provers-measure.sh),
whose header gives the calls:

| Unit | Goals | `alt-ergo,z3` | `z3,coq` | `z3` |
|---|---|---|---|---|
| `tests/e2e/sum.c` | 17 | 17 proved, 3 s | 17 proved, 3 s | 17 proved, 2 s |
| gzip 1.9 `unzip.c` | 171 | 164 proved, 174 s | 164 proved, 128 s | 164 proved, 115 s |
| gzip 1.9 `unlzh.c`: `fillbuf`, `getbits`, `init_getbits` | 45 | 43 proved, 19 s | 43 proved, 16 s | 43 proved, 15 s |
| gzip 1.9 `unpack.c`: `read_byte`, `read_tree`, `build_tree` | 215 | 200 proved, 108 s | 200 proved, 66 s | 200 proved, 65 s |

Who closed the goals that the simplifier (Qed) did not:

| Unit | `alt-ergo,z3` | `z3,coq` |
|---|---|---|
| `sum.c` | Alt-Ergo 6 | Z3 6 |
| `unzip.c` | Alt-Ergo 18, Z3 35 | Z3 53 |
| `unlzh.c`, three functions | Alt-Ergo 7, Z3 4 | Z3 11 |
| `unpack.c`, three functions | Alt-Ergo 28, Z3 14 | Z3 42 |

What these figures say, and what they do not:

- On these four units the two lists prove **the same goals**: the goals
  left (7, 2 and 15, all timeouts) are the same under each list, by name.
  Every goal Alt-Ergo closed under `alt-ergo,z3`, Z3 closed without it.
- `z3,coq` was not slower here. Each time is one run, not a mean; the
  `alt-ergo,z3` column ran first.
- Coq closed nothing: these units have no proof script, and WP says so
  (`Missing script(s) for prover Coq 8.20.1`). `z3,coq` and `z3` alone give
  the same counts.
- The sample is small, and it is not a campaign. The gzip units are the
  annotated files of an earlier one-hour campaign on gzip 1.9, with that
  campaign's stub file and preprocessing flags; most of their goals are
  runtime-error goals. A unit with harder functional contracts, bit-level
  arithmetic or quantified lemmas may behave differently. Nothing here says
  what a 72-hour campaign loses or gains.
- Rust was not measured.

`tests/c/provers-test.sh` (`make test-provers`) repeats the `sum.c` rows in
a fresh workshop and checks that the unit is proved without Alt-Ergo and
that its two mutants are not. The gzip rows cannot be re-run from this
repository: `unzip.c`, `unlzh.c` and `unpack.c` are the annotated units
(`gzip-1.9-analysis-acsl/units/`, with `stubs.c` and the configured build
directory) of the kept project of the one-hour gzip campaign of 2026-11-06
(`design/gzip-test.md` §7), which is on the maintainer's machine and not in
git.

## Frama-C 34.0 against 32.1

The same calls (`tests/c/provers-measure.sh`, same units, stubs, flags,
`-wp-timeout 10 -wp-par 4`, same 12-CPU host), measured again on
2026-12-15 with the Frama-C 34.0 `frama-c-sdk` (patched 34.0, OCaml 5.4.1,
Alt-Ergo 2.6.4, Z3 5.1.0, Coq 8.20.1, before CVC5 was added), `ubuntu@24.04`,
amd64, built by CI
(run 49444977796, the SDK of the integration branch `frama-c-34`). The
figures above are the 32.1 baseline. The measurement was made twice, on
that SDK and on an earlier CI build with the same Frama-C sources (run
49433010869): the same counts, and the same unproved goals by name, under
each list. The times below are those of the earlier run, made on an
otherwise idle host; on the final SDK, with the level-1 tests running at
the same time, they were up to twice as long.

| Unit | Goals (32.1 → 34.0) | `alt-ergo,z3`: 32.1 → 34.0 | `z3,coq`: 32.1 → 34.0 | `z3`: 32.1 → 34.0 |
|---|---|---|---|---|
| `tests/e2e/sum.c` | 17 → 17 | 17 → 17 | 17 → 17 | 17 → 17 |
| gzip 1.9 `unzip.c` | 171 → 171 | 164 → **165** (174 s → 134 s) | 164 → **165** (128 s → 92 s) | 164 → **165** (115 s → 83 s) |
| `unlzh.c`, three functions | 45 → 45 | 43 → **44** (19 s → 13 s) | 43 → **44** (16 s → 6 s) | 43 → **44** (15 s → 4 s) |
| `unpack.c`, three functions | 215 → 215 | 200 → 200 (108 s → 105 s) | 200 → 200 (66 s → 24 s) | 200 → 200 (65 s → 20 s) |

By name (the unproved goals of each log, 32.1 against 34.0):

- **Gained on 34.0**, under every list: `typed_lemma_lor16` (`unzip.c`)
  and `typed_getbits_ensures_2` (`unlzh.c`).
- **Lost on 34.0: none.** Every goal left on 34.0 was left on 32.1, under
  each list; the goal counts are the same.
- With `alt-ergo,z3` the split moved towards Alt-Ergo (`unzip.c`: Alt-Ergo
  18 → 32, Z3 35 → 22; `unpack.c`: Alt-Ergo 28 → 32, Z3 14 → 10): WP 34.0
  writes different Why3 tasks (its changelog: "Refactored Qed backend to
  Why3").
- Each time is one run, not a mean, as above.
- The units have no call through a function pointer, so the
  `function_pointer` guard that 0012 keeps (stock 34.0 drops it) adds no
  goal here.

CVC5 1.2.0 is now in `frama-c-sdk` (in `sdks/frama-c-sdk/sdkcraft.yaml`;
the SDK still awaits a rebuild and publication on its four platforms), so
`--provers no-alt-ergo` for C is `z3,cvc5,coq`: two SMT solvers, then Coq.
The figures above were measured before CVC5 was added, with `z3,coq` and
`z3` alone; they have not been re-measured with CVC5, and they do not show
that Z3 alone is too weak.
