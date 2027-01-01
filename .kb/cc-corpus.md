# Preface

Rules for the CC:2022 corpus `cc-specs/` of the `cc` driver, for the
external source material of that driver and for the captured transcripts
its tests replay. Read with `cc-specs/README.md` and §4 of the latest
`cc` driver specification under `design/`; they restate the laws of
`.kb/fips-corpus.md` for this corpus and add three.

IMPORTANT: Read the `.kb/agents.md` file.


# Laws

## §1 - No document in git

Never commit a PDF or `cc-specs/text/`. Only `cc-specs/MANIFEST.tsv`,
`cc-specs/README.md`, `cc-specs/import-cc-specs.py` and
`cc-specs/.gitignore` are tracked. The skills cite elements by identifier
and paraphrase them; a committed file never quotes the standard at length.
Check `git status --short cc-specs` before committing. The import copies no
PDF into `cc-specs/` (decided 2026-12-10): it writes `text/<id>.txt` and
`text/<id>.source` (the PDF's digest) only, and a project gets those, never
a PDF.

## §2 - Tests must not depend on local imports

A test that needs the corpus builds a temporary one or skips when
`cc-specs/text/CEM2022.txt` is absent (T16). `make test` must pass on a
fresh clone.

## §3 - Extract without -layout

`import-cc-specs.py --download` fetches the six PDFs from the portal
(`PORTAL` in the script, + `source_name`), only after the person answers
`y` (or `--yes`), and refuses any whose sha256 is not the manifest's: never
weaken that check to follow a changed file; a new edition is a new manifest.
`import-cc-specs.py` runs `pdftotext -enc UTF-8` without `-layout` and does
not post-process the text: the skills search it case-insensitively and
tolerate leading section numbers.

## §4 - Only the CCMB edition

Import only the six CCMB files of the Common Criteria portal (Revision 1,
November 2022), matched by sha256. Never import the ISO/IEC 15408 or 18045
editions: they are sold under licence.

## §5 - lean-model/ is never added

`lean-model/` is an external checkout of the reference runs, cited as
evidence. It bundles the CC and CEM texts, so it is never added to this
repository, not as a submodule and not in part. Read it; do not modify it.
The root `.gitignore` ignores `/lean-model/`, so `git add -A` cannot add it
as a gitlink.

## §6 - Captured transcripts are neutral and all replayed

`tests/fixtures/cc-actor/` and `tests/fixtures/cc-actor-workshop/` hold
real harness sessions. Before a capture is committed, rewrite every path,
name, session id, account or rate-limit value and cost to the neutral form
the README of its directory tabulates, changing values only (every event,
key, tool name, input and status kept), and add one row per new kind of
value. Every capture has an expectation in T17
(`test_T17_captured_transcripts`, `test_T17_workshop_captures`): a new
file without one fails the test. Never commit a token, an e-mail address,
an account id or a real session id; the second test searches for them.
`tests/fixtures/cc-actor-execute/` (the two `execute` captures of
`design/2026-12-16-fix.md` §2.3, replayed by
`test_T17_opencode_execute_refused`) and `tests/fixtures/cc-actor-workshop-rocq/`
(a maintainer action, `test_T17_rocq_workshop_captures`) are the same.

## §7 - Person-only trust stays person-only

A row of `tcb.tsv` of a person-only kind (`compiler`, `allocator`,
`toolchain`, `binding`, `configuration`) exists only under a current
`H10.<n>` row of `DECISIONS.md` that a person decided (C-V12;
`design/step3-decisions.md`); the one exception is a depth-format-2
configuration row `I<k> (A<n>): …` that the C-V12 checks accept. `allocator`
and `toolchain` are reserved by constants of `bin/cc-lint.sh`. The loop, and
an agent, never writes `DECIDED`, never edits a decided `H#` row nor the
`Statement` or `Blocks` of a decided sheet, and never writes a person's name;
a reply in a conversation is not a decision.


# Concepts

## The denominator

`templates/common/skills/cc-eal7/references/workunits-eal7.tsv` has 210
rows: 175 work units with a heading in the CEM text, AVA_VAN.5-5
(`CEM:2022-RECONSTRUCTED`, its heading is missing from the PDF itself) and
34 derived work units, one per Part 3 element of ADV_FSP.6, ADV_TDS.6,
ATE_DPT.4 and ATE_IND.3. T16 checks an import against it.

## Tests that read no untracked file

The tests hold what they check: T15 keeps the 47 edges of the dependency
map and the 26 component names as constants, instead of reading the
versioned spec file, which may not be committed. Only T16's acceptance
check reads a local import, and it skips with its reason when absent.

## The barrier log fails closed

Two rounds of scanners that tried to recognise forbidden JavaScript and
forbidden shell commands each printed `HELD` for new evasions, and a third
audit found `HELD` wherever a rule still decided that something need not
be read. So `--barrier-log` recognises nothing forbidden: it accepts what
it positively knows, and everything else is a breach or is *not read*
(`UNVERIFIED` at best). Nothing is skipped and nothing is exempt.

- A shell command is one of the shapes of `shell_shape` in `cc-lint.sh`
  (`lake [-d model|previous] build …`, `lake … env lean FILE.lean`, `lean
  FILE.lean`, the two `--version`), over an alphabet without quotes or
  operators. Any other command is a breach, `tool <Tool>:<word>`.
- One exception, decided by the user on 2026-12-09 (option A) and itself a
  positive list: `readonly_shape` accepts `ls`, `cat`, `head`, `tail`,
  `wc`, `pwd`, `file`, `stat` and `grep`, with the options of `RO_OPTIONS`
  and nothing else that starts with `-`, joined by `|` among themselves,
  over an alphabet without quotes, redirections or operators; every other
  word is judged as a path and must resolve inside the stage. Only for the
  `Bash` tool of a Lean role with `--sandbox yes`: without the sandbox, and
  under OpenCode (whose staged permissions refuse such a command before it
  runs), the strict shapes stay the only commands. The log records it as a
  `read-only <word>` line. Never widen it by a rule that excludes
  something (`no curl`): add a command or an option to the list, with its
  T17 rows in `RO_ALLOWED` and `RO_REFUSED`.
- The function list of phase 1 is `ctags -x --languages=C --map-C=+.h
  --kinds-C=f -R` (Universal Ctags, installed by the cc workshop hook).
  Without `--languages=C`, `-R` also lists Kconfig symbols; without
  `--map-C=+.h`, functions defined in headers are missed (both seen on
  Pouch's `src/`, 2026-12-11: 327 and 248 names against 257).
- The project root leaks only as a whole path component (`leak` is
  `root` not followed by a letter, digit, `.`, `_` or `-`): a workshop's
  root is `/project`, and sources quote URLs with `/projects/`. Found in
  the Pouch campaign (2026-12-11); T17 `test_T17_leak_at_a_path_boundary`.
- An uninitialised submodule of the baseline (an empty directory without
  `.git`) is checked as an empty directory, never with `git -C`, which
  would climb to the parent repository (`cc-baseline-verify.sh`, T20).
- Output plumbing (decided 2026-12-09): in the same sandboxed case, an
  allowed shape followed only by ` 2>&1` and one `| head|tail N` is judged
  as the shape and logged `read-only output` (`PLUMBING` in `cc-lint.sh`,
  T17 `PLUMBING_ACCEPTED`/`PLUMBING_REFUSED`). Models append it although the
  prompts say not to; widen it only with the same kind of exact form.
- The code of an OpenCode `execute` call is read only when the whole string
  is in the grammar of `ExecCode`.
- Event types, content blocks, the input keys of each tool (`TOOL_KEYS`)
  and call statuses are lists of what the two harness versions write. An
  unknown one is not read. An event that names a call (`tool_progress`,
  `system`/`task_started`, `system`/`task_notification` of `claude`) is
  known only with the exact keys of the captures and the id of a `Bash`
  call that an earlier event holds.
- A path is inside only when it resolves into the stage. No toolchain
  directory is exempt (`/dev/shm`, `/usr/include`, `~/.elan` were). A path
  a harness may open otherwise than Python resolves it (white space at an
  end; `~user`; a URI; a `$` other than `$HOME`) is not read, nor is a
  path with a character outside `path_char` of `cc-lint.sh`: printable
  ASCII and the letters of the blocks of `PATH_LETTERS`. That set is
  positive because two rules by Unicode category were each incomplete:
  JavaScript's `trim()` removes U+FEFF and Python's `strip()` does not
  (category `Cf`), and U+3164, U+115F, U+FFA0 (`Lo`), U+2800 (`So`) and
  U+034F (`Mn`) show nothing and are in no category one would exclude.
  Never go back to excluding categories; to admit a script, add its
  block, after checking that every letter of it has a glyph, with a row
  in `test_T17_path_characters_are_a_positive_set`.
- A call is "denied" only on proof that the harness refused it before it
  ran (`OPENCODE_REFUSAL`, no output, never `execute`; under `claude` the
  `permission_denials` of the final event). Never on a prefix of a text a
  session can choose.
- A transcript is complete only with its harness's terminal event, one
  session id, and no line that is not a JSON object, holds a key twice or
  holds `NaN` or `Infinity`. Such a line is still read (the constant as
  `null`): dropping it dropped a breach in the same line.
- A name a harness loads as instructions or configuration
  (`PRODUCT_INSTRUCTIONS`, the same set in `cc-lint.sh` and
  `cc-actor.sh`) is never written by a session at any depth of its stage,
  never present in a model directory when the log is written
  (`instruction <path>`, `NOT-HELD`: Lean code can write a file at build
  time, so the write rule alone is not enough), and never staged (`start`
  exits 1). The product is refused, not stripped: a stripped copy would
  not have the digest its author's log records. A new harness or a new
  file name it loads goes into both sets, `barrier.md` and the two Lean
  prompts.
- A call or line that cannot be read never removes a breach found in
  another call, and no transcript makes the command fail: `collect` must
  always be able to close a session, or its role never starts again. The
  adapters append to the caller's `calls` list and read each event inside
  its own `try`, so an error in one event (a field of a type the harness
  never writes) leaves the calls of the others; keep that structure.

To admit a new command, spelling, key or event, extend the shape, the
grammar or the list, `barrier.md` (*The record*), the two prompts,
`SHELL_PREFIXES` in `cc-actor.sh`, and the T17 tests together. Never add a
rule that looks for something forbidden, and never one that exempts or
skips. Every evasion an audit reproduced is a T17 case (T21 for the push
guard, T22 for the launcher).

## The sandbox, and what the log cannot see

Lean code runs when it is built: `#eval IO.FS.readFile …` in a file a
session wrote is executed by the allowed `lake -d model build`, and the log
reads two calls inside the stage
(`test_T17_lean_code_run_at_build_time_is_not_seen`). Decided by the user
on 2026-12-09: `cc-actor.sh start` runs every code-blind session, all four
roles, both harnesses, inside `bwrap`, and a cap is the fallback.

- The sandbox is built from the stage and from fixed lists in
  `cc-actor.sh` (`SANDBOX_SYSTEM`, `SANDBOX_ETC`, `HOME_FILES`,
  `OPENCODE_TABLES`, `LEAN_PROGRAMS`), never from the project. Read-write:
  the stage. Read-only: `/usr`, eleven names of `/etc` (with `localtime`,
  without which the Lean server of `lean-lsp-mcp` exits), the harness, for a
  Lean role elan's home and the environment of `lean-lsp-mcp`. In memory:
  `/tmp` and `HOME`. The network is shared (the harness needs its
  provider), so Lean code can still open a connection: that residual is
  stated in `barrier.md` (*What the sandbox does not close*). Never add a
  bind of the project, of the home as a whole, of a socket or of `/run`,
  and never an environment variable that turns the sandbox off: a host
  without `bwrap` is the only "off", and it is recorded.
- The `HOME` of the sandbox receives the login of the harness and nothing
  else: `.claude/.credentials.json`, and not even that when
  `CLAUDE_CODE_OAUTH_TOKEN` is set (below); for OpenCode 2 a database made on the
  fly with the schema of the user's, the rows of five tables, and from `kv`
  the model-catalog rows (`OPENCODE_CATALOG`, the `models-dev:` keys a
  session resolves the bundled `opencode/*` provider models from), because
  the user's `opencode.db` also holds every session of the account. Never
  bind or copy that database, `~/.claude.json`, `~/.claude/projects` or a
  settings file. A new harness version that needs one more file: find it
  with `claude auth status` / `opencode auth list` in the sandbox, not
  with a session, then add it to the list, `barrier.md` and
  `test_T22_sandbox_command_line`.
- **A code-blind role cannot make a call the log cannot attest.** The staged
  `opencode.json` states the confinement in the OpenCode V2 `permissions`
  **ordered rule array** (last match wins; the shipped base policy is
  allow-all and the V1 `permission` object is only a compatibility fallback
  that does not confine a V2 server; `https://opencode.ai/docs/permissions`):
  deny first, then allow `read`, `glob`, `grep` and `edit` on a text role's
  single product file (`answer.md`/`architecture.md`/`review.md`), so a stray
  helper write is `denied` rather than an `R-STAGE` loss. A model role keeps
  `edit` `*` and its language's shell shapes; a Lean model role alone keeps
  `execute` (for `lean-lsp`). **The array bounds the agent tools only, not the
  session-management ones** (`opencode_worktree_remove`, `automation_*`,
  `opencode_list_mcp_events` stay and run; neither a `permissions` rule nor a
  `policies` `tool.use` deny removes them, verified on 2.5.1), so the log — not
  the config — is what catches those, and the sandbox bounds what they touch.
  A code-blind role that reads a large input needs a large-context model: the
  coordinator sets `CC_OPENCODE_MODEL` to one (the launcher names no model
  itself).
  `cc-lint.sh`'s grammar and tool lists (`OPENCODE_TOOLS`, `OPENCODE_LEAN`)
  are unchanged, since the deny makes an agent tool unreachable rather than
  relaxing a rule. 2026-12-17: the launcher had written the deprecated V1
  object, so `automation_create`, `automation_delete` and
  `opencode_list_mcp_events` ran and a screener came back `NOT-HELD`; the V2
  deny-first array closes the agent-tool class (`barrier.md`, *The launch*;
  `cleanroom-sl/getting-better/20261217-1254-…`; T17 `execute-old`/`execute-new`,
  T22 `test_T22_sandbox_command_line`).
- Without the sandbox (`sandbox: no (<reason>)` in the launch record) the
  session runs as before. `--barrier-log` takes `--sandbox yes|no` from
  `collect` (absent means `no`): a Lean role without it is `UNVERIFIED`
  with `cap: R-SANDBOX`, never `HELD`. The head of `AUDIT.md` has a
  `sandbox:` line recomputed from the two launch records; `no` keeps
  `barrier:` from `HELD` and activates the cap `R-SANDBOX` next to
  `R-CLEANROOM`. The screener and the intent author are not capped by
  `R-SANDBOX`: they have no shell, and the log reads every file call they
  can make. They are capped by `R-USERFILES` when their record lists a
  file of the user (below).
- The launcher tests put a stand-in `bwrap` first on `PATH` and a scratch
  `HOME` in the environment (`TestCcActor.run_script`); only
  `test_T22_sandbox_real` and `test_T22_build_time_code_in_the_sandbox`
  use the real one (the second needs `lake` on `PATH` or `CC_TEST_LAKE`),
  and both skip where a user namespace cannot be created. A test of the
  launcher must never run with the home of whoever runs the tests. The
  stand-in cannot show a mount-order mistake: a `--file` placed before the
  `--tmpfs` that covers it was found by the real test only.
- Verified by the workshop captures of 2026-12-09: the sandbox in a
  workshop (bubblewrap 0.9.0, `sandbox: yes`, elan's home, the harness and
  the environment of `lean-lsp-mcp` bound read-only), and `lean-lsp-mcp`
  inside it (the server connects and answers; the four captured calls
  name a file outside a Lean project and get the server's error, so no
  call that succeeded is captured). Not verified: an LXD
  container (C2.8 of `tests/c/install-test.sh` reports it; level 2 was not
  run), a session that outlives its OAuth token.
- **The token of a workshop.** A workshop logs `claude` in by
  `CLAUDE_CODE_OAUTH_TOKEN` and has no `~/.claude/.credentials.json`; the
  launcher's empty environment dropped it and the first captured session
  ended with `api_error: no_credential`. `session_env` passes it to a
  `claude` session, sandboxed or not. Its value goes nowhere else: not on
  a command line (`/proc/<pid>/cmdline` is world-readable), not into the
  launch record (`credential: env-token` names the kind), a log, a message
  or a file of the stage. With the token the login file is not copied, so
  the sandbox never requires it. `CcScripts.run_script` gives every
  script under test the minimal environment of `tests/hermetic.py`, so
  the variable never reaches it (level1-tests.md§1): a stub
  harness records its environment, and a failing assertion would print
  the login of whoever runs the tests. A test that needs a token sets a
  fake one (`TestCcActor.TOKEN`).

OpenCode's `tools["lean-lsp"]` spelling stays outside the grammar: the
user kept D2 as specified (2026-12-09), recorded in `barrier.md`. Changing
it is a new decision of the user, not a code change.

A session that ran without the sandbox keeps `HOME`, so its harness loads
the user's own instruction and settings files without any call. The user
decided on 2026-12-09: `start` warns and never refuses, and the record
caps the verdict.

- `USER_FILES` of `cc-actor.sh` lists, per harness, what is looked for
  under `HOME` (`barrier.md` has the table; a new name goes into both and
  into `USER_FILES_CASES` of the tests). `~/.claude.json` counts only when
  it holds MCP servers or an entry for the stage: it exists for every
  account and changes at every start, so listing it always would cap every
  unsandboxed session and say nothing.
- The launch record holds `user-instructions:` (`none`, `not-exposed`, or
  the sha256 of the lines that follow) and one `user-file: <sha256>
  <path>` line per file; in the sandbox `user-file-not-exposed:` lines, for
  information.
- The head of `AUDIT.md` has a `records:` line, recomputed from the launch
  records of every actor behind the model, the screener and the intent
  author included: `clean`, or the caps `R-USERFILES` (a
  `user-instructions:` value other than `none` and `not-exposed`) and
  `R-STAGE` (a `stage-changed:` line, which `collect` writes when the
  stage is not, file for file, what the `staged-file:` lines of the
  record say `start` staged). Anything but `clean` keeps `cleanroom` from `ATTESTED`; the
  caps have the components of `R-CLEANROOM` and need a line each in
  `SOFT-RESIDUAL.md`. A record without the line caps nothing: only what
  `start` or `collect` wrote does.
- Which of these files a given launch really loads was never observed
  (`--restricted` says it ignores the user's settings): the list errs on
  the side of the cap.
- **The stage comparison knows three places a session writes, and no
  other** (`STAGE_OWN`, `STAGE_LAUNCHER`, `LAKE_DIRS` of `cc-actor.sh`):
  the path of the role's product, `.tmp/` with `.exit`, and the `.lake/`
  and unstaged `lake-manifest.json` of `model/` and `previous/`. Any
  other new file, and any staged file that differs or is gone, is a
  difference, also when the session wrote it with a recorded call: a
  rule "written by a recorded call" was considered and dropped, because
  a transcript names a path and not a content (a file dropped under a
  name the session then writes is the same line), and because the stub
  harnesses and the replayed captures leave a product with no call. So
  a file added under the product path is not seen; the product's own
  gates judge it. A test harness that writes into its stage must clean
  up (`test_T22_sandbox_real` removes its `cc-w`). Not captured: what
  OpenCode writes into a stage that holds `.opencode/`; a file there
  would make every OpenCode Lean session `UNVERIFIED`, which is the
  fail-closed side. Add a path to the three lists only from a capture.
- **A session's leftovers are reaped.** A session is its own group
  (`setsid`), but `opencode run` also starts an `opencode-pty` daemon that
  double-forks, so the leader's group kill misses it: `collect` (and the
  dead-timeout in `status`) also kills every process of the recorded session
  whose cwd is in the stage, and the daemon, found by the `--runtime-dir`
  under the stage's `.tmp/`. `start` runs `opencode service set disabled true`
  so no global server lingers, and reaps `opencode`/`opencode-pty` whose stage
  is already gone; `bin/cc-actor.sh reap` reports and kills those by hand.
  None of this changes what the barrier log reads, and the stage comparison
  (`STAGE_OWN`, `STAGE_LAUNCHER`, `LAKE_DIRS`) is not weakened
  (`design/2026-12-17-fix.md` §4).

## The outline screener checks behaviour, not purpose

An outline field is behaviour when it survives as a fact about a run of the
function, and purpose when it gives a reason the function exists, an intent
or a quality/security judgment; the screener rejects the latter, except the
`assumptions` "must"/"should". The rule and its worked examples live in
`outline-format.md` (*Shape*, *The screener*) and `prompts/screener.md`
(*What you check*), where the screener and Author A read them before the
first rejection; a rejection names the field and quotes the offending
words, and after one Author A re-audits every entry, not only the flagged
ones (`design/2026-12-16-fix.md` §3).

## One reading of DECISIONS.md

Four audits each found a new Markdown form that the push guard read as
`push` and a reader as `no-push` (a hidden row, a marked id, a decoy
table, then a table without leading pipes, escaped pipes, `<details>`).
The guard no longer tries to read Markdown as a renderer does. It reads
one form (`decisions_form`: one table, each line from `|` to `|`,
consecutive, header and delimiter row first, no `|` elsewhere, no escaped
pipe, no HTML tag outside a comment) and refuses the rest. Rule C-C17 of
`cc-lint.sh` holds the same function, byte for byte
(`test_T17_decisions_one_canonical_form` compares the two copies): change
both together, never one. A new evasion is answered by narrowing the
form, with a row in `test_T21_one_canonical_table`, not by recognising
the evasion. The lenient reader `decisions()` still feeds the caps; it
only ever reads a `DECIDED` row that the strict form also has, or C-C17
fails.

## What the workshop captures settled

Six `model-author` sessions were captured on 2026-12-09 in a workshop, in
the sandbox, with `claude` 2.1.340, Lean 4.35.0 and the real
`lean-lsp-mcp`; neutralised, they are `tests/fixtures/cc-actor-workshop/`
(§6; its README tabulates each). They answered the three points this
section used to list as open, and raised two:

- **`tool_progress` is written during a long build**: every 30 seconds
  while a `Bash` call runs, with `system`/`task_started` and
  `system`/`task_notification` around it. Before, any of them left every
  Lean session with a build over 30 s `UNVERIFIED`. They are now known, in
  the exact form of the captures (*The barrier log fails closed*). Not
  captured, so still unread: `tool_progress` for another tool (a long
  `lean-lsp` call), `stream_event`, `tool_use_summary`,
  `control_response`, what a context compaction writes.
- **`--permission-mode dontAsk` refuses a command instead of running
  it**, when the five file tools are named in `--allowedTools` next to
  the shell prefixes and `mcp__lean-lsp__*`: a compound command that
  writes ran under `acceptEdits` and was `denied` under `dontAsk`, while
  `lean FILE.lean` and the file tools ran. The user chose it for the two
  Lean roles (option A, 2026-12-09). It does not refuse everything: `ls
  -la` still ran, by the harness's own list of read-only commands, hence
  the read-only set of the log. The screener and the intent author keep
  `acceptEdits`: they have no shell, and their captured launch refuses a
  file tool outside the stage, which `dontAsk` with `Read` in
  `--allowedTools` was not seen to do. Deny rules through `--settings`
  were not tried.
- **`memory_paths` is absent** from the `init` event of all six Lean
  launches (`CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`), as are skills, slash
  commands and servers of the account. `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1`
  was not tried and is not set.
- **A model takes a refusal for a closed shell.** After one `denied`
  command a session skipped the allowed `lean` call. The two Lean prompts
  and `model-authoring.md` now say that a refusal concerns one command.
- **`lean-lsp` serves the Lean project only.** For a file of `.tmp/` its
  tools answer "not found in any Lean project", and `lean_run_code`
  "No valid Lean project path found". The prompts say so and send the
  scratch file to `lake -d model env lean`.

**A session that the account refused is DEAD with its reason.** The first
two captures ended at once (`api_error: no_credential`, `usage_limit_reached`):
complete transcripts without a call, which the log alone would call
`HELD`. `--barrier-log` prints an `api-error:` line from the final event;
`collect` writes `dead: api_error <word>` (or `no-exit-status`, `exit <n>
no-product`, `barrier-log-failed`) into the log and the launch record. An
API-error DEAD is not a barrier incident and is still counted (`dead:<n>`;
two in a row hold with `no-fresh-context`): not counting it would let a
campaign start a session at every cycle against an account that refuses
them, and only a person can supply a login or a quota. Keep it counted.

Still open, and only a capture can settle each: a file tool aimed outside
the stage under `dontAsk` (the log says `outside` whatever the harness
does); a `lean-lsp` call that succeeds on a file of `model/`; a session of
hours; a `model-auditor` session; any OpenCode Lean session. No harness session is run by the tests or by a fixing pass. Do
not add an event type, a key or a command to the lists from a binary or
from memory alone: capture it, neutralise it, add it to T17.

## The records of step 3 are checked, not trusted

Found in the Pouch campaign (2026-12-12): for eighty cycles the coordinator
kept 207 function verdicts in `verdicts.tsv`, the catalogue held six `OPEN`
rows for a model of 190 graded properties, and `toe.json` said
`overlay_dir: null`, `tool_identity: null`, `oracles.wp: []` and
`cleanroom: NOT-ATTESTED` (the records computed `ATTESTED`). The only
failure the linter showed was C-V5, which every campaign in progress shows,
so nothing stood out.

- `profile_problems` of `cc-lint.sh` compares `toe.json` with the tree and
  with the computed state. It is one function behind three outputs: rule
  C-C0 (precondition of the evaluation mode), rule C-V8 (overlay mode) and
  the `profile:` lines of `--state`. A new computed or wired key goes
  there, into `toe-profile.md` (*What the linter checks*) and into a C-C0
  canary. `corpus_missing` is compared only when the project has
  `cc-specs/MANIFEST.tsv`: the skeleton has none.
- C-V6 takes "what must be catalogued" from the grades of the model's
  `README.md`: every `[thm]` and `[assumed]` name the model declares, not
  every `theorem` (a model without Mathlib writes its helper lemmas as
  `theorem`), and not the `[def]` names (a README lists the contracts by
  bare function name). The README is free text written by a code-blind
  author, in two forms so far (tag first in list items, Pouch; tag after
  the name in a table cell, the skeleton); `readme_grades` reads both and
  C-V6 fails when it reads no name. On Pouch it reads the 183 `[thm]` and
  7 `[assumed]` names the auditor counted: re-check that figure on the
  next campaign's README before trusting a new form. Do not change the
  README form in `model-authoring.md` or the prompts lightly: the stored
  prompts are compared with the templates (`prompts: TEMPLATE`).
- C-V6 and C-V7 are not run on an empty catalogue, so that C-V5 stays the
  only failure there (its canary), and `--state` counts that C-V5 line as
  an inconsistency; only `C-V5 catalogue T<n>: OPEN` is unfinished work.
- Not checked, left to the instructions: that a `VERIFIED` function which
  implements a catalogued obligation is reflected in its row. The link
  from a function to a property is the `SA#` cell, which the coordinator
  writes; C-V7 fails an id that is no row, warns on an `OPEN` row whose
  verdict rows are all `VERIFIED`, and counts the `VERIFIED` rows without
  an id.

## A banked run goes through bin/cc-insert.sh run

`design/preprocessed-overlay.md`. The record of a Frama-C call in a recipe
log (`cc-unit:`, `i-overlay:`, `cc-load:`, `frama-c-run:`) is written by
`bin/cc-insert.sh run` and by nothing else; its normative home is
`model-acsl-monitoring/references/overlay-ledgers.md` (*The run record*),
and the later specs read it there.

- The rules of a banked run (the option values, the character scan and
  word table of `-cpp-extra-args`, the resolution of force-included files,
  the pins) are one text, the block `run_rules`, in `cc-insert.sh` and in
  `cc-lint.sh` (C-V18). Edit it in one and copy it to the other: a test
  compares the two. The data is `bin/cc-run-options.txt`; a shipped
  library under `frama-c-patches/` that changes gets its sha256 there in
  the same change (a test compares them).
- A comma in `-cpp-extra-args` is a word break: Frama-C splits the value
  at commas (seen on 32.1; SDK check `ppov-comma`). Reading it otherwise
  would let `-DX=1,-include,/tmp/x.h` past the word table.
- The level-1 tests run the tool with a stand-in `frama-c`
  (`tests/fixtures/cc-insert/frama-c`), which records its argv, working
  directory and environment and writes the `.pp` a parse run leaves; its
  marker files (`STANDIN_*`) make it fail in the ways the tests need. What
  only a real Frama-C shows (the env -i set suffices, the working
  directory, the comma split, the `cached` key of a WP report) is in the
  SDK checks `ppov-*`.
- The gate fails on a WP report with a nonzero `cached` count (the key of
  a goal replayed from a cache, seen on 32.1), and on a missing report
  for a log whose record runs WP.

## Step 3 recognises no stub: a row waits for the functions its text names

Found in the AppArmor campaign (its status `20236-12-20-1-better.md` §4, the proof T27): a hook was
`VERIFIED 7/7` over the contract its header put on the prototype of a
callee, a stub false of the callee's code, and the fidelity audit alone
rejected it. Frama-C 32.1 proves a caller over a ghost lemma function, an
`admit`, a callee with no contract, a false contract beside a body, a
per-unit macro, an unproved `lemma`: no reader of a stub is sound. So
(design/better-formal-model-for-cc-6.md §4):

- C-V11 of `cc-lint.sh --overlay --model` reads **names**: a `PROVEN` or
  `CONFORMS` row waits for every outline key its text names (the
  definitions of its functions, read in every file read, macros added
  transitively; `unit+headers` when a function has not exactly one
  definition) until that key's contract row is `CONFORMS`, or `TOOL-LIMIT`
  and named by its `T<n>` in the waiting row's `tcb` cell (C-V3 accepts
  such an id). C-V10 reads the first word of each clause against a
  **positive** list of what WP proves; anything else cites a `tcb` row.
- Both are WARN in every depth format and FAIL with `--callees`, like C-V9
  with `--frame`: a running campaign that copies the new `bin/` gets WARN
  lines and no new FAIL. Turning them FAIL in depth format 2 waits for the
  pilot (stage 6 of that design). A legacy model prints one WARN C-V11
  (the skeleton `toy-analysis` does).
- They read the pristine tree of `source_dir` (definitions of the rows'
  functions, every `#define`) in one pass over its `.c` and `.h` files:
  on a kernel tree that pass is the cost of the rule.
- The fixture `tests/fixtures/callees-t27/` is the case of T27 written by
  hand; the replay of the campaign's own files waits for them [Q10].

## The intent is approved by a person, and reviewed by a model

Decided by the user on 2026-12-12; before, an architecture of origin
`documentation` passed the gate without a person, under cap `H2`.

- C-B5 fails for every origin until a `human:<name>` row approves the
  digest `PREFIX-architecture.md` has now (a row for an older text is
  stale); the hold is `intent-unreviewed`, and Author B is not started. A
  candidate of a model change is held to the same rule but is a wait of
  that gap (`**Waiting:** intent-unreviewed`), not a hold: the candidates
  are kept, never deleted, since a person has to read one. Never let an
  agent of the campaign write the row, and never make a review count as
  one.
- The simulated AO (decided by the user on 2026-12-30, for the bench and
  awp-atlas): `bin/cc-approve.sh PREFIX intent-unreviewed
  --as-agent-simulated`, run from outside the campaign, writes
  `human:agent-simulated` and `H2` `DECIDED` by `agent-simulated`. It
  passes C-B5 and never lifts cap `H2` (`person_approved` in
  `decision_state`); a person's run replaces it; it never replaces a
  person's row. Keep it out of `cc-actor.sh` and every stage, keep it to
  the intent (no outline, no `H9.<n>`, no `H6`: an agent-simulated
  `H9.<n>` is the bench's own write, below), and never add
  `agent-simulated` to `NOT_A_PERSON` (that would fail C-C17 on the H2 it
  sets) nor drop it from the cap.
- The gate also offers the row of origin `human` for an architecture
  that has no row at all (C-B3): that is the person who edited the text
  after reading a review.
- `intent-reviewer` is a fifth code-blind role and the only advisory one.
  It is in `ROLES` of `cc-actor.sh` and `cc-lint.sh` (so it has a stage, a
  sandbox, a launch record and a barrier log) and in nothing else: no row
  of the barrier file names it (the `actor` enumeration of C-B0 leaves it
  out on purpose), so `collect` appends nothing for it, a `DEAD` or
  `NOT-HELD` review is no incident (the counts are per product, and
  `review` is not one the gate reads), and it is not behind the model
  (`behind_the_model` reads rows). Keep it out of every list that feeds
  `barrier:`, `records:` or C-B7.
- Its model is `CC_REVIEW_MODEL` (default `claude-fable-5-2`), passed as
  `--model` under `claude`; under `opencode` only a `provider/model`
  value is passed as `-m`. The other four roles still take no model
  under `claude`.
- Its prompt is read from the skill pin like the others, so a project
  generated before the role existed cannot start one (`no-review-prompt`,
  exit 1): that must stay a message and never a hold.
- The skeleton's architecture has the row of a fixture person
  (`human:Ann`) with `H2` left `PENDING`, so its evaluation mode prints
  one C-C17 warning and cap `H2` stays (the C-C13 canary needs that cap).

## Code-blind sessions under Copilot CLI

`"harness": "copilot"` (design/copilot-code-blind.md) runs the five actors
under `copilot -p --output-format json`, captured with Copilot CLI 1.0.109
on the host and 1.0.125 in a workshop (`tests/fixtures/cc-actor/copilot/`,
README there).

- The sandbox `HOME` gets a synthetic `.copilot/` (`mcp-config.json` with the
  `lean-lsp` server for a Lean model role when `lean-lsp-mcp` is on `PATH`,
  else no server; `settings.json` with memory, update and telemetry off) and, without
  `COPILOT_GITHUB_TOKEN`, a `config.json` reduced to `authTokens`,
  `loggedInUsers`, `lastLoggedInUser`. Never copy the rest of `~/.copilot`
  (`session-state/` holds the coordinator's sessions). A keyring login
  cannot be copied: the session runs without the sandbox.
- The loader `copilot` is bound as one file and unpacks itself into the
  sandbox `HOME`; no dist directory is bound. Recheck that after a CLI
  update.
- `$STAGE/.github` is bound read-only over the stage: Copilot loads
  instructions and skills from it, so no session may change it.
- `reduce_copilot` admits only the events, tools, keys and refusal texts of
  the captures; a new CLI version that adds one is `UNVERIFIED` until a new
  capture is committed and replayed in T17. Claude-family models only: a
  GPT model gets `bash`, `view`, `rg`, `glob` and no `create`/`edit`
  (captured, `UNVERIFIED`).
- An MCP tool of Copilot is `<server>-<tool>` and stays disabled unless
  `--available-tools` names it: the launch lists the 22 tools of
  `lean-lsp-mcp` 0.32.0 one by one. A new `lean-lsp-mcp` with another tool
  set needs the list and a capture updated. The list is in both
  `cc-actor.sh` and `cc-lint.sh` (`COPILOT_LEAN_LSP`, a parity test). No
  successful `lean-lsp` result was captured: the log admits only the failed
  shape, and a success is `UNVERIFIED` until a capture adds it.
- The `create` of CLI 1.0.125 makes no missing directory, so a model role
  may run `mkdir [-p] DIR...` under `model/` or `.tmp/`, copilot only.
- In the Level 2 LXD container (no nesting) `bwrap` cannot mount `/proc`:
  C2.8/C2.9 pass with `sandbox: no`. The sandbox was verified in a
  workshop container (`sandbox: yes`).
- To capture, drive the workshop with `lxc exec --project workshop.<user>
  <container> -- sudo -u workshop -i bash`, `TMPDIR` on a disk directory,
  and neutralize as the fixtures README says before committing.
- Every session spends premium requests. Never run one from a test.

## A Rocq model role

`--model-language rocq` (design/proove-with-rocq.md; barrier.md, *A Rocq
model role*). What a run in a workshop settled on 2026-12-15 (Rocq 9.2.0,
bubblewrap 0.9.0), and must not be undone without a new run:

- The switch of the `rocq` SDK is built at `/opt/rocq`, a link to the SDK,
  and `rocq -where` names `/opt/rocq/opam/rocq/lib/coq`: the sandbox binds
  the switch at its real path and recreates the links among the ancestors
  of the name `PATH` gives (`program_files(..., ancestors=True)`), for the
  Rocq programs only, so the Lean sandbox's arguments are unchanged.
  `rocq compile` needs no variable; none is passed (`ROCQ_NEVER_PASSED`).
- `rocq compile` loads `~/.coqrc` (seen) and probes `~/.config/coq/coqrc`,
  their `.9.2` forms and `~/.local/share/coq`: `ROCQ_USER_FILES`.
- `Load` reads a file outside the stage at compile time, and in the
  sandbox it is not found (`test_T22_rocq_compile_time_code_in_the_sandbox`,
  run in the workshop). `Add LoadPath` and `Add ML Path` are gone in 9.2.
- **A compile can start or load a program** (independent check, same day;
  never write "no command runs a process" again): `Extraction TestCompile`
  starts the switch's `ocamlfind ocamlc`; `Declare ML Module` loads an
  OCaml library of the switch, and one from a directory of `OCAMLPATH` ran
  a process; `psatz` would start `csdp` (not installed). `Redirect`,
  `Print Universes "<f>"` and extraction write files; `Separate
  Extraction`, `nia` (`.nia.cache`) and `psatz` (`.csdp.cache`) write in
  the directory of the compile, the stage root, which `collect` counts as a
  change. No connection was seen. Each is a row of the test above; a new
  command found is a new row, never a rule that relaxes `R-SANDBOX`.
- `rocqchk -o` prints its summary on stderr; `bin/cc-model-check.sh` reads
  it there and accepts only the form 9.2 prints. The gate runs Rocq with
  `PATH`, `LANG` and an empty `HOME` of its own: the caller's `~/.coqrc` ran
  inside it before.
- **An idealization is one declaration, and Rocq, not the reader, says
  what it is** (second and third independent checks, same day). Matching a
  span of `IDEALIZATIONS.md` by the last components of a name let `Axiom
  crcOracle : False` of an inner module `Evil` pass beside a field or
  section variable `crcOracle`; then the keyword the reader gave a section
  `Variable foo` (discharged at `End`) let a hidden `Time Axiom foo :
  False.` pass. Both were seen to pass a theorem proved from `False`. Now
  `--model-names` only names the declaration: it resolves each span to the
  one declaration it names (two: an error, until written in full) and
  prints `ideal <full name> <keyword> <span> <file>:<line>:<a>-<b>`. The
  gate prints `Print Assumptions` after `Set Printing Fully Qualified.` and
  `Set Printing Width` (at 78, 9.2 breaks the `About` lines of a long name),
  and admits an axiom only by that full name, when Rocq confirms it: `About
  <full name>` places the constant at that file, line and byte columns, and
  the `.glob` file of the gate's own build records an `ax` entry there (an
  admitted lemma is `prf`, an admitted definition or `Goal` `def`, a
  section variable or admitted `Let` `var`, a module type's parameter is
  placed in the module type). `Locate` of each span is a second reading of
  Rocq's (it finds the fields of an `Inductive` record). One full name is
  never two objects: a `theories/X.v` beside a directory `theories/X/` is a
  layout error, and a name listed twice in a summary fails (9.2 refuses to
  load both files in one compile, but `rocqchk` checks both, exits 0 and
  lists the name twice). Never go back to suffix matching, nor to the
  reader's keyword as the proof of an axiom.
- **The readers go sentence by sentence, strings blanked, and fail
  closed.** `rocq_code` replaces comments by a space and string contents
  by spaces; a sentence ends at a `.` followed by white space. A form the
  readers do not read (a functor, a binder without a name and a type, a
  sentence that starts with `Time`, `Include`, `Derive`, … of
  `ROCQ_UNREAD`, a declaration behind a bullet or a brace, a `Goal` whose
  proof does not end with `Qed` or `Abort`) makes the file declare nothing
  and fail (C-V6, `--model-names`), never a dropped name. To admit a form,
  read it exactly, with a row of `test_T17_rocq_reader_forms` and its twin
  compiled in `test_real_rocq`.
- Without `XDG_DATA_DIRS` (never passed) Rocq looks for libraries in the
  switch and `$HOME/.local/share/coq` only, not `/usr/share/coq` (`strace`
  in the sandbox).
- **The Rocq build runs under a guard.** `cc-actor.sh` binds
  `bin/rocq-guard.sh` as `rocq` early on the sandbox `PATH`, ahead of the
  SDK's rocq (a read-only `--ro-bind` of a guard dir under the stage's
  `.tmp/`, `--setenv PATH <guard>:$PATH` and `--setenv ROCQ_GUARD_REAL <real
  rocq>`), so a code-blind `rocq compile …` runs with a per-process
  `ulimit -v` (`ROCQ_GUARD_MEM_KB`, default 8 GiB) and `oom_score_adj=1000`
  (`bin/mem-watchdog` then sweeps it) and with the proof pool capped by
  `-async-proofs-j` (`ROCQ_GUARD_WORKERS`, default 2; the flag is Rocq 9.2's
  — `stmargs.ml` — not guessed). The wrapper execs the real rocq, so the
  barrier log still records the shape `rocq compile …`: the grammar, the two
  Rocq prompts and T17 do not change. `rocqchk` is not wrapped (the gate is
  not a session). Both values are settled from a real model build
  (`design/2026-12-17-fix.md` §3, §8).
- Build products: `X.vo`, `X.glob`, `.X.aux` beside `X.v`, never `.vos`;
  `build_product` in both scripts, **in a Rocq project only**: a Lean
  model's digest counts an `x.glob` beside an `x.v` as before
  (`test_T17_lean_digests_keep_build_product_names`). A product with no
  source is a file. In the stage comparison a Rocq role has no `.lake/` or
  `lake-manifest.json` exemption, and a product is its own only as a
  regular file under `model/theories/` or `previous/theories/`.
- The module reader (`rocq_decls`) follows Rocq: `Module Type`, `Module
  Import`, `Module Export` open the name that follows, `End N` anywhere on
  a line closes `N`; a module alias opens nothing. `From Root Require B`
  resolves like Rocq (exact name first, else one suffix match).

No Rocq session of a harness was captured: the lists of the log (events,
keys) are the Lean captures'. Capture before trusting (`tests/fixtures/
cc-actor-workshop-rocq/README.md` holds the procedure).

## The names of step 3, and the campaigns that keep the former ones

Renamed on 2026-12-15 (phase 1 of `design/proove-with-rocq.md`, so that a
Rocq model fits): `lean-acsl-sl` and `lean-acsl-monitoring` are
`model-acsl-sl` and `model-acsl-monitoring`, the plane `LEAN` is `MODEL`,
`oracles.lean` is `oracles.model`, the clause tag `// lean:` is `// model:`.
Unlike the rename of `WP` to `PROOF`, the former names stay readable:
`legacy_toe` of `cc-lint.sh` reads a campaign whose `toe.json` lists its
model oracles under `lean`, and not under `model`, with the former names
and only those (`test_T17_former_names_still_lint`). Never accept both sets
in one campaign: the canary with a row of plane `LEAN` must keep failing on
the skeleton. The barrier log of a Lean session keeps its text byte for
byte, so the role constant was renamed (`MODEL_ROLES`) but the words "a Lean
role" in the `not-attested:` note of `R-SANDBOX` were not.

## The depth of a model belongs to a format

Added with `design/more-proofs-4.md`. The forms of a contract (`establishes`,
`refines`, `writes`, `functional`, `codes`, `opaque`) are computed from the
prelude `cleanroom-sl/references/prelude/Cleanroom.lean` (`Cleanroom.v`)
*as read at the skill pin*, never from the working copy, and a rule
`C-D<n>` belongs to the depth format the pin holds
(`references/depth-format`, added last, in the commit that holds every file
it needs). A campaign whose pin has no marker is `legacy` for ever: a newer
template never changes its verdict. A new prelude appends its digest to
`PRELUDE_DIGESTS` (the last entry is the template's; the test checks it).
The template marker is `2` since `design/better-formal-model-for-cc-6.md`
§10 stage 8; the skill of format 1 (prelude, references and marker `1`)
is frozen in `tests/fixtures/depth-format-1/cleanroom-sl`, and every test
of format 1 lays that copy (`CLEANROOM_F1`, `skill_of(fmt)` of
`tests/test_depth.py`), never the template. Never edit that copy: it is
the pin of the campaigns that run in format 1.
Three shared blocks, each one text wherever it appears, compared by a
test: `depth_format` and `depth_layers` in `cc-lint.sh`, `cc-actor.sh` and
`cc-model-check.sh`; `audit_gate` (the audit gate and the digest of the
identified lines) in `cc-lint.sh` and `cc-actor.sh`.

The system session never sees the outline: its stage holds the
architecture and the system layer only, and the system auditor's the same.
Nothing else reaches it but lines computed from what it already has: the
FAIL and `DEBT C-D3`/`DEBT C-D4 … no-invariant` lines of `--depth
--systems` and the `FAIL C-D9` lines of the typed reader (both stop at the
system layer, Rocq included, and the typed reader takes the project files
`_RocqProject` and `lakefile.toml` as the system session laid them), the
system auditor's body, and, by the audit route, `layer <path> <id> <class>`
lines that the launcher parses from the whole-model auditor's body and
writes again from their fields, sorted, at most 20, with an `I<n>` only of
the `IDEALIZATIONS.md` the system session laid (no free text of a session
that read the outline crosses; a word filter is not a barrier). The depth
loop is refused once a contract session wrote `.next` after the last system
session that laid a layer: a reader's line is staged only when every file
it read was last written by a system session. The depth loop stages no DEBT line about a form or a count, so it
cannot be satisfied by a change of constructor; a contract session's
continue gets the lexer's FAIL lines, which may name its own contracts.

The absence of debt is not a result: a model with no `DEBT` line has
statements that three judges (the system auditor, the person who decides
`H8`, step 3) still read. Only FAIL lines and C-D0 hold a model.

## The typed reader is a program, and the kernel is asked again

Decided with `design/better-formal-model-for-cc-6.md` §3 (Part A), every
depth format. Four Lean models that proved `1 = 2` from an axiom wrote the
answer of the former reader (a macro, a `syntax`, an `initialize`), and five
Rocq models got a false `pair P1 ok` (an unsafe flag line not read, an axiom
behind an instance, standard output trusted).

- **The typed reader is a program that does not import the model, and it
  asks the kernel again.** Lean: `CcReader.lean`, whose text is
  `CC_READER_LEAN` of `cc-model-check.sh`, run by `lean --run` of the
  model's toolchain with `LEAN_PATH` unset in an empty directory (never
  `lake env`), the toolchain's library first in its search path (from
  `IO.appPath`, never `findSysroot`); it loads the model with
  `importModules` (no initializer, no extension state) and replays every
  constant of the model's libraries over the toolchain's modules before it
  answers. Rocq: `rocqchk -silent -o -norec <module>` for every module, then
  a probe file that `Require`s and never `Import`s the model, whose answers
  are terms it defines (absolute names, `@`, no notation) or `Redirect`
  files named by a token drawn for the run; `Print Assumptions` of the
  probe's own term, read in strict shapes; the Ltac2 program `CcReader.v`
  compiled before and without the model under `CcR`. Standard output is
  never read for an answer.
