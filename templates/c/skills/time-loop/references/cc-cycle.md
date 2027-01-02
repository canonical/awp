# `/time-loop` under `driver: cc`

Under `driver: cc` this file is read first; where it differs from the
`time-loop` skill, it wins. `XXX` is the source directory, `XXX-analysis`
the prefix, and `S` stands for `--dir=<subdir>` when the campaign has a
scope.

## The mission

The loop drives `/cc` until the deadline. The mission question is fixed:
**"What can be done with regards to the CC at EAL7?"** Every goal sits in
exactly one of three terminal statuses: proved or PASS; a documented gap (a
reported violation, or an INCONCLUSIVE with its named reason); or an
enumerated item for the human. There is no fourth status, and reaching one
of these for every current goal is not a stop: it fires stage 3. **The
deadline is the only stop.**

## The cycle

The state file holds, beside the lines of the skill, a line `stage=<0|1|2|3>`,
rewritten when the stage changes, and, once it happened, a line
`stage2-fired=<n>`, the cycle of the budget-fired evaluation.

- **Stage 0: the cleanroom.** Run `/cc XXX XXX-analysis --to=model S` while
  the model is `none` (`bin/cc-lint.sh --state`). A cycle that starts a
  code-blind session does not wait for it beyond its time box: the next
  cycle collects it (*Holds and waits*). When the first model exists, run
  **one readiness pass**, `/cc XXX XXX-analysis --from=evaluate
  --readiness-only S`: it needs no overlay, its gap register ranks stage 1,
  and a short budget then always leaves a readiness report. Later, run `/cc
  XXX XXX-analysis --from=extract --to=model S` whenever an open gap
  document addressed to `cleanroom-sl` is due: it is the model-change
  transaction of `cleanroom-sl/references/barrier.md`, the only way the
  loop changes the model. With an adopted model there is no stage 0.
- **Stage 1: drive the enforcement to its DONE.** One targeted `/cc XXX
  XXX-analysis --from=enforce --to=enforce S` continue cycle at a time, as a
  sub-agent, until the DONE of `model-acsl-monitoring`, which is an exit
  status and not a statement of the agent. On re-entry from stage 3, stage 1
  is a regression pass plus whatever stage 3 unblocked.
- **Stage 2: the evaluation.** Run `/cc XXX XXX-analysis --from=evaluate S`
  to drive `cc7-sl` to its disposition: the roll-up, computed by
  `bin/cc-lint.sh --rollup`, never declared. It fires at that DONE, **or
  once, when a quarter of the budget is left** (`deadline - now <= (deadline
  - start) / 4`, where `deadline` is the last `deadline=` line and `start`
  the start of the current budget, the last `continue=` line or else
  `start=`, and there is no `stage2-fired=` line after the last `deadline=`
  line, so each budget gets its own): unproven properties
  are then absent evidence, and the run still ends with an ETR. After the
  budget-fired stage 2 the loop writes the line, returns to stage 1, and
  runs stage 2 again at DONE.
- **Stage 3: disposition, act, recur.** In order:
  1. Re-ask the mission question and enumerate the current answer as levers,
     each tagged with its owner: loop-permitted; blocked by design, for the
     human; research or tooling; outward.
  2. Perform the loop-permitted levers now, highest value first: have the
     developer of record write a missing CC-form document that a gap names
     (`cc7-sl/references/report-format.md`; the coordinator does not write
     it), strengthen and prove a fix, run a search that was not run, draft
     the description of a fix, retry a tool ceiling when the toolchain
     changed. Such a document is evidence, never a source of intent.
  3. When the pick is unclear after the rigor rule, record an `O#` row and
     take the next lever.
  4. Record the outward levers as `O#` rows. They do not block.
     List the pending proposals from `bin/cc-lint.sh --proposals
     XXX-analysis`, never by hand: what each blocks is computed from
     `verdicts.tsv`. A reply typed in the conversation is not a decision:
     answer it with the row to edit, and change nothing.
  5. Return to stage 0 if a gap addressed to `cleanroom-sl` is due,
     otherwise to stage 1.
- **The stages do not blend.** The actors of stage 2 stay barriered from the
  overlay; in particular the ST author never reads `XXX-analysis-acsl/`.

## Standing rules

