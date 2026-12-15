# `agy` (Google Antigravity CLI) container spike report

Date: 2026-12-15.
Harness version observed: `agy 1.5.31` (Linux `x86_64` ELF, `352,691,176` bytes).
Environment: throwaway Ubuntu 24.04 LTS amd64 LXD container (`autowp-agy-spike`,
deleted after the spike) and host `bwrap 0.11.1` stages with tmpfs `HOME`.
All user emails, host paths, and conversation IDs in excerpts below are
neutralized.

This report answers items (a)–(g) of [`design/agy-as-harness.md`](../agy-as-harness.md)
§3, applies each §3 decision gate, and resolves the open questions of §8.

---

## Summary of answers and §3 gate decisions

| Item | Observed result | Gate / design decision |
|---|---|---|
| (a) Installer, checksums, auto-update, non-root | `install.sh` fetches `manifests/linux_{amd64,arm64}.json`, returning a GCS tarball URL containing an opaque build ID (`1.5.31-6688508300099584`) and a `sha512`. No GitHub release or npm package exists. No documented flag or env var disables background self-update. Binary runs cleanly as non-root `ubuntu` from `/opt/autowp/agy/bin/agy` symlinked to `/usr/local/bin/agy`. | Pin `AGY_VERSION=1.5.31`, `AGY_BUILD=6688508300099584`, and per-arch `sha256` digests in `templates/common/harness/agy.sh`; verify with `sha256sum -c --quiet -` (no `curl \| bash`). Root-owned `0755` binary under `/opt/autowp/agy/bin/agy` prevents non-root self-replacement. No Renovate `# renovate:` datasource can track the build ID + digests. |
| (b) Skill discovery, `/time-loop`, `.agents -> config`, MCP | All 28 C skills and all 21 Rust skills load through `.agents -> config`. Typing `/time-loop <dir> N` in TUI expands and loads `.agents/skills/time-loop/SKILL.md` directly in both C and Rust. No `<user_rules>` loaded from `config/auto-wp.json` or `config/commands/`. `agy mcp list` works without login; `agy mcp add --type stdio <name> -- <bin>` writes `~/.gemini/config/mcp_config.json`. | Keep the five links of `auto-wp.md` §3.3 unchanged (Q3). Entry point is typed `/time-loop <dir> N` (same as Claude Code and OpenCode). Wire `agy` in `mcp-register.sh`. |
| (c) Credentials in minimal container | No session D-Bus / Secret Service in stock Ubuntu 24.04 container. `agy login --no-browser` prints the Google OAuth PKCE URL and prompts for the code; OAuth login is stored on disk at `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` (+ `-session`, mode `0600`). `GEMINI_API_KEY` + `"modelProvider": "gemini"` in `settings.json` (or `--settings`) skips sign-in in both TUI (header shows `Gemini API key`) and `agy -p`. | Use `HARNESS_CREDENTIAL=file` with `GEMINI_API_KEY` (`AUTOWP_TOKEN_FILE` default `~/.config/auto-wp/agy-api-key`); `persisted` mode is not required. Document `agy login --no-browser` and `GEMINI_API_KEY` in `agy.readme.md`. |
| (d) Idle prompt & first-start dialogs | `--dangerously-skip-permissions` does **not** suppress onboarding (`Welcome to Antigravity CLI!` color scheme wizard) or workspace trust (`Do you trust the contents of this project?`). Writing `~/.gemini/antigravity-cli/cache/onboarding.json` (`onboardingComplete: true`, `consumerOnboardingComplete: true`) and `settings.json` (`trustedWorkspaces: ["<dir>"]`) suppresses all dialogs and lands on the idle box showing `? for shortcuts`. | `HARNESS_PROMPT_RE='\? for shortcuts'` (absent during onboarding, trust prompt, and active turns which display `esc to cancel`). `harness_trust` writes both `cache/onboarding.json` and `settings.json`. |
| (e) Transcripts & `stream-json` schema | Interactive sessions write JSONL to `~/.gemini/antigravity-cli/brain/<id>/.system_generated/logs/transcript.jsonl` (plus `transcript_full.jsonl` and SQLite `conversations/<id>.db*`). Invoking `/time-loop` writes `<SKILL>The user has explicitly invoked the (time-loop) skill.` and `.agents/skills/time-loop/SKILL.md` in step 0. `agy -p --output-format stream-json` emits `init`, `step_update` (`user_input`, `agent_response`, `tool`, `subagent`, `system_message`, `error_message`), and `result`. | `harness_transcript` selects newest `transcript.jsonl`; `harness_confirm` matches `<SKILL>The user has explicitly invoked the (<name>) skill\.` or `\.agents/skills/<name>/SKILL\.md`. K3 allowlists `\.gemini`. |
| (f) Heartbeat & delegation | `schedule` (`DurationSeconds=5`) fired across an idle period in interactive TUI and reactively woke the session to write `wake_proof.txt`. `invoke_subagent` spawned `research` and returned its reply via `send_message`. `manage_task` / `manage_subagents` stop tasks/subagents. | Use native `schedule` (one-shot + cron watchdog), `invoke_subagent`/`send_message`, and `manage_task`/`manage_subagents` in `time-loop/SKILL.md`. External `time-loop-watchdog.py` is not needed. Multi-hour compaction survival remains to be confirmed by a Level 3 campaign. |
| (g) `cc` driver confinement inside `bwrap` | **Cannot confine tools, shell, and MCP at the harness boundary** (details below): default `agy -p` runs `search_web` and `invoke_subagent` despite `deny` rules; custom `--agent` lacks directory-listing/glob/grep tools for shell-less roles; `permissions` (`Deny > Ask > Allow`) cannot deny unlisted commands without aborting the entire headless turn and cancelling parallel calls as empty `DONE` events; no `--strict-mcp-config` exists outside `bwrap`. | **Drop Phase 3 per §3 decision gate.** Keep `agy` refused by `cc-actor.sh` with `no-fresh-context`, pin the refusal in `TestCcActor`, and document the verified findings in `barrier.md`, `design/cc-driver-impl.md`, and `docs/limitations.md`. |

