Status: proposed, not implemented (2026-12-16). Decisions D1–D5 (§8.1) are
open. Grounded in `copilot --help`, the `copilot help config|environment|hooks|mcp|skills`
pages of GitHub Copilot CLI 1.0.127, and one exploratory `-p --output-format json`
transcript run on 2026-12-16 (CLI 1.0.109 executed by the 1.0.127 loader). No
capture is committed yet. Every rule below that rests on that one transcript or on
the help text is marked *(unverified — capture)*.

# Code-blind `cc` driver sessions on `copilot` — specification

This document specifies how to enable `"harness": "copilot"` (GitHub Copilot
CLI) for the five code-blind roles of the `cc` driver: `screener`,
`intent-author`, `intent-reviewer`, `model-author`, and `model-auditor`. It
covers both model languages (`lean` and `rocq`) and must preserve every
cleanroom invariant of
[`templates/common/skills/cleanroom-sl/references/barrier.md`](../templates/common/skills/cleanroom-sl/references/barrier.md)
and [`.kb/cc-corpus.md`](../.kb/cc-corpus.md).

How to read it:

- Today `bin/cc-actor.sh` refuses `copilot` with `no-fresh-context`, and
  `auto-wp.py` warns about this at generation time (`CC_FRESH_HARNESSES`). This
  spec lifts that refusal once the open decisions (§8.1) are taken and the
  pre-implementation captures (§7, §8.2) succeed.
- Every behaviour marked *(unverified — capture)* MUST be observed in a real
  `copilot` session and committed as a neutralized capture under
  `tests/fixtures/cc-actor/copilot/` before the matching rule enters
  `cc-lint.sh` (`.kb/cc-corpus.md`, *The barrier log fails closed*).
- File paths are `auto-wp` repository paths, such as
  `templates/common/tools/bin/cc-actor.sh`. Generated-project paths are noted
  where they matter, such as `bin/cc-actor.sh`.

Six facts about the current codebase and Copilot CLI 1.0.127 shape the design:

| Fact | Where / Evidence |
|---|---|
| `cc-actor.sh` enforces five layers for `claude` and `opencode`: a skill-pinned stage, `env -i` + `setsid`, `bwrap --unshare-all --share-net` with a `tmpfs` `$HOME`, harness-level confinement, and a fail-closed `--barrier-log` audit | `templates/common/tools/bin/cc-actor.sh`, `templates/common/tools/bin/cc-lint.sh`, `barrier.md` |
| `copilot` is refused today: `sandbox_probe()` and `start()` exit with `no-fresh-context` for every harness other than `claude` and `opencode`, and `--barrier-log` accepts only `--format claude\|opencode\|calls` | `cc-actor.sh:995`, `cc-actor.sh:1030`, `cc-lint.sh:4355`, `barrier.md:194` |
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

Today the refusal is a policy, not a finding: `cc-actor.sh` never implemented a
Copilot launch. A reading of the 1.0.127 help pages and the 2026-12-16
transcript identifies eight hazards (**B1–B8**) that the launch must close:

| # | Hazard (Copilot CLI 1.0.127) | Root cause | Resolution in this spec |
|---|---|---|---|
| **B1** | Built-in tools the barrier forbids: `web_fetch`, `task` (subagents), `skill`, `sql`, `store_memory`/`vote_memory`, `ask_user`, `fetch_copilot_cli_documentation`, the background-shell family (`read_bash`, `write_bash`, `stop_bash`, `list_bash`) *(tool names unverified — capture)* | The default tool set is meant for interactive coding, and includes web access and delegation | `--available-tools` gives a **positive** list per role, so the model never sees the other tools. `--deny-tool` repeats the dangerous ones as a second layer, because deny wins over every allow rule (§3.4). Layer 5 rejects any other tool name (`NOT-HELD`) |
| **B2** | Instruction and configuration files load from the cwd, the repository root, and `$COPILOT_HOME`: `AGENTS.md`, `CLAUDE.md`, `.claude/CLAUDE.md`, `GEMINI.md`, `.claude/rules/`, `.github/copilot-instructions.md`, `.github/instructions/`, `.github/copilot/settings*.json`, `.claude/settings*.json`, `.github/hooks/`, `.mcp.json`, `.github/mcp.json`, `.github/skills/`, `.agents/skills/`, `.claude/skills/`, `.claude/agents/`, `.claude/commands/`, and `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` | Copilot reads its own conventions and most of Claude Code's | The stage has no `.git` and no instruction file above it (as today). `--no-custom-instructions` turns off the instruction files. `INSTRUCTION_NAMES` and `PRODUCT_INSTRUCTIONS` gain `.github`, `.agents`, `GEMINI.md`, and `.copilot`. `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` is never passed. The staged skill is the only one in the stage (§3.1) |
| **B3** | User-level MCP servers in `$COPILOT_HOME/mcp-config.json` and built-in ones (`github-mcp-server`, plus `WorkIQ`, `browser-use`, `github-copilot-browser` listed as `disabled` in the transcript) | There is no `--strict-mcp-config` equivalent: `--additional-mcp-config` adds servers, it does not replace them | Inside `bwrap`, a synthetic `$COPILOT_HOME` (on the `tmpfs` `$HOME`) has an empty `mcp-config.json`. `--disable-builtin-mcps` turns off the built-in servers, and Lean model roles get `lean-lsp` through `--additional-mcp-config @$STAGE/.mcp.json`. Layer 5 checks that `session.mcp_servers_loaded` lists no enabled server except `lean-lsp` (§3.5) |
| **B4** | Coordinator attachment through inherited variables: a Copilot coordinator exports `COPILOT_AGENT_SESSION_ID`, `COPILOT_LOADER_PID`, `COPILOT_CLI`, `COPILOT_CLI_PATH`, `COPILOT_CLI_RESOLVED_DIST_DIR`, and `COPILOT_CLI_BINARY_VERSION` | A child `copilot` started from the coordinator's shell inherits them | `session_env()` already builds the environment from nothing (`env -i`). Only `COPILOT_HOME`, `COPILOT_CACHE_HOME`, `COPILOT_AUTO_UPDATE=false`, `COPILOT_DISABLE_LOGIN_SHELL_ENV=1`, `COPILOT_PLUGIN_DIR_ONLY=true`, `COPILOT_TELEMETRY_DISABLED=true`, and the Tier 1A token are added back (§3.2) |
| **B5** | Login-shell import: by default the CLI runs `bash -l` once and applies the `PATH` and variables it exports, which reads `/etc/profile` and `~/.profile` | A convenience for interactive use | `COPILOT_DISABLE_LOGIN_SHELL_ENV=1`. Inside `bwrap`, `$HOME` is `tmpfs` and holds no profile anyway |
| **B6** | Session persistence: every run writes `$COPILOT_HOME/session-state/<id>/` (with `events.jsonl` and `files/`) and `session-store.db`, and the coordinator's own sessions are stored there too. A code-blind actor that can read them sees the code | The CLI keeps history for `--resume` and `/chronicle` | Inside `bwrap`, `$HOME` is `tmpfs`: the host `session-state/` is not visible, and the actor's session disappears with the sandbox. Without `bwrap`, `--session-id` fixes the id, and `collect` deletes `session-state/<id>/` (§3.3). The `session_store_sql`-style history tools are absent from `--available-tools` |
| **B7** | Account-level memory: memories belong to the GitHub account, so a separate `COPILOT_HOME` does not isolate them | Copilot Memory is stored on GitHub, not on disk | `-p` starts with memory off. The launch never passes `--enable-memory`, and `store_memory` and `vote_memory` are excluded. Layer 5 rejects any memory tool call and any `instruction.update` or `user.message.transformedContent` that does not match the admitted templates (§3.5) |
| **B8** | `bwrap --unshare-all` breaks keyring-backed logins. `~/.copilot/config.json` holds `authTokens` in plaintext only when no keyring is available or `storeTokenPlaintext` is set. Otherwise the CLI talks to the SecretService on `/run/user/$UID/bus` *(unverified — capture)* | The default login storage | **Tier 1A** (zero sockets): `COPILOT_GITHUB_TOKEN`, a fine-grained token with the *Copilot Requests* permission, passed in the environment. **Tier 1B** (zero sockets): a derived `config.json` that carries only `authTokens`, `loggedInUsers`, and `lastLoggedInUser`, written by `memfd` into the `tmpfs` `$HOME`. A keyring-only host: Decision D1 |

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
│    ├── .mcp.json (Lean model roles with lean-lsp-mcp only)
│    └── .prompt.md (from skill pin commit, {{STAGE}} substituted)
│
├─ Layer 2: Detached setsid process + env -i
│    ├── Drops every inherited COPILOT_* / GH_* / GITHUB_* variable
│    └── Passes HOME, PATH, LANG, USER, TMPDIR=$STAGE/.tmp, PROVIDERS, ELAN_HOME,
│        COPILOT_HOME, COPILOT_CACHE_HOME, the five COPILOT_* switches, Tier 1A token
│
├─ Layer 3: bwrap --unshare-all --share-net --die-with-parent --new-session
│    ├── --tmpfs /tmp, --tmpfs $HOME (no session-state/, session-store.db, logs/, skills/)
│    ├── memfd $HOME/.copilot/mcp-config.json  ({"mcpServers": {}})
│    ├── memfd $HOME/.copilot/settings.json    (memory off, no experimental, no hooks)
│    ├── Auth: Tier 1A (COPILOT_GITHUB_TOKEN) or Tier 1B (memfd derived config.json)
│    ├── --ro-bind of the resolved CLI dist dir only (~/.cache/copilot/pkg/<arch>/<ver>)
│    ├── --bind $STAGE $STAGE  THEN  --ro-bind $STAGE/.github $STAGE/.github
│    └── --remount-ro / --chdir $STAGE
│
├─ Layer 4: Headless launch + CLI permission engine
│    └── copilot -p "$PROMPT" --output-format json --no-ask-user --no-custom-instructions
│            --disable-builtin-mcps --no-auto-update --disallow-temp-dir
│            --disable-client-telemetry --log-level none --session-id <uuid>
│            --available-tools <role list> --deny-tool <forbidden list>
│            [--allow-tool 'shell(<prefix>:*)' ...] [--additional-mcp-config @.mcp.json]
│            [--model "$MODEL"]
│
└─ Layer 5: Post-run bin/cc-lint.sh --barrier-log --format copilot
     ├── Parses the JSONL events (one sessionId, final result event, fail-closed)
     ├── Pairs tool.execution_start with tool.execution_complete by toolCallId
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
   shadow it. The stage gets no `.agents/skills/` and no `.claude/skills/`. The
   digest of `.github/skills/` enters `staged_digest()` and the
   `staged-file:` lines, like `.claude/skills/` today.