| Rule | Statement |
|---|---|
| The rigor rule | At a fork, take the more rigorous branch in place of the human: prove over postulate, the full boundary over a narrowed one, discharge over trust, perform over defer, strengthen over accept, recur over rest. A new trust-adding axiom is never taken by the loop: what step 3 cannot close without a new kind of trusted statement or a requirement on the configuration is a **proposal**, a `PENDING` row `H10.<n>` of `DECISIONS.md` with its sheet `XXX-analysis-acsl/decisions/H10.<n>.md`, which only a person decides (`cc7-sl/references/decisions.md`; `model-acsl-monitoring`, *Proposals of step 3*). Each fork so decided is an `L#` row |
| Trusted-base minimisation | Every row of `XXX-analysis-acsl/tcb.tsv` is a reduction target until shown irreducible. Before any cycle is called a no-op, a fresh sub-agent enumerates the trusted base and tags each item; every `LOOP-DISCHARGEABLE` item is unfinished work |
| The reducing branch is pre-authorised | When a fork has a branch that shrinks the trusted base without weakening a guarantee, the loop takes it. If the branch needs an act the loop cannot perform, the loop prepares it fully, drives it to the external blocker, and reports the blocker; it does not present "accept the gap" as an equal choice. If the branch is a change of the model, it goes through stage 0 |
| The author is never the judge | The coordinator never issues a verdict reserved to a disjoint actor, and no agent issues what is reserved to the human: an exemption, a "beyond High" rating, a tool ceiling accepted as final, a `human:` approval, a `DECIDED` status, a signature |
| Pacing | Tight cycles while a cycle yields an artifact, a discharge or a regression. A cycle is a genuine no-op only when a fresh enumeration shows no `LOOP-DISCHARGEABLE` item and nothing else changed; the loop then drops to a scheduled regression watch, reported as such and never as "done" |

**Gates re-checked every cycle**, each by a command:

- the barrier record matches the files and shows no breach, for a model of
  record: `bin/cc-lint.sh --barrier XXX-analysis` and `bin/cc-lint.sh
  --audit XXX-analysis`. A failure is handled as phase 0 of `/cc` does:
  restore, rebuild, or `BARRIER-HOLD`;
- the records follow the work: `bin/cc-lint.sh --state XXX-analysis`
  prints `profile: consistent` and, once a ledger of `XXX-analysis-acsl/` exists,
  `overlay: XXX-analysis-acsl consistent`. An `INCONSISTENT` line is
  repaired before any other work of the cycle: a `toe.json` key that is
  `null` or is not the computed value (`overlay_dir`, `tool_identity`,
  `oracles.wp`, `cleanroom`, `corpus_missing`) is set; a `[thm]` or
  `[assumed]` property of the model without a catalogue row gets one; a
  verdict of `verdicts.tsv` is carried into the catalogue rows it concerns.
  `bin/cc-lint.sh --overlay XXX-analysis-acsl --model XXX-analysis-formal`
  gives the lines; of its failures only `C-V5 catalogue T<n>: OPEN` is
  unfinished work, every other one is an inconsistency
  (`model-acsl-monitoring`, *The record of enforcement*);
- the overlay is faithful to the pristine tree: `bin/cc-baseline-verify.sh
  XXX-analysis` (the full check) exits 0. A `tree:` failure is the hold
  `baseline`. An `overlay:` failure is repaired first, like an
  `INCONSISTENT` line; until it is, the cycle records no verdict of a unit
  the failing patch names as `VERIFIED` and makes no commit that claims one;
- the push guard is in place: `bin/cc-pre-push.sh --check`;
- once `XXX-analysis-cc7/READINESS.md` exists, and not before:
  `bin/cc-lint.sh XXX-analysis-cc7`, whose rule C-C12 keeps the ETR's table
  equal to the computed roll-up;
- no trust enters silently and nothing regresses silently:
  `bin/cc-lint.sh --delta XXX-analysis` exits 0. A stub or frame assumption
  of a newly enforced unit is named by an `L#` or `O#` row; an idealization
  by its `H3.<n>` row; a row of a person-only kind of `tcb.tsv`
  (`compiler`, `allocator`, `toolchain`, `binding`, `configuration`) by its
  current `H10.<n>` row only, never by an `L#` row (a configuration row
  `I<k> (A<n>): …` of depth format 2 by the checks of the C-V12 exception);
  a row whose kind or statement is rewritten is new trust, and a rewritten
  row of a loop-writable kind is named only by a line `HEAD` does not have;
  a row that left `PROVEN` or `CONFORMS`, or a
  component that left `PASS`, by the `O#` row of a promotion, by a gap
  document, or by the row of a decision that went stale. An `UNNAMED` line
  is a regression and is worked first. A `changed-decision <id> UNNAMED`
  line (a `DECIDED` `H#` row, or a decided sheet's `Statement` or `Blocks`,
  edited since the last commit) is no work the loop can do: it waits for a
  person, who commits or reverts the edit; the cycle commit leaves
  `DECISIONS.md` and `decisions/` out while it stands, and the loop works
  on other rows.