---

## Detailed observations

### (a) Installer, release layout, checksums, auto-update, non-root execution

Fetched `https://antigravity.google/cli/install.sh` without executing it:

- Release manifest endpoint:
  `https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/<platform>.json`
  where `<platform>` is `linux_amd64` or `linux_arm64` (also `linux_{amd64,arm64}_musl`).
- Manifest queries on 2026-12-15:

```json
// linux_amd64.json
{
  "version": "1.5.31",
  "url": "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.31-6688508300099584/linux-x64/cli_linux_x64.tar.gz",
  "sha512": "b9ac5518d117a83a2e785a9d8e82f923a3b90fc2babf412fce90d374d82627a1b40e3b54896420e70b2cb2ecbdd92ba83f14b1400ca543d377da1ade3437bb9b"
}

// linux_arm64.json
{
  "version": "1.5.31",
  "url": "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.31-6688508300099584/linux-arm/cli_linux_arm64.tar.gz",
  "sha512": "1d9356f01104f43ad851009ad0afd28edf909fe8e3d217469714841a44e38f788617468fa46990b95a53d3e56b7fe3602b76dc8781364215ddd6d498cd1527b9"
}
```

- Verified both archives directly from GCS:
  - Both tarballs contain a single executable `antigravity` (`352,691,176` bytes x64; `331,633,640` bytes arm64).
  - Both matched their manifest `sha512` byte for byte.
  - Measured `sha256sum`:
    - `cli_linux_x64.tar.gz`: `5aa8b7ef5fe9c5d008bfceeb9db6ad9519f5a4be4b32d15711e5991e9138d076`
    - `cli_linux_arm64.tar.gz`: `821aa8ed33fc494b53f178b1a77b6fb9e9bbb4fd3f9e41ea32fb6ded19be4d08`
