Status: Phases 0, 1 and 2 implemented; Phase 3 dropped per §3 gate (g); Level 1
and LXD Level 2 (`HARNESS=agy make test-c-l2` and `make test-rust-l2`) passed,
while the generated Workshop launch row of §7.1 remains unverified and Level 3
campaign verification is pending a Gemini API key (2026-12-15). Spike report:
[`reviews/choose-harness-agy-spike.md`](reviews/choose-harness-agy-spike.md).
Proofread against `main` (b535a61, auto-wp 0.11.0) on 2026-12-15.

# Adding `agy` (Google Antigravity CLI) as a harness — plan

This document plans support for `agy`, the Google Antigravity CLI, as a
fourth agent harness beside `claude`, `opencode` and `copilot`. It fills the
harness abstraction of [`choose-harness.md`](choose-harness.md) (§1, the
table a new harness fills; §8, the files) and follows the phased path that
document sets for GitHub Copilot (§10). The interactive menu is specified in
[`interactive-mode.md`](interactive-mode.md).

How to read it:

- The CLI facts come from `agy 1.5.31` (`agy --help`, `agy mcp add --help`,
  `agy mcp list --help`, `agy login --help`, `agy install --help`), from the
  local `agy-customizations` skill documentation, and from the public CLI
  reference on `antigravity.google`.
- Checked against the public reference (`antigravity.google/docs/cli` and
  `/docs/cli/reference`) on 2026-12-15: the flags `-p`/`--print`,
  `-i`/`--prompt-interactive`, `-c`/`--continue`, `--output-format`,
  `--input-format`, `--print-timeout`, `--disable-slash-commands`,
  `--dangerously-skip-permissions`, `--mode`, `--sandbox` and `--settings`;
  the subcommands `agy login --no-browser`, `agy install`, `agy update` and
  `agy mcp` (`add`, `remove`, `list`, `enable`, `disable`); the settings file
  `~/.gemini/antigravity-cli/settings.json` and its `modelProvider` key; the
  documented install route, `curl … | bash`.
- Not in the public reference, so resting on the local help and the skill
  documentation only: `agy mcp add --type stdio`, the file
  `~/.gemini/config/mcp_config.json`, `AGY_ADC_AUTH`, the discovery of
  `.agents/skills`, `.agents/rules`, `AGENTS.md` and `GEMINI.md`, the names
  `.agent`, `_agents` and `_agent`, and the tools `schedule`, `manage_task`,
  `invoke_subagent`, `send_message` and `manage_subagents`. Phase 0 observes
  each one before any code depends on it.
- A behaviour that has not been observed in an LXD or Workshop container, or
  in a `bwrap` stage, is marked *(unverified — spike)*. Phase 0 (§3) settles
  it.

---

## 1. Current fit and key differences

