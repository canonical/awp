# Plan: answering the Gemini review

Status: draft for review, revision 2, 2026-12-14. Nothing here is started.
Revision 2 takes in an independent review of revision 1 (Fable, 2026-12-14):
false claims corrected, items 3 and 4 split, the order changed so that a
concrete artefact comes first, and each decision stated with its
consequences. Alt-Ergo stays in the SDKs (decided 2026-12-14).

The review (`gemini-review.md`) describes the repository as it was around
0.8.x: no tags, `spec/`, a long README. Since then 0.11.0 has been tagged.
Each point below is **done** (no work), **declined** (with the reason, for
you to ratify) or a **work item** (section 3).

**How the work lands.** One pull request per item or sub-item, merged by
you after CI passes. Each pull request adds its line to `CHANGELOG.md`
under *Unreleased* and, where it changes the generator, the matching
specification in `design/` (`CONTRIBUTING.md`, "Specifications first").
The target is 0.12.0. `gemini-review.md` and this plan go to
`design/reviews/` with the first pull request.

## 1. Already done in 0.11.0

| Review point | Where it stands |
|---|---|
| Tags (§1 table, §4) | `v0.11.0` is tagged and pushed, and `CHANGELOG.md` covers 0.1.0 to 0.11.0. A `v0.8.0-alpha` tag would point backwards. **Not done:** a GitHub Release (none exists), and `README.md:17` still says "There are no releases" (item 1). |
| Dense README (§3) | The README is one screen; the details are in `docs/`. |
| `ruff` in CI (§1) | The CI `lint` job runs ruff and shellcheck at the versions pinned in `tests/requirements-lint.txt`; `make lint` uses whatever is installed. `ruff format` and mypy are not run (section 2, item 6). |
| Spec-first culture (praise) | Kept; `spec/` is now `design/`. |
| Cloud CI runners (§1 table, Platform) | A stock GitHub runner already runs a generated project (`.github/workflows/e2e.yml`) and builds the SDKs with LXD (`.github/workflows/sdks.yml`). Item 1 says so in the docs. |

## 2. Declined, or kept smaller than asked — for you to ratify

- **`mypy --strict` and `ruff format --check` at once.** `ruff.toml`
  ignores the compact style on purpose, so a format pass would rewrite most
  lines and bury real changes. Item 6 brings in mypy gradually instead.
- **Refusing a run when no "unrestricted" Alt-Ergo is found** (§2). A
  program cannot tell under which licence a binary is used. Alt-Ergo stays
  in the SDKs; item 3c offers a prover set without it.
- **An OCI image or devcontainer as an alternative to Workshop.** An image
  built from the same SDK recipe, with the same patch stamp, is feasible.
  It is declined for its cost: a second artefact to build, publish and keep
  identical to the SDK on four platforms. `tests/e2e/run.sh` (docker,
  podman or bubblewrap) already runs one smoke proof without LXD, with the
  stock Frama-C.
- **Splitting `auto-wp.py` into a `src/autowp/` package.** At 939 lines one
  module still reads well, and the split would collide with every open
  change to the generator. Revisit when the file passes about 1,500 lines
  or gains a second entry point.
- **Running the pre-flight check during generation** (§3 allows it).
  Generation must keep working offline and in CI; item 7 is a separate
  command.

## 3. Work items

In the proposed order. "Your action" marks what only you can do.

### Item 1: docs for newcomers, platforms, and the release (small PR)

Review §3 (jargon, limitations) and the §1 Platform row.

- **README:** one sentence on what a Squeeze Loop is (disjoint actors
  check each other's work between an upper and a lower bound, so that a
  plausible but wrong result is caught), with the existing link. Replace
  "There are no releases" with the current status (tagged from 0.11.0).
  The quick start clones over https, not SSH.
- **`docs/glossary.md`:** Squeeze Loop, ledger, verdict, residue, the
  gates (A, B, C, Φ…), Gate-A volume, FIPS level budget, driver, harness,
  SDK, campaign. `docs/limitations.md` links each term it uses.
- **`docs/usage.md`, "Platforms":** a short section of links, not a
  rewrite. The arm64 and macOS routes are already in `sdks/README.md`
  ("arm64") and in way B of the generated READMEs, including the warning
  against `multipass mount`. It adds what is tested where (amd64 Linux
  with LXD and snapd; arm64 built in CI, not yet published; stock CI
  runners for the e2e job).