**The coordinator refuses the ways the loop itself goes wrong**: reporting
done while a nameable action remains; relabelling unfinished work as an
exemption; issuing a verdict reserved to a disjoint actor; letting an axiom
enter the base silently; letting a stage-2 actor read the proof layer;
asking the human what the rigor rule can decide; resting at a disposition
while budget remains. A hold is not a rest: it is a state the loop reports
and keeps checking.

## The checkpoint and the push policy

This file is the home of the push policy: **nothing is pushed or published
without a recorded human decision.**

**The checkpoint.** At every cycle boundary the loop runs `git add` and `git
commit` in the project's repository, with the rules of the skill (never
stage solver caches; never clobber a committed artifact). The local commit
is the crash-safe checkpoint: crash recovery reads the local repository and
needs no remote. The subject of a checkpoint commit is exactly `cc: cycle
<n>`; what the cycle did goes in the body and in the state file, so that no
finding is carried by a subject line.

**The policy.** The loop runs `git push` only when row `H6` of
`XXX-analysis-cc7/DECISIONS.md` is `DECIDED` with the outcome `push`, which
only a human writes, and the guard is `EFFECTIVE`. Otherwise it never
pushes, whether or not a remote is configured. The repository holds
`XXX-analysis-found-issues.md` and an ETR that can state an exploitable
vulnerability; the loop cannot tell a private remote from a public one, so
the choice is the human's. Every other outward act (disclosing a finding,
landing a fix, merging a pull request) is decision `H7`: prepared, recorded
as an `O#` row, not performed.

**The guard.** The skill says in several places that invoking `/time-loop`
is a standing request to push, and an agent may weigh that text over this
file. So git itself refuses, through `bin/cc-pre-push.sh`. `ROOT` is the
absolute path of the project root, which is the top of the repository's
**main** work tree, also when the script runs in a linked worktree (there
it is the first entry of `git worktree list`, accepted only when that
directory is a work tree of the same repository); `HOOKS` is `$(git rev-parse
--path-format=absolute --git-common-dir)/hooks`, the one hooks directory
that the main work tree and every linked worktree share.

- *`--hook ROOT`*, the form the hook calls: it exits 0 only if at least one
  directory `*-cc7/` exists in `ROOT`, each of them has a `DECISIONS.md`
  (a campaign directory without one has decided nothing) and, in each,
  there is exactly one row `H6`, with status `DECIDED`, the outcome `push`
  and nothing else (`pushing is forbidden` and `push is forbidden until
  review` are refused), and a `By` cell that names someone: not empty, not
  `-`, and none of the words an agent signs with (`rigor-rule`,
  `MODEL-INPUT`, `CODE-DIFFERS`, `loop`, `coordinator`, `agent`, in any
  case; the list of rule C-C17). The file is read in one way, by the
  function rule C-C17 of `bin/cc-lint.sh` also holds, and only the one
  form of `report-format.md` (*`DECISIONS.md`*) is read; any other file
  refuses the push. That form: one Markdown table, each line from a `|`
  in the first column to a final `|`, consecutive, starting with one
  header (first cell `ID`, no column named twice) and its delimiter row;
  no `|` anywhere else in the file as a reader sees it (HTML comments and
  fenced code blocks blanked), so no table without leading pipes and no
  indented or quoted row; no escaped pipe; no HTML tag outside a comment
  (`<details>`, `<div hidden>`, `<table>`), and no comment left open. One
  line only may read as a row `H6` in the whole text, so a second one
  that is hidden, indented, quoted, without a leading pipe, written
  `**H6**`, `<b>H6</b>` or `H&#54;`, or placed before the table header is
  refused; and the row `H6` has as many cells as the header.
  Otherwise it prints one line on stderr that names the row to decide and
  exits 1, and git aborts the push. A push from a linked worktree is judged
  on the campaign's own `DECISIONS.md`, not on the worktree's checkout. The
  hook runs `python3` from `PATH`, whatever `ROCQ_PYTHON_BIN` says.