- **Rule A4 is the first check**: `lakefile.toml` holds `name`,
  `defaultTargets` and `[[lean_lib]]` tables with `name` only, no library
  named `Lean`, `Init`, `Std` or `Lake`, a one-line `lean-toolchain`;
  `_RocqProject` is `-Q theories <Root>` and source lines, the root none of
  `CcR`, `Stdlib`, `Corelib`, `Ltac2`, `Coq`, `Rocq` (a model under the name
  `CcR` would stand for the reader's own module: found while writing the
  reader, not in the specification).
- **The build gate of a Lean model** is `bin/cc-model-check.sh
  PREFIX-formal`: the shape, `lake build` in the sandbox, the replay.
  `leanchecker` agrees with it on the fixture and on `hm`; never run
  `leanchecker` without module names (it checks every module it finds and
  reached 8.4 GB).
- **Hostile models**: `TestReaderLeanHostile`, `TestReaderRocqHostile` and
  `TestDepth2ReaderCanaries` of `tests/test_depth.py` (§7 of the
  specification); the rule is under *Depth format 2: what the rules
  guarantee, and who decides*. A new mechanism that forges an answer
  becomes a case there, in both languages. The Lean reader's answers are
  one line each and read with their question: every name of the model is
  one word (`FAIL C-D9 a name that holds a line break or a space`), each
  question's lines end with `end <i>`, and `depth()` writes no fact that
  is not of the typed grammar (`typed_fact_ok`).
