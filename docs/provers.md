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
| C | `alt-ergo,z3` | `z3,coq` |
| Rust | every prover of `why3find.json` (Alt-Ergo, Z3, CVC5, CVC4) | the Creusot skills remove Alt-Ergo from each `why3find.json` before the first proof |

`no-alt-ergo` is a configuration choice with a descriptive name. Alt-Ergo
2.6.4 is under the OCamlPro Non-Commercial Purpose License
([licensing.md](licensing.md)); the option lets a project run without it,
and that is all it does:

- **It makes no legal claim and polices nothing.** A program cannot tell
  under which licence a binary is used.
- **Alt-Ergo is still installed in the SDKs.** The option sets what the
  tools and skills of the project use, not what an agent can call. The
  SDK's health check still requires Alt-Ergo, Z3 and Coq.
- **The choice is fixed when the project is generated.** Changing it during
  a campaign mixes verdicts of two prover lists, and replays WP caches and
  sessions (Creusot: `proof.json` files) recorded under the other one.
  Generate a new project instead.
- **Coq** is in `frama-c-sdk` and is a WP prover. In the list it runs on the
  goals Z3 leaves, and it proves a goal only where a proof script exists.

## What leaving Alt-Ergo out costs

Measured on 2026-12-14 in a workshop of a generated project, with
`frama-c-sdk` from `latest/edge` (revision 12, `ubuntu@24.04`, amd64):
patched Frama-C 32.1, Alt-Ergo 2.6.4, Z3 5.1.0, Coq 8.20.1. The stock
Frama-C image of the e2e check has no Z3, so it cannot show this.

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

Adding CVC5 to `frama-c-sdk` would give `no-alt-ergo` a second SMT solver.
It is not done: it needs an SDK rebuild on four platforms, and these
figures do not show that Z3 alone is too weak.
