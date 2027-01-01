---
description: Run the cleanroom (English extraction, code-blind model, WP enforcement) then the CC-EAL7-ready evaluation on a directory
argument-hint: <source-dir> [artifact-prefix] [--from=<phase>] [--to=<phase>] [--dir=<subdir>] [--readiness-only] [--fresh] [--no-coq] [--machdep=<name>]
---

Run the `cc` campaign on the target directory: the **Three-Step Cleanroom Methodology** (English
extraction, code-blind model in Lean or Rocq, WP enforcement), then the **CC-EAL7-ready process** (the Common
Criteria CC:2022 evaluator workflow at EAL7 over the model, the pristine C and the ACSL/WP overlay).

> This is a CC-EAL7-ready assessment, not a certification. No certificate is granted or implied: a
> real certification requires a certification body working with a licensed evaluation facility.

The skills this command drives, all under `config/skills/`:

| Phase | Skill | Its references |
|---|---|---|
| 1, 2 (`extract`, `model`) | `cleanroom-sl` | `config/skills/cleanroom-sl/references/barrier.md` (the barrier policy, the launcher, the record), `outline-format.md`, `architecture-outline.md`, `model-authoring.md`, `prompts/` |
| 3 (`enforce`) | `frama-c-launch`, then `model-acsl-monitoring` driving `model-acsl-sl` | `config/skills/model-acsl-sl/references/obligation-kinds.md`, `config/skills/model-acsl-monitoring/references/overlay-ledgers.md` |
| 4, 5 (`evaluate`) | `cc7-sl`, with the evaluator knowledge of `cc-eal7` | `config/skills/cc7-sl/references/report-format.md` (every format, one home), `toe-profile.md`, `decisions.md`; `config/skills/cc-eal7/references/` |

Under `/time-loop` this command is driven as `config/skills/time-loop/references/cc-cycle.md` says.

**`/cc` itself neither commits nor pushes, and it never signs, sends, publishes or lands
anything.** The checkpoint commit is `/time-loop`'s, and a push needs decision `H6` (see
`config/skills/time-loop/references/cc-cycle.md`).

## Resolve these placeholders first

Parse the raw arguments `$ARGUMENTS`. **Any `--`-prefixed token is a flag and is stripped before the
positionals are read** (value-bearing flags such as `--from=model` or `--dir=src/lib` carry their
value after `=`; it is not a positional).

- `DIR` = the **first** positional token: the source directory under analysis (may be nested). If
  there is none, stop and ask which directory.
- `PREFIX` = the **second** positional token if present, else a short **root-safe slug** of `DIR`
  (replace `/` with `-`; `zephyr/kernel` -> `zephyr-kernel`). So `/cc toy toy-analysis` gives
  DIR=`toy`, PREFIX=`toy-analysis`.
- **Verify `DIR/` exists** (`ls -d DIR`); if not, stop and report rather than proceeding on a
  mis-parsed path.
- **Every artifact lives at the project root, never inside `DIR/`**, which stays pristine: the
  baseline (`bin/cc-baseline-verify.sh`) pins it and the overlay must only add annotations to it.
- Substitute `DIR` and `PREFIX` in every path below.

## Flags

The phases have names: `extract` (phase 1), `model` (phase 2), `enforce` (phase 3), `evaluate`
(phases 4 and 5). Phase 0 always runs.

| Flag | Effect |
|---|---|
| `--from=extract\|model\|enforce\|evaluate` | start at that phase and reuse what the earlier phases left. Default: `extract`. It is an error when the input of that phase is missing: `model` needs the two step-1 files; `enforce` and `evaluate` need a model (`record` or `adopted`) |
| `--to=extract\|model\|enforce\|evaluate` | stop after that phase and report its gate. Default: `evaluate`. `--to` earlier than `--from` is an error |
| `--readiness-only` | stop after phase R of phase 4, at `READINESS-DONE`. With `--from=evaluate` it needs the model only: the overlay may be absent (`overlay_dir` is then `null`) and the tool-identity check is not required |
| `--dir=<subdir>` | the scope of the campaign: a subdirectory of `DIR/`, recorded as `scope_dir` in `toe.json` on the first run. Later runs reuse the recorded value; a different value is an error without `--fresh`. Default: `.` |
| `--fresh` (`--force` is a synonym: `/time-loop` forwards both) | skip the reuse decisions of phase 0 and run every requested phase again; the model is rebuilt by an Author B that is not given the old one, and promoted with `changed-modules: ALL`. It does not re-pin the baseline, and it never deletes `gaps/`, a `DECIDED` row, a row of `PREFIX-barrier.tsv`, or a file whose approval is a `human:` row |
| `--no-coq`, `--machdep=<name>` | as in the other campaign commands: no escalation of hard goals to interactive Coq in phase 3; Frama-C's machine model for phase 3 (forwarded to `frama-c-launch`, which pins it in the onboarding package; the real build is still required). Without `--no-coq` the escalation is still a working run: a goal proved by Coq is not banked in version 1 (`bin/cc-insert.sh run` refuses `coq`, `rocq`, `script` and `tip`), and its catalogue row stays `OPEN` or `TOOL-LIMIT` |

`--linux` and `--full-tu` are **refused** with a message: `/cc` has no Linux-kernel onboarding profile.
Any other unknown flag is refused the same way.

**What the scope changes.** `--dir` gives a campaign a TOE smaller than `DIR/`, which EAL7 needs in
practice. In phase 1 the function list and the outline cover the functions defined in files under
`DIR/<subdir>`; the default boundary of decision `H1` is `DIR/<subdir>`; in phase 3 the onboarding
still covers the real build of the whole of `DIR/`, the catalogue targets units under the scope, and
a function outside the scope that the scope calls is a stub with a contract, hence a row of
`tcb.tsv`. The baseline and the search for documentation cover the whole of `DIR/`.

## Artifacts

| Artifact | Written by | Kind |
|---|---|---|
| `PREFIX-fun.json` | phase 1, Author A | the outline |
| `PREFIX-architecture.md` | phase 1, the intent author; or a human | the architectural intent |
| `PREFIX-barrier.tsv` | `bin/cc-actor.sh` and the coordinator; a human for `human:` rows | the barrier record |
| `PREFIX-intent/` | a human, optional | documents a human supplies as sources of intent |
| `PREFIX-fun.next.json`, `PREFIX-architecture.next.md`, `PREFIX-formal.next/` | phases 1 and 2, a model change | candidates; none is ever read as a file of record |
| `PREFIX-formal.next.untrusted-<actor>/` | phase 2, a system session's `collect` | a `PREFIX-formal.next/` that no collected model author produced, moved aside and not laid upon (the launch record's `moved-aside:` line holds its digest); never read again: delete it once you know where it came from |
| `PREFIX-formal/` | phase 2, by promotion; or a human, for an adopted model | the Lake project |
| `PREFIX-formal.rejected/` | the coordinator | a model set aside after a breach, or a replaced adopted model: kept for a human, never staged, enforced or evaluated |
| `PREFIX-acsl/` | phase 3 | the overlay, with `catalogue.tsv`, `tcb.tsv`, `verdicts.tsv`, `scripts/`, `patches/` (the name of the other drivers, so `bin/ledger` and `bin/check-delivery` find it) |
| `PREFIX-acsl/insertions/` | phase 3 | the insertion files, `<unit>.ins` at the unit's path: annotations where a macro builds the code, which `bin/cc-insert.sh` places in the preprocessed unit and `bin/cc-baseline-verify.sh` rebuilds and checks |
| `PREFIX-acsl/pp-args.tsv` | phase 3 (onboarding) | the parsing options of each unit, one JSON array per row, the only parsing context of `bin/cc-insert.sh` |
| `PREFIX-acsl/pp-pins.tsv` | phase 3 (onboarding) | the generated force-included headers of the build tree, pinned by sha256 |
| `PREFIX-found-issues.md` | phase 3 and phase 4 | consolidated, format `config/skills/sl-monitoring-sl/references/found-issues-format.md`: a legend, an Index, one `FI-<n>` section per finding |
| `PREFIX-cc7/` | phases 0, 4, 5 | the evaluation's write target (`toe.json`, `DECISIONS.md`, `GAPS.tsv`, `gaps/`, `repro/`, the reports) |

