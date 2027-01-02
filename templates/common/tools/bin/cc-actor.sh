#!/usr/bin/env bash
# cc-actor.sh — the launcher of the code-blind sessions of the cc driver.
#
#   bin/cc-actor.sh start ROLE PREFIX [--candidate] [--no-model] [--systems] [--component C<n>]
#                                                                  start a session; print its actor id
#   bin/cc-actor.sh status ACTOR PREFIX [--wait SECONDS]           print running | ended | dead
#   bin/cc-actor.sh collect ACTOR PREFIX                           log, gate, product; print the result
#   bin/cc-actor.sh sandbox ROLE                                   probe the sandbox of a role; exit 0 yes, 1 no
#   bin/cc-actor.sh reap                                           kill orphaned code-blind sessions
#
# ROLE is screener, intent-author, model-author, model-auditor or
# intent-reviewer; the actor id is <role>-<n>, with the next free n. Run from the project root. The policy
# this enforces is config/skills/cleanroom-sl/references/barrier.md: a
# code-blind actor is never a sub-agent of the running session; it is a
# headless session in a stage outside every git work tree, given exactly the
# files of its role, its prompt and references read from the skill pin (the
# oldest commit that contains config/skills/cleanroom-sl/SKILL.md), never from
# the working copy.
#
# The session runs in a session of its own (setsid), outlives this command,
# reads /dev/null, writes PREFIX-cc7/repro/transcripts/<actor>.jsonl, and sees
# an environment built from nothing: HOME, PATH, LANG, USER,
# TMPDIR=<stage>/.tmp, and (not under copilot) the provider variables whose
# names start with
#     ANTHROPIC_  AWS_  GOOGLE_  OPENAI_  OLLAMA_  OPENROUTER_
# Under opencode, CC_OPENCODE_MODEL (read from this environment) is passed as
# -m and recorded in the launch record (`default` under claude, which takes
# no -m); a value with a control character is a usage error. When the operator
# knows the effective input cap of that route — the upstream provider's cap,
# not the model's models.dev catalog window (design/2026-12-17-2-fix.md §4) —
# CC_OPENCODE_MODEL_LIMIT holds it (a positive integer of tokens); the launch
# record then gets a `model-limit:` line, and any other value is a usage
# error. When a model role stalls (the same outcome K times in a row: the
# auditor's failing body, an unchanged `staged-model` digest, or the DEAD
# reason; K = 2), the launcher advances CC_OPENCODE_MODEL_FALLBACKS, a
# comma-separated ordered list of `provider/model` routes the operator
# supplies, records the entry it used, and refuses (exit 1,
# model-fallbacks-exhausted) when the list is exhausted, so the human decides;
# that refusal is recorded in PREFIX-cc7/repro/model-fallbacks-exhausted-<role>.txt
# with the digest of the architecture, which bin/cc-lint.sh --state reads
# (its model-blocked: line).
# The launcher names no model of its own. The intent
# reviewer alone has a model of its own, CC_REVIEW_MODEL (default
# claude-fable-5-2): under claude it is passed as --model; under opencode a
# value in the form provider/model is passed as -m, and any other value
# leaves CC_OPENCODE_MODEL (or the account's default) in place. The launch
# record names the model the session was started with. Under claude the
# environment also holds CLAUDE_CODE_DISABLE_AUTO_MEMORY=1, so that the
# harness does not offer the session a memory directory outside its stage,
# and CLAUDE_CODE_OAUTH_TOKEN when it is set: a workshop logs claude in by
# that variable alone, and a session without it ends at once with "Not logged
# in" (captured). Claude Code 2.1.353 removes it from the commands its Bash
# tool runs, this script included, so the harness is started with
# CLAUDE_ENV_FILE naming a file that exports it again (R-005,
# tests/lib/harness.sh). This script passes the token in the environment of
# the session, in the sandbox or not, and nowhere else: it puts it on no
# command line and in no file, record or log of its own. (The only file that
# holds it is the launcher's CLAUDE_ENV_FILE, /run/autowp/claude-env under
# tests/lib/harness.sh: tmpfs, mode 600, outside the project and never staged,
# deleted by harness_stop.) The launch record says only which kinds of credential the
# session was given (`credential:`). With the token the login file
# ~/.claude/.credentials.json is not copied into the sandbox.
# Under copilot (GitHub Copilot CLI, design/copilot-code-blind.md) no COPILOT_*,
# GH_* or GITHUB_* variable of this environment passes; the session gets
# COPILOT_HOME=$HOME/.copilot, COPILOT_AUTO_UPDATE=false,
# COPILOT_DISABLE_LOGIN_SHELL_ENV=1, COPILOT_PLUGIN_DIR_ONLY=true,
# COPILOT_TELEMETRY_DISABLED=true, and COPILOT_GITHUB_TOKEN from
# CC_COPILOT_TOKEN or COPILOT_GITHUB_TOKEN when one is set (hidden from its
# shell commands by --secret-env-vars). Without a token its sandbox gets a
# config.json reduced to the plaintext login of ~/.copilot/config.json; a
# login kept in a keyring is refused (no-credential, no sandbox). The model
# is CC_COPILOT_MODEL, and CC_COPILOT_REVIEW_MODEL for the intent reviewer
# (a space, a control character or a leading - is a usage error); never
# CC_REVIEW_MODEL. The launch record gets `copilot-session: <uuid>` at start
# and, at collect, `harness-version:`, `session-model:` and
# `premium-requests:` from the transcript. The skills are staged under
# .github/skills/, which the sandbox mounts read-only.
# The harness is
# the `harness` key of config/auto-wp.json; agy and none have no fresh
# context (exit 1; for agy 1.5.31, see design/reviews/choose-harness-agy-spike.md).
#
# The shell of the two model roles is opened only for the command shapes that
# bin/cc-lint.sh --barrier-log accepts (barrier.md, *The record*). For a Lean
# model (`model_language` of config/auto-wp.json is lean, or absent):
#     lake --version|--help | lean --version|--help | lean FILE.lean
#     lake [-d model|previous] build [TARGET]... | lake [-d model|previous] env lean FILE.lean
# For a Rocq model (design/proove-with-rocq.md 4.2):
#     rocq --version|--help | rocq compile -Q DIR/theories ROOT DIR/theories/PATH.v
#     rocq compile -Q DIR/theories ROOT .tmp/FILE.v | rocq compile FILE.v
#     rocq dep -Q DIR/theories ROOT -sort DIR/theories/PATH.v... | rocqchk -silent -o -Q DIR/theories ROOT MODULE...
# A Rocq model role gets the `-rocq` prompt and model-authoring-rocq.md from
# the pin (no-rocq-prompt, exit 1, when the pin has none), the `rocq` skill,
# no MCP server, `rocq` and `rocqchk` in its sandbox (the opam switch, read
# only, and the links of the path PATH gives, such as /opt/rocq), and the
# launch record lines `model-language: rocq` and `model-tool: <identity>`. A
# model of the other language than the manifest's is never staged
# (model-language-mismatch, exit 1).
# SHELL_PREFIXES below is the nearest the two harnesses can express: prefixes,
# so they also admit what the log then reports as a breach. Under claude the
# two Lean roles run with --permission-mode dontAsk (decided by the user on
# 2026-12-09, after the captures of tests/fixtures/cc-actor-workshop/): a
# call that no --allowedTools entry names is refused instead of run, so the
# five file tools are named there too. claude still runs some read-only
# commands by a list of its own (`ls -la`, captured); the log accepts a small
# set of them for a session that ran in the sandbox, and only there.
#
# The stage is refused (exit 1) inside a git work tree and under a directory
# that holds an instruction file of a harness (CLAUDE.md, CLAUDE.local.md,
# AGENTS.md, GEMINI.md, .claude/, .opencode/, opencode.json, .github/, .agents/,
# .copilot/): set TMPDIR elsewhere.
#
# Every session runs inside a bubblewrap sandbox (barrier.md, *The sandbox*):
# its file system holds the stage (read-write), /usr and the few files of
# /etc that name resolution and TLS need (read-only), /proc, /dev, an empty
# /tmp, the program files of the harness (read-only), for the two Lean roles
# the Lean toolchain and lean-lsp-mcp (read-only), and an empty HOME in
# memory that receives a copy of the credential files of the harness
# (HOME_FILES, OPENCODE_TABLES below) and nothing else of the account. The
# project, the user's home and every other directory do not exist there, so
# Lean code that runs when it is built finds no C file to read. The network
# is shared: the harness must reach its provider. start probes the sandbox
# first and writes `sandbox: yes` and what was exposed into the launch record.
# For a Rocq model role the sandbox also binds bin/rocq-guard.sh as `rocq`
# early on PATH, ahead of the SDK's rocq, so a code-blind Rocq build runs under
# a per-process cap and oom_score_adj=1000 (bin/mem-watchdog can then end it)
# while the barrier log still reads the shape `rocq compile …`
# (design/2026-12-17-fix.md §3).
#
# A session is a process group of its own (setsid), but `opencode run` also
# starts an `opencode-pty` daemon that double-forks, and a session may leave
# descendants the group kill misses. collect (and the dead-timeout in status)
# therefore kills the whole tree: the group, every process of the recorded
# session whose cwd is in the stage, and the pty daemon, found by its
# `--runtime-dir` under the stage's .tmp/ (design/2026-12-17-fix.md §4). start
# disables the shared OpenCode service (`opencode service set disabled true`)
# so no global server lingers, and reaps opencode/opencode-pty processes whose
# stage is already gone; `reap` reports and kills those by hand.
#
# When bwrap is missing or cannot build the sandbox, the session runs as it
# did before the sandbox existed: it keeps HOME, so the harness also loads
# the user's own instruction and settings files (USER_FILES below) without a
# tool call. start warns, never refuses, and writes `sandbox: no (<reason>)`,
# `user-instructions:` (`none` or the sha256 of the listing of those that
# exist) and one `user-file: <sha256>  <path under HOME>` line for each. A
# digest there caps the cleanroom verdict (R-USERFILES, bin/cc-lint.sh), and
# the log of a Lean role is UNVERIFIED at best (cap R-SANDBOX). In the
# sandbox the line is `not-exposed`, and the files of the host are listed
# for information as `user-file-not-exposed:` lines, which cap nothing.
#
# collect stores the output of bin/cc-lint.sh --barrier-log as
# PREFIX-cc7/repro/barrier-log-<actor>.txt (when the linter itself fails, a
# short log with the result DEAD, so that the session is still collected and
# its product is not used); unless the result is a breach
# (NOT-HELD) or DEAD it copies the product out, always to a candidate name;
# it appends the barrier row that carries the actor (the screener's verdict,
# the intent author's text, or the incident: breach:<n>, dead:<n>); then it
# removes the stage and appends the `collected:` line of the launch record.
# start records every file it staged as a `staged-file:` line of the launch
# record (`stage-sha256:` is the digest of those lines). Before it removes
# the stage, collect lists the stage again and compares: a staged file that
# changed or is gone, and a file that start did not stage, are differences,
# except under the path the role writes its product to (STAGE_OWN) and for
# what the launcher and an allowed build write (.tmp/, .exit, the .lake/ and
# lake-manifest.json of model/ and previous/ for a Lean role; for a Rocq
# role the build products beside a source under model/theories/ and
# previous/theories/, and no Lake name). On a
# difference a HELD log becomes UNVERIFIED and the launch record gets a
# `stage-changed:` line that names the files, since the session may have
# read something else than what was recorded. That line caps the cleanroom
# verdict (R-STAGE, bin/cc-lint.sh).
#
# The intent reviewer (advisory; barrier.md, *The intent review*) is staged
# with the architecture, or its candidate with --candidate, and the same
# sources as an intent author: no outline, no model, no C. Its review.md is
# copied to PREFIX-cc7/repro/intent-review-<actor>.md. collect never appends
# a row of the barrier file for it, whatever its result: a review approves
# nothing, and a dead or breached one opens no incident and holds nothing.
#
# A model that holds a file a harness loads as instructions or configuration
# (PRODUCT_INSTRUCTIONS, at any depth) is never staged: start refuses it, and
# the log of the author that left one is NOT-HELD (bin/cc-lint.sh), so the
# model is not copied out of its stage.
#
# A session is `dead` when its stage or its process is gone without an exit
# status, or when its transcript has not grown for CC_ACTOR_DEAD_MINUTES
# (default 60) minutes; its process group is then killed. collect writes why
# a session is DEAD as a `dead:` line of the barrier log and of the launch
# record: `api_error <word>` (the final event of claude names an API error:
# no_credential, usage_limit_reached), `no-exit-status`, `exit <n>
# no-product`, `barrier-log-failed`, or `disk-full` (the harness's stderr
# reports ENOSPC). Whatever the reason, the session is
# counted (dead:<n>): two in a row hold the campaign, also when the account
# is the cause.
#
# The depth format of the campaign (design/more-proofs-4.md §3.1;
# depth_format below, the same text as in bin/cc-lint.sh) is read from the
# skill pin; in a shallow clone, from toe.json. A shallow clone of a
# campaign that has a format starts no session (shallow-repository, exit 1).
#
# Exit: 0 done (sandbox: the sandbox can be built); 1 refused (no-skill-pin, shallow-repository, no-fresh-context, a stage inside a
# work tree or under an instruction file, a source path that leaves the
# project, a running or uncollected session, a model whose log does not
# match; sandbox: it cannot be built); 2 usage error.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
exec "$PY" - "$@" <<'PYACTOR'
import datetime, hashlib, json, os, re, shutil, signal, subprocess, sys, tempfile, time, uuid

ROLES = ("screener", "intent-author", "model-author", "model-auditor", "intent-reviewer")
MODEL_ROLES = ("model-author", "model-auditor")
PRODUCT = {"screener": "outline", "intent-author": "architecture", "model-author": "model",
           "model-auditor": "audit", "intent-reviewer": "review"}
REFS = {"screener": ["outline-format.md"], "intent-author": ["architecture-outline.md"],
        "model-author": ["model-authoring.md"], "model-auditor": ["model-authoring.md"],
        "intent-reviewer": ["architecture-outline.md"]}
# The advisory role: no row of the barrier file ever names it.
ADVISORY_ROLES = ("intent-reviewer",)
# The model of the intent review, unless CC_REVIEW_MODEL names another.
REVIEW_MODEL = "claude-fable-5-2"
PROVIDERS = ("ANTHROPIC_", "AWS_", "GOOGLE_", "OPENAI_", "OLLAMA_", "OPENROUTER_")
SKILL = "config/skills/cleanroom-sl"
# The ordered routes the operator supplies to escalate a stalled role's model
# (design/2026-12-17-2-fix.md §5g): `CC_OPENCODE_MODEL_FALLBACKS`, a
# comma-separated list of `provider/model`. Account data, never a model of the
# repository's own. K is the number of consecutive same-outcome sessions after
# which the launcher advances the list.
FALLBACKS_VAR = "CC_OPENCODE_MODEL_FALLBACKS"
STALL_K = 2
# The effective input cap of the route, when the operator knows it: recorded,
# never invented (design/2026-12-17-2-fix.md §4). It is the upstream provider's
# cap, not the model's models.dev catalog `limit.context`.
LIMIT_VAR = "CC_OPENCODE_MODEL_LIMIT"
# The command prefixes opened to a Lean role; `exact` ones take no argument.
SHELL_EXACT = ["lake --version", "lean --version", "lake --help", "lean --help", "lake build", "lake -d model build",
               "lake -d previous build"]
SHELL_PREFIXES = ["lake build", "lake env lean", "lake -d model build", "lake -d model env lean",
                  "lake -d previous build", "lake -d previous env lean", "lean"]
# The same for a Rocq model role (design/proove-with-rocq.md 4.2): `coqc` is
# not opened, so that only the Rocq 9.2 binaries answer (a workshop also has
# the Coq 8.20.1 of frama-c-sdk).
ROCQ_SHELL_EXACT = ["rocq --version", "rocq --help"]
ROCQ_SHELL_PREFIXES = ["rocq compile", "rocq dep", "rocqchk"]
SHELL = {"lean": (SHELL_EXACT, SHELL_PREFIXES), "rocq": (ROCQ_SHELL_EXACT, ROCQ_SHELL_PREFIXES)}
# A stage under one of these would be handed instructions no call shows.
INSTRUCTION_NAMES = ("CLAUDE.md", "CLAUDE.local.md", "AGENTS.md", ".claude", ".opencode", "opencode.json",
                     # What GitHub Copilot CLI also reads from a directory
                     # above its cwd (design/copilot-code-blind.md 3.1).
                     "GEMINI.md", ".github", ".agents", ".copilot")
# The instruction and settings files of the user's account, relative to
# HOME, for each harness: it loads them into a session that keeps HOME,
# without a tool call. A directory counts when it holds a file. The session
# gets neither XDG_CONFIG_HOME nor CLAUDE_CONFIG_DIR (session_env), so both
# harnesses look under HOME. Claude Code: its memory and rules, the two
# settings files (hooks, permissions, env, enabled plugins, output style),
# and the customizations `claude --help` (2.1.339) lists under --safe-mode
# that are files of ~/.claude. OpenCode: its rules, its configuration in the
# three names it reads, the directories of ~/.config/opencode it loads
# agents, commands, plugins, skills, tools and modes from (either spelling),
# and the files of Claude Code and of ~/.agents it reads for compatibility.
USER_FILES = {
    "claude": (".claude/CLAUDE.md", ".claude/rules", ".claude/settings.json",
               ".claude/settings.local.json", ".claude/skills", ".claude/commands",
               ".claude/agents", ".claude/output-styles", ".claude.json"),
    "opencode": (".config/opencode/AGENTS.md", ".config/opencode/opencode.json",
                 ".config/opencode/opencode.jsonc", ".config/opencode/config.json",
                 *(f".config/opencode/{d}{s}" for d in ("agent", "command", "plugin", "skill", "tool", "mode")
                   for s in ("", "s")),
                 ".claude/CLAUDE.md", ".claude/skills", ".agents/skills"),
    # GitHub Copilot CLI (`copilot help config`, 1.0.127): its MCP servers,
    # settings (hooks among them), personal instructions, skills, agents,
    # hooks and plugins under COPILOT_HOME, and ~/.agents/skills.
    "copilot": (".copilot/mcp-config.json", ".copilot/settings.json", ".copilot/copilot-instructions.md",
                ".copilot/instructions", ".copilot/skills", ".copilot/agents", ".copilot/hooks",
                ".copilot/installed-plugins", ".agents/skills"),
}
# The same kind of name inside a model, at any depth and in any case: a
# harness loads it when a session reads in its directory, so an author would
# instruct its auditor with it. The list of bin/cc-lint.sh (PRODUCT_INSTRUCTIONS).
PRODUCT_INSTRUCTIONS = {"claude.md", "claude.local.md", "agents.md", "gemini.md", "opencode.json",
                        "opencode.jsonc", ".mcp.json", ".claude", ".opencode", ".agents",
                        # GitHub Copilot CLI (design/copilot-code-blind.md 3.1).
                        "copilot-instructions.md", ".github", ".copilot", "mcp-config.json",
                        "settings.local.json"}
# And every name with this ending (the path-specific instructions of copilot).
PRODUCT_INSTRUCTION_SUFFIX = ".instructions.md"

def product_instruction(name):
    """A name of PRODUCT_INSTRUCTIONS, in any case."""
    n = name.casefold()
    return n in PRODUCT_INSTRUCTIONS or n.endswith(PRODUCT_INSTRUCTION_SUFFIX)
# Where each role writes: collect does not compare what is under this path.
STAGE_OWN = {"screener": "answer.md", "intent-author": "architecture.md", "model-author": "model",
             "model-auditor": "audit-body.md", "intent-reviewer": "review.md"}
# What the launcher itself writes into a stage after start, and what an
# allowed `lake build` creates in a Lean project that was staged without it.
STAGE_LAUNCHER = (".tmp", ".exit", ".exit.tmp")
LAKE_DIRS = ("model", "previous")
# ~/.claude.json exists for every account that has logged in and changes at
# every start (counters, caches, the login). It is listed only when it holds
# what can reach a session: MCP servers of the user, or an entry for the
# stage or a directory above it with allowed tools or MCP servers; and when
# it cannot be read as that.
CLAUDE_JSON = ".claude.json"
CLAUDE_JSON_PROJECT_KEYS = ("allowedTools", "mcpServers", "enabledMcpjsonServers", "mcpContextUris")

# The sandbox. Read-only system directories (a symbolic link such as /bin is
# recreated as the link it is), and the entries of /etc a session needs to
# resolve a name and check a certificate, to start a dynamically linked
# program (ld.so.cache) and to follow a link of /usr/bin (alternatives).
SANDBOX_SYSTEM = ("/usr", "/bin", "/sbin", "/lib", "/lib32", "/lib64", "/libx32")
SANDBOX_ETC = ("resolv.conf", "hosts", "nsswitch.conf", "host.conf", "gai.conf", "ssl",
               "ca-certificates", "pki", "ld.so.cache", "alternatives",
               # The Lean server (lake serve, started by lean-lsp-mcp) exits at
               # its first request without it: found in a workshop, 2026-12-09.
               "localtime")
# The files of the user's home a harness needs to authenticate, relative to
# HOME: copied into the HOME of the sandbox, which is otherwise empty. Found
# by running `claude auth status` (2.1.339) and `opencode auth list` (2.2.5)
# in the sandbox. OpenCode 2 keeps its credentials in the database that also
# holds every session of the account: the sandbox gets a new database with
# the same schema, the rows of OPENCODE_TABLES, and, from `kv`, the model
# catalog (OPENCODE_CATALOG) it resolves the bundled `opencode/*` provider
# models from.
HOME_FILES = {"claude": (".claude/.credentials.json",),
              "opencode": (".local/share/opencode/auth.json",),
              "copilot": (".copilot/config.json",)}
# The login of claude in a workshop: an OAuth token in this variable and no
# file (captured with 2.1.340: without it, `api_error: no_credential`). Its
# value goes into the environment of the session and nowhere else.
CLAUDE_TOKEN = "CLAUDE_CODE_OAUTH_TOKEN"
OPENCODE_DB = ".local/share/opencode/opencode.db"
# GitHub Copilot CLI (design/copilot-code-blind.md 3.2, 3.3). Tier 1A: a
# token in COPILOT_GITHUB_TOKEN, or in CC_COPILOT_TOKEN, passed to the
# session under the first name and hidden from its shell commands
# (--secret-env-vars, captured). Tier 1B: the login of ~/.copilot/config.json
# when it holds the token in plaintext, reduced to these keys (captured:
# authTokens alone is enough). Never GH_TOKEN or GITHUB_TOKEN, whose scopes
# reach repositories.
COPILOT_TOKEN = "COPILOT_GITHUB_TOKEN"
COPILOT_TOKEN_ALIAS = "CC_COPILOT_TOKEN"
COPILOT_LOGIN_KEYS = ("authTokens", "loggedInUsers", "lastLoggedInUser")
# The rest of the COPILOT_HOME of a sandbox: no MCP server, memory, hooks
# and experimental features off.
COPILOT_MCP = b'{"mcpServers": {}}\n'
# That of a Lean model role when lean-lsp-mcp is installed, and the tools of
# the server the role sees (`<server>-<tool>`), those of the capture
# (confined-lean-mcp.jsonl): a tool a later server adds stays off.
COPILOT_MCP_LEAN = (b'{"mcpServers": {"lean-lsp": {"type": "local", "command": "lean-lsp-mcp", "args": [], '
                    b'"tools": ["*"]}}}\n')
COPILOT_LEAN_LSP = tuple(f"lean-lsp-lean_{t}" for t in (
    "build", "code_actions", "completions", "declaration_file", "diagnostic_messages", "file_outline",
    "get_widget_source", "get_widgets", "goal", "hammer_premise", "hover_info", "leanfinder", "leansearch",
    "local_search", "loogle", "minimal_hypotheses", "multi_attempt", "profile_proof", "references",
    "run_code", "term_goal", "verify"))
COPILOT_SETTINGS = (b'{"memory": false, "experimental": false, "disableAllHooks": true, '
                    b'"includeCoAuthoredBy": false}\n')
