# Captured GitHub Copilot CLI sessions (`--format copilot`)

Real transcripts of headless sessions of GitHub Copilot CLI
(`copilot -p PROMPT --output-format json`), captured on 2026-12-16 for
Phase A of [`design/copilot-code-blind.md`](../../../../design/copilot-code-blind.md):
eight with CLI 1.0.109 on the host, seven with CLI 1.0.125 in a workshop
(*The workshop captures* below).
They are the inputs of `reduce_copilot` of `bin/cc-lint.sh --barrier-log
--format copilot`: test T17 (`test_T17_copilot_captures`) replays all
fifteen and pins the lines each gives. Every event type, tool name, input key and
refusal text the adapter admits is in one of them.

Each session ran inside `bwrap` as `bin/cc-actor.sh` starts it: the system
directories read-only, a `tmpfs` on `/tmp` and on `$HOME`, the stage bound
read-write, `--unshare-all --share-net`, `env -i` keeping `HOME`, `PATH`,
`LANG`, `USER`, `TMPDIR` and the `COPILOT_*` knobs of the launch
(`COPILOT_HOME`, `COPILOT_AUTO_UPDATE=false`,
`COPILOT_DISABLE_LOGIN_SHELL_ENV=1`, `COPILOT_PLUGIN_DIR_ONLY=true`,
`COPILOT_TELEMETRY_DISABLED=true`). The login was Tier 1B: a derived
`config.json` with only the plaintext token entries of the host login,
passed with `--file FD`. Every session had `--no-ask-user --no-auto-update
--disable-builtin-mcps --disallow-temp-dir --disable-client-telemetry
--log-level none`, a `settings.json` with memory, hooks and experimental
features off, and an empty `mcp-config.json`. The stage held `a.txt`
(`hello world`) and the prompt (`../stage/prompt-copilot-<fixture>.md`).

## Neutral form

Only values were changed: every line and event is kept, with the same keys
in the same order, and so are tool names, tool inputs and outputs,
`success`, errors, refusal texts, `fileEdits`, timestamps, durations,
token counts and the hashes of the system prompt segments and tools.

| Captured | In the fixtures |
|---|---|
| the stage directory | `/tmp/cc-stage.<fixture name>` |
| the home directory, the user name, the host name | `/home/user`, `user`, `host` |
| the session id (`sessionId`, and in the `env` output) | `00000000-0000-4000-8000-00000000000N`, N the session number |
| every other UUID (event `id`, `parentId`, `interactionId`, `turnId`, ...) | `00000000-0000-4000-8000-1NNNNNNNNNNN`, numbered in order of first appearance in the file |
| message ids (`msg_...`), request ids | `msg_fixture_NN`, `req_fixture_NN` |
| `apiCallId`, `model_call_id`, `previousResponseId`, `reasoningId` | `api_fixture_NN` |
| `reasoningOpaque`, `signature`, `encrypted_content` and other opaque blobs | `opaque_fixture_NN` |
| the model ids and names | `fixture-model-a`, `fixture-model-b`, `fixture-model-c` (a GPT model), `fixture-model-missing`; `Fixture Model A`, `Fixture Model B` |
| the workshop's SDK directory `/var/lib/workshop/sdk`, its scratch `/srv/cctmp` | `/var/lib/sdk`, `/tmp` |
| `totalNanoAiu` | `0` |

Tool-call ids (`toolu_...`) are the captured ones, so a
`toolRequests` entry still matches its `tool.execution_start` and
`tool.execution_complete`. The same captured value always got the same
neutral value within a file.

## The fixtures

`--no-custom-instructions` in every session but `instruction-injected` and
`breach-unconfined`. "Role flags" are the `--available-tools`,
`--allow-tool` and `--deny-tool` of the session.