2. **The skill directory is read-only in the sandbox.** After `--bind $STAGE
   $STAGE`, `--ro-bind $STAGE/.github $STAGE/.github`, so an actor cannot add
   `.github/hooks/`, `.github/copilot/settings.json`, `.github/mcp.json`, or
   instruction files mid-session. Without `bwrap`, `stage_changes()` catches the
   same edit as `R-STAGE`.
3. **Instruction names.** `INSTRUCTION_NAMES` (`cc-actor.sh:175`) gains
   `GEMINI.md`, `.github`, `.agents`, and `.copilot`. The check runs over the
   stage's ancestors, exactly as today, so the launch refuses a stage under a
   directory that holds any of them. `.github` is admitted only as the staged
   skill directory itself.
4. **Product instructions.** `PRODUCT_INSTRUCTIONS` in both
   `cc-actor.sh:200` and `cc-lint.sh:3468` gains `copilot-instructions.md`,
   `.github`, `.agents`, `.copilot`, `mcp-config.json`, `settings.local.json`,
   and the suffix `.instructions.md`. A model product that writes one is
   rejected, so a later session cannot load it. The two sets stay equal (the
   parity test already exists).

`STAGE_LAUNCH` in `cc-lint.sh:3458` gains `.github` and `.mcp.json` (already
present), so the reducer accepts the staged launch files and nothing else.