# Every copilot session: headless, JSON events, no question to the user, no
# instruction file, no built-in MCP server, no update, no path outside the
# cwd, no telemetry, no log file. The tools each role sees and the rules of
# the permission engine follow (copilot_command).
COPILOT_BASE = ["--output-format", "json", "--no-ask-user", "--no-custom-instructions", "--disable-builtin-mcps",
                "--no-auto-update", "--disallow-temp-dir", "--disable-client-telemetry", "--log-level", "none"]
COPILOT_FILE_TOOLS = "view,glob,grep,create,edit"
OPENCODE_TABLES = ("account", "account_state", "control_account", "credential", "migration")
# OpenCode 2 stores the models.dev catalog it resolves the bundled `opencode/*`
# provider models from in the `kv` table, under versioned keys
# (`models-dev:v7:catalog`). A sandboxed session that lacks it cannot resolve a
# model and dies, so the rows of `kv` whose key has one of these prefixes are
# copied too (a positive list: no other `kv` row is; found in the OpenCode
# 2.5.1 schema, 2026-12-16).
OPENCODE_CATALOG = ("models-dev:",)
# The programs a session starts by name, besides those of /usr.
LEAN_PROGRAMS = ("lake", "lean", "elan", "lean-lsp-mcp")
ROCQ_PROGRAMS = ("rocq", "rocqchk")
# The resource guard a Rocq model build runs under: cc-actor.sh binds this
# script as `rocq` early on the sandbox PATH, ahead of the SDK's rocq
# (design/2026-12-17-fix.md §3). Relative to the project root, like LINT_PATH.
ROCQ_GUARD = "bin/rocq-guard.sh"
# Never passed to a session (session_env builds its environment from
# nothing): each would make Rocq load a library or a file no record names.
ROCQ_NEVER_PASSED = ("ROCQPATH", "COQPATH", "ROCQLIB", "COQLIB", "COQCORELIB", "ROCQRUNTIMELIB",
                     "OCAMLPATH", "OCAMLFIND_CONF", "CAMLLIB", "OCAMLLIB", "XDG_CONFIG_HOME",
                     "XDG_DATA_HOME", "XDG_DATA_DIRS")
# The start-up files of Rocq 9.2 under HOME (an strace of `rocq compile` in a
# workshop, 2026-12-15): the rcfile, which `rocq compile` loads, and the
# user library directory it adds to the load path. Without the sandbox a
# Rocq model role loads them: they are recorded like USER_FILES.
ROCQ_USER_FILES = (".config/coq/coqrc", ".config/coq/coqrc.9.2", ".coqrc", ".coqrc.9.2", ".local/share/coq")
# The probe of a Rocq model role compiles this in the sandbox (the lemma of
# the rocq SDK's health check) and expects the closed line.
ROCQ_PROBE = ("From Stdlib Require Import Arith.\nLemma cc_probe (n : nat) : n + 0 = n.\n"
              "Proof. now rewrite Nat.add_0_r. Qed.\nPrint Assumptions cc_probe.\n")

def die(msg, code=1):
    print(f"cc-actor: {msg}", file=sys.stderr)
    sys.exit(code)

def usage():
    die("usage: bin/cc-actor.sh start ROLE PREFIX [--candidate] [--no-model] [--systems] [--component C<n>] | "
        "status ACTOR PREFIX [--wait SECONDS] | collect ACTOR PREFIX | sandbox ROLE | reap", 2)

def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

def today():
    return datetime.date.today().isoformat()

def sha_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()

# The files `rocq compile` writes beside a source X.v: X.vo, X.glob, .X.aux
# (Rocq 9.2). Such a name is a build product only beside its X.v and only in
# a project whose model is in Rocq; a build product is in no digest, never
# staged and never copied out of a stage (design/proove-with-rocq.md 3.2).
# The same rule is in bin/cc-lint.sh. A Rocq solver cache is a build product
# too, so an allowed compile that writes one is not a stage change
# (design/2026-12-17-2-fix.md §5j). The micromega solvers of Rocq 9.2 write
# exactly these names, in the working directory of the compile: `lia`
# `.lia.cache`, `nia` `.nia.cache`, `nra` `.nra.cache`, `psatz` `.csdp.cache`.
# A session's working directory is the stage root, so the cache lands there
# unless the session compiles from under model/ or previous/.
ROCQ_SOLVER_CACHES = frozenset({".lia.cache", ".nia.cache", ".nra.cache", ".csdp.cache"})
ROCQ_PRODUCT = re.compile(r"^(?:(?P<a>.+)\.(?:vo|glob)|\.(?P<b>.+)\.aux)$")

def build_product(name, names):
    if name.endswith(".cache"):
        return True
    m = ROCQ_PRODUCT.match(name)
    return bool(m) and f"{m.group('a') or m.group('b')}.v" in names

def sha_dir(d):
    """The digest of a directory, as bin/cc-lint.sh computes it: build
    products are left out only when the project's model is in Rocq; in a
    Lean project an X.glob beside an X.v counts like any file."""
    rels = []
    rocq = model_language() == "rocq"
    for root, dirs, files in os.walk(d):
        dirs[:] = [x for x in dirs if x != ".lake"]
        names = set(files)
        for n in files:
            p = os.path.join(root, n)
            if os.path.isfile(p) and not os.path.islink(p) and not (rocq and build_product(n, names)):
                r = os.path.relpath(p, d)
                if r != "AUDIT.md":
                    rels.append(r)
    rels.sort(key=lambda s: s.encode())
    listing = "".join(f"{sha_file(os.path.join(d, r))}  {r}\n" for r in rels)
    return hashlib.sha256(listing.encode("utf-8", "surrogateescape")).hexdigest()

def digest(p):
    return sha_dir(p) if os.path.isdir(p) else (sha_file(p) if os.path.isfile(p) else None)

def claude_json_counts(path, stage):
    """Whether ~/.claude.json holds something a session in `stage` loads."""
    try:
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        if not isinstance(d, dict) or d.get("mcpServers"):
            return True
        projects = d.get("projects") or {}
        if not isinstance(projects, dict):
            return True
        q = stage
        while q:
            e = projects.get(q)
            if e is not None and (not isinstance(e, dict) or any(e.get(k) for k in CLAUDE_JSON_PROJECT_KEYS)):
                return True
            if os.path.dirname(q) == q:
                break
            q = os.path.dirname(q)
        return False
    except (OSError, ValueError):
        return True

def user_files(home, h, stage, extra=()):
    """(digest or `none`, [(sha256, name)]) of the USER_FILES of harness `h`
    that exist under `home`. The digest is the sha256 of one
    `<sha256>  <name>` line each, in the order of USER_FILES."""
    def one(path):
        """The digest of a file; of a directory, that of the listing of
        everything in it (a link that names no file by its target); None for
        a directory that holds nothing and for a path that does not exist."""
        if os.path.isfile(path):
            return sha_file(path)
        if not os.path.isdir(path):
            return None
        rows = []
        for root, dirs, files in os.walk(path):
            for x in dirs + files:
                q = os.path.join(root, x)
                if os.path.isfile(q):
                    rows.append(f"{sha_file(q)}  {os.path.relpath(q, path)}\n")
                elif os.path.islink(q):
                    rows.append(f"link:{os.readlink(q)}  {os.path.relpath(q, path)}\n")
        rows.sort(key=lambda s: s.encode("utf-8", "surrogateescape"))
        return hashlib.sha256("".join(rows).encode("utf-8", "surrogateescape")).hexdigest() if rows else None
    found = []
    for n in USER_FILES.get(h, ()) + tuple(extra):
        try:
            d = one(os.path.join(home, n)) if home else None
            if d and n == CLAUDE_JSON and not claude_json_counts(os.path.join(home, n), stage):
                d = None
        except OSError:
            d = "unreadable"
        if d:
            found.append((d, n))
    lines = "".join(f"{d}  {n}\n" for d, n in found)
    return (hashlib.sha256(lines.encode()).hexdigest() if found else "none"), found

def staged_digest(stage):
    """The `staged-sha256:` of bin/cc-lint.sh --barrier-log: the listing of
    the references and the skill files of a stage."""
    rels = []
    for sub in (".refs", ".claude/skills", ".opencode/skills", ".github/skills"):
        for root, dirs, files in os.walk(os.path.join(stage, sub)):
            rels += [os.path.relpath(os.path.join(root, n), stage) for n in files
                     if os.path.isfile(os.path.join(root, n))]
    rels.sort(key=lambda s: s.encode("utf-8", "surrogateescape"))
    listing = "".join(f"{sha_file(os.path.join(stage, r))}  {r}\n" for r in rels)
    return hashlib.sha256(listing.encode("utf-8", "surrogateescape")).hexdigest()

def stage_name(rel):
    """A path of the stage as a launch record writes it: printable ASCII,
    every other byte and the backslash as \\xNN, so that a name is one line
    and two names never read the same."""
    return "".join(chr(b) if 0x20 <= b < 0x7f and b != 0x5c else f"\\x{b:02x}" for b in os.fsencode(rel))

def stage_listing(stage, skip=()):
    """{name: digest} of everything in the stage that is not a directory,
    without the paths of `skip` (relative to the stage) and what is under
    them. A regular file has its sha256; a symbolic link `link:` and the
    sha256 of its target text (never followed); anything else `special`; a
    file that cannot be read `unreadable`."""
    out = {}
    def entry(q):
        try:
            if os.path.islink(q):
                return "link:" + hashlib.sha256(os.fsencode(os.readlink(q))).hexdigest()
            return sha_file(q) if os.path.isfile(q) else "special"
        except OSError:
            return "unreadable"
    for root, dirs, files in os.walk(stage):
        for x in sorted(dirs):
            q = os.path.join(root, x)
            rel = os.path.relpath(q, stage)
            if rel in skip:
                dirs.remove(x)
            elif os.path.islink(q):
                out[stage_name(rel)] = entry(q)
        for x in files:
            q = os.path.join(root, x)
            rel = os.path.relpath(q, stage)
            if rel not in skip:
                out[stage_name(rel)] = entry(q)
    return out

def listing_lines(listing):
    return [f"staged-file: {listing[n]}  {n}" for n in sorted(listing)]

def stage_changes(role, stage, staged):
    """The names that make the stage, at collect, something else than what
    start staged: a staged file that changed or is gone, and a file start
    did not stage. Not compared: what is under the path the role writes its
    product to, what the launcher writes, and what an allowed build creates
    in model/ and previous/. For a Lean model role that is .lake/, and
    lake-manifest.json when it was not staged; for a Rocq model role it is
    the build products of a source (X.vo, X.glob, .X.aux beside X.v, regular
    files) under model/theories/ and previous/theories/ only, and no Lake
    name (design/proove-with-rocq.md 3.2, 4.7)."""
    own = STAGE_OWN[role]
    mine = lambda n: n == own or n.startswith(own + "/")
    rocq = rocq_role(role)
    lake = role in MODEL_ROLES and not rocq
    skip = STAGE_LAUNCHER + (tuple(f"{d}/.lake" for d in LAKE_DIRS) if lake else ())
    built = {f"{d}/lake-manifest.json" for d in LAKE_DIRS} if lake else set()
    current = stage_listing(stage, skip)
    if rocq:
        # What an allowed `rocq compile` writes beside a source of
        # model/theories/ or previous/theories/ (never staged: copy_tree
        # leaves build products out), or a Rocq solver cache: one of the
        # names of ROCQ_SOLVER_CACHES, at the stage root (the session's
        # working directory) or at any depth under model/ or previous/
        # (design/2026-12-17-2-fix.md §5j). Any other `*.cache` is a difference.
        def product(n):
            d, b = os.path.split(n)
            under = any(d == f"{x}/theories" or d.startswith(f"{x}/theories/") for x in LAKE_DIRS)
            cache = b in ROCQ_SOLVER_CACHES and (d == "" or any(d == x or d.startswith(f"{x}/") for x in LAKE_DIRS))
            regular = not current[n].startswith("link:") and current[n] not in ("special", "unreadable")
            beside = under and not b.endswith(".cache") and build_product(
                b, {os.path.basename(x) for x in current if os.path.dirname(x) == d})
            return regular and (cache or beside)
        built = {n for n in current if n not in staged and product(n)}
    changed = [n for n in sorted(staged) if not mine(n) and current.get(n) != staged[n]]
    changed += [n for n in sorted(current) if n not in staged and not mine(n) and n not in built]
    return changed

def instruction_paths(tree):
    """The paths of a model, relative to it, that a harness loads as
    instructions or configuration: a name of PRODUCT_INSTRUCTIONS at any
    depth, in any case, whatever it is (file, directory or link). .lake/ is
    never copied, so it is not searched."""
    out = []
    for root, dirs, files in os.walk(tree):
        dirs[:] = [x for x in dirs if x != ".lake"]
        for x in dirs + files:
            if product_instruction(x):
                out.append(os.path.relpath(os.path.join(root, x), tree))
        dirs[:] = [x for x in dirs if not product_instruction(x)]
    return sorted(out)

def git(*args, cwd="."):
    # --no-replace-objects: a `git replace` on a prompt blob must not change
    # what the pin holds.
    return subprocess.run(["git", "--no-replace-objects", "--no-optional-locks", "-C", cwd, *args],
                          capture_output=True)

LINT_PATH = "bin/cc-lint.sh"

def lint(*args):
    return subprocess.run([LINT_PATH, *args], capture_output=True, text=True)

class P:
    def __init__(self, prefix):
        self.prefix = prefix.rstrip("/")
        self.cc7 = f"{self.prefix}-cc7"
        self.repro = f"{self.cc7}/repro"
        self.outline = f"{self.prefix}-fun.json"
        self.architecture = f"{self.prefix}-architecture.md"
        self.barrier = f"{self.prefix}-barrier.tsv"
        self.formal = f"{self.prefix}-formal"
        self.next = f"{self.prefix}-formal.next"
        self._fmt = None
    @property
    def fmt(self):
        """The depth format of the campaign (depth_format), read once."""
        if self._fmt is None:
            self._fmt = depth_format(self.prefix)[0]
        return self._fmt
    def cand(self, which):
        c = f"{self.prefix}-fun.next.json" if which == "outline" else f"{self.prefix}-architecture.next.md"
        return c if os.path.isfile(c) else (self.outline if which == "outline" else self.architecture)

def launch_path(p, actor):
    return f"{p.repro}/launch-{actor}.txt"

def read_launch(p, actor):
    path = launch_path(p, actor)
    if not os.path.isfile(path):
        die(f"no launch record {path}", 2)
    rec = {}
    for l in open(path, encoding="utf-8"):
        m = re.match(r"^([a-z0-9-]+): (.*)$", l.rstrip("\n"))
        if m:
            rec.setdefault(m.group(1), m.group(2))
    return rec

def model_language():
    """`model_language` of config/auto-wp.json; lean when absent."""
    try:
        v = json.load(open("config/auto-wp.json")).get("model_language")
    except (OSError, ValueError, AttributeError):
        return "lean"
    return v if isinstance(v, str) and v else "lean"

def rocq_role(role):
    return role in MODEL_ROLES and model_language() == "rocq"

def harness():
    try:
        return json.load(open("config/auto-wp.json")).get("harness", "")
    except (OSError, ValueError):
        return ""

def pin():
    r = git("log", "--diff-filter=A", "--format=%H", "--", f"{SKILL}/SKILL.md")
    lines = [l for l in r.stdout.decode().split("\n") if l.strip()]
    return lines[-1] if r.returncode == 0 and lines else None

# --- depth_format: the same text in bin/cc-lint.sh, bin/cc-actor.sh and
# bin/cc-model-check.sh (design/more-proofs-4.md §3.1;
# tests/test_depth.py test_depth_format_one_text compares the three copies). The depth format
# of a campaign: at the top of a git work tree that is not shallow, the
# integer of the marker file in the skill pin (the oldest commit that holds
# the skill), and `legacy` when the pin has no marker or there is no pin; in
# a shallow clone or outside a repository, `depth_format` of
# PREFIX-cc7/toe.json when it is an integer, and `legacy` otherwise. Run from
# the project root.
DEPTH_SKILL = "config/skills/cleanroom-sl/SKILL.md"
DEPTH_MARKER = "config/skills/cleanroom-sl/references/depth-format"

def depth_format(prefix):
    """(format, reason): format is a positive integer or "legacy"."""
    def run(*args):
        try:
            r = subprocess.run(["git", "--no-replace-objects", "--no-optional-locks", *args],
                               capture_output=True, stdin=subprocess.DEVNULL)
        except OSError:
            return None
        return r.stdout.decode("utf-8", "replace").strip() if r.returncode == 0 else None
    top = run("rev-parse", "--show-toplevel")
    where = None
    if top is None or os.path.realpath(top) != os.path.realpath("."):
        where = "no repository"
    elif run("rev-parse", "--is-shallow-repository") != "false":
        where = "shallow repository"
    if where is None:
        log = run("log", "--diff-filter=A", "--format=%H", "--", DEPTH_SKILL)
        pins = [x for x in (log or "").split("\n") if x.strip()]
        if not pins:
            return "legacy", "no skill pin"
        text = run("show", f"{pins[-1]}:{DEPTH_MARKER}")
        if text is None:
            return "legacy", f"pin {pins[-1][:12]} has no depth-format"
        if not re.fullmatch(r"[1-9][0-9]{0,3}", text):
            return "legacy", f"pin {pins[-1][:12]} has a depth-format that is not a positive integer"
        return int(text), f"pin {pins[-1][:12]}"
    try:
        with open(f"{prefix}-cc7/toe.json", encoding="utf-8") as f:
            v = json.load(f).get("depth_format")
    except (OSError, ValueError, AttributeError):
        v = None
    if isinstance(v, int) and not isinstance(v, bool) and v >= 1:
        return v, f"toe.json; {where}"
    return "legacy", where
# --- end of depth_format

# --- depth_layers: the same text in bin/cc-lint.sh, bin/cc-actor.sh and
# bin/cc-model-check.sh (tests/test_depth.py test_depth_layers_one_text
# compares the three copies). The layers of a model of depth format 1
# (design/more-proofs-4.md §3.4): the **system layer** is the prelude,
# PROPERTIES.tsv and every source file except the root file (Lean
# `<Root>.lean`), the contract files (`<Root>/Contracts/`, Rocq
# `theories/Contracts/` and `theories/Contracts.v`) and the oddities module
# (`<Root>/Oddities.lean`, `theories/Oddities.v`); the **contract layer** is
# the rest. In depth format 2 (design/better-formal-model-for-cc-6.md
# §5.3, §5.4) the system layer also holds ABSTRACTIONS.tsv and
# IDEALIZATIONS.md, and RELIES.tsv is a file of the contract layer; a
# format-1 layer, hence every systems-sha256 it recorded, is unchanged. A
# digest is that of barrier.md (the sha256 of the `sha256sum` listing of
# the files, paths sorted under LC_ALL=C, without .lake/, the top-level
# AUDIT.md and, in a Rocq model, the build products of a source).
DL_PRODUCT = re.compile(r"^(?:(?P<a>.+)\.(?:vo|glob)|\.(?P<b>.+)\.aux)$")

def dl_language(model):
    """`rocq` when the model holds _RocqProject, else `lean`."""
    return "rocq" if os.path.isfile(os.path.join(model, "_RocqProject")) else "lean"

def dl_prelude(model):
    """The path of the prelude in a model, relative to it."""
    return "theories/Cleanroom.v" if dl_language(model) == "rocq" else "Cleanroom.lean"

def dl_files(model):
    """The files of a model that its digest covers, sorted."""
    rocq = dl_language(model) == "rocq"
    rels = []
    for root, dirs, files in os.walk(model):
        dirs[:] = [x for x in dirs if x != ".lake"]
        names = set(files)
        for n in files:
            p = os.path.join(root, n)
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            m = DL_PRODUCT.match(n)
            if rocq and (n.endswith(".cache") or (m and f"{m.group('a') or m.group('b')}.v" in names)):
                continue
            rel = os.path.relpath(p, model)
            if rel != "AUDIT.md":
                rels.append(rel)
    return sorted(rels, key=lambda s: s.encode("utf-8", "surrogateescape"))

def dl_digest(model, rels):
    import hashlib
    lines = []
    for r in rels:
        h = hashlib.sha256()
        with open(os.path.join(model, r), "rb") as f:
            h.update(f.read())
        lines.append(f"{h.hexdigest()}  {r}\n")
    return hashlib.sha256("".join(lines).encode("utf-8", "surrogateescape")).hexdigest()

def dl_roots(model):
    """The roots of a Lean model: its top-level .lean files other than the
    prelude, and its top-level directories (but .lake) that hold one; a
    system session's product has the directory and no root file."""
    out = set()
    for n in os.listdir(model):
        p = os.path.join(model, n)
        if n.endswith(".lean") and n != "Cleanroom.lean" and os.path.isfile(p):
            out.add(n[:-5])
        elif os.path.isdir(p) and n != ".lake" and not os.path.islink(p) and \
                any(f.endswith(".lean") for _, _, fs in os.walk(p) for f in fs):
            out.add(n)
    return sorted(out)

def dl_contract_file(model, rel):
    """True for a file of the contract layer (RELIES.tsv, which only a
    model of depth format 2 holds, among them)."""
    if rel == "RELIES.tsv":
        return True
    if dl_language(model) == "rocq":
        return rel in ("theories/Contracts.v", "theories/Oddities.v") or rel.startswith("theories/Contracts/")
    for r in dl_roots(model):
        if rel in (f"{r}.lean", f"{r}/Oddities.lean") or rel.startswith(f"{r}/Contracts/"):
            return True
    return False

def dl_system_layer(model, fmt):
    """The files of the system layer of a model of depth format fmt, sorted."""
    src = ".v" if dl_language(model) == "rocq" else ".lean"
    top = ("PROPERTIES.tsv", "ABSTRACTIONS.tsv", "IDEALIZATIONS.md") \
        if isinstance(fmt, int) and fmt >= 2 else ("PROPERTIES.tsv",)
    return [r for r in dl_files(model)
            if r in top or (r.endswith(src) and not dl_contract_file(model, r))]

def dl_model_digest(model):
    return dl_digest(model, dl_files(model))

def dl_systems_digest(model, fmt):
    return dl_digest(model, dl_system_layer(model, fmt))

def dl_typed_name(model, systems):
    """The name of the typed file of a model under repro/ (review 3, finding
    11): `depth-typed-<12 hex>.txt` by the model's digest; a run with
    --systems on a model that holds a file of the contract layer writes
    `depth-typed-<12 hex>-systems.txt`, so the two runs never share a file."""
    tail = "-systems" if systems and any(dl_contract_file(model, r) for r in dl_files(model)) else ""
    return f"depth-typed-{dl_model_digest(model)[:12]}{tail}.txt"
# --- end of depth_layers

def show(commit, path):
    r = git("show", f"{commit}:{path}")
    if r.returncode != 0:
        die(f"{path} is not in the skill pin {commit[:12]}")
    return r.stdout

def barrier_rows(p):
    if not os.path.isfile(p.barrier):
        return []
    lines = [l for l in open(p.barrier, encoding="utf-8").read().split("\n") if l]
    hdr = ["file", "sha256", "origin", "sources", "actor", "approved_by", "date"]
    return [dict(zip(hdr, l.split("\t"))) for l in lines[1:] if len(l.split("\t")) == 7]

def append_row(p, *cells):
    if not os.path.isfile(p.barrier):
        with open(p.barrier, "w") as f:
            f.write("file\tsha256\torigin\tsources\tactor\tapproved_by\tdate\n")
    rows = barrier_rows(p)
    if rows and [rows[-1][k] for k in ("file", "sha256", "origin", "sources", "actor", "approved_by")] == list(cells[:6]):
        return
    with open(p.barrier, "a") as f:
        f.write("\t".join(cells) + "\n")

def parse_log_text(text):
    log = {}
    for l in text.split("\n"):
        m = re.match(r"^([a-z0-9-]+): (.*)$", l)
        if m:
            log[m.group(1)] = m.group(2)
    return log

def parse_log(path):
    return parse_log_text(open(path, encoding="utf-8").read()) if os.path.isfile(path) else {}

