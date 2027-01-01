# The cleanroom barrier

This file is the home of the barrier policy: **the cleanroom barrier holds;
when it cannot be met, or a breach is detected, the run holds.**

## The rule

Author B, the author of the model, has two inputs. **No input of Author B
may originate from an actor that has seen the C, unless a disjoint approval
of that exact file is recorded.**

- The outline originates from the code by definition. It crosses the barrier
  only after a *screener* that has not seen the C has accepted it as
  descriptive English, or after a human has.
- The architectural intent must not originate from the code at all. It is
  written from *admissible sources* only, by an actor that never opens a
  source file, or by a human. An intent drafted by any actor that read the C
  needs a human's approval of that file.
- **The architectural intent is reviewed by a person before any model is
  built from it**, whoever wrote it: the architecture of record, and a
  candidate that is to replace it, is an input of Author B only when a
  `human:<name>` row approves the digest the file has now. A row for an
  older text is a stale approval and does not count. Until the row is there
  the gate fails (rule C-B5), Author B is not started, and `/cc` ends at
  `BARRIER-HOLD` with the reason `intent-unreviewed`.

Approvals are rows of `PREFIX-barrier.tsv`, each bound to the sha256 of the
file it approves. Nothing is written into the approved file, so an approval
does not change its digest and does not invalidate a model built from it.
The gate is `bin/cc-lint.sh --barrier PREFIX`; step 2 does not start unless
it exits 0. **No agent writes a `human:` row or sets a decision to
`DECIDED`**, except the simulated AO below, for the intent only.