- `https://antigravity.google/api/releases.json` lists CLI versions (lagging at `1.5.30` on 2026-12-15) without the GCS build ID or checksums, so Renovate cannot automatically bump `AGY_VERSION` alone.
- Auto-update: `install.sh` states *"The Antigravity CLI automatically self-updates in the background during regular runs"*. Neither `agy --help`, `agy update --help`, nor the public CLI reference (`antigravity.google/docs/cli/reference.md`, `settings.md`) documents a setting or environment variable to disable self-updates. Installing the binary root-owned (`0755`) under `/opt/autowp/agy/bin/agy` symlinked to `/usr/local/bin/agy` prevents the non-root workshop/container user (`ubuntu` / `workshop`) from overwriting it in place.
- Verified inside `autowp-agy-spike`: the pinned `sha256sum -c` snippet downloaded `1.5.31` as `root`, installed to `/opt/autowp/agy/bin/agy` with symlink `/usr/local/bin/agy`, printed `1.5.31`, and then executed cleanly as non-root `ubuntu` (`which agy` → `/usr/local/bin/agy`, `agy --version` → `1.5.31`).

---

### (b) Skill discovery, `/time-loop`, `.agents -> config`, MCP registration

In generated C (`proj-c`) and Rust (`proj-rust`) projects:

- **Skill discovery (`agy -p` inside `bwrap`)**:
  - C project: all 28 manifest skills discovered (`cc-eal7`, `cc7-sl`, `cleanroom-sl`, `directory-structure`, `ebios-risk-manager`, `ebios-sl`, `fips-sl`, `frama-c`, `frama-c-api`, `frama-c-internals`, `frama-c-launch`, `frama-c-monitoring`, `framac-sl`, `lean`, `linux-api`, `model-acsl-monitoring`, `model-acsl-sl`, `ocaml`, `polish-skill`, `rmf-sl`, `rocq`, `sl-auditor`, `sl-builder`, `sl-internal`, `sl-monitoring-sl`, `stride`, `time-loop`, `workshop`).
  - Rust project: all 21 manifest skills discovered (`cc-eal7`, `cc7-sl`, `cleanroom-sl`, `creusot`, `creusot-monitoring`, `creusot-sl`, `directory-structure`, `ebios-risk-manager`, `ebios-sl`, `fips-sl`, `lean`, `polish-skill`, `rmf-sl`, `rocq`, `sl-auditor`, `sl-builder`, `sl-internal`, `sl-monitoring-sl`, `stride`, `time-loop`, `workshop`).
  - Both reported: `No <user_rules> or workspace rules are loaded.` Neither `config/auto-wp.json` nor `config/commands/` is treated as rules or configuration (Q3 settled).
- **TUI `/time-loop` invocation**:
  - Typing `/time` in `tmux` in both `proj-c` and `proj-rust` opened the typeahead showing `/time-loop` with the `SKILL.md` description.
  - Sending `/time-loop dummy 1` + `Enter` in `proj-c` expanded `.agents/skills/time-loop/SKILL.md` into step 0 of the session and began executing the loop.
- **MCP registration without login** (inside `autowp-agy-spike`):
  - `agy mcp list` exited `0`: `No MCP servers configured.`
  - `agy mcp add --type stdio framac -- /bin/true` exited `0`: `Added MCP server "framac" (stdio)` and wrote `~/.gemini/config/mcp_config.json`:
    ```json
    {
      "mcpServers": {
        "framac": {
          "command": "/bin/true",
          "disabled": false
        }
      }
    }
    ```
  - Subsequent `agy mcp list` printed:
    ```text
    NAME    TYPE   STATUS   COMMAND/URL
    framac  stdio  enabled  /bin/true
    ```

---

### (c) Credentials in a minimal container

Inside `autowp-agy-spike` (Ubuntu 24.04 minimal image, no `DBUS_SESSION_BUS_ADDRESS`, no Secret Service):

- `agy login --status` exited `1`: `Error: not signed in; run 'agy login' to sign in`.
- `agy login --no-browser` printed the Google OAuth PKCE URL and prompted `Paste the authorization code (or full callback URL) and press Enter:` (exited `1` on EOF).
- On a signed-in host, OAuth credentials reside on disk at:
  - `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` (mode `0600`)
  - `~/.gemini/antigravity-cli/antigravity-oauth-token-unified-session` (mode `0600`)
  Verified inside `bwrap` with an empty tmpfs `HOME`: binding only those two files (without `/etc/machine-id` or any other file of `~/.gemini`) makes `agy login --status` exit `0` (`Signed in as <EMAIL> (Google OAuth).`).