def logged_product(p, roles, dig):
    """An actor of these roles whose log's product-sha256 is dig and is not a breach."""
    if not os.path.isdir(p.repro):
        return None
    for n in sorted(os.listdir(p.repro)):
        m = re.match(r"^barrier-log-((?:%s)-\d+)\.txt$" % "|".join(roles), n)
        if m and collected_ok(p, m.group(1)) and not read_launch(p, m.group(1)).get("refused"):
            # A product collect refused (a contract session that changed its
            # system layer) is no product, even copied back by hand.
            log = parse_log(os.path.join(p.repro, n))
            if log.get("product-sha256") == dig and log.get("result") in ("HELD", "UNVERIFIED"):
                return m.group(1)
    return None

def collected_ok(p, actor):
    """The actor has a launch record that `collect` closed with the result
    its log holds: a log written by hand has none."""
    path = launch_path(p, actor)
    if not os.path.isfile(path):
        return False
    rec = read_launch(p, actor)
    log = parse_log(f"{p.repro}/barrier-log-{actor}.txt")
    c = rec.get("collected", "").split()
    return len(c) == 2 and c[1] == log.get("result") and rec.get("actor") == actor

def next_actor(p, role):
    os.makedirs(p.repro, exist_ok=True)
    n = 1
    for f in os.listdir(p.repro):
        m = re.match(r"^launch-%s-(\d+)\.txt$" % re.escape(role), f)
        if m:
            n = max(n, int(m.group(1)) + 1)
    return f"{role}-{n}"

def uncollected(p, role):
    if not os.path.isdir(p.repro):
        return None
    for f in sorted(os.listdir(p.repro)):
        m = re.match(r"^launch-(%s-\d+)\.txt$" % re.escape(role), f)
        if m and "collected" not in read_launch(p, m.group(1)):
            return m.group(1)
    return None

def copy_tree(src, dst):
    """Regular files only, as the digest counts them: no .lake/, no build
    product of a Rocq source when the model is in Rocq, no AUDIT.md at the
    top, no symbolic link (a link would be followed out of the tree)."""
    rocq = model_language() == "rocq"
    def ignore(d, names):
        out = {n for n in names if n == ".lake" or os.path.islink(os.path.join(d, n))
               or (rocq and build_product(n, set(names)))}
        if os.path.abspath(d) == os.path.abspath(src) and "AUDIT.md" in names:
            out.add("AUDIT.md")
        return out
    shutil.copytree(src, dst, symlinks=False, ignore=ignore)

def record_author(p):
    """The model author named by the AUDIT.md of the model of record, when the
    model's digest is the product-sha256 of that author's log and the log is
    not a breach; else None."""
    a = os.path.join(p.formal, "AUDIT.md")
    if not os.path.isdir(p.formal) or not os.path.isfile(a):
        return None
    m = re.search(r"(?m)^actors: (.*)$", open(a, encoding="utf-8").read())
    authors = [x for x in (m.group(1).split() if m else []) if re.fullmatch(r"model-author-\d+", x)]
    if len(authors) != 1:
        return None
    log = parse_log(f"{p.repro}/barrier-log-{authors[0]}.txt")
    if log.get("product-sha256") == sha_dir(p.formal) and log.get("result") in ("HELD", "UNVERIFIED") \
            and collected_ok(p, authors[0]):
        return authors[0]
    return None

def stage_model(src, dst, why):
    """Copy a model into the stage and check the copy, not the source: its
    digest must be the product-sha256 of a collected model author's log.
    A model that holds an instruction file of a harness is refused, never
    copied without it: the copy would not be the model that was logged. A
    model of the other language than the manifest's is refused too
    (model-language-mismatch)."""
    lang = model_language()
    if os.path.isfile(os.path.join(src, "_RocqProject")) != (lang == "rocq"):
        raise SystemExit(f"model-language-mismatch: {src}/ is {'not ' if lang == 'rocq' else ''}a Rocq model "
                         f"(it {'lacks' if lang == 'rocq' else 'holds'} _RocqProject) while config/auto-wp.json "
                         f"says model_language {lang}: not staged as {why}")
    held = instruction_paths(src)
    if held:
        raise SystemExit(f"{src}/ holds {held[0]}, a file a harness loads as instructions: "
                         f"not staged as {why} (a model holds no such file at any depth)")
    want = sha_dir(src)
    copy_tree(src, dst)
    held = instruction_paths(dst)
    if held:
        raise SystemExit(f"{src}/ changed while it was staged as {why} ({held[0]})")
    if sha_dir(dst) != want:
        raise SystemExit(f"{src}/ changed while it was staged as {why}")
    return want

def outline_changes(old, new):
    try:
        a = json.load(open(old)).get("fun", {})
        b = json.load(open(new)).get("fun", {})
    except (OSError, ValueError):
        return []
    return sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k))

def outline_counts(path):
    """`fun` and `oddities` counts of an outline as a small file staged beside
    it (design/2026-12-17-2-fix.md §5): the model author needs them for the
    count theorem and must not run a shell command (the rocq allowlist refuses
    one) to learn them. None when the outline cannot be read."""
    try:
        d = json.load(open(path, encoding="utf-8"))
        fun, odd = d.get("fun"), d.get("oddities")
        if isinstance(fun, dict) and isinstance(odd, (dict, list)):
            return f"fun: {len(fun)}\noddities: {len(odd)}\n"
    except (OSError, ValueError):
        pass
    return None

def stall_state(p, role):
    """{count, key} of the consecutive-same-outcome counter of a role, or {}."""
    try:
        text = open(f"{p.repro}/stall-{role}.txt", encoding="utf-8").read()
    except OSError:
        return {}
    return parse_log_text(text)

def fallbacks():
    """The ordered routes of CC_OPENCODE_MODEL_FALLBACKS (§5g): account data,
    a comma-separated list of `provider/model`. The launcher names no model of
    its own. A malformed entry is a usage error."""
    out = [x.strip() for x in os.environ.get(FALLBACKS_VAR, "").split(",") if x.strip()]
    for x in out:
        if not re.fullmatch(r"[^/\s]+/\S+", x):
            die(f"{FALLBACKS_VAR} holds {x!r}, not provider/model", 2)
    return out

def exhausted_path(p, role):
    return f"{p.repro}/model-fallbacks-exhausted-{role}.txt"

def exhausted_record(p, role, stalled, routes):
    """The refusal model-fallbacks-exhausted, written where bin/cc-lint.sh
    --state reads it (its `model-blocked:` line; the hold model-blocked of
    cc.md): it reads no environment variable, so the launcher records the
    refusal and the digest of the architecture of record it was made on.
    Written whole or not at all; removed by the next start of the role that
    is not refused."""
    try:
        arch = sha_file(p.architecture) if os.path.isfile(p.architecture) else "-"
        os.makedirs(p.repro, exist_ok=True)
        path = exhausted_path(p, role)
        with open(path + ".tmp", "w") as f:
            f.write(f"refused: model-fallbacks-exhausted\nrole: {role}\nstalled: {stalled}\nroutes: {routes}\n"
                    f"architecture-sha256: {arch}\ndate: {now()}\n")
        os.replace(path + ".tmp", path)
    except OSError:
        pass

def model_limit():
    """The effective input cap the operator recorded (CC_OPENCODE_MODEL_LIMIT),
    a positive integer of tokens, or '' when unset: the upstream provider's
    cap, not the model's catalog window (design/2026-12-17-2-fix.md §4). Any
    other value is a usage error."""
    raw = os.environ.get(LIMIT_VAR, "").strip()
    if not raw:
        return ""
    if not re.fullmatch(r"[1-9][0-9]{0,12}", raw):
        die(f"{LIMIT_VAR} holds {raw!r}, not a positive integer of tokens", 2)
    return raw

def stall_key(role, result, made, dead, stage, inside):
    """A string equal for two sessions of a role that ended the same way, so
    a repeated one is a stall (§5g): the DEAD reason, an unchanged staged
    model, or the auditor's body. A role that produced a new product changes
    it, so a real advance is never a stall."""
    if result == "DEAD":
        return f"dead:{dead or ''}"
    if result == "NOT-HELD":
        return "not-held"
    if role == "model-author":
        if not made:
            return "no-change"
        return "made:" + (digest(os.path.join(stage, inside)) or "-")
    if role == "model-auditor":
        body = os.path.join(stage, inside)
        try:
            text = open(body, encoding="utf-8", errors="replace").read()
        except OSError:
            return "audit:none"
        return "audit:" + hashlib.sha256(text.encode()).hexdigest()
    return result

def update_stall(p, role, key):
    """Advance the per-role stall counter: one more when this session ended as
    the previous one did, else back to one. Written whole or not at all."""
    prev = stall_state(p, role)
    same = prev.get("key", "") == key
    count = (int(prev.get("count", "0") or 0) + 1) if same else 1
    path = f"{p.repro}/stall-{role}.txt"
    try:
        with open(path + ".tmp", "w") as f:
            f.write(f"count: {count}\nkey: {key}\n")
        os.replace(path + ".tmp", path)
    except OSError:
        pass