- *`--install`*, run from the top of the main work tree or of a linked
  worktree: when `git rev-parse --show-toplevel` is not the current
  directory (no repository, or the directory lies inside another one), it
  changes nothing, prints `push-guard: NO-REPOSITORY` and exits 0. From a
  linked worktree it installs the same hook as from the main work tree,
  into `HOOKS`, with the main work tree as `ROOT`: a worktree's checkout of
  `DECISIONS.md` never decides a push. A bare repository has no main work
  tree and is refused (exit 1); so is a linked worktree of a repository
  made with `git init --separate-git-dir`, whose main work tree git does
  not record (run the script in the main work tree, where it works).
  Otherwise, when the directory git reads hooks
  from (`git rev-parse --git-path hooks`, made absolute) is not `HOOKS`,
  because a global or system `core.hooksPath` is set, it sets
  `core.hooksPath` to `HOOKS`, an absolute path, in the repository's own
  configuration, which overrides the other for this repository only, and
  says so. A relative value would not resolve in a linked worktree, and a
  push from one would go through. A work tree may also read its hooks
  elsewhere through a configuration of its own (`extensions.worktreeConfig`
  and `git config --worktree core.hooksPath`): `--install` removes that
  value in every work tree, says so, and exits 1 without installing when a
  work tree still reads its hooks elsewhere. It then writes `HOOKS/pre-push`,
  executable, with `ROOT` in single quotes (a root that holds a quote or a
  newline is refused, exit 1):

  ```
  #!/bin/sh
  # cc push guard
  'ROOT/bin/cc-pre-push.sh' --hook 'ROOT' </dev/null || exit 1
  h=$(dirname "$0")/pre-push.chained
  [ -x "$h" ] && exec "$h" "$@"
  exit 0
  ```

  A `pre-push` hook that is already there and is not this one (written by
  `git lfs install`, or copied from a template directory) is first renamed
  `pre-push.chained`: it still runs, after the guard, with the same
  arguments and input. If `pre-push.chained` exists as well, nothing is
  changed and the script exits 1; so it does when `pre-push.chained` is
  itself the guard, which would call itself. Installing twice changes
  nothing.
- *`--check`*: it prints `push-guard: EFFECTIVE` and exits 0 when the
  directory git reads hooks from is `HOOKS`, in this work tree and in
  every other work tree of the repository, and `HOOKS/pre-push` is
  executable and is, byte for byte, the hook `--install` writes for the
  current `ROOT` (a hook that holds the guard line after an `exit 0` is
  not); otherwise it
  prints `push-guard: INEFFECTIVE (<why>)` and exits 1. Without a
  repository of its own it prints `push-guard: NO-REPOSITORY` and exits 0. A project that was moved
  is `INEFFECTIVE` until `--install` runs again. Until then, when
  `core.hooksPath` had been set, it names a directory that no longer exists
  and git runs no hook at all (tested); otherwise the old hook fails and
  git refuses the push.

`auto-wp.py --driver cc` installs the guard when it creates the repository;
phase 0 of `/cc` installs and checks it at every run. A guard that is not
`EFFECTIVE` stops no stage: the loop commits, does not push even under
`H6`, and names the fact first in every handoff note. No agent uses `git
push --no-verify` or `git -c core.hooksPath=…`, which git cannot refuse.

`H6` is read from the working tree, so the guard stops a push made by
mistake, not an agent that edits the row. The handoff note therefore lists
row `H6` whenever it is `DECIDED`, and every `human:` row on record.

**Consequences.** A lost disk loses the campaign since the last push. The
number of unpushed commits (`git rev-list --count @{upstream}..HEAD`, or `no
upstream`) is reported in `XXX.md` and in the `cycle <n>:` line of the state
file, not in a report of `XXX-analysis-cc7/`: a pass that changes nothing
must write nothing there. Once `H6` is `DECIDED` with `push`, the next cycle
boundary pushes all accumulated commits (rebase before push) and the
per-cycle push resumes. A human can decide `H6` before the first run, for a
private remote, by writing the row.

**The deadline.** At the deadline the loop hands off: it issues the roll-up
at its computed verdict (running the evaluation once more if a record
changed since the last one), lists the items for the human, says which
levers and sessions are in flight and whether a hold stands, writes
`XXX.md`, and recommends the next command (`/time-loop XXX N`, which typed
by a person after the deadline gives the same campaign a new budget). It
removes every heartbeat it armed (the idle cron, the external watchdog; no
`ScheduleWakeup` is re-armed), so that only a person gives the next budget:
a wake (`--wake`) past the deadline writes the handoff if it is missing,
removes itself and stops. It never describes the deadline as "converged".