- **The scratch processes of the reader** (`run_scratch`) run in a process
  group of their own under a shell that kills the group when the reader
  dies (`PR_SET_PDEATHSIG`); bwrap adds `--die-with-parent`. An uncapped
  `lean` once took this host down, so each one runs under a memory cap and
  a timeout (`CC_SCRATCH_MEMORY`, default `6G`; `CC_SCRATCH_TIMEOUT`,
  default 3600 s). A cap: a systemd scope, when the caller's user manager
  answers and the scope's own `memory.max` is the cap; it is killed whole
  when the command ends. Else a best effort: the reader polls the resident
  memory and the scratch directories on a tmpfs and kills the group past
  the cap; a fast allocation overshoots between polls, the sandbox's
  `/tmp` is not counted, and without bwrap a `setsid` double fork escapes
  (Appendix J, J23). Never an address-space limit (`RLIMIT_AS`): Lean
  cannot start a thread under one.
- **The reader bounds what it reads, not only what it runs**: a capped
  process can still write gigabytes, which the uncapped Python driver
  would hold (a 3-line Rocq model took it to 2.9 GB). `run_scratch` keeps
  at most 64 MiB of a stream; a Rocq answer file is read bounded at
  64 MiB, and the answers the reader keeps at 64 MiB in all (a digest is
  reduced to its 12 hex as it is read and not kept: a real model of 400
  `RELIES.tsv` rows prints far more than 64 MiB of them). Past a bound,
  one `FAIL C-D9 …` and nothing of the stream is parsed. A new way to read
  the output of a scratch process is bounded the same way, and a bound on
  a sum counts only what the reader holds.
