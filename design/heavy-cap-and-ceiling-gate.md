# A gate must not require what a resource limit forbids: `bin/heavy`, Coq and the ceiling gate

**Status: specification, written 2026-12-26, revised once (see *Revision
history*). Implemented so far: step 1, the keys `mem_kb` and `coq_as_kb` of
`config/heavy.conf` and `bin/heavy --profile=coq` (§2.1, §2.2, tests 1 to 6
and 8). Still to come: the probe modes and the selfcheck (§2.3, §2.4), then
the gate (§2.5), with the lines of `bin/cc-lint.sh`.** The maintainer
answered the questions of §6 on 2027-01-01 (see *Revision history*).

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked), `templates/common/tools/bin/heavy` (its
header), `templates/common/skills/sl-internal/scripts/no_ceiling_gate.py`
and `templates/c/tools/no-ceiling.md`. `fc34:` below is the Frama-C 34.0
release tree.


## Summary

- The ceiling gate refuses to call a goal a tool limit unless the Coq
  escalation was run and failed. That is its purpose.
- `bin/heavy` caps the address space of every process of a job at 1.5 GiB.
  In one campaign Coq could not start under that cap. So the Coq attempt
  could not be made, the gate rejected every tool-limit claim, and the goals
  concerned could be neither closed nor classified (src §2, §3). The person
  was asked again, goal by goal, for an exception to the cap.
- Two rules of auto-wp, each reasonable, combine into a state with no exit.
  This specification (1) adds a check, run through WP itself, that the
  provers can start under the limits of a job; (2) lets the person give the
  Coq escalation its own address-space cap, in a job that runs Coq only,
  while the cap on used memory stays one per job; (3) gives the gate a third
  answer, `BLOCKED`, when the selfcheck shows that the cap forbids Coq, so
  that the person sees one decision, recorded once, instead of many open
  rows.


## 1. The problem

### 1.1 What auto-wp does today

- `bin/heavy` sets `ulimit -v` to `HEAVY_MEM_KB`, default 1572864 KiB, for
  the job and its children (lines 17, 50 and 102 of
  `templates/common/tools/bin/heavy`). That is `RLIMIT_AS`: a limit on
  virtual address space, not on memory in use. `ulimit -v` with no `-S` or
  `-H` sets both the soft and the hard limit.
- It also runs the job in its own systemd scope with `MemoryMax` set to a
  share of the machine (`HEAVY_JOB_MEM_KB`, point 4b of the header, lines
  93-94). That is a limit on memory in use, for the whole job tree.
- **Why3 has a second memory limit**, `memlimit` of the Why3 configuration
  (1000 MB after `why3 config detect`), or `-wp-memlimit` (default 1000,
  `fc34: plugins/wp/src/wp_parameters.ml:789-791`). WP passes it to Why3 for
  the automatic provers only. For Coq it passes 0, that is no limit:
  `run_batch` sets `limit_mem` to 0 when the prover is not automatic
  (`fc34: plugins/wp/src/ProverWhy3.ml:210-213`), and `Coq` is not
  automatic (`fc34: plugins/wp/src/Why3Env.ml:139-141`). So under WP the
  only address-space limit on Coq is the one of `bin/heavy`. For Alt-Ergo,
  Z3 and CVC5 both limits apply.
- WP starts Coq through Why3 (`compile` is `run_batch`,
  `ProverWhy3.ml:282-283`). Why3 runs the command of its configuration,
  which names the Coq binary by absolute path (after `why3 config detect`,
  a `coqtop` of the switch). In the Frama-C SDK that binary is not on
  `PATH`, on purpose (`sdks/frama-c-sdk/files/frama-c-sdk.profile:3-4`;
  test `no-coqc-on-path`, `sdks/frama-c-sdk/tests/run.sh:126-128`), and
  every SDK tool runs through `frama-c-sdk-exec`, which sources the
  switch's environment first (`sdks/frama-c-sdk/files/bin/frama-c-sdk-exec`).
  A mechanism that looks for `coqc` on `PATH`, or puts wrappers in front of
  `PATH`, does not reach the Coq that WP runs.
- `bin/rocq-guard.sh`, the guard of the code-blind Rocq sessions, uses the
  same kind of cap with another default: 8 GiB (`ROCQ_GUARD_MEM_KB`,
  line 28).
- `no_ceiling_gate.py` returns `REJECT` for a claim whose `coq_residual` is
  not `{"attempted": true, "verdict": "failed"}` (lines 71-78). A rejected
  claim is class C, unfinished work. This is the gate's design
  (`no-ceiling.md`, Fix A).
- A campaign may be started with `--no-coq` (`templates/c/commands/cc.md`,
  line 56). Its goals then stay `COQ-NEEDED`
  (`templates/c/skills/frama-c-monitoring/SKILL.md`, lines 357-358 and
  607-611), and no tool-limit claim can pass the gate. Nothing says so.

### 1.2 What the campaign met

src §2 and §3: a claim "this is a Frama-C limit" was rejected because Coq
could not start under the 1.5 GiB cap. The person had decided to keep the
cap. The agent read that as "no Coq", and asked the person again for an
exception to the cap.

**Checked here, and expected to depend on the installation.** On the host
where this was written, a `coqc` 8.20.1 that reports "compiled with OCaml
4.14.2" compiles a one-line lemma under `ulimit -v 1572864` with exit
status 0. The SDK builds its Coq in a switch whose compiler is OCaml 5.4
(`templates/c/tools/frama-c-patches/README.md`, *Pinned version*), and the
campaign ran in the SDK. The difference is **expected** to be a property of
the binary and its runtime; it is not measured. `frama-c` of the same
switch is also an OCaml 5.4 binary and starts under the cap, so the runtime
alone does not explain it either. And src does not say whether the failure
was seen under WP or with Coq run by hand. Auto-wp cannot assume either
result. It has to test, through the path WP uses.

### 1.3 Why it is a defect of auto-wp and not of the campaign

- The cap's purpose is to keep a prover from exhausting the machine. A
  limit on address space also forbids a program that reserves much and uses
  little. The person who sets "1.5 GiB" does not mean that.
- The gate's purpose is to stop a premature "the tool cannot". When the
  mandatory lever is unavailable, the gate's `REJECT` says "you did not
  try", which is false: nothing could be tried.
- Nothing tells the person that the two are linked, and there is no place
  to record the answer. The decision arrives as an exception for one goal,
  several times, instead of once as "the cap forbids Coq: change the cap
  for Coq, or keep it and accept that no tool limit can be attested".


## 2. The change

### 2.1 The person's setting: `config/heavy.conf`

A new, optional file of the project, written by the person, never by the
loop. Lines `key=value`; `#` starts a comment. Three keys in this version:

| Key | Values | Meaning |
|---|---|---|
| `mem_kb` | a number of KiB | the address-space cap of every job, **the job cap** below. Absent (or no file): 1572864, today's default |
| `frama_c` | an absolute path | the Frama-C the selfcheck's probes run (§2.2). Absent: `/opt/frama-c-sdk/bin/frama-c`, the SDK's wrapper. For a Frama-C in an opam switch of the user (supported by `framac-onboard.sh`, `framac-smoke.sh` and the `frama-c-launch` skill), a wrapper that sets the switch's environment and `exec`s its `frama-c`, or that binary itself if it needs no variable |
| `coq_as_kb` | a number of KiB, `unlimited`, or `keep` | the address-space cap of a Coq job (§2.2). `keep`: the person keeps the job cap for Coq too, knowing that Coq may not start under it. Absent (or no file): not decided |

**One run is never capped by `mem_kb` or `coq_as_kb`, also after `keep`:**
the control run of the selfcheck (§2.2, §2.3). It is one fixed goal that
`bin/heavy` writes itself, at most 120 seconds, bounded by the scope's
`MemoryMax`. It runs when a probe fails under the cap: at phase 0, and at a
gate run with a claim whose Coq attempt was not made. The header of
`bin/heavy` and the resource-guard paragraph of `templates/c/README.md` say so. A key
that turns the control off is Q7.

- `bin/heavy` reads it at `$(dirname "$0")/../config/heavy.conf`, as
  `bin/framac-provers.sh` finds `config/auto-wp.json`. Every job, the
  selfcheck (§2.3) and the gate (§2.5) read the same file, so the limits
  checked are the limits the jobs have.
- **`HEAVY_MEM_KB` may only lower the job cap**, for one call: the cap of a
  job is the smaller of `mem_kb` and `HEAVY_MEM_KB`. This is a change: today
  the variable can also raise the cap; a raise now goes through `mem_kb`.
  `coq_as_kb` has no environment variable at all. An `export` by an agent
  can make one job stricter, never looser.
- `HEAVY_JOB_MEM_KB` and `HEAVY_SCOPE` stay environment variables, as
  today. The selfcheck ignores them (§2.3).
- `bin/cc-lint.sh --delta` prints one line,
  `heavy-conf: changed since HEAD (<keys>)`, when `config/heavy.conf`
  differs from `HEAD`, so that a change of a key the person owns is seen
  at the commit.
- `frama_c` names the Frama-C of the probes only; a job runs the `frama-c`
  its caller names. **Phase 0 compares the two** (§2.4): the identity line
  of the Frama-C the jobs use, resolved as banked runs resolve it
  (`$FRAMA_C`, else the first `frama-c` on `PATH`;
  `preprocessed-overlay.md`), given to `bin/framac-identity.sh --frama-c`,
  must equal the identity line of `bin/framac-identity.sh --frama-c
  <frama_c>` (a new option: the same checks on the named binary, run with
  the cleared environment of §2.2). Otherwise the selfcheck's result is
  about another Frama-C, and phase 0 raises the hold of §2.4 for
  `frama-c`.
- `bin/cc-lint.sh --state` prints the values in force:
  `heavy-mem-kb: <KiB>`, `heavy-frama-c: <path>` and `heavy-coq-as-kb: <value>|keep|undecided` (and
  for a malformed line, the default or `undecided`, with the line on
  stderr).
- **The skills never write the file.** A person who answers in the
  conversation is given the line to write, as for every decision of the
  driver (`step3-decisions.md` §3.6). The file is in git; who wrote a line
  is the question of `intent-approval-gate.md`, with the same limits.
- It is not a `DECISIONS.md` row. The answer changes no claim of the
  evaluation: under every value the rows concerned stay `OPEN` until Coq
  runs and fails. It only decides whether the lever can be run.

### 2.2 A Coq job: `bin/heavy --profile=coq`

`bin/heavy --profile=coq <command> [args...]` runs one job exactly as today,
except that the address-space cap of the whole job is `coq_as_kb` instead
of the job cap. Rules:

- **Coq only.** `heavy` reads the command's arguments. Every `-wp-prover`
  value (`-wp-prover X` and `-wp-prover=X`), split on commas, must be `coq`
  (case ignored, optionally `:<version>`), and there must be at least one.
  Otherwise `heavy` refuses the profile: one line on stderr, exit 64. This
  is a check of the argument list, not a sandbox: what bounds the job is
  still the scope.
- **A scope is required for a raise.** A `coq_as_kb` above the job cap
  (or `unlimited`) is honoured only when the job runs in a scope with
  `MemoryMax` (point 4b active). Without a scope the address-space cap is
  the only limit there is: `heavy` keeps the job cap and prints one line
  on stderr.
- **`keep`, undecided, or a value not above the job cap**: the job runs
  under the job cap, as today.
- **Nested call.** Under an outer `heavy` job (`HEAVY_SLOT` set, line 72)
  the limits are inherited and cannot be raised. `--profile=coq` is then
  refused when it would raise the cap (one line, exit 64); otherwise it
  runs as a nested call does today.
- **What the guarantee becomes.** Today the header promises the address
  cap "whatever the calling agent does" (line 13). For a Coq job with a
  raised value the promise is the scope's: the used memory of the job tree
  is bounded by `HEAVY_JOB_MEM_KB`. Every other job keeps the per-process
  cap. The header says so.
- The cap is still set with `ulimit -v` (soft and hard alike). No wrapper,
  no `PATH` entry, no soft/hard split: Why3 starts Coq by absolute path,
  and the cap of the job reaches it as an inherited limit.

**The form of a Coq job.** The Coq attempt of a tool-limit claim is run as
`bin/heavy --profile=coq frama-c … -wp-prover coq …` (or the patched-frama-c
wrapper in place of `frama-c`), with every WP option on that command line,
on the goal concerned. This is the third form `frama-c-monitoring` allows
(`bin/heavy <cmd>`, `SKILL.md:321-323`). It is not run through the
overlay's `verify.sh`: `verify.sh` sets its own prover list, and its inner
`heavy` call would be nested, where a raise is refused. A Coq job is a
**working run, never a banked run**: in version 1 banked runs refuse the
provers `coq`, `rocq`, `script` and `tip`
([`preprocessed-overlay.md`](preprocessed-overlay.md), *The run*, and its
Q10 for how Coq could be allowed later). A banked job has the form
`bin/heavy bin/cc-insert.sh run PREFIX <unit> --log <log> -- <analysis
options>` with a prover other than Coq, and never `--profile=coq`. The
Coq-only check of the profile applies to working runs. A wrapper that
calls `heavy` again inside the Coq job is a nested call and inherits the
Coq job's limits; the argument check reads the outer command line only, so
a wrapper that adds provers of its own is outside the profile's check, and
the skills do not use one. A job with a mixed prover list (for example
the `z3,cvc5,coq` list of a `--provers no-alt-ergo` project) keeps
the job cap; Coq may fail to start in it, and that failure is not a Coq
attempt.

**The probe modes: no command line.** For the selfcheck (§2.3) `bin/heavy`
has two more modes. Neither takes a command: each takes a prover name only,
and `heavy` builds the whole run itself.

- `bin/heavy --selfcheck-probe <prover>` runs the probe under the cap a
  job for that prover gets: the Coq-job cap of this section for `coq`, the
  job cap for the others.
- `bin/heavy --selfcheck-control <prover>` runs the same probe with **no
  address-space cap**, bounded by the scope's `MemoryMax` only. It is the
  control run of §2.3.