def latest_audit_fail(p, systems=False, sdig=None):
    """The body of the most recently collected model-auditor whose audit failed,
    or None. It is staged as `audit-findings.txt` for a model-author continue
    (§5e): the auditor's own words, the same shape as the outline's
    lint-findings, so no word of the coordinator enters the stage. A system
    auditor's body (`--systems`) goes to a system session, a model auditor's
    to a contract session (design/more-proofs-4.md §3.6)."""
    if not os.path.isdir(p.repro):
        return None
    best = None
    for n in sorted(os.listdir(p.repro)):
        m = re.match(r"^audit-body-(model-auditor-\d+)\.md$", n)
        if not m or not collected_ok(p, m.group(1)):
            continue
        if (read_launch(p, m.group(1)).get("systems") == "yes") != systems:
            continue
        if sdig is not None and read_launch(p, m.group(1)).get("systems-sha256") != sdig:
            # A body about another system layer (review 3, nit 3).
            continue
        try:
            text = open(os.path.join(p.repro, n), encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        if text.split("\n", 1)[0].strip() != "Auditor: FAIL":
            continue
        when = read_launch(p, m.group(1)).get("collected", "")
        key = (when, int(m.group(1).rsplit("-", 1)[1]))
        if best is None or key > best[0]:
            best = (key, text)
    return best[1] if best else None

# --- audit_gate: the same text in bin/cc-lint.sh and bin/cc-actor.sh
# (tests/test_depth.py test_audit_gate_one_text compares the two copies).
# A system auditor's body is a PASS of a system layer (design/more-proofs-4.md
# §2.3, §3.6) when it starts with `Auditor: PASS`, holds one `statement P<n>
# faithful` line per row of PROPERTIES.tsv of grade thm or assumed and one
# `system <name> C<n> faithful` line per system of an invariant row, and no
# line that says weaker or unrelated. In depth format 2
# (design/better-formal-model-for-cc-6.md §5.3) it also holds one `nature`
# line per row of grade thm or assumed, one `assumption I<n> faithful` line
# per assumption row of ABSTRACTIONS.tsv, and one `input` line per action
# constructor that takes arguments of every system of an invariant row (the
# `action` lines of the typed file; `input <system> -` for `action <system>
# - -`), none `plain` or `declared` only: an `undeclared`, `stronger` or
# `unrelated` line fails. Anything else is read as a FAIL.
def ag_rows(model):
    """The rows of the PROPERTIES.tsv of a model, as dicts, or None."""
    try:
        lines = open(os.path.join(model, "PROPERTIES.tsv"), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        return None
    head = lines[0].split("\t") if lines else []
    return [dict(zip(head, l.split("\t"))) for l in lines[1:] if l.strip()]

def ag_ident_digest(text, fmt=1):
    """The digest of the identified lines of an architecture (`- C<n> — `,
    `- X<n> — `, `- P<n> — `, the `state` lines among them, and in depth
    format 2 the `- A<n> — ` lines), in order: what a system layer is
    written and audited against (review 2, finding 8). A change of prose
    leaves it unchanged; a format-1 digest is the same as before format 2."""
    kinds = "ACPX" if isinstance(fmt, int) and fmt >= 2 else "CPX"
    lines = [l.rstrip() for l in text.split("\n") if re.match(r"^- [" + kinds + r"][1-9]\d* \u2014 ", l)]
    return hashlib.sha256("".join(l + "\n" for l in lines).encode()).hexdigest()

def ag_same(a, b):
    """Two names of one declaration: equal, or one a suffix of the other
    after a dot (`Toy.GateAct.pass`, `pass`)."""
    return a == b or a.endswith("." + b) or b.endswith("." + a)

def ag_abstractions(model):
    """The rows of the ABSTRACTIONS.tsv of a model, as dicts, or None."""
    try:
        lines = open(os.path.join(model, "ABSTRACTIONS.tsv"), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        return None
    head = lines[0].split("\t") if lines else []
    return [dict(zip(head, l.split("\t"))) for l in lines[1:] if l.strip()]

def ag_actions(model, repro):
    """{system: [(constructor, arity)] or None} of the `action` lines of the
    typed file of depth format 2 of a model in repro (None for `action
    <system> - -`: the system's Action is not an inductive type of the
    model), or None when there is no such typed file. A failed run that
    stopped before its typed lines (a FAIL C-D9 of a probe: no `action`
    line) says nothing of the systems: the run of --systems is read
    instead, so a contract session can still be started to correct what
    failed (the AppArmor campaign, cycle 95)."""
    for systems in (False, True):
        try:
            lines = open(os.path.join(repro, dl_typed_name(model, systems)), encoding="utf-8",
                         errors="replace").read().split("\n")
        except OSError:
            continue
        if not lines or not re.fullmatch(r"depth-typed [2-9]\d*", lines[0]):
            continue
        if "DEPTH-CHECK PASS" not in lines and not any(l.startswith("action ") for l in lines):
            continue
        out = {}
        for l in lines:
            m = re.fullmatch(r"action (\S+) (\S+) (\S+)", l)
            if m and m.group(2) == "-" and m.group(3) == "-":
                out[m.group(1)] = None
            elif m and m.group(3).isdigit() and out.get(m.group(1), []) is not None:
                out.setdefault(m.group(1), []).append((m.group(2), int(m.group(3))))
        return out
    return None

def ag_judgements(body):
    """({P<n>: nature}, {(system, constructor or -): verdict}, {I<n>:
    verdict}, [failing lines]) of the depth-format-2 lines of an audit body,
    the first of each, read as ag_verdicts reads the others. An `input`
    line that says undeclared, and an `assumption` line that says stronger
    or unrelated, fail whatever they name."""
    nature, inp, asm, bad = {}, {}, {}, []
    for l in [l.strip() for l in body.split("\n")][1:]:
        m = re.match(r"^nature (P[1-9]\d*) (independent|definitional|input-keyed)(?!\S)", l)
        if m:
            nature.setdefault(m.group(1), m.group(2))
        m = re.match(r"^input (\S+) (\S+) (plain|declared|undeclared)(?!\S)", l)
        if m:
            inp.setdefault((m.group(1), m.group(2)), m.group(3))
            if m.group(3) == "undeclared":
                bad.append(f"input {m.group(1)} {m.group(2)} undeclared")
        m = re.match(r"^assumption (I[1-9]\d*) (faithful|stronger|unrelated)(?!\S)", l)
        if m:
            asm.setdefault(m.group(1), m.group(2))
            if m.group(2) != "faithful":
                bad.append(f"assumption {m.group(1)} {m.group(2)}")
    return nature, inp, asm, bad

def ag_verdicts(body):
    """(first line, {P<n>: verdict}, {(system, C<n>): verdict}, [weaker or
    unrelated lines]) of an audit body, every line read after its leading
    and trailing blanks (a CRLF body, read in text mode, as an LF one): the one reading of the
    gate and of the report (review 3, finding 6). A `statement` or `system`
    line that says weaker or unrelated counts whatever else it names."""
    lines = [l.strip() for l in body.split("\n")]
    stmt, syst, bad = {}, {}, []
    for l in lines[1:]:
        m = re.match(r"^statement (P[1-9]\d*) (\S+)", l)
        if m:
            stmt.setdefault(m.group(1), m.group(2))
        m = re.match(r"^system (\S+) (C[1-9]\d*) (\S+)", l)
        if m:
            syst.setdefault((m.group(1), m.group(2)), m.group(3))
        m = re.match(r"^(statement \S+|system \S+(?: C[1-9]\d*)?) (weaker|unrelated)\b", l)
        if m:
            bad.append(f"{m.group(1)} {m.group(2)}")
        if l == "Auditor: FAIL":
            bad.append("a line 'Auditor: FAIL'")
    return (lines[0] if lines else ""), stmt, syst, bad

def ag_problems(body, model, fmt=1, repro=None):
    """Why the body is not a PASS of the system layer of model; [] for a PASS.
    Read by ag_verdicts; a `system` line names the system in full, as the
    `system` column of PROPERTIES.tsv does, and the component of its
    invariant rows (review 2, finding 7). In depth format 2 `fmt` is 2 and
    `repro` the directory of the typed file of the model (ag_actions)."""
    first, stmt, syst, out = ag_verdicts(body)
    if first != "Auditor: PASS":
        return ["it does not start with 'Auditor: PASS'"]
    rows = ag_rows(model)
    if rows is None:
        return [f"{model}/PROPERTIES.tsv cannot be read"]
    for r in rows:
        if r.get("grade") in ("thm", "assumed") and r.get("kind") != "liveness":
            v = stmt.get(r.get("property", ""))
            if v != "faithful" and not any(o.startswith(f"statement {r.get('property')} ") for o in out):
                out.append(f"statement {r.get('property')} {v or 'missing'}")
    want = sorted({(r.get("system", "-"), r.get("component", "")) for r in rows if r.get("kind") == "invariant"
                   and r.get("system", "-") not in ("-", "")})
    for name, comp in want:
        v = syst.get((name, comp))
        if v != "faithful" and not any(o.startswith(f"system {name} {comp} ") for o in out):
            out.append(f"system {name} {comp} {v or 'missing'}")
    if not (isinstance(fmt, int) and fmt >= 2):
        return out
    nature, inp, asm, bad = ag_judgements(body)
    for r in rows:
        if r.get("grade") in ("thm", "assumed") and r.get("kind") != "liveness" and r.get("property") not in nature:
            out.append(f"nature {r.get('property')} missing")
    abst = ag_abstractions(model)
    if abst is None:
        out.append(f"{model}/ABSTRACTIONS.tsv cannot be read")
    for a in abst or []:
        if a.get("kind") == "assumption" and a.get("id", "") not in asm:
            out.append(f"assumption {a.get('id')} missing")
    acts = ag_actions(model, repro) if repro else None
    if acts is None:
        out.append("no typed file of depth format 2 of this model, whose action lines say which input lines "
                   "are asked (bin/cc-model-check.sh --depth)")
    else:
        for name, comp in want:
            found = [s for s in acts if ag_same(s, name)]
            if not found:
                out.append(f"input {name}: the typed file has no action line for this system")
                continue
            need = ["-"] if acts[found[0]] is None else [k for k, n in acts[found[0]] if n > 0]
            for k in need:
                v = next((v for (s, o), v in inp.items() if ag_same(s, name) and
                          (o == k if "-" in (o, k) else ag_same(o, k))), None)
                if v is None:
                    out.append(f"input {name} {k} missing")
    out.extend(b for b in bad if b not in out)
    return out
# --- end of audit_gate

# --- the depth of the model (design/more-proofs-4.md §3.4, §3.7)
PRELUDE = {"lean": ("prelude/Cleanroom.lean", "Cleanroom.lean"), "rocq": ("prelude/Cleanroom.v", "theories/Cleanroom.v")}
# --- launcher_predicates: the same text in bin/cc-lint.sh and bin/cc-actor.sh
# (tests/test_depth.py test_launcher_predicates_one_text compares the two
# copies). The predicates `start model-author` applies to the launch
# records of the collected model-author sessions ([(actor, record)], in
# order), which bin/cc-lint.sh --state reads for its model-blocked: line
# (the hold model-blocked of cc.md), so the two cannot drift apart.
LP_DEPTH_VAR = "CC_DEPTH_SESSIONS"
LP_REFUSED_CAP = 2

def lp_budget(raw):
    """CC_DEPTH_SESSIONS: the continues of a system session per build that
    the depth loop may start (default 3); None for a value that is not a
    non-negative integer (a usage error of the launcher)."""
    raw = (raw or "").strip()
    if not raw:
        return 3
    return int(raw) if re.fullmatch(r"[0-9]{1,3}", raw) else None

def lp_contract_wrote(sess):
    """True when a contract session wrote .next since the last system
    session: a system session that laid nothing wrote nothing, and a
    refused contract session wrote nothing."""
    writers = [r_ for _, r_ in sess if (r_.get("systems") != "yes" and not r_.get("refused")) or r_.get("laid-sha256")]
    return bool(writers) and writers[-1].get("systems") != "yes"

def lp_build(sess):
    """The build: the trailing system sessions back to the first one that
    was not a continue of the loop (no depth-progress: line), which starts
    it; the latest first."""
    build = []
    for a, r_ in reversed(sess):
        if r_.get("systems") != "yes":
            break
        build.append((a, r_))
        if not r_.get("depth-progress"):
            break
    return build

def lp_spent(build, budget):
    """True when the budget of continues of the build is spent."""
    return sum(1 for _, r_ in build if r_.get("depth-progress")) >= budget

def lp_refused_in_a_row(sess, sdig):
    """The number of the last collected contract sessions, in a row, that
    were given the layer sdig and refused for changing it."""
    n = 0
    for _, r_ in reversed(sess):
        if r_.get("systems") == "yes" or r_.get("layer-sha256") != sdig or not r_.get("refused"):
            break
        n += 1
    return n

def lp_typed(repro, model):
    """(path, last line or None, its FAIL C-D9 lines) of the typed file of
    the system layer of model, as the system session's checks write it
    (--systems)."""
    tp = f"{repro}/{dl_typed_name(model, True)}"
    try:
        lines = [l.rstrip("\n") for l in open(tp, encoding="utf-8", errors="replace")]
    except OSError:
        return tp, None, []
    return tp, (lines[-1] if lines else ""), [l for l in lines if l.startswith("FAIL C-D9 ")]

def lp_fails(lines, c_d9):
    """The FAIL lines of a depth report a system session is continued with:
    the line that names the coordinator's typed file says nothing more once
    the typed file's own C-D9 reasons are there."""
    return [l for l in lines if l.startswith("FAIL ") and not (c_d9 and "does not end with DEPTH-CHECK PASS" in l)]
# --- end of launcher_predicates
DEPTH_VAR = LP_DEPTH_VAR

def depth_budget():
    """CC_DEPTH_SESSIONS (lp_budget); any other value than a non-negative
    integer is a usage error."""
    b = lp_budget(os.environ.get(DEPTH_VAR, ""))
    if b is None:
        die(f"{DEPTH_VAR} holds {os.environ.get(DEPTH_VAR, '').strip()!r}, not a non-negative integer", 2)
    return b

def identified(path):
    """True when an architecture holds a `- C<n> — ` line (§3.2)."""
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return False
    return re.search(r"(?m)^- C[1-9]\d* \u2014 ", text) is not None

def identified_lines(path, fmt):
    """The identified lines of an architecture (`- C<n> — `, `- X<n> — `,
    `- P<n> — `, the `state` lines among them, and in depth format 2 the
    `- A<n> — ` lines), in order; [] when unreadable."""
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return []
    kinds = "ACXP" if isinstance(fmt, int) and fmt >= 2 else "CXP"
    return [l.rstrip() for l in text.split("\n") if re.match(rf"^- [{kinds}][1-9]\d* \u2014 ", l)]

def laid_product(p, dig):
    """A collected system session whose product, laid over .next, gave the
    digest dig (its launch record's laid-sha256), with a log that is not a
    breach; else None."""
    if not os.path.isdir(p.repro):
        return None
    for n in sorted(os.listdir(p.repro)):
        m = re.match(r"^launch-(model-author-\d+)\.txt$", n)
        if not m or not collected_ok(p, m.group(1)):
            continue
        rec = read_launch(p, m.group(1))
        log = parse_log(f"{p.repro}/barrier-log-{m.group(1)}.txt")
        if rec.get("laid-sha256") == dig and log.get("result") in ("HELD", "UNVERIFIED"):
            return m.group(1)
    return None

def system_sessions(p):
    """[(actor, record)] of the collected model-author sessions, in order."""
    out = []
    if not os.path.isdir(p.repro):
        return out
    for n in os.listdir(p.repro):
        m = re.match(r"^launch-(model-author-(\d+))\.txt$", n)
        if m and collected_ok(p, m.group(1)):
            out.append((int(m.group(2)), m.group(1), read_launch(p, m.group(1))))
    return [(a, r) for _, a, r in sorted(out)]

def arch_ident(p):
    """ag_ident_digest of the architecture of record, or None."""
    try:
        return ag_ident_digest(open(p.architecture, encoding="utf-8", errors="replace").read(),
                               depth_format(p.prefix)[0])
    except OSError:
        return None

def system_session_of(p, sdig):
    """The collected system session (`systems: yes` model author, log HELD or
    UNVERIFIED) whose product laid the system layer sdig (its record's
    `systems-sha256:`, written by collect), the latest; else None. A layer
    that no such session laid, such as one a contract session changed, is
    of no system session (review 2, finding 2)."""
    best = None
    for a, rec in system_sessions(p):
        if rec.get("systems") == "yes" and rec.get("systems-sha256") == sdig and \
                parse_log(f"{p.repro}/barrier-log-{a}.txt").get("result") in ("HELD", "UNVERIFIED"):
            best = a
    return best

def system_audit(p, sdig, model):
    """(actor, passed) of the latest collected system auditor of the system
    layer sdig, read against the identified lines of the architecture of
    record (its `identified-sha256:`), or (None, False); passed by the audit
    gate on the rows of the PROPERTIES.tsv of model (ag_problems)."""
    best = (None, False)
    if not os.path.isdir(p.repro):
        return best
    found = []
    ident = arch_ident(p)
    for n in os.listdir(p.repro):
        m = re.match(r"^launch-(model-auditor-(\d+))\.txt$", n)
        if not m or not collected_ok(p, m.group(1)):
            continue
        rec = read_launch(p, m.group(1))
        if rec.get("systems") != "yes" or rec.get("systems-sha256") != sdig or \
                ident is None or rec.get("identified-sha256") != ident:
            continue
        try:
            body = open(f"{p.repro}/audit-body-{m.group(1)}.md", encoding="utf-8", errors="replace").read()
        except OSError:
            body = ""
        log = parse_log(f"{p.repro}/barrier-log-{m.group(1)}.txt")
        if log.get("result") not in ("HELD", "UNVERIFIED"):
            continue
        found.append((int(m.group(2)), m.group(1), not ag_problems(body, model, depth_format(p.prefix)[0], p.repro)))
    if found:
        _, a, ok = sorted(found)[-1]
        best = (a, ok)
    return best

def layers_changed_since(p, sdig):
    """True when the system layer sdig was audited, and never against the
    identified lines of the architecture of record: a person replaced the
    architecture since (review 3, finding 10)."""
    ident, seen = arch_ident(p), set()
    if not os.path.isdir(p.repro):
        return False
    for n in os.listdir(p.repro):
        m = re.match(r"^launch-(model-auditor-\d+)\.txt$", n)
        if m:
            rec = read_launch(p, m.group(1))
            if rec.get("systems") == "yes" and rec.get("systems-sha256") == sdig and rec.get("identified-sha256"):
                seen.add(rec["identified-sha256"])
    return bool(seen) and ident not in seen

def rebuild_hint(p, prefix):
    return (f"layers-changed: the identified lines of {p.architecture} are not those the system layer was "
            f"audited against (the architecture was replaced): rebuild (cc.md, a rebuild): remove {p.next}/, "
            f"start model-author {prefix} --systems (and its loop), start model-auditor {prefix} --systems, "
            f"then start model-author {prefix} --no-model")

def component_scope(p, model, comp):
    """The lines of `scope.txt` of a model auditor of one component
    (design/better-formal-model-for-cc-6.md §5.4, §5.8 [Q14]): `component
    C<n>`; `property P<m>` per row of PROPERTIES.tsv of that component;
    `key <key> <form>` per contract of the typed file of the whole model
    whose component is n; `row P<m> <key> <relation>` per row of RELIES.tsv
    whose property is of that component or whose key is one of those. All
    computed, never listed by an author. Raises SystemExit when the typed
    file is missing or failed, or the component has nothing to audit."""
    n = comp[1:]
    tp = f"{p.repro}/{dl_typed_name(model, False)}"
    try:
        lines = [l.rstrip("\n") for l in open(tp, encoding="utf-8", errors="replace")]
    except OSError:
        raise SystemExit(f"typed-file-missing: no {tp}: run bin/cc-model-check.sh --depth {model}, then start "
                         "this session again (the scope of a component is read from the typed file)")
    if not lines or lines[-1] != "DEPTH-CHECK PASS":
        raise SystemExit(f"typed-file-fail: {tp} does not end with DEPTH-CHECK PASS: no component is audited "
                         "on a model the typed reader failed")
    keys = {}
    for l in lines:
        w = l.split(" ")
        if len(w) == 5 and w[0] == "typed" and w[3] == n:
            keys[w[1]] = w[2]
    props = [r.get("property", "") for r in ag_rows(model) or [] if r.get("component") == comp]
    rows = []
    try:
        rl = open(os.path.join(model, "RELIES.tsv"), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        rl = []
    for l in rl[1:]:
        c_ = l.split("\t")
        if len(c_) == 5 and c_[1] != "-" and (c_[0] in props or c_[1] in keys):
            rows.append(f"row {c_[0]} {c_[1]} {c_[2]}")
    if not keys and not props:
        raise SystemExit(f"no-component: {comp} has no contract in the typed file and no row in PROPERTIES.tsv "
                         f"of {model}: nothing to audit")
    return [f"component {comp}"] + [f"property {x}" for x in props] + \
        [f"key {k} {f}" for k, f in sorted(keys.items())] + rows

def typed_state(p, model):
    """(path, last line or None, FAIL C-D9 lines) of the typed file of the
    system layer of model (lp_typed)."""
    return lp_typed(p.repro, model)

LAYER_CLASSES = ("build", "axioms", "grade", "idealization", "non-vacuity", "digest")
# An id has at most four digits (review 5, finding 2).
LAYER_LINE = re.compile(r"layer (\S+) (P[1-9]\d{0,3}|I[1-9]\d{0,3}|-) (" + "|".join(LAYER_CLASSES) + ")")
LAYER_CAP = 20

def laid_idealizations(p, sdig):
    """The text of IDEALIZATIONS.md as the system session that laid the layer
    sdig laid it (repro/laid-files/), or None when it laid none: the file a
    system session is staged with, never the one a contract session left in
    .next (review 5, finding 2)."""
    by = system_session_of(p, sdig)
    if by is None:
        return None
    for sha, rel in laid_files(p, by):
        if rel == "IDEALIZATIONS.md":
            for src in (os.path.join(p.next, rel), laid_bytes_path(p, sha)):
                if os.path.isfile(src) and sha_file(src) == sha:
                    return open(src, encoding="utf-8", errors="replace").read()
    return None

def layer_findings(p, body, model):
    """(valid, rejected) of the `layer` lines of a whole-model auditor's body
    (review 4, finding 1). valid: the lines that are, after their blanks,
    exactly `layer <path> <P<n> | I<n> | -> <class>`, with <path> a file of
    the system layer of model, or IDEALIZATIONS.md when the system session
    laid one, the id a P<n> line of the architecture of record or a home
    line of the IDEALIZATIONS.md that session laid, and <class> one of
    LAYER_CLASSES; each rewritten from its parsed fields (no character the
    auditor typed outside them reaches a system session), sorted, at most
    LAYER_CAP (review 5, nit 3). rejected: [(line, why)] of the other lines
    that start with `layer` (after an optional `- `), for the coordinator
    (review 5, finding 3)."""
    sdig = dl_systems_digest(model, p.fmt)
    paths = set(dl_system_layer(model, p.fmt))
    ideal = laid_idealizations(p, sdig)
    if ideal is not None:
        paths.add("IDEALIZATIONS.md")
    try:
        arch = open(p.architecture, encoding="utf-8", errors="replace").read()
    except OSError:
        arch = ""
    ids = set(re.findall(r"(?m)^- (P[1-9]\d*) \u2014 ", arch))
    ids |= set(re.findall(r"(?m)^- (I[1-9]\d*) \u2014 ", ideal or ""))
    valid, rejected = [], []
    for l in body.split("\n")[1:]:
        t = l.strip()
        m = LAYER_LINE.fullmatch(t)
        if not m:
            if re.match(r"(?:- )?layer\b", t):
                rejected.append((t, "not the form `layer <path> <P<n> | I<n> | -> <class>` (one space between "
                                    "fields, no bullet, class one of " + ", ".join(LAYER_CLASSES) + ")"))
            continue
        path, id_, cls = m.groups()
        if path not in paths:
            rejected.append((t, "the path is no file of the system layer"))
            continue
        if id_ != "-" and id_ not in ids:
            rejected.append((t, "the id is no P<n> of the architecture nor I<n> of the IDEALIZATIONS.md "
                                "the system session laid"))
            continue
        line = f"layer {path} {id_} {cls}"
        if line not in valid:
            valid.append(line)
    valid.sort()
    if len(valid) > LAYER_CAP:
        rejected += [(l, f"beyond the first {LAYER_CAP}") for l in valid[LAYER_CAP:]]
        valid = valid[:LAYER_CAP]
    return valid, rejected

def latest_model_audit(p, sdig):
    """(auditor, body) of the latest collected auditor of the whole model
    that read the system layer sdig (its `layer-sha256:`), or None."""
    if not os.path.isdir(p.repro):
        return None
    found = []
    for n in os.listdir(p.repro):
        m = re.match(r"^launch-(model-auditor-(\d+))\.txt$", n)
        if not m or not collected_ok(p, m.group(1)):
            continue
        rec = read_launch(p, m.group(1))
        if rec.get("systems") == "yes" or rec.get("layer-sha256") != sdig:
            continue
        if parse_log(f"{p.repro}/barrier-log-{m.group(1)}.txt").get("result") not in ("HELD", "UNVERIFIED"):
            continue
        found.append((int(m.group(2)), m.group(1)))
    if not found:
        return None
    aud = sorted(found)[-1][1]
    try:
        body = open(f"{p.repro}/audit-body-{aud}.md", encoding="utf-8", errors="replace").read()
    except OSError:
        return None
    return aud, body

ROUTE_SESSIONS = 2

def audit_route(p, sdig, model):
    """(auditor, text, open) for the latest collected auditor of the whole
    model that read the system layer sdig and failed it (its first line
    `Auditor: FAIL`), or None. text is computed: `Auditor: FAIL` and the
    valid `layer` lines (layer_findings; review 3, finding 2; review 4,
    finding 1), or None when it has none. open is False once a system
    session that took it laid a layer (`audit-route:` and `laid-sha256:`;
    such a session also changes the layer, and so the digest the route is
    bound to: review 5, nit 1), or once ROUTE_SESSIONS sessions took it
    (review 5, nit 2)."""
    got = latest_model_audit(p, sdig)
    if got is None:
        return None
    aud, body = got
    if body.split("\n", 1)[0].strip() != "Auditor: FAIL":
        return None
    took = [r_ for _, r_ in system_sessions(p) if r_.get("audit-route") == aud]
    opened = not any(r_.get("laid-sha256") for r_ in took) and len(took) < ROUTE_SESSIONS
    lines, _ = layer_findings(p, body, model)
    return aud, ("Auditor: FAIL\n" + "".join(l + "\n" for l in lines)) if lines else None, opened

def depth_lines(prefix, model, systems):
    """The lines of bin/cc-lint.sh --depth on a model."""
    r = lint("--depth", prefix, "--model", model, *(["--systems"] if systems else []))
    return r.stdout.split("\n")

def progress_pair(lines):
    for l in lines:
        m = re.fullmatch(r"progress: (\d+) (\d+)", l)
        if m:
            return int(m.group(1)), int(m.group(2))
    return None

def laid_files(p, actor):
    """[(sha256, path)] of the project files the system session `actor` laid
    over .next (its `laid-file:` lines): the files other than the system
    layer that a system session or a system auditor is given again."""
    out = []
    try:
        for l in open(launch_path(p, actor), encoding="utf-8", errors="replace"):
            m = re.match(r"^laid-file: ([0-9a-f]{64})  (.+)$", l.rstrip("\n"))
            if m:
                out.append((m.group(1), m.group(2)))
    except OSError:
        pass
    return out

def laid_bytes_path(p, sha):
    """Where collect keeps the bytes of a laid project file (review 2,
    finding 12): a contract session may change the file in .next."""
    return os.path.join(p.repro, "laid-files", sha)

def layer_refused(p, rec, src):
    """True when the product src of a contract session whose record names the
    audited layer it was staged with (`layer-sha256:`) changed that layer."""
    staged = rec.get("layer-sha256", "")
    return rec.get("systems") != "yes" and os.path.isdir(src) and \
        re.fullmatch(r"[0-9a-f]{64}", staged) is not None and dl_systems_digest(src, p.fmt) != staged

REFUSED_CAP = LP_REFUSED_CAP

def refused_in_a_row(p, sdig):
    """lp_refused_in_a_row of the collected sessions."""
    return lp_refused_in_a_row(system_sessions(p), sdig)

def layer_changes(p, actor, model, fmt):
    """The files of the system layer of model that are not as they were
    staged under model/ (the `staged-file:` lines of the launch record of
    actor): changed or added, then those staged and gone."""
    staged = {}
    try:
        for l in open(launch_path(p, actor), encoding="utf-8", errors="replace"):
            m = re.match(r"^staged-file: ([0-9a-f]{64})  model/(.+)$", l.rstrip("\n"))
            if m:
                staged[m.group(2)] = m.group(1)
    except OSError:
        pass
    layer = dl_system_layer(model, fmt)
    out = [r for r in layer if staged.get(r) != sha_file(os.path.join(model, r))]
    files = set(dl_files(model))
    src = ".v" if dl_language(model) == "rocq" else ".lean"
    top = ("PROPERTIES.tsv", "ABSTRACTIONS.tsv", "IDEALIZATIONS.md") if isinstance(fmt, int) and fmt >= 2 \
        else ("PROPERTIES.tsv",)
    out += [r for r in sorted(staged) if r not in files and (r in top or r.endswith(src))
            and not dl_contract_file(model, r)]
    return out

def stage_layer(p, src, dst, why):
    """Copy the system layer of a model into the stage (§3.4), by
    allow-list: the files of dl_system_layer, when that layer is the one a
    collected system session laid (system_session_of), and the project files
    that session laid, with the bytes it laid (kept in repro/laid-files/;
    the copy in src when it is unchanged). Never README.md nor a file of the
    contract layer, nor any other file a contract session wrote. Returns
    the system session, or None when the layer is of none (nothing staged)."""
    if not os.path.isdir(src):
        return None
    by = system_session_of(p, dl_systems_digest(src, p.fmt))
    if by is None:
        return None
    for rel in dl_system_layer(src, p.fmt):
        out = os.path.join(dst, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copyfile(os.path.join(src, rel), out)
    for sha, rel in laid_files(p, by):
        here = os.path.join(src, rel)
        if os.path.isfile(here) and sha_file(here) == sha:
            data_src = here
        elif os.path.isfile(laid_bytes_path(p, sha)):
            data_src = laid_bytes_path(p, sha)
        else:
            continue
        out = os.path.join(dst, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copyfile(data_src, out)
    held = instruction_paths(dst)
    if held:
        raise SystemExit(f"{src}/ holds {held[0]}, a file a harness loads as instructions: not staged as {why}")
    return by

def arch_changes(old, new):
    def secs(path):
        out, cur = {}, None
        for l in open(path, encoding="utf-8").read().split("\n"):
            if l.startswith("## "):
                cur = l
                out[cur] = []
            elif cur:
                out[cur].append(l)
        return out
    try:
        a, b = secs(old), secs(new)
    except OSError:
        return []
    return [h for h in list(dict.fromkeys(list(a) + list(b))) if a.get(h) != b.get(h)]

# --------------------------------------------------------------------------
# the sandbox

class NoSandbox(Exception):
    pass

FILES = object()

def inside(path, roots):
    return any(path == r or path.startswith(r.rstrip("/") + "/") for r in roots)

def opencode_credentials(src):
    """The bytes of a new database with the schema of `src`, the rows of
    OPENCODE_TABLES and the model-catalog rows of `kv` (OPENCODE_CATALOG): the
    sessions, messages and projects of the account stay out of the sandbox."""
    import sqlite3
    d = tempfile.mkdtemp(prefix="cc-db.")
    try:
        a = sqlite3.connect(f"file:{src}?mode=ro", uri=True, timeout=10)
        b = sqlite3.connect(os.path.join(d, "db"))
        objs = a.execute("select type, name, sql from sqlite_master where sql is not null "
                         "and name not like 'sqlite_%' order by type != 'table'").fetchall()
        for _, _, sql in objs:
            b.execute(sql)
        tables = {n for t, n, _ in objs if t == "table"}
        for t in OPENCODE_TABLES:
            if t in tables:
                n = len(a.execute(f'pragma table_info("{t}")').fetchall())
                b.executemany(f'insert into "{t}" values ({",".join("?" * n)})',
                              a.execute(f'select * from "{t}"').fetchall())
        if "kv" in tables:
            n = len(a.execute('pragma table_info("kv")').fetchall())
            for prefix in OPENCODE_CATALOG:
                # ESCAPE so a prefix with `%`, `_` or `!` matches literally.
                like = prefix.replace("!", "!!").replace("%", "!%").replace("_", "!_") + "%"
                b.executemany(f'insert into "kv" values ({",".join("?" * n)})',
                              a.execute('select * from "kv" where "key" like ? escape "!"',
                                        (like,)).fetchall())
        b.execute(f"pragma user_version = {int(a.execute('pragma user_version').fetchone()[0])}")
        b.commit()
        b.close()
        a.close()
        with open(os.path.join(d, "db"), "rb") as f:
            return f.read()
    finally:
        shutil.rmtree(d, ignore_errors=True)

def copilot_login(path):
    """The config.json of a sandbox: the COPILOT_LOGIN_KEYS of the host's,
    or None when it holds no token (a login kept in a keyring)."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    # The CLI writes comment lines (`//`) above the JSON.
    d = json.loads("\n".join(l for l in text.splitlines() if not l.lstrip().startswith("//")))
    if not isinstance(d, dict) or not d.get("authTokens"):
        return None
    return (json.dumps({k: d[k] for k in COPILOT_LOGIN_KEYS if k in d}) + "\n").encode()

def home_files(h, home, env, lsp=False):
    """[(path relative to HOME, bytes, note)]: what the HOME of the sandbox
    receives. A file that does not exist is left out; one that cannot be read
    or derived is a reason not to use the sandbox (the session could not
    authenticate in it). A claude session that has its token in the
    environment needs no login file: none is copied, so none is required."""
    out = []
    if h == "copilot":
        # Its COPILOT_HOME: the two files of the launch, and the login unless
        # the token is in the environment (Tier 1A); no socket ever reaches
        # a keyring (design/copilot-code-blind.md, decision D1).
        out = [(".copilot/mcp-config.json", COPILOT_MCP_LEAN if lsp else COPILOT_MCP, " (synthetic)"),
               (".copilot/settings.json", COPILOT_SETTINGS, " (synthetic)")]
        if env.get(COPILOT_TOKEN):
            return out
        p = os.path.join(home, HOME_FILES[h][0]) if home else ""
        try:
            data = copilot_login(p) if p and os.path.isfile(p) else None
        except (OSError, ValueError) as e:
            raise NoSandbox(f"~/{HOME_FILES[h][0]} cannot be read ({type(e).__name__})")
        if data is None:
            raise NoSandbox(f"no-credential: no {COPILOT_TOKEN} or {COPILOT_TOKEN_ALIAS}, and no token in "
                            f"~/{HOME_FILES[h][0]} (a login kept in a keyring cannot reach the sandbox): export "
                            f"{COPILOT_TOKEN_ALIAS}, a fine-grained token with the Copilot Requests permission "
                            "only, or log in again with plaintext token storage")
        return out + [(HOME_FILES[h][0], data, " (derived: " + " ".join(COPILOT_LOGIN_KEYS) + ")")]
    if not home:
        return out
    for rel in (() if h == "claude" and env.get(CLAUDE_TOKEN) else HOME_FILES[h]):
        p = os.path.join(home, rel)
        if os.path.isfile(p):
            try:
                with open(p, "rb") as f:
                    out.append((rel, f.read(), ""))
            except OSError as e:
                raise NoSandbox(f"~/{rel} cannot be read: {e.strerror}")
    if h == "opencode" and os.path.isfile(os.path.join(home, OPENCODE_DB)):
        try:
            out.append((OPENCODE_DB, opencode_credentials(os.path.join(home, OPENCODE_DB)),
                        " (derived: the schema and the rows of " + " ".join(OPENCODE_TABLES) +
                        ", and the model catalog of kv)"))
        except Exception as e:
            raise NoSandbox(f"the credentials of ~/{OPENCODE_DB} cannot be copied ({type(e).__name__})")
    return out

def program_files(name, visible, forbidden, binds, links, depth=0, ancestors=False):
    """Make the program `name` of PATH start inside the sandbox: add to
    `binds` the directory or file that holds it, and to `links` every
    symbolic link on the way to it that the sandbox would lack. Returns the
    path PATH gives, or None when the program is not installed."""
    w = name if os.path.isabs(name) else shutil.which(name)
    if not w:
        return None
    w = os.path.abspath(w)
    real = os.path.realpath(w)
    if not inside(real, visible + binds):
        top = os.path.dirname(os.path.dirname(real))
        if "/toolchains/" in real:
            root = real[:real.index("/toolchains/")]             # elan's home, by a toolchain
        elif os.path.isdir(os.path.join(top, "toolchains")):
            root = top                                           # elan's home, by bin/elan
        elif os.path.isfile(os.path.join(top, "pyvenv.cfg")):
            root = top                                           # a Python virtual environment
        elif ancestors and os.path.isdir(os.path.join(top, "lib", "coq")):
            root = top                                           # the opam switch of Rocq
        elif "/node_modules/" in real:
            root = real[:real.index("/node_modules/")] + "/node_modules"
        else:
            root = real                                          # one file
        for i, bad in enumerate(forbidden):
            # Never a directory that holds the home, the project or the
            # stage; never something of the project or of the stage.
            if inside(bad, [root]) or (i > 0 and inside(root, [bad])):
                raise NoSandbox(f"{name} is installed in {root}, which cannot be shown to a session")
        binds.append(root)
        if os.path.isfile(os.path.join(root, "pyvenv.cfg")):
            for py in ("python3", "python"):
                q = os.path.join(root, "bin", py)
                if os.path.exists(q) and not inside(os.path.realpath(q), visible + binds):
                    prefix = os.path.dirname(os.path.dirname(os.path.realpath(q)))
                    for bad in forbidden:
                        if inside(bad, [prefix]):
                            raise NoSandbox(f"the Python of {name} is installed in {prefix}")
                    binds.append(prefix)
    # Every link from the name PATH gives to the file: one that is not in a
    # directory of the sandbox is recreated, pointing at the file.
    p, seen = w, 0
    while os.path.islink(p) and seen < 40:
        if not inside(p, visible + binds) and (real, p) not in links:
            links.append((real, p))
        p = os.path.normpath(os.path.join(os.path.dirname(p), os.readlink(p)))
        seen += 1
    # A Rocq program: also every link among the ancestors of the name PATH
    # gives. The switch of the rocq SDK is built at /opt/rocq, a link to the
    # SDK, and its compiled-in paths name /opt/rocq (`rocq -where`).
    if ancestors:
        q = os.path.dirname(w)
        while q not in ("/", ""):
            if os.path.islink(q) and not inside(q, visible + binds) and \
                    (os.path.realpath(q), q) not in links:
                links.append((os.path.realpath(q), q))
            q = os.path.dirname(q)
    # A script: its interpreter too.
    try:
        with open(real, "rb") as f:
            first = f.readline(256)
    except OSError:
        first = b""
    if first.startswith(b"#!") and depth < 3:
        words = first[2:].decode("utf-8", "replace").split()
        if words and os.path.basename(words[0]) == "env":
            words = [x for x in words[1:] if not x.startswith("-") and "=" not in x]
        if words:
            program_files(words[0], visible, forbidden, binds, links, depth + 1)
    return w

def sandbox_plan(h, role, stage, env):
    """What the sandbox of one session is made of: the bwrap arguments up to
    the command, the files to write into it [(destination, bytes, mode)], the
    lines of the launch record and the programs that must resolve in it.
    Raises NoSandbox with the reason."""
    home = env.get("HOME", "")
    if not home or not os.path.isabs(home) or os.path.realpath(home) in ("/", "/usr", "/etc"):
        raise NoSandbox("HOME is not a directory of its own")
    home = os.path.normpath(home)
    root = os.path.realpath(".")
    args = ["--unshare-all", "--share-net", "--die-with-parent", "--new-session"]
    visible, ro = [], []
    for d in SANDBOX_SYSTEM:
        if os.path.islink(d):
            args += ["--symlink", os.readlink(d), d]
        elif os.path.isdir(d):
            args += ["--ro-bind", d, d]
            ro.append(d)
        else:
            continue
        visible.append(d)
    if inside(root, visible) or inside(stage, visible):
        raise NoSandbox("the project or the stage is under a system directory")
    args += ["--proc", "/proc", "--dev", "/dev"]
    for n in SANDBOX_ETC:
        p = f"/etc/{n}"
        if os.path.exists(p):
            args += ["--ro-bind", p, p]
            ro.append(p)
    # FILES marks where sandbox_command puts the files: after the two
    # directories in memory, which would otherwise cover them.
    args += ["--tmpfs", "/tmp", "--tmpfs", home, FILES]
    files = []
    try:
        import pwd
        u = pwd.getpwuid(os.getuid())
        files.append(("/etc/passwd", f"{u.pw_name}:x:{u.pw_uid}:{u.pw_gid}::{home}:/bin/sh\n".encode(), "0644"))
        files.append(("/etc/group", f"{u.pw_name}:x:{u.pw_gid}:\n".encode(), "0644"))
    except (KeyError, ImportError):
        pass
    record = []
    for rel, data, note in home_files(h, os.environ.get("HOME", ""), env, copilot_lsp(role)):
        files.append((os.path.join(home, rel), data, "0600"))
        record.append(f"home-file: {hashlib.sha256(data).hexdigest()}  {rel}{note}")
    # The project is never shown, whole or in part; nor the home as a whole,
    # nor a directory that holds either. A program below the home is fine.
    forbidden = [os.path.realpath(home), root, os.path.realpath(stage)]
    binds, links, programs = [], [], []
    rocq = rocq_role(role)
    rocq_bin = None
    tools = (ROCQ_PROGRAMS if rocq else LEAN_PROGRAMS) if role in MODEL_ROLES else ()
    for name in (h,) + tools:
        w = program_files(name, visible, forbidden, binds, links, ancestors=rocq and name in ROCQ_PROGRAMS)
        if w:
            programs.append(name)
            if rocq and name == "rocq":
                rocq_bin = w
    binds = sorted(set(binds))
    binds = [b for b in binds if not inside(b, [x for x in binds if x != b])]
    for b in binds:
        args += ["--ro-bind", b, b]
    for target, link in links:
        if not inside(link, binds):
            args += ["--symlink", target, link]
    # Last: the root of the sandbox (the directories bwrap made for the
    # mounts above) is read-only too.
    args += ["--bind", stage, stage]
    if rocq and rocq_bin:
        # Bind bin/rocq-guard.sh as `rocq` early on PATH (ahead of the SDK's
        # rocq), so a code-blind Rocq build runs under the resource guard while
        # the barrier log still reads `rocq compile …` (design/2026-12-17-fix.md
        # §3). The guard dir lives in the stage's .tmp/ (never staged, never
        # compared) but is bound read-only over the writable stage, so no
        # session writes it. ROCQ_GUARD_REAL names the real rocq it execs.
        if not os.path.isfile(ROCQ_GUARD):
            raise NoSandbox(f"{ROCQ_GUARD} is not installed: a Rocq build would run unguarded")
        try:
            with open(ROCQ_GUARD, "rb") as f:
                guard_bytes = f.read()
        except OSError as e:
            raise NoSandbox(f"{ROCQ_GUARD} cannot be read: {e.strerror}")
        guard = os.path.join(stage, ".tmp", "rocq-guard")
        os.makedirs(guard, exist_ok=True)
        with open(os.path.join(guard, "rocq"), "wb") as f:
            f.write(guard_bytes)
        os.chmod(os.path.join(guard, "rocq"), 0o755)
        args += ["--ro-bind", guard, guard]
        args += ["--setenv", "PATH", f"{guard}:{env.get('PATH', '/usr/bin:/bin')}"]
        args += ["--setenv", "ROCQ_GUARD_REAL", rocq_bin]
    if h == "copilot":
        # The skills, agents, hooks and instructions copilot would load from
        # the stage: whatever a session writes there never reaches the next
        # one, nor itself (design/copilot-code-blind.md 3.4).
        gh = os.path.join(stage, ".github")
        os.makedirs(gh, exist_ok=True)
        args += ["--ro-bind", gh, gh]
    args += ["--remount-ro", "/", "--chdir", stage]
    elan = [b for b in binds if os.path.isdir(os.path.join(b, "toolchains"))]
    if elan and "ELAN_HOME" not in env and not rocq:
        args += ["--setenv", "ELAN_HOME", elan[0]]
    record = [f"sandbox-ro: {' '.join(ro + binds)}",
              f"sandbox-home: tmpfs {home}"] + (record or ["home-file: none"])
    return args, files, record, programs

def sandbox_command(bwrap, args, files):
    """(the bwrap command up to `--`, the descriptors to pass): each file is
    held in memory and read by bwrap from a descriptor, so no copy of a
    credential is written to a disk."""
    put, fds = [], []
    for dest, data, mode in files:
        try:
            fd = os.memfd_create("cc-actor")
        except (AttributeError, OSError):
            t = tempfile.TemporaryFile()
            fd = os.dup(t.fileno())
            t.close()
        view = memoryview(data)
        while view:
            view = view[os.write(fd, view):]
        os.lseek(fd, 0, os.SEEK_SET)
        os.set_inheritable(fd, True)
        fds.append(fd)
        put += ["--perms", mode, "--file", str(fd), dest]
    i = args.index(FILES)
    return [bwrap] + args[:i] + put + args[i + 1:] + ["--"], fds

def plain_reason(text):
    text = re.sub(r"[^ -~]", " ", text.strip().split("\n")[-1] if text.strip() else "")
    return re.sub(r"\s+", " ", text).strip()[:160]

def sandbox(h, role, stage, env):
    """Probe, then plan. Returns (bwrap, args, files, record lines) when a
    session of this role can run in the sandbox; raises NoSandbox(reason)."""
    bwrap = shutil.which("bwrap")
    if not bwrap:
        raise NoSandbox("bwrap is not installed")
    def run(cmd, fds=()):
        try:
            return subprocess.run(cmd, capture_output=True, text=True, timeout=30, env=env,
                                  stdin=subprocess.DEVNULL, pass_fds=fds, cwd="/")
        except (OSError, subprocess.TimeoutExpired) as e:
            raise NoSandbox(f"bwrap did not run ({type(e).__name__})")
        finally:
            for fd in fds:
                os.close(fd)
    r = run([bwrap, "--ro-bind", "/", "/", "true"])
    if r.returncode != 0:
        raise NoSandbox("bwrap cannot create a namespace: " + (plain_reason(r.stderr) or f"exit {r.returncode}"))
    args, files, record, programs = sandbox_plan(h, role, stage, env)
    # The sandbox of this session, with a command that only checks that the
    # programs resolve in it and that the stage is the one place to write.
    cmd, fds = sandbox_command(bwrap, args, files)
    check = ('for p in "$@"; do command -v "$p" >/dev/null || { echo "$p does not resolve in the sandbox" >&2; exit 1; }; done; '
             ': >.cc-probe && rm .cc-probe')
    if h == "copilot":
        # And the skills, agents and instructions copilot loads from the
        # stage are not one: .github/ refuses a write.
        check += ('; if (: >.github/.cc-probe) 2>/dev/null; then rm -f .github/.cc-probe; '
                  'echo ".github of the stage is writable in the sandbox" >&2; exit 1; fi')
    r = run(cmd + ["sh", "-c", check, "sh"] + programs, fds)
    if r.returncode != 0:
        raise NoSandbox("bwrap cannot build the sandbox: " + (plain_reason(r.stderr) or f"exit {r.returncode}"))
    if rocq_role(role):
        # The probe of a Rocq model role compiles, in the sandbox, the lemma
        # of the SDK's health check: Rocq must find its library there.
        if "rocq" not in programs:
            raise NoSandbox("rocq is not installed")
        cmd, fds = sandbox_command(bwrap, args, files)
        probe = ('printf "%s" "$1" > .tmp/CcProbe.v && rocq compile .tmp/CcProbe.v; s=$?; '
                 'rm -f .tmp/CcProbe.v .tmp/CcProbe.vo .tmp/CcProbe.glob .tmp/.CcProbe.aux; exit $s')
        r = run(cmd + ["sh", "-c", probe, "sh", ROCQ_PROBE], fds)
        if r.returncode != 0 or "Closed under the global context" not in r.stdout:
            raise NoSandbox("rocq cannot compile in the sandbox: " + (plain_reason(r.stderr or r.stdout)
                                                                     or f"exit {r.returncode}"))
    v = run([bwrap, "--version"])
    version = plain_reason(v.stdout).replace("bubblewrap ", "") if v.returncode == 0 else "?"
    return bwrap, args, files, [f"sandbox-bwrap: {bwrap} {version or '?'}"] + record

def session_env(h, role, stage):
    env = {k: os.environ[k] for k in ("HOME", "PATH", "LANG", "USER") if k in os.environ}
    env["TMPDIR"] = os.path.join(stage, ".tmp")
    if h != "copilot":
        # copilot needs no provider key, only its own token (below): its
        # shell commands and build code would read them.
        env.update({k: v for k, v in os.environ.items() if k.startswith(PROVIDERS)})
    if role in MODEL_ROLES and not rocq_role(role) and os.environ.get("ELAN_HOME"):
        # Where elan keeps its toolchains, when that is not ~/.elan.
        env["ELAN_HOME"] = os.environ["ELAN_HOME"]
    if h == "claude":
        # Auto-memory gives the session a directory under ~/.claude/projects/
        # to write to: outside the stage, so a breach for following the
        # harness. The name is read from the claude 2.1.339 binary.
        env["CLAUDE_CODE_DISABLE_AUTO_MEMORY"] = "1"
        # The login of a workshop. Never printed, recorded or written.
        if os.environ.get(CLAUDE_TOKEN):
            env[CLAUDE_TOKEN] = os.environ[CLAUDE_TOKEN]
    if h == "copilot":
        # Every COPILOT_* variable of the coordinator stays out; these are
        # set again (design/copilot-code-blind.md 3.2). COPILOT_HOME is the
        # empty one of the sandbox, or the host's without it.
        env.update({"COPILOT_HOME": os.path.join(env.get("HOME", ""), ".copilot"),
                    "COPILOT_AUTO_UPDATE": "false", "COPILOT_DISABLE_LOGIN_SHELL_ENV": "1",
                    "COPILOT_PLUGIN_DIR_ONLY": "true", "COPILOT_TELEMETRY_DISABLED": "true"})
        token = os.environ.get(COPILOT_TOKEN_ALIAS) or os.environ.get(COPILOT_TOKEN)
        if token:
            env[COPILOT_TOKEN] = token
    return env

def credential_kinds(h, env, sandboxed):
    """The kinds of credential a session was given, for the launch record;
    never a value. `env-token`: the OAuth token of claude, or the token of
    copilot, in the environment.
    `env-key`: a provider variable that holds a key (its name ends in
    _API_KEY or _AUTH_TOKEN). `home-file`: the login files of the harness,
    copied into the sandbox or, without it, in the HOME the session keeps."""
    kinds = []
    if (h == "claude" and env.get(CLAUDE_TOKEN)) or (h == "copilot" and env.get(COPILOT_TOKEN)):
        kinds.append("env-token")
    if any(k.startswith(PROVIDERS) and k.endswith(("_API_KEY", "_AUTH_TOKEN")) and v for k, v in env.items()):
        kinds.append("env-key")
    home = os.environ.get("HOME", "")
    names = HOME_FILES[h] + ((OPENCODE_DB,) if h == "opencode" else ())
    if home and any(os.path.isfile(os.path.join(home, n)) for n in names) \
            and not (sandboxed and "env-token" in kinds):
        kinds.append("home-file")
    return " ".join(kinds) or "none"

def sandbox_probe(args):
    if len(args) != 1 or args[0] not in ROLES:
        usage()
    h = harness()
    if h not in ("claude", "opencode", "copilot"):
        die(f"no-fresh-context: the harness {h or '<none>'} cannot start a code-blind session")
    tmpdir = os.environ.get("TMPDIR") or "/tmp"
    try:
        stage = os.path.realpath(tempfile.mkdtemp(prefix="cc-stage.", dir=tmpdir))
    except OSError as e:
        die(f"cannot create a stage under {tmpdir}: {e.strerror}")
    try:
        os.makedirs(os.path.join(stage, ".tmp"))
        _, _, _, record = sandbox(h, args[0], stage, session_env(h, args[0], stage))
        print("sandbox: yes")
        for l in record:
            print(l)
        code = 0
    except NoSandbox as e:
        print(f"sandbox: no ({e})")
        code = 1
    finally:
        shutil.rmtree(stage, ignore_errors=True)
    sys.exit(code)

# --------------------------------------------------------------------------

def disable_opencode_service():
    """Stop the shared OpenCode server for the run, so no global server
    lingers beside the code-blind sessions (design/2026-12-17-fix.md §4; the
    OpenCode CLI documents `service set disabled true`). Best effort: a
    failure is a warning, never a reason not to start the session."""
    try:
        r = subprocess.run(["opencode", "service", "set", "disabled", "true"],
                           capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired) as e:
        print(f"cc-actor: warning: could not disable the opencode service ({type(e).__name__})",
              file=sys.stderr)
        return
    if r.returncode != 0:
        print("cc-actor: warning: `opencode service set disabled true` exited "
              f"{r.returncode}: {plain_reason(r.stderr or r.stdout)}", file=sys.stderr)

def start(args):
    if len(args) < 2 or args[0] not in ROLES:
        usage()
    role, prefix = args[0], args[1]
    rest = list(args[2:])
    # A model auditor of one component (§5.4, §5.8 [Q14]): `--component C<n>`.
    comp = None
    if role == "model-auditor" and "--component" in rest:
        i = rest.index("--component")
        if i + 1 >= len(rest) or not re.fullmatch(r"C[1-9]\d*", rest[i + 1]):
            usage()
        comp = rest[i + 1]
        rest = rest[:i] + rest[i + 2:]
    flags = set(rest)
    allowed = {"screener": {"--candidate"}, "intent-author": set(),
               "model-author": {"--candidate", "--no-model", "--systems"}, "model-auditor": {"--candidate", "--systems"},
               "intent-reviewer": {"--candidate"}}[role]
    if flags - allowed or len(flags) != len(rest):
        usage()
    if comp and flags:
        # The whole model of record's successor, by parts: never a system
        # auditor, never against a candidate.
        usage()
    systems = "--systems" in flags
    if systems and "--no-model" in flags:
        usage()
    if systems and "--candidate" in flags:
        # A system layer is written against the architecture of record only;
        # a changed architecture rebuilds the model (barrier.md, *Changes to
        # the model*, step 4; review 1, finding 10).
        die("layers-changed: --systems --candidate: a system layer is not written against a candidate; "
            f"once the new architecture is approved and of record, /cc DIR {prefix} --fresh --from=model rebuilds "
            "the model, system sessions first")
    p = P(prefix)
    h = harness()
    if h not in ("claude", "opencode", "copilot"):
        die(f"no-fresh-context: the harness {h or '<none>'} cannot start a code-blind session")
    # A session whose stage is already gone may have left an opencode/pty
    # process behind: reap it here, so orphans cannot accumulate over a
    # campaign (design/2026-12-17-fix.md §4).
    reap(quiet=True)
    if h == "opencode":
        disable_opencode_service()
    commit = pin()
    if not commit:
        die("no-skill-pin: no commit of this project holds config/skills/cleanroom-sl/SKILL.md")
    # A shallow clone moves the pin (design/more-proofs-4.md §1.3): a campaign
    # of a depth format starts no session there. A message, never a hold.
    fmt, why = depth_format(prefix)
    if fmt != "legacy" and why.startswith("toe.json; shallow"):
        die(f"shallow-repository: this clone is shallow and the campaign {prefix} is of depth format "
            f"{fmt} ({why}): its skill pin cannot be read here. Run `git fetch --unshallow`, then start again")
    if F3 is not None: F3.start(F3_API, prefix, role, systems)
    if role in ADVISORY_ROLES and \
            git("cat-file", "-e", f"{commit}:{SKILL}/references/prompts/{role}.md").returncode != 0:
        # A project generated before the role existed: its pin has no prompt
        # for it, and no prompt is ever read from the working copy.
        die(f"no-review-prompt: the skill pin {commit[:12]} holds no prompt for {role}: no "
            "intent review can be started in this project. The review is optional: a person "
            "may approve the architecture without one")
    lang = model_language() if role in MODEL_ROLES else None
    if lang not in (None, "lean", "rocq"):
        die(f"config/auto-wp.json: model_language is {lang!r}, not lean or rocq")
    rocq = lang == "rocq"
    # A model role of a campaign with a depth format (design/more-proofs-4.md
    # §3.4): the prelude is staged; with identified lines the system layer is
    # written by system sessions (--systems) and audited before any contract.
    depth = role in MODEL_ROLES and fmt != "legacy"
    layered = depth and identified(p.architecture)
    if systems and not depth:
        die(f"no-depth-format: the campaign {prefix} is legacy ({why}): its pinned prompts know no "
            "system session (--systems)")
    if systems and not layered:
        die(f"no-identified-lines: {p.architecture} holds no C<n> line: no system session; the model "
            "is written by one contract session")
    if comp and not (layered and isinstance(fmt, int) and fmt >= 2):
        die(f"no-component: the campaign {prefix} is not of depth format 2 with identified lines ({why}): its "
            "model is audited whole")
    if comp and not any(l.startswith(f"- {comp} \u2014 ") for l in identified_lines(p.architecture, fmt)):
        die(f"no-component: {comp} is no C<n> line of {p.architecture}")
    base_name = {"model-author": "model-systems", "model-auditor": "system-auditor"}[role] if systems else role
    prompt_name = f"{base_name}-rocq.md" if rocq else f"{base_name}.md"
    refs = ["model-authoring-rocq.md"] if rocq else REFS[role]
    if depth and git("cat-file", "-e", f"{commit}:{SKILL}/references/{PRELUDE[lang][0]}").returncode != 0:
        die(f"no-prelude: the skill pin {commit[:12]} is of depth format {fmt} and holds no "
            f"{SKILL}/references/{PRELUDE[lang][0]}")
    if depth and rocq:
        # The two layers are stated once, in the Lean reference (its section
        # *The two layers*); the Rocq reference points to it.
        refs = refs + ["model-authoring.md"]
    if systems and git("cat-file", "-e", f"{commit}:{SKILL}/references/prompts/{prompt_name}").returncode != 0:
        die(f"no-systems-prompt: the skill pin {commit[:12]} holds no prompts/{prompt_name}")
    if rocq and any(git("cat-file", "-e", f"{commit}:{SKILL}/references/{x}").returncode != 0
                    for x in (f"prompts/{prompt_name}",) + tuple(refs)):
        # A project generated before the option: its pin holds the Lean
        # prompts only, and no prompt is ever read from the working copy.
        die(f"no-rocq-prompt: the skill pin {commit[:12]} holds no Rocq prompt for {role}: no Rocq "
            "model session can be started in this project")
    busy = uncollected(p, role)
    if busy:
        die(f"{busy} is not collected yet: run bin/cc-actor.sh status/collect {busy} {prefix}")
    model = os.environ.get("CC_OPENCODE_MODEL", "") if h == "opencode" else ""
    if re.search(r"[\x00-\x1f\x7f]", model):
        die("CC_OPENCODE_MODEL holds a control character", 2)
    if h == "copilot":
        # A model id of Copilot's own (decision D4): never CC_REVIEW_MODEL
        # nor REVIEW_MODEL, which name Claude models.
        var = "CC_COPILOT_MODEL"
        if role == "intent-reviewer" and os.environ.get("CC_COPILOT_REVIEW_MODEL"):
            var = "CC_COPILOT_REVIEW_MODEL"
        model = os.environ.get(var, "")
        if re.search(r"[\x00-\x1f\x7f\s]", model) or model.startswith("-"):
            die(f"{var} holds a space or a control character, or starts with -", 2)
    elif role == "intent-reviewer":
        # The review runs on a model of its own (CC_REVIEW_MODEL). claude
        # takes it as --model; opencode names a model as provider/model, so
        # another form leaves CC_OPENCODE_MODEL, or the default, in place.
        review = os.environ.get("CC_REVIEW_MODEL", "") or REVIEW_MODEL
        if re.search(r"[\x00-\x1f\x7f]", review) or review.startswith("-"):
            die("CC_REVIEW_MODEL holds a control character or starts with -", 2)
        if h == "claude" or re.fullmatch(r"[^/\s]+/\S+", review):
            model = review
    # §4: the effective input cap of the route, when the operator recorded it;
    # omitted when unknown, never invented.
    limit = model_limit() if h == "opencode" else ""
    # §5g: a stalled model role climbs an ordered list of routes the operator
    # supplies (account data; the launcher names no model of its own). With no
    # list configured it is a no-op and the campaign's usual dead:2/audit loop
    # governs; a list makes the climb (and the exhausted fork) explicit.
    fallback = ""
    if h == "opencode" and role in MODEL_ROLES:
        fb = fallbacks()
        if fb:
            stalled = int(stall_state(p, role).get("count", "0") or 0)
            if stalled >= STALL_K:
                step = stalled // STALL_K
                if step > len(fb):
                    exhausted_record(p, role, stalled, len(fb))
                    die(f"model-fallbacks-exhausted: {role} ended {stalled} sessions in a row the same way "
                        f"and {FALLBACKS_VAR} holds {len(fb)} route(s): a human must add a route, or shrink "
                        "the scope with `--fresh --dir`", 1)
                model = fb[step - 1]
                fallback = f"{step}/{len(fb)}"
    if role in MODEL_ROLES:
        # A start that is not refused here lifts the record of an earlier
        # refusal (a route was added, or the stall ended).
        try:
            os.remove(exhausted_path(p, role))
        except OSError:
            pass
    tmpdir = os.environ.get("TMPDIR") or "/tmp"
    if not os.path.isdir(tmpdir):
        die(f"TMPDIR {tmpdir} is not a directory")
    try:
        stage = tempfile.mkdtemp(prefix="cc-stage.", dir=tmpdir)
    except OSError as e:
        die(f"cannot create a stage under {tmpdir}: {e.strerror}")
    stage = os.path.realpath(stage)
    if git("rev-parse", cwd=stage).returncode == 0:
        shutil.rmtree(stage, ignore_errors=True)
        die(f"the stage {stage} is inside a git work tree; set TMPDIR outside every repository")
    d = os.path.dirname(stage)
    while True:
        held = [n for n in INSTRUCTION_NAMES if os.path.lexists(os.path.join(d, n))]
        if held:
            shutil.rmtree(stage, ignore_errors=True)
            die(f"the stage {stage} is under {d}, which holds {held[0]}: a harness may load it; "
                "set TMPDIR under a directory with no instruction file above it")
        if d == os.path.dirname(d):
            break
        d = os.path.dirname(d)
    def stage_file(name, data):
        path = os.path.join(stage, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())
    candidate = "--candidate" in flags
    outline_src = p.cand("outline") if candidate else p.outline
    arch_src = p.cand("architecture") if candidate else p.architecture
    if candidate and role in MODEL_ROLES and layered and arch_src != p.architecture and \
            identified_lines(arch_src, fmt) != identified_lines(p.architecture, fmt):
        # A system layer is written from the identified lines of the
        # architecture of record (§3.4): a model change whose candidate
        # changes one is a rebuild (barrier.md, Changes to the model, step 4).
        kinds_ = "C<n>, X<n>, P<n>, A<n> or a state line" if isinstance(fmt, int) and fmt >= 2 else \
            "C<n>, X<n>, P<n> or a state line"
        die(f"layers-changed: {arch_src} changes an identified line ({kinds_}) of "
            f"{p.architecture}: in a campaign of depth format {fmt} that is not a model change but a rebuild "
            "of the system layer. The transaction fails (step 6); once a person approved the new text, "
            f"it replaces {p.architecture} and /cc DIR {prefix} --fresh --from=model rebuilds the model")
    sources_sha = "-"
    staged_model = "-"
    root_real = os.path.realpath(".")
    try:
        if role == "screener":
            if not os.path.isfile(outline_src):
                raise SystemExit(f"no outline {outline_src}")
            shutil.copyfile(outline_src, os.path.join(stage, "outline.json"))
        elif role in ("intent-author", "intent-reviewer"):
            if role == "intent-reviewer":
                # The text under review, and nothing else of the campaign:
                # no outline, no model, no review of another session.
                if not os.path.isfile(arch_src):
                    raise SystemExit(f"no architecture {arch_src}")
                shutil.copyfile(arch_src, os.path.join(stage, "architecture.md"))
            r = lint("--sources", prefix)
            if r.returncode != 0:
                raise SystemExit(f"bin/cc-lint.sh --sources failed: {r.stderr.strip()}")
            listing = r.stdout
            sources_sha = hashlib.sha256(listing.encode()).hexdigest()
            lst = f"{p.repro}/intent-sources-{sources_sha[:12]}.txt"
            if not os.path.isfile(lst):
                with open(lst, "w") as f:
                    f.write(listing)
            for line in listing.split("\n"):
                m = re.match(r"^([0-9a-f]{64})  (.+)$", line)
                if m:
                    # A source stays under sources/: its path is relative, has
                    # no `..`, and resolves inside the project.
                    rel = os.path.normpath(m.group(2))
                    real = os.path.realpath(rel)
                    if os.path.isabs(rel) or rel.split(os.sep)[0] == ".." or \
                            not real.startswith(root_real + os.sep) or sha_file(rel) != m.group(1):
                        raise SystemExit(f"the source {m.group(2)} is absolute, leaves the project "
                                         "or changed: not staged (toe.json source_dir must be a "
                                         "directory of the project)")
                    dst = os.path.join(stage, "sources", rel)
                    os.makedirs(os.path.dirname(dst), exist_ok=True)
                    shutil.copyfile(rel, dst)
                    if sha_file(dst) != m.group(1):
                        raise SystemExit(f"the source {rel} changed while it was staged")
        if role == "intent-author":
            rows = [r for r in barrier_rows(p) if r["file"] == "architecture"]
            if rows and rows[-1]["approved_by"].startswith("rejected:"):
                g = lint("--barrier", prefix, "--candidate")
                # C-B8 (the identified lines) only in a campaign whose depth
                # format the pinned prompt explains (design/more-proofs-4.md §3.1).
                rules = ("FAIL C-B1", "FAIL C-B2") + (("FAIL C-B8",) if fmt != "legacy" else ())
                found = [l for l in g.stdout.split("\n") if l.startswith(rules)]
                if found:
                    stage_file("lint-findings.txt", "\n".join(found) + "\n")
        depth_progress = None
        systems_sha = None
        ident_sha = None
        layer_sha = None
        route_of = None
        if role in MODEL_ROLES and systems:
            # A system session or the system auditor (§3.4, §3.6): the
            # architecture and the system layer, never the outline nor a file of
            # the contract layer.
            if not os.path.isfile(arch_src):
                raise SystemExit(f"no {arch_src}")
            shutil.copyfile(arch_src, os.path.join(stage, "architecture.md"))
            ident_sha = ag_ident_digest(open(arch_src, encoding="utf-8", errors="replace").read(),
                                        depth_format(p.prefix)[0])
            nxt_ok = os.path.isdir(p.next) and (logged_product(p, ("model-author",), sha_dir(p.next))
                                               or laid_product(p, sha_dir(p.next)))
            if role == "model-auditor":
                if not os.path.isdir(p.next):
                    raise SystemExit(f"no {p.next}/: the system auditor reads the layer a system session laid: "
                                     f"start model-author {prefix} --systems first"
                                     + (f" ({rebuild_hint(p, prefix)})" if os.path.isdir(p.formal)
                                        and layers_changed_since(p, dl_systems_digest(p.formal, p.fmt)) else ""))
                if not nxt_ok:
                    raise SystemExit(f"{p.next}/ is not the product of a collected model author")
                if stage_layer(p, p.next, os.path.join(stage, "model"), "model/") is None:
                    # A layer a contract session changed is never audited
                    # (review 2, finding 2): a system session lays it again.
                    raise SystemExit(f"layer-not-of-a-system-session: the system layer of {p.next}/ "
                                     f"({dl_systems_digest(p.next, p.fmt)[:12]}) is not the one a collected system session "
                                     f"laid (a contract session changed it): start model-author {prefix} --systems, "
                                     "which lays it again")
                # The layer is audited only once the typed reader passed it
                # (review 3, finding 7): an axiom or a build error is the
                # system session's, not an auditor's to find.
                tp_, last_, _ = typed_state(p, p.next)
                if last_ is None:
                    raise SystemExit(f"typed-file-missing: no {tp_}: run bin/cc-model-check.sh --depth {p.next} "
                                     "--systems, then start this session again")
                if last_ != "DEPTH-CHECK PASS":
                    raise SystemExit(f"typed-file-fail: {tp_} does not end with DEPTH-CHECK PASS: the system "
                                     f"session is continued first (start model-author {prefix} --systems)")
                systems_sha = dl_systems_digest(os.path.join(stage, "model"), p.fmt)
                staged_model = sha_dir(os.path.join(stage, "model"))
            else:
                if os.path.isdir(p.next) and not nxt_ok:
                    print(f"cc-actor: {p.next}/ is not the product of a collected model author: not staged",
                          file=sys.stderr)
                if nxt_ok and stage_layer(p, p.next, os.path.join(stage, "model"), "model/") is None:
                    # The layer of .next was changed by a contract session: the
                    # session writes it again from the prelude; collect lays its
                    # product in place of the whole system layer.
                    print(f"cc-actor: the system layer of {p.next}/ is not the one a system session laid: "
                          "not staged; this session lays it again", file=sys.stderr)
                    shutil.rmtree(os.path.join(stage, "model"), ignore_errors=True)
                elif nxt_ok:
                    sdig = dl_systems_digest(p.next, p.fmt)
                    aud, passed = system_audit(p, sdig, p.next)
                    findings = latest_audit_fail(p, systems=True, sdig=sdig)
                    route = audit_route(p, sdig, p.next)
                    dead_end = route is not None and route[1] is None
                    route = route if route is not None and route[1] is not None and route[2] else None
                    if route is not None:
                        # The auditor of the whole model failed this layer
                        # (review 3, finding 2): one system session, outside
                        # the progress test, with the part of that body that
                        # names the system layer only.
                        route_of = route[0]
                        stage_file("audit-findings.txt", route[1])
                    elif aud is None or passed:
                        # A continue of the depth loop (§3.7): on system sessions
                        # only. A report with a FAIL line (C-D0, C-D1, or C-D9 of
                        # the typed reader) is continued with its FAIL lines,
                        # outside the progress test (review 2, finding 4);
                        # otherwise while the progress pair falls; both within
                        # the budget.
                        # cc.md step 2 as a rule (review 5, finding 1): the
                        # loop is over once a contract session wrote .next;
                        # only the audit route or a rebuild starts a system
                        # session again, so no line of a reader about a file
                        # a contract session wrote reaches one.
                        if dead_end:
                            # A FAIL of the auditor of the whole model on this
                            # layer with no valid `layer` line (review 5,
                            # finding 3): the loop is not the way on.
                            raise SystemExit(
                                f"no-audit-route: the latest auditor of the whole model failed the layer of "
                                f"{p.next}/ with no valid `layer <path> <P<n>|I<n>|-> <class>` line (collect "
                                f"printed why): start model-auditor {prefix} again, or continue the contract "
                                f"session (start model-author {prefix}) when the finding is about a contract")
                        # A system session that laid nothing wrote nothing.
                        # A refused contract session wrote nothing.
                        if lp_contract_wrote(system_sessions(p)):
                            raise SystemExit(f"depth-loop-ended: a contract session wrote {p.next}/ since the last "
                                             "system session: the loop is over (cc.md step 2); the audit route of "
                                             "step 5 or a rebuild starts a system session again")
                        lines = depth_lines(prefix, p.next, True)
                        tp, last_, c_d9 = typed_state(p, p.next)
                        if last_ is None:
                            raise SystemExit(f"typed-file-missing: no {tp}: run bin/cc-model-check.sh --depth "
                                             f"{p.next} --systems, then start this session again")
                        # The reasons of the typed reader (review 3, finding 1);
                        # the line that names the coordinator's typed file says
                        # nothing more once they are there (nit 4).
                        fails = lp_fails(lines, c_d9)
                        pair = progress_pair(lines)
                        sess = system_sessions(p)
                        # The build: the trailing system sessions back to the
                        # first one that was not a continue of the loop (no
                        # depth-progress: line), which starts it.
                        build = lp_build(sess)
                        before = None
                        for _, r_ in build:
                            if re.fullmatch(r"\d+ \d+", r_.get("depth-progress", "")):
                                before = tuple(int(x) for x in r_["depth-progress"].split())
                                break
                        spent = lp_spent(build, depth_budget())
                        if fails:
                            if spent:
                                raise SystemExit(f"depth-loop-ended: the budget {DEPTH_VAR}={depth_budget()} of "
                                                 f"continues of this build is spent, with FAIL lines: {fails[0]}")
                            depth_progress = "fail"
                            keep = fails
                        else:
                            if pair is None:
                                raise SystemExit("depth-loop-ended: bin/cc-lint.sh --depth --systems prints no "
                                                 f"progress: line and no FAIL line for {p.next}/")
                            if pair == (0, 0):
                                raise SystemExit("depth-loop-ended: progress 0 0: every safety property is "
                                                 "proved and every stateful component has its invariant")
                            if before is not None and not pair < before:
                                raise SystemExit(f"depth-loop-ended: progress {pair[0]} {pair[1]} is not smaller "
                                                 f"than {before[0]} {before[1]}, that of the session before")
                            if spent:
                                raise SystemExit(f"depth-loop-ended: the budget {DEPTH_VAR}={depth_budget()} of "
                                                 "continues of this build is spent")
                            depth_progress = f"{pair[0]} {pair[1]}"
                            # Rule ids, C<n>, P<n> and the author's own reasons;
                            # no line about a form or a count of contracts (§3.7).
                            keep = [l for l in lines if l.startswith("DEBT C-D3 ")
                                    or (l.startswith("DEBT C-D4 ") and l.endswith(" no-invariant"))]
                        if keep:
                            stage_file("depth-findings.txt", "".join(l + "\n" for l in keep))
                    if route is None and findings is not None and aud is not None and not passed:
                        stage_file("audit-findings.txt", findings)
                    elif route is None and aud is not None and not passed and \
                            not lp_contract_wrote(system_sessions(p)):
                        # The audit gate refused the latest system audit and
                        # no FAIL body says why: a PASS body that misses a
                        # line the product calls for (a `component` of
                        # PROPERTIES.tsv that is not a C<n>: the gate wants a
                        # `system <name> 1` line, C-D1 the id C1). The fault
                        # is the product's, and the depth report says so: its
                        # FAIL lines go to the session, or a continue is given
                        # nothing and ends as the one before (apparmor cc-4).
                        # Not a continue of the loop: no progress, no budget.
                        _, _, c_d9 = typed_state(p, p.next)
                        keep = lp_fails(depth_lines(prefix, p.next, True), c_d9)
                        if keep:
                            stage_file("depth-findings.txt", "".join(l + "\n" for l in keep))
                pre_src, pre_dst = PRELUDE[lang]
                if not os.path.isfile(os.path.join(stage, "model", pre_dst)):
                    stage_file(os.path.join("model", pre_dst), show(commit, f"{SKILL}/references/{pre_src}"))
                staged_model = sha_dir(os.path.join(stage, "model"))
        elif role in MODEL_ROLES:
            for src, name in ((outline_src, "outline.json"), (arch_src, "architecture.md")):
                if not os.path.isfile(src):
                    raise SystemExit(f"no {src}")
                shutil.copyfile(src, os.path.join(stage, name))
            # §5: the counts the count theorem needs, staged beside the outline
            # so no shell command (which the rocq allowlist refuses) is needed.
            counts = outline_counts(outline_src)
            if counts is not None:
                stage_file("outline-counts.txt", counts)
            no_model = "--no-model" in flags
            if role == "model-author":
                choice = None
                if not no_model and not candidate and os.path.isdir(p.next):
                    d_ = sha_dir(p.next)
                    if logged_product(p, ("model-author",), d_) or laid_product(p, d_):
                        choice = p.next
                    else:
                        print(f"cc-actor: {p.next}/ is not the product of a collected model author: "
                              "not staged", file=sys.stderr)
                if not no_model and choice is None and os.path.isdir(p.formal):
                    if record_author(p):
                        choice = p.formal
                    else:
                        print(f"cc-actor: {p.formal}/ does not have the digest its model author's log "
                              "records (or has no AUDIT.md): not staged", file=sys.stderr)
                if layered and not candidate:
                    # No contract is written against a system layer that a
                    # system session did not lay or that no system auditor
                    # passed (§3.4, §3.6; review 2, findings 2 and 3), with
                    # --no-model too: there it means "not the model of record",
                    # and the audited layer of .next is staged alone.
                    src_ = choice or p.next
                    if no_model and os.path.isdir(p.next) and not (
                            logged_product(p, ("model-author",), sha_dir(p.next)) or
                            laid_product(p, sha_dir(p.next))):
                        raise SystemExit(f"no-system-audit: {p.next}/ is not the product of a collected model "
                                         f"author; a rebuild starts with start model-author {prefix} --systems")
                    sdig_ = dl_systems_digest(src_, p.fmt) if os.path.isdir(src_) else None
                    if sdig_ is None or system_session_of(p, sdig_) is None:
                        raise SystemExit(f"no-system-audit: the system layer of {src_}/ is not one a collected "
                                         "system session laid (none was laid, or a contract session changed it): "
                                         f"start model-author {prefix} --systems, which lays it again")
                    aud, passed = system_audit(p, sdig_, src_)
                    if not passed and layers_changed_since(p, sdig_):
                        raise SystemExit(rebuild_hint(p, prefix))
                    if not passed:
                        raise SystemExit(f"no-system-audit: the system layer of {src_}/ has no collected system "
                                         "auditor whose body is a PASS against the identified lines of "
                                         f"{p.architecture}: 'Auditor: PASS', one 'statement P<n> faithful' line "
                                         "per row of grade thm or assumed, one 'system <name> C<n> faithful' line "
                                         f"per system (start model-auditor {prefix} --systems)")
                    if no_model:
                        stage_layer(p, src_, os.path.join(stage, "model"), "model/")
                        staged_model = sha_dir(os.path.join(stage, "model"))
                if choice:
                    staged_model = stage_model(choice, os.path.join(stage, "model"), "model/")
                    by = logged_product(p, ("model-author",), sha_dir(choice)) if choice == p.next else None
                    if depth and (choice != p.next or (by and read_launch(p, by).get("systems") != "yes")):
                        # A continue of the contract session (its own product, or
                        # the model of record): the FAIL lines only. A first
                        # contract session on a laid system layer gets none.
                        keep = [l for l in depth_lines(prefix, choice, False) if l.startswith("FAIL ")]
                        if any(l.startswith("FAIL C-D9 ") for l in keep):
                            # The reasons say it; not the coordinator's path (review 3, nit 4).
                            keep = [l for l in keep if "does not end with DEPTH-CHECK PASS" not in l]
                        if keep:
                            stage_file("depth-findings.txt", "".join(l + "\n" for l in keep))
                if depth:
                    pre_src, pre_dst = PRELUDE[lang]
                    if not os.path.isfile(os.path.join(stage, "model", pre_dst)):
                        stage_file(os.path.join("model", pre_dst), show(commit, f"{SKILL}/references/{pre_src}"))
                        staged_model = sha_dir(os.path.join(stage, "model"))
                if layered and not candidate and role == "model-author" and \
                        refused_in_a_row(p, sdig_) >= REFUSED_CAP:
                    # The cap of refusals (C-D0 before the fact): the same layer
                    # was changed by REFUSED_CAP contract sessions in a row.
                    raise SystemExit(f"contract-refused: the last {REFUSED_CAP} contract sessions given the "
                                     f"system layer {sdig_[:12]} changed it and were refused (their "
                                     f"`refused:` lines name the files): a person decides; a rebuild "
                                     f"(/cc DIR {prefix} --fresh --from=model) lays a new layer")
                if layered and not candidate and role == "model-author" and \
                        os.path.isdir(os.path.join(stage, "model")) and \
                        dl_systems_digest(os.path.join(stage, "model"), p.fmt) == sdig_:
                    # The audited layer the contract session is given: collect
                    # refuses a product whose system layer is not this one
                    # (C-D0 before the fact: the session cannot change it).
                    layer_sha = sdig_
            if role == "model-author" and not no_model:
                # §5e: a continue must address the auditor's findings, so the
                # auditor's own FAIL body is staged as an input.
                findings = latest_audit_fail(p)
                if findings is not None:
                    stage_file("audit-findings.txt", findings)
                if candidate:
                    changes = [f"outline: {k}" for k in outline_changes(p.outline, outline_src)] + \
                              [f"architecture: {h_}" for h_ in arch_changes(p.architecture, arch_src)]
                    stage_file("changes.txt", "".join(c + "\n" for c in changes))
            if role == "model-auditor":
                if not os.path.isdir(p.next) or not logged_product(p, ("model-author",), sha_dir(p.next)):
                    raise SystemExit(f"{p.next}/ is not the product of a collected model author")
                if layered and not candidate:
                    # The whole model is audited on a layer a system session
                    # laid and a system auditor passed (review 3, finding 7).
                    sdig_ = dl_systems_digest(p.next, p.fmt)
                    if system_session_of(p, sdig_) is None:
                        raise SystemExit(f"no-system-audit: the system layer of {p.next}/ is not one a collected "
                                         "system session laid (a contract session changed it): start model-author "
                                         f"{prefix} --systems, which lays it again")
                    if not system_audit(p, sdig_, p.next)[1]:
                        raise SystemExit(rebuild_hint(p, prefix) if layers_changed_since(p, sdig_) else
                                         f"no-system-audit: the system layer of {p.next}/ has no collected system "
                                         f"auditor whose body is a PASS (start model-auditor {prefix} --systems)")
                    layer_sha = sdig_
                staged_model = stage_model(p.next, os.path.join(stage, "model"), "model/")
                if not logged_product(p, ("model-author",), staged_model):
                    raise SystemExit(f"{p.next}/ changed while it was staged")
                if comp:
                    # The keys and rows of one component; the gate takes the
                    # union of the bodies of one model digest (cc-lint.sh,
                    # carrier_bodies).
                    stage_file("scope.txt", "".join(l + "\n" for l in component_scope(p, p.next, comp)))
                # The model of record, on an update: staged only under the same
                # digest check as model/; without AUDIT.md (the head names the
                # actors of the old model, nothing the auditor needs).
                if os.path.isdir(p.formal) and os.path.isfile(os.path.join(p.formal, "AUDIT.md")):
                    if not record_author(p):
                        raise SystemExit(f"{p.formal}/ does not have the digest its model author's log "
                                         "records, or that log is a breach: previous/ not staged")
                    stage_model(p.formal, os.path.join(stage, "previous"), "previous/")
                    if not record_author(p):
                        raise SystemExit(f"{p.formal}/ changed while it was staged")
        for ref in refs:
            stage_file(f".refs/{ref}", show(commit, f"{SKILL}/references/{ref}"))
        if role in MODEL_ROLES:
            sk = "rocq" if rocq else "lean"
            r = git("ls-tree", "-r", "--name-only", commit, f"config/skills/{sk}")
            base = {"claude": ".claude", "copilot": ".github"}.get(h, ".opencode") + f"/skills/{sk}"
            for f in r.stdout.decode().split("\n"):
                if f:
                    stage_file(os.path.join(base, os.path.relpath(f, f"config/skills/{sk}")), show(commit, f))
        # A Rocq model role has no MCP server (design/proove-with-rocq.md 4.5).
        lsp = shutil.which("lean-lsp-mcp") is not None and not rocq
        if h == "copilot":
            # Read-only in the sandbox (sandbox_plan). The lean-lsp server is
            # in the synthetic COPILOT_HOME of the sandbox (home_files).
            os.makedirs(os.path.join(stage, ".github"), exist_ok=True)
        if h == "claude" and role in MODEL_ROLES:
            servers = {"lean-lsp": {"command": "lean-lsp-mcp", "args": []}} if lsp else {}
            stage_file(".mcp.json", json.dumps({"mcpServers": servers}) + "\n")
        if h == "opencode":
            # Every tool the code-blind log cannot attest is denied here, at the
            # harness boundary, the way the shell is confined. cc-lint --barrier-log
            # reads only OPENCODE_TOOLS (read, write, edit, glob, grep, skill) for
            # these roles, so a call to any other tool -- the Code-Mode `execute`,
            # `search`, `classify`, `generate_image`, `generate_video` -- is a call
            # the log cannot read, and the session must not be able to make it
            # (barrier.md, *The launch*). A Lean model role alone keeps `execute`:
            # OpenCode reaches lean-lsp only through it.
            perm = {"external_directory": "deny", "webfetch": "deny", "websearch": "deny",
                    "subagent": "deny", "question": "deny", "experimental_image_generate": "deny",
                    "generate_image": "deny", "generate_video": "deny",
                    "search": "deny", "classify": "deny"}
            if not (role in MODEL_ROLES and not rocq):
                perm["execute"] = "deny"
            conf = {}
            if role in MODEL_ROLES:
                exact, prefixes = SHELL[lang]
                perm["shell"] = {"*": "deny"}
                perm["shell"].update({c: "allow" for c in exact})
                perm["shell"].update({f"{c} *": "allow" for c in prefixes})
                if lsp:
                    conf["mcp"] = {"servers": {"lean-lsp": {"type": "local", "command": ["lean-lsp-mcp"]}}}
            else:
                perm["shell"] = "deny"
            conf["permission"] = perm
            # V2 (OpenCode 2.5.x) reads an ordered `permissions` rule array, and
            # its shipped base policy is `{action:*,resource:*,effect:allow}`; the
            # V1 `permission` object above is deprecated and denies no action added
            # after it. Observed 2026-12-17: a `screener` session reached
            # `automation_create`, `automation_delete` and `opencode_list_mcp_events`
            # (none readable by the barrier log -> result NOT-HELD, a breach). Deny
            # every action, then allow exactly the actions the role's tools use.
            # The array bounds the AGENT tools; the session-management tools
            # (`opencode_*`, `automation_*`) are not governed by it and the log is
            # the backstop (barrier.md, *The launch*).
            perms = [{"action": "*", "resource": "*", "effect": "deny"},
                     {"action": "read", "resource": "*", "effect": "allow"},
                     {"action": "edit", "resource": "*", "effect": "allow"},
                     {"action": "glob", "resource": "*", "effect": "allow"},
                     {"action": "grep", "resource": "*", "effect": "allow"}]
            # A text role writes exactly one file; allow `edit` only on it, so a
            # session that writes a helper (a `check.py`, a `dump.py`) is denied
            # (logged `denied`, harmless) instead of changing its stage (R-STAGE)
            # and losing the run. A model role writes a whole tree and keeps `*`.
            if role in ("screener", "intent-author", "intent-reviewer"):
                perms[2]["resource"] = STAGE_OWN.get(role, "*")
            if role in MODEL_ROLES:
                exact, prefixes = SHELL[lang]
                for c in exact:
                    perms.append({"action": "shell", "resource": c, "effect": "allow"})
                for c in prefixes:
                    perms.append({"action": "shell", "resource": f"{c} *", "effect": "allow"})
                if not rocq:
                    perms.append({"action": "execute", "resource": "*", "effect": "allow"})
            conf["permissions"] = perms
            # A code-blind role does not auto-compact (barrier.md, *The launch*).
            # Its input is bounded (the staged outline/architecture) and it must
            # account for every entry, so a lossy summary is unnecessary and
            # wrong; and OpenCode's compaction request is refused by some
            # providers (2026-12-17: OpenRouter -> ScaleDown, `provider.invalid-request`
            # "… non-empty 'tools' array", and a second run `compaction.failed`),
            # ending the session DEAD with no product. The tool-output cap keeps a
            # session that re-reads a large file from growing its context to the
            # threshold. Only these bounded roles: a long-lived session (the
            # interactive coordinator, a wake) keeps auto-compaction.
            conf["compaction"] = {"auto": False}
            conf["tool_output"] = {"max_lines": 300, "max_bytes": 12288}
            stage_file("opencode.json", json.dumps(conf, indent=1) + "\n")
        prompt = show(commit, f"{SKILL}/references/prompts/{prompt_name}").decode().replace("{{STAGE}}", stage)
        stage_file(".prompt.md", prompt)
        os.makedirs(os.path.join(stage, ".tmp"), exist_ok=True)
        inputs = {n: (sha_file(os.path.join(stage, f)) if os.path.isfile(os.path.join(stage, f)) else "-")
                  for n, f in (("outline", "outline.json"), ("architecture", "architecture.md"))}
        staged_sha = staged_digest(stage)
        # Everything the session is handed, file by file: collect compares
        # the stage with this list.
        stage_lines = listing_lines(stage_listing(stage, (".tmp",)))
    except SystemExit as e:
        shutil.rmtree(stage, ignore_errors=True)
        die(str(e.code) if e.code else "staging failed")
    except Exception as e:
        # Nothing of a failed staging is left behind.
        shutil.rmtree(stage, ignore_errors=True)
        die(f"staging failed: {type(e).__name__}: {e}")
    actor = next_actor(p, role)
    os.makedirs(f"{p.repro}/prompts", exist_ok=True)
    os.makedirs(f"{p.repro}/transcripts", exist_ok=True)
    with open(f"{p.repro}/prompts/{actor}.md", "w") as f:
        f.write(prompt)
    env = session_env(h, role, stage)
    try:
        bwrap, sb_args, sb_files, sb_record = sandbox(h, role, stage, env)
        sb_state = "yes"
    except NoSandbox as e:
        bwrap, sb_state, sb_record = None, f"no ({e})", []
        print(f"cc-actor: warning: no sandbox ({e}): the session runs with the file system of "
              "this user" + ("; its barrier log is UNVERIFIED at best (R-SANDBOX)" if role in MODEL_ROLES
                             else "") + " (launch record: sandbox)", file=sys.stderr)
    user_sha, found = user_files(env.get("HOME", ""), h, stage, ROCQ_USER_FILES if rocq else ())
    if bwrap:
        # The HOME of the sandbox is empty but for the home-file lines: the
        # files of the host are listed for information and cap nothing.
        user_sha = "not-exposed"
        user_record = [f"user-file-not-exposed: {d}  {n}" for d, n in found]
    else:
        # Decided by the user on 2026-12-09: a warning, never a refusal; the
        # recorded digest caps the cleanroom verdict (R-USERFILES).
        user_record = [f"user-file: {d}  {n}" for d, n in found]
        for _, n in found:
            print(f"cc-actor: warning: ~/{n} exists: a harness loads it into the session without a "
                  "tool call, and no barrier log can show it (launch record: user-instructions; "
                  "the cleanroom verdict is capped, R-USERFILES)", file=sys.stderr)
    # The two roles without a shell keep acceptEdits: with --restricted it
    # refuses a file tool outside the stage (captured), and they have no
    # command to refuse. The two Lean roles run with dontAsk (decided by the
    # user on 2026-12-09): what --allowedTools does not name is refused.
    if h == "claude" and role not in MODEL_ROLES:
        cmd = ["claude", "-p", prompt, "--output-format", "stream-json", "--verbose",
               "--tools", "Read,Write,Edit,Glob,Grep", "--restricted", "--strict-mcp-config",
               "--permission-mode", "acceptEdits", "--disable-slash-commands",
               "--no-session-persistence", "--permission-prompts", "none"] + \
              (["--model", model] if model else [])
    elif h == "claude":
        exact, prefixes = SHELL[lang]
        cmd = ["claude", "-p", prompt, "--output-format", "stream-json", "--verbose",
               "--tools", "Read,Write,Edit,Glob,Grep,Bash", "--strict-mcp-config",
               "--mcp-config", ".mcp.json", "--permission-mode", "dontAsk",
               "--allowedTools", "Read", "Write", "Edit", "Glob", "Grep",
               *[f"Bash({c})" for c in exact if c not in prefixes],
               *[f"Bash({c}:*)" for c in prefixes], *([] if rocq else ["mcp__lean-lsp__*"]),
               "--disable-slash-commands", "--no-session-persistence", "--permission-prompts", "none"]
    elif h == "copilot":
        copilot_session = str(uuid.uuid4())
        cmd = copilot_command(role, lang, prompt, model, copilot_session, bool(env.get(COPILOT_TOKEN)),
                              bool(bwrap) and copilot_lsp(role))
    else:
        cmd = ["opencode", "run", "--standalone", "--format", "json", "--auto"] + \
              (["-m", model] if model else []) + [prompt]
    transcript = os.path.abspath(f"{p.repro}/transcripts/{actor}.jsonl")
    # The wrapper writes the exit status into the stage; no path of the
    # project reaches the session's environment or its arguments.
    # In the sandbox the same command runs under bwrap; the wrapper stays
    # outside and still writes the exit status into the stage.
    fds = []
    if bwrap:
        prefix, fds = sandbox_command(bwrap, sb_args, sb_files)
        cmd = prefix + cmd
    wrapper = ["sh", "-c", '"$@" </dev/null; echo $? >.exit.tmp; mv .exit.tmp .exit', "sh"] + cmd
    with open(transcript, "wb") as out, open(transcript[:-len(".jsonl")] + ".err", "wb") as err:
        proc = subprocess.Popen(wrapper, cwd=stage, stdin=subprocess.DEVNULL, stdout=out,
                                stderr=err, start_new_session=True, env=env, pass_fds=fds)
    for fd in fds:
        os.close(fd)
    with open(launch_path(p, actor), "w") as f:
        f.write(f"actor: {actor}\nproduct: {PRODUCT[role]}\nstage: {stage}\npid: {proc.pid}\n"
                f"started: {now()}\npin: {commit}\nmodel: {model or 'default'}\n"
                + (f"model-limit: {limit}\n" if limit else "")
                + (f"model-fallback: {fallback}\n" if fallback else "")
                + f"harness: {h}\n" + (f"copilot-session: {copilot_session}\n" if h == "copilot" else "")
                + f"sources: {sources_sha}\ncandidate: {'yes' if candidate else 'no'}\n"
                + ("systems: yes\n" if systems else "")
                + (f"component: {comp}\n" if comp else "")
                + (f"systems-sha256: {systems_sha}\n" if systems_sha else "")
                + (f"identified-sha256: {ident_sha}\n" if ident_sha else "")
                + (f"depth-progress: {depth_progress}\n" if depth_progress else "")
                + (f"audit-route: {route_of}\n" if route_of else "")
                + (f"layer-sha256: {layer_sha}\n" if layer_sha else "")
                + f"outline-sha256: {inputs['outline']}\narchitecture-sha256: {inputs['architecture']}\n"
                f"staged-model: {staged_model}\nstaged-sha256: {staged_sha}\n"
                f"prompt-sha256: {hashlib.sha256(prompt.encode()).hexdigest()}\n"
                f"user-instructions: {user_sha}\n" + "".join(l + "\n" for l in user_record)
                + f"sandbox: {sb_state}\n" + "".join(l + "\n" for l in sb_record)
                + (f"model-language: rocq\nmodel-tool: {model_tool()}\n" if rocq else "")
                + f"credential: {credential_kinds(h, env, bool(bwrap))}\n"
                + "stage-sha256: " + hashlib.sha256("".join(l + "\n" for l in stage_lines).encode()).hexdigest()
                + "\n" + "".join(l + "\n" for l in stage_lines))
    print(actor)
    sys.exit(0)

def copilot_lsp(role):
    """True when a copilot session of the role has the lean-lsp server: a
    Lean model role, with lean-lsp-mcp installed (a Rocq one has no server,
    design/proove-with-rocq.md 4.5)."""
    return role in MODEL_ROLES and not rocq_role(role) and shutil.which("lean-lsp-mcp") is not None

def copilot_command(role, lang, prompt, model, session, token, lsp=False):
    """The copilot command of one session (design/copilot-code-blind.md
    3.4): the tools the model sees, and the rules of the permission engine,
    one rule a flag. A role without a shell has no shell tool and every
    command denied (decision D2). A model role may run the commands that
    start with a program of its shapes; Layer 5 checks the exact shape."""
    cmd = ["copilot", "-p", prompt] + COPILOT_BASE + ["--session-id", session]
    if role in MODEL_ROLES:
        exact, prefixes = SHELL[lang]
        cmd += [f"--available-tools={','.join([COPILOT_FILE_TOOLS, 'bash', *(COPILOT_LEAN_LSP if lsp else ())])}",
                "--allow-tool=write"]
        cmd += [f"--allow-tool=shell({w}:*)" for w in dict.fromkeys(c.split()[0] for c in exact + prefixes)]
        # Its `create` does not make a missing directory: `mkdir -p model/…`
        # (Layer 5 admits it for copilot only, under model/ and .tmp/).
        cmd.append("--allow-tool=shell(mkdir:*)")
        if lsp:
            # The server of the synthetic mcp-config.json (home_files).
            cmd.append("--allow-tool=lean-lsp")
        deny = ["url", "memory"]
    else:
        cmd += [f"--available-tools={COPILOT_FILE_TOOLS}", "--allow-tool=write"]
        deny = ["shell", "url", "memory"]
    cmd += [f"--deny-tool={d}" for d in deny]
    if token:
        cmd.append(f"--secret-env-vars={COPILOT_TOKEN}")
    return cmd + (["--model", model] if model else [])

def copilot_facts(transcript):
    """What a copilot transcript says of its run, for the launch record
    (decision D5): the CLI version, the last model, the premium requests.
    A value of another shape is left out."""
    version = model = premium = None
    try:
        with open(transcript, encoding="utf-8", errors="replace") as f:
            for line in f:
                try:
                    ev = json.loads(line)
                except ValueError:
                    continue
                if not isinstance(ev, dict):
                    continue
                d = ev.get("data") if isinstance(ev.get("data"), dict) else {}
                if ev.get("type") == "session.start" and isinstance(d.get("copilotVersion"), str):
                    version = d["copilotVersion"]
                elif ev.get("type") == "session.model_change" and isinstance(d.get("newModel"), str):
                    model = d["newModel"]
                elif ev.get("type") == "result" and isinstance(ev.get("usage"), dict):
                    premium = ev["usage"].get("premiumRequests")
    except OSError:
        return []
    out = []
    if version and re.fullmatch(r"[0-9A-Za-z.+-]{1,40}", version):
        out.append(f"harness-version: {version}")
    if model and re.fullmatch(r"[0-9A-Za-z._:/-]{1,80}", model):
        out.append(f"session-model: {model}")
    if isinstance(premium, (int, float)) and not isinstance(premium, bool) and 0 <= premium < 1e6:
        out.append(f"premium-requests: {premium:g}")
    return out

def model_tool():
    """The identity of the Rocq toolchain (bin/cc-model-check.sh --identity),
    or `unknown`: the line a launch record of a Rocq model role holds."""
    try:
        r = subprocess.run(["bin/cc-model-check.sh", "--identity"], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return "unknown"
    line = r.stdout.strip()
    return line if r.returncode == 0 and re.fullmatch(r"[ -~]{1,120}", line) else "unknown"

def alive(pid):
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    try:
        with open(f"/proc/{pid}/stat") as f:
            return f.read().split(")")[-1].split()[0] != "Z"
    except OSError:
        return True

def state(p, actor, rec):
    if "collected" in rec:
        return "ended"
    stage = rec.get("stage", "")
    if os.path.isfile(os.path.join(stage, ".exit")):
        return "ended"
    pid = int(rec.get("pid", "0") or 0)
    if not os.path.isdir(stage) or not pid or not alive(pid):
        # The session may have written .exit between the two tests.
        return "ended" if os.path.isfile(os.path.join(stage, ".exit")) else "dead"
    t = f"{p.repro}/transcripts/{actor}.jsonl"
    limit = float(os.environ.get("CC_ACTOR_DEAD_MINUTES", "60")) * 60
    last = os.path.getmtime(t) if os.path.exists(t) else os.path.getmtime(launch_path(p, actor))
    if time.time() - last > limit:
        try:
            os.killpg(pid, signal.SIGKILL)
        except OSError:
            pass
        # The group kill misses the double-forked pty daemon: end the whole
        # tree too (design/2026-12-17-fix.md §4).
        kill_session(rec, stage)
        return "dead"
    return "running"

def proc_cmdline(pid):
    """The argv of pid, or None (a kernel thread, gone, or unreadable)."""
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            raw = f.read()
    except OSError:
        return None
    return [os.fsdecode(a) for a in raw.rstrip(b"\x00").split(b"\x00")] if raw else None

def proc_cwd(pid):
    """The (resolved) working directory of pid, or None."""
    try:
        return os.path.realpath(os.readlink(f"/proc/{pid}/cwd"))
    except OSError:
        return None

def stage_of_path(path):
    """The `cc-stage.*` directory a path lives under, or None. The launcher
    makes its stages with tempfile.mkdtemp(prefix="cc-stage.") under TMPDIR,
    and the pty daemon of a session lives under <stage>/.tmp/."""
    if not path:
        return None
    parts = os.path.abspath(path).split(os.sep)
    for i, c in enumerate(parts):
        if c.startswith("cc-stage."):
            return os.sep.join(parts[:i + 1]) or os.sep
    return None

def is_opencode_session(args):
    """An `opencode run` session, or its `opencode-pty` daemon. The drone is
    matched by argv[0]; the daemon, which double-forks and can run through an
    interpreter (`/bin/sh <script> --runtime-dir …`), is matched by its
    `--runtime-dir` under a `cc-stage` (design/2026-12-17-fix.md §4)."""
    if not args:
        return False
    exe = os.path.basename(args[0])
    if exe == "opencode-pty" or (exe == "opencode" and "run" in args[1:]):
        return True
    for i, a in enumerate(args):
        if a == "--runtime-dir" and i + 1 < len(args):
            return stage_of_path(args[i + 1]) is not None
        if a.startswith("--runtime-dir="):
            return stage_of_path(a.split("=", 1)[1]) is not None
    return False

def process_stage(args, cwd):
    """The cc-stage a process belongs to: the `--runtime-dir` of an
    opencode-pty daemon (under <stage>/.tmp/), else its working directory."""
    runtime = None
    for i, a in enumerate(args or ()):
        if a == "--runtime-dir" and i + 1 < len(args):
            runtime = args[i + 1]
        elif a.startswith("--runtime-dir="):
            runtime = a.split("=", 1)[1]
    return stage_of_path(runtime) or stage_of_path(cwd)

def kill_pid(pid):
    try:
        os.kill(pid, signal.SIGKILL)
    except OSError:
        pass

def kill_session(rec, stage):
    """Kill what is left of an ended session: every process whose session id
    is the recorded pid and whose working directory is still in the stage, and
    the per-session `opencode-pty` daemon, which double-forks and so escapes
    the leader's process group: it is found by the `--runtime-dir` under the
    stage's .tmp/ (design/2026-12-17-fix.md §4). Both checks are positive, so
    a pid that was reused since is not touched."""
    try:
        sid = int(rec.get("pid", "0") or 0)
    except (ValueError, TypeError):
        sid = 0
    if not stage or not os.path.isdir("/proc"):
        return
    root = stage.rstrip("/")
    for n in os.listdir("/proc"):
        if not n.isdigit():
            continue
        try:
            with open(f"/proc/{n}/stat") as f:
                fields = f.read().rsplit(")", 1)[-1].split()
        except OSError:
            continue
        cwd = proc_cwd(n)
        args = proc_cmdline(n)
        by_sid = sid > 1 and len(fields) > 3 and fields[3] == str(sid) \
            and cwd is not None and (cwd + "/").startswith(root + "/")
        by_stage = args is not None and is_opencode_session(args) \
            and process_stage(args, cwd) == root
        if by_sid or by_stage:
            kill_pid(int(n))

def orphan_processes():
    """[(pid, command, stage)] of `opencode`/`opencode-pty` processes of a
    code-blind session of THIS launcher (a stage under its TMPDIR) whose stage
    is already gone: a campaign that died without collecting, or a stage
    removed by hand. Scoped to TMPDIR so one campaign never reaps another's
    sessions (two launchers under different TMPDIRs are independent)."""
    out = []
    if not os.path.isdir("/proc"):
        return out
    tmp = os.path.realpath(os.environ.get("TMPDIR") or "/tmp")
    for n in os.listdir("/proc"):
        if not n.isdigit() or int(n) == os.getpid():
            continue
        args = proc_cmdline(n)
        if not args or not is_opencode_session(args):
            continue
        st = process_stage(args, proc_cwd(n))
        if st and os.path.dirname(os.path.realpath(st)) == tmp and not os.path.isdir(st):
            out.append((int(n), " ".join(args)[:160], st))
    return out

def reap(quiet=False):
    """Kill the orphaned code-blind opencode processes. Returns what was
    killed; prints one line each unless `quiet` (start reaps silently)."""
    killed = []
    for pid, cmd, st in orphan_processes():
        kill_pid(pid)
        killed.append((pid, cmd, st))
        if not quiet:
            print(f"reaped pid {pid} (stage {st} is gone): {cmd}")
    if not quiet and not killed:
        print("nothing to reap")
    return killed

def status(args):
    if len(args) not in (2, 4) or (len(args) == 4 and args[2] != "--wait"):
        usage()
    actor, p = args[0], P(args[1])
    rec = read_launch(p, actor)
    if len(args) == 4 and not re.fullmatch(r"\d{1,7}", args[3]):
        usage()
    wait = int(args[3]) if len(args) == 4 else 0
    end = time.time() + wait
    s = state(p, actor, rec)
    while s == "running" and time.time() < end:
        time.sleep(min(5, max(0.1, end - time.time())))
        s = state(p, actor, rec)
    print(s)
    sys.exit(0)

def incident_count(p, product, kind, actor):
    """n of breach:<n> / dead:<n>: in a row for the product since the last
    session collected without incident or the last acknowledgement."""
    rows = barrier_rows(p)
    last = None
    for i, r in enumerate(rows):
        if r["file"] == product and r["sha256"] == "-" and re.match(rf"^{kind}:[12]$", r["approved_by"]):
            last = i
    if last is None:
        return 1
    inc = rows[last]
    for r in rows[last + 1:]:
        if r["file"] == product and r["origin"] == "human" and r["approved_by"].startswith("human:") \
                and r["actor"] == inc["actor"]:
            return 1
    inc_time = read_launch(p, inc["actor"]).get("collected", "") if os.path.isfile(launch_path(p, inc["actor"])) else ""
    for f in os.listdir(p.repro):
        m = re.match(r"^launch-(.+)\.txt$", f)
        if not m or m.group(1) == actor:
            continue
        rec = read_launch(p, m.group(1))
        c = rec.get("collected", "")
        if rec.get("product") == product and c and c.split()[0] > inc_time.split(" ")[0] \
                and c.split()[-1] in ("HELD", "UNVERIFIED"):
            return 1
    return min(int(inc["approved_by"].split(":")[1]) + 1, 2)

def collect(args):
    if len(args) != 2:
        usage()
    actor, p = args[0], P(args[1])
    rec = read_launch(p, actor)
    if "collected" in rec:
        print(rec["collected"].split()[-1])
        sys.exit(0)
    role = actor.rsplit("-", 1)[0]
    s = state(p, actor, rec)
    if s == "running":
        die(f"{actor} is still running")
    stage = rec.get("stage", "")
    if role not in ROLES or not stage:
        die(f"the launch record of {actor} names no role or no stage", 2)
    # An ended session may have left processes behind: nothing of its group
    # runs while the transcript is digested and the product copied.
    kill_session(rec, stage)
    # A full disk would leave a truncated log, or none, and the session
    # uncollectable (Pouch campaign, 2026-12-11): nothing is recorded, and
    # collect is run again once space is freed.
    need = int(os.environ.get("CC_ACTOR_MIN_FREE_MB", "64"))
    try:
        free = shutil.disk_usage(p.repro).free // (1 << 20)
    except OSError:
        free = need
    if free < need:
        die(f"only {free} MiB free where the records of {actor} are written ({p.repro}): "
            f"nothing is recorded; free space, then run collect again", 2)
    product = PRODUCT[role]
    inside = {"screener": "outline.json", "intent-author": "architecture.md",
              "model-author": "model", "model-auditor": "audit-body.md",
              "intent-reviewer": "review.md"}[role]
    args_ = ["--barrier-log", actor, stage, f"{p.repro}/transcripts/{actor}.jsonl", inside,
             "--format", rec.get("harness", "claude"), "--pin", rec.get("pin", "none")]
    if role in MODEL_ROLES and rec.get("model-language") == "rocq":
        # A Rocq model role: its shapes, and no server.
        args_ += ["--model-language", "rocq"]
    elif role in MODEL_ROLES:
        args_ += ["--mcp", "lean-lsp"]
    # Without the sandbox the log of a Lean role is never HELD (R-SANDBOX);
    # a launch record without the line is one of a session that had none.
    args_ += ["--sandbox", "yes" if rec.get("sandbox") == "yes" else "no"]
    r = lint(*args_)
    log = r.stdout
    failed = r.returncode != 0 or not re.search(r"(?m)^result: (HELD|UNVERIFIED|NOT-HELD)$", log)
    if failed:
        # No log could be computed. The session is not left uncollected (its
        # role could never be started again) and its product is not used: it
        # is recorded as DEAD, with what the launcher itself knows.
        print(f"cc-actor: bin/cc-lint.sh --barrier-log failed for {actor} (exit {r.returncode}); "
              f"the session is recorded as DEAD and its product is not used\n{r.stderr.strip()[-2000:]}",
              file=sys.stderr)
        t = f"{p.repro}/transcripts/{actor}.jsonl"
        log = (f"actor: {actor}\nstage: {stage}\npin: {rec.get('pin', 'none')}\n"
               f"transcript-sha256: {sha_file(t) if os.path.isfile(t) else 'none'}\n"
               f"tool-calls: 0\nsandbox: {'yes' if rec.get('sandbox') == 'yes' else 'no'}\nresult: DEAD\n")
    dead = "barrier-log-failed" if failed else None
    if not failed and re.search(r"(?m)^cap: R-SANDBOX$", log):
        print(f"cc-actor: {actor} ran without the sandbox: R-SANDBOX: a Lean role ran without the "
              "sandbox, so its log is UNVERIFIED at best", file=sys.stderr)
    # What start staged for the session to read, hashed again: the launch
    # record holds the digests taken at start, and the stage was writable
    # since. A difference means the session may have read something else.
    changed = []
    if not failed and os.path.isdir(stage) and "stage-sha256" in rec:
        # Every line of the record, not the first of a key.
        lines = [l.rstrip("\n") for l in open(launch_path(p, actor), encoding="utf-8")
                 if l.startswith("staged-file: ")]
        staged = {}
        for l in lines:
            m = re.match(r"^staged-file: (\S+)  (.+)$", l)
            if m:
                staged[m.group(2)] = m.group(1)
        if hashlib.sha256("".join(l + "\n" for l in lines).encode()).hexdigest() != rec["stage-sha256"] \
                or len(staged) != len(lines):
            # The list itself is not the one start wrote: nothing to compare with.
            changed = ["launch-record"]
        else:
            changed = stage_changes(role, stage, staged)
            if len(changed) > 20:
                changed = changed[:20] + [f"(+{len(changed) - 20})"]
    elif not failed and os.path.isdir(stage):
        # A record written before start listed the stage: the five digests
        # it holds are all there is to compare.
        seen = parse_log_text(log)
        for key, name, roles in (("outline-sha256", "outline.json", ROLES[:1] + MODEL_ROLES),
                                 ("architecture-sha256", "architecture.md", MODEL_ROLES)):
            f = os.path.join(stage, name)
            if role in roles and rec.get(key, "-") != "-" and \
                    (sha_file(f) if os.path.isfile(f) else "-") != rec[key]:
                changed.append(name)
        for key, name in (("staged-sha256", ".refs-and-skill"), ("prompt-sha256", ".prompt.md")):
            if key in rec and seen.get(key) != rec[key]:
                changed.append(name)
    if changed:
        print(f"cc-actor: the stage of {actor} changed after start ({', '.join(changed)}): "
              "the session is not attested", file=sys.stderr)
        log = re.sub(r"(?m)^result: HELD$", "result: UNVERIFIED", log)
    try:
        code = int(open(os.path.join(stage, ".exit")).read().strip())
    except (OSError, ValueError):
        code = None
    made = os.path.exists(os.path.join(stage, "answer.md" if role == "screener" else inside))
    if role == "model-author" and made:
        # A staged model that the session did not change is its input, not a product.
        made = sha_dir(os.path.join(stage, inside)) != rec.get("staged-model", "-")
    # A breach found in the transcript stays a breach. Otherwise a session
    # that died, or that exited non-zero without leaving its product (the
    # harness did not start, the account was refused), is DEAD.
    breach = re.search(r"(?m)^result: NOT-HELD$", log) is not None
    # The harness ran out of disk (its stderr says so): the transcript, or
    # the product, may be cut short, so the session is DEAD whatever the
    # transcript shows, and its product is not used.
    try:
        with open(f"{p.repro}/transcripts/{actor}.err", encoding="utf-8", errors="replace") as f:
            err = f.read()[-20000:]
    except OSError:
        err = ""
    full = re.search(r"ENOSPC|No space left on device|disk is full", err) is not None
    if not failed and not breach and full:
        log = re.sub(r"(?m)^result: .*$", "result: DEAD", log)
        dead = "disk-full"
        print(f"cc-actor: {actor} ran out of disk space (its stderr says ENOSPC): its transcript and "
              "product may be cut short, so it is recorded as DEAD and its product is not used. "
              "Free space before the next start", file=sys.stderr)
    elif not failed and not breach and (s == "dead" or (code not in (None, 0) and not made)):
        log = re.sub(r"(?m)^result: .*$", "result: DEAD", log)
        # Why: the API error the harness's final event names (the log's
        # `api-error:` line), else what the launcher itself saw.
        api = parse_log_text(log).get("api-error", "")
        if re.fullmatch(r"[a-z0-9_]{1,40}", api):
            dead = f"api_error {api}"
            print(f"cc-actor: {actor} ended with the API error {api} and left no product: a credential "
                  "or quota problem of the harness account, not a barrier incident. It is still "
                  "counted: two dead sessions in a row hold the campaign", file=sys.stderr)
        else:
            dead = "no-exit-status" if s == "dead" else f"exit {code} no-product"
    if dead:
        log = re.sub(r"(?m)^result: DEAD$", f"dead: {dead}\nresult: DEAD", log)
    # Written whole or not at all: a full disk leaves no truncated log.
    out = f"{p.repro}/barrier-log-{actor}.txt"
    try:
        with open(out + ".tmp", "w") as f:
            f.write(log)
            f.flush()
            os.fsync(f.fileno())
        os.replace(out + ".tmp", out)
    except OSError as e:
        try:
            os.unlink(out + ".tmp")
        except OSError:
            pass
        die(f"cannot write the barrier log of {actor} ({e.strerror}): nothing is recorded; "
            "free space, then run collect again", 2)
    result = re.search(r"(?m)^result: (\S+)$", log).group(1)
    date = today()
    extra_laid = []
    if role in MODEL_ROLES:
        # §5g: advance the per-role stall counter (the same outcome in a row).
        key_ = stall_key(role, result, made, dead, stage, inside)
        if role == "model-author" and result not in ("NOT-HELD", "DEAD") and made and \
                layer_refused(p, rec, os.path.join(stage, inside)):
            # Two refusals in a row are a stall whatever each product held.
            key_ = "refused:system-layer-changed"
        update_stall(p, role, key_)
    if role in ADVISORY_ROLES:
        # An intent review is advice for the person who approves the
        # architecture. It appends no row of the barrier file: it approves
        # nothing, and a review that is dead or a breach is not usable and
        # nothing more (no incident, no count, no hold). Its result is in
        # its barrier log and its launch record.
        src = os.path.join(stage, inside)
        if result in ("NOT-HELD", "DEAD"):
            print(f"cc-actor: {actor} is {result}: its review is not used. This is not an incident "
                  "of the barrier and holds nothing: a person may approve the architecture without "
                  "a review", file=sys.stderr)
        elif os.path.isfile(src):
            shutil.copyfile(src, f"{p.repro}/intent-review-{actor}.md")
        else:
            print(f"cc-actor: {actor} left no product ({inside}): there is no review to read",
                  file=sys.stderr)
    elif result in ("NOT-HELD", "DEAD"):
        kind = "breach" if result == "NOT-HELD" else "dead"
        n = incident_count(p, product, kind, actor)
        append_row(p, product, "-", "-", "-", actor, f"{kind}:{n}", date)
    else:
        src = os.path.join(stage, inside)
        if role == "screener":
            ans = os.path.join(stage, "answer.md")
            first = ""
            if os.path.isfile(ans):
                shutil.copyfile(ans, f"{p.repro}/answer-{actor}.md")
                first = open(ans, encoding="utf-8", errors="replace").readline().strip().lower()
            judged = sha_file(src) if os.path.isfile(src) else "-"
            if judged != "-":
                if first == "accepted":
                    append_row(p, "outline", judged, "code", "-", actor, "screener", date)
                else:
                    # No answer.md, or a first line that is neither verdict:
                    # counted as a rejection (barrier.md, collect step 3).
                    if first != "rejected":
                        print(f"cc-actor: {actor} left no usable answer.md: counted as rejected",
                              file=sys.stderr)
                    rows = [x for x in barrier_rows(p) if x["file"] == "outline"]
                    k = 0
                    for x in reversed(rows):
                        if x["approved_by"].startswith("rejected:"):
                            k = int(x["approved_by"].split(":")[1])
                            break
                        if x["approved_by"] == "screener" or x["approved_by"].startswith("human:"):
                            break
                    append_row(p, "outline", judged, "code", "-", actor, f"rejected:{min(k + 1, 3)}", date)
        if role != "screener" and not made:
            print(f"cc-actor: {actor} left no product ({inside}): nothing is copied out and no "
                  "row is appended", file=sys.stderr)
        if role == "screener":
            pass
        elif role == "intent-author":
            if os.path.isfile(src):
                dst = f"{p.prefix}-architecture.next.md"
                shutil.copyfile(src, dst)
                append_row(p, "architecture", sha_file(dst), "documentation",
                           rec.get("sources", "-"), actor, "-", date)
        elif role == "model-author" and rec.get("systems") == "yes":
            # A system session's product is laid over .next, the other files
            # kept (§3.4): its record gets the digest of its system layer and
            # that of .next as laid.
            if os.path.isdir(src) and made:
                # The base: a .next that a collected session produced or laid,
                # else nothing. A .next of another origin (written by hand) is
                # moved aside and none of it is laid upon (review 1, finding 1).
                base = None
                if os.path.isdir(p.next):
                    d_ = sha_dir(p.next)
                    if logged_product(p, ("model-author",), d_) or laid_product(p, d_):
                        base = p.next
                    else:
                        aside = f"{p.next}.untrusted-{actor}"
                        shutil.rmtree(aside, ignore_errors=True)
                        os.replace(p.next, aside)
                        # In the launch record too (review 2, finding 6).
                        extra_laid.append(f"moved-aside: {aside} {d_}")
                        print(f"cc-actor: {p.next}/ is not the product of a collected model author: moved to "
                              f"{aside}/, and the product of {actor} is laid on nothing", file=sys.stderr)
                tmp_ = tempfile.mkdtemp(prefix="cc-laid.", dir=os.path.dirname(os.path.abspath(p.next)))
                try:
                    prod, new = os.path.join(tmp_, "product"), os.path.join(tmp_, "next")
                    copy_tree(src, prod)
                    if base:
                        # The contract layer and the files of the base are kept;
                        # its system layer is replaced by the product's.
                        copy_tree(base, new)
                        for rel in dl_system_layer(new, p.fmt):
                            os.remove(os.path.join(new, rel))
                    else:
                        os.makedirs(new)
                    skipped, layer = [], set(dl_system_layer(prod, p.fmt))
                    for rel in dl_files(prod):
                        if dl_contract_file(prod, rel) or rel == "README.md":
                            # A file of the contract layer (the README grades the
                            # contracts; RELIES.tsv in depth format 2) is never
                            # written by a system session.
                            skipped.append(rel)
                            continue
                        out = os.path.join(new, rel)
                        os.makedirs(os.path.dirname(out), exist_ok=True)
                        shutil.copyfile(os.path.join(prod, rel), out)
                        # In depth format 2 ABSTRACTIONS.tsv and IDEALIZATIONS.md
                        # are of the layer and keep their `laid-file:` lines
                        # (design/better-formal-model-for-cc-6.md §5.8).
                        if rel not in layer or rel in ("ABSTRACTIONS.tsv", "IDEALIZATIONS.md"):
                            sha_ = sha_file(out)
                            extra_laid.append(f"laid-file: {sha_}  {rel}")
                            # The bytes, for a later system stage (review 2,
                            # finding 12): a contract session may change the file.
                            os.makedirs(os.path.dirname(laid_bytes_path(p, sha_)), exist_ok=True)
                            shutil.copyfile(out, laid_bytes_path(p, sha_))
                    # The old .next is renamed aside before the new one takes
                    # its place, so an interrupt loses neither (review 2, nit).
                    old_ = os.path.join(tmp_, "old")
                    if os.path.isdir(p.next):
                        os.replace(p.next, old_)
                    os.replace(new, p.next)
                finally:
                    shutil.rmtree(tmp_, ignore_errors=True)
                if skipped:
                    print(f"cc-actor: {actor} wrote {len(skipped)} file(s) of the contract layer "
                          f"({', '.join(skipped[:5])}): not laid over {p.next}/", file=sys.stderr)
                extra_laid += [f"systems-sha256: {dl_systems_digest(p.next, p.fmt)}", f"laid-sha256: {sha_dir(p.next)}"]
        elif role == "model-author":
            if made and layer_refused(p, rec, src):
                # A contract session was given an audited system layer and
                # changed it (edited, removed or added a file of it, such as a
                # <Root>/Contracts.lean beside <Root>/Contracts/): its product
                # would fail C-D0 and leave only a new system session or a
                # rebuild. It is not laid; .next keeps the audited layer.
                changed_ = layer_changes(p, actor, src, p.fmt)
                aside = f"{p.next}.refused-{actor}"
                shutil.rmtree(aside, ignore_errors=True)
                copy_tree(src, aside)
                extra_laid.append(f"refused: system-layer-changed {' '.join(changed_) or '-'}")
                print(f"cc-actor: {actor} changed the system layer it was given "
                      f"({', '.join(changed_[:5]) or 'its digest'}): a contract session writes the contract "
                      f"layer only, so its product is not laid over {p.next}/ (kept in {aside}/ for reading); "
                      f"{p.next}/ is unchanged. Start model-author {p.prefix} again", file=sys.stderr)
            elif os.path.isdir(src) and made:
                if os.path.isdir(p.next):
                    shutil.rmtree(p.next)
                copy_tree(src, p.next)
        else:
            if os.path.isfile(src):
                shutil.copyfile(src, f"{p.repro}/audit-body-{actor}.md")
                if role == "model-auditor" and rec.get("systems") != "yes" and \
                        re.fullmatch(r"[0-9a-f]{64}", rec.get("layer-sha256", "")) and os.path.isdir(p.next):
                    # For the coordinator (review 5, finding 3): the `layer`
                    # lines the route will stage, and why the others are not.
                    body_ = open(src, encoding="utf-8", errors="replace").read()
                    valid_, rejected_ = layer_findings(p, body_, p.next)
                    print(f"cc-actor: {actor}: layer-lines: {len(valid_)} valid", file=sys.stderr)
                    for l_, why_ in rejected_:
                        print(f"cc-actor: {actor}: layer line not read: {l_!r}: {why_}", file=sys.stderr)
                    if body_.split("\n", 1)[0].strip() == "Auditor: FAIL" and not valid_:
                        print(f"cc-actor: {actor}: a FAIL with no valid `layer` line opens no audit route: a "
                              f"finding about the system layer is answered by start model-auditor {p.prefix} "
                              f"again, one about a contract by the contract session", file=sys.stderr)
    shutil.rmtree(stage, ignore_errors=True)
    extra = copilot_facts(f"{p.repro}/transcripts/{actor}.jsonl") if rec.get("harness") == "copilot" else []
    sid = rec.get("copilot-session", "")
    if rec.get("harness") == "copilot" and rec.get("sandbox") != "yes" and \
            re.fullmatch(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}", sid):
        # Without the sandbox the session was kept in the user's COPILOT_HOME,
        # where a later session could read it (design/copilot-code-blind.md B6).
        shutil.rmtree(os.path.join(os.environ.get("HOME", "/nonexistent"), ".copilot/session-state", sid),
                      ignore_errors=True)
    with open(launch_path(p, actor), "a") as f:
        f.writelines(l + "\n" for l in extra + extra_laid)
        if changed:
            f.write(f"stage-changed: {' '.join(changed)}\n")
        if dead and result == "DEAD":
            f.write(f"dead: {dead}\n")
        f.write(f"collected: {now()} {result}\n")
    print(result)
    sys.exit(0)

def reap_command(args):
    """`reap`: report and kill the orphaned code-blind sessions of a campaign
    that no longer has its stage (design/2026-12-17-fix.md §4)."""
    if args:
        usage()
    reap()
    sys.exit(0)

# --- f3_loader: the same text in bin/cc-lint.sh, bin/cc-actor.sh,
# bin/cc-model-check.sh and, inside a heredoc, the human approval scribe
# (tests/test_depth3.py test_loader_one_text compares the four copies).
# Depth format 3 of the cc driver keeps its code out of these scripts: it is
# in bin/cc_f3*.py, which only a project generated with
# `auto-wp.py --depth-format 3` holds (templates/depth3/). This block decides,
# before any mode runs, whether that code is loaded:
# - the format is read at the skill pin (the oldest commit that holds
#   config/skills/cleanroom-sl/SKILL.md), as depth_format reads it;
# - at a pinned format of 3 the module is read at the pin and run in a fresh
#   namespace; each hook is handed one interface object (the names of
#   F3_API_NAMES, those of F3_API_LINT, the pin, pin_text, f3_import). That the module uses nothing
#   else of the base program is checked by a test (tests/test_depth3.py
#   test_api): a lint of awp's own code, not a boundary. A module in the work
#   tree that differs from the pin's is refused;
# - when the history shows a sign of format 3, the skill pin must be the one
#   root commit, so that a history forged by a merge cannot move the pin to a
#   format of 2 (`pin-moved`); a rewrite that leaves one root is for the
#   bench's record of the generation commit to find;
# - at any other pinned format nothing is loaded, and a bin/cc_f3*.py in the
#   work tree is refused;
# - when the pin cannot be read, a project that shows any sign of format 3 (a
#   marker above 2, the revision marker, a bin/cc_f3*.py, in the work tree or
#   at HEAD) is refused as unverifiable; a project of format 1 or 2 shows
#   none and runs as before.
# Every refusal prints `format-3: <word> (<detail>)` on both streams and
# exits 1, in every mode. Run from the project root.
F3_MARKER = "config/skills/cleanroom-sl/references/depth-format"
F3_REVISION = "config/skills/cleanroom-sl/references/depth-format-3-revision"
F3_MODULE = "bin/cc_f3.py"
F3_KNOWN = 3
F3_API_NAMES = ("depth_format", "die")
# Names only bin/cc-lint.sh defines: in the other scripts each is a stand-in
# that refuses with api-missing when a module calls it.
F3_API_LINT = ("Baseline", "Campaign", "compute_sources", "Intent")

def f3_load():
    """(module or None, (word, detail) or None)."""
    import os as os_, re as re_, subprocess as sp_, sys as sys_, types as types_
    def run(*args):
        try:
            r = sp_.run(["git", "--no-replace-objects", "--no-optional-locks", *args],
                        capture_output=True, stdin=sp_.DEVNULL)
        except OSError:
            return None
        return r.stdout if r.returncode == 0 else None
    def text(b):
        return None if b is None else b.decode("utf-8", "replace").strip()
    def fmt_of(t):
        return int(t) if t is not None and re_.fullmatch(r"[1-9][0-9]{0,3}", t) else None
    def local_modules(d):
        b = os_.path.join(d, "bin")
        try:
            names = os_.listdir(b)
        except OSError:
            return []
        return sorted(os_.path.join("bin", n) for n in names if n.startswith("cc_f3"))
    top = text(run("rev-parse", "--show-toplevel"))
    where = pin = None
    if top is None or os_.path.realpath(top) != os_.path.realpath("."):
        where = "no repository" if top is None else "not the top of the repository"
    elif text(run("rev-parse", "--is-shallow-repository")) != "false":
        where = "shallow repository"
    else:
        pins = [x for x in (text(run("log", "--diff-filter=A", "--format=%H", "--",
                                     "config/skills/cleanroom-sl/SKILL.md")) or "").split("\n") if x.strip()]
        if pins:
            pin = pins[-1]
        else:
            where = "no skill pin"
    if pin is None:
        signs = []
        for d in dict.fromkeys(x for x in (".", top) if x):
            try:
                with open(os_.path.join(d, F3_MARKER), encoding="utf-8") as f:
                    if (fmt_of(f.read().strip()) or 0) > 2:
                        signs.append(os_.path.join(d, F3_MARKER))
            except OSError:
                pass
            if os_.path.exists(os_.path.join(d, F3_REVISION)):
                signs.append(os_.path.join(d, F3_REVISION))
            signs += [os_.path.join(d, m) for m in local_modules(d)]
        if top is not None:
            if (fmt_of(text(run("show", f"HEAD:./{F3_MARKER}"))) or 0) > 2:
                signs.append(f"HEAD:{F3_MARKER}")
            if run("cat-file", "-e", f"HEAD:./{F3_REVISION}") is not None:
                signs.append(f"HEAD:{F3_REVISION}")
            signs += [f"HEAD:{n}" for n in (text(run("ls-tree", "--name-only", "HEAD", "./bin/")) or "").split("\n")
                      if re_.fullmatch(r"(.*/)?cc_f3[^/]*", n)]
        if signs:
            return None, ("unverifiable", f"{where}: {signs[0]}; format 3 is read at the skill pin of a full "
                                          "clone, from the project root (`git fetch --unshallow`)")
        return None, None
    if run("log", "-1", "--full-history", "--format=%H", "--", F3_REVISION, F3_MODULE) not in (None, b""):
        roots = (text(run("rev-list", "--max-parents=0", "HEAD")) or "").split()
        if roots != [pin]:
            return None, ("pin-moved", f"the history holds format 3, and the skill pin {pin[:12]} is not its one "
                                       f"root commit ({len(roots)} root commits): the pin cannot be trusted")
    fmt = fmt_of(text(run("show", f"{pin}:{F3_MARKER}")))
    if fmt is not None and fmt > F3_KNOWN:
        return None, ("format-unsupported", f"the pin {pin[:12]} gives depth format {fmt}; these scripts know "
                                            f"the formats up to {F3_KNOWN}")
    local = local_modules(".")
    if fmt != 3:
        if local:
            return None, ("unexpected-module", f"{local[0]}: the pin {pin[:12]} is not of depth format 3, and no "
                                               "generator writes that file here")
        return None, None
    def pin_blob(path):
        return run("show", f"{pin}:{path}")
    blob = pin_blob(F3_MODULE)
    if blob is None:
        return None, ("module-missing", f"the pin {pin[:12]} is of depth format 3 and holds no {F3_MODULE}")
    for path in local:
        if not os_.path.isfile(path) or os_.path.islink(path):
            return None, ("module-changed", f"{path} is not a regular file")
        with open(path, "rb") as f:
            if f.read() != pin_blob(path):
                return None, ("module-changed", f"{path} differs from the pin {pin[:12]}; restore it with "
                                                f"`git checkout {pin[:12]} -- {path}`")
    # The module imports the standard library only, never a file of the
    # project: the project root leaves the search path first.
    while sys_.path and sys_.path[0] in ("", ".", os_.getcwd()):
        del sys_.path[0]
    def pin_text(path):
        return text(pin_blob(path))
    def f3_import(name):
        if not re_.fullmatch(r"cc_f3_[a-z0-9_]+", name):
            raise ValueError(name)
        b = pin_blob(f"bin/{name}.py")
        if b is None:
            raise ImportError(f"the pin {pin[:12]} holds no bin/{name}.py")
        ns_ = {"__name__": name, "__builtins__": __builtins__}
        exec(compile(b.decode("utf-8"), f"{pin[:12]}:bin/{name}.py", "exec"), ns_)
        return types_.SimpleNamespace(**{k: v for k, v in ns_.items() if not k.startswith("__")})
    ns = {"__name__": "cc_f3", "__builtins__": __builtins__}
    exec(compile(blob.decode("utf-8"), f"{pin[:12]}:{F3_MODULE}", "exec"), ns)
    module = types_.SimpleNamespace(**{k: v for k, v in ns.items() if not k.startswith("__")})
    g = globals()
    missing = [n for n in F3_API_NAMES if n not in g]
    if missing and g.get("F3_HOOKLESS") is not True:
        return None, ("api-missing", f"this script defines no {', '.join(missing)}, which the interface of the "
                                     "format-3 module names")
    def absent(name):
        def call(*args, **kwargs):
            sys_.stdout.write(f"format-3: api-missing (this script defines no {name})\n")
            sys_.stderr.write(f"format-3: api-missing (this script defines no {name})\n")
            sys_.exit(1)
        return call
    module.api = types_.SimpleNamespace(pin=pin, pin_text=pin_text, f3_import=f3_import,
                                        **{n: g[n] for n in F3_API_NAMES if n in g},
                                        **{n: g.get(n) or absent(n) for n in F3_API_LINT})
    return module, None

F3, F3_REFUSAL = f3_load()
F3_API = F3.api if F3 is not None else None
if F3_REFUSAL is not None:
    print(f"format-3: {F3_REFUSAL[0]} ({F3_REFUSAL[1]})")
    sys.stderr.write(f"format-3: {F3_REFUSAL[0]} ({F3_REFUSAL[1]})\n")
    sys.exit(1)
# --- end of f3_loader
argv = sys.argv[1:]
if not argv:
    usage()
cmd, rest = argv[0], argv[1:]
if not os.path.isfile(LINT_PATH):
    die("run from the project root (bin/cc-lint.sh not found)", 2)
{"start": start, "status": status, "collect": collect, "sandbox": sandbox_probe,
 "reap": reap_command}.get(cmd, lambda a: usage())(rest)
PYACTOR
