# auto-wp tests

Tests for `auto-wp.py` and the projects it generates. The full specification,
with every check and its rationale, is `../design/tests.md`. This file says what is
here and how to run it.

## Levels

| Level | What | Where | Duration | Needs |
|---|---|---|---|---|
| 1 | program and template tests | host | minutes (in parallel) | Python 3.10+, git, PyYAML (`requirements.txt`) |
| 2 | `auto-wp.py` and the README clone step, on a stock image | fresh LXD container | minutes | LXD, network |
| 3 | a short campaign in the harness, or a tool-level regression | copy of a provisioned base container | 1–4 h | level 2, a harness credential |
| 4 | `/time-loop grub 72`, plus a resume run (C only) | copy of a provisioned base container | 72 h + 4 h | level 3 |

Run levels 1 and 2 after every change to `auto-wp.py` or the templates.
Levels 3 and 4 use a paid harness session and take hours: they are run by
hand, never by `make test` or `make test-l2`.

## Running

From the repository root:

```
python3 -m pip install -r tests/requirements.txt
make test            # level 1, JOBS processes (default: every CPU)
make test-l2         # level 2, C and Rust (or test-c-l2, test-rust-l2)
make test-c-mount-l2 # level 2, C: bin/launch_lxc.sh and its mounted project
make test-preflight  # level 2, host: bin/preflight.sh against LXD, Workshop, the Store
make test-provers    # level 2, workshop: --provers no-alt-ergo with the SDK's Frama-C
make test-install-l2 # level 2, by hand: install.sh in fresh LXD VMs, to a ready workshop
make check-scripts   # bash -n and shellcheck on every script
make lint            # check-scripts, then ruff and mypy (tests/requirements-lint.txt)
make help            # every target
```

Levels 3 and 4 need a provisioned base container first:

```
make provision-c     # or provision-rust; builds autowp-c-base (hours)
make smoke-c         # level 3, C
make identity-c      # level 3, C, tool level: the cc driver's identity gate, no token
make smoke-c-gzip    # level 3, C, gzip 1.9 (96 h by default, GZIP_HOURS)
make smoke-c-mbedtls # level 3, C, a fips campaign on Mbed TLS (level 4,
                     # 96 h by default)
make workspace-rust  # level 3, Rust, no token needed
make smoke-rust      # level 3, Rust
tests/c/acceptance.sh start   # level 4, see c/README.md
```

Each script prints `PASS: <id>`, `FAIL: <id>: <reason>`, `SKIP: <id>: ...`
or `INFO: <id>: ...` per check, and exits 0 only if no check failed. The
`make` targets also write a log to `tests/out/`.

## What is here

- `test_auto_wp.py` — level 1 program tests: the numbered tests of
  `auto-wp.md` §5 (layout, flags, usage errors, refusals, rollback, git,
  manifest, symlinks, exec bits, READMEs, tools), for both languages. It
  also covers `interactive-mode.md` T1–T8 using stdlib pseudo-terminals,
  open pipes, EOF and deterministic SIGINT injection during generation.
  It runs `auto-wp.py` in isolated directories and touches nothing else;
  `TMPDIR` may point inside the checkout (git discovery is bounded).
- `hermetic.py` — the environment every level-1 test module runs in: the
  host's `PATH`, a scratch `HOME` (with a git identity) and `TMPDIR`, and
  no other variable of the host (`../.kb/level1-tests.md`).
- A few level-1 tests use a toolchain of the host, asked for by name, and
  skip without it: `CC_TEST_LAKE` (or `lake` on `PATH`) for a Lean model,
  `CC_TEST_ROCQ` (or `rocq` on `PATH`) for `TestCcModelCheck.test_real_rocq`,
  the real Rocq gate; in a workshop with the `rocq` SDK it runs.
- `test_depth.py` — level 1: the depth format of `/cc`
  (`design/more-proofs-4.md`): the marker, the lexer `bin/cc-lint.sh
  --depth` on the fixtures of `cc7-sl/references/skeleton/depth/` and their
  canaries, the system sessions of `bin/cc-actor.sh`, C-V9 and C-D6, and
  the evaluation rules (R-DEPTH, H8, C-C16 to C-C22). Its probed classes
  run the typed reader `bin/cc-model-check.sh --depth` under Lean
  (`CC_TEST_LAKE`) and Rocq 9.2 (`CC_TEST_ROCQ`), and the frame example
  under Frama-C (`CC_TEST_FRAMAC`).
- `parallel.py` — what `make test` runs: the test classes in parallel
  processes. `python3 -m unittest discover -s tests` runs them in one.
- `test_templates.py` — level 1 template checks T1–T7 (`tests.md` §3.2):
  it reads `templates/` and checks what `auto-wp.py` copies byte for byte.
- `test_examples.py` — `examples/mini-c/` (the walkthrough of the e2e check)
  matches `tests/e2e/`: the unit, the mutants derived as `e2e/run.sh` derives
  them, and the figures its README quotes from the reports of one real run.
- `lib/` — shell helpers sourced by the container tests:
  - `lxc.sh` — LXD setup and container handling (pool, bridge, launch,
    copy, exec, push, cleanup), the PASS/FAIL reporting, and the mount
    round trip of the two checks that mount a host directory;
  - `secret.sh` — moves the harness credential into a container
    (`tests.md` §7);
  - `harness.sh` — starts the agent harness in `tmux` in a container and
    types a command (`tests.md` §3.5). `HARNESS=claude` (default) drives
    Claude Code; `HARNESS=opencode` drives OpenCode (its launcher exports
    the provider API key named by `AUTOWP_OPENCODE_KEY_ENV`, default
    `ANTHROPIC_API_KEY`, and runs `opencode --standalone`); `HARNESS=agy`
    drives Google Antigravity CLI (`agy --dangerously-skip-permissions`,
    exporting `GEMINI_API_KEY` with `"modelProvider": "gemini"`).
    Generation receives an explicit language and the same `--harness`
    value (the generator has no defaults), and launch rejects a
    mismatching manifest. `none`, unknown values and `copilot` fail before
    container or credential operations. `HARNESS_CREDENTIAL=file` is the
    only enabled mode; persisted credentials remain gated on Route A.