**The state of the model** is one word, printed by `bin/cc-lint.sh --state PREFIX` (`model:`):
`record` when `PREFIX-barrier.tsv` exists and `PREFIX-formal/AUDIT.md` starts with the computed head
(the *model of record*); `adopted` when `PREFIX-formal/` exists and there is no
`PREFIX-barrier.tsv` (a model made elsewhere); `none` otherwise.

---

## Phase 0 — reconcile and preflight

The campaign is resumable and idempotent. In order:

1. Create `PREFIX-cc7/` if needed, with `gaps/`, `repro/` and a `GAPS.tsv` that holds its header
   (`report-format.md`). On the first run pin the baseline with
   `bin/cc-baseline-verify.sh --pin PREFIX DIR` and store the printed `baseline` object in
   `toe.json`. On later runs `bin/cc-baseline-verify.sh PREFIX` must exit 0. A failure that
   starts `cc-baseline-verify: tree:` is the hold `baseline`; one that starts `overlay:` is no
   hold but an overlay to repair (the paragraph after the hold table). A baseline is pinned
   once: `--fresh` does not re-pin, and a campaign on a changed source tree uses a new prefix.
2. **Recover.** If `PREFIX-cc7/repro/promotion.txt` exists, complete the promotion
   (`config/skills/cleanroom-sl/references/barrier.md`, *Promoting a model*). For each launch record
   `PREFIX-cc7/repro/launch-<actor>.txt` without a `collected:` line, run
   `bin/cc-actor.sh status ACTOR PREFIX` and, unless the session is still running,
   `bin/cc-actor.sh collect ACTOR PREFIX`. Candidates are kept: a step that spans several runs
   resumes from them.
3. **The push guard.** Run `bin/cc-pre-push.sh --install`, then `bin/cc-pre-push.sh --check`, and
   store the answer in `toe.json` (`push_guard`: `EFFECTIVE`, `INEFFECTIVE` or `NO-REPOSITORY`). A
   guard that is not `EFFECTIVE` blocks no phase of `/cc`, which never pushes; the report says so in
   its first lines.
4. Write or update `toe.json` (`config/skills/cc7-sl/references/toe-profile.md`): the computed keys
   are pasted from `bin/cc-lint.sh --state PREFIX`; `barrier` is the path of the barrier file, or
   `null` when there is none; `overlay_dir` is `PREFIX-acsl` as soon as that directory exists, and
   `null` only before. Then `--state` must print `profile: consistent`: every `profile:
   INCONSISTENT` line names a key to set now (rule C-C0 fails on the same). Create `DECISIONS.md` if needed and add every `H#` row that is
   missing, at `PENDING` (a human may have written the file before the first run). Add the missing
   `H3.<n>` rows for the home lines of `IDEALIZATIONS.md` and refresh the digest of those that are
   not `DECIDED`; with a model of depth format 2, the same for the `H9.<n>` rows of its `differs`
   rows (the `differs:` lines of `--state`), which stay `PENDING` until they are decided, never
   `ASSUMED`: by a person, or by the bench's `agent-simulated` decision, which the bench writes from
   outside the campaign on the person's standing decision (*Agent-simulated `H9.<n>` rows*,
   `decisions.md`). No session of the campaign writes or changes an `H9.<n>` row; act on a row
   `DECIDED` with `By` `agent-simulated` as decided, print it with the marker, and do not hold on who
   wrote it. **Never change a `DECIDED` row**, and never write one. The file is one Markdown
   table in the fixed form of `config/skills/cc7-sl/references/report-format.md` (*`DECISIONS.md`*):
   every row from `|` to `|`, no `|` outside the table, no escaped pipe, no HTML tag. Rule C-C17
   fails and the push guard refuses on any other form.
5. **The record, when the model is `record`.** Run `bin/cc-lint.sh --barrier PREFIX` and
   `bin/cc-lint.sh --audit PREFIX`. A step-1 file that no longer has an approved row, or a model
   whose digest is not the recorded one (a `mismatch` line), was edited outside the process: it is
   restored from the last commit when the committed version has the recorded digest; otherwise the
   hold is `record-mismatch`. An architecture that still has its text row and lacks only the
   `human:` row for its digest was not edited: it is a model built before the review of the intent
   was required, or a row that was removed, and the hold is `intent-unreviewed` (phase 1, step 5;
   the model of record is kept). A breach shown by either command is handled as `barrier.md` says (*A
   breach is a gate*): the model is set aside to `PREFIX-formal.rejected/` and rebuilt.
6. The checks each requested phase needs:

   | Check | Needed by | Hold reason when it fails |
   |---|---|---|
   | the skill of the phase is installed (`config/skills/<name>/SKILL.md`) | each phase, for its own skill | `missing-skill:<name>` |
   | `bin/framac-identity.sh` exits 0 | `enforce`; `evaluate` without `--readiness-only` | `tool-identity:<suffix>` |
   | `cc-specs/text/` holds `CC2022-P3`, `CC2022-P5` and `CEM2022` | `evaluate` | `corpus:<ids>` |

   A failed check does not stop the phases that do not need it: `/cc` runs every requested phase
   that precedes the first blocked one, then ends at `PREFLIGHT-HOLD`. A run with `--to=model`
   needs neither the corpus nor Frama-C. Store the identity line of `bin/framac-identity.sh` in
   `PREFIX-cc7/repro/tool-identity.txt` and in `toe.json` (`tool_identity`), at every run in which
   the check ran: it is never `null` once the overlay holds a ledger row. A missing corpus text
   is fixed with `cc-specs/import-cc-specs.py --download` (it asks the person first) or
   `cc-specs/import-cc-specs.py <directory holding the PDFs>` (see `cc-specs/README.md`); its ids
   go to `corpus_missing`.
7. Store the holds found in steps 1, 5 and 6, by the barrier gate and by the `model-blocked:` line
   of `bin/cc-lint.sh --state PREFIX` (a line other than `model-blocked: -`) and its `baseline:`
   line (`baseline: FAIL tree …`: the hold `baseline`) in `toe.json` (`hold`, in the order of the
   hold table below), replacing the previous list: a hold that is not found again is lifted. A
   `baseline: FAIL overlay …` line is no hold: `--state` prints `profile: INCONSISTENT` until the
   overlay is repaired.