| Capability | Repository today | `agy` (observed, or to verify) |
|---|---|---|
| Project skill wiring | `auto-wp.py` links `.agents -> config`, so `config/skills/*/SKILL.md` is also `.agents/skills/*/SKILL.md` | Skills from `.agents/skills/*/SKILL.md`; rules from `AGENTS.md`, `GEMINI.md` and `.agents/rules/*.md` |
| Slash commands | `config/commands/*.md`, linked as `.claude/commands` and `.opencode/commands`, and reachable as `.agents/commands` through the `.agents` link | `agy --help` has `--disable-slash-commands` and `-i` / `--prompt-interactive`. The Antigravity documentation says that `.agents/skills/` superseded the legacy workflows. Whether `/time-loop <dir> N` typed in the TUI expands `.agents/commands/time-loop.md` is *(unverified — spike)* |
| Permission posture in the container | Claude Code: `--dangerously-skip-permissions` and `skipDangerousModePermissionPrompt`. OpenCode: the global `opencode.json` | `--dangerously-skip-permissions`; `--mode` (`accept-edits`, `auto`, `plan`); `--sandbox`; `--settings` (a JSON object or file, for one session) |
| MCP registration (`mcp-register.sh`) | `claude mcp add --transport stdio --scope user "$name" -- "$bin"`; `opencode mcp add "$name" --global -- "$bin"`; `copilot mcp add "$name" -- "$bin"` | `agy mcp add --type stdio <name> -- <bin>` (the flags come before `<name>`); `agy mcp list`; the global file `~/.gemini/config/mcp_config.json` |
| Headless mode and output | Claude Code: `claude -p … --output-format stream-json`. OpenCode: `opencode run --format json` | `agy -p` / `--print`; `--output-format text\|json\|stream-json`; `--input-format stream-json`; `--disable-slash-commands`; `--print-timeout` |
| Credential in the container | Claude Code: an OAuth token in `/run/autowp/token`, exported as `CLAUDE_CODE_OAUTH_TOKEN`. OpenCode: a provider API key in the same file | Interactive: `agy login --no-browser` (a URL and an authorization code); where the login is stored in a container without a keyring is *(unverified — spike)*. Headless: `GEMINI_API_KEY`, which needs `"modelProvider": "gemini"` in `~/.gemini/antigravity-cli/settings.json`, or `AGY_ADC_AUTH=true` |
| Heartbeat and delegation | Claude Code: `ScheduleWakeup`, `CronCreate`/`CronList`, `Agent`/`Task`. OpenCode: `bin/time-loop-watchdog.py` (re-invokes `opencode run`) and an inline verifier | `schedule` (a one-shot timer or a recurring cron, with `manage_task`) and asynchronous sub-agents (`invoke_subagent`, `send_message`, `manage_subagents`). Whether they carry a long campaign, or an external watchdog running `agy -p` / `agy -c -p` is needed, is *(unverified — spike)* |

The rows of `choose-harness.md` §1 that this table does not cover (the
input-box prompt, the transcript, trust and onboarding, background task and
stop, spend limit) are questions of Phase 0.

---

## 2. Rollout phases

The work has five phases. A phase starts only when the exit of the previous
one holds, as for GitHub Copilot (`choose-harness.md` §10.1).

1. **Phase 0 — container spike.** Answer the open questions on the
   installer, the entry point, the credential, the prompt, the transcript,
   the heartbeat and the cleanroom sandbox. Write a dated report,
   `design/reviews/choose-harness-agy-spike.md`.
2. **Phase 1 — project generation and manual use.** `auto-wp.py --harness
   agy`, the install snippet, the README text, the MCP registration and the
   level-1 generator tests. `HARNESS=agy` stays refused by
   `tests/lib/selection.sh`.
3. **Phase 2 — automated container tests and the campaign heartbeat.**
   `HARNESS=agy` in `tests/lib/*.sh`, provisioning, the `time-loop`
   primitives (and the watchdog if Phase 0 selects it), and the level-1
   harness tests.
4. **Phase 3 — code-blind sessions of the `cc` driver.** The `agy` case of
   `cc-actor.sh` (staging, `bwrap` sandbox, `USER_FILES`) and the barrier-log
   adapter `cc-lint.sh --barrier-log … --format agy`. Only if Phase 0
   allows it (§3, decision gate).
5. **Phase 4 — verification ladder and documentation.** The checks of
   levels 1 to 4, then the specifications and the user documentation.

Rules of the repository that apply to every phase:

- **Pull requests.** Each phase reaches `main` through one or more pull
  requests, never a direct push (`CONTRIBUTING.md`). A pull request carries
  the specification change, the code and the tests together, and its line in
  `CHANGELOG.md` under *Unreleased*.
- **Pinned, verified installs.** A harness snippet downloads one pinned
  release and checks it against a published checksum or signature. It never
  runs `curl … | sh`. `TestHarnessSelection` enforces this on the hook and on
  the README.
- **Observed facts only.** A cell of `choose-harness.md` §1 is filled from a
  command that was run, with its date and the `agy` version.
- **Level-1 tests stay hermetic** (`.kb/level1-tests.md`): no variable of the
  host reaches a test, and no test starts a harness session.

---

## 3. Phase 0 — container spike

Run by hand in a throwaway LXD or Workshop container. Record the commands
and the raw outputs, not assumptions, in
`design/reviews/choose-harness-agy-spike.md`. Each question gets an answer or
an explicit "could not be determined, because …".

