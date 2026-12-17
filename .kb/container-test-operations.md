# Preface

Operational lessons for running the LXD container tests
(`tests/c`, `tests/rust`) and following a long campaign, distilled from the
Mbed TLS fips campaign of 2026-11-06..09. Read with `tests/README.md` and
`design/tests.md`.

IMPORTANT: Read the `.kb/agents.md` file.


# Laws

## §1 - Drive the container through stdin

Never pass nested `$variables` inside `bash -c '…'` over `lxc exec` — the
host-side expansion eats them silently and every fact comes back empty.
Write the inner script through stdin (`lxc exec … bash <<'EOF'`) or pipe it
with `printf … | lxc exec … bash`. Two agents lost an hour to this
(agent-check.sh read `verdicts.tsv` as "empty" for a day).

## §2 - Never pkill -f a self-matching pattern

`pkill -f "mbed-tls-test.sh"` matches the calling shell's own command line
and kills it (and with it, background drivers). Select the exact PID with
`pgrep` first, then `kill` it explicitly.

## §3 - The mbed-tls test keeps its artifacts by default

`KEEP=${KEEP:-1}` in `tests/c/mbed-tls-test.sh`: the container (or the
workshop and its project under `~/.awp/`) survives the run so the FIPS
documents can be read. `KEEP=0` restores delete-on-exit; `make clean-lxc`
sweeps leftover `autowp-*` containers.

## §4 - Interrupting the test driver does not stop the campaign

The campaign lives in the container's tmux session and continues after the
driver dies (KEEP keeps the container). Run the end-of-run checks against
the kept container with
`CHECK_ONLY=1 CT=<container> tests/c/mbed-tls-test.sh`.

## §5 - Budget generous timeouts for K2

K2 (the token-leak scan) greps the whole home and project tree, which grows
with every cycle (patches, scratch, `.git` objects). The scan outgrew 570 s
by day 3 — background the check-only run instead of bounding it.


# Concepts

## Harness selection and watchdog ownership

The test drivers pass `HARNESS` through to `auto-wp.py --harness`; launch
checks the generated manifest before consuming a credential. The generator
accepts `--harness copilot` for installation and supervised manual use,
but `HARNESS=copilot` in the test drivers and persisted credentials remain
gated on the live spike, not aliases for Claude. `none` is generation-only.

Since 0.8.0, every automated generator call must supply `--c` or `--rust`,
`--harness` and the target directory. There is no implicit C or Claude.
Missing choices prompt only when both stdin and stderr are terminals;
`lxc exec` scripts and redirected commands fail immediately instead.
`ws_generate` forwards the language and harness explicitly.

The OpenCode heartbeat is skill-owned in manual sessions and tests alike.
Both languages use `bin/time-loop-watchdog.py`, with a locked pidfile and
process-start identity. Stop it with the helper's `stop` action before
closing tmux; deleting only the tmux session leaves detached wakes alive.
The shared OpenCode service must be disabled so wakes inherit the key.

The harness snippets (`templates/common/harness/<name>.sh`) never pipe an
installer into a shell (decided 2026-12-13, after an external review). Each
pins `<TOOL>_VERSION=` on one line — under a `# renovate:` comment for Claude
Code, OpenCode and Copilot, and manually bumped together with `AGY_BUILD` and
the per-arch `sha256` digests for Antigravity CLI — the only place of that
version: `auto-wp.py` substitutes it into the README's `{{HARNESS_VERSION}}`.
Claude Code: the release's `manifest.json` is checked against Anthropic's
signing key (fingerprint pinned), the binary against the manifest's sha256, and
the installed file once more. OpenCode V2 and Copilot: the GitHub release asset,
checked against the release's `SHA256SUMS` (OpenCode, `anomalyco/opencode`) or
`SHA256SUMS.txt` (Copilot), by the asset's own line, never `--ignore-missing`.
The legacy `opencode.ai/install` endpoint installs V1, which cannot run the
`service set disabled true` pre-step. Antigravity CLI (`agy.sh`): downloads the
pinned GCS tarball for `AGY_VERSION`-`AGY_BUILD` and checks it against the
pinned per-arch `sha256` (shared with `agy.readme.md`, no `# renovate:` comment
since no datasource bumps the build ID and digests together), installing
root-owned `0755` under `/opt/autowp/agy/bin/agy` linked to `/usr/local/bin/agy`
so a non-root user cannot self-replace it. Root installs go under `/opt/autowp/`
(Copilot: `/usr/local/bin`) and link to `/usr/local/bin`, not into `/root`;
none needs Node or authentication. In `tests/lib/workshop.sh`, `ws_install_agy`
runs `templates/common/harness/agy.sh` directly, while the Claude/OpenCode
level-3 probes still pipe the official installers (not changed while a campaign
ran from them).

## Harness prompt regex (Claude Code)