In both, `heavy`:

- **does not trust its own start.** Its first action in a probe mode is
  to execute itself again as
  `/usr/bin/env -i <list> /bin/bash -p <heavy> --selfcheck-… <prover>`,
  where `<heavy>` is its own absolute path, computed with shell builtins
  only (`cd -P` and `pwd -P` on the directory of `${BASH_SOURCE[0]}`), and
  `<list>` is the list of the probe's environment below plus the two
  variables the user manager needs, `XDG_RUNTIME_DIR=/run/user/<uid>` and
  `DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/<uid>/bus`, which `heavy`
  computes from `<uid>` (`/usr/bin/id -u`) and never takes from the
  caller, and nothing else. Before the re-execution, with builtins only,
  `heavy` checks the caller's `HEAVY_SLOT`: when it is set, the call is
  nested and is refused there (exit 64); the re-executed `heavy` starts
  with no `HEAVY_SLOT` and sets its own when it takes a slot. `bash -p` reads no
  `BASH_ENV` and imports no exported function. After the re-execution
  `PATH` is `/usr/bin:/bin`, and every external command (`systemd-run`,
  `setsid`, `env`, `mktemp`, `getent`, `id`, `flock`, `rm`, `sleep`) is
  called by its absolute path; `bin/framac-provers.sh` is called by its
  absolute path next to `<heavy>`;
- accepts as `<prover>` only `coq` or a prover printed by
  `bin/framac-provers.sh`, and no other argument (exit 64 otherwise);
- refuses a nested call (`HEAVY_SLOT` set; exit 64, tested before the
  re-execution, see above), and the control refuses to run without a scope
  (exit 64). Inside the scope, the control's first act is to read the
  `memory.max` of its own cgroup (`/proc/self/cgroup`, then
  `/sys/fs/cgroup/<path>/memory.max`); when it is not a number (`max`, or
  unreadable), it refuses (exit 64) and runs nothing;
- creates a fresh directory with `mktemp -d`, writes into it the probe C
  file and, for `coq`, its Coq script at
  `<dir>/session/interactive/<goal id>.v` (both held in `heavy` itself),
  and gives the session no other file;