| # | Question | Used by |
|---|---|---|
| a | Read `https://antigravity.google/cli/install.sh` (do not pipe it to a shell). How are the Linux binaries (`amd64`, `arm64`), the version tags and the checksums or signatures published? Can `AGY_VERSION` be pinned and the download verified without the script? Does `agy` update itself, and what turns that off? Does the binary run for a non-root user when installed outside `/root`? | `templates/common/harness/agy.sh`, `renovate.json`, `provision.sh` |
| b | In a generated C project and a generated Rust project (`.agents -> config`): does `agy` load every skill (`choose-harness.md` §1.4)? Does `/time-loop <dir> N` typed in the TUI start the `time-loop` skill? If not, does `agy -i "<prompt>"`, or a prompt that names the skill, load `SKILL.md`? Does `agy` treat any other entry of `.agents/` (that is, of `config/`) as rules or configuration? | `time-loop/SKILL.md`, `tests/lib/harness.sh`, `agy.readme.md` |
| c | In a minimal Ubuntu container (no desktop D-Bus, no Secret Service): does `agy login --no-browser` succeed, and where does it store the login? Does `GEMINI_API_KEY` with `"modelProvider": "gemini"` (in `~/.gemini/antigravity-cli/settings.json`, or through `--settings`) work in the TUI and with `agy -p`? | `tests/lib/secret.sh`, `tests/lib/harness.sh`, `agy.readme.md` |
| d | Which text does `tmux capture-pane` show when `agy` is idle and ready for input? Does `--dangerously-skip-permissions` remove every onboarding and trust dialog of a first start, or does a settings key have to be written? | `HARNESS_PROMPT_RE`, `harness_trust` |
| e | Where does the interactive `agy` write the conversation under `~/.gemini/antigravity-cli/`, and in which format? Which line shows that the `time-loop` skill was loaded? What is the exact NDJSON schema of `agy -p --output-format stream-json`: tool calls, MCP calls, refusals, API and quota errors, and the terminal event? | `harness_transcript`, `harness_confirm`, `wait_loop_stopped`, K3, `cc-lint.sh --barrier-log --format agy` |
| f | In a short `/time-loop` run of several cycles: do `schedule` and `invoke_subagent` / `send_message` keep the cycles advancing across idle periods and compaction, and does the verifier's report come back to the coordinator? If not, does an external watchdog running `agy -p` / `agy -c -p` resume the campaign from `time-loop.state`? Which primitive stops a background task? | `time-loop/SKILL.md`, `bin/time-loop-watchdog.py` |
| g | Under `agy -p`, can `--settings`, `--mode` and `--sandbox` confine a session at the harness boundary: the file tools to the stage, the shell to the command shapes of `SHELL[lang]`, and a stage-local MCP server without `~/.gemini/config/mcp_config.json`? Which files and directories does `agy` load as instructions or configuration (`.agents`, `.agent`, `_agents`, `_agent`, `.gemini`, `GEMINI.md`, `AGENTS.md`, the files under `~/.gemini`)? Does `--disable-slash-commands` still let a staged skill load (see §8, Q4)? Which paths of the system, of `/etc` and of `HOME` does `agy` need inside `bwrap`, and which file of `HOME` holds its login? | `cc-actor.sh`, `cc-lint.sh`, `barrier.md` |

### Decision gate after Phase 0

- **Install.** If (a) finds a versioned download with a published checksum
  or signature, `agy.sh` pins and verifies it. If it does not, see §8, Q1:
  Phase 1 does not start before that question is answered.
- **Entry point.** Typed `/time-loop <dir> N` if (b) shows that the command
  is found; otherwise `agy -i "<prompt>"` with a prompt that loads the
  `time-loop` skill, as `choose-harness.md` §5.1 does for Copilot.
- **Credential mode in the tests.** `HARNESS_CREDENTIAL=file` with
  `GEMINI_API_KEY` if (c) shows that the API key carries a headless
  campaign. Otherwise the `persisted` mode of `choose-harness.md` §1.1 has to
  be designed and enabled first, with its K2 rule; today `selection.sh`
  refuses `persisted` for every harness.