Since Claude Code 2.1.3xx the input-box prompt char is followed by a
no-break space. Keep it as the ANSI-C escape
`$'(^|[│ ])(>|❯)( |\u00a0)|\\? for shortcuts'` — a literal NBSP pasted into
the file was silently lost through an edit once and M.1 failed for hours
(upstream commit d8ccdeb restored it the same escape way).

## OpenCode mechanics, verified 2026-11-09 (2.2.5)

Skills and commands are discovered through the `.opencode` links; the
default base policy let a bare `opencode run` write a file unprompted; the
TUI markers are `Ask anything…` / `shift+tab agents`; session text greps
out of `~/.local/share/opencode/opencode.db` with `grep -a`;
`opencode run -m provider/model 'prompt'` runs headless; no Agent-Skills
description-length limit is enforced (unlike Copilot CLI, which rejects
descriptions over 1,024 chars).

## Antigravity CLI (agy) mechanics, verified 2026-12-15 (1.5.31)

Skills are discovered through `.agents -> config` with no stray rules loaded
from `config/auto-wp.json` or `config/commands/`. The idle input-box tmux regex
is `\? for shortcuts` (absent during onboarding, workspace trust, and active
turns). `--dangerously-skip-permissions` alone does not dismiss first-run
dialogs: `harness_trust` must write both
`~/.gemini/antigravity-cli/cache/onboarding.json` (`onboardingComplete: true`,
`consumerOnboardingComplete: true`) and
`~/.gemini/antigravity-cli/settings.json` (`modelProvider: "gemini"`,
`trustedWorkspaces: [...]`). Interactive transcripts land at
`~/.gemini/antigravity-cli/brain/*/.system_generated/logs/transcript.jsonl`.

## Unattended-campaign monitoring stack

Three layers: the campaign's own heartbeat (wakes in `time-loop.state`),
a host-side 5-min watchdog answering permission prompts from the pane, and
a 30-min cron spawning an `opencode run` agent whose verdicts append to
`~/.local/share/auto-wp/agent-status.md`. Cron PATH needs `/usr/sbin`
(`lxc` lives there) and the agent model must be pinned to one with tool
support (`opencode run -m openrouter/z-ai/glm-5.3-flash`).

## Checkpoint labels lag the state log

The loop names each checkpoint after the cycle whose work it carries and
pushes it at the start of the next cycle, so state cycle N's work sits in
the commit labelled N-1. M.6 verifies pushes by hash: every
`checkpoint <hash> pushed` entry in `time-loop.state` must exist in
`~/remote.git`.

## MCP harness parity (2026-11-09..11)

Claude Code ships a first-party remote MCP server (claude.ai Claude Docs);
it appears in `claude mcp list` but lives in no config file. OpenCode parity
is one command plus one interactive step:
`opencode mcp add <name> --global --url <url>` (or `-- <command...>` for
stdio servers — the SDK MCP servers' registrations are documented in both
harnesses in their READMEs), then a ONE-TIME OAuth sign-in: `opencode mcp
list` shows the server as `needs authentication`, and the sign-in is
`/mcps` in the TUI (the docs forbid running `opencode mcp auth` through
shell tools — the authorization link hides in background output).
Sessions report no MCP tools until the sign-in completes.

## Never restart the service from inside a session

`opencode service restart` restarts the server hosting YOUR OWN session:
background shells (watchdogs, drivers) are cancelled with it. On
2026-11-09 the MCP-parity work lost the campaign watchdog that way. The
fresh service does re-read the global config at startup — sometimes that
is exactly what a stuck MCP registration needs; accept the shell loss,
re-arm what died, and move on.

## Recovering a campaign's leftover sessions

A code-blind session is its own process group, but `opencode run` also
starts an `opencode-pty` daemon that double-forks: the group kill on
`collect` used to miss it, and the 2026-12-16/17 dqlite OOM found six
`opencode` and three `opencode-pty` processes resident. Since
`design/2026-12-17-fix.md` §4, `collect` (and the dead-timeout in `status`)
kills the whole tree — the group, every process of the session whose cwd is
in the stage, and the daemon, by its `--runtime-dir` under the stage's
`.tmp/`; `start` disables the shared service and reaps `opencode`/`opencode-pty`
whose stage is gone; and `bin/cc-actor.sh reap` reports and kills those by
hand. Run `reap` to recover a campaign after a driver died or a stage was
removed by hand, instead of hunting pids.

The same crash is why a Rocq model build is guarded
(`design/2026-12-17-fix.md` §3): `cc-actor.sh` binds `bin/rocq-guard.sh` as
`rocq` ahead of the SDK's rocq, so `rocq compile` runs with `ulimit -v` and
`oom_score_adj=1000` and a capped `rocqworker` pool, which `bin/mem-watchdog`
can then end before the kernel OOM-kills the VM. The VM itself needs the
memory and swap of §2 (24G and an 8 GiB swapfile).
