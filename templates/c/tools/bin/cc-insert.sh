#!/usr/bin/env bash
# cc-insert.sh — the preprocessed overlay of a cc campaign: the one builder of
# the patched view, of Q and of R, and the one writer of a run record
# (design/preprocessed-overlay.md; the formats are in
# config/skills/model-acsl-monitoring/references/overlay-ledgers.md).
#
#   bin/cc-insert.sh run PREFIX UNIT --log LOG [--work DIR] [--keep] -- OPTIONS...
#                                     build the view and Q (and R for a unit with an
#                                     insertion file), check R, write the record to
#                                     LOG (with the files Q's line markers name and
#                                     the patch stamp of the frama-c), run Frama-C on
#                                     R or <view>/UNIT, append its output; exit:
#                                     Frama-C's
#   bin/cc-insert.sh check PREFIX UNIT R [--work DIR]
#                                     rebuild Q and check a given R against it (I5)
#   bin/cc-insert.sh build PREFIX UNIT --insertions FILE --out DIR [--work DIR]
#                                     a probe: Q and R from FILE, no record; FILE and
#                                     DIR under <overlay_dir>/probes/
#   bin/cc-insert.sh digest PREFIX UNIT [--work DIR]
#                                     the gate's rebuild: one `i-overlay:` line of
#                                     the overlay's insertion file, without `r=`
#   bin/cc-insert.sh lint PREFIX [--read-pins]   what needs no compiler: pp-args.tsv,
#                                     pp-pins.tsv, every insertion file (I1, I2, I6
#                                     of the blocks, I7); one `insertion` line per
#                                     file and the INFO lines on stdout
#
# Run from the project root (the directory verify.sh runs in). PREFIX names
# PREFIX-cc7/toe.json, which gives source_dir, overlay_dir and the baseline.
# UNIT is relative to source_dir. The parsing options of UNIT are its row of
# <overlay_dir>/pp-args.tsv; its insertion file is
# <overlay_dir>/insertions/UNIT.ins. A banked run is started under the guard:
# `bin/heavy bin/cc-insert.sh run …`.
#
# The view is a hard-link copy of source_dir (`.git` left out, links kept as
# links, a link to a patched file refused) with every patch applied. Q is the
# `.pp` file a parse-only `frama-c <parsing options> -keep-temp-files` writes
# into a fresh TMPDIR (the `.i` of the first pass under -no-pp-annot). R is Q
# with the insertions. Every Frama-C call starts in a fresh, empty working
# directory, under `env -i` with the fixed set of bin/cc-run-options.txt, and
# with the frama-c of $FRAMA_C, else the first on PATH.
#
# Exit: 0 pass (run: Frama-C's status); 1 refused, or a rule of the insertion
# fails (the reason on stderr); 2 usage; 3 (digest, check) no preprocessing
# context: no row in pp-args.tsv, a directory it names is missing, or no
# frama-c.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
HERE=$(cd "$(dirname "$0")" && pwd)
usage() {
    echo "usage: bin/cc-insert.sh run PREFIX UNIT --log LOG [--work DIR] [--keep] -- OPTIONS... |" \
         "check PREFIX UNIT R [--work DIR] | build PREFIX UNIT --insertions FILE --out DIR [--work DIR] |" \
         "digest PREFIX UNIT [--work DIR] | lint PREFIX [--read-pins]" >&2
    exit 2
}
case "${1:-}" in
    run|check|build|digest) [ $# -ge 3 ] || usage ;;
    lint) [ $# -eq 2 ] || { [ $# -eq 3 ] && [ "$3" = --read-pins ]; } || usage ;;
    *) usage ;;
esac

exec "$PY" - "$HERE" "$@" <<'PYINS'
import hashlib, json, os, pwd, re, shutil, subprocess, sys, tempfile

# --- run_rules: the same text in cc-insert.sh and cc-lint.sh (a test compares them)
# The rules of a banked Frama-C run (design/preprocessed-overlay.md §3.2):
# the file bin/cc-run-options.txt, the rows of <overlay_dir>/pp-args.tsv,
# the value of -cpp-extra-args (its characters, then its words), the
# force-included files, the analysis options, and the baseline listing they
# read. cc-insert.sh applies them to what it runs, C-V18 to the record.
RR_UNQUOTED = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 \t-_=.,/:+%")
RR_STD = frozenset(p + v for p in ("c", "gnu") for v in ("89", "90", "99", "11", "17", "18", "23", "2x"))
RR_ENUMS = frozenset(("gcc-enums", "gcc-short-enums", "int"))
RR_NO_BANK_PROVERS = frozenset(("coq", "rocq", "script", "tip"))
RR_PATH_FORMS = ("dir", "file")
RR_IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
RR_DEFINE = re.compile(r"([A-Za-z_][A-Za-z0-9_]*)(\((?:\s*(?:[A-Za-z_][A-Za-z0-9_]*|\.\.\.)\s*"
                       r"(?:,\s*(?:[A-Za-z_][A-Za-z0-9_]*|\.\.\.)\s*)*)?\))?(=.*)?", re.S)
RR_HEX64 = re.compile(r"[0-9a-f]{64}")
RR_SECTIONS = ("option", "pp", "cpp", "env", "load")


def rr_options(path):
    """{section: {name: (value, reason)}} of cc-run-options.txt, and the
    `load` entries in file order. A line that is not a comment and has not
    four cells, or names an unknown section, raises ValueError."""
    out = {s: {} for s in RR_SECTIONS}
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, start=1):
            line = line.rstrip("\n")
            if not line.strip() or line.startswith("#"):
                continue
            cells = line.split("\t")
            if len(cells) != 4 or cells[0] not in out or not cells[1] or cells[1] in out[cells[0]]:
                raise ValueError(f"{path}:{n}: not a line of the list (four cells, a known section, a new name)")
            if cells[0] == "load" and (not RR_HEX64.fullmatch(cells[2]) or os.path.isabs(cells[1])
                                       or ".." in cells[1].split("/")):
                raise ValueError(f"{path}:{n}: a load line holds a relative path and a sha256")
            out[cells[0]][cells[1]] = (cells[2], cells[3])
    return out


def rr_sha256_path(p):
    """The sha256 of a file, or of a directory: of the lines `<sha256>  <path
    relative to it>` of its regular files, sorted under LC_ALL=C, each ended
    by a newline. A symbolic link inside a directory, or anything that is
    neither, raises ValueError."""
    def one(f):
        h = hashlib.sha256()
        with open(f, "rb") as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                h.update(chunk)
        return h.hexdigest()
    if os.path.isfile(p):
        return one(p)
    if not os.path.isdir(p):
        raise ValueError(f"{p} is not a file or a directory")
    lines = []
    for r, dirs, files in os.walk(p):
        for n in dirs + files:
            q = os.path.join(r, n)
            if os.path.islink(q):
                raise ValueError(f"{q}: a symbolic link in a loaded directory")
        for n in files:
            q = os.path.join(r, n)
            if not os.path.isfile(q):
                raise ValueError(f"{q}: not a regular file")
            lines.append(f"{one(q)}  {os.path.relpath(q, p)}\n")
    return hashlib.sha256("".join(sorted(lines, key=lambda s: s.encode("utf-8", "surrogateescape")))
                          .encode("utf-8", "surrogateescape")).hexdigest()


def rr_scan(value):
    """None, or why the raw value of -cpp-extra-args is refused: rule 1 of
    §3.2, two states (unquoted, in single quotes), `${SRC}` and `${ROOT}`
    set aside. Frama-C splits the value at its commas before the shell reads
    it (a list option), so `\\,` is refused too: its reading would depend on
    an escape of the list parser."""
    if "\\," in value:
        return "a backslash before a comma"
    v = value.replace("${SRC}", "").replace("${ROOT}", "")
    quoted = False
    for ch in v:
        if quoted:
            if ch == "\n":
                return "a newline in single quotes"
            if ch == "'":
                quoted = False
            continue
        if ch == "'":
            quoted = True
        elif ch not in RR_UNQUOTED:
            return f"the character {ch!r} outside single quotes"
    if quoted:
        return "an unclosed single quote"
    return None


def rr_words(value):
    """The words the shell gets from a value that passed rr_scan: Frama-C
    joins the comma-separated items of -cpp-extra-args with spaces, and the
    shell splits that by the POSIX rules, which for this character set
    expand nothing."""
    import shlex
    return shlex.split(value.replace(",", " "), posix=True)


def rr_subst(s, src, root):
    return s.replace("${SRC}", src).replace("${ROOT}", root)


def rr_path_arg(raw, src, root):
    """(problem, substituted path): a path of a row is absolute, or starts
    with ${SRC} or ${ROOT}; never `-`, never sysroot-relative (`=`)."""
    if raw == "-" or raw.startswith("="):
        return f"the path {raw!r} (`-` and a sysroot-relative path are refused)", None
    if not (raw.startswith("/") or raw.startswith("${SRC}") or raw.startswith("${ROOT}")):
        return f"the relative path {raw!r} (a path is absolute, or starts with ${{SRC}} or ${{ROOT}})", None
    p = rr_subst(raw, src, root)
    if not p.startswith("/"):
        return f"the path {raw!r} is not absolute once substituted", None
    return None, p


def rr_cpp_words(value, opts, src, root):
    """(problems, [(form, kind, raw argument, substituted argument)]) of the
    value of -cpp-extra-args: each word, or pair of words, has a form of the
    `cpp` lines of cc-run-options.txt (rule 2)."""
    why = rr_scan(value)
    if why:
        return [f"-cpp-extra-args: {why}"], []
    try:
        words = rr_words(value)
    except ValueError as e:
        return [f"-cpp-extra-args: {e}"], []
    forms = opts["cpp"]
    joined = sorted((n for n in forms if not n.endswith("=") and forms[n][0] != "none"), key=len, reverse=True)
    probs, out, i = [], [], 0
    while i < len(words):
        w = words[i]
        i += 1
        if w in forms and forms[w][0] == "none":
            out.append((w, "none", None, None))
            continue
        eq = next((n for n in forms if n.endswith("=") and w.startswith(n)), None)
        if eq:
            arg = w[len(eq):]
            if forms[eq][0] == "std" and arg not in RR_STD:
                probs.append(f"-cpp-extra-args: {w!r} (not a listed standard)")
            out.append((eq, forms[eq][0], arg, arg))
            continue
        form = next((n for n in joined if w == n or w.startswith(n)), None)
        if form is None:
            probs.append(f"-cpp-extra-args: the word {w!r} is not one of the forms of cc-run-options.txt")
            continue
        if w == form:
            if i >= len(words):
                probs.append(f"-cpp-extra-args: {w} takes an argument")
                continue
            arg = words[i]
            i += 1
        else:
            arg = w[len(form):]
        kind = forms[form][0]
        if kind == "define":
            m = RR_DEFINE.fullmatch(arg)
            if not m:
                probs.append(f"-cpp-extra-args: {form}{arg!r} (not an identifier, a parameter list and a value)")
            out.append((form, kind, arg, rr_subst(arg, src, root)))
        elif kind == "ident":
            if not RR_IDENT.fullmatch(arg):
                probs.append(f"-cpp-extra-args: {form}{arg!r} (not an identifier)")
            out.append((form, kind, arg, arg))
        elif kind in RR_PATH_FORMS:
            why, p = rr_path_arg(arg, src, root)
            if why:
                probs.append(f"-cpp-extra-args: {form} {why}")
            out.append((form, kind, arg, p))
        elif kind == "std":
            if arg not in RR_STD:
                probs.append(f"-cpp-extra-args: {form}{arg!r} (not a listed standard)")
            out.append((form, kind, arg, arg))
        else:
            probs.append(f"-cpp-extra-args: {form} has the unknown kind {kind!r} in cc-run-options.txt")
    return probs, out