- `test_preflight.py` — level 1: `bin/preflight.sh` of a generated project,
  with stubs of `lxc`, `workshop` and `sdk` that replay `fixtures/preflight/`
  (`auto-wp.md` §4.1.1). `make test-preflight` runs it against the host's
  real tools (`c/preflight-test.sh`, level 2, no container).
- `test_installers.py` — level 1: the installers and their release side
  (`design/easy-install.md` §9.1): `install/render.sh` (the tag checks, the
  archive, the rendering), and `install/install.sh.in` rendered with a test
  tag and run with stub commands (`sudo`, `snap`, `lxc`, `multipass`,
  `curl`, ...) on the Linux, WSL and macOS routes, through a pipe and as a
  file, cut at every line. The PowerShell half is `tests/install/install.Tests.ps1`
  (Pester 5, P1-P6), run on Windows by `.github/workflows/installers.yml`;
  `tests/install/vm-test.sh` (`make test-install-l2`, by hand) runs the real
  `install.sh` in fresh LXD VMs.
- `test_download_sdk.py` — level 1: `bin/download-sdk-from-github.sh`
  offline, with stubs of `curl` (canned artifact list and zips), `df` and
  `gh`: `--help`, `--grep` (match, no match, option order, never `logs-*`),
  the disk check, the token header and the usage errors.
- `c/provers-test.sh` — level 2 (`make test-provers`): a project generated
  with `--provers no-alt-ergo`, in its workshop, with the SDK's Frama-C.
  `c/provers-measure.sh` is not a test: it is the script that measured the
  figures of `docs/provers.md`, to run in a workshop on units given as
  arguments.
- `test_harness.py` — fail-closed selection, prompt matching, OpenCode WAL
  transcripts, private-server configuration and the shared watchdog lifecycle.
- `test_docs.py` — the local links of the README and `docs/` resolve, the
  glossary holds its terms, the quick start shows the one-line installers
  and links to the careful path and the manual route of `docs/manual.md`,
  which shows them per platform, and `design/release-notes/v*.md` is the
  matching section of `CHANGELOG.md`.
- `c/` and `rust/` — the container tests for each language; see their
  README files.
- `out/` — logs written by the `make` targets. `make clean` removes it.

## LXD objects

The container tests create only objects named `autowp*`:

- the storage pool `autowp` and the bridge `autowp-net`, created when
  missing and kept;
- the base containers `autowp-c-base` and `autowp-rust-base`, each with a
  snapshot `ready`, kept;
- test containers `autowp-*`, deleted at the end of each script unless
  `KEEP=1` is set.

`c/mount-test.sh` runs the generated `bin/launch_lxc.sh`, which launches
its container with the default profile: that one container, also named
`autowp-*`, is on the default profile's pool.

They never change other containers, networks, profiles or pools. `make
clean-lxc` deletes leftover test containers and keeps the two bases.
Override the defaults with `AUTOWP_POOL`, `AUTOWP_NET` and `IMAGE`
(see the header of `lib/lxc.sh`).

## The harness credential

Levels 3 and 4 read a long-lived credential from `AUTOWP_TOKEN_FILE` (default
`~/.config/auto-wp/claude-oauth-token`, mode 600; with `HARNESS=opencode`,
`~/.config/auto-wp/opencode-provider-key`; with `HARNESS=agy`,
`~/.config/auto-wp/agy-api-key`). For Claude Code, create it
yourself once with `claude setup-token`. For OpenCode, write the provider API
key its launcher exports (an Anthropic key by default) into the file, mode
600. For Antigravity CLI (`agy`), write a Gemini API key (Google AI Studio)
into the file, mode 600. The scripts never read the host's
`~/.claude/.credentials.json`, OpenCode data directory (`opencode debug paths`,
including its database) or `~/.gemini/`, and never put the credential on a
command line, in LXD's configuration or in their output: it goes through
stdin into a tmpfs file in the container, which the launcher reads and
deletes. `tests.md` §7 explains why, and what an agent in the container can
still do with it.

## Differences from the README quick start

The container tests do not follow the generated README step by step. They
copy the project into the container instead of mounting it, and use
`~/remote.git` as the checkpoint remote instead of `~/foobar.git`, so that a
test run never writes into a host directory. Level 2 checks that the
in-container block of the C README starts with the lines it runs (C2.2).

Two checks mount on purpose, because that is the path users take and a copy
hides ownership problems. Both mount a project the test generated under
`~/.awp/`, never the checkout:

- **W.5**, in the Workshop mode of the campaign tests (run it without a
  token with `WORKSHOP=1 SETUP_ONLY=1 tests/c/gzip-test.sh`): the `workshop`
  user creates and commits a file under `/project`, and on the host the file
  and the commit must belong to the user who launched the workshop.
- **C2.9 and C2.10**, `c/mount-test.sh` (`make test-c-mount-l2`): the
  generated `bin/launch_lxc.sh` itself, with its `shift=true` mount, then
  the same round trip. They SKIP with LXD's reason when LXD refuses the
  shift.

Neither is in CI, like all of level 2: run them by hand.