- **`GEMINI_API_KEY` + `"modelProvider": "gemini"`**:
  - In TUI (`settings.json` with `{"modelProvider": "gemini", "trustedWorkspaces": [...]}` and `GEMINI_API_KEY=dummy-key-test`): `agy` skipped sign-in completely and opened the main TUI showing `Gemini API key` in the header.
  - In headless mode (`GEMINI_API_KEY=dummy-key-test agy -p "say hi" --settings '{"modelProvider":"gemini"}' --output-format stream-json`): `agy` contacted `generativelanguage.googleapis.com` directly and returned a structured error event (`status: "ERROR"`, `reason: API_KEY_INVALID`, `finished_reason: "error"`, exit `3`, stderr `AGY_ERROR: {...}`).

---

### (d) TUI idle prompt and first-start dialogs

Observed in `tmux` (`200x45`) inside `autowp-agy-spike` with `agy --dangerously-skip-permissions`:

1. **Fresh `HOME` (no `onboarding.json`, no `trustedWorkspaces`)**:
   Displayed `Welcome to Antigravity CLI!` / `Choose your color scheme:` with `[Next]` and `↑/↓ Navigate · enter Confirm`. `--dangerously-skip-permissions` did **not** suppress it.
2. **With `cache/onboarding.json` (`onboardingComplete: true`, `consumerOnboardingComplete: true`), without `trustedWorkspaces`**:
   Displayed `Accessing workspace: /home/ubuntu/proj-c` / `Do you trust the contents of this project?` / `> Yes, I trust this folder` / `↑/↓ Navigate · enter Confirm`. `--dangerously-skip-permissions` did **not** suppress it. Notice the dialog contains `> Yes, I trust this folder`, so a bare `^> ` regex would false-match the trust dialog.
3. **With both `cache/onboarding.json` and `settings.json` (`trustedWorkspaces: ["/home/ubuntu/proj-c"]`)**:
   Skipped every dialog and landed directly on the idle input box:

```text
      ▄▀▀▄        Antigravity CLI 1.5.31
     ▀▀▀▀▀▀       Gemini API key
    ▀▀▀▀▀▀▀▀      Gemini 3.1 Pro (Low)
   ▄▀▀    ▀▀▄     ~/proj-c
  ▄▀▀      ▀▀▄

────────────────────────────────────────────────────────────────────────
>
────────────────────────────────────────────────────────────────────────
? for shortcuts                                     Gemini 3.1 Pro · low
```

During an active turn, the bottom bar changes from `? for shortcuts` to `esc to cancel`. Thus `HARNESS_PROMPT_RE='\? for shortcuts'` matches only the idle input-ready state.

---

### (e) Transcripts and `stream-json` schema

- **Interactive transcripts**: written as NDJSON to
  `~/.gemini/antigravity-cli/brain/<conversation-id>/.system_generated/logs/transcript.jsonl`
  (compact) and `transcript_full.jsonl`, alongside SQLite files in
  `~/.gemini/antigravity-cli/conversations/<conversation-id>.db*`.
- **Skill-load proof** (step 0 of `transcript.jsonl` after typing `/time-loop dummy 1`):

```json
{"step_index":0,"source":"USER_EXPLICIT","type":"USER_INPUT","status":"DONE","created_at":"2026-12-15T21:40:24Z","content":"<USER_REQUEST>\n/time-loop dummy 1\n</USER_REQUEST>\n<ADDITIONAL_METADATA>\n...\n/time-loop is a [Slash Command]:\n<SKILL>The user has explicitly invoked the (time-loop) skill. You must strictly follow the instructions in this skill to process their request. The path to the skill file is:\n/STAGE/proj-c/.agents/skills/time-loop/SKILL.md\nHere are its contents:\n..."}
```