- **A walk or a print of a kernel term is bounded**: a term shares its
  subterms, and a `let` chain of 40 steps (18 KB of `.olean`) is 2^40
  nodes as a tree. Lean visits each shared subterm once (`Expr.forEach`,
  `getUsedConstants`; never a plain recursion over `Expr`), and its printer
  stops past 1 MB a line (`FAIL C-D9 a term too large to print`). Rocq's
  Ltac2 has no table keyed by a term: each walk stops after 200,000 nodes,
  and each print after 200,000 nodes or 1 MB; the printer joins its pieces
  once, so a large primitive string is quoted in linear time. A new walk
  or printer follows the same rule.
- What is not an answer stays apart: the texts of the pairs file come from a
  second run (Lean `#check`/`#print`, Rocq `Check`/`Print` after the
  `Require`) and are copied, never searched for a line; the `law` mark is a
  tactic script in a file of its own (`DepthLaw.lean`, `DepthLaw.v`). Which
  declarations are printed comes from the program too (Lean `closure2`,
  Rocq `CcReader.near` in format 2). One exception, frozen with format 1:
  a format-1 Rocq model still picks them by scanning its `Check`/`Print`
  texts (Appendix J, J20, of the specification).
- **Every cell that reaches a question or a generated file is checked
  first**: a `property` that is not `P<n>`, an assumption `id` that is not
  `I<n>`, a `RELIES.tsv` `key` that is not an outline key, is dropped and
  failed (`cells_ok`); an answer is keyed by its question, never by a word
  of the answer; a Rocq soft check is marked by its number. A new question
  or probe follows the same rule.