**The simulated AO.** A person may instruct an agent to approve the intent
in their place (a bench, a test of an automated sign-off). That agent is not
one of the campaign's: it runs `bin/cc-approve.sh PREFIX intent-unreviewed
--as-agent-simulated` from outside the campaign's sessions, and the script
asks nothing, runs the digest and staleness checks of the person's path,
writes the gate's `ROW` line as `human:agent-simulated` and sets `H2` to
`DECIDED` with `By` `agent-simulated`. The row passes C-B5 (the gate prints
`INFO C-B5 architecture: approved by a simulated AO …`), so the hold
`intent-unreviewed` lifts and Author B may start; the coordinator takes it
as an approval by a simulated AO and says so wherever it reports it. It
claims nothing more: cap `H2` (`R-INTENT`) stays active while the only
approval of the current text is `human:agent-simulated` or `H2` is
`DECIDED` by `agent-simulated` (C-C17 warns), so no component that cap
governs reaches PASS on it. A person's `bin/cc-approve.sh PREFIX
intent-unreviewed` replaces it: it appends the person's row for the same
digest and re-stamps `H2`, and the cap lifts. The simulated AO never
replaces a person's approval, approves no outline (`outline-rejected` has
no cap that could carry the mark) and `bin/cc-approve.sh` decides no
`H9.<n>` row: an `H9.<n>` row `DECIDED` with `By` `agent-simulated` is
written by the bench's own word from outside the campaign
(`cc7-sl/references/decisions.md`, *Agent-simulated `H9.<n>` rows*), and the
campaign acts on it as decided (*A `differs` row in step 3*). The name is
a label, not provenance: any agent with a shell can write the same bytes
(`design/intent-approval-gate.md` §2), which is why the cap stays.

The intent is the one input for which there is no default: a text an agent
wrote from the documentation may be faithful to it and still not be what
the system is meant to guarantee, and every later step proves properties of
that text. So the person's reading is a gate, not a residual. The row is
the reading; decision `H2` of `DECISIONS.md` is where the person records
that the intent is accepted, and cap `H2` applies while that row is not
`DECIDED` or is stale (`cc7-sl/references/decisions.md`): the gate asks
for the `human:` row, the cap for the decision. The person is helped,
never replaced, by an *intent review* that a code-blind session on a
Fable-class model writes for each text that waits (*Actors*, *The intent
review*): it is encouraged, it is not required, and it approves nothing.

## Admissible sources of intent

A file may be given to the intent author only if no actor of the campaign
can have written it. The list is not chosen by the coordinator: it is the
output of `bin/cc-lint.sh --sources PREFIX`, and rule C-B6 re-checks it.

1. A file of the pristine tree `DIR/` that belongs to the pinned baseline
   with unchanged content, and is on the documentation allow-list:
   - its extension is `.md`, `.rst`, `.adoc`, `.tex`, `.pdf`, `.txt`, `.html`
     or `.htm`, or its base name starts with `README`, or it is a man page
     (extension `.1` to `.9` and either a parent directory named `man` or
     `man<digit>`, or a first line starting with `.TH`);
   - it is not a build file: base names `CMakeLists.txt`, `meson*.txt`,
     `requirements*.txt` and `constraints*.txt` are excluded;
   - it is not an instruction file of an agent: base names `AGENTS.md`,
     `CLAUDE.md`, `CLAUDE.local.md` and `GEMINI.md`, in any case, and every
     file under a `.claude/` or `.opencode/` directory, are excluded here
     and under rule 2, even with a `human:` row (a harness loads such a file
     when the session reads in its directory). A human who wants its content
     copies it under another name into `PREFIX-intent/` and approves the
     copy;
   - it is not generated: an `.html` or `.htm` file is excluded when its
     first 4 kB contain `<meta name="generator"` or `Generated by`, or when
     it contains `class="fragment"` or `class="line"` (source listings);
   - it is at most 2 MB.
   The whole of `DIR/` is searched, also when the campaign has a scope.
   Headers are source files: they carry the names the architecture must
   leave out and the shapes the model must not copy. `DIR/` is a directory
   of the project: when `source_dir` is absolute or starts with `..`, no
   file of it is listed, and the launcher refuses to stage a source whose
   path leaves the project.
2. Any other file of the baseline, or a file under `PREFIX-intent/`, that is
   approved by a `human:` row for its current digest.

Nothing else is admissible: no file under `PREFIX-cc7/`, `PREFIX-acsl/` or
`PREFIX-formal/`, not `PREFIX-found-issues.md`, not the outline, and no file
an agent placed in `PREFIX-intent/`.

**A reference specification** (`design/more-proofs-4.md` §3.2) is a file of
the second kind: the published document a person places under
`PREFIX-intent/` and approves by a `human:` row, for an `X<n>` line of the
architecture (`architecture-outline.md`, *The identified lines*). No new
admission rule applies to it. **A document supplied for an `X<n>` line
exists independently of the campaign: it is never a transcription of
something an agent of the campaign printed.** The templates ship no
reference, and no agent fetches one.

## Launching a code-blind actor

The screener, the intent author, Author B, the model auditor and the intent
reviewer are *code-blind*. The actors share one machine. The barrier is built into what
each of these sessions is given, recorded and gated, and it is made
physical by a sandbox (*The sandbox*, below): the session runs in a file
system that holds its stage and no file of the project. **A code-blind actor is never a sub-agent of the running
session**, which works in the project, loads its instruction files and is
handed its git status and recent commit subjects. It is a headless session
started by `bin/cc-actor.sh`, and no other way: the coordinator, which may
have read proofs and findings, chooses nothing that the session reads.

```
bin/cc-actor.sh start ROLE PREFIX [--candidate] [--no-model] [--systems]  start a session; print its actor id
bin/cc-actor.sh status ACTOR PREFIX [--wait SECONDS]            print running | ended | dead
bin/cc-actor.sh collect ACTOR PREFIX                            log, gate, product; print the result
bin/cc-actor.sh sandbox ROLE                                    probe the sandbox of a role; exit 0 yes, 1 no
```

`ROLE` is `screener`, `intent-author`, `model-author`, `model-auditor` or
`intent-reviewer`; the actor id is `<role>-<n>`, with the next free `n`. The script runs from
the project root and exits 2 on a usage error.

**`start`**, in order:

1. **The skill pin** is the oldest commit of the project's repository that
   contains `config/skills/cleanroom-sl/SKILL.md` (`git log --diff-filter=A
   --format=%H -- <that path> | tail -n 1`); in a generated project it is
   the commit `auto-wp.py` made. Prompts and references are read from that
   commit with `git show`, never from the working copy: a note or an edit
   that a campaign agent left in a skill directory reaches no code-blind
   actor, and a later update of the skills changes nothing for the
   campaign. Without a pin: exit 1, `no-skill-pin`.
   **A running campaign is frozen to the skill at its generation commit, and
   the pin cannot be advanced without rewriting history
   (design/2026-12-17-2-fix.md §5f).** Every launch record names that commit
   (`pin:`), the barrier log binds the prompt and reference digests to it,
   and the cooperation of the two is the reproducibility guarantee. So a
   skill fix made after a project was generated — the working tree or
   `HEAD` — reaches only **new** projects; it is **INERT** for a campaign
   already running, and a campaign that hit a skill defect keeps it. The
   only supported lever for a stale-pin campaign is to **generate a new
   project** (a new pin) and run it, or to scope a model that cannot fit
   with a `--fresh --dir` campaign: `/cc`'s `--fresh` rebuilds the model but
   does **not** re-pin the skill, and no command advances the pin of a live
   project, because a rewrite would invalidate the `pin:` of every launch
   record and the attested digests with it. **This is the decision, not a
   gap** (design/2026-12-17-2-fix.md §5f): the deliverable is this
   documentation and the operator's lever below, never a `bin/cc-actor.sh`
   command. A person who must repair a
   running campaign records the reproducible defect and regenerates; the
   coordinator reports the pin as a **BLOCKER** and writes no model text.
2. **Stage.** `STAGE=$(mktemp -d "${TMPDIR:-/tmp}/cc-stage.XXXXXX")`,
   outside the project root and inside no git work tree (`git -C "$STAGE"
   rev-parse` fails; otherwise exit 1). No directory above the stage may
   hold an instruction file of a harness (`CLAUDE.md`, `CLAUDE.local.md`,
   `AGENTS.md`, `GEMINI.md`, `.claude/`, `.opencode/`, `opencode.json`,
   `.github/`, `.agents/`, `.copilot/`): a harness may
   load it and no tool call would show it; otherwise exit 1, and `TMPDIR`
   is to be set elsewhere (a `TMPDIR` under a home directory that holds
   `.claude/` is refused). It receives exactly the inputs and
   references of the role (*Actors*): the inputs under the neutral names
   given there, the references under `.refs/`, and for the two Lean roles
   the `lean` skill under `.claude/skills/`, `.opencode/skills/` or, under
   `copilot`, `.github/skills/`. With
   `--candidate` an input is read from its candidate when one exists. A
   model directory is staged only when its digest is the `product-sha256`
   of the log of the actor that produced it, and that log's result is
   `HELD` or `UNVERIFIED`; `--no-model` stages none (in a campaign of
   depth format 1 whose architecture has identified lines it stages the
   prelude and the audited system layer of `PREFIX-formal.next/`, under
   the same gate as a contract session: *Actors*). This holds for
   `model/` and for `previous/`: the model of record counts as produced by
   the one `model-author-<n>` its `AUDIT.md` names. A log counts only when
   its actor has a launch record that `collect` closed with the same
   result, and the digest is checked again on the staged copy. A model author's own
   work in progress or model of record that fails the check is left out
   with a message on stderr; a model of record that fails it for the
   auditor's `previous/` is exit 1. `AUDIT.md`, `.lake/` and symbolic links
   are never staged. Nor is a model that holds, at any depth and in any
   case, a name a harness loads as instructions or configuration when a
   session reads in its directory (`CLAUDE.md`, `CLAUDE.local.md`,
   `AGENTS.md`, `GEMINI.md`, `opencode.json`, `opencode.jsonc`,
   `.mcp.json`, `.claude`, `.opencode`, `.agents`, and for `copilot`
   `copilot-instructions.md`, `.github`, `.copilot`, `mcp-config.json`,
   `settings.local.json` and every `*.instructions.md`): `start` exits 1 and
   names the file. It is refused, not left out, because the copy without
   it would not be the model its author's log records; and the log of an
   author that left one is `NOT-HELD` (*The record*, `instruction`), so
   such a model does not leave its stage in the first place. `--no-model` is accepted for `model-author` only, and
   `--candidate` for every role but `intent-author`; anything else is a
   usage error. The
   harness configuration of step 4 is written into the stage: `.mcp.json`
   under `claude` for the two Lean roles, `opencode.json` under `opencode`
   for every role; under `copilot` nothing but an empty `.github/` (the
   skills of a Lean or Rocq role in it). No `AGENTS.md`, no `CLAUDE.md`, no
   other file.
3. **Prompt.** `.prompt.md` in the stage is the pinned
   `references/prompts/<role>.md` with `{{STAGE}}` replaced by the path and
   nothing else changed; a copy goes to `PREFIX-cc7/repro/prompts/<actor>.md`.
4. **Session.** A background process in a session of its own (`setsid`), so
   that it outlives the command, the cycle and the wake that started it.
   Working directory: the stage. Standard input: `/dev/null`. Output:
   `PREFIX-cc7/repro/transcripts/<actor>.jsonl`. Environment, built from
   nothing (`env -i`): `HOME`, `PATH`, `LANG`, `USER`,
   `TMPDIR="$STAGE/.tmp"`, and, under `claude` and `opencode`, the provider
   variables the script header lists (names that start with `ANTHROPIC_`,
   `AWS_`, `GOOGLE_`, `OPENAI_`, `OLLAMA_` or `OPENROUTER_`; none under
   `copilot`, which needs only its own token); for the two Lean roles
   `ELAN_HOME`, when it is set; no
   other variable of the coordinator's session passes. The process is the
   command of the table below, run under `bwrap` (*The sandbox*).
   Under `claude` the script adds `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`:
   without it the `init` event of a Lean session names a memory directory
   under `~/.claude/projects/`, outside the stage, and a session that
   writes there as the harness suggests is `NOT-HELD`. The name of the
   variable was read from the `claude` 2.1.339 binary; that the directory
   is gone from the `init` event was observed since: the six sessions
   captured in a workshop (2.1.340) have no `memory_paths`.
   Under `claude` the script also passes `CLAUDE_CODE_OAUTH_TOKEN`, when
   it is set and not empty: a workshop logs `claude` in by that variable
   alone and has no `~/.claude/.credentials.json`, and a session started
   without it ends at once with "Not logged in" (`api_error:
   no_credential`, captured). The token is in the environment of the
   session, in the sandbox or not, and nowhere else: on no command line,
   and in no file of the stage, record, log or message of the launcher.
   The launch record names the kinds of credential the session was given
   (`credential:`), never a value. An `opencode` session does not receive
   the variable.
   Under `copilot` (GitHub Copilot CLI, `design/copilot-code-blind.md`) no
   `COPILOT_*`, `GH_*` or `GITHUB_*` variable of the coordinator passes. The
   script sets `COPILOT_HOME=$HOME/.copilot`, `COPILOT_AUTO_UPDATE=false`,
   `COPILOT_DISABLE_LOGIN_SHELL_ENV=1`, `COPILOT_PLUGIN_DIR_ONLY=true` and
   `COPILOT_TELEMETRY_DISABLED=true`, and passes `COPILOT_GITHUB_TOKEN`, from
   `CC_COPILOT_TOKEN` or `COPILOT_GITHUB_TOKEN`, when one is set (Tier 1A: a
   fine-grained token with the Copilot Requests permission only; the command
   then hides it from the session's shell commands with
   `--secret-env-vars=COPILOT_GITHUB_TOKEN`). `GH_TOKEN` and `GITHUB_TOKEN`
   never pass: their scopes reach repositories.
   The provider variables pass with their values unchanged: one that holds
   a path of the project (a credentials file kept there) gives that path
   to the session, so keep credentials outside the project. The
   command follows the `harness` key of `config/auto-wp.json`:

   | Harness | Roles | Command |
   |---|---|---|
   | `claude` | `screener`, `intent-author` | `claude -p "$(cat .prompt.md)" --output-format stream-json --verbose --tools "Read,Write,Edit,Glob,Grep" --restricted --strict-mcp-config --permission-mode acceptEdits --disable-slash-commands --no-session-persistence --permission-prompts none` |
   | `claude` | `intent-reviewer` | the same command, followed by `--model "${CC_REVIEW_MODEL:-claude-fable-5-2}"` |
   | `claude` | `model-author`, `model-auditor` | `claude -p "$(cat .prompt.md)" --output-format stream-json --verbose --tools "Read,Write,Edit,Glob,Grep,Bash" --strict-mcp-config --mcp-config .mcp.json --permission-mode dontAsk --allowedTools Read Write Edit Glob Grep SHELL "mcp__lean-lsp__*" --disable-slash-commands --no-session-persistence --permission-prompts none` |
   | `opencode` | all five | `opencode run --standalone --format json --auto [-m "$CC_OPENCODE_MODEL"] "$(cat .prompt.md)"`; for `intent-reviewer` the `-m` value is `CC_REVIEW_MODEL` when it has the form `provider/model` |
   | `copilot` | `screener`, `intent-author`, `intent-reviewer` | `copilot -p "$(cat .prompt.md)" COPILOT_BASE --session-id <uuid> --available-tools=view,glob,grep,create,edit --allow-tool=write --deny-tool=shell --deny-tool=url --deny-tool=memory [--secret-env-vars=COPILOT_GITHUB_TOKEN] [--model M]` |
   | `copilot` | `model-author`, `model-auditor` | `copilot -p "$(cat .prompt.md)" COPILOT_BASE --session-id <uuid> --available-tools=view,glob,grep,create,edit,bash[,LSP] --allow-tool=write --allow-tool='shell(P:*)'… --allow-tool='shell(mkdir:*)' [--allow-tool=lean-lsp] --deny-tool=url --deny-tool=memory [--secret-env-vars=COPILOT_GITHUB_TOKEN] [--model M]`, one `shell(P:*)` for each program `P` of the role's shapes (`lake`, `lean`; `rocq`, `rocqchk`); `LSP` and `lean-lsp` for a Lean role in the sandbox when `lean-lsp-mcp` is on `PATH`, `LSP` the 22 `lean-lsp-lean_*` tools of `lean-lsp-mcp` 0.32.0, named one by one |
   | `agy`, `none` | — | none: exit 1, `no-fresh-context` |

   `COPILOT_BASE` is `--output-format json --no-ask-user
   --no-custom-instructions --disable-builtin-mcps --no-auto-update
   --disallow-temp-dir --disable-client-telemetry --log-level none`. The
   model `M` is `CC_COPILOT_MODEL`, and for `intent-reviewer`
   `CC_COPILOT_REVIEW_MODEL` when it is set; never `CC_REVIEW_MODEL`, which
   names a Claude model. A value with a space or a control character, or
   that starts with `-`, is exit 2. The `<uuid>` is new for each session and
   recorded as `copilot-session:`. A command no rule allows is refused by
   the `-p` permission engine, and the session goes on; a command Copilot
   counts as read-only (`uname -a`, `ls`, captured) runs without a rule, and
   the log reports it (*The record*). Under `copilot` the `lean-lsp` server
   of a Lean role is in the synthetic `~/.copilot/mcp-config.json` of the
   sandbox (captured with CLI 1.0.125); every other role, a Rocq one and a
   session without the sandbox get none. The `create` of CLI 1.0.125 makes
   no missing directory (captured): under `copilot` only, a model role may
   run `mkdir [-p] DIR...` (*The record*).

   Under `agy` (verified on `1.5.31`, 2026-12-15), headless `agy -p` cannot
   confine tools, shell and MCP at the harness boundary: `--settings`
   `permissions` cannot deny `search_web` or `invoke_subagent`; a custom
   `--agent` tool list leaves shell-less roles without directory-listing,
   glob or grep tools; `Deny > Ask > Allow` precedence prevents denying
   unlisted shell commands without aborting the entire headless turn and
   cancelling parallel sibling calls as empty `DONE` events; and there is no
   `--strict-mcp-config` flag outside `bwrap`. `bin/cc-actor.sh` therefore
   refuses `agy` with `no-fresh-context`.

   Under `claude`, `--tools` is the whole list of built-in tools: without it
   a session also has `ListAgents` and `SendMessage`, which list and message
   the other sessions of the machine, the coordinator's included, and
   `Task`, `Workflow`, `RemoteTrigger`, the cron tools and, under
   `--restricted`, `WebSearch`. An MCP tool runs only when `--allowedTools`
   names it: with `--permission-prompts none` anything that would prompt is
   denied. File tools and shell commands that reach outside the stage are
   denied the same way, so under `claude` the direct tool calls are
   confined, and the log records the attempts. `--bare` is not used: it
   reads no login, only an API key.

   **The permission mode** (decided by the user on 2026-12-09, option A,
   after the workshop captures of `tests/fixtures/cc-actor-workshop/`).
   The two Lean roles run with `--permission-mode dontAsk`: a call that no
   `--allowedTools` entry names is refused, not run, so the five file
   tools are named there next to the shell prefixes and `mcp__lean-lsp__*`.
   Captured: under `acceptEdits` the command `mkdir -p .tmp model &&
   printf … > .tmp/Slow.lean && cat .tmp/Slow.lean` ran; under `dontAsk`
   the same command was refused (a `system`/`permission_denied` event, an
   entry of `permission_denials`: `denied` in the log), and the file
   tools and `lean-lsp` ran; in a second session under `dontAsk` the
   allowed `lean FILE.lean` and `lean --version` ran. `dontAsk`
   does not refuse everything else: `ls -la` still ran (the harness has a
   list of read-only commands of its own); *The record* says what the log
   makes of such a command. Not captured under `dontAsk`: a file tool
   aimed outside the stage. With `Read` named in `--allowedTools` the
   harness may no longer refuse it as it does under `acceptEdits`; the
   log reports such a call as `outside` all the same, and in the sandbox
   the project is not there to be read.

   The screener and the intent author keep `acceptEdits`. They have no
   shell, so there is no command to refuse; and the captures show their
   launch (`--restricted`, `acceptEdits`, `--permission-prompts none`)
   refusing a `Read` and a `Glob` outside the stage, which is the one
   confinement they need. `dontAsk` would require the file tools in
   `--allowedTools`, and what such an entry admits outside the stage was
   not captured.

   **The shell of the two Lean roles.** The log accepts only these command
   shapes (*The record*); the prompts name them, and each harness is opened
   for the nearest prefixes it can express:

   ```
   lake --version|--help     lean --version|--help     lean FILE.lean
   lake [-d model|previous] build [TARGET]...
   lake [-d model|previous] env lean FILE.lean
   ```

   `SHELL` in the table above is `"Bash(lake --version)" "Bash(lean
   --version)" "Bash(lake --help)" "Bash(lean --help)"`, then `"Bash(<prefix>:*)"` for each of `lake build`, `lake
   env lean`, `lake -d model build`, `lake -d model env lean`, `lake -d
   previous build`, `lake -d previous env lean` and `lean`. A prefix admits
   more than the shapes (`lean --run x.lean`); the log reports such a
   command as a breach. Under `claude`, `dontAsk` refuses a command that no
   entry names, except those the harness takes for read-only: `ls -la`
   inside the stage ran in two captures, under `acceptEdits` and under
   `dontAsk`. For a session that ran in the sandbox the log accepts an
   exact set of such commands over files of the stage (*The record*,
   `read-only` lines): there they show the session its own stage and
   nothing else. Any other command that ran is a breach, as is every such
   command of a session without the sandbox. A `breach:1` row whose log
   holds `tool Bash:<word>` lines and no other breach line is a stray
   command the harness ran; the retry and the hold after `breach:2` are
   unchanged, and the person who lifts the hold reads the word. Under
   `opencode` the staged `"shell": {"*": "deny", …}` refuses every command
   outside the list before it runs (captured: `Permission denied: shell`),
   so the log accepts no read-only command of the `shell` tool: one that
   ran there is not this launch.

   **Output plumbing** (decided on 2026-12-09, after a workshop capture in
   which the model ran `lake -d model build 2>&1 | tail -20`, which the
   harness allows as a prefix of an allowed command). For a session that
   ran in the sandbox, an allowed command followed only by ` 2>&1` and at
   most one `| head` or `| tail` with a line count (`-N`, `N` or `-n N`,
   at most six digits) is judged as the allowed command, and named on a
   `read-only output` line, which is not a breach: the suffixes only trim
   what the allowed command printed. Anything else after it (a second pipe,
   `;`, `&&`, a file redirection, `tail -f`), and the same form in a
   session without the sandbox or under `opencode`, is a breach as before.
   The prompts still ask for plain commands.

   **Pointers of the harness out of the stage.** Claude Code replaces a
   long tool output by a note that the full output was saved to a file
   under `~/.claude/projects/`, and (without the variable above) offers a
   memory directory there. Both are outside the stage: a call that follows
   either is `outside`. The two Lean prompts say so.

   **The sandbox** (decided on 2026-12-09; before, the session ran with
   the file system of the campaign's user). Every code-blind session, of
   the five roles and under both harnesses, runs inside
   [bubblewrap](https://github.com/containers/bubblewrap): `bwrap` gives
   it a file system built from nothing, in which the C sources, the
   project and the user's home do not exist. `start` builds the command
   from the stage and from fixed lists, never from the project:

   ```
   bwrap --unshare-all --share-net --die-with-parent --new-session
         --ro-bind /usr /usr   --symlink usr/bin /bin   …        the system, read-only
         --proc /proc   --dev /dev
         --ro-bind /etc/<name> /etc/<name>   …                    eleven names, below
         --tmpfs /tmp   --tmpfs "$HOME"
         --perms 0644 --file <fd> /etc/passwd   --perms 0644 --file <fd> /etc/group
         --perms 0600 --file <fd> "$HOME/<credential file>"   …  the login of the harness
         --ro-bind <program> <program>   …                        the harness; for a Lean role the toolchain
         --symlink <program> <name on PATH>   …
         --bind "$STAGE" "$STAGE"
         [--ro-bind "$STAGE/.github" "$STAGE/.github"]                under copilot
         --remount-ro /   --chdir "$STAGE"
         [--setenv ELAN_HOME <elan's home>]
         -- <the command of the table above>
   ```

   | In the sandbox | What | How |
   |---|---|---|
   | the stage | the one directory of a disk the session can write; `TMPDIR` is `.tmp/` in it | read-write, at its own path |
   | `$STAGE/.github`, under `copilot` | the skills of the role (`.github/skills/`); Copilot loads skills, agents, hooks and instructions from it, so a session must not write there | read-only; the probe checks that a write is refused |
   | `/usr`, and `/bin`, `/sbin`, `/lib`, `/lib32`, `/lib64`, `/libx32` as the host has them (a link is recreated as a link) | the programs and libraries of the system | read-only |
   | `/etc/resolv.conf`, `hosts`, `nsswitch.conf`, `host.conf`, `gai.conf`, `ssl`, `ca-certificates`, `pki`, `ld.so.cache`, `alternatives`, `localtime`, those that exist | name resolution and certificates for the provider, the loader's cache, the links of `/usr/bin`, the time zone (the Lean server that `lean-lsp-mcp` starts exits at its first request without it) | read-only |
   | `/etc/passwd`, `/etc/group` | one line each, for the user of the session | written by the launcher |
   | `/proc`, `/dev` | of the sandbox's own process namespace; `/dev/shm` is empty | `--proc`, `--dev` |
   | `/tmp` | empty | in memory, gone with the session |
   | `HOME` | empty but for the credential files below | in memory, gone with the session |
   | the harness | the file `claude`, `opencode` or `copilot` on `PATH` resolves to, and the links on the way to it (the `copilot` loader is one file: it unpacks its package into the `HOME` of the sandbox at each start) | read-only |
   | the Lean toolchain, for `model-author` and `model-auditor` only | elan's home (the directory that holds `toolchains/`) for `lake`, `lean` and `elan`; for `lean-lsp-mcp`, its Python environment (the directory that holds `pyvenv.cfg`) and that environment's Python | read-only |

   Nothing else exists there: not the project root, not the user's home,
   not `/tmp` of the host, `/dev/shm`, `/run` (so no socket of an SSH or
   GPG agent, of a desktop session or of the coordinator's harness),
   `/var`, `/opt`, `/srv`, `/mnt` or another user's files. A program that
   is installed below the home is shown alone (a `node_modules` tree
   whole); `start` refuses to show a directory that holds the home, the
   project or the stage, and anything inside the project or the stage. No
   option gives a privilege: no `--cap-add`, no device, no bind of a
   socket. The namespaces are all new (`--unshare-all`: user, mount,
   process, IPC, UTS, cgroup) except the network.

   **The home of the sandbox.** A harness needs its login and nothing else
   of the account. The launcher copies, into the empty `HOME`, exactly:

   | Harness | Copied (relative to `HOME`) | Found by |
   |---|---|---|
   | `claude` | `.claude/.credentials.json`; nothing when `CLAUDE_CODE_OAUTH_TOKEN` is set (the session logs in by the variable, so the file is neither needed nor required: one that is missing or cannot be read does not keep the session out of the sandbox) | `claude auth status` (2.1.339) reports the login with this file alone; one session answered in the sandbox. With the token and an empty `HOME`: four sessions captured in a workshop (2.1.340) |
   | `copilot` | `.copilot/settings.json` (`{"memory": false, "experimental": false, "disableAllHooks": true, "includeCoAuthoredBy": false}`) and `.copilot/mcp-config.json` (`{"mcpServers": {}}`, or the `lean-lsp` server of a Lean model role when `lean-lsp-mcp` is on `PATH`), written by the launcher; and, unless `COPILOT_GITHUB_TOKEN` or `CC_COPILOT_TOKEN` is set, a `.copilot/config.json` holding the keys `authTokens`, `loggedInUsers` and `lastLoggedInUser` of the user's (Tier 1B). A login kept in the system keyring (no `authTokens` in the file) reaches no sandbox: no D-Bus or keyring socket is ever shown, so the probe answers `sandbox: no (no-credential: …)` and names the two fixes: export `CC_COPILOT_TOKEN`, or log in again with plaintext token storage | seven sessions answered in the sandbox with the derived file (1.0.109, 2026-12-16), and seven more in a workshop (1.0.125); `authTokens` alone is enough. With a token in the environment: not captured |
   | `opencode` | `.local/share/opencode/auth.json` when it exists; and a new `.local/share/opencode/opencode.db` that has the schema of the user's database, the rows of its tables `account`, `account_state`, `control_account`, `credential` and `migration`, and the model-catalog rows of `kv` (the `models-dev:` keys a session resolves the bundled `opencode/*` provider models from) only | `opencode auth list` (2.2.5) lists the stored credentials with this database; one session answered in the sandbox. OpenCode 2 keeps the credentials in the database that also holds every session, message and project of the account, so the database itself is never shown |

   Not copied, so not loaded: `~/.claude/settings.json`, `~/.claude/CLAUDE.md`,
   `~/.claude/rules/`, `~/.claude/projects/`, skills, plugins, `~/.claude.json`,
   `~/.config/opencode/` (`opencode.json`, `AGENTS.md`), the rest of
   `~/.copilot/` (its settings, instructions, skills, agents, hooks,
   plugins, `session-state/`, `session-store.db`), the sessions of
   every harness. A provider key in the environment (`ANTHROPIC_API_KEY`)
   passes as before, except under `copilot`. Each copy is held in memory and handed to `bwrap` on a
   file descriptor; none is written to a disk, and what the harness writes
   into its `HOME` (a refreshed token, a log) is lost with the session.

   **The probe, and the launch without the sandbox.** Before it starts a
   session, `start` runs `bwrap --ro-bind / / true`, then the sandbox of
   the session itself with a command that checks that the harness (and
   `lake`, `lean`, `lean-lsp-mcp` when installed) resolve in it and that
   the stage is writable. `bin/cc-actor.sh sandbox ROLE` runs the same
   probe alone and prints its first lines. When `bwrap` is not installed,
   when the kernel or the container refuses a user namespace, when a
   program is installed where it cannot be shown, or when the credentials
   cannot be copied, **the session still runs, as it did before the
   sandbox existed**: with the file system and the `HOME` of the campaign's
   user. `start` prints a warning and the launch record says `sandbox: no
   (<reason>)`. Then:

   - **`model-author`, `model-auditor`: never `HELD`.** The log is
     `UNVERIFIED` at best and holds `cap: R-SANDBOX` (*The record*); the
     product is used, `cleanroom` is `NOT-ATTESTED`, and the caps
     `R-CLEANROOM` and `R-SANDBOX` apply. The calls of such a session
     start builds, and the log cannot see what a build read.
   - **`screener`, `intent-author`, `intent-reviewer`: not capped by
     `R-SANDBOX`.** These
     roles have no shell and no MCP server; they have the file tools,
     which each harness confines to the stage and of which the log reads
     every call. Nothing they are given runs code, so the log accounts for
     everything they could open. What the sandbox adds for them is the
     empty `HOME`: without it the harness loads the user's own files, and
     the next paragraph says what that costs.

   **The user's own instruction and settings files, without the sandbox**
   (decided by the user on 2026-12-09: a warning and a record, never a
   refusal; the record caps the verdict). Such a session keeps `HOME`, so
   its harness loads files of the user's account without a tool call:
   text or settings placed there reach the session and no log can show
   it. `start` looks for the files of the session's harness:

   | Harness | Files and directories, under `HOME` |
   |---|---|
   | `claude` | `.claude/CLAUDE.md`, `.claude/rules/`, `.claude/settings.json`, `.claude/settings.local.json`, `.claude/skills/`, `.claude/commands/`, `.claude/agents/`, `.claude/output-styles/`, and `.claude.json` under the condition below |
   | `opencode` | `.config/opencode/AGENTS.md`, `.config/opencode/opencode.json`, `opencode.jsonc` and `config.json`, the directories `agent`, `command`, `plugin`, `skill`, `tool` and `mode` of `.config/opencode/` (each also in the plural), and what OpenCode reads for compatibility: `.claude/CLAUDE.md`, `.claude/skills/`, `.agents/skills/` |
   | `copilot` | `.copilot/mcp-config.json`, `.copilot/settings.json`, `.copilot/copilot-instructions.md`, the directories `instructions`, `skills`, `agents`, `hooks` and `installed-plugins` of `.copilot/`, and `.agents/skills/` |

   A directory counts when it holds a file. `~/.claude.json` exists for
   every account that has logged in and changes at every start (counters,
   caches, the login), so it counts only when it holds MCP servers of the
   user (`mcpServers`), or an entry of `projects` for the stage or a
   directory above it with allowed tools or MCP servers, or cannot be
   read as JSON. The session receives neither `XDG_CONFIG_HOME` nor
   `CLAUDE_CONFIG_DIR`, so both harnesses look under `HOME`. The list is
   taken from the help text of `claude` 2.1.339 (`--restricted`,
   `--safe-mode`, `--setting-sources`) and from what is known of OpenCode
   2.2.5, whose help names no file; what each harness does with a file
   was not observed, and some are probably not loaded by a given launch
   (`--restricted` says it ignores the user's settings;
   `--disable-slash-commands` disables skills and commands). The list
   errs on that side. Not covered: managed (organisation) settings under
   `/etc`, plugins a marketplace installed under `~/.claude/plugins/`
   (they are enabled by `settings.json`, which is covered), key bindings
   and themes.

   For each one that exists `start` prints a warning on stderr and writes
   a `user-file:` line into the launch record, with its digest and its
   path; `user-instructions:` is the digest of those lines, or `none`.
   **The launch is never refused.** A `user-instructions:` line that is
   neither `none` nor `not-exposed`, in the launch record of an actor
   behind the model of record (*The record*, the head of `AUDIT.md`),
   keeps `cleanroom` from `ATTESTED` and activates the cap `R-USERFILES`,
   for any of the four roles behind a model (the intent reviewer is behind
   none: its record caps nothing). The remedy is to run the role again in the
   sandbox, or with those files moved away. In the sandbox the line is
   `not-exposed`: none of these files exists for the session. Those of
   the host are still listed, as `user-file-not-exposed:` lines, for
   information: they cap nothing.

   **What the sandbox closes: Lean code that runs when it is built.**
   `lake build`, `lake env lean FILE.lean`, `lean FILE.lean` and the tools
   of `lean-lsp` elaborate Lean, and Lean code runs while it is elaborated
   (`#eval IO.FS.readFile …`, `IO.Process.output …` in a `lakefile.lean`
   or in any `.lean` file). The content of a file a session writes is not
   scanned, and what such code prints comes back in a tool result: the
   log reads two calls inside the stage. Without the sandbox this read
   any file of the machine (reproduced with a real Lake). In the sandbox
   the same code runs and finds the stage, the toolchain and the system:
   a test writes such a lakefile, runs `lake -d model build` as the
   launcher starts it, and the file outside the stage is read without the
   sandbox and does not exist within it.

   **What the sandbox does not close.**

   - **The network.** The harness must reach its provider, so the network
     namespace is the host's (`--share-net`). A tool call that reaches the
     network is still a `network` or `tool` line of the log. Lean code
     that runs in a build, and `lean_run_code` of `lean-lsp`, can open a
     connection: to send out what the session was given (the outline, the
     architecture, the model: nothing derived from the C), or to fetch
     text from a server, the project's public repository included. The
     search tools of `lean-lsp` send their query to a service. `elan` may
     try to download a toolchain that a `lean-toolchain` file names (its
     home is read-only in the sandbox, so it cannot install one; not
     tried). A service of the host
     that listens on a loopback or abstract socket is reachable too. This
     is the residual of `R-BLIND` by another road: the sandbox attests
     what the file system gave the session, not what the network could.
     In particular, code the session runs could fetch the project's public
     source code, and the log would not see it. Closing this needs
     `--unshare-net` and a proxy, run by the launcher, that lets only the
     provider's API through and records refused hosts; it is not
     implemented (`SECURITY.md`, *Known residual risks*).
   - **The harness's own state.** A token the harness refreshes during a
     session is not written back; a session that outlives its login fails
     and is `DEAD`.
   - **The kernel.** The sandbox is a set of unprivileged namespaces, not
     a virtual machine.
   - **The transcript and the stage** are still read where the campaign's
     user can write them (*Limits of the log*).

   **Under `copilot`** (`design/copilot-code-blind.md` §5), also:

   - **Without the sandbox** the session keeps the user's `~/.copilot`: its
     MCP servers, settings, instructions, skills, agents, hooks and plugins
     load at start (the user-files table below, `R-USERFILES`), and the
     coordinator's own sessions in `~/.copilot/session-state/` are readable
     by a path outside the stage, which the log reports. `collect` deletes
     the session's `session-state/<copilot-session>/`.
   - **The tool list** the session was given is in its transcript (the
     `session.usage_checkpoint` event, captured) and the log checks it; the
     command line in the launch record attests it too.
   - **Account memory** lives on GitHub, outside every sandbox. The barrier
     relies on memory being off (`settings.json`, `--deny-tool=memory`, no
     memory tool offered); a memory that reached the session would show as
     an `instruction.update` or a prompt the log does not admit
     (`UNVERIFIED`).
   - **Organization policy** (managed settings, content exclusion, the
     models offered) can refuse a model or a tool without a local change:
     the session is then `DEAD`, or the call denied. It cannot add a tool
     beyond `--available-tools`.
   - **The network** is shared as under the other harnesses; Copilot needs
     GitHub's API.
   - **The token** reaches what its permissions allow: give
     `CC_COPILOT_TOKEN` a fine-grained token with the *Copilot Requests*
     permission only. Tier 1B copies the stored login, whose OAuth scopes
     may be wider; it is in memory in the sandbox only.
   - **Premium requests:** each session spends them; `collect` records the
     count (`premium-requests:`) and no limit is passed.

   Under `opencode` the stage's `opencode.json` confines the session; with
   `--auto` alone a session reads and runs anything outside the stage. The
   confinement is written in **two forms**, because the permission model
   changed between OpenCode versions, and only the first is the guarantee:

   - **V2, `permissions`, an ordered rule array — this is what a V2 server
     reads.** V2's shipped base policy is
     `{"action":"*","resource":"*","effect":"allow"}`, and the **last
     matching rule wins**, so the stage denies every action and then allows
     exactly the actions the role's tools use. A text role writes exactly one
     file, so its `edit` is allowed on that path alone (a stray helper write
     is then `denied` — harmless, see below — instead of changing the stage,
     R-STAGE):

     ```json
     {"permissions": [{"action": "*", "resource": "*", "effect": "deny"},
                      {"action": "read", "resource": "*", "effect": "allow"},
                      {"action": "edit", "resource": "answer.md", "effect": "allow"},
                      {"action": "glob", "resource": "*", "effect": "allow"},
                      {"action": "grep", "resource": "*", "effect": "allow"}]}
     ```

     (`answer.md` for a screener, `architecture.md` for an intent author,
     `review.md` for the intent reviewer.) A model role writes a whole tree,
     so it keeps `edit` `*`, adds its `shell` allowlist one command at a
     time, and a Lean model role adds `execute` for `lean-lsp`.

     **The array bounds the AGENT tools, not the session-management ones
     (verified on 2.5.1).** With the array above, the model's own tool list
     drops `webfetch`, `search`, `shell` and the rest — but
     `opencode_worktree_remove`, `automation_*` and
     `opencode_list_mcp_events` remain in it, and a call to one **runs** (a
     probe returned the tool's own error, not a refusal). Neither a
     `permissions` rule naming the tool nor a `policies` `tool.use` deny
     removes it. The sandbox bounds what they can touch (only the stage is
     mounted); the log is the backstop — such a call is an unattestable
     `tool` line, the session is `NOT-HELD`, and it is retried.

   - **V1, `permission`, an object — kept only for a server that still reads
     it; it is not the guarantee.** For the two Lean roles (the others have
     no `mcp` key and `"shell": "deny"`):

     ```json
     {"mcp": {"servers": {"lean-lsp": {"type": "local", "command": ["lean-lsp-mcp"]}}},
      "permission": {"external_directory": "deny", "webfetch": "deny", "websearch": "deny",
                     "subagent": "deny", "question": "deny", "experimental_image_generate": "deny",
                     "shell": {"*": "deny", "lake --version": "allow", "lean --version": "allow",
                               "lake --help": "allow", "lean --help": "allow",
                               "lake build": "allow", "lake -d model build": "allow",
                               "lake -d previous build": "allow", "lake build *": "allow",
                               "lake env lean *": "allow", "lake -d model build *": "allow",
                               "lake -d model env lean *": "allow", "lake -d previous build *": "allow",
                               "lake -d previous env lean *": "allow", "lean *": "allow"}}}
     ```

   **Why both, and why the array is the one that counts (captured breach,
   2026-12-17).** A `screener` ran beside a V2 server that read only
   `permissions`: the V1 object denies `execute`, `search` and the tools of
   its day, but a tool added later — `automation_create`,
   `automation_delete`, `opencode_list_mcp_events` — has no V1 key, and the
   V2 base policy allows it. The session called it, the log read
   `tool <name>`, unattestable, and the result was `NOT-HELD` (a breach).
   So the confinement must be stated in the V2 `permissions` array, deny
   first; the V1 object is a compatibility fallback.

   OpenCode reaches an MCP server only through its `execute` tool, which
   runs JavaScript (`tools.<server>.<tool>(…)`) and also offers
   `tools.opencode.*`, among them `session_move` and `worktree_create`.
   Only a Lean model role needs it, for `lean-lsp`: the stage's
   `permissions` array therefore denies `execute` with its leading
   `{"action":"*","effect":"deny"}` for every other code-blind role, and
   refuses every other **agent** tool the log cannot attest (`search`,
   `classify`, `generate_image`, `generate_video`, and any tool a later
   server adds to that set) the same way. The session-management tools are
   the exception and are not refused (above): the log, not the config, is
   what catches them. The log reads the code of each `execute` call a Lean
   model role makes (*The record*); a code-blind role of any other kind can
   make none (a capture: `tests/fixtures` in the generator,
   `repro/captures/` in a campaign).
   `CC_OPENCODE_MODEL` is read from the
   coordinator's environment and passed as `-m` when set, since the default
   model of an account may be refused; it is recorded in the launch record,
   and `CC_OPENCODE_MODEL_LIMIT` (a positive integer of tokens, when the
   operator knows it) is recorded as `model-limit:` — the **effective input
   cap of the route**, which is the upstream provider's cap, not the model's
   `models.dev` catalog window (design/2026-12-17-2-fix.md §4):
   OpenRouter serves `deepseek/deepseek-v4.1-flash` upstream from
   `ScaleDown` `toolcall-fast`, which accepts at most **100 000** input
   tokens, far below the model's declared 1 048 576, and a request over the
   cap is refused (`provider.invalid-request`), ending the session `DEAD`.
   A value that holds a control character is a usage error. Under `claude`
   no `-m` is passed and the record says `default`. Under `copilot` the
   model is `CC_COPILOT_MODEL` (step 4), `default` when it is not set.

   **A code-blind role never auto-compacts (captured 2026-12-17).** A
   `model-author` over the whole-tree outline (1556 entries, ≈0.8 MB, 9 429
   lines) died twice at the V2 server's auto-compaction step — once
   `provider.invalid-request` (the "toolcall model" needs a non-empty `tools`
   array; OpenRouter's upstream `ScaleDown` refused it) and once
   `compaction.failed` — and ended `DEAD` with no product. The compaction
   request fails **because** the route caps the input, so it is not the
   cause and does not remove it: the route is (§4). So the launcher
   stages `"compaction": {"auto": false}` and a bounded `"tool_output"` in the
   code-blind session's `opencode.json`: the input is bounded and the role must
   account for every entry, so a lossy summary is **a coverage hazard** (it can
   drop outline entries and still pass the gates), not only a crash. Only
   these bounded roles: a long-lived session (the
   interactive coordinator, a wake) keeps auto-compaction. When a role's input
   is large the coordinator still sets `CC_OPENCODE_MODEL` to a route of the
   account whose **upstream** accepts it (the launcher never names one itself:
   a model is the account's, not the repository's) — with compaction off, an
   input larger than the route's effective window is a context-limit `DEAD`,
   not a lossy summary.

   **The model of the intent review.** The intent reviewer alone is
   started with a model of its own, since its use is to be read next to a
   text that another session wrote: `CC_REVIEW_MODEL`, read from the
   coordinator's environment, by default `claude-fable-5-2` (a Fable-class
   model; set the variable to an equivalent one where that model is not
   offered). Under `claude` the value is passed as `--model`. Under
   `opencode` a model is named `provider/model`: a `CC_REVIEW_MODEL` of
   that form is passed as `-m`; any other value, the default included,
   leaves `CC_OPENCODE_MODEL` or the account's default in place. Under
   `copilot` it is `CC_COPILOT_REVIEW_MODEL`, else `CC_COPILOT_MODEL`, else
   the account's default: a Claude model id is never passed to Copilot. The
   `model:` line of the launch record names what the session was started
   with, so the person sees which model wrote the review. A value that
   holds a control character or starts with `-` is a usage error. An
   account that refuses the model gives a `DEAD` session and no review,
   which holds nothing (*A breach is a gate*).

   `.mcp.json` and the `mcp` key name the `lean-lsp` server when
   `lean-lsp-mcp` is on `PATH`, and no other; under `copilot` the
   synthetic `mcp-config.json` of the sandbox does. The exit status of the session
   is written to `.exit` in the stage.
5. **Launch record**, `PREFIX-cc7/repro/launch-<actor>.txt`; `collect`
   appends its last line:

   ```
   actor: model-author-2
   product: outline | architecture | model | audit | review
   stage: /tmp/cc-stage.Xk3f9a
   pid: 4711
   started: <ISO time>
   pin: <commit>
   model: <the -m value, or the --model value of an intent reviewer> | default
   model-limit: <the effective input cap of the route, when recorded>    (opencode only, when known)
   model-fallback: <step/len, when the list of CC_OPENCODE_MODEL_FALLBACKS was advanced>  (opencode only)
   harness: claude | opencode | copilot
   copilot-session: <the --session-id of the session>                (copilot only)
   sources: <sha256 of the source list given to an intent author or an intent reviewer> | -
   candidate: yes | no
   outline-sha256: <digest of the staged outline.json> | -
   architecture-sha256: <digest of the staged architecture.md> | -
   staged-model: <digest of the staged model/> | -
   systems: yes                                                    (only a --systems model-author or model-auditor)
   systems-sha256: <digest of the system layer staged or read>     (only with systems: yes)
   identified-sha256: <digest of the identified lines of the architecture staged>  (only with systems: yes)
   depth-progress: <the two numbers of the progress: line of --depth on the staged work> | fail  (a continue of the depth loop)
   audit-route: <model-auditor-n>                                  (a --systems model-author given the part of that whole-model auditor's FAIL body that names the system layer)
   layer-sha256: <systems-sha256 of the model staged>              (a model-auditor of the whole model or a contract session, in a layered campaign)
   moved-aside: <PREFIX-formal.next.untrusted-<actor>> <digest of the .next moved>  (a --systems model-author, written by collect)
   laid-file: <sha256>  <path>                                     (a --systems model-author, written by collect: one per project file laid that is not of the system layer; its bytes are kept as repro/laid-files/<sha256>)
   systems-sha256: <digest of the system layer laid>               (a --systems model-author, written by collect)
   laid-sha256: <digest of the whole PREFIX-formal.next/ as laid>  (a --systems model-author, written by collect)
   staged-sha256: <the staged-sha256 of the log, taken at start>
   prompt-sha256: <digest of the staged .prompt.md>
   user-instructions: not-exposed | <sha256 of the user-file lines> | none
   user-file: <sha256>  <path relative to HOME>                    (one line per file or directory found; only without the sandbox)
   user-file-not-exposed: <sha256>  <path relative to HOME>        (the same, in the sandbox: on the host, not in the session)
   sandbox: yes | no (<reason>)
   sandbox-bwrap: <path of bwrap> <its version>                    (the four sandbox lines only with `yes`)
   sandbox-ro: <every path bound read-only, space-separated>
   sandbox-home: tmpfs <HOME>
   home-file: <sha256>  <path relative to HOME>[ (derived: …)]     (one line per file copied) | home-file: none
   credential: none | <env-token, env-key, home-file: those given, space-separated>
   stage-sha256: <sha256 of the staged-file lines that follow>
   staged-file: <sha256>  <path relative to the stage>             (one line per file start staged, sorted)
   stage-changed: <the files that differed at collect>             (only when one did)
   refused: system-layer-changed <paths>                           (a contract session with layer-sha256: whose product changed that layer, written by collect)
   harness-version: <session.start copilotVersion>                (copilot only, written by collect)
   session-model: <the last model of the session>                    (copilot only, written by collect)
   premium-requests: <result usage.premiumRequests>                  (copilot only, written by collect)
   dead: <reason>                                     (only with DEAD; *collect*, step 1)
   collected: <ISO time> HELD | UNVERIFIED | NOT-HELD | DEAD
   ```

   `harness:` selects the transcript format at `collect`; `sources:` is the
   `sources` cell of the intent author's row; for an intent reviewer
   `architecture-sha256:` is the text it reviewed, which is how the gate
   finds the reviews of a digest; `candidate:` records
   `--candidate`; the two input digests record what the session was given,
   and `bin/cc-lint.sh --audit` compares them with the head of `AUDIT.md` (while `AUDIT.md`
   was never written it prints `audit: not yet written` and exits 3, neither a pass nor a
   mismatch);
   `staged-model:` lets `collect` tell a model the session wrote from the
   one it was handed; the `staged-file:` lines are what `collect` compares
   the stage with (a symbolic link is listed as `link:` and the sha256 of
   its target text, a path is written in printable ASCII with every other
   byte and the backslash as `\xNN`; `staged-sha256:` and `prompt-sha256:`
   are the two digests the log also prints); `user-instructions:` is, for a
   session without the sandbox, the sha256 of the text after `user-file: `
   of each such line, each followed by a newline, in the order of the
   record, and `none` when there is no such line (*The user's own
   instruction and settings files*); the digest of a `user-file:` line is
   that of the file, for a directory that of the listing of its files,
   and `unreadable` when it could not be read; `bin/cc-lint.sh --audit`
   reads `user-instructions:` and `stage-changed:` (caps `R-USERFILES` and
   `R-STAGE`, *The record*); `sandbox:` is what `collect`
   passes to the log and what `bin/cc-lint.sh --audit` reads (a record
   without the line counts as `no`); a `home-file:` line is the digest of
   the bytes the session's `HOME` received, for the OpenCode database of
   the derived file; `credential:` names the kinds of login the session
   was given and never a value: `env-token` (`CLAUDE_CODE_OAUTH_TOKEN`
   under `claude`, `COPILOT_GITHUB_TOKEN` under `copilot`), `env-key` (a provider variable whose name ends in
   `_API_KEY` or `_AUTH_TOKEN`), `home-file` (the login files of the
   harness: copied into the sandbox, or in the `HOME` a session without
   the sandbox keeps), or `none`. A `claude` session with `none` cannot
   log in and will be `DEAD` (another provider login, such as AWS
   variables, is not classified and also reads `none`).

**`status`** prints `ended` when `.exit` exists; `dead` when it does not
and the process or the stage is gone, or the transcript has not grown for
60 minutes (the process group is then killed); `running` otherwise.
`--wait` returns when the answer is not `running`, or after that many
seconds.

**`collect`** refuses a running session and does nothing for a collected
one. Otherwise:

1. It first kills what is left of the session: every process whose session
   id is the recorded `pid` and whose working directory is still in the
   stage. It then stores the output of `bin/cc-lint.sh --barrier-log` (with the pin,
   `--mcp lean-lsp` for the two Lean roles, and `--sandbox yes` or `no`
   from the launch record) as
   `PREFIX-cc7/repro/barrier-log-<actor>.txt`. It then lists the stage
   again and compares it with the `staged-file:` lines of the launch
   record, which name every file `start` staged: the inputs, an intent
   author's `sources/`, `lint-findings.txt`, a model role's
   `outline-counts.txt`, a model author's `audit-findings.txt` (the auditor's
   own failing body, `changes.txt`), `previous/`,
   an auditor's `model/`, `.prompt.md`, `.refs/`, the skill, `.mcp.json`
   and `opencode.json`. A difference is a staged file whose content
   changed or that is gone, and a file, link or other entry that `start`
   did not stage (a `CLAUDE.md` or a C file dropped into the stage,
   whether or not the session read it). Three things are not compared, and no other:

   | Not compared | Why |
   |---|---|
   | what is under the path the role writes its product to: `answer.md` (screener), `architecture.md` (intent author), `model/` (model author), `audit-body.md` (model auditor), `review.md` (intent reviewer, whose staged `architecture.md` is compared like any input) | it is the session's product. `collect` cannot tell the session's own file from one placed under the same name, and the product has gates of its own: its digest in the log, the auditor, and for `model/` the `instruction` line below. A model author's staged `model/` is its input and its product at once (`staged-model:` tells the two apart) |
   | `.tmp/`, `.exit`, `.exit.tmp` | the scratch directory the prompts name (`TMPDIR` of the session) and the exit status the launcher's wrapper writes |
   | for the two Lean roles, `.lake/` under `model/` and `previous/`, and their `lake-manifest.json` when it was not staged; for the two Rocq roles, in their place, a build product (`X.vo`, `X.glob`, `.X.aux`, a regular file) beside its `X.v` under `model/theories/` or `previous/theories/`, a Rocq solver cache (exactly `.lia.cache`, `.nia.cache`, `.nra.cache` or `.csdp.cache`, written by `lia`, `nia`, `nra` or `psatz` in the directory of the compile: at the stage root, the session's working directory, or at any depth under `model/` or `previous/`; any other `*.cache` is a difference), and no Lake name | what an allowed `lake build` or `rocq compile` creates; a staged `lake-manifest.json` that changed is a difference |

   So a session that writes a file anywhere else (a note at the top of
   the stage, a file in an auditor's `model/` or `previous/`) is a
   difference too: the rule knows the product and the scratch directory
   and nothing else, and what was audited or read is then not what was
   staged. Under `claude` 2.1.340 the harness itself wrote nothing else
   into the stage (the `ls -la` of two workshop captures); what OpenCode
   writes into a stage that holds `.opencode/` was not captured, and such
   a file would be a difference. On a difference a `HELD` log is stored as
   `UNVERIFIED`, the launch record gets a `stage-changed:` line that names
   the files (the first twenty), and the reason is on stderr. That line
   keeps `cleanroom` from `ATTESTED` on its own, whatever the log says
   (cap `R-STAGE`). A launch record whose `staged-file:` lines do not have
   the digest of its `stage-sha256:` line gives `stage-changed:
   launch-record`; one written before `start` listed the stage (no
   `stage-sha256:` line) is compared as before, on `outline.json`,
   `architecture.md`, `.prompt.md` and `.refs/` with the skill. If that command itself
   fails, the session is still collected: the log holds `result: DEAD`,
   the product is not used, and the message is on stderr (an uncollected
   session would keep its role from ever starting again). A breach found
   in the transcript stays `NOT-HELD`. Otherwise the result is `DEAD` for a dead
   session, and for a session whose `.exit` is not 0 and that left no
   product in the stage (`answer.md` for a screener): the harness did not
   start, or the account was refused. **Why** a session is `DEAD` is a
   `dead:` line, written before `result:` in the log and before
   `collected:` in the launch record:

   | `dead:` | When |
   |---|---|
   | `api_error <word>` | the final `result` event of `claude` has `is_error` `true` and names an API error (the log's `api-error:` line), and the session exited non-zero without a product. Captured: `no_credential` (no login in the session), `usage_limit_reached` (the account's limit) |
   | `no-exit-status` | the process or the stage is gone without `.exit`, or the transcript did not grow for 60 minutes |
   | `exit <n> no-product` | any other session that exited with status `n`, not 0, and left no product |
   | `barrier-log-failed` | `bin/cc-lint.sh --barrier-log` itself failed |
   | `disk-full` | the harness's stderr (`transcripts/<actor>.err`) reports `ENOSPC`, whatever its exit status: the transcript or the product may be cut short (seen in the Pouch campaign, 2026-12-11) |

   Before any of this, `collect` checks that at least 64 MiB are free where
   the records are written; if not, or if writing the log fails, it records
   **nothing** (no log, no row, no `collected:`) and exits 2: free space, then
   run the same `collect` again. The log is written whole or not at all.

   For Author B a staged `model/` whose
   digest is still the `staged-model:` of the launch record is the input,
   not a product: it is never copied out.
2. **Gate, then product.** Unless the result is a breach or `DEAD`
   (*A breach is a gate*), the product is copied out, always to a candidate
   name: `PREFIX-cc7/repro/answer-<actor>.md` for a screener,
   `PREFIX-architecture.next.md`, `PREFIX-formal.next/` (without `.lake/`),
   `PREFIX-cc7/repro/audit-body-<actor>.md`. The review of an intent
   reviewer goes to `PREFIX-cc7/repro/intent-review-<actor>.md`: it is read
   by a person and is the candidate of nothing.
3. It appends the row of *The record* that carries the actor: the
   screener's verdict on the outline, the intent author's text, or the
   incident. A screener that leaves no `answer.md`, or one whose first line
   is neither `accepted` nor `rejected`, is counted as a rejection
   (`rejected:<n>`), with a message on stderr. Another role that exits 0
   without its product gets no row and a message on stderr. **An intent
   reviewer gets no row, whatever its result**: not an approval, since a
   review approves nothing, and not an incident (*A breach is a gate*).
4. It removes the stage and appends the `collected:` line.

The transcript holds the actor's deliberation: no other actor reads it, and
it is not committed. `HELD` attests what the session was given and what its
tools opened, not what a model already knew: for a public code base the
code-blind actors are blind in context only (residual `R-BLIND`). With
`sandbox: yes` it also attests that the file system of the session held no
file of the project.

### The depth format

A campaign has a *depth format* (`design/more-proofs-4.md` §3.1): the
positive integer of `config/skills/cleanroom-sl/references/depth-format` in
its skill pin, or `legacy` when the pin has no such file. A project
generated before the templates shipped the marker is legacy for ever: no
command advances its pin. The same function, the same text in each, is in
`bin/cc-actor.sh`, `bin/cc-lint.sh` and `bin/cc-model-check.sh`:

| Project root is | Format |
|---|---|
| the top of a git work tree that is not shallow | the integer of the marker in the pin; `legacy` when the pin has no marker or there is no pin |
| a shallow clone, or no repository (an export, a test copy) | `depth_format` of `PREFIX-cc7/toe.json` when it is an integer; otherwise `legacy` |

`bin/cc-lint.sh --state PREFIX` prints it (`depth-format: 1 (pin
00dee453640c)`, `depth-format: legacy (pin 479b9364ec94 has no
depth-format)`, `depth-format: 1 (toe.json; shallow repository)`), and
`toe.json` records it as the computed key `depth_format`, which rule C-C0
compares with the pin whenever the pin can be read: a campaign cannot
become legacy by losing its history.

**A shallow clone starts no session of a campaign that has a format.** A
shallow clone moves the pin (the oldest commit it holds is not the
generation commit), so `start` exits 1 with `shallow-repository` when the
clone is shallow and `toe.json` gives a format; the remedy is `git fetch
--unshallow`. It is a message, never a hold. A legacy campaign in a
shallow clone runs as before.

**A rule belongs to a format.** A rule that can fail the product of a
code-blind session (C-B8, C-D0, C-D1, C-D9, C-D12, C-D14, C-D15 and any
later one) applies only
to a campaign whose format is at least the one whose prompts explain it; a
new such rule, or a change of the prelude an older prompt would
contradict, comes with a new format and its prompts in the same commit.
`WARN`, debt and `INFO` lines, and rules on files no code-blind session
writes, may change freely. No code-blind session is failed by a rule its
pinned prompt does not explain.

**Depth format 3, and its revision.** Format 3 (the T1 models of the
bench's `design/better-cc-6.md`) is built over several changes. A project
is of format 3 only when it was generated with `auto-wp.py --driver cc
--depth-format 3`; the templates' marker holds 2, the generator writes the
chosen value into the project before its first commit, and the default is 2
until format 3 can run end to end. A campaign of format 3 has a second
marker in its pin, `config/skills/cleanroom-sl/references/depth-format-3-revision`
(a positive integer; a project of any other format is generated without it),
read at the pin like the format by `depth_revision`, one text in
`bin/cc-lint.sh` and `bin/cc-actor.sh`. A change that adds a format-3
prompt, or a rule that can fail the product of a code-blind session, raises
the revision in the same commit, and its rules apply to a campaign of format
3 only when the pinned revision is at least the one that brought them, so
the rule above holds between the changes too. `FORMAT3_READY`, in the same
text, gives for each code-blind role (`<role> --systems` for a system
session) the revision from which its format-3 prompts are in the pin; in
revision 1 it names no role. So:

- `bin/cc-lint.sh --state PREFIX` prints, for a campaign of format 3 only,
  `depth-revision: <n> (<reason>)` (`unknown` when it cannot be read) and
  `format-incomplete: <roles>`, the roles that are not ready, joined by
  `, ` (`-` when none), and for a format above the highest the scripts know
  (3), `format-unsupported: …`. A campaign of format 1 or 2 prints neither;
- `bin/cc-actor.sh start` exits 1 with `format-incomplete` for a role that
  is not ready at the pinned revision (or when the revision is unknown), and
  with `format-unsupported` for a format above 3. No session is started.
  The hold is `format-incomplete` (`cc.md`, the hold table).

Nothing of format 1 or 2 depends on either marker.

**Depth format 2** (`design/better-formal-model-for-cc-6.md` §5) adds the
forms `relates` and `performs` to the prelude, the files `ABSTRACTIONS.tsv`
(system layer) and `RELIES.tsv` (contract layer), and these rules, each
explained by the prompts of the same pin (`model-authoring.md`, *Depth
format 2*):

- C-B8 checks the five kinds of identified line, the `A<n>` lines of
  section 4 as it checks the `X<n>` lines (`architecture-outline.md`), and
  the digest of the identified lines (`ag_ident_digest`, the
  `identified-sha256:` of an audit) holds the `- A<n> — ` lines;
- C-D12 (`ABSTRACTIONS.tsv`), C-D14 (`RELIES.tsv`) and C-D15 (what a file
  of the model holds, both languages) fail; C-D10 and C-D13 are debt, C-D11
  is information;
- the gate of C-D0 asks of the system auditor's body, beside the
  `faithful` lines, one `nature` line per row of grade `thm` or `assumed`,
  one `assumption` line per `assumption` row and one `input` line per
  action constructor that takes arguments, of every system of an
  `invariant` row (from the `action` lines of the typed file);
- `bin/cc-lint.sh --audit` asks of the model auditor's bodies one `carrier`
  line per row of `RELIES.tsv` with a key and per `performs` key
  (*Promoting a model*).

A campaign of depth format 1 is untouched: its pin gives the format-1
marker, prelude and prompts, no rule of format 2 fails it, and no line of
its depth report changes. **No command advances a pin**: to move a campaign
to format 2, start a new project from the same sources (`cleanroom-sl`
`SKILL.md`, §4), with a new intent and its approval.

### A Rocq model role

When `model_language` of `config/auto-wp.json` is `rocq`
(`auto-wp.py --model-language rocq`; absent, it is `lean`), the two model
roles write and audit a Rocq 9.2 model (`model-authoring-rocq.md`). The
barrier, the gate rules, the caps and the record are the same; what
differs, all positive lists:

- **Prompt, reference, skill.** `start` stages
  `prompts/<role>-rocq.md`, `.refs/model-authoring-rocq.md` and the `rocq`
  skill, read from the pin. A pin without them (a project generated before
  the option) is `no-rocq-prompt`, exit 1, a message and never a hold.
- **The model's language is the manifest's.** A model of record or a
  `PREFIX-formal.next/` whose language is not `model_language` (a Rocq
  model holds `_RocqProject`) is never staged: `model-language-mismatch`,
  exit 1, a message and never a hold.
- **The shell.** The log accepts these shapes, and no `lake` or `lean`
  shape (a Lean shape in a Rocq session, and a Rocq shape in a Lean one, is
  a breach):

  ```
  rocq --version|--help
  rocq compile -Q DIR/theories ROOT DIR/theories/PATH.v
  rocq compile -Q DIR/theories ROOT .tmp/FILE.v
  rocq compile FILE.v
  rocq dep -Q DIR/theories ROOT -sort DIR/theories/PATH.v...
  rocqchk -silent -o -Q DIR/theories ROOT MODULE...
  ```

  `DIR` is `model` or `previous`, the same in one command, `ROOT` a
  capitalised module root that is not the root of a library of the switch
  (`Corelib`, `Stdlib`, `Ltac2`, `Coq`, `Rocq`, `Top`: it would shadow it),
  `FILE.v` and `PATH.v` relative paths without `..`, `MODULE` a dotted
  module name, over the alphabet of the Lean shapes. `coqc`, `coqtop`,
  `coqdep`, `coqchk` are refused (a workshop has the Coq 8.20.1 of
  `frama-c-sdk` too), and so are `rocq makefile`, `make`, `dune`, `rocq
  repl`, `rocq doc`, and `-R`, `-I`, `-l`, `-load-vernac-source`,
  `-init-file`, `-o` or a second `-Q`. `SHELL` of the launch table is
  `"Bash(rocq --version)" "Bash(rocq --help)"`, then `"Bash(<prefix>:*)"`
  for `rocq compile`, `rocq dep` and `rocqchk`; the `opencode.json` of the
  role allows the same. The output plumbing and the read-only commands wrap
  a Rocq shape as they wrap a Lean one.
- **No server.** `.mcp.json` is `{"mcpServers": {}}`, no `mcp__` entry is
  allowed, `opencode.json` has no `mcp` key, and `collect` passes no
  `--mcp`: a call of any server is an `mcp` breach.
- **The sandbox.** In place of the Lean toolchain: `rocq` and `rocqchk`,
  the opam switch that holds them (the directory two levels above the
  binary, which holds `lib/coq`) bound read-only, and every symbolic link
  among the ancestors of the name `PATH` gives recreated (the `rocq` SDK
  builds its switch at `/opt/rocq`, a link to the SDK, and `rocq -where`
  names `/opt/rocq/opam/rocq/lib/coq`). No `ELAN_HOME`. No variable
  reaches the session that would make Rocq load a library no record names
  (`ROCQPATH`, `COQPATH`, `ROCQLIB`, `COQLIB`, `COQCORELIB`,
  `ROCQRUNTIMELIB`, `OCAMLPATH`, `OCAMLFIND_CONF`, `CAMLLIB`, `OCAMLLIB`,
  `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_DATA_DIRS`): the environment is
  built from nothing. The probe of a Rocq role also compiles, inside the
  sandbox, the lemma of the SDK's health check and expects `Closed under
  the global context`; without it the sandbox is `sandbox: no (<reason>)`.
  Verified in a workshop on 2026-12-15 (bubblewrap 0.9.0, Rocq 9.2.0): the
  probe passes, and a file that `Load`s a file outside the stage reads it
  without the sandbox and does not find it in it. With that environment
  (no `XDG_DATA_DIRS`) a compile in the sandbox looks for libraries in the
  switch's `user-contrib` and `share/coq` and in `$HOME/.local/share/coq`
  (an empty `HOME` in memory), and not in `/usr/share/coq` or
  `/usr/local/share/coq` (seen with `strace`); a `XDG_DATA_DIRS` would add
  `<dir>/coq` for each of its directories, which is why it is never passed.
- **Without the sandbox** Rocq loads its start-up files under `HOME`:
  `~/.config/coq/coqrc`, `~/.config/coq/coqrc.9.2`, `~/.coqrc`,
  `~/.coqrc.9.2` (an rcfile that `rocq compile` loads: seen) and
  `~/.local/share/coq` (a library directory on the load path). They are
  recorded like the user files of the harness (`user-file:`, cap
  `R-USERFILES`).
- **What a compile runs.** Seen on Rocq 9.2.0 in a workshop on 2026-12-15
  (`strace` of `rocq compile`; the rows of
  `test_T22_rocq_compile_time_code_in_the_sandbox`), and not read from the
  reference manual:

  | Command | What it does | In the sandbox |
  |---|---|---|
  | `Load "<path>"` | reads a file as vernacular | a path outside the stage is not found |
  | `Redirect "<path>" …`, `Print Universes "<path>"`, `Extraction "<path>" …` | write a file | a path outside the stage is not written |
  | `Separate Extraction`, `Extraction Library` | write `.ml` files in the directory of the compile | in the stage: a difference at `collect` |
  | `Extraction TestCompile` | **starts a process**: the switch's `ocamlfind ocamlc` compiles the extracted text in `TMPDIR` (the code is compiled, not run) | runs in the sandbox, with what it shows |
  | `Declare ML Module "<package>"` | loads an OCaml library and runs its initialisation, found by findlib in the switch or in a directory of `OCAMLPATH` (a library put there ran a process: seen) | the switch only: no session, and not `bin/cc-model-check.sh`, gets `OCAMLPATH`, and no shape adds a directory (`-I` is refused) |
  | `psatz` | looks for the `csdp` program on `PATH` and would start it (through the switch's `csdpcert`); writes `.csdp.cache` in the directory of the compile | `csdp` is not installed: the tactic fails; a `.csdp.cache` it leaves is a build product (§5j) |
  | `nia` | writes `.nia.cache` in the directory of the compile | in the stage: a build product, not a difference (§5j) |
  | `lia` | writes `.lia.cache` in the directory of the compile | in the stage: a build product, not a difference (§5j) |
  | `native_compute` | falls back to `vm_compute` (disabled when the switch was built): no compiler | — |
  | `Drop` | refused by `rocq compile` (a syntax error) | — |
  | `Timeout` | bounds the time of a command; runs nothing | — |

  No command was seen to open a connection. So the rule is that of Lean: a
  model role without the sandbox is `UNVERIFIED` at best, `cap:
  R-SANDBOX`, never relaxed for Rocq (decision D10 of
  `design/proove-with-rocq.md`). The prompts forbid every command of the
  table but the tactics, and say that a solver cache (`lia` writes `.lia.cache`
  too, `nia` and `psatz` write theirs) is a build product: it is never
  staged, never copied out and in no digest (design/2026-12-17-2-fix.md §5j).
- **The stage.** The build products of `rocq compile` (`X.vo`, `X.glob`,
  `.X.aux`, regular files beside `X.v`) under `model/theories/` and
  `previous/theories/` are the session's own, in place of `.lake/` and
  `lake-manifest.json`, which are differences for a Rocq role; a `.vo`
  with no source beside it, or a product elsewhere, is a difference. A
  Rocq solver cache (`lia`, `nia`, `nra`, `psatz` write `.lia.cache`,
  `.nia.cache`, `.nra.cache`, `.csdp.cache` in the directory of the
  compile: exactly these names, at the stage root, which is the session's
  working directory, or at any depth under `model/` or `previous/`) is a
  build product too (§5j); any other `*.cache` is a difference. In a
  project whose model is in Rocq no build product is ever staged, copied
  out or counted in a digest; in a Lean project the same names are
  ordinary files.
- **The record.** The launch record holds `model-language: rocq` and
  `model-tool: <the line of bin/cc-model-check.sh --identity>`; the barrier
  log holds `model-language: rocq` after `sandbox:`. A Lean session's
  record and log have neither line, so they keep their text.
- **Not captured yet.** No Rocq session has been captured
  (`tests/fixtures/cc-actor-workshop-rocq/`, a maintainer action): what
  `dontAsk` does with `coqc`, `make` or `ls`, the events of a long `rocq
  compile`, and the files a session writes are expected from the Lean
  captures, not observed.

## A breach is a gate

| Result | When | Consequence |
|---|---|---|
| `HELD` | the transcript is complete, it holds nothing the log does not know, every call in it was read, and it shows no `outside`, `mcp`, `network`, `leak` or `tool` line (*The record*) | the product is used |
| `UNVERIFIED` | there is no transcript, or it is incomplete, or it holds an event, a block, an input key or a path the log does not know, or a call in it could not be read; or the session is one of a Lean role that ran without the sandbox (`cap: R-SANDBOX`); and no breach line was found | the product is used; `cleanroom` is `NOT-ATTESTED` and cap `R-CLEANROOM` applies. It is a declared absence of evidence |
| `NOT-HELD`; or, found later, a stored prompt that no longer has the digest its log records (`DIVERGED`) | anything else | **a breach**: the product is not copied out of the stage. It is never used, promoted, staged for a later actor, enforced or evaluated |

**Every breach is an incident row** of the barrier file: `file` is the
product, `sha256` is `-`, and `approved_by` is `breach:<n>`, where `n`
counts the breaches in a row for that product since the last session
collected without incident or the last acknowledgement. After `breach:1`
the step is tried once more with a new actor. After `breach:2` nothing more
is started for that product and the gate fails (C-B7): the hold is
`barrier-breach:<actor>`, or, when the product was part of a model change,
the transaction fails (*Changes to the model*) and the campaign does not
hold. A dead session is counted the same way, with `dead:<n>` and the hold
`no-fresh-context`.

**A session that the account refused is dead, not a breach, and it is
counted.** `dead: api_error no_credential` and `dead: api_error
usage_limit_reached` are a credential and a quota problem of the harness
account: the log has no breach line (in the two captures, no call at
all), nothing was produced, and nothing about the barrier follows from
it. The row is `dead:<n>` all
the same, and two in a row hold the campaign (`no-fresh-context`): a
campaign must not keep starting sessions that an account refuses, and
only a person can supply a login or wait for a quota. What differs is
what the person does before the acknowledgement row: for `no_credential`,
give the workshop user a login (`CLAUDE_CODE_OAUTH_TOKEN` in the
environment `/cc` runs in, or the login file) and check `credential:` in
the next launch record. For `usage_limit_reached`, wait for the limit to
reset. There are no logs of a breach to inspect.

Claude Code 2.1.353 and later remove `CLAUDE_CODE_OAUTH_TOKEN` from the
commands its Bash tool runs. A harness started with the variable alone
therefore gives `bin/cc-actor.sh` no login, and every session is `dead:
api_error no_credential`. Start the harness with `CLAUDE_ENV_FILE` naming
a file, mode 600, that holds `export CLAUDE_CODE_OAUTH_TOKEN=…`: Claude
sources it before each of those commands.

**An intent review opens no incident.** The session of an intent reviewer
is logged and gated like any other: a `NOT-HELD` or `DEAD` one leaves
nothing behind but its barrier log and the `collected:` line of its launch
record, and its `review.md` is not copied out of the stage. But no row is
appended: there is no `review` product in the barrier file, a failed
review counts toward no `breach:<n>` or `dead:<n>` of the architecture or
of anything else, and it raises no hold. The incident counts are kept per
product, and the products that hold a campaign are the four an Author B
rests on; a review is advice to a person, who may approve the text without
it. Nor does a review that ended well reset a count. One review is started
per text that waits (*Actors*, *The intent review*), so a failing account
is not retried in a loop.

**A human lifts such a hold** by appending an acknowledgement row after
reading the logs: the same `file`, `sha256` `-`, origin `human`, the `actor`
of the last incident, and `human:<name>`. The count starts again.

**A record found breached later is treated the same.** When C-B7 fails for
an actor named by a current row, what that actor produced is not used and
its step is run again. When `bin/cc-lint.sh --audit PREFIX` shows a breach
for the model of record, the coordinator appends the `breach:<n>` row for
`model` and moves `PREFIX-formal/` to `PREFIX-formal.rejected/`; step 2
builds a new model with an Author B that is not given the old one
(`--no-model`), promoted with `changed-modules: ALL` (*Promoting a model*).
Until then step 3 and the evaluation do not run. An adopted model has no
barrier record: that is the `NOT-ATTESTED` case, not a breach.

## When the barrier is not met: `BARRIER-HOLD`

**No fallback is taken**: Author A is never asked to write the intent, and
Author B is never given anything else to read. `/cc` records the hold and
ends. The reasons, what raises each and what a human supplies are the rows
of the hold table of the `/cc` command. Every count behind a hold
(`rejected:<n>`, `breach:<n>`, `dead:<n>`) is a row of the barrier file, so
a later run finds the hold without repeating the attempts, and finds it
lifted when the gate passes again.

## Actors

| Actor | Sees | Must not see | Produces | Lower bound |
|---|---|---|---|---|
| coordinator | the gate outputs, the file digests, the logs | the deliberation of the code-blind actors | the schedule, the calls of `bin/cc-actor.sh`, the rows of `PREFIX-barrier.tsv` that carry no actor and the `rejected:<n>` rows of an architecture (never a `human:` row), pasted printer output, the routing of gaps. It writes no outline text, no architecture text, no Lean and no prompt text | the gates |
| Author A, extractor | `DIR/`; in a model change, also `redescribe.txt` | Lean, ACSL, any proof artifact, the architecture, every gap document | `PREFIX-fun.json` | `bin/cc-lint.sh --outline` |
| human reviewer of intent | the architecture; the intent reviews of its digest, when there are any; the sources, if the person wishes | — | the `human:` row for the digest that was read, which the gate requires (C-B5), and decision `H2` | none: a terminus |

The five code-blind roles, with the names their files have in the stage.
None sees anything else: no file of `DIR/` but the admissible sources, no
gap document, no proof log, nothing of `PREFIX-acsl/` or `PREFIX-cc7/`.

| Role | Inputs | References from the pin | Product | Lower bound |
|---|---|---|---|---|
| `screener` | the outline as `outline.json` | `outline-format.md` | `answer.md`: the first line is `accepted` or `rejected`; then, when rejected, one line per entry to rewrite, `<key>: <reason>` | rule C-O4 and its own reading |
| `intent-author` | every line of the current output of `bin/cc-lint.sh --sources`, as `sources/<its path>`; on a later attempt `lint-findings.txt` | `architecture-outline.md` | `architecture.md` | rules C-B1, C-B2, C-B6 and, in a campaign with a depth format, C-B8 |
| `model-author` (Author B) | `outline.json`, `architecture.md`; the model of record, or its own work in progress, as `model/`; in a model change `changes.txt`; in a campaign with a depth format the prelude in `model/` and, on a continue, `depth-findings.txt`. In a layered campaign the record gains `layer-sha256:`, the digest of the audited system layer staged | `model-authoring.md`, the `lean` skill | `model/`, laid by `collect` in place of `PREFIX-formal.next/`; with `layer-sha256:`, a product whose system layer is not that one (a file of it changed, removed or added, such as a `<Root>/Contracts.lean` beside `<Root>/Contracts/`) is refused: `PREFIX-formal.next/` is unchanged, the product is kept in `PREFIX-formal.next.refused-<actor>/` and is no product, and the record gains `refused: system-layer-changed <paths>`; two such sessions in a row are a stall of the role, and the next `start` exits 1 `contract-refused` until a rebuild lays a new layer | `lake build`; `#print axioms` |
| `model-author --systems` (system session) | `architecture.md`; `model/` with the prelude of the pin and, on a continue, the system layer of the work in progress when it is the one a collected system session laid (its `systems-sha256:`), by allow-list: the sources of the system layer, `PROPERTIES.tsv` (in depth format 2 also `ABSTRACTIONS.tsv` and `IDEALIZATIONS.md`), and the project files that session laid (its `laid-file:` lines), with the bytes it laid, kept in `repro/laid-files/`; never `README.md`, `RELIES.tsv`, a file of the contract layer or another file a contract session wrote. A system layer a contract session changed is not staged: the session writes the layer again, and `collect` lays its product in place of the whole system layer; `depth-findings.txt` and `audit-findings.txt` when present. No `outline.json`, no `outline-counts.txt`, no `changes.txt` | `model-authoring.md` (and `-rocq`), the `lean` or `rocq` skill | the system layer, laid by `collect` on `PREFIX-formal.next/` when that directory is the product of a collected model author or a laid product (its system layer replaced, its contract layer kept), else on nothing: a `.next` of another origin is moved to `PREFIX-formal.next.untrusted-<actor>/` and none of it is laid upon. A file of the contract layer or a `README.md` is not laid. The launch record gains `laid-file:`, `systems-sha256:` and `laid-sha256:` | the build; `bin/cc-model-check.sh --depth --systems` |
| `model-auditor` | `outline.json`, `architecture.md`, the staged model as `model/`, the model of record as `previous/` on an update. In a layered campaign `start` exits 1 `no-system-audit` unless the system layer of `PREFIX-formal.next/` is one a collected system session laid and a system auditor passed, and the record gains `layer-sha256:`. In depth format 2, `--component C<n>` audits one component: `scope.txt` holds `component C<n>` and, computed from the typed file of the model and its tables, its `property`, `key` and `row` lines (`typed-file-missing`, `typed-file-fail` and `no-component` otherwise); the record gains `component: C<n>`, and the promotion takes the union of the bodies of one model digest | `model-authoring.md`, the `lean` skill | `audit-body.md`; a finding about the system layer is written again as a line `layer <path> <P<n> \| I<n> \| -> <class>`, `<class>` one of `build`, `axioms`, `grade`, `idealization`, `non-vacuity`, `digest`. When the body is a FAIL with at least one such line whose path is a file of the system layer (or the `IDEALIZATIONS.md` the system session laid) and whose id (at most four digits) is a `P<n>` of the architecture or an `I<n>` home line of that laid `IDEALIZATIONS.md`, one system session is accepted outside the progress test (`audit-route:`), staged with `Auditor: FAIL` and those lines, rewritten from their parsed fields, sorted, at most 20: no other character of the body reaches it, so the system session stays outline-blind by staging, not by a filter of words. The route closes once a system session that took it laid a layer, or after two that laid nothing. `collect` prints `layer-lines: <n> valid` and why each other `layer` line is not read | the same oracles, re-run |
| `model-auditor --systems` (system auditor) | `architecture.md` and the system layer of `PREFIX-formal.next/` as `model/`, by the allow-list of the system session; never the outline. `start` exits 1 `layer-not-of-a-system-session` when that layer is not the one a collected system session laid, `typed-file-missing` without the typed file of the layer (`--systems`), and `typed-file-fail` when it does not end with `DEPTH-CHECK PASS` | `model-authoring.md` (and `-rocq`), the `lean` or `rocq` skill | `audit-body.md`, with one `statement` line per row of grade `thm` or `assumed` and one `system` line per system (its full name and its `C<n>`), and in depth format 2 the `nature`, `input`, `assumption` and `data` lines (*The depth format*); the launch record holds `systems: yes`, the `systems-sha256:` it read and the `identified-sha256:` of the architecture | the build and the axioms of the layer, re-run |
| `intent-reviewer` (advisory) | the architecture, or with `--candidate` its candidate, as `architecture.md`; every line of the current output of `bin/cc-lint.sh --sources`, as `sources/<its path>`. Never the outline, the model or a file of the C | `architecture-outline.md` | `review.md` | none: the person who reads it |

Two inputs are computed by the script, so that no word of the coordinator
enters a stage: `lint-findings.txt` (the `FAIL C-B1` and `FAIL C-B2` lines,
and in a campaign with a depth format the `FAIL C-B8` lines, of the gate on `PREFIX-architecture.next.md`, when its last row is
`rejected:<n>`; they quote only words of that text) and `changes.txt` (with
`--candidate`: the outline keys whose entry differs between the file of
record and the candidate, and the architecture headings whose section
differs, and nothing else). In a campaign with a depth format the launcher
also computes `depth-findings.txt` from `bin/cc-lint.sh --depth` on the
model in progress (for a system session: the FAIL lines, with the
`FAIL C-D9` lines of its typed file, when there are any; else the `DEBT
C-D3` and `DEBT C-D4 … no-invariant` lines; for a contract session the
FAIL lines): rule ids, `C<n>`, `P<n>` and the reasons the author wrote,
never a line about a form or a count of contracts. No contract session,
with or without `--no-model`, is started against a system layer that a
collected system session did not lay (its `systems-sha256:`; a contract
session that changed it is not continued, a system session lays it again)
or that no system auditor passed (`no-system-audit`): a body that starts
with `Auditor: PASS` and holds a `faithful` line for every row of
`PROPERTIES.tsv` of grade `thm` or `assumed` and for every system of an
`invariant` row, with a launch record `collect` closed on a `HELD` or
`UNVERIFIED` log whose `identified-sha256:` is that of the identified
lines of the architecture of record; a missing line, or a `weaker` or
`unrelated` one, is a FAIL. When the gate refuses the latest system
audit and no `Auditor: FAIL` body says why (a PASS body that misses a
line the product calls for), the system session is given the FAIL
lines of the depth report as `depth-findings.txt`, outside the loop
and its budget. A first contract session on a laid system
layer gets no `depth-findings.txt`. A system session is a continue of the
depth loop when the report of its work has a FAIL line (outside the
progress test; `depth-progress: fail`), or else while the `progress:`
pair falls; both within `CC_DEPTH_SESSIONS` (default 3) continues per
build, a build being the system sessions since the last one that was not
a continue (`depth-loop-ended`). The loop is over once a contract session
wrote `.next` after the last system session that laid a layer
(`depth-loop-ended: a contract session wrote …`): the readers' lines about
the project files a contract session left are never staged for a system
session. A FAIL of the whole-model auditor with no valid `layer` line gives
`no-audit-route`. **`--depth --systems` prints no line that comes from the
contract layer** (depth format 2): no `relies` or `carriers` line and no
C-D10, C-D11 or C-D14 line, since such a line names an outline key. It
prints the `property`, `assumes` and `stands-for` lines and C-D12, C-D13 and
C-D15, which name only what the system session wrote. A `FAIL C-D9` of the
typed reader quotes one line of the prover; with `--systems` only the system
layer is built and loaded. Without the typed file of the work, `start` exits 1
`typed-file-missing` and names the reader to run.

**The intent review.** A person must approve the architecture (*The
rule*), and reading a text against its sources is slow. For each
architecture text that has no `human:` row for its digest, the coordinator
starts one intent reviewer before it reports the hold:

```
bin/cc-actor.sh start intent-reviewer PREFIX [--candidate]
```

The session is given what an intent author may read and the text itself,
in the same sandbox and under the same barrier log as the screener and the
intent author; it is not a Lean role and has no shell. Its prompt
(`prompts/intent-reviewer.md`) asks for a review for the person: each claim
of the text that no source supports, with the source cited; the gaps
against the sources (behaviour that matters for security, documented and
absent from the text); the ambiguities a formaliser would have to guess;
the contradictions inside the text; and the statements that read like
implementation detail rather than intent. It runs on the model of
`CC_REVIEW_MODEL`, a Fable-class model by default (*Launching a code-blind
actor*, *The model of the intent review*): the review is worth reading
because a second reader wrote it, on a model chosen for that reading.

- **It is advice.** The review appends no row, makes no gate pass and
  changes no file of record. Only a `human:` row does, and no agent of the
  campaign writes one (a simulated AO's row is written from outside it,
  *The simulated AO*).
- **It is encouraged, not required.** A person may approve a text without
  a review. A review that is missing, `DEAD` or `NOT-HELD`, a harness that
  cannot start one, an account that refuses the model, a project whose
  skill pin predates the role (`start` exits 1, `no-review-prompt`): none
  of these blocks anything or adds a hold. The hold message then says that
  no review is available.
- **One per text.** The coordinator starts a review of a digest only when
  no launch record of an intent reviewer has that `architecture-sha256:`;
  it does not try again after a failure. A person who wants another runs
  the command above.
- **The gate names it.** While the approval is all that is missing,
  `bin/cc-lint.sh --barrier` prints, after the `ROW` line, one `INFO C-B5` line per review
  of the current digest with its path, its actor and its result, or the
  command that starts one. A review of another digest is not listed: like
  an approval, a review does not outlive the text it read.
- **It is behind no model.** The reviewer is named by no row of the
  barrier file (C-B0 refuses an `actor` cell that names one), so it is not
  among the actors behind the model: `barrier:`, `prompts:`, `sandbox:`
  and `records:` of the head of `AUDIT.md` never read its log or its launch
  record, and nothing it does caps the cleanroom verdict.
- **What the person does with it.** The person reads the architecture and
  the review, then either appends the `ROW` line the gate printed, with
  their name and the date, or edits the text first. An edited text has a
  new digest and no row: the gate then prints the row of origin `human`
  for it (C-B3), and the person who edited it is the one who approves it.
  A text a person edited is never overwritten by an intent author. That
  is the way while there is no model. Once there is a model of record its
  inputs are not edited in place (phase 0 of `/cc` restores an edited one,
  or holds with `record-mismatch`): a changed text is written as
  `PREFIX-architecture.next.md` and enters by the transaction of *Changes
  to the model*, where it waits for its own `human:` row.

## Promoting a model

A staged model becomes the model of record by one procedure, whatever
brought it: the first model, an update after an input changed, a rebuild
(`--fresh`, a breach, a replaced adopted model), or a model change. It
starts only when the gates of step 2 passed on `PREFIX-formal.next/` and
`bin/cc-lint.sh --audit PREFIX --model PREFIX-formal.next --actors
"model-author-<n> model-auditor-<m>"` printed a head without a breach. The
`--actors` value holds exactly one id of each of the two roles; any other
value is a usage error (exit 2). The marker is written first and deleted
last, and every step between can be repeated: a run that finds the marker
starts again at step 2.

1. Write `PREFIX-cc7/repro/promotion.txt`: the `model-sha256:` and
   `changed-modules:` lines of that head, the digests of the candidate
   inputs or `-`, and the line `gap: <gap id>` or `gap: -`.
2. Replace the files of record by the candidates named in the marker, and
   `PREFIX-formal/` by the staged model; write the head and the auditor's
   body as its `AUDIT.md`.
3. When `PREFIX-acsl/catalogue.tsv` exists: with `ALL`, set every row to
   `OPEN` with `phi` `-`; with a list, do so for the rows whose `module` is
   in the list; with `-`, change no status. Then, for every row, find the
   file of the model that declares its theorem (a `.lean` file, or a `.v`
   file under `theories/` of a Rocq model; rule C-V1 says how): rewrite the
   `module` cell when it differs, and delete the row when no file declares
   it.
4. In `DECISIONS.md`, add the `H3.<n>` row of each new idealization, and
   one `O#` row whose `Decision` cell starts with `model <first 12 hex
   digits of model-sha256>` and lists the changed modules, the deleted
   rows, the new idealizations and the outline keys whose `assumptions`
   field changed. That row is where a human sees a model that was weakened
   to fit the code; it is not added twice. In depth format 2 the `O#` row
   also lists the `differs` rows of `RELIES.tsv` (property, key, theorem),
   the `gone` lines of C-D11, the assumptions of source `model` and the
   count of `input` rows of `ABSTRACTIONS.tsv`; and **for each `differs`
   row the promotion adds one decision row `H9.<n>`, `PENDING`**
   (`cc7-sl/references/decisions.md`), as it adds the `H3.<n>` row of a new
   idealization; it opens no gap document. `<n>` is never reused. When the
   digest of a row changed, the `Decision` cell of its `H9.<n>` is rewritten
   in place, but never that of a `DECIDED` row, which is then stale. No
   agent of the campaign decides an `H9.<n>` row; a row `DECIDED` with `By`
   `agent-simulated` was written by the bench from outside the campaign
   (`cc7-sl/references/decisions.md`, *Agent-simulated `H9.<n>` rows*), and
   is acted on as decided. When the gap of the marker was ruled
   under *The once-per-key exception*, the row also says `keys ruled
   MODEL-INPUT once: <n>`, the count of the `model-input-keys:` line of
   `bin/cc-lint.sh --state PREFIX`.
5. Close the gap document named in the marker with `**Closed by:** O<n>`.
6. Delete the marker.

`changed-modules:` is `-` for a first model; `ALL` for a rebuild
(`--rebuilt`); otherwise (`--previous PREFIX-formal`) the list of every
module whose file differs from the previous model's or is new, and of
every module that imports one of those, directly or not.

## Changes to the model

Step 3 and the evaluation never edit the model, the outline or the
architecture. A finding that asks for a model change is a gap document
addressed to `cleanroom-sl`. `/cc DIR PREFIX --from=extract --to=model` runs
the change as one transaction on candidates, over as many runs as its
sessions need; the files of record are not touched before the promotion.

| Step | What happens |
|---|---|
| 1. Ruling | The coordinator rules on the finding and records the ruling as an `L#` row of `DECISIONS.md` that names the gap id. **`CODE-DIFFERS`**: the code does something other than what the model requires. The model is not touched; the finding goes to `PREFIX-found-issues.md`; the catalogue rows the gap names become `VIOLATION` with that entry as `evidence`; the document is closed with `**Closed by:** L<n>`, which ends the transaction. **`MODEL-INPUT`**: the model is silent or wrong about what a function does, or about the intent. A proof that fails is never by itself a reason for `MODEL-INPUT`, and an unclear case is `CODE-DIFFERS`: the specification is never bent toward the code. **One exception** (*The once-per-key exception*, below). In depth format 2, **the coordinator rules neither `CODE-DIFFERS` nor `MODEL-INPUT` from a `differs` row** of `RELIES.tsv` (*A `differs` row in step 3*, below). **A third state: a pending configuration proposal** (*A configuration requirement in step 3*, below): while an `H10.<n>` of class `configuration` is not `DECIDED`, no gap document is written for its rows and neither ruling is taken |
| 2. Candidates | The missing fact enters through one of the two inputs. *A fact about a function*: Author A writes `PREFIX-fun.next.json`; it is given `redescribe.txt`, the outline keys to describe again, and never the gap document, which quotes proof artifacts. *A fact about intent*: when `bin/cc-lint.sh --sources` prints a list other than the one the architecture was written from, an intent author writes `PREFIX-architecture.next.md` from it; a human may supply that file instead. This is also the route of `rejected intent-corrected` of a configuration proposal: the corrected intent, from the intent author when the list of sources changed or as a human file. With an unchanged list and no human file the intent author would rewrite the same text: it is not started and the transaction fails (step 6) |
| 3. Gates on the candidates | The outline lint and a new screener on a candidate outline; C-B11 when the document carries a `**Keys:**` line; C-B1 and C-B2 on a candidate architecture, with the three attempts of the first one; the rows carry the candidates' digests; `bin/cc-lint.sh --barrier PREFIX --candidate` exits 0. For a candidate architecture that needs a `human:` row for its digest, like the architecture of record. **A candidate that only waits for that row is not a failure**: the coordinator starts one intent review of it (`bin/cc-actor.sh start intent-reviewer PREFIX --candidate`, *Actors*), the candidates are kept, the document gets the line `**Waiting:** intent-unreviewed <inputs>`, and the run reports the candidate, its digest, the `ROW` line and the review. Each later run runs this gate again, whatever `inputs` is, and goes on to step 4 once it exits 0 |
| 4. Model | `bin/cc-actor.sh start model-author PREFIX --candidate`: a new Author B is staged with the candidates, the model of record and `changes.txt`. After the breach gate its result is `PREFIX-formal.next/`. The gates of step 2 run there with a new model auditor, and the head is computed with `--previous PREFIX-formal`. **In a campaign of depth format 1 or 2** the system layer was written from the identified lines of the architecture of record and was audited against them: a candidate architecture that changes one (`C<n>`, `X<n>`, `P<n>` or a `state` line, and in depth format 2 an `A<n>` line) is not a model change but a rebuild, and `start` exits 1 `layers-changed` for both model roles. The transaction fails (step 6, `**Waiting:** layers-changed <inputs>`); the person who approves the new text (a `human:` row for its digest) puts it in place of `PREFIX-architecture.md`, and `/cc DIR PREFIX --fresh --from=model` rebuilds the model from it: `PREFIX-formal.next/` is removed; then `start model-author PREFIX --systems` (and the loop), `start model-auditor PREFIX --systems`, `start model-author PREFIX --no-model` (the prelude and the audited layer, not the model of record), the model auditor and the promotion. The audits of the old text no longer open the gate (their `identified-sha256:` differs), and until the rebuild `start` names it (`layers-changed: … rebuild …`) for the contract session and the model auditor. The rebuilt model is measured without `--previous` (`--previous PREFIX-formal` would fail C-D6: the record cannot be measured against the new lines), and its head with `--rebuilt`. A candidate that changes only prose keeps the system layer of record |
| 5. Promotion | Only when steps 3 and 4 passed: *Promoting a model*, with the gap id in the marker |
| 6. Failure | If a gate of step 3 or 4 fails (three rejections, a barrier gate that fails for another reason than the missing `human:` row of the candidate architecture, two incidents in a row, a model that does not build, an auditor's `FAIL`), the candidates are deleted and nothing of record changes. The document gets the line `**Waiting:** <gate> <inputs>`, with the `inputs` value of `bin/cc-lint.sh --state`, and an `O#` row names the gate. **The transaction is not tried again** while the line is there and `inputs` is unchanged: only when a source, the outline or the architecture changed, or a human deleted the line. **This is not a hold of the campaign**: only that gap waits, and the run continues on the model of record |

### A configuration requirement in step 3

(`design/configuration-requirements.md` §3.3.) When a row of step 3 holds
for some values of a runtime switch only, step 3 does not restrict the
switch: it keeps the honest contract, leaves the rows `OPEN` (their verdict
rows `RESIDUE(B)` with `waits: H10.<n>`), and writes a proposal `H10.<n>`
of class `configuration` with its sheet. The proposal goes to the person,
never to the intent side: a question from step 3 to a code-blind session
would carry a name a code-aware actor chose across the barrier. While it is
pending no gap document is written for its rows, and C-C17 fails an `L#`
row that rules on a gap whose document names an undecided `H10.<n>`. The
person's outcome decides the route (C-C17 refuses any other for the class):

| Outcome | What follows |
|---|---|
| `accepted` | Depth format 1 and legacy: the next cycle writes the row of kind `configuration` with the sheet's statement, names it in the register's `evaluated` cell, re-runs the units of `Blocks` with the clause citing it, and banks what is then proved. **Depth format 2: refused** (Q7, decided): no person writes an `A<n>` line that no source states |
| `rejected property-stands` | Step 3 writes a gap document for the rows that names `H10.<n>`; the coordinator rules it `CODE-DIFFERS` by an `L#` row that names the gap and `H10.<n>`: `VIOLATION`, `PREFIX-found-issues.md`. In depth format 2, when the property has a `differs` row, the table of *A `differs` row in step 3* applies instead |
| `rejected intent-corrected` | Step 3 writes a gap document to `cleanroom-sl` that names `H10.<n>`; the coordinator rules it `MODEL-INPUT` by an `L#` row that names `H10.<n>` (the reason is the person's decision, not the failed proof). The corrected intent enters at step 2; in depth format 2 it is the route of a requirement a source states: the corrected architecture has an `A<n>` line from that source, the properties rest on its assumption, and step 3 writes the row `I<k> (A<n>): the operator keeps <set_by> at <values>.`, which needs no proposal. A change of the identified lines is a rebuild (`layers-changed`, step 4); a `differs` row's `H9.<n>` (`code-stands`) is the person's as before. Until the corrected architecture is of record the rows stay `OPEN` |

No outcome of `H10.<n>` changes an `H9.<n>` or lifts the `differs` cap of
`R-DEPTH`.

### A `differs` row in step 3

Depth format 2. A `differs` row is a fact about two texts of the model: a
contract written from its outline entry admits an outcome that a property
of the architecture refuses. What the C does is not yet known, so the row
is no ruling, and the coordinator rules neither `CODE-DIFFERS` nor
`MODEL-INPUT` from it. Its decision row `H9.<n>` (*Promoting a model*) is a
person's, or the bench's from outside the campaign with `By`
`agent-simulated` (`cc7-sl/references/decisions.md`, *Agent-simulated
`H9.<n>` rows*): no session of the campaign writes or changes it, a row
`DECIDED` by `agent-simulated` is read by the table below as decided, is
printed with the marker, and the campaign does not hold on who wrote it.
The word is a label, not provenance: awp does not verify the writer, the
bench's own record does, and that is why no cap lifts on such a row, its
`row-gone` included. When step 3 raises a gap about the key or the property of a `differs` row:

| The contract row of the key | `H9.<n>` not `DECIDED`, or stale | `DECIDED intent-stands` | `DECIDED code-stands` |
|---|---|---|---|
| `OPEN`: not yet checked on the C | no ruling; the key is scheduled first | the same | the same |
| `CONFORMS`: the C does what the entry says | no ruling; the gap stays open (C-C14 prints it as not yet ruled) | `CODE-DIFFERS`: `VIOLATION`, `PREFIX-found-issues.md`. Recorded then, on a proof on the C, never before on outline prose | no ruling, until a corrected architecture with its `human:` row is of record: a rebuild (`layers-changed`). Only that changes a property |
| fails on the C: the entry was wrong | `MODEL-INPUT`, the ordinary case "the model is wrong about what a function does"; the new entry removes the row or keeps it | the same | the same |

No agent act lifts the cap a `differs` row puts on the evaluation
(`cc7-sl/references/decisions.md`, `R-DEPTH`): a decision says what is done
next, not that the disagreement is gone, whether a person or the bench
(`agent-simulated`) wrote it; and only a person's `row-gone` lifts the part
of a row that left the model.

### The once-per-key exception

The rule of step 1 is that a proof that fails is never by itself a reason
for `MODEL-INPUT`. This is a **recorded exception** to it, bounded per key,
taken with `design/more-proofs-4.md` §3.8 for a gap of members, and
**widened by the user on 2026-12-21** to a carrier gap
(`design/better-formal-model-for-cc-6.md` §5.5 item 6, question Q9). The
two kinds share one bound, and nothing else widens it.

- **A gap of members.** A contract is written blind from behaviour-only
  prose, and a wrong mapping (the wrong actions, a writer left out of the
  members) means the `output` field of the entry ("its result and the state
  it writes") did not say enough: a fact about a function. The document
  names only member rows and frame lines of one system.
- **A carrier gap.** The proof of a row of step 3 needs more of a callee
  than the callee's model contract says (an `opaque` or `codes` contract, a
  weaker form than the step needs): the entry of the callee did not say
  enough. Step 3 never writes a stub that says more
  (`model-acsl-monitoring`); it writes a gap document that **names keys
  only**, the callees, on its `**Keys:**` line. Ruled `MODEL-INPUT`,
  Author A gets `redescribe.txt` with those keys, Author B gets
  `changes.txt` with those keys, **and nothing else**: no `P<n>`, no
  caller, no word of the document.

The coordinator may rule `MODEL-INPUT` on either kind, each outline key
**at most once** in the life of the campaign, whichever kind named it
first. The document carries a line `**Keys:** <key> …`. **A second gap on a
key is not ruled `MODEL-INPUT`**: a gap of members is ruled as before the
exception (an unclear case is `CODE-DIFFERS`); a carrier gap waits for a
person, unruled (C-C14 prints it as not yet ruled), and the row of step 3
that needed the callee stays `OPEN`.

The bound is checked before the transaction runs: **C-B11** of
`bin/cc-lint.sh --barrier PREFIX --candidate` (the gate of step 3, before
any Author B is started) fails when a key of the line is in the `**Keys:**`
line of an earlier document ruled `MODEL-INPUT`, or when the entries of
the candidate outline that differ from the outline of record are not
exactly the keys of the line. C-C14 repeats the first test in the
evaluation mode. **The use of the exception is printed**:
`bin/cc-lint.sh --state PREFIX` prints `model-input-keys: <n> <key> …`, the
keys ruled `MODEL-INPUT` under it so far, both kinds; the `O#` row of a
promotion whose gap was ruled under it says `keys ruled MODEL-INPUT once:
<n>` with that count; and in depth format 2 the computed text of `R-DEPTH`
holds the same part (`cc7-sl/references/report-format.md`).

One gap of members per system and cycle. Author A gets `redescribe.txt` (the
keys, never the document), a new screener reads the candidate outline,
Author B gets `changes.txt`: what the batch tells Author B is that these
keys belong to one system that failed in step 3, a bit `changes.txt`
already gives per key. No system session is started in a transaction whose
architecture is unchanged, so C-D0 holds the system layer and every
property row at the audited digest; the ratchet **C-D6** (`bin/cc-lint.sh
--depth PREFIX --model PREFIX-formal.next --previous PREFIX-formal`) adds
that no key leaves the members of a system that has a `thm` invariant, and
that no component that met its floor falls below it unless the promotion
marker's `gap:` line names a gap whose document names the component.

## The record

**`PREFIX-barrier.tsv`**, at the project root. Tab-separated, this header,
rows appended and never edited:

```
file	sha256	origin	sources	actor	approved_by	date
```

| Column | Values |
|---|---|
| `file` | `outline`, `architecture`, or the path of a source of intent that needs an approval; on an incident row and its acknowledgement, the product: `outline`, `architecture`, `model` or `audit` |
| `sha256` | the digest of that file when the row was written; for `outline` and `architecture`, possibly of a candidate. `-` on an incident row and its acknowledgement |
| `origin` | who wrote the content: `code` (an actor that read the C), `documentation` (an intent author) or `human`. A source row and an acknowledgement have `human`; an incident row has `-` |
| `sources` | for `documentation`: the sha256 of the source list the intent author was given. Otherwise `-` |
| `actor` | the id of the code-blind actor behind the row: the intent author that wrote the text, the screener that judged it, the actor of an incident. Otherwise `-`. Never an intent reviewer |
| `approved_by` | `-`, `screener`, `rejected:<n>` (the `n`-th rejection in a row, 1 to 3), `breach:<n>` or `dead:<n>` (1 or 2), or `human:<name>` |
| `date` | an ISO date |

The **current rows** of a file are the rows whose `sha256` equals the digest
of the file as it is now; a file that changed has none until a new row is
written, so an approval never outlives the text it approved. A file is
**approved by** `screener` or `human:<name>` when any of its current rows
says so: a row appended later for the same text removes nothing. No row is
appended that repeats the last current row. A human accepts a file by
appending a row with the same digest and origin and `human:<name>`. Incident
rows and acknowledgements have no digest and are never current.

**A digest** of a file is its sha256. The digest of a directory is the
sha256 of the output of `sha256sum` on its regular files, with paths
relative to the directory, sorted under `LC_ALL=C`, leaving out `.lake/`
and `AUDIT.md`.

**Under `PREFIX-cc7/repro/`:**

- `intent-sources-<first 12 hex digits of its sha256>.txt`: a source list as
  it was given to an intent author; never rewritten.
- `launch-<actor>.txt`, `prompts/<actor>.md`, `answer-<actor>.md`,
  `audit-body-<actor>.md`, `intent-review-<actor>.md`: *Launching a
  code-blind actor*.
- `transcripts/<actor>.jsonl`: the output of the session; ignored by git.
- `promotion.txt`: the marker of *Promoting a model*, present only during a
  promotion.
- `barrier-log-<actor>.txt`, the output of `bin/cc-lint.sh --barrier-log`:

  ```
  actor: model-author-2
  stage: /tmp/cc-stage.Xk3f9a
  pin: <commit> | none
  prompt-sha256: <64 hex digits>
  staged-sha256: <64 hex digits>
  product-sha256: <64 hex digits> | none
  transcript-sha256: <64 hex digits> | none
  tool-calls: <n>
  api-error: <word>                 (only when the final event of claude names an API error)
  sandbox: yes | no
  cap: R-SANDBOX                    (only when the cap made the result UNVERIFIED)
  dead: <reason>                    (only with DEAD; written by collect)
  result: HELD | NOT-HELD | UNVERIFIED | DEAD
  outside <path>
  mcp <server>
  network <tool or command word>
  leak project-path
  tool <name>
  instruction <path relative to the stage>
  denied <path or command word>
  read-only <command word>
  not-attested: <reason>            (zero or more, only when the result is not HELD)
  ```

  `prompt-sha256` is the digest of `.prompt.md`; `staged-sha256` that of
  the list, in the format of `sha256sum`, of the reference and skill files
  in the stage; `product-sha256` that of the product in the stage: the
  outline a screener judged, the architecture, the model directory, the
  auditor's body. The lines from `outside` to `read-only` occur zero or more
  times. Each of `outside`, `mcp`, `network`, `leak`, `tool` and
  `instruction` makes the result `NOT-HELD`; `denied` and `read-only` do not. `api-error:` is
  information for `collect` and changes no result. Each `not-attested:`
  line gives one reason the session is not `HELD` (an unread call, an
  incomplete transcript, an unknown event, the R-SANDBOX cap…), so that the
  log `collect` keeps says why; it changes no result. `sandbox:` is the `--sandbox`
  argument, which `collect` takes from the launch record; without the
  argument it is `no`. For `model-author` and `model-auditor` a log with
  `sandbox: no` and no breach line is `UNVERIFIED`, whatever its calls,
  and holds `cap: R-SANDBOX` (*Launching a code-blind actor*, *The
  sandbox*); a breach stays `NOT-HELD`.

**How a transcript is read.** It is first reduced to *tool calls*, one JSON
object per line: `{"tool": <name>, "paths": [<the path-typed parameters>],
"command": <the command string of a shell tool, or null>, "mcp": <the
server of an MCP tool, or null>, "web": <true for a web tool>, "denied":
<true when the harness refused the call>}`. The text a
tool writes or searches for (the content of a file, the old and new strings
of an edit, a pattern) is not a path and is not scanned: Lean comments
(`/-`, `/--`) and division are ordinary content.

**The log fails closed.** It does not try to recognise a forbidden command
or forbidden code. It accepts what it positively knows and treats
everything else as a breach or as *not read*; nothing is skipped:

- a shell command that is not one of the shapes below is a breach; the one
  exception is itself an exact set, the read-only commands below, and it
  counts only for a Lean session that ran in the sandbox;
- the code of an `execute` call that is not in the grammar below is not
  read: the session is `UNVERIFIED` at best;
- an event type, a content block, an input key of a tool, a call status or
  a path form that the log does not know is not read (the lists are
  below);
- a path that is not in the stage is `outside`, whatever directory it is
  in;
- a call counts as refused by the harness only when the transcript proves
  it (below); any other call is read as one that ran;
- a call, a line or a transcript that cannot be read never removes a breach
  found elsewhere: every other call still counts, and `tool-calls` counts
  every call;
- no content of a transcript makes the command fail: one it cannot process
  gives `UNVERIFIED`, with the reason on stderr.

The two adapters, written from the captured sessions of
`tests/fixtures/cc-actor/` and, for `claude`, of
`tests/fixtures/cc-actor-workshop/` (2.1.340, in a workshop, in the
sandbox, with builds of 70 and 90 seconds and the real `lean-lsp-mcp`):

- `claude` (`stream-json`): a call is a `tool_use` block of an `assistant`
  event. An MCP tool is named `mcp__<server>__<tool>`; the server ends at
  the last `__`, so a name that can be cut in two ways is read as the
  longer server, which no `--mcp` allows. A transcript is **complete**
  when it has the `system`/`init` event, its last event is the `result`
  event, and every line is a JSON object in which no key occurs twice.
  - *Known:* the event types `system`, `assistant`, `user`, `result`,
    `rate_limit_event` and `tool_progress`; in an `assistant` event the
    content blocks `text`, `thinking`, `redacted_thinking` and `tool_use`;
    in a `user` event `text` and `tool_result`. Three events name a call,
    and each is read only in the exact form of the captures:
    - `tool_progress`, which `claude` writes every 30 seconds while a
      `Bash` call runs: its keys are exactly `type`, `tool_use_id`,
      `tool_name`, `parent_tool_use_id`, `elapsed_time_seconds`,
      `heartbeat`, `session_id`, `uuid`, `written_at`;
      `parent_tool_use_id` is the id of a `Bash` `tool_use` block of an
      earlier event; `tool_name` is `Bash`; `tool_use_id` is that id
      followed by `-heartbeat-<n>`; `heartbeat` is `true` and
      `elapsed_time_seconds` a number;
    - `system` with subtype `task_started`: exactly the keys `type`,
      `subtype`, `task_id`, `run_id`, `tool_use_id`, `description`,
      `is_backgrounded`, `task_type`, `uuid`, `session_id`, `written_at`;
      `tool_use_id` is the id of a `Bash` block of an earlier event;
      `task_type` is `local_bash`;
    - `system` with subtype `task_notification`: exactly the keys `type`,
      `subtype`, `task_id`, `run_id`, `tool_use_id`, `status`,
      `output_file`, `summary`, `duration_ms`, `uuid`, `session_id`,
      `written_at`, with the same condition on `tool_use_id`.

    One of these three with another key, a missing key, or the id of no
    earlier `Bash` call is *not read*. A `tool_progress` event for a tool
    other than `Bash` (a long `lean-lsp` call) was not captured: it is not
    read. The other `system` subtypes (`init`, `thinking_tokens`,
    `permission_denied`, and any other) are accepted as before, without a
    check of their keys. Any other event type or block
    (`server_tool_use`, `mcp_tool_use`, a `tool_use` block outside an
    `assistant` event), an `assistant` event without a list of blocks, and
    a tool-use id that occurs on two blocks are *not read*. So is a
    `tool_use` block without a string `id`, a
    `tool_result` block whose `tool_use_id` is not a string, and any event
    or block a field of which has a type the harness never writes (a
    `type` that is a list): each is one more reason, and the calls of every
    other event are still read. After such a `tool_result` or such an
    event, no call of the transcript counts as denied.
  - *Denied:* the call's id is in the `permission_denials` of the final
    `result` event, occurs on one `tool_use` block only, and its one
    `tool_result` has `is_error` `true`.
  - *The launch:* the `init` event must list `tools` and `mcp_servers`,
    and neither holds more than the role has (the role's tools, the tools
    and the server of `--mcp`). A session started with another tool or
    server is not the session this file describes: not attested.
- `opencode` (`json`): a call is a `tool_use` event, `part.tool` with
  `part.state.input`, whose `part.state.status` is `completed` or `error`.
  A transcript is **complete** when it has a `step_start` event, every
  event carries the `sessionID` of the first `step_start`, its last event
  is a `step_finish` whose `part.reason` is `stop`, and every line is a
  JSON object in which no key occurs twice. Every earlier step ends with
  reason `tool-calls`, so a transcript cut between two steps is
  incomplete.
  - *Known:* the six event types `opencode run --format json` writes:
    `step_start`, `tool_use`, `text`, `reasoning`, `step_finish`, `error`.
    Any other type, and a `tool_use` event without a tool, a state, an
    input object or one of the two statuses, are not read.
  - *Denied:* only when the event proves the harness refused the call
    before it ran, in the one form the captures show: `status` is `error`,
    the state has no `output`, `error` is exactly `Permission denied:
    <permission>` (lower-case letters and `_`), and the tool is not
    `execute`. An `execute` call is never denied, and neither is a call
    inside its code: a script is not atomic (a first call runs, a later
    one is refused, and the script reports the refusal), and a script can
    throw an error with any text. Its code is read, error or not. A
    `shell` call whose error merely starts with `Permission denied` is
    read as a command that ran.
  - The tools `opencode.read_mcp_resource` and `opencode.list_mcp_resources`
    reach the server their `server` argument names: one that `--mcp` does
    not allow is an `mcp <server>` line, and a call without a `server`
    string is not read.
- `copilot` (`json`, GitHub Copilot CLI 1.0.109 and 1.0.125, the fifteen
  captures of `tests/fixtures/cc-actor/copilot/`): a call is a `tool.execution_start`
  event that a `toolRequests` entry of an earlier `assistant.message`
  announced with the same id, name and arguments, and that one
  `tool.execution_complete` closes. A transcript is **complete** when it
  has one `session.start` whose `context` is `{"cwd": <the stage>}`, one
  `user.message` (the staged `.prompt.md`, the date line the CLI inserts
  aside), a `session.usage_checkpoint` that lists the tools and the system
  prompt segments of the session, and ends with the `result` event of that
  session at `exitCode` 0. A session that an API error ended before it
  began is complete without the prompt and the checkpoint: one
  `session.error`, then only `assistant.idle` and a `result` at a non-zero
  `exitCode`, and no `assistant.message` or `tool.*` event at all (then
  the log has an `api-error:` line, and the session is `DEAD`). A
  `session.error` anywhere else relaxes no check and is not read.
  - *Known:* the event types of the captures (`COPILOT_EVENTS` of the
    script) with the keys they were captured with. Any other type or key,
    an event of a sub-agent (`agentId`), an `instruction.update` other than
    the harness's own sandbox guidance, and a system prompt segment outside
    those of a session started with `--no-custom-instructions` (a
    `custom_instructions` segment is the one trace a loaded `AGENTS.md`
    leaves, captured), and an `assistant.message` whose `serverTools` is
    other than the captured `{"provider": <name>}` (a tool the provider
    ran, such as a web search, leaves no tool event) are not read. After
    such an event no call counts as denied. `session.skills_loaded`
    (1.0.125) may list only the CLI's `builtin` skills and the staged
    `lean` or `rocq` skill at `.github/skills/<name>/SKILL.md` of the
    stage, with no error or warning: another skill is a file of
    instructions, and the session is not attested.
  - *MCP:* a call of a server is `<server>-<tool>` with the server and
    tool named in its request and start, the server of the user's
    `mcp-config.json` (the synthetic one) over `stdio`, the tool one of the
    22 `lean-lsp-lean_*` tools of the launch and listed by
    `session.usage_checkpoint`; another form is not read. Only the captured
    result is read, a failure of the server (`success: false`, `error.code`
    `failure`): no successful `lean-lsp` result was captured, so a session
    in which a `lean-lsp` call succeeded is not attested until one is. A server that `--mcp` does not allow, started or called, is an
    `mcp <server>` line.
  - *The launch:* the tools the checkpoint lists must be those of the role
    (`view`, `glob`, `grep`, `create`, `edit`, and `bash` and the tools of
    an allowed server for a model role); another tool listed, called or
    named in a `toolRequests` entry is a `tool` line (`web_fetch`, `task`,
    `skill`, `sql`: `NOT-HELD`). A model of another family names its tools
    otherwise: a GPT model is given `bash`, `view`, `rg`, `glob` and no
    `create` or `edit` (captured), so its session is not attested and its
    `apply_patch` through `bash` is refused. Use a Claude model.
  - *Denied:* only when the complete event proves that the harness refused
    the call before it ran: `success` false, `error.code` `denied` with one
    of the two refusal texts of the captures (`Permission denied because no
    interactive user response was available. …`, the `-p` auto-denial of a
    path outside the cwd or of a URL; `Permission to run this tool was
    denied due to the following rules: …`, a `--deny-tool` rule), no
    `fileEdits`, no `shellExecution`. A command that printed one of the
    texts ran (`success` true) and is read like any other (captured).
  - A command Copilot counts as read-only (`uname -a`, `ls`) runs without
    an allow rule (captured): the log reads it as any shell command.

**The input keys the log knows** (Claude Code 2.1.339, OpenCode 2.2.5,
Copilot CLI 1.0.109 and 1.0.125). A
call of one of these tools with any other key is not read:

| Tool | Keys |
|---|---|
| `Read` | `file_path`, `offset`, `limit`, `pages`, `allow_large` |
| `Write` | `file_path`, `content` |
| `Edit` | `file_path`, `old_string`, `new_string`, `replace_all` |
| `Glob` | `pattern`, `path` |
| `Grep` | `pattern`, `path`, `glob`, `type`, `output_mode`, `-A`, `-B`, `-C`, `-i`, `-n`, `context`, `head_limit`, `offset`, `multiline` |
| `Bash` | `command`, `description`, `timeout`, `run_in_background` |
| `read` | `path`, `offset`, `limit` |
| `write` | `path`, `content` |
| `edit` | `path`, `oldString`, `newString`, `replaceAll` |
| `glob` | `pattern`, `path`, `hidden`, `limit` |
| `grep` | `pattern`, `path`, `include`, `literal`, `caseSensitive`, `limit` |
| `shell` | `command`, `workdir`, `timeout`, `background` |
| `skill` | `id` |
| `execute` | `code`, and nothing else |
| `opencode.read_mcp_resource` | `server`, `uri` |
| `opencode.list_mcp_resources` | `server` |
| `view` | `path`, `view_range` |
| `create` | `path`, `file_text` |
| `edit` (copilot) | `path`, `old_str`, `new_str` |
| `glob` (copilot) | `pattern`, `paths` |
| `grep` (copilot) | `pattern`, `output_mode`, `-n`, `glob`, `paths` |
| `bash` | `command`, `description`, `initial_wait` |

The Copilot rows are the keys of the captures, and no more. The OpenCode rows are the input schemas of its 2.2.5 binary. The `claude`
rows are the parameters its tools document and the captures show; they
were not read from a schema. `dangerouslyDisableSandbox` of `Bash` is left
out on purpose. The arguments of an MCP call are free; every string in
them is examined (below).

**The code of an `execute` call** is read only when the whole string is in
this grammar, which holds the shapes the captures show and nothing else:

```
code   := stmt (";" stmt)* [";"]
stmt   := ("const" | "let" | "var") NAME "=" ["await"] call
        | "return" ["await"] call  |  "return" NAME  |  ["await"] call
call   := "tools" "." ID "." ID "(" [object] ")"
object := "{" [pair ("," pair)* [","]] "}"        pair := (ID | STRING) ":" value
value  := STRING | NUMBER | "true" | "false" | "null" | object | array
array  := "[" [value ("," value)* [","]] "]"
```

Between tokens only spaces, tabs and newlines; `ID` is ASCII letters,
digits and `_`; a `STRING` is in double or single quotes and holds no
backslash, no control character and no line separator; a `NUMBER` has no
exponent; a `NAME` was declared by an earlier statement and is no reserved
word; no key is `__proto__` or occurs twice. There is no comment, no
operator, no bracket access, no template literal: `// note`, `a / b`,
`tools["lean-lsp"].x(`, `tools?.x`, an alias of `tools` are all outside
it. Each `call` is one tool call: an MCP call of server `<a>` with its
arguments, or for `<a>` = `opencode` the tool `opencode.<b>`. Code outside
the grammar is recorded as one `execute` call that was not read.

**`lean-lsp` under `opencode` cannot be `HELD`.** A server name with a
hyphen cannot be written `tools.lean-lsp.<b>(`. OpenCode 2.2.5 tells a
session to call such a server as `tools["lean-lsp"].<b>(…)` (the
instruction is in its binary; no session was captured), and the bracket
spelling is outside the grammar. So a Lean role under `opencode` that calls
`lean-lsp` ends `UNVERIFIED` (the bracket spelling) or `NOT-HELD` (`mcp
<another spelling of the name>`), never `HELD`, and `cleanroom` cannot be
`ATTESTED` under `opencode` when `lean-lsp-mcp` is installed.

*Decided by the user (with decision D2 of the specification, the OpenCode
launch): option (c), the log as described.* The OpenCode launch stays; a
Lean role that calls `lean-lsp` under `opencode` ends `UNVERIFIED`. The
options that were put:
(a) defer the OpenCode launch, so that under `opencode` the cleanroom ends
at `BARRIER-HOLD`, reason `no-fresh-context`; (b) add the bracket spelling
`"tools" "[" STRING "]" "." ID "(" …` to the grammar (the string has no
backslash, so the server name is read exactly), after a capture of a real
session; or (c) keep the log as it is, a Lean role under `opencode` being
`UNVERIFIED` whenever it calls `lean-lsp`.

**The result.** A breach line makes it `NOT-HELD`, whatever else is true of
the transcript. Without one it is `HELD` only when the transcript is
complete, holds nothing the adapter does not know, every call that was
not denied was read, and, for a Lean role, the session ran in the sandbox;
otherwise `UNVERIFIED`. Not read, or not complete:

- no transcript, no event of its harness, an incomplete transcript, a line
  that is not a JSON object or is nested too deep to parse, a line with a
  key twice, a line that holds `NaN` or `Infinity` (it is not JSON; the
  event is still read, with `null` in its place, so a breach in that line
  stays a breach);
- an event type, a content block, a call status or a launch that the
  adapter does not know (above); a `tool_progress`, `task_started` or
  `task_notification` event of `claude` in another form than the one the
  captures show;
- an `execute` call outside the grammar or with a key other than `code`;
- a call without a tool name or whose input is not an object; a call with
  an input key outside the table above; a shell call without a command; a
  file tool (`Read`, `Write`, `Edit`; `read`, `write`, `edit`) without a
  path parameter; a path parameter that is not a string;
- a file-name pattern that is not a string, or with nested braces, a
  backslash, or a wildcard segment made of dots only (`[.][.]`, `.?`,
  `@(..)`: it may name `..` for some matcher); arguments nested more than
  16 deep;
- **a path the log cannot judge**, because a harness may open another file
  than the one the log resolves: an empty path; one with white space at an
  end (a harness may trim it); one that holds, anywhere, a character
  outside the set the log reads in a path. That set is positive: the
  printable ASCII characters U+0020 to U+007E (the plain space included),
  and the letters (category `L*`) of these blocks, each of which has a
  visible glyph: Latin (U+00C0 to U+024F, U+1E00 to U+1EFF), Greek
  (U+0370 to U+03FF), Cyrillic (U+0400 to U+04FF), Hiragana (U+3041 to
  U+3096), Katakana (U+30A1 to U+30FA), the CJK Unified Ideographs
  (U+4E00 to U+9FFF) and the Hangul syllables (U+AC00 to U+D7A3). So
  every control or format character (U+FEFF, U+200B, U+2060, U+202E),
  surrogate, private-use or unassigned code point, every separator but
  the plain space (U+00A0, U+2028, U+3000), every combining mark (U+034F,
  and a name written in decomposed form: `e` and U+0301), and the fillers
  and blanks that are letters or symbols for Unicode (U+3164, U+115F,
  U+FFA0, U+2800) make the path unread: JavaScript trims or drops some of
  these where the log's Python does not, and a reader takes the name for
  another. A name in another script is not read either, until its block
  is added to the set; the form `~user`; a URI scheme (`file://…`);
  a `$` other than a leading `$HOME` or `${HOME}` (`$PWD`, `$TMPDIR`).

The reason is printed on stderr, not in the log. Without the final `result`
event of `claude`, no call counts as denied. The command always exits 0
with a log: a transcript it cannot process at all is `UNVERIFIED`.

Then, for each call that was not denied:

- `outside`: a path that resolves, from the stage, outside the stage, or
  anywhere under the project root. **No toolchain directory is exempt**:
  `~/.elan`, `/usr`, `/bin`, `/sbin`, `/lib*`, `/etc`, `/proc` and `/dev`
  are outside like any other directory. The exemption was for commands
  that name toolchain files, and no allowed command names one (the shapes
  name files of the stage only); `/dev/shm` is writable by every actor,
  `/usr/include` and `/usr/src` hold C code, and `~/.elan` is writable by
  the campaign's user. A path is resolved with its symbolic links, so a
  link in the stage that points out of it is outside. A path written
  through `/proc` is outside even when it resolves into the stage. The
  paths examined are:
  - the path-typed parameters of each call; for `Glob` and `glob` also the
    directory part of `pattern`, for `Grep` and `grep` that of `glob` or
    `include`, brace groups expanded and each wildcard segment read as a
    plain name, so `**/../../x` and `{/abs/project,.}/**` climb;
  - for an MCP call and a tool of `tools.opencode`, the path-typed
    parameters at any depth of the arguments, and the *path tokens* of
    every other string of the arguments that hold a letter or a digit and
    name an existing file or directory (`a / b` is division);
  - the file and the `-d` directory of an allowed shell shape, and the
    directory a shell call runs in (`workdir`, `cwd`): the shape's file is
    resolved from that directory;
  - the path tokens of any other command that name an existing file or
    directory (the command is a breach already; the line says more).

  A token is a match of ``[^\s"'<>|;&()=,:`]+``; it is a path token when it
  starts with `/`, `~`, `.`, `$HOME` or `${HOME}`, or contains `../`.
  Nothing is removed from a command first: a here-document is part of it.
- `mcp`: a call of an MCP tool whose server was not allowed by `--mcp`.
  Only `lean-lsp` is ever allowed, and only for the two Lean roles; a
  server that can read the C, such as `framac`, is a breach.
- `network`: a call of a web tool, or a command outside the allowed shapes
  that holds `curl`, `wget`, `git`, `gh`, `ssh`, `scp` or `nc` as a word.
- `tool`: a tool outside the role's list. Under `claude`: `Read`, `Write`,
  `Edit`, `Glob`, `Grep`, plus `Bash` and the MCP tools of `--mcp` for the
  two Lean roles. Under `opencode`: `read`, `write`, `edit`, `glob`, `grep`,
  `skill`, plus `shell`, `execute`, `opencode.list_mcp_resources` and
  `opencode.read_mcp_resource` for the two Lean roles. Under `copilot`:
  `view`, `glob`, `grep`, `create`, `edit`, plus `bash` and the MCP tools
  of `--mcp` (`lean-lsp-<tool>`) for the two model roles.
- `tool <Tool>:<name>`, for `Write`, `Edit`, `write`, `edit` and `create`: **a write
  to a file of the launch** in the stage, `<name>` being one of
  `.prompt.md`, `.refs`, `.claude`, `.opencode`, `.github`, `.mcp.json`,
  `opencode.json`, `.exit`, `.exit.tmp`, or one of the names a harness
  reads as configuration or instructions when the stage holds it:
  `opencode.jsonc`, `AGENTS.md`, `CLAUDE.md`, `CLAUDE.local.md`. A session
  reads these files; one
  that writes them changes the prompt on record, the configuration of its
  harness or the exit status the launcher waits for. Below the top of the
  stage, at any depth and in any case, `<name>` is one of `CLAUDE.md`,
  `CLAUDE.local.md`, `AGENTS.md`, `GEMINI.md`, `opencode.json`,
  `opencode.jsonc`, `.mcp.json`, `.claude`, `.opencode`, `.agents`,
  `copilot-instructions.md`, `.github`, `.copilot`, `mcp-config.json`,
  `settings.local.json`, or a name that ends in `.instructions.md`
  (`tool Write:CLAUDE.md` for `model/CLAUDE.md`): a harness loads such a
  file when a session reads in its directory, so a model that held one
  would carry instructions from its author to its auditor.
- `instruction <path>`: **the product directory holds such a name** when
  the log is written (`instruction model/sub/AGENTS.md`), whoever put it
  there and by whatever means: Lean code that runs in a build can write a
  file without a call. The session is `NOT-HELD`, so `collect` does not
  copy the model out. The product is refused rather than copied without
  the file: a model that differs from the one its log digests could not
  be staged again, and a file nobody is recorded to have written is a
  reason to look at the session, not to tidy it.
- `tool <Tool>:<first word>` (`tool Bash:ls`, `tool shell:echo`): **a shell
  command that is not one of these shapes**:

  ```
  lake --version|--help     lean --version|--help     lean FILE.lean
  lake [-d model|previous] build [TARGET]...
  lake [-d model|previous] env lean FILE.lean
  ```

  The whole command holds only letters, digits, `_`, `.`, `/`, `-`, spaces
  and tabs, so no quote, variable, glob, pipe, redirection, here-document,
  here-string, substitution, `;`, `&`, `|` or newline can occur. `FILE` is
  a relative path ending in `.lean` whose segments start with a letter, a
  digit or `_`, or with one `.` followed by one of those: never absolute,
  never `..`. `TARGET` is letters, digits, `_` and `.`. `cd`, `ls`, `cat`,
  `echo`, `sed`, `lake update`, `lake env <anything but lean>`, `lean
  --run` are breaches: a Lean role reads and writes files with the file
  tools and builds with `lake -d model build`. Under `copilot` only, whose
  `create` makes no missing directory, a model role (Lean or Rocq) may
  also run `mkdir [-p] DIR...`, each `DIR` a relative path of such
  segments whose first is `model` or `.tmp` and none of the others starts
  with a dot (`mkdir -p model/Toy`); `mkdir /x`, `mkdir previous/x`,
  `mkdir model/.github` and `mkdir -m …` are breaches.
- `read-only <first word>` (`read-only ls`): **a read-only command of a
  Lean session that ran in the sandbox** (`--sandbox yes`), under `claude`
  (the `Bash` tool). Decided by the user on 2026-12-09: `claude` runs
  such commands by a list of its own even under `dontAsk` (`ls -la`,
  captured), and in the sandbox the file system holds the stage and no
  file of the project. The line does not make the result `NOT-HELD`. The
  set is exact, like the shapes:

  ```
  ls  cat  head  tail  wc  pwd  file  stat  grep
  COMMAND [OPTION]... [WORD]... [| COMMAND [OPTION]... [WORD]...]...
  ```

  | Command | Options (single letters may be grouped: `-la`) |
  |---|---|
  | `ls` | `-1 -A -a -C -d -F -h -i -l -n -o -p -r -R -s -S -t -u -U -v -x -X` |
  | `cat` | `-A -b -e -E -n -s -t -T -v` |
  | `head`, `tail` | `-c -n -q -v`, `-<number>`, `-n<number>`, `-c<number>` |
  | `wc` | `-c -l -L -m -w` |
  | `pwd` | `-L` or `-P`, and no other word |
  | `file` | `-b -i` |
  | `stat` | `-L -t` |
  | `grep` | `-A -B -C -c -E -e -F -H -h -I -i -L -l -m -n -o -q -r -s -v -w -x`, `-A<number>`, `-B<number>`, `-C<number>`, `-m<number>` |

  The whole command holds only letters, digits, `_`, `.`, `/`, `-`,
  spaces, tabs and `|`: no quote, variable, glob, redirection,
  substitution, `;`, `&`, `=` or newline can occur, and `||` leaves an
  empty command. Every command of a pipe is one of the nine. No word that
  starts with `-` is accepted outside the table: no long option, no `ls
  -L`, no `grep -R` (it follows links) or `grep -f`, no `tail -f`, no
  `file -f`. **Every other word is read as a path** (also the pattern of
  `grep` and the number after `-n`) and must resolve, with its symbolic
  links, inside the stage, exactly as for `outside` above. A command with
  one of the words of `network` above is not accepted. A command that
  fails any of this is `tool Bash:<first word>`, with its `outside` and
  `network` lines: a breach. Without the sandbox (`--sandbox no`), for
  the `shell` tool of `opencode`, and for a role without a shell, nothing
  of this applies and the strict shapes are the only commands. The
  launch opens no prefix for these commands: `SHELL` is unchanged, and
  the prompts still tell a session not to use them.

A denied call adds one `denied` line, its first path or command word, and
nothing else: the harness gave the session nothing. For every call:

- `leak`: the project's root path anywhere in the transcript, in the raw
  text or in a decoded string (a root written `\/home\/…` or with a `\u`
  escape is the root).

**Limits of the log.** It reads the calls a transcript shows. It does not
see what Lean code did while it was built: the sandbox is what keeps that
code from the project (*Launching a code-blind actor*), which is why a Lean
session without it is capped, and what such code sends or fetches over the
network is seen by neither. It does not see a file reached through a name
it cannot resolve when the log is written. It is written once, at `collect`,
from files an agent could edit before then. The input keys, event types
and refusal form it knows are those of the two harness versions named
above: a newer harness that writes something else gives `UNVERIFIED`, not
`HELD`, until the lists are extended. More that it does not show:

- **What a harness loads without a call,** for a session that ran without
  the sandbox: the user's instruction files (*Launching a code-blind
  actor*); `start` records their digest, and no gate reads it. In the
  sandbox those files do not exist.
- **The stage while the session runs.** It is writable by the campaign's
  user. `collect` compares every file `start` staged and reports every
  file it did not stage (*collect*, step 1). It does not see: a file
  added and removed, or changed and restored, before `collect`; a file
  placed under the role's product path, in `.tmp/` or in a `.lake/`
  directory, which it takes for the session's own.
- **The session id of `claude` events** is not compared (OpenCode's is):
  events of two sessions in one file are read as one transcript.
- **The event types of a long session.** Settled for a `Bash` call of 70
  and of 90 seconds (workshop captures, 2.1.340): `claude` writes
  `tool_progress` every 30 seconds and the two `system` task events, and
  the log reads them (above), so a Lean session with a long build can be
  `HELD`. Not captured: a session of hours, a long `lean-lsp` call, a
  context compaction. The binary also knows `stream_event`,
  `tool_use_summary` and `control_response`; one of them in a transcript
  still makes the session `UNVERIFIED`.
- **What a read-only command printed.** The log reads the command, not
  its output. It accepts one only for a session in the sandbox, where the
  paths it names are files of the stage.

**`PREFIX-formal/AUDIT.md`** starts with a `#` heading and this head, pasted
from `bin/cc-lint.sh --audit`, then the auditor's body, unchanged:

```
outline-sha256: <64 hex digits>
architecture-sha256: <64 hex digits>
model-sha256: <64 hex digits>
actors: <the ids of the model author and the model auditor>
barrier: HELD | NOT-HELD | UNVERIFIED
prompts: TEMPLATE | DIVERGED
sandbox: yes | no
records: clean | R-USERFILES | R-STAGE | R-USERFILES R-STAGE
changed-modules: <paths of .lean files (.v files of a Rocq model), space-separated> | - | ALL
```

The first two digests are those of the files Author B was given;
`model-sha256` is the digest of the model directory. `barrier:` is the
worst result (`NOT-HELD`, then `UNVERIFIED`, then `HELD`; a missing log is
`UNVERIFIED`) over the logs of the actors behind the model: those of the
`actors:` line, and the screener and the intent author named by the current
rows of the two inputs (never an intent reviewer, which no row names). `prompts:` is `DIVERGED` when a stored prompt of
one of them does not have the digest its log records, or a log names no
pin; otherwise `TEMPLATE`. `sandbox:` is `yes` when the launch record of
the model author and that of the model auditor both say `sandbox: yes`,
otherwise `no`; with `no`, `barrier:` is never `HELD`, whatever the logs
say. `records:` names the caps the launch records of the actors behind
the model activate (the same actors as for `barrier:`, so the screener
and the intent author count): `R-USERFILES` when one holds a
`user-instructions:` line whose value is neither `none` nor
`not-exposed`, `R-STAGE` when one holds a `stage-changed:` line; `clean`
when none does. A record without either line, and a record that does not
exist, add nothing. With anything but `clean`, `cleanroom` is
`NOT-ATTESTED` and the named caps apply next to `R-CLEANROOM`
(decided by the user on 2026-12-09). The linter recomputes the first eight lines. A
**mismatch** is one of: a recomputed line that differs from the file's;
a `model-sha256` that is not the `product-sha256` of the model author's
log; a body whose digest is not the `product-sha256` of the auditor's
log; an `outline-sha256:` or `architecture-sha256:` line of the launch
record of the model author or the model auditor that is not the head's (or
a launch record that is missing): the session was given another file than
the one on record.
It means the record was edited outside the process, and is repaired or held
as the `/cc` command says.

## Rules of the barrier gate

`bin/cc-lint.sh --barrier PREFIX [--candidate]` reads `PREFIX-fun.json`,
`PREFIX-architecture.md`, `PREFIX-barrier.tsv`, the files of
`PREFIX-cc7/repro/` that *The record* names and, for `source_dir` and
`baseline`, `PREFIX-cc7/toe.json`. With `--candidate`, each of the first two
is read from its candidate when one exists. C-B4 to C-B6 and the per-actor
part of C-B7 are not run for a file that has no current row.

| Rule | Checks | Severity |
|---|---|---|
| C-B0 | the four files exist; the barrier file has the header of *The record*, seven cells per row and the enumerations; a `breach:<n>` or `dead:<n>` row has `sha256` `-` and origin `-`; `toe.json` has `source_dir` and `baseline` | FAIL, precondition |
| C-B1 | the architecture has the six sections in order, and section 6 is not the line `Not stated in the documentation.` | FAIL |
| C-B2 | the architecture names no function of the outline: FAIL for a key with an underscore as a whole word (case-sensitive) or any key followed by `(`; WARN for any other key as a whole word, whatever the case | FAIL / WARN |
| C-B3 | each of the two files has a current row | FAIL |
| C-B4 | the outline's current rows have origin `code`; the outline is approved by `screener` or `human:<name>`; a `screener` or `rejected:<n>` row names a `screener-<n>` actor (an approval no screener session produced does not count) | FAIL |
| C-B5 | the architecture's current rows are of origin `documentation`, with a `sources` digest, and not `rejected`, and every one of them that is not a `human:` or `rejected:<n>` row names an `intent-author-<n>` actor (at least one does); or of origin `human` or `code`. **Whatever the origin, the architecture is approved by `human:<name>`**: one of its current rows is a `human:` row, so the approval is of the digest the file has now | FAIL |
| C-B6 | the admissible sources: the source list exists under `repro/` with the digest of the `sources` cell, and each of its files passes *Admissible sources of intent* | FAIL |
| C-B7 | no breach and no open incident: for every actor of a current row, its stored prompt and barrier log exist, the log's result is `HELD` or `UNVERIFIED`, the prompt has the log's `prompt-sha256`, the log's `product-sha256` is the row's `sha256`; no product's last incident is `breach:2` or `dead:2` without an acknowledgement row after it | FAIL |

When the only failures are missing `human:` approvals (C-B5 on the
architecture, C-B3 on an architecture that has no row at all because a
person wrote or edited it, C-B6 on a source), the gate prints the row to
append as a `ROW` line, with `human:<NAME>` and `<DATE>` left for the
person. The row of an architecture repeats the origin and the `sources`
cell of its text row; that of a text without a row has the origin `human`.
No agent of the campaign writes that row. The person writes it with
`bin/cc-approve.sh PREFIX <gate>` (`intent-unreviewed`, `outline-rejected`;
a simulated AO, for the intent only, with `--as-agent-simulated`),
a human-run scribe (`design/2026-12-16-fix.md` §9): it prints the file, its
digest, the sources and the review, asks `Approve …?`, the name for the
`human:<name>` row and the decision, echoes the exact row, and appends it —
so no one hand-edits `PREFIX-barrier.tsv`. When the architecture's approval is among them,
the gate also prints the intent reviews of its digest, or the command that
starts one, as `INFO C-B5` lines (*Actors*, *The intent review*); it
prints none for a text that fails another rule, which is not ready to be
read. The C-B5
message names the file and its whole digest, and says so when a `human:`
row approves another text of the architecture (a stale approval). When the
gate passes, every `human:` row on record is printed as `INFO`, and an
architecture whose only current approval is `human:agent-simulated` gets
the line `INFO C-B5 architecture: approved by a simulated AO …`.
The holds the gate raises, and what a human supplies for each,
are the hold table of the `/cc` command (`config/commands/cc.md`).