- **Your action:** publish a GitHub Release for `v0.11.0` with the
  0.11.0 section of `CHANGELOG.md` as its notes (`gh release create
  v0.11.0 --notes-file …`; I can prepare the notes file).

The "what a campaign leaves" ledger excerpt moves to item 4: no ledger of
a real run is in git today.

### Item 4a: a miniature walkthrough without a campaign (small PR)

Review §3, "5-minute walkthrough". It needs no harness account.

- `examples/mini-c/`: `sum.c` without its annotations, the annotated
  `tests/e2e/sum.c`, the WP report of `make e2e` (17/17 goals), and the
  two mutants with their refuted goals (14/17, 16/17), all copied from one
  real run of `tests/e2e/run.sh`. A README walks through them in five
  minutes and says plainly that the contract is **hand-written**: this
  shows what WP checks and how a vacuous contract is caught, not what a
  campaign produces.
- A test checks that the files under `examples/mini-c/` match what
  `tests/e2e/` holds, so the example cannot drift from the job.

### Item 2: Frama-C patch tracking (small PR, then your action)

Review §4. The table in `templates/c/tools/frama-c-patches/README.md` has
an "upstream status" column: 0001, 0002, 0008 and 0015 say "not
submitted"; 0009 to 0014 name an internal specification. None has been
submitted (the note above the table says so). Three more directories hold
unnumbered work: `cabs2cil-c23-auto/`, `lsl-mul-pow2-regression/`,
`wp-cbits-bound-lemmas/`.

- **The table:** add the columns **upstream reference** (issue or merge
  request, `-` until one exists) and **drop when** (the Frama-C version or
  upstream change that makes the patch unnecessary). Fix the "Pinned
  version" line, which says Alt-Ergo 2.6.3; the SDK pins 2.6.4.
- **Before drafting:** reproduce each defect on stock Frama-C 32.1 (the
  e2e image makes it cheap) and check whether current upstream already
  fixes it. 0009 to 0011 are soundness defects and may be fixed.
- **The drafts** go to `design/frama-c-upstream/<nnnn>.md`, not next to
  the patches: everything under `templates/c/tools/frama-c-patches/` is
  copied into each generated project and into the SDK, and a push that
  touches `templates/c/tools/**` starts the 16-job SDK build. The same
  pull request excludes `*.md` from that workflow's paths. The identity
  stamp covers only `apply.sh` and `0*.patch`, so the README edit does
  not change it.
- **Your action:** file them (see decision D4). A follow-up pull request
  records the links, and `docs/limitations.md` is updated.

### Item 7: a pre-flight check (medium PR)

Review §3, "doctor". A launch fails late with `SDK: Revision not found`
when an SDK has no revision for the project's base on its channel.

- **Where it lives:** in the generated project, as `bin/preflight.sh`, run
  on the host before `workshop launch`, so it works without the clone of
  this repository. (`auto-wp.py --doctor` was the alternative; a
  `--doctor [DIR]` reusing the positional argument that means "create"
  would be confusing.)
- **What it checks:** LXD installed, initialised, and the user in the
  `lxd` group; the `workshop` snap; the host architecture (the Store has
  amd64 revisions only today); free disk space; and, for each SDK of
  `.workshop/autowp.yaml`, a revision for the project's base on its
  channel. Each failure prints the command that fixes it. No token check:
  users log in inside the container.
- **Parsing:** the definition has a fixed shape, so a line parser reads
  it (no YAML library), skipping `project-autowp-packages` and `try-*`
  names as `tests/lib/workshop.sh` does.
- **Network:** the Store check needs it. "Could not reach the Store" is
  reported apart from "revision missing".
- **Tests:** level 1 with stubs of `lxc`, `workshop` and `sdk` that
  replay captured real output (neutralised: `sdk info` lists the user's
  project paths); one level-2 run. `design/auto-wp.md` gains the script.

### Item 8: the mounted project directory, tested (small PR)

Review §4. The level-2 tests copy the project into the container; users
mount it. Ownership problems on a mounted project are not tested.