## Depth format 2: what the rules guarantee, and who decides

Added with `design/better-formal-model-for-cc-6.md` §5 (the user's
decisions of 2026-12-21). The texts are `model-authoring.md` (*Depth format
2*, and its Rocq twin), `barrier.md` and `cc7-sl/references/decisions.md`.

- **No agent of the campaign rules on a `differs` row and no agent act lifts its cap.** A
  `differs` row of `RELIES.tsv` is a proved fact about two definitions of
  the model (an outline entry and a property disagree), not a verdict on
  the code. Its decision row `H9.<n>` stays `PENDING` until a person
  decides (`intent-stands`, `code-stands`, `row-gone`), never `ASSUMED`,
  or until the bench writes it `DECIDED` by `agent-simulated` from outside
  the campaign (decided by the user on 2026-12-30; `decisions.md`,
  *Agent-simulated `H9.<n>` rows*, with the line `atlas-CP1-A:
  agent-simulated H9 rows are recognised`, which the atlas reads as mark A:
  keep it verbatim). The campaign acts on such a row as decided and prints
  the marker; no session of the campaign writes one; the cap is unchanged;
  the coordinator rules neither `CODE-DIFFERS` nor `MODEL-INPUT` from the
  row itself; on a property an SFR cites the row caps ADV_SPM.1 whatever
  its `H9.<n>` says, until the row has left the model and a person wrote
  `row-gone` (the bench's `agent-simulated` `row-gone` keeps the cap: the
  word is a label, not provenance). A contract session repairs such a row,
  never removes it.