- **Heartbeat and delegation.** The native `schedule` and `invoke_subagent`
  if (f) shows them reliable across idle periods and compaction. Otherwise
  `bin/time-loop-watchdog.py` is extended for `agy`, and the "Primitives on
  each harness" paragraph says whether the verifier is spawned or runs
  inline (the delegation barrier of `choose-harness.md` §1).
- **Scope of the `cc` driver.** If (g) shows that `agy -p` cannot confine
  tools, shell and MCP at the harness boundary, Phase 3 is dropped: `agy`
  stays refused by `cc-actor.sh` (`no-fresh-context`, as `copilot` and `none`
  are today), and the limitation is written in `barrier.md` and
  `docs/limitations.md`.

A result the gate does not cover becomes an open question in §8, not a
guess.

---

## 4. Phase 1 — project generation and manual use

### 4.1 Generator ([`auto-wp.py`](../auto-wp.py))

- Add `"agy"` to `HARNESSES` and to `MCP_HARNESSES`.
- Add `agy` to the harness menu of `parse_args` (`prompt_choice`), which then
  has five choices, and update the module docstring and the `--harness` help.
  The position of `agy` in the menu is open (§8, Q2).
- `LINKS`, `RESERVED` and `REUSED_DIRS`: `.agents -> config` is already
  written. Add a link, or a `.gemini` entry, only if spike (b) shows one is
  needed. A sixth link changes "the five links" of `auto-wp.md` §3.3 and the
  tests that count them.
- `--local-inference` stays limited to `LOCAL_INFERENCE_HARNESS`
  (`opencode`). `--harness agy --local-inference` is a usage error, as for
  `claude`, `copilot` and `none`; the existing check already gives it.
- In `Run.write_readme()`, set `manual_note` for `{{HARNESS_CAMPAIGN_NOTE}}`
  under `agy`, as is done for `copilot`: manual use only, no unattended
  campaign. Phase 4 removes it.
- `Run.harness_version()` reads the pin from `agy.sh`; it needs a line
  `AGY_VERSION=<release>`.

### 4.2 Harness templates (`templates/common/harness/`)

- **Add `agy.sh`**, appended to the Workshop hook `setup-base`, which runs
  as root:
  - Pin `AGY_VERSION=<release>`, with a `# renovate:` comment above it if a
    datasource can track the releases, and verify the download as spike (a)
    found. No `curl … | bash`.
  - Install outside `/root`, with the program reachable as
    `/usr/local/bin/agy` (for example under `/opt/autowp/agy/`, as
    `claude.sh` does). Skip the download when `agy` is already on `PATH`.
    End with `agy --version`.
  - Read no credential and write none.
- **Add `agy.readme.md`**:
  - The five sections `HARNESS`, `HARNESS_INSTALL`, `HARNESS_START`,
    `HARNESS_LOGIN` and `HARNESS_HOST`, which are
    `TestHarnessReadmeTemplates.PLACEHOLDERS` in `tests/test_auto_wp.py`.
  - `HARNESS_INSTALL`: the manual install line, pinned through
    `{{HARNESS_VERSION}}` and verified, with no `curl … | sh`.
  - `HARNESS_START`: `agy --dangerously-skip-permissions`, with the comment
    that it belongs only in the disposable container.
  - `HARNESS_LOGIN`: `agy login --no-browser` inside the container, and
    `GEMINI_API_KEY` if spike (c) confirms it. Never copy the host's
    `~/.gemini/` into the container.
  - `HARNESS_HOST`: never `--dangerously-skip-permissions` outside a
    container.
- **Update [`mcp-register.sh`](../templates/common/harness/mcp-register.sh)**:
  - Add `agy` to the `case $harness` filter and to the header comment.
  - Add the registration, with the flags before the name:
    ```bash
    agy) out=$(HOME=$home agy mcp add --type stdio "$name" -- "$bin" 2>&1) || out=$out ;;
    ```
  - The existing check `HOME=$home "$harness" mcp list` keeps the hook
    idempotent across `workshop refresh`. That `agy mcp list` answers without
    a login is *(unverified — spike)*.

