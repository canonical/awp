#!/usr/bin/env python3
"""auto-wp: bootstrap a formal-verification project for C (Frama-C/WP) or Rust (Creusot).

Usage: ./auto-wp.py [-h] [--c|--rust] [--driver rmf|fips|cc] [--level 1|2|3|4]
                   [--model-language lean|rocq] [--depth-format 2|3]
                   [--corpus-seed CLASS=URL ...] [--target-public] [--corpus-age DAYS]
                   [--harness claude|opencode|copilot|agy|none]
                   [--provers all|no-alt-ergo]
                   [--local-inference|--no-local-inference] [--no-byobu]
                   [<directory-name>]

Missing language, harness and directory are asked interactively when both
stdin and stderr are terminals. Scripts must supply all three explicitly.

Under --harness opencode, local inference is asked for too when neither
--local-inference nor --no-local-inference was given and both streams are
terminals; it defaults to off, so scripts keep the previous behavior.

The generated project works with Claude Code, OpenCode and Google Antigravity
CLI (agy): all find the same skills and commands through the links of §3.3.
See design/auto-wp.md.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

VERSION = "0.12.0"
TEMPLATES = Path(__file__).resolve().parent / "templates"
# The FIPS 140-3 corpus (design/fips-corpus-spec.md): MANIFEST.tsv is committed;
# the PDFs, their text and the checklist are local copies (specs/README.md).
SPECS = Path(__file__).resolve().parent / "specs"
# The CC:2022 corpus (cc driver spec 4): MANIFEST.tsv is committed;
# the PDFs and their text are local copies (cc-specs/README.md).
CC_SPECS = Path(__file__).resolve().parent / "cc-specs"
# The committed files of cc-specs/ that a project gets, besides text/.
CC_SPECS_FILES = ("MANIFEST.tsv", "README.md", "import-cc-specs.py", ".gitignore")
LANGUAGES = {"c": "C (Frama-C/WP)", "rust": "Rust (Creusot)"}
# The campaign driver (§2 of design/fips-skill-spec.md): each driver installs its
# own campaign command and the other's is left out; everything else (both
# skills, both linters) is installed whatever the driver. The fips driver also
# installs the corpus, specs/ (design/fips-corpus-spec.md). The cc driver
# (cc driver spec) is a C driver: it installs /cc, the corpus
# cc-specs/ and, in a repository it creates, the push guard.
DRIVERS = ["rmf", "fips", "cc"]
HARNESSES = ["claude", "opencode", "copilot", "agy", "none"]
DRIVER_COMMANDS = {"rmf": "rmf.md", "fips": "fips.md", "cc": "cc.md"}
# The harness that can be pointed at a local inference server: its generated
# `opencode.json` names a local OpenAI-compatible provider instead of a cloud
# one (templates/common/harness/opencode-local-inference.sh).
LOCAL_INFERENCE_HARNESS = "opencode"
# Harnesses whose CLI can register an MCP server, so the mounted SDKs' servers
# are wired up at launch (templates/common/harness/mcp-register.sh). Copilot is
# included: `--disable-builtin-mcps` in its launch line disables the BUILT-IN
# servers -- the github one, a write path to GitHub with the signed-in
# credential -- and leaves a locally registered server loading.
MCP_HARNESSES = ("claude", "opencode", "copilot", "agy")
# The harnesses under which bin/cc-actor.sh starts the code-blind sessions
# of the cc driver; it refuses the others with no-fresh-context.
CC_FRESH_HARNESSES = ("claude", "opencode", "copilot")
# One line, the local LLM host's address. The workshop hook reads it from the
# project directory as well as the container's home, because the home does not
# exist before the first launch; copying the host's own copy into the project
# means the first launch finds it instead of skipping.
INFERENCE_IP_FILE = ".local-llm-machine-ip.txt"
# Recreates `setup-project` when `--no-byobu` has removed it but a harness
# snippet still belongs there (§3.7.5). Workshop runs this hook after mounting
# the project, as the workshop user; the template's own copy carries no
# shebang, so neither does this.
SETUP_PROJECT_HEADER = (
    "# Written by auto-wp.py. Runs as the workshop user after the project is\n"
    "# mounted, which is what the snippet below needs; --no-byobu removed this\n"
    "# hook's byobu configuration.\n\n"
)

# Links created in the project: (path relative to the project, link target).
# The first two harnesses are wired the same way: `config/` holds the skills
# and commands once, and each harness's directories link to it. `.agents`
# stays for the harnesses that look there (§3.3).
LINKS = [
    (".agents", "config"),
    (".claude/skills", "../config/skills"),
    (".claude/commands", "../config/commands"),
    (".opencode/skills", "../config/skills"),
    (".opencode/commands", "../config/commands"),
]
# Paths that must not exist before the run (§3.1 item 3).
RESERVED = ["config", ".agents", ".claude/skills", ".claude/commands",
            ".opencode/skills", ".opencode/commands",
            ".workshop/autowp.yaml", ".workshop/autowp-packages"]
# Directories that may pre-exist and are then reused (§3.1 item 3, §3.7.4).
REUSED_DIRS = [".claude", ".opencode", ".workshop"]
# The workshop definition written in .workshop/ (§3.7).
# Never copied into a generated project: editor backups, and the byproducts
# of running a template's own Python in place. `tools/bin/` and a skill's
# `scripts/` both hold Python, so a stray __pycache__ there would otherwise
# be installed into every project generated afterwards.
IGNORED_COPIES = ("*~", "__pycache__", "*.pyc", "*.pyo")

WORKSHOP_NAME = "autowp"
# --provers (4.2.3): which provers the tools and skills of the project use.
# `all` is what every project used before the option. `no-alt-ergo` leaves
# Alt-Ergo out; it is a configuration choice with a descriptive name, makes
# no legal claim and removes nothing from the SDK.
PROVER_SETS = ["all", "no-alt-ergo"]
# The prover list of a C project, the `provers` key of config/auto-wp.json:
# the one place the list is written, read by bin/framac-provers.sh and,
# through it, by every bin/framac-*.sh script. A project without the key
# (generated before 0.12.0) gets alt-ergo,z3 from the script. Coq and CVC5
# are in the SDK and are WP provers. A Rust project has no list: Creusot's
# provers are in each crate's why3find.json, which `cargo creusot new`
# writes during the campaign; its skills read `prover_set` and edit that file.
C_PROVERS = {"all": "alt-ergo,z3", "no-alt-ergo": "z3,cvc5,coq"}
# --model-language (design/proove-with-rocq.md 2): the language of the
# code-blind model of the cc driver, the `model_language` key of
# config/auto-wp.json, written under cc only. A cc project without the key
# (generated before the option) has a Lean model. The scripts and the
# skills read the key; no template is copied conditionally.
MODEL_LANGUAGES = ["lean", "rocq"]
# --depth-format: the depth format of a cc project, the integer of
# config/skills/cleanroom-sl/references/depth-format at its skill pin
# (templates/common/skills/cleanroom-sl/references/barrier.md, *The depth
# format*). The base templates are format 2 and a format-2 project is
# generated from them alone. Format 3 is the overlay templates/depth3/ (its
# markers, its code bin/cc_f3*.py, and forks of some base texts), laid over
# the copied base by `--depth-format 3` only (lay_overlay). Format 3 is built
# over several changes: while it is, the default is 2, and a format-3
# campaign starts no code-blind session its pinned revision is not ready for.
# Decided 2027-01-01: new cc projects are of format 3 unless the flag asks
# for format 2; the default flips here, in its own change, once format 3 is
# complete. A project already generated keeps its format.
DEPTH_FORMATS = [2, 3]
DEFAULT_DEPTH_FORMAT = 2
DEPTH3 = TEMPLATES / "depth3"
# Where each top-level directory of a layer goes in the project.
OVERLAY_DEST = {"skills": Path("config/skills"), "commands": Path("config/commands"), "tools": Path(".")}
# A fork file `<name>.f3.md` of the overlay changes the base file `<name>`:
# its blocks, each headed by a directive line, are laid into the base text.
FORK_SUFFIX = ".f3.md"
FORK_DIRECTIVE = re.compile(r"<!-- f3: (replace|after|after-row): (.+?) -->")


def md_headings(lines):
    """[(index, level)] of the Markdown headings of lines, outside code fences."""
    out, fence = [], False
    for i, line in enumerate(lines):
        if line.startswith("```"):
            fence = not fence
        elif not fence:
            m = re.match(r"(#{1,6}) ", line)
            if m:
                out.append((i, len(m.group(1))))
    return out


def md_section(lines, heading):
    """(start, end) of the section headed by the exact line heading: from the
    heading to the next heading of the same or a higher level. ValueError
    unless the heading occurs exactly once."""
    heads = md_headings(lines)
    found = [(i, lv) for i, lv in heads if lines[i] == heading]
    if len(found) != 1:
        raise ValueError(f"heading {heading!r} occurs {len(found)} times")
    start, level = found[0]
    end = next((i for i, lv in heads if i > start and lv <= level), len(lines))
    return start, end


def fork_blocks(fork_text):
    """[(kind, anchor, lines)] of a fork file."""
    blocks: list[tuple[str, str, list[str]]] = []
    for line in fork_text.split("\n"):
        m = FORK_DIRECTIVE.fullmatch(line)
        if m:
            blocks.append((m.group(1), m.group(2), []))
        elif blocks:
            blocks[-1][2].append(line)
        elif line.strip():
            raise ValueError("a fork file starts with a directive line")
    for _, _, body in blocks:
        while body and not body[-1].strip():
            body.pop()
        while body and not body[0].strip():
            body.pop(0)
    return blocks


def fork_anchor(lines, kind, anchor):
    """(start, end, row): the section an anchor names and, for after-row, the
    index of the one row of its table whose line starts with the prefix."""
    heading, _, prefix = anchor.partition(" | ") if kind == "after-row" else (anchor, "", "")
    start, end = md_section(lines, heading)
    if kind != "after-row":
        return start, end, None
    rows = [i for i in range(start, end) if lines[i].startswith(f"| {prefix}")]
    if len(rows) != 1:
        raise ValueError(f"row {prefix!r} of {heading!r} occurs {len(rows)} times")
    return start, end, rows[0]


def build_fork(base_text, fork_text):
    """The base text with the blocks of a fork file laid in: `replace` takes
    the place of the section, `after` ends the section, `after-row` follows
    the named row. Each anchor must occur exactly once in the base text."""
    lines = base_text.split("\n")
    # Anchors are resolved on the base text, and applied from the bottom up so
    # that one block does not move another's anchor.
    edits = []
    for kind, anchor, body in fork_blocks(fork_text):
        start, end, row = fork_anchor(lines, kind, anchor)
        if kind == "replace":
            edits.append((start, end, body + [""]))
        elif kind == "after":
            at = end
            while at > start and not lines[at - 1].strip():
                at -= 1
            edits.append((at, at, [""] + body))
        else:
            edits.append((row + 1, row + 1, body))
    for a, b, new in sorted(edits, key=lambda e: e[0], reverse=True):
        lines[a:b] = new
    return "\n".join(lines)


MODEL_LINE = {"rocq": "rocq (Rocq 9.2, standard library only)"}
# Until Rocq sessions of the code-blind roles are captured (phase 4 of the
# specification), a Rocq project says so, beyond the driver's own notice.
ROCQ_EXPERIMENTAL = ("the Rocq model is experimental: no code-blind Rocq session "
                     "has been captured yet.")
# {{PROVERS_NOTE}} of the README, by language and prover set.
PROVERS_STILL_INSTALLED = (
    " Alt-Ergo is still installed in the SDK: the option sets what the tools "
    "and skills of this project use, not what an agent can call.")
PROVERS_FIXED = (
    " The choice is fixed when the project is generated. Do not change it "
    "during a campaign: verdicts recorded before and after would come from "
    "different provers, and {stale} recorded under the old list would be "
    "replayed under the new one. Generate a new project instead "
    "(`auto-wp.py --provers all|no-alt-ergo`).")
PROVERS_NOTE = {
    ("c", "all"): (
        "This project's prover list is `alt-ergo,z3` (`provers` in "
        "`config/auto-wp.json`; `bin/framac-provers.sh` prints it, and the "
        "scripts and skills take it from there)."),
    ("c", "no-alt-ergo"): (
        "This project was generated with `--provers no-alt-ergo`: its prover "
        "list is `z3,cvc5,coq` (`provers` in `config/auto-wp.json`; "
        "`bin/framac-provers.sh` prints it, and the scripts and skills take "
        "it from there)."),
    ("rust", "all"): (
        "Creusot's provers are those of each crate's `why3find.json`, which "
        "`cargo creusot new` writes: this project keeps them all "
        "(`prover_set` in `config/auto-wp.json` is `all`)."),
    ("rust", "no-alt-ergo"): (
        "This project was generated with `--provers no-alt-ergo` "
        "(`prover_set` in `config/auto-wp.json`): the Creusot skills remove "
        "`alt-ergo` from the `provers` and `profile` of each `why3find.json` "
        "that `cargo creusot new` writes, before the first proof."),
}
PROVERS_STALE = {"c": "WP caches and sessions", "rust": "Creusot `proof.json` files"}

# The README of a cc project (cc driver spec 11.3): {{DRIVER_LINE}} and
# {{CC_NOTE}}, which follows it on line 3; empty under the other drivers.
CC_DRIVER_LINE = ("Evaluation: Common Criteria CC:2022, simulated EAL7-ready process "
                  "(cleanroom-sl, cc7-sl). No certificate is granted or implied.")
# The one-line notice of an experimental driver: printed after the driver
# line of the output, and appended to {{DRIVER_LINE}} in the README.
EXPERIMENTAL = {
    "fips": ("The fips driver is experimental: its level budgets are "
             "placeholders, and it is no FIPS 140-3 validation."),
    "cc": ("The cc driver is experimental: the evaluation is simulated, "
           "no certification body takes part, and no certificate results."),
}
CC_NOTE = (
    "**This project uses the `cc` driver.** The list here replaces the file\n"
    "names this README composes from the driver. Results:\n"
    "`grub-analysis-fun.json`, `grub-analysis-architecture.md`,\n"
    "`grub-analysis-barrier.tsv`, `grub-analysis-formal/`,\n"
    "`grub-analysis-acsl/`, `grub-analysis-found-issues.md` and\n"
    "`grub-analysis-cc7/` (the readiness report, the simulated ETR and the list\n"
    "for a human); there is no `-cc-report.md` and no numbered feedback file.\n"
    "Single pass: `/cc grub grub-analysis`; `--from=evaluate` runs the\n"
    "evaluation alone. Linter: `bin/cc-lint.sh grub-analysis-cc7`. The campaign\n"
    "commits locally, and git refuses a push until decision `H6` in\n"
    "`grub-analysis-cc7/DECISIONS.md` says `push`, so a lost disk loses the\n"
    "campaign. The run holds, and says what it waits for, until a person has\n"
    "read and approved `grub-analysis-architecture.md` (`BARRIER-HOLD`,\n"
    "`intent-unreviewed`: the message gives the row to append and an intent\n"
    "review to read), when no intent can be written from the documentation,\n"
    "and when the corpus or the patched Frama-C is missing (`PREFLIGHT-HOLD`).\n"
    "A whole-tree outline of thousands of functions is beyond one code-blind\n"
    "model pass: scope the campaign with `--fresh --dir=<subtree>` so a pass\n"
    "can hold the architecture section it models, rather than let it stub the\n"
    "functions it cannot describe.")


# Appended to CC_NOTE for --model-language rocq (proove-with-rocq.md 2.3).
CC_ROCQ_NOTE = (
    "**The model is written in Rocq** (`--model-language rocq`: Rocq 9.2, the\n"
    "standard library only). `grub-analysis-formal/` is a Rocq development, with\n"
    "`_RocqProject` and `theories/`, compiled file by file and checked with\n"
    "`bin/cc-model-check.sh grub-analysis-formal` (build from the sources,\n"
    "`Print Assumptions` on every `[thm]`, `rocqchk`). The model's language is\n"
    "fixed for the project: a Lean model is another project. The Rocq model is\n"
    "experimental: no code-blind Rocq session has been captured yet.")


class Banner(str):
    """A warning that main() prints between two lines of asterisks, in orange
    when stderr is a terminal and NO_COLOR is unset."""

    RULE = "*" * 78
    ORANGE = "\033[38;5;208m"
    RESET = "\033[0m"

    def render(self, stream):
        text = f"{self.RULE}\n{self}\n{self.RULE}"
        if stream.isatty() and not os.environ.get("NO_COLOR"):
            text = f"{self.ORANGE}{text}{self.RESET}"
        return text


class AutoWpError(Exception):
    """A run-time error: reported on stderr, exit status 1."""


def prompt_choice(prompt, choices=None, error="Enter a project directory."):
    while True:
        sys.stderr.write(prompt + " ")
        sys.stderr.flush()
        line = sys.stdin.buffer.readline()
        if not line:
            raise AutoWpError("input ended before all required choices were provided")
        try:
            answer = line.decode(encoding="utf-8", errors="strict").strip()
        except UnicodeDecodeError:
            print("Input must be valid UTF-8.", file=sys.stderr)
            continue
        if choices is None and answer:
            return answer
        if choices is not None and answer in choices:
            return choices[answer]
        print(error, file=sys.stderr)


def parse_args(argv):
    parser = argparse.ArgumentParser(
        prog="auto-wp.py",
        description="Create a project directory pre-loaded with the skills and "
        "commands of a formal-verification campaign.",
    )
    lang = parser.add_mutually_exclusive_group()
    lang.add_argument("--c", dest="language", action="store_const", const="c",
                      help="install the C configuration (Frama-C/WP); asked "
                      "interactively when omitted and stdin is a terminal")
    lang.add_argument("--rust", dest="language", action="store_const", const="rust",
                      help="install the Rust configuration (Creusot)")
    parser.add_argument("--driver", choices=DRIVERS, default="rmf",
                        help="which skill drives the campaign: rmf (NIST RMF, "
                        "the default), fips (FIPS 140-3) or cc (the cleanroom "
                        "then a simulated Common Criteria EAL7-ready evaluation, "
                        "no certificate; a C driver, which implies --c). fips "
                        "and cc are experimental")
    parser.add_argument("--level", type=int, choices=[1, 2, 3, 4], default=None,
                        help="the target FIPS 140-3 security level; required "
                        "with --driver fips, refused otherwise (Ann. 7: the "
                        "level is chosen, never defaulted)")
    parser.add_argument("--model-language", dest="model_language", choices=MODEL_LANGUAGES,
                        default=None,
                        help="with --driver cc: the language of the code-blind "
                        "model, lean (the default) or rocq (Rocq 9.2, standard "
                        "library only; experimental). Fixed for the project")
    parser.add_argument("--depth-format", dest="depth_format", type=int, choices=DEPTH_FORMATS,
                        default=None,
                        help="with --driver cc: the depth format of the code-blind "
                        f"model, 2 or 3 (default {DEFAULT_DEPTH_FORMAT}). Format 3 is "
                        "being built: its campaign starts no code-blind session "
                        "its pinned revision is not ready for. Fixed for the project")
    parser.add_argument("--corpus-seed", dest="corpus_seeds", action="append", default=[], metavar="CLASS=URL",
                        help="with --depth-format 3: a declared seed of the corpus (CLASS K1 to K7), "
                        "repeatable; recorded as corpus_seeds in config/auto-wp.json")
    parser.add_argument("--target-public", dest="target_public", action="store_true",
                        help="with --depth-format 3: the target is public, so bin/cc-corpus.sh may fetch "
                        "its documentation; recorded as target_public in config/auto-wp.json")
    parser.add_argument("--corpus-age", dest="corpus_age", type=int, default=None, metavar="DAYS",
                        help="with --depth-format 3: how many days before the project's first commit every "
                        "document of the corpus must date from (at least 14, the default); recorded as "
                        "corpus_age in config/auto-wp.json")
    parser.add_argument("--harness", choices=HARNESSES,
                        help="agent harness; asked interactively when omitted "
                        "and stdin is a terminal; none leaves "
                        "installation to you")
    inference = parser.add_mutually_exclusive_group()
    inference.add_argument("--local-inference", dest="local_inference",
                           action="store_const", const=True,
                           help="with --harness opencode: point OpenCode at a "
                           "local OpenAI-compatible inference server instead of "
                           "a cloud provider; asked interactively when omitted "
                           "and stdin is a terminal, and off otherwise")
    inference.add_argument("--no-local-inference", dest="local_inference",
                           action="store_const", const=False,
                           help="with --harness opencode: keep the cloud "
                           "provider and ask no question about local inference")
    parser.add_argument("--provers", dest="prover_set", choices=PROVER_SETS, default="all",
                        help="which provers the project's tools and skills "
                        "use: all (the default) or no-alt-ergo (C: z3,cvc5,coq; "
                        "Rust: Alt-Ergo removed from each why3find.json). "
                        "Alt-Ergo stays installed in the SDK either way")
    parser.add_argument("--no-byobu", dest="byobu", action="store_false",
                        help="do not configure the byobu auto-attach session in "
                        "the workshop; `workshop shell` then opens a plain shell")
    parser.add_argument("directory", metavar="<directory-name>", nargs="?",
                        help="project directory to create (or to fill, if it exists)")
    args = parser.parse_args(argv)
    if args.driver == "fips" and args.level is None:
        parser.error("--driver fips needs --level 1, 2, 3 or 4")
    if args.driver != "fips" and args.level is not None:
        parser.error("--level is only valid with --driver fips")
    # The cc driver is C only (cc driver spec 2): no path from a
    # Lean model to Creusot contracts is described. Without a language
    # option it sets C, so the language is neither asked nor missing.
    if args.driver == "cc" and args.language == "rust":
        parser.error("--driver cc is only available with --c")
    if args.driver == "cc" and args.language is None:
        args.language = "c"
    if args.model_language is not None and args.driver != "cc":
        parser.error("--model-language is only valid with --driver cc")
    if args.driver == "cc" and args.model_language is None:
        args.model_language = "lean"
    if args.depth_format is not None and args.driver != "cc":
        parser.error("--depth-format is only valid with --driver cc")
    if args.driver == "cc" and args.depth_format is None:
        args.depth_format = DEFAULT_DEPTH_FORMAT
    if (args.corpus_seeds or args.target_public or args.corpus_age is not None) and args.depth_format != 3:
        parser.error("--corpus-seed, --target-public and --corpus-age are only valid with --depth-format 3")
    if args.corpus_age is not None and not 14 <= args.corpus_age <= 3650:
        parser.error("--corpus-age: a number of days from 14 (the default) to 3650")
    seeds = []
    for s in args.corpus_seeds:
        cls, eq, url = s.partition("=")
        if not eq or not re.fullmatch(r"K[1-7]", cls) or not re.match(r"https?://\S+$", url):
            parser.error(f"--corpus-seed {s!r}: CLASS=URL, with CLASS K1 to K7 and an http(s) URL")
        seeds.append({"class": cls, "url": url})
    args.corpus_seeds = seeds
    if args.depth_format == 3 and args.language is not None and not (DEPTH3 / args.language).is_dir():
        parser.error(f"--depth-format 3: depth format 3 has no templates for --{args.language}")
    # Local inference is a property of one harness, so it is only accepted
    # next to that harness spelled out: with --harness omitted the answer
    # would have to be validated after the harness question, and with another
    # harness it has no meaning at all.
    if args.local_inference is not None and args.harness != LOCAL_INFERENCE_HARNESS:
        parser.error("--local-inference/--no-local-inference is only valid "
                     f"with --harness {LOCAL_INFERENCE_HARNESS}")
    interactive = sys.stdin.isatty() and sys.stderr.isatty()
    missing = [label for value, label in (
        (args.language, "--c/--rust"), (args.harness, "--harness"),
        (args.directory, "<directory-name>")) if value is None]
    if missing and not interactive:
        parser.error(f"missing {', '.join(missing)} "
                     "(not prompting: stdin or stderr is not a terminal)")
    if args.language is None:
        args.language = prompt_choice(
            "Choose the language:\n"
            "1. C (Frama-C/WP)\n"
            "2. Rust (Creusot)\n"
            "Type 1 or 2:",
            {"1": "c", "2": "rust"}, "Type 1 or 2.")
    if args.harness is None:
        args.harness = prompt_choice(
            "Choose the agent harness:\n"
            "1. Claude Code (claude)\n"
            "2. OpenCode (opencode)\n"
            "3. GitHub Copilot (copilot)\n"
            "4. Google Antigravity CLI (agy)\n"
            "5. None (install a harness manually inside Workshop)\n"
            "Type 1, 2, 3, 4 or 5:",
            {"1": "claude", "2": "opencode", "3": "copilot", "4": "agy", "5": "none"},
            "Type 1, 2, 3, 4 or 5.")
    # Asked after the harness it belongs to and before the directory, so the
    # questions stay in the order of the generated configuration. Off unless
    # the question is both relevant and answerable: scripts and the other
    # harnesses keep the behavior they had before this option existed.
    if args.harness == LOCAL_INFERENCE_HARNESS and args.local_inference is None \
            and interactive:
        args.local_inference = prompt_choice(
            "Use a local inference server for OpenCode?\n"
            "1. No (connect OpenCode to a cloud provider)\n"
            "2. Yes (an OpenAI-compatible server on your network, such as Ollama)\n"
            "Type 1 or 2:",
            {"1": False, "2": True}, "Type 1 or 2.")
        if args.local_inference:
            # Said once, here, because this is the only moment the choice is
            # being made by someone who can still act on it: the hook writes
            # no configuration at all without this file (§1.2), and the
            # question itself gives no hint that a file is required.
            print(
                "\nThe inference server's address goes in one line of "
                "`.local-llm-machine-ip.txt`.\n"
                "auto-wp copies this machine's `~/.local-llm-machine-ip.txt` "
                "into the project if it\nhas one; otherwise create it in the "
                "project directory before `workshop launch`,\nor as "
                "`~/.local-llm-machine-ip.txt` inside the container and "
                "`workshop refresh`.\n"
                "Without it OpenCode is left on its current provider and the "
                "hook says so.\n",
                file=sys.stderr)
    if args.local_inference is None:
        args.local_inference = False
    if args.directory is None:
        args.directory = prompt_choice("Project directory:")
    return args


class Run:
    """One invocation. Records what it creates so it can be rolled back."""

    def __init__(self, directory, language, harness, driver="rmf", level=None,
                 byobu=True, local_inference=False, prover_set="all", model_language=None,
                 depth_format=None, corpus_seeds=(), target_public=False, corpus_age=None):
        self.arg = directory
        self.target = Path(directory)
        self.language = language
        self.driver = driver
        self.level = level
        self.harness = harness
        self.byobu = byobu
        self.prover_set = prover_set
        # The model's language belongs to the cc driver only.
        self.model_language = (model_language or "lean") if driver == "cc" else None
        # The depth format belongs to the cc driver only; the other drivers
        # get the base templates, as before the option.
        self.depth_format = (depth_format or DEFAULT_DEPTH_FORMAT) if driver == "cc" else None
        self.overlay = [DEPTH3 / "common", DEPTH3 / language] if self.depth_format == 3 else []
        # The corpus of format 3 (bin/cc-corpus.sh): the declared seeds, and
        # whether the target is public so that its documentation may be
        # fetched. Written only into a format-3 manifest.
        self.corpus_seeds = list(corpus_seeds) if self.depth_format == 3 else []
        self.target_public = bool(target_public) and self.depth_format == 3
        self.corpus_age = corpus_age if self.depth_format == 3 else None
        # Only meaningful for the one harness it configures; a true value with
        # any other harness is a usage error caught in parse_args.
        self.local_inference = local_inference and harness == LOCAL_INFERENCE_HARNESS
        self.layers = [TEMPLATES / "common", TEMPLATES / language]
        self.created = []  # (kind, path) in creation order
        self.out = []      # stdout lines, printed only on success
        self.warnings = []

    def show(self, rel):
        """A path inside the target, written as given on the command line."""
        return os.path.join(self.arg, rel)

    # --- steps ------------------------------------------------------------

    def check_templates(self):
        for layer in self.layers:
            if not layer.is_dir():
                raise AutoWpError(f"missing template directory {layer}")

    def check_target(self):
        t = self.target
        if self.depth_format == 3:
            # Format 3 is read at the skill pin, which must be the one root
            # commit of a repository this run creates (the loader's pin-moved).
            if shutil.which("git") is None:
                raise AutoWpError("--depth-format 3 needs git: the format is read at the project's first commit")
            if os.path.lexists(t / ".git"):
                raise AutoWpError(f"{self.show('.git')} exists: a project of --depth-format 3 gets a repository "
                                  "of its own, whose first commit is its skill pin")
        if os.path.lexists(t) and not t.is_dir():
            raise AutoWpError(f"{self.arg} exists and is not a directory")
        if not t.exists():
            return
        for rel in RESERVED:
            if os.path.lexists(t / rel):
                raise AutoWpError(f"{self.show(rel)} already exists")
        for rel in REUSED_DIRS:
            d = t / rel
            if os.path.lexists(d) and not d.is_dir():
                raise AutoWpError(f"{self.show(rel)} exists and is not a directory")

    def make_target(self):
        missing = []
        p = Path(os.path.abspath(self.target))
        while not os.path.lexists(p):
            missing.append(p)
            p = p.parent
        for d in reversed(missing):
            self.created.append(("dir", d))
            d.mkdir()

    def install_config(self):
        config = self.target / "config"
        self.created.append(("tree", config))
        config.mkdir()
        skills = self.copy_skills(config / "skills")
        commands = self.copy_commands(config / "commands")
        manifest = {
            "language": self.language,
            "auto_wp_version": VERSION,
            "driver": self.driver,
            "harness": self.harness,
            "created": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "skills": skills,
            "commands": commands,
        }
        manifest["prover_set"] = self.prover_set
        if self.language == "c":
            manifest["provers"] = C_PROVERS[self.prover_set]
        if self.driver == "fips":
            manifest["fips_level"] = self.level
        if self.driver == "cc":
            manifest["model_language"] = self.model_language
        if self.harness == LOCAL_INFERENCE_HARNESS:
            manifest["local_inference"] = self.local_inference
        if self.depth_format == 3:
            manifest["corpus_seeds"] = self.corpus_seeds
            manifest["target_public"] = self.target_public
            if self.corpus_age is not None:
                manifest["corpus_age"] = self.corpus_age
        (config / "auto-wp.json").write_text(json.dumps(manifest, indent=2) + "\n")
        if self.driver == "fips":
            driver_line = f"  driver:   {self.driver} (FIPS 140-3 level {self.level})"
        elif self.driver == "cc":
            driver_line = f"  driver:   {self.driver} (CC:2022 EAL7-ready, simulated)"
        else:
            driver_line = f"  driver:   {self.driver}"
        harness_line = f"  harness:  {self.harness}"
        if self.local_inference:
            harness_line += " (local inference)"
        self.out += [
            f"created {self.show('config')} (language: {self.language})",
            driver_line,
            *([f"  note:     {EXPERIMENTAL[self.driver]}"]
              if self.driver in EXPERIMENTAL else []),
            # Only when it is not the default, so the default output is unchanged.
            *([f"  model:    {MODEL_LINE[self.model_language]}",
               f"  note:     {ROCQ_EXPERIMENTAL}"]
              if self.model_language in MODEL_LINE else []),
            # Only for format 3, so the output of a format-2 project is unchanged.
            *([f"  depth:    format 3 (revision {self.depth_revision()}; being built: "
               "bin/cc-lint.sh --state prints the roles that are not ready)"]
              if self.depth_format == 3 else []),
            harness_line,
            # Only when it is not the default, so the default output is unchanged.
            *([f"  provers:  {self.prover_set}"
               + (f" ({C_PROVERS[self.prover_set]})" if self.language == "c" else "")]
              if self.prover_set != "all" else []),
            f"  skills:   {len(skills)}",
            f"  commands: {len(commands)}",
        ]

    def copy_skills(self, dest):
        """Copy skill directories; a language-layer skill replaces the common one whole."""
        chosen = {}
        for layer in self.layers:
            src = layer / "skills"
            if src.is_dir():
                for skill in src.iterdir():
                    if skill.is_dir() and not skill.name.startswith("."):
                        chosen[skill.name] = skill
        dest.mkdir()
        for name in sorted(chosen):
            shutil.copytree(chosen[name], dest / name, symlinks=True,
                            ignore=shutil.ignore_patterns(*IGNORED_COPIES))
        return sorted(chosen)

    def depth_revision(self):
        """The revision of format 3 the overlay holds (its marker's text)."""
        return (DEPTH3 / "common/skills/cleanroom-sl/references/depth-format-3-revision").read_text().strip()

    def lay_overlay(self):
        """Lay templates/depth3/ over the copied base, for --depth-format 3 only.

        The common layer first, then the language layer. A file replaces the
        file at its path, or is added; a fork file `<name>.f3.md` is laid into
        the base file `<name>` by build_fork. Only into trees this run
        created, so rollback removes it with them."""
        if not self.overlay:
            return
        trees = [p for kind, p in self.created if kind == "tree"]
        for layer in self.overlay:
            if not layer.is_dir():
                raise AutoWpError(f"missing overlay directory {layer}")
            for src in sorted(p for p in layer.rglob("*") if p.is_file()):
                rel = src.relative_to(layer)
                if rel.parts[0] not in OVERLAY_DEST or any(src.match(x) for x in IGNORED_COPIES):
                    continue
                dest = self.target / OVERLAY_DEST[rel.parts[0]] / Path(*rel.parts[1:])
                if rel.name.endswith(FORK_SUFFIX):
                    dest = dest.with_name(rel.name[:-len(FORK_SUFFIX)])
                if not any(dest == t or t in dest.parents for t in trees):
                    raise AutoWpError(f"{self.show(str(dest.relative_to(self.target)))}: the overlay of "
                                      "--depth-format 3 is laid only into what this run creates")
                if rel.name.endswith(FORK_SUFFIX):
                    if not dest.is_file():
                        raise AutoWpError(f"{src}: no base file {dest.relative_to(self.target)} to fork")
                    try:
                        dest.write_text(build_fork(dest.read_text(), src.read_text()))
                    except ValueError as e:
                        raise AutoWpError(f"{src}: {e}") from None
                else:
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src, dest, follow_symlinks=False)

    def copy_commands(self, dest):
        """Copy command files (*.md); a language-layer file replaces the common one.

        Each driver installs its own campaign command only (§6 of
        design/fips-skill-spec.md): rmf.md under --driver rmf, fips.md under
        --driver fips; the other driver's file is skipped here. Both skills
        and both linters are installed whatever the driver.
        """
        skip = {DRIVER_COMMANDS[d] for d in DRIVERS if d != self.driver}
        chosen = {}
        for layer in self.layers:
            src = layer / "commands"
            if src.is_dir():
                for f in src.glob("*.md"):
                    if f.name in skip:
                        continue
                    chosen[f.name] = f
        dest.mkdir()
        for name in sorted(chosen):
            shutil.copy2(chosen[name], dest / name, follow_symlinks=False)
        return sorted(Path(n).stem for n in chosen)

    def install_tools(self):
        """Copy each layer's tools/ entries to the project root; keep existing ones.

        A directory present in several layers (bin/, §4.1) is merged: the
        language layer's files are added to the common layer's and replace
        those with the same name. A file entry is the language layer's.
        """
        chosen: dict[str, list[Path]] = {}  # entry name -> its entries, one per layer that has it
        for layer in self.layers:
            src = layer / "tools"
            if src.is_dir():
                for entry in src.iterdir():
                    if not entry.name.endswith("~"):
                        chosen.setdefault(entry.name, []).append(entry)
        for name in sorted(chosen):
            dest = self.target / name
            if os.path.lexists(dest):
                self.out.append(f"kept    {self.show(name)} (already exists)")
                continue
            entries = chosen[name]
            if entries[-1].is_dir() and not entries[-1].is_symlink():
                self.created.append(("tree", dest))
                for entry in entries:
                    if entry.is_dir() and not entry.is_symlink():
                        shutil.copytree(entry, dest, symlinks=True, dirs_exist_ok=True,
                                        ignore=shutil.ignore_patterns(*IGNORED_COPIES))
            else:
                self.created.append(("file", dest))
                shutil.copy2(entries[-1], dest, follow_symlinks=False)
            self.out.append(f"copied  {self.show(name)}")

    def install_specs(self):
        """Copy the driver's corpus: specs/ under --driver fips, cc-specs/ under cc.

        Whatever has been imported is copied: the manifest always, the PDFs,
        their text and the checklist when present. Missing documents are a
        warning, not an error: fips-sl cites what is there and the linter
        reports what it could not check (fips-corpus-spec.md 3); under cc,
        /cc holds the evaluation when a required text is missing
        (cc driver spec 4.4).
        """
        if self.driver == "cc":
            if self.harness not in CC_FRESH_HARNESSES:
                self.warnings.append(Banner(
                    f"warning: --driver cc under --harness {self.harness}: the "
                    "cleanroom phases (extraction, model) cannot run\n"
                    "bin/cc-actor.sh starts code-blind sessions only under "
                    f"{', '.join(CC_FRESH_HARNESSES[:-1])} or {CC_FRESH_HARNESSES[-1]}, and holds the campaign "
                    "with BARRIER-HOLD no-fresh-context under any other harness.\n"
                    "Generate the project with --harness "
                    f"{', --harness '.join(CC_FRESH_HARNESSES[:-1])} or --harness "
                    f"{CC_FRESH_HARNESSES[-1]} to run them."))
            self.install_cc_specs()
            return
        if self.driver != "fips":
            return
        manifest = SPECS / "MANIFEST.tsv"
        if not manifest.is_file():
            raise AutoWpError(f"missing {manifest}")
        dest = self.target / "specs"
        if os.path.lexists(dest):
            self.out.append(f"kept    {self.show('specs')} (already exists)")
            return
        self.created.append(("tree", dest))
        shutil.copytree(SPECS, dest, symlinks=False,
                        ignore=shutil.ignore_patterns(*IGNORED_COPIES))
        ids = [line.split("\t", 1)[0] for line in manifest.read_text().splitlines()
               if line and not line.startswith("#")][1:]
        present = sum((dest / "pdf" / f"{i}.pdf").is_file() for i in ids)
        self.out.append(f"copied  {self.show('specs')} (corpus: {present} of {len(ids)} documents)")
        if present < len(ids):
            self.warnings.append(
                f"warning: {len(ids) - present} of {len(ids)} FIPS corpus documents are not in "
                f"{SPECS}; run specs/import-specs.py (see specs/README.md)")

    def install_cc_specs(self):
        """Copy cc-specs/ (the CC:2022 corpus) under --driver cc (4.3).

        Only the four committed files and text/ are copied, never a PDF: the
        skills read only text/<id>.txt, and the count is that of the texts.
        The project's own copy holds the manifest and
        cc-specs/import-cc-specs.py, so it can be completed in place.
        """
        manifest = CC_SPECS / "MANIFEST.tsv"
        if not manifest.is_file():
            raise AutoWpError(f"missing {manifest}")
        dest = self.target / "cc-specs"
        if os.path.lexists(dest):
            self.out.append(f"kept    {self.show('cc-specs')} (already exists)")
            return
        self.created.append(("tree", dest))
        dest.mkdir()
        for name in CC_SPECS_FILES:
            if (CC_SPECS / name).is_file():
                shutil.copy2(CC_SPECS / name, dest / name)
        ids = [line.split("\t", 1)[0] for line in manifest.read_text().splitlines()
               if line and not line.startswith("#")][1:]
        # Only the texts the skills read, and the digest record of each; never
        # a PDF, even one an older import left in cc-specs/pdf/.
        (dest / "text").mkdir()
        for i in ids:
            for ext in (".txt", ".source"):
                src = CC_SPECS / "text" / f"{i}{ext}"
                if src.is_file():
                    shutil.copy2(src, dest / "text" / f"{i}{ext}")
        present = sum((dest / "text" / f"{i}.txt").is_file() for i in ids)
        self.out.append(f"copied  {self.show('cc-specs')} (corpus: {present} of {len(ids)} documents)")
        if present < len(ids):
            self.warnings.append(Banner(
                f"warning: {len(ids) - present} of {len(ids)} CC corpus documents are not in "
                f"{CC_SPECS}\nrun:\n\n```\ncc-specs/import-cc-specs.py --download\n```\n\n"
                "See cc-specs/README.md"))

    def install_workshop(self):
        """Copy the language layer's workshop/ into .workshop/ (§3.7).

        Its entries are reserved (§3.1 item 3), so none exists here; an
        existing .workshop/ directory is reused and its other entries kept.
        """
        src = TEMPLATES / self.language / "workshop"
        if not src.is_dir():
            return
        dest_dir = self.target / ".workshop"
        if not dest_dir.is_dir():
            self.created.append(("dir", dest_dir))
            dest_dir.mkdir()
        for entry in sorted(src.iterdir()):
            if entry.name.endswith("~"):
                continue
            dest = dest_dir / entry.name
            if entry.is_dir() and not entry.is_symlink():
                self.created.append(("tree", dest))
                shutil.copytree(entry, dest, symlinks=True,
                                ignore=shutil.ignore_patterns(*IGNORED_COPIES))
            else:
                self.created.append(("file", dest))
                shutil.copy2(entry, dest, follow_symlinks=False)
        if not self.byobu:
            self.disable_byobu(dest_dir)
        if self.driver == "cc":
            # The sandbox of the code-blind sessions (bin/cc-actor.sh) needs
            # bubblewrap; only this driver adds it, so the hook of rmf and
            # fips is unchanged byte for byte.
            self.append_hook(dest_dir / "autowp-packages/hooks/setup-base", "cc-sandbox.sh")
        if self.harness != "none":
            hooks = dest_dir / "autowp-packages/hooks"
            # The installer needs root and a system path: `setup-base`.
            self.append_hook(hooks / "setup-base", f"{self.harness}.sh")
            # Every harness session runs with PYTHONDONTWRITEBYTECODE=1: a
            # session that imported a bin/ script left bin/__pycache__ behind
            # and a gate that hashes bin/ failed as tampered (2026-12-30).
            self.append_hook(hooks / "setup-base", "no-bytecode.sh")
            if self.local_inference:
                # `setup-project`, not `setup-base`. Writing the harness's
                # configuration needs two things `setup-base` does not have:
                # the project mount, where the inference host's address is
                # (§3.8), and the workshop user's home to write into.
                # Workshop's launch order is base, each SDK's `setup-base`,
                # *then* mount the project and run `setup-project` -- and
                # `setup-project` runs as the workshop user while `setup-base`
                # runs as root. A snippet in `setup-base` therefore runs before
                # the address file exists and skips every first launch.
                self.append_hook(hooks / "setup-project",
                                 f"{self.harness}-local-inference.sh",
                                 header=SETUP_PROJECT_HEADER)
            if self.harness in MCP_HARNESSES:
                # After the local-inference snippet, not before: both write
                # the same `opencode.json`, and that one only writes a file
                # that does not exist yet. Registering first would create it
                # and cost the campaign its provider configuration.
                self.append_hook(hooks / "setup-project", "mcp-register.sh",
                                 header=SETUP_PROJECT_HEADER)
        self.out.append(f"copied  {self.show('.workshop')} (workshop: {WORKSHOP_NAME})")

    def append_hook(self, hook, snippet, header=None):
        """Append a harness snippet to a workshop hook, creating it if needed.

        The hook normally comes from the language layer's template, so the
        snippet is added after whatever it already does. `--no-byobu` removes
        `setup-project` entirely (§3.7.5), so when a snippet belongs there and
        the file is gone, `header` recreates it with nothing but the snippet.
        """
        text = hook.read_text() + "\n" if hook.exists() else (header or "")
        if not hook.exists():
            self.created.append(("file", hook))
        hook.write_text(text + (TEMPLATES / "common/harness" / snippet).read_text())
        # The templates ship setup-base executable and setup-project not; a
        # recreated file keeps the mode its template had.
        if header is not None and not os.access(hook, os.X_OK):
            hook.chmod(0o644)

    def seed_inference_ip(self):
        """Copy this machine's `.local-llm-machine-ip.txt` into the project.

        Only under `--local-inference`, and only if this machine has one. The
        workshop hook runs at launch and refresh, and the container's home
        does not exist before the first launch, so a file that lives only
        there can never be found on that first run (§1.2). The project
        directory is mounted into the workshop, so a copy here is in place in
        time. An existing file is kept, and a missing source is not an error:
        the hook explains what to create and where.
        """
        if not self.local_inference:
            return
        dest = self.target / INFERENCE_IP_FILE
        if os.path.lexists(dest):
            self.out.append(f"kept    {self.show(INFERENCE_IP_FILE)} (already exists)")
            return
        src = Path.home() / INFERENCE_IP_FILE
        if not src.is_file():
            self.warnings.append(
                f"warning: no {src} on this machine, so {self.show(INFERENCE_IP_FILE)} "
                "was not created; write the LLM host's address there (one line) "
                "before `workshop launch`, or OpenCode keeps its cloud provider")
            return
        address = src.read_text().strip().split("\n", 1)[0].strip()
        if not address:
            self.warnings.append(f"warning: {src} is empty; "
                                 f"{self.show(INFERENCE_IP_FILE)} was not created")
            return
        self.created.append(("file", dest))
        dest.write_text(address + "\n")
        self.out.append(f"copied  {self.show(INFERENCE_IP_FILE)} ({address}, from {src})")

    @staticmethod
    def disable_byobu(dest_dir):
        """Drop the byobu auto-attach configuration (--no-byobu, §3.7).

        Removes the setup-project hook that configures byobu and takes the
        `byobu` package out of setup-base's apt line; `workshop shell` then
        opens a plain shell instead of auto-attaching a session.
        """
        hooks = dest_dir / "autowp-packages/hooks"
        setup_project = hooks / "setup-project"
        if setup_project.exists():
            setup_project.unlink()
        setup_base = hooks / "setup-base"
        if setup_base.exists():
            text = setup_base.read_text()
            setup_base.write_text(text.replace("byobu tmux", "tmux")
                                      .replace("byobu ", ""))

    def link(self):
        width = len(self.show(max((rel for rel, _ in LINKS), key=len)))
        for rel, dest in LINKS:
            path = self.target / rel
            parent = path.parent
            if not parent.is_dir():
                self.created.append(("dir", parent))
                parent.mkdir()
            self.created.append(("file", path))
            path.symlink_to(dest)
            self.out.append(f"linked  {self.show(rel).ljust(width)} -> {dest}")

    @staticmethod
    def harness_readme(name):
        """Read one harness's README sections from `templates/common/harness/`.

        The prose of each harness lives beside its install snippet, as
        `<name>.readme.md` -- not `<name>.md`, which on a case-insensitive
        filesystem would make `claude.md` the same file as `CLAUDE.md` and
        hand this prose to an agent as its instructions. It lives here rather
        than inside this program because it is documentation, it
        is reviewed as documentation, and `write_readme` was two thirds
        English before it moved (§3.4, §4.4).

        Format: `<!-- PLACEHOLDER -->` on its own line opens a section that
        runs to the next marker or to end of file. Trailing blank lines are
        not part of a value — the file keeps one between sections so it reads
        as a document, and no placeholder is substituted at the end of a line
        where a stray newline would matter. A section can still hold
        paragraphs; an empty one is a placeholder that expands to nothing
        (`none` has no install or start line). Anything before the first
        marker is a comment and is ignored.
        """
        path = TEMPLATES / "common/harness" / f"{name}.readme.md"
        sections, key = {}, None
        for line in path.read_text().splitlines(keepends=True):
            tag = line.strip()
            marker = (tag[5:-4].strip()
                      if tag.startswith("<!-- ") and tag.endswith(" -->") else "")
            if marker and marker.replace("_", "").isalpha() and marker.isupper():
                key = marker
                sections[key] = ""
            elif key is not None:
                sections[key] += line
        if not sections:
            raise AutoWpError(f"{path} defines no sections")
        return {k: v.rstrip("\n") for k, v in sections.items()}

    @staticmethod
    def harness_version(name):
        """The release pinned at the top of `templates/common/harness/<name>.sh`.

        The install snippet is the one place a harness's version is written
        (`<TOOL>_VERSION=<release>` on a line of its own, which a Renovate
        regex manager can bump); the README's manual install line takes the
        same value through `{{HARNESS_VERSION}}`, so the two cannot drift.
        """
        path = TEMPLATES / "common/harness" / f"{name}.sh"
        for line in path.read_text().splitlines():
            key, sep, value = line.strip().partition("=")
            if sep and key.endswith("_VERSION") and key.replace("_", "").isalpha() \
                    and key.isupper() and value and " " not in value:
                return value
        raise AutoWpError(f"{path} pins no <TOOL>_VERSION")

    def provers_note(self):
        """{{PROVERS_NOTE}} (3.4): the project's provers, in one paragraph."""
        note = PROVERS_NOTE[self.language, self.prover_set]
        if self.prover_set != "all":
            note += PROVERS_STILL_INSTALLED
        return note + PROVERS_FIXED.format(stale=PROVERS_STALE[self.language])

    def write_readme(self):
        readme = self.target / "README.md"
        if os.path.lexists(readme):
            self.out.append(f"kept    {self.show('README.md')} (already exists)")
            return
        text = (TEMPLATES / self.language / "README.md").read_text()
        harness_text = self.harness_readme(self.harness)
        if self.local_inference:
            # There is no cloud account to connect under --local-inference, so
            # the login paragraph is replaced by what has to be true of the
            # inference host instead.
            override = self.harness_readme(f"{self.harness}-local-inference")
            harness_text = {**harness_text, **override}
        for key, value in harness_text.items():
            text = text.replace("{{" + key + "}}", value)
        if "{{HARNESS_VERSION}}" in text:
            text = text.replace("{{HARNESS_VERSION}}", self.harness_version(self.harness))
        manual_note = ""
        if self.harness == "copilot":
            skill = "frama-c" if self.language == "c" else "creusot"
            manual_note = (
                "**Copilot: manual use only.** Installation and skill discovery "
                "are supported, but automated Copilot campaigns are not yet "
                "enabled. In the CLI, ask it to "
                f"`Load the {skill} skill` and give it a task you supervise, or "
                "type `/time-loop <dir> <hours>`: the CLI loads the `time-loop` "
                "skill with those arguments and the campaign runs in that "
                "session, with the verifier inline. No Copilot watchdog is "
                "installed, so do not rely on the session to continue unattended "
                "or enforce a campaign deadline: when it stops, type the same "
                "`/time-loop` again to resume from the last checkpoint.")
        elif self.harness == "agy":
            manual_note = (
                "**Google Antigravity CLI (`agy`): campaign verification pending.** "
                "Installation, skill discovery, MCP registration and interactive "
                "`/time-loop` entry are supported, and short `schedule` wakes and "
                "`invoke_subagent` delegation were observed in the spike, but no "
                "full multi-hour Level 3 campaign has yet completed under `agy`. "
                "Supervise `/time-loop` runs until Level 3 verification passes. "
                "Code-blind `--driver cc` sessions are not supported under `agy` "
                "(`bin/cc-actor.sh` refuses it with `no-fresh-context`).")
        text = text.replace("{{HARNESS_CAMPAIGN_NOTE}}", manual_note)
        text = text.replace("{{PROVERS_NOTE}}", self.provers_note())
        text = text.replace("{{DIR}}", self.target.resolve().name)
        text = text.replace("{{LANGUAGE}}", LANGUAGES[self.language])
        if self.driver == "cc":
            # cc driver spec 11.3: the composed names do not exist in a
            # cc campaign, so CC_NOTE lists the real ones.
            text = text.replace("{{DRIVER}}", "cc")
            text = text.replace("{{FEEDBACK}}", "cc-feedback")
            text = text.replace("{{DRIVER_LINE}}",
                                CC_DRIVER_LINE + " " + EXPERIMENTAL["cc"])
            text = text.replace("{{CC_NOTE}}", "\n\n" + CC_NOTE + (
                "\n\n" + CC_ROCQ_NOTE if self.model_language == "rocq" else ""))
        elif self.driver == "fips":
            text = text.replace("{{DRIVER}}", "fips")
            text = text.replace("{{FEEDBACK}}", "fips-feedback")
            text = text.replace("{{DRIVER_LINE}}",
                                f"Requirement study: FIPS 140-3, security level "
                                f"{self.level} (fips-sl). " + EXPERIMENTAL["fips"])
        else:
            text = text.replace("{{DRIVER}}", "rmf")
            text = text.replace("{{FEEDBACK}}", "monitor-feedback")
            text = text.replace("{{DRIVER_LINE}}", "Risk study: NIST RMF (rmf-sl).")
        # Empty under rmf and fips, so their README is unchanged byte for byte.
        text = text.replace("{{CC_NOTE}}", "")
        if self.driver == "fips" and self.language == "c":
            # fips-skill-spec.md 7.3: the one fips sentence after the
            # quick-start command (GRUB as a whole is not a module; its crypto
            # library is). Inserted, not a placeholder, so the README
            # templates carry only the placeholders of §3.4.
            anchor = "/time-loop grub 72\n```"
            note = ("\n\nTo study GRUB's cryptographic library as the module, "
                    "use `/time-loop grub 72 --dir=grub-core/lib/libgcrypt`.")
            if anchor in text:
                text = text.replace(anchor, anchor + note, 1)
        if self.driver == "cc":
            # cc driver spec 11.3: EAL7 is tractable only for a small,
            # security-focused code base. No path is suggested: none has been
            # verified.
            anchor = "/time-loop grub 72\n```"
            note = ("\n\nEAL7 is only tractable for a small, security-focused code "
                    "base: scope the campaign to it with "
                    "`/time-loop <dir> <hours> --dir=<subdir>`.")
            if anchor in text:
                text = text.replace(anchor, anchor + note, 1)
        self.created.append(("file", readme))
        readme.write_text(text)
        self.out.append(f"wrote   {self.show('README.md')}")

    def init_git(self):
        if shutil.which("git") is None:
            self.warnings.append(
                f"warning: git not found; run 'git init -b main' in {self.arg} before /time-loop")
            return
        # The project always gets a repository of its own, so
        # `<directory-name>/.git` exists whatever surrounds it. A directory
        # inside another work tree becomes a nested repository: git does not
        # recurse into one, so the outer repository sees an untracked
        # directory and the campaign's checkpoints stay in the project's own
        # history, which is the point.
        dot_git = self.target / ".git"
        if os.path.lexists(dot_git):
            # Already the thing we would create. Not re-initialised and not
            # committed to: rollback can only remove what this run created
            # (§3.6), so a repository it merely found is left exactly as it
            # was, down to the mtimes inside `.git`.
            self.out.append(f"git     {self.arg} is already a git repository; "
                            "nothing staged or committed")
            return
        self.created.append(("tree", dot_git))
        result = subprocess.run(["git", "init", "-q", "-b", "main", str(self.target)],
                                capture_output=True, text=True)
        if result.returncode != 0:
            raise AutoWpError(f"git init failed: {result.stderr.strip()}")
        self.out.append(f"git     initialized {self.arg}")
        if self.driver == "cc":
            self.install_push_guard()
        self.commit_generated()

    def install_push_guard(self):
        """Install the push guard in the repository this run created (10.2).

        `bin/cc-pre-push.sh --install` is the program phase 0 of /cc runs, so
        a hook copied by `git init` from a template directory is chained and
        a global core.hooksPath is overridden for this repository only. The
        hook lives in `.git/hooks`, which rollback removes with the rest.
        """
        guard = self.target / "bin" / "cc-pre-push.sh"
        result = subprocess.run([str(guard.resolve()), "--install"],
                                cwd=str(self.target), capture_output=True, text=True)
        if result.returncode != 0:
            raise AutoWpError("bin/cc-pre-push.sh --install failed: "
                              f"{(result.stderr or result.stdout).strip()}")

    def commit_generated(self):
        """Commit what was just generated, so the project starts from a baseline.

        The commit goes to `<directory-name>/.git`, which `init_git` has just
        created, so it can never land in the history of a repository that
        happens to contain this one.

        Reached only for a repository this run created, so there is no history
        to disturb and nothing in the work tree but what was just generated —
        which is what makes `git add -A` safe. `init_git` stops before this
        for a `.git` it merely found.

        `git add -A` is safe here because the project ships the `.gitignore`
        files that decide this: the project's own keeps the fetched sources,
        `_build/` and the watchdog's runtime files out, and under
        `--driver fips` the corpus's own `specs/.gitignore` keeps every
        document out (`.kb/fips-corpus.md` §1: only `MANIFEST.tsv`,
        `README.md`, `import-specs.py` and that `.gitignore` are tracked), as
        `cc-specs/.gitignore` does under `--driver cc` (`.kb/cc-corpus.md`).
        """
        add = subprocess.run(["git", "-C", str(self.target), "add", "-A"],
                             capture_output=True, text=True)
        if add.returncode != 0:
            self.warnings.append(f"warning: git add failed in {self.arg}: "
                                 f"{add.stderr.strip()}; the project is complete "
                                 "but uncommitted")
            return
        summary = f"language {self.language}, driver {self.driver}"
        if self.driver == "fips":
            summary += f" level {self.level}"
        if self.model_language == "rocq":
            summary += ", model rocq"
        if self.depth_format == 3:
            summary += ", depth format 3"
        summary += f", harness {self.harness}"
        if self.local_inference:
            summary += " (local inference)"
        message = (
            f"Initial commit: auto-wp {VERSION} baseline\n\n"
            f"Generated by auto-wp.py: {summary}.\n\n"
            "The skills, commands and tools of the campaign, before any of its\n"
            "own work. The code under study is cloned next to this, not into it,\n"
            "so this history is the configuration's and the campaign's only.\n")
        commit = subprocess.run(
            ["git", "-C", str(self.target), "commit", "-q", "-m", message],
            capture_output=True, text=True)
        if commit.returncode != 0:
            # The usual cause is no configured identity. The project is
            # generated and staged either way, so this is a warning: the fix
            # is one `git config` away and the commit can be made by hand.
            detail = (commit.stderr.strip() or commit.stdout.strip()).splitlines()
            self.warnings.append(
                f"warning: git commit failed in {self.arg} "
                f"({detail[0] if detail else 'unknown error'}); everything is "
                "staged, so commit it yourself once git has a user.name and "
                "user.email")
            return
        count = subprocess.run(
            ["git", "-C", str(self.target), "rev-list", "--count", "HEAD"],
            capture_output=True, text=True)
        files = subprocess.run(
            ["git", "-C", str(self.target), "show", "--stat", "--format=", "HEAD"],
            capture_output=True, text=True)
        n = len([l for l in files.stdout.splitlines() if " | " in l]) or None
        self.out.append(f"git     committed {self.arg}"
                        + (f" ({n} files)" if n else "")
                        + (" on main" if count.stdout.strip() == "1" else ""))

    # --- driver -----------------------------------------------------------

    def execute(self):
        self.check_templates()
        self.check_target()
        self.make_target()
        self.install_config()
        self.install_tools()
        self.lay_overlay()
        self.install_specs()
        self.install_workshop()
        self.seed_inference_ip()
        self.link()
        self.write_readme()
        self.init_git()

    def rollback(self):
        """Remove what this run created, newest first; never touch anything older."""
        for kind, path in reversed(self.created):
            try:
                if kind == "tree":
                    if os.path.lexists(path):
                        shutil.rmtree(path)
                elif kind == "file":
                    if os.path.lexists(path):
                        path.unlink()
                elif kind == "dir":
                    path.rmdir()  # only succeeds if empty
            except OSError:
                pass


def main(argv=None):
    run = None
    try:
        args = parse_args(argv)
        run = Run(args.directory, args.language, args.harness, args.driver, args.level,
                  byobu=args.byobu, local_inference=args.local_inference,
                  prover_set=args.prover_set, model_language=args.model_language,
                  depth_format=args.depth_format, corpus_seeds=args.corpus_seeds,
                  target_public=args.target_public, corpus_age=args.corpus_age)
        run.execute()
        print("\n".join(run.out))
        for w in run.warnings:
            print(w.render(sys.stderr) if isinstance(w, Banner) else w, file=sys.stderr)
    except KeyboardInterrupt:
        if run is not None:
            run.rollback()
        print("auto-wp: cancelled", file=sys.stderr)
        return 130
    except (AutoWpError, OSError, subprocess.SubprocessError) as e:
        if run is not None:
            run.rollback()
        if isinstance(e, shutil.Error) and e.args and isinstance(e.args[0], list):
            e = e.args[0][0][2]  # copytree's error list: report the first failure
        print(f"auto-wp: error: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
