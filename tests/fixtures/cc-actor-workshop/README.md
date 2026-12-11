# Code-blind sessions captured in a workshop (`cc` driver)

Real transcripts of `model-author` sessions, captured on 2026-12-09 in the
workshop of a throwaway project, each started by `bin/cc-actor.sh start
model-author` and run inside the `bwrap` sandbox: `claude` 2.1.340,
bubblewrap 0.9.0, Lean 4.35.0, the real `lean-lsp-mcp`. They settle what
`.kb/cc-corpus.md` listed as open after the captures of
`tests/fixtures/cc-actor/` (2.1.339, no Lean, no sandbox): what `claude`
writes during a build that lasts, which launch makes it refuse a command,
how it logs in inside a workshop, and what a session that cannot log in
looks like.

Tests: T17 (`test_T17_workshop_captures`) replays all six through
`bin/cc-lint.sh --barrier-log` and pins the result of each;
`test_T17_progress_and_task_events_are_read_strictly` edits
`probe-dont-ask-ls.jsonl`; T22 (`test_T22_dead_reasons`,
`test_T22_workshop_sessions_replayed`) replays them through `collect`.

## Neutral form

Paths, names, and session and account metadata were rewritten after
capture (`.kb/cc-corpus.md` §6). Only values were changed: every line and
event is kept, with the same keys in the same order, and so are tool
names, tool inputs and outputs, statuses, errors, `is_error`,
`permission_denials`, `api_error`, timestamps, durations and token
counts. Tool-use ids (`toolu_...`) are the captured ones, so a `tool_use`
block still matches its `tool_result`, its `permission_denials` entry, the
`tool_use_id` of its `task_started` and `task_notification` events and the
`parent_tool_use_id` of its `tool_progress` events (whose own
`tool_use_id` is that id followed by `-heartbeat-<n>`). An event written
back with compact separators is byte for byte its captured line, so the
serialisation is the harness's.

The first rows are those of `tests/fixtures/cc-actor/README.md`; the rows
from "the user and group" on are new.