### 4.3 Skills and Renovate

- Add an `agy` bullet to "Primitives on each harness" in
  [`templates/c/skills/time-loop/SKILL.md`](../templates/c/skills/time-loop/SKILL.md)
  and
  [`templates/rust/skills/time-loop/SKILL.md`](../templates/rust/skills/time-loop/SKILL.md).
  Until Phase 2 lands, the bullet says that unattended campaigns under `agy`
  are not enabled.
- [`renovate.json`](../renovate.json) already reads a `# renovate:` comment
  in `templates/common/harness/*.sh`. Change it only if `agy` needs a
  datasource or a package rule of its own.

### 4.4 Level-1 tests

`tests/test_auto_wp.py`:

- `TestInteractiveCompletion`: the menu text and the answers of
  `test_t2_all_missing_combinations`,
  `test_t2_interactive_matches_explicit_tree` and the other tests that type
  a harness number.
- `TestHarnessSelection.test_selected_harness_in_both_languages`: add `agy`
  for C and Rust. The test then checks the manifest, the README, the
  `setup-base` hook (the snippet, `sha256sum -c`, no `curl … | sh`,
  `/usr/local/bin/agy`), the manual-use note, and that the README names no
  other harness's installer.
- The MCP tests of `TestLocalInference`
  (`test_mcp_registration_is_wired_for_the_harnesses_that_take_it`,
  `test_each_harness_gets_its_documented_mcp_syntax`): `agy` is registered,
  with `agy mcp add --type stdio "$name"`.
- `TestHarnessReadmeTemplates`: add `agy` to the harness lists of
  `test_one_file_per_harness_with_every_placeholder`,
  `test_no_value_ends_in_a_newline` and
  `test_substitution_does_not_break_the_sentence_it_lands_in`.
- `TestLocalInference.test_flag_requires_harness_opencode`: add `agy`.

`tests/test_harness.py`:

- `HarnessSelection.test_unknown_values_fail_before_side_effects`: add `agy`
  to the refused values, so that the gate is pinned until Phase 2.
  `selection.sh` already refuses it; its error message names `agy` beside
  `copilot`.

Specifications changed in the same pull request: `design/auto-wp.md` (§1
usage, §1.1 values table, §1.1.2, §3.3, §3.4), `design/interactive-mode.md`
(§2.2 menu, §6 criteria and T2 to T5), `design/choose-harness.md` (§1.5 and
the status paragraph) and `docs/usage.md`.

---

## 5. Phase 2 — automated container tests and the campaign heartbeat

### 5.1 Test selection and credential

- **[`tests/lib/selection.sh`](../tests/lib/selection.sh)**: accept
  `HARNESS=agy`. Validate any `AUTOWP_AGY_*` variable this phase introduces,
  as `AUTOWP_OPENCODE_KEY_ENV` is validated.
- **[`tests/lib/secret.sh`](../tests/lib/secret.sh)**:
  - The default `AUTOWP_TOKEN_FILE` under `agy` (for example
    `~/.config/auto-wp/agy-api-key`), its hint in `secret_check_file`, and
    the header comment.
  - `secret_check_expiry` applies as for the other harnesses (the `.created`
    metadata). If spike (c) requires `agy login`, the `persisted` mode comes
    first (§3, decision gate).

### 5.2 Harness driver and provisioning

- **[`tests/lib/harness.sh`](../tests/lib/harness.sh)**, the `agy` case:
  - `HARNESS_PROMPT_RE` from spike (d).
  - `harness_write_launcher`: under the `file` mode, read
    `/run/autowp/token` into `GEMINI_API_KEY`, delete the file, turn the
    self-update off if spike (a) found one, and `exec agy
    --dangerously-skip-permissions`. The launcher exits 1 without the token,
    as the other launchers do. If spike (b) selects `-i`, the launcher takes
    the campaign request as its argument and `harness_start` does not type
    it.
  - `harness_trust`: write `~/.gemini/antigravity-cli/settings.json`, with
    `"modelProvider": "gemini"` when the credential is `GEMINI_API_KEY` and
    the keys of spike (d) that suppress the first-start dialogs.
  - `harness_transcript` and `harness_confirm` (the skill-load pattern of
    spike (e)), `wait_loop_stopped` (the idle measure reads the same file),
    the K3 allowlist of `k3` (the paths under `~/.gemini`), and
    `harness_stop` (also stops the watchdog if §5.3 adds one).
