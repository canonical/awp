#!/usr/bin/env bash
# framac-dialect.sh — the C dialect of the build, per translation unit
# (design/build-dialect.md; the formats are in
# config/skills/model-acsl-monitoring/references/overlay-ledgers.md, *The
# dialect of the build*, and the table in
# config/skills/frama-c-launch/references/dialect-flags.tsv).
#
#   bin/framac-dialect.sh [--db FILE] [--base NAME|PATH [--proxy]] [--src DIR] PREFIX
#        copy the entries of the scope of the compilation database FILE into
#        PREFIX-acsl/dialect-db.json (FILE once; later runs read the copy),
#        the base machdep into PREFIX-acsl/machdep/base.yaml (--base once;
#        --proxy when it is a proxy for another architecture), and, when the
#        probe record exists, write PREFIX-acsl/dialect.tsv, the machdeps
#        PREFIX-acsl/machdep/<digest>.yaml and the -machdep, -enums and -std of
#        each row of PREFIX-acsl/pp-args.tsv
#   bin/framac-dialect.sh --probe [--check] [--answers FILE] PREFIX
#        run the unit's own compiler (stage 1: what it says; stage 2: the
#        generated machdep checked) and write PREFIX-acsl/dialect-probe.tsv,
#        then the record; --check compares with the committed files and
#        writes nothing; --answers reads the compiler's answers from a JSON
#        file instead of running it (the level-1 tests)
#   bin/framac-dialect.sh --wraps PREFIX UNIT FUNCTION REPORT
#        the lines of FUNCTION in PREFIX-acsl/dialect-wraps.tsv, from the WP
#        report of its ISO-mode log
#   bin/framac-dialect.sh --split-db FILE N
#        the first N entries of a compilation database, `file<TAB>words`, the
#        -I/-D/-U/-include/-isystem words of each, shell-quoted (the parse
#        oracle of bin/framac-onboard.sh)
#
# Run from the project root. PREFIX names PREFIX-cc7/toe.json (source_dir,
# scope_dir, overlay_dir) when it exists; --src gives source_dir otherwise
# (the /rmf, /fips and /ebios drivers). Exit: 0 pass; 1 the build is
# ambiguous, a unit fails the probe, or --check differs; 2 usage or a file
# that cannot be read.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
HERE=$(cd "$(dirname "$0")" && pwd)
exec "$PY" - "$HERE" "$@" <<'PYDIALECT'
import hashlib, json, os, re, shlex, shutil, subprocess, sys, tempfile

# --- dialect_rules: the same text in framac-dialect.sh and cc-lint.sh (a test compares them)
# The dialect of a unit (design/build-dialect.md §3.3 to §3.5): the table of
# flags, the classification of every argument of a compile command, the
# effective setting of each family, the dialect record, the generated
# machdep and its digest, the parsing options they give. framac-dialect.sh
# writes them; C-V16 of cc-lint.sh recomputes them from the copy of the
# database, the table, the probe record and the base machdep.
DL_TABLE = "config/skills/frama-c-launch/references/dialect-flags.tsv"
DL_TABLE_HEADER = ["flag", "arity", "family", "class", "setting", "frama_c", "exact", "note"]
DL_RECORD_HEADER = ["unit", "family", "setting", "class", "flags", "frama_c", "exact", "note"]
DL_PROBE_HEADER = ["unit", "compiler", "version", "byte_order", "char", "enum_size", "std", "optimize", "probe"]
DL_CLASSES = ("preprocess", "neutral", "machine", "machine-unmapped", "defines", "defines-unmapped", "language",
              "unknown")
DL_FAMILIES = ("overflow", "pointer-overflow", "char", "enums", "wchar", "target", "std")
DL_WRAPPERS = ("ccache", "distcc", "sccache")
# Options of GCC and Clang that take the next argument, for an argument in
# no row of the table: the pair is one `unknown` row (§3.3).
DL_TAKES_ARG = frozenset(("-x", "-Xclang", "-Xpreprocessor", "-Xassembler", "-Xlinker", "-aux-info", "-include-pch",
                          "-iprefix", "-iwithprefix", "-iwithprefixbefore", "-isysroot", "-imultilib", "-imultiarch",
                          "-arch", "-specs", "-wrapper", "-T", "-u", "-z", "-e", "-L", "-B", "-G", "-A",
                          "-dumpbase", "-dumpdir", "--sysroot", "--include", "--define-macro", "--undefine-macro",
                          "--include-directory", "--output"))
# The compilers whose reading of the wrapping flags was checked
# (dialect-flags.md, *Checked compilers*): name -> (from, to); None is open.
# A `wrap` setting under another compiler or version is `unknown`.
DL_WRAP_CHECKED = {"gcc": ((8, 0), None), "clang": ((21, 1), (21, 1))}
# The language standards (§3.5): canonical spelling, Frama-C's -std, exact.
DL_STD_ALIAS = {"c1x": "c11", "gnu1x": "gnu11", "c9x": "c99", "gnu9x": "gnu99", "iso9899:1990": "c90",
                "iso9899:199409": "c90", "iso9899:1999": "c99", "iso9899:199x": "c99", "iso9899:2011": "c11",
                "iso9899:2017": "c17", "iso9899:2018": "c18", "iso9899:2024": "c23"}
DL_STD_FC = {}
for _p in ("c", "gnu"):
    for _v, _fc, _ex in (("89", "c11", "approx"), ("90", "c11", "approx"), ("99", "c11", "approx"),
                         ("11", "c11", "yes"), ("17", "c17", "yes"), ("18", "c17", "yes"),
                         ("23", "c23", "yes"), ("2x", "c23", "yes")):
        DL_STD_FC[_p + _v] = (_fc, _ex)
DL_STD_NOTE = ("before C99 an integer constant too large for long has another type, and gnu89 gives extern inline "
               "its GNU meaning")
# The fields the probe compares (§3.5), in this order.
DL_PROBE_FIELDS = ("sizeof_short", "sizeof_int", "sizeof_long", "sizeof_longlong", "sizeof_ptr", "alignof_short",
                   "alignof_int", "alignof_long", "alignof_longlong", "alignof_ptr", "alignof_double",
                   "sizeof_longdouble", "alignof_longdouble", "little_endian", "char_is_unsigned", "enum_size",
                   "sizeof_wchar", "wchar_is_unsigned")