8. Decide, per phase, `reuse`, `continue` or `(re)generate`, and **say so up front**. A phase is
   reused when its output exists and passes its gate:

   | Phase | Reused when | Otherwise |
   |---|---|---|
   | 1 | `bin/cc-lint.sh --outline PREFIX-fun.json --functions PREFIX-cc7/repro/functions.txt` (with `--exclude PREFIX-cc7/repro/functions-excluded.txt` once that list exists) exits 0, `bin/cc-lint.sh --barrier PREFIX` exits 0, and no open gap document addressed to `cleanroom-sl` is due (one that carries a `**Waiting:**` line for the current inputs is not due, except `**Waiting:** intent-unreviewed`, whose candidate gate is run again at every run: phase 1, step 5) | with a model of record and a due gap: `continue`, the model-change transaction of `barrier.md`. Without a model: (re)generate, resuming from the files and launch records that exist |
   | 2 | the model's gate passes in `PREFIX-formal/` (a Lean model: `lake build` is green and `bin/cc-model-check.sh PREFIX-formal` prints `MODEL-CHECK PASS`, which replays the model in a fresh kernel environment; a Rocq model, `model_language` `rocq` of `config/auto-wp.json`: `bin/cc-model-check.sh PREFIX-formal` prints `MODEL-CHECK PASS`) and, for a model of record, `bin/cc-lint.sh --audit PREFIX` exits 0 and prints the digests of the two current step-1 files | input digests that differ: `continue`, a new Author B updates the model, which is promoted with the computed `changed-modules:`. A breach: regenerate |
   | 3 | `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` exits 0 and no open gap document is addressed to `model-acsl-monitoring` | `continue` on the `OPEN` rows and on those gaps |
   | 4 | never as a whole | when `.workunits.tsv` exists: `continue` on the `PENDING` rows, the absent-evidence rows, the rows the open gaps name, and the rows of gaps closed since the last pass |

**Adopting a model.** `/cc DIR PREFIX --from=evaluate` (or `--from=enforce`) on a prefix that has no
`PREFIX-barrier.tsv` adopts a model made elsewhere. A human first gives the files the pinned names:
`PREFIX-fun.json` (it must pass rules C-O0 to C-O2 of `bin/cc-lint.sh --outline`),
`PREFIX-architecture.md` (any Markdown), `PREFIX-formal/` (a Lake project in which `lake build` is
green; in a project whose `model_language` is `rocq`, a Rocq development on which
`bin/cc-model-check.sh PREFIX-formal` passes) and, optionally, `PREFIX-acsl/`. `PREFIX-cc7/` is written by the run. Then `barrier` is `null`
and the model is `adopted`: step 5 of phase 0, rules C-B0 to C-B7 and `--audit` are not run; an
absent `IDEALIZATIONS.md` means no idealization; `cleanroom` is `NOT-ATTESTED` and cap `R-CLEANROOM`
applies (`config/skills/cc7-sl/references/decisions.md`). Without `catalogue.tsv` in the overlay,
step 3 is not DONE and the evaluation records the proofs as absent evidence. `--from=extract` or
`--from=model` on an adopted model is an error without `--fresh`, which moves it to
`PREFIX-formal.rejected/`.

**A step that needs a code-blind actor** (the screener, the intent author, Author B, the model
auditor) is always `bin/cc-actor.sh start ROLE PREFIX`, a wait, `bin/cc-actor.sh collect ACTOR PREFIX`
(`barrier.md`, *Launching a code-blind actor*). **Never a sub-agent of this session**, and the
coordinator writes no word that the session reads. The session runs in the background and can last
hours. `/cc` waits with `bin/cc-actor.sh status ACTOR PREFIX --wait 540`, repeated; run by
`/time-loop`, it stops waiting when the cycle's time box ends and ends at `PHASE-INCOMPLETE:<phase>`
with the first report line `waiting: <actor>`. The next run collects in phase 0. A phase starts no
session while a launch record of that role is not collected. Under the harnesses `copilot` and `none`
there is no fresh context: `BARRIER-HOLD`, `no-fresh-context`. `start` also exits 1, with its reason
on stderr, when the stage would lie in a git work tree or under a directory that holds an instruction
file of a harness (set `TMPDIR` elsewhere), and when a source of intent leaves the project. The log
is strict by design (`barrier.md`, *The record*): a model role (Lean or Rocq) that runs any shell
command but the few its prompt lists ends `NOT-HELD`, and that is a breach like any other, not a fault
to work around. Under `claude` the two model roles run with `--permission-mode dontAsk`, so most other commands are
refused before they run (`denied` in the log, harmless); the one exception the log makes is an exact
set of read-only commands (`ls`, `cat`, `head`, `tail`, `wc`, `pwd`, `file`, `stat`, `grep`) over
files of the stage, for a session that ran in the sandbox: a `read-only` line, no breach.

**The intent reviewer** is a fifth code-blind role, started the same way
(`bin/cc-actor.sh start intent-reviewer PREFIX [--candidate]`), and the only advisory one: it writes a
review of an architecture text for the person who must approve it (phase 1, step 5). Its result never
blocks: a review that is `DEAD` or `NOT-HELD` gets no row of the barrier file, counts toward no
`breach:<n>` or `dead:<n>` and raises no hold (`barrier.md`, *The intent review*). It runs on the model
of `CC_REVIEW_MODEL` (default `claude-fable-5-2`, a Fable-class model; under `opencode`, a value of the
form `provider/model`, else `CC_OPENCODE_MODEL`); the launch record names the model.

**A dead session and its reason.** `collect` writes why a session is `DEAD` as a `dead:` line of
its launch record and its log. `dead: api_error no_credential` (the harness has no login in the
session) and `dead: api_error usage_limit_reached` (the account's limit) are problems of the harness
account, not incidents of the barrier: nothing was produced and there is no breach to inspect. They are counted
like any dead session, since a campaign must not keep starting sessions an account refuses: after
`dead:1` the step is tried once more, after `dead:2` the run holds (`no-fresh-context`). Under
`claude` in a workshop the login is `CLAUDE_CODE_OAUTH_TOKEN` in the environment `/cc` runs in:
`bin/cc-actor.sh` passes it to the session and records only `credential: env-token`. Claude Code
2.1.353 and later remove that variable from the commands its Bash tool runs, `bin/cc-actor.sh`
included: the harness must be started with `CLAUDE_ENV_FILE` naming a file, mode 600, that holds
`export CLAUDE_CODE_OAUTH_TOKEN=…`, which Claude sources before each of those commands.

**The sandbox.** `start` runs every code-blind session inside `bwrap` (`barrier.md`, *The sandbox*):
the session's file system holds its stage, the system, the harness and, for a model role, the Lean
or Rocq toolchain, and no file of the project or of the user's home. The launch record says `sandbox: yes`
and lists what was shown. When the sandbox cannot be built (`bwrap` missing, user namespaces
refused), **this is not a hold**: the session runs as it would without it, the launch record says
`sandbox: no (<reason>)`, and the barrier log of a model role is `UNVERIFIED` at best with
`cap: R-SANDBOX`. The model is then used, `--audit` prints `sandbox: no`, `cleanroom` is
`NOT-ATTESTED` and the caps `R-CLEANROOM` and `R-SANDBOX` apply. Run
`bin/cc-actor.sh sandbox model-author` in phase 0 before the first session; when it prints
`sandbox: no (…)`, put that line first in the report of the run, with what a human supplies:
the `bubblewrap` package (`.workshop/autowp-packages/hooks/setup-base` installs it; then
`workshop refresh`) or a container that allows unprivileged user namespaces. Never work around it:
the coordinator sets no variable and edits no record to make a session count as sandboxed.

**The user's own files.** `start` never refuses a launch because an instruction or settings file of
the user's account exists (`~/.claude/CLAUDE.md`, `~/.claude/settings.json`,
`~/.config/opencode/opencode.json` and the others `barrier.md` lists). In the sandbox they are not
shown to the session and the launch record says `user-instructions: not-exposed`. Without it `start`
warns on stderr and the record holds one `user-file: <sha256>  <path>` line each under a
`user-instructions:` digest: the session is used, `--audit` prints `records: R-USERFILES`, `cleanroom`
is `NOT-ATTESTED` and the cap `R-USERFILES` applies, for any of the four roles. A `stage-changed:`
line, which `collect` writes when a stage is not, file for file, what `start` staged (the product, `.tmp/`
and build outputs apart), does the same under the name `R-STAGE`. Report both with the actor and the lines; never edit a launch record.