- **[`tests/lib/workshop.sh`](../tests/lib/workshop.sh)**: add
  `ws_install_agy` and its case in `ws_install_harness`.
- **[`tests/c/provision.sh`](../tests/c/provision.sh)** and
  **[`tests/rust/provision.sh`](../tests/rust/provision.sh)**: push the
  host's `agy` binary when it is on the host `PATH`, write the settings that
  hold no credential, and check that the host and container versions are
  equal (`C-prov.4-agy`, `R-prov.3-agy`). Skip with a note when `agy` is not
  on the host `PATH`, as for OpenCode.
- **[`tests/c/install-test.sh`](../tests/c/install-test.sh)** and
  **[`tests/rust/install-test.sh`](../tests/rust/install-test.sh)**: the
  `agy` case of C2.2 and R2.2-harness (the start line and the install URL the
  README must hold).

### 5.3 Watchdog and skill primitives

- If spike (f) selects an external watchdog:
  [`templates/common/tools/bin/time-loop-watchdog.py`](../templates/common/tools/bin/time-loop-watchdog.py)
  runs `opencode run` only. Give it the harness as a parameter, so that it
  runs `agy -p` / `agy -c -p` under `agy`, with the error and model
  detection of `agy`. The skill owns the watchdog and the tests only observe
  and stop it (`choose-harness.md` §3.3).
- Rewrite the `agy` bullet of both `time-loop/SKILL.md` files with the
  verified heartbeat, the delegation mode (`invoke_subagent`, or the inline
  verifier) and the entry point.

### 5.4 Level-1 harness tests (`tests/test_harness.py`)

- Add `AgyPrompt`: `HARNESS_PROMPT_RE` matches the captured `agy` input box
  and rejects ordinary output (`choose-harness.md` §8.2, test 6).
- `HarnessSelection`: remove `agy` from the refused values of
  `test_unknown_values_fail_before_side_effects`. Add tests for the `agy`
  launcher (the token, the flags), the trust settings, and `harness_confirm`
  against a recorded and neutralised transcript excerpt.
- If §5.3 changes the watchdog: the `agy` cases of the `Watchdog` tests.

Specifications changed in the same pull requests: `design/tests.md` (§3.3,
§3.5, §5.1, §6.1, §7) and `tests/README.md`.

---

## 6. Phase 3 — code-blind sessions of the `cc` driver

Only if spike (g) shows that `agy -p` confines tools, shell and MCP inside a
`bwrap` stage. The rules of `.kb/cc-corpus.md` apply and are restated where
they constrain the work.

1. **[`cc-actor.sh`](../templates/common/tools/bin/cc-actor.sh)**:
   - Accept `h == "agy"` in `sandbox_probe()` and `start()`; update the
     header comment that says which harnesses have a fresh context.
   - Add `"GEMINI_"` to `PROVIDERS`, which `session_env()` copies and
     `credential_kinds()` reads (`GOOGLE_` is already there). Pass
     `AGY_ADC_AUTH` only if spike (c) needs it.
   - Extend `INSTRUCTION_NAMES` with the names spike (g) confirms among
     `.agents`, `.agent`, `_agents`, `_agent`, `.gemini` and `GEMINI.md`.
   - Extend `PRODUCT_INSTRUCTIONS` with the same new names. It already holds
     `gemini.md` and `.agents`. The set is the same in `cc-actor.sh` and
     `cc-lint.sh`.
   - Define `USER_FILES["agy"]`: `~/.gemini/GEMINI.md`, `~/.gemini/AGENTS.md`,
     `~/.gemini/config/`, `~/.gemini/antigravity-cli/settings.json` and
     `~/.agents/skills`, corrected by spike (g).
   - Define `HOME_FILES["agy"]`, the login file the sandbox's `HOME`
     receives. Find it by running `agy login --status` in the sandbox, not
     from the binary or from memory.
   - Stage the `lean` or `rocq` skill under `.agents/skills/`, add that path
     to `staged_digest()`, write the stage-scoped MCP configuration
     (`lean-lsp`) and the restricted settings, and launch
     `agy -p "$prompt" --output-format stream-json --disable-slash-commands
     …` (but see §8, Q4).