- runs the `frama-c` named by the key `frama_c` of `config/heavy.conf`
  (§2.1; default `/opt/frama-c-sdk/bin/frama-c`, the SDK's wrapper), never
  one found on the caller's `PATH`;
- runs it with a fixed argument vector: the probe file, `-wp -wp-prover
  <prover> -wp-timeout 10 -wp-par 1 -wp-why3-config <home>/.why3.conf
  -wp-report-json <dir>/r.json`, and for `coq` `-wp-interactive batch
  -wp-interactive-timeout 30 -wp-session <dir>/session`. `-wp-why3-config`
  (`fc34: plugins/wp/src/wp_parameters.ml:934-941`) fixes the Why3
  configuration that names the prover commands;
- runs it with a **cleared environment**: inside the scope the command is
  `env -i <list> <frama_c> <vector>`, and the list is exactly
  `PATH=<dir of frama_c>:/usr/local/bin:/usr/bin:/bin`, `HOME=<home>`,
  `USER` and `LOGNAME` (from `id -un`), `LANG=C`, `LC_ALL=C`,
  `TMPDIR=<dir>/tmp`, `HEAVY_SLOT`, `HEAVY_DEPTH`. `<home>` is the home
  directory of the user in the password database (`getent passwd`), not the
  caller's `HOME`. So none of the variables by which Frama-C or Why3 take
  input from the environment reaches the run:
  `FRAMAC_DEVONLY_OPTIONS_PRE` and `_POST`, which are added to the command
  line (`fc34: src/kernel/services/cmdline_parameters/cmdline.ml:244-252`),
  `CPP`, which replaces the preprocessor
  (`src/kernel/internals/runtime/system_config.ml.in:70-76`), `WHY3CONFIG`,
  the `FRAMAC_*` path variables, `OCAMLRUNPARAM`, `LD_PRELOAD`,
  `LD_LIBRARY_PATH`. The directory itself is made with `/usr/bin/mktemp -d`
  under `/tmp`, given explicitly, not under the caller's `TMPDIR`;
  `<dir>/tmp` is created before the run, and the run's working directory
  is `<dir>`, so nothing is read from the caller's current directory.
  `systemd-run` gets the list plus `XDG_RUNTIME_DIR` and
  `DBUS_SESSION_BUS_ADDRESS` (the re-executed `heavy`'s environment); the
  probe's command gets the list only. A Frama-C that needs variables
  of its opam switch is named through a wrapper that sets them, as the
  SDK's wrapper does (§2.1);
- the probe and its control are built the same way and differ by the
  address-space cap alone;
- stops the run after 120 seconds (the probe takes seconds) by the
  process-group cleanup of `heavy` (lines 106-114): `frama-c`, the Why3
  server and the provers it started are killed together. It takes a slot
  like any job and writes the JSON report on stdout. The directory is
  removed by a trap on `EXIT`, `INT`, `TERM` and `HUP`, so on every exit
  path, also after a signal or the timeout;
- exits 69 when the `frama-c` it names is not an executable file (a Rust
  project, an installation outside the SDK with no `frama_c` key, or a
  broken installation), with one line on stderr that names the key to
  write.

**What is then true.** The control runs one fixed goal, written by `heavy`
in a directory that `heavy` created, with a command line no caller
chooses, in an environment no caller chooses, with helpers no caller's
`PATH` chooses, for at most 120 seconds,
inside the scope. It cannot run a caller's sources, options or Coq script.
What remains is outside what this specification controls:

- in git, so visible: `bin/heavy` and `config/heavy.conf` (its `frama_c`
  key names the program the control starts; `--state` prints it, and
  `--delta` shows a change of the file, §2.1);
- not in git, and writable by the agent's own user without system
  access: `<home>/.why3.conf`, whose prover commands the control starts,
  and a Frama-C in an opam switch under the home directory. These are the
  installation every real job uses;
- a caller that runs `bash bin/heavy …` instead of `bin/heavy …` can run
  its own code before the first line (no `-p`). That code runs as the
  caller, with what the caller already has.

`bin/heavy` is a wrapper the caller chooses to call, not a sandbox: an
agent ready to rewrite those files can as well run a tool without `heavy`.

**Every job.** For an ordinary job, `BASH_ENV` and exported functions are
an existing weakness: they could redefine a command, even the builtin
`ulimit`, before the cap is set. The first line of `heavy` becomes
`#!/bin/bash -p`, which closes it for a direct call; the rest of an
ordinary job is unchanged (its helpers are found on the caller's `PATH`
as today, which is harmless there because `ulimit -v` is a builtin applied
before anything is started). The control runs
in every project, also after `keep`; §2.1 says so where the person reads
it.

### 2.3 `bin/framac-heavy-selfcheck.sh`: can the provers start?

A new script of the C templates (`templates/c/tools/bin/`). It runs one
probe per prover, through the real path, with `bin/heavy --selfcheck-probe
<prover>` (§2.2): `frama-c -wp -wp-prover <p>` on a fixed probe, with the
same slot pool, scope and limits as a job. It reads the JSON report
`heavy` prints, and, when needed, runs the control with `bin/heavy
--selfcheck-control <prover>`. The probe is a C file with one goal that
Qed does not close, and, for Coq, the script of that goal; both are held in
`bin/heavy`, which writes them (§2.2). The script itself holds no probe and
builds no command line for `frama-c`. A probe is **not a banked run**: it
does not go through `cc-insert.sh run`, writes no recipe log, and no
verdict or ledger row is made from it.

- **The Coq probe's options.** In batch mode WP looks for the script in the
  session, at `<session>/interactive/<goal id>.v` (`fc34:
  plugins/wp/src/ProverWhy3.ml:254-256`, `285-297`); with none it answers
  `unknown` with "Missing script(s)" (lines 305-310). So the Coq probe runs
  with `-wp-interactive batch -wp-session <dir>/session`, and `heavy` writes
  the script first at `<dir>/session/interactive/<goal id>.v`, the goal id
  being fixed by the probe (the implementation records it once, from a run
  with `-wp-interactive update`).

- The provers probed: those of `bin/framac-provers.sh`, plus `coq` unless
  the campaign runs with `--no-coq` (the option is passed to the script).
  `--only <prover>` probes one prover
  (the gate uses `--only coq`). No binary is looked for on `PATH`:
  WP and Why3 find the prover as they do in a job.
- One line per prover, on stdout:

  ```
  framac-heavy-selfcheck <prover> <ok|CANNOT-START|ABSENT|PROBE-BROKEN> as-cap <KiB|unlimited> why3-memlimit <MB|none> [<first line of the message>]
  ```

  - `ok`: WP's JSON report gives `valid` for the probe goal and that prover.
  - `CANNOT-START`: **the cap is the cause**, shown by a control. WP's
    verdict `failed` (`fc34: plugins/wp/src/VCS.ml:201`) alone does not
    show it: WP gives it for every Why3 `Failure` or `HighFailure`, for
    `OutOfMemory`, and for an internal exception (`ProverWhy3.ml:115-117`,
    `136`), so also for missing libraries, a rejected script or a broken
    driver. When a probe is `failed` under a cap that is not `unlimited`,
    the selfcheck runs it once more with `heavy --selfcheck-control
    <prover>` (no address cap, the scope's `MemoryMax` only). `CANNOT-START` when the
    control gives `valid`; the message is the first run's.
  - `ABSENT`: WP does not know the prover, or `frama-c` itself does not run
    (then every line is `ABSENT`).
  - `PROBE-BROKEN`: any other result: the goal closed by Qed, an answer
    `unknown` or `invalid`, a `failed` whose control is not `valid`, a
    `failed` under a cap that is already `unlimited`, or a `failed` with no
    scope to run the control in. That is a defect of the installation or of
    the probe, not a limit of `bin/heavy`, and no cap value removes it. For
    Alt-Ergo, Z3 and CVC5 the control lifts `heavy`'s cap but not Why3's
    `memlimit` (§1.1): a prover stopped by Why3's limit fails in both runs,
    and the line then reads `PROBE-BROKEN … why3-memlimit <MB> (Why3
    memlimit may be the cause: -wp-memlimit, or memlimit of the Why3
    configuration)`.
  - `as-cap` is the cap of the probe's job; `why3-memlimit` is `none` for
    `coq` (§1.1) and the value WP passes for the others. The line names both
    limits in force. For `coq` only `as-cap` can have stopped it; for the
    others the line does not claim which one did.
- Exit 0 when every line is `ok`; 1 when one is `CANNOT-START` and none is
  `ABSENT` or `PROBE-BROKEN`; 2 otherwise, and on a usage error.
- **Slots.** Each probe is a `heavy` job and takes a slot. Run inside a
  `heavy` job (`HEAVY_SLOT` set), the script refuses (exit 2): the limits of
  a job cannot be checked from inside another one, and a second slot could
  wait for the first.
- **Environment.** The script runs its probes with `HEAVY_MEM_KB`,
  `HEAVY_JOB_MEM_KB` and `HEAVY_SCOPE` removed from the environment, so
  they run under `config/heavy.conf` and the defaults: the limits the
  person owns (§2.1). An exported `HEAVY_MEM_KB` can only make a job
  stricter than what the selfcheck tested, never looser, and cannot fake a
  `CANNOT-START`.
- **No reuse.** A result is not stored or reused: the limits may change
  between two runs, and a stored result would be a file an agent writes.
  The cost is one WP run per prover at each run of phase 0 (seconds, under
  the slot pool), and one Coq run, plus at most one control, per run of the
  gate that has a claim with `attempted` false.

### 2.4 The cc driver: a preflight hold, and the one line for the person

**Phase 0 of `/cc`** runs `bin/framac-heavy-selfcheck.sh` (with `--no-coq`
when the campaign has it) for the phases that need Frama-C, beside
`bin/framac-identity.sh`. A row is added to the table of checks of phase 0,
step 6 (`cc.md`, lines 134-139), after the tool-identity row:

| Check | Needed by | Hold reason when it fails |
|---|---|---|
| `bin/framac-heavy-selfcheck.sh` prints `ok` for `frama-c` and for every prover of `bin/framac-provers.sh` other than `coq`, and `bin/framac-identity.sh --frama-c <frama_c>` prints the same line as `bin/framac-identity.sh` | `enforce`; `evaluate` without `--readiness-only` | `heavy-selfcheck:<provers>` (`heavy-selfcheck:frama-c` for a different identity) |

And one row to the hold table, after `tool-identity:<suffix>`:

| State | Reason | Raised when | A human supplies | Phases blocked |
|---|---|---|---|---|
| `PREFLIGHT-HOLD` | `heavy-selfcheck:<provers>` | a line of the selfcheck for `frama-c` or for a prover of `bin/framac-provers.sh` other than `coq` is not `ok`, or `frama_c` names a Frama-C whose identity is not that of the jobs' | a `frama_c` key naming the Frama-C the jobs use; a `mem_kb` in `config/heavy.conf` under which those provers start; when the line is `ABSENT` because no Frama-C is found, a `frama_c` key naming it; for an SMT prover stopped by Why3's limit, a larger `memlimit` of the Why3 configuration (or `-wp-memlimit` with a positive integer in the jobs, an option of the banked-run allow-list of `preprocessed-overlay.md`); or the installation fixed | enforce, and phase E of evaluate |

- `<provers>` lists the provers, comma-separated, in the order of the
  selfcheck.
- **`coq` never holds.** A Coq that cannot start has a rigorous default:
  no tool limit is attested, and the rows stay open (§2.5). The loop does
  not wait for it (`cc7-sl/references/decisions.md`, *Defaults and
  staleness*: the loop holds only on the barrier and a failed preflight
  check). An `ABSENT` or `PROBE-BROKEN` line for `coq` is reported as an
  error of the installation at the end of phase 0; it is not a hold.
- The hold is an entry of `hold` in `toe.json`, like the other
  `PREFLIGHT-HOLD` rows (`cc7-sl/references/toe-profile.md`, line 47;
  `report-format.md`, the paragraph on `hold`). Their text says "in the
  order of the hold table", so they need no change beyond the new row;
  `cc-lint.sh` checks only the `state` of a hold entry (lines 2430-2433), so
  the reason needs no new vocabulary there.

**The `--no-coq` row of `cc.md`** gains: "Under this option no tool-limit
claim can be attested. The goals stay `COQ-NEEDED`, and the gate rejects
every tool-limit claim, as today."

### 2.5 The gate: `BLOCKED`

`no_ceiling_gate.py` gains a `--selfcheck <script>` option (the path of
`bin/framac-heavy-selfcheck.sh`) and reads one more key of `coq_residual`.

- **The gate runs the selfcheck itself**, once per run, only when some
  claim has `attempted` false, with `--only coq`. It does not read a log
  given by the caller, and the text of a claim does not enter the decision.
  Inside a `heavy` job (`HEAVY_SLOT` set) it does not run it (§2.3), and
  `BLOCKED` is not available.
- A claim may carry `"blocked_by": "heavy-cap"` in `coq_residual`. It is
  display only; the gate replaces it with the selfcheck's line.
- **The rule.** A claim gets **`BLOCKED`** when all of these hold:
  `attempted` is false; every other mechanical check passes (goal dump,
  reproducer, store-bloat); the disjoint judge has not refuted the claim
  (its verdict is not `missing-hyp` or `closeable`); and the selfcheck run
  by the gate printed a line whose prover field is `coq` and whose status
  is `CANNOT-START`. A line for another prover does not count. A claim with
  a judge verdict `ceiling` and a blocked Coq attempt is `BLOCKED`, not
  `PASS`.
- Otherwise the result is as today. In particular: `attempted` false with a
  selfcheck whose `coq` line is `ok`, `ABSENT` or `PROBE-BROKEN`, or with no
  `--selfcheck`, is `REJECT`; `--no-coq` gives no `BLOCKED` (Coq is not
  probed, §2.3).
- The message: `BLOCKED-BY-POLICY: coq — <selfcheck line>`, then the value
  of `coq_as_kb` (a number, `keep` or `undecided`).
- `report()` counts `BLOCKED` with `REJECT`, `FAIL` and `PENDING` (line 110),
  prints it with the mark `!! `, and the summary reads
  `<n> REJECT/PENDING/BLOCKED`. Exit status 1, like `PENDING`.
- The two copies of the gate (`sl-internal/scripts/` and
  `sl-monitoring-sl/sl-internal/scripts/`) stay byte-identical.

**What remains agent-writable, and why it is acceptable.** The agent writes
the claims file, can run Coq jobs or not, and could edit
`config/heavy.conf` or `bin/heavy`. What it can no longer do is make the
gate answer `BLOCKED` by writing a sentence, or by exporting a lower cap:
the gate runs the selfcheck itself, with the environment of §2.3. **The tag
in `notes` is typed by the agent**, and `--state` counts tags, not gate
results: a tag with no `BLOCKED` result behind it is not detected by a
lint (the gate's output is not a ledger). It is written only after a gate
run that printed `BLOCKED` for that row's claim. Even an
agent that forces a `BLOCKED` gains no claim: `BLOCKED` is never `PASS`, the
row stays open, and the terminus stays blocked. What it would gain is a row
shown as waiting for the person instead of as its own unfinished work; the
file and the script are in git, and the value in force is printed by
`--state`.

**What `BLOCKED` means for the row.**

- It is **not** a tool limit. The catalogue row stays `OPEN`, the verdict
  `RESIDUE(C)`. The terminus rule of `no-ceiling.md` (Fix D) is unchanged:
  a blocked claim blocks the terminus as a pending one does.
- The `notes` cell of the row of `verdicts.tsv`
  (`model-acsl-monitoring/references/overlay-ledgers.md`, lines 82-83)
  carries the tag `BLOCKED-BY-POLICY: coq`. It replaces `COQ-NEEDED` on that
  row: a goal carries one of the two, never both. `COQ-NEEDED` stays the
  word for Coq work not done (also under `--no-coq`); the new tag is only
  for a Coq attempt that the gate found forbidden by the cap.
- **Removing the tag.** The coordinator removes it when it rewrites the row
  after a Coq attempt that ran: the row then carries the result (a
  verdict, or the gate's answer for an attempted-and-failed claim), or
  `COQ-NEEDED` again if the Coq work is still to do.
- `bin/cc-lint.sh --state` counts the rows of `verdicts.tsv` whose `notes`
  cell contains the exact text `BLOCKED-BY-POLICY: coq` and prints, when
  the count is not 0, `blocked-by-policy: coq <n> rows (coq_as_kb=<value>|keep|undecided)`.
  A `notes` cell with both `BLOCKED-BY-POLICY: coq` and `COQ-NEEDED` is a
  finding of the overlay ledger checks (`bin/cc-lint.sh --overlay`),
  severity FAIL: rule **C-V21** (proposed id: `overlay-ledgers.md` has C-V1
  to C-V11, and C-V12 to C-V20 are claimed by other specifications of the
  set).
- **The one line for the person.** While `coq_as_kb` is not `keep` (it is
  undecided, or a value under which Coq still cannot start) and the count
  is not 0, `--state` also prints `sponsor-input: heavy-cap coq <n>
  rows <KiB>`, once whatever `<n>`, and `SOFT-RESIDUAL.md` §C carries one
  line made from it, as "an input only the sponsor has" (`report-format.md`,
  the table of the sign-off sheet; a computed value is pasted, never
  typed):
  "`bin/heavy` caps Coq at <KiB> KiB (`coq_as_kb` if set, else the job
  cap) and Coq cannot start under it; <n> rows wait. Write `coq_as_kb=<KiB>|unlimited` in `config/heavy.conf` to let
  Coq run in a Coq job (the scope still bounds memory), or `coq_as_kb=keep`
  to keep the cap: then no tool limit can be attested for them." One line,
  however many rows.
- **After `keep`.** The line leaves §C: the input is given. The rows stay
  `RESIDUE(C)` with their tag, and `--state` shows `coq_as_kb=keep`. The
  skills do not ask again, and never ask per goal.
- **After a value.** The next cycle runs the Coq attempts as Coq jobs and
  removes the tags of the rows whose attempt ran. If the selfcheck still
  prints `CANNOT-START` for `coq`, the tags stay and the line stays, with
  the new cap in it. Because `CANNOT-START` needs a `valid` control
  (§2.3), the line never asks for a cap when the cap is not the cause;
  `coq_as_kb=unlimited` can never leave it standing.

### 2.6 The skills

- `frama-c-monitoring` (*Classify every red goal*, the Coq escalation at
  lines 345-360) and `time-loop` (the ladder to status 3): the Coq attempt
  of a tool-limit claim is a Coq job (§2.2). When it cannot start, run the
  gate with `--selfcheck`, write the tag of §2.5, and do not ask the person
  for an exception per goal; the one line of §2.5 is the request.
- `templates/c/commands/cc.md`: the hold row and the `--no-coq` text of
  §2.4.


## 3. Files touched

| File | Change |
|---|---|
| `templates/common/tools/bin/heavy` | `#!/bin/bash -p`; the re-execution of the probe modes and absolute helper paths; `--profile=coq`; `--selfcheck-probe` and `--selfcheck-control` with the probe and its Coq script; reading `config/heavy.conf` (`mem_kb`, `coq_as_kb`); `HEAVY_MEM_KB` lower-only; the header (point 2: the job cap, the Coq job and its guarantee) |
| `templates/c/tools/bin/framac-heavy-selfcheck.sh` (new) | §2.3 |
| `templates/c/tools/bin/framac-identity.sh` | `--frama-c <path>`: the identity of a named binary (§2.1) |
| `templates/common/skills/sl-internal/scripts/no_ceiling_gate.py` and its copy under `sl-monitoring-sl/` | `--selfcheck`, the `BLOCKED` result, `report()`, the selftest cases of §5 |
| `templates/c/tools/no-ceiling.md` | a short section: a lever a limit forbids |
| `templates/c/commands/cc.md` | the check row of phase 0, step 6, and the hold row `heavy-selfcheck:<provers>`; the `--no-coq` row |
| `templates/c/skills/time-loop/SKILL.md`, `templates/rust/skills/time-loop/SKILL.md` | the cap is `mem_kb` of `config/heavy.conf`; `HEAVY_MEM_KB` only lowers it |
| `templates/c/skills/frama-c-monitoring/SKILL.md`, `templates/c/skills/time-loop/SKILL.md` | §2.6 |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | the tag `BLOCKED-BY-POLICY: coq` in `notes`, exclusive with `COQ-NEEDED` |
| `templates/common/tools/bin/cc-lint.sh` | the `heavy-conf:` line of `--delta`; the `heavy-mem-kb:`, `heavy-frama-c:`, `heavy-coq-as-kb:`, `blocked-by-policy:` and `sponsor-input:` lines of `--state`; rule C-V21 under `--overlay` |
| `templates/common/skills/cc7-sl/references/report-format.md` | §C: the `sponsor-input: heavy-cap` line is pasted from `--state` |
| `templates/c/README.md` (the resource guard paragraph, near line 432) | the two limits, Why3's `memlimit`, the Coq job, `config/heavy.conf`, and the control that runs uncapped also after `keep` |
| `sdks/frama-c-sdk/README.md` | the answer of Q4 once measured |
| `sdks/rocq/mcp/rocq_mcp/backend.py`, `sdks/rocq/mcp/MANIFEST.md`, `sdks/rocq/tests/mcp/test_backend.py` | checked, **not changed**: the Rocq MCP backend reads `HEAVY_MEM_KB` itself as the default of `ROCQ_PET_MEM_KB` for its own `pet-server` (`backend.py:65-78`); it does not go through `bin/heavy`, so the lower-only rule does not reach it, and it does not read `config/heavy.conf` |
| `tests/test_templates.py` and the new tests of §5 | §5 |

No page of `docs/` describes the resource guard; none is touched. The Rust
README (`templates/rust/README.md`, near line 441) describes `bin/heavy`
too, but has no Coq job: it gains one sentence that `--profile=coq` is for
the C driver.


## 4. Out of scope

- Raising the default cap, or removing the address-space limit. The cap is
  the person's.
- The memory watchdog and the host's crash handler.
- Whether the Coq attempt of the ceiling gate may be waived for a class of
  goals: [`wp-cbits-mask-partition.md`](wp-cbits-mask-partition.md) §4.5
  answers it. The attempt stays mandatory, and no class of goals is exempt.
  This specification only makes the attempt possible.
- The Rust templates' copy of the time-loop skill, which describes the same
  cap; it has no ceiling gate that needs Coq.
- `bin/rocq-guard.sh` and the Lean build. Whether a code-blind Rocq build
  can fail to start under its own 8 GiB cap is an open question (Q6), not a
  claim of this specification.


## 5. Tests and acceptance criteria

Level 1, hermetic (`.kb/level1-tests.md`): `frama-c` and the provers are
stand-in scripts, and host capabilities (a user systemd, `ulimit -v`) are
probed and skipped with their reason. The stand-in "Coq" is a small program
that maps more address space than a given size and fails when it cannot,
started by the stand-in `frama-c` **by absolute path, from a directory that
is not on `PATH`**, as Why3 starts Coq. The stand-in `frama-c` writes a
JSON report with `valid` or `failed`. Each test can fail.

`bin/heavy`:

1. `heavy --profile=coq` with no `config/heavy.conf`: the stand-in Coq that
   needs more than 1572864 KiB fails (the job runs under the job cap).
2. With `coq_as_kb` above that size and a scope available: the same job
   succeeds; a job without the profile in the same project still fails
   above the job cap. A `PATH` that a stand-in `frama-c-sdk-exec` puts in
   front of the caller's does not change the result.
3. With `coq_as_kb` set and `HEAVY_SCOPE=0`: the value is refused, one line
   on stderr, and the job fails as in test 1.
4. `--profile=coq` on a command with `-wp-prover alt-ergo,coq`, or with no
   `-wp-prover`: exit 64, nothing run. Under `HEAVY_SLOT` with a raise:
   exit 64.
5. The environment does not set the Coq cap: with `coq_as_kb=…` and
   `HEAVY_COQ_AS_KB=…` exported and no file, the Coq job runs under the
   job cap.
6. The job cap: `mem_kb` in the file sets it; `HEAVY_MEM_KB` below it
   lowers it for that call; `HEAVY_MEM_KB` above it does not raise it.
7. `--selfcheck-control`: refused without a scope. Each of these gives
   exit 64 and runs nothing (a stand-in `frama-c` records every call, and
   the record stays empty): a command after the prover name (`heavy
   --selfcheck-control coq ./other-program`); a second source (`… coq
   unit.i`); an extra `-cpp-extra-args=…`; an extra option after the prover
   name (`… z3 -wp-fct f`); a Coq script given by the caller (`… coq
   --script x.v`, or any path argument); a nested call (`HEAVY_SLOT` set);
   a prover not in `bin/framac-provers.sh` and not `coq`. And a run that
   succeeds records exactly the fixed argument vector of §2.2, and runs
   the `frama-c` that `frama_c` names, not a stand-in placed first on the
   caller's `PATH`: the one `frama_c` names in the test's
   `config/heavy.conf`. With `FRAMAC_DEVONLY_OPTIONS_PRE`,
   `FRAMAC_DEVONLY_OPTIONS_POST`, `CPP`, `WHY3CONFIG`, `LD_PRELOAD`,
   `TMPDIR` and a foreign `HOME` exported, the stand-in records an
   environment that is exactly the list of §2.2, with `HOME` from the
   password database, and the fixed vector only; the same for
   `--selfcheck-probe`. A stand-in that sleeps past the limit is killed
   with a child it started, and in every case (success, timeout, `SIGTERM`
   to `heavy`) the directory no longer exists afterwards. (The test may
   shorten the limit in a copy of `heavy`; `heavy` reads no variable for
   it.)
7a. **`heavy`'s own start.** With a directory first on the caller's
   `PATH` that holds stand-ins named `env`, `systemd-run`, `setsid`,
   `mktemp`, `getent` and `id` (each records that it ran), with `BASH_ENV`
   naming a file that records that it ran, and with an exported function
   `env` (and one named `ulimit`): `--selfcheck-control z3` and
   `--selfcheck-probe z3` run none of them; the scope is the real one (or,
   where the host has none, the run is refused, as without a scope); the
   recorded environment of the probe's command is still exactly the list,
   and `systemd-run` received the computed `XDG_RUNTIME_DIR` and
   `DBUS_SESSION_BUS_ADDRESS`, not exported foreign values; a control whose
   cgroup's `memory.max` is `max` (a stand-in scope with no limit) exits 64
   and runs nothing; a call with `HEAVY_SLOT` exported exits 64 before the
   re-execution;
   and its working directory is `<dir>`, with `<dir>/tmp` present. (Where
   the test cannot rely on `/usr/bin/systemd-run`, it uses a copy of
   `heavy` with that constant edited to a fixed-path stand-in.)
7b. `frama_c`: with the key set to a stand-in outside every `PATH`, the
   probe runs that file. With no key and no `/opt/frama-c-sdk/bin/frama-c`
   (the test copy's default path edited to a missing file): exit 69, and
   the selfcheck's lines are `ABSENT … (write frama_c=<absolute path> in
   config/heavy.conf)`; the hold of §2.4 names the key. With a stand-in
   `frama_c` whose identity line differs from that of the `frama-c` on
   `PATH`: the hold `heavy-selfcheck:frama-c`. `cc-lint.sh --delta` on a
   fixture where `config/heavy.conf` differs from `HEAD` prints the
   `heavy-conf:` line, and none when it does not.
8. A job with no profile and no file behaves as before. The token test of
   `tests/test_templates.py` (line 451, `ulimit -v`) passes unchanged; it
   gains the tokens `--profile=coq` and `config/heavy.conf`.

`bin/framac-heavy-selfcheck.sh` (the stand-in Coq can be told to fail only
above a size, or always):

9. All stand-ins answer `valid`: one `ok` line per prover, exit 0.
10. The stand-in Coq cannot map its region under the cap and succeeds under
    the control: the `coq` line is
    `CANNOT-START … as-cap 1572864 why3-memlimit none <message>`, exit 1.
11. The stand-in Coq starts and fails to compile the probe's script (it
    fails under the cap and under the control alike): `PROBE-BROKEN`, not
    `CANNOT-START`, exit 2; the gate on a claim then gives `REJECT`.
12. With `coq_as_kb=unlimited` and a stand-in Coq that fails: `PROBE-BROKEN`
    (no control is run). With no scope and a failing Coq: `PROBE-BROKEN`.
13. The Coq probe's command has `-wp-interactive batch` and
    `-wp-session <dir>/session`, and the script is at
    `<dir>/session/interactive/<goal id>.v` before WP runs (the stand-in
    `frama-c` answers `unknown`, "Missing script(s)", when it is not).
14. A prover the stand-in `frama-c` does not know: `ABSENT`, exit 2. A
    stand-in that answers `unknown`: `PROBE-BROKEN`, exit 2.
15. Run under `HEAVY_SLOT`: exit 2, nothing run. With `HEAVY_MEM_KB`
    exported low, the result is that of `config/heavy.conf` and the
    defaults.
16. `--no-coq`: no `coq` line.

The cc driver:

17. A fixture project whose selfcheck prints `CANNOT-START` for `z3`:
    `toe.json` has the hold `heavy-selfcheck:z3`, state `PREFLIGHT-HOLD`,
    and enforce does not start. The same for `coq` only: no hold. The same
    under `--no-coq`: no `coq` line, no hold. (A check of the two tables
    and of the rule in `cc.md`, and of the `hold` entry by the profile
    checks of `cc-lint.sh`, lines 2430-2433, on the fixture.)
18. **The stated remedy lifts the hold.** The same fixture, with a stand-in
    `z3` that needs more than 1572864 KiB: hold. With `mem_kb` above that
    size written in `config/heavy.conf`: the next phase 0 has no hold. With
    `HEAVY_MEM_KB` exported instead and no file: the hold stays.

The gate (`no_ceiling_gate.py --selftest`, with a stand-in selfcheck):

19. A complete bundle with `attempted` false and a selfcheck whose `coq`
    line is `CANNOT-START`: `BLOCKED`, exit 1.
20. The same with the `coq` line `ok` or `PROBE-BROKEN`: `REJECT`. With a
    `CANNOT-START` line for `z3` only: `REJECT`. With no `--selfcheck`:
    `REJECT`.
21. The same as 19 with a twin that proves, with no goal dump, with
    store-bloat: `REJECT` each. With a judge verdict `closeable`: `REJECT`.
    With a judge verdict `ceiling`: `BLOCKED`.
22. A claim whose `blocked_by` says anything (`"campaign option --no-coq"`,
    a copied selfcheck line) with the `coq` line `ok`: `REJECT`. The text
    of `blocked_by` never changes the result.
23. `report()` lists the `BLOCKED` claim with `!! ` and counts it.
24. The two copies of the gate are byte-identical (a test of
    `tests/test_templates.py`).

`bin/cc-lint.sh`:

25. `--state` on a fixture with two rows tagged `BLOCKED-BY-POLICY: coq`
    and no `config/heavy.conf` prints
    `blocked-by-policy: coq 2 rows (coq_as_kb=undecided)`,
    `heavy-mem-kb: 1572864` and `heavy-coq-as-kb: undecided`; with
    `coq_as_kb=keep`, `keep`.
26. `--overlay` on a row whose `notes` holds both tags: a C-V21 FAIL.
27. `--state` on the fixture of 25 prints **one** `sponsor-input:
    heavy-cap coq 2 rows 1572864` line; with `coq_as_kb=2097152`, one line
    with that value; with `coq_as_kb=keep`, none; with no tagged row, none.

Level 2 (in the SDK, not hermetic): the selfcheck under the default cap
gives the answer of Q4. Its Coq probe is shown to reach Coq with its script
found: the JSON report names Coq for the probe goal, not Qed, and WP
prints no "Missing script(s)" warning.


## 6. Open questions

- **Q1. A default for `coq_as_kb`?** Shipping `unlimited` would have
  avoided the campaign's dead end, since the scope still bounds the memory
  used. It also changes a limit the person may have set on purpose.
  Proposed: no default; the selfcheck and the line of §2.5 make the problem
  visible on the first cycle that needs Coq.
- **Q2. Is the argument check of `--profile=coq` enough?** It stops a
  mistaken use, not a determined one: a script given as the command can run
  anything. The bound that matters is the scope. The alternative is to
  refuse any command but `frama-c` itself under the profile.
- **Q3. Should a Coq that cannot start hold the loop?** Proposed: no
  (§2.4), because there is a rigorous default. The other answer holds
  enforce until `coq_as_kb` is decided, at the cost of a stopped campaign
  that may never need Coq.
- **Q4. Does the SDK's Coq fail under the default cap?** src says so; a Coq
  of this host, built with another OCaml, does not. One run of the selfcheck
  in the SDK answers it, through WP, and the answer belongs in the SDK's
  README.
- **Q5. Other levers.** Only Coq is treated. The same shape exists for a
  prover that is not installed and for a judge that is unreachable (the
  gate already has `PENDING` for the judge). Should `BLOCKED` be general
  from the start?
- **Q6. `bin/rocq-guard.sh`.** A code-blind Rocq build that cannot start
  under 8 GiB would fail the model check, and the barrier or the model
  gate would hold in the same way. Should the selfcheck cover it?
- **Q7. A key that turns the control off?** The control (§2.2, §2.3) runs
  without the address cap even after `keep`. A person to whom no uncapped
  run is acceptable could write `control=off`: every `failed` probe is then
  `PROBE-BROKEN`, never `CANNOT-START`, so the gate never answers `BLOCKED`
  and the rows stay plain class C. Proposed: add the key only if a person
  asks for it; the control is one fixed goal inside the scope.

## Revision history

- **Round 1 (2026-12-26).** After review r1. The selfcheck goes through WP
  and Why3 (`frama-c -wp -wp-prover <p>`), not `PATH`, because the SDK's
  Coq is not on `PATH` and Why3 starts it by absolute path. Why3's own
  `memlimit` is described; WP passes none for Coq. The per-tool variable and
  its wrappers are replaced by a Coq-only job (`heavy --profile=coq`) whose
  cap comes from a file the person writes, `config/heavy.conf`, with `keep`
  as the recorded answer. The hold moves from `bin/preflight.sh` (the host
  check) to the hold table of `/cc`, as `heavy-selfcheck:<provers>`; Coq
  alone never holds. The gate runs the selfcheck itself and ignores the
  text of `blocked_by`; the literal `campaign option --no-coq` is dropped,
  and `--no-coq` keeps `COQ-NEEDED`. The state-file line is dropped:
  `--state` counts the tag in the `notes` of `verdicts.tsv`. Tests for each
  part of §2. Campaign counts and wording replaced by general wording; the
  runtime explanation marked as expected; `rocq-guard.sh` moved to Q6.
- **Round 2 (2026-12-26).** After review r2. `CANNOT-START` now needs a
  control: a `failed` probe is run again with no address cap
  (`heavy --profile=coq-control`, scope only, probe digest checked), and
  only a `valid` control makes the cap the cause; every other failure is
  `PROBE-BROKEN` and never gives `BLOCKED`. The job cap has one
  person-owned source, `mem_kb` of `config/heavy.conf`, read by the jobs,
  the selfcheck and the gate; `HEAVY_MEM_KB` may only lower it; the hold
  names `mem_kb`, and a test shows that it lifts the hold. The Coq probe's
  options and script path are given. The form of a Coq job is stated (not
  through `verify.sh`). The lint rule is `C-V21` under `--overlay`, FAIL.
  The tag is said to be agent-typed, and who removes it is stated. A row
  for the table of checks of phase 0, and no reuse of a result. The
  `sponsor-input` condition matches "After a value". §4 points to
  `wp-cbits-mask-partition.md` §4.5 for the mandatory Coq attempt.
- **Round 3 (2026-12-26).** After review r3. The control takes no command
  line: `bin/heavy --selfcheck-probe <prover>` and `--selfcheck-control
  <prover>` take a prover name only, and `heavy` writes the probe and its
  Coq script into a fresh directory, builds the fixed `frama-c` command on
  a fixed `PATH`, and runs it under `timeout 120`; nested calls, other
  arguments and unknown provers are refused (test 7 lists the six refusals
  and more). The probe moves from the selfcheck script into `heavy`. §2.1
  says that the control runs uncapped also after `keep`; Q7 asks about a
  key to turn it off. The hold row and the `PROBE-BROKEN` line name Why3's
  `memlimit` for the SMT provers. §3 lists the Rocq MCP backend as checked
  and not changed.
- **Round 4 (2026-12-26).** After review r4. The probe and its control run
  with a cleared environment (`env -i` and a listed set of variables, `HOME`
  from the password database) and a fixed Why3 configuration
  (`-wp-why3-config`), so that no variable read by Frama-C or Why3 changes
  what runs; "What is then true" names the installation files that remain.
  A third key of `config/heavy.conf`, `frama_c`, names the Frama-C of the
  probes (default: the SDK's wrapper), for a Frama-C in a user's opam
  switch; `--state` prints it and the hold names it. The 120-second limit
  kills the whole process group, and the directory is removed on every
  exit path. Test 7 gains the environment, timeout and cleanup checks;
  test 7b covers `frama_c`. The fixed `PATH` for `frama-c` itself is
  replaced by the key.
- **Round 5 (2026-12-26).** After review r5. In a probe mode `heavy` first
  executes itself again under `/usr/bin/env -i` with a listed environment
  (the probe's list plus `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS`)
  and `/bin/bash -p`, and calls every helper by absolute path; the first
  line of `heavy` becomes `#!/bin/bash -p` for every job. Test 7a covers
  stand-in helpers first on `PATH`, `BASH_ENV` and exported functions.
  The probe's working directory is `<dir>`, with `<dir>/tmp` created.
  Phase 0 checks that `frama_c` has the identity of the jobs' Frama-C
  (`bin/framac-identity.sh --frama-c`), and `cc-lint.sh --delta` shows a
  change of `config/heavy.conf`. "What remains" is restated as outside
  the specification's control.
- **Round 6 (2026-12-26).** After review r6. `heavy` computes
  `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS` from the uid; the
  control checks that its own cgroup's `memory.max` is a number; the
  `HEAVY_SLOT` refusal is made before the re-execution. Test 7a covers the
  three.
- **Round 6, routed item (2026-12-26).** A banked Coq attempt is
  `bin/heavy --profile=coq bin/cc-insert.sh run … -- … -wp-prover coq`;
  `-wp-memlimit` in the hold row is the banked-run allow-list option of
  `preprocessed-overlay.md`; a selfcheck probe is not a banked run.
- **Round 6, correction (2026-12-26).** A Coq job is a working run, not a
  banked run: banked runs refuse Coq in version 1 (`preprocessed-overlay.md`
  Q10). A banked job is `bin/heavy bin/cc-insert.sh run …` with a non-Coq
  prover.
- **Consistency item (2026-12-26).** Phase 0 resolves the jobs' Frama-C as
  banked runs do (`$FRAMA_C`, else the first `frama-c` on `PATH`) before
  comparing identities with `frama_c`.
- **Maintainer's answers and step 1 (2027-01-02).** On issue #155: Q1, no
  default for `coq_as_kb`; Q5, `BLOCKED` for Coq only at first; Q2, Q3, Q4,
  Q6 and Q7 as proposed, for now. The order is `config/heavy.conf` with
  `bin/heavy`, then the selfcheck, then the gate. Step 1 fixes three points
  the text left open: a line of `config/heavy.conf` that cannot be used is
  named on stderr and its key keeps its earlier value or default; a
  `HEAVY_MEM_KB` above the job cap is ignored with one line on stderr; a
  nested Coq job is refused when `coq_as_kb` is above both the job cap and
  the limit it inherits, so inside a Coq job it runs. `heavy` reads past the
  key `frama_c` until the probe modes use it.
