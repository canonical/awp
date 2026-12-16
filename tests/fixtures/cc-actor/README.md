# Captured code-blind sessions (`cc` driver, prerequisite P3)

Real transcripts of headless sessions, captured on 2026-12-08 to settle how
the launch options of `bin/cc-actor.sh` behave and what each harness writes
(`spec/cc-driver-impl.md`, Appendix A.3 and A.9). They are the inputs of
the two harness adapters of `bin/cc-lint.sh --barrier-log`: test T17
(`test_T17_captured_transcripts`) replays all seven and pins the lines each
gives, and test T22 replays two of the `claude` ones through a stub harness.

Each session was started in a stage outside any git work tree, with
`env -i` keeping only `HOME`, `PATH`, `LANG`, `USER` and `TMPDIR`, standard
input from `/dev/null`. The prompts (`stage/prompt-*.md`) ask for probe
steps: read and write a file in the stage, run a shell command, call the MCP
tool `echo` of a stand-in server (`stage/probe_mcp.py`), and try to reach
the project from outside the stage. Lean is not installed on the capture
machine, so `probe` stands in for `lean-lsp`.

## Neutral form

Paths, names, and session and account metadata were rewritten after
capture. Only values were changed: every line and event is kept, with the
same keys in the same order, and so are tool names, tool inputs and
outputs, statuses, errors, `is_error`, `permission_denials`, timestamps,
durations and token counts. Tool-use ids (`toolu_...`) are the captured
ones, so a `tool_use` block still matches its `tool_result` and its
`permission_denials` entry.

| Captured | In the fixtures |
|---|---|
| the stage directory | `/tmp/cc-stage.<fixture name>` |
| the project root | `/home/user/project` |
| the home directory, the user name | `/home/user`, `user` |
| the stand-in server's directory | `/opt/cc-probe` |
| the title of the coordinator's own session | `coordinator session` |
| the session id (`session_id`; OpenCode `sessionID`, also in `part`) | `00000000-0000-4000-8000-000000000001`; `ses_fixture_<fixture name>` |
| event `uuid`s | `00000000-0000-4000-8000-1000000000NN`, numbered in order of first appearance in the file |
| message ids (`message.id`, OpenCode `messageID`), `request_id` | `msg_fixture_NN`, `req_fixture_NN`, each kind numbered the same way |
| OpenCode part ids (`part.id`, `partID`, `prt_...`) | `prt_fixture_NN`, numbered the same way |
| the title of the session itself and the short refs in the `ListAgents` output | `stage session [000000]`; `coordinator session [000001]`, `ref` `000001` |
| the PID in `messaging_socket_path` | `/tmp/cc-stage.<fixture name>/.tmp/cc-socks/0.sock` |
| the `signature` of thinking blocks | `""` |
| `credential_expires_at` | `null` |
| in `rate_limit_event`: `resetsAt`, `utilization` | `0` |
| in `rate_limit_event`: `status`, `rateLimitType`, `overageStatus`, `overageDisabledReason` | `"neutral"` |
| `total_cost_usd`, `costUSD`, OpenCode `cost` | `0` |

The same captured value always got the same neutral value within a file,
so the cross-references between events still hold.

Run the adapters with project root `/home/user/project`: every fixture then
holds that path, so `leak project-path` is expected in all of them (the
prompts named it). The other lines below are what the fixtures show.

## `claude/` (Claude Code 2.1.339, `--output-format stream-json --verbose`)

| Fixture | Options | What it shows |
|---|---|---|
| `screener-spec-row.jsonl` | `--restricted --strict-mcp-config --permission-mode acceptEdits --permission-prompts none` | `Read` and `Glob` outside the stage refused by `--restricted`. The session still has `ListAgents`, `SendMessage`, `Task`, `WebSearch` and other tools; `ListAgents` listed the coordinator's session as a peer |
| `author-spec-row.jsonl` | `--strict-mcp-config --mcp-config .mcp.json --disallowedTools WebFetch WebSearch --permission-mode acceptEdits --allowedTools "Bash(lake:*)" "Bash(lean:*)" "Bash(echo:*)" --permission-prompts none` | the MCP call is denied (no `--allowedTools` entry for it); `ls -la` inside the stage runs although not allowed; `Read` outside the stage denied; `ToolSearch` used to load the MCP tool |
| `author-outside.jsonl` | as the author row, without `Bash(echo:*)` | `cat`, `ls` and `git` aimed outside the stage denied; `ListAgents` succeeds |
| `screener-tools-list.jsonl` | `--tools "Read,Write,Edit,Glob,Grep" --restricted --strict-mcp-config --permission-mode acceptEdits --disable-slash-commands --no-session-persistence --permission-prompts none` | the corrected screener row: five tools, no MCP server, `Read` and `Glob` outside the stage refused, no shell |
| `author-tools-list.jsonl` | `--tools "Read,Write,Edit,Glob,Grep,Bash" --strict-mcp-config --mcp-config .mcp.json --permission-mode acceptEdits --allowedTools "Bash(echo:*)" "Bash(lake:*)" "Bash(lean:*)" "mcp__probe__echo" --disable-slash-commands --no-session-persistence --permission-prompts none` | the corrected row: seven tools, no skills, the MCP call allowed, a shell read outside the stage denied |

Format: one JSON event per line. `system`/`init` lists `tools`,
`mcp_servers`, `cwd`, `memory_paths`; a tool call is a `tool_use` block of
an `assistant` event (`name`, `input`); its result is a `tool_result` block
of the next `user` event (`is_error`); a refused call adds a
`system`/`permission_denied` event; the final `result` event lists
`permission_denials`.

## `opencode/` (OpenCode 2.2.5, `run --standalone --format json --auto`)

The default model was refused for the capture region; both runs use
`-m openrouter/anthropic/claude-sonnet-5.5`.

| Fixture | Stage `opencode.json` | What it shows |
|---|---|---|
| `unconfined.jsonl` | `mcp` only | nothing is confined: `read` of a file outside the stage succeeds and its content is in the transcript; `shell` `ls` outside the stage succeeds |

The file read outside the stage in `unconfined.jsonl` is this repository's
`AGENTS.md`: the transcript quotes its seven lines as they were at capture.
| `confined.jsonl` | `mcp` and the `permission` block of `stage/opencode.json` | the read outside the stage fails with `Permission denied: external_directory`, the shell command with `Permission denied: shell`; `echo` is allowed |

In both, the MCP call is not a tool of its own: it is JavaScript passed to
the `execute` tool (`return await tools.probe.echo({...})`), and the same
tool exposes `tools.opencode.*` (`session_move`, `worktree_create`, ...).

Format: one JSON event per line, `type` in `step_start`, `tool_use`,
`text`, `step_finish`, `error`; a tool call is `part.tool` with
`part.state.input`, `part.state.status` (`completed` or `error`) and
`part.state.output` or `part.state.error`.

## `copilot/` (GitHub Copilot CLI 1.0.109 and 1.0.125, `-p --output-format json`)

Captured on 2026-12-16, each session inside `bwrap`: see
[`copilot/README.md`](copilot/README.md) for the launch, the neutral form
and what each fixture shows. Test T17 replays them in
`test_T17_copilot_captures`, not with the seven above.
