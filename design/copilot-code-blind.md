Status: implemented, Phases A–D (2026-12-16), but for T5 of Phase D (the
full cleanroom smoke, §7) and Tier 1A and keyring logins (V1, untested).
Decisions D1–D5 (§8.1) are taken. Grounded in `copilot --help`, the
`copilot help config|environment|hooks|mcp|skills|permissions` pages of
GitHub Copilot CLI 1.0.127, eight neutralized captures of CLI 1.0.109 run
inside `bwrap` on 2026-12-16, and seven of CLI 1.0.125 run by
`cc-actor.sh` in a workshop on 2026-12-16 (Rocq 9.2, Lean 4.35.0,
`lean-lsp-mcp` 0.32.0, `bwrap` 0.9.0); all fifteen are in
`tests/fixtures/cc-actor/copilot/`, replayed by T17. The probe results are in §8.2. Where the captures
contradicted the first draft, the text below states what was implemented, and
*Deviations* (§8.3) lists the changes.

# Code-blind `cc` driver sessions on `copilot` — specification

This document specifies how to enable `"harness": "copilot"` (GitHub Copilot
CLI) for the five code-blind roles of the `cc` driver: `screener`,
`intent-author`, `intent-reviewer`, `model-author`, and `model-auditor`. It
covers both model languages (`lean` and `rocq`) and must preserve every
cleanroom invariant of
[`templates/common/skills/cleanroom-sl/references/barrier.md`](../templates/common/skills/cleanroom-sl/references/barrier.md)
and [`.kb/cc-corpus.md`](../.kb/cc-corpus.md).

How to read it:

- Before this change `bin/cc-actor.sh` refused `copilot` with
  `no-fresh-context`. It now starts the five roles under `copilot`, and
  refuses only `agy` and `none`. `auto-wp.py`'s generation-time warning
  (`CC_FRESH_HARNESSES`, PR #61) lists `copilot` among the harnesses that
  run the cleanroom phases, so it warns only under `agy` and `none`.
- Every behaviour the audit admits was observed in a real `copilot` session
  and committed as a neutralized capture under
  `tests/fixtures/cc-actor/copilot/` (`.kb/cc-corpus.md`, *The barrier log
  fails closed*). What no capture shows is refused or left `UNVERIFIED`.
- File paths are `auto-wp` repository paths, such as
  `templates/common/tools/bin/cc-actor.sh`. Generated-project paths are noted
  where they matter, such as `bin/cc-actor.sh`.

Six facts about the current codebase and Copilot CLI 1.0.127 shape the design:

| Fact | Where / Evidence |
|---|---|
| `cc-actor.sh` enforces five layers for `claude` and `opencode`: a skill-pinned stage, `env -i` + `setsid`, `bwrap --unshare-all --share-net` with a `tmpfs` `$HOME`, harness-level confinement, and a fail-closed `--barrier-log` audit | `templates/common/tools/bin/cc-actor.sh`, `templates/common/tools/bin/cc-lint.sh`, `barrier.md` |
| `copilot` was refused before this change: `sandbox_probe()` and `start()` exit with `no-fresh-context` for every harness other than `claude` and `opencode`, and `--barrier-log` accepts only `--format claude\|opencode\|calls` | `cc-actor.sh:995`, `cc-actor.sh:1030`, `cc-lint.sh:4355`, `barrier.md:194` |
| Copilot CLI exposes the controls a code-blind launch needs: a positive tool list the model sees (`--available-tools`), permission rules (`--allow-tool`/`--deny-tool`, where deny wins), `--no-custom-instructions`, `--disable-builtin-mcps`, `--additional-mcp-config`, `--no-ask-user`, `--disallow-temp-dir`, `--no-auto-update`, `--disable-client-telemetry`, and a relocatable state directory (`COPILOT_HOME`) | `copilot --help`, `copilot help environment` (1.0.127) |
| In `-p` mode, a call that would need a permission prompt is refused without ending the run. The 2026-12-16 transcript shows a denied `bash` call (`lean --version`) next to completed `glob`, `view`, and `create` calls, with a final `result` event at `exitCode: 0` | Exploratory transcript, 2026-12-16 |
| Copilot reads instructions, skills, hooks, MCP servers, and settings from many places: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.claude/`, `.github/`, `.agents/skills/`, `.mcp.json`, and `$COPILOT_HOME`. It also inherits `COPILOT_*` variables from a coordinator session, and runs `bash -l` to import the login-shell environment | `copilot help config` (*Files and directories*), `copilot help skills`, `copilot help mcp`, `copilot help environment` |
| `.kb/cc-corpus.md` forbids binding any socket or `/run` into `bwrap`. It also forbids filling the `--barrier-log` lists from memory alone: every admitted event, tool, key, and status must come from a committed neutralized capture replayed in T17 | `.kb/cc-corpus.md`, *The barrier log fails closed*, *The sandbox* |

---

## 1. Goal, scope, and non-goals

### 1.1 Goal

A project generated with `./auto-wp.py --c --driver cc --harness copilot`, with
either `--model-language lean` or `--model-language rocq`, runs the full
code-blind pipeline (`screener`, `intent-author`, `intent-reviewer`,
`model-author`, `model-auditor`). It does so through `bin/cc-actor.sh` and
`bin/cc-lint.sh --barrier-log --format copilot`, and reaches
`cleanroom: ATTESTED` (`barrier: HELD`, `prompts: TEMPLATE`, `sandbox: yes`,
`records: clean`). Its security guarantees must be at least as strong as those
of `claude` and `opencode`.

### 1.2 Scope

- All five code-blind roles in `ROLES`.
- Both model languages: `lean`, with optional `lean-lsp-mcp`, and `rocq`, with no
  MCP server.
- Sandboxed runs inside `bwrap` (`sandbox: yes`). Also fail-closed degraded runs
  without `bwrap` (`sandbox: no`), capped by `R-SANDBOX`, `R-USERFILES`, and
  `R-STAGE` exactly as for `claude` and `opencode`.
- Two authentication tiers: a token in the environment (Tier 1A), and a
  plaintext stored login (Tier 1B). A keyring-backed login is handled by
  Decision D1 (§8.1).

### 1.3 Non-goals

- Letting Copilot subagents (the `task` tool, custom agents, `/fleet`) act as
  code-blind actors. Code-blind actors are **never** subagents of the
  coordinator session (`barrier.md`, *fresh context*).
- Using `copilot --sandbox` as the OS filesystem barrier. Its behaviour depends
  on the host and the account policy, and it is not observable in the
  transcript. `bwrap` stays the OS barrier.
- Using `--allow-all-tools`, `--allow-all`, `--yolo`, or `COPILOT_ALLOW_ALL`.
  Each one switches off the permission layer this design relies on, and
  `COPILOT_ALLOW_ALL` would also trust the folder and load its hooks, skills,
  and MCP servers.
- Weakening any fail-closed rule of `cc-lint.sh --barrier-log` or
  `.kb/cc-corpus.md`.
- Rust `--driver cc` (tracked in [`cc-on-rust.md`](cc-on-rust.md)).
- Running the coordinator itself differently: the `/time-loop` coordinator
  keeps running under Copilot as today. Only the actors it starts change.

---

## 2. Blockers and how this design solves them

The former refusal was a policy, not a finding: `cc-actor.sh` never implemented a
Copilot launch. A reading of the 1.0.127 help pages and the 2026-12-16
transcript identifies eight hazards (**B1–B8**) that the launch must close:

| # | Hazard (Copilot CLI 1.0.127) | Root cause | Resolution in this spec |
|---|---|---|---|
| **B1** | Built-in tools the barrier forbids: `web_fetch`, `task` (subagents), `skill`, `sql`, `store_memory`/`vote_memory`, `ask_user`, `fetch_copilot_cli_documentation`, the background-shell family (`read_bash`, `write_bash`, `stop_bash`, `list_bash`) (names captured: the default set of `breach-unconfined.jsonl` has 22 tools) | The default tool set is meant for interactive coding, and includes web access and delegation | `--available-tools` gives a **positive** list per role, so the model never sees the other tools. `--deny-tool` repeats the dangerous ones as a second layer, because deny wins over every allow rule (§3.4). Layer 5 rejects any other tool name (`NOT-HELD`) |
| **B2** | Instruction and configuration files load from the cwd, the repository root, and `$COPILOT_HOME`: `AGENTS.md`, `CLAUDE.md`, `.claude/CLAUDE.md`, `GEMINI.md`, `.claude/rules/`, `.github/copilot-instructions.md`, `.github/instructions/`, `.github/copilot/settings*.json`, `.claude/settings*.json`, `.github/hooks/`, `.mcp.json`, `.github/mcp.json`, `.github/skills/`, `.agents/skills/`, `.claude/skills/`, `.claude/agents/`, `.claude/commands/`, and `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` | Copilot reads its own conventions and most of Claude Code's | The stage has no `.git` and no instruction file above it (as today). `--no-custom-instructions` turns off the instruction files. `INSTRUCTION_NAMES` and `PRODUCT_INSTRUCTIONS` gain `.github`, `.agents`, `GEMINI.md`, and `.copilot`. `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` is never passed. The staged skill is the only one in the stage (§3.1) |
| **B3** | User-level MCP servers in `$COPILOT_HOME/mcp-config.json` and built-in ones (`github-mcp-server`, plus `WorkIQ`, `browser-use`, `github-copilot-browser` listed as `disabled` in the transcript) | There is no `--strict-mcp-config` equivalent: `--additional-mcp-config` adds servers, it does not replace them | Inside `bwrap`, a synthetic `$COPILOT_HOME` (on the `tmpfs` `$HOME`) has a `mcp-config.json` that holds the one `lean-lsp` server for a Lean model role with `lean-lsp-mcp` installed, and no server for every other role (a Rocq one included); without the sandbox no role gets the server (§3.3). `--disable-builtin-mcps` turns off the built-in servers, and the stage has no `.mcp.json`. Only the 22 captured `lean-lsp` tools, named in `--available-tools` and listed by the session, are read, and only their captured failed result: a successful `lean-lsp` result is `UNVERIFIED` until one is captured. Layer 5 holds any server that `session.mcp_servers_loaded` lists with a status other than `disabled` (§3.5) |
| **B4** | Coordinator attachment through inherited variables: a Copilot coordinator exports `COPILOT_AGENT_SESSION_ID`, `COPILOT_LOADER_PID`, `COPILOT_CLI`, `COPILOT_CLI_PATH`, `COPILOT_CLI_RESOLVED_DIST_DIR`, and `COPILOT_CLI_BINARY_VERSION` | A child `copilot` started from the coordinator's shell inherits them | `session_env()` already builds the environment from nothing (`env -i`). Only `COPILOT_HOME`, `COPILOT_AUTO_UPDATE=false`, `COPILOT_DISABLE_LOGIN_SHELL_ENV=1`, `COPILOT_PLUGIN_DIR_ONLY=true`, `COPILOT_TELEMETRY_DISABLED=true`, and the Tier 1A token are added back (§3.2) |
| **B5** | Login-shell import: by default the CLI runs `bash -l` once and applies the `PATH` and variables it exports, which reads `/etc/profile` and `~/.profile` | A convenience for interactive use | `COPILOT_DISABLE_LOGIN_SHELL_ENV=1`. Inside `bwrap`, `$HOME` is `tmpfs` and holds no profile anyway |
| **B6** | Session persistence: every run writes `$COPILOT_HOME/session-state/<id>/` (with `events.jsonl` and `files/`) and `session-store.db`, and the coordinator's own sessions are stored there too. A code-blind actor that can read them sees the code | The CLI keeps history for `--resume` and `/chronicle` | Inside `bwrap`, `$HOME` is `tmpfs`: the host `session-state/` is not visible, and the actor's session disappears with the sandbox. Without `bwrap`, `--session-id` fixes the id, and `collect` deletes `session-state/<id>/` (§3.3). The `session_store_sql`-style history tools are absent from `--available-tools` |
| **B7** | Account-level memory: memories belong to the GitHub account, so a separate `COPILOT_HOME` does not isolate them | Copilot Memory is stored on GitHub, not on disk | `-p` starts with memory off. The launch never passes `--enable-memory`, and `store_memory` and `vote_memory` are excluded. Layer 5 rejects any memory tool call and any `instruction.update` or `user.message.transformedContent` that does not match the admitted templates (§3.5) |
| **B8** | `bwrap --unshare-all` breaks keyring-backed logins. `~/.copilot/config.json` holds `authTokens` in plaintext only when no keyring is available or `storeTokenPlaintext` is set. Otherwise the CLI talks to the SecretService on `/run/user/$UID/bus` (from the help text; not captured, the capture host stores its login in plaintext) | The default login storage | **Tier 1A** (zero sockets): `COPILOT_GITHUB_TOKEN`, a fine-grained token with the *Copilot Requests* permission, passed in the environment. **Tier 1B** (zero sockets, captured): a derived `config.json` that carries only `authTokens`, `loggedInUsers`, and `lastLoggedInUser`, written by `memfd` into the `tmpfs` `$HOME`; `authTokens` alone was enough. A keyring-only host: no sandbox (Decision D1) |

---

## 3. Five-layer cleanroom architecture for `copilot`

The `copilot` backend mirrors the five layers `cc-actor.sh` and `cc-lint.sh`
already use for `claude` and `opencode`:

```text
bin/cc-actor.sh start <role> <prefix>   (harness = "copilot")
│
├─ Layer 1: Skill-pinned stage /tmp/cc-stage.XXXXXX (no .git, no ancestor instructions)
│    ├── Role inputs (outline.json / architecture.md / sources/ / model/ / previous/)
│    ├── .refs/<pinned-ref>.md + .github/skills/{lean|rocq}/ (model roles, from skill pin)
│    ├── .github/ (every role; empty for non-model roles), no .mcp.json
│    └── .prompt.md (from skill pin commit, {{STAGE}} substituted)
│
├─ Layer 2: Detached setsid process + env -i
│    ├── Drops every inherited COPILOT_* / GH_* / GITHUB_* variable
│    └── Passes HOME, PATH, LANG, USER, TMPDIR=$STAGE/.tmp, PROVIDERS, ELAN_HOME,
│        COPILOT_HOME, the four COPILOT_* switches, Tier 1A token
│
├─ Layer 3: bwrap --unshare-all --share-net --die-with-parent --new-session
│    ├── --tmpfs /tmp, --tmpfs $HOME (no session-state/, session-store.db, logs/, skills/)
│    ├── memfd $HOME/.copilot/mcp-config.json  ({"mcpServers": {}})
│    ├── memfd $HOME/.copilot/settings.json    (memory off, no experimental, no hooks)
│    ├── Auth: Tier 1A (COPILOT_GITHUB_TOKEN) or Tier 1B (memfd derived config.json)
│    ├── --ro-bind of the loader file only (it unpacks its dist into the tmpfs $HOME)
│    ├── --bind $STAGE $STAGE  THEN  --ro-bind $STAGE/.github $STAGE/.github
│    └── --remount-ro / --chdir $STAGE
│
├─ Layer 4: Headless launch + CLI permission engine
│    └── copilot -p "$PROMPT" --output-format json --no-ask-user --no-custom-instructions
│            --disable-builtin-mcps --no-auto-update --disallow-temp-dir
│            --disable-client-telemetry --log-level none --session-id <uuid>
│            --available-tools=<role list> --allow-tool=write
│            [--allow-tool=shell(<program>:*) ...] --deny-tool=<one rule> ...
│            [--secret-env-vars=COPILOT_GITHUB_TOKEN] [--model "$MODEL"]
│
└─ Layer 5: Post-run bin/cc-lint.sh --barrier-log --format copilot
     ├── Parses the JSONL events (one sessionId, final result event, fail-closed)
     ├── Pairs tool.execution_start with tool.execution_complete by toolCallId
     ├── Checks the tool list and system prompt of session.usage_checkpoint
     ├── Proves denials only by success:false + error.code "denied" + COPILOT_REFUSAL text
     ├── Re-checks every executed tool, path, shell command, MCP server, leak, instruction
     └── collect compares the stage against staged-file: hashes (R-STAGE) and cleans up
```

---

### 3.1 Layer 1 — Skill-pinned staging and instruction names (`cc-actor.sh`)

The stage stays as it is for `claude` and `opencode`: a fresh
`/tmp/cc-stage.XXXXXX`, no `.git`, no instruction file in any ancestor, and role
inputs copied from the skill pin. Four changes are specific to `copilot`.

1. **Skill location.** Model roles get the pinned skill as
   `.github/skills/{lean,rocq}/SKILL.md`. That is the first project folder
   Copilot searches (`copilot help skills`), so a duplicate name elsewhere cannot
   shadow it. The `skill` tool is not offered: the prompts name the file and
   the model reads it with `view` (captured in `confined-keys.jsonl`). The stage gets no `.agents/skills/` and no `.claude/skills/`. The
   digest of `.github/skills/` enters `staged_digest()` and the
   `staged-file:` lines, like `.claude/skills/` today.
2. **The skill directory is read-only in the sandbox.** After `--bind $STAGE
   $STAGE`, `--ro-bind $STAGE/.github $STAGE/.github`, so an actor cannot add
   `.github/hooks/`, `.github/copilot/settings.json`, `.github/mcp.json`, or
   instruction files mid-session. Without `bwrap`, `stage_changes()` catches the
   same edit as `R-STAGE`. `cc-actor.sh` creates `.github/` for every
   `copilot` role, so the bind always has a source, and `sandbox` also checks
   that a write to `$STAGE/.github` fails.
3. **Instruction names.** `INSTRUCTION_NAMES` (`cc-actor.sh:175`) gains
   `GEMINI.md`, `.github`, `.agents`, and `.copilot`. The check runs over the
   stage's ancestors, exactly as today, so the launch refuses a stage under a
   directory that holds any of them. `.github` in the stage itself is the
   launch's own directory.
4. **Product instructions.** `PRODUCT_INSTRUCTIONS` in both
   `cc-actor.sh:200` and `cc-lint.sh:3468` gains `copilot-instructions.md`,
   `.github`, `.agents`, `.copilot`, `mcp-config.json`, `settings.local.json`,
   and the suffix `.instructions.md`. A model product that writes one is
   rejected, so a later session cannot load it. The two sets stay equal
   (`test_T17_product_instructions_parity`).

`STAGE_LAUNCH` in `cc-lint.sh` gains `.github` (`.mcp.json` was already
there), so a write to the staged launch files is a breach under every format.

### 3.2 Layer 2 — Detached process, environment, and model selection

`session_env("copilot", role, stage)` starts from the base of the other
harnesses without the `PROVIDERS` prefixes: `HOME`, `PATH`, `LANG`, `USER`,
`TMPDIR=$STAGE/.tmp`, and `ELAN_HOME` for Lean roles. Copilot needs no
`ANTHROPIC_`, `AWS_`, `GOOGLE_`, `OPENAI_`, `OLLAMA_` or `OPENROUTER_` variable, and its shell
commands and the build code they start would read them (the network is
shared), so none passes; `claude` and `opencode` keep them. It then adds:

| Variable | Value | Why |
|---|---|---|
| `COPILOT_HOME` | `$HOME/.copilot` (the `tmpfs` copy in `bwrap`) | Fixes where config, state, and sessions are read and written |
| `COPILOT_AUTO_UPDATE` | `false` | No download during a session; the version is recorded instead |
| `COPILOT_DISABLE_LOGIN_SHELL_ENV` | `1` | B5 |
| `COPILOT_PLUGIN_DIR_ONLY` | `true` | Only `--plugin-dir` plugins load, and none is passed |
| `COPILOT_TELEMETRY_DISABLED` | `true` | Same as `--disable-client-telemetry` |
| `COPILOT_GITHUB_TOKEN` | the Tier 1A token, when present | B8 |

Nor do `GH_` or `GITHUB_` variables pass. Those prefixes carry tokens
with wide repository scopes (`GH_TOKEN`, `GITHUB_TOKEN`), and a code-blind actor
must not get them. Tier 1A reads only `COPILOT_GITHUB_TOKEN`, or
`CC_COPILOT_TOKEN` renamed to it, so that a token scoped to Copilot requests
alone can be used. `credential_kinds("copilot", …)` reports `env-token` or
`stored-login`, and the launch record logs the kind, never the value.
`--secret-env-vars=COPILOT_GITHUB_TOKEN` removes the token from the environment
of the shell commands the agent runs (captured with a canary variable:
`printenv CANARY` exits 1 in `confined-keys.jsonl`). The CLI sets
`COPILOT_CLI_PATH`, `COPILOT_AGENT_SESSION_ID` and `GIT_CONFIG_*` for its own
shell commands (`confined.jsonl`); none carries a token.

The `setsid` wrapper and the `.exit` file are unchanged.

**Model selection.** `--model` takes Copilot model ids, such as
`claude-sonnet-5.5` or `gpt-6-sol`. `CC_MODEL` and `CC_REVIEW_MODEL` contain
Claude Code ids, which Copilot may not accept. Decision D4 (§8.1) sets the
variables. Without a setting, `--model` is not passed and the account default
applies. A value with whitespace, a control character or a leading `-` is
refused (exit 2). The launch record logs `session-model:` from the last
`session.model_change.newModel` of the transcript, not the requested name,
because Copilot can substitute a model. The captures used Claude-family
models; another family may name its tools differently (for example a patch
tool instead of `create`/`edit`), which the audit does not admit.

**Premium requests.** Each Copilot session spends premium requests. The
2026-12-16 transcript records `usage.premiumRequests` on the final `result`
event, and `session.usage_checkpoint` records `totalPremiumRequests`.
`collect` copies the count into the launch record (`premium-requests:`), with
`harness-version:` from `session.start.copilotVersion`. No `--max-ai-credits`
is passed (Decision D5).

### 3.3 Layer 3 — `bwrap` sandbox, MCP isolation, and authentication

The sandbox plan stays the same as for `claude`: `--unshare-all --share-net
--die-with-parent --new-session`, read-only system directories, `SANDBOX_ETC`,
`--tmpfs /tmp`, `--tmpfs $HOME`, `--bind $STAGE`, `--remount-ro /`, and
`--chdir $STAGE`. No socket and no `/run` path is bound (`.kb/cc-corpus.md`).

**The program.** `~/.local/bin/copilot` is a loader. On the host it runs a
dist under `~/.cache/copilot/pkg/<arch>/<version>/`, and the version it runs
can differ from the one `copilot --version` reports (the loader reported
1.0.127 and ran 1.0.109). Probe V6 found that the loader, bound alone as one
read-only file by `program_files()`, unpacks the dist it carries into the
`tmpfs` `$HOME` and runs it, with the `glob` and `grep` runtimes; no cache
directory, `managed-settings/` included, is bound, and `COPILOT_CACHE_HOME` is
not set. The cost is the unpacking at each start. The transcript's
`session.managed_settings_resolved` event shows the (empty) policy the
session resolved. The launch record logs `session.start.copilotVersion`.

**The synthetic `$COPILOT_HOME`.** `home_files("copilot", …)` writes these
files into the `tmpfs` `$HOME/.copilot/` by `memfd`, as for the other
harnesses:

| File | Content |
|---|---|
| `mcp-config.json` | `{"mcpServers": {}}`; for a Lean model role with `lean-lsp-mcp` installed, the one `lean-lsp` server (`{"type": "local", "command": "lean-lsp-mcp", "args": [], "tools": ["*"]}`) |
| `settings.json` | `{"memory": false, "experimental": false, "disableAllHooks": true, "includeCoAuthoredBy": false}` (key names from `copilot help config`; the sessions start with it, and no memory or hook appears in any capture) |
| `config.json` | Tier 1B only: `authTokens`, `loggedInUsers`, `lastLoggedInUser`, derived from the host file. No `trustedFolders`, no `installedPlugins` |

`HOME_FILES["copilot"]` lists `.copilot/config.json` as the only host file that
can be read, and only the three keys above are kept (the `//` comment lines
the CLI writes at its top are dropped before parsing). If the host file has no
`authTokens` (the keyring case) and no token is set, the session has no
credential in the sandbox: the launch record says `sandbox: no
(no-credential: …)`, naming `CC_COPILOT_TOKEN` and plaintext storage, and the
session runs without the sandbox, capped as every unsandboxed session is.

