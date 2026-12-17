# OpenCode auto-compaction is refused by some providers — and is wrong for a code-blind role

- **Date:** 2026-12-17
- **Skill:** `cleanroom-sl` (the launcher, `bin/cc-actor.sh`) — hit while driving `/time-loop dqlite 96`.
- **Classification:** barrier tooling — a code-blind session died at OpenCode's compaction step and produced no product; the campaign's retries spent one author after another (a cycle each) on the same wall.

## What happened

The Rocq `model-author` role reads the whole 0.8 MB, 1556-entry outline and writes a model.
It died **twice**, each time at OpenCode V2's auto-compaction step and with no product:

| actor | result | last event |
|---|---|---|
| `model-author-2` | `DEAD` | `provider.invalid-request` 400 — *"The toolcall model requires a non-empty 'tools' array; it can only respond with a tool choice"* (OpenRouter routed it to the upstream `ScaleDown`) |
| `model-author-3` | `DEAD` | `compaction.failed` — *"Compaction produced no summary"* (OpenCode's own string: the summary did not match its template) |

## Why it was wrong

Three things, each fatal on its own:

1. **The compaction request is what fails.** To summarize a session, OpenCode V2 calls the
   model as a "toolcall model" with **no tools**; a provider that validates strictly refuses it
   (`ScaleDown` above), and a summary that does not match OpenCode's template raises
   `compaction.failed`. Either way the session ends `DEAD` with no product.
2. **It fires early, not at a real limit.** The model's catalog window is **1 048 576** tokens, yet
   compaction ran at ~**75 k** tokens of context (eight `read`s of the outline). The account's
   `opencode.json` sets no `limit` and no `compaction`, so OpenCode compacts on its own, much lower,
   threshold — the declarations the *local-inference* hook writes (`limit {context,output}`,
   `compaction.buffer`) apply to `--local-inference` only, not to a remote provider.
3. **It is wrong here.** A code-blind `model-author` must account for **every** outline entry; a
   lossy summary can drop some and still leave a plausible model that passes the gates. So for these
   roles compaction is not only a crash, it is a correctness hazard — coverage is the point of the
   barrier.

## The fix (in `bin/cc-actor.sh`, landed)

The launcher stages, in every code-blind session's `opencode.json`:

- `"compaction": {"auto": false}` — no compaction request at all; and
- `"tool_output": {"max_lines": 300, "max_bytes": 12288}` — bound each tool result, so a session
  that re-reads a large file does not grow its context to the threshold.

**Only these bounded roles.** A long-lived session — the interactive coordinator, a watchdog wake —
keeps auto-compaction: it is the case auto-compaction is for. The residual is honest: a code-blind
input that exceeds the model's window now dies at the context limit instead of compacting (a clean
`DEAD` the campaign retries). When a role's input is large, still set `CC_OPENCODE_MODEL` to a
large-context model of the account (the launcher never names one itself).

## Tripwire (one line)

Under `opencode`, a code-blind role must **not** auto-compact — stage `compaction.auto: false` (its
input is bounded and its coverage must be exact, and some providers refuse OpenCode's compaction
request) and a bounded `tool_output`; keep auto-compaction only for the long-lived coordinator.