- The token-free Workshop setup run (`WORKSHOP=1 SETUP_ONLY=1`, checks
  W.1 to W.4) already does a real `workshop launch` with `/project`
  mounted. Add **W.5**: as the `workshop` user, create, commit and delete a
  file under `/project`, and check that on the host the file belonged to
  the host user. This tests the path users take, not a re-typed mount.
- For the plain-LXD route, a check that runs `bin/launch_lxc.sh` itself
  (its `shift=true` mount) on a project under `~/.awp/`, not `/tmp` (which
  may be tmpfs without idmapped mounts), and skips with the reason when
  LXD refuses the shift.
- `design/tests.md` (its "tar pipe, never a bind mount" rule) and
  `tests/README.md` are amended: these two checks mount on purpose, in
  a directory the test owns. Level 2 is not in CI; these run by hand.

### Item 6: gradual type checking (small PR)

Review §1. mypy at a pinned version, default settings, on `auto-wp.py`,
`tests/hermetic.py`, `tests/parallel.py` and the three SDK MCP adapters
(`sdks/*/mcp/`), in the CI `lint` job and `make lint`. Its findings are
fixed. The import scripts and `time-loop-watchdog.py` follow later. If
mypy does not take the hyphenated `auto-wp.py` as a module, it is checked
as a file path.

### Item 3: one prover list, and `--provers no-alt-ergo`

Review §2. Alt-Ergo 2.6.4 is under the OCamlPro Non-Commercial Purpose
Licence (`design/non-commercial-licence-alt-ergo.md`). **It stays in the
SDKs.** The option is a configuration choice with a descriptive name; it
makes no legal claim and does not police use.

**3a. One source of the prover list (small PR, no change in behaviour).**
The list is written in many places: `alt-ergo,z3` in
`framac-smoke.sh`, `framac-mutation-probe.sh` and
`framac-consistency-probe.sh`; Alt-Ergo alone in `framac-canary.sh`;
"Alt-Ergo / Z3 / CVC5" in `framac-gen-verdicts.sh` (the C SDK has no
CVC5); and 59 template files mention Alt-Ergo. The scripts read the list
from `config/auto-wp.json`, a `provers` key that falls back to
`alt-ergo,z3` when absent, so existing projects behave as today. The
skills say "the project's prover list" where they give a literal one.

**3b. The option (medium PR).**
- `auto-wp.py --provers all|no-alt-ergo`, default `all` (today's
  behaviour). `no-alt-ergo` writes `"provers": "z3,coq"` for C (Coq is
  already in the SDK and is a WP prover). For Rust, the Why3 strategy
  lives in each crate's `why3find.json`, which `cargo creusot new` writes
  during the campaign; the Creusot skills are told to remove Alt-Ergo
  from it when the project's list excludes it.
- The generated README states the prover list. It already carries
  Alt-Ergo's licence notice (`templates/c/README.md`,
  `templates/rust/README.md`); with `no-alt-ergo` it adds one sentence
  saying that Alt-Ergo is still installed in the SDK and that the option
  sets what the tools and skills use, not what an agent can call.
- **Not changed:** the SDK and its `check-health` hook, which requires
  Alt-Ergo, Z3 and Coq in `frama-c -wp-detect`; Alt-Ergo stays installed.
- **Mid-campaign:** the list is fixed when the project is generated.
  Changing it during a campaign invalidates WP caches, Creusot
  `proof.json` replays and, under the `cc` driver, the tool-identity
  baseline (rule C-C10); the README says to regenerate instead.
- **What it costs:** measured, not guessed: `sum.c` and a sample of gzip
  units, run with both lists **in the SDK** (the stock image of the e2e
  job has no Z3). The figures go into `docs/`.
- **Tests:** the option in `tests/test_auto_wp.py` (manifest, README,
  refusal of an unknown value, the fallback for a project without the
  key); the scripts reading the list (template tests); the measurement
  at level 2. `design/auto-wp.md` gains the option.

**3c. CVC5 in `frama-c-sdk`: deferred.** It would mean an SDK rebuild and
upload on four platforms. Decide after the measurement of 3b shows
whether Z3 and Coq are too weak alone.

### Item 4b: one real campaign result (campaign time)