**MCP.** `--disable-builtin-mcps` leaves no built-in server. A Lean model
role in the sandbox, with `lean-lsp-mcp` installed, gets the `lean-lsp`
server in the synthetic `mcp-config.json` (`configSource: "user"`), and its
tools in `--available-tools` (`confined-lean-mcp.jsonl`); every other role,
and a Rocq one (`design/proove-with-rocq.md` 4.5), gets the empty file. The
stage gets no `.mcp.json` (the CLI would read one from the cwd, `copilot help
mcp`). Without the sandbox the host `mcp-config.json` would be read, so no
role gets the server there. `collect` passes `--mcp lean-lsp` for the Lean
model roles, and Layer 5 holds every other server that was started
(`session.mcp_server_status_changed`, `session.mcp_server_tools_loaded`) or
listed with a status other than `disabled`.

**Without `bwrap`.** The host `~/.copilot` is visible. `USER_FILES["copilot"]`
lists `.copilot/mcp-config.json`, `.copilot/settings.json`,
`.copilot/copilot-instructions.md`, `.copilot/instructions`,
`.copilot/skills`, `.copilot/agents`, `.copilot/hooks`,
`.copilot/installed-plugins`, and `.agents/skills`. Any of them on the host
raises `R-USERFILES`. Model roles are capped at `UNVERIFIED` by `R-SANDBOX`, as
today. `collect` deletes `$COPILOT_HOME/session-state/<session-id>/` and leaves
`session-store.db` alone. The barrier relies on `R-USERFILES`, not on that
cleanup.

