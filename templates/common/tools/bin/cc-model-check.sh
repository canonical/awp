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
#      them); _RocqProject is `-Q theories <Root>` then the .v files, each
#      after the files it requires; every Require sentence is
#      `From Stdlib|<Root> Require [Import|Export] A B.C.` on a line of its own.
#   2. build: the sources, without any build product, are copied to an empty
#      directory and compiled there in the order of _RocqProject with
#      `rocq compile -Q theories <Root> theories/X.v`.
#   3. axioms: `Print Assumptions` on every name README.md grades [thm]
#      (resolved by bin/cc-lint.sh --model-names to the one theorem closed by
#      Qed that it names) prints `Closed under the global context`, or an
#      `Axioms:` list whose every name is an idealization: a code span of a
#      home line of IDEALIZATIONS.md, a name of the model or one of the four
#      logical axioms of the standard library (decision D5). Any other output
#      fails.
#   4. rocqchk: `rocqchk -silent -o -Q theories <Root>` on every module exits
#      0, the axioms of its context summary (on stderr) are idealizations as
#      in step 3, no idealization name matches two of them (a name is matched
#      by its last components), and its other lists are empty (no
#      type-in-type, no unsafe fixpoint, no assumed positivity).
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
# The four axioms of the standard library a model may rest on, each only as
# a recorded idealization (decision D5), by the names Rocq 9.2 prints.
LOGICAL = {"Stdlib.Logic.Classical_Prop.classic",
           "Stdlib.Logic.FunctionalExtensionality.functional_extensionality_dep",
           "Stdlib.Logic.PropExtensionality.propositional_extensionality",
           "Stdlib.Logic.ProofIrrelevance.proof_irrelevance"}
NAME = r"[A-Za-z_][\w'.]*"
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

def allowed_name(p, ideal, root, full):
    """Whether the axiom `p` is an idealization. `full`: p is a fully
    qualified name (rocqchk); otherwise it is the name Print Assumptions
    printed, qualified only as far as needed."""
    for a in ideal:
        if full:
            if p in LOGICAL:
                if a == p:
                    return True
            elif p.startswith(root + ".") and (a == p or p.endswith("." + a)):
                return True
        else:
            if a in LOGICAL or a.startswith("Stdlib."):
                if a == p or a.endswith("." + p):
                    return a in LOGICAL
            elif a == p or a.endswith("." + p) or p.endswith("." + a):
                return True
    return False

def read_assumptions(text, ideal, root):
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
    bad = [n for n in names if not allowed_name(n, ideal, root, False)]
    return f"rests on {' '.join(bad)}, which IDEALIZATIONS.md does not name" if bad else None

def read_rocqchk(text, ideal, root):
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
    bad = [n for n in axioms if not allowed_name(n, ideal, root, True)]
    if bad:
        return f"axioms that are not idealizations: {' '.join(bad)}", axioms
    # An idealization names one axiom. Matched by its last components, a name
    # could cover a second axiom of the same short name in another module
    # (`<Root>.A.Evil.crcOracle : False` beside `<Root>.A.crcOracle`), which
    # Print Assumptions, qualifying only as far as needed, would also let
    # pass: rocqchk lists every axiom of the model, so two matches fail.
    for a in ideal:
        hits = [n for n in axioms if n not in LOGICAL and n.startswith(root + ".")
                and (n == a or n.endswith("." + a))]
        if len(hits) > 1:
            return f"the idealization {a} names {len(hits)} axioms: {' '.join(hits)}", axioms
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
    names = subprocess.run([LINT, "--model-names", model], capture_output=True, text=True,
                           stdin=subprocess.DEVNULL)
    if names.returncode not in (0, 1) or not names.stdout.startswith("root "):
        line(f"layout: FAIL bin/cc-lint.sh --model-names did not run: {tail(names.stderr)}")
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    info = [l.split(" ", 1) for l in names.stdout.strip().split("\n") if " " in l]
    root = next(v for k, v in info if k == "root")
    thms = [v for k, v in info if k == "thm"]
    ideal = [v for k, v in info if k == "ideal"]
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
            if not SOURCE.fullmatch(l):
                why.append(f"_RocqProject: {l[:80]!r} is not a path theories/….v")
        if sorted(order) != sorted(set(order)) or set(order) != set(sources):
            why.append("_RocqProject does not list each .v file under theories/ once")
        seen = set()
        for l in order:
            for d in reqs.get(l, []):
                if d not in seen:
                    why.append(f"_RocqProject: {l} comes before {d}, which it requires")
            seen.add(l)
    why += errors
    if why:
        line(f"layout: FAIL {why[0]}" + (f" (+{len(why) - 1})" if len(why) > 1 else ""))
        line("MODEL-CHECK FAIL")
        sys.exit(1)
    line(f"layout: ok ({len(order)} files, root {root}, {len(thms)} [thm], {len(ideal)} idealization names)")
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
        text = f"From {root} Require {' '.join(mods)}.\n" + "".join(
            f'Redirect "cc-pa-{i}" Print Assumptions {q}.\n' for i, q in enumerate(thms))
        with open(os.path.join(tmp, "CcModelCheck.v"), "w") as f:
            f.write(text)
        r = run([rocq, "compile", "-Q", "theories", root, "CcModelCheck.v"], cwd=tmp)
        bad = []
        if r.returncode != 0 or r.stdout.strip():
            bad.append(f"Print Assumptions did not run: {tail(r.stdout + r.stderr)}")
        else:
            closed = 0
            for i, q in enumerate(thms):
                p = os.path.join(tmp, f"cc-pa-{i}.out")
                got = open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
                w = read_assumptions(got, ideal, root)
                if w:
                    bad.append(f"{q}: {w}")
                closed += got == "Closed under the global context\n"
        if bad:
            line(f"axioms: FAIL {bad[0]}" + (f" (+{len(bad) - 1})" if len(bad) > 1 else ""))
            ok = False
        else:
            line(f"axioms: ok ({len(thms)} [thm]: {closed} closed, {len(thms) - closed} on idealizations)")
        # 4. the independent checker
        r = run([chk, "-silent", "-o", "-Q", "theories", root] + [f"{root}.{m}" for m in mods], cwd=tmp)
        # rocqchk 9.2 prints its context summary on stderr, and nothing on stdout.
        w, axioms = read_rocqchk(r.stderr, ideal, root)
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
