# Preface

Rules for the level-1 tests (`make test`: `tests/test_*.py`) and the
linters (`make lint`): hermeticity, the parallel runner, shellcheck,
ruff and mypy. Read with `tests/README.md` and `design/tests.md`.

IMPORTANT: Read the `.kb/agents.md` file.


# Laws

## §1 - No variable of the host reaches a test

Each test module starts with
`setUpModule, tearDownModule = hermetic.scrub, hermetic.restore`
(`tests/hermetic.py`): for the module, `os.environ` is the host's `PATH`,
`LANG=C.UTF-8`, a scratch `HOME` (its `.gitconfig` holds a test identity)
and a scratch `TMPDIR`, with `GIT_CONFIG_NOSYSTEM=1`. A helper that runs a
script builds its environment with `hermetic.minimal_env()`, never
`dict(os.environ)` of the host. A test that wants a variable sets it. A
new test module adds the two lines.

## §2 - A host capability is asked for by name, and skips without it

What only the host can give (a Lean toolchain: `CC_TEST_LAKE` or `lake` on
`PATH`; a Rocq toolchain: `CC_TEST_ROCQ` or `rocq` on `PATH`; a Coq 8.20.1, the
SDK switch's: `CC_TEST_COQ`, the directory of its `coqc` and `coqchk`, never
looked for on `PATH`; Frama-C:
`CC_TEST_FRAMAC` or `frama-c` on `PATH`, with its provers beside it; a `bwrap` that can create a user namespace; LXD; the imported
corpora) is probed in the test, read with `hermetic.host_env()` when it is
a variable, and the test skips with the reason. Never a default taken from
the host's environment. A test whose fixture names a version (the Rocq
typed file of `tests/test_depth.py` names Rocq 9.2 in its `tool:` line)
also skips, with the reason, on another version.

## §3 - The suite passes in a hostile environment

Before changing the helpers, run the suite with a `HOME` holding
`~/.claude/CLAUDE.md`, `settings.json`, `~/.config/opencode/opencode.json`
and no git identity; `CLAUDE_CODE_OAUTH_TOKEN`, `ANTHROPIC_API_KEY`,
`CC_*` (`CC_ACTOR_MIN_FREE_MB=999999999`, `CC_ACTOR_DEAD_MINUTES=0`,
`CC_TEST_ROCQ=/nonexistent/rocq`),
`GIT_DIR`/`GIT_INDEX_FILE`/`GIT_WORK_TREE`, `ROCQ_PYTHON_BIN` exported;
another `TMPDIR`; a `bwrap` first on `PATH` that cannot create a namespace;
`taskset -c 0,1`. It must stay green.

## §4 - Linters

`make lint` = `make check-scripts` (bash -n, modes, `shellcheck -x -S
warning` over `SCRIPTS` of the Makefile) + `ruff check .` (`ruff.toml`:
pyflakes and pycodestyle errors, line length 160, the compact style
ignored) + `mypy` on `MYPY_FILES` of the Makefile (`mypy.ini`: the defaults
plus `check_untyped_defs`, since the code has no annotations; `auto-wp.py`
is passed as a path, its name is not a module name; never `--strict`, and
never `ruff format`, which would rewrite the compact style). A file joins
`MYPY_FILES` once its findings are fixed, in the code: `mypy.ini` has no
per-module override. CI pins the three in
`tests/requirements-lint.txt`. `.shellcheckrc`
sets `source-path=SCRIPTDIR` so the `# shellcheck source=../lib/…`
directives resolve from any working directory; without it shellcheck
silently skipped the sourced libraries and reported their variables as
unused.


# Concepts

## Speed

`make test` runs `tests/parallel.py`: the test classes, the large ones cut
in parts of four, each in its own `python -m unittest` process, `JOBS` at
a time (default: the CPUs make may use). Every test owns its temporary
directories, so the parts share nothing. `python -m unittest discover -s
tests` still runs everything in one process.

`cc-actor.sh status --wait` looks again every 5 s; a stub session ends
within the first look. `TestCcActor.run_script` polls `status` without
`--wait` first, so the call returns at once;
`test_T22_status_wait_polls` keeps one real wait. Most of the remaining
time is CPU: each `cc-lint.sh` and `cc-actor.sh` call compiles its
4000-line Python heredoc again (about 0.13 s).
