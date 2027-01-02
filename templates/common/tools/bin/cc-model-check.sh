#!/usr/bin/env bash
# cc-model-check.sh — the machine gate of a model of the cc driver, and its
# typed reader.
#
#   bin/cc-model-check.sh PREFIX-formal     check the model; print one line per step
#   bin/cc-model-check.sh --identity        print the identity of the Rocq toolchain
#   bin/cc-model-check.sh --depth PREFIX-formal[.next] [--systems]   the typed reader
#
# A Lean model (no _RocqProject; design/better-formal-model-for-cc-6.md §3):
# the gate checks the exact shape of lakefile.toml and lean-toolchain (rule
# A4), builds the model from its sources in an empty directory, in the
# sandbox, and runs the typed reader with no question: a program that does
# not import the model replays every constant of the model in a kernel
# environment that holds only the toolchain's modules (rule A3). It prints
# layout, identity, build and replay lines, then MODEL-CHECK PASS or FAIL.
#
# The typed reader (--depth), both languages (rules A1 to A5): every line of
# the typed file is written from an answer its own question produced. Lean:
# CcReader.lean (CC_READER_LEAN below), compiled by `lean --run` of the
# model's toolchain with its own search path only, loads the compiled
# modules as data and answers through the API. Rocq: rocqchk -norec of every
# module, then a probe file that Requires (never Imports) the model, defines
# each answer as a kernel-checked term and writes one Redirect file per
# answer; the closure program CcReader.v (Ltac2) is compiled before and
# without the model. What a person reads in the pairs file comes from a
# second run, copied and never searched for a line; the law mark is a tactic
# script in a file of its own.
#
# A Rocq model:
# The Rocq form of "`lake build` is green with no `sorry`"
# (design/proove-with-rocq.md 3.5). Run from the project root; it needs
# `rocq` and `rocqchk` on PATH (the `rocq` SDK) and never runs `coqc`: a
# workshop has a second coqc, the Coq 8.20.1 of frama-c-sdk.
#
#   1. layout: the files of the model are, and only are, _RocqProject,
#      .gitignore, README.md, IDEALIZATIONS.md, AUDIT.md, PROPERTIES.tsv
#      (design/more-proofs-4.md §3.4) and .v files under
#      theories/ (with their build products X.vo, X.glob, .X.aux beside
#      them), and no theories/X.v beside a directory theories/X/ (a module
#      of X.v and a file of X/ would have one full name); _RocqProject is
#      `-Q theories <Root>` then the .v files, each
#      after the files it requires; every Require sentence is
#      `From Stdlib|<Root> Require [Import|Export] A B.C.` on a line of its own.
#   2. build: the sources, without any build product, are copied to an empty
#      directory and compiled there in the order of _RocqProject with
#      `rocq compile -Q theories <Root> theories/X.v`.
#   3. axioms: `Print Assumptions` on every name README.md grades [thm]
#      (resolved by bin/cc-lint.sh --model-names to the one theorem closed by
#      Qed that it names), printed fully qualified and at a width no line
#      reaches (`Set Printing Width`), prints `Closed under the
#      global context`, or an `Axioms:` list whose every name is an
#      idealization. An idealization is a code span of a home line of
#      IDEALIZATIONS.md, resolved by --model-names to the one declaration of
#      the model it names (a span that names two is a layout error), and an
#      axiom is accepted only when its full name is that declaration, declared
#      by an assumption keyword (Parameter, Axiom, …) outside any section and
#      module type, and Rocq confirms it: `About <full name>` places the
#      constant at the name of that declaration (`Declared in library <file's
#      module>, line <l>, characters <a>-<b>`, the place the reader gives),
#      and the .glob file the build wrote records the declaration there with
#      the kind `ax` (Axiom, Parameter, Conjecture: an admitted lemma is
#      `prf`, an admitted definition or Goal `def`, an instance `inst`, a
#      section variable or an admitted Let `var`, a module type's parameter
#      is placed in the module type). Or one of the four logical axioms of
#      the standard library by its full name (decision D5). `Locate <span>`
#      must find no object of the model but that declaration: Rocq's own
#      reading of the span, beside the linter's. Any other output fails.
#   4. rocqchk: `rocqchk -silent -o -Q theories <Root>` on every module exits
#      0, the axioms of its context summary (on stderr, full names) are
#      idealizations as in step 3, none listed twice, and its other lists
#      are empty (no type-in-type, no unsafe fixpoint, no assumed
#      positivity).
#
# The last line is MODEL-CHECK PASS or MODEL-CHECK FAIL. Exit 0 pass, 1
# fail, 2 usage or no Rocq toolchain. Only outputs seen from Rocq 9.2 are
# accepted (captured in a workshop on 2026-12-15); anything else fails.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
LINT="$(dirname "$0")/cc-lint.sh"
exec "$PY" - "$LINT" "$@" <<'PYCHECK'
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

LINT = sys.argv[1]
ARGS = sys.argv[2:]
TOP_FILES = {"_RocqProject", ".gitignore", "README.md", "IDEALIZATIONS.md", "AUDIT.md", "PROPERTIES.tsv",
             "ABSTRACTIONS.tsv", "RELIES.tsv"}
PRODUCT = re.compile(r"^(?:(?P<a>.+)\.(?:vo|glob)|\.(?P<b>.+)\.aux)$")
SEG = r"[A-Za-z0-9_][A-Za-z0-9_']*"
SOURCE = re.compile(rf"theories/(?:{SEG}/)*{SEG}\.v")
# The definition of `allContracts` (design/2026-12-17-2-fix.md §5c): a body
# that is one value repeated — `repeat`/`List.repeat`, `map` of a constant
# function, a list literal or cons chain of the same value, a recursive
# `Fixpoint`, or an alias of any of these — is a stub: the count theorem holds,
# the coverage does not. A legitimate body names one distinct declaration per
# outline key (`[contract_a; contract_b; …]`).
DEF_KW = r"(?:Definition|Fixpoint|CoFixpoint|Let)"
PREFIX = r"(?:Local|Global|Program|Polymorphic|Monomorphic)"
ATTR = r"#\[[^\]]*\]"
# An optional attribute (`#[local]`) and an optional
# Local|Global|Program|Polymorphic|Monomorphic prefix may precede the keyword
# (`Program Definition allContracts := …`). Comments and strings are blanked
# first (mask), so a keyword mentioned in a comment is not read.
DEF_NAME = re.compile(rf"(?m)^[ \t]*(?:{ATTR}[ \t]*)*(?:{PREFIX}[ \t]+)*{DEF_KW}[ \t]+"
                      r"([A-Za-z_][A-Za-z0-9_']*)\b")
# `Notation allContracts := (…)` defines a notation, not a declaration.
NOTATION = re.compile(rf"(?m)^[ \t]*(?:{ATTR}[ \t]*)*(?:{PREFIX}[ \t]+)*(?:Notation|Abbreviation)[ \t]+"
                      r"([A-Za-z_][A-Za-z0-9_']*)[ \t]*:=")
ALIAS = re.compile(r"[A-Za-z_][\w'.]*")
SIMPLE = re.compile(r"[A-Za-z_][\w'.]*|\d+")

def mask(text):
    """`text` with every `(* … *)` comment (which nests) and every `"…"`
    string replaced by spaces (newlines kept), so a scan never matches inside
    one."""
    out = list(text)
    i = 0
    while i < len(text):
        if text.startswith("(*", i):
            d, j = 1, i + 2
            while j < len(text) and d:
                if text.startswith("(*", j):
                    d, j = d + 1, j + 2
                elif text.startswith("*)", j):
                    d, j = d - 1, j + 2
                else:
                    j += 1
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        elif text[i] == '"':
            j = i + 1
            while j < len(text):
                if text[j] == '"':
                    if j + 1 < len(text) and text[j + 1] == '"':
                        j += 2
                        continue
                    j += 1
                    break
                j += 1
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        else:
            i += 1
    return "".join(out)

def skip_command(text, i):
    """The index of the period that ends the Rocq command starting at `i`, or
    None. Bracket nesting is tracked, and a period is a terminator only when
    whitespace or the end of the text follows it — so a qualified name
    (`Foo.bar`) or a field access (`r.(x)`) does not end the command. `text`
    is expected already masked (no comments or strings)."""
    depth = 0
    while i < len(text):
        c = text[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth = max(0, depth - 1)
        elif c == "." and depth == 0 and (i + 1 >= len(text) or text[i + 1].isspace()):
            return i
        i += 1
    return None

def definition_body(text, start):
    """The body of a definition whose keyword+name ends at `start`: everything
    between the first `:=` after it and the period that ends the command."""
    i = text.find(":=", start)
    if i == -1:
        return None
    j = skip_command(text, i + 2)
    return text[i + 2:j if j is not None else len(text)]

def read_masked(model, s):
    try:
        with open(os.path.join(model, s), encoding="utf-8", errors="replace") as f:
            return mask(f.read())
    except OSError:
        return None

def model_definitions(sources, model):
    """{name: (keyword, body)} for every Definition/Fixpoint/Let of the model,
    whatever attribute or Local/Global/Program prefix precedes the keyword."""
    out = {}
    for s in sources:
        text = read_masked(model, s)
        if text is None:
            continue
        for m in DEF_NAME.finditer(text):
            body = definition_body(text, m.end())
            if body is not None:
                out.setdefault(m.group(1), (m.group(0).strip().split()[-2], body.strip()))
    return out

def stub_notation(sources, model):
    """True when a `Notation allContracts := …` (or abbreviation) hides the
    list: it is not a declaration of contracts."""
    for s in sources:
        text = read_masked(model, s)
        if text is not None and any(m.group(1) == "allContracts" for m in NOTATION.finditer(text)):
            return True
    return False

def map_is_constant(body):
    """True when a `map` in `body` applies a lambda that ignores its binder
    (`map (fun _ => contract_a) …`). A binder-using lambda
    (`map (fun k => contract_for k) keys`) builds a distinct contract per key
    and is not flagged."""
    m = re.search(r"(?<![\w'])map\b", body)
    if not m:
        return False
    lam = re.search(r"\bfun\b\s+([^=()]*?)\s*=>", body[m.end():])
    if not lam:
        return False
    names = [b for b in lam.group(1).split() if b != "_" and re.fullmatch(r"[A-Za-z_]\w*", b)]
    rest = body[m.end() + lam.end():]
    return not names or not any(re.search(rf"(?<![\w']){re.escape(n)}\b", rest) for n in names)

def stub_body(body):
    """True when a definition body is one value repeated, not a distinct,
    named list."""
    if re.search(r"(?<![\w'])repeat\b", body):
        return True
    if map_is_constant(body):
        return True
    lit = re.fullmatch(r"\[\s*(.*?)\s*\]", body, re.S)
    if lit is not None:
        parts = [p.strip() for p in re.split(r"\s*[;\n]\s*", lit.group(1)) if p.strip()]
        if parts and len(set(parts)) == 1 and SIMPLE.fullmatch(parts[0]):
            return True
    if "::" in body:
        heads = [p.strip() for p in re.split(r"::", body) if p.strip() and p.strip() != "nil"]
        if heads and len(set(heads)) == 1 and SIMPLE.fullmatch(heads[0]):
            return True
    return False

def stub_definition(name, defs, seen=frozenset()):
    """True when `name` is a stub, following an alias of a stub."""
    if name not in defs or name in seen:
        return False
    kind, body = defs[name]
    if ALIAS.fullmatch(body):
        return stub_definition(body.rsplit(".", 1)[-1], defs, seen | {name})
    if kind in ("Fixpoint", "CoFixpoint"):
        # A recursive list cannot name distinct declarations per key: only the
        # loop body's one value is repeated.
        return True
    return stub_body(body)

def rocq_stub_allcontracts(model, sources):
    """True when `allContracts` is a stub. The machine gate fails closed rather
    than leave coverage to the auditor (§5c)."""
    return stub_definition("allContracts", model_definitions(sources, model)) or \
        stub_notation(sources, model)
# The four axioms of the standard library a model may rest on, each only as
# a recorded idealization (decision D5), by the names Rocq 9.2 prints.
# The same set is LOGICAL_AXIOMS of bin/cc-lint.sh.
LOGICAL = {"Stdlib.Logic.Classical_Prop.classic",
           "Stdlib.Logic.FunctionalExtensionality.functional_extensionality_dep",
           "Stdlib.Logic.PropExtensionality.propositional_extensionality",
           "Stdlib.Logic.ProofIrrelevance.proof_irrelevance"}
NAME = r"[A-Za-z_][\w'.]*"
# The keywords the reader gives a declaration that is an axiom of the model
# (outside any section and module type, where it gives `discharged`,
# `in-section` or `module-type`): the only ones whose declaration an
# idealization may admit.
ASSUMPTION = {"Parameter", "Parameters", "Axiom", "Axioms", "Conjecture", "Conjectures", "Variable",
              "Variables", "Hypothesis", "Hypotheses", "Context"}
# What `About <full name>` prints on 9.2 for an assumption, line by line,
# after `<name> :`, its type and a blank line (a theorem or a definition also
# has `<name> is opaque|transparent`, which is not one of them).
ABOUT_LINE = re.compile(r"\S+ is (?:not )?universe polymorphic|Arguments \S+.*|Expands to: Constant \S+|"
                        r"Declared in library \S+, line \d+, characters \d+-\d+")
PLACE = re.compile(r"(theories/(?:[A-Za-z0-9_][A-Za-z0-9_']*/)*[A-Za-z0-9_][A-Za-z0-9_']*\.v):(\d+):(\d+)-(\d+)")
# What `Locate <name>` prints on 9.2, line by line; at the gate's width the
# `(shorter name …)` of a hit is on the hit's line (seen), at 78 on the next.
LOCATE_HIT = re.compile(r"(Constant|Inductive|Constructor|Notation|Abbreviation|Ltac2?|Module Type|Module) (\S+)"
                        r"(?: \(shorter name to refer to it in current context is \S+\))?")
LOCATE_OTHER = re.compile(r"  \(shorter name to refer to it in current context is \S+\)|No object of (?:basename|suffix) \S+")
# The width of what Rocq prints in CcModelCheck.v: Rocq 9.2 accepts up to
# 1000000001 (seen), and a line of About is one line below it.
PRINT_WIDTH = 1000000
# The context summary of rocqchk -o (9.2): its headings, in order.
CHK_HEADS = ["Theory: Set is predicative", "Theory: Rewrite rules are not allowed", "Axioms:",
             "Constants/Inductives relying on type-in-type:",
             "Constants/Inductives relying on unsafe (co)fixpoints:",
             "Inductives whose positivity is assumed:"]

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

def die(msg, code=2):
    print(f"cc-model-check: {msg}", file=sys.stderr)
    sys.exit(code)

# Rocq runs with the environment the launcher gives a session (bin/cc-actor.sh
# session_env): PATH, LANG and an empty HOME, nothing else. So no ROCQPATH,
# COQPATH, ROCQLIB, COQLIB, OCAMLPATH or XDG_ variable adds a library, and no
# ~/.coqrc or ~/.config/coq/coqrc of the caller (which `rocq compile` loads)
# runs before the model: what the gate compiles is the model and the switch.
RUN_HOME = None

def run_env():
    global RUN_HOME
    if RUN_HOME is None:
        RUN_HOME = scratch_tmp("cc-model-check-home.")
    return {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "LANG": "C.UTF-8", "HOME": RUN_HOME}

# A scratch process (a build, the typed reader, a probe) runs under a shell
# that kills its whole process group when it gets SIGTERM, SIGHUP or SIGINT;
# the shell gets SIGTERM when this program dies (PR_SET_PDEATHSIG), also by
# SIGKILL. With bwrap, --die-with-parent does the same; without it, the
# `lean` jobs of `lake build` and a `lean --run` would outlive a caller that
# was killed (review 1 of the implementation, nit 14).
SCRATCH_SH = 'trap "kill -KILL 0" TERM HUP INT; "$@" & c=$!; wait $c; exit $?'

def scratch_start(parent):
    """In the child, before exec: a session (and process group) of its own,
    and SIGTERM when the parent dies (and exit if it already has)."""
    os.setsid()
    try:
        import ctypes
        ctypes.CDLL(None, use_errno=True).prctl(1, 15)      # PR_SET_PDEATHSIG, SIGTERM
    except (OSError, AttributeError):
        pass
    if os.getppid() != parent:
        os._exit(127)

# Every scratch process runs under a memory cap and a timeout (Appendix J,
# J23): the reader prints a tree of a shared term, a build or a probe
# elaborates what the model wrote, and an uncapped `lean` once took a host
# down. CC_SCRATCH_MEMORY (default 6G; `off`: no cap) caps the process and
# all it starts together: a transient systemd scope of that MemoryMax,
# without swap, when the caller's user manager answers and the scope's own
# memory.max is that cap; the scope is killed whole when the command ends,
# so nothing it started outlives it. Else the reader polls (every 20 ms at
# first, then every 250 ms) the resident memory of the group and the files
# of its scratch directories on a tmpfs, and kills the group past the cap:
# a best effort, which a fast allocation overshoots between two polls,
# which does not count the sandbox's own /tmp, and which a process that
# leaves the session (setsid and a double fork, possible without bwrap)
# escapes. An address-space limit is no cap for Lean: it cannot start a
# thread under one. CC_SCRATCH_TIMEOUT (default 3600 s) kills the group
# too. The reader keeps at most SCRATCH_OUTPUT bytes of each stream: past
# it the group is killed and the run fails (ScratchOutput), so a capped
# process cannot pour its output into the uncapped reader, and a cut
# answer is never read. The answer files of a Rocq probe are bounded the
# same way, each, and in all what the reader keeps of them (probe_answer).
SCRATCH_SCOPE = {}
SCRATCH_DIRS = []
SCRATCH_OUTPUT = 64 * 1024 * 1024

class ScratchOutput(Exception):
    """A scratch process wrote more than SCRATCH_OUTPUT bytes to `stream`
    (or to one answer file of a probe); `head`: its first bytes. With
    `what`, the reason is `what` and the first bytes instead (the answers
    of a probe that the reader keeps hold more in all: probe_answer)."""
    def __init__(self, stream, head, what=None):
        super().__init__(f"{what or f'a scratch process wrote more than {SCRATCH_OUTPUT} bytes to {stream}'} "
                         f"(its first bytes: {head[:80]!r})")

def scratch_tmp(prefix):
    """A scratch directory (tempfile.mkdtemp), whose files on a tmpfs the
    poll counts."""
    d = tempfile.mkdtemp(prefix=prefix)
    SCRATCH_DIRS.append(d)
    return d

def scratch_bytes(mem):
    """The bytes of `<n>[K|M|G]`, or None."""
    m = re.fullmatch(r"([1-9]\d*)([KMG]?)", mem)
    return int(m.group(1)) * 1024 ** " KMG".index(m.group(2) or " ") if m else None

def scratch_limits():
    """(the cap in bytes or None, its text, the timeout in seconds), of the
    environment of the caller."""
    mem = os.environ.get("CC_SCRATCH_MEMORY", "6G").strip()
    secs = os.environ.get("CC_SCRATCH_TIMEOUT", "3600").strip()
    if not (scratch_bytes(mem) or mem == "off") or not re.fullmatch(r"[1-9]\d*", secs):
        die("CC_SCRATCH_MEMORY is <n>[K|M|G] or off, CC_SCRATCH_TIMEOUT a number of seconds")
    return scratch_bytes(mem), mem, int(secs)

def scratch_scope(mem):
    """The systemd-run words that start a command in a scope of MemoryMax
    `mem` (a `--unit=<name>`, `--` and the command follow), or [] when the
    user manager of the caller does not answer, or when its scope does not
    apply the cap (no memory controller delegated to it: the scope's own
    memory.max is not `mem`). The last is said once on stderr."""
    if mem not in SCRATCH_SCOPE:
        SCRATCH_SCOPE[mem] = []
        sd, rt = shutil.which("systemd-run"), os.environ.get("XDG_RUNTIME_DIR", "")
        if sd and rt and os.path.exists(os.path.join(rt, "bus")):
            pre = [sd, "--user", "--scope", "--quiet", "-p", f"MemoryMax={mem}", "-p", "MemorySwapMax=0",
                   "-p", "OOMPolicy=continue"]
            probe = 'cat "/sys/fs/cgroup$(sed -n "s/^0:://p" /proc/self/cgroup)/memory.max"'
            try:
                r = subprocess.run(pre + ["--", "sh", "-c", probe], capture_output=True, text=True,
                                   stdin=subprocess.DEVNULL, timeout=60,
                                   env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "XDG_RUNTIME_DIR": rt})
                got = r.stdout.strip() if r.returncode == 0 else f"(exit {r.returncode})"
            except (OSError, subprocess.TimeoutExpired) as e:
                got = type(e).__name__
            if got == str(scratch_bytes(mem)):
                SCRATCH_SCOPE[mem] = pre
            else:
                print(f"cc-model-check: a systemd scope does not apply MemoryMax={mem} here (its memory.max: "
                      f"{got[:40]!r}); the reader polls the memory of each scratch process instead, a best effort "
                      "(Appendix J, J23)", file=sys.stderr)
    return SCRATCH_SCOPE[mem]

def scratch_tmpfs(dirs):
    """Those of the directories `dirs` that are on a tmpfs (whose pages no
    process holds as resident), by /proc/self/mountinfo."""
    mounts = []
    try:
        with open("/proc/self/mountinfo", encoding="utf-8", errors="replace") as f:
            for l in f:
                a, b = l.split(" - ", 1)
                mounts.append((a.split()[4], b.split()[0]))
    except (OSError, IndexError, ValueError):
        return []
    out = []
    for d in dirs:
        rp, fs = os.path.realpath(d), None
        for point, kind in mounts:
            if rp == point or rp.startswith(point.rstrip("/") + "/"):
                if fs is None or len(point) >= len(fs[0]):
                    fs = (point, kind)
        if fs and fs[1] == "tmpfs" and os.path.isdir(d):
            out.append(d)
    return out

def scratch_rss(top, dirs=()):
    """The resident bytes of the process `top`, of the processes of its
    session and of their descendants (a sandbox's own init among them), and
    the bytes of the files under `dirs` (the scratch directories on a
    tmpfs)."""
    procs = {}
    for d in os.listdir("/proc"):
        if d.isdigit():
            try:
                with open(f"/proc/{d}/stat", encoding="utf-8", errors="replace") as f:
                    w = f.read().rsplit(")", 1)[1].split()
                procs[int(d)] = (int(w[1]), int(w[3]), int(w[21]))
            except (OSError, IndexError, ValueError):
                continue
    mine = {q for q, (_, sid, _) in procs.items() if sid == top} | {top}
    grew = True
    while grew:
        more = {q for q, (pp, _, _) in procs.items() if pp in mine} - mine
        grew = bool(more)
        mine |= more
    used = sum(procs[q][2] for q in mine if q in procs) * os.sysconf("SC_PAGE_SIZE")
    for d in dirs:
        for at, subs, files in os.walk(d):
            for n in files + subs:
                try:
                    used += os.lstat(os.path.join(at, n)).st_blocks * 512
                except OSError:
                    pass
    return used

