#!/usr/bin/env bash
# cc-model-check.sh — the machine gate of a Rocq model of the cc driver.
#
#   bin/cc-model-check.sh PREFIX-formal     check the model; print one line per step
#   bin/cc-model-check.sh --identity        print the identity of the Rocq toolchain
#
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
import json, os, re, shutil, subprocess, sys, tempfile

LINT = sys.argv[1]
ARGS = sys.argv[2:]
TOP_FILES = {"_RocqProject", ".gitignore", "README.md", "IDEALIZATIONS.md", "AUDIT.md", "PROPERTIES.tsv"}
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
# the rest. A digest is that of barrier.md (the sha256 of the `sha256sum`
# listing of the files, paths sorted under LC_ALL=C, without .lake/, the
# top-level AUDIT.md and, in a Rocq model, the build products of a source).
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
    """True for a file of the contract layer."""
    if dl_language(model) == "rocq":
        return rel in ("theories/Contracts.v", "theories/Oddities.v") or rel.startswith("theories/Contracts/")
    for r in dl_roots(model):
        if rel in (f"{r}.lean", f"{r}/Oddities.lean") or rel.startswith(f"{r}/Contracts/"):
            return True
    return False

def dl_system_layer(model):
    """The files of the system layer, sorted."""
    src = ".v" if dl_language(model) == "rocq" else ".lean"
    return [r for r in dl_files(model)
            if r == "PROPERTIES.tsv" or (r.endswith(src) and not dl_contract_file(model, r))]

def dl_model_digest(model):
    return dl_digest(model, dl_files(model))

def dl_systems_digest(model):
    return dl_digest(model, dl_system_layer(model))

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
        RUN_HOME = tempfile.mkdtemp(prefix="cc-model-check-home.")
    return {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "LANG": "C.UTF-8", "HOME": RUN_HOME}

def run(cmd, cwd=None):
    try:
        return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=3600,
                              stdin=subprocess.DEVNULL, env=run_env())
    except (OSError, subprocess.TimeoutExpired) as e:
        return subprocess.CompletedProcess(cmd, 127, "", f"{type(e).__name__}")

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

def read_rocqchk(text, ideal, confirmed):
    """(why the summary is refused or None, the axioms it lists)."""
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
    bad = [n for n in axioms if not allowed_name(n, ideal, confirmed)]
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
    tmp = tempfile.mkdtemp(prefix="cc-model-check.")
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
DEPTH_USAGE = "usage: bin/cc-model-check.sh --depth PREFIX-formal[.next] [--systems]"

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