def rr_pp_row(args, opts, src, root):
    """(problems, cpp words, flags) of the elements of a row of pp-args.tsv:
    each a parsing option of the `pp` lines, `-opt` or `-opt=value`; no
    -cpp-command, no -json-compilation-database. `flags`: no_stdlib (the
    row has -no-frama-c-stdlib), undef, nostdinc, defines (the number of
    -D words), no_pp_annot."""
    probs, words = [], []
    flags = {"no_stdlib": False, "undef": False, "nostdinc": False, "defines": 0, "no_pp_annot": False}
    if not isinstance(args, list) or not all(isinstance(a, str) for a in args):
        return ["args is not a JSON array of strings"], [], flags
    seen = {}
    for a in args:
        name, eq, val = a.partition("=")
        if not a.startswith("-"):
            probs.append(f"{a!r} is not an option")
            continue
        # One element per option: a repeated option, or an option with its
        # negation, leaves the value Frama-C keeps to its own reading.
        base = "-" + name[4:] if name.startswith("-no-") else name
        if base in seen:
            probs.append(f"{name} after {seen[base]}: an option is given once, without its negation")
            continue
        seen[base] = name
        if name.startswith("-cpp-command") or name.startswith("-json-compilation-database"):
            probs.append(f"{name} is refused (version 1: Frama-C's built-in preprocessor only; no compilation database)")
            continue
        ent = opts["pp"].get(name)
        if ent is None:
            probs.append(f"{name} is not a parsing option of cc-run-options.txt")
            continue
        kind = ent[0]
        if kind == "none":
            if eq:
                probs.append(f"{name} takes no value")
            flags["no_stdlib"] |= name == "-no-frama-c-stdlib"
            flags["no_pp_annot"] |= name == "-no-pp-annot"
        elif not eq:
            probs.append(f"{name} needs a value, as {name}=<value>")
        elif kind == "cpp-extra":
            p, w = rr_cpp_words(val, opts, src, root)
            probs += p
            words += w
        elif kind == "machdep":
            if "/" in val:
                why, _ = rr_path_arg(val, src, root)
                if why:
                    probs.append(f"-machdep {why}")
            elif not RR_IDENT.fullmatch(val):
                probs.append(f"-machdep={val!r} (a stock name or a file)")
        elif kind == "enums":
            if val not in RR_ENUMS:
                probs.append(f"-enums={val!r} (not one of {', '.join(sorted(RR_ENUMS))})")
        elif kind == "std":
            if val not in RR_STD:
                probs.append(f"-std={val!r} (not a listed standard)")
        else:
            probs.append(f"{name} has the unknown kind {kind!r} in cc-run-options.txt")
    for form, kind, raw, sub in words:
        flags["undef"] |= form == "-undef"
        flags["nostdinc"] |= form == "-nostdinc"
        flags["defines"] += form == "-D"
    if flags["no_stdlib"] and not flags["undef"]:
        probs.append("-no-frama-c-stdlib without -undef in -cpp-extra-args: the host compiler's predefined macros "
                     "would be defined")
    return probs, words, flags


