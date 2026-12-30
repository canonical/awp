# C tests

Container tests for a C project generated with `auto-wp.py`, on GRUB.
Every check is specified in `../../design/tests.md` §5; the IDs below are those of
that section. Run the scripts from any directory, or through the `make`
targets at the repository root. See `../README.md` for the levels, the LXD
objects and the harness credential.

| Script | Level | `make` target | Duration | Token |
|---|---|---|---|---|
| `install-test.sh` | 2 | `test-c-l2` | minutes | no |
| `mount-test.sh` | 2 | `test-c-mount-l2` | minutes | no |
| `preflight-test.sh` | 2 (host) | `test-preflight` | a minute | no |
| `provers-test.sh` | 2 (workshop) | `test-provers` | minutes | no |
| `provers-measure.sh` | not a test | none | minutes per unit | no |
| `provision.sh` | — | `provision-c` | hours | no |
| `identity-test.sh` | 3 (tool level) | `identity-c` | minutes | no |
| `smoke-test.sh` | 3 | `smoke-c` | 3–5 h | yes |
| `gzip-test.sh` | 3 | `smoke-c-gzip`, `smoke-c-gzip-ws` | 96–98 h (`GZIP_HOURS`) | yes (not with `SETUP_ONLY=1`) |
| `mbed-tls-test.sh` | 3 | `smoke-c-mbedtls`, `smoke-c-mbedtls-ws` | 96 h (default; level 4) | yes (not with `SETUP_ONLY=1`) |
| `acceptance.sh` | 4 | none | 72 h + 6 h | yes |

## `install-test.sh` — level 2

In a fresh `ubuntu:24.04` container, with its stock `python3` and `git`:
runs `auto-wp.py --c --harness "$HARNESS" foobar`, checks the README, clones GRUB, and runs
`auto-wp.py` a second time.

- C2.1 — `auto-wp.py` exits 0 and prints `skills:   28` and `commands: 3`.
- C2.2 — the in-container block of `foobar/README.md` starts with the lines
  this test runs and ends with `claude --dangerously-skip-permissions` (the
  flag is for the disposable container only; the README says so on the line
  before it and documents the host path), and the README documents the
  OpenCode alternative.
- C2.3 — `git clone` of GRUB works, and `foobar/grub/` is its own work tree.
- C2.4 — `foobar` is a git work tree with no commits, and does not track
  `grub/`.
- C2.5 — a second run exits 1 and changes nothing in `foobar/`.
- C2.6 — `--driver fips --level 2`: the fips driver line, its commands and
  manifest keys.
- C2.7 — `--driver cc`: the line `driver:   cc (CC:2022 EAL7-ready,
  simulated)`, `cc.md`, `cc-specs/MANIFEST.tsv`, the push guard and the
  manifest.
- C2.8 — `bin/cc-actor.sh sandbox model-author` answers `sandbox: yes` or
  `sandbox: no (…)` (INFO: which).
- C2.9 — `--model-language rocq`: the manifest key, the sandbox answer of a
  Rocq model role and, with a Rocq toolchain, `bin/cc-model-check.sh` on the
  Rocq twin of the skeleton. (`mount-test.sh` reuses the IDs C2.9 and C2.10
  for its own checks; `design/tests.md` §5.2 and §5.10.)

It does not install a harness or the toolchain; level 3 covers the rest.

## `mount-test.sh` — level 2