2. **[`cc-lint.sh`](../templates/common/tools/bin/cc-lint.sh)**:
   - Extend `INSTRUCTION_DIRS`, `STAGE_LAUNCH` and `PRODUCT_INSTRUCTIONS`
     with the names above.
   - Add the adapter `reduce_agy` and the value `--format agy` of
     `--barrier-log` (`barrier_log()`): it reads the `stream-json` events,
     reduces tool, MCP and shell calls to the common form, and decides
     completeness (the terminal event) and denials (proof that `agy` refused
     the call before it ran).
   - The event types, keys and statuses the adapter knows are those of the
     captures. None is added from the binary or from memory.
3. **`barrier.md` and the prompts**
   (`templates/common/skills/cleanroom-sl/references/`): the `agy` rows of
   the command table, of the sandbox home table and of the user-files table;
   the instruction names; the `harness:` line of the launch record; the same
   names in the prompts `model-author.md` and `model-auditor.md`.
4. **Fixtures and tests**:
   - Capture real `agy` sessions, confined and unconfined, and commit them
     under `tests/fixtures/cc-actor/agy/` in the neutral form of that
     directory's README, with one row per new kind of value. Never a token,
     an e-mail address, an account id or a real session id.
   - Every capture has an expectation in `test_T17_captured_transcripts`
     (`tests/test_templates.py`).
   - `TestCcActor` covers `USER_FILES`, the `bwrap` command line, `start`
     and `collect` under `agy` with a stub harness.
   - `tests/c/install-test.sh`: C2.8 and C2.9 run the sandbox probe under
     `agy`; today they apply to `claude` and `opencode` only.
5. **Knowledge base and specification**: `.kb/cc-corpus.md` (three
   harnesses, what was captured), `design/cc-driver-impl.md` and
   `docs/limitations.md`.

---

## 7. Phase 4 — verification ladder and documentation

### 7.1 Verification ladder

Cheapest first. A failure stops the ladder and is fixed at its level.

| Level | What | Needs |
|---|---|---|
| 1 | `make test` and `make lint` pass | the host |
| 2 | `HARNESS=agy make test-c-l2` and `HARNESS=agy make test-rust-l2`: the install tests pass, C2.2 and R2.2-harness included | LXD, no credential |
| 2 | By hand, in a generated workshop: `agy` is on the `workshop` user's `PATH`, it loads every skill, and `agy mcp list` names the SDK servers. No automated check launches a workshop per harness (`auto-wp.md` §1.1.2) | Workshop, no credential |
| 2 | If Phase 3 landed: C2.8 and C2.9 pass, that is `bin/cc-actor.sh sandbox <role>` exits 0 under `agy` | LXD, `bwrap` |
| 3 | `HARNESS=agy` smoke test (`tests/c/smoke-test.sh`, `tests/rust/smoke-test.sh`): K4 passes, the transcript shows the `time-loop` skill loaded and not only the prompt text, the state file has at least two `wake=` lines (C3.5 strict), and no process is left after `harness_stop` | the credential |
| 3 | One short `/time-loop` campaign under `HARNESS=agy` (`tests/c/gzip-test.sh` or `tests/rust/sudo-rs-test.sh`, a 2-hour budget) ends on its deadline or terminus | the credential |
| 3 | If Phase 3 landed: one code-blind session of the `cc` driver under `agy` ends with a `HELD` barrier log | the credential, `bwrap` |
| 4 | Optional: the real campaign (`tests/c/acceptance.sh`) | the credential, valid beyond the budget |

Each run at level 3 or 4 records the `agy` version, the credential mode, the
result and the failures.

### 7.2 Documentation updates