The 2-hour gzip run (the last attempt hit the account's usage limit after
about 25 minutes). Once it has run, `examples/rmf/gzip/` holds what was
proved, the hours, the cost where the records give it, and what is left,
from the kept project's own files, with the ledger excerpt that item 1
deferred. Before anything leaves the kept project, it is checked for
tokens, account and session ids (`.kb/cc-corpus.md` §6). A one-hour
campaign on `sum.c` is not planned: a 10-line function shows little.

### Item 5: packaging (large, deferred unless you decide otherwise)

Review §1. `auto-wp.py` is run as `python3 auto-wp.py` and reads
`templates/`, `specs/` and `cc-specs/` next to it.

- **The corpus problem.** The `fips` and `cc` drivers read corpora that
  users import into `specs/` and `cc-specs/` next to the script. Installed
  with pipx, that is inside site-packages, which an upgrade wipes. A
  packaged tool needs a user data directory (for example
  `~/.local/share/auto-wp/`) or a `--corpus-dir` option.
- **The leak risk.** `.kb/*-corpus.md` forbid shipping corpus texts. A
  clean CI clone never has them, so a "no corpus in the wheel" check would
  always pass. The test plants sentinel files in `specs/text/`,
  `specs/checklist/`, `specs/pdf/` and `cc-specs/text/`, builds the sdist
  and the wheel, and fails if any appears; package data is an explicit
  allowlist, never a glob.
- **Also open:** `VERSION` in one place for both routes; the executable
  bits of the template scripts through a wheel; the test that copies
  `auto-wp.py` and `templates/` as a private program; whether to reserve
  a PyPI name.
- **A smaller first step:** phase 1 for the `rmf` driver only, with
  `fips` and `cc` refused from an installed copy until the corpus location
  is settled.

## 4. Order

| # | Item | Size | Needs from you |
|---|---|---|---|
| 1 | 1. Docs, platforms, release | small | the GitHub Release |
| 2 | 4a. Mini walkthrough | small | — |
| 3 | 2. Patch tracking | small | D4 |
| 4 | 7. Pre-flight check | medium | — |
| 5 | 8. Mounted project tests | small | a level-2 run |
| 6 | 6. mypy | small | — |
| 7 | 3a. One prover list | small | — |
| 8 | 3b. `--provers no-alt-ergo` | medium | D1 |
| 9 | 5. Packaging | large | D2 |
| — | 4b. gzip result | campaign | D3 |
| — | 3c. CVC5 in the SDK | rebuild | after 3b's figures |

Items 1, 4a and 2 touch no shared file and can be open together. Items 3,
5, 6 and 7 all edit `auto-wp.py`: one at a time. Item 5, if done, lands
alone, with nothing else open on `auto-wp.py`.

## 5. Decisions for you

- **D0, ratify section 2.** The five declines stand, or name the ones to
  reopen.
- **D1, item 3b.** The default stays `all` (recommended): every campaign
  keeps its proof rate, and `no-alt-ergo` is opt-in. Making `no-alt-ergo`
  the default would lower proof rates for every campaign; decide that only
  after the measurement.
- **D2, item 5.**
  - (a) Defer packaging while the tool is a clone-and-run prototype
    (recommended).
  - (b) Phase 1 for `rmf` only: pipx and uv installs work, `fips` and
    `cc` need the clone.
  - (c) Full packaging: also a user data directory for the corpora, and
    two launch routes to test from then on.
- **D3, item 4b.** Which harness account runs the 2-hour gzip campaign,
  and when. Budget: about 3 hours of the account's quota (40 minutes of
  workshop setup, 2 hours of campaign). Published whatever it proves, as
  long as it ran to its deadline; a run cut short by a limit is rerun,
  not published.
- **D4, item 2.**
  - (a) File all reports under your account, as GitLab issues first.
  - (b) File only the three soundness reports (0009 to 0011) first
    (recommended: they matter most to Frama-C users, and the answers
    show how the others will be received).
  - (c) Do not file; keep the drafts and the new columns only.
- **Item 1, your action.** Publish the `v0.11.0` GitHub Release.
- **arm64.** Testing the arm64 SDKs in an arm64 VM and uploading them is
  hours per SDK (`sdks/README.md`). Until then, the docs say "built, not
  yet published".