- **`agy -p --output-format stream-json` NDJSON events** (captured inside `bwrap`, neutralized):
  - `init`: `{"event":"init","conversation_id":"<id>","init":{"model":"...","cwd":"/STAGE","tools":[...],"permission_mode":"request-review"}}`
  - `step_update` (`user_input`, `agent_response`, `tool`, `subagent`, `system_message`, `error_message`):
    - File read/write: `tool_name` `"read_file"` / `"write_file"`, `tool_info.parameters` `{"Path": "..."}`, `state` `"ACTIVE"` → `"DONE"` (or `"ERROR"`).
    - Shell: `tool_name` `"run_command"`, `tool_info.parameters` `{"CommandLine": "..."}`, `output`.
    - MCP: `tool_name` `"call_mcp_tool"`, `tool_info.parameters` `{"ServerName": "...", "ToolName": "...", "Arguments": {...}}`.
    - Explicit deny rule: `state: "ERROR"`, `tool_info.error`: `{"type":"TOOL_ERROR","message":"permission check failed for unsandboxed \"ls\": Permission denied for unsandboxed(ls). Matches user-configured deny rule."}`.
    - Unlisted `Ask` auto-denial in headless mode: `state: "ERROR"`, aborts the turn immediately, terminal `result` carries `"status":"SUCCESS","response":"","denied_actions":[{"action":"read_file","display_name":"ReadFile"}]` (or `{"action":"command","display_name":"Bash"}`), and stderr prints `jetski: no output produced — a tool required the "..." permission that headless mode cannot prompt for, so it was auto-denied.`
    - API error: `step_type: "error_message"`, terminal `result` has `"status":"ERROR","error":"...","finished_reason":"error"`, exit code `3`.
  - Terminal event: `{"event":"result","result":{"conversation_id":"<id>","status":"SUCCESS|ERROR|...","response":"...","duration_seconds":...,"num_turns":1,"usage":{...}}}`.

---

### (f) Heartbeat and delegation

- **Timer wake (`schedule`)**: In an interactive TUI session inside `tmux`, the agent called `schedule` with `DurationSeconds=5`, `Prompt="WAKE_FIRED_NOW"`, and ended its turn. After 5 s, `agy` reactively woke the session, executed the follow-up turn, wrote `WOKE_OK` to `wake_proof.txt`, and returned to `? for shortcuts`.
- **Subagent delegation (`invoke_subagent` / `send_message`)**: Invoking `invoke_subagent` (`TypeName="research"`, `Role="Tester"`, `Prompt="Say hi"`) launched a child conversation and delivered its reply (`Hi!`) back to the parent session.
- **Stop primitives**: `manage_task` (`Action="kill"`) stops timers, crons, and background shell tasks; `manage_subagents` (`Action="kill"` / `"kill_all"`) stops subagents.
- **Residual to confirm in Level 3**: Multi-hour survival across context compaction was not exercised in the short spike and must be confirmed by the Level 3 smoke test and campaign run.

---

### (g) `cc` driver confinement inside `bwrap` (Phase 3 gate)

Tested `agy -p` inside `bwrap` with `--settings`, `--mode`, `--sandbox`, `--disable-slash-commands`, and custom `--agent` definitions:

1. **Workspace instruction files loaded by `agy`** (verified with sentinel tokens):
   `AGENTS.md`, `GEMINI.md`, `.agents/rules/*.md`, `.agent/rules/*.md`, `_agents/rules/*.md`, `_agent/rules/*.md` (and `.gemini/config.json` `personal_customization_dir` per docs; `.gemini/GEMINI.md` and `.gemini/AGENTS.md` inside workspace were not loaded).
2. **Global `HOME` files loaded by `agy`** (verified in fake `HOME`):
   `~/.gemini/GEMINI.md`, `~/.gemini/AGENTS.md`, `~/.gemini/config/rules/`, `~/.gemini/config/skills/`, `~/.gemini/config/mcp_config.json`, `~/.gemini/antigravity-cli/settings.json`, `~/.agents/skills/`.