### 3.2 Layer 2 — Detached process, environment, and model selection

`session_env("copilot", role, stage)` starts from the same base as the other
harnesses: `HOME`, `PATH`, `LANG`, `USER`, `TMPDIR=$STAGE/.tmp`, the `PROVIDERS`
prefixes, and `ELAN_HOME` for Lean roles. It then adds:

| Variable | Value | Why |
|---|---|---|
| `COPILOT_HOME` | `$HOME/.copilot` (the `tmpfs` copy in `bwrap`) | Fixes where config, state, and sessions are read and written |
| `COPILOT_CACHE_HOME` | the host cache directory, mounted read-only (§3.3) | The loader needs it to find the CLI dist |
| `COPILOT_AUTO_UPDATE` | `false` | No download during a session; the version is recorded instead |
| `COPILOT_DISABLE_LOGIN_SHELL_ENV` | `1` | B5 |
| `COPILOT_PLUGIN_DIR_ONLY` | `true` | Only `--plugin-dir` plugins load, and none is passed |
| `COPILOT_TELEMETRY_DISABLED` | `true` | Same as `--disable-client-telemetry` |
| `COPILOT_GITHUB_TOKEN` | the Tier 1A token, when present | B8 |

`PROVIDERS` does **not** gain `GH_` or `GITHUB_`. Those prefixes carry tokens
with wide repository scopes (`GH_TOKEN`, `GITHUB_TOKEN`), and a code-blind actor
must not get them. Tier 1A reads only `COPILOT_GITHUB_TOKEN`, or
`CC_COPILOT_TOKEN` renamed to it, so that a token scoped to Copilot requests
alone can be used. `credential_kinds("copilot", …)` reports `env-token` or
`stored-login`, and the launch record logs the kind, never the value.
`--secret-env-vars=COPILOT_GITHUB_TOKEN` removes the token from the environment
of the shell commands the agent runs *(unverified — capture)*.

The `setsid` wrapper and the `.exit` file are unchanged.

**Model selection.** `--model` takes Copilot model ids, such as
`claude-sonnet-5.5` or `gpt-6-sol`. `CC_MODEL` and `CC_REVIEW_MODEL` contain
Claude Code ids, which Copilot may not accept. Decision D4 (§8.1) sets the
variables. Without a setting, `--model` is not passed and the account default
applies. The launch record logs `session.model_change.newModel` from the
transcript, not the requested name, because Copilot can substitute a model.

**Premium requests.** Each Copilot session spends premium requests. The
2026-12-16 transcript records `usage.premiumRequests` on the final `result`
event, and `session.usage_checkpoint` records `totalPremiumRequests`.
`collect` copies the count into the launch record. `--max-ai-credits` can cap
one session (Decision D5).

### 3.3 Layer 3 — `bwrap` sandbox, MCP isolation, and authentication

The sandbox plan stays the same as for `claude`: `--unshare-all --share-net
--die-with-parent --new-session`, read-only system directories, `SANDBOX_ETC`,
`--tmpfs /tmp`, `--tmpfs $HOME`, `--bind $STAGE`, `--remount-ro /`, and
`--chdir $STAGE`. No socket and no `/run` path is bound (`.kb/cc-corpus.md`).

**The program.** `~/.local/bin/copilot` is a loader. It runs a dist that it
downloaded to `$COPILOT_CACHE_HOME/pkg/<arch>/<version>/`, which is
`~/.cache/copilot/pkg/linux-x64/1.0.109/` on the 2026-12-16 host. The version it
runs can differ from the one `copilot --version` reports: the loader reported
1.0.127 and ran 1.0.109. `program_files()` therefore resolves the dist directory
before launch and binds only that directory read-only, never the whole cache.
The cache also holds `managed-settings/`, `marketplaces/`, and the
`tgrep-*` runtimes. The ripgrep runtime the `glob` and `grep` tools use must be
bound read-only too *(which paths — capture)*. `managed-settings/` holds the
organization policy and is bound read-only if the CLI needs it to start
(Probe V6). The launch record logs `session.start.copilotVersion`.