LEAN_META = r'''
open Lean Elab Command Meta in
/-- The constants of the model that are things a person reads: no
constructor, projection, matcher, recursor or internal name. -/
def ccReadable (env : Environment) (n : Name) : Bool :=
  !n.isInternal && !(isMatcherCore env n) && !(env.isProjectionFn n) && !(isAuxRecursor env n)
    && !(isNoConfusion env n) && (match env.find? n with
      | some (.defnInfo _) | some (.inductInfo _) | some (.thmInfo _) | some (.opaqueInfo _)
      | some (.axiomInfo _) => true
      | _ => false)

open Lean Elab Command Meta in
def ccModelConst (env : Environment) (roots : List Name) (n : Name) : Bool :=
  match env.getModuleIdxFor? n with
  | some i => roots.contains (env.header.moduleNames[i.toNat]!.getRoot)
  | none => false

open Lean Elab Command Meta in
/-- One line per constant of type `Cleanroom.Contract` of the modules under
the roots, unfolded to a constructor. -/
elab "#cc_contracts " roots:ident+ : command => do
  let env ← getEnv
  let rs := roots.toList.map (·.getId)
  let mut names : Array Name := #[]
  for i in [0:env.header.moduleNames.size] do
    if rs.contains env.header.moduleNames[i]!.getRoot then
      for n in env.header.moduleData[i]!.constNames do
        match env.find? n with
        | some ci => if ci.type == mkConst ``Cleanroom.Contract && !n.isInternal then names := names.push n
        | none => pure ()
  for n in names.qsort Name.lt do
    let line ← liftTermElabM do
      let e ← whnf (mkConst n)
      let args := e.getAppArgs
      match e.getAppFn with
      | .const c _ =>
        if c.getPrefix != ``Cleanroom.Contract || args.size < 2 then
          return s!"contract {n} ? ? ? ? ?"
        let form := c.componentsRev.head!.toString
        let comp ← whnf args[0]!
        let nm ← whnf args[1]!
        let compS := match comp with | .lit (.natVal k) => toString k | _ => "?"
        let nmS := match nm with | .lit (.strVal s) => if s.any Char.isWhitespace || s.isEmpty then "?" else s | _ => "?"
        let member := form == "establishes" || form == "refines" || form == "writes"
        let sys := if member then (match args[2]! with | .const s _ => s.toString | _ => "?") else "-"
        let acts ← if form == "refines" then do pure ((toString (← ppExpr args[3]!)).replace "\n" " ")
          else if form == "functional" then do pure ((toString (← ppExpr args[4]!)).replace "\n" " ")
          else pure "-"
        return s!"contract {n} {form} {compS} {nmS} {sys} {acts}"
      | _ => return s!"contract {n} ? ? ? ? ?"
    logInfo line

open Lean Elab Command Meta in
/-- The constants of the model a declaration's type names (depth 1), and
those their own type and value name (depth 2). -/
elab "#cc_closure " roots:ident* " : " ids:ident+ : command => do
  let env ← getEnv
  let rs := roots.toList.map (·.getId)
  for id in ids do
    let n ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
    let some ci := env.find? n | logInfo m!"closure {n} ?"
    let d1 := (ci.type.getUsedConstants ++ (if ci matches .inductInfo _ || ci matches .defnInfo _ then
      ci.value?.map (·.getUsedConstants) |>.getD #[] else #[])).filter (ccModelConst env rs)
    let mut seen : NameSet := {}
    let mut out : Array Name := #[]
    for c in d1 do
      if !seen.contains c && c != n then
        seen := seen.insert c
        if ccReadable env c then out := out.push c
      match env.find? c with
      | some cj =>
        let sub := cj.type.getUsedConstants ++ (cj.value?.map (·.getUsedConstants) |>.getD #[])
        let sub := sub ++ (match cj with
          | .inductInfo v => v.ctors.toArray.flatMap fun k => (env.find? k).map (·.type.getUsedConstants) |>.getD #[]
          | _ => #[])
        for c2 in sub.filter (ccModelConst env rs) do
          if !seen.contains c2 && c2 != n then
            seen := seen.insert c2
            if ccReadable env c2 then out := out.push c2
      | none => pure ()
    logInfo m!"closure {n} {" ".intercalate (out.toList.map toString)}"

open Lean Elab Command Meta in
/-- The constants of the model a theorem's statement names. -/
elab "#cc_uses " roots:ident* " : " ids:ident+ : command => do
  let env ← getEnv
  let rs := roots.toList.map (·.getId)
  for id in ids do
    let n ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
    let some ci := env.find? n | logInfo m!"uses {n} ?"
    let us := ci.type.getUsedConstants.filter (ccModelConst env rs)
    logInfo m!"uses {n} {" ".intercalate (us.toList.map toString)}"

open Lean Elab Command in
/-- Appendix C, 5: the constants of the model without a body (`opaque`,
`partial`) under each name. -/
elab "#bodiless " ids:ident+ : command => do
  let env ← getEnv
  for id in ids do
    let root ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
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
        if env.getModuleIdxFor? n |>.isSome then
          let m := env.header.moduleNames[(env.getModuleIdxFor? n).get!.toNat]!
          if m.getRoot == `Init || m.getRoot == `Std || m.getRoot == `Lean
              || m.getRoot == `Cleanroom then continue
        if ci matches .opaqueInfo _ then bad := bad.push n
        for c in ci.getUsedConstantsAsSet do todo := todo.push c
      | none => pure ()
    logInfo m!"bodiless {root}: {bad}"
'''

NAME_OK = re.compile(r"[A-Za-z_][\w'.]*")

def lean_scratch(tmp, copy, name, text, env, bw):
    path = os.path.join(tmp, name)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    r = subprocess.run(sandboxed(["lake", "env", "lean", "--json", path], tmp, env, bw), cwd=copy,
                       capture_output=True, text=True, timeout=3600, stdin=subprocess.DEVNULL, env=env)
    return r, lean_messages(r.stdout)