## Holds and waits

The loop never stops before the deadline, but it can hold or wait.

**Holds.** When `/cc` ends at a hold state, the loop goes on with every
stage the hold does not block. The hold table of the `/cc` command says
which phases each reason blocks; stage 0 is the phases `extract` and
`model`, the readiness pass and stage 2 are `evaluate`, stage 1 is
`enforce`. Several holds can stand at once (`hold` in `toe.json`), and a
stage is blocked when any of them blocks it. A failed model change (the
gap transaction of `barrier.md`, *Changes to the model*), a
`PHASE-INCOMPLETE` end and an ineffective push guard are not holds. A build
of the model that `bin/cc-actor.sh` refuses (`depth-loop-ended`,
`contract-refused`, `model-fallbacks-exhausted`) while the depth report of
`XXX-analysis-formal.next/` still has a FAIL line is one: the hold
`model-blocked`, raised when `bin/cc-lint.sh --state XXX-analysis` prints
a `model-blocked:` line other than `-`. An author stall is that hold when
`--state` prints the line, never a wait the loop keeps silent about: the
handoff names the line, the FAIL rule ids and what a person supplies (a
revised architecture with its `human:` row, then `/cc … --fresh
--from=model`). The two
hold states are `BARRIER-HOLD` (the barrier cannot be met or was breached)
and `PREFLIGHT-HOLD` (the tree is not the pinned baseline, or a skill,
tool-identity or corpus check failed); `/time-loop` treats both the same
way. An overlay that is not faithful to the pristine tree
(`cc-baseline-verify: overlay: …`) is no hold: it is repaired before any
other work of the cycle (*Standing rules*, the gates re-checked every
cycle).

**The human review of the intent.** `XXX-analysis-architecture.md` is read
and approved by a person before any model is built from it: without a
`human:` row of `XXX-analysis-barrier.tsv` for the digest the file has now,
`/cc` ends at `BARRIER-HOLD`, `intent-unreviewed`, whoever wrote the text
(the `/cc` command, phase 1, step 5). Stage 0 therefore always holds once,
after the first architecture is written, and holds again when that text
changes; with no model yet, every stage is blocked and the loop runs idle
cycles until the row is there. No cycle writes that row, and no cycle works
around it (*Standing rules*, "The author is never the judge": a `human:`
approval is reserved to the human).

- **The loop prepares the review.** In the cycle that finds the hold, `/cc`
  starts one intent review of the waiting text
  (`bin/cc-actor.sh start intent-reviewer XXX-analysis`), a code-blind
  session on a Fable-class model (`CC_REVIEW_MODEL`, default
  `claude-fable-5-2`), and the next cycle collects it to
  `XXX-analysis-cc7/repro/intent-review-<actor>.md`. One review per text,
  never retried by the loop. The review is encouraged, not required: when
  it cannot be started, or ends `DEAD` or `NOT-HELD`, the hold is the same
  and nothing else follows: no incident, no second hold.
- **The handoff names what to read, and how the person answers.** The
  handoff note `XXX.md` of the first idle cycle, and of the cycle in which
  the review arrives, gives `XXX-analysis-architecture.md` and its sha256,
  and the path of the intent review and the model that wrote it, or the
  sentence that none is available. The person answers by running
  `bin/cc-approve.sh XXX-analysis intent-unreviewed` from the project root;
  it prints the file, its digest, the sources and the review, asks
  `Approve …?`, the name for the `human:<name>` row and the `H2` decision,
  echoes the exact row, and — on `y` — appends it to
  `XXX-analysis-barrier.tsv` and sets `H2` to `DECIDED`. No one hand-edits
  the row: the gate prints the `ROW` line it would write as a cross-check.
  A simulated AO the person instructed answers instead with
  `bin/cc-approve.sh XXX-analysis intent-unreviewed --as-agent-simulated`,
  from outside the loop: the next cycle finds the gate passing with
  `INFO C-B5 architecture: approved by a simulated AO …`, takes it as an
  approval by a simulated AO (never as "not a genuine human"), lifts the
  hold and goes on, and its handoff says the approval was agent-simulated
  and that cap `H2` stays until a person runs the script without the flag.