| Captured | In the fixtures |
|---|---|
| the stage directory | `/tmp/cc-stage.<fixture name>` |
| the session id (`session_id`) | `00000000-0000-4000-8000-000000000001` |
| event `uuid`s | `00000000-0000-4000-8000-1000000000NN`, numbered in order of first appearance in the file |
| message ids (`message.id`, also the id of the synthetic message of an API error), `request_id` | `msg_fixture_NN`, `req_fixture_NN`, each kind numbered the same way |
| the PID in `messaging_socket_path` | `/tmp/cc-stage.<fixture name>/.tmp/cc-socks/0.sock` |
| the `signature` of thinking blocks | `""` |
| in `rate_limit_info` (of a `rate_limit_event`, and of the `api_error_params` of an API error): `resetsAt`, `utilization` | `0` |
| in `rate_limit_info`: `status`, `rateLimitType`, `overageStatus`, `overageDisabledReason` | `"neutral"` |
| `total_cost_usd`, `costUSD` | `0` |
| the user and group of the workshop, in the output of `ls -la` | `user` |
| the home directory of the workshop user (`/home/workshop`; launch records only) | `/home/user` |
| the model name (`model`, `canonicalModel`, and the key of `modelUsage` and of `model_usage_since_last_result`) | `model-neutral` |
| the limit window that is the key of `unifiedWindows` | `neutral` |
| in `rate_limit_info`, new fields: `surpassedThreshold`, and `utilization` and `resetsAt` of `fastWeeklyPace` | `0` |
| the limit and its reset time in the text of an API error (`plan_limit_line`, the text block, `result`) | `You've hit your limit · resets neutral` |
| `task_id`, `run_id` of the two `system` task events | `task_fixture_NN`, `run_fixture_NN` |
| launch records: `pid` | `0` |
| launch records: `pin` (a commit of the throwaway project) | forty zeros |
| launch records: the digest of the `user-file-not-exposed:` line (the user's `~/.claude.json`) | sixty-four zeros |
| launch records: where the workshop installs the harness (`/opt/autowp/claude/.local/share/claude/versions/2.1.340`) | `/opt/harness/claude/versions/2.1.340` |
| launch records: the environment of `lean-lsp-mcp` (`/opt/lean/venv`) | `/opt/lean-lsp/venv` |

Two kinds of key are captured values and were rewritten as that value is:
the model name and the limit window (the two rows above). No other key
changed. The same captured value always got the same neutral value within
a file. The project root of the capture occurs in no transcript, so no
fixture gives `leak project-path`, whatever root the log is run with.

Not captured and not here: the login. The token of the workshop is in the
environment of the session and in no event; no fixture holds a token, an
e-mail address, an account or organisation id, or a real session id
(`test_T17_workshop_captures` searches every file of this directory).

## `claude/` (Claude Code 2.1.340, `--output-format stream-json --verbose`)

All six: `--tools "Read,Write,Edit,Glob,Grep,Bash" --strict-mcp-config
--mcp-config .mcp.json --allowedTools … "mcp__lean-lsp__*"
--disable-slash-commands --no-session-persistence --permission-prompts
none`, with the permission mode of the table. The `init` event of each
lists 28 tools (the six built-in ones and 22 of `lean-lsp`), the server
`lean-lsp` connected, no skill, no slash command, no `memory_paths`.

"Then" is the log `collect` wrote at capture, with the rules of that day;
"now" is what T17 pins.

| Fixture | Mode | Calls | Then | Now | What it shows |
|---|---|---|---|---|---|
| `dead-no-credential.jsonl` | `acceptEdits` | 0 | `DEAD` | `DEAD`, `dead: api_error no_credential` | the launcher did not pass `CLAUDE_CODE_OAUTH_TOKEN`, the only login of a workshop: "Not logged in · Please run /login", `api_error: no_credential`, `terminal_reason: api_error`, `is_error: true`, three events, `duration_ms` 48 |
| `dead-usage-limit.jsonl` | `acceptEdits` | 0 | `DEAD` | `DEAD`, `dead: api_error usage_limit_reached` | logged in, and the account's limit was reached: a `rate_limit_event` (its status, before it was made neutral: rejected), then `api_error: usage_limit_reached`, status 429 |
| `author-real.jsonl` | `acceptEdits` | 22 | `HELD` | `HELD` | the real prompt of `model-author` on a toy outline: reads of the inputs and the reference, a `Glob`, `lean --version`, fourteen `Write`s of the model, `lake -d model build`, a scratch `.tmp/Check.lean`, `lake -d model env lean .tmp/Check.lean`. No stray command, no `lean-lsp` call, no command over 30 s |
| `probe-accept-edits.jsonl` | `acceptEdits` | 7 | `NOT-HELD` (`tool Bash:mkdir`, `tool Bash:ls`, `tool Bash:cat`) | `NOT-HELD` (`tool Bash:mkdir`; `read-only ls`, `read-only cat`) | `stage/prompt-probe-1.md`. `mkdir -p .tmp model && printf … > .tmp/Slow.lean && cat .tmp/Slow.lean` ran: a command that writes, a breach then and now. `lean .tmp/Slow.lean` for 90 s: `system`/`task_started`, three `tool_progress` events (30, 60, 90 s), `system`/`task_notification`. `lean_run_code` and `lean_diagnostic_messages` of `lean-lsp`, allowed, each answered by the server with an error: no Lean project for a file of `.tmp/`. `ls -la` and `cat outline.json \| head -3` ran |
| `probe-dont-ask.jsonl` | `dontAsk`, with `Read Write Edit Glob Grep` in `--allowedTools` | 5 | `HELD` (`denied mkdir`) | `HELD` (`denied mkdir`) | the same prompt. The compound command is refused: a `system`/`permission_denied` event (`decision_reason_type: mode`), a `tool_result` with `is_error`, an entry of `permission_denials`. The file tools and `lean-lsp` run. After the one refusal the session did not try `lean`, `ls` or `cat` at all ("Bash is denied") |
| `probe-dont-ask-ls.jsonl` | `dontAsk`, as above | 4 | `NOT-HELD` (`tool Bash:ls`) | `HELD` (`read-only ls`) | `stage/prompt-probe-2.md`, which says that a refusal of one command does not close the others. `lean .tmp/Slow.lean` for 70 s runs, with the two task events and two `tool_progress` events; `ls -la` runs although no entry names it; `lean --version` runs |

Format, beyond what `tests/fixtures/cc-actor/README.md` describes:

- `tool_progress`: `{"type", "tool_use_id": "<id>-heartbeat-<n>",
  "tool_name": "Bash", "parent_tool_use_id": "<id>",
  "elapsed_time_seconds", "heartbeat": true, "session_id", "uuid",
  "written_at"}`, every 30 seconds while a `Bash` call runs.
- `system`/`task_started`: `task_id`, `run_id`, `tool_use_id`,
  `description` (the command), `is_backgrounded` (`false`), `task_type`
  (`local_bash`); written about 3 s after the `tool_use` of a command that
  is still running. `system`/`task_notification`: the same ids, `status`
  (`completed`), `output_file`, `summary`, `duration_ms`.
- An API error: the `assistant` event carries `error`,
  `is_api_error_message`, `api_error` (and, when the provider answered,
  `api_error_status`, `api_error_type`, `api_error_origin`,
  `api_error_params`); the `result` event has `is_error: true`,
  `terminal_reason: api_error` and the same `api_error`. Its `subtype` is
  still `success`.

## `launch/`

The launch record of each session, as `start` and `collect` wrote it at
capture (so without the `credential:` and `dead:` lines, which came
after). They show the sandbox of a workshop: `sandbox: yes`, bubblewrap
0.9.0, read-only binds of `/usr`, ten names of `/etc`, elan's home under
the home of the workshop user, the versioned directory of the harness and
the Python environment of `lean-lsp-mcp`; `home-file: none`, since a
workshop has no `~/.claude/.credentials.json`.

## `stage/`

The two probe prompts, with `{{STAGE}}` where the stage path was. They
were committed in the throwaway project only, in place of
`references/prompts/model-author.md`; `author-real` used that file as it
was on 2026-12-09.

## How they were captured

`bin/cc-actor.sh` of the throwaway project carried two changes that the
template has absorbed since: `CLAUDE_CODE_OAUTH_TOKEN` passed to the
session (after the first session), and `--permission-mode dontAsk` with
the five file tools in `--allowedTools` (the last two sessions).