## Phase 1 — English Extraction (code visible, no math)

Skill `cleanroom-sl`; formats in `config/skills/cleanroom-sl/references/outline-format.md` and
`architecture-outline.md`.

1. The coordinator extracts the function list **mechanically**, not through Author A: the names of
   the functions defined in files under the scope, `sort -u`, one per line, in
   `PREFIX-cc7/repro/functions.txt`, for example
   `ctags -x --languages=C --map-C=+.h --kinds-C=f -R DIR/<subdir> | awk '{print $(1)}' | LC_ALL=C sort -u`.
   `--languages=C` keeps other parsers out (without it `-R` also lists Kconfig symbols as tags), and
   `--map-C=+.h` reads headers as C, which Universal Ctags otherwise maps to C++, so that functions
   defined in headers (`static inline`) are listed. That command needs Universal
   Ctags (`ctags --version` names it; the generated workshop installs it); another `ctags`, such as the one of Emacs, prints nothing and
   exits 0, so check that the list is not empty (rule C-O3 fails on an empty list). Where Universal
   Ctags is absent, use an equivalent mechanical extraction (a parser or a compiler's symbol
   listing), never Author A. The
   tool does not know the build configuration, so the list can hold names the build leaves out (code
   under `#if 0`, an unbuilt port, tests), and on the first pass Author A describes them all. Once
   the build of phase 3 has shown which names are left out, they go to
   `PREFIX-cc7/repro/functions-excluded.txt`, and an outline entry for such a name is allowed and not
   required (rule C-O3).
2. Author A writes `PREFIX-fun.json`. It reads `DIR/` and writes no model (Lean or Rocq), no ACSL and no intent.
   Gate: `bin/cc-lint.sh --outline PREFIX-fun.json --functions PREFIX-cc7/repro/functions.txt` exits
   0. The coordinator appends the outline's row of origin `code` to `PREFIX-barrier.tsv`.
3. The screener (code-blind, `bin/cc-actor.sh start screener PREFIX`) accepts the outline, or
   returns entries to rewrite; after a rejection Author A rewrites them and a new screener reads the
   whole file again. Three rejections in a row are the hold `outline-rejected`.
4. The intent author (code-blind) writes the candidate architecture from the admissible sources,
   the output of `bin/cc-lint.sh --sources PREFIX`. Rules C-B1 and C-B2 are run on the candidate
   (`bin/cc-lint.sh --barrier PREFIX --candidate`), and in a campaign with a depth format
   (`barrier.md`, *The depth format*) rule C-B8 too, on the identified lines (`C<n>`, `X<n>`, the
   `state` lines, `P<n>`: `architecture-outline.md`, *The identified lines*); when it prints no
   `FAIL C-B1`, `FAIL C-B2` or `FAIL C-B8` line the candidate becomes `PREFIX-architecture.md` (that
   gate still fails, on C-B5: no person has read the text yet, which is step 5). On a failure of
   C-B1, C-B2 or C-B8 the coordinator appends a `rejected:<n>` row and a new intent author tries
   again, three attempts in all (hold `intent-rejected`). A `WARN C-B8` (a legacy campaign, or a
   text a person wrote) is no failure and gets no `rejected:<n>` row. A file that a human wrote or approved is kept as it is, and so is an
   architecture that has a current row and passes C-B1 and C-B2 (it waits for its review), and one
   that has no row at all because a person edited it: no intent author is started over any of them.
   **Author A is never asked to write the intent.**
5. **The human review of the intent.** Gate: `bin/cc-lint.sh --barrier PREFIX` exits 0; otherwise
   the command ends at `BARRIER-HOLD`. The gate exits 0 only when a `human:<name>` row approves the
   digest `PREFIX-architecture.md` has now, whoever wrote the text (rule C-B5); a row for an older
   text does not count. **Author B is never started before that row exists.** While it is missing:
   - **Start one intent review** of the text, unless one exists: when the gate prints
     `INFO C-B5 no intent review of this digest`, run `bin/cc-actor.sh start intent-reviewer PREFIX`,
     wait for it like any code-blind session and collect it. It is started once per digest and never
     retried. When `start` or the session fails, go on: the review is encouraged, not required, and
     its failure is no hold and no incident.
   - **Report the hold `intent-unreviewed`, and store it in `toe.json` `hold` before the command
     ends**, with: the file `PREFIX-architecture.md` and its sha256;
     the `ROW` line the gate printed, to be appended to `PREFIX-barrier.tsv` by the person, with their
     name and the date; the path of each intent review the gate lists
     (`PREFIX-cc7/repro/intent-review-<actor>.md`, with its result and the `model:` line of its launch
     record), which the person is asked to read next to the text, or the sentence that no review is
     available and why; and the reminder that, while there is no model, the person may edit the
     text, in which case the next run prints the row for the new digest (with a model of record a
     changed text is supplied as `PREFIX-architecture.next.md` instead: step 5 of phase 0 does not
     keep an edit of a file of record).
     The hold's `needs` text (in `toe.json` `hold`, the report and the handoff) names both ways
     the hold lifts: the person's `human:<name>` row, or, in an unattended run, the AO acting for
     the person (*The simulated AO* below). It is never worded as an act only a person can do, so
     that an unattended run does not read the hold as one only a person lifts.
   The same holds for a candidate architecture of a model change (`barrier.md`, *Changes to the
   model*, step 3): the intent review is started with `--candidate`, `PREFIX-architecture.next.md` is
   not promoted and no Author B is started until a `human:` row approves its digest, and the gap
   waits with `**Waiting:** intent-unreviewed <inputs>` while the run continues on the model of
   record; that wait is reported like the hold, with the same four items, but it is not a hold of
   the campaign. When the gate prints other `ROW` lines (a source that needs a `human:` approval),
   report them for the human too. **No agent of the campaign writes a `human:` row or sets a decision to
   `DECIDED`**, and no agent approves on the strength of a review. Two writers are not the
   campaign's. An `H9.<n>` row `DECIDED` with `By` `agent-simulated` was written by the bench from
   outside the campaign, on the person's standing decision (*Agent-simulated `H9.<n>` rows*,
   `decisions.md`): act on it as decided, print it with the marker, and do not hold on who wrote
   it. The other is a simulated AO, an agent the person instructed to approve in their place, outside
   the campaign's sessions, runs `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated`,
   which writes the gate's `ROW` line as `human:agent-simulated` and sets `H2` to `DECIDED` with
   `By` `agent-simulated` (*The simulated AO* below).
   - **The simulated AO.** A `human:agent-simulated` row for the current digest is an approval **by
     a simulated AO**: the gate passes on it (with the line `INFO C-B5 architecture: approved by a
     simulated AO …`), so the hold `intent-unreviewed` lifts and Author B is started as after a
     person's row. Take it as such; never set it aside as "not a genuine human", and never write it,
     run the script or set `H2` yourself. It lifts the hold and nothing else: cap `H2` (`R-INTENT`)
     stays active while the only approval of the text is the simulated AO's or `H2` is `DECIDED` by
     `agent-simulated` (`decisions.md`), and every report that names the approval (the handoff, the
     list of `human:` rows of phase 5, the ETR and `SOFT-RESIDUAL.md`) says that it was
     agent-simulated. A person's later `bin/cc-approve.sh PREFIX intent-unreviewed` replaces it (a
     `human:<name>` row for the same digest, and `H2` re-stamped with the person's name), and lifts
     the cap. It approves the intent only: the sign-off and every other decision stay a person's,
     but `H6`, which also takes the bench AO's `push` signed `agent-simulated` (the push guard
     accepts it, as before), and an `H9.<n>` row. An `H9.<n>` row is never set by
     `bin/cc-approve.sh`: the one writer of an `H9.<n>` row besides a person is the bench's own
     word, from outside the campaign, with `By` `agent-simulated` (*Agent-simulated `H9.<n>` rows*,
     `decisions.md`); act on such a row as decided.
   - **When the hold lifts, the hold texts follow.** The run after the approval rewrites what it
     wrote for the hold: `toe.json` `hold` drops `intent-unreviewed`, and the handoff note and the
     report are written again from the current state, stamped with the cycle that wrote them, not
     edited in place. None keeps `intent-unreviewed`, the `ROW` line to append or "no `human:` rows
     on record" once a `human:` row (or the simulated AO's) approves the current digest.