- **A candidate of a model change waits the same way, without a hold.**
  `XXX-analysis-architecture.next.md` is not promoted and no Author B is
  started on it before a `human:` row approves its digest; its review is
  started with `--candidate`; the gap carries `**Waiting:**
  intent-unreviewed <inputs>`, the handoff lists the same four items, and
  stages 1 to 3 continue on the model of record. Each cycle of stage 0
  runs the candidate gate again and resumes the transaction when it
  passes.

**Waits.** A code-blind session runs in the background for up to hours. It
blocks only the phase that needs its product: while Author B updates a
model, stages 1 to 3 continue on the model of record.

When nothing is still driven, or what is driven has become a genuine no-op,
the loop runs **idle cycles**:

- An idle cycle runs phase 0 of `/cc` for the blocked or waiting stage and
  nothing else: it collects a session that ended and re-runs the failed
  gates and checks. If a product arrived or a hold lifted, the loop resumes
  normal cycles at once.
- Otherwise it appends `cycle <n>: hold=<state>:<reason>` or `cycle <n>:
  wait=<actor>` to the state file. On the first idle cycle of a hold, when
  its reasons change, and when a digest or a row the note names is no
  longer the one on disk (a person edited the architecture, which changes
  its sha256, or appended a row of `XXX-analysis-barrier.tsv`), it writes
  `XXX.md` as a handoff note that names the hold, the current digests and
  what a human must supply, and commits; that cycle's line is not `no
  change`. Other idle cycles commit nothing.
- **Cadence.** Idle cycles are paced as the skill paces a regression watch.
  Under OpenCode the external watchdog adapts its wake cadence to the last
  session's lifetime (`design/2026-12-17-2-fix.md` §5h): it re-arms
  `--short-idle` (default 300 s, so a wake about every 5 minutes) after a
  **short** session — a `DEAD` in a few minutes, a stub author, a gate reject —
  so the loop collects it in minutes rather than a quarter hour, and keeps the
  longer `--idle` (default 600 s) after a healthy long run such as a real Rocq
  build; `--min-runtime` (60 s) stays the floor. The worker records the cadence
  it is running at as a `watchdog:` line of the state file (`--interval <i>
  --idle <idle>, pid <pid>`), the way the campaign recorded it by hand on
  2026-12-17, so a reader sees the actual rate. An idle cycle must still last
  at least the watchdog's `--min-runtime`, waiting out the remainder: a
  shorter run with no progress is taken for a broken session and ends the
  re-firing. A code-blind session is in a process group of its own, so
  neither the watchdog nor the end of a wake ends it.
- A hold is never a stop. `ScheduleWakeup({ stop: true })`, or the
  watchdog's stop file, is still reached only at the deadline or on an
  explicit request of the user. A hold that stands at the deadline is
  stated first in the handoff; a session still running then is named with
  its launch record, and the next `/cc` collects it.
- A missing sandbox is not a hold either. When a launch record of the
  cycle says `sandbox: no (<reason>)`, the cycle goes on (the product of
  a model role, Lean or Rocq, is used, `UNVERIFIED`, caps `R-CLEANROOM` and `R-SANDBOX`),
  and the checkpoint and the handoff name the actor and the reason: only
  a person can install `bubblewrap` or change the container.
- Nor is a file of the user's account. `start` never refuses a launch
  because an instruction or settings file of the user exists: it warns,
  and the launch record of a session without the sandbox lists each as a
  `user-file:` line under a `user-instructions:` digest. The cycle goes
  on; `--audit` then prints `records: R-USERFILES`, `cleanroom` is
  `NOT-ATTESTED` and the cap `R-USERFILES` applies (`R-STAGE` for a
  `stage-changed:` line, which `collect` writes when a stage holds, at
  `collect`, a file `start` did not stage or lacks one it staged
  unchanged). The checkpoint and the handoff name the actor and the
  lines.

**A stalled role escalates its route, then forks to the human (§5g).** A role
can stall: the same outcome repeats however many continues the loop spends.
`bin/cc-actor.sh` keeps, per role, a counter of consecutive same-outcome
sessions — the auditor's failing body, an unchanged `staged-model` digest, or
the `DEAD` reason — and when it reaches K (2) it advances
`CC_OPENCODE_MODEL_FALLBACKS`, an ordered comma-separated list of
`provider/model` routes the **operator** supplies in the coordinator's
environment (account data; the launcher names no model of its own). The
launch record then names the entry (`model-fallback:`) and the model
(`model:`). The loop starts no identical author beyond that: a run whose
`start` exits 1 with `model-fallbacks-exhausted` raises the fork to the human,
as the hold `model-blocked` while the depth report still fails
(*Standing rules*, "The author is never the judge" does not apply here: the
list is account data, and only the operator can extend it), reports the entry
that was reached, and works the other levers. For a **coverage** stall
(§5d) the model and the scope are complementary: a stronger route does not
make a 1556-function pass fit, so the cycle also names `--fresh --dir` as the
lever that shrinks the scope. The barrier is untouched: disjointness is about
*who* judges, not which model writes; a model change is allowed so long as
the product still passes the gates and the model is recorded.

## Departures from the reference time-loop

The cycle, the mission question, the rigor rule, the trusted-base mandate,
the pre-authorised reducing branch, the pacing rule and the deadline handoff
are those of the time-loop that drove the reference EAL7 evaluations. The
driver departs from it in thirteen places.

| # | Reference | Under `cc` | Why |
|---|---|---|---|
| 1 | invoked with the name of a base-loop skill | invoked with the source directory | one form of `/time-loop` in a generated project; the driver fixes the base loop, so the name carries no information |
| 2 | no cleanroom stage | stage 0 | a generated project starts from C alone |
| 3 | the follow-on is read from a `follow_on` object in the base loop's registry | it is a row of the driver table | the registry schema of the templates does not allow that property, and one driver has one follow-on |
| 4 | the loop may adopt a model refinement itself | a model change enters through the outline or the intent and a new Author B | otherwise the first refinement, made by a loop that has read the C and the proofs, ends the code-blindness that gives the model its value |
| 5 | an unclear fork is ruled by a second model | it is an `O#` row for the human; the loop goes on with the next lever | a generated project may run on a harness with one model; a ruling by the same model is not disjoint |
| 6 | exemptions go to a cross-provider attestor or the human | to the human only | the reference run had no attestor configured either, and its skill forbids falling back on the same provider |
| 7 | each invocation has its own budget | the stored deadline is kept while it has not passed; at it, the loop hands off and removes its heartbeats; after it, a `/time-loop XXX N` typed by a person (not a `--wake`) gives the same campaign a new budget, as `--continue` does at any time | the watchdog and the tests of the templates depend on a fixed deadline within a budget, and a person decides each new one. After the deadline the re-run appends `continue=<epoch>` and a new `deadline=` line (the last one is the deadline) and the loop goes on on its own state, at the stage the state records; `--continue` and `--wake` are not forwarded to `/cc`, which is resumable and has no budget; `--fresh` starts over |
| 8 | the human commits | the loop commits locally every cycle and pushes only under `H6` | the local commit is the crash-safe checkpoint, and the project's repository holds only the campaign. Nothing leaves the machine, which is the point of the reference rule |
| 9 | state in the skill directory, wake-ups by the harness only | the templates' state file, heartbeat and watchdog | they exist, are tested, and work on every supported harness |
| 10 | never stop and never ask: resting while budget remains is one of its named failures | the loop may hold before the deadline, on the barrier and on a failed preflight check, and wait for a code-blind session | the reference started from an existing model and a working toolchain. A generated project can lack an intent, the corpus or the patched tool, and only a human can supply them; going on without them would break the barrier or produce verdicts with no authority |
| 11 | the evaluation follows the DONE of the base loop | a readiness pass right after the first model, and the evaluation at DONE or when a quarter of the budget is left | the reference loop ran on an overlay that already existed. From C alone, a budgeted run could spend everything in stage 1 and end without any report |
| 12 | first standing gate: monotone coverage, the verdict ledger never regresses across cycles | a regression must be named (the last of the gates re-checked every cycle); it is not forbidden | a model change must reopen proved rows, and a stale decision must bring back a cap: both lower the counts, rightly. An unexplained regression is still caught and worked first |
| 13 | no scope flag (the templates' `--dir` only narrows the loop's working set, from the first cycle of a fresh launch or on an existing campaign) | `--dir` is the campaign's scope: forwarded to `/cc`, recorded on the first run, an error if it later differs | EAL7 needs a small TOE, and the scope decides the outline, the boundary and the catalogue; a filter that the base command does not know would leave them on the whole tree |

