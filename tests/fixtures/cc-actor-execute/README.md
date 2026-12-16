# The Code-Mode `execute` capture (`cc` driver, spec §2.3)

Two real OpenCode sessions, captured on 2026-12-16 in a `cc` campaign
(dqlite, `screener-4`), from the same prompt, model and derived credential
database; only the staged `opencode.json` differs. They are the evidence
for §2.2 of `design/2026-12-16-fix.md`: a code-blind role must not be able
to make a call the barrier log cannot attest, and the staged permission
block (not a sentence in a prompt) is what confines it.

| Fixture | Stage `opencode.json` | What it shows |
|---|---|---|
| `opencode/execute-old.jsonl` | no `"execute"` key | the session calls `execute` (`"tool":"execute"`, `{"code":"return 42"}`, `status:"completed"`); the log reads it only inside the grammar of `ExecCode`, and for a non-model role it is a tool the role's list does not have |
| `opencode/execute-new.jsonl` | `"execute": "deny"` | the tool is not offered; the session answers that no `execute` tool is available and emits **0** execute events |

Test T17 (`test_T17_opencode_execute_refused`) replays both through
`bin/cc-lint.sh --barrier-log`: `execute-old` is `NOT-HELD` for a screener
(`tool execute`, 1 call) and `UNVERIFIED` for a Lean model role (the code
`return 42` is outside the grammar, so not read); `execute-new` is `HELD`
(0 calls).

## Neutral form

Paths, names, and session and account metadata were rewritten after capture
(`.kb/cc-corpus.md` §6). Only values were changed: every line and event is
kept, with the same keys in the same order, and so are tool names, tool
inputs and outputs, statuses, timestamps, durations and token counts. The
first rows are those of `tests/fixtures/cc-actor/README.md`; the last is
new.

| Captured | In the fixtures |
|---|---|
| the session id (OpenCode `sessionID`, also in `part`) | `ses_fixture_execute-old`, `ses_fixture_execute-new` |
| message ids (`messageID`) | `msg_fixture_NN`, numbered in order of first appearance in the file |
| OpenCode part ids (`part.id`, `partID`, `prt_...`) | `prt_fixture_NN`, numbered the same way |
| the tool-use id (`id` of a `tool_use` event) | `toolu_bdrk_fixture_01` |
| OpenCode `cost` | `0` |