6. **What the person needs to know of the intent.** At the end of phase 1, print the `WARN C-B9`
   and `WARN C-B10` lines of `bin/cc-lint.sh --barrier PREFIX` (a component whose lifecycle is not
   stated, a stateless component, a stateful component with no safety property, in depth format 2
   an `A<n>` line on a component whose state is not stated, which the model must give a row of
   `ABSTRACTIONS.tsv`; a reference that was not supplied). They hold ids and counts only. A person lifts a C-B10 line by placing the
   reference document under `PREFIX-intent/` with its `human:` row; a C-B9 line, by a source that
   states the lifecycle or the property. `bin/cc-approve.sh PREFIX intent-unreviewed` prints the
   C-B8 to C-B10 lines before it asks for the approval.

## Phase 2 — Code-Blind Formalization (code forbidden, math only)

Author B (`bin/cc-actor.sh start model-author PREFIX`) is started only after the gate of phase 1,
step 5 exited 0 (so only on an architecture a person approved, or a simulated AO: step 5), with the two step-1 files and, on a
`continue`, the model of record or its own work in progress. Its result leaves the stage only as
`PREFIX-formal.next/` and only after the breach gate. The gates of step 2 run there, with the model
auditor (`config/skills/cleanroom-sl/references/model-authoring.md`): `lake build` green with no
`sorry`; `#print axioms` on every `[thm]` shows only `propext`, `Classical.choice`, `Quot.sound` and
the axioms named in `IDEALIZATIONS.md`; every outline function has a contract and every architecture
section a module; the auditor's body says `Auditor: PASS`; `bin/cc-lint.sh --audit PREFIX --model
PREFIX-formal.next --actors "model-author-<n> model-auditor-<m>"` (exactly those two ids: the
author whose log records the staged model, and its auditor) prints a head without a breach. When they pass, the directory is
promoted to `PREFIX-formal/` (`barrier.md`, *Promoting a model*). When they do not, it is kept as work
in progress and the command ends at `PHASE-INCOMPLETE:model`.

**A huge outline is beyond one authoring pass.** Before it starts Author B, count the entries of
`PREFIX-fun.json` (`fun` and `oddities`). A whole-tree outline of thousands of functions does not
fit one code-blind pass on a route whose effective input cap is a fraction of the model's catalog
window (`barrier.md`, *never auto-compacts*; `design/2026-12-17-2-fix.md` §5d): the pass will
**stub** what it cannot hold, and a stub passes the count theorem but not the coverage (the machine
gate now rejects a `repeat`; §5c). **Say so before spending authors.** The lever is the scope, not
a stronger model: shrink the campaign with `/cc DIR PREFIX --fresh --dir=<subtree>` (a model for the
architecture section a pass can hold), or record the size as the reason the stage waits. A model
that cannot fit is not a defect to retry.

**A campaign of depth format 1** (`bin/cc-lint.sh --state PREFIX` prints `depth-format: 1`) whose
architecture of record has identified lines (`- C<n> — …`) builds the model in this order, on
`PREFIX-formal.next/` only, never on a model of record
(`config/skills/cleanroom-sl/references/model-authoring.md`, *The two layers*):

1. **System session**: `bin/cc-actor.sh start model-author PREFIX --systems` (no outline in its
   stage); after `collect`, `bin/cc-model-check.sh --depth PREFIX-formal.next --systems` (the build
   gate of a system layer, alone: the layer as laid has no root module nor `README.md`, so `lake
   build` and `bin/cc-model-check.sh PREFIX-formal.next` do not apply; `DEPTH-CHECK FAIL` is a gate,
   its reasons are written into the typed file and staged for the continue) and `bin/cc-lint.sh
   --depth PREFIX --model PREFIX-formal.next --systems`, in that order.
2. **Depth loop, on system sessions only**: start `model-author PREFIX --systems` again while the
   launcher accepts it, and not after the system audit except by the audit route of step 5 (a system
   session after the contract session throws away the audit and the contracts' work). It refuses
   (`depth-loop-ended`) once a contract session wrote `PREFIX-formal.next/` after the last system
   session that laid a layer, when the `progress:` pair is `0 0`, is not
   smaller than that of the session before, or when `CC_DEPTH_SESSIONS` (default 3) continues of this
   build were started; it stages `depth-findings.txt` itself. A refusal with FAIL lines still in the
   depth report of `PREFIX-formal.next/` is the hold `model-blocked`: `bin/cc-lint.sh --state PREFIX`
   prints its `model-blocked:` line as soon as the next start would be refused, before it is tried. No contract session is repeated to
   lower a count of forms.
3. **System audit**: `bin/cc-actor.sh start model-auditor PREFIX --systems` (refused with
   `typed-file-fail` while the typed file of the layer does not end with `DEPTH-CHECK PASS`). On
   `Auditor: FAIL`, a continue of step 1 (its body is staged as `audit-findings.txt`).
4. **Contract session**, once: `bin/cc-actor.sh start model-author PREFIX` (refused with
   `no-system-audit` before a system audit `PASS`), with the gates above and `bin/cc-lint.sh --depth
   PREFIX --model PREFIX-formal.next` (C-D0, C-D1, C-D9 are FAIL gates); a continue only for a FAIL.
   A session whose launch record ends with `refused: system-layer-changed <paths>` changed the
   audited system layer it was given: `collect` did not lay its product (`PREFIX-formal.next/` is
   unchanged, the product is in `PREFIX-formal.next.refused-<actor>/` for reading). It is not a
   product, so do not go on to step 5: start the contract session again (`start model-author
   PREFIX`), on the same layer. Two refused sessions in a row are a stall of the role (the counter of
   *A stalled model role*, same outcome `refused:system-layer-changed`), and the start after them
   exits 1 `contract-refused`: while the depth report of `PREFIX-formal.next/` has a FAIL line, the
   hold `model-blocked` stands (`cc-cycle.md`, *Holds and waits*), as for
   `model-fallbacks-exhausted`; a rebuild (`--fresh --from=model`) lays a new layer.
5. **Model auditor** (refused with `no-system-audit` on a layer no system auditor passed). When its
   body is `Auditor: FAIL` with a valid `layer <path> <id> <class>` line, `start model-author PREFIX
   --systems` is accepted once more, outside the progress test (`audit-route:` in its record), with
   those lines only, rewritten from their fields and sorted (at most 20); then steps 3 and 4 again.
   A route session that lays nothing leaves the route open for one more; one that laid a layer, or a
   second one, closes it (a new FAIL of the auditor on the new layer opens a new one). `collect` of
   the auditor prints `layer-lines: <n> valid` and each `layer` line it does not read, with why. A
   FAIL with no valid line opens no route (`no-audit-route` at the system start): a finding about
   the system layer is answered by `start model-auditor PREFIX` again, one about a contract by the
   contract session. In depth format 2 a large model may be audited by parts: `start model-auditor
   PREFIX --component C<n>` once per component, each on the same `PREFIX-formal.next/` (the
   promotion takes the union of their `carrier` lines; a FAIL in one is a FAIL). Then promotion with
   the debt that
   remains: keep the output of `bin/cc-lint.sh --depth PREFIX --model PREFIX-formal.next --previous
   PREFIX-formal` (C-D6, the ratchet, on an update; on a rebuild after `layers-changed` without
   `--previous`: the record, written against the old identified lines, can no longer be measured, and
   C-D6 would fail for ever) as `PREFIX-cc7/repro/depth-<12 hex>.txt` (the first digits of `model-sha256`). The `O#` row
   of the promotion names that depth report and the pairs file and repeats the `excluded:` and
   `judged:` lines. **In depth format 2** the `O#` row also lists the `differs` rows of `RELIES.tsv`
   (property, key, theorem), the `INFO C-D11 … gone` lines, the assumptions of source `model` and
   the count of `input` rows of `ABSTRACTIONS.tsv`, and the promotion adds one row `H9.<n>`,
   `PENDING`, per `differs` row (`barrier.md`, *Promoting a model*; `<n>` never reused; the
   `Decision` cell `differs P<n> <key> [<12 hex digits>]`, rewritten in place when the digest
   changed unless the row is `DECIDED`). It opens no gap document. At the end of phase 2, print the
   `differs` rows and their `H9.<n>` rows with the pairs file: a person decides them
   (`intent-stands`, `code-stands`, `row-gone`), or the bench does, from outside the campaign, with
   `By` `agent-simulated` (*Agent-simulated `H9.<n>` rows*, `decisions.md`). No session of the campaign
   decides one; print a row the bench decided with the marker (`agent-simulated`) beside its outcome,
   act on it as decided, and do not hold on who wrote it.