## Clauses of the `time-loop` skill that read differently

| Clause of the existing text | Reading under `cc` |
|---|---|
| "the loop ends only at the true terminus … and pauses at the deadline" (description, **Stop** bullet) | the true terminus is never declared: every goal in a terminal status is the stage-3 cycle point. The deadline is the only stop |
| a re-run keeps the original deadline; after it, a person's re-run gives the same campaign a new budget, and a wake does the terminus step and stops | unchanged, and `--continue` gives the same campaign a new budget at any time (neither is forwarded to `/cc`). The terminus step is the deadline handoff; the new budget resumes the chain at the stage the state records, with every record kept. `--fresh` is forwarded to `/cc` and restarts the chain; to continue without a budget, run `/cc` |
| the three terminal statuses PROVEN, VIOLATION, BUG IN FRAMA-C | the three statuses of *The mission*; in the catalogue, every status but `OPEN` |
| the value order (finding-bearing class C, rigor completion, out-of-plane) | 1. regressions of the gates; 2. open gap documents; 3. `OPEN` catalogue rows, `[thm]` first; 4. `LOOP-DISCHARGEABLE` rows of `tcb.tsv`; 5. non-PASS work units, tier 1 then tier 2; tier 3 is recorded, not worked |
| residue classes A, B, C | A: `TOOL-LIMIT` rows, retried only when the toolchain changed. B: rows that wait for an `H#` or `O#` item (a verdict row `RESIDUE(B)` whose `notes` end with `waits: H10.<n>` is one), and `HARD` or `IRREDUCIBLE` trusted items. C: `OPEN` rows and `LOOP-DISCHARGEABLE` items, the only class the budget is spent on |
| ranking by `RS#` and risk level | the "ranked item" row of the driver table |
| Gate T, the pre-stop checklist | run at the deadline handoff only: the local commit is made, the four lint modes are run and their results recorded, the roll-up is the computed one, `SOFT-RESIDUAL.md` is current. It never justifies stopping earlier |
| `ScheduleWakeup({ stop: true })` is reachable only three ways | way (a), the true terminus, never applies. The deadline and an explicit request of the user remain. A hold is not a stop |
| the 120-second wake and the idle watchdog, armed every cycle | unchanged; under OpenCode an idle cycle lasts at least the watchdog's minimum run time (*Holds and waits*) |
| the Monitor's feedback packet, emitted on a verdict delta | none. A finding returns as a gap document; no proof internals reach the code-blind actors |
| Gate R, report and ledger reconciliation, "mandatory before every push" | before every commit, once `XXX-analysis-cc7/READINESS.md` exists: `bin/cc-lint.sh XXX-analysis-cc7`, rule C-C12 |
| Gate B, baseline | before every commit, once `XXX-analysis-acsl/patches/` exists: `bin/cc-baseline-verify.sh XXX-analysis` exits 0, or it fails with `tree:` and `hold` in `toe.json` lists `baseline` and the cycle line says `hold=`. An `overlay:` failure blocks the commit until repaired, `overlay: <n> insertion files NOT REBUILT (no preprocessing context)` too (the repair restores the context the onboarding of `frama-c-launch` wrote: `pp-args.tsv` and its directories); a cycle that cannot repair it commits only the gap document and its cycle line, `cycle <n>: repair=<patch>` |
| Gate ND, non-destruction, "mandatory before every push" | before every commit, with `bin/found-issues-lint.sh XXX-analysis-found-issues.md --since HEAD`; "do NOT push" reads "do not commit" |
| "invoking `/time-loop` is the user's standing request to commit and push to `origin` at every cycle boundary"; a cycle without a pushed commit is "a loop-behaviour bug" | commit every cycle, idle cycles excepted; a cycle without a local commit is the bug. Push only under `H6` and an effective guard; never `--no-verify` |
| "Keep the risk study code-blind: if no fresh isolated study actor can be created, require an independently prepared report" (OpenCode) | the code-blind actors are started as `cleanroom-sl/references/barrier.md` says, on every harness, never as sub-agents; with no such session the result is `BARRIER-HOLD`. The verifier of stage 1 may run inline, as that text allows |
| the sign-off stays pending for the Authorizing Official | the human signs `SOFT-RESIDUAL.md`; the loop reports `LOOP-DONE` or not, and `SIGNED` or not |
| `--dir` is a scope filter that is not forwarded to the base command | it is forwarded to `/cc`, which records it, and it still filters the loop's own working set |
| `--linux`, `--full-tu` are forwarded | refused with a message: `/cc` has no such profile |
| the crosswalk generated at campaign close | skipped: a `cc` campaign has no study report |
| the final report in `XXX.md` | `XXX.md` is always a handoff note; the report is the ETR |