On the host, generates a C project under `~/.awp/` and runs its own
`bin/launch_lxc.sh` (step 1 of the README's quick start), which mounts the
project in a new container with `shift=true`. Not part of `make test-l2`.

- C2.9 — `launch_lxc.sh` exits 0 and the project is mounted, `shift=true`.
  SKIP with LXD's message when LXD refuses the shifted mount.
- C2.10 — `ubuntu` creates and commits a file in `~/foobar`; on the host the
  file and the commit belong to the user running the test, the host's git
  reads the commit; `ubuntu` deletes it again.

`KEEP=1` keeps the container and the project.

## `preflight-test.sh` — level 2, on the host

Runs `bin/preflight.sh` of generated projects against the real LXD,
Workshop and SDK Store of this host (`design/tests.md` §5.8): PF.1 a `--c`
project passes, PF.2 a `--rust` project asks the Store for `creusot`, PF.3 a
base no SDK is built for fails with one `Revision not found` per SDK, PF.4 an
unknown SDK name fails, PF.5 `--offline` skips the Store. No container, no
credential; it skips (exit 0) without LXD or Workshop.

## `provers-test.sh` — level 2, in a workshop

`auto-wp.py --provers no-alt-ergo` in the workshop of a generated project,
with the Frama-C of `frama-c-sdk` (`design/tests.md` §5.9): PV.1 the list is
`z3,cvc5,coq` and the SDK still lists Alt-Ergo, Z3, CVC5 and Coq, PV.2 `tests/e2e/sum.c` proves
with no goal closed by Alt-Ergo, PV.3 it also proves under `alt-ergo,z3`,
PV.4 the two mutants do not prove, PV.5 `bin/framac-canary.sh` passes. No
credential. `provers-measure.sh` is not a test: run in such a workshop, it
prints the figures of `docs/provers.md`.

## `identity-test.sh` — level 3, tool level

C3.I, in a copy of `autowp-c-base/ready` (`design/tests.md` §5.6): a `--driver
cc` project's `bin/fetch-sources.sh`, then its `bin/framac-identity.sh`
against the Frama-C of the base, which must print `34.0 (Selenium)+awp-patches-…`
without `+UNKNOWN` or `+DIRTY`. No credential.

## `provision.sh` — base container

Builds `autowp-c-base` and its snapshot `ready`, which levels 3 and 4 copy:
the packages of the README, the AppArmor fix for opam, the C tools of
`templates/c/tools/` in `~/toolchain`, then `bin/fetch-sources.sh` and the
Frama-C 34.0 toolchain build in the `framac-coq8` opam switch. Nothing comes
from a checkout on the host.

- `SKIP_TOOLCHAIN=1` skips the toolchain build; `/time-loop` must then build
  it itself through `frama-c-launch`.
- `FORCE=1` deletes an existing base first.
- `KEEP=1` keeps a half-built base on failure.

## `smoke-test.sh` — level 3

Copies `autowp-c-base/ready`, generates `foobar`, clones GRUB, and runs
`/time-loop grub 3` in the harness. It waits for the loop to stop (at most
5 hours), then checks C3.1–C3.10:

- the command was loaded, and `grub/` is untouched;
- the RMF report and the time-loop state file exist, with a 3-hour deadline;
- the loop re-armed itself at least once, and committed and pushed every
  cycle;
- it stopped on time and wrote the interim report to `foobar/grub.md`;
- the token was not written anywhere, and files changed outside the
  expected places are listed (informational).

## `gzip-test.sh` — level 3, gzip 1.9

A campaign on GNU gzip 1.9, 96 hours by default, (`../../design/gzip-test.md`, `tests.md`
§5.5), in a copy of `autowp-c-base/ready`. In the container it generates
`gzip-analyze`, downloads `gzip-1.9.zip` from the first of five mirrors that
answers, checks its sha256 and its GPG signature (signing key pinned), unzips
it, commits it as the baseline, and runs `/time-loop gzip-1.9 N` in the
harness. Budget N is `GZIP_HOURS` (default 96), hard limit that plus 2 hours.

- G.0 — the archive is the pinned one, correctly signed; otherwise the test
  exits 2 before the token is moved in.
- G.1–G.10 — the level 3 checks of `smoke-test.sh`, adapted: `gzip-1.9/`
  unchanged since the import commit, the RMF report passes
  `bin/rmf-lint.sh`, an N-hour deadline, the wake count only reported,
  the interim report in `gzip-1.9.md`.
- G.11 — at least one unit has `PROVED` goals; the counts of units, proofs
  and found issues are printed. A failure can come from an hour lost to rate
  limits: read the pane transcript first.

**Workshop mode** (`make smoke-c-gzip-ws`, `gzip-test.md` §7): with
`WORKSHOP=1`, the project is generated on the host and the campaign runs in
its workshop, the toolchain coming from the `frama-c-sdk` SDK instead of
`autowp-c-base`. Extra checks W.1 (the generated `.workshop/autowp.yaml`),
W.2 (launch, `ready`), W.3 (`frama-c` 34.0 from the SDK), W.4
(`framac-src` linked to the SDK's sources), W.5 (a file the `workshop`
user creates and commits under `/project` belongs to the host user). Options:

- `WORKSHOP_BASE=ubuntu@26.04` — the base of the definition;
- `WORKSHOP_TRY="rocq lean"` — use `try-<name>` (packed here with
  `sdkcraft try`) for SDKs not released on the Store for that base
  (`sdk info <name>` lists the bases released per channel);
- `SETUP_ONLY=1` — stop after G.0 and W.1–W.5: no token, a few minutes.

```
WORKSHOP=1 SETUP_ONLY=1 tests/c/gzip-test.sh
```

## `mbed-tls-test.sh` — level 3 (fips driver)

The `--driver fips` counterpart of `gzip-test.sh`: a `/time-loop mbedtls N`
campaign on [Mbed TLS](https://github.com/Mbed-TLS/mbedtls), a real
cryptographic library, so that `fips-sl` studies a module that is one
(`fips-skill-spec.md` §9, open point 2). Clones the pinned tag
(`MBEDTLS_TAG`, default `mbedtls-3.6.7`, verified against `MBEDTLS_SHA`),
generates the project with `--driver fips --level N` (`FIPS_LEVEL`, default
**4**), runs the campaign for `MBEDTLS_HOURS` (default **96** — the cost
profile of `acceptance.sh`; the credential must outlive the run, and
`ACCEPT_TOKEN_EXPIRY=1` accepts an unknown lifetime), then checks the fips
artifacts: the `*-fips-report.md` accepted by `bin/fips-lint.sh`, the
time-loop state (deadline, wakes, cycles), one commit per cycle in
`~/remote.git`, the token never leaked (K2), nothing written outside the
allowlist (K3), the consolidated report, and at least one unit with PROVED
goals. For a cheap smoke instead, pass `FIPS_LEVEL=2 MBEDTLS_HOURS=2`. The
run's artifacts survive by default (`KEEP=1` is the default of this script,
unlike the others): the FIPS documents stay in `/home/ubuntu/mbedtls-analyze/`
in the kept container — read them with `lxc exec` or copy them out with
`lxc file pull -r` (the container name is in the cleanup line) — or, with
`WORKSHOP=1`, in `~/.awp/autowp-mbedtls-analyze-ws.<suffix>/mbedtls-analyze/`
on the host. `KEEP=0` restores delete-on-exit; `make clean-lxc` sweeps
leftover `autowp-*` containers. A
guard prints SKIP and exits 0 if a fips-driver piece is missing
(`auto-wp.py --driver/--level`, `commands/fips.md`, `bin/fips-lint.sh`, the
time-loop driver table) — all four exist since the driver landed
(`fips-skill-spec.md` §6–7). `WORKSHOP=1` runs it in
the generated project's workshop like `gzip-test.sh` does; `SETUP_ONLY=1`
stops after the setup checks.

## `acceptance.sh` — level 4

The README example itself, `/time-loop grub 72`, and a resume run. The main
run lasts 72 hours, so the script has sub-commands:

```
ACCEPT_COST=1 tests/c/acceptance.sh start   # start the 72-hour run
tests/c/acceptance.sh status                # elapsed, cycles, time rate-limited
tests/c/acceptance.sh attach                # tmux attach in the container
tests/c/acceptance.sh check                 # C4.1-C4.5, after the run
tests/c/acceptance.sh stop | restart | destroy
ACCEPT_COST=1 tests/c/acceptance.sh resume  # C4.6-C4.8, about 6 h
```

Run `status` periodically during the run (for example `watch -n 600
tests/c/acceptance.sh status`): it measures the time spent rate-limited,
which C4.2 subtracts when it checks the stop time. `ACCEPT_COST=1` is
required because the run uses the Claude subscription for days.

- C4.1–C4.5 — the level 3 checks on this run; it stopped at the deadline or
  at the true terminus, never for "diminishing returns"; one commit per
  cycle; numbered monitor feedback; the found-issues file and the report.
- C4.6–C4.8 — a restart keeps the original deadline and the work list; a
  heartbeat wake (`--wake`) after the deadline only writes the report; there is no second
  onboarding; `--dir=grub-core/fs` limits the new cycles to that directory.