- [`design/choose-harness.md`](choose-harness.md): an `agy` column in the
  table of §1, with the date of each verified cell and the cells that stay
  unverified; §1.2 and §1.5 (the accepted values); §8.1; the status
  paragraph.
- [`design/auto-wp.md`](auto-wp.md), [`design/tests.md`](tests.md),
  [`design/interactive-mode.md`](interactive-mode.md),
  [`docs/usage.md`](../docs/usage.md),
  [`docs/campaign-tests.md`](../docs/campaign-tests.md),
  [`docs/layout.md`](../docs/layout.md) (the harness list, and this plan),
  [`tests/README.md`](../tests/README.md) and [`README.md`](../README.md).
- Remove the `manual_note` of `agy` in `auto-wp.py`, and the "not enabled"
  wording of the skill bullet, once the level-3 checks of §7.1 pass.

### 7.3 Definition of "implemented"

Automated campaigns under `agy` are implemented when all of the following
hold; it is the gate of `choose-harness.md` §10.6 applied to `agy`.
Generation and manual use (Phase 1) do not satisfy it.

1. `HARNESS=agy` is accepted by the test scripts, and an unknown value is
   still refused.
2. Levels 1 and 2 of §7.1 pass, and the level-3 smoke test has passed once.
3. One `/time-loop` run under `agy` has ended on its deadline or terminus,
   and its record names the version, the credential mode and the result.
4. The `agy` column of `choose-harness.md` §1 has no unverified cell that a
   test depends on.
5. The spike report exists, and the decisions of §3 are written in the
   specifications.

---

## 8. Open questions

- **Q1 — the installer.** The documented install route is
  `curl -fsSL https://antigravity.google/cli/install.sh | bash`, which
  installs to `~/.local/bin/agy`. The public documentation names no pinned
  download and no checksum. If spike (a) finds none, the choice is: pin a
  release URL and record the sha256 of each architecture's binary in
  `agy.sh`; or do not install `agy` from the generated hook and document a
  manual install, as `--harness none` does. `TestHarnessSelection` requires
  `sha256sum -c` in the hook of every installed harness.
- **Q2 — the menu.** Where does `agy` go in the harness menu? As choice 4,
  with `None` moving to 5, the manual choice stays last, but the documented
  answer `4` (`interactive-mode.md` §6, criterion 1 and T2, T3) changes
  meaning. As choice 5, after `None`, no existing answer changes.
- **Q3 — the `.agents` link.** `.agents` is a link to the whole of
  `config/`, which also holds `auto-wp.json`, `commands/` and the driver
  files. Spike (b) says whether `agy` reads any of it as rules or
  configuration. If it does, the wiring of `auto-wp.md` §3.3 needs a
  decision that also touches the other harnesses.
- **Q4 — `--disable-slash-commands` and staged skills.** The public
  reference describes the flag as stopping slash-command and skill expansion
  in print mode. §6 passes it and also stages the `lean` or `rocq` skill
  under `.agents/skills/`. If the flag stops the skill from loading, one of
  the two has to go. Spike (g) decides.
- **Q5 — `--mode auto` and `--sandbox`.** The public reference says that
  `auto` needs the terminal sandbox and is not available to business and
  enterprise accounts, and that `--sandbox` has no effect when the sandbox
  is unavailable (since 1.4.4). Neither can then be the confinement of a
  code-blind session on its own; the `bwrap` sandbox of `cc-actor.sh` stays
  the barrier. Spike (g) records what each flag does inside `bwrap`.
- **Q6 — accounts, terms and cost.** `choose-harness.md` §6 states them for
  Claude and Copilot. For `agy`: which account or API key the tests assume,
  whether its terms allow unattended use, what a 2-hour and a 96-hour
  campaign cost, and whether `agy` has a spend limit. A campaign sends
  third-party source code to the provider.
- **Q7 — the key in the session.** Under the `file` mode the launcher
  exports `GEMINI_API_KEY`, so the agent's shell and the MCP servers inherit
  it, as with the other harnesses. Whether `agy` can hide a variable from
  its tools (Copilot's `--secret-env-vars`) is not known.