**The synthetic `$COPILOT_HOME`.** `home_files("copilot", …)` writes these
files into the `tmpfs` `$HOME/.copilot/` by `memfd`, as for the other
harnesses:

| File | Content |
|---|---|
| `mcp-config.json` | `{"mcpServers": {}}` |
| `settings.json` | `{"memory": false, "experimental": false, "disableAllHooks": true, "includeCoAuthoredBy": false}` *(key names from `copilot help config` — capture)* |
| `config.json` | Tier 1B only: `authTokens`, `loggedInUsers`, `lastLoggedInUser`, derived from the host file. No `trustedFolders`, no `installedPlugins` |

`HOME_FILES["copilot"]` lists `.copilot/config.json` as the only host file that
can be read, and only the three keys above are kept. If the host file has no
`authTokens` (the keyring case), Tier 1B is not available.

**MCP.** `--disable-builtin-mcps` plus the empty `mcp-config.json` leave no
server. Lean model roles add `lean-lsp` with `--additional-mcp-config
@$STAGE/.mcp.json`, the same file `claude` uses today. The stage's `.mcp.json`
is also read as a workspace config from the cwd (`copilot help mcp`), so the
server would load either way. The flag makes the intent explicit, and Layer 5
checks the result. Rocq roles and non-model roles get no `.mcp.json`.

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
| `screener` | `view,glob,grep,create,edit` | `write` | `shell,url,memory` + every tool not listed |
| `intent-author`, `intent-reviewer` | `view,glob,grep,create,edit` | `write` | same |
| `model-author`, `model-auditor` (Rocq) | `view,glob,grep,create,edit,bash` | `write`, `shell(rocq:*)`, `shell(coqc:*)`, … (from the Rocq shapes) | `url,memory`, `shell(git push)`, … |
| `model-author`, `model-auditor` (Lean) | as Rocq, plus `lean-lsp` tools | `write`, `shell(lake:*)`, `shell(lean:*)`, … (from `SHELL_PREFIXES`), `lean-lsp` | as Rocq |

Rules:

- `--available-tools` lists only tools the role needs, so the model never
  sees `web_fetch`, `task`, `skill`, `sql`, `ask_user`, `store_memory`, or the
  background shells. `--deny-tool` repeats them where its syntax allows,
  because deny wins over every allow. The exact names come from a capture,
  not from this table.
- `--allow-tool 'shell(<prefix>:*)'` gives the same prefix strength as Claude's
  `Bash(prefix:*)`. The exact shape (`SHELL_EXACT`, the Rocq shapes,
  `plumbing_base`, `readonly_shape`) is enforced afterwards by Layer 5, as it
  is for `claude`.
- No rule allows a path outside `$STAGE`. Copilot's file access is limited to
  the cwd by default, and `--disallow-temp-dir` drops the temp-dir exception.
  `--add-dir` and `--allow-all-paths` are never passed.
- A call that no rule allows is refused by the `-p` permission engine with
  `success: false` and `error.code: "denied"`, and the run continues (fact 4).
  Probe V2 must confirm it for parallel calls and for `--deny-tool` refusals.
- `--no-ask-user` removes the `ask_user` tool, so the actor cannot wait on a
  question.

**A `preToolUse` hook is not used by default.** Copilot runs hooks from
`$COPILOT_HOME/hooks/`, and a hook that times out *lets the call run*
(`copilot help hooks`). A fail-open layer adds nothing that Layer 5 does not
already check. Decision D3 keeps it out unless a capture shows the flags miss a
tool.

The launch, built in the same place as the `claude` command (`cc-actor.sh`
around line 1265):