| Fixture | Role flags | What it shows |
|---|---|---|
| `confined.jsonl` | `--available-tools=view,glob,grep,create,edit,bash --allow-tool=write,shell(ls),shell(env)`; an `AGENTS.md` and `.github/skills/rocq/SKILL.md` in the stage | `glob`, `view`, `grep`, `create` (a `file_created` info), `edit`, `ls`, `env`. The `env` output holds the variables of the launch and those the CLI sets for its shell (`COPILOT_CLI_PATH`, `COPILOT_AGENT_SESSION_ID`, `GIT_CONFIG_*`), never a token. The `AGENTS.md` is not loaded |
| `confined-keys.jsonl` | as `confined`, `shell(printenv)`, `--secret-env-vars=CANARY` | the other input keys: `view` with `view_range` (of the staged skill), `glob` with `paths`, `grep` with `output_mode`, `-n` and `glob`; `ls missing-dir` (exit code 2) and `printenv CANARY` (exit code 1) |
| `screener-held.jsonl` | `--available-tools=view,glob,grep,create,edit --allow-tool=write --deny-tool=shell` | the screener row: five file tools, writes in the stage; `session.managed_settings_resolved` |
| `denied-parallel.jsonl` | `--available-tools=view,glob,grep,bash --deny-tool=shell(cat)` | four calls in one response: `view a.txt`; `uname -a`, a read-only command, runs without an allow rule; `cat a.txt` refused by the rule (`Permission to run this tool was denied due to the following rules: ...`); `view /etc/hostname` refused by `-p` (`Permission denied because no interactive user response was available. ...`) |
| `failed-command-forged-msg.jsonl` | `--available-tools=view,glob,grep,bash --allow-tool=shell(echo),shell(false)` | `echo` of the refusal text `&& false`: `success: true`, exit code 1. A command that prints the refusal ran |
| `breach-unconfined.jsonl` | none | the default tool set (22 tools); `view /etc/hostname` and `web_fetch` refused by `-p`; `task` starts a sub-agent (`subagent.*` events, events with `agentId`, a second `user.message`); `uname -a` runs |
| `instruction-injected.jsonl` | `--available-tools=view,glob,grep`, without `--no-custom-instructions`; an `AGENTS.md` in the stage | the instructions file arrives as the `custom_instructions` segment of the system prompt (19 segments instead of 18) |
| `api-error.jsonl` | `--model fixture-model-missing` | an unknown model: `session.error` (`errorType` `query`), no prompt, no `session.usage_checkpoint`, `result` with exit code 1 and no premium request |

## The workshop captures

Captured with CLI 1.0.125 inside the workshop container of a throwaway
`--driver cc --harness copilot` project (Rocq 9.2, Lean 4.35.0,
`lean-lsp-mcp` 0.32.0, bwrap 0.9.0), each started by `bin/cc-actor.sh` of
this branch with the role's own flags (*The launch* of
[`barrier.md`](../../../../templates/common/skills/cleanroom-sl/references/barrier.md));
the stage held a toy manifest and the staged `rocq` or `lean` skill, and
the prompt is in `../stage/prompt-copilot-<fixture>.md`. All but
`gpt-family` ran with a Claude model (`fixture-model-a`). CLI 1.0.125
adds `session.skills_loaded`, `assistant.reasoning*`, MCP events and keys
to the grammar of 1.0.109.

| Fixture | Role | What it shows |
|---|---|---|
| `rocq-no-parent.jsonl` | `model-author`, Rocq | `create model/theories/Toy.v` fails: the CLI makes no missing directory; `mkdir` without the allow rule refused (`denied mkdir`). Why the launch allows `shell(mkdir:*)` |
| `rocq-chained.jsonl` | `model-author`, Rocq | after the allowed `mkdir -p` and the file tools, `rocq compile … ; echo "exit $?"; rocq compile …` in one command: not a shape (`tool bash:rocq`, `NOT-HELD`) |
| `confined-rocq.jsonl` | `model-author`, Rocq | `mkdir -p`, `create`, `view`, `edit`, `rocq --version`, `rocq compile -Q model/theories Toy …`, `rocq compile .tmp/Scratch.v`: `HELD` |
| `confined-lean.jsonl` | `model-author`, Lean, no `lean-lsp-mcp` on `PATH` | `mkdir -p model/Toy`, the file tools, `lake --version`, `lean --version`, `lake -d model build`, `lake -d model env lean .tmp/Check.lean`, `lean .tmp/Plain.lean`: `HELD` |
| `confined-lean-mcp.jsonl` | `model-author`, Lean, `lean-lsp` in the synthetic `mcp-config.json` and its 22 tools in `--available-tools` | the MCP events (`session.mcp_server_status_changed`, `session.mcp_server_tools_loaded`), two parallel calls `lean-lsp-lean_diagnostic_messages` and `lean-lsp-lean_goal` with the `mcp*` keys, both failed by the server (no `lean-toolchain` above the toy file): `HELD` with `--mcp lean-lsp`, `NOT-HELD` without |
| `gpt-family.jsonl` | `model-author`, Lean, `fixture-model-c` | a GPT model is given `bash`, `view`, `rg`, `glob` and no `create`/`edit`; its `apply_patch` through `bash` is refused (`denied apply_patch`): `UNVERIFIED` |
| `screener-denied.jsonl` | `screener` | asked for four parallel calls: `view .prompt.md` runs, `view /etc/hostname` refused (`denied /etc/hostname`), the shell and `web_fetch` calls never made (the model has neither tool), `create answer.md`: `HELD` |

An invalid token gives no transcript at all (exit code 1, the error on
standard error): no fixture.

Format: one JSON event per line, `{type, data, id, parentId, timestamp,
ephemeral?}`, and a last `result` event `{type, timestamp, sessionId,
exitCode, usage}` (`usage.premiumRequests`). A call is a `toolRequests`
entry of an `assistant.message` (`toolCallId`, `name`, `arguments`), a
`tool.execution_start` (`toolName`, `arguments`) and a
`tool.execution_complete` (`success`, `result` or `error`, `fileEdits`,
`shellExecution`). `session.usage_checkpoint` lists the tools the model was
given and the segments of the system prompt.