6. **What the person is told.** At the end of phase 2, print the `component` lines, the `DEBT C-D5`
   lines and the `judged:` line of that depth report, and the path of the pairs file
   (`PREFIX-cc7/repro/properties-<12 hex>.md`) that row `H8` asks a person to read, and the outcome
   that accepts it, the `h8-accept:` line of `bin/cc-lint.sh --state PREFIX` (`accepted
   <systems-sha256> <identified-sha256>`; `--depth` prints the verdict on the `judged:` line, not the
   digests). No other line of the report is summarized: the absence of debt is not a result.

A model change (`barrier.md`, *Changes to the model*) in such a campaign keeps the system layer of
record: `start model-author PREFIX --candidate` (and `model-auditor`) exits 1 `layers-changed` when
the candidate architecture changes an identified line. That transaction fails (step 6); once a
person approved the new text, it replaces `PREFIX-architecture.md`, and `/cc DIR PREFIX --fresh
--from=model` rebuilds the model: remove `PREFIX-formal.next/`; `start model-author PREFIX
--systems` and its loop; `start model-auditor PREFIX --systems` (an audit of the old identified
lines no longer opens the gate); `start model-author PREFIX --no-model`, which is staged with the
prelude and the audited system layer, not the model of record; the model auditor; the promotion.

**A gap about a `differs` row** (depth format 2: step 3 raises a gap about the key or the property
of a `differs` row) is ruled neither `CODE-DIFFERS` nor `MODEL-INPUT` from the row itself:

| The contract row of the key | `H9.<n>` not `DECIDED`, or stale | `DECIDED intent-stands` | `DECIDED code-stands` |
|---|---|---|---|
| `OPEN`: not yet checked on the C | no ruling; the key is scheduled first | the same | the same |
| `CONFORMS`: the C does what the entry says | no ruling; the gap stays open (C-C14 prints it as not yet ruled) | `CODE-DIFFERS`: `VIOLATION`, whose `evidence` is `PREFIX-found-issues.md#FI-<n>` | no ruling, until a corrected architecture with its `human:` row is of record: a rebuild (`layers-changed`) |
| fails on the C: the entry was wrong | `MODEL-INPUT`: the new entry removes the row or keeps it | the same | the same |

No agent of the campaign decides an `H9.<n>` row and no agent act lifts the cap of a `differs` row
(`barrier.md`, *A `differs` row in step 3*). A row `DECIDED` with `By` `agent-simulated` was written
by the bench from outside the campaign, on the person's standing decision (*Agent-simulated `H9.<n>`
rows*, `decisions.md`): rule on it by this table as decided, print it with the marker, and do not
hold on who wrote it. It lifts no cap: the bench's `row-gone` keeps the part of the row that left
the model (`row-gone(agent-simulated)` in `differs:`) until a person's `row-gone`.

**A carrier gap** (step 3 needs more of a callee than its model contract says, and writes a gap
document whose `**Keys:**` line names the callee keys only) is ruled like a gap of members, under the
once-per-key exception the user widened on 2026-12-21 (`barrier.md`, *The once-per-key exception*):
`MODEL-INPUT` at most once per key; Author A gets `redescribe.txt` and Author B `changes.txt` with
those keys and nothing else; a second gap on a key is not ruled and waits for a person, its row of
step 3 staying `OPEN`. Report the `model-input-keys:` line of `bin/cc-lint.sh --state PREFIX` in the
`O#` row of such a promotion (`keys ruled MODEL-INPUT once: <n>`).

A system session whose product fails a gate (a FAIL line of the depth report or of its typed file)
is continued with those lines within `CC_DEPTH_SESSIONS`; `start` refuses with `typed-file-missing`
until `bin/cc-model-check.sh --depth PREFIX-formal.next --systems` has run. A contract session that
changed the system layer is refused at `collect` (step 4) when its record names the layer it was
given (`layer-sha256:`); one started by an older launcher, without that line, is laid, and is then not
continued (`no-system-audit`): a system session lays it again.

Worst case for one build: 1 + `CC_DEPTH_SESSIONS` system sessions, the system audit, one contract
session, the auditor, plus the audit-failure continues. A system session that changes nothing leaves
`count: 1` in `stall-model-author.txt`, so a later unchanged session reaches K = 2 one session
early. When a `stateful` component shows `no-members` or a large `opaque` count after a build, the
recommended next run is `/cc DIR PREFIX --fresh --dir=<the subtree of that component>`. A model of
record with debt is not reopened by the loop. With the depth format, `oracles.model` gains `{"id":
"depth-typed", "cmd": "bin/cc-model-check.sh --depth PREFIX-formal"}` and `oracles.gates` gains
`{"id": "depth", "cmd": "bin/cc-lint.sh --depth PREFIX"}`. An architecture without identified lines
gets the prelude and one contract session; a legacy campaign none of this.