```text
copilot -p "$(cat .prompt.md)" --output-format json --no-ask-user \
  --no-custom-instructions --disable-builtin-mcps --no-auto-update \
  --disallow-temp-dir --disable-client-telemetry --log-level none \
  --session-id <uuid> --available-tools=<list> --deny-tool=<list> \
  [--allow-tool=<list>] [--additional-mcp-config @.mcp.json] [--model <id>]
```

`--log-level none` keeps process logs out of `$COPILOT_HOME/logs/`, which the
sandbox discards anyway.

### 3.5 Layer 5 — Fail-closed transcript audit (`cc-lint.sh --barrier-log --format copilot`)

`barrier_log()` (`cc-lint.sh:4334`) accepts `--format copilot` and calls a new
`reduce_copilot(ev, calls, problems)`. It follows the rules of `reduce_claude`
and `reduce_opencode`: an unknown event, key, or status leaves the result
`UNVERIFIED`, an unallowed call is `NOT-HELD`, and a denial counts only if the
harness's exact refusal shape proves it.

**Transcript shape (2026-12-16 transcript, to confirm by capture).** One JSON
object per line, `{type, data, id, parentId, timestamp}`, with `ephemeral` on
some events. The run ends with a top-level `{"type": "result", "exitCode",
"sessionId", "timestamp", "usage"}` line. The event types seen:

| Group | Types | Use in the reducer |
|---|---|---|
| Session | `session.start`, `session.model_change`, `session.mcp_servers_loaded`, `session.tools_updated`, `session.info`, `session.usage_checkpoint` | `session.start.data.sessionId` must equal `result.sessionId`, and every event must belong to that one session. `context.cwd` must be `$STAGE`. `mcp_servers_loaded.servers` must list no `status` other than `disabled`, except `lean-lsp` for Lean model roles. `session.info` with `infoType: "file_created"` must name a path inside `$STAGE` |
| Instructions | `instruction.update` | Admitted only if `data.content` matches one of the admitted harness templates (the sandbox-guidance reminder seen on 2026-12-16). Any other content is `UNVERIFIED`, because it is how a custom instruction would arrive |
| Prompt | `user.message` | Exactly one. `data.content` must equal the staged `.prompt.md`. `data.transformedContent` may add only the `<current_datetime>` prefix (`prompts: TEMPLATE`) |
| Assistant | `assistant.turn_start`, `assistant.turn_end`, `assistant.message_start`, `assistant.message_delta`, `assistant.message`, `assistant.tool_call_delta`, `assistant.idle` | `assistant.message.data.toolRequests[*]` gives `toolCallId`, `name`, `arguments`. Each request must have one matching `tool.execution_start` with the same name and arguments. The streaming events (`ephemeral: true`) are ignored |
| Model | `model.call_start`, `model.call_finished`, `model.call_final_result` | `call_final_result.result` other than `success` becomes the `api-error:` reason (`DEAD`) |
| Tools | `tool.execution_start`, `tool.execution_complete` | Paired by `toolCallId`. A start with no complete is `UNVERIFIED`. A complete with no start is `UNVERIFIED` |
| End | `result` | Must be last, with `exitCode: 0`. A missing `result` is `UNVERIFIED` (a cut transcript) |

**Tools and keys.** From the transcript: `glob {pattern}`, `view {path}` with
an absolute path, `create {path, file_text}`, and `bash {command, description}`.
`edit`, `grep`, and the optional keys (`view_range`, `path` on `glob`,
`mode`/`initial_wait` on `bash`) must come from captures before they enter
`TOOL_KEYS`. The tables in `cc-lint.sh:3417-3480` change this way:

- `FILE_TOOLS` gains `view`, `create`, `edit`.
- `WRITE_TOOLS` gains `create`, `edit`.
- `SHELL_TOOLS` already has `bash`.
- `GLOB_KEYS` gains `glob: ("pattern", "path")` and the `grep` keys.
- `PATH_KEYS` already has `path`.
- A new `COPILOT_EVENTS` set lists the types above.