3. **`--disable-slash-commands` (Q4)**: Still injects all 28 staged `.agents/skills/*/SKILL.md` into `<skills>`; only prevents a leading `/` in the `-p` prompt from expanding as a slash command.
4. **`--sandbox` inside `bwrap` (Q5)**: Ran `echo sandbox_check` without error; per docs (`v1.4.4+`), `--sandbox` is a silent no-op where nested namespaces are unavailable, so `bwrap` remains the OS boundary.
5. **Why `agy -p` fails the §3 confinement gate**:
   - **Tools cannot be confined under default `agy -p` (`--settings`)**: `agy` has no `--tools` or `--disallowedTools` flag, and `permissions` covers only `read_file`, `write_file`, `read_url`, `execute_url`, `download_url`, `command`, `unsandboxed`, and `mcp`. Empirically, `search_web` ran and returned web search results despite `deny: ["read_url(*)", "execute_url(*)", "download_url(*)"]`, and `invoke_subagent` spawned a subagent and returned its reply with no permission check.
   - **Custom `--agent` tool lists leave shell-less roles without file discovery**: `agy 1.5.31` does not expose `list_dir`, `find_by_name`, or `grep_search` to models (it uses `run_command` for listing/searching); restricting a custom agent to `read_file`, `write_file`, `edit_file` leaves `intent-author` and `intent-reviewer` unable to browse `sources/`. In addition, `manage_task`, `call_mcp_tool`, `list_resources`, and `read_resource` are still injected automatically unless `excludeDefaultComponents: true` is set, which strips staged `<skills>` and agent MCP servers as well.
   - **Shell confinement fails closed in the wrong way for headless campaigns**: `permissions` evaluates **Deny > Ask > Allow**, so `deny: ["command(*)"]` overrides every `allow` prefix. Relying on `Ask` (`toolPermission: "request-review"`) causes the first unlisted command to **abort the entire headless turn** (`response: ""`, `denied_actions: [...]`) and cancels parallel sibling tool calls as `state: "DONE"` with empty `output` and no `error` — indistinguishable from a silent execution in a fail-closed barrier log.
   - **No `--strict-mcp-config` flag**: Outside `bwrap`, `agy` always reads `~/.gemini/config/mcp_config.json` (and denying `mcp(*)` also denies `lean-lsp/*` because Deny overrides Allow).

**Gate verdict**: Phase 3 is dropped for `agy 1.5.31`. `bin/cc-actor.sh` continues to refuse `agy` with `no-fresh-context` (as for `copilot` and `none`), pinned by level-1 tests and documented in `barrier.md`, `design/cc-driver-impl.md`, and `docs/limitations.md`.

---

## Resolution of §8 Open Questions

- **Q1 (installer)**: Pin `AGY_VERSION=1.5.31`, `AGY_BUILD=6688508300099584`, and both Linux `sha256` checksums in `templates/common/harness/agy.sh`; verify with `sha256sum -c --quiet -`.
- **Q2 (menu position)**: Add `4. Google Antigravity CLI (agy)` and move `None` to `5`, keeping the manual "None" choice last as when Copilot was added at 3. Update `interactive-mode.md`, `auto-wp.md`, and `tests/test_auto_wp.py` together.
- **Q3 (`.agents` link)**: No change needed; `agy` reads no rules or config from `config/auto-wp.json` or `config/commands/`.
- **Q4 (`--disable-slash-commands`)**: Does not block staged skills from `<skills>` (observed), though Phase 3 is dropped by gate (g).
- **Q5 (`--mode auto` / `--sandbox`)**: Neither can replace `bwrap`; Phase 3 is dropped by gate (g).
- **Q6 (accounts, terms, cost)**: Interactive use supports personal Google Accounts (Free/Pro/Ultra), Workspace/Gemini Enterprise, or `GEMINI_API_KEY`; automated container tests use `GEMINI_API_KEY` (Google AI Studio / Gemini Developer API, per-token billing). `agy` has no built-in spend-limit flag; enforce budgets through API quotas or Cloud billing alerts. Campaigns send third-party source code to Google under the account's terms.
- **Q7 (key in session)**: `agy 1.5.31` has no `--secret-env-vars` flag; `GEMINI_API_KEY` is inherited by shell and MCP subprocesses, as with Claude Code and OpenCode, and checked by K2.