**A stalled model role escalates its route, then forks to the human.** The launcher keeps a
per-role counter of consecutive same-outcome sessions (the auditor's failing body, an unchanged
`staged-model` digest, or the `DEAD` reason; `bin/cc-actor.sh`, barrier.md). When it reaches K (2),
`bin/cc-actor.sh` advances `CC_OPENCODE_MODEL_FALLBACKS`, an ordered comma-separated list of
`provider/model` routes the operator supplies (account data; the launcher names no model of its
own), and records the entry as `model-fallback:` and the model as `model:` in the launch record.
When the list is exhausted, `start` exits 1 with `model-fallbacks-exhausted` and records the
refusal, with the digest of the architecture, in `PREFIX-cc7/repro/model-fallbacks-exhausted-<role>.txt`
(removed by the next start of the role that is not refused; `--state` ignores it once the list holds more routes than it recorded, or the architecture changed); while the depth report of
`PREFIX-formal.next/` has a FAIL line, the hold `model-blocked` stands (`cc-cycle.md`, *Holds and
waits*): `/cc` does not start an identical author again. `/cc` itself reads no `CC_OPENCODE_MODEL_FALLBACKS` and advances nothing: the launcher
does.

## Phase 3 — Enforcement (code meets math)

Run `frama-c-launch` for the onboarding (the real build, the preprocessing context, the overlay
scaffold `PREFIX-acsl/`), then `model-acsl-monitoring`, which drives `model-acsl-sl` on each unit, leaf
first. **When the scaffold exists, before any proof work, wire the profile**: `overlay_dir`,
`tool_identity` and, with the first `VERIFIED` verdict, `oracles.wp` in `toe.json`
(`config/skills/model-acsl-monitoring/SKILL.md`, *The record of enforcement*). The record of the phase
is `PREFIX-acsl/catalogue.tsv`, one row per `[thm]` and `[assumed]` property of the model, updated
as verdicts land; `verdicts.tsv` is the working ledger only. `bin/cc-lint.sh --state PREFIX` must
print `profile: consistent` and `overlay: PREFIX-acsl consistent`; an `INCONSISTENT` line is
repaired before other work. The build runs **out of tree or on a copy of `DIR/`**: an in-tree build that touches a tracked
file would fail the baseline check and hold the campaign. The phase runs unsupervised as the two
loaded skills say (pure WP, no EVA; a Timeout is unfinished work; parallel units each in their own
worktree). There is no crosswalk and no feedback packet: the return path is the gap documents. Real
defects and the residue that survives the refutation probe go to `PREFIX-found-issues.md` (`config/skills/sl-monitoring-sl/references/found-issues-format.md`):
a defect is a new `FI-<n>`, or a History line on its `FI-<n>`, never a section of its own; the
`evidence` of its catalogue row is `PREFIX-found-issues.md#FI-<n>`. `bin/cc-lint.sh PREFIX-cc7` checks the file with
`bin/found-issues-lint.sh` (C-C23). Gate: the
DONE of `model-acsl-monitoring` — `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` exits 0
(no catalogue row `OPEN`), `bin/cc-baseline-verify.sh PREFIX` exits 0, `bin/framac-identity.sh` exits
0 and no open gap document is addressed to it. A phase 3 that is not DONE does not stop phase 4: the
evaluation records what is absent.

## Phase 4 — the CC-EAL7-ready process

First refresh `toe.json` from `bin/cc-lint.sh --state PREFIX` and the `H3.<n>` rows of `DECISIONS.md`:
phase 0 ran before phases 1 to 3 changed them (a promoted model changes `cleanroom`; an overlay sets
`overlay_dir`, `tool_identity` and `oracles.wp`). The refresh is done when `--state` prints `profile:
consistent`. Then run `cc7-sl`: **phase R**, which writes
`READINESS.md`, the gap register and the frozen `.workunits.tsv` with `PENDING` rows (gate
`bin/cc-lint.sh --phase R PREFIX-cc7`); then, unless the show-stopper was found (no boundary on which
ADV_SPM.1 and ADV_FSP.6 are both reachable) or `--readiness-only` was given, **phase E**, which writes
the verdict records, `ETR.md`, `traceability-matrix.tsv` and `cb-monitor-review.md`. Section 6 of the
ETR is pasted from `bin/cc-lint.sh --rollup PREFIX-cc7`: the roll-up is computed, never declared. A
later pass that changes no record and no computed verdict writes nothing and says "no delta".

The evaluation writes only under `PREFIX-cc7/`. `DIR/`, the step-1 files, `PREFIX-formal/` and
`PREFIX-acsl/` are read-only evidence for it; a finding that needs a change there leaves as a gap
document addressed to that tree's own loop.

## Phase 5 — the list for the human

Write or update `SOFT-RESIDUAL.md`, run `bin/cc-lint.sh PREFIX-cc7`, and report: the roll-up, the
lint result, the open decisions, **every `human:` row on record** (a `human:agent-simulated` row as an
approval by a simulated AO, not by a person), every `H9.<n>` row `DECIDED` with `By` `agent-simulated`
(with the marker beside its outcome: decided by the bench, not by a person), row `H6` when it is
`DECIDED`, and the sign-off state. `bin/cc-lint.sh --delta PREFIX` lists trust that entered and regressions since
`HEAD`; an `UNNAMED` line is reported first.

## End states and holds

| State | Kind | Reached when | What is left |
|---|---|---|---|
| `BARRIER-HOLD`, `PREFLIGHT-HOLD` | hold | a row of the hold table below applies; for a preflight hold, the phases before the blocked one have run | what the row names |
| `PHASE-INCOMPLETE:<phase>` | end | phase 1 or 2 ended without passing its gate for a reason that is not a hold (a session still running, a model that does not build yet), or the run was `--to=enforce` and step 3 is not DONE | the next run continues the phase; nothing waits for a human |
| `READINESS-DONE` | end | `--readiness-only`, or the show-stopper in phase R, and `bin/cc-lint.sh --phase R PREFIX-cc7` exits 0 | `PENDING` rows; the show-stopper, if any, is a `Blocker` row of `GAPS.tsv` |
| `LOOP-DONE` | end | phase 5 ends: the ledger is complete; every finding is recorded in `PREFIX-found-issues.md`, routed by a gap document or named as a residual (an `FI-<n>` still `CANDIDATE` there is routed or named too); `SOFT-RESIDUAL.md` lists what is left; `hold` is empty; and `bin/cc-lint.sh PREFIX-cc7` exits 0 | the list for the human |
| `SIGNED` | end | a human ticked the sign-off line of `SOFT-RESIDUAL.md` | nothing the loop can do |

`PHASE-INCOMPLETE:extract` and `:model` end the command, since the next phase has no input. An
incomplete phase 3 inside a run that goes on to phase 4 is not an end state: the report's first line
reads `enforcement: INCOMPLETE (<n> OPEN)` and the end state is the evaluation's. `LOOP-DONE` does not
mean PASS; its lint condition is machine-checked, and the others are the coordinator's statement.
`SIGNED` needs a human: no agent may tick the box, so the command reports the signature state and
does not wait for it. A failing linter at the end of phase 5 is an error, reported with its findings.

