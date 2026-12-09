# Preface

Rules for the CC:2022 corpus `cc-specs/` of the `cc` driver, for the
external source material of that driver and for the captured transcripts
its tests replay. Read with `cc-specs/README.md` and §4 of the latest
`cc` driver specification under `spec/`; they restate the laws of
`.kb/fips-corpus.md` for this corpus and add three.

IMPORTANT: Read the `.kb/agents.md` file.


# Laws

## §1 - No document in git

Never commit a PDF or `cc-specs/text/`. Only `cc-specs/MANIFEST.tsv`,
`cc-specs/README.md`, `cc-specs/import-cc-specs.py` and
`cc-specs/.gitignore` are tracked. The skills cite elements by identifier
and paraphrase them; a committed file never quotes the standard at length.
Check `git status --short cc-specs` before committing.

## §2 - Tests must not depend on local imports

A test that needs the corpus builds a temporary one or skips when
`cc-specs/text/CEM2022.txt` is absent (T16). `make test` must pass on a
fresh clone.

## §3 - Extract without -layout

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

`tests/fixtures/cc-actor/` holds real harness sessions. Before a capture is
committed, rewrite every path, name, session id, account or rate-limit
value and cost to the neutral form its README tabulates, changing values
only (every event, key, tool name, input and status kept), and add one row
per new kind of value. Every capture has an expectation in T17
(`test_T17_captured_transcripts`): a new file without one fails the test.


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
- The code of an OpenCode `execute` call is read only when the whole string
  is in the grammar of `ExecCode`.
- Event types, content blocks, the input keys of each tool (`TOOL_KEYS`)
  and call statuses are lists of what the two harness versions write. An
  unknown one is not read.
- A path is inside only when it resolves into the stage. No toolchain
  directory is exempt (`/dev/shm`, `/usr/include`, `~/.elan` were). A path
  a harness may open otherwise than Python resolves it (white space at an
  end; anywhere a character of category `C*` or a separator other than the
  plain space, since JavaScript's `trim()` removes U+FEFF and Python's
  `strip()` does not; `~user`; a URI; a `$` other than `$HOME`) is not
  read.
- A call is "denied" only on proof that the harness refused it before it
  ran (`OPENCODE_REFUSAL`, no output, never `execute`; under `claude` the
  `permission_denials` of the final event). Never on a prefix of a text a
  session can choose.
- A transcript is complete only with its harness's terminal event, one
  session id, and no line that is not a JSON object or holds a key twice.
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
  the stage. Read-only: `/usr`, ten names of `/etc`, the harness, for a
  Lean role elan's home and the environment of `lean-lsp-mcp`. In memory:
  `/tmp` and `HOME`. The network is shared (the harness needs its
  provider), so Lean code can still open a connection: that residual is
  stated in `barrier.md` (*What the sandbox does not close*). Never add a
  bind of the project, of the home as a whole, of a socket or of `/run`,
  and never an environment variable that turns the sandbox off: a host
  without `bwrap` is the only "off", and it is recorded.
- The `HOME` of the sandbox receives the login of the harness and nothing
  else: `.claude/.credentials.json`; for OpenCode 2 a database made on the
  fly with the schema of the user's and the rows of five tables, because
  the user's `opencode.db` also holds every session of the account. Never
  bind or copy that database, `~/.claude.json`, `~/.claude/projects` or a
  settings file. A new harness version that needs one more file: find it
  with `claude auth status` / `opencode auth list` in the sandbox, not
  with a session, then add it to the list, `barrier.md` and
  `test_T22_sandbox_command_line`.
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
- Not verified: the sandbox in a workshop or an LXD container (C2.8 of
  `tests/c/install-test.sh` reports it; level 2 was not run), a session
  that outlives its OAuth token (the refreshed token stays in the
  sandbox), `lean-lsp-mcp` inside the sandbox.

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
  `R-STAGE` (a `stage-changed:` line, which `collect` writes when it
  hashes the staged inputs, prompt, references and skill again and one
  differs). Anything but `clean` keeps `cleanroom` from `ATTESTED`; the
  caps have the components of `R-CLEANROOM` and need a line each in
  `SOFT-RESIDUAL.md`. A record without the line caps nothing: only what
  `start` or `collect` wrote does.
- Which of these files a given launch really loads was never observed
  (`--restricted` says it ignores the user's settings): the list errs on
  the side of the cap.

## What only a captured session can settle

No harness session is run by the tests or by a fixing pass (two were, by
the user's leave, to check that each harness logs in inside the sandbox:
one prompt, no tool call, nothing kept). Three things
about Claude Code stay open until one Lean-role session with a build of a
minute, the real `lean-lsp-mcp` and the final launch options is captured
(then neutralised and added to T17, §6):

- whether `tool_progress` or another event type outside `CLAUDE_EVENTS` is
  written during a long build (then every Lean session is `UNVERIFIED`);
- which launch makes the harness refuse a command outside the allowed
  list instead of running it (`--permission-mode dontAsk`, deny rules
  through `--settings`), so that a stray `ls` is `denied`, not a breach;
- that `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` removes `memory_paths` from the
  `init` event of a Lean launch (the one screener session run in the
  sandbox on 2026-12-09 had none, and no skill, command or MCP server of
  the account), and what `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1` does.

The names of these variables and events were read from the 2.1.339 binary,
not observed. Do not add an event type to the lists from the binary alone.

## A new edition

A new revision of CC or CEM is a new manifest row set, a new denominator
and a new dependency map; re-run T15 and T16 and the canaries of the
`cc7-sl` skeleton.