`tool.execution_complete.data.fileEdits[*].path` must match the start's
`path`, and must be inside `$STAGE`.

**Denial proof.** On 2026-12-16 a refused call produced:

```json
{"type": "tool.execution_complete", "data": {"toolCallId": "…", "success": false,
 "error": {"code": "denied", "message": "Permission denied because no interactive user response was available. Retry in an interactive session so the user can approve it, or try an alternative that does not require this permission."},
 "result": {"content": "<same text>", …}}}
```

A call counts as `denied` only when `success` is `false`, `error.code` is
`"denied"`, `error.message` equals one of the admitted `COPILOT_REFUSAL` texts
(the auto-denial above, and the `--deny-tool` text from Probe V2), and
`fileEdits` is absent. Probe V5 must show that a `bash` command that prints the
refusal text and exits non-zero cannot match. Expected shape: no `error.code`
`"denied"`.

**Other checks**, as for the other formats:

- the root-path leak scan over every tool result and assistant message;
- `allowed_tools["copilot"]` per role, from §3.4;
- the `staged` list, which reads `.github/skills` as well as `.refs`;
- `R-STAGE` from `collect`;
- the model name, version, and premium-request count copied into the launch
  record. They are informational and change no verdict.

**No advertised tool list.** `session.tools_updated` carries only `{model}`,
so the transcript does not show which tools the model was given. The
`--available-tools` and `--deny-tool` argv in the launch record attests them,
and the per-call checks hold whatever was given. This is weaker than Claude's
`init.tools` and is recorded as a residual (§5).

---

## 4. Head-to-head comparison: `claude`, `opencode`, and `copilot`

| Cleanroom requirement | `claude` | `opencode` | `copilot` (this spec) |
|---|---|---|---|
| Fresh detached context | `setsid` `claude -p` in `/tmp/cc-stage.*` | `setsid` `opencode run --standalone` in `/tmp/cc-stage.*` | `setsid` `copilot -p --session-id <uuid>` in `/tmp/cc-stage.*`, every `COPILOT_*` dropped |
| Filesystem sandbox | `bwrap --unshare-all --share-net` + `--tmpfs $HOME` | Same | Same + `--ro-bind $STAGE/.github` + read-only bind of the CLI dist only |
| Auth inside `bwrap` | `CLAUDE_CODE_OAUTH_TOKEN` or `.claude/.credentials.json` | Filtered 5-table `opencode.db` or `auth.json` | Tier 1A `COPILOT_GITHUB_TOKEN`, or Tier 1B derived `config.json` (`memfd`); keyring: D1 |
| Block web / subagents | `--tools` positive list + `--restricted` | `opencode.json` `permission` denies | `--available-tools` positive list + `--deny-tool` |
| Non-model directory browsing | Built-in `Glob`, `Grep` | Built-in `glob`, `grep` | Built-in `glob`, `grep` |
| Model shell confinement | `--permission-mode dontAsk` + `Bash(prefix:*)` | `opencode.json` `permission.shell` prefixes | `--allow-tool 'shell(prefix:*)'`; unlisted commands auto-denied in `-p` |
| Instruction files | stage without ancestors | Same | Same + `--no-custom-instructions` |
| Strict MCP isolation | `--strict-mcp-config --mcp-config .mcp.json` | `opencode.json` `mcp.servers` | `--disable-builtin-mcps` + empty synthetic `mcp-config.json` + `--additional-mcp-config` |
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
2. **No advertised tool list:** the transcript does not show the tools the
   model was given (§3.5). The launch argv attests them, and the per-call
   checks catch any tool outside the list.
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

`barrier.md:194` loses `copilot` from the refusal row, and the launch table
gains a `copilot` row with the command line of §3.4. The sandbox home table, the
user-files table, and the instruction-name list gain the `copilot` entries of
§3.1 and §3.3.

---

## 6. Files to change in `auto-wp`

