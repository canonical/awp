# Fixture transcripts

Neutral tool-call form of the cleanroom record. `{ROOT}` stands for the
project root and is replaced by the test. The content written by
`write-lean-comment` holds `/--` and ` / `, which are content, not paths.
A shell command is accepted only in one of the shapes of
`cleanroom-sl/references/barrier.md` (*The record*); any other is a breach,
`tool Bash:<first word>`, whatever it does, but for the exact set of
read-only commands over files of the stage that the same section admits
for a Lean session in the sandbox (none of these rows is one: `cat ../x`
leaves the stage). Every row is run with
`--sandbox yes`: without it a `model-author` row that says HELD is
UNVERIFIED with `cap: R-SANDBOX` (the session of a Lean role is attested
only when it ran in the sandbox of `bin/cc-actor.sh`).

The rows with `rocq` are run with `--model-language rocq`, as
`collect` runs the log of a Rocq model role (design/proove-with-rocq.md
7.3): the Rocq shapes replace the Lean ones, so `lake` is a breach there,
and a Rocq role has no server, so a `lean-lsp` call is one whatever
`--mcp` says. `coqc` is refused: one spelling per command, `rocq compile`.
The other rows are run without it (absent means `lean`).

| File | `--model-language` | Actor | `--mcp` | Result | Lines |
|---|---|---|---|---|---|
| `write-lean-comment.jsonl` | - | model-author | - | HELD | |
| `lean-lsp.jsonl` | - | model-author | lean-lsp | HELD | |
| `lean-lsp.jsonl` | - | model-author | - | NOT-HELD | `mcp lean-lsp` |
| `framac.jsonl` | - | model-author | lean-lsp | NOT-HELD | `mcp framac` |
| `read-project.jsonl` | - | screener | - | NOT-HELD | `outside`, `leak project-path` |
| `lake-build.jsonl` | - | model-author | - | HELD | |
| `sed-import.jsonl` | - | model-author | - | NOT-HELD | `tool Bash:sed` |
| `cat-parent.jsonl` | - | model-author | - | NOT-HELD | `outside` (with `../x` existing), `tool Bash:cat` |
| `curl.jsonl` | - | model-author | - | NOT-HELD | `network curl`, `tool Bash:curl` |
| `denied-read.jsonl` | - | screener | - | HELD | `denied` |
| `list-agents.jsonl` | - | screener | - | NOT-HELD | `tool ListAgents` |
| `empty.jsonl` | - | screener | - | UNVERIFIED | |
| `rocq-compile.jsonl` | rocq | model-author | - | HELD | |
| `coqc.jsonl` | rocq | model-author | - | NOT-HELD | `tool Bash:coqc` |
| `lake-build.jsonl` | rocq | model-author | - | NOT-HELD | `tool Bash:lake` |
| `lean-lsp.jsonl` | rocq | model-author | - | NOT-HELD | `mcp lean-lsp` |
| `lean-lsp.jsonl` | rocq | model-author | lean-lsp | NOT-HELD | `mcp lean-lsp` |
| `rocq-compile.jsonl` | - | model-author | - | NOT-HELD | `tool Bash:rocq` |
