# auto-wp — specification

`auto-wp.py` bootstraps a new verification project: it creates a directory
pre-loaded with the agent configuration (skills and slash commands) needed to
drive a formal-verification campaign on C or Rust code. The configuration is
modelled on `../use-frama-c/config/` (C) and `../use-creusot/config/` (Rust).

Version described: **0.11.0** (0.11.0: the `fips` and `cc` drivers print a
`note:` line marking them experimental, and the harness installers are
pinned and verified; see `CHANGELOG.md`. 0.10.0: `--driver cc`, the cleanroom then a
simulated Common Criteria EAL7-ready evaluation, with no certificate, specified in
[`cc-driver-impl.md`](cc-driver-impl.md); this file states only what the
driver changes in the command line, the output and the installed files.
0.9.0: `--driver fips` installs the FIPS 140-3
corpus `specs/`, [`fips-corpus-spec.md`](fips-corpus-spec.md); no PDF ships in
`templates/` any more). Missing language, harness and directory are
completed interactively as specified in [`interactive-mode.md`](interactive-mode.md);
scripts must supply all three explicitly. The `--harness` option (§1.1) selects
`claude`, `opencode`, `copilot` (manual use only), `agy` (Level 3 campaign
verification pending) or `none`.
Two further options take no choice away from a script, because each has a
default that reproduces earlier behavior: `--local-inference` /
`--no-local-inference` (§1.2) points OpenCode at a local inference server
whose address comes from `~/.local-llm-machine-ip.txt`, and `--no-byobu`
(§3.7.5) drops the workshop's byobu auto-attach.
Automated Copilot campaigns remain gated in the test drivers.
Skills have strict YAML descriptions within 1,024 characters, and the
common tools include the OpenCode watchdog. Compared with 0.5.0, the Rust layer has its
own `/time-loop` command and `time-loop` skill (§4.3.7 step 5), so
`/time-loop mycrate 72` works in a Rust project as in a C one; the manifest's
`commands` is `time-loop` under `--rust`. Compared with 0.4.0, the campaign driver of
`fips-skill-spec.md` is implemented: `--driver rmf|fips` and `--level` choose
which skill drives the campaign (`/rmf` or `/fips`), the manifest records
`driver` and `fips_level`, `templates/c/tools/` gains
`bin/fips-lint.sh` (the vendored `NIST.FIPS.140-3.pdf` of 0.5.0 to 0.8.0 is
replaced in 0.9.0 by the `specs/` corpus, installed under `--driver fips`
only, [`fips-corpus-spec.md`](fips-corpus-spec.md)), the `time-loop` skill and command read the driver through their
table, and `bin/crosswalk-gen.sh` and `bin/ledger-ratchet.sh` learn the FIPS
kind. Compared with 0.3.0, the harness wiring of
§3.3 also covers OpenCode (`.opencode/{skills,commands}`), so a generated
project works with Claude Code and with OpenCode. Compared with 0.2.0, the common layer has a
`tools/` directory of its own, merged with the language layer's (§3.6, §4.1):
`bin/rmf-lint.sh`, the machine gate of the `rmf-sl` risk study, is installed
in Rust projects too, its endogeneity tripwire recognises Rust code as well
as C, and `rmf-sl` names its Rust consumer, `creusot-monitoring` (§4.3.4).
Compared with 0.1.0, the 0.2.0 generated project
also carries a Workshop definition (`.workshop/`, §3.7), so that its
toolchain can come from the SDKs of `sdks/` (§4.5) instead of being built in
the container; the README's quick start gains the matching Workshop and
Multipass routes (§3.4). The 0.1.0 behaviour (LXD container, toolchain built
by hand or by `frama-c-launch`) is kept as the fallback.

## 1. Command line

```
./auto-wp.py [-h] [--c|--rust] [--driver rmf|fips|cc] [--level 1|2|3|4]
             [--model-language lean|rocq] [--depth-format 2|3]
             [--corpus-seed CLASS=URL ...] [--target-public] [--corpus-age DAYS]
             [--harness claude|opencode|copilot|agy|none]
             [--provers all|no-alt-ergo]
             [--local-inference|--no-local-inference] [--no-byobu]
             [<directory-name>]
```

| Argument           | Meaning                                                                  |
|--------------------|--------------------------------------------------------------------------|
| `--c`              | Install the C configuration (Frama-C/WP). No default; language is asked interactively when omitted and stdin and stderr are terminals. `--driver cc` implies it. |
| `--rust`           | Install the Rust configuration (Creusot).                                |
| `--driver`         | Which skill drives the campaign: `rmf` (NIST RMF, the default), `fips` (FIPS 140-3) or `cc` (the cleanroom, then the Common Criteria EAL7-ready process; a C driver, [`cc-driver-impl.md`](cc-driver-impl.md)). Each driver installs its own campaign command (`/rmf`, `/fips` or `/cc`); the skills of the three drivers, and the linters of the project's layers, are installed whatever the driver (§4.1, §4.2.1). A corpus is installed for its driver only: `specs/` under `fips`, `cc-specs/` under `cc` (§3.6). |
| `--level`          | The target FIPS 140-3 security level, 1–4. Required with `--driver fips` and refused otherwise — Ann. 7 says the level "must be chosen", so there is no default. |
| `--harness`        | Which agent harness the project is generated for: `claude`, `opencode`, `copilot` (manual use only), `agy` (Google Antigravity CLI; Level 3 campaign verification pending) or `none`. No default; asked interactively when omitted and stdin and stderr are terminals. It selects the README's harness and what Workshop installs. `none` installs no harness: the user installs one by hand (§1.1). |
| `--local-inference` | Only with `--harness opencode`: point OpenCode at a local OpenAI-compatible inference server instead of a cloud provider (§1.2). Asked interactively when neither spelling is given; off when it cannot be asked. |
| `--no-local-inference` | Only with `--harness opencode`: keep the cloud provider and ask no question. The generated project is then identical to one from before §1.2 existed. |
| `--model-language` | With `--driver cc` only: the language of the code-blind model, `lean` (the default) or `rocq` (`design/proove-with-rocq.md`). Recorded as `model_language` in the manifest, under `cc` only; refused with another driver. |
| `--depth-format`   | With `--driver cc` only: the depth format of the code-blind model, `2` (the default, for now) or `3` (being built). A format-2 project is generated from the base templates alone, as before the option. `3` lays the overlay `templates/depth3/` over the copied base before the first commit: the markers `depth-format` (3) and `depth-format-3-revision`, the format-3 code `bin/cc_f3*.py`, and the forks `*.f3.md` of some base texts; the skill pin then holds the format. Not in the manifest. Decided 2027-01-01: the default becomes `3` once format 3 is complete. Refused with another driver, and for a language with no layer in `templates/depth3/`. |
| `--corpus-seed`    | With `--depth-format 3` only, repeatable: `CLASS=URL`, a declared seed of the corpus of depth format 3 (`CLASS` `K1` to `K7`), recorded as `corpus_seeds` in the manifest; `bin/cc-corpus.sh` fetches it, under the seed refusals, when the target is public. A format-3 manifest always holds the key (an empty list without the option); a format-2 one never. |
| `--target-public`  | With `--depth-format 3` only: the target is public, so `bin/cc-corpus.sh fetch` may send requests for its documentation (`target_public: true` in the manifest; `false` in a format-3 manifest without it). Without it the corpus is the in-tree documents only and no request leaves the machine. |
| `--corpus-age`     | With `--depth-format 3` only: the days before the project's first commit that every document of the corpus must date from, at least 14 (the default, used when the option is absent); recorded as `corpus_age` in the manifest. `CC_CORPUS_AGE` may only raise it at a fetch. |
| `--provers`        | Which provers the project's tools and skills use: `all` (the default) or `no-alt-ergo` (§4.2.3). Recorded as `prover_set` in the manifest. Alt-Ergo stays installed in the SDK either way. |
| `--no-byobu`       | Do not configure the byobu auto-attach session in the workshop (§3.7.5): the `setup-project` hook is dropped and the `byobu` package is taken out of `setup-base`'s apt line, so `workshop shell` opens a plain shell and `tmux` is the user's to manage. Byobu is configured by default. |
| `<directory-name>` | Path of the project directory to create, asked interactively when omitted and stdin and stderr are terminals. Relative paths resolve against the current working directory. |

- `--c` and `--rust` are mutually exclusive; giving both is a usage error.
- `--driver cc` with `--rust` is a usage error. With neither language option
  it sets the language to C, which is then neither asked nor reported as
  missing (`cc-driver-impl.md` §2).
- `--driver fips` without `--level` is a usage error; `--level` without
  `--driver fips` is a usage error; `--level` outside 1–4 is a usage error
  (exit 2, nothing created).
- `--harness` takes one of the five values above; any other is a usage
  error. Copilot generation does not enable automated campaigns
  (`choose-harness.md` §1.5), and `agy` keeps a pending-verification note
  until Level 3 passes (`agy-as-harness.md` §7.2).
- `--local-inference` and `--no-local-inference` exclude each other, and
  either one without an explicit `--harness opencode` is a usage error
  (exit 2, nothing created): the option configures that one harness, and with
  `--harness` omitted the harness is not yet known when the options are
  validated. They are the only options that are *not* required of a script:
  when neither is given and the question cannot be asked, the answer is "no"
  (§1.2), so a command that predates them generates what it always did.
- `--no-byobu` takes no value and is accepted under every harness.
- At most one positional argument is accepted. Missing language, harness and
  directory are asked in that order, only when both stdin and stderr are
  terminals; otherwise all missing choices are reported together as a usage
  error, without reading stdin (`interactive-mode.md` §4).
- Explicit options are validated before any question. Fully explicit commands
  do not prompt or read stdin. Menus have no default answer. Prompted paths
  are literal, stripped of surrounding whitespace but not expanded or split.
- `-h` / `--help` prints usage and exits with status 0.

Example:

```
./auto-wp.py --c --harness claude foobar
```

creates `foobar/` containing `config/` (skills and commands), the links
`.agents`, `.claude/{skills,commands}` and `.opencode/{skills,commands}`, the
tools of the language layer,
a `README.md`, a Workshop definition in `.workshop/` (§3.7), and a git
repository (§3).

### 1.1 `--harness` — choosing the agent harness (0.7.0)

`--harness` is the generation-time counterpart of the test scripts'
`HARNESS=<value>` (`design/choose-harness.md` §1.5). It answers one question:
which agent harness will run in this project's container, so that the
generated files say so and, where possible, install it.

| Value | Meaning |
|---|---|
| `claude` | Claude Code; selects its install, login and launch instructions. There is no default harness. |
| `opencode` | OpenCode (`choose-harness.md` §2). |
| `copilot` | Install GitHub Copilot CLI and document manual login and supervised tasks. Automated campaigns remain gated (`choose-harness.md` §5). |
| `agy` | Install Google Antigravity CLI (`agy`, pinned and sha256-verified under `/opt/autowp/agy/bin/agy`, linked to `/usr/local/bin/agy`), register SDK MCP servers, and document `agy login --no-browser` and `GEMINI_API_KEY` (`agy-as-harness.md`). Full Level 3 campaign verification is pending; `--driver cc` code-blind sessions are refused (`no-fresh-context`). |
| `none` | No harness. The project is the same, the README gives no harness install or start line, and the Workshop definition installs nothing: **the user installs a harness by hand inside the workshop** (`workshop shell`) and starts it in `tmux`. |

**What does not change with the value.** The skills and commands, the tools,
the `.workshop/` SDK list, and the five links of §3.3 (`.agents`,
`.claude/…`, `.opencode/…`). The links stay under every value, `none`
included: they cost nothing, they are what lets a harness installed later
(or a second one) find the same definitions, and the Copilot CLI already
reads `.agents/skills` and `.claude/skills`. The skills and commands live
once in `config/` whatever the harness.

**What changes with the value.**

1. **`config/auto-wp.json`** gains `"harness": "<value>"` (§3.2).
2. **The README.** Item 2 of §3.4 shows only the chosen harness's install and
   start lines, and its section "The agent harness" describes only that one
   (login, credential rules, permission flag). Under `none` the install and
   start lines are replaced by one paragraph (§1.1.1).
3. **The Workshop definition** (§3.7). For `claude`, `opencode`, `copilot` and
   `agy`, the project-local SDK installs the harness at launch: the
   program appends the harness's install snippet
   (`templates/common/harness/<value>.sh`, one per enabled harness) to
   `.workshop/autowp-packages/hooks/setup-base`.
   Under `none` nothing is appended. The snippet installs for every user of
   the workshop (a system-wide location such as `/usr/local/bin`), since
   `setup-base` runs as root. The Claude, OpenCode and Antigravity CLI installers
   install under `/opt/autowp/<harness>` and link into `/usr/local/bin`, avoiding
   inaccessible `/root` paths. Both Claude and OpenCode were executed successfully
   as root and then as the non-root `ubuntu` user in a throwaway Ubuntu 24.04
   container (2026-11-09), and `agy` was verified the same way (2026-12-15); an
   actual generated Workshop launch remains **unverified**. The README's
   conditional install step remains the fallback. Copilot uses its standalone
   installer with `PREFIX=/usr/local`, without Node or login; it skips an
   existing binary and checks `copilot --version`. For the same four values
   the program also appends `mcp-register.sh` to `setup-project`: at launch
   it registers the MCP servers of the mounted SDKs with the harness
   (§3.7.1).
4. **The output** (§3.6) gains the line `  harness:  <value>`.

The harness is not asked to authenticate at generation time: no credential is
read or written by `auto-wp.py`, and login stays interactive in the container
(§3.4), whatever the value.

#### 1.1.1 The `none` README

Under `none`, step 2 of each way (A, B, C) of §3.4 ends at "start `tmux`",
then a paragraph, the same in both languages:

> No agent harness is installed. Inside `workshop shell` (or the LXD
> container), install a harness that reads `.agents/skills`,
> `.claude/skills` or `.opencode/skills`. Start it in `tmux` and log in
> inside the container. Never copy a host credential into it. If the
> harness cannot load project commands, load the `time-loop` skill explicitly.

Step 3 (`/time-loop grub 72`, or its Rust form) is unchanged: a harness that
cannot run slash commands is the user's to adapt, as `choose-harness.md` §1
says for a harness with no verified primitive. The README does not name a
harness's flags, so it cannot go stale on one. `none` is also the value for a
harness this repository does not know.

#### 1.1.2 Tests

`tests/test_auto_wp.py` gains, for both languages: each accepted value
generates and records `harness` in the manifest; missing choices on non-terminal
input exit 2 naming every missing choice (`interactive-mode.md` T1), while
interactive selections match explicit generation (T2), including Copilot;
an unknown value exits 2; `--harness none` generates a
README without the install and start lines of any harness and a `setup-base`
without a harness snippet; each of the other values produces a `setup-base`
with its snippet and the selected harness's instructions. Copilot's README
explicitly marks the unattended campaign instructions as unsupported,
keeps approval prompts enabled, and documents `copilot login --device-code`.
`HARNESS=copilot` still fails in the test drivers. Not written yet: a
level 3 check that launches a generated workshop for each of `claude` and
`opencode` and confirms the harness is on the `workshop` user's `PATH` (the
**unverified** point of item 3), and one for `none` that confirms none of
them is. Today `ws_install_harness` (`tests/lib/workshop.sh`) only reports a
harness the workshop already installed, and otherwise installs it as step 2
of the README does.

### 1.2 `--local-inference` — OpenCode against a local model

`--harness opencode` can drive a model on the local network instead of a
cloud provider. This is the only option that applies to a single harness, and
the only one with an interactive question of its own.

**Asking.** When neither `--local-inference` nor `--no-local-inference` is
given, the harness resolves to `opencode`, and both stdin and stderr are
terminals, one further menu is asked — after the harness it belongs to and
before the directory, so the questions follow the order of the generated
configuration:

```text
Use a local inference server for OpenCode?
1. No (connect OpenCode to a cloud provider)
2. Yes (an OpenAI-compatible server on your network, such as Ollama)
Type 1 or 2:
```

`1` has the effect of `--no-local-inference`, `2` of `--local-inference`;
an invalid answer repeats this menu alone, as in `interactive-mode.md` §3.

This deliberately departs from `interactive-mode.md` §1's "a fully specified
invocation runs without questions": `--c --harness opencode foo` at a
terminal now asks this one. The three choices of that specification remain
*required* and this one does not, which is what keeps the departure safe —
when the question cannot be asked the answer is "no", so no script changes
behavior and no new value has to be supplied anywhere. `--no-local-inference`
suppresses the question for a user who wants the old terminal behavior.

**The host is not an argument.** It is read at hook time from
`.local-llm-machine-ip.txt` — one line, the address of the local LLM host —
the file `skills/sl-auditor`, `skills/time-loop` and
`sl-internal/scripts/no_ceiling_gate.py` already use to reach the
cross-provider judge. No address is stored in `templates/` or on the command
line. `AUTOWP_INFERENCE_HOST` overrides the file for a test run;
`AUTOWP_INFERENCE_PORT`, `AUTOWP_INFERENCE_SUBAGENT_PORT`,
`AUTOWP_INFERENCE_MODEL`, `AUTOWP_INFERENCE_USER` and `AUTOWP_PROJECT_DIR`
change the rest. Every budget setting of the table below has a variable of
its own too — `AUTOWP_INFERENCE_CONTEXT`, `AUTOWP_INFERENCE_OUTPUT`,
`AUTOWP_INFERENCE_KEEP_TOKENS`, `AUTOWP_INFERENCE_TOOL_MAX_LINES`,
`AUTOWP_INFERENCE_TOOL_MAX_BYTES`, `AUTOWP_INFERENCE_REASONING_EFFORT` and
`AUTOWP_INFERENCE_SMALL_MODEL` — all with defaults, so the snippet needs no
argument. Each is listed with its default in the snippet's own header block,
and a test fails on a variable the snippet reads and the header does not
document.

**Two locations, and why there must be two.** The hook looks in the
container's home (`~/.local-llm-machine-ip.txt`) first, then in the project
directory (`/project/.local-llm-machine-ip.txt`, `AUTOWP_PROJECT_DIR`). The
second is not a convenience: the hook runs **only at launch and refresh**,
and the container's home does not exist until the first launch has finished,
so a home-only file can never be found on that first run. Before this was
fixed, a project generated with `--local-inference` reliably produced no
configuration on its first launch, and the generated README promised one
unconditionally. The project directory is mounted into the workshop, so a
copy there is in place in time. When the project copy is the one used, the
hook also installs it into the home, because the shipped gates read
`$(cat ~/.local-llm-machine-ip.txt)` and would otherwise still have no
address.

`auto-wp.py` seeds that project copy at generation time from the generating
machine's own `~/.local-llm-machine-ip.txt`, when it has one (§3.8); an
existing file in the project is kept, and a missing source is a warning, not
an error.

When no location has the file and no override is set, **no configuration is
written** and the hook prints both paths it tried — the rule `sl-auditor`
states for the judge: ask for the file, never invent an address. It is not an
error, because provisioning must still produce a container in which the file
can be created; the fix is to write it and run `workshop refresh`.

**What changes with the value.** Under `--no-local-inference`, nothing: the
generated tree is byte-identical to one produced before this option existed,
which §1.2.1 tests directly. Under `--local-inference`:

