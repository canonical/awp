# Contributing to auto-wp

The canonical repository is
[canonical/awp](https://github.com/canonical/awp). Changes reach `main`
through pull requests there.

## Set up

You need Python 3.10 or later, git, and `make`. The generator itself uses
the standard library only. The tests need one more package:

```sh
git clone git@github.com:canonical/awp.git && cd awp
python3 -m pip install -r tests/requirements.txt   # PyYAML, for the tests only
```

`auto-wp.py` commits the project it generates, so git needs a `user.name`
and a `user.email`, or the initial-commit tests fail.

The container tests (levels 2 to 4) also need LXD, and the campaign tests
need [Workshop](https://ubuntu.com/workshop/docs/) and a harness credential
([docs/campaign-tests.md](docs/campaign-tests.md)).

## Run the tests

```sh
make test            # level 1: program and template tests (seconds)
make check-scripts   # bash -n, executable modes and shellcheck on every script
make lint            # check-scripts, then ruff and mypy (tests/requirements-lint.txt)
make help            # every target
```

`make test` must pass before a pull request; CI runs it on Python 3.10 and
3.12 (`.github/workflows/tests.yml`). Run `make lint` when you touch a
shell script or Python code; CI runs it too, with the versions of
`tests/requirements-lint.txt`.

The levels are described in [`design/tests.md`](design/tests.md) §2 and
[`tests/README.md`](tests/README.md):

| Level | What | Run it |
|---|---|---|
| 1 | program and template tests on the host | after every change, `make test` |
| 2 | the install steps in a fresh LXD container | after a change to `auto-wp.py` or the templates, `make test-l2` |
| 3 | a short campaign, or a tool-level regression | before a release and after a change to the skills; by hand, needs a credential |
| 4 | `/time-loop grub 72` and a resume run | by hand |

Levels 3 and 4 take hours and use a paid harness session. Read
[`.kb/container-test-operations.md`](.kb/container-test-operations.md)
before you drive one.

## Specifications first

Each feature has a specification under [`design/`](design/), and the tests
check what the specification says. A change of behaviour updates the
specification, the code and the tests together. The specifications are
listed in [docs/layout.md](docs/layout.md).

## The knowledge base

[`AGENTS.md`](AGENTS.md) lists the knowledge-base files under `.kb/`. Read
[`.kb/agents.md`](.kb/agents.md) first: it fixes their structure (Preface,
Laws, Concepts) and their rules. When you learn something the next
contributor, human or agent, needs, add it to the matching `.kb/*.md` file
and keep the list in `AGENTS.md` complete. Do not edit `.kb/agents.md`
itself.

## Corpus documents are never committed

`specs/` (FIPS 140-3) and `cc-specs/` (CC:2022) are tracked as an index
only: `MANIFEST.tsv`, `README.md`, the import script and `.gitignore`. The
PDFs, their text and the checklist stay local. Some ISO/IEC documents are
licensed per licensee and must never be quoted in a committed file or a
test fixture. Tests must pass on a fresh clone without the documents. The
rules are in [`.kb/fips-corpus.md`](.kb/fips-corpus.md) and
[`.kb/cc-corpus.md`](.kb/cc-corpus.md). Check `git status --short specs
cc-specs` before you commit.

## Commits

The history follows these conventions:

- The subject is one line in the imperative, often prefixed with the area
  it touches: `auto-wp: …`, `cc driver: …`, `spec: …`, `CI: …`,
  `frama-c-sdk: …`, `frama-c-patches 0012: …`.
- A commit that changes `VERSION` in `auto-wp.py` names the new version in
  its subject, for example `(0.6.0)`.
- The body says what changed and why, in short plain sentences. Work in
  progress says so, and lists what is not done or not verified.
- Work done with an agent carries a `Co-Authored-By:` trailer naming it.
- One topic per commit. Do not commit generated projects, test logs
  (`tests/out/`) or corpus documents.

Record user-visible changes in [CHANGELOG.md](CHANGELOG.md), under
*Unreleased*.

## Propose a change

1. Branch from `main`.
2. Make the change with its specification and tests.
3. Run `make test`, and `make lint` if you touched a script or Python code.
4. Open a pull request against `canonical/awp`. Say what changed, why, and
   which test levels you ran.
5. CI must pass before the pull request is merged.

This applies to the maintainers too: from 0.11.0 on, every change reaches
`main` through a pull request, never a direct push. The only exception is
an urgent repair of a broken `main`, and it is said so in the commit.

Report a security problem privately, as [SECURITY.md](SECURITY.md) says,
not in a pull request or an issue.