def run_scratch(cmd, cwd=None, env=None, timeout=None):
    """subprocess.run(cmd, capture_output=True, text=True, stdin=DEVNULL) for
    a scratch process: under the memory cap, its process group (and its
    scope) killed whole past the cap, past SCRATCH_OUTPUT bytes on one
    stream (then ScratchOutput: no text of it is returned), on a timeout,
    on any exception, and when the command ends (a job it left behind)."""
    import secrets
    import selectors
    import signal
    import time
    cap, mem, secs = scratch_limits()
    timeout = timeout or secs
    scope = scratch_scope(mem) if cap else []
    cmd, unit, rt = list(cmd), None, os.environ.get("XDG_RUNTIME_DIR", "")
    if scope:
        # systemd-run asks the caller's user manager; the command gets the
        # environment it was given, and nothing more.
        if env is not None and "XDG_RUNTIME_DIR" not in env:
            cmd = ["env", "-u", "XDG_RUNTIME_DIR"] + cmd
            env = dict(env, XDG_RUNTIME_DIR=rt)
        unit = f"cc-scratch-{os.getpid()}-{secrets.token_hex(6)}.scope"
        cmd = scope + [f"--unit={unit}", "--"] + cmd
    watch = cap if cap and not scope else None
    dirs = scratch_tmpfs(SCRATCH_DIRS) if watch else []
    # The shell exports PWD; a scrubbed environment does not hold it.
    sh = SCRATCH_SH if env is None or "PWD" in env else "unset PWD; " + SCRATCH_SH
    p = subprocess.Popen(["sh", "-c", sh, "sh"] + cmd, cwd=cwd, env=env,
                         stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         preexec_fn=lambda parent=os.getpid(): scratch_start(parent))
    def kill():
        try:
            os.killpg(p.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass
        sc = shutil.which("systemctl") if unit else None
        if sc:
            try:
                subprocess.run([sc, "--user", "kill", "--signal=SIGKILL", unit], capture_output=True,
                               stdin=subprocess.DEVNULL, timeout=60,
                               env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "XDG_RUNTIME_DIR": rt})
            except (OSError, subprocess.TimeoutExpired):
                pass
    kept = {p.stdout: bytearray(), p.stderr: bytearray()}
    names = {p.stdout: "its stdout", p.stderr: "its stderr"}
    sel = selectors.DefaultSelector()
    for f in kept:
        sel.register(f, selectors.EVENT_READ)
    now = time.monotonic()
    end, poll, step, over, cut, ended = now + timeout, now, 0.02, False, None, None
    try:
        while sel.get_map() or p.poll() is None:
            now = time.monotonic()
            if now >= end:
                raise subprocess.TimeoutExpired(cmd, timeout)
            if watch and not over and now >= poll:
                if scratch_rss(p.pid, dirs) > watch:
                    over = True
                    kill()
                step = min(step * 2, 0.25)
                poll = now + step
            if ended is None and p.poll() is not None:
                # The command ended: what it left behind dies, and a pipe
                # that one held is read no further than a second on.
                ended = now
                kill()
            if ended is not None and now > ended + 1:
                break
            wake = min(end, poll if watch and not over else end, now + 0.25) - now
            if not sel.get_map():
                time.sleep(max(wake, 0.001))
                continue
            for key, _ in sel.select(max(wake, 0.001)):
                f = key.fileobj
                b = os.read(key.fd, 1 << 20)
                if not b:
                    sel.unregister(f)
                elif cut is None:
                    kept[f] += b
                    if len(kept[f]) > SCRATCH_OUTPUT:
                        cut = (names[f], bytes(kept[f][:200]))
                        kept = {g: bytearray() for g in kept}
                        kill()
        if cut:
            raise ScratchOutput(*cut)
    except BaseException:
        kill()
        p.wait()
        raise
    finally:
        sel.close()
        p.stdout.close()
        p.stderr.close()
    if ended is None:
        kill()
    def text(b):
        # as text=True does: UTF-8 (C.UTF-8, the locale of a scratch
        # process), universal newlines
        return b.decode("utf-8", "replace").replace("\r\n", "\n").replace("\r", "\n")
    out, err = text(kept[p.stdout]), text(kept[p.stderr])
    if over:
        err += f"\nkilled: out of memory, past the cap CC_SCRATCH_MEMORY={mem}\n"
    return subprocess.CompletedProcess(cmd, p.returncode, out, err)

def run(cmd, cwd=None):
    try:
        return run_scratch(cmd, cwd=cwd, env=run_env())
    except (OSError, subprocess.TimeoutExpired, ScratchOutput) as e:
        return subprocess.CompletedProcess(cmd, 127, "", f"{type(e).__name__}: {e}")

def capped(r):
    """` (…)` when a scratch process `r` looks stopped by the memory cap: killed
    (the scope's OOM killer) or out of memory (RLIMIT_AS), else ``."""
    if r.returncode in (137, -9) or re.search(r"out of memory|bad_alloc|MemoryError|Cannot allocate memory",
                                              (r.stdout or "") + (r.stderr or ""), re.I):
        return f" (killed or out of memory: the cap of a scratch process, CC_SCRATCH_MEMORY={scratch_limits()[1]})"
    return ""

def tail(text, n=6):
    return " | ".join(l.strip() for l in text.strip().split("\n")[-n:] if l.strip())[:600]

def toolchain():
    rocq, chk = shutil.which("rocq"), shutil.which("rocqchk")
    if not rocq or not chk:
        die("rocq and rocqchk must be on PATH (the rocq SDK)")
    v = run([rocq, "-print-version"])
    m = re.fullmatch(r"(\d+(?:\.\d+)+) (\d+(?:\.\d+)+)\s*", v.stdout)
    if v.returncode != 0 or not m or int(m.group(1).split(".")[0]) < 9:
        die(f"`rocq -print-version` does not print a Rocq 9 version: {tail(v.stdout + v.stderr)}")
    return rocq, chk, m.group(1), m.group(2)

def identity():
    """`Rocq <version> (OCaml <version>) rocq-stdlib <version>`; the standard
    library's version is that of the opam package of the switch that holds
    rocq (the rocq SDK), or `unknown`."""
    rocq, _, rv, ov = toolchain()
    w = run([rocq, "-where"]).stdout.strip()
    prefix = os.path.dirname(os.path.dirname(w)) if w else ""
    pk = os.path.join(prefix, ".opam-switch", "packages")
    found = sorted(n[len("rocq-stdlib."):] for n in (os.listdir(pk) if os.path.isdir(pk) else [])
                   if re.fullmatch(r"rocq-stdlib\.\d+(?:\.\d+)+", n))
    return f"Rocq {rv} (OCaml {ov}) rocq-stdlib {found[-1] if len(found) == 1 else 'unknown'}"

def allowed_name(p, ideal, confirmed):
    """Whether the axiom `p`, a full name, is an idealization: the
    declaration of the model a span of IDEALIZATIONS.md resolves to, by an
    assumption keyword, that Rocq confirmed (confirm_axiom), or a logical
    axiom a span names in full."""
    kw = ideal.get(p)
    return (kw in ASSUMPTION and p in confirmed) or (kw == "logical" and p in LOGICAL)

def confirm_axiom(full, place, root, about, tmp):
    """None when Rocq says that `full` is an axiom declared where the reader
    places it: `About` (on 9.2) places the constant `full` in the library of
    the reader's file, at the reader's line and byte columns, and the .glob
    file of that compile records there a declaration of kind `ax` of the
    last component of `full`, in the module path between the file's module
    and that component. Else why not."""
    m = PLACE.fullmatch(place)
    if not m:
        return f"no place of its declaration ({place})"
    rel, line, a, b = m.group(1), int(m.group(2)), int(m.group(3)), int(m.group(4))
    lib = ".".join([root] + rel[len("theories/"):-2].split("/"))
    lines = about.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    # `<full name> :` and its type, on one or more lines, up to a blank line.
    if not lines or not lines[0].startswith(full + " :") or "" not in lines:
        return f"an output of About that is not known: {tail(about, 2)!r}"
    rest = lines[lines.index("") + 1:]
    for l in rest:
        if not ABOUT_LINE.fullmatch(l):
            return f"an output of About that is not known: {l[:120]!r}"
    want = [f"Expands to: Constant {full}", f"Declared in library {lib}, line {line}, characters {a}-{b}"]
    got = [l for l in rest if l.startswith(("Expands to:", "Declared in library"))]
    if got != want:
        return f"About places it elsewhere: {' | '.join(got) or 'nowhere'}"
    try:
        src = open(os.path.join(tmp, rel), "rb").read()
        glob = open(os.path.join(tmp, rel[:-2] + ".glob"), encoding="utf-8", errors="replace").read()
    except OSError:
        return "no .glob file of its module"
    bol = sum(len(x) + 1 for x in src.split(b"\n")[:line - 1])
    span = f"{bol + a}:{bol + b - 1}"
    mid = full[len(lib) + 1:].rsplit(".", 1)
    path, short = (mid[0], mid[1]) if len(mid) == 2 else ("<>", mid[0])
    found = [g.split() for g in glob.split("\n") if len(g.split()) == 4 and g.split()[1] == span]
    if found != [["ax", span, path, short]]:
        return (f"the .glob file records {' | '.join(' '.join(f) for f in found) or 'nothing'} at bytes {span}, "
                f"not `ax {span} {path} {short}` (an Axiom, Parameter or Conjecture)")
    return None

def read_locate(text, root, want):
    """None when `Locate` found no object of the model other than `want`;
    else why."""
    hits = []
    for l in text.split("\n"):
        if not l:
            continue
        m = LOCATE_HIT.fullmatch(l)
        if m:
            hits.append(m.group(2))
        elif not LOCATE_OTHER.fullmatch(l):
            return f"an output of Locate that is not known: {l[:120]!r}"
    other = sorted(h for h in hits if h.startswith(root + ".") and h != want)
    return f"also names {' '.join(other)}" if other else None

def read_assumptions(text, ideal, confirmed):
    """None when the output of one Print Assumptions is the closed line or
    an Axioms: list of idealizations; else why not."""
    if text == "Closed under the global context\n":
        return None
    lines = text.split("\n")
    if lines[-1] == "":
        lines.pop()
    if not lines or lines[0] != "Axioms:":
        return f"an output that is not known: {tail(text, 2)!r}"
    names = []
    for l in lines[1:]:
        m = re.fullmatch(rf"({NAME}) :(?: .*)?", l)
        if m:
            names.append(m.group(1))
        elif not l.startswith("  "):
            return f"an output that is not known: {l[:120]!r}"
    if not names:
        return "an Axioms: list with no name"
    twice = sorted({n for n in names if names.count(n) > 1})
    if twice:
        return f"a name listed twice (two objects of one full name): {' '.join(twice)}"
    bad = [n for n in names if not allowed_name(n, ideal, confirmed)]
    return f"rests on {' '.join(bad)}, which IDEALIZATIONS.md does not name as an axiom Rocq confirms" if bad else None

def read_rocqchk(text, ideal, confirmed, under=None):
    """(why the summary is refused or None, the axioms it lists). With
    `under` (the root of the model, `rocqchk -norec` of the typed reader),
    only the axioms under `<under>.` are judged: the library is not checked
    again in that run (rule A3)."""
    lines = text.split("\n")
    try:
        i = lines.index("CONTEXT SUMMARY")
    except ValueError:
        return "no CONTEXT SUMMARY", []
    if lines[i + 1] != "===============" or any(l.strip() for l in lines[:i]):
        return "a summary that is not known", []
    body = [l for l in lines[i + 2:] if l.strip()]
    heads, cur, items = [], None, {}
    for l in body:
        if l.startswith("* "):
            h = l[2:]
            key = next((k for k in CHK_HEADS if h == k or h.startswith(k + " ")), None)
            if key is None:
                return f"a section that is not known: {h[:80]!r}", []
            heads.append(key)
            cur = key
            rest = h[len(key):].strip()
            items[key] = []
            if rest and rest != "<none>":
                return f"{key} {rest[:80]}", []
        elif l.startswith("    ") and cur is not None and re.fullmatch(NAME, l.strip()):
            items[cur].append(l.strip())
        else:
            return f"a line that is not known: {l[:80]!r}", []
    if heads != CHK_HEADS:
        return "the sections are not those of Rocq 9.2", []
    for k in CHK_HEADS[3:]:
        if items[k]:
            return f"{k} {' '.join(items[k])}", []
    axioms = items["Axioms:"]
    # One full name for two objects (theories/A.v with a Module B beside
    # theories/A/B.v): the names are compared as text, so refuse it.
    twice = sorted({n for n in axioms if axioms.count(n) > 1})
    if twice:
        return f"a name listed twice (two objects of one full name): {' '.join(twice)}", axioms
    bad = [n for n in axioms if not allowed_name(n, ideal, confirmed)
           and (under is None or n.startswith(under + "."))]
    if bad:
        return f"axioms that are not idealizations: {' '.join(bad)}", axioms
    return None, axioms

def check(model):
    out, ok = [], True
    def line(s):
        print(s, flush=True)
    rocq, chk, _, _ = toolchain()
    line(f"identity: {identity()}")
    if not os.path.isdir(model):
        die(f"{model}/ is not a directory")
    # 1. layout
    why, sources = [], []
    for r_, ds, fs in os.walk(model):
        rel_dir = os.path.relpath(r_, model)
        for d in ds:
            q = os.path.join(rel_dir, d) if rel_dir != "." else d
            if os.path.islink(os.path.join(r_, d)) or not (q == "theories" or q.startswith("theories/")):
                why.append(f"{q}/ is not under theories/")
        ds[:] = [d for d in ds if not os.path.islink(os.path.join(r_, d))]
        names = set(fs)
        for n in sorted(fs):
            q = os.path.normpath(os.path.join(rel_dir, n))
            p = os.path.join(r_, n)
            m = PRODUCT.match(n)
            if os.path.islink(p) or not os.path.isfile(p):
                why.append(f"{q} is not a regular file")
            elif rel_dir == "." and n in TOP_FILES:
                continue
            elif q.startswith("theories/") and SOURCE.fullmatch(q):
                sources.append(q)
            elif q.startswith("theories/") and m and f"{m.group('a') or m.group('b')}.v" in names:
                continue
            else:
                why.append(f"{q} is not a file a model holds")
    if not os.path.isfile(os.path.join(model, "_RocqProject")):
        why.append("no _RocqProject")
    # theories/A.v and theories/A/: a `Module B` of A.v and A/B.v would be two
    # objects of one full name, ToyModel.A.B.x, and the gate compares names
    # as text. Refused here rather than left to Rocq refusing to load both.
    for s in sorted(sources):
        if os.path.isdir(os.path.join(model, s[:-2])):
            why.append(f"{s} and the directory {s[:-2]}/ give two modules one name prefix")
    names = subprocess.run([LINT, "--model-names", model], capture_output=True, text=True,
                           stdin=subprocess.DEVNULL)
    if names.returncode not in (0, 1) or not names.stdout.startswith("root "):
        line(f"layout: FAIL bin/cc-lint.sh --model-names did not run: {tail(names.stderr)}")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    info = [l.split(" ", 1) for l in names.stdout.strip().split("\n") if " " in l]
    # Exit 1 is the printer's answer only with an error line: a crash of the
    # linter (a Python traceback, exit 1) is not a model without errors.
    if names.returncode == 1 and not any(k == "error" for k, _ in info):
        line(f"layout: FAIL bin/cc-lint.sh --model-names failed: {tail(names.stderr)}")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    root = next(v for k, v in info if k == "root")
    thms = [v for k, v in info if k == "thm"]
    # ideal <full name> <keyword> <span as written> <place>
    ideal_rows = [v.split() for k, v in info if k == "ideal"]
    # Every name goes into a .v file the gate compiles: only qualified names.
    qualid = re.compile(r"[A-Za-z_][\w']*(?:\.[A-Za-z_][\w']*)*")
    if any(len(r) != 4 or not qualid.fullmatch(r[0]) or not qualid.fullmatch(r[2]) or
           not (r[3] == "-" or PLACE.fullmatch(r[3])) for r in ideal_rows) or \
            not all(qualid.fullmatch(q) for q in thms):
        line("layout: FAIL bin/cc-lint.sh --model-names printed a name that is not read")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    ideal = {q: kw for q, kw, _, _ in ideal_rows}
    reqs = {v.split()[0]: v.split()[1:] for k, v in info if k == "requires"}
    errors = [v for k, v in info if k == "error"]
    order = []
    if os.path.isfile(os.path.join(model, "_RocqProject")):
        rp = open(os.path.join(model, "_RocqProject"), encoding="utf-8", errors="replace").read()
        lines = rp.split("\n")
        if lines and lines[-1] == "":
            lines.pop()
        if not lines or not re.fullmatch(r"-Q theories [A-Z][A-Za-z0-9_]*", lines[0]):
            why.append("the first line of _RocqProject is not `-Q theories <Root>`")
        order = lines[1:]
        for l in order:
            if l == "":
                why.append("_RocqProject: a blank line follows `-Q theories <Root>`: drop the blank "
                           "line (the first line is `-Q theories <Root>`, then one `theories/….v` per "
                           "line, with no blank line)")
            elif not SOURCE.fullmatch(l):
                why.append(f"_RocqProject: {l[:80]!r} is not a path theories/….v")
        if sorted(order) != sorted(set(order)) or set(order) != set(sources):
            why.append("_RocqProject does not list each .v file under theories/ once")
        seen = set()
        for l in order:
            for d in reqs.get(l, []):
                if d not in seen:
                    why.append(f"_RocqProject: {l} comes before {d}, which it requires")
            seen.add(l)
    if rocq_stub_allcontracts(model, order):
        why.append("allContracts is a stub (one value repeated, e.g. `repeat defaultContract N`): "
                   "the count theorem is not a coverage check — one distinct, named contract per "
                   "outline key is required (design/2026-12-17-2-fix.md §5c)")
    # §5i: a silent zero reads as success. When the linter itself reported no
    # error, a README that graded nothing and an IDEALIZATIONS.md whose home
    # lines resolved to nothing are failures, not passes.
    if not errors:
        if not thms:
            why.append("README.md grades 0 [thm]: the tag and the name must share one block (a "
                       "`[thm]` heading with its names on a later bullet flushes the block, and the "
                       "linter reads nothing) — grade each property in a block owned by its tag")
        ideal_file = os.path.join(model, "IDEALIZATIONS.md")
        if os.path.isfile(ideal_file):
            try:
                homes = len(re.findall(r"(?m)^- I\d+ — ",
                                       open(ideal_file, encoding="utf-8", errors="replace").read()))
            except OSError:
                homes = 0
            if homes and not ideal_rows:
                why.append(f"IDEALIZATIONS.md holds {homes} home line(s) but 0 idealizations were "
                           "located: each home line names its declaration in a code span on one "
                           "physical line (`- I<n> — <name>: `<decl>` …`)")
    why += errors
    if why:
        line(f"layout: FAIL {why[0]}" + (f" (+{len(why) - 1})" if len(why) > 1 else ""))
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    line(f"layout: ok ({len(order)} files, root {root}, {len(thms)} [thm], {len(ideal_rows)} idealization names)")
    # 2. build, from the sources only, in an empty directory
    tmp = scratch_tmp("cc-model-check.")
    try:
        shutil.copyfile(os.path.join(model, "_RocqProject"), os.path.join(tmp, "_RocqProject"))
        for s in order:
            os.makedirs(os.path.dirname(os.path.join(tmp, s)), exist_ok=True)
            shutil.copyfile(os.path.join(model, s), os.path.join(tmp, s))
        for s in order:
            r = run([rocq, "compile", "-Q", "theories", root, s], cwd=tmp)
            if r.returncode != 0:
                line(f"build: FAIL {s}: {tail(r.stdout + r.stderr)}")
                line("MODEL-CHECK FAIL")
                sys.exit(1)
        line(f"build: ok ({len(order)} files)")
        # 3. Print Assumptions on every [thm], one output file each
        mods = [s[len("theories/"):-2].replace("/", ".") for s in order]
        # Fully qualified: each axiom is printed by its full name, which is
        # compared with the full name of an idealization's declaration.
        spans = [(q, x) for q, kw, x, _ in ideal_rows if kw != "logical"]
        # Each declaration an idealization may admit as an axiom: Rocq says
        # where it is (About), and the .glob file of the build how (ax).
        asks = [(q, w) for q, kw, _, w in ideal_rows if kw in ASSUMPTION]
        # A width no line reaches: at the default (78) Rocq 9.2 breaks a long
        # name's `Expands to: Constant⏎ <name>` and `Declared in⏎library …`,
        # which the readers refuse (seen in a workshop, 2026-12-15).
        text = f"From {root} Require {' '.join(mods)}.\nSet Printing Fully Qualified.\n" \
            f"Set Printing Width {PRINT_WIDTH}.\n" + "".join(
            f'Redirect "cc-pa-{i}" Print Assumptions {q}.\n' for i, q in enumerate(thms)) + "".join(
            f'Redirect "cc-loc-{i}" Locate {x}.\n' for i, (q, x) in enumerate(spans)) + "".join(
            f'Redirect "cc-about-{i}" About {q}.\n' for i, (q, w) in enumerate(asks))
        with open(os.path.join(tmp, "CcModelCheck.v"), "w") as f:
            f.write(text)
        r = run([rocq, "compile", "-Q", "theories", root, "CcModelCheck.v"], cwd=tmp)
        bad, confirmed = [], set()
        if r.returncode != 0 or r.stdout.strip():
            bad.append(f"Print Assumptions did not run: {tail(r.stdout + r.stderr)}")
        else:
            for i, (q, place) in enumerate(asks):
                p = os.path.join(tmp, f"cc-about-{i}.out")
                got = open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
                w = confirm_axiom(q, place, root, got, tmp)
                if w:
                    bad.append(f"Rocq does not confirm {q} as an axiom declared at {place}: {w}")
                else:
                    confirmed.add(q)
            closed = 0
            for i, q in enumerate(thms):
                p = os.path.join(tmp, f"cc-pa-{i}.out")
                got = open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
                w = read_assumptions(got, ideal, confirmed)
                if w:
                    bad.append(f"{q}: {w}")
                closed += got == "Closed under the global context\n"
            for i, (q, x) in enumerate(spans):
                p = os.path.join(tmp, f"cc-loc-{i}.out")
                got = open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
                w = read_locate(got, root, q) if got else "Locate printed nothing"
                if w:
                    bad.append(f"the idealization `{x}` (resolved to {q}): {w}")
        if bad:
            line(f"axioms: FAIL {bad[0]}" + (f" (+{len(bad) - 1})" if len(bad) > 1 else ""))
            ok = False
        else:
            line(f"axioms: ok ({len(thms)} [thm]: {closed} closed, {len(thms) - closed} on idealizations; "
                 f"{len(spans)} idealization names located, {len(confirmed)} confirmed as axioms)")
        # 4. the independent checker
        r = run([chk, "-silent", "-o", "-Q", "theories", root] + [f"{root}.{m}" for m in mods], cwd=tmp)
        # rocqchk 9.2 prints its context summary on stderr, and nothing on stdout.
        w, axioms = read_rocqchk(r.stderr, ideal, confirmed)
        if r.stdout.strip():
            w = w or f"an output on stdout: {tail(r.stdout, 2)}"
        if r.returncode != 0:
            w = f"exit {r.returncode}: {tail(r.stdout + r.stderr)}"
        if w:
            line(f"rocqchk: FAIL {w}")
            ok = False
        else:
            line(f"rocqchk: ok (axioms: {' '.join(axioms) or 'none'})")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    line("MODEL-CHECK PASS" if ok else "MODEL-CHECK FAIL")
    sys.exit(0 if ok else 1)