DL_DIGEST_RE = re.compile(r"[0-9a-f]{12}\.yaml")


def dl_read_tsv(path, header):
    """(rows as lists, problems) of a TSV file with this header."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        return [], [f"{path} cannot be read: {e}"]
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0].split("\t") != header:
        return [], [f"{path}: the header is not {chr(9).join(header)!r}"]
    rows, probs = [], []
    for n, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) != len(header):
            probs.append(f"{path}:{n}: not {len(header)} cells")
            continue
        rows.append(cells)
    return rows, probs


def dl_table(path=DL_TABLE):
    """(table, problems): table {"exact": {spelling: [row dict]}, "prefix":
    [(prefix, [row dict])]}, the rows of one spelling one per family. A
    spelling that ends in `=` or `…` is a prefix."""
    rows, probs = dl_read_tsv(path, DL_TABLE_HEADER)
    exact, prefix, keys = {}, {}, set()
    for cells in rows:
        r = dict(zip(DL_TABLE_HEADER, cells))
        k = (r["flag"], r["family"])
        if k in keys:
            probs.append(f"{path}: the key ({r['flag']}, {r['family']}) is in two rows")
        keys.add(k)
        if r["class"] not in DL_CLASSES or r["class"] == "unknown":
            probs.append(f"{path}: {r['flag']}: the class {r['class']!r} is not a class of a row")
        if r["family"] != "-" and r["family"] not in DL_FAMILIES:
            probs.append(f"{path}: {r['flag']}: the family {r['family']!r} is not a family")
        if r["arity"] not in ("0", "1"):
            probs.append(f"{path}: {r['flag']}: the arity {r['arity']!r} is not 0 or 1")
        f = r["flag"]
        if f.endswith("…"):
            prefix.setdefault(f[:-1], []).append(r)
        elif f.endswith("=") and len(f) > 1:
            prefix.setdefault(f, []).append(r)
        else:
            exact.setdefault(f, []).append(r)
    return {"exact": exact, "prefix": sorted(prefix.items(), key=lambda x: -len(x[0]))}, probs


def dl_lookup(table, arg):
    """(rows, exact) of an argument: the rows of its spelling, else of the
    longest prefix whose rest is not empty (for a `…` prefix) and holds no
    comma unless the prefix does; ([], False) when no row names it."""
    if arg in table["exact"]:
        return table["exact"][arg], True
    for p, rows in table["prefix"]:
        if arg.startswith(p):
            rest = arg[len(p):]
            if not p.endswith("=") and not rest:
                continue
            if "," in rest and "," not in p:
                continue
            return rows, False
    return [], False


def dl_args(entry):
    """(compiler word, arguments) of a recorded entry: the first argument is
    the compiler (a wrapper ccache, distcc or sccache is skipped); the
    source file of the entry is left out, once."""
    args = list(entry.get("arguments") or [])
    while args and os.path.basename(args[0]) in DL_WRAPPERS:
        args = args[1:]
    if not args:
        return "", []
    cc, rest = args[0], args[1:]
    d, f = entry.get("directory", ""), entry.get("file", "")
    want = os.path.normpath(os.path.join(d, f))
    for i, a in enumerate(rest):
        if not a.startswith("-") and os.path.normpath(os.path.join(d, a)) == want:
            return cc, rest[:i] + rest[i + 1:]
    return cc, rest


def dl_items(args, table):
    """[(words, rows)] of an argument list: each argument with the next one
    when its row (or, in no row, DL_TAKES_ARG) says it takes one; rows None
    for an unread response file, [] for an argument in no row."""
    out, i = [], 0
    while i < len(args):
        a = args[i]
        if a.startswith("@"):
            out.append(([a], None))
            i += 1
            continue
        rows, ex = dl_lookup(table, a)
        take = (rows and ex and rows[0]["arity"] == "1") or (not rows and a in DL_TAKES_ARG)
        words = args[i:i + 2] if take else [a]
        out.append((words, rows))
        i += len(words)
    return out


def dl_version(v):
    m = re.fullmatch(r"(\d+)\.(\d+)", v or "")
    return (int(m.group(1)), int(m.group(2))) if m else None


def dl_base_info(text):
    """{name, proxy, char_is_unsigned} of base.yaml: its first line is
    `# awp-base: <name> native|proxy`."""
    first = text.split("\n", 1)[0]
    m = re.fullmatch(r"# awp-base: (\S+) (native|proxy)", first)
    cu = re.search(r"(?m)^char_is_unsigned: (true|false)\s*$", text)
    return {"name": m.group(1) if m else None, "proxy": bool(m and m.group(2) == "proxy"),
            "char_is_unsigned": cu.group(1) == "true" if cu else None, "ok": bool(m and cu)}


def dl_std(value):
    """(canonical spelling, Frama-C -std, exact) of a -std= value, or None."""
    v = DL_STD_ALIAS.get(value, value)
    if v in DL_STD_FC:
        return (v,) + DL_STD_FC[v]
    return None


def dl_unit_rows(unit, entry, table, probe, base):
    """The rows of `unit` in dialect.tsv (lists of DL_RECORD_HEADER cells),
    from its recorded entry, the table, its probe row (a dict of
    DL_PROBE_HEADER) and the base machdep (dl_base_info)."""
    cc, args = dl_args(entry)
    items = dl_items(args, table)
    fam, flagrows, unread = {f: [] for f in DL_FAMILIES}, [], False
    for words, rows in items:
        text = " ".join(words)
        if rows is None:
            unread = True
            flagrows.append([unit, "flag", text, "unknown", text, "-", "-", "an unread response file"])
            continue
        if not rows:
            flagrows.append([unit, "flag", text, "unknown", text, "-", "-", "in no row of the table"])
            continue
        for r in rows:
            if r["family"] != "-":
                fam[r["family"]].append((text, r))
            elif r["class"] not in ("preprocess", "neutral"):
                flagrows.append([unit, "flag", text, r["class"], text, r["frama_c"], r["exact"], r["note"]])
    comp = probe.get("compiler", "other") if probe else "other"
    ver = probe.get("version", "-") if probe else "-"
    out = [[unit, "compiler", f"{comp} {ver}", "-", "-", "-", "-", "-"]]
    for f in DL_FAMILIES:
        got = fam[f]
        flags = " ".join(t for t, _ in got) or "-"
        if f == "overflow":
            if not got and not unread:
                continue
            setting, note, last, why = "iso", "-", None, []
            ws = [(t, r) for t, r in got if r["setting"] in ("wrap", "iso")]
            if ws:
                last = ws[-1]
                setting = last[1]["setting"]
            has_wrap = any(r["setting"] == "wrap" for _, r in got)
            has_trap = any(r["setting"] in ("trap", "notrap") for _, r in got)
            if not has_wrap:
                traps = [r["setting"] for _, r in got if r["setting"] in ("trap", "notrap")]
                if traps and traps[-1] == "trap":
                    setting = "trap"
            elif has_trap:
                setting, why = "unknown", ["a wrap spelling and -ftrapv or -fno-trapv: GCC and Clang read the mix "
                                           "differently"]
            if setting == "wrap":
                v = dl_version(ver)
                chk = DL_WRAP_CHECKED.get(comp)
                if comp not in DL_WRAP_CHECKED:
                    why.append(f"the compiler is {comp}, whose reading of the flag was not checked")
                elif v is None or v < chk[0] or (chk[1] is not None and v > chk[1]):
                    why.append(f"{comp} {ver} is not a checked version of dialect-flags.md")
                if comp == "gcc" and v is not None and v < (8, 0) and last[0] == "-fno-strict-overflow":
                    why.append("before GCC 8 -fno-strict-overflow does not mean -fwrapv")
                if why:
                    setting = "unknown"
            if unread:
                setting = "unknown"
                why.append("an argument is an unread response file")
            if setting == "unknown":
                note = "; ".join(why) + ": ISO mode only"
            fc = "opt:-no-warn-signed-overflow" if setting == "wrap" else "-"
            if setting == "wrap":
                note = last[1]["note"]
            out.append([unit, f, setting, "defines", flags, fc, "yes" if setting != "unknown" else "-", note])
        elif f == "target":
            if not got and not base["proxy"]:
                continue
            note, exact = got[-1][1]["note"] if got else "-", "yes"
            if base["proxy"]:
                exact = "approx"
                note = (f"proxy {base['name']}; not compared: floating-point formats, custom defines, max_align_t")
            out.append([unit, f, flags, "machine", flags, "-", exact, note])
        elif f == "std":
            if got:
                raw = got[-1][0][len("-std="):]
                note = "-"
            elif probe and not probe.get("probe", "").startswith("error"):
                raw, note = probe.get("std", "-"), "compiler default"
            else:
                raw, note = "-", "-"
            s = dl_std(raw)
            if s is None:
                out.append([unit, f, raw, "unknown", flags, "-", "-", "a standard with no Frama-C mapping (§3.5)"])
            else:
                canon, fc, ex = s
                if ex == "approx":
                    note = DL_STD_NOTE if note == "-" else f"{note}; {DL_STD_NOTE}"
                out.append([unit, f, canon, "language", flags, f"-std={fc}", ex, note])
        elif f in ("char", "enums"):
            if got:
                r = got[-1][1]
                out.append([unit, f, r["setting"], r["class"], flags, r["frama_c"], r["exact"], r["note"]])
                continue
            if not probe or probe.get("probe", "").startswith("error"):
                continue
            if f == "char" and probe.get("char") in ("signed", "unsigned") and base["char_is_unsigned"] is not None \
                    and (probe["char"] == "unsigned") != base["char_is_unsigned"]:
                v = "true" if probe["char"] == "unsigned" else "false"
                out.append([unit, f, probe["char"], "machine", "-", f"field:char_is_unsigned={v}", "yes",
                            "target default"])
            if f == "enums" and probe.get("enum_size") != "4":
                if probe.get("enum_size") == "1":
                    out.append([unit, f, "short", "machine", "-", "opt:-enums=gcc-short-enums", "yes",
                                "target default"])
                else:
                    out.append([unit, f, f"size {probe.get('enum_size', '-')}", "machine-unmapped", "-", "-", "-",
                                "target default: an enumeration layout Frama-C cannot express; the unit is carved out"])
        else:
            if got:
                r = got[-1][1]
                out.append([unit, f, r["setting"], r["class"], flags, r["frama_c"], r["exact"], r["note"]])
    seen = set()
    for r in flagrows:
        if r[2] not in seen:
            seen.add(r[2])
            out.append(r)
    return out


def dl_edits(rows):
    """[(kind, name, value)] of the machdep edits of a unit's rows: the
    `field:` and `def:` items of the frama_c cell of its machine rows."""
    out = []
    for r in rows:
        if r[3] != "machine" or r[5] == "-":
            continue
        for item in r[5].split("; "):
            k, _, kv = item.partition(":")
            name, _, val = kv.partition("=")
            if k in ("field", "def"):
                out.append((k, name, val))
    return out


def dl_machdep(base_text, edits):
    """The machdep text: the base with exactly these fields and custom
    defines set (a `def:` value written single-quoted), nothing else changed."""
    lines = base_text.split("\n")
    for kind, name, val in edits:
        if kind == "field":
            pat, new = re.compile(r"%s:( .*)?$" % re.escape(name)), f"{name}: {val}"
        else:
            pat, new = re.compile(r"    %s:( .*)?$" % re.escape(name)), "    %s: '%s'" % (name, val.replace("'", "''"))
        for i, l in enumerate(lines):
            if pat.fullmatch(l):
                lines[i] = new
                break
        else:
            if kind == "field":
                at = len(lines) - 1 if lines and lines[-1] == "" else len(lines)
                lines.insert(at, new)
            else:
                at = next((i + 1 for i, l in enumerate(lines) if l == "custom_defs:"), None)
                if at is None:
                    lines[len(lines) - 1 if lines and lines[-1] == "" else len(lines):0] = ["custom_defs:", new]
                else:
                    lines.insert(at, new)
    return "\n".join(lines)


def dl_machdep_digest(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:12]


def dl_unit_options(rows, ov_rel, digest):
    """The parsing options of a unit's record (§3.5): {machdep, enums, std,
    cpp_std} as pp-args.tsv holds them (one element each; enums None when
    the record has no short enumerations; cpp_std the -std= word last in
    -cpp-extra-args)."""
    enums = any(r[1] == "enums" and r[2] == "short" for r in rows)
    std = next((r for r in rows if r[1] == "std" and r[3] == "language"), None)
    return {"machdep": f"-machdep=${{ROOT}}/{ov_rel}/machdep/{digest}.yaml",
            "enums": "-enums=gcc-short-enums" if enums else None,
            "std": std[5] if std else None, "cpp_std": f"-std={std[2]}" if std else None}


def dl_compute(db, table, probes, base_text, ov_rel):
    """(record rows, {digest: machdep text}, {unit: (rows, digest, options)},
    problems) of a recorded database (a list of entries with `unit`)."""
    base = dl_base_info(base_text)
    probs = [] if base["ok"] else ["base.yaml does not start with `# awp-base: <name> native|proxy` or has no "
                                   "char_is_unsigned"]
    allrows, machdeps, units = [], {}, {}
    bdig = dl_machdep_digest(base_text)
    machdeps[bdig] = base_text
    for e in db:
        u = e.get("unit")
        if not isinstance(u, str) or not isinstance(e.get("arguments"), list):
            probs.append("an entry of dialect-db.json has no unit or no arguments list")
            continue
        rows = dl_unit_rows(u, e, table, probes.get(u), base)
        edits = dl_edits(rows)
        text = dl_machdep(base_text, edits) if edits else base_text
        dg = dl_machdep_digest(text)
        machdeps[dg] = text
        units[u] = (rows, dg, dl_unit_options(rows, ov_rel, dg))
        allrows += rows
    return allrows, machdeps, units, probs


def dl_record_text(rows):
    return "\t".join(DL_RECORD_HEADER) + "\n" + "".join("\t".join(r) + "\n" for r in rows)


def dl_wrap_lines(report, unit, fn):
    """The lines of dialect-wraps.tsv of one function (§3.9): the records
    of a WP report (a JSON list) whose function is fn, whose property holds
    rte_signed_overflow and that did not pass."""
    out = []
    for g in report if isinstance(report, list) else []:
        if not isinstance(g, dict) or g.get("function") != fn:
            continue
        if "rte_signed_overflow" not in str(g.get("property", "")) or g.get("passed") is not False:
            continue
        out.append([unit, fn, str(g.get("goal", "")), str(g.get("line", "")), str(g.get("verdict", ""))])
    return sorted(out, key=lambda x: (x[2], x[3]))
# --- end of dialect_rules


HERE = sys.argv[1]
ARGV = sys.argv[2:]


def die(msg, code=2):
    print(f"framac-dialect: {msg}", file=sys.stderr)
    sys.exit(code)


def usage():
    die("usage: bin/framac-dialect.sh [--db FILE] [--base NAME|PATH [--proxy]] [--src DIR] PREFIX | "
        "--probe [--check] [--answers FILE] PREFIX | --wraps PREFIX UNIT FUNCTION REPORT | --split-db FILE N")


def read_text(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def write_text(p, text):
    os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(text)


def load_db(path):
    try:
        data = json.loads(read_text(path))
    except (OSError, ValueError) as e:
        die(f"{path} cannot be read: {e}")
    if not isinstance(data, list) or not all(isinstance(e, dict) for e in data):
        die(f"{path} is not a JSON list of entries")
    return data


def entry_args(e):
    """The arguments of a database entry: `arguments`, or `command` split
    by the POSIX shell word rules."""
    if isinstance(e.get("arguments"), list):
        return [str(a) for a in e["arguments"]]
    if isinstance(e.get("command"), str):
        try:
            return shlex.split(e["command"], posix=True)
        except ValueError as ex:
            die(f"the command of {e.get('file')} cannot be split: {ex}")
    die(f"the entry of {e.get('file')} has neither arguments nor command")


def expand(args, directory, depth=0):
    """Each @<file> argument replaced by the words of that file (relative to
    the entry's directory, split by the same rules, recursively); kept as
    written when it cannot be read."""
    out = []
    for a in args:
        if a.startswith("@") and len(a) > 1 and depth < 16:
            p = os.path.join(directory, a[1:])
            try:
                words = shlex.split(read_text(p), posix=True)
            except (OSError, UnicodeDecodeError, ValueError):
                out.append(a)
                continue
            out += expand(words, os.path.dirname(p) or directory, depth + 1)
        else:
            out.append(a)
    return out


class Project:
    def __init__(self, prefix, src=None):
        self.prefix = prefix
        toe = {}
        tp = f"{prefix}-cc7/toe.json"
        if os.path.isfile(tp):
            try:
                toe = json.loads(read_text(tp))
            except ValueError as e:
                die(f"{tp}: {e}")
        self.src = src or toe.get("source_dir")
        self.scope = toe.get("scope_dir") or "."
        self.ov = os.path.normpath(toe.get("overlay_dir") or f"{prefix}-acsl")
        self.db_path = os.path.join(self.ov, "dialect-db.json")
        self.rec_path = os.path.join(self.ov, "dialect.tsv")
        self.probe_path = os.path.join(self.ov, "dialect-probe.tsv")
        self.mdir = os.path.join(self.ov, "machdep")
        self.base_path = os.path.join(self.mdir, "base.yaml")

    def table(self):
        t, probs = dl_table()
        if probs:
            die("; ".join(probs[:3]))
        return t

    def probes(self):
        if not os.path.isfile(self.probe_path):
            return None
        rows, probs = dl_read_tsv(self.probe_path, DL_PROBE_HEADER)
        if probs:
            die("; ".join(probs[:3]))
        return {r[0]: dict(zip(DL_PROBE_HEADER, r)) for r in rows}

    def db(self):
        if not os.path.isfile(self.db_path):
            die(f"no recorded database {self.db_path}: run bin/framac-dialect.sh --db FILE PREFIX")
        return load_db(self.db_path)

    def base(self):
        if not os.path.isfile(self.base_path):
            die(f"no base machdep {self.base_path}: run bin/framac-dialect.sh --base NAME PREFIX")
        return read_text(self.base_path)


def unit_of(e, src):
    """The unit of an entry, relative to source_dir, or None outside it."""
    f = os.path.join(e.get("directory", ""), e.get("file", ""))
    rs = os.path.realpath(src)
    rf = os.path.realpath(f) if os.path.isabs(f) else os.path.realpath(os.path.join(rs, f))
    if rf != rs and not rf.startswith(rs + os.sep):
        return None
    return os.path.relpath(rf, rs)


def record_db(pj, dbfile):
    """dialect-db.json from a compilation database: the entries of the
    scope, split, response files expanded, one per file (§3.1)."""
    if not pj.src or not os.path.isdir(pj.src):
        die("no source_dir: give --src DIR or run with PREFIX-cc7/toe.json")
    table = pj.table()
    probes = pj.probes() or {}
    base_text = pj.base() if os.path.isfile(pj.base_path) else "# awp-base: none native\nchar_is_unsigned: false\n"
    base = dl_base_info(base_text)
    scope = os.path.normpath(pj.scope)
    kept, first, rc = {}, {}, 0
    for e in load_db(dbfile):
        u = unit_of(e, pj.src)
        if u is None or (scope != "." and not (u == scope or u.startswith(scope + "/"))):
            continue
        d = str(e.get("directory", ""))
        ent = {"directory": d, "file": str(e.get("file", "")), "arguments": expand(entry_args(e), d), "unit": u}
        rows = dl_unit_rows(u, ent, table, probes.get(u), base)
        if u in kept:
            a = {tuple(r[1:]) for r in first[u]}
            b = {tuple(r[1:]) for r in rows}
            if a != b:
                ra = sorted(a - b)
                rb = sorted(b - a)
                print(f"dialect: {u}: two entries of the database differ: "
                      f"{' '.join(ra[0][:2]) if ra else '-'} | {' '.join(rb[0][:2]) if rb else '-'} "
                      "(the build is ambiguous; Gate B_launch fails for the unit)")
                rc = 1
            continue
        kept[u], first[u] = ent, rows
    out = [kept[u] for u in sorted(kept)]
    write_text(pj.db_path, json.dumps(out, indent=1, sort_keys=True) + "\n")
    with open(dbfile, "rb") as f:
        hexd = hashlib.sha256(f.read()).hexdigest()
    print(f"dialect-db: {os.path.abspath(dbfile)} sha256 {hexd} ({len(out)} units)")
    return rc


def record_base(pj, base, proxy):
    if "/" in base or base.endswith(".yaml"):
        path = base
        name = os.path.splitext(os.path.basename(base))[0]
        name = name[len("machdep_"):] if name.startswith("machdep_") else name
    else:
        name = base
        try:
            share = subprocess.run(["frama-c", "-print-share-path"], capture_output=True, text=True).stdout.strip()
        except OSError:
            share = ""
        if not share:
            die(f"--base {name}: frama-c -print-share-path gives nothing; give the machdep file's path")
        path = os.path.join(share, "machdeps", f"machdep_{name}.yaml")
    try:
        text = read_text(path)
    except OSError as e:
        die(f"--base: {e}")
    if text.startswith("# awp-base: "):
        text = text.split("\n", 1)[1] if "\n" in text else ""
    write_text(pj.base_path, f"# awp-base: {name} {'proxy' if proxy else 'native'}\n" + text)


def update_pp_args(pj, units):
    """The -machdep, -enums and -std elements of each row of pp-args.tsv,
    and the -std= word last in its -cpp-extra-args (§3.5)."""
    p = os.path.join(pj.ov, "pp-args.tsv")
    if not os.path.isfile(p):
        return
    lines = read_text(p).split("\n")
    out, seen = [lines[0]], set()
    for line in lines[1:]:
        if not line:
            continue
        u, _, raw = line.partition("\t")
        if u not in units:
            out.append(line)
            continue
        seen.add(u)
        try:
            args = json.loads(raw)
        except ValueError:
            out.append(line)
            continue
        _, _, o = units[u]
        new = []
        for a in args:
            name = a.partition("=")[0]
            if name in ("-machdep", "-enums", "-std", "-c11"):
                continue
            if name == "-cpp-extra-args" and o["cpp_std"]:
                val = re.sub(r"(^|\s)-std=\S+", "", a.partition("=")[2]).strip()
                a = f"-cpp-extra-args={val + ' ' if val else ''}{o['cpp_std']}"
            new.append(a)
        if o["cpp_std"] and not any(a.startswith("-cpp-extra-args=") for a in new):
            new.append(f"-cpp-extra-args={o['cpp_std']}")
        new.append(o["machdep"])
        if o["enums"]:
            new.append(o["enums"])
        if o["std"]:
            new.append(o["std"])
        out.append(f"{u}\t{json.dumps(new)}")
    write_text(p, "\n".join(out) + "\n")
    for u in sorted(set(units) - seen):
        print(f"dialect: {u}: no row in {p} (the prober writes it; its -machdep is {units[u][2]['machdep']})")


def write_record(pj, quiet=False):
    """dialect.tsv, the machdeps and the pp-args.tsv options, from the copy.
    Returns (exit status, units)."""
    probes = pj.probes()
    if probes is None:
        print(f"dialect: no probe record {pj.probe_path} yet: run bin/framac-dialect.sh --probe {pj.prefix} where "
              "the build's compiler exists")
        return 0, None
    rows, machdeps, units, probs = dl_compute(pj.db(), pj.table(), probes, pj.base(), pj.ov)
    if probs:
        die("; ".join(probs))
    write_text(pj.rec_path, dl_record_text(rows))
    want = {f"{d}.yaml" for d in machdeps}
    for n in os.listdir(pj.mdir):
        if DL_DIGEST_RE.fullmatch(n) and n not in want:
            os.unlink(os.path.join(pj.mdir, n))
    for d, text in machdeps.items():
        write_text(os.path.join(pj.mdir, f"{d}.yaml"), text)
    update_pp_args(pj, units)
    if not quiet:
        report(pj, rows, units, probes)
    return 0, units


def report(pj, rows, units, probes):
    """The lines of the onboarding package's *Dialect* item (§3.10)."""
    cls = {}
    for r in rows:
        if r[1] == "compiler":
            continue
        cls.setdefault(r[3], set()).add(r[4] if r[4] != "-" else r[2])
    for r in rows:
        u = r[0]
        if r[3] == "unknown":
            flag = r[4] if r[4] != "-" else ("the compiler's default standard" if r[1] == "std" else r[2])
            print(f"WARN dialect: {u}: unknown {flag}: The proof of `{u}` does not cover the effect of `{flag}` "
                  "on the meaning of the code.")
        elif r[3] == "machine-unmapped":
            print(f"dialect: {u}: carved out ({r[4] if r[4] != '-' else r[2]}: {r[7]})")
        elif r[3] == "defines-unmapped":
            print(f"dialect: {u}: defines-unmapped {r[4] if r[4] != '-' else r[2]} ({r[7]})")
        elif r[6] == "approx":
            print(f"dialect: {u}: {r[1]} {r[2]} approx ({r[7]})")
    print(f"dialect: {len(units)} units, {len({o[1] for o in units.values()})} machdeps; "
          f"{len(cls.get('unknown', ()))} unknown, {len(cls.get('machine-unmapped', ()))} carved-out flags")


# --- the probe (§3.2)

PROBE_DROP0 = ("-c", "-MD", "-MMD", "-MP", "-M", "-MM", "-MG", "-E", "-S", "-fsyntax-only")
PROBE_DROP1 = ("-o", "-MF", "-MT", "-MQ")


def probe_args(entry):
    """(compiler, arguments) of the probe: the entry's arguments without the
    source file, -c, -o <file> and the -M* dependency options."""
    args = list(entry["arguments"])
    while args and os.path.basename(args[0]) in DL_WRAPPERS:
        args = args[1:]
    cc, rest = dl_args({"arguments": args, "directory": entry["directory"], "file": entry["file"]})
    out, i = [], 0
    while i < len(rest):
        a = rest[i]
        if a in PROBE_DROP1:
            i += 2
            continue
        if a in PROBE_DROP0 or a.startswith(("-Wp,-MD,", "-Wp,-MMD,", "-MF", "-MT", "-MQ")) and a not in PROBE_DROP1:
            i += 1
            continue
        out.append(a)
        i += 1
    return cc, out


class RealCompiler:
    """The unit's own compiler, run in the entry's directory."""

    def __init__(self, entry):
        self.dir = entry["directory"] or "."
        self.cc, self.args = probe_args(entry)
        self.file = entry["file"]
        self.work = tempfile.mkdtemp(prefix="framac-dialect-")

    def close(self):
        shutil.rmtree(self.work, ignore_errors=True)

    def run(self, extra, src_text=None, name="probe.c"):
        p = os.path.join(self.work, name)
        if src_text is not None:
            write_text(p, src_text)
        cmd = [self.cc] + self.args + extra + ([p] if src_text is not None else [])
        try:
            r = subprocess.run(cmd, cwd=self.dir, capture_output=True, text=True, errors="replace")
        except OSError as e:
            return 127, "", str(e)
        return r.returncode, r.stdout, r.stderr

    def macros(self):
        rc, out, err = self.run(["-dM", "-E"], "")
        if rc != 0:
            return None, (err.strip().split("\n") or ["-"])[0]
        m = {}
        for l in out.split("\n"):
            w = l.split(None, 2)
            if len(w) >= 2 and w[0] == "#define":
                m[w[1]] = w[2] if len(w) > 2 else ""
        return m, None

    def ok(self, text):
        rc, _, err = self.run(["-fsyntax-only"], text)
        return rc == 0, err

    def unit_text(self):
        rc, out, err = self.run(["-E", self.file], None)
        return out if rc == 0 else None


class AnswerCompiler:
    """The compiler's answers from a fixture (the level-1 tests):
    {"macros": {...}, "enum_ok": [n...], "control": "" or a message,
    "optimize": bool, "fields": {field: value}, "error": "" or a message}."""

    def __init__(self, ans):
        self.a = ans

    def close(self):
        pass

    def macros(self):
        if "macros_error" in self.a:
            return None, self.a["macros_error"]
        return dict(self.a.get("macros", {})), None


def enum_typedef(n):
    return f"__extension__ typedef char probe_enum[(sizeof(enum {{ E1 = 1 }}) == {n}) ? 1 : -1];\n"


CONTROL = "__extension__ typedef char probe_ok[1];\n"
OPT_RE = re.compile(r"#\s*pragma\s+(GCC\s+optimize|GCC\s+push_options|clang\s+optimize)\b")
STR_RE = re.compile(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'')


def optimize_mark(text):
    """yes when the preprocessed unit, outside string literals, holds an
    optimize pragma or an optimize attribute."""
    t = STR_RE.sub('""', text)
    if OPT_RE.search(t):
        return True
    for m in re.finditer(r"__attribute__\s*\(\(", t):
        depth, i = 2, m.end()
        while i < len(t) and depth:
            depth += {"(": 1, ")": -1}.get(t[i], 0)
            i += 1
        if re.search(r"\b(__optimize__|optimize)\s*\(", t[m.end():i]):
            return True
    return False


def stage1(comp):
    """The stage-1 values of DL_PROBE_HEADER (but unit and probe) and an
    error (or None)."""
    m, err = comp.macros()
    if m is None:
        return None, f"error {err}"
    if "__clang__" in m:
        name, ver = "clang", f"{m.get('__clang_major__', '?')}.{m.get('__clang_minor__', '?')}"
    elif "__GNUC__" in m:
        name, ver = "gcc", f"{m.get('__GNUC__', '?')}.{m.get('__GNUC_MINOR__', '?')}"
    else:
        name, ver = "other", "-"
    bo = {"__ORDER_LITTLE_ENDIAN__": "little", "__ORDER_BIG_ENDIAN__": "big"}.get(m.get("__BYTE_ORDER__", ""), "-")
    ch = "unsigned" if "__CHAR_UNSIGNED__" in m else "signed"
    sv = m.get("__STDC_VERSION__", "").rstrip("L")
    year = {"201112": "11", "201710": "17", "202311": "23", "202000": "23", "199901": "99", "199409": "89",
            "": "89"}.get(sv)
    std = (("c" if "__STRICT_ANSI__" in m else "gnu") + year) if year else "-"
    v = {"compiler": name, "version": ver, "byte_order": bo, "char": ch, "std": std}
    if isinstance(comp, AnswerCompiler):
        if comp.a.get("control"):
            return v, f"error {comp.a['control']}"
        ok = comp.a.get("enum_ok", [4])
        v["enum_size"] = str(ok[0]) if len(ok) == 1 else "-"
        v["optimize"] = "yes" if comp.a.get("optimize") else "no"
        return v, None
    good, err = comp.ok(CONTROL)
    if not good:
        return v, f"error {first_line(err)}"
    sizes = [n for n in (1, 2, 4) if comp.ok(enum_typedef(n))[0]]
    v["enum_size"] = str(sizes[0]) if len(sizes) == 1 else "-"
    text = comp.unit_text()
    v["optimize"] = "yes" if text is None or optimize_mark(text) else "no"
    return v, None


def first_line(err):
    for l in (err or "").split("\n"):
        if l.strip():
            return l.strip().replace("\t", " ")[:200]
    return "-"


def ctype_size(t, md):
    """(size, unsigned) of a machdep type name such as `unsigned short`."""
    words = t.split()
    uns = "unsigned" in words
    w = [x for x in words if x not in ("unsigned", "signed", "int")] or ["int"]
    key = {"char": "1", "short": "sizeof_short", "long": "sizeof_long", "int": "sizeof_int"}.get(" ".join(w))
    if " ".join(w) == "long long":
        key = "sizeof_longlong"
    if key == "1":
        return 1, uns
    return (int(md[key]) if key and str(md.get(key, "")).isdigit() else None), uns


def machdep_values(text, enums_short):
    """The expected value of each DL_PROBE_FIELDS field under a machdep."""
    md = {}
    for l in text.split("\n"):
        m = re.fullmatch(r"([a-z_]+): (.*)", l)
        if m:
            md[m.group(1)] = m.group(2).strip().strip("'")
    exp = {}
    for f in DL_PROBE_FIELDS[:13]:
        exp[f] = int(md[f]) if md.get(f, "").isdigit() else None
    exp["little_endian"] = 1 if md.get("little_endian") == "true" else 0
    exp["char_is_unsigned"] = 1 if md.get("char_is_unsigned") == "true" else 0
    exp["enum_size"] = 1 if enums_short else 4
    size, uns = ctype_size(md.get("wchar_t", "int"), md)
    exp["sizeof_wchar"], exp["wchar_is_unsigned"] = size, 1 if uns else 0
    return exp


PROBE_EXPR = {
    "sizeof_short": "sizeof(short)", "sizeof_int": "sizeof(int)", "sizeof_long": "sizeof(long)",
    "sizeof_longlong": "sizeof(long long)", "sizeof_ptr": "sizeof(void *)",
    "sizeof_longdouble": "sizeof(long double)",
    "alignof_short": "__builtin_offsetof(struct probe_a_short, m)",
    "alignof_int": "__builtin_offsetof(struct probe_a_int, m)",
    "alignof_long": "__builtin_offsetof(struct probe_a_long, m)",
    "alignof_longlong": "__builtin_offsetof(struct probe_a_longlong, m)",
    "alignof_ptr": "__builtin_offsetof(struct probe_a_ptr, m)",
    "alignof_double": "__builtin_offsetof(struct probe_a_double, m)",
    "alignof_longdouble": "__builtin_offsetof(struct probe_a_longdouble, m)",
    "little_endian": "(__BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__)",
    "char_is_unsigned": "((char)-1 > 0)",
    "enum_size": "sizeof(enum { E1 = 1 })",
    "sizeof_wchar": "sizeof(__WCHAR_TYPE__)",
    "wchar_is_unsigned": "((__WCHAR_TYPE__)-1 > 0)",
}
PROBE_STRUCTS = "".join(
    f"__extension__ struct probe_a_{n} {{ char c; {t} m; }};\n"
    for n, t in (("short", "short"), ("int", "int"), ("long", "long"), ("longlong", "long long"),
                 ("ptr", "void *"), ("double", "double"), ("longdouble", "long double")))


def probe_file(checks):
    """A probe file: the structures, then one negative-size array typedef
    per (name, expression, value)."""
    return PROBE_STRUCTS + "".join(
        f"__extension__ typedef char {n}[({e} == {v}) ? 1 : -1];\n" for n, e, v in checks)


def stage2(comp, exp):
    """(failed [(field, machdep value, compiler value)], error or None)."""
    if isinstance(comp, AnswerCompiler):
        if comp.a.get("error"):
            return [], f"error {comp.a['error']}"
        got = comp.a.get("fields", {})
        return [(f, exp[f], got[f]) for f in DL_PROBE_FIELDS if f in got and got[f] != exp[f]], None
    checks = [(f"probe_{f}", PROBE_EXPR[f], exp[f] if exp[f] is not None else -1) for f in DL_PROBE_FIELDS]
    good, err = comp.ok(probe_file(checks))
    if good:
        return [], None
    bad = [f for f in DL_PROBE_FIELDS if re.search(r"\bprobe_%s\b" % f, err)]
    if not bad:
        return [], f"error {first_line(err)}"
    cand = [(f"probe_v_{f}_{v}", PROBE_EXPR[f], v) for f in bad for v in (0, 1, 2, 4, 8, 10, 12, 16)]
    _, err2 = comp.ok(probe_file(cand))
    out = []
    for f in bad:
        vals = [v for v in (0, 1, 2, 4, 8, 10, 12, 16) if not re.search(r"\bprobe_v_%s_%d\b" % (f, v), err2)]
        out.append((f, exp[f], vals[0] if len(vals) == 1 else "?"))
    return out, None


def probe(pj, check, answers):
    db = pj.db()
    ans = None
    if answers:
        try:
            ans = json.loads(read_text(answers))
        except (OSError, ValueError) as e:
            die(f"--answers {answers}: {e}")
    rows, cache, comps = {}, {}, {}
    for e in db:
        u = e["unit"]
        if ans is not None:
            comp = AnswerCompiler(ans.get(u, {}))
        else:
            comp = RealCompiler(e)
        comps[u] = comp
        key = json.dumps([e["directory"], e["arguments"]]) if ans is None else u
        if key not in cache:
            cache[key] = stage1(comp)
        v, err = cache[key]
        if v is None:
            v = {"compiler": "other", "version": "-", "byte_order": "-", "char": "signed", "std": "-"}
        v = dict(v)
        v.setdefault("enum_size", "-")
        v.setdefault("optimize", "yes")
        v["unit"] = u
        v["probe"] = err or "pending"
        rows[u] = v
    # The record and the machdeps are computed from stage 1 (§3.2).
    base_text = pj.base()
    _, machdeps, units, probs = dl_compute(db, pj.table(), rows, base_text, pj.ov)
    if probs:
        die("; ".join(probs))
    rc = 0
    for e in db:
        u = e["unit"]
        r = rows[u]
        if r["probe"] != "pending":
            continue
        urows, dg, opts = units[u]
        if any(x[1] == "enums" and x[3] == "machine-unmapped" for x in urows):
            r["probe"] = "fail enum_size"
            continue
        exp = machdep_values(machdeps[dg], opts["enums"] is not None)
        failed, err = stage2(comps[u], exp)
        r["probe"] = err or ("fail " + " ".join(f for f, _, _ in failed) if failed else "pass")
        for f, a, b in failed:
            print(f"dialect: {u}: probe fails {f} (machdep {a}, compiler {b})")
    for c in comps.values():
        c.close()
    for u in sorted(rows):
        r = rows[u]
        if r["probe"].startswith("error"):
            print(f"dialect: {u}: probe {r['probe']}")
            rc = 1
        elif r["probe"].startswith("fail"):
            if r["probe"] == "fail enum_size":
                print(f"dialect: {u}: probe fails enum_size (machdep -, compiler {r['enum_size']}: an enumeration "
                      "layout Frama-C cannot express)")
            rc = 1
    text = "\t".join(DL_PROBE_HEADER) + "\n" + "".join(
        "\t".join(rows[u][k] for k in DL_PROBE_HEADER) + "\n" for u in sorted(rows))
    if check:
        try:
            old = read_text(pj.probe_path)
        except OSError:
            old = None
        if old != text:
            print(f"dialect: {pj.probe_path} differs from what the probe gives now")
            return 1
        print(f"dialect: {pj.probe_path} is what the probe gives now")
        return rc
    write_text(pj.probe_path, text)
    r2, _ = write_record(pj)
    return rc or r2


def wraps(pj, unit, fn, rep):
    try:
        report_data = json.loads(read_text(rep))
    except (OSError, ValueError) as e:
        die(f"{rep}: {e}")
    lines = dl_wrap_lines(report_data, unit, fn)
    p = os.path.join(pj.ov, "dialect-wraps.tsv")
    head = ["unit", "function", "goal", "line", "verdict"]
    old = []
    if os.path.isfile(p):
        old, probs = dl_read_tsv(p, head)
        if probs:
            die("; ".join(probs))
    keep = [r for r in old if (r[0], r[1]) != (unit, fn)]
    allr = sorted(keep + lines, key=lambda r: (r[0], r[1], r[2], r[3]))
    write_text(p, "\t".join(head) + "\n" + "".join("\t".join(r) + "\n" for r in allr))
    print(f"dialect-wraps: {unit} {fn}: {len(lines)} operations")
    return 0


def split_db(path, n):
    data = load_db(path)
    keep2 = ("-I", "-D", "-U", "-include", "-isystem")
    for e in data[:n]:
        args = entry_args(e)
        words, i = [], 0
        while i < len(args):
            a = args[i]
            if a in keep2 and i + 1 < len(args):
                words += [a, args[i + 1]]
                i += 2
                continue
            if a.startswith(("-I", "-D", "-U")) and len(a) > 2:
                words.append(a)
            i += 1
        print(f"{e.get('file', '')}\t{' '.join(shlex.quote(w) for w in words)}")
    return 0


def main():
    a = list(ARGV)
    if not a:
        usage()
    if a[0] == "--split-db":
        if len(a) != 3 or not a[2].isdigit():
            usage()
        sys.exit(split_db(a[1], int(a[2])))
    if a[0] == "--wraps":
        if len(a) != 5:
            usage()
        sys.exit(wraps(Project(a[1]), a[2], a[3], a[4]))
    if a[0] == "--probe":
        a.pop(0)
        check, answers = False, None
        while a and a[0].startswith("--"):
            if a[0] == "--check":
                check = True
                a.pop(0)
            elif a[0] == "--answers" and len(a) > 1:
                answers = a[1]
                del a[:2]
            else:
                usage()
        if len(a) != 1:
            usage()
        sys.exit(probe(Project(a[0]), check, answers))
    db = base = src = None
    proxy = False
    while a and a[0].startswith("--"):
        if a[0] in ("--db", "--base", "--src") and len(a) > 1:
            if a[0] == "--db":
                db = a[1]
            elif a[0] == "--base":
                base = a[1]
            else:
                src = a[1]
            del a[:2]
        elif a[0] == "--proxy":
            proxy = True
            a.pop(0)
        else:
            usage()
    if len(a) != 1 or (proxy and not base):
        usage()
    pj = Project(a[0], src)
    os.makedirs(pj.mdir, exist_ok=True)
    if base:
        record_base(pj, base, proxy)
    rc = record_db(pj, db) if db else 0
    r2, _ = write_record(pj)
    sys.exit(rc or r2)


main()
PYDIALECT