def rr_read_tsv(path, header):
    """(problems, rows as dicts with their line number under `#`)."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        return [f"{path}: {e}"], []
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0].split("\t") != header:
        return [f"{path}: the header is not {chr(9).join(header)!r}"], []
    rows, probs = [], []
    for n, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) != len(header):
            probs.append(f"{path}:{n}: not {len(header)} cells")
            continue
        r = dict(zip(header, cells))
        r["#"] = n
        rows.append(r)
    return probs, rows


def rr_pp_args(path):
    """(problems, {unit: [elements]}) of pp-args.tsv."""
    probs, rows = rr_read_tsv(path, ["unit", "args"])
    out = {}
    for r in rows:
        u = r["unit"]
        if not u or os.path.isabs(u) or ".." in u.split("/") or os.path.normpath(u) != u:
            probs.append(f"{path}:{r['#']}: the unit {u!r} is not a plain path relative to source_dir")
            continue
        if u in out:
            probs.append(f"{path}:{r['#']}: a second row for {u}")
            continue
        try:
            args = json.loads(r["args"])
        except ValueError:
            probs.append(f"{path}:{r['#']}: args is not JSON")
            continue
        if not isinstance(args, list) or not all(isinstance(a, str) for a in args):
            probs.append(f"{path}:{r['#']}: args is not a JSON array of strings")
            continue
        out[u] = args
    return probs, out


def rr_pins(path):
    """(problems, [(path, sha256, why)]) of pp-pins.tsv; absent: none."""
    if not os.path.lexists(path):
        return [], []
    probs, rows = rr_read_tsv(path, ["path", "sha256", "why"])
    out = []
    for r in rows:
        if not os.path.isabs(r["path"]) or not RR_HEX64.fullmatch(r["sha256"]):
            probs.append(f"{path}:{r['#']}: a row holds an absolute path and a sha256")
            continue
        out.append((r["path"], r["sha256"], r["why"]))
    return probs, out


def rr_patch_targets(pdir):
    """The paths, relative to source_dir, that the patches under pdir name,
    by the strip rule of bin/cc-baseline-verify.sh."""
    out = set()
    if not os.path.isdir(pdir):
        return out
    for r, _, files in os.walk(pdir):
        for n in files:
            try:
                with open(os.path.join(r, n), encoding="utf-8", errors="replace") as f:
                    text = f.read()
            except OSError:
                continue
            targets = re.findall(r"(?m)^\+\+\+ (\S+)", text)
            strip = all(t.startswith("b/") or t == "/dev/null" for t in targets)
            for t in targets:
                if t != "/dev/null":
                    out.add(os.path.normpath(t[2:] if strip else t))
    return out


def rr_baseline_files(toe, src):
    """The paths, relative to source_dir, that the baseline lists (kind git:
    `git ls-tree` at the anchor; kind sha256: the lines of the manifest), or
    None when they cannot be read."""
    base = toe.get("baseline") if isinstance(toe, dict) else None
    if not isinstance(base, dict):
        return None
    if base.get("kind") == "git":
        r = subprocess.run(["git", "--no-optional-locks", "-C", src, "ls-tree", "-r", "--name-only",
                            str(base.get("anchor"))], capture_output=True, text=True)
        return set(r.stdout.splitlines()) if r.returncode == 0 else None
    if base.get("kind") == "sha256":
        try:
            with open(str(base.get("anchor")), encoding="utf-8") as f:
                return {l.rstrip("\n")[66:] for l in f if len(l) > 66}
        except OSError:
            return None
    return None


def rr_force_include(raw, ctx):
    """(problem, load) of a force-included file (-include, -imacros): the
    path with ${SRC} replaced by source_dir (never the view) and ${ROOT} by
    the project root, resolved (`..` and every link followed), must be a
    file of source_dir that the baseline lists (reached through a link only
    when no patch names it), a file under the overlay, or a file listed with
    its sha256: a `load` line of cc-run-options.txt (relative to the project
    root) or a row of pp-pins.tsv. `load` is (listed path, sha256) for a
    listed file, else None. ctx: src, root, ov (absolute, resolved),
    baseline (a set or None), patched (a set), loads, pins, read (whether
    the digest of a listed file is read and compared)."""
    p = rr_subst(raw, ctx["src"], ctx["root"])
    if not os.path.isabs(p):
        return f"the force-included file {raw!r} is not an absolute path", None
    real = os.path.realpath(p)
    if re.search(r"\.(?:print|ins)\.c$", real) or re.search(r"\.(?:print|ins)\.c$", p):
        return (f"the force-included file {raw!r} is an output of a run (a name ending in .print.c or .ins.c): the "
                "analysis may not read what a run printed"), None
    src = ctx["src"]
    unlisted = None
    if real == src or real.startswith(src + "/"):
        rel = os.path.relpath(real, src)
        if ctx["baseline"] is not None and rel in ctx["baseline"]:
            if os.path.normpath(p) != real and rel in ctx["patched"]:
                return f"the force-included file {raw!r} reaches the patched file {rel} through a link", None
            return None, None
        unlisted = rel
    ov = ctx["ov"]
    if ov and (real == ov or real.startswith(ov + "/")):
        return None, None
    for rel, (hexd, _) in sorted(ctx["loads"].items()):
        if rr_load_kind(rel) == "-include" and real == os.path.realpath(os.path.join(ctx["root"], rel)):
            if ctx["read"]:
                try:
                    got = rr_sha256_path(real)
                except (OSError, ValueError) as e:
                    return f"the force-included file {raw!r}: {e}", None
                if got != hexd:
                    return (f"the force-included file {rel} has the sha256 {got}, not the {hexd} of "
                            "cc-run-options.txt"), None
            return None, (rel, hexd)
    for path, hexd, _ in ctx["pins"]:
        if real == os.path.realpath(path):
            if ctx["read"]:
                try:
                    got = rr_sha256_path(real)
                except (OSError, ValueError) as e:
                    return f"the pinned force-included file {path}: {e}", None
                if got != hexd:
                    return (f"the pinned force-included file {path} has the sha256 {got} on this host, not the "
                            f"{hexd} of pp-pins.tsv (re-pin it)"), None
            return None, (path, hexd)
    if unlisted is not None:
        return (f"the force-included file {raw!r} resolves to {unlisted}, a file of source_dir that the baseline "
                "does not list (pin it in pp-pins.tsv)"), None
    return (f"the force-included file {raw!r} resolves to {real}: neither a file of source_dir listed by the "
            "baseline, nor a file under the overlay, nor a file pinned by its sha256"), None


def rr_load_kind(rel):
    """The one use of a `load` path, by its form: a `.driver` file for
    -wp-driver, a `.h` file for a force-include, a directory (any other
    name) for -wp-library."""
    if rel.endswith(".driver"):
        return "-wp-driver"
    if rel.endswith(".h"):
        return "-include"
    return "-wp-library"


def rr_option(el, opts, ctx):
    """(problem, element as run writes it) of an analysis element: one
    element `-opt` or `-opt=value`, whose name is exactly a name of the
    `option` lines and whose value is of its kind. ctx: root, ov_rel,
    provers (the list framac-provers.sh prints, or None), loads."""
    if not el.startswith("-"):
        return f"{el!r} is not an option (Frama-C reads an argument that is not an option as a source file)", el
    name, eq, val = el.partition("=")
    ent = opts["option"].get(name)
    if ent is None:
        return f"{name} is not in the allow-list of cc-run-options.txt", el
    kind = ent[0]
    if kind == "none":
        return (f"{name} takes no value" if eq else None), el
    if not eq:
        return f"{name} needs a value, as {name}=<value>", el
    items = val.split(",")
    if kind == "any":
        return None, el
    if kind == "posint":
        return (None if re.fullmatch(r"[1-9][0-9]*", val) else f"{el}: not a positive integer"), el
    if kind == "names":
        return (None if all(RR_IDENT.fullmatch(x) for x in items) else f"{el}: not a list of names"), el
    if kind == "props":
        ok = all(re.fullmatch(r"[+-]?@?[A-Za-z_][A-Za-z0-9_:.]*", x) for x in items)
        return (None if ok else f"{el}: not a list of property names or categories"), el
    if kind == "model":
        return (None if val.lower() in ("typed", "bytes") else f"{el}: the model is Typed or bytes, nothing else"), el
    if kind == "provers":
        bad = [x for x in items if x.lower() in RR_NO_BANK_PROVERS]
        if bad:
            return f"{el}: {bad[0]} does not bank in version 1 (interactive proofs are refused)", el
        known = ctx.get("provers")
        if known is None:
            return f"{el}: the project's prover list (bin/framac-provers.sh) cannot be read", el
        miss = [x for x in items if x not in known]
        return (f"{el}: {miss[0]} is not a prover that bin/framac-provers.sh prints" if miss else None), el
    if kind == "fct-timeout":
        ok = all(re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*:[1-9][0-9]*", x) for x in items)
        return (None if ok else f"{el}: not a list of <function>:<positive integer>"), el
    if kind == "word":
        return (None if re.fullmatch(r"[A-Za-z0-9_.+-]+", val) else f"{el}: not one word"), el
    if kind.startswith("exact:"):
        return (None if val == kind[6:] else f"{el}: the value is {kind[6:]}"), el
    if kind == "warn-key":
        ok = all(re.fullmatch(r"[A-Za-z0-9_:*-]+=(error|err|error-once|err-once|abort)", x) for x in items)
        if not ok:
            return f"{el}: a warn key may only be made stricter (error, err, error-once, err-once, abort)", el
        # A -once status prints the first warning only: never for a category
        # that covers one the rules read in the log (C-V15 of cc-lint.sh;
        # design/compiler-level-trust.md §3.3). Categories compared as
        # Frama-C reads them (log.ml, split_joker).
        read_by_rules = (["typing", "implicit-function-declaration"], ["annot", "missing-spec"])
        for x in items:
            k, _, st = x.partition("=")
            parts = k.split(":")
            norm = [y for n, y in enumerate(parts) if y and parts[n:] != ["*"]]
            if st.endswith("-once") and any(leaf[:len(norm)] == norm for leaf in read_by_rules):
                return (f"{el}: {x}: a -once status for a category that covers typing:implicit-function-"
                        "declaration or annot:missing-spec, whose every warning the rules read"), el
        return None, el
    root = ctx["root"]
    if kind == "session":
        want = os.path.join(root, ctx["ov_rel"], "sessions")
        p = val if os.path.isabs(val) else os.path.join(root, val)
        if ctx.get("exact"):
            return (None if val == want else f"{el}: the session is {want}"), el
        return (None if os.path.normpath(p) == os.path.normpath(want) else f"{el}: the session is {want}"), \
            f"{name}={want}"
    if kind == "load":
        for rel in sorted(ctx["loads"]):
            if rr_load_kind(rel) != name:
                continue
            want = os.path.join(root, rel)
            if ctx.get("exact"):
                if val == want:
                    return None, el
                continue
            p = val if os.path.isabs(val) else os.path.join(root, val)
            if os.path.realpath(p) == os.path.realpath(want):
                return None, f"{name}={want}"
        return f"{el}: not a path that cc-run-options.txt lists with its sha256", el
    return f"{name} has the unknown kind {kind!r} in cc-run-options.txt", el
# --- end of run_rules

# --------------------------------------------------------------------------
# the campaign

HERE = sys.argv[1]
ARGV = sys.argv[2:]


class Refused(Exception):
    """A rule refuses the run: exit 1, the reason on stderr."""


class NoContext(Exception):
    """No preprocessing context for the unit: exit 3."""


def say(msg):
    print(f"cc-insert: {msg}", file=sys.stderr)


def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()


def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def read_latin1(p):
    """A file as text, one character per byte, so that an offset is a byte
    offset and nothing is decoded or re-encoded."""
    with open(p, "rb") as f:
        return f.read().decode("latin-1")


def write_latin1(p, text):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(text.encode("latin-1"))


def unquoted_path(what, p):
    """A path pasted into the preprocessing command holds only characters
    of the unquoted set of rule 1: it is never quoted (§3.2)."""
    bad = next((ch for ch in p if ch not in RR_UNQUOTED or ch in " \t,"), None)
    if bad is not None:
        raise Refused(f"the {what} {p!r} holds the character {bad!r}, outside the unquoted set of "
                      "-cpp-extra-args: move it to a path without it")


def inside(p, d):
    return p == d or p.startswith(d.rstrip("/") + "/")


class Project:
    """The campaign of PREFIX, read from the project root (the current
    directory, resolved before anything changes directory)."""

    def __init__(self, prefix):
        self.prefix = prefix
        self.root = os.path.realpath(os.getcwd())
        unquoted_path("project root", self.root)
        tp = os.path.join(self.root, f"{prefix}-cc7/toe.json")
        try:
            with open(tp, encoding="utf-8") as f:
                toe = json.load(f)
        except (OSError, ValueError) as e:
            raise Refused(f"cannot read {prefix}-cc7/toe.json: {e}")
        if not isinstance(toe, dict):
            raise Refused(f"{prefix}-cc7/toe.json is not a JSON object")
        self.toe = toe
        sd, ov = toe.get("source_dir"), toe.get("overlay_dir")
        if not isinstance(sd, str) or not sd:
            raise Refused(f"{prefix}-cc7/toe.json has no source_dir")
        if not isinstance(ov, str) or not ov:
            raise Refused(f"{prefix}-cc7/toe.json has no overlay_dir")
        self.src = os.path.realpath(os.path.join(self.root, sd))
        if not os.path.isdir(self.src):
            raise Refused(f"source_dir {sd}/ is not a directory")
        unquoted_path("source_dir", self.src)
        if os.path.isabs(ov) or ".." in ov.split("/"):
            raise Refused(f"overlay_dir {ov!r} is not a path under the project root")
        self.ov_rel = os.path.normpath(ov)
        self.ov = os.path.realpath(os.path.join(self.root, ov))
        try:
            self.opts = rr_options(os.path.join(HERE, "cc-run-options.txt"))
        except (OSError, ValueError) as e:
            raise Refused(f"cannot read bin/cc-run-options.txt: {e}")
        self.loads = {rel: v for rel, v in self.opts["load"].items()}
        self._rows = None
        self._pins = None
        self._baseline = None
        self.patched = rr_patch_targets(os.path.join(self.ov, "patches"))

    def rows(self):
        if self._rows is None:
            p = os.path.join(self.ov, "pp-args.tsv")
            if not os.path.isfile(p):
                self._rows = ([], {})
            else:
                self._rows = rr_pp_args(p)
        return self._rows

    def pins(self):
        if self._pins is None:
            self._pins = rr_pins(os.path.join(self.ov, "pp-pins.tsv"))
        return self._pins

    def baseline(self):
        if self._baseline is None:
            self._baseline = rr_baseline_files(self.toe, self.src) or set()
        return self._baseline

    def unit(self, unit):
        """A unit is a plain path relative to source_dir and a regular file
        of it; refused before anything is written."""
        if not unit or os.path.isabs(unit) or ".." in unit.split("/") or os.path.normpath(unit) != unit:
            raise Refused(f"the unit {unit!r} is not a plain path relative to source_dir")
        unquoted_path("unit", unit)
        p = os.path.join(self.src, unit)
        if os.path.islink(p) or not os.path.isfile(p):
            raise Refused(f"the unit {unit} is not a regular file of source_dir")
        return unit

    def ins_file(self, unit):
        p = os.path.join(self.ov, "insertions", unit + ".ins")
        if os.path.islink(p):
            raise Refused(f"{self.ov_rel}/insertions/{unit}.ins is a symbolic link")
        return p if os.path.isfile(p) else None

    def force_ctx(self, read):
        return {"src": self.src, "root": self.root, "ov": self.ov, "baseline": self.baseline(),
                "patched": self.patched, "loads": self.loads, "pins": self.pins()[1], "read": read}

    def row(self, unit, read=True, need=True):
        """The checked row of a unit: {args, words, flags, loads, dirs,
        infos}. Every refusal raises Refused; a unit without a row raises
        NoContext."""
        probs, rows = self.rows()
        if probs:
            raise Refused("; ".join(probs))
        if unit not in rows:
            raise NoContext(f"the unit {unit} has no row in {self.ov_rel}/pp-args.tsv: no parsing context")
        args = rows[unit]
        probs, words, flags = rr_pp_row(args, self.opts, self.src, self.root)
        pprobs, _ = self.pins()
        probs = pprobs + probs
        loads, dirs, infos = [], [], []
        ctx = self.force_ctx(read)
        for form, kind, raw, sub in words:
            if kind == "file" and sub is not None:
                why, load = rr_force_include(raw, ctx)
                if why:
                    probs.append(why)
                elif load:
                    loads.append(load)
            if kind == "dir" and sub is not None:
                d = rr_subst(raw, self.src, self.root)
                dirs.append(d)
        if probs:
            raise Refused(f"{self.ov_rel}/pp-args.tsv, the row of {unit}: " + "; ".join(probs))
        if flags["no_stdlib"]:
            infos.append(f"INFO pp-args: -no-frama-c-stdlib {unit} ({flags['defines']} -D, nostdinc "
                         f"{'yes' if flags['nostdinc'] else 'no'})")
        return {"args": args, "words": words, "flags": flags, "loads": loads, "dirs": dirs, "infos": infos}

    def provers(self):
        script = os.path.join(HERE, "framac-provers.sh")
        env = {k: v for k, v in os.environ.items() if k != "AUTOWP_PROVERS"}
        try:
            r = subprocess.run([script], capture_output=True, text=True, env=env, cwd=self.root)
        except OSError:
            return None
        if r.returncode != 0:
            return None
        return [x for x in r.stdout.strip().split(",") if x]


# --------------------------------------------------------------------------
# the tools and the environment of a Frama-C call

def resolve_framac():
    fc = os.environ.get("FRAMA_C") or "frama-c"
    p = fc if "/" in fc else shutil.which(fc)
    if not p or not os.path.isfile(p) or not os.access(p, os.X_OK):
        raise NoContext(f"no frama-c ({fc!r}): set FRAMA_C or put frama-c on PATH")
    p = os.path.abspath(p)
    if any(ch.isspace() or ch == ":" for ch in p):
        raise Refused(f"the path of frama-c {p!r} holds a space or a colon")
    return p


def fixed_path(fc):
    return f"{os.path.dirname(fc)}:/usr/local/bin:/usr/bin:/bin"


def resolve_gcc(fc):
    for d in fixed_path(fc).split(":"):
        p = os.path.join(d, "gcc")
        if os.path.isfile(p) and os.access(p, os.X_OK):
            return p
    return None


def fixed_env(opts, fc, tmpdir):
    """The environment of every Frama-C call, and nothing else: the `env`
    lines of cc-run-options.txt (`env -i` with a fixed set)."""
    pw = pwd.getpwuid(os.getuid())
    env = {}
    for name, (kind, _) in opts["env"].items():
        if kind == "path":
            env[name] = fixed_path(fc)
        elif kind == "home":
            env[name] = pw.pw_dir
        elif kind == "user":
            env[name] = pw.pw_name
        elif kind == "C":
            env[name] = "C"
        elif kind == "tmpdir":
            env[name] = tmpdir
        elif kind == "inherit":
            if name in os.environ:
                env[name] = os.environ[name]
        else:
            raise Refused(f"cc-run-options.txt: the env kind {kind!r} of {name} is unknown")
    return env


def run_framac(P, fc, argv, work, tmpdir):
    """Run one Frama-C call in a fresh, empty working directory under the
    work root, removed after the call, so the built-in `-I.` names nothing.
    Returns (status, output as bytes)."""
    cwd = tempfile.mkdtemp(prefix="cwd.", dir=work)
    try:
        r = subprocess.run(argv, cwd=cwd, env=fixed_env(P.opts, fc, tmpdir), stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
        return r.returncode, r.stdout
    finally:
        shutil.rmtree(cwd, ignore_errors=True)


# --------------------------------------------------------------------------
# the patched view

def make_work(P, work):
    if work:
        w = os.path.realpath(work)
        os.makedirs(w, exist_ok=True)
        w = tempfile.mkdtemp(prefix="cc-insert.", dir=w)
    else:
        w = os.path.realpath(tempfile.mkdtemp(prefix="cc-insert."))
    if inside(w, P.src) or inside(w, P.ov):
        shutil.rmtree(w, ignore_errors=True)
        raise Refused(f"the work root {w} is under source_dir or the overlay")
    unquoted_path("work root", w)
    return w


# --- patch_view: the same text in bin/cc-lint.sh and bin/cc-insert.sh
# (tests/test_depth.py test_patch_view_one_text compares the two copies).
# The view the build compiles: every patch of <overlay>/patches/ applied in
# turn to one copy of the files, in the byte order of its path, with the
# command bin/cc-insert.sh runs (default fuzz, offsets allowed). bin/cc-lint.sh
# reads the files of that view (C-V10, C-V11, C-V12 (f), C-V13 to C-V15).
def pv_patches(pdir):
    """The paths of the patches under pdir, in the order they are applied."""
    out = []
    if os.path.isdir(pdir):
        for r, _, fs in os.walk(pdir):
            out += [os.path.join(r, n) for n in fs]
    return sorted(out, key=lambda s: s.encode("utf-8", "surrogateescape"))


def pv_apply(view, p):
    """(exit status, output) of the patch p applied to the view as the build
    applies it (p an absolute path: patch changes to the view first)."""
    with open(p, encoding="utf-8", errors="replace") as f:
        targets = re.findall(r"(?m)^\+\+\+ (\S+)", f.read())
    strip = 1 if targets and all(t.startswith("b/") or t == "/dev/null" for t in targets) else 0
    r = subprocess.run(["patch", "-s", "-f", "--no-backup-if-mismatch", f"-p{strip}", "-d", view, "-i", p],
                       capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()
# --- end of patch_view


def build_view(P, work):
    """<work>/view: a hard-link copy of every regular file of source_dir
    (a copy across file systems), `.git` left out at any depth, a symbolic
    link copied as a link; each file a patch names replaced by a real copy,
    then every patch of patches/ applied in the byte order of its path."""
    view = os.path.join(work, "view")
    os.mkdir(view)
    links = []
    for dirpath, dirs, files in os.walk(P.src):
        rel = os.path.relpath(dirpath, P.src)
        out = view if rel == "." else os.path.join(view, rel)
        keep = []
        for d in sorted(dirs):
            if d == ".git":
                continue
            s = os.path.join(dirpath, d)
            if os.path.islink(s):
                os.symlink(os.readlink(s), os.path.join(out, d))
                links.append(os.path.normpath(os.path.join(rel, d)))
                continue
            os.mkdir(os.path.join(out, d))
            keep.append(d)
        dirs[:] = keep
        for n in sorted(files):
            if n == ".git":
                continue
            s, t = os.path.join(dirpath, n), os.path.join(out, n)
            if os.path.islink(s):
                os.symlink(os.readlink(s), t)
                links.append(os.path.normpath(os.path.join(rel, n)))
            elif os.path.isfile(s):
                try:
                    os.link(s, t)
                except OSError:
                    shutil.copy2(s, t)
    pdir = os.path.join(P.ov, "patches")
    patches = []
    if os.path.isdir(pdir):
        for r, ds, fs in os.walk(pdir):
            for n in ds + fs:
                if os.path.islink(os.path.join(r, n)):
                    raise Refused(f"{os.path.join(r, n)}: a symbolic link under patches/")
            patches += [os.path.join(r, n) for n in fs]
    patched = {os.path.realpath(os.path.join(P.src, t)): t for t in P.patched}
    for l in links:
        real = os.path.realpath(os.path.join(P.src, l))
        if real in patched:
            raise Refused(f"the symbolic link {l} of source_dir reaches the patched file {patched[real]}: the view "
                          "would read the pristine file there")
    for t in sorted(P.patched):
        vp = os.path.join(view, t)
        if os.path.realpath(vp) != os.path.join(os.path.realpath(view), t):
            raise Refused(f"the patched file {t} is reached through a symbolic link of source_dir")
        if os.path.isfile(vp):
            tmp = vp + ".cc-insert-copy"
            shutil.copy2(vp, tmp)
            os.replace(tmp, vp)
    for p in pv_patches(pdir):
        rc, said = pv_apply(view, os.path.abspath(p))
        if rc != 0:
            raise Refused(f"{os.path.relpath(p, P.root)} does not apply to the view: {said.splitlines()[:1]}")
    return os.path.realpath(view)


# --------------------------------------------------------------------------
# Q

def obtain_q(P, fc, row, view, unit, work, strict=True):
    """Q: the single `.pp` file that a parse-only run with -keep-temp-files
    leaves in a fresh TMPDIR; under -no-pp-annot the single <basename>*.i.
    A failed preprocessor, or `Can't preprocess annotation` (when `strict`:
    a unit with an insertion file), stops; a failure after the `.pp` is
    written (typing) does not."""
    tmp = tempfile.mkdtemp(prefix="tmp.", dir=work)
    argv = [fc] + [rr_subst(a, view, P.root) for a in row["args"]] + ["-keep-temp-files", os.path.join(view, unit)]
    _, out = run_framac(P, fc, argv, work, tmp)
    text = out.decode("utf-8", "replace")
    if strict and "Can't preprocess annotation" in text:
        raise Refused(f"the parse run of {unit} says `Can't preprocess annotation`: its annotations would stay "
                      "unexpanded")
    if "failed to run" in text:
        raise Refused(f"the preprocessor failed on {unit}: {text.strip().splitlines()[-1][:200]}")
    names = sorted(n for n in os.listdir(tmp) if os.path.isfile(os.path.join(tmp, n)))
    if row["flags"]["no_pp_annot"]:
        base = os.path.basename(unit)
        got = [n for n in names if n.startswith(base) and n.endswith(".i")]
        what = f"{base}*.i"
    else:
        got = [n for n in names if n.endswith(".pp")]
        what = "*.pp"
    if len(got) != 1:
        raise Refused(f"the parse run of {unit} left {len(got)} {what} files in its TMPDIR, not one: no Q "
                      f"({text.strip().splitlines()[-1][:200] if text.strip() else 'no output'})")
    return read_latin1(os.path.join(tmp, got[0]))


Q_PSEUDO = ("/proc", "/dev", "/sys")


def q_marker_name(raw):
    """The file name of a line marker, as bytes decoded for the file system:
    Q is read as Latin-1, one character a byte, and GCC writes `\\`, `\"`
    and an octal escape for the bytes it quotes."""
    b = raw.encode("latin-1")
    b = re.sub(rb"\\([0-7]{1,3}|.)", lambda m: bytes([int(m.group(1), 8) & 0xFF]) if m.group(1)[:1] in b"01234567"
               else m.group(1), b)
    return os.fsdecode(b)


def q_under(path):
    """Under /proc, /dev or /sys, where a name means another thing in GCC's
    process than here; /dev/shm, a plain tmpfs, excepted."""
    if path == "/dev/shm" or path.startswith("/dev/shm/"):
        return False
    return any(path == d or path.startswith(d + "/") for d in Q_PSEUDO)


def q_walk(name):
    """(the path a name resolves to, or None when it goes through /proc,
    /dev or /sys). The name is followed one component at a time, each link
    read with os.readlink and its target (absolute, or relative to the
    directory reached so far) tested before it is followed, so a link to
    /proc/self/cwd or /dev/fd is seen whatever it resolves to here. No
    step depends on the working directory: the name is absolute, and a
    relative target is read from its link's directory. At most 40 links,
    as the kernel; past that, None."""
    links = [0]

    def walk(cur, rest):
        for part in rest:
            if part in ("", "."):
                continue
            if part == "..":
                cur = os.path.dirname(cur) or "/"
                continue
            nxt = os.path.join(cur, part)
            # /dev itself is a step to /dev/shm; any other name below it
            # is tested at the next step.
            if nxt != "/dev" and q_under(nxt):
                return None
            if os.path.islink(nxt):
                links[0] += 1
                if links[0] > 40:
                    return None
                target = os.readlink(nxt)
                t = os.path.normpath(target if os.path.isabs(target) else os.path.join(cur, target))
                if q_under(t):
                    return None
                cur = walk("/", target.split("/")) if os.path.isabs(target) else walk(cur, target.split("/"))
                if cur is None:
                    return None
            else:
                cur = nxt
        return cur

    if q_under(name) or q_under(os.path.normpath(name)):
        return None
    return walk("/", name.split("/"))


def q_reads(P, Q, view, forced, work):
    """The files the preprocessor read, as Q's line markers name them (gcc
    names every file it opens there, an -imacros file and the files it
    includes too: their tokens are dropped, their markers kept; `#embed`
    writes none, and run refuses it, embed_lines), and the force-included
    files of the row (`forced`, as the run's argument vector names them):
    each resolved while the view exists, every link followed, a file of the
    view given as the file of source_dir at its path. Sorted, unique.
    Fail closed: `<built-in>` and `<command-line>` name no file, and any
    other name that is not absolute is refused (GCC builds the name from
    the directory it found the file in: `-I.` of Frama-C, the empty working
    directory of the call, gives `./…`, which `..` can leave); a name under
    /proc, /dev or /sys (/dev/shm excepted), as written or reached through
    a link whose target, at any step, is there, is refused (it means
    another thing in GCC's process than here; q_walk); a name that does not exist
    once resolved is refused (the preprocessor opened it, so it was read
    wrongly). A file under the work root outside the view is one Frama-C
    wrote for the call (the machdep headers `__fc_machdep*.dir/` of its
    TMPDIR, a new name each call): left out, so the gate's rebuild gives
    the same list."""
    rview = os.path.realpath(view)
    rwork = os.path.realpath(work)
    out = set()
    names = [q_marker_name(m.group(2)[1:-1]) for m in CK_MARKER.finditer(Q)] + list(forced)
    seen = set()
    for name in names:
        if name in seen:
            continue
        if name in ("<built-in>", "<command-line>"):
            continue
        if not os.path.isabs(name):
            raise Refused(f"a line marker of Q names {name[:200]!r}, not an absolute path: what the preprocessor "
                          "read cannot be named (an include through -I. of the empty working directory, or a "
                          "relative -I)")
        real = q_walk(name)
        if real is None:
            raise Refused(f"the preprocessor read {name[:200]}, a name that is, or goes through a link to, a "
                          "path under /proc, /dev or /sys (/dev/shm excepted), or more than 40 links: such a "
                          "name means another file in its process than here")
        if not os.path.exists(real):
            raise Refused(f"the preprocessor read {name[:200]}, which does not resolve to a file here "
                          f"({real[:200]}): what it read cannot be named")
        if real == rview or real.startswith(rview + "/"):
            real = os.path.join(P.src, os.path.relpath(real, rview))
        elif real.startswith(rwork + "/"):
            seen.add(name)
            continue
        seen.add(name)
        out.add(real)
    return sorted(out)


EMBED = re.compile(r"(?m)^[ \t\f\v]*(?:#|%:)[ \t\f\v]*embed\b")
TRIGRAPH = {"=": "#", "/": "\\", "'": "^", "(": "[", ")": "]", "!": "|", "<": "{", ">": "}", "-": "~"}


PP_HEADER = re.compile(r"[ \t\f\v]*(?:#|%:)(?:[ \t\f\v]|/\*[^\n]*?\*/)*(?:include_next|include|import|embed)"
                       r"(?:[ \t\f\v]|/\*[^\n]*?\*/)*<[^>\n]*>")
PP_TRI_ON = frozenset(("c89", "c90", "c99", "c11", "c17", "c18"))
PP_TRI_OFF = frozenset(("c23", "c2x", "c2y"))


def pp_trigraphs(row):
    """Whether GCC replaces trigraphs in the run: True, False, or None when
    the dialect is not known. Frama-C passes its own -std (its -std, c11 by
    default; -c11) before the words of -cpp-extra-args, and GCC keeps the
    last -std: c89 to c18 replace trigraphs, the gnu forms and c23 do not
    (measured with GCC 15.2). cc-run-options.txt admits no -trigraphs and
    no -ansi."""
    def on(v):
        return True if v in PP_TRI_ON else False if v in PP_TRI_OFF or v.startswith("gnu") else None
    state = True
    for a in row["args"]:
        name, _, val = a.partition("=")
        if name == "-std":
            state = on(val)
        elif name == "-c11":
            state = True
    for form, kind, raw, sub in row["words"]:
        if kind == "std":
            state = on(raw)
    return state


def pp_phases(t, trigraphs):
    """A text as the preprocessor reads its directives: CR LF and a lone CR
    read as a line end, trigraphs replaced when the dialect reads them
    (pp_trigraphs), line splices joined (a backslash, then blanks, then a
    line end, as GCC accepts with a warning), then each comment replaced by
    a space, string and character literals kept as they are (a `/*` inside
    a string opens no comment, nor inside the `<…>` of an `#include`,
    `#include_next`, `#import` or `#embed`)."""
    t = t.replace("\r\n", "\n").replace("\r", "\n")
    if trigraphs:
        t = re.sub(r"\?\?([=/'()!<>-])", lambda m: TRIGRAPH[m.group(1)], t)
    t = re.sub(r"\\[ \t\f\v]*\n", "", t)
    out, i, n = [], 0, len(t)
    while i < n:
        c = t[i]
        if i == 0 or t[i - 1] == "\n":
            m = PP_HEADER.match(t, i)
            if m:
                out.append(m.group(0))
                i = m.end()
                continue
        if t.startswith("/*", i):
            j = t.find("*/", i + 2)
            i = n if j < 0 else j + 2
            out.append(" ")
        elif t.startswith("//", i):
            j = t.find("\n", i)
            i = n if j < 0 else j
        elif c in "\"'":
            j = i + 1
            while j < n and t[j] != c and t[j] != "\n":
                j += 2 if t[j] == "\\" else 1
            out.append(t[i:j + 1])
            i = j + 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def embed_lines(paths, trigraphs=None):
    """[path] of the files read that hold an `#embed` directive: GCC writes
    no line marker for the file an `#embed` opens, so a banked run refuses
    it. The text is read through pp_phases (line ends, trigraphs when the
    dialect reads them, both readings when it is not known, splices,
    comments, literals and header names), and a directive is `#` or `%:`,
    blanks, `embed` at the start of a line. This is not GCC's own lexer: a spelling it
    misses adds the integers of a file to Q and R, never a clause, and the
    digests of Q and R cover them."""
    out = []
    for p in paths:
        try:
            with open(p, "rb") as f:
                t = f.read().decode("latin-1")
        except OSError:
            continue
        if "embed" in t and any(EMBED.search(pp_phases(t, tri)) for tri in
                                ((trigraphs,) if trigraphs is not None else (False, True))):
            out.append(p)
    return out


def reads_digest(reads):
    return hashlib.sha256(json.dumps(reads).encode("utf-8", "surrogateescape")).hexdigest()


def row_forced(row, view, root):
    """The force-included files of a row (-include, -imacros), as a run
    names them (${SRC} the view)."""
    return [rr_subst(raw, view, root) for _, kind, raw, sub in row["words"] if kind == "file" and sub is not None]


def fc_stamp(P, fc, work):
    """The patch set the frama-c was built from: the first word of
    `$(frama-c -print-share-path)/awp-patches.sha256`, the stamp the install
    step writes (bin/framac-identity.sh reads the same file); `-` when there
    is none."""
    tmp = tempfile.mkdtemp(prefix="tmp.", dir=work)
    rc, out = run_framac(P, fc, [fc, "-print-share-path"], work, tmp)
    lines = out.decode("utf-8", "replace").strip().splitlines()
    if rc != 0 or not lines:
        return "-"
    try:
        with open(os.path.join(lines[0].strip(), "awp-patches.sha256"), encoding="utf-8", errors="replace") as f:
            w = f.read().split()
    except OSError:
        return "-"
    return w[0] if w and re.fullmatch(r"[0-9a-f]{64}", w[0]) else "-"


# --------------------------------------------------------------------------
# the insertion file

HEADER = re.compile(r"@@ insert function=([A-Za-z_][A-Za-z0-9_]*) anchor=(\*|[1-9][0-9]*)/([1-9][0-9]*) "
                    r"macro=([A-Za-z_][A-Za-z0-9_]*)( at=after)?")
GLOBAL_WORDS = frozenset("lemma axiomatic axiom predicate logic inductive type global import "
                         "model volatile module".split())
ASM_WORDS = ("asm", "__asm", "__asm__")


class Block:
    def __init__(self, line, function, k, n, macro, after, anchor, text):
        self.line, self.function, self.k, self.n = line, function, k, n
        self.macro, self.after, self.anchor, self.text = macro, after, anchor, text
        self.tokens = [t for _, _, t in pp_tokens(anchor)]

    def count(self):
        return self.n if self.k == "*" else 1


def parse_ins(path, shown):
    """The blocks of an insertion file, I1 and I2 checked; a file that does
    not parse as one fails, with its line."""
    try:
        text = read_latin1(path)
    except OSError as e:
        raise Refused(f"{shown}: {e}")
    lines = text.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    blocks, i = [], 0

    def bad(n, why):
        raise Refused(f"{shown}:{n}: {why}")

    # Lines end at a newline only, for every reader of the file (C-V10,
    # tcb-check.py, phi-canary.py): no carriage return, no other control
    # character, which a reader could take as a line end.
    for n, line in enumerate(lines, start=1):
        c = next((ch for ch in line if ord(ch) < 32 and ch != "\t" or ord(ch) == 127), None)
        if c is not None:
            bad(n, f"the control character {c!r}: an insertion file holds text lines ended by a newline only")

    while i < len(lines):
        if lines[i] == "":
            i += 1
            continue
        m = HEADER.fullmatch(lines[i])
        if not m:
            bad(i + 1, "not the header of an insertion block (`@@ insert function=<name> anchor=<k>/<N> "
                       "macro=<NAME> [at=after]`)")
        head = i + 1
        k = m.group(2) if m.group(2) == "*" else int(m.group(2))
        n = int(m.group(3))
        if k != "*" and k > n:
            bad(head, f"anchor={k}/{n}: the occurrence is past the count")
        if i + 2 >= len(lines) or lines[i + 2] != "@@ text":
            bad(head, "the header is followed by one anchor line, then `@@ text`")
        anchor = lines[i + 1]
        j = i + 3
        body = []
        while j < len(lines) and lines[j] != "@@ end":
            body.append(lines[j])
            j += 1
        if j >= len(lines):
            bad(head, "the block has no `@@ end`")
        ann = "\n".join(body)
        # I2: one non-empty line, read as preprocessing tokens; nothing but
        # tokens and white space, and its first token does not start with `/`.
        toks = pp_tokens(anchor)
        pos, rest = 0, ""
        for s, e, _ in toks:
            rest += anchor[pos:s]
            pos = e
        rest += anchor[pos:]
        if not toks or rest.strip() or anchor.lstrip().startswith("#"):
            bad(head + 1, "I2: the anchor is one non-empty line of code tokens (no comment, no directive)")
        if toks[0][2].startswith("/"):
            bad(head + 1, "I2: the first token of the anchor starts with `/`")
        if toks[0][2] in ASM_WORDS:
            depth, end = 0, None
            for x, (_, _, t) in enumerate(toks):
                depth += t == "("
                depth -= t == ")"
                if t == ";" and depth == 0:
                    end = x
                    break
            if end != len(toks) - 1:
                bad(head + 1, "an anchor that starts with an asm keyword holds the whole statement, to the `;` "
                              "that ends it at parenthesis depth 0")
        # I1: one ACSL block comment.
        if not ann.startswith("/*@") or not ann.endswith("*/") or ann.find("*/") != len(ann) - 2:
            bad(head + 3, "I1: the annotation is one ACSL block comment: it starts with `/*@`, ends with `*/` "
                          "and holds no other `*/`")
        if any(l.lstrip(" \t").startswith("#") for l in ann.split("\n")[1:]):
            bad(head + 3, "I1: a line of the annotation starts with `#`, the form of a line marker")
        first = re.match(r"(?:\s|@|//[^\n]*)*([A-Za-z_\\]\w*)?", ann[3:-2])
        if first and first.group(1) in GLOBAL_WORDS:
            bad(head + 3, f"the annotation starts with `{first.group(1)}`: an insertion holds a statement "
                          "annotation only (no function contract, no global annotation)")
        blocks.append(Block(head, m.group(1), k, n, m.group(4), bool(m.group(5)), anchor, ann))
        i = j + 1
    if not blocks:
        raise Refused(f"{shown}: no insertion block")
    # I6, the part that needs no Q: blocks of one function, one anchor and
    # one side come in the order of their occurrences, and a `*` block is
    # alone among them.
    groups = {}
    for b in blocks:
        groups.setdefault((b.function, tuple(b.tokens), b.after), []).append(b)
    for g in groups.values():
        if len(g) > 1 and any(b.k == "*" for b in g):
            raise Refused(f"{shown}:{g[1].line}: I6: a `*` block and another block insert at the same occurrences")
        ks = [b.k for b in g]
        if ks != sorted(ks) or len(set(ks)) != len(ks):
            raise Refused(f"{shown}:{g[-1].line}: I6: the blocks of one anchor come in the order of their "
                          "occurrences, each once")
    return blocks, sha256_bytes(text.encode("latin-1"))


def macros_defined(P, names, dirs):
    """I7: the names of `names` that a `#define` of a file of source_dir, of
    the overlay, or of a directory of the include path defines."""
    want = set(names)
    found = set()
    if not want:
        return found
    pat = re.compile(rb"(?m)^[ \t]*#[ \t]*define[ \t]+(" + b"|".join(re.escape(n.encode()) for n in sorted(want))
                     + rb")\b")
    for top in [P.src, P.ov] + list(dirs):
        if not os.path.isdir(top):
            continue
        for r, ds, fs in os.walk(top):
            ds[:] = sorted(d for d in ds if d != ".git" and not os.path.islink(os.path.join(r, d)))
            for n in sorted(fs):
                p = os.path.join(r, n)
                try:
                    if os.path.islink(p) or not os.path.isfile(p) or os.path.getsize(p) > (16 << 20):
                        continue
                    with open(p, "rb") as f:
                        data = f.read()
                except OSError:
                    continue
                if b"define" in data:
                    found |= {m.decode() for m in pat.findall(data)}
                if found >= want:
                    return found
    return found


# --------------------------------------------------------------------------
# the tokens of Q (I3) and the definitions (I4)

PP_TOKEN = re.compile(r"""
 (?P<ws>[ \t\r\f\v]+|\\\n)
|(?P<nl>\n)
|(?P<bc>/\*.*?(?:\*/|\Z))
|(?P<lc>//(?:[^\n\\]|\\.)*)
|(?P<str>(?:u8|u|U|L)?"(?:[^"\\\n]|\\.)*"?)
|(?P<chr>(?:u8|u|U|L)?'(?:[^'\\\n]|\\.)*'?)
|(?P<num>\.?[0-9](?:[eEpP][+-]|[0-9A-Za-z_.]|'(?=[0-9A-Za-z_]))*)
|(?P<id>[A-Za-z_$][A-Za-z0-9_$]*)
|(?P<punct>%:%:|\.\.\.|<<=|>>=|->|\+\+|--|<<|>>|<=|>=|==|!=|&&|\|\||\*=|/=|%=|\+=|-=|&=|\^=|\|=|\#\#|<:|:>|<%|%>|%:|::|[][(){}.&*+\-~!/%<>^|?:;=,\#])
|(?P<other>.)
""", re.S | re.X)
PP_DIRECTIVE = re.compile(r"#(?:[^\n\\]|\\.)*", re.S)
CODE_KINDS = frozenset(("str", "chr", "num", "id", "punct", "other"))


def pp_tokens(text):
    """[(start, end, token)] of the code of a text, by preprocessing tokens:
    comments are not code, and a line whose first non-blank character is
    `#` (a line marker, a #pragma) is not code."""
    out, pos, bol, n = [], 0, True, len(text)
    while pos < n:
        if bol and text[pos] == "#":
            m = PP_DIRECTIVE.match(text, pos)
            pos = m.end()
            bol = False
            continue
        m = PP_TOKEN.match(text, pos)
        kind = m.lastgroup
        if kind == "nl":
            bol = True
        elif kind != "ws":
            bol = False
            if kind in CODE_KINDS:
                out.append((m.start(), m.end(), m.group(0)))
        pos = m.end()
    return out


ATTRS = ("__attribute__", "__attribute", "__declspec")


def matches(toks):
    """{index of an opening ( or {: index of its closing one}."""
    out, stacks = {}, {"(": [], "{": []}
    close = {")": "(", "}": "{"}
    for i, (_, _, t) in enumerate(toks):
        if t in stacks:
            stacks[t].append(i)
        elif t in close and stacks[close[t]]:
            out[stacks[close[t]].pop()] = i
    return out


def definitions(toks, fn, match=None):
    """[(index of the name, index of `{`, index of `}`)] of the definitions
    of fn by the rule of C-V11: the name at brace depth 0, one parenthesis
    group, then possibly __attribute__((…)), then `{` to the matching `}`."""
    match = matches(toks) if match is None else match
    out, depth = [], 0
    for i, (_, _, t) in enumerate(toks):
        if t == "{":
            depth += 1
        elif t == "}":
            depth -= 1
        if t != fn or depth != 0 or i + 1 >= len(toks) or toks[i + 1][2] != "(":
            continue
        j = match.get(i + 1)
        if j is None:
            continue
        j += 1
        while j + 1 < len(toks) and toks[j][2] in ATTRS and toks[j + 1][2] == "(" and (j + 1) in match:
            j = match[j + 1] + 1
        if j < len(toks) and toks[j][2] == "{" and j in match:
            out.append((i, j, match[j]))
    return out


def occurrences(toks, lo, hi, anchor):
    """The token indices where the anchor's tokens occur, consecutive,
    strictly inside the body (lo, hi)."""
    m = len(anchor)
    return [s for s in range(lo + 1, hi - m + 1) if toks[s][2] == anchor[0]
            and all(toks[s + x][2] == anchor[x] for x in range(1, m))]


MARKER = re.compile(r"[ \t]*#[ \t]*(?:line[ \t]+)?([0-9]+)[ \t]+(\"(?:[^\"\\\n]|\\.)*\")([ \t0-9]*)")


def marker_after(text, off, markers):
    """The line marker that the inserted text of a multi-line annotation
    ends with, for an insertion at `off` (the applier's reading: the line
    markers are the directive lines of the tokenizer)."""
    import bisect
    k = bisect.bisect_right([p for p, _, _, _ in markers], off) - 1
    if k < 0:
        raise Refused(f"no line marker before the offset {off} of Q")
    start, line, fname, flags = markers[k]
    nl = text.index("\n", start)
    lno = line + text.count("\n", nl + 1, off)
    keep = "".join(f" {f}" for f in flags.split() if f in ("3", "4"))
    return f"# {lno} {fname}{keep}"


def line_markers(text):
    out, pos, bol, n = [], 0, True, len(text)
    while pos < n:
        if bol and text[pos] == "#":
            m = PP_DIRECTIVE.match(text, pos)
            mm = MARKER.fullmatch(m.group(0))
            if mm:
                out.append((pos, int(mm.group(1)), mm.group(2), mm.group(3)))
            pos = m.end()
            bol = False
            continue
        m = PP_TOKEN.match(text, pos)
        bol = m.lastgroup == "nl" or (bol and m.lastgroup == "ws")
        pos = m.end()
    return out


def inserted_text(text, off, ann, markers):
    """§3.1: a one-line annotation and one space; a multi-line one, a
    newline, the line marker of the insertion point, and a newline."""
    if "\n" not in ann:
        return ann + " "
    return ann + "\n" + marker_after(text, off, markers) + "\n"


# --------------------------------------------------------------------------
# the applier (I1 to I4, I6, I7, the asm anchor)

def apply(Q, blocks, shown):
    """(R, [(offset, block index, text)]) of Q with the insertions."""
    toks = pp_tokens(Q)
    match = matches(toks)
    markers = line_markers(Q)
    ins = []
    for bi, b in enumerate(blocks):
        defs = definitions(toks, b.function, match)
        if len(defs) != 1:
            raise Refused(f"{shown}:{b.line}: I4: Q holds {len(defs)} definitions of {b.function}, not one")
        _, lo, hi = defs[0]
        occ = occurrences(toks, lo, hi, b.tokens)
        if len(occ) != b.n:
            raise Refused(f"{shown}:{b.line}: I3/I4: the anchor occurs {len(occ)} times in the code of the body of "
                          f"{b.function} in Q, not {b.n}")
        chosen = occ if b.k == "*" else [occ[b.k - 1]]
        for s in chosen:
            if b.after:
                off = toks[s + len(b.tokens) - 1][1]
                if Q[off:off + 1] == "/":
                    raise Refused(f"{shown}:{b.line}: at=after: the character of Q after the anchor is `/`")
            else:
                off = toks[s][0]
            ins.append((off, bi, inserted_text(Q, off, b.text, markers)))
    offs = [o for o, _, _ in ins]
    if len(set(offs)) != len(offs):
        raise Refused(f"{shown}: I6: two insertions share an offset of Q")
    ins.sort()
    if [bi for _, bi, _ in ins] != sorted(bi for _, bi, _ in ins):
        raise Refused(f"{shown}: I6: in the order of Q, the insertions do not come from the blocks in the order "
                      "of the file")
    parts, last = [], 0
    for off, _, t in ins:
        parts.append(Q[last:off])
        parts.append(t)
        last = off
    parts.append(Q[last:])
    return "".join(parts), ins


# --------------------------------------------------------------------------
# the checker (I5): a routine of its own, from Q, R and the insertion file
# only. It does not search for anchors: it walks Q and R together.

CK_MARKER = re.compile(r"(?m)^[ \t]*#[ \t]*(?:line[ \t]+)?([0-9]+)[ \t]+(\"(?:[^\"\\\n]|\\.)*\")([ \t0-9]*)$")
CK_WORD = re.compile(r"[A-Za-z0-9_$]")


def ck_marker(Q, off):
    """The line marker the checker expects after a multi-line annotation at
    offset `off` of Q, computed again from the text of Q."""
    last = None
    for m in CK_MARKER.finditer(Q, 0, off):
        if m.end() < off:
            last = m
    if last is None:
        return None
    lno = int(last.group(1)) + Q.count("\n", last.end() + 1, off)
    keep = "".join(f" {f}" for f in last.group(3).split() if f in ("3", "4"))
    return f"# {lno} {last.group(2)}{keep}"


def ck_anchor_forward(Q, i, anchor):
    """Q from offset i starts with the anchor: its characters in order, the
    first at i, white space of Q allowed between two of them; where the
    anchor has white space between two characters of words, Q has some too;
    and no word of Q goes on before or past it. It reads characters, not
    tokens: the byte equality of the walk is what binds R to Q."""
    a = anchor.strip()
    if not a or (i > 0 and CK_WORD.match(Q[i - 1]) and CK_WORD.match(a[0])):
        return False
    j, k, last = i, 0, None
    while k < len(a):
        ws = False
        while k < len(a) and a[k].isspace():
            k += 1
            ws = True
        j0 = j
        if last is not None:
            while j < len(Q) and Q[j] in " \t\n":
                j += 1
        if ws and j == j0 and CK_WORD.match(last) and CK_WORD.match(a[k]):
            return False
        if j >= len(Q) or Q[j] != a[k]:
            return False
        last = a[k]
        j += 1
        k += 1
    return not (j < len(Q) and CK_WORD.match(Q[j]) and CK_WORD.match(a[-1]))


def ck_anchor_backward(Q, i, anchor):
    """Q before offset i ends with the anchor: the rule above, read from
    the end, on a window of Q."""
    lo = max(0, i - 2 * len(anchor) - 65536)
    rq = Q[lo:i][::-1]
    ra = anchor.strip()[::-1]
    if i < len(Q) and ra and CK_WORD.match(Q[i]) and CK_WORD.match(ra[0]):
        return False
    return ck_anchor_forward(rq, 0, ra)


def check(Q, R, blocks, recorded, shown):
    """None, or why R is not Q with exactly the inserted texts, byte for
    byte, at the insertion points the blocks expect, in the file's order."""
    expected = []
    for b in blocks:
        expected += [b] * (b.n if b.k == "*" else 1)
    i = j = e = 0
    nq, nr = len(Q), len(R)
    while True:
        while i < nq and j < nr:
            step = 4096
            if Q[i:i + step] == R[j:j + step]:
                i += step
                j += step
                continue
            while i < nq and j < nr and Q[i] == R[j]:
                i += 1
                j += 1
            break
        if i >= nq and j >= nr:
            break
        if i < nq and j < nr and Q[i] == R[j]:
            continue
        if e >= len(expected):
            return f"R differs from Q at byte {i} of Q, byte {j} of R, past the last insertion"
        b = expected[e]
        if "\n" in b.text:
            mk = ck_marker(Q, i)
            if mk is None:
                return f"no line marker before byte {i} of Q"
            text = b.text + "\n" + mk + "\n"
        else:
            text = b.text + " "
        if R[j:j + len(text)] != text:
            return (f"R differs from Q at byte {i} of Q, byte {j} of R: not the inserted text of the block of "
                    f"{shown}:{b.line}")
        ok = ck_anchor_backward(Q, i, b.anchor) if b.after else ck_anchor_forward(Q, i, b.anchor)
        if not ok:
            return (f"the insertion at byte {i} of Q, byte {j} of R, is not {'after' if b.after else 'before'} the "
                    f"anchor of the block of {shown}:{b.line}")
        j += len(text)
        e += 1
    if e != len(expected):
        return f"R holds {e} insertions, the insertion file {len(expected)}"
    if e != recorded:
        return f"R holds {e} insertions, the applier recorded {recorded}"
    return None


# --------------------------------------------------------------------------
# the canonical form, <log>.ins.c

def canon_digest(text, view):
    """§2: every line whose first non-blank character is `#` removed, the
    view's root replaced by `$VIEW`."""
    keep = [l for l in text.split("\n") if not l.lstrip(" \t\r\f\v").startswith("#")]
    return sha256_bytes("\n".join(keep).replace(view, "$VIEW").encode("latin-1"))


def ins_c(R, blocks):
    """For each function a block names, its text in R by the rule of I4
    (from the end of the previous top-level `;` or `}`), line markers
    removed, after `// function <name>`."""
    toks = pp_tokens(R)
    match = matches(toks)
    out, seen = [], []
    for b in blocks:
        if b.function in seen:
            continue
        seen.append(b.function)
        defs = definitions(toks, b.function, match)
        if len(defs) != 1:
            raise Refused(f"R holds {len(defs)} definitions of {b.function}, not one")
        name, _, close = defs[0]
        depth, start = 0, 0
        for x in range(name):
            t = toks[x][2]
            depth += t == "{"
            depth -= t == "}"
            if depth == 0 and t in (";", "}"):
                start = toks[x][1]
        text = R[start:toks[close][1]]
        lines = [l for l in text.split("\n") if not l.lstrip(" \t").startswith("#")]
        out.append(f"// function {b.function}\n" + "\n".join(lines).strip("\n") + "\n")
    return "".join(out)


# --------------------------------------------------------------------------
# the commands

def r_path(work, unit):
    return os.path.join(work, "r", os.path.splitext(unit)[0] + ".i")


def build_all(P, unit, ins_path, shown, work, read=True):
    """The view, Q and R of a unit with an insertion file: (view, Q, R,
    blocks, insertions, ins-sha256, row, frama-c)."""
    row = P.row(unit, read=read)
    for d in row["dirs"]:
        if not os.path.isdir(d):
            raise NoContext(f"the include directory {d} of the row of {unit} does not exist")
    fc = resolve_framac()
    blocks, ins_sha = parse_ins(ins_path, shown)
    missing = sorted({b.macro for b in blocks} - macros_defined(P, {b.macro for b in blocks}, row["dirs"]))
    if missing:
        raise Refused(f"{shown}: I7: no file of source_dir, of the overlay or of the include path defines the "
                      f"macro {missing[0]}")
    view = build_view(P, work)
    unquoted_path("view", view)
    Q = obtain_q(P, fc, row, view, unit, work)
    R, ins = apply(Q, blocks, shown)
    why = check(Q, R, blocks, len(ins), shown)
    if why:
        raise Refused(f"I5: {why}")
    return view, Q, R, blocks, ins, ins_sha, row, fc


def parse_opts(args, spec):
    """{option: value} of `--name value` and `--flag` options."""
    out, rest = {}, []
    i = 0
    while i < len(args):
        a = args[i]
        if a in spec:
            if spec[a]:
                if i + 1 >= len(args):
                    raise SystemExit(usage())
                out[a] = args[i + 1]
                i += 2
            else:
                out[a] = True
                i += 1
        else:
            rest.append(a)
            i += 1
    return out, rest


def usage():
    say("usage: run PREFIX UNIT --log LOG [--work DIR] [--keep] -- OPTIONS... | check PREFIX UNIT R [--work DIR] | "
        "build PREFIX UNIT --insertions FILE --out DIR [--work DIR] | digest PREFIX UNIT [--work DIR] | lint PREFIX")
    return 2


def cleanup(work, keep):
    if keep:
        say(f"kept {work}")
    else:
        shutil.rmtree(work, ignore_errors=True)


def record_has_wp(log):
    if not os.path.isfile(log):
        return False
    with open(log, encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("frama-c-run: "):
                try:
                    v = json.loads(line[len("frama-c-run: "):])
                except ValueError:
                    return True
                if not isinstance(v, list) or "-wp" in v:
                    return True
    return False


def cmd_run(P, args):
    if "--" not in args:
        raise SystemExit(usage())
    k = args.index("--")
    head, analysis = args[:k], args[k + 1:]
    o, rest = parse_opts(head, {"--log": True, "--work": True, "--keep": False})
    if len(rest) != 1 or "--log" not in o:
        raise SystemExit(usage())
    unit = P.unit(rest[0])
    log = o["--log"]
    logabs = os.path.normpath(log if os.path.isabs(log) else os.path.join(P.root, log))
    if not inside(os.path.realpath(os.path.dirname(logabs)), P.root):
        raise Refused(f"the log {log} is not under the project root")
    logabs = os.path.join(os.path.realpath(os.path.dirname(logabs)), os.path.basename(logabs))
    unquoted_path("log", logabs)
    if inside(logabs, P.src):
        raise Refused(f"the log {log} is under source_dir: run writes nothing into the tree under evaluation")
    # The analysis options are closed: exact names, values of their kind.
    ctx = {"root": P.root, "ov_rel": P.ov_rel, "provers": P.provers() if any(
        a.startswith("-wp-prover") for a in analysis) else [], "loads": P.loads}
    norm = []
    for a in analysis:
        why, el = rr_option(a, P.opts, ctx)
        if why:
            raise Refused(f"the analysis option {why}")
        norm.append(el)
    names = [a.partition("=")[0] for a in norm]
    wp = "-wp" in names
    if wp and "-wp-rte" not in names:
        raise Refused("-wp without -wp-rte: every banked record that runs WP adds the run-time-error goals")
    if wp and record_has_wp(logabs):
        raise Refused(f"the log {log} already holds a record that runs WP: one log has one report, so each WP call "
                      "writes its own log")
    loads = []
    for a in norm:
        name, _, val = a.partition("=")
        if P.opts["option"][name][0] == "load":
            rel = os.path.relpath(val, P.root)
            try:
                got = rr_sha256_path(val)
            except (OSError, ValueError) as e:
                raise Refused(f"{a}: {e}")
            want = P.loads[rel][0]
            if got != want:
                raise Refused(f"{rel} has the sha256 {got}, not the {want} of cc-run-options.txt: an edited copy "
                              "cannot bank")
            loads.append((rel, want))
    ins_path = P.ins_file(unit)
    # The files beside the log come from this run only: the print, the
    # text of the insertions and the WP report are removed before anything
    # else is written (the report also when this call does not run WP: a
    # report left by an earlier run would sit beside a record that did not
    # write it), and again if Frama-C fails.
    outputs = [logabs + ".print.c", logabs + ".ins.c", os.path.splitext(logabs)[0] + ".wp.json"]
    for out_path in outputs:
        if os.path.isdir(out_path) and not os.path.islink(out_path):
            raise Refused(f"{os.path.relpath(out_path, P.root)} is a directory: run writes a file there")
    for out_path in outputs:
        if os.path.lexists(out_path):
            os.unlink(out_path)
    work = make_work(P, o.get("--work"))
    try:
        if ins_path:
            shown = f"{P.ov_rel}/insertions/{unit}.ins"
            view, Q, R, blocks, ins, ins_sha, row, fc = build_all(P, unit, ins_path, shown, work)
            rp = r_path(work, unit)
            write_latin1(rp, R)
            source = rp
            q_canon, r_canon = canon_digest(Q, view), canon_digest(R, view)
            src_sha = r_canon
            insc = ins_c(R, blocks)
            write_latin1(logabs + ".ins.c", insc)
        else:
            row = P.row(unit)
            fc = resolve_framac()
            view = build_view(P, work)
            unquoted_path("view", view)
            source = os.path.join(view, unit)
            src_sha = canon_digest(read_latin1(source), view)
            # Q of a unit without an insertion file: read for its line
            # markers only (the files the preprocessor read).
            Q = obtain_q(P, fc, row, view, unit, work, strict=False)
        reads = q_reads(P, Q, view, row_forced(row, view, P.root), work)
        emb = embed_lines([os.path.join(view, os.path.relpath(x, P.src)) if inside(x, P.src) else x for x in reads],
                          pp_trigraphs(row))
        if emb:
            raise Refused(f"{emb[0]} holds an #embed: GCC names no file an #embed opens in its line markers, so "
                          "what the run read could not be checked; a banked run refuses it")
        loads = row["loads"] + loads
        gcc = resolve_gcc(fc)
        lines = [f"cc-unit: unit={unit} root={P.root} view={view} src-sha256={src_sha} "
                 f"frama-c={fc}:{sha256_file(fc)} gcc={gcc + ':' + sha256_file(gcc) if gcc else '-:-'} "
                 f"fc-patches={fc_stamp(P, fc, work)}"]
        if ins_path:
            lines.append(f"i-overlay: unit={unit} ins-sha256={ins_sha} insertions={len(ins)} q-canon={q_canon} "
                         f"r-canon={r_canon} ins-c={canon_digest(insc, view)} reads={reads_digest(reads)} "
                         f"r={source}")
        for path, hexd in loads:
            lines.append(f"cc-load: {path} sha256={hexd}")
        lines.append("cc-read: " + json.dumps(reads))
        setby = ["-wp-cache=none"]
        if wp:
            setby.append(f"-wp-report-json={os.path.splitext(logabs)[0]}.wp.json")
        setby += ["-print", f"-ocode={logabs}.print.c"]
        argv = [fc] + [rr_subst(a, view, P.root) for a in row["args"]] + norm + setby + [source]
        lines.append("frama-c-run: " + json.dumps(argv))
        os.makedirs(os.path.dirname(logabs), exist_ok=True)
        with open(logabs, "a", encoding="utf-8") as f:
            f.write("".join(l + "\n" for l in lines))
        tmp = tempfile.mkdtemp(prefix="tmp.", dir=work)
        rc, out = run_framac(P, fc, argv, work, tmp)
        with open(logabs, "ab") as f:
            f.write(out)
        if rc != 0:
            for out_path in outputs:
                if os.path.lexists(out_path):
                    os.unlink(out_path)
            say(f"frama-c exited {rc}; the record and the output are in {log}, and no print, insertion text or "
                "report is left beside it")
            return rc
        # The print and the WP report are bound to the record by their
        # digests: C-V13, C-V14 and C-V15 read them as the run's outputs,
        # and the gate reads the report, only when the last record of the
        # log is followed by this line and the files have these bytes (`-`:
        # the run wrote no such file; no report without -wp).
        pr = logabs + ".print.c"
        got = sha256_file(pr) if os.path.isfile(pr) and not os.path.islink(pr) else "-"
        wj = os.path.splitext(logabs)[0] + ".wp.json"
        wgot = sha256_file(wj) if wp and os.path.isfile(wj) and not os.path.islink(wj) else "-"
        with open(logabs, "a", encoding="utf-8") as f:
            f.write(f"cc-out: print-sha256={got} wp-json-sha256={wgot}\n")
        say(f"frama-c exited {rc}; the record and the output are in {log}")
        return rc
    except BaseException:
        for out_path in outputs:
            if os.path.lexists(out_path):
                os.unlink(out_path)
        raise
    finally:
        cleanup(work, o.get("--keep"))


def cmd_check(P, args):
    o, rest = parse_opts(args, {"--work": True})
    if len(rest) != 2:
        raise SystemExit(usage())
    unit, given = P.unit(rest[0]), rest[1]
    ins_path = P.ins_file(unit)
    if not ins_path:
        raise Refused(f"the unit {unit} has no insertion file")
    shown = f"{P.ov_rel}/insertions/{unit}.ins"
    work = make_work(P, o.get("--work"))
    try:
        row = P.row(unit)
        for d in row["dirs"]:
            if not os.path.isdir(d):
                raise NoContext(f"the include directory {d} of the row of {unit} does not exist")
        fc = resolve_framac()
        blocks, _ = parse_ins(ins_path, shown)
        view = build_view(P, work)
        Q = obtain_q(P, fc, row, view, unit, work)
        _, ins = apply(Q, blocks, shown)
        R = read_latin1(given)
        # Each run builds its own view, whose path R's line markers hold:
        # the view of the given R, named by its first marker (the unit in
        # the view), is read as the view of today's Q.
        m = MARKER.match(R)
        if m:
            name = m.group(2)[1:-1]
            if name.endswith("/" + unit) and name[:-len(unit) - 1] != view:
                R = R.replace('"' + name[:-len(unit) - 1] + "/", '"' + view + "/")
        why = check(Q, R, blocks, len(ins), shown)
        if why:
            raise Refused(f"I5: {why}")
        print(f"check: PASS {unit}: {given} is Q with {len(ins)} insertion{'' if len(ins) == 1 else 's'}")
        return 0
    finally:
        cleanup(work, False)


def cmd_build(P, args):
    o, rest = parse_opts(args, {"--insertions": True, "--out": True, "--work": True})
    if len(rest) != 1 or "--insertions" not in o or "--out" not in o:
        raise SystemExit(usage())
    unit = P.unit(rest[0])
    probes = os.path.join(P.ov, "probes")
    f = os.path.realpath(os.path.join(P.root, o["--insertions"]))
    out = os.path.realpath(os.path.join(P.root, o["--out"]))
    if not inside(f, probes) or f == probes or not inside(out, probes):
        raise Refused(f"a probe's insertion file and its output are under {P.ov_rel}/probes/")
    if not os.path.isfile(f):
        raise Refused(f"{o['--insertions']} is not a file")
    work = make_work(P, o.get("--work"))
    try:
        view, Q, R, blocks, ins, ins_sha, _, _ = build_all(P, unit, f, os.path.relpath(f, P.root), work)
        rp = os.path.join(out, os.path.splitext(unit)[0] + ".i")
        write_latin1(rp, R)
        print(f"probe: unit={unit} ins-sha256={ins_sha} insertions={len(ins)} q-canon={canon_digest(Q, view)} "
              f"r-canon={canon_digest(R, view)} r={os.path.relpath(rp, P.root)} (no record)")
        return 0
    finally:
        cleanup(work, False)


def cmd_digest(P, args):
    o, rest = parse_opts(args, {"--work": True})
    if len(rest) != 1:
        raise SystemExit(usage())
    unit = P.unit(rest[0])
    ins_path = P.ins_file(unit)
    if not ins_path:
        raise Refused(f"the unit {unit} has no insertion file")
    work = make_work(P, o.get("--work"))
    try:
        view, Q, R, blocks, ins, ins_sha, row, _ = build_all(P, unit, ins_path,
                                                             f"{P.ov_rel}/insertions/{unit}.ins", work)
        reads = q_reads(P, Q, view, row_forced(row, view, P.root), work)
        print(f"i-overlay: unit={unit} ins-sha256={ins_sha} insertions={len(ins)} q-canon={canon_digest(Q, view)} "
              f"r-canon={canon_digest(R, view)} ins-c={canon_digest(ins_c(R, blocks), view)} "
              f"reads={reads_digest(reads)}")
        return 0
    finally:
        cleanup(work, False)


def cmd_lint(P, args):
    """What the gate checks without a compiler; INFO and `insertion` lines on
    stdout, every refusal on stderr."""
    if args not in ([], ["--read-pins"]):
        raise SystemExit(usage())
    # The gate that rebuilds passes --read-pins: the digest of each pinned
    # force-included file is then read here, for every unit, with or
    # without an insertion file. `--no-rebuild` runs where the records are
    # and a pinned header of the build tree may be absent: it is not read.
    read = args == ["--read-pins"]
    fails, infos = [], []
    probs, rows = P.rows()
    fails += probs
    pprobs, pins = P.pins()
    fails += pprobs
    outside = {}
    for unit in sorted(rows):
        try:
            row = P.row(unit, read=read)
        except Refused as e:
            fails.append(str(e))
            continue
        except NoContext:
            continue
        infos += row["infos"]
        for d in row["dirs"]:
            real = os.path.realpath(d)
            if not inside(real, P.src) and not inside(real, P.ov):
                outside.setdefault(d, set()).add(unit)
    for d in sorted(outside):
        n = len(outside[d])
        infos.append(f"INFO pp-args: include path {d} ({n} unit{'' if n == 1 else 's'})")
    for path, hexd, _ in pins:
        infos.append(f"INFO pp-args: pinned force-include {path} sha256 {hexd}")
    lines = []
    idir = os.path.join(P.ov, "insertions")
    if os.path.lexists(idir):
        if os.path.islink(idir) or not os.path.isdir(idir):
            fails.append(f"{P.ov_rel}/insertions: not a directory")
        else:
            files = []
            for r, ds, fs in os.walk(idir):
                for n in ds + fs:
                    p = os.path.join(r, n)
                    if os.path.islink(p):
                        fails.append(f"{os.path.relpath(p, P.root)}: a symbolic link; insertions/ holds insertion "
                                     "files only")
                    elif n in fs and not os.path.isfile(p):
                        fails.append(f"{os.path.relpath(p, P.root)}: not a regular file")
                files += [os.path.join(r, n) for n in fs if os.path.isfile(os.path.join(r, n))
                          and not os.path.islink(os.path.join(r, n))]
            for p in sorted(files, key=lambda s: s.encode("utf-8", "surrogateescape")):
                rel = os.path.relpath(p, idir)
                shown = os.path.relpath(p, P.root)
                try:
                    if not rel.endswith(".ins"):
                        raise Refused(f"{shown}: not an insertion file (its name is <unit>.ins)")
                    unit = P.unit(rel[:-4])
                    blocks, _ = parse_ins(p, shown)
                    try:
                        row = P.row(unit, read=read)
                        dirs, ctxok = row["dirs"], all(os.path.isdir(d) for d in row["dirs"])
                    except NoContext:
                        dirs, ctxok = [], False
                    missing = sorted({b.macro for b in blocks} - macros_defined(P, {b.macro for b in blocks}, dirs))
                    if missing:
                        raise Refused(f"{shown}: I7: no file of source_dir, of the overlay or of the include path "
                                      f"defines the macro {missing[0]}")
                    try:
                        resolve_framac()
                    except NoContext:
                        ctxok = False
                    lines.append(f"insertion {unit} {sum(b.count() for b in blocks)} "
                                 f"{'context' if ctxok else 'no-context'}")
                except Refused as e:
                    fails.append(str(e))
    for l in infos + lines:
        print(l)
    for f in fails:
        say(f)
    return 1 if fails else 0


def main():
    cmd, prefix, rest = ARGV[0], ARGV[1], ARGV[2:]
    try:
        P = Project(prefix)
        return {"run": cmd_run, "check": cmd_check, "build": cmd_build, "digest": cmd_digest,
                "lint": cmd_lint}[cmd](P, rest)
    except Refused as e:
        say(str(e))
        return 1
    except NoContext as e:
        say(str(e))
        return 3


sys.exit(main())
PYINS