- **What the rules do not say.** No rule says that a relation describes its
  function, that the rows of `RELIES.tsv` name every function a property
  rests on, that the `Q` of a row is the property's own function, that an
  input is plain, or that a guard binds a step: the witnesses refuse
  degenerate cases only, and the lines of the two auditors (`nature`,
  `input`, `assumption`, `data`; `carrier`, `carrier-missing`) are
  judgements. A guard that applies its predicate to a constant, a `moves`
  theorem over an action the predicate does not guard, and a `relates`
  over an input type the entry does not name pass every probe. Do not add
  a mechanical test where a judge exists: the auditors' lines are in the
  gates, one per object, and counted in the report.
- **A hostile model is written in both languages for every rule of the
  reader.** Lean and Rocq play equal roles: a rule of the typed reader or
  of the lexer (C-D9, C-D12, C-D14, C-D15, the closure) gets its canaries
  as a Lean model and as a Rocq model, and a mechanism that was only
  reasoned in one language is a listed risk with its acceptance criterion.
  Each Lean prompt or reference of `cleanroom-sl` has a `-rocq` twin with
  the same rule ids, line kinds and file names (`tests/test_templates.py`,
  `test_T14_rocq_twins_name_the_same_things`); change both in one commit.
- **The `A<n>` lines** of the intent (section 4, format 2) are approved with
  the architecture, so an assumption of source `A<m>` has no home line and
  no `H3.<n>` row; a changed `A<n>` line is a rebuild, like a `C<n>`,
  `X<n>`, `P<n>` or `state` line. The digest of the identified lines
  (`ag_ident_digest`) takes the format: in format 2 it holds the `- A<n> — `
  lines, in format 1 it is what it was. Every caller passes the format of
  the campaign (`cc-lint.sh` and `cc-actor.sh`), or a launch record and the
  gate disagree.