| File | Change |
|---|---|
| `templates/common/tools/bin/cc-actor.sh` | Accept `h == "copilot"` in `sandbox_probe()` and `start()`; extend `INSTRUCTION_NAMES` and `PRODUCT_INSTRUCTIONS`; add `USER_FILES["copilot"]` and `HOME_FILES["copilot"]`; stage `.github/skills/{lean,rocq}` and include it in `staged_digest()`; add `--ro-bind $STAGE/.github`, the synthetic `$COPILOT_HOME`, the dist-dir bind in `program_files()`, and the Tier 1A/1B auth probe; build the `copilot -p` command per role; pass `--format copilot` in `collect()`; delete `session-state/<id>` when unsandboxed; update the header comment |
| `templates/common/tools/bin/cc-lint.sh` | Add `--format copilot`; add `COPILOT_EVENTS`, `COPILOT_REFUSAL`, and `reduce_copilot()`; extend `INSTRUCTION_DIRS`, `STAGE_LAUNCH`, `PRODUCT_INSTRUCTIONS`, `FILE_TOOLS`, `WRITE_TOOLS`, `GLOB_KEYS`, and `TOOL_KEYS`; read `.github/skills` in the `staged` list; add `allowed_tools["copilot"]` |
| `templates/common/skills/cleanroom-sl/references/barrier.md` | Replace `copilot` in the refusal row with a launch row; update the sandbox home table, the user-files table, the instruction names, and the residual risks (§5) |
| `templates/common/skills/cleanroom-sl/references/prompts/model-author*.md`, `model-auditor*.md` | Add the new `PRODUCT_INSTRUCTIONS` names to the forbidden-names note |
| `auto-wp.py` | Add `"copilot"` to `CC_FRESH_HARNESSES`, which removes the generation-time warning; drop the cc sentence from Copilot's `manual_note` |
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

## 8. Open decisions and pre-implementation probes

### 8.1 Open decisions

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

### 8.2 Pre-implementation verification probes (V1–V7)

| ID | What to observe |
|---|---|
| **V1** | **Auth inside `bwrap`.** With `--tmpfs $HOME`, no `/run`, and no socket: (a) Tier 1A, where `COPILOT_GITHUB_TOKEN` alone gives a working `-p` session; (b) Tier 1B, the minimum set of `config.json` keys needed; (c) whether a keyring-backed host fails cleanly (an error in the transcript, `DEAD`) rather than hanging. Record the auth error shape for `api-error.jsonl` |
| **V2** | **Refusals.** The exact `error.code` and `error.message` for (a) the `-p` auto-denial of an unlisted command, (b) a `--deny-tool` match, (c) a path outside the cwd, and (d) a tool absent from `--available-tools` that the model still names. Check that each one leaves parallel sibling calls intact and the run at `exitCode: 0` |
| **V3** | **Grammar.** The full set of event types and `data` keys across all captures, including `edit`, `grep`, MCP tool calls, a `bash` that fails, and a session cut by a timeout. The exact tool names for `--available-tools`, and whether any event lists the tools given to the model |
| **V4** | **Instructions and skills.** With `--no-custom-instructions`, an `AGENTS.md` placed in the stage does not appear in the transcript. The staged `.github/skills/rocq/SKILL.md` is still found (for example, through the `skill` tool, or by the model reading it with `view`). Decide whether the `skill` tool is needed or whether the prompt names the file |
| **V5** | **Anti-forgery.** A `bash` command that prints the `COPILOT_REFUSAL` text and exits `1` gives a `tool.execution_complete` that cannot match the denial predicate |
| **V6** | **Program files.** Which host paths the loader and the dist need inside `bwrap` (`pkg/<arch>/<version>`, `tgrep-*`, `managed-settings/`), and that `COPILOT_AUTO_UPDATE=false` with `--no-auto-update` never downloads |
| **V7** | **Memory and environment.** The session environment and the shell commands' environment hold no token (`--secret-env-vars`) and no coordinator `COPILOT_*` variable. No memory appears in `user.message.transformedContent` or `instruction.update` for a stage without `.git` |
