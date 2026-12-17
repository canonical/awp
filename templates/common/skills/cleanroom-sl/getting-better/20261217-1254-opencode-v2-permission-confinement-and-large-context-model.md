# OpenCode V2: the confinement is the `permissions` array (and it does not cover the session-management tools)

- **Date:** 2026-12-17
- **Skill:** `cleanroom-sl` (the launcher, `bin/cc-actor.sh`) — hit while driving `/time-loop dqlite 96`.
- **Classification:** barrier tooling — code-blind sessions reached tools the log cannot attest (a
  breach), changed their stage, or died on a model/context limit. None was a failure of the intent,
  but each read as "the screener will not pass" and cost cycles.

## What happened

Five screener sessions and two intent authors were spent before one screener ran clean:

| actor | model | result | cause |
|---|---|---|---|
| `screener-1` | default | `NOT-HELD` breach:1 | called `opencode_list_mcp_events`, `automation_delete`, `automation_create` |
| `screener-2` | default | `DEAD` | last event `provider.invalid-request: … non-empty 'tools' array` |
| `screener-3` | large | `HELD`, `rejected:1` | **worked** — returned 19 entries to rewrite |
| `screener-4` | default | `DEAD` | same `provider.invalid-request` as `screener-2` |
| `screener-5` | large | `NOT-HELD` (R-STAGE) | wrote `answer.md`=`accepted`, **but** also wrote `check.py`/`dump.py` and called `opencode_worktree_remove` |
| `intent-author-1` | default | stopped | pathological loop (127 reads of a non-existent `lint-findings.txt`), plus `automation_delete` |
| `intent-author-2` | large | `HELD` | **worked** — the architecture, C-B1/C-B2 pass |

`screener-5` is the instructive one: its **verdict was right (`accepted`)** and the outline should have
passed; it was lost to *how* the session behaved, not to what it concluded.

## Why it was wrong

Three failures, each a silent cap on the barrier:

1. **The confinement was written in the deprecated V1 form.** `bin/cc-actor.sh` staged
   `opencode.json` with a `"permission": { … }` **object**. OpenCode **V2** reads an ordered
   **`"permissions"` array**, and its shipped base policy is
   `{"action":"*","resource":"*","effect":"allow"}` with *last match wins*. The V1 object denies
   `execute`, `search`, `classify` and its other keys — the tools of its day — but a tool added after
   it (`automation_create`, `automation_delete`, `opencode_list_mcp_events`) has **no V1 key**, so the
   base policy allowed it. **The confinement was a promise the config format no longer kept.**

2. **The V2 array bounds the agent tools, not the session-management ones** (verified on 2.5.1). With
   `deny *` then allow `read`/`edit`/`glob`/`grep`, the model's tool list drops `webfetch`, `search`,
   `shell` … — but `opencode_worktree_remove`, `automation_*` and `opencode_list_mcp_events` **stay in
   the list and execute** (a probe returned the tool's own error, not a refusal). Neither a
   `permissions` rule naming the tool nor a `policies` `tool.use` deny removes them. So the log, not
   the config, is what catches those. The sandbox still bounds what they can touch (only the stage is
   mounted).

3. **The account default model is too small for a code-blind role that reads a large input.** The
   screener reads the whole outline; on a 0.8 MB input the default overflows, the V2 server then sends
   an **auto-compaction** request for a "toolcall model" with **no tools**, and the provider refuses it
   (`provider.invalid-request: The toolcall model requires a non-empty 'tools' array`), so the session
   ends `DEAD` with no product. The same file on a large-context model produced a verdict.

A fourth, quieter failure rides on (1) and (2): with `edit` allowed `*`, a session that writes a helper
(`check.py`, `dump.py`) **changes its stage**, which `collect` reads as `R-STAGE` and refuses — even
when the verdict was correct.

## The fix (in `bin/cc-actor.sh`, landed)

1. **Write the V2 confinement too, deny-first.** Alongside the V1 object, the launcher now stages a
   `permissions` array: `{"action":"*","resource":"*","effect":"deny"}` then `read`, `glob`,
   `grep`, and `edit` **on the role's single product file** (`answer.md` / `architecture.md` /
   `review.md`); a model role keeps `edit` `*`, adds its `shell` allowlist, and a Lean model role adds
   `execute`. A stray helper write is then `denied` (the log recognizes `Permission denied: edit` as
   `denied`, harmless) instead of an `R-STAGE` loss.
2. **Set `CC_OPENCODE_MODEL` to a large-context model for a role that reads a large file** (the
   launcher must not name one itself — a model belongs to the account, not the repository), so the
   session does not overflow into a refused compaction request.
3. **Accept the residual** of (2) honestly: the session-management tools cannot be removed by config
   in 2.5.1, so the log is the backstop — a call is an unattestable `tool` line and the session is
   `NOT-HELD` and retried. Record it as a known limit of the confinement, not a guarantee.

## Tripwire (one line)

Under `opencode`, the confinement is the **`permissions` array, deny-first** — the `permission` object
does not confine a V2 server; it does **not** cover `opencode_*`/`automation_*` session tools (the log
catches those); a text role's `edit` is the role's **product file only**; and a role reading a large
file needs a large-context model. Before trusting a launch, check the staged `opencode.json` has a
`permissions` array whose first rule is a `*` deny.