# --------------------------------------------------------------------------
# --depth: the typed reader of a model of depth format 1 (design/more-proofs-4.md
# §3.5, rule C-D9; the typed file's one home is
# cc7-sl/references/report-format.md, *The typed file*). It copies the
# sources to an empty directory, builds there, generates scratch files
# outside the model (Appendix C) and elaborates them; where bwrap works the
# copy is the stage of a sandbox (read-only root, the copy writable, the
# network shared, as for a model session). It writes
# PREFIX-cc7/repro/depth-typed-<12 hex>.txt and properties-<12 hex>.md, named by
# the model's digest; run again on the same model it writes the same bytes,
# or prints DEPTH-CHECK MISMATCH and exits 1.

PROPERTIES_HEADER = ["property", "component", "kind", "system", "theorem", "excludes", "grade", "reason"]
LEAN_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
DEPTH_USAGE = "usage: bin/cc-model-check.sh --depth PREFIX-formal[.next] [--systems] [--closures]"

def properties_rows(model):
    """The rows of PROPERTIES.tsv as dicts, or [] (the lexer judges the file)."""
    try:
        lines = open(os.path.join(model, "PROPERTIES.tsv"), encoding="utf-8").read().split("\n")
    except (OSError, UnicodeDecodeError):
        return []
    if not lines or lines[0].split("\t") != PROPERTIES_HEADER:
        return []
    rows = []
    for l in lines[1:]:
        cells = l.split("\t")
        if len(cells) == len(PROPERTIES_HEADER):
            rows.append(dict(zip(PROPERTIES_HEADER, cells)))
    return sorted(rows, key=lambda r: int(r["property"][1:]) if re.fullmatch(r"P\d+", r["property"]) else 0)

# A key of the outline (a C function), as a RELIES.tsv row names one: it is
# a word of a question of the reader (review 3 of the implementation, nit 6).
KEY_CELL = r"[A-Za-z_][A-Za-z0-9_]*"

def cells_ok(rows, name, col, pat, what, fails):
    """The rows whose `col` cell is of the pattern `pat` (`what` names it);
    any other row is dropped and failed before a question or a probe is
    built from it (review 2 of the implementation, nit 5: a cell `P1 ok`
    went into a question, a `"` into a string of a probe)."""
    out = []
    for r in rows:
        if re.fullmatch(pat, r[col]):
            out.append(r)
        else:
            fails.append(f"{name}: a row whose {col} is not {what}: {r[col][:40]!r}")
    return out