def depth_lean(model, prefix, rows, keys, systems, fails):
    """(facts, pairs, tool) of a Lean model; appends to `fails`."""
    if not shutil.which("lake"):
        die("no Lean toolchain: `lake` is not on PATH")
    env, bw = lean_env(), bwrap_ok()
    print(f"cc-model-check: sandbox: {'bwrap' if bw else 'none (bwrap does not work here)'}", file=sys.stderr)
    tmp = tempfile.mkdtemp(prefix="cc-depth.")
    facts, pairs = [], {}
    try:
        copy = os.path.join(tmp, "model")
        shutil.copytree(model, copy, symlinks=False,
                        ignore=shutil.ignore_patterns(".lake", "AUDIT.md"))
        # A Lean lakefile is code that Lake runs to read the configuration:
        # a model of the depth format has lakefile.toml only (review 3,
        # finding 4); nothing of the model runs outside the sandbox.
        if os.path.isfile(os.path.join(model, "lakefile.lean")):
            fails.append("lakefile.lean: a model of the depth format is configured by lakefile.toml only")
            return facts, pairs, "-"
        if not os.path.isfile(os.path.join(model, "lakefile.toml")):
            fails.append("no lakefile.toml: a model of the depth format is configured by lakefile.toml only")
            return facts, pairs, "-"
        # In the copy: lake writes lake-manifest.json where it runs.
        v = subprocess.run(sandboxed(["lake", "env", "lean", "--version"], tmp, env, bw), cwd=copy,
                           capture_output=True, text=True, stdin=subprocess.DEVNULL, env=env)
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
            mods = [r[:-5].replace("/", ".") for r in dl_system_layer(model)
                    if r.endswith(".lean") and r != "Cleanroom.lean"]
        b = subprocess.run(sandboxed(["lake", "build", "Cleanroom"] + mods, tmp, env, bw), cwd=copy,
                           capture_output=True, text=True, timeout=3600, stdin=subprocess.DEVNULL, env=env)
        if b.returncode != 0:
            fails.append(f"the model does not build: {build_reason(b.stdout + b.stderr)}")
            return facts, pairs, tool
        imports = "import Lean\nimport Cleanroom\n" + "".join(f"import {r}\n" for r in mods)
        rs = " ".join(roots)
        thm_rows = [r for r in rows if r["grade"] == "thm" and r["kind"] in ("invariant", "law")]
        names = [r["theorem"] for r in thm_rows if NAME_OK.fullmatch(r["theorem"])]
        names += [r["excludes"] for r in thm_rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["excludes"])]
        # The theorem of an `assumed` row is checked and its axioms printed as
        # for thm (review 1, finding 4): an idealization's axiom is allowed.
        names += [r["theorem"] for r in rows if r["grade"] == "assumed" and r["kind"] in ("invariant", "law")
                  and NAME_OK.fullmatch(r["theorem"])]
        systems_named = sorted({r["system"] for r in rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["system"])})
        # Pass 1: the contracts, the closures, the names a statement uses. One
        # command per line, so that a message belongs to its line.
        p1 = [imports + LEAN_META]
        start = (imports + LEAN_META).count("\n") + 1
        lines1 = {}
        def add1(kind, ref, cmd):
            lines1[start + len(p1) - 1] = (kind, ref)
            p1.append(cmd + "\n")
        if not systems:
            add1("contracts", None, f"#cc_contracts {rs}")
        for n in names:
            add1("check", n, f"#check ({n})")
        for n in sorted(set(names) | set(systems_named)):
            add1("closure", n, f"#cc_closure {rs} : {n}")
        for r in thm_rows:
            if r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"]):
                add1("uses", r["property"], f"#cc_uses {rs} : {r['theorem']}")
        r1, m1 = lean_scratch(tmp, copy, "DepthNames.lean", "".join(p1), env, bw)
        contracts, closure, uses, unknown = [], {}, {}, set()
        for ln, (kind, ref) in sorted(lines1.items()):
            got = m1.get(ln, [])
            errs = [t for s, t in got if s == "error"]
            if errs:
                if kind == "check":
                    unknown.add(ref)
                    fails.append(f"{ref} does not elaborate: {errs[0].splitlines()[0][:160]}")
                elif kind == "contracts":
                    fails.append(f"the contracts cannot be listed: {errs[0].splitlines()[0][:160]}")
                continue
            for _, t in got:
                if kind == "contracts" and t.startswith("contract "):
                    contracts.append(t.split(" ", 6))
                elif kind == "closure" and t.startswith("closure "):
                    parts = t.split()
                    closure[parts[1]] = parts[2:]
                elif kind == "uses" and t.startswith("uses "):
                    uses[ref] = t.split()[2:]
        if r1.returncode != 0 and not any(s == "error" for v in m1.values() for s, _ in v):
            fails.append(f"the scratch file does not run: {tail(r1.stdout + r1.stderr)}")
            return facts, pairs, tool
        # The contracts, as Lean reduces them.
        seen_keys = {}
        typed = []
        for c in contracts:
            c += ["?"] * (7 - len(c))
            _, decl, form, comp, key, sysn, _ = c[:7]
            if "?" in (form, comp, key, sysn):
                fails.append(f"{decl}: not a direct application of a constructor of Cleanroom.Contract to a "
                             "numeral and a string literal (form, component, name and system must reduce)")
                continue
            if keys is not None and key not in keys:
                fails.append(f"{decl}: its name \"{key}\" is not a key of the outline")
            if key in seen_keys:
                fails.append(f"{decl}: the key \"{key}\" is also the name of {seen_keys[key]}")
            seen_keys[key] = decl
            typed.append((key, form, comp, sysn, decl))
        typed.sort()
        # Pass 2: Appendix C.
        p2 = [imports + "open Cleanroom\n" + LEAN_META]
        start = (imports + "open Cleanroom\n" + LEAN_META).count("\n") + 1
        lines2 = {}
        def add2(kind, ref, cmd):
            lines2[start + len(p2) - 1] = (kind, ref)
            p2.append(cmd + "\n")
        for key, form, comp, sysn, decl in typed:
            add2("rfl", decl, f"example : {decl}.form = .{form} := rfl")
            add2("rfl", decl, f"example : {decl}.component = {comp} := rfl")
            add2("rfl", decl, f"example : {decl}.name = \"{key}\" := rfl")
            add2("rfl", decl, f"example : {decl}.system = {'some ' + sysn if sysn != '-' else 'none'} := rfl")
        for r in thm_rows:
            if r["kind"] == "invariant" and all(NAME_OK.fullmatch(r[k]) for k in ("system", "theorem", "excludes")) \
                    and not {r["theorem"], r["excludes"]} & unknown:
                add2("pair", r["property"], f"example : \u2203 P, Invariant {r['system']} P \u2227 Excludes P := "
                                            f"\u27e8_, {r['theorem']}, {r['excludes']}\u27e9")
        for r in thm_rows:
            if r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"]) and r["theorem"] not in unknown:
                add2("law", r["property"], f"set_option maxHeartbeats 20000 in example : type_of% {r['theorem']} := by "
                                           "first | trivial | (intros; rfl) | (intros; trivial)")
        ax = [d for *_, d in typed] + [n for n in names if n not in unknown]
        for n in ax:
            add2("axioms", n, f"#print axioms {n}")
        if ax:
            add2("bodiless", None, "#bodiless " + " ".join(ax))
        show = [n for n in names if n not in unknown]
        for n in show:
            add2("type", n, f"#check ({n})")
        printed = sorted({c for n in show + systems_named for c in closure.get(n, [])} |
                         {s for s in systems_named})
        for n in printed:
            add2("print", n, f"#print {n}")
        r2, m2 = lean_scratch(tmp, copy, "DepthCheck.lean", "".join(p2), env, bw)
        ideal = idealization_spans(model)
        laws, pair_ok, text_of = {}, set(), {}
        for ln, (kind, ref) in sorted(lines2.items()):
            got = m2.get(ln, [])
            errs = [t for s, t in got if s == "error"]
            if kind == "rfl" and errs:
                fails.append(f"{ref}: an accessor does not reduce to what was read: {errs[0].splitlines()[0][:160]}")
            elif kind == "pair":
                if errs:
                    fails.append(f"{ref}: the pair check fails (the theorem is not an invariant of its row's system, "
                                 f"or the excludes theorem is not about its predicate): {errs[0].splitlines()[0][:160]}")
                else:
                    pair_ok.add(ref)
            elif kind == "law":
                laws[ref] = "says" if errs else "trivial"
            elif kind == "axioms":
                t = " ".join(t for _, t in got)
                m = re.search(r"depends on axioms: \[(.*)\]", t, re.S)
                if errs or not (m or "does not depend on any axioms" in t):
                    fails.append(f"{ref}: #print axioms prints nothing known: {t[:160]!r}")
                    continue
                used = [a.strip() for a in m.group(1).split(",")] if m else []
                bad = [a for a in used if a not in LEAN_AXIOMS and a not in ideal]
                if bad:
                    fails.append(f"{ref} depends on axioms: {' '.join(bad)}")
            elif kind == "bodiless":
                for _, t in got:
                    m = re.fullmatch(r"bodiless (\S+): \[(.*)\]", t.strip(), re.S)
                    if m and m.group(2).strip():
                        bad = [x.strip() for x in m.group(2).split(",")]
                        facts.append(f"bodiless {m.group(1)} {' '.join(bad)}")
                        fails.append(f"{m.group(1)} rests on constants without a body: {' '.join(bad)}")
                    elif not m:
                        fails.append(f"#bodiless prints nothing known: {t[:120]!r}")
            elif kind in ("type", "print"):
                text_of[(kind, ref)] = "\n".join(t for s, t in got if s == "information") or \
                    ("(error) " + errs[0].splitlines()[0] if errs else "")
        if r2.returncode != 0 and not any(s == "error" for v in m2.values() for s, _ in v):
            fails.append(f"the scratch file does not run: {tail(r2.stdout + r2.stderr)}")
        for r in thm_rows:
            if r["kind"] == "law" and r["property"] in laws:
                mark = laws[r["property"]]
                if mark == "says" and r["property"] in uses and not uses[r["property"]]:
                    mark = "foreign"
                laws[r["property"]] = mark
        facts[:0] = [f"typed {k} {f} {c} {s}" for k, f, c, s, _ in typed]
        facts += [f"pair {p} ok" for p in sorted(pair_ok, key=lambda x: int(x[1:]))]
        facts += [f"law {p} {laws[p]}" for p in sorted(laws, key=lambda x: int(x[1:]))]
        pairs = {"type": {n: text_of.get(("type", n), "") for n in show},
                 "print": {n: text_of.get(("print", n), "") for n in printed},
                 "closure": closure,
                 "contracts": [(k, f, c, s, a) for k, f, c, s, a in
                               [(t[4], t[2], t[3], t[5], t[6] if len(t) > 6 else "-") for t in contracts]]}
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