- **The gate of format 2 reads the typed file.** `ag_problems(body, model,
  fmt, repro)` asks one `input` line per constructor that takes arguments,
  and that list is the `action` lines of the model's typed file in
  `repro/`: without such a file the gate fails closed. A caller that passes
  no format gets the format-1 gate, so `cc-actor.sh` passes
  `depth_format(p.prefix)[0]` and `p.repro` too.
- **What the auditors judge is read, never computed.** C-D10 counts a row
  only through a `carrier … follows` line of a model auditor of this model
  (the union of the bodies whose `staged-model:` is the model's digest), and
  `audit:-` without one. The `differs:` part of `R-DEPTH` and the cap on
  ADV_SPM.1 are computed from the `relies … differs` lines of the typed file
  of the model of record and the `H9.<n>` rows; `DECIDED intent-stands`
  changes the word shown, never the cap.
- **A closure lists; a digest covers.** The closure of a statement or a
  system (the `closure` answers, `rests`, `--closures`) lists only the
  declarations the lexer reads, `bin/cc-lint.sh --model-decls`, in both
  languages: never a field, a constructor, a recursor, a matcher, an
  anonymous instance. The digest of a `RELIES.tsv` row describes every
  constant the walk passes through, listed or not (a `where` or `let rec`
  helper, an anonymous instance, a matcher, `f._unary`), by the reader's
  printer, which prints every node of a term. Never make the digest follow
  the lexer's list: a helper it does not list would then change no digest
  and a decided `H9.<n>` would stay current over a changed model (review 2
  of the implementation). `test_every_shape_of_a_helper_changes_the_digest`
  and `test_two_readers_list_the_same_closures_outside_the_gate` hold both.
- **The tests of format 2 read the reader's own typed files**
  (`DEPTH2_TYPED` of `tests/test_depth.py` is the body of the typed files
  committed under `skeleton/depth2/toy-depth2-cc7/repro/`, with one
  digest per `relies` row so that both languages name the same one). When
  the fixture or the reader changes, regenerate them with
  `cc-model-check --depth` on a laid fixture (delete the old file first: a
  run that differs from a committed file says `DEPTH-CHECK MISMATCH`) and
  run `TestDepth2Probed`, which checks that they regenerate byte for byte.

## The lexer of depth format 2

Added with `design/better-formal-model-for-cc-6.md` §10 stage 3 (the
lexer's part; the typed-file consumers are another part).

- **A format is a parameter, never a guess.** `dl_system_layer(model,
  fmt)` and `dl_systems_digest(model, fmt)` (shared block `depth_layers`)
  take the campaign's format: format 2 adds `ABSTRACTIONS.tsv` and
  `IDEALIZATIONS.md` to the system layer, and `RELIES.tsv` is a file of the
  contract layer in every format (a format-1 model has none, so every
  recorded `systems-sha256` of format 1 is unchanged; `test_layers_by_format`
  checks the committed typed files). The source files of the layer are the
  same in every format, so a reader of sources passes `1`. `cc-actor.sh`
  reads the format once per project (`P.fmt`). `forms(fmt)` and
  `member_forms(fmt)` give the forms: a format-1 model reads a `.relates`
  or `.performs` as `opaque`, as before; Rocq writes the two types of
  `relates` and `performs` explicitly and the lexer drops them.
- **C-D15 is read before the typed file**, so its lines are printed with
  the C-D0 lines of a model that has none. Lean: a command starts a line in
  column 0 (a comment before it is blanked); the words that start an
  allowed declaration or a block (`def`, …, `end`, `mutual`) are read only
  there, and the keywords of every other Lean command, the modifiers the
  list leaves out, `#…` and `builtin_…` are refused anywhere, strings and
  comments blanked (`lean_blank`): a Lean command does not depend on the
  column, so an indented one (`unif_hint` after a complete `def`) is
  refused by its word, never by its place. The keywords come from the
  command parsers of the toolchains of `CD15_LEAN_TOOLCHAINS` (4.35.0, the
  Lean SDK's, and 4.37.1), and for indented text the rule is a deny list
  complete only for those: a format-2 model whose `lean-toolchain` names
  another fails C-D15. To accept a new toolchain, read its command parsers
  (the leading tokens of the `command` category once `Init` is imported:
  `importModules … (loadExts := true)`, else only the builtin ones), add
  the new keywords to `CD15_LEAN_REFUSED` and the toolchain to
  `CD15_LEAN_TOOLCHAINS`, in one commit. When `sdks/lean` moves to a new
  toolchain (a renovate bump), that toolchain must join the tuple first:
  `test_cd15_lists_the_toolchain_of_the_sdk` fails until it does. A
  prefix (`register_…`) is not refused: a model names a helper
  `register_unregister` (dqlite). `namespace <Root>.<name>` opens the root
  and a root file of imports only passes. Rocq: a proof is entered by a
  `Theorem`/`Lemma` or a statement without `:=`, and left by `Qed` or
  `Defined` only (`Admitted` is an uppercase sentence inside a proof). A
  file C-D15 refuses is not named again by the C-D1 line of `ROCQ_UNREAD`.
  Measured: the fixture `depth2`, the Appendix files C to F,
  `examples/cc/apparmor/lean/` and `dqlite-analysis-formal/` pass.
- **A function of `cc-lint.sh` is checked directly** by
  `lint_namespace()` of `tests/test_depth.py` (the heredoc run without its
  main), when the rule needs a typed file or a measured report the test
  cannot make without a prover (the ratchet, C-V9, `readme_grades`).

## The once-per-key exception to MODEL-INPUT

A proof that fails is never by itself a reason for `MODEL-INPUT`. This is
a **recorded exception** to that rule, and it was widened once, by a
decision of the user:

- Taken with `design/more-proofs-4.md` §3.8 (the default of its §8,
  question 3): once per outline key in the life of a campaign, on a gap
  document that names only member rows and frame lines of one system and
  carries a `**Keys:**` line.
- **Widened by the user on 2026-12-21** (question Q9 of
  `design/better-formal-model-for-cc-6.md`, §5.5 item 6) to a *carrier
  gap*: the proof of a row of step 3 needs more of a callee than its model
  contract says, and the document names the callee keys only, on its
  `**Keys:**` line. Ruled `MODEL-INPUT`, Author A gets `redescribe.txt`
  and Author B `changes.txt` with those keys and nothing else (no `P<n>`,
  no caller, no word of the document).

One bound for both kinds: each key at most once, whichever kind named it;
a second gap on a key is not ruled `MODEL-INPUT` (a gap of members is ruled
as before the exception, a carrier gap waits for a person). The bound is
checked before the transaction runs (C-B11 on the candidate) and again in
the evaluation mode (C-C14); the systems and the properties cannot move in
such a transaction (C-D0, C-D6). Its use is printed: `model-input-keys:` of
`--state`, the `O#` row of the promotion, and in depth format 2 a part of
`R-DEPTH` (`keys ruled MODEL-INPUT once: <n>`). The code does not tell the
two kinds apart (both are a document with a `**Keys:**` line); the
coordinator does, from the document. Never widen it further without a new
decision of the user: not to a second ruling on a key, not to a document
without the line, not to a document that names a property or a caller.

## A new edition

A new revision of CC or CEM is a new manifest row set, a new denominator
and a new dependency map; re-run T15 and T16 and the canaries of the
`cc7-sl` skeleton.