def idealization_spans(model):
    """The code spans of the home lines of IDEALIZATIONS.md."""
    try:
        text = open(os.path.join(model, "IDEALIZATIONS.md"), encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        return set()
    out = set()
    for l in text.split("\n"):
        if re.match(r"- I\d+ \u2014 ", l):
            out.update(s.strip() for s in re.findall(r"`([^`\n]+)`", l))
    return out

def idealization_homes(model):
    """{I<n>: the code spans of its home line} of IDEALIZATIONS.md."""
    try:
        text = open(os.path.join(model, "IDEALIZATIONS.md"), encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        return {}
    out = {}
    for l in text.split("\n"):
        m = re.match(r"- (I\d+) \u2014 ", l)
        if m:
            out.setdefault(m.group(1), set()).update(s.strip() for s in re.findall(r"`([^`\n]+)`", l))
    return out

def lexer_decls(model):
    """The declarations of the model as its lexer reads them, the list
    `bin/cc-lint.sh --model-decls` prints (§5.3, *Closure*; Appendix J, J6
    and J17), in both languages."""
    dm = subprocess.run([LINT, "--model-decls", model], capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if dm.returncode != 0:
        die(f"bin/cc-lint.sh --model-decls fails: {tail(dm.stdout + dm.stderr)}")
    return [l[5:] for l in dm.stdout.split("\n") if l.startswith("decl ")]

def outline_keys(prefix):
    try:
        data = json.load(open(f"{prefix}-fun.json", encoding="utf-8"))
        return set(data["fun"]) if isinstance(data.get("fun"), dict) else None
    except (OSError, ValueError, AttributeError):
        return None

def bwrap_ok():
    b = shutil.which("bwrap")
    if not b:
        return None
    r = subprocess.run([b, "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "true"],
                       capture_output=True, stdin=subprocess.DEVNULL)
    return b if r.returncode == 0 else None

SYSTEM_DIRS = ("/usr", "/bin", "/sbin", "/lib", "/lib32", "/lib64", "/etc")

def toolchain_root(d):
    """True for the prefix of a toolchain: an elan home (toolchains/), an
    opam switch (.opam-switch/) or a Rocq installation (lib/rocq-core or
    lib/coq). A generic prefix such as ~/.local is not one (review 3, nit 2):
    the tool file alone is bound there."""
    return any(os.path.isdir(os.path.join(d, x)) for x in ("toolchains", ".opam-switch", "lib/rocq-core", "lib/coq"))

def toolchain_binds(env, tools):
    """(paths to bind read-only, PATH inside) for the tools a reader runs
    (review 2, finding 5). For each tool as PATH finds it, and as its real
    path: the prefix of its bin/ directory when it is a toolchain_root (an
    elan home, an opam switch) and not the root, $HOME, an ancestor of
    $HOME or of the project; else the file alone. ELAN_HOME, under the same
    rule. Never the
    neighbours of a PATH directory, so ~/bin on PATH binds no home."""
    homes = {os.path.realpath(h) for h in (env.get("HOME"), os.environ.get("HOME")) if h}
    project = os.path.realpath(os.getcwd())
    def forbidden(d):
        d = os.path.realpath(d)
        return d == "/" or any(x == d or x.startswith(d.rstrip("/") + "/") for x in homes | {project})
    def system(d):
        return any(d == s_ or d.startswith(s_ + "/") for s_ in SYSTEM_DIRS)
    binds, path = [], []
    for t in tools:
        found = t if os.path.isabs(t) else shutil.which(t, path=env.get("PATH", ""))
        if not found:
            continue
        found = os.path.abspath(found)
        if os.path.dirname(found) not in path:
            path.append(os.path.dirname(found))
        for x in dict.fromkeys([found, os.path.realpath(found)]):
            if system(x):
                continue
            bindir = os.path.dirname(x)
            root = os.path.dirname(bindir) if os.path.basename(bindir) == "bin" else bindir
            binds.append(root if toolchain_root(root) and not forbidden(root) else x)
    if env.get("ELAN_HOME") and os.path.isdir(env["ELAN_HOME"]) and not forbidden(env["ELAN_HOME"]):
        binds.append(os.path.abspath(env["ELAN_HOME"]))
    out = []
    for x in binds:
        if x not in out and not any(x.startswith(y.rstrip("/") + "/") for y in binds if y != x and os.path.isdir(y)):
            out.append(x)
    return out, path

def sandboxed(cmd, tmp, env, bw, tools=("lake", "lean", "elan")):
    """`cmd` in the sandbox of the typed reader, built as for a model session
    (review 1, finding 20; review 2, finding 5): the system directories and
    the toolchain read-only (toolchain_binds), an empty HOME, `tmp` (the
    copy and the scratch files) writable, a PATH of the toolchain and the
    system. Nothing else of the host, so the code of the model cannot read
    the project, its C sources or the user's home."""
    if not bw:
        return cmd
    args = [bw, "--die-with-parent", "--unshare-all", "--share-net"]
    for d in SYSTEM_DIRS:
        if os.path.islink(d):
            args += ["--symlink", os.readlink(d), d]
        elif os.path.isdir(d):
            args += ["--ro-bind", d, d]
    args += ["--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--dir", env["HOME"]]
    binds, path = toolchain_binds(env, tools)
    for x in binds:
        args += ["--ro-bind", x, x]
    inside = ":".join(path + ["/usr/bin", "/bin"])
    return args + ["--bind", tmp, tmp, "--setenv", "HOME", env["HOME"], "--setenv", "PATH", inside, "--"] + cmd

def lean_env():
    e = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "LANG": "C.UTF-8",
         "HOME": os.environ.get("HOME", "/nonexistent")}
    if os.environ.get("ELAN_HOME"):
        e["ELAN_HOME"] = os.environ["ELAN_HOME"]
    return e

def lean_messages(out):
    """{line: [(severity, text)]} of the JSON messages of `lean --json`."""
    msgs = {}
    for l in out.split("\n"):
        l = l.strip()
        if not l.startswith("{"):
            continue
        try:
            m = json.loads(l)
            line = m["pos"]["line"]
            msgs.setdefault(line, []).append((m.get("severity", ""), m.get("data", "")))
        except (ValueError, KeyError, TypeError):
            continue
    return msgs

CC_READER_LEAN = r'''import Lean.Meta
import Lean.Replay
open Lean Meta

set_option linter.deprecated false
set_option linter.unusedVariables false

/-! The typed reader of a Lean model (design/better-formal-model-for-cc-6.md §3,
rules A1 to A3). It is compiled by `lean --run` of the model's toolchain with
the toolchain's own search path only (LEAN_PATH unset, an empty working
directory), imports nothing of the model, loads the model's compiled modules
as data (`importModules`: no initializer of the model runs, no extension state
is loaded), replays every constant of the model in a kernel environment that
holds only the toolchain's modules, and only then answers. It elaborates no
syntax and evaluates no constant of the model.

usage: lean --run CcReader.lean <libdir> <libs> <imports> <roots> -- <question> , <question> , …
  libs     the `lean_lib` names of lakefile.toml, comma-separated
  imports  the modules to load, comma-separated
  roots    the roots whose constants are the model's (the prelude's is not), comma-separated
Output: one line per answer, then `done <n>`; exit 0. Anything else is a failure. -/

def ccMeta (env : Environment) (x : MetaM α) : IO α := do
  let ctx : Core.Context := { fileName := "<reader>", fileMap := default, maxHeartbeats := 2000000 }
  let ((a, _), _) ← (x.run {} {}).toIO ctx { env }
  pure a

/-- The reader's own walk for the axioms: every constant a declaration uses, its
value included (a theorem, an `opaque`), and the constructors of an inductive type. -/
partial def axiomsOf (env : Environment) (root : Name) : Array Name := Id.run do
  let mut seen : NameSet := {}
  let mut todo := #[root]
  let mut out := #[]
  while !todo.isEmpty do
    let n := todo.back!
    todo := todo.pop
    if seen.contains n then continue
    seen := seen.insert n
    match env.find? n with
    | some ci =>
      if ci matches .axiomInfo _ then out := out.push n
      for c in ci.getUsedConstantsAsSet do todo := todo.push c
      if let .inductInfo v := ci then for c in v.ctors do todo := todo.push c
    | none => out := out.push (`missing ++ n)
  return out

/-- The most bytes an answer line holds, and all the answers together
(Appendix J, J23). A kernel term shares its subterms and the printer prints
a tree: a `let` chain of 40 steps is 18 KB of `.olean` and 2^40 nodes. The
printer stops a little past `lineLimit` bytes, and a longer line fails the
run, never a cut text. -/
def lineLimit : Nat := 1000000
def outLimit : Nat := 64000000

abbrev Printer := ExceptT Unit (StateM String)

def emit (s : String) : Printer Unit := modify (· ++ s)

mutual
/-- The reader's own printer: constant names and applications, never the pretty
printer. An argument that is an application is parenthesized. -/
partial def plainGo (e : Expr) : Printer Unit := do
  if (← get).utf8ByteSize > lineLimit then throw ()
  match e with
  | .const n _ => emit (toString n)
  | .app f a => do plainGo f; emit " "; plainArg a
  | .sort .zero => emit "Prop"
  | .sort _ => emit "Type"
  | .forallE _ d b _ => do emit "("; plainGo d; emit " → "; plainGo b; emit ")"
  | .lam _ d b _ => do emit "(fun "; plainGo d; emit " => "; plainGo b; emit ")"
  | .letE _ t v b _ => do emit "(let "; plainGo t; emit " := "; plainGo v; emit " in "; plainGo b; emit ")"
  | .lit (.natVal n) => emit (toString n)
  | .lit (.strVal s) => emit s.quote
  | .bvar i => emit s!"#{i}"
  | .mdata _ e => plainGo e
  | .proj s i e => do plainArg e; emit s!".{s}.{i}"
  | _ => emit "_"
partial def plainArg (e : Expr) : Printer Unit :=
  if e.isApp then do emit "("; plainGo e; emit ")" else plainGo e
end

/-- The text of `plainGo`, cut a little past `lineLimit` bytes. -/
def plain (e : Expr) : String := ((plainGo e).run.run "").2
def plainA (e : Expr) : String := ((plainArg e).run.run "").2

def moduleRoot (env : Environment) (n : Name) : Option Name :=
  (env.getModuleIdxFor? n).map fun i => env.header.moduleNames[i.toNat]!.getRoot

/-- A constant of a module under one of `roots`. -/
def inRoots (env : Environment) (roots : List Name) (n : Name) : Bool :=
  match moduleRoot env n with
  | some r => roots.contains r
  | none => false

/-- The constants of the model that are things a person reads: no
constructor, projection, matcher, recursor or internal name. -/
def readable (env : Environment) (n : Name) : Bool :=
  !n.isInternal && !(match n with
      | .str _ s => s.startsWith "match_" || s.startsWith "proof_" || s.startsWith "eq_" || s == "brecOn"
          || s == "below" || s == "casesOn" || s == "recOn" || s == "noConfusion" || s == "noConfusionType"
          || s == "ibelow" || s == "binductionOn" || s == "sizeOf_spec" || s == "inj" || s == "injEq"
      | _ => false) && !(isMatcherCore env n) && !(env.isProjectionFn n) && !(isAuxRecursor env n)
    && !(isNoConfusion env n) && (match env.find? n with
      | some (.defnInfo _) | some (.inductInfo _) | some (.thmInfo _) | some (.opaqueInfo _)
      | some (.axiomInfo _) => true
      | _ => false)

/-- The pairs file: the constants of the model a declaration names (its type,
and the value of a definition or an inductive type), and those these name, to
depth 2, those `keep` says a person reads (format 1 by their names,
`readable`; format 2 the lexer's declarations, `listed`: Appendix J, J20). -/
def closure2 (env : Environment) (roots : List Name) (keep : Name → Bool) (n : Name) : Array Name := Id.run do
  let some ci := env.find? n | return #[]
  let d1 := (ci.type.getUsedConstants ++ (if ci matches .inductInfo _ || ci matches .defnInfo _ then
    ci.value?.map (·.getUsedConstants) |>.getD #[] else #[])).filter (inRoots env roots)
  let mut seen : NameSet := {}
  let mut out : Array Name := #[]
  for c in d1 do
    if !seen.contains c && c != n then
      seen := seen.insert c
      if keep c then out := out.push c
    match env.find? c with
    | some cj =>
      let sub := cj.type.getUsedConstants ++ (cj.value?.map (·.getUsedConstants) |>.getD #[])
      let sub := sub ++ (match cj with
        | .inductInfo v => v.ctors.toArray.flatMap fun k => (env.find? k).map (·.type.getUsedConstants) |>.getD #[]
        | _ => #[])
      for c2 in sub.filter (inRoots env roots) do
        if !seen.contains c2 && c2 != n then
          seen := seen.insert c2
          if keep c2 then out := out.push c2
    | none => pure ()
  return out

/-- The constants without a body (`opaque`, `partial`) a declaration rests on,
outside the toolchain and the prelude. -/
def bodiless (env : Environment) (root : Name) : Array Name := Id.run do
  let mut seen : NameSet := {}
  let mut todo : Array Name := #[root]
  let mut bad : Array Name := #[]
  while !todo.isEmpty do
    let n := todo.back!
    todo := todo.pop
    if seen.contains n then continue
    seen := seen.insert n
    match env.find? n with
    | some ci =>
      match moduleRoot env n with
      | some r => if r == `Init || r == `Std || r == `Lean || r == `Cleanroom then continue
      | none => pure ()
      if ci matches .opaqueInfo _ then bad := bad.push n
      for c in ci.getUsedConstantsAsSet do todo := todo.push c
    | none => pure ()
  return bad

def names (xs : Array Name) : String := " ".intercalate (xs.toList.map toString)

/-- Rule A1: an answer is one line and a name one word of it. A string the
reader may print as a word: not empty, and no space, line break, control
character or other separator (Lean accepts all of these inside `«…»`, and
`Name.toString` prints them raw). -/
def oneWord (s : String) : Bool :=
  !s.isEmpty && s.all fun c =>
    let k := c.toNat
    k > 32 && k != 127 && !(k ≥ 128 && k ≤ 160) && k != 0x1680 && k != 0x180e && !(k ≥ 0x2000 && k ≤ 0x200f)
      && !(k ≥ 0x2028 && k ≤ 0x202f) && !(k ≥ 0x205f && k ≤ 0x206f) && k != 0x3000 && k != 0xfeff

/-- The text of the action set of a `refines` contract, or the spec of a
`functional` one, by the reader's printer (the pairs file only). -/
def actsOf (env : Environment) (n : Name) : IO String := ccMeta env do
  let e ← whnf (mkConst n)
  let args := e.getAppArgs
  let .const k _ := e.getAppFn | return "-"
  if k == `Cleanroom.Contract.refines && args.size > 3 then return plain (← instantiateMVars args[3]!)
  if k == `Cleanroom.Contract.functional && args.size > 4 then return plain (← instantiateMVars args[4]!)
  return "-"

/-- Format 2 (design/better-formal-model-for-cc-6.md §5.3, *Closure*). The
constants of an expression, and the structures a projection names. Each
shared subterm is visited once (`Expr.forEach` caches what it visited, as
`getUsedConstants` does): a tree walk of a shared term is unbounded
(Appendix J, J23). -/
def refsOf (e : Expr) : MetaM (Array Name) := do
  let ps ← IO.mkRef (#[] : Array Name)
  e.forEach fun x => do
    if let .proj s _ _ := x then ps.modify (·.push s)
  return e.getUsedConstants ++ (← ps.get)

def isContract (ci : ConstantInfo) : Bool := ci.type == mkConst `Cleanroom.Contract

/-- The reading of a contract: its constructor and the arguments that are no
proof (its witnesses are left out). -/
def readingOf (n : Name) : MetaM (Option (Name × Array Expr)) := do
  let e ← whnf (mkConst n)
  let .const k _ := e.getAppFn | return none
  if k.getPrefix != `Cleanroom.Contract then return none
  let mut keep := #[]
  for a in e.getAppArgs do
    unless (← isProof a) do keep := keep.push (← instantiateMVars a)
  return some (k, keep)

def showReading (n : Name) : MetaM String := do
  match ← readingOf n with
  | some (k, args) => return " ".intercalate (toString k :: args.toList.map plainA)
  | none => return "?"

/-- A declaration of the model as the lexer reads it (design/better-formal-model-for-cc-6.md
§5.3, *Closure*): its full name, or that of a private name, is a line of the
list `bin/cc-lint.sh --model-decls` printed. Never a name the elaborator
makes (`match_1`, `instDecidableEq…`, a constructor), whatever its spelling,
and always a helper of the model, whatever its name (`eq_len`, `proof_ok`). -/
def listed (decls : Std.HashSet String) (n : Name) : Bool :=
  decls.contains (toString ((privateToUserName? n).getD n))

/-- The walk of a closure: every constant of the model that a set of constants
names, and what these name; a theorem and an `opaque` by their type only, a
contract by its reading, an inductive type with its constructors. It walks
through constructors, projections, recursors, matchers and every other
constant of the model, listed or not. -/
partial def walkM (env : Environment) (roots : List Name) (start : Array Name) : MetaM (Array Name) := do
  let mut seen : NameSet := {}
  let mut todo := start
  let mut out := #[]
  while !todo.isEmpty do
    let n := todo.back!
    todo := todo.pop
    if seen.contains n then continue
    seen := seen.insert n
    unless inRoots env roots n do continue
    let some ci := env.find? n | continue
    out := out.push n
    let mut next ← refsOf ci.type
    if isContract ci then
      if let some (_, args) ← readingOf n then
        for a in args do next := next ++ (← refsOf a)
    else
      match ci with
      | .defnInfo v => next := next ++ (← refsOf v.value)
      | .inductInfo v => next := next ++ v.ctors.toArray
      | .ctorInfo v => next := next.push v.induct
      | .recInfo v => next := next ++ v.all.toArray
      | _ => pure ()
    todo := todo ++ next
  return out

/-- The closure of a set of constants (design/better-formal-model-for-cc-6.md
§5.3, *Closure*): the declarations of the walk that the lexer reads
(`listed`), sorted. -/
def closureM (env : Environment) (roots : List Name) (decls : Std.HashSet String) (start : Array Name) :
    MetaM (Array Name) := do
  return ((← walkM env roots start).filter (listed decls)).qsort Name.lt

/-- A constant of the walk whose text the digest of a row holds (§5.4, *The
digest*; Appendix J, J16): every one, listed or not (a `where` or `let rec`
helper, an anonymous `instance`, a matcher, `f._unary`), but for what an
inductive type alone determines and its own lines describe: a constructor,
a recursor, `casesOn`, `recOn`, `brecOn`, `below`, `noConfusion`, a
projection. -/
def described (env : Environment) (n : Name) : Bool :=
  match env.find? n with
  | some (.ctorInfo _) | some (.recInfo _) | some (.quotInfo _) | none => false
  | some _ => !(isAuxRecursor env n) && !(isNoConfusion env n) && !(env.isProjectionFn n)

/-- One line of the digest of a declaration, by the reader's own printer. -/
def describe (env : Environment) (n : Name) : MetaM (Array String) := do
  let some ci := env.find? n | return #[s!"{n} ?"]
  if isContract ci then return #[s!"{n} := {← showReading n}"]
  match ci with
  | .defnInfo v => return #[s!"{n} : {plain ci.type} := {plain v.value}"]
  | .inductInfo v =>
    let mut out := #[s!"{n} : {plain ci.type}"]
    for c in v.ctors do
      if let some cc := env.find? c then out := out.push s!"| {c} : {plain cc.type}"
    return out
  | _ => return #[s!"{n} : {plain ci.type}"]

def resultOf (n : Name) : MetaM String := do
  let e ← whnf (mkConst n)
  let args := e.getAppArgs
  let .const k _ := e.getAppFn | return "?"
  let res (i : Nat) : MetaM String := do
    if h : i < args.size then
      let r ← whnf args[i]
      match r.getAppFn with
      | .const c _ =>
        if c == `Cleanroom.Results.void then return "void"
        if c == `Cleanroom.Results.among then return "among"
        if c == `Cleanroom.Results.unbounded then return "unbounded"
        return "?"
      | _ => return "?"
    else return "?"
  let ty (i j : Nat) : MetaM String := do
    if h : j < args.size then
      return s!"typed {plain (← instantiateMVars args[i]!)} | {plain (← instantiateMVars args[j])}"
    else return "?"
  match k with
  | `Cleanroom.Contract.establishes => res 3
  | `Cleanroom.Contract.refines => res 4
  | `Cleanroom.Contract.writes => res 3
  | `Cleanroom.Contract.relates => ty 2 3
  | `Cleanroom.Contract.performs => ty 3 4
  | _ => return "-"

def moduleOf (env : Environment) (n : Name) : String :=
  match env.getModuleIdxFor? n with
  | some i => toString env.header.moduleNames[i.toNat]!
  | none => "?"

/-- One `contract` line per constant of type `Cleanroom.Contract` of the model,
sorted, unfolded to a constructor; `rfl` says whether the four accessors reduce
to what was read, as the kernel's definitional equality decides. -/
def contracts (env : Environment) (roots : List Name) : IO (Array String) := do
  let mut ns : Array Name := #[]
  for i in [0:env.header.moduleNames.size] do
    if roots.contains env.header.moduleNames[i]!.getRoot then
      for n in env.header.moduleData[i]!.constNames do
        match env.find? n with
        | some ci => if ci.type == mkConst `Cleanroom.Contract && !n.isInternal then ns := ns.push n
        | none => pure ()
  let mut out := #[]
  for n in ns.qsort Name.lt do
    let line ← ccMeta env do
      let e ← whnf (mkConst n)
      let args := e.getAppArgs
      let .const k _ := e.getAppFn | return s!"contract {n} ? ? ? ? -"
      if k.getPrefix != `Cleanroom.Contract || args.size < 2 then return s!"contract {n} ? ? ? ? -"
      let form := k.componentsRev.head!.toString
      let comp ← whnf args[0]!
      let nm ← whnf args[1]!
      let some c := (match comp with | .lit (.natVal v) => some v | _ => none) | return s!"contract {n} ? ? ? ? -"
      let some s := (match nm with
        | .lit (.strVal s) => if oneWord s then some s else none
        | _ => none) | return s!"contract {n} ? ? ? ? -"
      let member := form == "establishes" || form == "refines" || form == "writes" || form == "performs"
      let sys? : Option Name := if member then (match args[2]! with | .const x _ => some x | _ => none) else none
      if member && sys?.isNone then return s!"contract {n} ? ? ? ? -"
      let c' := mkConst n
      let ok1 ← isDefEq (mkApp (mkConst `Cleanroom.Contract.form) c') (mkConst (`Cleanroom.Form ++ form.toName))
      let ok2 ← isDefEq (mkApp (mkConst `Cleanroom.Contract.component) c') (mkNatLit c)
      let ok3 ← isDefEq (mkApp (mkConst `Cleanroom.Contract.name) c') (mkStrLit s)
      let want ← match sys? with
        | some x => mkAppM ``Option.some #[mkConst x]
        | none => mkAppOptM ``Option.none #[mkConst `Cleanroom.System]
      let ok4 ← isDefEq (mkApp (mkConst `Cleanroom.Contract.system) c') want
      let sysS := match sys? with | some x => toString x | none => "-"
      return s!"contract {n} {form} {c} {s} {sysS} {if ok1 && ok2 && ok3 && ok4 then "rfl" else "norfl"}"
    out := out.push line
    out := out.push s!"result {n} {← ccMeta env (resultOf n)}"
    let a ← actsOf env n
    if a != "-" then out := out.push s!"acts {n} {a}"
    out := out.push s!"axioms {n}{let xs := (axiomsOf env n).qsort Name.lt; if xs.isEmpty then "" else " " ++ names xs}"
    out := out.push s!"bodiless {n}{let xs := bodiless env n; if xs.isEmpty then "" else " " ++ names xs}"
  return out

def contractNames (env : Environment) (roots : List Name) : IO (Array Name) := do
  let mut ns : Array Name := #[]
  for i in [0:env.header.moduleNames.size] do
    if roots.contains env.header.moduleNames[i]!.getRoot then
      for n in env.header.moduleData[i]!.constNames do
        match env.find? n with
        | some ci => if isContract ci && !n.isInternal then ns := ns.push n
        | none => pure ()
  return ns.qsort Name.lt

def answer (env : Environment) (roots : List Name) (f2 : Bool) (decls : Std.HashSet String) (q : List String) :
    IO (Array String) := do
  match q with
  | ["contracts"] => contracts env roots
  | ["acts", n] => return #[s!"acts {n} {← actsOf env n.toName}"]
  | ["check", n] => return #[s!"check {n} {if (env.find? n.toName).isSome then "ok" else "?"}"]
  | ["axioms", n] =>
    if (env.find? n.toName).isNone then return #[s!"axioms {n} ?"]
    let xs := (axiomsOf env n.toName).qsort Name.lt
    return #[s!"axioms {n}{if xs.isEmpty then "" else " " ++ names xs}"]
  | ["bodiless", n] =>
    if (env.find? n.toName).isNone then return #[s!"bodiless {n} ?"]
    let xs := bodiless env n.toName
    return #[s!"bodiless {n}{if xs.isEmpty then "" else " " ++ names xs}"]
  | ["uses", p, n] =>
    let some ci := env.find? n.toName | return #[s!"uses {p} ?"]
    let us := ci.type.getUsedConstants.filter (inRoots env roots)
    return #[s!"uses {p}{if us.isEmpty then "" else " " ++ names us}"]
  | ["closure2", n] =>
    if (env.find? n.toName).isNone then return #[s!"closure2 {n} ?"]
    -- format 1 by name (its bytes are frozen), format 2 by the lexer's list (a
    -- private name is not printed: `#print` does not reach it from the view)
    let xs := closure2 env roots (if f2 then fun c => listed decls c && !c.isInternal else readable env) n.toName
    return #[s!"closure2 {n}{if xs.isEmpty then "" else " " ++ names xs}"]
  | ["pair", p, sys, thm, exc] =>
    let ok ← ccMeta env do
      let some t := env.find? thm.toName | return false
      let some e := env.find? exc.toName | return false
      unless t matches .thmInfo _ do return false
      unless e matches .thmInfo _ do return false
      unless (env.find? sys.toName).isSome do return false
      let sysE := mkConst sys.toName
      let stT ← mkAppM `Cleanroom.System.State #[sysE]
      let pv ← mkFreshExprMVar (← mkArrow stT (mkSort 0))
      unless (← isDefEq t.type (mkApp2 (mkConst `Cleanroom.Invariant) sysE pv)) do return false
      let pv ← instantiateMVars pv
      isDefEq e.type (← mkAppOptM `Cleanroom.Excludes #[none, some pv])
    return #[s!"pair {p} {if ok then "ok" else "no"}"]
  | ["closure", "stmt", n] =>
    let some ci := env.find? n.toName | return #[s!"closure {n} ?"]
    let xs ← ccMeta env do closureM env roots decls (← refsOf ci.type)
    return #[s!"closure {n}{if xs.isEmpty then "" else " " ++ names xs}"]
  | ["closure", "decl", n] =>
    if (env.find? n.toName).isNone then return #[s!"closure {n} ?"]
    -- the declarations it names, not itself (as the Rocq program answers)
    let xs := (← ccMeta env (closureM env roots decls #[n.toName])).filter (· != n.toName)
    return #[s!"closure {n}{if xs.isEmpty then "" else " " ++ names xs}"]
  | ["result", n] =>
    if (env.find? n.toName).isNone then return #[s!"result {n} ?"]
    return #[s!"result {n} {← ccMeta env (resultOf n.toName)}"]
  | ["action", sys] =>
    if (env.find? sys.toName).isNone then return #[s!"action {sys} ?"]
    ccMeta env do
      let a ← whnf (mkApp (mkConst `Cleanroom.System.Action) (mkConst sys.toName))
      let .const i _ := a.getAppFn | return #[s!"action {sys} - -"]
      unless a.getAppArgs.isEmpty && inRoots env roots i do return #[s!"action {sys} - -"]
      let some (.inductInfo v) := env.find? i | return #[s!"action {sys} - -"]
      let mut out := #[]
      for c in v.ctors do
        if let some (.ctorInfo cv) := env.find? c then out := out.push s!"action {sys} {c} {cv.numFields}"
      return out
  | ["assumes", thm, pred] =>
    let ok ← ccMeta env do
      let some t := env.find? thm.toName | return false
      unless t matches .thmInfo _ do return false
      unless (env.find? pred.toName).isSome do return false
      try isDefEq t.type (← mkAppM `Cleanroom.Assumes #[mkConst pred.toName]) catch _ => return false
    return #[s!"assumes {thm} {if ok then "ok" else "no"}"]
  | ["moves", thm, pred] =>
    let some t := env.find? thm.toName | return #[s!"moves {thm} ?"]
    unless t matches .thmInfo _ do return #[s!"moves {thm} ?"]
    let ty := t.type.consumeMData
    let sys? : Option Name := match ty.getAppFn, ty.getAppArgs.toList with
      | .const `Cleanroom.Moves _, [.const s _, _] => some s
      | .const `Cleanroom.Live _, [.const s _] => some s
      | _, _ => none
    let some s := sys? | return #[s!"moves {thm} ?"]
    let cl ← ccMeta env (closureM env roots decls #[s])
    return #[s!"moves {thm} {s} {if cl.contains pred.toName then "holds" else "lacks"}"]
  | ["relies", thm, key, rel] =>
    let ds ← contractNames env roots
    ccMeta env do
      let bad := #[s!"relies {thm} no"]
      let some t := env.find? thm.toName | return bad
      unless t matches .thmInfo _ do return bad
      let mut found := #[]
      for n in ds do
        let e ← whnf (mkConst n)
        if h : 1 < e.getAppArgs.size then
          if let .lit (.strVal s) := (← whnf e.getAppArgs[1]) then
            if s == key then found := found.push n
      unless found.size == 1 do return bad
      let decl := found[0]!
      let d := mkConst decl
      let qT ← mkArrow (mkApp (mkConst `Cleanroom.Contract.In) d)
        (← mkArrow (mkApp (mkConst `Cleanroom.Contract.Out) d) (mkSort 0))
      let q ← mkFreshExprMVar qT
      let head := if rel == "implies" then `Cleanroom.Implies else if rel == "differs" then `Cleanroom.Differs else `none
      if head == `none then return bad
      let ok ← try isDefEq t.type (mkApp2 (mkConst head) d q) catch _ => pure false
      unless ok do return bad
      -- the digest describes every constant of the walk, listed or not
      let ns := ((← walkM env roots (← refsOf t.type)) ++ (← walkM env roots #[decl])).filter (described env)
        |>.toList.eraseDups
      let ns := ns.toArray.qsort Name.lt
      let mut out := #[s!"relies {thm} ok {moduleOf env thm.toName} {decl}", s!"dline {thm} T {plain t.type}",
        s!"dline {thm} R {← showReading decl}"]
      for n in ns do
        for l in ← describe env n do out := out.push s!"dline {thm} {l}"
      return out
  | ["type", n] =>
    let some ci := env.find? n.toName | return #[s!"type {n} ?"]
    return #[s!"type {n} {plain ci.type}"]
  | _ => return #["? " ++ " ".intercalate q]

def splitList (s : String) : List Name :=
  (s.splitOn ",").filter (· ≠ "") |>.map (·.toName)

unsafe def main (args : List String) : IO UInt32 := do
  let libdir :: libsS :: importsS :: rootsS :: declsF :: rest := args
    | do IO.println "FAIL C-D9 the reader: usage"; return (2 : UInt32)
  -- the toolchain of the `lean` that runs this program: never `findSysroot`, which asks the `lean` on PATH
  let some sysroot := (← IO.appPath).parent.bind (·.parent)
    | do IO.println "FAIL C-D9 the reader: no sysroot"; return (1 : UInt32)
  -- the toolchain first: a module of the model never stands for one of the toolchain
  searchPathRef.set [sysroot / "lib" / "lean", libdir]
  let libs := splitList libsS
  let roots := splitList rootsS
  let env ← try
      importModules ((splitList importsS).toArray.map fun m => { module := m }) {} (trustLevel := 0)
    catch e =>
      IO.println s!"FAIL C-D9 import: {((toString e).replace "\n" " ").take 200}"
      return (1 : UInt32)
  -- rule A1: every name of the model's modules is one word, checked before any
  -- answer; an answer prints names of the model, and a name that holds a line
  -- break would print as two lines (review 1 of the implementation, finding 1)
  for i in [0:env.header.moduleNames.size] do
    let m := env.header.moduleNames[i]!
    if libs.contains m.getRoot then
      for n in #[m] ++ env.header.moduleData[i]!.constNames do
        unless oneWord (toString n) do
          IO.println s!"FAIL C-D9 a name that holds a line break or a space: {(toString n).quote.take 160}"
          return (1 : UInt32)
  -- rule A3: replay every constant of the model's modules in a kernel environment
  -- that holds only the modules of the toolchain
  let mut newConstants : Std.HashMap Name ConstantInfo := {}
  let mut outside : Array Import := #[]
  for i in [0:env.header.moduleNames.size] do
    let m := env.header.moduleNames[i]!
    if libs.contains m.getRoot then
      let d := env.header.moduleData[i]!
      for name in d.constNames, ci in d.constants do
        newConstants := newConstants.insert name ci
    else
      if m.getRoot != `Init && m.getRoot != `Std && m.getRoot != `Lean then
        IO.println s!"FAIL C-D9 the model imports {m}, which is neither a module of the model nor of the toolchain"
        return (1 : UInt32)
      outside := outside.push { module := m }
  let base ← importModules outside {} (trustLevel := 0)
  try
    let _ ← base.replay newConstants
  catch e =>
    IO.println s!"FAIL C-D9 replay: {((toString e).replace "\n" " ").take 200}"
    return (1 : UInt32)
  -- the declarations the lexer reads (format 2), a file in the reader's directory, or `-`
  let decls : Std.HashSet String ← if declsF == "-" then pure {} else do
    let ls ← IO.FS.lines declsF
    pure (ls.foldl (fun acc l => if l.isEmpty then acc else acc.insert l) {})
  -- The answers are printed when all are known and bounded (Appendix J, J23):
  -- a line longer than `lineLimit` bytes, or more than `outLimit` bytes in
  -- all, is one FAIL C-D9 and no other line.
  let mut n := 0
  let mut cur : List String := []
  let mut out : Array String := #[]
  let mut size := 0
  for a in rest.drop 1 ++ [","] do
    if a == "," then
      if !cur.isEmpty then
        for l in ← answer env roots (declsF != "-") decls cur.reverse do
          size := size + l.utf8ByteSize + 1
          if l.utf8ByteSize > lineLimit || size > outLimit then
            IO.println s!"FAIL C-D9 a term too large to print (an answer of more than {lineLimit} bytes, or {outLimit} in all): {(" ".intercalate cur.reverse).quote.take 160}"
            return (1 : UInt32)
          out := out.push l
        out := out.push s!"end {n}"
        n := n + 1
      cur := []
    else cur := a :: cur
  for l in out do
    IO.println l
  IO.println s!"done {n}"
  return (0 : UInt32)
'''

NAME_OK = re.compile(r"[A-Za-z_][\w'.]*")
LEAN_RESERVED_LIBS = {"Lean", "Init", "Std", "Lake"}
LEAN_TOOLCHAIN = re.compile(r"leanprover/lean4:v\d+\.\d+\.\d+(?:-rc\d+)?\n?")

def lean_scratch(tmp, copy, name, text, env, bw):
    path = os.path.join(tmp, name)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    r = run_scratch(sandboxed(["lake", "env", "lean", "--json", path], tmp, env, bw), cwd=copy, env=env)
    return r, lean_messages(r.stdout)

def lean_project_shape(model):
    """Rule A4 (design/better-formal-model-for-cc-6.md §3): the project files
    of a Lean model have an exact shape, checked before anything is built.
    `lakefile.toml` holds `name`, `defaultTargets` and `[[lean_lib]]` tables
    that hold `name` only (no `[leanOptions]`, no `moreLeanArgs`, no
    dependency, no script), no library is named Lean, Init, Std or Lake, and
    `lean-toolchain` is one line `leanprover/lean4:v<version>`. Returns
    (the library names, None) or (None, why)."""
    if os.path.isfile(os.path.join(model, "lakefile.lean")):
        return None, "lakefile.lean: a model of the depth format is configured by lakefile.toml only"
    p = os.path.join(model, "lakefile.toml")
    if not os.path.isfile(p):
        return None, "no lakefile.toml: a model of the depth format is configured by lakefile.toml only"
    try:
        import tomllib
        conf = tomllib.loads(open(p, encoding="utf-8").read())
    except (OSError, UnicodeDecodeError, ValueError) as e:
        return None, f"lakefile.toml: it is not read: {str(e)[:120]}"
    extra = sorted(set(conf) - {"name", "defaultTargets", "lean_lib"})
    if extra:
        return None, f"lakefile.toml: a key or table other than name, defaultTargets and [[lean_lib]]: {' '.join(extra)}"
    if not isinstance(conf.get("name"), str) or not isinstance(conf.get("defaultTargets", []), list) or \
            not all(isinstance(x, str) for x in conf.get("defaultTargets", [])):
        return None, "lakefile.toml: name is not a string or defaultTargets not a list of strings"
    libs = conf.get("lean_lib", [])
    if not isinstance(libs, list) or not libs or not all(isinstance(x, dict) for x in libs):
        return None, "lakefile.toml: no [[lean_lib]] table"
    names = []
    for lib in libs:
        if set(lib) != {"name"} or not isinstance(lib["name"], str) or not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", lib["name"]):
            return None, f"lakefile.toml: a [[lean_lib]] table that holds more than a name: {' '.join(sorted(lib))}"
        if lib["name"] in LEAN_RESERVED_LIBS:
            return None, f"lakefile.toml: a library named {lib['name']}, a name of the toolchain"
        names.append(lib["name"])
    try:
        tc = open(os.path.join(model, "lean-toolchain"), encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        return None, "no lean-toolchain"
    if not LEAN_TOOLCHAIN.fullmatch(tc):
        return None, f"lean-toolchain is not one line leanprover/lean4:v<version>: {tc[:60]!r}"
    return names, None

def lean_answer_ok(q, ls):
    """Rule A1, read strictly: the lines `ls` the reader printed for the
    question `q` are the answer of that question, of its own word and its
    own argument, and of the number of lines it has (one but for
    `contracts`, `action` and `relies`). A line of any other shape, a line
    of another question, or a second line fails (review 1 of the
    implementation, finding 1)."""
    if any(not l or l != l.strip() or len(l.splitlines()) != 1 for l in ls):
        return False
    h, one = q[0], len(ls) == 1
    def words(head, arg):
        return one and re.fullmatch(rf"{head} {re.escape(arg)}(?: \S+)*", ls[0]) is not None
    if h == "contracts":
        return all(re.fullmatch(r"(?:contract|result|acts|axioms|bodiless) \S+(?: \S.*)?", l) for l in ls)
    if h == "check":
        return one and ls[0] in (f"check {q[1]} ok", f"check {q[1]} ?")
    if h in ("axioms", "bodiless", "closure2"):
        return words(h, q[1])
    if h == "uses":
        return words("uses", q[1])
    if h in ("acts", "result", "type"):
        return one and ls[0].startswith(f"{h} {q[1]} ") and len(ls[0]) > len(f"{h} {q[1]} ")
    if h == "pair":
        return one and ls[0] in (f"pair {q[1]} ok", f"pair {q[1]} no")
    if h == "closure":
        return words("closure", q[2])
    if h == "action":
        return bool(ls) and all(re.fullmatch(rf"action {re.escape(q[1])} \S+(?: \S+)?", l) for l in ls)
    if h == "assumes":
        return one and ls[0] in (f"assumes {q[1]} ok", f"assumes {q[1]} no")
    if h == "moves":
        return one and (ls[0] == f"moves {q[1]} ?" or re.fullmatch(rf"moves {re.escape(q[1])} \S+ (?:holds|lacks)", ls[0])
                        is not None)
    if h == "relies":
        if ls == [f"relies {q[1]} no"]:
            return True
        return bool(ls) and re.fullmatch(rf"relies {re.escape(q[1])} ok \S+ \S+", ls[0]) is not None and \
            all(l.startswith(f"dline {q[1]} ") for l in ls[1:])
    return False

def lean_reader(tmp, copy, env, bw, libs, imports, roots, questions, decls=None):
    """Run the typed reader (rule A2): `lean --run CcReader.lean` of the
    model's toolchain, with the toolchain's own search path only (LEAN_PATH
    unset, its own empty directory, never `lake env`), the model's library
    directory as an argument. Returns ([(question, its lines)], None) or
    (None, why): any line that is no answer of its own question, a missing
    or wrong `done <n>`, or an exit status other than 0 is a failure (rule
    A1)."""
    pre = run_scratch(sandboxed(["lake", "env", "lean", "--print-prefix"], tmp, env, bw), cwd=copy, env=env)
    prefix = pre.stdout.strip()
    lean = os.path.join(prefix, "bin", "lean")
    if pre.returncode != 0 or not os.path.isabs(prefix) or not os.path.isfile(lean):
        return None, f"the reader: no toolchain prefix: {tail(pre.stdout + pre.stderr, 2)}"
    rd = os.path.join(tmp, "reader")
    os.makedirs(rd, exist_ok=True)
    with open(os.path.join(rd, "CcReader.lean"), "w", encoding="utf-8") as f:
        f.write(CC_READER_LEAN)
    # The declarations the lexer reads (format 2: what a closure lists).
    if decls is not None:
        with open(os.path.join(rd, "decls.txt"), "w", encoding="utf-8") as f:
            f.write("".join(d + "\n" for d in decls))
    args = []
    for q in questions:
        args += q + [","]
    renv = {k: v for k, v in env.items() if k not in ("LEAN_PATH", "LEAN_SRC_PATH", "LEAN_SYSROOT")}
    r = run_scratch(sandboxed([lean, "--run", "CcReader.lean", os.path.join(copy, ".lake/build/lib/lean"),
                               ",".join(libs), ",".join(imports), ",".join(roots),
                               "-" if decls is None else "decls.txt", "--"] + args, tmp, renv, bw), cwd=rd, env=renv)
    lines = [l for l in r.stdout.split("\n") if l != ""]
    if r.returncode != 0:
        if len(lines) == 1 and lines[0].startswith("FAIL C-D9 "):
            return None, lines[0][len("FAIL C-D9 "):]
        return None, f"the reader exits {r.returncode}{capped(r)}: {tail(r.stdout + r.stderr, 3)}"
    if not lines or lines[-1] != f"done {len(questions)}":
        return None, f"the reader does not end with done {len(questions)}: {tail(r.stdout + r.stderr, 2)}"
    # One group of lines per question, each closed by `end <i>`, each the
    # answer of its own question (rule A1, read strictly).
    groups, cur = [], []
    for l in lines[:-1]:
        if l == f"end {len(groups)}":
            groups.append(cur)
            cur = []
        else:
            cur.append(l)
    if cur or len(groups) != len(questions):
        return None, f"the reader printed a line that is no answer: {(cur or ['?'])[0][:160]!r}"
    for q, g in zip(questions, groups):
        if not lean_answer_ok(q, g):
            return None, (f"the reader printed a line that is no answer of {' '.join(q[:2])[:80]}: "
                          f"{(g or ['(no line)'])[0][:160]!r}")
    return list(zip(questions, groups)), None

def check_lean(model):
    """The build gate of a Lean model (design/better-formal-model-for-cc-6.md
    §3, rule A3): the project files have their exact shape (rule A4), the
    model builds from its sources in an empty directory, in the sandbox of
    the typed reader, and the typed reader replays every constant of the
    model in a kernel environment that holds only the toolchain's modules,
    with no question. A build the kernel would refuse (`debug.skipKernelTC`)
    fails here."""
    def line(s):
        print(s, flush=True)
    if not shutil.which("lake"):
        die("no Lean toolchain: `lake` is not on PATH")
    env, bw = lean_env(), bwrap_ok()
    libs, why = lean_project_shape(model)
    if why:
        line(f"layout: FAIL {why}")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    roots = [r for r in dl_roots(model) if NAME_OK.fullmatch(r)]
    mods = [r for r in roots if os.path.isfile(os.path.join(model, r + ".lean"))]
    if not mods:
        line("layout: FAIL no root file (a top-level .lean file other than the prelude)")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    line(f"layout: ok (libraries {' '.join(libs)}, roots {' '.join(mods)})")
    tmp = scratch_tmp("cc-depth.")
    try:
        copy = os.path.join(tmp, "model")
        shutil.copytree(model, copy, symlinks=False, ignore=shutil.ignore_patterns(".lake", "AUDIT.md"))
        v = run_scratch(sandboxed(["lake", "env", "lean", "--version"], tmp, env, bw), cwd=copy, env=env)
        line(f"identity: {(v.stdout.strip().split(chr(10)) or ['?'])[0] if v.returncode == 0 else '?'}")
        b = run_scratch(sandboxed(["lake", "build"], tmp, env, bw), cwd=copy, env=env)
        if b.returncode != 0:
            line(f"build: FAIL {build_reason(b.stdout + b.stderr)}")
            line("MODEL-CHECK FAIL")
            sys.exit(1)
        line("build: ok")
        _, why = lean_reader(tmp, copy, env, bw, libs, ["Cleanroom"] + mods, roots, [])
        if why:
            line(f"replay: FAIL {stable_reason(why)}")
            line("MODEL-CHECK FAIL")
            sys.exit(1)
        line("replay: ok")
    except (subprocess.TimeoutExpired, ScratchOutput) as e:
        why = str(e) if isinstance(e, ScratchOutput) else \
            f"a scratch process ran longer than {int(e.timeout)} s (CC_SCRATCH_TIMEOUT)"
        line(f"scratch: FAIL {why}")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    line("MODEL-CHECK PASS")
    sys.exit(0)

MEMBER_FORMS_2 = ("establishes", "refines", "writes", "performs")
ABSTRACTIONS_HEADER = ["kind", "id", "component", "source", "object", "witness", "moves", "stands-for"]
RELIES_HEADER = ["property", "key", "relation", "theorem", "note"]

def tsv_rows(model, name, header):
    """The rows of a TSV of the model with this exact header, as dicts; []
    when the file is absent or its header is another (bin/cc-lint.sh fails
    it: C-D12, C-D14)."""
    try:
        lines = open(os.path.join(model, name), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        return []
    if not lines or lines[0].split("\t") != header:
        return []
    return [dict(zip(header, l.split("\t"))) for l in lines[1:] if l.strip() and len(l.split("\t")) == len(header)]

def format2_lines(rows, model, results, actions, abstr, relies, systems):
    """The typed lines of depth format 2 (cc7-sl/references/report-format.md,
    *The typed reader*), from the reader's answers: `result` (not under
    --systems), `action`, `abstraction`, `relies` (not under --systems)."""
    out = []
    if not systems:
        out += [f"result {k} {v}" for k, v in sorted(results.items())]
    out += actions
    def pnum(x):
        return int(x[1:]) if x[1:].isdigit() else 0
    for i, rests in sorted(abstr.items(), key=lambda kv: pnum(kv[0])):
        out.append(f"abstraction {i} ok rests {' '.join(sorted(rests, key=pnum)) or '-'}")
    if not systems:
        for (p, key, rel), hx in sorted(relies.items(), key=lambda kv: (pnum(kv[0][0]), kv[0][1])):
            out.append(f"relies {p} {key} {rel} ok {hx}")
    return out

def depth_lean(model, prefix, rows, keys, systems, fails, fmt=1):
    """(facts, pairs, tool) of a Lean model; appends to `fails`."""
    if not shutil.which("lake"):
        die("no Lean toolchain: `lake` is not on PATH")
    facts, pairs = [], {}
    # Rule A4, before anything is built: nothing of the model runs to read
    # its configuration, and no option of the model reaches the kernel.
    libs, why = lean_project_shape(model)
    if why:
        fails.append(why)
        return facts, pairs, "-"
    env, bw = lean_env(), bwrap_ok()
    print(f"cc-model-check: sandbox: {'bwrap' if bw else 'none (bwrap does not work here)'}", file=sys.stderr)
    tmp = scratch_tmp("cc-depth.")
    try:
        copy = os.path.join(tmp, "model")
        shutil.copytree(model, copy, symlinks=False,
                        ignore=shutil.ignore_patterns(".lake", "AUDIT.md"))
        # In the copy: lake writes lake-manifest.json where it runs.
        v = run_scratch(sandboxed(["lake", "env", "lean", "--version"], tmp, env, bw), cwd=copy, env=env)
        tool = (v.stdout.strip().split("\n") or ["?"])[0] if v.returncode == 0 else None
        if not tool and "lakefile.toml:" in v.stdout + v.stderr:
            # A configuration Lake cannot read is the model's (review 5, nit 5).
            fails.append(f"lakefile.toml: Lake cannot read it: {build_reason(v.stdout + v.stderr, 2)}")
            return facts, pairs, "-"
        if not tool:
            die(f"`lake env lean --version` fails: {tail(v.stdout + v.stderr)}")
        roots = [r for r in dl_roots(model) if NAME_OK.fullmatch(r)]
        if not roots:
            fails.append("no root module (a top-level .lean file or directory other than the prelude)")
            return facts, pairs, tool
        # A whole model builds its default target; a system session's product
        # (--systems: no contract layer, no root file) builds its modules.
        mods = [r for r in roots if os.path.isfile(os.path.join(model, r + ".lean"))]
        if systems or not mods:
            # The source files of the layer are the same in every depth format.
            mods = [r[:-5].replace("/", ".") for r in dl_system_layer(model, 1)
                    if r.endswith(".lean") and r != "Cleanroom.lean"]
        b = run_scratch(sandboxed(["lake", "build", "Cleanroom"] + mods, tmp, env, bw), cwd=copy, env=env)
        if b.returncode != 0:
            fails.append(f"the model does not build{capped(b)}: {build_reason(b.stdout + b.stderr)}")
            return facts, pairs, tool
        thm_rows = [r for r in rows if r["grade"] == "thm" and r["kind"] in ("invariant", "law")]
        names = [r["theorem"] for r in thm_rows if NAME_OK.fullmatch(r["theorem"])]
        names += [r["excludes"] for r in thm_rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["excludes"])]
        # The theorem of an `assumed` row is checked and its axioms printed as
        # for thm (review 1, finding 4): an idealization's axiom is allowed.
        names += [r["theorem"] for r in rows if r["grade"] == "assumed" and r["kind"] in ("invariant", "law")
                  and NAME_OK.fullmatch(r["theorem"])]
        names = list(dict.fromkeys(names))
        systems_named = sorted({r["system"] for r in rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["system"])})
        # The questions, all answered by the reader's program (rules A1, A2):
        # nothing below is read from text the model can shape.
        qs = [] if systems else [["contracts"]]
        qs += [["check", n] for n in names]
        qs += [["axioms", n] for n in names] + [["bodiless", n] for n in names]
        qs += [["closure2", n] for n in sorted(set(names) | set(systems_named))]
        qs += [["uses", r["property"], r["theorem"]] for r in thm_rows
               if r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"])]
        qs += [["pair", r["property"], r["system"], r["theorem"], r["excludes"]] for r in thm_rows
               if r["kind"] == "invariant" and all(NAME_OK.fullmatch(r[k]) for k in ("system", "theorem", "excludes"))]
        # Depth format 2 (design/better-formal-model-for-cc-6.md §5.3, §5.4):
        # the actions of each system, the closures, the assumptions of
        # ABSTRACTIONS.tsv and the rows of RELIES.tsv, asked of the same run.
        abst, rel_rows, prop_rows = [], [], []
        if fmt >= 2:
            abst = cells_ok([r for r in tsv_rows(model, "ABSTRACTIONS.tsv", ABSTRACTIONS_HEADER) if r["kind"] == "assumption"
                             and NAME_OK.fullmatch(r["object"])], "ABSTRACTIONS.tsv", "id", r"I[1-9]\d*", "I<n>", fails)
            rel_rows = [] if systems else cells_ok(cells_ok(
                [r for r in tsv_rows(model, "RELIES.tsv", RELIES_HEADER)
                 if r["relation"] in ("implies", "differs") and NAME_OK.fullmatch(r["theorem"])],
                "RELIES.tsv", "property", r"P[1-9]\d*", "P<n>", fails), "RELIES.tsv", "key", KEY_CELL, "<key>", fails)
            prop_rows = [r for r in rows if r["grade"] in ("thm", "assumed") and NAME_OK.fullmatch(r["theorem"])]
            qs += [["action", s] for s in systems_named]
            qs += [["closure", "stmt", r["theorem"]] for r in prop_rows]
            qs += [["closure", "decl", s] for s in systems_named]
            for r in abst:
                if r["witness"] == "axiom":
                    qs += [["axioms", r["object"]]]
                elif NAME_OK.fullmatch(r["witness"]) and NAME_OK.fullmatch(r["moves"]):
                    qs += [["assumes", r["witness"], r["object"]], ["moves", r["moves"], r["object"]],
                           ["axioms", r["witness"]], ["axioms", r["moves"]]]
            for r in rel_rows:
                qs += [["relies", r["theorem"], r["key"], r["relation"]], ["axioms", r["theorem"]]]
        decls = None
        if fmt >= 2:
            # The declarations the lexer reads: a closure lists these and no
            # other (§5.3, *Closure*; review 1 of the implementation, finding 4).
            decls = lexer_decls(model)
        answers, why = lean_reader(tmp, copy, env, bw, libs, ["Cleanroom"] + mods, roots, qs, decls)
        if why:
            # Rule A1: a model that cannot be loaded, or a replay the kernel
            # refuses, is one FAIL C-D9 and no other line.
            fails.append(why)
            return facts, pairs, tool
        contracts, acts, unknown, axioms, bodiless, closure, uses, pair_ok = [], {}, set(), {}, {}, {}, {}, set()
        results, actions, closure_f2, assumes, moves, relies, dlines = {}, [], {}, {}, {}, {}, {}
        abstr_f2, clos_f2 = {}, {}
        # An answer is read with its question (review 1 of the
        # implementation, finding 2): two rows of RELIES.tsv may name one
        # theorem, two rows of ABSTRACTIONS.tsv one witness.
        for q, a in [(q, a) for q, g in answers for a in g]:
            w = a.split(" ")
            if w[0] == "dline" and len(w) > 2:
                dlines.setdefault(tuple(q[1:4]), []).append(a.split(" ", 2)[2])
            elif w[0] == "result" and len(w) > 2:
                results[w[1]] = " ".join(w[2:])
            elif w[0] == "action" and len(w) == 4:
                actions.append(a)
            elif w[0] == "closure":
                # keyed by its question: `closure stmt <t>` and `closure decl
                # <s>` may name one constant (review 2 of the implementation, nit 4)
                closure_f2[tuple(q[:3])] = [] if w[2:] == ["?"] else w[2:]
            elif w[0] == "assumes" and len(w) == 3:
                assumes[(q[1], q[2])] = w[2] == "ok"
            elif w[0] == "moves" and len(w) == 4:
                moves[(q[1], q[2])] = (w[2], w[3] == "holds")
            elif w[0] == "relies":
                relies[tuple(q[1:4])] = w[2:] if len(w) == 5 and w[2] == "ok" else None
            elif w[0] == "contract":
                contracts.append(w[1:])
            elif w[0] == "acts":
                acts[w[1]] = a.split(" ", 2)[2]
            elif w[0] == "check" and w[2] != "ok":
                unknown.add(w[1])
            elif w[0] == "axioms":
                axioms[w[1]] = w[2:]
            elif w[0] == "bodiless":
                bodiless[w[1]] = w[2:]
            elif w[0] == "closure2":
                closure[w[1]] = [] if w[2:] == ["?"] else w[2:]
            elif w[0] == "uses":
                uses[q[1]] = w[2:]
            elif w[0] == "pair" and a == f"pair {q[1]} ok":
                pair_ok.add(q[1])
        for n in names:
            if n in unknown:
                fails.append(f"{n} is no constant of the model")
        # The contracts, as the kernel reduces them.
        seen_keys = {}
        typed = []
        for c in contracts:
            c += ["?"] * (6 - len(c))
            decl, form, comp, key, sysn, rfl = c[:6]
            if "?" in (form, comp, key, sysn):
                fails.append(f"{decl}: not a direct application of a constructor of Cleanroom.Contract to a "
                             "numeral and a string literal (form, component, name and system must reduce)")
                continue
            if rfl != "rfl":
                fails.append(f"{decl}: an accessor does not reduce to what was read")
                continue
            if keys is not None and key not in keys:
                fails.append(f"{decl}: its name \"{key}\" is not a key of the outline")
            if key in seen_keys:
                fails.append(f"{decl}: the key \"{key}\" is also the name of {seen_keys[key]}")
            seen_keys[key] = decl
            typed.append((key, form, comp, sysn, decl))
        typed.sort()
        ideal = idealization_spans(model)
        homes = idealization_homes(model)
        unproved = set()
        for n in [d for *_, d in typed] + [n for n in names if n not in unknown]:
            bad = [a for a in axioms.get(n, []) if a not in LEAN_AXIOMS and a not in ideal]
            if bad:
                unproved.add(n)
                fails.append(f"{n} depends on axioms: {' '.join(bad)}")
            if bodiless.get(n) and bodiless[n] != ["?"]:
                facts.append(f"bodiless {n} {' '.join(bodiless[n])}")
                fails.append(f"{n} rests on constants without a body: {' '.join(bodiless[n])}")
        # A `pair` line only for two theorems whose axioms are allowed: the
        # line says that the property is proved (stage A (d)).
        pair_ok = {r["property"] for r in thm_rows if r["property"] in pair_ok
                   and not {r["theorem"], r["excludes"]} & unproved}
        for r in thm_rows:
            if r["kind"] == "invariant" and r["property"] not in pair_ok and not {r["theorem"], r["excludes"]} & unproved and \
                    all(NAME_OK.fullmatch(r[k]) for k in ("system", "theorem", "excludes")) and \
                    not {r["theorem"], r["excludes"]} & unknown:
                fails.append(f"{r['property']}: the pair check fails (the theorem is not an invariant of its row's "
                             "system, or the excludes theorem is not about its predicate)")
        # Rule A5 (2): the law mark is a short tactic script over the model, in
        # a file of its own; `trivial` is its answer, `says` the absence of one.
        imports = "import Cleanroom\n" + "".join(f"import {r}\n" for r in mods)
        law_rows = [r for r in thm_rows if r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"])
                    and r["theorem"] not in unknown]
        laws = {}
        if law_rows:
            head = imports + "open Cleanroom\n"
            text = head + "".join(f"set_option maxHeartbeats 20000 in example : type_of% {r['theorem']} := by "
                                  "first | trivial | (intros; rfl) | (intros; trivial)\n" for r in law_rows)
            rl, ml = lean_scratch(tmp, copy, "DepthLaw.lean", text, env, bw)
            start = head.count("\n") + 1
            for i, r in enumerate(law_rows):
                errs = [t for s, t in ml.get(start + i, []) if s == "error"]
                mark = "says" if errs else "trivial"
                if mark == "says" and r["property"] in uses and not uses[r["property"]]:
                    mark = "foreign"
                laws[r["property"]] = mark
        # Rule A5 (1): what a person reads in the pairs file comes from a second
        # run that loads the model's extensions; it is copied under a heading
        # and never searched for a line.
        show = [n for n in names if n not in unknown] + \
            [r["theorem"] for r in rel_rows if r["theorem"] not in names and r["theorem"] not in unknown]
        printed = sorted({c for n in show + systems_named for c in closure.get(n, [])} | set(systems_named))
        view = [("type", n, f"#check ({n})") for n in show] + [("print", n, f"#print {n}") for n in printed]
        text_of = {}
        if view:
            head = imports
            rv, mv = lean_scratch(tmp, copy, "DepthView.lean", head + "".join(c + "\n" for _, _, c in view), env, bw)
            start = head.count("\n") + 1
            for i, (kind, ref, _) in enumerate(view):
                got = mv.get(start + i, [])
                errs = [t for s, t in got if s == "error"]
                text_of[(kind, ref)] = "\n".join(t for s, t in got if s == "information") or \
                    ("(error) " + errs[0].splitlines()[0] if errs else "")
        facts[:0] = [f"typed {k} {f} {c} {s}" for k, f, c, s, _ in typed]
        facts += [f"pair {p} ok" for p in sorted(pair_ok, key=lambda x: int(x[1:]))]
        facts += [f"law {p} {laws[p]}" for p in sorted(laws, key=lambda x: int(x[1:]))]
        if fmt >= 2:
            def allowed_axioms(n):
                return n in axioms and axioms[n] != ["?"] and \
                    not [x for x in axioms[n] if x not in LEAN_AXIOMS and x not in ideal]
            res = {k: results[d] for k, f, c, s, d in typed
                   if d in results and results[d] not in ("-", "?") and f in MEMBER_FORMS_2 + ("relates",)}
            # The closure of a property: of the statement of its theorem, and
            # of its system for an invariant row (§5.3, *Closure*).
            pclos = {}
            for r in prop_rows:
                c_ = set(closure_f2.get(("closure", "stmt", r["theorem"]), []))
                if r["kind"] == "invariant":
                    c_ |= set(closure_f2.get(("closure", "decl", r["system"]), [])) | {r["system"]}
                pclos[r["property"]] = c_
            abstr = {}
            for r in abst:
                o = r["object"]
                if r["witness"] == "axiom":
                    # The axiom is the one declaration a span of its own home
                    # line names, as --model-names resolves it for Rocq (J8, J18).
                    named = set()
                    for x in homes.get(r["id"], ()):
                        cands = [d for d in decls or [] if d == x or d.endswith("." + x)]
                        if len(cands) == 1:
                            named.add(cands[0])
                    if o in named and axioms.get(o) == [o]:
                        abstr[r["id"]] = [p["property"] for p in prop_rows if o in axioms.get(p["theorem"], [])]
                    continue
                mv = moves.get((r["moves"], o))
                if assumes.get((r["witness"], o)) and mv and mv[1] and allowed_axioms(r["witness"]) \
                        and allowed_axioms(r["moves"]):
                    abstr[r["id"]] = [p for p, c_ in pclos.items() if o in c_]
            rel_ok = {}
            for r in rel_rows:
                k3 = (r["theorem"], r["key"], r["relation"])
                got = relies.get(k3)
                if not got:
                    continue
                module = got[1]
                if not dl_contract_file(model, module.replace(".", "/") + ".lean") or not allowed_axioms(r["theorem"]):
                    continue
                text = "".join(l + "\n" for l in dlines.get(k3, []))
                rel_ok[(r["property"], r["key"], r["relation"])] = hashlib.sha256(text.encode()).hexdigest()[:12]
            facts += format2_lines(rows, model, res, actions, abstr, rel_ok, systems)
            abstr_f2 = abstr
            clos_f2 = dict(pclos)
            clos_f2.update({s_: set(closure_f2.get(("closure", "decl", s_), [])) for s_ in systems_named})
        pairs = {"type": {n: text_of.get(("type", n), "") for n in show},
                 "print": {n: text_of.get(("print", n), "") for n in printed},
                 "closure": closure,
                 "contracts": [(k, f, c, s, acts.get(d, "-")) for k, f, c, s, d in typed],
                 "abstr": abstr_f2, "relies": rel_rows, "closures": clos_f2}
        return facts, pairs, tool
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

def arch_lines(prefix):
    """{P<n>: line, C<n>: state line} of the architecture of record."""
    out = {}
    try:
        text = open(f"{prefix}-architecture.md", encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        return out
    for l in text.split("\n"):
        m = re.match(r"- (P\d+) \u2014 ", l) or re.match(r"- (C\d+) \u2014 state: ", l)
        if m:
            out[m.group(1)] = l.rstrip()
    return out

def pairs_text(prefix, model, rows, pairs):
    """The pairs file (§3.6): per P<n>, the line of the architecture, the
    type of its theorem and the definitions its statement names, to depth 2;
    per system, its members by form and the number of distinct action sets."""
    arch = arch_lines(prefix)
    out = [f"# The statements of {model}", ""]
    for r in rows:
        p = r["property"]
        out += [f"## {p} ({r['kind']}, {r['grade']})", "", arch.get(p, f"{p}: no line in the architecture"), ""]
        if r["theorem"] in pairs.get("type", {}):
            out += ["```", pairs["type"][r["theorem"]], "```", ""]
        names = [r["system"]] if r["kind"] == "invariant" else []
        names += pairs.get("closure", {}).get(r["theorem"], [])
        shown, texts = [], []
        for n in names:
            if n in pairs.get("print", {}) and n not in shown:
                shown.append(n)
                if pairs["print"][n] not in texts:
                    texts.append(pairs["print"][n])
        if texts:
            out += ["```"] + texts + ["```", ""]
        # Depth format 2: the rows of ABSTRACTIONS.tsv the property rests on
        # (the `rests` of the typed file) and its rows of RELIES.tsv, each
        # with the type of its theorem from the second run.
        rests = [i for i, ps in sorted(pairs.get("abstr", {}).items()) if p in ps]
        if rests:
            out += ["Rests on: " + ", ".join(rests) + " (ABSTRACTIONS.tsv)", ""]
        for rr in pairs.get("relies", []):
            if rr["property"] == p:
                out += [f"Row of RELIES.tsv: {rr['key']} {rr['relation']} {rr['theorem']}", ""]
                if rr["theorem"] in pairs.get("type", {}):
                    out += ["```", pairs["type"][rr["theorem"]], "```", ""]
    members = {}
    for key, form, comp, sysn, acts in pairs.get("contracts", []):
        if sysn not in ("-", "?"):
            d = members.setdefault(sysn, {"forms": {}, "acts": set()})
            d["forms"][form] = d["forms"].get(form, 0) + 1
            if form == "refines":
                d["acts"].add(acts)
    if members:
        out += ["## Systems", ""]
        for s in sorted(members):
            d = members[s]
            forms = " ".join(f"{f} {d['forms'].get(f, 0)}" for f in ("establishes", "refines", "writes"))
            out.append(f"- `{s}`: {forms}; action sets {len(d['acts'])}")
        out.append("")
    return "\n".join(out).rstrip("\n") + "\n"

def stable_reason(l):
    """A reason of the typed reader as it is written into the typed file: one
    line, without the path of the scratch directory, the directories of any
    other absolute path of the host (a toolchain, a home) nor a timing
    (review 4, finding 3)."""
    l = re.sub(r"(?:/[^\s'\"|:]+)*/cc-(?:depth|view)\.[A-Za-z0-9_]+/(?:model/|view/)?", "", l)
    l = re.sub(r"(?<![\w.~])/(?:[^\s'\"|:/]+/)+", "", l)
    l = re.sub(r"\s*\(\d+(?:\.\d+)?m?s\)", "", l)
    return " ".join(l.split())

def build_reason(text, n=4):
    """The reason of a failed Lake build: its `error:` lines (the first line
    of each message; not the job lines `✖ [3/9] …` nor the `trace:` lines),
    sorted and cut, so that the order in which Lake ends its jobs changes
    nothing (review 4, finding 3)."""
    errs = []
    for l in text.split("\n"):
        l = l.strip()[:200]
        if l.startswith("error:") and l != "error: build failed" and l not in errs:
            errs.append(l)
    return " | ".join(sorted(errs)[:n]) if errs else tail(text, 3)

def laid_by_session(prefix, sdig):
    """[(sha256, path)] of the project files (not of the system layer) that
    the latest collected system session laid with the layer sdig, from the
    `laid-file:` lines of its launch record; None when no record names that
    layer (no campaign, or a layer no system session laid)."""
    repro = f"{prefix}-cc7/repro"
    best = None
    try:
        names = os.listdir(repro)
    except OSError:
        return None
    for n in names:
        m = re.fullmatch(r"launch-model-author-(\d+)\.txt", n)
        if not m:
            continue
        try:
            lines = open(os.path.join(repro, n), encoding="utf-8", errors="replace").read().split("\n")
        except OSError:
            continue
        if "systems: yes" not in lines or f"systems-sha256: {sdig}" not in lines or \
                not any(l.startswith("collected: ") for l in lines):
            continue
        laid = []
        for l in lines:
            k = re.fullmatch(r"laid-file: ([0-9a-f]{64})  (.+)", l)
            if k and not k.group(2).startswith("/") and ".." not in k.group(2).split("/"):
                laid.append((k.group(1), k.group(2)))
        if best is None or int(m.group(1)) > best[0]:
            best = (int(m.group(1)), laid)
    return best[1] if best else None

def systems_view(model, prefix, tmp, fmt):
    """What --systems reads (review 4, finding 2; review 5, finding 1): the
    files of the system layer, and the project files (`_RocqProject`,
    `lakefile.toml`, `lean-toolchain`, …) with the bytes the system session
    that laid this layer laid (kept in repro/laid-files/), never as a
    contract session left them; outside a campaign, the project files of the
    model (also when the record names none). Never a file of the contract
    layer nor README.md."""
    import hashlib
    view = os.path.join(tmp, "view")
    os.makedirs(view)
    def put(rel, src):
        out = os.path.join(view, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copyfile(src, out)
    layer = dl_system_layer(model, fmt)
    for rel in layer:
        put(rel, os.path.join(model, rel))
    laid = laid_by_session(prefix, dl_systems_digest(model, fmt))
    if not laid:
        # No campaign, or a record without `laid-file:` lines (one written
        # before collect kept them): the project files of the model. The
        # launcher stages no reader's line after a contract session wrote
        # .next in any case (cc-actor.sh, depth-loop-ended).
        for rel in dl_files(model):
            if rel not in layer and rel != "README.md" and not dl_contract_file(model, rel):
                put(rel, os.path.join(model, rel))
        return view
    for sha, rel in laid:
        here = os.path.join(model, rel)
        if os.path.isfile(here) and hashlib.sha256(open(here, "rb").read()).hexdigest() == sha:
            put(rel, here)
        elif os.path.isfile(os.path.join(f"{prefix}-cc7/repro/laid-files", sha)):
            put(rel, os.path.join(f"{prefix}-cc7/repro/laid-files", sha))
    return view

TYPED_FACT = re.compile(
    r"typed \S+ \S+ \d+ \S+|pair P\d+ ok|law P\d+ (?:trivial|says|foreign)|bodiless \S+(?: \S+)+"
    r"|result \S+ \S.*|action \S+ \S+ \d+|abstraction I\d+ ok rests (?:-|P\d+(?: P\d+)*)"
    r"|relies P\d+ \S+ (?:implies|differs) ok [0-9a-f]{12}")

def typed_fact_ok(l):
    """A fact line of the typed file (cc7-sl/references/report-format.md,
    *The typed reader*): of a known word and shape, one line for every
    reader of lines (no character `str.splitlines` splits at), and no
    control character."""
    return TYPED_FACT.fullmatch(l) is not None and l.splitlines() == [l] and \
        not any(ord(c) < 32 or 127 <= ord(c) <= 159 for c in l)

def depth(args):
    systems = args.count("--systems")
    # --closures: the closures of format 2 on stderr, `closure <P<n> or
    # system> <names>`, the same in both languages (a test compares them).
    closures = args.count("--closures")
    rest = [a for a in args if a not in ("--systems", "--closures")]
    if systems > 1 or closures > 1 or len(rest) != 1 or rest[0].startswith("-"):
        die(DEPTH_USAGE)
    model = rest[0].rstrip("/")
    if not os.path.isdir(model):
        die(f"{model}/ is not a directory")
    m = re.fullmatch(r"(.+)-formal(?:\.next)?", os.path.basename(model))
    if not m:
        die(DEPTH_USAGE)
    prefix = os.path.join(os.path.dirname(model), m.group(1))
    fails = []
    rows = cells_ok(properties_rows(model), "PROPERTIES.tsv", "property", r"P[1-9]\d*", "P<n>", fails)
    keys = None if systems else outline_keys(prefix)
    pre = os.path.join(model, dl_prelude(model))
    import hashlib
    pre_sha = hashlib.sha256(open(pre, "rb").read()).hexdigest() if os.path.isfile(pre) else "-"
    if pre_sha == "-":
        fails.append(f"no prelude {dl_prelude(model)}")
    # The depth format of the campaign (the marker at the skill pin): a
    # format-2 model gets the lines of design/better-formal-model-for-cc-6.md
    # §5; a format-1 typed file keeps its bytes.
    fmt = depth_format(prefix)[0]
    fmt = fmt if isinstance(fmt, int) else 1
    mdig, sdig = dl_model_digest(model), dl_systems_digest(model, fmt)
    vtmp = scratch_tmp("cc-view.") if systems else None
    try:
        # --systems reads the system layer as the system session laid it.
        src = systems_view(model, prefix, vtmp, fmt) if systems else model
        if dl_language(src) == "rocq":
            facts, pairs, tool = depth_rocq(src, prefix, rows, keys, systems, fails, fmt)
        else:
            facts, pairs, tool = depth_lean(src, prefix, rows, keys, systems, fails, fmt)
    except subprocess.TimeoutExpired as e:
        # A scratch process that outlives CC_SCRATCH_TIMEOUT: one line, no fact.
        facts, pairs, tool = [], {}, "unknown"
        fails.append(f"a scratch process ran longer than {int(e.timeout)} s (CC_SCRATCH_TIMEOUT)")
    except ScratchOutput as e:
        # A scratch process that wrote more than the reader keeps: one line,
        # no fact (Appendix J, J23).
        facts, pairs, tool = [], {}, "unknown"
        fails.append(str(e))
    finally:
        if vtmp:
            shutil.rmtree(vtmp, ignore_errors=True)
    # The typed output is of its grammar, or the file is no PASS: one line per
    # fact, of a known word and shape, no control character or separator a
    # reader of lines would split at (review 1 of the implementation,
    # finding 1). A line that is not is left out, and named.
    good = []
    for l in facts:
        if typed_fact_ok(l):
            good.append(l)
        else:
            fails.append(f"the typed output holds a line that is not of its grammar: {l[:120]!r}")
    facts = good
    if closures:
        for k, v in sorted((pairs or {}).get("closures", {}).items()):
            print(f"closure {k} {' '.join(sorted(v)) or '-'}", file=sys.stderr)
    verdict = "FAIL" if fails else "PASS"
    # The reasons are written into the typed file (review 3, finding 1), where
    # the launcher reads them for a continue: stable, so a second run gives
    # the same bytes (no path of the scratch directory, no timing).
    fails = [stable_reason(l) for l in fails]
    text = "".join(f"{l}\n" for l in [f"depth-typed {2 if fmt >= 2 else 1}", f"model-sha256: {mdig}", f"prelude-sha256: {pre_sha}",
                                      f"systems-sha256: {sdig}", f"tool: {tool}"] + facts +
                   [f"FAIL C-D9 {l}" for l in fails] + [f"DEPTH-CHECK {verdict}"])
    repro = f"{prefix}-cc7/repro"
    os.makedirs(repro, exist_ok=True)
    typed_n = dl_typed_name(model, systems)
    typed_p = os.path.join(repro, typed_n)
    pairs_p = os.path.join(repro, typed_n.replace("depth-typed-", "properties-")[:-4] + ".md")
    for l in fails:
        print(f"FAIL C-D9 {l}")
    # A typed file that failed is written again: only a file that passed is
    # compared, the reasons of a failure need not repeat byte for byte
    # (review 4, finding 3).
    old_ = open(typed_p, encoding="utf-8", errors="replace").read() if os.path.isfile(typed_p) else None
    if old_ is not None and old_ != text and old_.endswith("DEPTH-CHECK PASS\n"):
        print(f"{typed_p} holds another text than this run gives")
        print("DEPTH-CHECK MISMATCH")
        sys.exit(1)
    with open(typed_p, "w", encoding="utf-8") as f:
        f.write(text)
    with open(pairs_p, "w", encoding="utf-8") as f:
        f.write(pairs_text(prefix, model, rows, pairs))
    print(f"typed: {typed_p}")
    print(f"pairs: {pairs_p}")
    print(f"DEPTH-CHECK {verdict}")
    sys.exit(1 if fails else 0)

ROCQ_CONTRACT_DEF = re.compile(r"(?m)^[ \t]*Definition[ \t]+([A-Za-z_][\w']*)\s*:\s*(?:Cleanroom\.)?Contract\s*:=")
MARK = "@@CC "

def rocq_term(text, i):
    """(term, end) of the next term of a Rocq application at offset i: a
    parenthesized group, a string literal, or a word."""
    n = len(text)
    while i < n and text[i].isspace():
        i += 1
    if i >= n:
        return "", i
    if text[i] == "(":
        depth, j = 0, i
        while j < n:
            if text[j] == "(":
                depth += 1
            elif text[j] == ")":
                depth -= 1
                if depth == 0:
                    return text[i:j + 1], j + 1
            elif text[j] == '"':
                j = text.index('"', j + 1) if '"' in text[j + 1:] else n
            j += 1
        return text[i:], n
    if text[i] == '"':
        j = text.find('"', i + 1)
        return text[i:j + 1], j + 1
    j = i
    while j < n and not text[j].isspace() and text[j] not in "()":
        j += 1
    return text[i:j], j

def rocq_action_sets(text, mod):
    """{qualified contract: its action set} of the refines contracts of a
    contract file, read from its text as the lexer reads it (the term after
    the system), spaces normalized."""
    out = {}
    for m in re.finditer(r"(?m)^[ \t]*Definition[ \t]+([A-Za-z_][\w']*)\s*:\s*(?:Cleanroom\.)?Contract\s*:=\s*"
                         r"(?:Cleanroom\.)?refines\b", text):
        i, terms = m.end(), []
        for _ in range(4):
            t, i = rocq_term(text, i)
            terms.append(t)
        if len(terms) == 4 and terms[3]:
            out[f"{mod}.{m.group(1)}"] = " ".join(terms[3].split())
    return out

def rocq_blocks(out):
    """{mark: text} of a compile's output split at the `@@CC <k>` lines."""
    blocks, cur = {}, None
    for l in out.split("\n"):
        if l.startswith(MARK):
            cur = l[len(MARK):].strip()
            blocks[cur] = []
        elif cur is not None:
            blocks[cur].append(l)
    return {k: "\n".join(v).strip("\n") for k, v in blocks.items()}

def rocq_error_line(err):
    """The line of the error: the last `File …, line <n>` before `Error:` (a
    warning, such as one of a Redirect, has a place of its own)."""
    i = err.find("Error:")
    ms = re.findall(r'File "[^"]*", line (\d+)', err[:i] if i >= 0 else err)
    return int(ms[-1]) if ms else None

CC_READER_V = r'''(* The closure program of the typed reader (design/better-formal-model-for-cc-6.md
   §5.3, Appendix G): compiled before and without the model, under the
   logical path CcR. It lists the declarations of the model a term names,
   by a walk over Constr.Unsafe.kind, never from printed text. *)
From Ltac2 Require Import Ltac2.
From Ltac2 Require Pstring Reference.

(* A kernel term shares its subterms and a walk of it is a walk of a tree: a
   `let` chain of 40 steps is 2^40 nodes. Ltac2 has no table keyed by a term,
   so each walk and each print of one term stops after [budget] nodes, and
   each print past [byte_budget] bytes, with the exception CcTooLarge (the
   probe does not compile: a FAIL C-D9), and a reference is listed once per
   term (Appendix J, J23). *)
Ltac2 Type exn ::= [ CcTooLarge ].
Ltac2 budget () : int := 200000.
Ltac2 tick (b : int ref) : unit :=
  Ref.decr b;
  if Int.lt (Ref.get b) 0 then Control.throw CcTooLarge else ().
Ltac2 rec ref_mem (r : Std.reference) (l : Std.reference list) : bool :=
  match l with [] => false | x :: q => if Reference.equal r x then true else ref_mem r q end.
Ltac2 push (r : Std.reference) (acc : Std.reference list) : Std.reference list :=
  if ref_mem r acc then acc else r :: acc.

Ltac2 rec refs_in (b : int ref) (acc : Std.reference list) (c : constr) : Std.reference list :=
  tick b;
  let go := refs_in b in
  match Constr.Unsafe.kind c with
  | Constr.Unsafe.Cast a _ t => go (go acc a) t
  | Constr.Unsafe.Prod x t => go (go acc (Constr.Binder.type x)) t
  | Constr.Unsafe.Lambda x t => go (go acc (Constr.Binder.type x)) t
  | Constr.Unsafe.LetIn x v t => go (go (go acc (Constr.Binder.type x)) v) t
  | Constr.Unsafe.App f args => Array.fold_left go (go acc f) args
  | Constr.Unsafe.Constant k _ => push (Std.ConstRef k) acc
  | Constr.Unsafe.Ind i _ => push (Std.IndRef i) acc
  | Constr.Unsafe.Constructor k _ => push (Std.ConstructRef k) acc
  | Constr.Unsafe.Case _ r _ s brs => let (rt, _) := r in Array.fold_left go (go (go acc rt) s) brs
  | Constr.Unsafe.Fix _ _ bs ts =>
      Array.fold_left go (Array.fold_left (fun a x => go a (Constr.Binder.type x)) acc bs) ts
  | Constr.Unsafe.CoFix _ bs ts =>
      Array.fold_left go (Array.fold_left (fun a x => go a (Constr.Binder.type x)) acc bs) ts
  | Constr.Unsafe.Proj p _ c => go (push (Std.IndRef (Proj.ind p)) acc) c
  | Constr.Unsafe.Array _ vs d t => Array.fold_left go (go (go acc d) t) vs
  | _ => acc
  end.
Ltac2 refs (acc : Std.reference list) (c : constr) : Std.reference list := refs_in (Ref.ref (budget ())) acc c.

Ltac2 path_eq (a : ident list) (b : ident list) : bool := List.equal Ident.equal a b.
Ltac2 rec mem (p : ident list) (l : ident list list) : bool :=
  match l with [] => false | q :: r => if path_eq p q then true else mem p r end.
Ltac2 rec path_string (p : ident list) : string :=
  match p with
  | [] => ""
  | [x] => Ident.to_string x
  | x :: r => String.app (Ident.to_string x) (String.app "." (path_string r))
  end.

(* a reference of the model: under <root>, and not of the prelude, the module
   <root>.Cleanroom (a module under it, theories/Cleanroom/X.v, is the model's) *)
Ltac2 in_model (root : ident) (p : ident list) : bool :=
  match p with
  | a :: b :: q =>
      if Ident.equal a root then Bool.neg (Bool.and (Ident.equal b @Cleanroom) (Int.equal (List.length q) 1))
      else false
  | _ => false
  end.

(* the transparent body of a constant, or None: a Qed proof and an opaque constant are never read *)
Ltac2 body (r : Std.reference) : constr option :=
  let c := Env.instantiate r in
  let b := Std.eval_cbv { Std.rStrength := Std.Norm; Std.rBeta := false; Std.rMatch := false; Std.rFix := false;
                          Std.rCofix := false; Std.rZeta := false; Std.rDelta := false; Std.rConst := [r] } c in
  if Constr.equal b c then None else Some b.

Ltac2 kind_of (r : Std.reference) : string :=
  match r with
  | Std.ConstRef _ => match body r with Some _ => "def" | None => "opaque" end
  | Std.IndRef _ => "inductive"
  | Std.ConstructRef _ => "ctor"
  | Std.VarRef _ => "var"
  end.

(* Format 2 (design/better-formal-model-for-cc-6.md §5.3, §5.4). The reader's
   own printer: names and applications, binders by their types, a local by its
   index; never the pretty printer, so no notation of the model reaches it.
   It gathers its pieces in a list and joins them once, and each print stops
   past [byte_budget] bytes (Appendix J, J23). *)
Ltac2 int_s (n : int) : string := Message.to_string (Message.of_int n).
Ltac2 cat (l : string list) : string := String.concat "" l.
Ltac2 byte_budget () : int := 1000000.
(* a piece of a print, charged to the byte budget [y] *)
Ltac2 emit (y : int ref) (acc : string list) (s : string) : string list :=
  Ref.set y (Int.sub (Ref.get y) (String.length s));
  if Int.lt (Ref.get y) 0 then Control.throw CcTooLarge else s :: acc.
(* a primitive string, quoted: a character outside the printable ASCII, a
   quote and a backslash by their code, so no answer holds a line break; in
   time linear in its length, which the budget is charged before *)
Ltac2 quote (y : int ref) (acc : string list) (s : string) : string list :=
  let n := String.length s in
  (if Int.lt (Ref.get y) (Int.add n 2) then Control.throw CcTooLarge else ());
  let rec go (i : int) (start : int) (out : string list) :=
    if Int.equal i n then String.sub s start (Int.sub n start) :: out
    else
      let k := Char.to_int (String.get s i) in
      if Bool.or (Int.lt k 32) (Bool.or (Int.gt k 126) (Bool.or (Int.equal k 34) (Int.equal k 92)))
      then go (Int.add i 1) (Int.add i 1) (cat ["#"; int_s k; ";"] :: String.sub s start (Int.sub i start) :: out)
      else go (Int.add i 1) start out in
  emit y acc (cat ["'"; cat (List.rev (go 0 0 [])); "'"]).
(* the pieces of [f] of each of [xs], each after [sep] *)
Ltac2 pieces (e : string list -> string -> string list) (f : string list -> 'a -> string list)
    (acc : string list) (sep : string) (xs : 'a array) : string list :=
  Array.fold_left (fun acc x => f (e acc sep) x) acc xs.
Ltac2 rec pr_in (b : int ref) (y : int ref) (acc : string list) (c : constr) : string list :=
  tick b;
  let e := emit y in
  let pr := pr_in b y in
  match Constr.Unsafe.kind c with
  | Constr.Unsafe.Rel n => e (e acc "#") (int_s n)
  | Constr.Unsafe.Var x => e acc (Ident.to_string x)
  | Constr.Unsafe.Sort _ =>
      e acc (if Constr.equal c 'Prop then "Prop" else if Constr.equal c 'Set then "Set" else "Type")
  | Constr.Unsafe.Cast a _ _ => pr acc a
  | Constr.Unsafe.Prod x t => e (pr (e (pr (e acc "(") (Constr.Binder.type x)) " -> ") t) ")"
  | Constr.Unsafe.Lambda x t => e (pr (e (pr (e acc "(fun ") (Constr.Binder.type x)) " => ") t) ")"
  | Constr.Unsafe.LetIn x v t =>
      e (pr (e (pr (e (pr (e acc "(let ") (Constr.Binder.type x)) " := ") v) " in ") t) ")"
  | Constr.Unsafe.App f args => e (pieces e pr (pr (e acc "(") f) " " args) ")"
  | Constr.Unsafe.Constant k _ => e acc (path_string (Env.path (Std.ConstRef k)))
  | Constr.Unsafe.Ind i _ => e acc (path_string (Env.path (Std.IndRef i)))
  | Constr.Unsafe.Constructor k _ => e acc (path_string (Env.path (Std.ConstructRef k)))
  | Constr.Unsafe.Case _ r _ s brs =>
      let (rt, _) := r in
      e (pieces e pr (e (pr (e (pr (e acc "(match ") s) " return ") rt) " with") " ; " brs) ")"
  | Constr.Unsafe.Fix ks i bs ts =>
      let acc := pieces e (fun a k => e a (int_s k)) (e (e acc "(fix ") (int_s i)) " " ks in
      let acc := pieces e (fun a x => pr a (Constr.Binder.type x)) (e acc " :") " " bs in
      e (pieces e pr (e acc " :=") " " ts) ")"
  | Constr.Unsafe.CoFix i bs ts =>
      let acc := pieces e (fun a x => pr a (Constr.Binder.type x)) (e (e (e acc "(cofix ") (int_s i)) " :") " " bs in
      e (pieces e pr (e acc " :=") " " ts) ")"
  | Constr.Unsafe.Proj p _ x =>
      let acc := e (e (e (e acc "(proj ") (path_string (Env.path (Std.IndRef (Proj.ind p))))) " ")
                   (int_s (Proj.index p)) in
      e (pr (e acc " ") x) ")"
  | Constr.Unsafe.Uint63 i => e (e (e acc "(uint63 ") (Message.to_string (Uint63.print i))) ")"
  | Constr.Unsafe.Float _ => e (e (e acc "(float ") (Message.to_string (Message.of_constr c))) ")"
  | Constr.Unsafe.String x => e (quote y (e acc "(string ") (Pstring.to_string x)) ")"
  | Constr.Unsafe.Array _ vs d t => e (pieces e pr (pr (e (pr (e acc "(array ") t) " ") d) " " vs) ")"
  | _ => e acc "_"
  end.
Ltac2 pr (c : constr) : string := cat (List.rev (pr_in (Ref.ref (budget ())) (Ref.ref (byte_budget ())) [] c)).

(* a constant of type Cleanroom.Contract (of the prelude under the model's root) *)
Ltac2 is_contract (r : Std.reference) : bool :=
  match r with
  | Std.ConstRef _ =>
      match Constr.Unsafe.kind (Constr.type (Env.instantiate r)) with
      | Constr.Unsafe.Ind i _ =>
          match List.rev (Env.path (Std.IndRef i)) with
          | a :: b :: _ => Bool.and (String.equal (Ident.to_string a) "Contract")
                                    (String.equal (Ident.to_string b) "Cleanroom")
          | _ => false
          end
      | _ => false
      end
  | _ => false
  end.

(* the reading of a contract: its constructor and the arguments that are no
   proof (its witnesses are left out) *)
Ltac2 reading (r : Std.reference) : (constr * constr list) option :=
  match body r with
  | None => None
  | Some b =>
      match Constr.Unsafe.kind b with
      | Constr.Unsafe.App f args =>
          Some (f, List.filter (fun a => Bool.neg (Constr.equal (Constr.type (Constr.type a)) 'Prop))
                               (Array.to_list args))
      | _ => Some (b, [])
      end
  end.

(* what a declaration names: its type; the reading of a contract, the body of
   a constant that unfolds, the constructors of an inductive type *)
Ltac2 next_of (r : Std.reference) : Std.reference list :=
  let more := refs [] (Constr.type (Env.instantiate r)) in
  match r with
  | Std.ConstRef _ =>
      match is_contract r with
      | true => match reading r with Some (_, args) => List.fold_left refs more args | None => more end
      | false => match body r with Some b => refs more b | None => more end
      end
  | Std.IndRef i =>
      let d := Ind.data i in
      let n := Ind.nconstructors d in
      let rec go (k : int) (acc : Std.reference list) :=
        if Int.equal k n then acc
        else go (Int.add k 1) (Std.ConstructRef (Ind.get_constructor d k) :: acc) in
      go 0 more
  | _ => more
  end.

Ltac2 rec walk (root : ident) (seen : ident list list) (out : (ident list * string) list)
    (todo : Std.reference list) : (ident list * string) list :=
  match todo with
  | [] => out
  | r :: rest =>
    let p := Env.path r in
    if Bool.or (mem p seen) (Bool.neg (in_model root p)) then walk root seen out rest
    else walk root (p :: seen) ((p, kind_of r) :: out) (List.append (next_of r) rest)
  end.

Ltac2 rec show (l : (ident list * string) list) : unit :=
  match l with
  | [] => ()
  | (p, k) :: r =>
      (match String.equal k "ctor" with
       | true => ()
       | false => Message.print (Message.of_string (String.app "  " (String.app (path_string p) (String.app ":" k))))
       end); show r
  end.

(* closure of a declaration; of a statement when [stmt] is true (the type only) *)
Ltac2 closure_of (tok : string) (stmt : bool) (p : ident list) : unit :=
  match Env.get p with
  | None => Message.print (Message.of_string (String.app tok (String.app " closure ? " (path_string p))))
  | Some r =>
      let root := List.hd p in
      let start := match stmt with
                   | true => refs [] (Constr.type (Env.instantiate r))
                   | false => [r] end in
      let l := walk root [] [] start in
      Message.print (Message.of_string (String.app tok (String.app " closure " (path_string p))));
      show (List.filter (fun (q, _) => Bool.neg (path_eq p q)) l);
      Message.print (Message.of_string (String.app tok " end"))
  end.
Ltac2 statement (tok : string) (p : ident list) : unit := closure_of tok true p.

(* format 2, the pairs file: the constants of the model a declaration names,
   and those these name (depth 2), never read from printed text *)
Ltac2 near (tok : string) (p : ident list) : unit :=
  match Env.get p with
  | None => Message.print (Message.of_string (String.app tok (String.app " near ? " (path_string p))))
  | Some r =>
      let root := List.hd p in
      let keep l := List.filter (fun x => in_model root (Env.path x)) l in
      let d1 := keep (next_of r) in
      let d2 := List.concat (List.map (fun x => keep (next_of x)) d1) in
      let rec emit (seen : ident list list) (l : Std.reference list) :=
        match l with
        | [] => ()
        | x :: rest =>
            let q := Env.path x in
            if Bool.or (mem q seen) (path_eq q p) then emit seen rest
            else (Message.print (Message.of_string (cat ["  "; path_string q; ":"; kind_of x])); emit (q :: seen) rest)
        end in
      Message.print (Message.of_string (String.app tok (String.app " near " (path_string p))));
      emit [] (List.append d1 d2);
      Message.print (Message.of_string (String.app tok " end"))
  end.
Ltac2 declaration (tok : string) (p : ident list) : unit := closure_of tok false p.

Ltac2 say (tok : string) (l : string list) : unit := Message.print (Message.of_string (cat (tok :: " " :: l))).

Ltac2 reading_string (r : Std.reference) : string :=
  match reading r with
  | Some (f, args) => cat (pr f :: List.map (fun a => String.app " " (pr a)) args)
  | None => "?"
  end.

(* the reading of a contract, one line per argument that is no proof *)
Ltac2 contract_reading (tok : string) (p : ident list) : unit :=
  match Env.get p with
  | None => say tok ["reading ?"]
  | Some r =>
      match reading r with
      | None => say tok ["reading ?"]
      | Some (f, args) =>
          say tok ["reading "; pr f];
          List.iter (fun a => say tok ["rarg "; pr a]) args
      end
  end;
  say tok ["end"].

(* the constructors of the action type of a system, with their arity, or - - *)
Ltac2 actions (tok : string) (act : ident list) (sys : ident list) : unit :=
  match Env.get act, Env.get sys with
  | Some a, Some s =>
      let root := List.hd sys in
      let c := Std.eval_hnf (Constr.Unsafe.make (Constr.Unsafe.App (Env.instantiate a) (Array.make 1 (Env.instantiate s)))) in
      (match Constr.Unsafe.kind c with
       | Constr.Unsafe.Ind i _ =>
           if in_model root (Env.path (Std.IndRef i)) then
             let d := Ind.data i in
             let n := Ind.nconstructors d in
             let rec arity (t : constr) (k : int) :=
               match Constr.Unsafe.kind t with
               | Constr.Unsafe.Prod _ b => arity b (Int.add k 1)
               | _ => k
               end in
             let rec go (k : int) :=
               if Int.equal k n then ()
               else
                 let ctor := Std.ConstructRef (Ind.get_constructor d k) in
                 say tok ["action "; path_string (Env.path ctor); " ";
                          int_s (Int.sub (arity (Constr.type (Env.instantiate ctor)) 0) (Ind.nparams d))];
                 go (Int.add k 1) in
             go 0
           else say tok ["action - -"]
       | _ => say tok ["action - -"]
       end)
  | _, _ => say tok ["action ?"]
  end;
  say tok ["end"].

(* one line of the digest of a declaration, by the printer above *)
Ltac2 describe (tok : string) (p : ident list) : unit :=
  match Env.get p with
  | None => ()
  | Some r =>
      let ty := Constr.type (Env.instantiate r) in
      match r with
      | Std.ConstRef _ =>
          match is_contract r with
          | true => say tok ["dN "; path_string p; " := "; reading_string r]
          | false =>
              match body r with
              | Some b => say tok ["dN "; path_string p; " : "; pr ty; " := "; pr b]
              | None => say tok ["dN "; path_string p; " : "; pr ty]
              end
          end
      | Std.IndRef i =>
          say tok ["dN "; path_string p; " : "; pr ty];
          let d := Ind.data i in
          let n := Ind.nconstructors d in
          let rec go (k : int) :=
            if Int.equal k n then ()
            else
              let ctor := Std.ConstructRef (Ind.get_constructor d k) in
              say tok ["dN "; path_string p; " | "; path_string (Env.path ctor); " : ";
                       pr (Constr.type (Env.instantiate ctor))];
              go (Int.add k 1) in
          go 0
      | _ => ()
      end
  end.

(* the digest lines of a row of RELIES.tsv: the type of the theorem, the
   reading of the contract, and the declarations of their closures *)
Ltac2 digest (tok : string) (thm : ident list) (decl : ident list) : unit :=
  match Env.get thm, Env.get decl with
  | Some t, Some d =>
      let root := List.hd decl in
      let ty := Constr.type (Env.instantiate t) in
      say tok ["dT "; pr ty];
      say tok ["dR "; reading_string d];
      let l := walk root [] [] (List.append (refs [] ty) [d]) in
      List.iter (fun (q, k) => match String.equal k "ctor" with true => () | false => describe tok q end) l
  | _, _ => say tok ["d ?"]
  end;
  say tok ["end"].
'''

ROCQ_FORMS = ("establishes", "refines", "writes", "functional", "codes", "opaque", "relates", "performs")
ROCQ_MEMBER = ("establishes", "refines", "writes", "performs")

ROCQ_RESERVED_ROOTS = {"CcR", "Stdlib", "Corelib", "Ltac2", "Coq", "Rocq", "Ltac2Ltac1"}

def rocq_project_shape(model):
    """Rule A4 (design/better-formal-model-for-cc-6.md §3), Rocq: _RocqProject
    is the line `-Q theories <Root>`, then one source path per line. No other
    option line (an `-arg`, an `-R`, a second `-Q`). (root, files) or why."""
    try:
        lines = open(os.path.join(model, "_RocqProject"), encoding="utf-8").read().split("\n")
    except (OSError, UnicodeDecodeError):
        return None, None, "no _RocqProject"
    m = re.fullmatch(r"-Q theories ([A-Z][A-Za-z0-9_]*)", lines[0].strip()) if lines else None
    if not m:
        return None, None, "_RocqProject does not start with -Q theories <Root>"
    if m.group(1) in ROCQ_RESERVED_ROOTS:
        # The probe Requires the reader's module CcR and Imports modules of the
        # library: a model under one of these names would stand for them.
        return None, None, f"_RocqProject: the root {m.group(1)} is a name of the reader or of the library"
    files = [l.strip() for l in lines[1:] if l.strip()]
    for rel in files:
        if rel.startswith("-"):
            return None, None, f"_RocqProject: an option line other than -Q theories <Root>: {rel[:80]!r}"
    return m.group(1), files, None

def rocq_contract_terms(text):
    """{name: (form, component, key, system as written or None)} of the
    `Definition <name> : Contract := <constructor> <numeral> "<key>" …`
    sentences of a contract file, as the lexer reads them: the proposal the
    kernel then checks (rule A2). A definition it cannot read maps to None."""
    out = {}
    for m in re.finditer(r"(?m)^[ \t]*Definition[ \t]+([A-Za-z_][\w']*)\s*:\s*(?:Cleanroom\.)?Contract\s*:=\s*", text):
        i, terms = m.end(), []
        for _ in range(4):
            t, i = rocq_term(text, i)
            terms.append(t)
        ctor = terms[0].split(".")[-1]
        ok = ctor in ROCQ_FORMS and re.fullmatch(r"\d+", terms[1]) and re.fullmatch(r'"[^"\s]+"', terms[2])
        sysw = terms[3] if ctor in ROCQ_MEMBER else None
        if ok and (sysw is None or re.fullmatch(r"[A-Za-z_][\w'.]*", sysw)):
            out[m.group(1)] = (ctor, terms[1], terms[2][1:-1], sysw)
        else:
            out[m.group(1)] = None
    return out

def read_pa_depth(text, allowed, every=False):
    """(axioms, why) of one `Print Assumptions` answer file (rule A2, the Rocq
    strict shapes): exactly `Closed under the global context`, or `Axioms:`
    followed by lines `<full name> : <type>` and their continuation lines
    (indented by two spaces). Any other line is a failure: `… is assumed to
    be guarded.`, `… is assumed to be positive.`, `… relies on an unsafe
    hierarchy.`, `used in … to prove`. `allowed` judges a full name; with
    `every`, the axioms are all the names listed, allowed or not."""
    if text == "Closed under the global context\n":
        return [], None
    lines = text.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0] != "Axioms:":
        return [], f"an output of Print Assumptions that is not known: {tail(text, 2)!r}"
    names = []
    for l in lines[1:]:
        m = re.fullmatch(rf"({NAME}) : .*", l)
        if m:
            names.append(m.group(1))
        elif not (l.startswith("  ") and l.strip()):
            return [], f"an output of Print Assumptions that is not known: {l[:120]!r}"
    if not names:
        return [], "an Axioms: list with no name"
    return names if every else [n for n in names if not allowed(n)], None

def rocq_format2(f2, tok, typed, abst, rel_rows, prop_rows, systems_named, model, root, systems, idealized,
                 axioms_of, listed):
    """(lines, abstractions, closures) of depth format 2 of a Rocq model, from
    the answers of the probe (kernel-checked terms, Print Assumptions, the
    Ltac2 program). `idealized(o, I<n>)` says whether a full name is an
    axiom a span of the home line I<n> of IDEALIZATIONS.md names;
    `axioms_of` gives every axiom of the `Print Assumptions` answer of a
    theorem (or None); `listed`, the declarations the lexer reads: a
    closure lists these and no other, as in Lean (Appendix J, J17)."""
    def closure(kind, ref):
        return {l.strip().split(":")[0] for l in f2.get((kind, ref)) or [] if l.startswith("  ")} & listed
    def ok_pa(kind, ref):
        return f2.get((kind, ref)) == []
    results = {}
    for k, form, c, s, d in typed:
        ls = f2.get(("f2read", k)) or []
        args = [l[len(tok) + 6:] for l in ls if l.startswith(f"{tok} rarg ")]
        def res(i):
            if i >= len(args):
                return None
            v = args[i].lstrip("(").split(" ")[0].split(".")[-1]
            return {"r_void": "void", "r_among": "among", "r_unbounded": "unbounded"}.get(v)
        def top(s):
            # An application is printed in parentheses; the top one is
            # written without them, as the Lean printer does.
            if not (s.startswith("(") and s.endswith(")")):
                return s
            d = 0
            for i_, ch in enumerate(s):
                d += {"(": 1, ")": -1}.get(ch, 0)
                if d == 0 and i_ < len(s) - 1:
                    return s
            return s[1:-1]
        def typ(i, j):
            return f"typed {top(args[i])} | {top(args[j])}" if j < len(args) else None
        v = {"establishes": lambda: res(3), "writes": lambda: res(3), "refines": lambda: res(4),
             "relates": lambda: typ(2, 3), "performs": lambda: typ(3, 4)}.get(form, lambda: None)()
        if v:
            results[k] = v
    actions = []
    for S in systems_named:
        for l in f2.get(("f2act", S)) or []:
            w = l.split(" ")
            if len(w) == 4 and w[1] == "action":
                actions.append(f"action {S} {w[2]} {w[3]}")
    pclos = {}
    for r in prop_rows:
        c_ = closure("f2stmt", r["theorem"])
        if r["kind"] == "invariant":
            c_ |= closure("f2decl", r["system"]) | {r["system"]}
        pclos[r["property"]] = c_
    abstr = {}
    for r in abst:
        o = r["object"]
        if r["witness"] == "axiom":
            # The gate's confirmation, as in Lean: the axiom is an
            # idealization and rests on no other axiom; its properties are
            # those whose theorem lists it among its axioms (§5.3 item 3;
            # review 1 of the implementation, finding 3).
            if f2.get(("f2axiom", r["id"])) == [o] and idealized(o, r["id"]):
                abstr[r["id"]] = [p["property"] for p in prop_rows if o in (axioms_of(p["theorem"]) or [])]
            continue
        mv = [ref for (kind, ref) in f2 if kind == "f2moves" and ref[0] == r["id"]]
        if ok_pa("f2assumes", r["id"]) and mv and ok_pa("f2moves", mv[0]) and o in closure("f2decl", mv[0][1]):
            abstr[r["id"]] = [p for p, c_ in pclos.items() if o in c_]
    rel_ok = {}
    for r in rel_rows:
        k3 = (r["property"], r["key"], r["relation"])
        rel = "theories/" + "/".join(r["theorem"].split(".")[1:-1]) + ".v"
        if not ok_pa("f2relies", k3) or not dl_contract_file(model, rel) or not r["theorem"].startswith(root + "."):
            continue
        # The digest, made when its answer was read (rocq_digest).
        if f2.get(("f2digest", k3)):
            rel_ok[k3] = f2[("f2digest", k3)]
    clos = dict(pclos)
    clos.update({S: closure("f2decl", S) for S in systems_named})
    return format2_lines([], model, results, actions, abstr, rel_ok, systems), abstr, clos

def probe_answer(tmp, tok, i, kept, keep=True):
    """The text of the answer file `i` of a Rocq probe, or None when there is
    none (Appendix J, J23). One file holds at most SCRATCH_OUTPUT bytes, and
    the answers the reader keeps (`keep`) at most SCRATCH_OUTPUT in all,
    counted in `kept` (a list of one int); past either, ScratchOutput and no
    text. An answer read with keep=False is one the caller reduces at once
    to a few bytes (a digest: rocq_digest), so it is not counted: a model
    of a few hundred RELIES.tsv rows prints far more than SCRATCH_OUTPUT in
    its digests, while the reader holds one of them at a time."""
    name = f"cc-{tok}-{i}.out"
    p = os.path.join(tmp, name)
    if not os.path.isfile(p):
        return None
    with open(p, "rb") as f:
        b = f.read(SCRATCH_OUTPUT + 1)
    if len(b) > SCRATCH_OUTPUT:
        raise ScratchOutput(f"the answer file {name} of the probe", b[:200])
    if keep:
        kept[0] += len(b)
        if kept[0] > SCRATCH_OUTPUT:
            raise ScratchOutput(name, b[:200], what=(
                f"the answers of the probe that the reader keeps hold more than {SCRATCH_OUTPUT} bytes in all "
                f"at {name}, an answer of {len(b)} bytes (a digest is not kept)"))
    return b.decode("utf-8", "replace").replace("\r\n", "\n").replace("\r", "\n")

def rocq_digest(ls, tok):
    """The digest (12 hex) of a RELIES.tsv row of a Rocq model, of the lines
    `ls` of its answer of CcReader.digest without the closing `end` line:
    the type of the theorem (`dT`), the reading of the contract (`dR`), then
    the declarations of their closures, sorted, each once. None when the
    answer is not of that shape."""
    body = [l[len(tok) + 1:] for l in ls]
    if len(body) < 2 or not body[0].startswith("dT ") or not body[1].startswith("dR "):
        return None
    text = "".join(l + "\n" for l in body[:2] + sorted(set(body[2:])))
    return hashlib.sha256(text.encode()).hexdigest()[:12]

def depth_rocq(model, prefix, rows, keys, systems, fails, fmt=1):
    """(facts, pairs, tool) of a Rocq model (design/better-formal-model-for-cc-6.md
    §3, rules A1 to A5); appends to `fails`. Only the output forms of Rocq 9.2
    named here are read; anything else fails."""
    rocq, chk, _, _ = toolchain()
    tool = identity()
    facts, pairs = [], {}
    root, files, why = rocq_project_shape(model)
    if why:
        fails.append(why)
        return facts, pairs, tool
    bw = bwrap_ok()
    print(f"cc-model-check: sandbox: {'bwrap' if bw else 'none (bwrap does not work here)'}", file=sys.stderr)
    env = run_env()
    tmp = scratch_tmp("cc-depth.")
    try:
        if systems:
            # --systems stops at the system layer: no file of the contract
            # layer is copied, compiled or quoted (review 4, finding 2).
            files = [rel for rel in files if not dl_contract_file(model, rel)]
        copy = os.path.join(tmp, "model")
        os.makedirs(copy)
        for rel in files:
            if not SOURCE.fullmatch(rel) or not os.path.isfile(os.path.join(model, rel)):
                fails.append(f"_RocqProject names {rel[:80]!r}, which is no source of the model")
                return facts, pairs, tool
            os.makedirs(os.path.dirname(os.path.join(copy, rel)), exist_ok=True)
            shutil.copyfile(os.path.join(model, rel), os.path.join(copy, rel))
        def rocq_run(cmd, cwd):
            return run_scratch(sandboxed(cmd, tmp, env, bw, (rocq, chk)), cwd=cwd, env=env)
        for rel in files:
            r = rocq_run([rocq, "compile", "-Q", "theories", root, rel], copy)
            if r.returncode != 0:
                fails.append(f"{rel} does not compile{capped(r)}: {tail(r.stdout + r.stderr)}")
                return facts, pairs, tool
        def module(rel):
            return root + "." + rel[len("theories/"):-2].replace("/", ".")
        mods = [module(rel) for rel in files]
        # The idealizations, by the full name of the one declaration each
        # names (bin/cc-lint.sh --model-names), and the logical axioms.
        names_ = subprocess.run([LINT, "--model-names", model], capture_output=True, text=True, stdin=subprocess.DEVNULL)
        ideal, ideal_span = {}, {}
        for l in names_.stdout.split("\n"):
            w = l.split()
            if len(w) == 5 and w[0] == "ideal":
                ideal[w[1]] = w[2]
                ideal_span.setdefault(w[3], set()).add(w[1])
        homes = idealization_homes(model)
        # The declarations the lexer reads (format 2: what a closure lists,
        # as in Lean; Appendix J, J17).
        listed = set(lexer_decls(model)) if fmt >= 2 else set()
        def allowed(n):
            return (ideal.get(n) in ASSUMPTION) or n in LOGICAL
        # Rule A3: the kernel is asked again, every module, before any probe.
        r = rocq_run([chk, "-silent", "-o", "-Q", "theories", root] + [x for m_ in mods for x in ("-norec", m_)], copy)
        w, _ = read_rocqchk(r.stderr, ideal, {n for n, k in ideal.items() if k in ASSUMPTION}, under=root)
        if r.stdout.strip():
            w = w or f"an output on stdout: {tail(r.stdout, 2)}"
        if r.returncode != 0:
            w = f"exit {r.returncode}: {tail(r.stdout + r.stderr)}"
        if w:
            # Not a model that cannot be loaded: the probe still runs, and
            # its own answers are read (each layer is a canary of its own).
            fails.append(f"rocqchk: {w}")
        # The closure program, compiled before and without the model.
        ccr = os.path.join(tmp, "ccr")
        os.makedirs(ccr)
        with open(os.path.join(ccr, "CcReader.v"), "w", encoding="utf-8") as f:
            f.write(CC_READER_V)
        r = rocq_run([rocq, "compile", "-Q", ccr, "CcR", os.path.join(ccr, "CcReader.v")], ccr)
        if r.returncode != 0:
            fails.append(f"the reader: CcReader.v does not compile: {tail(r.stdout + r.stderr, 3)}")
            return facts, pairs, tool
        # The contracts as the lexer proposes them.
        CR = f"{root}.Cleanroom"
        decls, proposed = [], {}
        sys_defs = {}
        for rel in files:
            text = read_masked(model, rel) or ""
            for n in re.findall(r"(?m)^[ \t]*Definition[ \t]+([A-Za-z_][\w']*)\s*:\s*(?:Cleanroom\.)?System\s*:=", text):
                sys_defs.setdefault(n, []).append(module(rel))
        if not systems:
            for rel in files:
                if dl_contract_file(model, rel):
                    raw = open(os.path.join(model, rel), encoding="utf-8", errors="replace").read()
                    terms = rocq_contract_terms(raw)
                    for n in ROCQ_CONTRACT_DEF.findall(read_masked(model, rel) or ""):
                        decls.append(f"{module(rel)}.{n}")
                        proposed[f"{module(rel)}.{n}"] = terms.get(n)
        def full_system(w):
            last = w.split(".")[-1]
            cands = [f"{m}.{last}" for m in sys_defs.get(last, []) if f"{m}.{last}".endswith("." + w) or w == last]
            return cands[0] if len(cands) == 1 else None
        thm_rows = [r for r in rows if r["grade"] == "thm" and r["kind"] in ("invariant", "law")]
        names = [r["theorem"] for r in thm_rows if NAME_OK.fullmatch(r["theorem"])]
        names += [r["excludes"] for r in thm_rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["excludes"])]
        names += [r["theorem"] for r in rows if r["grade"] == "assumed" and r["kind"] in ("invariant", "law")
                  and NAME_OK.fullmatch(r["theorem"])]
        names = list(dict.fromkeys(names))
        systems_named = sorted({r["system"] for r in rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["system"])})
        # The probe file (rule A2): it Requires the model's modules and never
        # Imports one; every answer is a term it defines, written with
        # absolute names, `@` and no notation, checked by the kernel, or one
        # file of a Redirect, named by a token drawn for the run. Standard
        # output is never read for an answer.
        import secrets
        tok = secrets.token_hex(6)
        probe = [f"From Stdlib Require Import String.\nFrom CcR Require CcReader.\nRequire {' '.join(mods)}.\n"
                 f"Open Scope string_scope.\nSet Printing Fully Qualified.\nSet Printing All.\n"
                 f"Set Printing Width {PRINT_WIDTH}.\n"]
        where, asks = {}, []
        def add(kind, ref, sentence, redirect=None):
            i = len(asks)
            text = sentence.replace("@@", f"cc_{tok}_{i}")
            if redirect:
                text += f'Redirect "cc-{tok}-{i}" {redirect.replace("@@", f"cc_{tok}_{i}")}\n'
            probe.append(text)
            where["".join(probe).count("\n")] = (kind, ref)
            asks.append((kind, ref, i))
        if not systems:
            for rel in files:
                if dl_contract_file(model, rel):
                    add("search", module(rel), "", f"Search {CR}.Contract inside {module(rel)}.")
        typed, seen_keys = [], {}
        for d in decls:
            p = proposed.get(d)
            sysf = full_system(p[3]) if p and p[3] else None
            if not p or (p[3] and not sysf):
                fails.append(f"{d}: the lexer does not read `<constructor> <numeral> \"<key>\" <system>` of a "
                             "constructor of Cleanroom.Contract (form, component, name and system must be written)")
                continue
            form, comp, key, _ = p
            sys_t = f"(@Some _ {sysf})" if sysf else "(@None _)"
            for acc, val in (("form", f"{CR}.F_{form}"), ("component", f"{comp}%nat"), ("name", f'"{key}"%string'),
                             ("system", sys_t)):
                add("typed", d, f"Definition @@ : @eq _ ({CR}.{acc} {d}) {val} := @eq_refl _ _.\n")
            if keys is not None and key not in keys:
                fails.append(f"{d}: its name \"{key}\" is not a key of the outline")
            if key in seen_keys:
                fails.append(f"{d}: the key \"{key}\" is also the name of {seen_keys[key]}")
            seen_keys[key] = d
            typed.append((key, form, comp, sysf or "-", d))
        for r in thm_rows:
            if r["kind"] == "invariant" and all(NAME_OK.fullmatch(r[k]) for k in ("system", "theorem", "excludes")):
                S = r["system"]
                add("pair", r["property"],
                    f"Definition @@ : @ex ({CR}.State {S} -> Prop) (fun P => and ({CR}.Invariant {S} P) "
                    f"(@{CR}.Excludes ({CR}.State {S}) P)) := @ex_intro _ _ _ (@conj _ _ {r['theorem']} "
                    f"{r['excludes']}).\n", "Print Assumptions @@.")
        for n in [d for *_, d in typed] + names:
            add("axioms", n, f"Definition @@ := @{n}.\n", "Print Assumptions @@.")
        # Depth format 2 (design/better-formal-model-for-cc-6.md §5.3, §5.4).
        # A soft pass first (DepthSoft.v, tactics, marks on stdout) says which
        # checks hold; only those become terms of the probe, which the kernel
        # checks, so a check that does not hold is a missing line, never a
        # probe that does not compile. Every typed line comes from the probe.
        abst, rel_rows, prop_rows, key_decl = [], [], [], {k: d for k, f, c, s, d in typed}
        if fmt >= 2:
            abst = cells_ok([r for r in tsv_rows(model, "ABSTRACTIONS.tsv", ABSTRACTIONS_HEADER) if r["kind"] == "assumption"
                             and NAME_OK.fullmatch(r["object"])], "ABSTRACTIONS.tsv", "id", r"I[1-9]\d*", "I<n>", fails)
            rel_rows = [] if systems else [r for r in cells_ok(cells_ok(
                [r for r in tsv_rows(model, "RELIES.tsv", RELIES_HEADER)
                 if r["relation"] in ("implies", "differs") and NAME_OK.fullmatch(r["theorem"])],
                "RELIES.tsv", "property", r"P[1-9]\d*", "P<n>", fails), "RELIES.tsv", "key", KEY_CELL, "<key>", fails)
                if r["key"] in key_decl]
            prop_rows = [r for r in rows if r["grade"] in ("thm", "assumed") and NAME_OK.fullmatch(r["theorem"])]
            all_systems = sorted(f"{m_}.{n}" for n, ms in sys_defs.items() for m_ in ms)
            soft = [f"From Stdlib Require Import String.\nRequire {' '.join(mods)}.\n"]
            # A check is marked by its number: no cell of a row is written
            # into a string of the file (review 2 of the implementation, nit 5).
            soft_ids = {}
            def soft_check(k, goal, tac):
                i = soft_ids.setdefault(k, f"s{len(soft_ids)}")
                soft.append(f"Goal True. idtac \"{MARK}{i}\". Abort.\n"
                            f"Goal True. tryif (assert ({goal}) by ({tac})) then idtac \"OK\" else idtac \"NO\". Abort.\n")
            def what(rel):
                return "Implies" if rel == "implies" else "Differs"
            for r in abst:
                if r["witness"] != "axiom" and NAME_OK.fullmatch(r["witness"]) and NAME_OK.fullmatch(r["moves"]):
                    soft_check(f"assumes {r['id']}", f"@{CR}.Assumes _ {r['object']}", f"exact {r['witness']}")
                    for S in all_systems:
                        soft_check(f"moves {r['id']} {S}", f"exists a, {CR}.Moves {S} a", f"eexists; exact {r['moves']}")
                        soft_check(f"live {r['id']} {S}", f"{CR}.Live {S}", f"exact {r['moves']}")
            for r in rel_rows:
                soft_check(f"relies {r['property']} {r['key']}", f"exists Q, {CR}.{what(r['relation'])} {key_decl[r['key']]} Q",
                    f"eexists; exact {r['theorem']}")
            with open(os.path.join(tmp, "DepthSoft.v"), "w", encoding="utf-8") as f:
                f.write("".join(soft))
            rs = rocq_run([rocq, "compile", "-Q", os.path.join(copy, "theories"), root, "DepthSoft.v"], tmp)
            sb = rocq_blocks(rs.stdout) if rs.returncode == 0 else {}
            if rs.returncode != 0:
                fails.append(f"the soft pass of format 2 does not compile: {tail(rs.stdout + rs.stderr, 3)}")
            holds = {k for k, i in soft_ids.items() if sb.get(i, "").strip() == "OK"}
            def lpath(n):
                return "[" + "; ".join("@" + x for x in n.split(".")) + "]"
            for r in abst:
                o = r["object"]
                if r["witness"] == "axiom":
                    add("f2axiom", r["id"], f"Definition @@ := @{o}.\n", "Print Assumptions @@.")
                    continue
                if f"assumes {r['id']}" in holds:
                    add("f2assumes", r["id"], f"Definition @@ : @{CR}.Assumes _ {o} := {r['witness']}.\n",
                        "Print Assumptions @@.")
                for S in all_systems:
                    if f"moves {r['id']} {S}" in holds:
                        add("f2moves", (r["id"], S), f"Definition @@ : @ex ({CR}.Action {S} -> Prop) "
                            f"(fun a => {CR}.Moves {S} a) := @ex_intro _ _ _ {r['moves']}.\n", "Print Assumptions @@.")
                        break
                    if f"live {r['id']} {S}" in holds:
                        add("f2moves", (r["id"], S), f"Definition @@ : {CR}.Live {S} := {r['moves']}.\n",
                            "Print Assumptions @@.")
                        break
            for S in sorted(set(systems_named) | set(all_systems)):
                add("f2decl", S, "", f'Ltac2 Eval CcR.CcReader.declaration "{tok}" {lpath(S)}.')
            for S in systems_named:
                add("f2act", S, "", f'Ltac2 Eval CcR.CcReader.actions "{tok}" {lpath(CR + ".Action")} {lpath(S)}.')
            for r in prop_rows:
                add("f2stmt", r["theorem"], "", f'Ltac2 Eval CcR.CcReader.statement "{tok}" {lpath(r["theorem"])}.')
            # The pairs file: the names printed come from the program, never
            # from the text Rocq prints (review 2 of the implementation, nit 9).
            for n in names + sorted(systems_named):
                add("f2near", n, "", f'Ltac2 Eval CcR.CcReader.near "{tok}" {lpath(n)}.')
            for k, f, c, s, d in typed:
                add("f2read", k, "", f'Ltac2 Eval CcR.CcReader.contract_reading "{tok}" {lpath(d)}.')
            for r in rel_rows:
                k3 = (r["property"], r["key"], r["relation"])
                if f"relies {r['property']} {r['key']}" in holds:
                    d = key_decl[r["key"]]
                    add("f2relies", k3, f"Definition @@ : @ex ({CR}.contract_in {d} -> {CR}.contract_out {d} -> Prop) "
                        f"(fun Q => {CR}.{what(r['relation'])} {d} Q) := @ex_intro _ _ _ {r['theorem']}.\n",
                        "Print Assumptions @@.")
                    add("f2digest", k3, "", f'Ltac2 Eval CcR.CcReader.digest "{tok}" {lpath(r["theorem"])} {lpath(d)}.')
        law_rows = [r for r in thm_rows if r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"])]
        for r in law_rows:
            add("uses", r["property"], "", f'Ltac2 Eval CcR.CcReader.statement "{tok}" '
                f'[{"; ".join("@" + x for x in r["theorem"].split("."))}].')
        with open(os.path.join(tmp, "DepthCheck.v"), "w", encoding="utf-8") as f:
            f.write("".join(probe))
        r = rocq_run([rocq, "compile", "-output-directory", tmp, "-Q", os.path.join(copy, "theories"), root,
                      "-Q", ccr, "CcR", "DepthCheck.v"], tmp)
        if r.returncode != 0:
            ln = rocq_error_line(r.stdout + r.stderr)
            near = min((k for k in where if ln is not None and k >= ln), default=None)
            kind, ref = where.get(near, ("probe", "the probe file"))
            if "CcTooLarge" in r.stdout + r.stderr:
                # The reader's walk or printer stopped (Appendix J, J23).
                fails.append(f"{ref}: a term too large to print (a walk or a print of more than 200000 nodes, "
                             "or a print of more than 1000000 bytes)")
            elif kind == "pair":
                fails.append(f"{ref}: the pair check fails (the theorem is not an invariant of its row's "
                             f"system, or the excludes theorem is not about its predicate): {tail(r.stderr, 2)}")
            elif kind == "typed":
                fails.append(f"{ref}: an accessor does not reduce to what the lexer read: {tail(r.stderr, 2)}")
            elif kind == "axioms":
                fails.append(f"{ref} is no constant of the model: {tail(r.stderr, 2)}")
            else:
                fails.append(f"{ref}: the probe does not compile{capped(r)}: {tail(r.stdout + r.stderr, 3)}")
            return facts, pairs, tool
        kept = [0]
        def answer(i, keep=True):
            # Bounded per file and in all that is kept (Appendix J, J23).
            return probe_answer(tmp, tok, i, kept, keep)
        pair_ok, unproved, uses = set(), set(), {}
        f2, axioms_all = {}, {}
        def ltac2_lines(got):
            ls = [l for l in got.split("\n") if l != ""]
            if ls and ls[-1] in ("- : Ltac2.Init.unit = ()", "- : Init.unit = ()"):
                ls.pop()
            return ls
        for kind, ref, i in asks:
            if kind.startswith("f2"):
                # A digest is reduced to its 12 hex at once, and not kept.
                got = answer(i, keep=kind != "f2digest")
                if got is None:
                    fails.append(f"{ref}: no answer file for the {kind[2:]} probe")
                    continue
                if kind in ("f2assumes", "f2moves", "f2relies", "f2axiom"):
                    # An axiom witness: every axiom its answer lists.
                    bad, why = read_pa_depth(got, allowed, every=kind == "f2axiom")
                    f2[(kind, ref)] = None if why else bad
                else:
                    ls = ltac2_lines(got)
                    if not ls or ls[-1] != f"{tok} end" or not all(l.startswith(tok + " ") or l.startswith("  ")
                                                                   for l in ls):
                        fails.append(f"{ref}: an output of the reader's program that is not known: {tail(got, 2)!r}")
                        continue
                    f2[(kind, ref)] = rocq_digest(ls[:-1], tok) if kind == "f2digest" else ls[:-1]
                continue
            got = answer(i) if kind in ("search", "pair", "axioms", "uses") else ""
            if got is None:
                fails.append(f"{ref}: no answer file for the {kind} probe")
                continue
            if kind == "search":
                for l in got.split("\n"):
                    if not l.strip():
                        continue
                    ms = re.fullmatch(rf"({NAME}): (.*)", l.strip())
                    if not ms:
                        fails.append(f"{ref}: an output of Search that is not known: {l[:120]!r}")
                        break
                    full = ms.group(1) if ms.group(1).startswith(ref + ".") else f"{ref}.{ms.group(1).split('.')[-1]}"
                    if ms.group(2).strip() == f"{CR}.Contract" and full not in decls:
                        fails.append(f"{full}: a constant of type Contract that is not written "
                                     "`Definition <name> : Contract := …`: the lexer does not read it")
            elif kind in ("pair", "axioms"):
                bad, why = read_pa_depth(got, allowed)
                if kind == "axioms" and not why:
                    axioms_all[ref] = read_pa_depth(got, allowed, every=True)[0]
                if why:
                    fails.append(f"{ref}: {why}")
                    unproved.add(ref)
                elif bad:
                    fails.append(f"{ref} depends on axioms: {' '.join(bad)}")
                    unproved.add(ref)
                elif kind == "pair":
                    pair_ok.add(ref)
            elif kind == "uses":
                ls = got.split("\n")
                if ls and ls[-1] == "":
                    ls.pop()
                # `Ltac2 Eval` ends with the value of the call, `- : unit = ()`.
                if ls and ls[-1] == "- : Ltac2.Init.unit = ()":
                    ls.pop()
                if len(ls) < 2 or not ls[0].startswith(f"{tok} closure ") or ls[-1] != f"{tok} end" or \
                        ls[0].startswith(f"{tok} closure ? ") or \
                        not all(re.fullmatch(rf"  {NAME}:(def|opaque|inductive|var)", x) for x in ls[1:-1]):
                    fails.append(f"{ref}: an output of the closure program that is not known: {tail(got, 2)!r}")
                    continue
                uses[ref] = ls[1:-1]
        # A `pair` line only for two theorems whose axioms are allowed.
        for r in thm_rows:
            if r["property"] in pair_ok and {r["theorem"], r["excludes"]} & unproved:
                pair_ok.discard(r["property"])
        typed.sort()
        # Rule A5 (2): the law mark is a short tactic script, in a file of its
        # own; `trivial` is its answer, `says` the absence of one.
        head = ("From Stdlib Require Import String.\nRequire " + " ".join(mods) + ".\n"
                "Open Scope string_scope.\nSet Printing Width 1000000.\n")
        def mark(k):
            return f"Goal True. idtac \"{MARK}{k}\". Abort.\n"
        def compile_scratch(name, text):
            with open(os.path.join(tmp, name), "w", encoding="utf-8") as f:
                f.write(text)
            return rocq_run([rocq, "compile", "-Q", os.path.join(copy, "theories"), root, name], tmp)
        laws = {}
        if law_rows:
            s = [head, "Ltac lawprobe t k :=\n  let T := type of t in\n"
                       "  tryif (assert T by (timeout 5 (first [ exact I | intros; reflexivity | intros; exact I ])))\n"
                       "  then idtac \"TRIVIAL\" k else idtac \"SAYS\" k.\n"]
            for r in law_rows:
                s.append(mark(f"law {r['property']}") + f"Goal True. lawprobe {r['theorem']} \"{r['property']}\". Abort.\n")
            rl = compile_scratch("DepthLaw.v", "".join(s))
            if rl.returncode != 0:
                fails.append(f"the law probe does not compile: {tail(rl.stdout + rl.stderr, 3)}")
                return facts, pairs, tool
            bl = rocq_blocks(rl.stdout)
            for r in law_rows:
                p = r["property"]
                said = bl.get(f"law {p}", "").strip()
                m_ = "trivial" if said.startswith("TRIVIAL") else "says" if said.startswith("SAYS") else None
                if m_ is None:
                    fails.append(f"{p}: the probe prints nothing known: {said[:80]!r}")
                    continue
                if m_ == "says" and p in uses and not uses[p]:
                    m_ = "foreign"
                laws[p] = m_
        facts[:0] = [f"typed {k} {f} {c} {s}" for k, f, c, s, _ in typed]
        facts += [f"pair {p} ok" for p in sorted(pair_ok, key=lambda x: int(x[1:]))]
        facts += [f"law {p} {laws[p]}" for p in sorted(laws, key=lambda x: int(x[1:]))]
        abstr_f2, clos_f2 = {}, {}
        if fmt >= 2:
            # An axiom witness: an assumption that a span of its own home line
            # resolves to (J8, J18).
            more, abstr_f2, clos_f2 = rocq_format2(
                f2, tok, typed, abst, rel_rows, prop_rows, systems_named, model, root, systems,
                lambda o, i: ideal.get(o) in ASSUMPTION and any(o in ideal_span.get(x, ()) for x in homes.get(i, ())),
                axioms_all.get, listed)
            facts += more
        # Rule A5 (1): what a person reads in the pairs file comes from a second
        # run (Check, Print after the Require), copied under a heading and
        # never searched for a line. The constants of the model a statement or
        # a system names, printed, to depth 2 (review 1, finding 8).
        mods_short = set()
        for mname in mods:
            parts = mname.split(".")
            for i in range(len(parts)):
                mods_short.add(".".join(parts[i:]))
        def model_names(text):
            out = set()
            for q in re.findall(r"[A-Za-z_][\w']*(?:\.[A-Za-z_][\w']*)+", text):
                mod = q.rsplit(".", 1)[0]
                if mod in mods_short and not (mod == "Cleanroom" or mod.endswith(".Cleanroom")):
                    out.add(q)
            return out
        def print_pass(todo, tag, kind="print"):
            if not todo:
                return {}
            word = "Print" if kind == "print" else "Check"
            s3 = [head] + [mark(f"{kind} {n}") + f"{word} {n}.\n" for n in todo]
            r3 = compile_scratch(f"DepthView{tag}.v", "".join(s3))
            if r3.returncode != 0:
                fails.append(f"the definitions of the pairs file cannot be printed: {tail(r3.stdout + r3.stderr, 3)}")
                return {}
            b3 = rocq_blocks(r3.stdout)
            return {n: b3.get(f"{kind} {n}", "") for n in todo}
        rel_thms = [r["theorem"] for r in rel_rows if r["theorem"] not in names]
        checks = print_pass(names + rel_thms, "0", "check")
        prints = print_pass(systems_named, "S")
        closure = {}
        roots_ = {n: checks.get(n, "") for n in names}
        roots_.update({n: prints.get(n, "") for n in systems_named})
        proofs = {n.split(".")[-1] for n in names}
        def named(t, own):
            out, seen_ = [], set()
            for x in sorted(model_names(t)):
                last = x.split(".")[-1]
                if last in proofs or last == own.split(".")[-1] or last in seen_:
                    continue
                seen_.add(last)
                out.append(x)
            return out
        if fmt >= 2:
            # The names, to depth 2, from the program (CcReader.near), the
            # declarations the lexer reads among them.
            for n in roots_:
                got = [l.strip().rsplit(":", 1) for l in f2.get(("f2near", n)) or [] if l.startswith("  ")]
                closure[n] = sorted({q for q, k in got if q in listed and k != "ctor" and q != n
                                     and q.split(".")[-1] not in proofs})
            lvl1 = sorted({x for v in closure.values() for x in v} - set(prints))
            prints.update(print_pass(lvl1, "1"))
        else:
            first = {n: named(t, n) for n, t in roots_.items()}
            lvl1 = sorted({x for v in first.values() for x in v} - set(prints))
            prints.update(print_pass(lvl1, "1"))
            second = {x: named(prints.get(x, ""), x) for x in lvl1}
            lvl2 = sorted({x for v in second.values() for x in v} - set(prints))
            prints.update(print_pass(lvl2, "2"))
            for n, v in first.items():
                closure[n] = list(dict.fromkeys(v + [y for x in v for y in second.get(x, []) + first.get(x, [])]))
        acts = {}
        for rel in files:
            if dl_contract_file(model, rel):
                acts.update(rocq_action_sets(open(os.path.join(model, rel), encoding="utf-8").read(), module(rel)))
        pairs = {"type": {n: checks.get(n, "") for n in names + rel_thms},
                 "print": prints,
                 "closure": closure,
                 "contracts": [(k, f, c, s, acts.get(d, "-")) for k, f, c, s, d in typed],
                 "abstr": abstr_f2, "relies": rel_rows, "closures": clos_f2}
        return facts, pairs, tool
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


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
try:
    if ARGS == ["--identity"]:
        ident = identity()
        print(ident)
        sys.exit(0 if not ident.endswith(" unknown") else 1)
    if ARGS[:1] == ["--depth"]:
        depth(ARGS[1:])
    if len(ARGS) != 1 or ARGS[0].startswith("-"):
        die("usage: bin/cc-model-check.sh PREFIX-formal | --identity")
    if os.path.isdir(ARGS[0]) and dl_language(ARGS[0].rstrip("/")) == "lean":
        check_lean(ARGS[0].rstrip("/"))
    check(ARGS[0].rstrip("/"))
finally:
    if RUN_HOME:
        shutil.rmtree(RUN_HOME, ignore_errors=True)
PYCHECK