1. **`config/auto-wp.json`** records `"local_inference": true` (§3.2).
2. **The Workshop definition.** A second snippet,
   `templates/common/harness/opencode-local-inference.sh`, is appended to
   **`setup-project`**, not to `setup-base` (§3.7.1). It writes
   `~/.config/opencode/opencode.json` for the workshop user, and keeps an
   existing file, so a `workshop refresh` never discards local edits. That
   check precedes host resolution: a configuration already in place needs no
   address.

   **Which hook, and why it matters.** Workshop's launch order is: the base,
   then `system` and each SDK with its `setup-base`, **then mount the
   project**, then `setup-project`
   (`skills/workshop/references/workshop-usage.md`: *"Mounts connect after
   `setup-base`. Seed them in `setup-project`"*). `setup-base` runs as root,
   `setup-project` as the workshop user. This snippet needs exactly what only
   the later hook has: the project mount, where the address file is (§3.8),
   and the user's own home to write into. Placed in `setup-base` it ran before
   the mount existed, found no address, and skipped — so a project generated
   with `--local-inference` produced no configuration on its **first** launch,
   which is every launch that matters. That was observed twice on real
   projects before the snippet moved; a test now pins the placement.

   Because `--no-byobu` deletes `setup-project` whole (§3.7.5) and that
   deletion happens first, the snippet recreates the hook when it is missing,
   with a short header in place of the byobu configuration and the mode the
   template ships (0644, no shebang).
3. **The README.** The harness's login paragraph is replaced by the
   "Local inference" paragraph: no login and no API key, how to create
   `~/.local-llm-machine-ip.txt`, the two servers to run, and the two things
   about them that are easy to get wrong (below).
4. **The output** (§3.6) reads `  harness:  opencode (local inference)`.

**What the written configuration says, and why.** Each setting answers a
failure mode of a single-slot local runner observed in an Ollama server log,
or a measured cost of a 96-hour campaign against one (the figures are from
`mac-optim.md`, a note that is not in this repository, and the 2026-11-24
session logs):

| Setting | Reason |
|---|---|
| `headerTimeout` 3600000 | No response header is sent until the prompt has been processed, so OpenCode's 5-minute default aborts turns the server would have finished; it then retries three times and halts the session. |
| `plugins: ["-opencode.provider.ollama"]`, with `package` and `models` given explicitly | OpenCode's discovery takes over any provider named `ollama` and replaces its `settings`, silently dropping those timeouts. |
| a second provider `ollama-sub`, with `agents.general` and `agents.explore` on it | A subagent's prompt shares almost no prefix with its parent's; on one server it evicts the parent's prompt cache and the next parent turn reprocesses the whole context. |
| `compaction.buffer: "50%"` | Keeps prompts in the range that stays fast instead of compacting only near the context limit. |
| `model` | `opencode run` — what the `time-loop` watchdog calls — takes the config default, so without it the campaign runs on whatever cloud model OpenCode would otherwise pick. |
| `limit: {context, output}` on **every** model entry (`AUTOWP_INFERENCE_CONTEXT` 120000, `AUTOWP_INFERENCE_OUTPUT` 16000) | With no `limit` declared, OpenCode sizes prompts against its own assumed window — 262 144 in 2.3.2 — so `buffer: "50%"` compacted only near 131k tokens, where decode measures 28.9 tok/s against 45–52 tok/s under 60k. Declaring 120000 moves the threshold to about 60k and shrinks a cold re-prefill after a prover wait by the same factor. The declared window is also the one that must stay **at or below** `OLLAMA_CONTEXT_LENGTH` on both servers: OpenCode never reads the server's figure, so declaring more than the server allows is the silent truncation cliff. Lowering the servers first, with the window still undeclared, *creates* it. |
| `compaction.keep.tokens` 15000 (`AUTOWP_INFERENCE_KEEP_TOKENS`), rather than the 24000 this option first shipped with | Kept text is re-read after every compaction, and declaring the window makes compactions more frequent. |
| `tool_output: {max_lines: 300, max_bytes: 12288}` (`AUTOWP_INFERENCE_TOOL_MAX_LINES`, `AUTOWP_INFERENCE_TOOL_MAX_BYTES`) | The 2000-line / 50 KiB default let a single bash output of 48.9k characters into the parent's context; bash I/O is 85 % of the visible stream. Output past the cap is spilled to a file, whose absolute path the `time-loop` skill states (§4.2.2) because guessing it failed three times. |
| `agents.build.request.body.reasoning_effort` (`AUTOWP_INFERENCE_REASONING_EFFORT`, default `low`; an **empty** value omits the key) | 83.5 % of decode tokens were invisible reasoning, while visible assistant text averaged 523 characters a turn. It is set through the per-agent **request body**, never through a model variant (`provider/model#low`): a variant changes the model id, and an id the provider cannot resolve falls back to a cloud model without saying so, whereas an unknown body key is at worst ignored by the server. |
| `AUTOWP_INFERENCE_SMALL_MODEL`, **unset** by default | Set, it adds that model to the `ollama` provider with its own `limit` and points `agents.explore` at it, so search turns do not occupy the big model. Unset, `explore` stays on `ollama-sub` with the main model, because a model that is not loaded on the host is not faster. |

**The model name is not discovered.** Only the host address is read from a
file; the model is `AUTOWP_INFERENCE_MODEL` or the default, so the written
configuration can name a model the server does not have. The hook therefore
asks `/api/tags` once and warns, listing what the server does serve and the
`ollama pull` that would fix it. It is advisory in both directions: a missing
model still gets its configuration written, because the model can be pulled
afterwards, and a server that cannot be reached is reported as unchecked
rather than treated as an error — provisioning must not require the inference
host to be up. `AUTOWP_INFERENCE_CHECK=0` skips the request entirely, for a
provisioning run with no route to the host. Discovery is not the alternative:
OpenCode's own ollama plugin would populate `models` from that same endpoint,
and disabling it is what keeps the timeouts (failure mode 2).

Two properties of the servers themselves are documented rather than
configured, because they live on the LLM host: both servers need the **same
context length**, and at least the declared `limit.context` (OpenCode sizes
prompts against its own window, so a smaller one on either server truncates
prompts with no error), and `OLLAMA_KEEP_ALIVE` must exceed the watchdog's
wake interval (a runner that unloads takes its prompt cache with it). The
generated README names `OLLAMA_CONTEXT_LENGTH` for the first and gives both
`ollama serve` lines.

#### 1.2.1 Tests

`tests/test_auto_wp.py` gains, for both languages: `--no-local-inference` and
the flagless default leave `setup-base` byte-identical to the template plus
`opencode.sh` and record `"local_inference": false`; `--local-inference`
leaves `setup-base` the same, appends the second snippet to `setup-project`
(after the template's byobu hook and before the MCP registration), keeps both
hooks valid under `bash -n`, and records `true`; either option under another harness, or
without `--harness`, exits 2 and creates nothing; the two spellings exclude
each other; the other harnesses record no `local_inference` key at all. The
snippet itself is executed against a throw-away home: with a
`~/.local-llm-machine-ip.txt` it produces both `baseURL`s from that file;
with the file missing or empty it writes nothing, says so, and still exits 0;
with the environment overrides it honors them. One test fails on any literal
IPv4 address outside the documentation range 192.0.2.0/24 in the snippet or
in a generated README, so the hardcoded address this option first shipped
with cannot come back.

Five further tests cover the budget settings of the table above, each by
reading back the JSON the snippet wrote: the `limit` of every model entry in
both providers and its two overrides; `compaction.keep.tokens` 15000 and the
`tool_output` pair with theirs; `agents.build` carrying
`request.body.reasoning_effort` `low`, honoring another value, and
disappearing entirely — `agents` reduced to `explore` and `general` — when
the variable is set to the empty string, with the whole configuration
asserted free of the `#` of a model variant; `explore` on `ollama-sub` with
no `AUTOWP_INFERENCE_SMALL_MODEL` and on `ollama/<small model>`, which is
then the second entry of the `ollama` provider with a `limit` of its own,
when there is one; and that the snippet's header block documents every
`AUTOWP_*` variable the snippet reads. Each of those runs parses the written
file, so no combination of the optional keys can produce invalid JSON.

## 2. Implementation constraints

- A single executable file `auto-wp.py` at the repository root, starting with
  `#!/usr/bin/env python3`, mode `0755`.
- Python ≥ 3.10, standard library only (`argparse`, `pathlib`, `shutil`,
  `json`, `datetime`, `subprocess`).
- Runs on Linux; nothing in it may prevent it from running on macOS.
- Does not use the network and does not read `../use-frama-c` or
  `../use-creusot` at run time (see §4).
- The only external program it runs is `git` (§3.5), and only if it is on the
  `PATH`.

## 3. Behaviour

### 3.1 Target directory

1. If `<directory-name>` does not exist, create it (including missing
   parents). If it is a symbolic link to a directory, use that directory.
2. If it exists and is not a directory, fail (exit 1).
3. Fail (exit 1) without modifying anything if any of these already exists in
   it: `config`, `.agents`, `.claude/skills`, `.claude/commands`,
   `.opencode/skills`, `.opencode/commands`, a
   `.claude` or `.opencode` that is not a directory, `.workshop/autowp.yaml`,
   `.workshop/autowp-packages`, or a `.workshop` that is not a directory
   (the lists `RESERVED` and `REUSED_DIRS` in the program). An existing `.claude/` or
   `.opencode/` directory is
   fine (it often holds settings) and is reused; so is an existing
   `.workshop/` directory (a checkout that already has workshops of its own,
   §3.7.4). Other existing content is left untouched, so `auto-wp.py` can be
   run inside an existing source checkout.

### 3.2 The `config/` tree

The skills and commands are installed in `<directory-name>/config/`, with the
same layout as `use-frama-c/config/` and `use-creusot/config/`:

```
<directory-name>/
├── config/
│   ├── skills/
│   │   └── <skill-name>/
│   │       ├── SKILL.md
│   │       ├── references/   (optional)
│   │       ├── scripts/      (optional)
│   │       ├── templates/    (optional)
│   │       └── ...           (any other files the skill ships)
│   ├── commands/
│   │   └── <command>.md
│   └── auto-wp.json
└── .agents -> config
```

The directory is named `config/`, not `.agents/`, because the skills refer to
their own files by paths starting with `config/` relative to the project root
(43 occurrences in `use-frama-c/config/`, 17 in `use-creusot`; for example
`config/skills/sl-internal/scripts/no_ceiling_gate.py`, and the
`config/skills/*/references/` directories where the loops record what they
learn). Installing at the same path keeps all of them valid without rewriting
any file. `.agents` is a relative symbolic link to `config`, for harnesses
that look there.

`config/` is built by copying the `skills/` and `commands/` directories of two
template layers, in order:

1. `templates/common/` — skills shared by both languages;
2. `templates/c/` or `templates/rust/` — the language layer selected on the
   command line.

Only `skills/` and `commands/` go into `config/`. A layer's `tools/` goes to
the project root (§4.2.1) and its `workshop/` to `.workshop/` (§3.7); other
files at a layer's root (such as `README.md`, §3.4) are not copied.

Overriding works at skill-directory granularity: if the language layer
contains `skills/<name>/`, the common layer's `skills/<name>/` is not copied at
all, so no stray file from the common version survives next to the language
version. A command file in the language layer overrides the common one with
the same name.

Copying preserves file contents byte for byte and permission bits: a file
executable in the templates is executable in the project, and only those.
Symbolic links in the templates are copied as links.

`config/auto-wp.json` records what was installed:

```json
{
  "language": "c",
  "auto_wp_version": "0.11.0",
  "driver": "fips",
  "fips_level": 3,
  "harness": "claude",
  "created": "2026-10-27T21:30:00Z",
  "skills": ["directory-structure", "ebios-risk-manager", "..."],
  "commands": ["ebios", "fips", "time-loop"],
  "prover_set": "all",
  "provers": "alt-ergo,z3"
}
```

`harness` (0.7.0, §1.1) is `claude`, `opencode`, `copilot`, `agy` or `none`.
`local_inference` (§1.2) is a boolean, present only under
`"harness": "opencode"` — the only harness it means anything for — and
`false` unless `--local-inference` was given or the question was answered
yes. `created` is the UTC time of the run in ISO 8601. `skills` and `commands` are
sorted lists of the names actually installed. `driver` is `rmf` (the
default), `fips` or `cc`; `fips_level` is present only under `fips` and is the
single place the target level is stored — `fips-sl`, `/fips` and
`bin/fips-lint.sh` read it from there. `cc` adds no key. `prover_set` (0.12.0,
§4.2.3) is the value of `--provers`, `all` or `no-alt-ergo`, in both
languages. `provers` is the prover list of a C project, as `-wp-prover`
takes it: `alt-ergo,z3` under `all`, `z3,coq` under `no-alt-ergo`; a Rust
project has no such key. Under `--driver rmf`
the commands list is `ebios, rmf, time-loop` (C), under `--driver fips` it is
`ebios, fips, time-loop`, and under `--driver cc` it is `cc, ebios,
time-loop`; with `--rust` it is `time-loop` under `rmf` and `fips` (the Rust
`time-loop` reads the driver to pick the risk study, §4.3.7 step 5).

### 3.3 Harness wiring

To make the configuration visible to the agent harnesses, as both source
repositories do, create `<directory-name>/.claude/` and
`<directory-name>/.opencode/` if they do not exist, then:

```
<directory-name>/.claude/skills   -> ../config/skills
<directory-name>/.claude/commands -> ../config/commands
<directory-name>/.opencode/skills -> ../config/skills
<directory-name>/.opencode/commands -> ../config/commands
<directory-name>/.agents          -> config
```

`.claude/` is where Claude Code looks; `.opencode/` is where OpenCode looks
(V2 discovers `.opencode/skills/<name>/SKILL.md` and
`.opencode/commands/*.md`, and also reads `.claude/skills` and `.agents/skills`
for compatibility, so the links keep every harness on the same definitions).
All five are relative symbolic links, so the project directory can be moved
or cloned without breaking them.

### 3.4 `README.md` in the generated directory

`auto-wp.py` also writes `<directory-name>/README.md`. Its job is to show that
the generated directory is ready to use: clone a code base into it, start the
agent harness in it, type one command.

**Source.** The README comes from a per-language template,
`templates/c/README.md` or `templates/rust/README.md`. The program replaces
placeholders in it and changes nothing else:

| Placeholder | Replaced by |
|---|---|
| `{{DIR}}` | `Path(<directory-name>).resolve().name`, so `foobar`, `foobar/` and `./foobar` all give `foobar`, and `.` gives the name of the current directory |
| `{{LANGUAGE}}` | `C (Frama-C/WP)` or `Rust (Creusot)` |
| `{{DRIVER}}` | `rmf`, `fips` or `cc` |
| `{{FEEDBACK}}` | `monitor-feedback`, `fips-feedback` or `cc-feedback` |
| `{{DRIVER_LINE}}` | `Risk study: NIST RMF (rmf-sl).`, or `Requirement study: FIPS 140-3, security level N (fips-sl).`, or, under `cc`, the evaluation line of `cc-driver-impl.md` §11.3; under `fips` and `cc` the line ends with the driver's experimental notice, the `note:` of the output (§5) |
| `{{CC_NOTE}}` (C README only) | empty under `rmf` and `fips`; under `cc`, the paragraph of `cc-driver-impl.md` §11.3, which lists the file names of a `cc` campaign |
| `{{HARNESS}}` (0.7.0) | Display name of the selected harness, or `a manually installed harness` |
| `{{HARNESS_INSTALL}}`, `{{HARNESS_START}}` | Selected install fallback and start commands; empty under `none` |
| `{{HARNESS_LOGIN}}`, `{{HARNESS_HOST}}` | Selected authentication/manual-install guidance and host permission warning (§1.1) |
| `{{PROVERS_NOTE}}` (0.12.0) | One paragraph after the Alt-Ergo licence notice: the project's prover list (C) or prover set (Rust), and that it is fixed for the campaign (§4.2.3) |
| `{{HARNESS_CAMPAIGN_NOTE}}` | Warning for harnesses without a completed Level 3 campaign (`copilot`: manual use only; `agy`: Level 3 campaign verification pending, `--driver cc` refused). Empty for `claude`, `opencode` and `none`. |

The five `{{HARNESS…}}` values of the two rows before the last are **not in
the program**: each harness's
prose is a template of its own, `templates/common/harness/<harness>.readme.md`,
beside the install snippet it goes with (§4.1). `write_readme` reads one and,
under `--local-inference`, overlays `opencode-local-inference.readme.md` on top of
it — which is why that option replaces the login paragraph rather than adding
to it (§1.2, item 3).

One sentence is inserted by the program, not substituted for a placeholder,
right after the quick-start command of the C README: under `fips`, the
sentence pointing at `/time-loop grub 72 --dir=grub-core/lib/libgcrypt` (GRUB
as a whole is not a module; its crypto library is; `fips-skill-spec.md`
§7.3); under `cc`, the sentence saying that EAL7 is only tractable for a
small, security-focused code base (`cc-driver-impl.md` §11.3). Under `rmf`
nothing is inserted.

**Content of the C README** (`--c`). In this order:

The examples below show the default Claude form. Since 0.7.0 the harness
paragraphs and commands are rendered for the selected value as §1.1
specifies; `none` leaves installation manual. The five wiring links do
not depend on the selection.

1. A title (`# {{DIR}} — automated verification of {{LANGUAGE}} code`) and one
   sentence saying the directory was generated by `auto-wp.py` and is ready to
   use.
2. **Quick start**, the example that has to work as written once the
   prerequisites of item 4 are met. It runs the agent harness (Claude Code,
   or OpenCode — "The agent harness") in a container,
   because the campaign runs for days without permission prompts:
   the agent can then change only the container and `foobar`, which is
   mounted into it, not the user's other files, SSH keys or harness login.
   The README gives three ways to get that container, in this order, and
   the user follows one of them:

   - **A. Workshop (Linux)**: the container is a workshop built from
     `.workshop/autowp.yaml` (§3.7); the toolchain comes from the SDKs
     (§4.5) and nothing is built in the container.
   - **B. Multipass (macOS)**: Workshop runs only on Linux, so on a Mac the
     README creates an arm64 Ubuntu VM with Multipass and follows A inside
     it, with the arm64 builds of the SDKs.
   - **C. LXD (fallback)**: a plain LXD container, in which the toolchain is
     built, by `frama-c-launch` on its first run (C) or by hand (Rust). It is
     the way for a Linux host without Workshop.

   Each way has a step 1 (*on the host*) and a step 2 (*in the container*)
   that end with `claude --dangerously-skip-permissions`. Step 3 (*in the
   harness*) and the explanations that follow it are written once, after
   the three (item 2D below), with the few lines that differ per way marked
   there: the path of the project in the container, the command to come
   back to the run, the command that removes the container. The README
   does not repeat the `/time-loop grub 72` explanation per way.

   Status: C is the quick start verified on the dates its notes give. A
   was first run on 2026-11-06: generated `--c` and `--rust` projects were
   launched from their `.workshop/autowp.yaml` with every SDK from the
   Store, reached `ready` and ran campaigns (`gzip-test.md` §7.3,
   `sudo-rs-test.md` §7). B is design: the SDKs it relies on are built
   (§4.5), but no generated project has been launched in a Multipass VM,
   and the README must not claim otherwise. The facts of B that were
   observed on a Mac are dated below; the rest is to be verified (§7).

   *Note, 2026-12-29:* B has run since 2026-12-26. `/awp-test` campaigns
   have run for days on an arm64 Mac, in Multipass VMs created by
   `bin/create-multipass-instance.sh` (LXD 6.10.3, Workshop 0.9.11, base
   `ubuntu@26.04`, the arm64 SDKs `frama-c-sdk` rev 27, `rocq` rev 20 and
   `lean` rev 18 from `latest/edge`): the `cc` driver on dqlite (Rocq model)
   and on the OpenSSL ML-DSA code (Lean model), with Claude Code. The arm64
   `creusot` SDK has not run in a workshop, so `--rust` on B is still
   unverified. The statements of B as design below predate this note.

   **2A. Workshop (Linux).**

   1. *On the host*, in `foobar`, the directory of the README:

      ```
      bin/preflight.sh     # optional: checks this host, changes nothing
      workshop launch
      workshop shell
      ```

      A paragraph says what `bin/preflight.sh` checks (§4.1.1) and that,
      without it, a missing SDK revision stops the launch late with
      `"<SDK>" SDK: Revision not found`.
      The README says what `workshop launch` does: it reads
      `.workshop/autowp.yaml`, creates an LXD container named `autowp`,
      installs the SDKs listed there (for C: Frama-C 34.0 with WP, macsl,
      Why3, Coq 8.20.1 for WP, Alt-Ergo and Z3; Rocq 9.2; Lean 4 with elan,
      Lake and lean-lsp-mcp; for Rust: Creusot with its Rust nightly, Why3,
      why3find and the provers, instead of Frama-C) and the project's own
      apt packages (`.workshop/autowp-packages/`, §3.7.2), then mounts
      `foobar` at `/project`. It takes minutes, mostly to download the
      SDKs (packed, amd64, measured 2026-10-31 and 2026-11-01: 929 MB
      Frama-C, 400 MB Rocq, 684 MB Lean, 438 MB Creusot). `workshop shell`
      opens a login shell in `/project` as the user `workshop`, who maps to
      the host user, so the files the agent creates belong to the user on
      the host (Workshop's documented behaviour, the counterpart of
      `shift=true` in C; not yet verified by auto-wp with a campaign). One
      paragraph says that `workshop info` shows the status, which is
      `ready` only when every SDK's health check passed, and that a failed
      launch is read with `workshop changes` and `workshop tasks`, or
      re-run with `workshop launch --verbose --wait-on-error`. One
      sentence says that the SDKs come from the SDK Store, channel
      `latest/edge` (§3.7.3), so that nothing beyond Workshop is needed on
      the host, and that `latest/edge` is where auto-wp's builds appear
      first; the README does not describe the `try-` route, which is for
      testing unpublished SDK changes from the auto-wp repository, not for
      users. The commands name no workshop, which is valid
      while the project has one definition; a checkout with workshops of
      its own needs `workshop launch autowp` and `workshop shell autowp`.
   2. *In the workshop*, where the shell already is in `/project`:

      ```
      git clone https://gitlab.freedesktop.org/gnu-grub/grub.git
      git config user.name "Your Name"
      git config user.email "you@example.com"
      git init --bare ~/foobar.git
      git remote add origin ~/foobar.git
      bin/fetch-sources.sh
      curl -fsSL https://claude.ai/install.sh | bash
      . ~/.profile
      tmux new -s wp
      claude --dangerously-skip-permissions
      ```

      Compared with step 2 of C: no `cd foobar` (the shell starts in
      `/project`); no `opam init`, since nothing is built and the SDK's
      opam switch is read-only; `bin/fetch-sources.sh` stays, and in a
      workshop, where `FRAMA_C_SDK_SRC` is set, it links `framac-src` to the
      SDK's patched Frama-C sources instead of downloading the archive, and
      still clones `macsl/` (§4.5 item 1, checked in a workshop on
      2026-11-05, `gzip-test.md` §7.3). The login paragraph (URL and
      code, never copy `~/.claude/.credentials.json`) is the same as in C.
      One line says that Alt-Ergo, bundled in the Frama-C and Creusot SDKs,
      is under the OCamlPro Non-Commercial Purpose License (research use
      only; the licence files are in the SDK under
      `share/licenses/alt-ergo/`), and that WP and Creusot still have Z3
      (and CVC5) without it. One paragraph says what `workshop refresh` and
      `workshop restore` do during a campaign: they rebuild the container
      outside `/project` and the SDK mounts, so Claude Code, its login and
      `~/foobar.git` are gone afterwards and the last lines of step 2 must
      be run again, while `~/.cargo`, `~/.rustup` and `~/.elan` survive,
      being mount plugs of the SDKs; so no refresh while a run is going.

   *Windows 11.* Way A also runs in an Ubuntu distro of WSL2, so Windows has
   no way of its own: the README adds, before item 1 of 2A, how to install the
   distro (`wsl --install Ubuntu-26.04 --name autowp`) and prepare it with
   `bin/setup-wsl.sh` of the auto-wp repository, then follows 2A in it. The
   script runs in the distro, as the user. It:

   - refuses to run outside WSL, as root, without systemd, or from a clone on
     a Windows drive;
   - runs the package update and the LXD, Workshop and poppler-utils installs
     of 2B item 1, and can be run again;
   - sets `[automount] enabled=false`, `[interop] enabled=false` and
     `appendWindowsPath=false` in `/etc/wsl.conf`, keeping its other lines and
     a copy of the first version (`/etc/wsl.conf.autowp-orig`), unless
     `--keep-windows-access` is given: a distro otherwise reads and writes the
     Windows drives and starts Windows programs, against the purpose of item 2;
   - changes nothing on Windows. A campaign needs the PC not to sleep
     (`powercfg`) and WSL not to stop an idle distro
     (`[general] instanceIdleTimeout=-1` in `.wslconfig`), but these settings
     cover the whole PC or every distro, and the second needs a
     `wsl --shutdown`: `docs/usage.md` gives them and the user applies them.

   Observed on 2026-12-29 (Windows 11 Home, WSL 3.0.5, Ubuntu 26.04.1, LXD
   6.10.3, Workshop 0.9.11, amd64), with the installs typed by hand: a
   generated `--c` project passed `bin/preflight.sh`, reached `ready` with
   every SDK from the Store, and `bin/framac-smoke.sh` gave 17/17 on
   `examples/mini-c/sum.c` and rejected its two mutants. What is left to
   verify is in section 7, item 9.

   **2B. Multipass (macOS).** Workshop runs only on Linux. On a Mac the
   README uses Multipass to create an arm64 Ubuntu VM, installs Workshop in
   it, and follows 2A inside it with the arm64 SDKs. Everything in this
   item is design except the facts dated 2026-11-05, which were observed on
   an Apple Silicon Mac running macOS 15, where a VM was created with the
   values shown; no workshop of a generated project has been launched
   there yet. (*Note, 2026-12-29:* since 2026-12-26 generated `--c`
   projects have been launched there and have run `cc` campaigns, with
   the VM made by `bin/create-multipass-instance.sh`; see the status note
   of item 2.)

   `bin/create-multipass-instance.sh` of the auto-wp repository performs
   item 1 (`multipass launch` with these sizes, then the LXD, Workshop and
   poppler-utils commands below through cloud-init) and copies the repository
   into the VM's `/home/ubuntu`, with a git identity taken from the host
   (item 2's generate-in-the-VM path); it is design too, and the manual
   commands stay documented here. (*Note, 2026-12-29:* it has created the
   VMs of the arm64 campaigns since 2026-12-26.)

   1. *On the Mac*:

      ```
      multipass launch 24.04 --name autowp --cpus 6 --memory 12G --disk 150G
      multipass shell autowp
      ```

      These are the sizes used on 2026-11-05; smaller ones have not been
      tried, and the README says so rather than giving a minimum. The disk
      holds the VM's LXD storage pool for the workshop (the SDKs, the
      Frama-C sources and the project's builds), so it is the value to be
      generous with. *In the VM*, install LXD 6 (Ubuntu 24.04 images ship
      LXD as a snap; Workshop needs 6.8 or later), Workshop and poppler-utils
      (`pdftotext`, which the `cc` driver's `cc-specs/import-cc-specs.py`
      needs):

      ```
      sudo snap refresh lxd --channel=6/stable || sudo snap install lxd --channel=6/stable
      sudo lxd init --auto
      sudo usermod -aG lxd "$USER"
      sudo snap install --classic workshop
      sudo apt-get update && sudo apt-get install -y poppler-utils
      ```

      then leave the VM shell and open it again, so the group change
      applies. One paragraph says where the SDKs come from: the SDK
      Store, as in 2A, which has arm64 revisions on `latest/edge`
      (`sdk info <name> --arch arm64`, seen 2026-12-14), published but not
      tested in a workshop (§3.7.3, §4.5; *note, 2026-12-29:* the C side,
      `frama-c-sdk`, `rocq` and `lean`, has run since 2026-12-26). The same paragraph gives the
      fallback, should a published SDK fail there: install `sdkcraft`,
      `sdkcraft try` in `sdks/<name>/` of a clone of the auto-wp
      repository (hours for Frama-C and Creusot), then `try-<name>` in
      place of that Store entry of `.workshop/autowp.yaml`, by hand, in
      the VM's copy of the project.
   2. *Get the project into the VM.* The project must be in the VM's own
      filesystem. Either generate it there (`auto-wp.py` runs on Linux; the
      auto-wp repository is cloned in the VM for that), or copy a project
      generated on the Mac with `multipass transfer -r foobar autowp:`, or
      push it to a remote and clone it in the VM. The README says not to use
      `multipass mount`: Multipass mounts are SSHFS, and whether LXD can
      mount a directory that is itself an SSHFS mount into the workshop,
      with its id shifting, is unverified and expected to fail (§7). The
      consequence, which the README states: on macOS the project and its
      results live in the VM.
   3. *In the VM*, from the project directory: steps 1 and 2 of 2A. On arm64
      the Creusot SDK has no CVC4 (no arm64 build exists) and its Alt-Ergo
      is built from opam, so Creusot projects there prove with Alt-Ergo, Z3
      and CVC5; the C side is the same as on amd64 (§4.5 for the test
      status of the arm64 SDKs).
   4. *Getting results out*: `multipass transfer -r autowp:foobar/grub.md .`
      for a file or a directory, or, from a VM shell, `git push` of `foobar`
      to a remote the user controls; the agent's own remote stays the bare
      repository inside the workshop.
   5. *Keeping the run going*: the VM does not run while the Mac sleeps, so
      a campaign needs the Mac kept awake for its whole budget, for example
      with `caffeinate -s` in a terminal on the Mac (observed 2026-11-05).
   6. *One troubleshooting line*: `multipass shell` fails with
      `ssh connection failed: 'Failed to connect: No route to host'` when it
      is run from an SSH session into the Mac, and works from the Mac's own
      console (seen 2026-11-05 on macOS 15; the likely cause is macOS's
      Local Network privacy setting). Workarounds: start `tmux` at the Mac's
      console and attach to it from the SSH session, or reach the VM
      directly with `ssh -J <mac> ubuntu@<vm-ip>` (the IP from
      `multipass info autowp`, after adding a public key to the VM's
      `~/.ssh/authorized_keys`).

   **2C. LXD (fallback).** The quick start of version 0.1.0, unchanged in
   substance. The README introduces it as the way for a host without
   Workshop. Three steps:

   1. *On the host*. In the C README this step is one command,
      `bin/launch_lxc.sh` (§4.2.1), run from `foobar`; the script finds the
      project from its own path, takes `CT` and `NET` from the environment,
      stops if the container already exists, and the README lists what it
      does in five bullets (network, container, mount, packages, AppArmor).
      The Rust README, whose project has no `bin/launch_lxc.sh`, gives the
      same commands inline. The commands: starting in `foobar`, the directory of the
      README, `cd ..` (the mount line uses `$PWD/foobar`, and running it from
      inside `foobar` fails with "Missing source path", seen
      2026-10-30); set
      `CT=wp-foobar` and `NET=lxdbr0`; create the bridge when `lxc network show "$NET"` fails (`lxc network create "$NET"`); `lxc launch ubuntu:24.04 "$CT" --network "$NET"`; wait with
      `lxc exec "$CT" -- cloud-init status --wait`, so that cloud-init
      creates `/home/ubuntu` before the mount does; mount `foobar` with
      `lxc config device add "$CT" foobar disk source="$PWD/foobar"
      path=/home/ubuntu/foobar shift=true` (the user asked for a mount
      instead of a copy, 2026-10-30; `shift=true` maps the host owner to
      `ubuntu`, verified 2026-10-30: files the agent creates are owned by the
      host user, and commit, push and a container restart work); install the packages
      (git, python3, tmux, curl, opam, the Frama-C build dependencies and the
      GRUB build dependencies, the same list as `tests/c/provision.sh`);
      unload the AppArmor profile Ubuntu 24.04 ships for opam
      (`apparmor_parser -R /etc/apparmor.d/opam`, plus a link in
      `/etc/apparmor.d/disable/`), which inside an LXD container denies
      opam's downloads their network sockets (verified 2026-10-28: `opam
      init` fails with "Could not resolve host"); open a shell as `ubuntu` with `lxc exec "$CT" -- sudo -iu ubuntu`. One
      paragraph says that this line creates `lxdbr0` when missing (verified
      2026-10-28: without it, `lxc launch --network lxdbr0` fails with
      "Network not found" on this host), that `NET` can name an existing
      bridge with `MANAGED` `YES` in `lxc network list`, and why
      `--network` is given: the `default` profile of some LXD installs, this
      host's among them, has no NIC, and `apt-get update` then fails.
   2. *In the container*:

      ```
      cd foobar
      git clone https://gitlab.freedesktop.org/gnu-grub/grub.git
      git config user.name "Your Name"
      git config user.email "you@example.com"
      git init --bare ~/foobar.git
      git remote add origin ~/foobar.git
      opam init --disable-sandboxing -y --bare
      bin/fetch-sources.sh
      curl -fsSL https://claude.ai/install.sh | bash
      . ~/.profile
      tmux new -s wp
      claude --dangerously-skip-permissions
      ```

      The user logs in to Claude Code inside the container (URL and code).
      The README says never to copy `~/.claude/.credentials.json` from the
      host. A section **"The agent harness: Claude Code or OpenCode"**
      follows the three ways and gives the OpenCode variant of the two
      harness lines of every step 2: install
      `curl -fsSL https://opencode.ai/v2/install | bash` and start `opencode`
      instead of the `claude` lines (OpenCode needs no permission flag; its
      default policy allows every action), log in with `/connect` and
      `/models`, and never copy the host's
      `~/.local/share/opencode/auth.json` into the container. The skills and
      commands are wired for both (§3.3).

   **2D. In the harness** (shared by A, B and C):

   ```
   /time-loop grub 72
   ```

   with how to detach from `tmux` and re-attach: `workshop shell`, then
   `tmux attach -t wp` (A; in B after `multipass shell autowp`), or
   `lxc exec wp-foobar -- sudo -iu ubuntu tmux attach -t wp` (C).

   This runs the time-loop campaign on the directory `grub` for 72 hours. The
   README says that:
   - the source directory (`grub/`) is kept untouched, and every result is
     written next to it, in `foobar`, under the prefix `grub-analysis`
     (`grub-analysis-rmf-report.md`, `grub-analysis-found-issues.md`,
     `grub-analysis-acsl/`, the numbered
     `grub-analysis-monitor-feedback-NN.md`);
   - the report of the run (the final report, or an interim report when the
     deadline is reached first) is written to `grub.md`, next to `grub/`
     (§4.2.2);
   - the run can be stopped and started again with the same command. The
     loop picks up from its saved state and **keeps the original deadline**:
     `/time-loop grub 72` restarted after 10 hours has 62 hours left, not 72;
     typed after the deadline, it continues the campaign with a new budget
     (§4.2.2);
   - with C, on the first run `frama-c-launch` builds the toolchain in the
     container, which takes hours of the budget; with A and B the SDK
     provides it and no hour goes to the build;
   - the loop commits a checkpoint after every cycle and pushes it, so
     `foobar` needs a git identity and a remote (`auto-wp.py` has already run
     `git init`, §3.5). The remote is a bare repository in the container, so
     no credential enters it. The files and the commits (`foobar/.git`) are
     on the host through the mount (`/project` with A, the LXD disk device
     with C), so nothing has to be copied out; with B they are in the VM
     (2B, step 4);
   - the agent can write anything in `foobar`, `.git/hooks/`, `bin/` and
     `.workshop/` included, so the README says to check, before running git
     or a script there on the host, that `.git/hooks/` holds only `*.sample`
     files and to read `git diff` of `bin/` and, before the next
     `workshop launch` or `refresh`, of `.workshop/` (its hooks run as root
     in the container);
   - `grub/` is a separate git repository; git does not track it inside
     `foobar` unless it is added as a submodule;
   - `workshop remove` (A, B) or `lxc delete --force wp-foobar` (C) removes
     the container and the login, and leaves `foobar` and its results where
     they are. With A and B, `foobar` must never be deleted before
     `workshop remove`, or the workshop is orphaned, and `.workshop.lock`,
     which `workshop launch` writes in `foobar`, is listed in `.gitignore`
     (§4.2.1) and must not be copied with the project. With C, the
     container name must contain only letters, digits and hyphens.

   One closing paragraph says `claude` (or `opencode`) can also run directly
   in `foobar` on the host, with the agent acting with all the user's rights,
   so the permission prompts stay on (Claude Code: no
   `--dangerously-skip-permissions`; OpenCode: `permissions` rules in
   `opencode.json`, since its default policy allows every action).
3. **Other commands**: one line each for `/rmf <dir> <dir>-analysis` (a single
   campaign without a time budget), `/ebios`, and the `/time-loop` options
   (`--dir=`, `--machdep=`, `--linux`, `--full-tu`, `--fresh`, `--no-coq`),
   pointing to `config/commands/time-loop.md` for details.
4. **Prerequisites**:
   - On the host, one of:
     - *A, Linux:* LXD 6.8 or later and Workshop
       (`sudo snap install --channel=6/stable lxd`, or a `snap refresh` to
       that channel, then `sudo snap install --classic workshop`), and
       nothing else: the SDKs come from the SDK Store (§3.7.3). Only
       Linux: Workshop does not run on macOS, and runs on Windows 11 only
       in a WSL2 distro (2A). amd64 is the
       tested architecture; the arm64 SDKs are on the Store, on
       `latest/edge`, published but not tested in a workshop, and the
       README says "arm64 is untested". (*Note, 2026-12-29:* the arm64
       `frama-c-sdk`, `rocq` and `lean` SDKs have run `cc` campaigns in a
       workshop since 2026-12-26, item 2 status; `creusot` has not.)
     - *B, macOS:* Multipass on an Apple Silicon Mac; the rest is installed
       in the VM (2B). The arm64 SDKs come from the Store, with the same
       qualifier.
     - *C:* LXD usable by the user, and nothing else.

     The project is stand-alone: it never refers to a checkout on the host
     such as `~/git/use-frama-c`. The tools the C skills call from the
     project root are copied into it (§4.2.1), and `bin/fetch-sources.sh`
     (step 2) downloads, or in a workshop links, the two trees too large to
     ship. The one exception, stated as such, is the fallback of 2B: an
     arm64 SDK that fails in the workshop is built in the VM from the
     auto-wp repository (§3.7.3, §7). The generated project itself still
     names no host path.
   - In the container: an agent harness — Claude Code or OpenCode (installed
     in step 2) — and Frama-C 34.0
     with WP and the provers, in the `framac-coq8` opam switch. With A and
     B the switch is the one the `frama-c-sdk` SDK ships, read-only under
     `/opt/frama-c-sdk`, with `frama-c`, `why3`, `alt-ergo` and `z3` on
     `PATH` and the variables `FRAMA_C_SDK_SWITCH`, `FRAMA_C_SDK_MACSL`,
     `FRAMA_C_SDK_SRC` set; `frama-c-launch` accepts it on its first run
     (§4.5 item 2; campaigns have run in a workshop since 2026-11-06,
     `gzip-test.md` §7.3). With C,
     `frama-c-launch` checks the toolchain on the
     first run and builds it from `framac-src/` (fetched with
     `frama-c-patches/` applied) if it is missing.
   - Optional: `~/.local-llm-machine-ip.txt` in the container, one line with
     the IP of a local LLM host (for example an ollama server) that the
     container can reach. It is used by the cross-provider judge in
     `sl-auditor` and `no_ceiling_gate.py`. Without it those steps are
     advisory, and `sl-auditor` asks the user before going on.
5. **What is in this directory**: `config/` (skills and commands, listed in
   `config/auto-wp.json`), `.agents`, `.claude/` and `.opencode/` (links to it), the tools
   of §4.2.1 (the scripts in `bin/`), what `bin/fetch-sources.sh` downloads,
   and `.workshop/` (§3.7): the Workshop definition `autowp.yaml` and the
   project-local SDK `autowp-packages/`, whose `hooks/setup-base` holds the
   apt packages of the code under study, to be edited for another code
   base (then `workshop refresh`). One line saying the
   skills can be edited in place and that the loops add what they learn under
   `config/skills/*/getting-better/` and `config/skills/*/references/learned-*.md`.

**Content of the Rust README** (`--rust`). Same five items, with these
differences:

- *Quick start.* It uses a Rust crate instead of GRUB, with the same three
  ways A, B and C and the same shared item 2D, with `foobar` mounted the
  same way.
  - *A (Workshop)*: step 1 is the same two commands; `workshop launch`
    installs the `creusot` SDK (Creusot at `f15b985`, its Rust nightly,
    Why3, why3find, Alt-Ergo, Z3, CVC4 and CVC5), Rocq, Lean and the
    project's packages. Step 2, in `/project`: `git clone <crate-url>
    mycrate`, the git identity and the bare remote, the harness install
    (`claude`, or `opencode` per "The agent harness"), `tmux` and the harness
    start; no opam, no rustup, no Creusot checkout
    and no `./INSTALL`, and no `bin/fetch-sources.sh` (the Rust project
    has none). The SDK's `setup-project` has already pointed
    `~/.cargo/config.toml` at the SDK's Creusot sources, so the "keep the
    checkout where it was installed from" rule of C does not apply. The
    Alt-Ergo licence line is the same as in the C README.
  - *B (Multipass)*: the same as for C, with the arm64 note of 2B step 3
    (Alt-Ergo, Z3 and CVC5; no CVC4).
  - *C (LXD)*: step 1 installs the Creusot build dependencies instead (the
    list of `tests/rust/provision.sh`). Step 2 runs
    `opam init --disable-sandboxing -y --bare`, installs rustup, clones
    Creusot into `~/git/creusot` and runs its `./INSTALL`, then
    `cd foobar`, `git clone <crate-url> mycrate`, the git identity and the
    bare remote, the harness install, `tmux` and the harness start.

  Step 3 (2D) is `/time-loop mycrate 72`, as in the C README, followed
  by the same bullets adapted to Rust: `mycrate/` untouched and never built
  in place; the overlay `mycrate-creusot/` with `verdicts.tsv` and
  `time-loop.state`; the risk study and the finding ledger; the report
  `mycrate.md`; a re-run keeps the original deadline, and typed after it
  continues the campaign with a new budget (`--fresh` for a new campaign); a crate that needs a system library gets its apt package in
  `.workshop/autowp-packages/hooks/setup-base` (the example is
  `libpam0g-dev`).
- *Other commands.* The `/time-loop` options (`--dir=<subdir>`,
  `--fresh`), then the skills that can be asked for by name:
  `creusot-monitoring`, `creusot-sl`, `creusot`, and `rmf-sl` (the
  code-blind risk study, `mycrate-analysis-rmf-report.md`, checked by
  `bin/rmf-lint.sh`, which `/time-loop` runs first). `creusot-launch` is
  listed once it is written.
- *Prerequisites.* On the host, the same three options as for C. In the
  container, Creusot
  (`cargo creusot`), Why3, why3find, the solvers (Alt-Ergo, Z3, CVC4, CVC5),
  and the nightly toolchain pinned by Creusot: with A and B from the
  `creusot` SDK (`cargo creusot` on `PATH`, `CREUSOT_SDK_SRC` and
  `CREUSOT_SDK_COMMIT` set, `~/.cargo` and `~/.rustup` seeded and kept
  across refreshes), with C installed in step 2. One
  line says `creusot-launch` checks them but does not install them, and that
  with C the Creusot checkout must stay where it was installed from (§4.3.6). No
  `use-frama-c` checkout is needed. The optional
  `~/.local-llm-machine-ip.txt` line is the same as for C.
- *What is in this directory.* `bin/` holds the nine common-layer tools
  (`rmf-lint.sh`, `heavy`, `mem-watchdog`, `time-loop-watchdog.py`, `ledger`,
  `check-delivery`, `cc-lint.sh`, `cc-actor.sh` and `preflight.sh`, §4.1),
  run from the project root, and, under `--driver fips`, the project root
  holds `specs/` (§3.6); `.workshop/` as for C, with
  `autowp-packages/hooks/setup-base` holding only `byobu`, `tmux` and `curl`
  and a comment where to add the crate's own apt packages (§3.7.2).
- One extra line says that the generated directory should not be inside a
  Cargo project, and that the crate is cloned next to its overlay, not under
  it. The reason (`cargo creusot new` writes `why3find.json` next to a parent
  `Cargo.toml`) is in §4.3.5.

**Existing README.** If `<directory-name>/README.md` already exists (for
example when running inside an existing checkout), it is left untouched and the
program prints `kept    foobar/README.md (already exists)` instead of failing.

### 3.5 Git repository

The time-loop commits and pushes a checkpoint every cycle
(`use-frama-c/config/skills/time-loop/SKILL.md`, step 5 of the cycle), so the
project must be a git repository.

- If `git` is on the `PATH` and `<directory-name>/.git` does not exist,
  `auto-wp.py` runs `git init -b main` **in the project itself** and commits
  what it generated as that repository's first commit. It does not add a
  remote; the README explains how to add one (§3.4).
- **A surrounding work tree changes nothing.** `<directory-name>/.git` is
  created even when the project sits inside another repository, so
  `./auto-wp.py foobar` always yields `foobar/.git`. The result is a nested
  repository, which is what the campaign needs: git does not recurse into
  one, so the containing repository sees a single untracked directory, and
  the time-loop's checkpoints land in the project's own history rather than
  in a history that is not the project's. The containing repository is
  therefore left exactly as it was — its commits, its index and its dirty
  files all untouched, and nothing of the project's is tracked in it.
- If `<directory-name>/.git` already exists, it is **not** re-initialised and
  **not** committed to: it is already the thing an init would create, and
  rollback can only remove what this run created (§3.6), so a repository the
  program merely found is left alone down to the mtimes inside `.git`. The
  output says `git     <dir> is already a git repository; nothing staged or
  committed` and the generated files are left for its owner to commit.
- If `git` is not on the `PATH`, the program prints
  `warning: git not found; run 'git init -b main' in foobar before /time-loop`
  on stderr and still succeeds.

**The initial commit.** `git add -A` then one commit, reported as
`git     committed <dir> (<n> files) on main`. The campaign's own history then
starts from a baseline it can diff against; before this, a generated project
sat on `No commits yet on main` and the time-loop's first checkpoint (§3.4)
swept the configuration in with the cycle's work. The commit is reached only
for a repository this run created, so there is no history to disturb and
nothing in the work tree but what was just generated — which is what makes
`add -A` safe, and why the two cases above stop before it.

What is committed is decided entirely by the `.gitignore` files the project
already ships, so `add -A` needs no exclusion list of its own: the project's
own keeps the fetched sources (`framac-src/`, `macsl/`), `_build/` and the
watchdog's runtime files out, and under `--driver fips` the corpus's
`specs/.gitignore` keeps every document out — only `MANIFEST.tsv`,
`README.md`, `import-specs.py` and that `.gitignore` are tracked
(`.kb/fips-corpus.md` §1, a rule a commit step must not be the thing that
breaks). `cc-specs/.gitignore` does the same under `--driver cc`
(`.kb/cc-corpus.md` §1). The seeded `.local-llm-machine-ip.txt` (§3.8) is
committed: `tests.md` §7.4 records that it is not a secret.

A failing commit is a **warning**, not an error: the project is generated and
staged either way, and the usual cause is a machine with no configured
`user.name` and `user.email`, which the user fixes in one command and commits
by hand. The message says so.

Tests: for the five accepted language × driver combinations (`cc` is C
only), exactly one commit, a
clean `git status` afterwards, and a message naming the version, language and
driver (with the level under `fips`); no corpus document and no ignored path
is ever tracked; a project generated inside another work tree has its own
`.git` and its own baseline while that outer repository keeps its commit
count, an empty index, no tracked file of the project's and its dirty files,
and sees only `?? <dir>/`; a target that is already a repository is reported
as such with nothing staged or committed, and an interrupt there rolls back
to a byte- and mtime-identical tree (T6); and with no git identity,
generation still exits 0, warns on stderr, and leaves the tree staged.

### 3.6 Output and exit status

- On success, print one line per action, with paths written as given on the
  command line (here `foobar`), e.g. for `--c`:

  ```
  created foobar/config (language: c)
    driver:   rmf
    harness:  claude
    skills:   28
    commands: 3
  copied  foobar/.gitignore
  copied  foobar/bin
  copied  foobar/frama-c-patches
  copied  foobar/framac-gold
  copied  foobar/no-ceiling.md
  copied  foobar/.workshop (workshop: autowp)
  linked  foobar/.agents            -> config
  linked  foobar/.claude/skills     -> ../config/skills
  linked  foobar/.claude/commands   -> ../config/commands
  linked  foobar/.opencode/skills   -> ../config/skills
  linked  foobar/.opencode/commands -> ../config/commands
  wrote   foobar/README.md
  git     initialized foobar
  git     committed foobar (654 files) on main
  ```

  and exit 0 (the file count of the last line varies with the templates).
  Under `--provers no-alt-ergo` a line `provers:  no-alt-ergo (z3,coq)`
  (C) or `provers:  no-alt-ergo` (Rust) follows `harness:`; the default
  prints none (§4.2.3).
  The `driver:` line reads `driver:   fips (FIPS 140-3 level N)`
  under `--driver fips --level N` and
  `driver:   cc (CC:2022 EAL7-ready, simulated)` under `--driver cc`, right
  after `created config`. Under `fips` and `cc` it is followed by one
  `note:` line saying the driver is experimental (the constant
  `EXPERIMENTAL` of `auto-wp.py`); under
  `--driver fips` a line `copied  foobar/specs (corpus: N of M documents)`
  follows the tool lines and precedes `.workshop` (M the rows of
  `specs/MANIFEST.tsv`, N those whose `specs/pdf/<id>.pdf` exists), and a
  `warning:` on stderr names the missing count when N < M; it reads `kept`
  when `specs` already exists. Under `--driver cc` the line at the same
  place is `copied  foobar/cc-specs (corpus: N of 6 documents)`, N counting
  the texts `cc-specs/text/<id>.txt`, with the same `warning:` and `kept`
  cases (`cc-driver-impl.md` §3). With `--rust` the counts are `skills: 21`
  and `commands: 1` (§4.3.2; 22 skills once `creusot-launch` is written),
  and the `copied` lines are `foobar/.gitignore` (the Rust
  layer's `tools/` holds nothing else, §4.3.2), `foobar/bin` (the common
  layer's tools, §4.1) and `foobar/.workshop`. An entry of
  `tools/` present in both layers is merged when it is a directory (`bin/`:
  the C project's `bin/` holds the common tools and the 26 C scripts; the
  language layer's file wins on a same-named file) and is the language
  layer's when it is a file. An entry of `tools/` that already exists in
  the target is not overwritten: the program prints
  `kept    foobar/<name> (already exists)` instead of its `copied` line. The `.workshop` entries have no `kept` case: they are
  reserved (§3.1 item 3), so an existing one is a run-time error. The `git`
  lines are replaced by `git     foobar is already a git repository; nothing
  staged or committed` when `foobar/.git` already existed (§3.5).
- Usage errors (unknown option, both `--c` and `--rust`, extra positional
  argument, or missing choices when stdin or stderr is not a terminal):
  message on stderr, exit 2 (`argparse` default).
  Nothing is created.
- All prompts and input-error messages go to stderr. EOF at a prompt prints
  `auto-wp: error: input ended before all required choices were provided`
  and exits 1. Ctrl-C anywhere prints `auto-wp: cancelled` and exits 130,
  without a traceback; generation is rolled back first. No artifacts are
  created until all answers are collected and validated. Interactive Copilot
  selection exits 2 with the same gate error as its flag, but without usage
  text (`interactive-mode.md` §2.2).
- Run-time errors (target is a file, one of the paths of §3.1 item 3 already
  present, missing template directory, I/O error, `git init` failing): message
  on stderr prefixed with `auto-wp: error:`, exit 1.
- **Rollback.** On a run-time error or Ctrl-C, at whatever point it happens, remove
  everything this run created, in reverse order: `.git/` (if this run
  initialised it), `README.md`, the five links, `.workshop/autowp.yaml` and
  `.workshop/autowp-packages/` then `.workshop/` itself (only if this run
  created it and it is now empty), the copied tools, `.claude/` and
  `.opencode/` (only if this run
  created them and they are now empty), `config/`, and `<directory-name>` itself
  plus any parents (only those this run created, and only if empty). Never
  remove anything that existed before the run. A re-run then starts from the
  same state as the first one.

### 3.7 `.workshop/` — the Workshop definition

So that the generated project can run in a [Workshop](https://ubuntu.com/workshop/docs/)
workshop (quick start A of §3.4), `auto-wp.py` writes a definition and a
project-local SDK into `<directory-name>/.workshop/`. The design is
`design/workshop-autowp-c-base-spec.md` §3.5 and §6 and
`design/workshop-autowp-rust-base-spec.md` §7; the SDKs themselves are in
`sdks/` (§4.5). Facts about Workshop this section relies on
(`templates/common/skills/workshop/`, read 2026-11-05): a definition is
`.workshop/<name>.yaml` with `name`, `base` and an ordered list of `sdks`;
`workshop launch` builds the container and `workshop shell` opens it, with
the project mounted at `/project` and the user `workshop` mapped to the host
user; an in-project SDK is a directory `.workshop/<name>/` holding an
`sdk.yaml` (only `name` is required) and `hooks/`, and is listed as
`project-<name>`; SDKs are installed in list order, each in its own
snapshot layer, and a change to one reinstalls it and every SDK listed
after it; Workshop runs only on Linux and needs LXD 6.8 or later.

#### 3.7.1 What is written

```
<directory-name>/.workshop/
├── autowp.yaml                 the definition (workshop name: autowp)
└── autowp-packages/            the project-local SDK, listed as project-autowp-packages
    ├── sdk.yaml
    └── hooks/
        ├── setup-base          executable; apt-get install of the project's packages
        └── setup-project       byobu auto-attach; removed by --no-byobu (§3.7.5)
```

The four files come verbatim from `templates/c/workshop/` or
`templates/rust/workshop/` (§4), copied like the tools of §4.2.1 (byte for
byte, permission bits kept, `*~` skipped) to `<directory-name>/.workshop/`,
which is created if missing. There is no common layer for `workshop/`: the
definition differs per language in full. The program replaces no
placeholder in them (the workshop name is the fixed `autowp`, not the
project's name, so that the commands of the README are the same for every
project and no name rule of Workshop's is hit). The files are therefore
template changes only, and what follows fixes their content. The exceptions
are the harness snippet that `--harness` appends to `setup-base` (§1.1,
item 3); `opencode-local-inference.sh`, which under
`--harness opencode --local-inference` is appended to **`setup-project`**
instead, because it needs the project mount and the workshop user's home and
neither exists in `setup-base` (§1.2, item 2); and the `setup-project` hook
that `--no-byobu` removes (§3.7.5) — removed first, so the snippet recreates
it when it has to. Two more snippets are appended: `cc-sandbox.sh` to
`setup-base` under `--driver cc`, before the harness's installer (it
installs the packages of the `cc` driver, bubblewrap for the sandbox of the
code-blind sessions among them); and `mcp-register.sh` to `setup-project`
for `claude`, `opencode` and `copilot`, after the local-inference snippet
(§1.1 item 3). `setup-base` is therefore the template's file plus, under
`cc`, the driver's packages, plus the chosen harness's installer, and
`setup-project` the template's file (or a header replacing it) plus the
local-inference snippet and the MCP registration.

`.workshop/autowp.yaml` for `--c`:

```yaml
# Workshop definition written by auto-wp.py. From this directory:
#   workshop launch      builds the container (SDKs below, this directory at /project)
#   workshop shell       opens a shell in it as the user "workshop"
# Edit .workshop/autowp-packages/hooks/setup-base for the apt packages of
# the code under study, then `workshop refresh`.
name: autowp
base: ubuntu@24.04      # or ubuntu@26.04; the SDKs are built for both
sdks:
  # From the SDK Store. latest/edge is where auto-wp's builds are released
  # first; change the channel to a stable one when it exists, then
  # `workshop refresh`. A project generated before the move to Frama-C 34.0
  # uses 32/stable for frama-c-sdk (the 32.1 SDK), since its patches are 32.1's.
  - name: frama-c-sdk            # Frama-C 34.0 with WP, macsl, Why3, Coq 8.20.1, Alt-Ergo, Z3
    channel: latest/edge
  - name: rocq                   # Rocq 9.2, for the rocq skill
    channel: latest/edge
  - name: lean                   # Lean 4 (elan, Lake, lean-lsp-mcp), for the lean skill
    channel: latest/edge
  - name: project-autowp-packages   # this project's apt packages (.workshop/autowp-packages/)
```

For `--rust`, the same file with `creusot` in place of `frama-c-sdk`
(comment: `Creusot f15b985, its Rust nightly, Why3, why3find, Alt-Ergo, Z3,
CVC4, CVC5`; its future stable channel is `0.15/stable`), the same
`channel: latest/edge`, and the two others unchanged. The names and the
channel are explained in §3.7.3. `rocq` and `lean` are listed by default in
both languages (decided 2026-11-05; this settles open point 8 of the C base
spec): they are common skills, the three SDKs together add about 1.1 GB of
download and were tested together with each language's SDK (§4.5), and a
user who wants neither deletes two lines. The project-local SDK is listed
last, so that editing its package list, the one change a user is expected
to make, reinstalls only that layer on `workshop refresh`.

#### 3.7.2 The project-local SDK

The SDKs of §4.5 carry the toolchains and the packages every campaign runs
(the Frama-C SDK: `build-essential`, `pkg-config`, `bear`, `git`, `ripgrep`,
`python3`; the Creusot SDK: `build-essential`, `pkg-config`, `git`, `curl`,
`ca-certificates`, `ripgrep`, `python3`). What the code under study needs
to configure and build is not theirs: it goes in the project, as the
in-project SDK `autowp-packages`, whose `setup-base` runs as root at launch
and on refresh, as the C base spec §3.5 asks (the spec names it
`autowp-project`; `autowp-packages` says what it holds, and the name is
otherwise free). `sdk.yaml`, the same in both languages but for the
example in the description:

```yaml
name: autowp-packages
version: "0.1"
summary: apt packages of the code under study, next to the auto-wp SDKs
description: |
  Project-local SDK written by auto-wp.py. Its setup-base installs, with
  apt, the build dependencies of the code under study (as generated: GRUB's)
  and the tools the README's quick start uses (tmux, curl). Edit
  hooks/setup-base for another code base, then run `workshop refresh`.
```

`hooks/setup-base` for `--c`, the GRUB build dependencies of
`bin/launch_lxc.sh` without the Frama-C ones, which the SDK makes
unnecessary (opam, the graphviz development packages, `rsync`,
`m4`, `unzip`, `libgmp-dev`, `zlib1g-dev`):

```bash
#!/bin/bash
# Runs as root when the workshop is launched or refreshed (apt is preset to
# -y and no recommends). The Frama-C toolchain comes from the frama-c-sdk
# SDK; this installs only what the code under study needs to configure and
# build (as generated: GRUB), plus tmux and curl for the README's quick
# start. Edit the list for another code base, then `workshop refresh`.
#
# THIS IS THE DURABLE PLACE FOR BUILD TOOLS. `sudo apt-get install` inside
# the container works and is the right way to test whether a package unblocks
# the build -- but `workshop refresh` and `workshop restore` rebuild outside
# /project, so anything installed by hand is gone. Once a package turns out
# to be needed, add it to the list below and refresh. Never refresh while a
# campaign is running: it discards the harness login and the in-container git
# remote. A tool you have to compile yourself belongs under the project
# (build_<target>-analysis/tools/bin/), which is a mount and survives.
# See config/skills/frama-c-launch/references/build-context.md section 2.
apt-get update
apt-get install byobu tmux curl \
    autoconf automake autopoint gettext bison flex libtool \
    libdevmapper-dev libfreetype-dev libfuse3-dev liblzma-dev fonts-unifont
```

For `--rust`, the same header (with "the creusot SDK") and only
`apt-get install byobu tmux curl`, with a comment saying where to add the
crate's own packages (for example a crate with OpenSSL bindings). `byobu` is
there for §3.7.5. Both `setup-base` hooks must be
`bash`, executable, idempotent and ShellCheck-clean, as Workshop's hook
contract asks, even though in-project SDKs are not packed and so not
linted. `setup-project` holds only the byobu configuration of §3.7.5 (and
the snippets of §3.7.1). There is no `check-health`: Workshop's own
in-project examples ship without a health
hook (`templates/common/skills/workshop/references/sdk-authoring.md`); that
such an SDK does not keep the workshop from `ready` was confirmed by the
first launches of generated projects (2026-11-06, §7 item 1).

#### 3.7.3 Store names and the `latest/edge` channel

**Status.** On 2026-11-05 the four amd64 SDKs, for `ubuntu@24.04` and
`ubuntu@26.04`, were being uploaded to the SDK Store and released to
`latest/edge`. `creusot` 0.15.0-f15b985 was confirmed on the Store that day
(publisher Fabrice Derepas, licence field
`LGPL-2.1-or-later AND LicenseRef-OCamlPro-Non-Commercial-1.0`), which
also settles that the Store accepts an SDK bundling Alt-Ergo under its
non-commercial licence (C base spec §8, Rust base spec open point 5). On
2026-11-06 `sdk info` showed all four SDKs on both bases, and the generated
`--c` and `--rust` definitions reached `ready` with every SDK from the
Store (`gzip-test.md` §7.3, `sudo-rs-test.md` §7). The arm64 builds were
not uploaded then; on 2026-12-14 `sdk info <name> --arch arm64` lists a
`latest/edge` revision of each of the four SDKs for both bases, built
2026-12-12. None has been tested in a workshop. Left to check: a host without `sdkcraft` and without a try area
(§7 item 1).

**Decision (2026-11-05): Store names with `channel: latest/edge`.** The
definition is written for the published state: each SDK by its Store name,
on the channel where auto-wp's builds are released first. Once the upload
has succeeded, the quick start works as written with nothing on the host
but LXD and Workshop, and the generated project depends on no checkout, so
the stand-alone rule holds for amd64. An earlier draft of this section,
written the same day before the upload started, chose `try-` names so that
the quick start would work before publication; that would have tied every
generated project to this repository, and is superseded. The risk of the
chosen form is that `workshop launch` fails on the first entry if the
upload fails or is rejected; the fallbacks are the `try-` route below for
a developer, and quick start C for a user.

**Channels.** `latest/edge` receives every build. A stable channel per
track (`32/stable` for `frama-c-sdk`, `0.15/stable` for `creusot`,
`latest/stable` for `rocq` and `lean`) is promoted by hand after the
auto-wp level 3 test passes on an edge revision (C base spec §8). When a
stable channel exists, the template changes one `channel` line per entry
and test 20's expected channel; projects generated before that edit their
own file and `workshop refresh` (§6). Until then, `workshop refresh` on a
project pulls whatever is newest on edge, which the README's "no refresh
during a run" paragraph (§3.4 item 2A) already covers.

**`sdkcraft try` is for testing unpublished changes only.** A change to an
SDK's sources in `sdks/<name>/` is tested before upload with `sdkcraft try`
there (for `frama-c-sdk`, `prepare.sh` first), which puts the packed SDK in
the host's try area, and a test project whose definition names
`try-<name>` (what `sdks/test-sdk.sh` and the `make sdk-*` targets do;
`sdks/README.md`). A generated project can be pointed at a tried SDK the
same way, by editing its `.workshop/autowp.yaml` by hand (the tests do it
with `WORKSHOP_TRY`, `tests/lib/workshop.sh`), which is how the template
changes of §4.5 are tested before an SDK is released. This is a
developer's route: the README does not describe it for Linux, and a
generated `.workshop/autowp.yaml` never contains a `try-` name (test 20).

**arm64 (quick start B).** The arm64 SDKs are on the Store (above), so a
Mac user's VM uses the definition as written. They are untested (*note,
2026-12-29:* `frama-c-sdk`, `rocq` and `lean` have run `cc` campaigns in
an arm64 workshop since 2026-12-26, §3.4 item 2; `creusot` has not): the
README's 2B says so and gives a fallback in one paragraph, building the
failing SDK with `sdkcraft try` from a clone of the auto-wp repository
(hours for Frama-C and Creusot) and editing its entry to `try-<name>` in
the VM's copy of the project. Whether the arm64 `.sdk` files that
`.github/workflows/sdks.yml` keeps as artifacts can be used without
rebuilding (copied into `~/.local/share/workshop/try/` by hand) is not
verified (§7). The fallback is the one remaining dependency of a generated
project on this repository, and it is arm64-only; the project's files
still name no host path.

#### 3.7.4 Existing files, rollback, git

- `.workshop/autowp.yaml` and `.workshop/autowp-packages` are reserved
  (§3.1 item 3): if either exists, the run fails before writing anything,
  as for `config/`. A `.workshop` that is not a directory fails the same
  way. An existing `.workshop/` directory is reused and its other entries
  are left alone (a checkout may already define workshops of its own; the
  README's `workshop launch` and `workshop shell` then need the name
  `autowp`, §3.4 item 2A). The rule mirrors the ones for `.claude/` and
  `.opencode/`.
- Rollback removes the two entries and then `.workshop/` itself, only if
  this run created it and it is now empty (§3.6).
- `.workshop/` is meant to be committed (Workshop's own guidance), and the
  time-loop's checkpoints commit it with the rest of the project.
  `.workshop.lock`, which `workshop launch` writes at the project root to
  tie the project to its workshops, must not be committed or copied:
  `.gitignore` lists it (§4.2.1, §4.3.2).
- The program does not run `workshop`, and §2 is unchanged: no network,
  `git` the only external program.

#### 3.7.5 Byobu auto-attach, and `--no-byobu`

By default the workshop is set up so that `workshop shell` auto-attaches to a
persistent [byobu](https://www.byobu.org/) session (name `main`, tmux
backend, with tmux-resurrect and tmux-continuum so the session survives a
container restart). This is what lets a campaign be left running: detach with
F6, come back with `workshop shell`, and the run is still there. Two template
files carry it, in both language layers — the `setup-project` hook, which
runs as the workshop user and configures byobu, the backend and the two tmux
plugins, and appends a guarded `#byobu-autoattach#` block to `~/.bashrc`
(`workshop shell` runs a non-interactive login shell, so `byobu-launch` in
`~/.profile` never fires); and the `byobu` package in `setup-base`'s apt
line.

`--no-byobu` opts out, and does so by subtraction rather than by a second
template: the program deletes `hooks/setup-project` and rewrites
`hooks/setup-base`'s apt line without `byobu`, keeping `tmux`. `workshop
shell` then opens a plain shell and `tmux` is the user's to start and attach.
Nothing else differs: the SDK list, the harness snippets and every other
generated file are the same.

Tests: for both languages, the default generates `setup-project` and leaves
`byobu tmux` in `setup-base`, and `--no-byobu` leaves no `setup-project`, no
occurrence of `byobu` in `setup-base`, and `tmux` still installed.

### 3.8 `.local-llm-machine-ip.txt` — seeding the inference host

Under `--local-inference` only (§1.2), after `.workshop/` is written and
before the links: if the machine running `auto-wp.py` has
`~/.local-llm-machine-ip.txt`, its first line, stripped, is written to
`<directory-name>/.local-llm-machine-ip.txt`, and the run reports
`copied  <dir>/.local-llm-machine-ip.txt (<address>, from <source>)`.

This exists so the **first** `workshop launch` finds an address. The hook
that writes `opencode.json` runs at launch and refresh only, and reads the
container's home before the project directory; the home does not exist until
the first launch has finished, so without a project copy the first launch
always skips (§1.2). The project directory is mounted into the workshop, so a
file here is readable by the hook on that first run.

Rules: an existing file in the project is kept and reported as `kept`, like
every other pre-existing file (§3.6). A missing or empty source is a
**warning**, not an error — generation succeeds, and the warning names the
file to create and says to create it before `workshop launch`. Nothing is
written under `--no-local-inference` or for any other harness. The file is
not a secret (`tests.md` §7.4 says so of the same file) and is rolled back
with the rest of the run on failure.

Tests: with a `HOME` that has the file, `--local-inference` produces a
project file containing exactly the stripped first line; with a `HOME` that
does not, generation still succeeds and warns, naming the file and
`workshop launch`; `--no-local-inference` and the flagless default write
nothing even when the source exists.

## 4. Templates

The templates ship in this repository, next to `auto-wp.py`, and are located
relative to the script (`Path(__file__).resolve().parent / "templates"`), not
relative to the current directory:

```
auto-wp/
├── auto-wp.py
├── design/                 this file, tests.md, the Workshop SDK specs
├── tests/
├── sdks/                 the Workshop SDKs (§4.5); not read by auto-wp.py
├── specs/                the FIPS 140-3 corpus (MANIFEST.tsv; PDFs and text local),
│                         copied under --driver fips (fips-corpus-spec.md)
├── cc-specs/             the CC:2022 corpus (MANIFEST.tsv; text local, no PDF),
│                         copied under --driver cc (cc-driver-impl.md §4)
└── templates/
    ├── common/{skills,commands,tools,harness}/
    ├── c/{skills,commands,tools,workshop}/ + README.md
    └── rust/{skills,commands,tools,workshop}/ + README.md
```

A layer's `workshop/` holds the four files of §3.7.1 and is copied to
`<directory-name>/.workshop/` (§3.7); only the language layers have one.
`common/harness/` is neither copied nor merged: it holds the
material the program reads and substitutes — `<harness>.sh` and the other
snippets into a workshop
hook (§1.1 item 3, §1.2 item 2, §3.7.1) and `<harness>.readme.md` into the README's
placeholders (§3.4, §4.1).

They are seeded once from `../use-frama-c/config/` (common and C layers) and
`../use-creusot/` (Rust layer), following §4.4, then maintained here, so
`auto-wp.py` works on a machine with neither repository, and the projects it
creates do not need them either (§4.2.1).

### 4.1 `templates/common/` — shared skills

Skills: `cc-eal7`, `cc7-sl`, `cleanroom-sl`, `directory-structure`,
`ebios-risk-manager`, `ebios-sl`, `fips-sl`,
`lean`, `polish-skill`, `rmf-sl`, `rocq`, `sl-auditor`, `sl-builder`,
`sl-internal`, `sl-monitoring-sl`, `stride`, `workshop` (17). The first
three are the common skills of the `cc` driver (`cc-driver-impl.md` §5),
installed whatever the driver.

Commands: none.

Harness material, in `harness/`, read by the program and never copied into a
project: `claude.sh`, `copilot.sh`, `opencode.sh`,
`opencode-local-inference.sh`, `mcp-register.sh` and `cc-sandbox.sh`,
appended to a workshop hook (§1.1 item 3, §1.2 item 2, §3.7.1); and `claude.readme.md`, `copilot.readme.md`, `none.readme.md`,
`opencode.readme.md` and `opencode-local-inference.readme.md`, the README
prose of each harness (§3.4). The `.readme.md` suffix is not decoration: on a
case-insensitive filesystem a file named `claude.md` **is** `CLAUDE.md`, and
one was picked up as this repository's agent instructions, handing the prose
to an agent as its orders. A test refuses any template `.md` whose name
collides with an agent instruction file.

A `.readme.md` is sections, one per placeholder: `<!-- HARNESS_LOGIN -->` on its own
line opens a section that runs to the next marker or to end of file, text
before the first marker is a comment, and an empty section is a placeholder
that expands to nothing (`none` has no install or start line). Trailing blank
lines are not part of a value: a placeholder is substituted mid-sentence, so a
value ending in a newline would break the line it lands in — a test asserts
`start <harness> in \`tmux\`` survives intact in every generated README.
`opencode-local-inference.readme.md` carries only `HARNESS_LOGIN` and is overlaid on
`opencode.readme.md`, which is what makes `--local-inference` replace the login
paragraph rather than add to it. A file with no sections is an error and the
run rolls back.

This is where the prose belongs rather than in `auto-wp.py`: it is
documentation, it is reviewed as documentation, and `write_readme` was two
thirds English before it moved (162 lines, 110 of them quoted prose).

Tools, ten files in `tools/bin/` (recounted on 2026-12-15), installed by both languages as `bin/`
(§3.6: `tools/` directories are merged across layers):

- `rmf-lint.sh`, the structure, coverage and endogeneity linter that is the
  machine gate of `rmf-sl`, moved here from `templates/c/tools/bin/` (§4.2.1);
- `heavy`, the R6 resource guard every heavy verification job runs under: a
  slot pool shared by all agents, `ulimit -v` per process,
  `oom_score_adj=1000`, its own process group killed on exit and a
  nesting-depth guard. The slot default is `nproc / HEAVY_WP_PAR` (3 on a
  6-core box) rather than a flat 4, which allowed 8 provers on 6 cores and
  made `-wp-timeout` depend on machine load; `HEAVY_SLOTS` still overrides it;
- `mem-watchdog`, the last line of defence under the same rule: it kills the
  heaviest `bin/heavy` job group when memory or the task count passes a
  threshold, and only ever targets `bin/heavy` jobs;
- `time-loop-watchdog.py`, the campaign heartbeat `time-loop` arms under
  `--harness opencode`. It **fails loudly** (§4.2.2): a wake that exits under
  `--min-runtime` (60 s), prints a session-fatal `Error:` line, or whose
  `build · <model>` banner is not `--expect-model` stops the re-firing,
  writes `.time-loop-watchdog.alert` and reports it in `status`. A benign
  tool failure is told from a fatal session error by the `✗ <tool> failed`
  marker that precedes it, so a missing file does not halt a campaign;
  `--no-fail-fast` downgrades all three to warnings. 55 hours of one 96-hour
  budget produced nothing because a watchdog re-fired every 8 minutes into a
  provider error and told nobody;
- `ledger` and `check-delivery`, the two read-only campaign query tools
  (§4.2.2). They are in the common layer rather than the C one because
  neither names a campaign directory: both **discover** it
  (`*-analysis-acsl` for C, `*-creusot` for Rust, then `*-analysis-*`, in the
  current directory and then `$AUTOWP_PROJECT_DIR`), and the ledger's
  six-column schema is pinned identically in both layers' `time-loop` skill;
- `cc-lint.sh` and `cc-actor.sh`, the linter of the `cc` driver and its
  launcher of code-blind sessions (`cc-driver-impl.md` §9 and A.3), and
  `cc-model-check.sh`, the gate of a Rocq model (`proove-with-rocq.md`
  §3.5). They are installed in every project and are inert outside a `cc`
  campaign;
- `preflight.sh`, the host check run before `workshop launch` (§4.1.1).

`rmf-lint.sh`'s C8 endogeneity tripwire fails on C source artifacts (`.c`/`.h`, `#include`,
`#define`, `0x` hex, `::`, `->`) and on Rust ones (`.rs`, `fn name(`,
`impl X`, `unsafe {`, `#[attr]`, `&mut`, `Vec<`/`Option<`/`Result<`/`Box<`,
`macro!(`, `.unwrap()`) in R1–R4, whatever the language of the project; the
pinned format (`rmf-sl/references/report-format.md`, Rule 5) says so.
The documents `fips-sl` cites are not in `templates/`: they are the corpus
`specs/` at the repository root (`MANIFEST.tsv` committed, the PDFs and their
text local, [`fips-corpus-spec.md`](fips-corpus-spec.md)), copied to the
project by `install_specs` under `--driver fips`; `test_templates.py` T9
checks the manifest pins FIPS 140-3's sha256.

`workshop` is written for auto-wp, not seeded from a source repository: it
documents Workshop itself (definitions, the `workshop` commands, interfaces,
SDK authoring and publishing), so that the agent can operate the project's
workshop (§3.7) and diagnose it. It is in the common layer because both
languages use the same definition layout.

These cover the Squeeze Loop machinery, risk studies done without reading the
code (RMF, EBIOS, STRIDE) and the proof assistants used to discharge goals the
automatic provers cannot close. **They are not all language-independent
yet**: they were written for the Frama-C flow and still mention it (Frama-C,
ACSL or WP mentions per `SKILL.md`: `rmf-sl` 82, `sl-monitoring-sl` 61,
`ebios-sl` 48, `sl-builder` 47, `rocq` 10, `sl-internal` 10; counted before
0.3.0). `ebios-sl` hands its result to `frama-c-launch` and uses
`ebios-lint.sh` from the C layer as its machine gate. Since 0.3.0 `rmf-sl`
names both consumers — "the launch loop": `frama-c-launch` for C,
`creusot-launch` / `creusot-monitoring` (its Phase 0) for Rust — and its
gate `bin/rmf-lint.sh` ships with both languages (above); its Frama-C
examples and the C crosswalk references are kept. For `sl-builder`,
`sl-internal` and `sl-monitoring-sl` the mentions are examples and the method
applies to any language. For `ebios-sl` they are wiring, which roadmap step 3
(§4.3.7) makes language-independent. The four `sl-*` skills are replaced in
the Rust layer by the `use-creusot` versions (§4.3.3).

#### 4.1.1 `bin/preflight.sh` — the pre-flight check (0.12.0)

A launch fails late, after the container is created, when an SDK has no
revision for the project's base on its channel (`"<SDK>" SDK: Revision not
found`), and earlier but obscurely when LXD is old, not initialised or
closed to the user. `bin/preflight.sh [--offline] [PROJECT_DIR]` checks
these on the **host**, before the launch, and changes nothing. It is in the
generated project, not an option of `auto-wp.py`: it then works without the
clone of this repository, generation keeps working offline and in CI, and
the positional argument of `auto-wp.py` keeps one meaning ("create").
`PROJECT_DIR` defaults to the project the script is in.

Each check prints one line, `ok`, `skip`, `FAIL` or `UNKNOWN`, with its
identifier; a `FAIL` is followed by a `fix:` line giving the command that
repairs it.

| # | Check | Fix printed |
|---|---|---|
| P1 | `uname -m` is amd64 or arm64, the architectures the SDKs are built for | use such a host, or way C |
| P2 | `lxc` is on `PATH` | `sudo snap install --channel=6/stable lxd && sudo lxd init --auto` |
| P3 | LXD is 6.8 or later: the server's version of `lxc version`, the client's when the server is `unreachable` | `sudo snap refresh lxd --channel=6/stable` |
| P4 | the user is in the `lxd` group, or is root | `sudo usermod -aG lxd <user>`, then log in again |
| P5 | `lxc storage list` answers and lists a pool (LXD is initialised) | `sudo lxd init --auto` |
| P6 | `workshop` and `sdk` are on `PATH` | `sudo snap install --classic workshop` |
| P7 | at least `PREFLIGHT_MIN_FREE_GB` GiB (default 10) are free on the filesystem of `/var/snap/lxd/common/lxd` (else `/var/lib/lxd`, else `/`) | free space, or lower the floor |
| P8 | `.workshop/autowp.yaml` has a `base:` and at least one SDK | restore the file |
| P9 | for each SDK of the definition, `sdk info <name> --base <base> --arch <arch>` lists a revision on the SDK's channel | `sdk info <name> --arch <arch>`, then change the base or the channel |

- **The floor of P7** is a choice, not a measurement: the SDKs are a
  download of about 2 GB and are unpacked next to the container's root.
- **Parsing (P8).** The definition has a fixed shape (§3.7.1), so a line
  parser reads it, without a YAML library: the `base:` line, and under
  `sdks:` each `- name:` with the `channel:` that follows it; comments are
  dropped. `project-autowp-packages` (local to the project) and `try-<name>`
  entries (packed on the host, as `tests/lib/workshop.sh` writes them) are
  not in the Store: P9 skips them, and an entry without a channel.
- **The Store (P9)** needs the network. Three answers are told apart: a
  channel row with a version is `ok`; no row, a row whose version is `-`, or
  no `CHANNELS` table at all (a base no revision exists for) is `FAIL`, as is
  `no matching SDKs` (a wrong name); any other failure of `sdk info` is
  `UNKNOWN: could not ask the SDK Store`, never a missing revision.
  `--offline` skips P9. The Store is asked for the host's architecture, so
  the check holds on arm64 as on amd64.
- **No credential is checked:** users sign in inside the container (§1.1).
- **Exit status:** 0 when no check failed (skips allowed), 1 on a `FAIL`,
  2 on a usage error, 3 when nothing failed but the Store could not be
  asked. The last line is `PREFLIGHT-OK`, `PREFLIGHT-FAIL` or
  `PREFLIGHT-UNKNOWN`.

Tests: `tests/test_preflight.py` (level 1) runs the script of a generated
project with stubs of `lxc`, `workshop`, `sdk`, `id`, `uname` and `df` on a
`PATH` that holds nothing else of the host; the `sdk` stub replays
`tests/fixtures/preflight/`, real output of Workshop 0.9.11 with the
publisher and the project paths of its `INSTALLED` table rewritten. It
covers a ready host for both languages, each failing check with its fix
line, the three Store answers, `--offline`, the skipped entries, and that
nothing in the project changes. No output of an unreachable Store has been
captured: that case is a stub failing with another message.
`tests/c/preflight-test.sh` (level 2, `tests.md` §5.8) runs it against the
host's real LXD, Workshop and Store.

### 4.2 `templates/c/` — C with Frama-C/WP

Skills: `frama-c`, `frama-c-api`, `frama-c-internals`, `frama-c-launch`,
`frama-c-monitoring`, `framac-sl`, `linux-api`, `model-acsl-monitoring`,
`model-acsl-sl`, `ocaml`, `time-loop` (11). `model-acsl-monitoring` and
`model-acsl-sl` are step 3 of the `cc` driver (`cc-driver-impl.md` §5.3).

Commands: `cc`, `ebios`, `fips`, `rmf`, `time-loop` (five files). Of `cc`,
`fips` and `rmf`, only the driver's own is installed (§3.2).

A `--c` project therefore has 28 skills (17 common + 11) and 3 commands.

`meta-penguin` is not included: it is `time-loop` specialised to two Linux
kernel subsystems of one campaign, not reusable for a new project.

#### 4.2.1 Root-level tools: `templates/c/tools/`

The C skills also call files from the project root, outside `config/`. In
`use-frama-c` they live at the root of the repository. The generated project
is stand-alone, so they ship in `templates/c/tools/`, and `auto-wp.py` copies
every entry of a layer's `tools/` to the project root (§3.6), keeping
permission bits. The layer holds:

- `bin/`, with every C script: 19 of the 20 `*.sh` scripts at the root of
  `use-frama-c`, each referenced from `config/` (`ebios-lint.sh`, the
  machine gate of `ebios-sl`; `framac-onboard.sh`, `framac-gen-report.sh`,
  `framac-squeeze-audit.sh`, `framac-monitor-check.sh`, `ledger-ratchet.sh`,
  `crosswalk-gen.sh` and the other `framac-*.sh`), plus `fetch-sources.sh`
  and `launch_lxc.sh` (step 1 of the README quick start), written for
  auto-wp: 21 scripts. The twentieth `use-frama-c` script, `rmf-lint.sh`,
  is in the common layer since 0.3.0 (§4.1) and merged into the same
  `bin/`, so a C project still has 22; `fips-lint.sh`, the machine gate of
  `fips-sl` (the F-C0–F-C9 gates of its pinned format, plus the F-C10 volume
  WARN and the F-C11 `src:UNSOURCED` count), also in this layer, makes 23 —
  it reads the target
  level from `config/auto-wp.json`'s `fips_level` (`FIPS_LEVEL=N` is a test
  hook); the five scripts of the `cc` driver make 28 `*.sh` in a C project:
  `framac-identity.sh`, `cc-baseline-verify.sh` and `cc-pre-push.sh` in
  this layer (25 scripts here), `cc-lint.sh` and `cc-actor.sh` in the
  common one (`cc-driver-impl.md` §10.3, §10.4); `preflight.sh`, in the
  common layer since 0.12.0 (§4.1.1), makes 29, and `framac-provers.sh`
  (§4.2.3), in this layer (26 scripts here), makes 30, and
  `cc-model-check.sh`, in the common layer (`proove-with-rocq.md` §3.5),
  31 (recounted on 2026-12-15: 5 in the common layer, 26 here);
- `frama-c-patches/`, `framac-gold/` and `no-ceiling.md`, the data the
  scripts and skills read, at the project root as in `use-frama-c`;
- a `.gitignore`, written for auto-wp: `/framac-src/`, `/macsl/`, `_build/`,
  since 0.2.0 `/.workshop.lock` (§3.7.4), and since then
  `/build_*-analysis/`, the watchdog's runtime files
  (`/.time-loop-watchdog.{stop,pid,log,alert}`), the two lines of the `cc`
  driver (`/*-cc7/repro/transcripts/`, `/*-formal*/.lake/`) and the working
  copies of `fetch-sources.sh` (`/framac-src.tmp/`, `/macsl.tmp/`).

The scripts are in `bin/`, not at the root as in `use-frama-c`, so the
project root stays readable. Every caller in the skills and commands calls
them as `bin/<name>.sh`, from the project root (§4.4); they still read and
write paths relative to the current directory (`framac-gold/`, the campaign
directories), so they must be run from the project root. The two scripts that
locate files from their own path go one level up: `framac-canary.sh` (to find
`config/`) and `fetch-sources.sh` (to put `framac-src/` and `macsl/` at the
root).

Together about 1.3 MB, seeded with `git archive` from the committed tree of
`use-frama-c` (commit `9b0c95145`). Two trees are too large to ship and are
public, so `bin/fetch-sources.sh` downloads them into the project root instead;
`.gitignore` keeps them, and every `_build/`, out of the project history:

- `framac-src/` (127 MB of source, 1.2 GB once built):
  the release archive `https://www.frama-c.com/download/frama-c-34.0-Selenium.tar.gz`,
  checked against the sha256 `173af10e7f42f3a614b606c8a1c239cc47b769ce15041b25f606a2b8769c0617`
  computed by auto-wp from two independent downloads (decision D1 of
  `design/frama-c-34-plan.md`; opam has no `frama-c.34.0` package
  yet; `opam source` is not used anyway: it needs an opam switch, and a
  fresh `opam init --bare` has none), then the patches: `frama-c-patches/apply.sh`
  (`0001-*`, `0002-*` and, added since, `0008-*` to `0016-*`), `cabs2cil-c23-auto.patch` (with `git apply`, the tree as
  `GIT_CEILING_DIRECTORIES`), the
  `wp-cbits-bound-lemmas` axioms (with `patch -F0`) into
  `plugins/wp/share/why3/frama_c_wp/cbits.mlw`, and its
  `Cbits.v.realization` appended to `plugins/wp/share/coqwp/Cbits.v`
  (Frama-C 34.0 moved WP's sources from `src/plugins/wp/` to `plugins/wp/`).
  Verified 2026-10-28 on 32.1: the result equals `use-frama-c/framac-src` except for
  one axiom, `land_lor_absorb` (AppArmor deny-dominance), that is in
  `use-frama-c/framac-src` but in no file of `frama-c-patches/`. A campaign
  that needs it must add it as a patch first.
- `macsl/` (the macsl plugin): `git clone https://github.com/canonical/macsl.git`
  at commit `b7a472e`, the commit of the `use-frama-c` submodule. Verified
  identical to the submodule, without its `_build*/` directories. Then
  `frama-c-patches/macsl/0001-frama-c-34.0.patch`, its port to Frama-C 34.0.

The script leaves an existing `framac-src/` or `macsl/` as it is, and
assembles each in a temporary directory (`framac-src.tmp/`, `macsl.tmp/`),
moved into place only once every patch is checked to be in it, so a failed
download, patch or check leaves no tree that the next run would keep. It needs curl, sha256sum, tar, git, patch and network
access, but not opam. Verified 2026-10-28 on 32.1: the archive gave the same
tree as `opam source frama-c.32.1`. For 34.0 the archive is the tree of tag
`34.0` without 31 entries of `doc/` (`design/frama-c-34-plan.md` §1.1).

Four skill files that pointed into `~/git/use-frama-c` are rewritten to the
project root (§4.4). `frama-c-launch`'s build recipe uses the vendored
`./framac-src` when it exists. It also calls
`frama-c-patches/cabs2cil-c23-auto/apply.sh`, which does not exist in
`use-frama-c`. That is harmless here, because `bin/fetch-sources.sh` has already
applied that patch.

#### 4.2.2 Changes to the `time-loop` skill and command

`templates/c/skills/time-loop/SKILL.md` and
`templates/c/commands/time-loop.md` are copied from `use-frama-c` with three
behaviour changes, decided on 2026-10-28, and one later addition (item 4).
These are the only content changes in the C layer (§4.4).

1. **A re-run keeps the original deadline.** The deadline is fixed by the
   first invocation (`deadline = start + N hours`, stored in
   `XXX-analysis-acsl/time-loop.state`). A later `/time-loop XXX N` on the
   same campaign, after a stop, a crash or a reboot, reuses the stored start
   and deadline and does not compute new ones; the `N` it is given is
   ignored while that deadline has not passed. The source files leave this
   open: the skill stores the deadline in the state file but also says `N`
   bounds "the budget per invocation". The template replaces that sentence
   with this rule. *After the deadline* (added later), a `/time-loop XXX N`
   typed by a person continues the same campaign with a new budget of `N`
   hours from then: it runs `bin/time-loop-watchdog.py continue` with the
   token `after-<D>` (`<D>` the passed deadline), which appends
   `continue=<epoch>` and a new `deadline=<epoch>` line (the last one is the
   deadline), and the loop goes on from its last checkpoint, redoing
   nothing; `--continue[=<token>]` does the same at any time. The loop's own
   wake-ups carry `--wake` in their prompt and never give a budget: a wake
   past the deadline does the terminus step (final or interim report) if it
   was not done, removes the heartbeat and stops, and the deadline removes
   every heartbeat the campaign armed. `--fresh` starts a new campaign.
2. **The report goes to `XXX.md`.** `/time-loop toto 72` writes its report to
   `toto.md` in the project root, next to `toto/`. It is the final report at
   the terminus, or the interim report when the run pauses at the deadline;
   each new report replaces the previous one in that file, and git history
   keeps the earlier versions. When `XXX` is a path (`zephyr/kernel`), the
   file name uses the same root-safe slug as the artifact prefix
   (`zephyr-kernel.md`), so the report is never written inside the source
   tree. The source files require the report but never name its file.
3. **No "diminishing returns" stop.** The loop stops only at the true
   terminus or pauses at the deadline:
   - *True terminus:* every in-scope goal is in one of the three end states
     of the skill (proven; a code bug, reported; a Frama-C bug, diagnosed to
     a reproducer and filed), and the Gate-T checklist passes. The final
     report goes to `XXX.md`.
   - *Deadline:* the run pauses, writes the interim report to `XXX.md`, and
     continues from its saved state on the next invocation (change 1).

   Running out of class-C work is therefore not a reason to stop. The
   remaining class-A goals (true, but not provable with today's toolchain)
   are retried with the patched Frama-C and Coq, and each one that stays
   unprovable is turned into a filed Frama-C bug. Class-B matter (crypto,
   entropy, side channels, supply chain) is declared out of scope in the
   scope statement at the start, not left over at the end. This is what the
   body of the skill already requires (§0, §3 Gate S, §6). The template
   removes the two places that contradict it:
   - In `commands/time-loop.md`, the "Stop early" bullet becomes:
     "**Stop** only on: the true terminus (every in-scope goal PROVEN,
     VIOLATION reported, or BUG IN FRAMA-C filed, and Gate T passes) — emit
     the final report to `XXX.md`; or the deadline / budget exhausted — a
     **pause**, not a finish: emit the interim report to `XXX.md` and resume
     from the checkpoint on the next invocation. Running out of class-C work
     is not a stop: drive the remaining class-A goals to PROVEN or to a filed
     Frama-C bug. **Never** burn remaining hours re-grinding the same class
     A/B items without a new lever." The report contents keep their list,
     without the "next-budget target" item.
   - In the skill's `description` (its YAML front matter), the sentence that
     starts "The DIMINISHING-RETURNS stop fires ONLY when…" is replaced by
     "There is no diminishing-returns stop: the loop ends only at the true
     terminus (every goal PROVEN, VIOLATION reported, or BUG IN FRAMA-C
     filed, and Gate T passes) and pauses at the deadline." The rest of the
     sentence, which forbids terminating early on plane exhaustion or
     stopping to ask, is kept.

   The other mentions of diminishing returns in the skill's body already
   forbid such a stop, or describe the trap the triage exists to prevent,
   and are kept unchanged.

4. **CONTEXT HYGIENE, and the tools it names.** The parent session's context
   is the campaign's scarcest resource: 85 % of the visible stream is bash
   I/O, and ledger and state queries are its single biggest source (158k
   characters in one session, single `notes` fields of 4 853 characters). The
   `RESOURCE GUARD` block therefore gains a `CONTEXT HYGIENE` block with
   three rules:
   - query the ledger with `bin/ledger`, never with `cat`, `grep -n` or `awk`
     on `verdicts.tsv`. It selects rows by unit, function or status, prints
     only the columns asked for, clips every field (200 characters by
     default), caps the rows (40) and prints a count of what it omitted;
   - tool output is capped at 300 lines / 12 KiB (§1.2), and what is past the
     cap is spilled to a file whose **absolute** path the skill states
     (`/home/workshop/.local/share/opencode/tool-output/tool_<id>`) — three
     reads failed on a guessed relative path. Re-running the command with a
     narrower filter is cheaper than reading the spill file;
   - gate a claimed subagent delivery with `bin/check-delivery <cycle>`
     before reading anything it claims: one line, read-only, checking that
     the report exists and is over 500 bytes, that the unit's logs are
     non-empty, and that a commit names the cycle. One cycle reported
     DELIVERED with none of the three and cost about 540 log lines to
     disprove by hand.

   The same block is in `templates/rust/skills/time-loop/SKILL.md`, with
   `XXX-creusot/verdicts.tsv` for the ledger and the Rust unit layout; both
   layers' watchdog paragraph also documents the fail-loud flags of
   `bin/time-loop-watchdog.py` (§4.1). The watchdog expects the model of
   OpenCode's config, so a campaign passes `--expect-model` only for a model
   the config does not name, and never one read in a banner. `time-loop` is a
   language-layer skill in both layers and is not in `templates/common/`, so
   there is no third copy to keep in step; a test asserts that.

All three behaviour changes are listed in §4.4. `tests.md` checks the first
two with C3.x and C4.x, and the third with C4.2 and template check T6.
`test_auto_wp.py`'s `TestCampaignTools` covers item 4: both layers' skill
carries the block, names both tools and the absolute spill path, and no
longer states the old flat `HEAVY_SLOTS` default.

#### 4.2.3 The project's prover list (0.12.0)

Which provers WP calls was written in many places: `alt-ergo,z3` in
`framac-smoke.sh`, `framac-mutation-probe.sh` and
`framac-consistency-probe.sh`, Alt-Ergo alone in `framac-canary.sh`,
"Alt-Ergo / Z3 / CVC5" in the report line of `framac-gen-verdicts.sh`, and
`alt-ergo,z3` or `alt-ergo,z3,cvc5` in the commands the skills give (the C
SDK ships no CVC5, so the last one stops WP with `Prover 'cvc5' not found`).
The list now has one source.

- **The key.** `auto-wp.py --c` writes `"provers": "alt-ergo,z3"` in
  `config/auto-wp.json` (§3.2). It is fixed when the project is generated.
- **The reader.** `bin/framac-provers.sh` prints the list: the value of the
  key, and `alt-ergo,z3` when the manifest has none, so a project generated
  before 0.12.0 behaves as before. `--first` prints its first prover,
  `--with P` the list with `P` appended unless it is there (`--with coq`,
  for the Coq escalation), `--names` the form of a report (`Alt-Ergo / Z3`).
  `AUTOWP_PROVERS=<list>` overrides the manifest for one call: a test hook,
  and the way to compare two lists; a campaign keeps the project's. A value
  that is not `name[,name...]` is refused with exit 2.
- **The scripts.** The five scripts above call it: the three probes take the
  list, the canary its first prover, the verdict report its names.
  `framac-smoke.sh --prover` still overrides the default. A script copied
  out of a project, with no `framac-provers.sh` beside it, uses
  `alt-ergo,z3`; a list the helper refuses stops the script, which never
  falls back to other provers.
- **The skills** say *the project's prover list* and give
  `-wp-prover "$(bin/framac-provers.sh)"` where they gave a literal list
  (`frama-c`, `framac-sl`, `frama-c-monitoring`, `frama-c-api`,
  `frama-c-internals`, `linux-api`, and `phi-canary.py` of
  `model-acsl-monitoring`). The dated notes under `getting-better/` and
  `frama-c-patches/` record what was run then and keep their literal lists.
  A fenced `frama-c -wp` command of a skill always carries `-wp-prover`:
  without it WP runs its default prover, Alt-Ergo, whatever the list says
  (one such command, in `linux-api/SKILL.md`, was found by a check of the
  implementation and fixed).
- **No change in behaviour** for the list `alt-ergo,z3`, except that the
  skills no longer name `cvc5`.

**The option.** `auto-wp.py --provers all|no-alt-ergo`, default `all`,
chooses the list when the project is generated. An unknown value is a usage
error (exit 2). Alt-Ergo 2.6.4 is under the OCamlPro Non-Commercial Purpose
Licence (`non-commercial-licence-alt-ergo.md`); `no-alt-ergo` is a
configuration choice with a descriptive name. It makes no legal claim and
does not police use: a program cannot tell under which licence a binary is
used.

| | `all` (default) | `no-alt-ergo` |
|---|---|---|
| manifest, both languages | `"prover_set": "all"` | `"prover_set": "no-alt-ergo"` |
| manifest, C | `"provers": "alt-ergo,z3"` | `"provers": "z3,coq"` |
| C scripts and skills | the list, through `bin/framac-provers.sh` | the same, so `z3,coq` |
| Rust | every prover of the `why3find.json` that `cargo creusot new` writes | the `creusot` skill removes `alt-ergo` from `provers` and `profile` of each such file before the first proof; `time-loop` says so at the overlay step |
| output (§3.6) | unchanged | one more line after `harness:`: `  provers:  no-alt-ergo (z3,coq)` for C, `  provers:  no-alt-ergo` for Rust |
| README, `{{PROVERS_NOTE}}` | the list (C) or "keeps them all" (Rust) | the list or the removal, and that Alt-Ergo is still installed in the SDK: the option sets what the tools and skills use, not what an agent can call |

- **Coq** is in `frama-c-sdk` and is a WP prover; in the list it runs on the
  goals Z3 leaves, and proves one only where a proof script exists.
- **Not changed:** the SDKs, `.workshop/autowp.yaml`, and the `check-health`
  hook of `frama-c-sdk`, which requires Alt-Ergo, Z3 and Coq in
  `frama-c -wp-list-provers`. Alt-Ergo stays installed.
- **Fixed for the campaign.** Both READMEs say not to change the choice
  during a campaign and to generate a new project instead: verdicts recorded
  before and after would come from different provers, and WP caches and
  sessions (Creusot: `proof.json` files) recorded under the old list would
  be replayed under the new one.
- **What it costs** is measured, in [`docs/provers.md`](../docs/provers.md).
- **CVC5 in `frama-c-sdk`** is not added; it is decided after that
  measurement.

> Update (2026-12-18): CVC5 1.2.0 is now in `frama-c-sdk` (the upstream
> `static-gpl` binary, GPL-3.0) and the C `no-alt-ergo` list is
> `z3,cvc5,coq`. The table and measurements above record the earlier state;
> the SDK still awaits a rebuild on its four platforms.

Tests (`TestProversOption` in `tests/test_auto_wp.py`): the default equals
`--provers all` (manifest, README, output); `no-alt-ergo` in C (manifest,
output line, the helper prints `z3,coq`, the README paragraph, the Workshop
definition unchanged) and in Rust (manifest, README, the skill section);
the skill's `why3find.json` edit run on the file Creusot 0.15.0 writes; the
refusal of an unknown value; a project without the keys falls back to
`alt-ergo,z3`. `tests/c/provers-test.sh` (level 2) re-runs the `sum.c` rows
of the measurement; `tests/c/provers-measure.sh` is the script that
produced every row, the gzip ones on units that are not in the repository
(`tests.md` §5.9).

Tests (`tests/test_templates.py`, `TestProverList`): the helper's four
outputs, the fallback without the key, the override, the refusal of a
malformed list; each of the five scripts, run with a stub `frama-c` that
records its arguments, passes the list of the manifest and the fallback
without the key; no skill file outside the dated notes gives a literal
`-wp-prover` list, a fenced `frama-c -wp` command without `-wp-prover`
(a command abbreviated with a bare `...` is not counted), or the name
`cvc5`. `tests/test_auto_wp.py`: the key under `--c`, none under
`--rust`.

### 4.3 `templates/rust/` — Rust with Creusot

The Rust layer comes from `../use-creusot/`, which verifies Rust with
[Creusot](https://github.com/creusot-rs/creusot): Rust is annotated with
Pearlite contracts, translated through Coma to Why3, and the proof obligations
are discharged by SMT solvers via `cargo creusot`. It is the counterpart of
WP for Rust.

#### 4.3.1 What `use-creusot` contains

| Path | Content | Used by auto-wp |
|---|---|---|
| `config/skills/creusot/` | `SKILL.md` (376 lines): Pearlite reference, covering `#[requires]`/`#[ensures]`, the `@` model operator, the `*`/`^` prophecy operators on `&mut`, `#[invariant]`, `#[variant]`, `#[logic]`, predicates, `proof_assert!`, `snapshot!`/`ghost!`, type invariants, `View`/`DeepModel`, `Int`/`Seq`/`Mapping`/`FSet`, and the escape hatches `#[trusted]`/`assume!`/`extern_spec!`. `references/learned-{annotator,coordinator,spec-author,verifier}.md`: per-role heuristics the base loop has learned. | yes |
| `config/skills/creusot-monitoring/` | `SKILL.md` (296 lines): the top-level loop over a whole crate. It schedules files leaf-first, propagates each proven callee `#[ensures]` as the caller's `#[requires]`, runs one `creusot-sl` sub-loop per file and audits the results against the mission guidance (PASS / CARVE-OUT / REJECT). Also contains `creusot-monitoring.sl.json`, `references/learned-{coordinator,monitor,scheduler}.md`, `getting-better/` (14 Creusot tooling gaps, e.g. missing `extern_spec`s in `creusot-std`, Coma reserved identifiers) and `bugs-to-report/` (one Creusot bug, four bugs found in the `lace` crate). | yes |
| `config/skills/sl-auditor`, `sl-builder`, `sl-internal`, `sl-monitoring-sl` | Squeeze Loop methodology. These are **divergent copies** of the `use-frama-c` versions (see §4.3.3). | yes, overriding common |
| `config/skills/directory-structure`, `polish-skill` | Identical to the `use-frama-c` versions (apart from an editor backup `SKILL.md~`). | no, common has them |
| `config/foo/skills/` | An older snapshot of `config/skills/` without the `.sl.json` files or the `sl-internal` scripts. | no, stale |
| `creusot-sl.md`, `creusot-sl.sl.json` (repo root) | Spec of the **base loop**, which verifies one `*.rs` file. Roles: coordinator, spec author (no access to the implementation), annotator, verifier (mutation probes), probe. Gates A (contracts vs requirement), B (all VCs discharged, no `#[trusted]`/`assume!`), C (non-vacuity, mutation), S (audit of learned heuristics). This is not a skill, but the Creusot skills refer to it as "repo-root `creusot-sl.md`". | yes, packaged as a skill (§4.3.2) |
| `docs/` | Docs for the two loops (`creusot-sl.md`, `creusot-monitoring.md`, PNG/SVG diagrams), `u-provenance-ledger.md`, `verification-evidence-conventions.md`, an SL audit from 2026-06-28. | no |
| `training-data/`, `annotate/` | Corpus of 241 Rust files with the Creusot annotations stripped, and the same files re-annotated by a `creusot-monitoring` run, with per-file `.txt` logs, `VERDICTS.md` (118 PROVED, 8 PARTIAL, 6 FAILED, 109 TRIVIAL) and `COMPARISON-SUMMARY.md`. | no |
| `lace-*.md`, `lace-issues/`, `report.md`, `workflow.md`, `lxc-usage.md` | Results and notes from a campaign on the `lace` crate (architecture report, attack surface, claims validation, 4 issues with draft patches). | no |
| `Makefile`, `compile-check.sh`, `gen-verdicts.sh`, `monitor-check.sh` | Corpus tooling, hard-wired to `training-data/` and `annotate/`. The toolchain is `nightly-2026-04-21`. `monitor-check.sh` calls a `strip-creusot` binary at `/tmp/strip-creusot/target/release/strip-creusot`, whose source is not in the repository. | no |
| `.claude/skills`, `.opencode/skills` | Symlinks to `../config/skills`, the same wiring as §3.3. | no, recreated by §3.3 |
| `config/commands/` | Does not exist. `use-creusot` has no slash commands. | — |

#### 4.3.2 Content of `templates/rust/`

```
templates/rust/
├── README.md
├── skills/
│   ├── creusot/               copied from use-creusot/config/skills/creusot/
│   ├── creusot-launch/        new: onboarding loop written for auto-wp (§4.3.5)
│   ├── creusot-monitoring/    copied from use-creusot/config/skills/creusot-monitoring/
│   ├── creusot-sl/            new: SKILL.md = front matter + use-creusot/creusot-sl.md
│   │   └── creusot-sl.sl.json      copied from use-creusot/creusot-sl.sl.json
│   ├── sl-auditor/            copied from use-creusot (overrides common)
│   ├── sl-builder/            copied from use-creusot (overrides common)
│   ├── sl-internal/           copied from use-creusot (overrides common)
│   ├── sl-monitoring-sl/      copied from use-creusot (overrides common)
│   └── time-loop/             new: the Creusot port of the C time-loop (§4.3.7 step 5)
├── commands/
│   └── time-loop.md           new: the Rust /time-loop entry point (§4.3.7 step 5)
├── tools/
│   └── .gitignore             /.workshop.lock (§3.7.4) and the watchdog's
│                              runtime files; bin/ comes from
│                              templates/common/tools/ (§4.1)
└── workshop/                  .workshop/ of a Rust project (§3.7.1)
    ├── autowp.yaml
    └── autowp-packages/{sdk.yaml,hooks/setup-base,hooks/setup-project}
```

`tools/` and `workshop/` are additions of 0.2.0 (written 2026-11-05).

The `creusot-sl` packaging is done **once, when seeding the templates**;
`auto-wp.py` only copies the result:

- `creusot-sl/SKILL.md` is `use-creusot/creusot-sl.md` preceded by a YAML
  front matter in the style of the other skills:

  ```yaml
  ---
  name: creusot-sl
  description: >-
    <the paragraph of creusot-sl.md that starts "A **Squeeze Loop (SL)** that
    annotates **existing** Rust with Pearlite and proves it with Creusot",
    with the Markdown emphasis removed>
  ---
  ```

  The original `**Name:** creusot-sl` line is kept.
- Every mention of "repo-root `creusot-sl.md`" is rewritten to "the
  `creusot-sl` skill (`config/skills/creusot-sl/SKILL.md`)" in all the files
  where it occurs: `creusot/SKILL.md`, `creusot-monitoring/SKILL.md`,
  `creusot/references/learned-{annotator,coordinator,spec-author,verifier}.md`
  and `creusot-monitoring/creusot-monitoring.sl.json`. The seeding step greps
  for `creusot-sl.md` afterwards and must find no remaining reference to the
  repo-root file.
- `creusot-sl.md` §11 ("Knowledge capitalization — `config/skills/creusot/`")
  and its other `config/skills/...` paths stay valid as they are, because the
  project installs into `config/` (§3.2).
- Mentions of `annotate/COMPARISON-SUMMARY.md` in the Creusot skills are kept.
  They cite the evidence behind a lesson, and the file stays available in
  `use-creusot`.
- Apart from these, files are copied unchanged.

A `--rust` project therefore has 22 skills: the 9 skills of the Rust layer
(`creusot`, `creusot-launch`, `creusot-monitoring`, `creusot-sl`, `time-loop`
and the four Creusot-flavoured `sl-*` skills) and the 13 common skills that
are not overridden (`cc-eal7`, `cc7-sl`, `cleanroom-sl`,
`directory-structure`, `ebios-risk-manager`, `ebios-sl`, `fips-sl`,
`lean`, `polish-skill`, `rmf-sl`, `rocq`, `stride`, `workshop`). Until
`creusot-launch` is written (§4.3.7 step 1) it installs 21. Eleven of
those thirteen
are not in `use-creusot`: `cc-eal7`, `cc7-sl`, `cleanroom-sl`,
`ebios-risk-manager`, `ebios-sl`, `fips-sl`, `lean`,
`rmf-sl`, `rocq`, `stride`, `workshop`. `ebios-sl` is still wired to Frama-C; `rmf-sl`
names both consumers and its linter is installed since 0.3.0 (§4.1). The
three `cc` skills are inert in a Rust project: `--driver cc` is refused
with `--rust` (§1).

#### 4.3.3 Divergent SL skills

The four SL skills changed independently in the two repositories, and each
side has content the other lacks:

| Skill | Only in `use-frama-c` | Only in `use-creusot` |
|---|---|---|
| `sl-builder` | the "not addressable by our tool is a category error" corollary; an "Encoding note (SL-1.0)" block | "Phase 0 — architectural audit" (endogenous vs exogenous `U`) |
| `sl-auditor` | about 50 more lines, including the "Reaching the cross-provider judge" paragraph, which appears **twice** (a duplicated paragraph) | references to six check scripts `verify/{perturbation,category_overreach,flag_rate,claim_consistency,editorial_gate,apparatus_described}.py`, which **exist nowhere** |
| `sl-monitoring-sl` | about 45 more lines; bundled copies of `sl-auditor`, `sl-builder`, `sl-internal` | — |
| `sl-internal` | scripts `no_ceiling_gate.py`, `sl2doc.py`; different `refutation_probe.py` and `sl_disjointness_check.py` | — |

Version 0.2.0 does not merge them: each language gets the version from its own
source repository, through the override mechanism of §3.2. The two defects
(the duplicated paragraph and the missing `verify/` scripts) are kept as they
are and fixed when the skills are merged (§6), so that the templates stay
faithful copies until then.

#### 4.3.4 Gaps compared with C

- There is no onboarding loop in `use-creusot`. In the `lace` campaign,
  onboarding was done by hand by every `creusot-sl` sub-agent
  (`use-creusot/lace-workflow.md` §6): Lace targets `x86_64-unknown-uefi` and
  depends on `uefi`, `zerocopy` and `fdt`, so `cargo creusot` cannot build it
  in place, and each agent built its own scratch project. `creusot-launch`
  (§4.3.5) closes this gap.
- There is no `/rmf` command. `/time-loop` exists since 0.6.0 (§4.3.7
  step 5); without it, a Rust campaign is started by
  asking the agent to apply the `creusot-monitoring` skill to a crate.
- The RMF risk study is wired into the Creusot loop since 0.3.0: `rmf-sl`
  names `creusot-monitoring` as its Rust consumer, `creusot-monitoring`'s
  Phase 0 says how a code-blind `<target>-analysis-rmf-report.md` (written
  first, by a fresh sub-agent that never sees the crate, and passing
  `bin/rmf-lint.sh`) refines its value/risk ranking and scope map, and the
  linter is installed. What is still missing: a Rust counterpart of
  `frama-c-launch/templates/rmf-crosswalk.md` and of the Monitor-step
  feedback, and the `/rmf` command (roadmap step 4); outside `/time-loop`,
  which runs the study on its first cycle (§4.3.7 step 5), the mission has
  to ask for the study by name. `ebios-sl` is installed but still hands its result
  to `frama-c-launch` only.
- There is no runnable faithfulness check: `monitor-check.sh` depends on a
  `strip-creusot` binary whose source is not in `use-creusot`.
- Installing Creusot itself (`cargo creusot`, Why3, solvers, the pinned
  nightly toolchain) is up to the user, as Frama-C is for `--c`, unless the
  project runs in a workshop, where the `creusot` SDK provides it (§4.5).
  `creusot-launch` checks it but does not install it.

#### 4.3.5 `creusot-launch` — onboarding a crate for Creusot

`creusot-launch` is the Rust counterpart of `frama-c-launch`. It does not
exist in either source repository: it is written in this repository, as
`templates/rust/skills/creusot-launch/SKILL.md`, and maintained here.

**Installation.** It lives only in the Rust layer, so `auto-wp.py` installs it
with `--rust` and never with `--c`. This needs no special
case in the program: it follows from the layer rules of §3.2.

**Role.** A Squeeze Loop that onboards a Rust crate and hands a validated
onboarding package to `creusot-monitoring`, which then drives `creusot-sl` per
file. It is written with the `sl-builder` method. Its prep work is checked by
a separate onboarding monitor, following `sl-monitoring-sl`. Mission shape:
"onboard the crate `<xxx>` in directory `<yyy>` for verification". As with
`frama-c-launch`, the skill says when the full loop is worth its cost (many or
heterogeneous crates, non-trivial feature configuration) and when a plain
onboarding script is enough.

**Responsibilities**, mapped from `frama-c-launch`:

| `frama-c-launch` (C) | `creusot-launch` (Rust) |
|---|---|
| Preprocessing context: `compile_commands.json`, `-D` defines, `-machdep` | The build configuration: Cargo features, `--target`, `no_std` vs `std`, `cfg` gates. The monitor checks that the selected features match the shipped build: a configuration that builds but selects a different feature set is the main way onboarding goes wrong. |
| Toolchain check (`frama-c -wp-list-provers`, opam switch) | Check `cargo creusot version`, Why3, why3find, the solvers (Alt-Ergo, Z3, CVC4, CVC5; on arm64 no CVC4, §4.5), the pinned nightly toolchain, and the path of the Creusot checkout that `~/.cargo/config.toml` points to (§4.3.6). In a workshop (`CREUSOT_SDK_SRC` set), accept the `creusot` SDK when `cargo creusot config` prints `No problems found.`, and record `CREUSOT_SDK_COMMIT` with the versions (Rust base spec §7). Report anything missing; do not install. |
| `<target>-acsl/` overlay; the source is not modified | A `<crate>-creusot/` overlay next to the crate, with its own `Cargo.toml` (dependency on `creusot-std`) and `rust-toolchain.toml`. The target's `Cargo.toml` and sources are never edited, so they remain the faithfulness baseline. |
| Faithfulness baseline pinned to the right commit | Record the crate's commit, and provide the faithfulness check: annotated code, with its Pearlite annotations removed, must match the original source. `use-creusot/monitor-check.sh` does this with a `strip-creusot` tool whose source was never committed, so `creusot-launch` ships its own stripping script in `creusot-launch/scripts/` (to be written with the skill, roadmap step 1). Until it exists, the gate is reported as not run, never as passed. |
| Phase-0 scope map and attack-surface ranking | Split the crate into what Creusot can reach (pure safe Rust) and what is out of reach (`unsafe`, FFI, unmodelled dependencies such as `zerocopy`), and rank the code that handles untrusted input. `use-creusot/lace-workflow.md` §3 and `lace-attack-surface.md` are the worked example. |
| Smoke proof on one leaf unit | Run `cargo creusot` end to end on one leaf function in the overlay. |

**Rust-specific checks:**

- *Workspace pitfall.* Reported in
  `creusot-monitoring/bugs-to-report/20260616-1716-creusot-new-silent-skip-in-workspace.md`;
  the cause and the workaround below were checked against Creusot's source
  and confirmed by an end-to-end run with Creusot installed (§4.3.6).
  `cargo creusot new`/`init` does not skip `why3find.json`: it writes it, and
  a `.gitignore` if none exists there, into the directory of the nearest
  `Cargo.toml` found in a **parent** directory. It only prints an
  `Info: It seems that you are in a workspace` line. `cargo creusot` then
  looks for `why3find.json` in Cargo's workspace root, which is usually the
  overlay, so it fails. An empty `[workspace]` table in the overlay's
  `Cargo.toml` fixes only half of this:
  - It makes Cargo treat the overlay as its own workspace root in every case.
    Without it, Cargo refuses to build the overlay when a parent `Cargo.toml`
    is a real workspace or is not a valid manifest.
  - It does not change where `new`/`init` puts `why3find.json`: that code
    scans parent directories for any `Cargo.toml` and does not read the
    overlay's own manifest.

  `creusot-launch` therefore does all of the following:
  1. It puts the overlay next to the crate (`<dir>/<crate>-creusot/`), never
     inside it. Otherwise the crate's `Cargo.toml` is a parent, and
     `new`/`init` writes `why3find.json` (and possibly `.gitignore`) into the
     crate source, which must stay untouched.
  2. Before scaffolding, it lists every `Cargo.toml` in the parent
     directories of the overlay, and the `why3find.json` and `.gitignore`
     files next to them, and records them in the onboarding package.
  3. It adds an empty `[workspace]` table to the overlay's `Cargo.toml`.
  4. After scaffolding, it makes sure `why3find.json` is at the overlay root.
     If it is not, it copies it from Creusot's data directory
     (`$CREUSOT_DATA_HOME/why3find.json`, by default
     `~/.local/share/creusot/why3find.json` on Linux). It then deletes any
     `why3find.json` or `.gitignore` in a parent directory that was not in
     the list made in step 2.
  5. As the smoke test, it runs `cargo creusot` in the overlay. Gate: no
     `why3find.json not found` error.
- *Trusted assumptions.* The package lists every `extern_spec!` the overlay
  needs for dependencies or `core`, and every `#[trusted]` item. They are
  assumptions, not proofs; an over-strong one can make a false property
  provable. The monitor reviews this list.
- *Isolation.* When a function cannot be separated from an unmodelled
  dependency, it is recorded as BLOCKED with a `getting-better/` note, never
  replaced by a simplified version.

**Onboarding package** (handed to `creusot-monitoring`):
the overlay path, the selected features and target, the toolchain versions and
Creusot checkout path, the baseline commit, the scope map with the
reachable/out-of-reach split, the ranked list of files or functions, the
trusted-assumption list, the faithfulness-check status, and the smoke-proof
result.

#### 4.3.6 Workspace test (2026-10-27, 2026-10-28)

**What was tested.**
- *Creusot's source:* `creusot-rs/creusot` at commit `f15b985` (main,
  2026-10-27). Read `cargo-creusot/src/new.rs`: `create_project` and
  `find_parent_cargo_toml`. Read `cargo-creusot/src/why3find_wrapper.rs`:
  `check_why3find_json_exists` takes Cargo's `workspace_root` as its root.
  Read `cargo-creusot/src/config.rs`: `write` uses `File::create_new`, so it
  never overwrites a file and skips any file that already exists.
- *Cargo's behaviour:* `cargo metadata` with cargo 1.88.0 on an overlay
  package `p/`, under three kinds of parent directory:

| Parent `Cargo.toml` | Overlay without `[workspace]` | Overlay with empty `[workspace]` |
|---|---|---|
| empty file (`touch`, as in the bug report) | error: failed to parse manifest | root = overlay |
| real workspace (`[workspace] members = []`) | error: package believes it's in a workspace when it's not | root = overlay |
| ordinary package crate | root = overlay | root = overlay |

In every case, `cargo creusot new`/`init` writes `why3find.json` next to the
parent `Cargo.toml`, whatever the overlay contains.

**End-to-end run** (2026-10-28). Tools: `cargo-creusot 0.15.0-dev` installed
from that commit with `./INSTALL`, Rust `nightly-2026-08-03`, Why3 1.8.2+git,
why3find v1.3.0+dev, Alt-Ergo 2.6.4, Z3 5.3.2, CVC4 1.8, CVC5 1.4.1, cargo
1.88.0. Each case runs `cargo creusot new p` in a parent directory, applies the
listed fix to `p/`, then runs `cargo creusot` in `p/`. The goal is the
generated `add_one` function.

| Case | Parent `Cargo.toml` | Fix applied to `p/` | `why3find.json` written to | `cargo creusot` in `p/` |
|---|---|---|---|---|
| A | none | none | `p/` | proved |
| B | empty file (the bug report) | none | parent | fails: `cargo metadata` cannot parse the parent manifest |
| C | empty file | `[workspace]` | parent | fails: `p/why3find.json not found` |
| D | empty file | `[workspace]` + copy `why3find.json` | parent | proved |
| E | real workspace | `[workspace]` | parent | fails: `p/why3find.json not found` |
| F | real workspace | `[workspace]` + copy | parent | proved |
| G | package crate (overlay inside the crate) | none | parent (the crate) | fails: `p/why3find.json not found` |
| H | package crate | `[workspace]` + copy | parent (the crate) | proved |

In every case with a parent `Cargo.toml`, `new` also created a `.gitignore`
next to it, because none existed there. A parent that already has a
`.gitignore` keeps it unchanged; a cloned crate usually has one. In G and H
that means `why3find.json` (and, without an existing `.gitignore`, a new one)
were added to the crate's own source directory, which is why step 1 forbids
putting the overlay inside the crate.

**Conclusion.** An empty `[workspace]` table alone does not avoid the problem
(cases C, E). Together with copying `why3find.json` into the overlay, it does
(D, F, H). Steps 3 and 4 of §4.3.5 are both required. Step 4 also has to
remove the files `new` left in the parent directory.

The installer also edits `~/.cargo/config.toml` to point `creusot-std` at the
Creusot checkout (`[patch.crates-io] creusot-std = { path = ... }`), so the
checkout must stay where it was installed from. `creusot-launch` records that
path with the toolchain versions.

#### 4.3.7 Roadmap for the Rust layer

Each step adds or changes template files; `auto-wp.py` itself does not
change, with one exception so far: step 2 made it merge the `tools/`
directories of the two layers (0.3.0, §3.6).

1. **`creusot-launch`** (§4.3.5), in `templates/rust/skills/`, including its
   faithfulness (stripping) script and the toolchain check that accepts
   the `creusot` SDK (§4.5). Installed with `--rust` only.
2. **Make `rmf-sl` language-independent.** *Done in 0.3.0 (2026-11-06),
   minimally:* the description, the opening, the handoff, the topology and
   the reference list of `SKILL.md` name "the launch loop" (`frama-c-launch`
   for C, `creusot-launch` / `creusot-monitoring` for Rust) and the Rust
   consumer; the lint gate `rmf-lint.sh` moved to `templates/common/tools/bin/`
   and is installed with both languages, its C8 tripwire catching Rust code
   artifacts too (§4.1); `report-format.md` Rule 5 lists them;
   `creusot-monitoring` Phase 0 consumes the report (§4.3.4). The remaining
   Frama-C mentions in `rmf-sl` are examples (the STRIDE → property table,
   the `--linux` profile, the C crosswalk and feedback references), kept as
   they are. The skill stays in `templates/common/`.
3. **Make `ebios-sl` language-independent**, in the same way: it hands its
   result to `frama-c-launch` (16 mentions) and uses `ebios-lint.sh` as its
   gate.
4. **Rust `/rmf` and `/ebios` commands**, in `templates/rust/commands/`:
   run `rmf-sl` (or `ebios-sl`) without reading the code, then
   `creusot-launch` and `creusot-monitoring`. Modelled on
   `use-frama-c/config/commands/rmf.md` and `ebios.md`.
5. **Creusot `time-loop`**, in `templates/rust/skills/time-loop/` plus a
   `templates/rust/commands/time-loop.md`: the time-budgeted loop. The C
   version's `SKILL.md` names Frama-C 63 times, and about 200 times counting
   ACSL and WP, so this is a port rather than a copy. *Done in 0.6.0
   (2026-11-08), ahead of steps 1, 3 and 4:* the loop drives
   `creusot-monitoring` directly (there is no Rust `/rmf` yet) and runs the
   code-blind study itself on its first cycle (`rmf-sl`, or `fips-sl` under
   the fips driver). It keeps the C loop's contract — `XXX.md` report,
   pinned `time-loop.state` lines, `verdicts.tsv` header and status words,
   per-cycle commit and push, the heartbeat on each harness, no
   diminishing-returns stop, a re-run keeps the deadline — and adds what
   the sudo-rs campaign (`sudo-rs-test.md`) taught: never build inside
   `XXX/`, a 45-minute box per verifier, at most `nproc / 2` verifiers, an
   ordered list of work for a cycle that would otherwise be a no-op, and
   findings witnessed by a failing model and a run of the unmodified code.
   The overlay is `XXX-creusot/`, set up by `creusot-launch` when it exists
   and otherwise as a Cargo workspace depending on `creusot-std`. Its
   description is under the 1024-character limit of the Agent Skills
   specification. When step 4 lands, the loop drives the Rust `/rmf`
   instead.

Until a step is done, its files are absent and `--rust` installs whatever the
Rust layer contains at that point.

### 4.4 Seeding rules

These rules apply to both source repositories. When copying from
`use-frama-c/config/` or `use-creusot/`:

- Skip editor backups (`*~`) and `use-creusot/config/foo/`.
- Copy skill directories whole, including `references/`, `templates/`,
  `scripts/`, `canaries/`, `getting-better/` and `bugs-to-report/`, keeping
  permission bits (in `use-frama-c`, 4 of the 7 `sl-internal/scripts/*.py`
  are executable; in `use-creusot`, only `sl_disjointness_check.py` is).
- Do not rewrite `config/...` paths: they stay valid because the project
  installs into `config/` (§3.2).
- The only content changes are the `creusot-sl` packaging of §4.3.2, the
  path rewrites below, and the three `time-loop` changes of §4.2.2 (deadline kept on a re-run; report in
  `XXX.md`; no "diminishing returns" stop). Known defects in the sources (§4.3.3) are copied as they are.
- Hard-coded paths into `use-frama-c` are rewritten to the project root,
  where `bin/fetch-sources.sh` puts `macsl/`: in
  `frama-c-monitoring/canaries/macsl-contexts-sync.sh` (default `MACSL_CMXS`
  computed from the script's own location),
  `frama-c-api/references/macsl-contexts.md`,
  `time-loop/getting-better/20260628-1000-macsl-context-vocabulary-under-surfaced.md`
  and `frama-c-monitoring/references/framac-workflow.md` (default `repo` is
  `.`). After seeding, no file under `templates/*/skills/` mentions
  `use-frama-c`.
- Root-level tools of `use-frama-c` are copied into `templates/c/tools/`,
  the scripts into `templates/c/tools/bin/` (§4.2.1). Every mention of one of
  these scripts in the skills, commands and README, bare (`rmf-lint.sh`) or
  with `./`, is rewritten to `bin/<name>.sh` (152 rewrites in 38 files). No
  other file named like them exists in the templates, so the rewrite is
  unambiguous; test T7 of `tests.md` keeps it so. Their historical notes (the `lsl-mul-pow2-regression`
  reproduction recipes, which name the opentitan campaign directories in
  `use-frama-c`) are kept as they are; no skill runs them.

### 4.5 Workshop SDKs: `sdks/`

`sdks/` holds the four Workshop SDKs that package the proof environments
the skills need, so that a workshop installs a prebuilt, versioned
toolchain in minutes instead of building it for hours in the container.
`auto-wp.py` does not read `sdks/`; the generated project refers to the
SDKs by name only (§3.7), never to this directory. `sdks/README.md` is the
reference for building and using them; the designs are
`design/workshop-autowp-c-base-spec.md` and
`design/workshop-autowp-rust-base-spec.md`.

| SDK | Version | Provides | Listed by |
|---|---|---|---|
| `frama-c-sdk` | 34.0 | Frama-C 34.0 built from source with `templates/c/tools/frama-c-patches/` applied, macsl, Why3 1.8, Coq 8.20.1 (pinned, for WP), Alt-Ergo, Z3; `bear` and the C build tools. Wrappers `frama-c`, `why3`, `alt-ergo`, `z3`, `dune`, `ocamlfind` on `PATH`; `frama-c-sdk-exec <cmd>` for any other command of the switch; `FRAMA_C_SDK_SWITCH`, `FRAMA_C_SDK_MACSL` (the `.cmxs`), `FRAMA_C_SDK_SRC` (the patched sources); no `frama-c-gui` (34.0 has no GTK GUI) | `--c` |
| `rocq` | 9.2.0 | Rocq 9.2.0 and its standard library: `rocq`, `coqc`, `coqtop`, `coqdep` | both |
| `lean` | 4.35.0 | elan with `leanprover/lean4:v4.35.0`, Lake, ripgrep, lean-lsp-mcp; `~/.elan` and Mathlib's cache kept across refreshes | both |
| `creusot` | 0.15.0-f15b985 | Creusot at `f15b985` (the commit of §4.3.6), Rust `nightly-2026-08-03`, Creusot's Why3 and why3find, Alt-Ergo, Z3, CVC4, CVC5, the sources `creusot-std` is patched to; `~/.cargo` and `~/.rustup` seeded and kept across refreshes; `CREUSOT_SDK_SRC`, `CREUSOT_SDK_COMMIT` | `--rust` |

Alt-Ergo 2.6.4 is bundled in `frama-c-sdk` and `creusot` under the
OCamlPro Non-Commercial Purpose License (research use only; the licence
files ship in the SDK); the READMEs say so (§3.4).

**Verification status (2026-11-05).**

- *Verified:* amd64, on the bases `ubuntu@24.04` and `ubuntu@26.04`. Each
  SDK passes its checks in `sdks/test-sdk.sh` alone, and the four together
  in one workshop (`make test-sdks`), with `sdkcraft` 0.9.4, `workshop`
  0.9.9 and LXD 6.10.1 (results in the two SDK specs, §11).
- *Declared, not verified:* the arm64 platforms (`ubuntu@24.04:arm64`,
  `ubuntu@26.04:arm64`), built by `.github/workflows/sdks.yml` on
  GitHub's `ubuntu-24.04-arm` runner and kept as workflow artifacts; no
  arm64 workshop has run them (*note, 2026-12-29:* see the next item). Known difference: the Creusot SDK ships no
  CVC4 on arm64 (no arm64 build exists) and builds Alt-Ergo from opam, so
  Creusot projects there prove with Alt-Ergo, Z3 and CVC5.
- *Published (2026-11-06):* the four amd64 SDKs, for both bases, are on
  the SDK Store, on `latest/edge` (C base spec §8; §3.7.3, §7 item 1). The
  arm64 builds were not uploaded then.
- *Published, not tested (seen 2026-12-14):* the four arm64 SDKs, for both
  bases, on `latest/edge` (`sdk info <name> --arch arm64`). No arm64
  workshop has run them (§7 item 3). *Run since 2026-12-26 (note,
  2026-12-29):* `frama-c-sdk` rev 27, `rocq` rev 20 and `lean` rev 18, on
  `ubuntu@26.04`, in the `cc` campaigns of §3.4 item 2 (status); the arm64
  `creusot` SDK has not run in a workshop. The generated definition
  is written for the published state (§3.7.3).
- *Done since 2026-11-06:* launching a generated project's workshop and
  running a campaign in it, for `--c` and for `--rust` (`gzip-test.md`
  §7.3, `sudo-rs-test.md` §7).

**What the templates must gain** for the skills to use the SDKs, from the C
base spec §3.5 and the Rust base spec §7. Each item carries its status:
*written* once its template change exists (and is checked by the level 1
tests where a static check is possible), *pending* otherwise; what has run
in a workshop is said per item. Without the SDK (quick
start C), every behaviour stays as it is.

1. *Written 2026-11-05; checked in a workshop the same day (W.4,
   `gzip-test.md` §7.2, §7.3).* `bin/fetch-sources.sh`: when `FRAMA_C_SDK_SRC` is set and
   `framac-src/` is absent, create `framac-src` as a symbolic link to it
   instead of downloading and patching the archive (the SDK's tree is the
   same release with the same patches applied by the same script). For
   `macsl/`: the skills expect a built source tree
   (`macsl/_build/default/src/macsl.cmxs` in
   `frama-c-monitoring/canaries/macsl-contexts-sync.sh` and
   `frama-c-api/references/macsl-contexts.md`), while the SDK ships only the
   `.cmxs` named by `FRAMA_C_SDK_MACSL`. The script keeps cloning `macsl/`,
   and the two files above take `FRAMA_C_SDK_MACSL` as their default when it
   is set, so nothing is built; the C base spec's "same for `macsl/`" is
   read this way.
2. *Written 2026-11-05. W.4 checks the `bin/framac-onboard.sh` part in a
   workshop; campaigns have run there on the SDK's toolchain since
   2026-11-06 (`gzip-test.md` §7.3), but no check records that
   `frama-c-launch` skipped the build.* `frama-c-launch`'s toolchain confirmation (its §0 item 2 and
   the "toolchain absent" branch): when `FRAMA_C_SDK_SWITCH` is set, the SDK
   is a conformant toolchain if `frama-c -version` is `34.0`,
   `frama-c -wp-list-provers` lists Alt-Ergo, Z3 and Coq, the patch-liveness
   probe passes (`land_le_l` in the installed `cbits.mlw`) and
   `frama-c -load-module "$FRAMA_C_SDK_MACSL" -version` works (the checks
   of the SDK's `check-health`); the skill then skips the build, records
   the `FRAMA_C_SDK_*` values as the toolchain provenance, and never calls
   `opam switch` or `opam env` (the switch is read-only and there is no opam
   root of the user's). The skill mentions opam 21 times and
   `frama-c/references/install.md` 26 times; the latter gains a first
   section "In a workshop: add `frama-c-sdk` to the definition" before the
   build recipe, which stays for quick start C. `bin/framac-onboard.sh`,
   the prober's oracle, reports the switch as present when
   `FRAMA_C_SDK_SWITCH` names it, instead of asking `opam switch list`.
3. *Pending (with roadmap step 1, §4.3.7).* `creusot-launch`'s toolchain
   check accepts the `creusot` SDK (§4.3.5). The first section of
   `creusot/references/install.md` ("In a workshop: add `creusot` to the
   definition") is written (2026-11-05).
4. *Written 2026-11-05.* `templates/c/workshop/` and `templates/rust/workshop/`
   (§3.7.1), `templates/rust/tools/.gitignore`, the `/.workshop.lock` line
   in `templates/c/tools/.gitignore`, and the three quick starts in both
   READMEs (§3.4); checked by tests 13, 13b, 14, 20 and T8.
5. *Partly done.* The campaign tests have a Workshop mode that launches a
   workshop from the generated definition instead of building the
   toolchain: `WORKSHOP=1` with `tests/c/gzip-test.sh`,
   `tests/c/mbed-tls-test.sh` and `tests/rust/sudo-rs-test.sh`, through
   `tests/lib/workshop.sh` (`tests.md` §5.5, §6.5). *Pending:* the same mode
   for `tests/c/provision.sh` and `tests/rust/provision.sh` (`tests.md`
   §5.1, §6.1), and the verification of item 3.

Other skills that name the toolchain (`frama-c/SKILL.md`, `ocaml`,
`frama-c-internals`, `framac-onboard.sh`, `framac-smoke.sh`) refer to the
`framac-coq8` switch or to opam in passing; whether any of them breaks
without an opam root of the user's is found by item 5, not guessed here.

## 5. Tests

`tests/test_auto_wp.py`, runnable with `python3 -m unittest`, working in a
temporary directory. Unless stated otherwise, each test runs the program as a
subprocess.

1. `--c foo` creates `foo/config/skills/frama-c/SKILL.md`,
   `foo/config/commands/rmf.md` and `foo/config/skills/sl-internal/SKILL.md`,
   28 skill directories and 3 commands, and no `creusot*` skill (in particular
   no `creusot-launch`).
2. `--rust foo` creates `foo/config/skills/{creusot,creusot-launch,creusot-monitoring,creusot-sl}/SKILL.md`,
   22 skill directories and the one command `time-loop`, and no `frama-c*`
   skill. While `creusot-launch` is pending (§4.3.7 step 1) the test expects
   the 21 others, and the part that needs it is skipped.
   `foo/config/skills/sl-builder/SKILL.md` is identical to
   `templates/rust/skills/sl-builder/SKILL.md`, and
   `foo/config/skills/sl-internal/scripts/no_ceiling_gate.py` does not exist
   (the override replaces the whole directory).
3. Missing choices with non-terminal input exit 2, listing them in prompt
   order and creating nothing (`interactive-mode.md` T1). With both stdin
   and stderr on a terminal, only missing choices are prompted (T2–T7).
4. `--c --rust foo` exits 2 and creates nothing (`foo` does not exist
   afterwards). The driver options of §1 (fips-skill-spec.md §2), in both
   option orders: `--driver fips foo` exits 2 ("needs --level"), `--level 3
   foo` exits 2 ("only valid with --driver fips"), `--level 5` and
   `--driver ebios` exit 2 (argparse `choices`), and `--driver fips --level 3
   foo` as well as `--level 3 --driver fips foo` succeed. For the `cc`
   driver (`cc-driver-impl.md` §2): `--driver cc --level 3` and `--driver cc
   --eal 7` exit 2, and `--driver cc foo` succeeds.
5. `--help` exits 0.
6. Running twice on the same directory: the second run exits 1 and leaves the
   first run's files unchanged.
7. A pre-existing file in the target directory is preserved.
8. A pre-existing `foo/.claude/settings.json` (or `foo/.opencode/settings.json`)
   is preserved and the run
   succeeds; a pre-existing `foo/.claude/skills`, `foo/.opencode/skills` or
   `foo/config` makes the run
   exit 1 and change nothing.
9. `foo/.claude/skills`, `foo/.claude/commands`, `foo/.opencode/skills`,
   `foo/.opencode/commands` and `foo/.agents` are relative
   symlinks resolving to `foo/config/skills`, `foo/config/commands` and
   `foo/config`.
10. For both `--c` and `--rust`, every file under `foo/config/skills/` has the
    same executable bit as its template (this covers `sl-internal/scripts/*.py`
    and `frama-c-monitoring/canaries/*.sh`).
11. `config/auto-wp.json` is valid JSON; its `skills` and `commands` lists
    match the directories under `config/skills/` and the files under
    `config/commands/`; `driver` is `rmf` by default and `fips_level` is
    absent under it (fips-skill-spec.md §3).
12. Running from another working directory (`cd /somewhere && /path/to/auto-wp.py --c --harness claude foo`)
    still finds the templates.
13. `--c foobar` writes `foobar/README.md`, which contains
    `git clone https://gitlab.freedesktop.org/gnu-grub/grub.git`,
    `/time-loop grub 72` and `bin/fetch-sources.sh`, exactly one
    occurrence of `/time-loop grub 72` in a code block (the explanation is
    shared, §3.4 item 2D), the three quick starts in order (`workshop
    launch` before `multipass launch` before `bin/launch_lxc.sh`), the
    strings `/project`, `workshop shell`, `workshop remove`, `caffeinate`,
    `multipass transfer`, `wsl --install` and `bin/setup-wsl.sh`, and
    contains no `{{`,
    no `~/git/` and no `UFC` (the README does
    name the auto-wp repository's `sdks/` directory, in the arm64
    fallback of 2B, by the repository's URL and relative paths inside a
    clone of it, never by a host path).
13b. `--c foobar` copies the tools of §4.2.1 to `foobar/` as regular files
    (30 `bin/*.sh` and no `*.sh` at the root, `frama-c-patches/apply.sh`,
    `framac-gold/`, `no-ceiling.md`, `.gitignore` listing `/framac-src/`
    and `/.workshop.lock`; no `specs/` and no `*.pdf` under the default driver),
    with the executable bit on every script, `bin/rmf-lint.sh` identical to
    `templates/common/tools/bin/rmf-lint.sh` and `bin/fips-lint.sh` to its
    template (§4.1); `--rust` creates a
    `bin/` holding exactly the nine common-layer tools of §4.1
    (`cc-actor.sh`, `cc-lint.sh`, `check-delivery`, `heavy`, `ledger`,
    `mem-watchdog`, `preflight.sh`, `rmf-lint.sh`, `time-loop-watchdog.py`), as regular, executable
    files, none of the C data (`frama-c-patches/`, `framac-gold/`,
    `no-ceiling.md`) and no `specs/`, and a `.gitignore` listing `/.workshop.lock`; an
    existing `foo/.gitignore` is kept and reported with `kept`.
14. `--rust foobar` writes a README that contains `creusot-launch`,
    `workshop launch`, `multipass launch`, `cargo creusot`,
    `wsl --install` and `bin/setup-wsl.sh`, no
    `bin/fetch-sources.sh`, and
    contains the string `/time-loop mycrate 72` **if and only if**
    `templates/rust/commands/time-loop.md` exists.
15. `--c .` run inside a directory named `bar` writes a README whose title
    starts with `# bar`.
16. A pre-existing `foo/README.md` is unchanged after a successful run, and
    the output contains `kept    foo/README.md (already exists)`.
17. `foo` becomes a git repository on branch `main` after a run, with one
    commit, a clean tree and no remote; if `foo` is created inside an
    existing git work tree, it still gets its own `foo/.git` (§3.5).
18. With `PATH` set so that `git` cannot be found, the run succeeds, prints
    the warning of §3.5, and creates no `.git`.
19. Rollback: with a template file made unreadable (or the copy function
    patched to raise after a few files, when testing in-process), the run
    exits 1 and leaves the target directory exactly as before. When the run
    had created `foo`, `foo` no longer exists.
20. Workshop definition (§3.7): for both `--c` and `--rust`,
    `foo/.workshop/autowp.yaml`, `foo/.workshop/autowp-packages/sdk.yaml`
    and `foo/.workshop/autowp-packages/hooks/setup-base` exist; the first
    two are regular files identical to the language layer's `workshop/`
    files, and the hook, which also carries the harness snippet (§3.7.1),
    is executable. Parsed as YAML (the test may use a minimal line parser,
    the standard library has no YAML module), `autowp.yaml` has
    `name: autowp`, `base: ubuntu@24.04`, and `sdks` whose names are, in
    order, `frama-c-sdk`, `rocq`, `lean`, `project-autowp-packages` for
    `--c`, and `creusot`, `rocq`, `lean`, `project-autowp-packages` for
    `--rust`, the three Store entries each with `channel: latest/edge` and
    the `project-` entry with no channel; no `try-` name. The C hook contains
    `apt-get install` and `libfuse3-dev`; the Rust hook contains
    `apt-get install` and no `libfuse3-dev`. Neither language's
    `.workshop/` files contain `{{`, `~/git/` or `sdks/`. The output
    contains `copied  foo/.workshop (workshop: autowp)`.
21. Reserved `.workshop` paths (§3.1 item 3): a pre-existing
    `foo/.workshop/autowp.yaml`, or `foo/.workshop/autowp-packages/`, or a
    regular file `foo/.workshop`, makes the run exit 1 and change nothing
    (`foo/config` is not created). A pre-existing `foo/.workshop/other.yaml`
    is preserved, the run succeeds, and `foo/.workshop/autowp.yaml` is
    written next to it.
22. Rollback of `.workshop/` (§3.6): with the failure of test 19 injected
    after `.workshop/` was written, `foo/.workshop/` no longer exists when
    this run created it; when `foo/.workshop/other.yaml` existed before,
    `foo/.workshop/` still holds exactly that file afterwards.
23. The fips driver (fips-skill-spec.md §2, §3, §6): `--driver fips --level 3
    foobar` writes the manifest keys, prints `driver:   fips (FIPS 140-3
    level 3)`, installs `config/commands/fips.md` and not `rmf.md`, and
    otherwise the same files as the default (both skills, both linters) plus
    `specs/` (`MANIFEST.tsv` at least); the default run keeps `rmf.md` and has
    no `fips.md` and no `specs/`; the README placeholders of §3.4 for both
    drivers; test 19 re-run with `--driver fips --level 2` rolls back the
    same way; with a program copy whose `specs/` holds the manifest and one
    PDF, the output reads `copied  foobar/specs (corpus: 1 of M documents)`,
    stderr warns about the M-1 others and `*~` files are not copied; without
    `specs/MANIFEST.tsv` the run exits 1 and leaves nothing.
24. The campaign tools of §4.1, in `TestCampaignTools`, run against a fake
    campaign inside a generated project. For both languages, `bin/ledger`
    and `bin/check-delivery` are regular files of mode `0755`, byte-identical
    to their template, and contain no `open()` for writing. `bin/ledger`
    discovers `XXX-analysis-acsl/verdicts.tsv` under `--c` and
    `XXX-creusot/verdicts.tsv` under `--rust`, selects by status, clips a
    500-character `notes` field to `-w`, caps rows to `-n` and reports both
    counts, prints a total under `--count`, leaves a read-only ledger
    unchanged, and exits 2 naming `--file` when there is no ledger anywhere.
    `bin/check-delivery` returns one line and exit 1 while the report, logs
    or commit are missing (a report under 500 bytes is a `STUB`, an empty log
    file is `EMPTY`), exit 0 and `DELIVERED` once all three are in place —
    accepting `194`, `c194` and `cycle194` alike — exit 2 on a cycle id it
    cannot parse, and exit 2 with `UNKNOWN` when no campaign directory
    exists. Both tools byte-compile with the standard library only.
    `bin/time-loop-watchdog.py` byte-compiles, offers `--min-runtime`,
    `--expect-model` and `--no-fail-fast`, rejects a negative
    `--min-runtime`, and reports `ALERT PENDING` from `status` when
    `.time-loop-watchdog.alert` exists. `bin/heavy` passes `bash -n`, takes
    its slot default from `$DEFAULT_SLOTS` rather than a literal 4, computes
    3 from 6 cores at `-wp-par 2` and never 0 on one core, and still honours
    an explicit `HEAVY_SLOTS`.

The tests of the `cc` driver are the class `TestCcDriver` and the `cc` cases
of the tests above; `cc-driver-impl.md` §12 lists them.

The template checks of `tests.md` (§3.2 there) gain: the `workshop/` files
of each language layer are the four of §3.7.1, with the exact `sdks` list
of §3.7.1 and an executable `setup-base` that passes `shellcheck` when it is
installed; no file under `templates/*/workshop/` names `sdks/`; and no file
under `templates/*/workshop/` or either README names a path under `~/git/`.

## 6. Out of scope for version 0.10.0

- Updating an existing project from newer templates (`--update`), including
  moving `.workshop/autowp.yaml` from `latest/edge` to a stable channel in
  projects generated before one exists.
- Merging the divergent SL skills into one common version, and fixing the
  known defects listed in §4.3.3.
- Generating `CLAUDE.md`/`AGENTS.md` or source scaffolding inside the project.
- Adding a git remote.
- Running any analysis, `workshop` or `multipass`: the program writes files
  only.
- Choosing SDKs on the command line (for example `--no-lean`); the user
  edits `.workshop/autowp.yaml`.
- Automated harness authentication remains out of scope. Since 0.7.0 the
  Workshop hook installs the selected binary, but login stays interactive
  and inside the container (§1.1).
- **Packaging (deferred, decided 2026-12-14).** `auto-wp.py` is run from a
  clone, as `python3 auto-wp.py`, and reads `templates/`, `specs/` and
  `cc-specs/` next to it. There is no `pyproject.toml`, no `auto-wp` entry
  point and no `src/autowp/` package, so `pipx install` and `uv tool
  install` do not work; an external review asked for them
  (`design/reviews/gemini-review.md` §1, `design/reviews/gemini-plan.md`
  item 5). It stays so while the tool is a clone-and-run prototype. What a
  packaged tool must settle first:
  - *The corpora.* The `fips` and `cc` drivers read documents that users
    import into `specs/` and `cc-specs/` next to the script. Installed with
    pipx, that directory is inside site-packages, which an upgrade wipes: a
    user data directory or a `--corpus-dir` option is needed.
  - *No corpus text in a distribution.* `.kb/fips-corpus.md` and
    `.kb/cc-corpus.md` forbid shipping the documents. A clean CI clone never
    has them, so the check must plant sentinel files in `specs/text/`,
    `specs/checklist/`, `specs/pdf/` and `cc-specs/text/`, build the sdist
    and the wheel, and fail if one appears; package data is an explicit
    allowlist, never a glob.
  - *Also:* one place for `VERSION`, the executable bits of the template
    scripts through a wheel, the test that copies `auto-wp.py` and
    `templates/` as a private program, and whether to reserve a PyPI name.

  A first step, if this is reopened: the `rmf` driver only, with `fips` and
  `cc` refused from an installed copy until the corpus location is settled.
  The single module is kept for now as well (about 1,000 lines); the split is
  revisited when it passes about 1,500 lines or gains a second entry point.

## 7. Open points (Workshop)

1. **Publication, amd64.** The upload of the four amd64 SDKs to
   `latest/edge` was in progress on 2026-11-05 and its acceptance was then
   unconfirmed (§3.7.3). To check: `workshop launch` of a generated `--c`
   project and of a `--rust` project on a host with LXD and Workshop only
   (no `sdkcraft`, no try area), reaching `ready`. §3.7.3 keeps the
   `try-` route as the developer's fallback. Promotion to stable channels
   follows the level 3 tests (C base spec §8).
   Status 2026-11-06: the generated `--rust` definition (base
   `ubuntu@24.04`) reaches `ready` with `creusot`, `rocq` and `lean` all
   from the Store (`sudo-rs-test.md` §7). `rocq` and `lean` have no
   `ubuntu@26.04` revision released, and `frama-c-sdk` has no
   `ubuntu@24.04` revision released (`gzip-test.md` §7.3). Later the same
   day `sdk info` showed all four SDKs on both bases, and the generated
   `--c` definition reached `ready` from the Store too (`gzip-test.md`
   §7.3). Left to check: a host without `sdkcraft` and without a try area.
2. **Publication, arm64, and prebuilt `.sdk` files.** *Published,
   2026-12-14:* the Store lists arm64 revisions of the four SDKs on
   `latest/edge`, so quick start B no longer depends on building them in
   the VM; that build is kept in the README as the fallback for an SDK
   that fails (§3.7.3), the arm64 SDKs being untested (item 3). Still
   open: whether a packed `.sdk` copied into
   `~/.local/share/workshop/try/` by hand is accepted by `workshop launch`
   as `try-<name>` without `sdkcraft`, which would let the fallback take
   the CI artifacts. To test on amd64 first with one of the built files in
   `sdks/*/`.
3. **arm64.** The arm64 SDKs have never been installed in a workshop. The
   first test is `sdks/test-sdk.sh` in an arm64 VM (quick start B's VM),
   then a generated project's `workshop launch` there. (*Note,
   2026-12-29:* since 2026-12-26 the arm64 `frama-c-sdk`, `rocq` and `lean`
   SDKs have run in workshops of generated `--c` projects, in `cc`
   campaigns, §3.4 item 2 status; `sdks/test-sdk.sh` on arm64 and the
   arm64 `creusot` SDK are still to run.)
4. **macOS and `multipass mount`.** Whether a workshop can mount a project
   that sits on a Multipass SSHFS mount (LXD disk device with id shifting
   on top of SSHFS) is unverified and expected to fail; the README says to
   keep the project in the VM (§3.4 item 2B). To verify once, and to drop
   the restriction if it works, which would let the project stay on the
   Mac's disk.
5. **The first launch of a generated project.** *Done on amd64,
   2026-11-06:* generated `--c` and `--rust` projects were launched from
   their `.workshop/autowp.yaml` and ran campaigns (`gzip-test.md` §7.3,
   `sudo-rs-test.md` §7), and `fetch-sources.sh` and `framac-onboard.sh`
   are checked with the read-only switch (W.4). Still open: no check
   records how `frama-c-launch`, the canaries and the `opam`-mentioning
   skills behave with that switch (§4.5 item 2 and the last paragraph).
   Quick start B is still design. (*Note, 2026-12-29:* B has run `--c`
   projects since 2026-12-26, §3.4 item 2 status; `--rust` on B has not
   run.)
6. **`workshop refresh` during a campaign.** It removes Claude Code, its
   login and the bare remote `~/foobar.git` (§3.4 item 2A). Whether to move
   the remote into a mount plug of the project-local SDK (a `mount` plug
   with `workshop-target: /home/workshop/foobar.git` would keep it across
   refreshes) is open; it would make the project-local SDK the owner of
   a host directory under `~/.local/share/workshop/`, which `workshop
   remove` deletes.
7. **Package list of the project-local SDK.** As generated it is GRUB's
   (C) or empty but for `tmux` and `curl` (Rust). A future `--target`
   option, or `/time-loop` installing what `configure` reports missing,
   would remove the hand edit; neither is specified.
8. **Workshop and sdkcraft move fast.** The versions the SDKs were tested
   with are recorded in §4.5; the installed `workshop` 0.1.29 found on this
   host on 2026-10-31 could not launch anything on LXD 6.10 (C base spec
   §11). The README's prerequisite names LXD 6.8 or later and no Workshop
   version (`sudo snap install --classic workshop`).
9. **Windows 11 (WSL2).** A generated `--c` project was launched and proved a
   small file on 2026-12-29 (3.4 item 2A). Not run yet: `bin/setup-wsl.sh`
   on a fresh distro (its level-1 tests use stubs), a campaign, a `--rust`
   project, the idle setting `instanceIdleTimeout=-1`, and a workshop after
   `wsl --shutdown`. AppArmor does not appear active under the WSL kernel;
   what LXD and the `bwrap` sandbox of the `cc` driver lose by that is to be
   checked.