**The hold table.** This is the one statement of the holds; `barrier.md` and `cc-cycle.md` point to
it. A hold is reported as a hold, never as progress and never as an error.

| State | Reason | Raised when | A human supplies | Phases blocked |
|---|---|---|---|---|
| `BARRIER-HOLD` | the failed rule ids, for example `C-B6` | the barrier gate fails and no row below applies | the row the gate prints, or documentation | all |
| `BARRIER-HOLD` | `outline-rejected` | the last three screeners rejected the outline; a run that finds `rejected:3` on the unchanged outline holds at once | a `human:` approval of the outline, or `--fresh` | all |
| `BARRIER-HOLD` | `intent-rejected` | three intent authors in a row wrote a text that fails C-B1 or C-B2, and the source list is unchanged | documentation that states the intent, or an architecture with its `human:` row | all |
| `BARRIER-HOLD` | `intent-unreviewed` | the barrier gate fails and every `FAIL` line it prints is the missing `human:` approval of the architecture: `FAIL C-B5 architecture: … is not approved by a human:<name> row for this digest`, or `FAIL C-B3 architecture: no current row` for a text a person edited. It is raised for every origin of the text, also on a campaign whose model was built before the review was required, and again whenever the text changes | a reading of `PREFIX-architecture.md`, helped by the intent review the message names (encouraged, not required), then the `ROW` line the gate prints, appended with the person's name and the date; and row `H2` of `DECISIONS.md` set to `DECIDED` (`bin/cc-approve.sh PREFIX intent-unreviewed`). Or a simulated AO's approval, `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated` run outside the campaign (phase 1, step 5): it lifts the hold and keeps cap `H2` | all |
| `BARRIER-HOLD` | `barrier-breach:<actor>` | two breaches in a row for one product | an inspection of the logs, then the acknowledgement row. Lines `tool Bash:<word>` alone are stray commands that the harness ran instead of refusing (`barrier.md`, *Launching a code-blind actor*): read the words | all |
| `BARRIER-HOLD` | `no-fresh-context` | the harness is `agy` or `none`, or two sessions in a row for one product ended `DEAD`, whatever the `dead:` line of their launch records says | a supported harness; for dead sessions, the cause removed, then the acknowledgement row: for `dead: api_error no_credential` a login of the harness for the workshop user (`CLAUDE_CODE_OAUTH_TOKEN`, or the login file), for `dead: api_error usage_limit_reached` the limit reset | all |
| `BARRIER-HOLD` | `format-incomplete` | `bin/cc-lint.sh --state PREFIX` prints a `format-incomplete:` line other than `-` or a `format-unsupported:` line, and the next step needs a role it names (`bin/cc-actor.sh start` exits 1 `format-incomplete` or `format-unsupported`): the project was generated with `--depth-format 3` while depth format 3 is not complete for that role (`barrier.md`, *The depth format*) | a new project generated with `auto-wp.py --driver cc --depth-format 2`, or from templates whose format 3 is ready for the role; no command advances the pin of this one | extract, model |
| `BARRIER-HOLD` | `no-skill-pin` | no commit of the project holds the skills | a commit of the generated files | all |
| `BARRIER-HOLD` | `record-mismatch` | an input or the model of record was edited outside the process and the last commit has no recorded version (phase 0, step 5) | the file as recorded, an approval of the new text, or `--fresh` | all |
| `BARRIER-HOLD` | `model-blocked:<rule ids>` (the ids of the line, joined by `,`, for example `model-blocked:C-D12` or `model-blocked:C-D12,C-D3`) | `bin/cc-lint.sh --state PREFIX` prints a `model-blocked:` line other than `-`: the next build of the model is one `bin/cc-actor.sh` refuses (`depth-loop-ended`, `contract-refused` or `model-fallbacks-exhausted`, the first word of the line) while `bin/cc-lint.sh --depth PREFIX --model PREFIX-formal.next` still prints a FAIL line with those rule ids. It is computed from the files on every run; like the launcher, the first two refusals do not look at the architecture (the line ends with the digest of the architecture of record), so the hold stands until `PREFIX-formal.next/` is rebuilt | a revised architecture with its `human:` row (`bin/cc-approve.sh PREFIX intent-unreviewed`), for example without the `A<n>` lines the model cannot source, or documentation that states the missing state; then `/cc DIR PREFIX --fresh --from=model` (the layer of `PREFIX-formal.next/` was written from the old text), which lifts the hold. For `model-fallbacks-exhausted`: a route added to `CC_OPENCODE_MODEL_FALLBACKS` (the hold lifts once the list holds more routes than the refusal recorded), or a revised architecture | extract, model: the inputs passed the barrier and only the build is blocked; with a model of record the other phases go on on it, and with none they are blocked by the rule below |
| `PREFLIGHT-HOLD` | `baseline` | `bin/cc-lint.sh --state PREFIX` prints `baseline: FAIL tree …`, or the full `bin/cc-baseline-verify.sh PREFIX` fails with `tree:`: `DIR/` is not the pinned tree | the pristine tree restored | all |
| `PREFLIGHT-HOLD` | `missing-skill:<name>` | a skill is not installed | a project generated by a later `auto-wp.py` | `cleanroom-sl`: extract and model. `model-acsl-sl`, `model-acsl-monitoring`: enforce. `cc-eal7`, `cc7-sl`: evaluate |
| `PREFLIGHT-HOLD` | `tool-identity:<suffix>` | `bin/framac-identity.sh` fails | the patched Frama-C | enforce, and phase E of evaluate |
| `PREFLIGHT-HOLD` | `corpus:<ids>` | a required text is missing | the import of `cc-specs/import-cc-specs.py` | evaluate |

A phase whose input is missing because an earlier phase is blocked is blocked too. Four things are
not holds: a model change that failed (the gap transaction of `barrier.md`, *Changes to the model*),
or whose candidate architecture waits for its `human:` row (the gap waits with its `**Waiting:**`
line and the run continues on the model of record); a `PHASE-INCOMPLETE` end; a push guard that is
not effective; an overlay that is not faithful to the pristine tree (below). A build the launcher
refuses while the depth report still has a FAIL line is not a failed model change: it is the hold
`model-blocked`.
An overlay that is not faithful to the pristine tree (`cc-baseline-verify: overlay: …`: a patch
that does not apply to the pristine files, a patch that changes C once its ACSL is removed, an
insertion that does not rebuild, found only by the full check) is an inconsistency of the records,
not a hold: it is repaired before any other work of the cycle (`cc-cycle.md`), by re-making the
patch from the pristine file plus its annotations and re-running the proofs of the units it names.
When it cannot be repaired without changing C, it leaves as a gap document addressed to
`model-acsl-monitoring`. While a patch is unfaithful, `bin/cc-lint.sh --state PREFIX` prints
`profile: INCONSISTENT the overlay is not faithful to the pristine tree: …`, and rules C-V8 and
C-C0 fail; an insertion that does not rebuild is found only by the full check (`--state` runs it
with `--no-rebuild`).
`hold` in `toe.json` lists every hold that stands; what `/time-loop` does with them is in
`config/skills/time-loop/references/cc-cycle.md` (*Holds and waits*).

A project generated before a skill existed holds with `missing-skill:<name>` for the phases that need
it; the phases that do not still run (for example an adopted model evaluated with `--from=evaluate`).
