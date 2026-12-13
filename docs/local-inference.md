# Local inference (OpenCode)

Back to the [README](../README.md); the other options are in
[usage.md](usage.md).

`--harness opencode` can drive a model on your own network instead of a cloud
provider. `--local-inference` writes `~/.config/opencode/opencode.json` in the
container, pointing OpenCode at an OpenAI-compatible server (Ollama, for
example) and starting it on that model; `--no-local-inference` keeps the cloud
provider. With neither flag, OpenCode is the one harness that gets a fourth
question — asked after the harness and before the directory, and only when
both stdin and stderr are terminals:

```text
Use a local inference server for OpenCode?
1. No (connect OpenCode to a cloud provider)
2. Yes (an OpenAI-compatible server on your network, such as Ollama)
Type 1 or 2:
```

Scripts are unaffected: when the question cannot be asked the answer is "no",
which generates exactly what earlier versions did. The options are only
accepted next to `--harness opencode`; anywhere else they are a usage error.

The generated configuration is tuned for a single-slot local runner, where a
long prompt takes far longer than any cloud call. Every value has an
`AUTOWP_INFERENCE_*` override, documented with its default and its reason at
the top of
[`templates/common/harness/opencode-local-inference.sh`](../templates/common/harness/opencode-local-inference.sh):

- `headerTimeout` is one hour. No response header is sent until the prompt has
  been processed, so OpenCode's 5-minute default aborts turns the server would
  have finished — it then retries three times and halts the session.
- OpenCode's Ollama discovery is disabled. It takes over any provider named
  `ollama` and replaces its `settings`, which would silently drop those
  timeouts, so `package` and `models` are given explicitly instead.
- Subagents get a second server of their own, on port 11435. A subagent's
  prompt shares almost no prefix with its parent's, so on one server it
  evicts the parent's prompt cache and the next parent turn reprocesses the
  whole context.
- `limit` declares the context window (120000) and output budget (16000) on
  every model entry. Undeclared, OpenCode falls back to its own assumption —
  262144 in 2.3.2 — so `compaction.buffer: "50%"` compacted at about 131k
  tokens, where measured decode is 28.9 tok/s against 45–52 under 60k. The
  declared window must stay at or below the servers' `OLLAMA_CONTEXT_LENGTH`:
  OpenCode sizes prompts against its own figure, never the server's.
- `compaction.keep.tokens` is 15000 rather than 24000, since kept text is
  re-read after every compaction and compactions are now more frequent.
- `tool_output` caps a single tool result at 300 lines / 12 KiB, against a
  default of 2000 / 50 KiB that let one 48.9k-character command output into
  the context.
- `reasoning_effort` is `low` for the `build` agent, set on its request body
  rather than through a model variant: 83.5 % of decode tokens measured as
  invisible reasoning, and a variant changes the model id, which on a
  resolution failure falls back to a cloud model without saying so.

The host address is **not** configured here and not hardcoded anywhere. It is
read from `.local-llm-machine-ip.txt`, one line holding the address, the same
file this project already uses to reach the cross-provider judge
(`skills/sl-auditor/SKILL.md`, `no_ceiling_gate.py`, `skills/time-loop/SKILL.md`).
Put it **in the project directory**, which is mounted into the workshop:

```sh
echo 192.0.2.10 > <project>/.local-llm-machine-ip.txt
```

`auto-wp.py` does that for you when the machine generating the project has its
own `~/.local-llm-machine-ip.txt`, so the usual case needs no manual step.

The container's own `~/.local-llm-machine-ip.txt` is read first and takes
precedence, but it cannot be what a **first** launch uses: there is nowhere to
put it until the launch has created that home. The hook that writes the
configuration therefore lives in `setup-project`, which Workshop runs after
mounting the project and as the workshop user — not in `setup-base`, which
runs before the mount and as root. A snippet there found no address and
skipped silently on every first launch.

The **model** name, unlike the address, is never discovered: it is
`AUTOWP_INFERENCE_MODEL` or the default, so the configuration can name a model
the server does not have. The hook asks the server's `/api/tags` once and
warns if it is missing, listing what is served and the `ollama pull` that
would fix it — advisory only, so the configuration is still written (the model
can be pulled later) and a server that is simply down is reported as
unchecked. `AUTOWP_INFERENCE_CHECK=0` skips the request.

If no location has the file, the hook writes no configuration and prints both
paths it tried, rather than guessing an address — the same rule `sl-auditor`
applies to the judge. Provisioning still succeeds, so you can create the file
and `workshop refresh` to apply it.

Both servers must then be reachable from the container before a campaign
starts. On the LLM host:

```sh
OLLAMA_HOST=0.0.0.0 OLLAMA_KEEP_ALIVE=2h ollama serve
OLLAMA_HOST=0.0.0.0:11435 OLLAMA_KEEP_ALIVE=2h ollama serve
```

Two things about those servers are easy to get wrong and expensive:

- **Give both the same `OLLAMA_CONTEXT_LENGTH`, at or above the declared
  `limit.context`.** OpenCode sizes prompts against that single declared
  window, so a server with a smaller one truncates prompts silently —
  corrupting the reasoning without an error anywhere.
- **Keep the runners loaded between cycles.** A runner that unloads takes its
  prompt cache with it, so the next cycle reprocesses the whole context from
  scratch — minutes of prompt processing per wake at campaign-sized contexts.
  `OLLAMA_KEEP_ALIVE` must comfortably exceed the watchdog's wake interval.

An existing `opencode.json` is never overwritten, so edits survive
`workshop refresh`.