def systems_view(model, prefix, tmp):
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
    layer = dl_system_layer(model)
    for rel in layer:
        put(rel, os.path.join(model, rel))
    laid = laid_by_session(prefix, dl_systems_digest(model))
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

def depth(args):
    systems = args.count("--systems")
    rest = [a for a in args if a != "--systems"]
    if systems > 1 or len(rest) != 1 or rest[0].startswith("-"):
        die(DEPTH_USAGE)
    model = rest[0].rstrip("/")
    if not os.path.isdir(model):
        die(f"{model}/ is not a directory")
    m = re.fullmatch(r"(.+)-formal(?:\.next)?", os.path.basename(model))
    if not m:
        die(DEPTH_USAGE)
    prefix = os.path.join(os.path.dirname(model), m.group(1))
    rows = properties_rows(model)
    keys = None if systems else outline_keys(prefix)
    fails = []
    pre = os.path.join(model, dl_prelude(model))
    import hashlib
    pre_sha = hashlib.sha256(open(pre, "rb").read()).hexdigest() if os.path.isfile(pre) else "-"
    if pre_sha == "-":
        fails.append(f"no prelude {dl_prelude(model)}")
    mdig, sdig = dl_model_digest(model), dl_systems_digest(model)
    vtmp = tempfile.mkdtemp(prefix="cc-view.") if systems else None
    try:
        # --systems reads the system layer as the system session laid it.
        src = systems_view(model, prefix, vtmp) if systems else model
        if dl_language(src) == "rocq":
            facts, pairs, tool = depth_rocq(src, prefix, rows, keys, systems, fails)
        else:
            facts, pairs, tool = depth_lean(src, prefix, rows, keys, systems, fails)
    finally:
        if vtmp:
            shutil.rmtree(vtmp, ignore_errors=True)
    verdict = "FAIL" if fails else "PASS"
    # The reasons are written into the typed file (review 3, finding 1), where
    # the launcher reads them for a continue: stable, so a second run gives
    # the same bytes (no path of the scratch directory, no timing).
    fails = [stable_reason(l) for l in fails]
    text = "".join(f"{l}\n" for l in ["depth-typed 1", f"model-sha256: {mdig}", f"prelude-sha256: {pre_sha}",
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
    m = re.search(r'File "[^"]*", line (\d+)', err)
    return int(m.group(1)) if m else None

def depth_rocq(model, prefix, rows, keys, systems, fails):
    """(facts, pairs, tool) of a Rocq model (Appendix C, its Rocq form);
    appends to `fails`. Only the output forms of Rocq 9.2 named here are
    read; anything else fails."""
    rocq, _, _, _ = toolchain()
    tool = identity()
    bw = bwrap_ok()
    print(f"cc-model-check: sandbox: {'bwrap' if bw else 'none (bwrap does not work here)'}", file=sys.stderr)
    env = run_env()
    tmp = tempfile.mkdtemp(prefix="cc-depth.")
    facts, pairs = [], {}
    try:
        lines = open(os.path.join(model, "_RocqProject"), encoding="utf-8").read().split("\n")
        m = re.fullmatch(r"-Q theories ([A-Z][A-Za-z0-9_]*)", lines[0].strip()) if lines else None
        if not m:
            fails.append("_RocqProject does not start with -Q theories <Root>")
            return facts, pairs, tool
        root = m.group(1)
        files = [l.strip() for l in lines[1:] if l.strip()]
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
        for rel in files:
            r = subprocess.run(sandboxed([rocq, "compile", "-Q", "theories", root, rel], tmp, env, bw, (rocq,)), cwd=copy,
                               capture_output=True, text=True, timeout=3600, stdin=subprocess.DEVNULL, env=env)
            if r.returncode != 0:
                fails.append(f"{rel} does not compile: {tail(r.stdout + r.stderr)}")
                return facts, pairs, tool
        mods = [root + "." + rel[len("theories/"):-2].replace("/", ".") for rel in files]
        def module(rel):
            return root + "." + rel[len("theories/"):-2].replace("/", ".")
        decls = []
        if not systems:
            for rel in files:
                if dl_contract_file(model, rel):
                    text = read_masked(model, rel) or ""
                    decls += [f"{module(rel)}.{n}" for n in ROCQ_CONTRACT_DEF.findall(text)]
        head = ("From Stdlib Require Import String.\nRequire " + " ".join(mods) + ".\n"
                "Open Scope string_scope.\nSet Printing Width 1000000.\n")
        CR = f"{root}.Cleanroom"
        def mark(k):
            return f"Goal True. idtac \"{MARK}{k}\". Abort.\n"
        def compile_scratch(name, text):
            p = os.path.join(tmp, name)
            with open(p, "w", encoding="utf-8") as f:
                f.write(text)
            return subprocess.run(sandboxed([rocq, "compile", "-Q", os.path.join(copy, "theories"), root, p],
                                            tmp, env, bw, (rocq,)), cwd=tmp, capture_output=True, text=True, timeout=3600,
                                  stdin=subprocess.DEVNULL, env=env)
        # Pass 0: every constant of type Contract of the contract layer, as
        # Rocq lists it (`Search … inside`), is one the lexer reads: an
        # `Example c : Contract` or a contract the regular expression does not
        # see fails here (review 1, finding 5).
        if not systems:
            cmods = [(module(rel), rel) for rel in files if dl_contract_file(model, rel)]
            s0 = [head] + [mark(f"search {mod}") + f"Search {CR}.Contract inside {mod}.\n" for mod, _ in cmods]
            r0 = compile_scratch("DepthSearch.v", "".join(s0))
            if r0.returncode != 0:
                fails.append(f"the contracts cannot be listed: {tail(r0.stdout + r0.stderr, 3)}")
                return facts, pairs, tool
            b0 = rocq_blocks(r0.stdout)
            for mod, rel in cmods:
                for l in b0.get(f"search {mod}", "").split("\n"):
                    ms = re.fullmatch(r"([A-Za-z_][\w'.]*): (?:\S+\.)?Contract", l.strip())
                    if ms and f"{mod}.{ms.group(1).split('.')[-1]}" not in decls:
                        fails.append(f"{mod}.{ms.group(1).split('.')[-1]} ({rel}): a constant of type Contract "
                                     "that is not written `Definition <name> : Contract := …`: the lexer does "
                                     "not read it")
        # Pass 1: what each contract reduces to.
        s1, where = [head], {}
        for i, d in enumerate(decls):
            for acc in ("form", "component", "name"):
                s1.append(mark(f"{i} {acc}"))
                s1.append(f"Eval compute in {CR}.{acc} {d}.\n")
            s1.append(mark(f"{i} system"))
            s1.append(f"Eval hnf in {CR}.system {d}.\n")
            where["".join(s1).count("\n")] = d
        r1 = compile_scratch("DepthNames.v", "".join(s1))
        if r1.returncode != 0:
            ln = rocq_error_line(r1.stdout + r1.stderr)
            near = min((k for k in where if ln is not None and k >= ln), default=None)
            fails.append(f"{where.get(near, 'a contract')}: does not reduce as a Contract: {tail(r1.stdout + r1.stderr, 3)}")
            return facts, pairs, tool
        b1 = rocq_blocks(r1.stdout)
        typed, seen_keys, short_sys = [], {}, set()
        for i, d in enumerate(decls):
            got = {acc: b1.get(f"{i} {acc}", "") for acc in ("form", "component", "name", "system")}
            fm = re.fullmatch(r"\s*= (?:\S+\.)?F_(establishes|refines|writes|functional|codes|opaque)\n\s*: \S*Form",
                              got["form"])
            cm = re.fullmatch(r"\s*= (\d+)\n\s*: nat", got["component"])
            nm = re.fullmatch(r"\s*= \"([^\"\s]+)\"\n\s*: string", got["name"])
            sm = re.fullmatch(r"\s*= (?:Some ([A-Za-z_][\w'.]*)|None)\n\s*: option \S*System", got["system"])
            if not (fm and cm and nm and sm):
                fails.append(f"{d}: form, component, name and system do not reduce to what Rocq 9.2 prints "
                             "for a constructor of Cleanroom.Contract")
                continue
            key = nm.group(1)
            if keys is not None and key not in keys:
                fails.append(f"{d}: its name \"{key}\" is not a key of the outline")
            if key in seen_keys:
                fails.append(f"{d}: the key \"{key}\" is also the name of {seen_keys[key]}")
            seen_keys[key] = d
            if sm.group(1):
                short_sys.add(sm.group(1))
            typed.append([key, fm.group(1), cm.group(1), sm.group(1) or "-", d])
        thm_rows = [r for r in rows if r["grade"] == "thm" and r["kind"] in ("invariant", "law")]
        names = [r["theorem"] for r in thm_rows if NAME_OK.fullmatch(r["theorem"])]
        names += [r["excludes"] for r in thm_rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["excludes"])]
        # The theorem of an `assumed` row is checked and its axioms printed as
        # for thm (review 1, finding 4): an idealization's axiom is allowed.
        names += [r["theorem"] for r in rows if r["grade"] == "assumed" and r["kind"] in ("invariant", "law")
                  and NAME_OK.fullmatch(r["theorem"])]
        systems_named = sorted({r["system"] for r in rows if r["kind"] == "invariant" and NAME_OK.fullmatch(r["system"])})
        # Pass 2: names first (a Check alone), then the pair, the probes, the
        # assumptions, and what the pairs file prints.
        s2 = [head, "Ltac lawprobe t k :=\n  let T := type of t in\n"
                    "  tryif (assert T by (timeout 5 (first [ exact I | intros; reflexivity | intros; exact I ])))\n"
                    "  then idtac \"TRIVIAL\" k else idtac \"SAYS\" k.\n"]
        where2 = {}
        def add(k, cmd):
            s2.append(mark(k))
            s2.append(cmd)
            where2["".join(s2).count("\n")] = k
        for s in sorted(short_sys):
            add(f"about {s}", f"About {s}.\n")
        for n in sorted(set(names) | set(systems_named)):
            add(f"check {n}", f"Check {n}.\n")
        for r in thm_rows:
            if r["kind"] == "invariant" and all(NAME_OK.fullmatch(r[k]) for k in ("system", "theorem", "excludes")):
                add(f"pair {r['property']}", f"Check (ex_intro _ _ (conj {r['theorem']} {r['excludes']}) : exists P, "
                                             f"{CR}.Invariant {r['system']} P /\\ {CR}.Excludes P).\n")
            elif r["kind"] == "law" and NAME_OK.fullmatch(r["theorem"]):
                add(f"law {r['property']}", f"Goal True. lawprobe {r['theorem']} \"{r['property']}\". Abort.\n")
        for n in [t[4] for t in typed] + names:
            add(f"axioms {n}", f"Print Assumptions {n}.\n")
        printed = sorted(set(systems_named))
        for n in printed:
            add(f"print {n}", f"Print {n}.\n")
        r2 = compile_scratch("DepthCheck.v", "".join(s2))
        if r2.returncode != 0:
            ln = rocq_error_line(r2.stdout + r2.stderr)
            near = min((k for k in where2 if ln is not None and k >= ln), default=None)
            what = where2.get(near, "the scratch file")
            if what.startswith("pair "):
                fails.append(f"{what.split()[1]}: the pair check fails (the theorem is not an invariant of its row's "
                             f"system, or the excludes theorem is not about its predicate): {tail(r2.stderr, 2)}")
            else:
                fails.append(f"{what}: {tail(r2.stdout + r2.stderr, 3)}")
            return facts, pairs, tool
        b2 = rocq_blocks(r2.stdout)
        full = {}
        for s in short_sys:
            m = re.search(r"(?m)^Expands to: Constant (\S+)$", b2.get(f"about {s}", ""))
            if not m:
                fails.append(f"About {s} prints no constant")
            else:
                full[s] = m.group(1)
        for t in typed:
            if t[3] != "-":
                t[3] = full.get(t[3], t[3])
        typed.sort()
        ideal = idealization_spans(model)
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
        laws, pair_ok = {}, set()
        for r in thm_rows:
            p = r["property"]
            if f"pair {p}" in b2:
                pair_ok.add(p)
            if f"law {p}" in b2:
                said = b2[f"law {p}"].strip()
                mark_ = "trivial" if said.startswith("TRIVIAL") else "says" if said.startswith("SAYS") else None
                if mark_ is None:
                    fails.append(f"{p}: the probe prints nothing known: {said[:80]!r}")
                    continue
                typ = b2.get(f"check {r['theorem']}", "").split("\n", 1)[-1]
                if mark_ == "says" and not model_names(typ):
                    mark_ = "foreign"
                laws[p] = mark_
        for n in [t[4] for t in typed] + names:
            text = b2.get(f"axioms {n}", "") + "\n"
            why = read_assumptions(text, {}, set()) if text.strip() != "Closed under the global context" else None
            if why:
                ok = [a for a in re.findall(rf"(?m)^({NAME}) :", text) if a in ideal or a in LOGICAL]
                bad = [a for a in re.findall(rf"(?m)^({NAME}) :", text) if a not in ok]
                if bad or not text.startswith("Axioms:"):
                    fails.append(f"{n} depends on axioms: {' '.join(bad) or text.strip()[:80]}")
        facts[:0] = [f"typed {k} {f} {c} {s}" for k, f, c, s, _ in typed]
        facts += [f"pair {p} ok" for p in sorted(pair_ok, key=lambda x: int(x[1:]))]
        facts += [f"law {p} {laws[p]}" for p in sorted(laws, key=lambda x: int(x[1:]))]
        # The pairs file (§3.6): the constants of the model a statement or a
        # system names, printed, to depth 2 (review 1, finding 8). Rocq prints
        # a name as the shortest suffix that is not ambiguous: model_names
        # reads those of the model's modules, and Print takes them back.
        prints = {n: b2.get(f"print {n}", "") for n in printed}
        def print_pass(todo, tag):
            if not todo:
                return {}
            s3 = [head] + [mark(f"print {n}") + f"Print {n}.\n" for n in todo]
            r3 = compile_scratch(f"DepthPrint{tag}.v", "".join(s3))
            if r3.returncode != 0:
                fails.append(f"the definitions of the pairs file cannot be printed: {tail(r3.stdout + r3.stderr, 3)}")
                return {}
            b3 = rocq_blocks(r3.stdout)
            return {n: b3.get(f"print {n}", "") for n in todo}
        closure = {}
        roots_ = {n: b2.get(f"check {n}", "") for n in names}
        roots_.update({n: prints[n] for n in printed})
        proofs = {n.split(".")[-1] for n in names}
        def named(t, own):
            # Not a theorem of a row (its proof term is no definition), not
            # the name itself; one name per last component.
            out, seen_ = [], set()
            for x in sorted(model_names(t)):
                last = x.split(".")[-1]
                if last in proofs or last == own.split(".")[-1] or last in seen_:
                    continue
                seen_.add(last)
                out.append(x)
            return out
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
        pairs = {"type": {n: b2.get(f"check {n}", "") for n in names},
                 "print": prints,
                 "closure": closure,
                 "contracts": [(k, f, c, s, acts.get(d, "-")) for k, f, c, s, d in typed]}
        return facts, pairs, tool
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


try:
    if ARGS == ["--identity"]:
        ident = identity()
        print(ident)
        sys.exit(0 if not ident.endswith(" unknown") else 1)
    if ARGS[:1] == ["--depth"]:
        depth(ARGS[1:])
    if len(ARGS) != 1 or ARGS[0].startswith("-"):
        die("usage: bin/cc-model-check.sh PREFIX-formal | --identity")
    check(ARGS[0].rstrip("/"))
finally:
    if RUN_HOME:
        shutil.rmtree(RUN_HOME, ignore_errors=True)
PYCHECK
