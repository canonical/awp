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
#      .gitignore, README.md, IDEALIZATIONS.md, AUDIT.md and .v files under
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
import os, re, shutil, subprocess, sys, tempfile

LINT = sys.argv[1]
ARGS = sys.argv[2:]
TOP_FILES = {"_RocqProject", ".gitignore", "README.md", "IDEALIZATIONS.md", "AUDIT.md"}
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

try:
    if ARGS == ["--identity"]:
        ident = identity()
        print(ident)
        sys.exit(0 if not ident.endswith(" unknown") else 1)
    if len(ARGS) != 1 or ARGS[0].startswith("-"):
        die("usage: bin/cc-model-check.sh PREFIX-formal | --identity")
    check(ARGS[0].rstrip("/"))
finally:
    if RUN_HOME:
        shutil.rmtree(RUN_HOME, ignore_errors=True)
PYCHECK