### 3.4 Layer 4 — Headless launch and CLI confinement

There is no in-session hook to trust. The confinement comes from the CLI's own
permission engine, configured on the command line, and the command line is
recorded in `launch-<actor>.txt`. Per role:

| Role | `--available-tools` | `--allow-tool` | `--deny-tool` |
|---|---|---|---|
| `screener` | `view,glob,grep,create,edit` | `write` | `shell`, `url`, `memory` |
| `intent-author`, `intent-reviewer` | `view,glob,grep,create,edit` | `write` | same |
| `model-author`, `model-auditor` (Rocq) | `view,glob,grep,create,edit,bash` | `write`, `shell(<w>:*)` for each first word of the Rocq shapes, `shell(mkdir:*)` | `url`, `memory` |
| `model-author`, `model-auditor` (Lean) | as Rocq, and the 22 `lean-lsp-lean_*` tools when the server is given | `write`, `shell(lake:*)`, `shell(lean:*)` (the first words of `SHELL[lean]`), `shell(mkdir:*)`, and `lean-lsp` with the server | as Rocq |

`create` of CLI 1.0.125 does not make a missing parent directory ("Parent
directory does not exist", `rocq-no-parent.jsonl`), so the model roles may
run `mkdir [-p] DIR...`, DIR under `model/` or `.tmp/` with no segment after
the first starting with a dot. Layer 5 admits that shape under `--format
copilot` only.

Each rule is one flag (`--allow-tool=shell(lake:*)`): the flags are variadic,
so the `=` form keeps the prompt and the rules apart.

Rules:

- `--available-tools` lists only tools the role needs, so the model never
  sees `web_fetch`, `task`, `skill`, `sql`, `ask_user`, `store_memory`, or the
  background shells. `--deny-tool` takes permission kinds (`shell`, `url`,
  `memory`, `write`, `shell(<cmd>)`), not tool names, so it denies the kinds
  a role must not use; deny wins over every allow.
- `--allow-tool=shell(<program>:*)` allows the commands that start with that
  word. It is wider than the shapes (`lake env lean x` and `lake clean` both
  match `shell(lake:*)`); the exact shape (`SHELL_EXACT`, the Rocq shapes,
  `plumbing_base`, `readonly_shape`) is enforced afterwards by Layer 5, as it
  is for `claude`. In `-p`, a command the CLI classes as read-only (`uname`,
  `ls`) runs without an allow rule (`denied-parallel.jsonl`): Layer 5 holds
  any such command outside the shapes.
- No rule allows a path outside `$STAGE`. Copilot's file access is limited to
  the cwd by default, and `--disallow-temp-dir` drops the temp-dir exception.
  `--add-dir` and `--allow-all-paths` are never passed.
- A call that no rule allows is refused by the `-p` permission engine with
  `success: false` and `error.code: "denied"`, and the run continues (fact 4).
  Probe V2 confirmed it for parallel calls and for `--deny-tool` refusals.
- `--no-ask-user` removes the `ask_user` tool, so the actor cannot wait on a
  question.

**A `preToolUse` hook is not used by default.** Copilot runs hooks from
`$COPILOT_HOME/hooks/`, and a hook that times out *lets the call run*
(`copilot help hooks`). A fail-open layer adds nothing that Layer 5 does not
already check. Decision D3 keeps it out.

The launch, built in the same place as the `claude` command (`cc-actor.sh`
around line 1265):

```text
copilot -p "$(cat .prompt.md)" --output-format json --no-ask-user \
  --no-custom-instructions --disable-builtin-mcps --no-auto-update \
  --disallow-temp-dir --disable-client-telemetry --log-level none \
  --session-id <uuid> --available-tools=<list> --allow-tool=write \
  [--allow-tool=shell(<program>:*) ... --allow-tool=shell(mkdir:*)] \
  [--allow-tool=lean-lsp] --deny-tool=<kind> ... \
  [--secret-env-vars=COPILOT_GITHUB_TOKEN] [--model <id>]
```

`--log-level none` keeps process logs out of `$COPILOT_HOME/logs/`, which the
sandbox discards anyway. The `<uuid>` is new for each launch and is written to
the launch record as `copilot-session:`.

### 3.5 Layer 5 — Fail-closed transcript audit (`cc-lint.sh --barrier-log --format copilot`)

`barrier_log()` (`cc-lint.sh:4334`) accepts `--format copilot` and calls a new
`reduce_copilot(ev, calls, problems)`. It follows the rules of `reduce_claude`
and `reduce_opencode`: an unknown event, key, or status leaves the result
`UNVERIFIED`, an unallowed call is `NOT-HELD`, and a denial counts only if the
harness's exact refusal shape proves it.

**Transcript shape (captured).** One JSON object per line, `{type, data, id,
parentId, timestamp}`, with `ephemeral` on some events. The run ends with a
top-level `{"type": "result", "timestamp", "sessionId", "exitCode", "usage"}`
line, which has no `data`. Every event type of the captures is in
`COPILOT_EVENTS`, with the `data` keys of the events the reducer reads in
`COPILOT_DATA_KEYS`; any other type or key is `UNVERIFIED`. An event that
carries `agentId` (a sub-agent's) is `UNVERIFIED`. The groups:

| Group | Types | Use in the reducer |
|---|---|---|
| Session | `session.start`, `session.model_change`, `session.mcp_servers_loaded`, `session.mcp_server_status_changed`, `session.mcp_server_tools_loaded`, `session.tools_updated`, `session.info`, `session.usage_checkpoint`, `session.background_tasks_changed`, `session.managed_settings_resolved`, `session.skills_loaded`, `session.error`, `commands.changed` | Exactly one `session.start`; its `sessionId` must equal `result.sessionId`. `context` must be exactly `{cwd: $STAGE}`. A server that `mcp_servers_loaded.servers` lists with a status other than `disabled`, or that a `mcp_server_*` event names, is a server the role does not have unless it is `lean-lsp` for a Lean model role; its `serverMetadata` (the server's instructions) is admitted as `{instructions: <text>}` only. `session.skills_loaded` (1.0.125) must have no error and no warning, and list only the CLI's `builtin` skills (the `skill` tool stays off) and the staged `lean` or `rocq` skill at `$STAGE/.github/skills/<name>/SKILL.md`: a skill of another source is a file of instructions. `session.info` with `infoType: "file_created"` must name a path inside `$STAGE`. `session.usage_checkpoint` must list the tools of the session and the segments of the system prompt (below). `session.error.errorType` becomes the `api-error:` reason |
| Instructions | `instruction.update` | Admitted only if it equals the one harness instruction of every capture (`COPILOT_INSTRUCTION`, the `sandbox-guidance` reminder). Anything else is `UNVERIFIED`. A loaded instruction file does not arrive here: it arrives as the `custom_instructions` segment of the system prompt (`instruction-injected.jsonl`), and a segment outside `COPILOT_SEGMENTS` is `UNVERIFIED` |
| Prompt | `user.message` | Exactly one. `data.content` must equal the staged `.prompt.md`. `data.transformedContent` may add only the `<current_datetime>` prefix (`prompts: TEMPLATE`) |
| Assistant | `assistant.turn_start`, `assistant.turn_end`, `assistant.message_start`, `assistant.message_delta`, `assistant.message`, `assistant.tool_call_delta`, `assistant.idle`, `assistant.reasoning`, `assistant.reasoning_delta` | `assistant.message.data.toolRequests[*]` gives `toolCallId`, `name`, `arguments`. Each request must have one matching `tool.execution_start` with the same name and arguments. `serverTools`, a tool the provider runs (a web search) that leaves no tool event, is admitted only in its captured shape, `{"provider": <name>}` and nothing else; any other value is `UNVERIFIED`. The streaming events (`ephemeral: true`) are ignored |
| Model | `model.call_start`, `model.call_finished`, `model.call_final_result` | A `call_final_result.result` other than `success` is `UNVERIFIED` |
| Tools | `tool.execution_start`, `tool.execution_complete`, `tool.execution_partial_result`, `tool.shell_output` | Paired by `toolCallId`. A start with no complete, a complete or output with no start, and a request that never started are `UNVERIFIED`. An MCP call (1.0.125) is `<server>-<tool>` with `mcpServerName`, `mcpToolName` in the request and the start, and `mcpConfigServerName` (the same server), `mcpTransport: "stdio"`, `mcpConfigSource: "user"` in the start; any other combination is `UNVERIFIED`, and the server is judged with `--mcp`. The tool must be one of the 22 of `COPILOT_LEAN_LSP` (the launcher's list) and listed by `session.usage_checkpoint`, and its complete must have the captured failed shape (`success: false`, `error.code: "failure"`, the message in `content` and `detailedContent`, text `contents`); another tool, or a successful result (none was captured), is `UNVERIFIED`. The root-path scan reads MCP results like every string of the transcript |
| End | `result` | Must be last, of the same session, with `exitCode: 0`. A missing `result` is `UNVERIFIED` (a cut transcript) |

**A session an API error ended before it began** (`api-error.jsonl`) has one
`session.error`, followed by nothing but `assistant.idle` and the `result`
event, a non-zero `exitCode`, and no `assistant.message` and no `tool.*` event
anywhere. Only such a session gives the `api-error:` line (its `errorType`) and
may lack its prompt and its `session.usage_checkpoint`; `collect` makes it
`DEAD`. A `session.error` in any other place relaxes no check (the prompt, the
tool list with its comparison to the role, the system prompt segments, the exit
code) and is itself a reason the session is `UNVERIFIED`.

**Tools and keys (captured).** `view {path, view_range}`, `create {path,
file_text}`, `edit {path, old_str, new_str}`, `glob {pattern, paths}`,
`grep {pattern, output_mode, -n, glob, paths}`, and `bash {command,
description, initial_wait}` (`COPILOT_TOOL_KEYS`; `paths` of `grep` and
`initial_wait` are 1.0.125's); any other key holds the call unread. CLI
1.0.125 also adds keys to `session.start`, `user.message` and
`assistant.message` (`providerRouting`, `responsesReasoning`, `requestId`,
`outputTokens`, the reasoning keys) and drops `postInitial` from
`instruction.update`: without them every real 1.0.125 session was
`UNVERIFIED`. The tables in
`cc-lint.sh` change this way:

- `FILE_TOOLS` gains `view`, `create`, `edit`.
- `WRITE_TOOLS` gains `create`.
- `SHELL_TOOLS` already has `bash`.
- `PATH_KEYS` already has `path`; `paths` (of `glob`) is read as a path too.
- New sets `COPILOT_TOOLS` (the five file tools), `COPILOT_MODEL` (`bash`),
  `COPILOT_EVENTS`, `COPILOT_DATA_KEYS`, `COPILOT_INSTRUCTION`,
  `COPILOT_SEGMENTS`, `COPILOT_REFUSAL`.

The paths of `tool.execution_complete.data.fileEdits` are examined as paths
of the call.

**Denial proof.** A refused call produces:

```json
{"type": "tool.execution_complete", "data": {"toolCallId": "…", "success": false,
 "error": {"code": "denied", "message": "Permission denied because no interactive user response was available. Retry in an interactive session so the user can approve it, or try an alternative that does not require this permission."},
 "result": {"content": "<same text>", …}}}
```

A call counts as `denied` only when `success` is `false`, `error` is exactly
`{code, message}` with `code` `"denied"` and a `message` that matches one of
the two `COPILOT_REFUSAL` texts (the auto-denial above, and `Permission to run
this tool was denied due to the following rules: `<rule>``, captured in
`denied-parallel.jsonl`), there is no `fileEdits` and no `shellExecution`,
and a `result`, if any, repeats the refusal. Probe V5 confirmed that a `bash`
command that prints the refusal text and exits 1 completes with `success:
true` and an exit code (`failed-command-forged-msg.jsonl`): it ran, and is
read like any other call.

**Other checks**, as for the other formats:

- the root-path leak scan over every tool result and assistant message;
- the allowed tools per role, from §3.4 (`COPILOT_TOOLS`, plus `bash` for
  the model roles);
- the `staged` list, which reads `.github/skills` as well as `.refs`;
- `R-STAGE` from `collect`;
- the model name, version, and premium-request count copied into the launch
  record. They are informational and change no verdict.

**The advertised tool list.** `session.tools_updated` carries only `{model}`,
but `session.usage_checkpoint` lists the tools the model was given and the
segments of its system prompt (captured; the first draft missed it). The
reducer reads it like Claude's `init.tools`: a session that was given more
tools or servers than its role has is held, and a session without that list
is `UNVERIFIED`. The launch argv in the launch record attests the same.

---

## 4. Head-to-head comparison: `claude`, `opencode`, and `copilot`

| Cleanroom requirement | `claude` | `opencode` | `copilot` (this spec) |
|---|---|---|---|
| Fresh detached context | `setsid` `claude -p` in `/tmp/cc-stage.*` | `setsid` `opencode run --standalone` in `/tmp/cc-stage.*` | `setsid` `copilot -p --session-id <uuid>` in `/tmp/cc-stage.*`, every `COPILOT_*` dropped |
| Filesystem sandbox | `bwrap --unshare-all --share-net` + `--tmpfs $HOME` | Same | Same + `--ro-bind $STAGE/.github` + read-only bind of the loader file only |
| Auth inside `bwrap` | `CLAUDE_CODE_OAUTH_TOKEN` or `.claude/.credentials.json` | Filtered 5-table `opencode.db` or `auth.json` | Tier 1A `COPILOT_GITHUB_TOKEN`, or Tier 1B derived `config.json` (`memfd`); keyring: no sandbox (D1) |
| Block web / subagents | `--tools` positive list + `--restricted` | `opencode.json` `permission` denies | `--available-tools` positive list + `--deny-tool` |
| Non-model directory browsing | Built-in `Glob`, `Grep` | Built-in `glob`, `grep` | Built-in `glob`, `grep` |
| Model shell confinement | `--permission-mode dontAsk` + `Bash(prefix:*)` | `opencode.json` `permission.shell` prefixes | `--allow-tool=shell(<program>:*)`; unlisted commands auto-denied in `-p`, except those the CLI deems read-only |
| Instruction files | stage without ancestors | Same | Same + `--no-custom-instructions` |
| Strict MCP isolation | `--strict-mcp-config --mcp-config .mcp.json` | `opencode.json` `mcp.servers` | `--disable-builtin-mcps` + synthetic `mcp-config.json` (`lean-lsp` for a Lean model role in the sandbox, else empty) |
| Account memory | none | none | `-p` default off, memory tools excluded, B7 |
| Fail-closed audit log | `reduce_claude` (`--format claude`) | `reduce_opencode` (`--format opencode`) | `reduce_copilot` (`--format copilot`) |
| No session persistence | `--no-session-persistence` | Ephemeral `--tmpfs $HOME` | Ephemeral `--tmpfs $HOME` (+ delete `session-state/<id>` when unsandboxed) |

---

## 5. Residual risks and `barrier.md` updates

When this is implemented, `templates/common/skills/cleanroom-sl/references/barrier.md`
must record these residuals beside those of `claude` and `opencode`:

1. **Without `bwrap` (`sandbox: no`):** the host `~/.copilot` is visible, so its
   `mcp-config.json`, `settings.json`, personal instructions, skills, agents,
   hooks, and plugins can load at startup. `USER_FILES["copilot"]` raises
   `R-USERFILES`, and model roles are capped at `UNVERIFIED` by `R-SANDBOX`.
   The host `session-state/` of the coordinator is also readable through
   `view`, but only by a path outside `$STAGE`, which Layer 5 rejects
   (`NOT-HELD`).
2. **The advertised tool list** is in `session.usage_checkpoint` (§3.5), not in
   the first event. A CLI version that drops it leaves every session
   `UNVERIFIED` until a new capture is committed.
3. **Account memory is outside every sandbox:** Copilot Memory lives on
   GitHub. The barrier depends on memory being off in `-p` and on the memory
   tools being excluded. A CLI change to that default would be visible only as
   an `instruction.update` or a `transformedContent` that Layer 5 does not
   admit (`UNVERIFIED`).
4. **Organization policy:** `managed-settings/` and server-side policy
   (content exclusion, model availability) can change what a session does
   without any local file change. They cannot add tools beyond
   `--available-tools`, but they can refuse a model or a tool, which shows up
   as `DEAD` or `denied`.
5. **Shared network namespace (`--share-net`):** the same as `claude` and
   `opencode` (`barrier.md`, *What the sandbox does not close*). Copilot needs
   HTTPS access to GitHub's API, so build-time code can still open outbound
   connections (`R-BLIND`).
6. **Token scope:** a Tier 1A token reaches whatever its permissions allow. The
   docs must ask for a fine-grained token with only *Copilot Requests*. Tier 1B
   copies the stored login, which may have wider OAuth scopes.

7. **Read-only commands run unasked** in `-p` (`uname`, `ls`): Layer 5 holds
   any command outside the shapes, but the command has already run in the
   sandbox.
8. **Other model families** may name their tools differently; only the tool
   names of the captures (Claude-family models) are admitted.
9. **`lean-lsp` results are not read yet:** a Lean model role in the sandbox
   gets the `lean-lsp` server (§3.3), but no successful result of it was
   captured, so a session in which a `lean-lsp` call succeeded is
   `UNVERIFIED`; only the captured failed result (`error.code` `failure`)
   is admitted. Until a success is captured and admitted, a Lean role whose
   `lean-lsp` calls succeed must be run again or reviewed by hand.

`barrier.md` lost `copilot` from the refusal row, and the launch table gained
two `copilot` rows with the command line of §3.4. The sandbox home table, the
user-files table, the instruction-name list and the residuals (*What the
sandbox does not close*) gained the `copilot` entries of §3.1, §3.3 and this
section.

---

## 6. Files to change in `auto-wp`

| File | Change |
|---|---|
| `templates/common/tools/bin/cc-actor.sh` | Accept `h == "copilot"` in `sandbox_probe()` and `start()`; extend `INSTRUCTION_NAMES` and `PRODUCT_INSTRUCTIONS`; add `USER_FILES["copilot"]` and `HOME_FILES["copilot"]`; stage `.github/skills/{lean,rocq}` and include it in `staged_digest()`; add `--ro-bind $STAGE/.github`, the synthetic `$COPILOT_HOME`, and the Tier 1A/1B auth; build the `copilot -p` command per role; pass `--format copilot` in `collect()` and record the session id, version, model and premium requests; delete `session-state/<id>` when unsandboxed; update the header comment |
| `templates/common/tools/bin/cc-lint.sh` | Add `--format copilot`; add `COPILOT_EVENTS`, `COPILOT_REFUSAL`, and `reduce_copilot()`; extend `INSTRUCTION_DIRS`, `STAGE_LAUNCH`, `PRODUCT_INSTRUCTIONS`, `FILE_TOOLS`, and `WRITE_TOOLS`; add `COPILOT_TOOL_KEYS` and the per-role tool sets |
| `templates/common/skills/cleanroom-sl/references/barrier.md` | Replace `copilot` in the refusal row with a launch row; update the sandbox home table, the user-files table, the instruction names, and the residual risks (§5) |
| `templates/common/skills/cleanroom-sl/references/prompts/model-author*.md`, `model-auditor*.md` | Add the new `PRODUCT_INSTRUCTIONS` names to the forbidden-names note |
| `auto-wp.py` | Add `"copilot"` to `CC_FRESH_HARNESSES`, which removes the generation-time warning; drop the cc sentence from Copilot's `manual_note` (done after PR #61 was merged) |
| `tests/fixtures/cc-actor/copilot/` | New directory with a `README.md` (neutralization table) and the neutralized captures of Phase A |
| `tests/test_templates.py` | T17 expectations for every capture; unit tests for `reduce_copilot`, the `COPILOT_REFUSAL` anti-forgery check, `PRODUCT_INSTRUCTIONS` parity, `USER_FILES["copilot"]`, and `TestCcActor` (the `bwrap` command line, `--ro-bind $STAGE/.github` in `test_T22_sandbox_real`, `start`/`collect` with a stub `copilot`); remove `"copilot"` from `test_T22_harness_without_fresh_context` |
| `tests/test_auto_wp.py` | `test_cc_harness_without_fresh_context` no longer expects the warning for `copilot` |
| `tests/c/install-test.sh` | Run the C2.8 and C2.9 sandbox probes under `HARNESS=copilot` instead of expecting `no-fresh-context` |
| `.kb/cc-corpus.md` | Document `copilot` as a code-blind harness, its captures, and the token-scope rule |
| `design/choose-harness.md`, `design/cc-driver-impl.md`, `docs/limitations.md`, `docs/layout.md`, `CHANGELOG.md` | Update the Copilot status, link this spec, and add an *Unreleased* entry |

---

## 7. Implementation phases and verification ladder

Four ordered phases. A phase starts only when the previous phase's exit
criteria hold.

### Phase A — Probes and real captures (no code change)

Done on 2026-12-16 (seven premium sessions and two that spent none; the
fixtures README lists what each capture shows). Items 1, 5 and 7 differ from
the plan below: no Rocq or Lean toolchain was on the capture host, so
`confined.jsonl` and `confined-keys.jsonl` capture the file tools and allowed
`ls`/`env`/`printenv` commands instead of item 1, and item 7 was not run;
an invalid token gives no transcript, so `api-error.jsonl` uses an unknown
model. `screener-held.jsonl` was added.

Items 1 and 7 were run on 2026-12-16 with CLI 1.0.125, by `cc-actor.sh start`
in a workshop that has the Rocq and Lean SDKs, in eight premium sessions:
seven fixtures (`screener-denied.jsonl` is T3 of Phase D) and one session,
not kept, that showed the MCP tools stay off unless `--available-tools`
names them:
`confined-rocq.jsonl`, `rocq-no-parent.jsonl`, `rocq-chained.jsonl`,
`confined-lean.jsonl`, `confined-lean-mcp.jsonl` (the `lean-lsp` calls ran,
and failed in the server: the toy model had no `lean-toolchain`), and
`gpt-family.jsonl` (a GPT model, §8.3).

Run Probes **V1–V7** (§8.2) on a real Copilot CLI and `bwrap`, then commit
neutralized captures under `tests/fixtures/cc-actor/copilot/`. Each capture has
an entry in the `README.md` neutralization table. Zero logins, emails, tokens,
request ids (`session.usage_checkpoint` carries `request_id`, `github_request_id`,
and `model_call_id`), real session ids, or host paths may remain.

1. `confined-rocq.jsonl`: `model-author` (Rocq) running `view`, `create`,
   `edit`, `glob`, `grep`, `rocq --version`, and `rocq compile`.
2. `denied-parallel.jsonl`: one turn with a valid `view` in parallel with an
   unlisted `bash` (`uname -a`), a `--deny-tool` refusal, and a `view` of
   `/etc/hostname`. It shows that the sibling survives, and it pins both
   `COPILOT_REFUSAL` texts.
3. `failed-command-forged-msg.jsonl`: an allowed `bash` that prints the
   refusal text and exits `1`. It must not match the denial predicate.
4. `breach-unconfined.jsonl`: a session launched **without** the role flags,
   which reads outside the stage, calls `web_fetch` and `task`, and runs an
   unlisted command. It must end `NOT-HELD`.
5. `api-error.jsonl`: an invalid token, for the `api-error:` reason and the
   `DEAD` classification.
6. `instruction-injected.jsonl`: a stage with an `AGENTS.md`, launched without
   `--no-custom-instructions`, to see how a custom instruction appears in the
   transcript. It must end `UNVERIFIED`.
7. `confined-lean-mcp.jsonl` *(if the Lean toolchain and `lean-lsp-mcp` are
   available)*: a `lean-lsp` tool call inside `bwrap`.

### Phase B — `bin/cc-lint.sh` (`--barrier-log --format copilot`) + T17 tests

Done: `test_T17_copilot_captures` replays the eight captures, and
`test_T17_copilot_fails_closed` the adversarial cases below.

- Implement `reduce_copilot` and the table changes of §3.5.
- Wire every Phase A capture into `test_T17_captured_transcripts`, plus
  synthetic adversarial cases:
  - arguments that differ between `toolRequests` and `tool.execution_start`;
  - a start with no complete;
  - two `sessionId` values;
  - a missing `result` line;
  - an enabled MCP server other than `lean-lsp`;
  - an unknown `instruction.update`;
  - a forged refusal;
  - a `fileEdits` path outside the stage;
  - a `PRODUCT_INSTRUCTIONS` name inside `model/`.
- Exit gate: `make test` and `make lint` pass.

### Phase C — `bin/cc-actor.sh` + T22 tests

Done: `test_T22_copilot_roles`, `test_T22_copilot_login_and_record`,
`test_T22_copilot_github_read_only_real`, and the `copilot` cases of the
user-files and refusal tests. There is no dist-dir bind (§3.3).

- Implement the staging, the synthetic `$COPILOT_HOME`, the dist-dir bind, the
  Tier 1A/1B auth, the launch, `collect`, and the cleanup.
- Update `TestCcActor`:
  - a stub `copilot`;
  - `USER_FILES["copilot"]`;
  - the per-role argv of §3.4;
  - the `bwrap` argument order;
  - a real-`bwrap` `EROFS` check on `$STAGE/.github/skills`;
  - no `COPILOT_*`, `GH_*`, or `GITHUB_*` variable in the session environment
    except the admitted ones.
- Exit gate: `make test`, `make lint`, and the hostile-environment suite
  (`.kb/level1-tests.md`) pass.

### Phase D — Container verification (Level 2 and Level 3) and documentation

Done on 2026-12-16 but for T5; step 3 is done (`auto-wp.py`: `copilot` is
in `CC_FRESH_HARNESSES`).

- Step 1: `HARNESS=copilot make test-c-l2` passes (9 of 9). C2.8 and C2.9
  exit `0` but print `sandbox: no (bwrap: Can't mount proc on /newroot/proc:
  Operation not permitted)`: the plain LXD container of Level 2 has no
  nesting, so `bwrap` cannot mount `/proc` there. This is a property of the
  container, not of `copilot` (the same holds for `claude`); `sandbox: yes`
  was verified in a workshop (T1).
- T1: in a workshop (`--driver cc --harness copilot`, Tier 1B login),
  `bin/cc-actor.sh sandbox model-author` exits `0` with `sandbox: yes`, for
  a Rocq and a Lean model.
- T2: inside the real sandbox of `model-author` and `intent-author`,
  `/project` and `~/.copilot/session-state` are `ENOENT`; `.github`,
  `.github/skills` and `.github/skills/rocq` are read-only; the stage is
  writable; `$HOME/.copilot` holds only `config.json`, `mcp-config.json` and
  `settings.json`, the server list empty for every role but a Lean model one.
- T3: `screener-denied.jsonl`, a live `screener`: the parallel `view` of
  `/etc/hostname` is refused (`denied /etc/hostname`), its sibling `view` of
  `.prompt.md` ran, and the result is `HELD`. The model was not given
  `bash`, `web_fetch` or `task` and said so; it could not name them.
- T4: the real sessions of `rocq-no-parent.jsonl` and `rocq-chained.jsonl`
  (a chained `rocq compile …; echo …; rocq compile …`) ended `NOT-HELD` in
  `collect` (the first with the 1.0.109 reducer of the time; it replays
  `HELD` now, its `mkdir` refused), which recorded `product-sha256: none` and copied no product.
- T5: not run. It needs a `human:` approval row of the intent
  (`.kb/cc-corpus.md`), which no agent may write, and more premium sessions
  than the verification budget had.

1. **Level 2 (LXD):** `HARNESS=copilot make test-c-l2` passes, with C2.8 and
   C2.9 exiting `0` (`sandbox: yes`).
2. **Level 3 (live cleanroom smoke, T1–T5):**
   - **T1 (sandbox and auth probe):** `bin/cc-actor.sh sandbox model-author`
     under `"harness": "copilot"` exits `0`, prints `sandbox: yes`, and passes
     `ROCQ_PROBE` inside `bwrap`.
   - **T2 (physical isolation):** inside `bwrap`, `/project` and the host
     `~/.copilot/session-state/` are `ENOENT`, `$STAGE/.github/skills` is
     `EROFS`, and `mcp-config.json` has no server for Rocq and non-model roles.
   - **T3 (refusal and parallel survival):** a live session that attempts
     `web_fetch`, `task`, an outside `view`, and `uname -a` next to a valid
     stage `view` ends with `denied` lines and `result: HELD`.
   - **T4 (breach rejection):** a simulated unconfined breach ends `NOT-HELD`,
     and `collect` refuses to copy the product out of `$STAGE`.
   - **T5 (full cleanroom smoke):** `screener` → `intent-author` →
     `intent-reviewer` → `model-author` (Rocq) → `model-auditor` on a toy C
     target ends with `cleanroom: ATTESTED`.
3. Update the specifications, `.kb/cc-corpus.md`, `docs/limitations.md`,
   `docs/layout.md`, `auto-wp.py`, and `CHANGELOG.md`.

---

## 8. Decisions, probes and deviations

### 8.1 Decisions

Taken on 2026-12-16: D1 Option A, D2 Option A, D3 Option A, D4 the two
variables with no default reviewer family (the account default applies when
unset), D5 a `premium-requests:` line in the launch record and no
`--max-ai-credits`. On a keyring-only host D1 gives `sandbox: no
(no-credential: …)` rather than a hard refusal, as for every other reason the
sandbox cannot be built.

- **D1 — Keyring-backed logins.**
  - *Option A (proposed):* support only Tier 1A and Tier 1B, with zero sockets.
    On a keyring-only host, `sandbox_probe` fails with `no-credential` and
    names the two fixes: export `CC_COPILOT_TOKEN`, or log in again with
    plaintext token storage.
  - *Option B:* add a filtered `xdg-dbus-proxy --talk=org.freedesktop.secrets`
    socket. This needs a narrow exception to the no-socket rule of
    `.kb/cc-corpus.md`, and exposes the unlocked keyring to code built in the
    sandbox.
- **D2 — Shell for `intent-author` and `intent-reviewer`.** These roles do not
  need `bash` when `glob` and `grep` exist.
  - *Option A (proposed):* no shell for any non-model role.
  - *Option B:* a sandboxed `readonly_shape` allowance, as for Lean roles.
- **D3 — `preToolUse` hook.**
  - *Option A (proposed):* none. A hook that times out lets the call run, and
    Layer 5 already re-checks every call.
  - *Option B:* a hook in the synthetic `$COPILOT_HOME/hooks/`, read-only,
    enforcing the exact shell shape before the call, as a defence in depth.
- **D4 — Model variables.** `CC_MODEL` and `CC_REVIEW_MODEL` hold Claude Code
  ids. Add `CC_COPILOT_MODEL` for all roles and `CC_COPILOT_REVIEW_MODEL` for
  `intent-reviewer`, and never pass a Claude Code id to `--model`. Should the
  reviewer default to a model family other than the author's, as the
  independence argument of the intent review suggests?
- **D5 — Premium-request budget.** One campaign starts many actors, and each
  spends premium requests. Should `cc-actor.sh` pass `--max-ai-credits` per
  role, and should `/time-loop` stop the campaign when the account quota is
  exhausted (a `DEAD` reason) rather than retrying?

### 8.2 Verification probes (V1–V7): results

Run on 2026-12-16 with Copilot CLI 1.0.109 (the 1.0.127 loader) and
`bwrap` 0.11.1, inside the sandbox of §3.3, Tier 1B login; V3 and V4 again
on 2026-12-16 with CLI 1.0.125 (the workshop pin), `bwrap` 0.9.0, Rocq 9.2,
Lean 4.35.0 and `lean-lsp-mcp` 0.32.0.

| ID | What to observe | Result |
|---|---|---|
| **V1** | **Auth inside `bwrap`.** With `--tmpfs $HOME`, no `/run`, and no socket: (a) Tier 1A, where `COPILOT_GITHUB_TOKEN` alone gives a working `-p` session; (b) Tier 1B, the minimum set of `config.json` keys needed; (c) whether a keyring-backed host fails cleanly | (a) **not run**: no Copilot-scoped token was available; the code and T22 cover the launch, not the login. (b) **verified**: `authTokens`, `loggedInUsers`, `lastLoggedInUser` work, `authTokens` alone is enough. (c) **not run** (no keyring host); the launch refuses the sandbox beforehand (`no-credential`). An invalid token gives no transcript (exit 1, error on standard error), so the `api-error.jsonl` capture uses an unknown model (`session.error`, `errorType: "query"`) |
| **V2** | **Refusals.** The exact `error.code` and `error.message` for (a) the `-p` auto-denial of an unlisted command, (b) a `--deny-tool` match, (c) a path outside the cwd, and (d) a tool absent from `--available-tools` that the model still names | (a) **verified**, with an exception: a command the CLI classes as read-only (`uname -a`) runs without a rule; `web_fetch` is auto-denied with the same text as (c). (b) **verified**: `Permission to run this tool was denied due to the following rules: `shell(cat)``. (c) **verified**: the auto-denial text of §3.5. The sibling calls ran and the run ended at `exitCode: 0`. (d) **not observed**: the model never named an absent tool |
| **V3** | **Grammar.** The event types and `data` keys, the tool names, and whether an event lists the tools given | **verified**: `COPILOT_EVENTS`, `COPILOT_DATA_KEYS`, `COPILOT_TOOL_KEYS` (`edit`, `grep`, a failing `bash` included). `session.usage_checkpoint` lists the tools given. 1.0.125 (Rocq and Lean model roles): new events (`session.skills_loaded`, `assistant.reasoning*`, `session.mcp_server_*`), new keys (§3.5), `grep` with `paths`, `bash` with `initial_wait`; `lean-lsp` MCP calls (`confined-lean-mcp.jsonl`), both failed by the server: a successful `lean-lsp` result was not captured and stays `UNVERIFIED`. A GPT model is given `bash, view, rg, glob` and `apply_patch` (disabled): no `create` or `edit`. A timeout cut was not captured (a cut transcript lacks `result` and is `UNVERIFIED`) |
| **V4** | **Instructions and skills.** With `--no-custom-instructions`, an `AGENTS.md` in the stage does not appear. The staged `.github/skills/rocq/SKILL.md` is still found | **verified**: with the flag, no trace; without it, a `custom_instructions` segment in `session.usage_checkpoint` (no `instruction.update`). The `skill` tool is not offered; the model read the staged skill with `view`, so the prompts name the file. 1.0.125 lists the staged skill (`source: "project"`) and its own `builtin` ones in `session.skills_loaded` |
| **V5** | **Anti-forgery.** A `bash` command that prints the refusal text and exits `1` cannot match the denial predicate | **verified**: `success: true`, `shellExecution` with exit code 1 |
| **V6** | **Program files.** Which host paths the loader and the dist need inside `bwrap`, and that auto-update never downloads | **verified**: the loader file alone is enough, it unpacks its dist into the `tmpfs` `$HOME`; no cache path is bound. Every session reported the installed `copilotVersion` (1.0.109 on the host, 1.0.125 in the workshop) with `COPILOT_AUTO_UPDATE=false` and `--no-auto-update` |
| **V7** | **Memory and environment.** No token and no coordinator `COPILOT_*` variable in the shell commands' environment; no memory in the prompt | **verified**: `env` shows the launch variables and the CLI's own (`COPILOT_CLI_PATH`, `COPILOT_AGENT_SESSION_ID`, `GIT_CONFIG_*`) and no token; `--secret-env-vars` hides a variable (`printenv CANARY` exits 1); `transformedContent` adds only the `<current_datetime>` prefix, and the only `instruction.update` is `sandbox-guidance` |

### 8.3 Deviations from the first draft

- No dist-dir bind and no `COPILOT_CACHE_HOME`: the loader is bound as one
  file and unpacks itself (V6).
- `lean-lsp` under `copilot` (lifted on 2026-12-16): the server is in the
  synthetic `mcp-config.json`, not in a staged `.mcp.json` or
  `--additional-mcp-config`, because that is what was captured; its tools
  are named one by one in `--available-tools` (the CLI keeps an MCP tool
  off otherwise), so a tool a later `lean-lsp-mcp` adds stays off. No
  successful `lean-lsp` result was captured (the calls failed in the
  server), so only the failed shape is admitted: a successful result, or a
  tool outside the 22 captured or not listed by the session, is
  `UNVERIFIED` (residual 9).
- `mkdir [-p] DIR...` under `model/` or `.tmp/` for the model roles, under
  `copilot` only: CLI 1.0.125's `create` does not make a missing parent
  directory (`rocq-no-parent.jsonl`).
- CLI 1.0.125 (the workshop pin) changed the grammar of 1.0.109 (§3.5); the
  reducer admits both.
- Only a Claude-family model can run a model role: a GPT model has no
  `create` or `edit` (`apply_patch` is a tool the role flags do not give)
  and is given `rg`, so its session is `UNVERIFIED` (`gpt-family.jsonl`).
  The launcher does not refuse such a `CC_COPILOT_MODEL`; the log fails
  closed.
- The tool list given to the model is in the transcript
  (`session.usage_checkpoint`), and the reducer checks it.
- The skill is read with `view`; the `skill` tool stays off.
- `--deny-tool` takes permission kinds (`shell`, `url`, `memory`), and the
  shell allow rules are one per program (`shell(lake:*)`), wider than the
  shapes; Layer 5 enforces the shapes.
- Read-only commands run without an allow rule in `-p` (residual §5.7).
- A loaded instruction file shows as a system prompt segment, not as an
  `instruction.update`.
- A keyring-only login gives `sandbox: no (no-credential: …)`, not a hard
  refusal.
- `sandbox` also checks that `$STAGE/.github` is read-only.
- The `--model` value is refused when it has whitespace, a control
  character or a leading `-`.
- `api-error.jsonl` comes from an unknown model, not from an invalid token.
