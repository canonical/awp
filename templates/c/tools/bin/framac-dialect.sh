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
#   bin/framac-dialect.sh --probe [--check] [--compiler NAME=PATH]... [--answers FILE] PREFIX
#        run the unit's own compiler on the build's exact command (the
#        recorded words, response files unexpanded, in the entry's
#        directory, without its output options and its source): stage 1,
#        what it says (-dM -E, -Q --help=common or -###, -E of the unit);
#        stage 2, the record and the generated machdep checked against it;
#        write PREFIX-acsl/dialect-probe.tsv (bound by the compiler's path,
#        the digest of its --version and a digest per row), then the
#        record. Any difference is `probe fails <field>`. The probe runs in
#        the build's environment and refuses one that sets a variable that
#        changes the compiler (CCC_OVERRIDE_OPTIONS, CPATH, ...). Each
#        command runs with the file system read-only but for a scratch
#        directory (bwrap, where it works), and a write into the entry's
#        directory fails the probe. A compiler the database names without a
#        path is given by --compiler, never found on PATH. --check prints the
#        compiler it runs, refuses a committed row whose path is not that
#        one, compares with the committed file and writes nothing; --answers reads the compiler's
#        answers from a JSON file (the level-1 tests: AWP_DIALECT_FIXTURE=1)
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
DL_PROBE_HEADER = ["unit", "compiler", "version", "path", "id", "byte_order", "char", "enum_size", "std", "overflow",
                   "optimize", "probe", "digest"]
DL_CLASSES = ("preprocess", "neutral", "machine", "machine-unmapped", "defines", "defines-unmapped", "language",
              "unknown")
DL_FAMILIES = ("overflow", "pointer-overflow", "char", "enums", "wchar", "target", "std")
DL_WRAPPERS = ("ccache", "distcc", "sccache")
# Options of GCC and Clang that take the next argument, for an argument in
# no row of the table: the pair is one `unknown` row (§3.3).
DL_TAKES_ARG = frozenset(("-x", "-Xassembler", "-Xlinker", "-aux-info", "-include-pch",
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
# The dependency options a preprocessor word list (-Wp,) may hold: an output
# file, no meaning (the probe removes exactly these).
DL_PP_DEP1 = ("-MD", "-MMD", "-MF", "-MT", "-MQ")
DL_PP_DEP0 = ("-MP", "-MG")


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


def dl_row(cls, note, frama_c="-"):
    """A synthesized row of the table (a word passed through -Wp, or
    -Xpreprocessor, or the subword of -Xclang)."""
    return {"flag": "-", "arity": "0", "family": "-", "class": cls, "setting": "-", "frama_c": frama_c,
            "exact": "-", "note": note}


def dl_pp_words(words, table):
    """[(words, rows)] of the words a preprocessor receives (the parts of
    -Wp,a,b or the argument of -Xpreprocessor): a dependency option with
    its file is neutral; a -D or -U is a preprocess row that pp-args.tsv
    must carry (frama_c `cpp:<word>`); any other word is read with the table,
    and a path option (-I, -include) is unknown (give it as a direct option)."""
    out, i = [], 0
    while i < len(words):
        w = words[i]
        if w in DL_PP_DEP1 and i + 1 < len(words):
            out.append(((w, words[i + 1]), [dl_row("neutral", "a dependency file")]))
            i += 2
            continue
        if w in DL_PP_DEP0:
            out.append(((w,), [dl_row("neutral", "a dependency option")]))
            i += 1
            continue
        if re.fullmatch(r"-[DU][A-Za-z_]\w*(=\S*)?", w):
            out.append(((w,), [dl_row("preprocess", "a macro the preprocessor receives; -cpp-extra-args carries it",
                                      f"cpp:{w}")]))
            i += 1
            continue
        rows, ex = dl_lookup(table, w)
        take = bool(rows and ex and rows[0]["arity"] == "1")
        if rows and all(r["class"] == "preprocess" for r in rows):
            rows = [dl_row("unknown", "a preprocessor option with a path passed through the preprocessor's "
                                      "arguments: give it as an option of the compiler")]
        ws = tuple(words[i:i + 2]) if take else (w,)
        out.append((ws, rows))
        i += len(ws)
    return out


def dl_items(args, table):
    """[(words, rows)] of an argument list: each argument with the next one
    when its row (or, in no row, DL_TAKES_ARG) says it takes one; rows None
    for an unread response file, [] for an argument in no row. The words a
    compiler hands on are read, not skipped: -Wp,a,b and -Xpreprocessor a as
    preprocessor words, -Xclang a as the option a."""
    out, i = [], 0
    while i < len(args):
        a = args[i]
        if a.startswith("@"):
            out.append(([a], None))
            i += 1
            continue
        if a.startswith("-Wp,"):
            for ws, rows in dl_pp_words(a[4:].split(","), table):
                out.append((["-Wp," + ",".join(ws)], rows))
            i += 1
            continue
        if a in ("-Xpreprocessor", "-Xclang"):
            if i + 1 >= len(args):
                out.append(([a], []))
                break
            b = args[i + 1]
            if a == "-Xpreprocessor":
                got = dl_pp_words([b], table)
                rows = got[0][1] if len(got) == 1 else []
            else:
                rows, ex = dl_lookup(table, b)
                if rows and ex and rows[0]["arity"] == "1":
                    rows = []
            out.append(([a, b], rows))
            i += 2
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
            elif r["class"] not in ("preprocess", "neutral") or r["frama_c"].startswith("cpp:"):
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
    cpp = [w for r in rows if r[5].startswith("cpp:") for w in r[5][4:].split(" ")]
    return {"machdep": f"-machdep=${{ROOT}}/{ov_rel}/machdep/{digest}.yaml",
            "enums": "-enums=gcc-short-enums" if enums else None,
            "std": std[5] if std else None, "cpp_std": f"-std={std[2]}" if std else None, "cpp": cpp}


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


def dl_std_key(v):
    """The standard a -std= value and a probe's answer are compared by: c90
    is c89, c18 is c17, c2x is c23 (the compiler cannot tell them apart)."""
    v = DL_STD_ALIAS.get(v, v)
    m = re.fullmatch(r"(c|gnu)(89|90|99|11|17|18|23|2x)", v or "")
    if not m:
        return v
    return m.group(1) + {"90": "89", "18": "17", "2x": "23"}.get(m.group(2), m.group(2))


def dl_probe_digest(row):
    """The digest cell of a row of dialect-probe.tsv: the first 12 hex
    digits of the sha256 of its other cells, tab-joined (a hand edit of a
    cell no longer matches)."""
    return hashlib.sha256("\t".join(row[k] for k in DL_PROBE_HEADER[:-1]).encode("utf-8")).hexdigest()[:12]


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
        "--probe [--check] [--compiler NAME=PATH]... [--answers FILE] PREFIX | --wraps PREFIX UNIT FUNCTION REPORT | --split-db FILE N")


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


def buildargv(text):
    """The words of a response file as GCC reads them (libiberty buildargv):
    white space separates words; single and double quotes group; a backslash
    makes the next character literal, inside quotes too."""
    out, cur, have, q, i = [], [], False, None, 0
    while i < len(text):
        c = text[i]
        if c == "\\" and i + 1 < len(text):
            cur.append(text[i + 1])
            have = True
            i += 2
            continue
        if q:
            if c == q:
                q = None
            else:
                cur.append(c)
        elif c in "'\"":
            q, have = c, True
        elif c.isspace():
            if have:
                out.append("".join(cur))
            cur, have = [], False
        else:
            cur.append(c)
            have = True
        i += 1
    if have:
        out.append("".join(cur))
    return out


def expand(args, directory, depth=0):
    """Each @<file> argument replaced by the words of that file, read
    relative to the entry's directory (the compiler's working directory,
    for a nested file too: GCC and Clang read it so), recursively; kept as
    written when it cannot be read."""
    out = []
    for a in args:
        if a.startswith("@") and len(a) > 1 and depth < 16:
            p = os.path.join(directory, a[1:])
            try:
                words = buildargv(read_text(p))
            except (OSError, UnicodeDecodeError):
                out.append(a)
                continue
            out += expand(words, directory, depth + 1)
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
        self.cc = bool(toe)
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
        raw = entry_args(e)
        ent = {"directory": d, "file": str(e.get("file", "")), "arguments": expand(raw, d), "raw": raw, "unit": u}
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
            if name == "-cpp-extra-args":
                val = a.partition("=")[2]
                words = val.split()
                add = " ".join(w for w in o["cpp"] if w not in words)
                if o["cpp_std"]:
                    val = re.sub(r"(^|\s)-std=\S+", "", val).strip()
                val = " ".join(x for x in (val, add, o["cpp_std"] or "") if x)
                a = f"-cpp-extra-args={val}"
            new.append(a)
        if (o["cpp_std"] or o["cpp"]) and not any(a.startswith("-cpp-extra-args=") for a in new):
            new.append("-cpp-extra-args=" + " ".join(o["cpp"] + ([o["cpp_std"]] if o["cpp_std"] else [])))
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


# --- the probe (§3.2): the compiler is the authority

# The variables of the environment that change what GCC or Clang does and
# that a compilation database does not hold: the probe refuses to run under
# them (the database records the command, not the environment).
PROBE_ENV = ("CCC_OVERRIDE_OPTIONS", "GCC_EXEC_PREFIX", "COMPILER_PATH", "CPATH", "C_INCLUDE_PATH",
             "CPLUS_INCLUDE_PATH", "OBJC_INCLUDE_PATH", "DEPENDENCIES_OUTPUT", "SUNPRO_DEPENDENCIES",
             "GCC_COMPARE_DEBUG", "SDKROOT", "MACOSX_DEPLOYMENT_TARGET", "CL", "_CL_")
# The fixture mode of the level-1 tests: --answers is refused without it.
FIXTURE_ENV = "AWP_DIALECT_FIXTURE"
# The output and dependency options of a command: the probe removes exactly
# these (with their file), so it writes nothing into the build tree.
OUT0 = ("-c", "-MD", "-MMD", "-MP", "-MG", "-M", "-MM", "-E", "-S", "-fsyntax-only", "-save-temps", "-pipe")
OUT1 = ("-o", "--output", "-MF", "-MT", "-MQ", "-aux-info", "-dumpbase", "-dumpdir")


def strip_outputs(args):
    """(arguments without the output options, problems): -o FILE, -c, the -M
    options, and in -Wp,... the dependency words with their file (the other
    words of -Wp, are kept). A response file is kept as written."""
    out, i = [], 0
    while i < len(args):
        a = args[i]
        if a in OUT1:
            i += 2
            continue
        if a in OUT0 or a.startswith(("-save-temps=", "--output=")) \
                or (a.startswith(("-MF", "-MT", "-MQ")) and len(a) > 3) or (a.startswith("-o") and len(a) > 2):
            i += 1
            continue
        if a.startswith("-Wp,"):
            w, keep, k = a[4:].split(","), [], 0
            while k < len(w):
                if w[k] in DL_PP_DEP1 and k + 1 < len(w):
                    k += 2
                    continue
                if w[k] in DL_PP_DEP0:
                    k += 1
                    continue
                keep.append(w[k])
                k += 1
            if keep:
                out.append("-Wp," + ",".join(keep))
            i += 1
            continue
        out.append(a)
        i += 1
    return out


def outputs_in(args):
    """The output options of an argument list (counted, -Wp, words included)."""
    n = 0
    for a in args:
        if a in OUT1 or a in ("-MD", "-MMD") or a.startswith(("-save-temps", "-MF", "--output=")):
            n += 1
        elif a.startswith("-Wp,") and any(w in DL_PP_DEP1 for w in a[4:].split(",")):
            n += 1
    return n


def compiler_path(entry, known):
    """(absolute path of the entry's compiler, problem): the first word of
    the recorded command after a wrapper, absolute, or relative to the
    entry's directory when it holds a /; a bare name is resolved only by a
    --compiler NAME=PATH, never by PATH nor by a committed file."""
    raw = list(entry.get("raw") or [])
    while raw and os.path.basename(raw[0]) in DL_WRAPPERS:
        raw = raw[1:]
    if not raw:
        return None, "the recorded command is empty"
    w = raw[0]
    if os.path.isabs(w):
        p = w
    elif "/" in w:
        p = os.path.normpath(os.path.join(entry.get("directory") or ".", w))
    elif w in known:
        p = known[w]
    else:
        return None, (f"the database names the compiler {w} without its path: record the database with the "
                      f"compiler's absolute path, or give --compiler {w}=PATH")
    if not (os.path.isfile(p) and os.access(p, os.X_OK)):
        return None, f"the compiler {p} is not an executable file"
    return p, None


BWRAP = []


def SANDBOX(b):
    """The sandbox of the probe's commands, without its scratch binding;
    bwrap() runs `true` in it, so the probe tests the sandbox it uses."""
    return [b, "--die-with-parent", "--unshare-all", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc"]


def bwrap():
    """The path of a bwrap that works here (probed once), or None."""
    if not BWRAP:
        b = shutil.which("bwrap")
        ok = False
        if b:
            try:
                ok = subprocess.run(SANDBOX(b) + ["true"], capture_output=True,
                                    stdin=subprocess.DEVNULL).returncode == 0
            except OSError:
                ok = False
        BWRAP.append(b if ok else None)
    return BWRAP[0]


class RealCompiler:
    """The unit's own compiler, run in the entry's directory on the build's
    exact command (its recorded words, response files unexpanded), without
    its output options and its source file."""

    def __init__(self, entry, known):
        self.dir = entry["directory"] or "."
        self.file = entry["file"]
        self.work = os.path.realpath(tempfile.mkdtemp(prefix="framac-dialect-"))
        self.problem = None
        self.writes = []
        self.path, self.problem = compiler_path(entry, known)
        raw = list(entry.get("raw") or [])
        while raw and os.path.basename(raw[0]) in DL_WRAPPERS:
            raw = raw[1:]
        rest = raw[1:]
        want = os.path.normpath(os.path.join(self.dir, self.file))
        at = [k for k, a in enumerate(rest)
              if not a.startswith("-") and os.path.normpath(os.path.join(self.dir, a)) == want]
        if self.problem is None and len(at) != 1:
            self.problem = "the source file is not one word of the recorded command (a response file names it?)"
        self.with_src = strip_outputs(rest)
        self.args = strip_outputs(rest[:at[0]] + rest[at[0] + 1:]) if len(at) == 1 else self.with_src
        if self.problem is None and outputs_in(entry.get("arguments") or []) > outputs_in(rest):
            self.problem = "a response file names an output option, which the probe cannot remove"

    def close(self):
        shutil.rmtree(self.work, ignore_errors=True)

    def watched(self, words):
        """The directories the comparison lists: the entry's directory, and
        without the sandbox its subdirectories (recursively) and the
        directory of every path a word of the command names (`x/y`,
        `-MJx/y`, `--opt=x/y`)."""
        out = [(self.dir, not bwrap())]
        if bwrap():
            return out
        for w in words:
            for c in {w, w.partition("=")[2], w[2:] if w.startswith("-") else ""}:
                if not c or ("/" not in c and not os.path.exists(os.path.join(self.dir, c))):
                    continue
                p = os.path.normpath(os.path.join(self.dir, c))
                d = p if os.path.isdir(p) else os.path.dirname(p)
                if os.path.isdir(d) and os.path.realpath(d) != os.path.realpath(self.work) \
                        and (d, False) not in out:
                    out.append((d, False))
        return out

    def snapshot(self, dirs):
        """{path: (kind, size, mtime)} of the entries of the directories
        (recursively for the flagged ones); the probe's scratch is left out."""
        snap = {}
        work = os.path.realpath(self.work)
        for top, deep in dirs:
            todo = [top]
            while todo:
                d = todo.pop()
                try:
                    with os.scandir(d) as it:
                        for e in it:
                            try:
                                st = e.stat(follow_symlinks=False)
                            except OSError:
                                continue
                            isdir = e.is_dir(follow_symlinks=False)
                            snap[e.path] = (isdir, st.st_size, st.st_mtime_ns)
                            if deep and isdir and os.path.realpath(e.path) != work:
                                todo.append(e.path)
                except OSError:
                    snap[d] = None
        return snap

    def run(self, extra, src_text=None, name="probe.c", args=None):
        """One command of the probe. Where bwrap works, the whole file
        system is read-only but for the probe's scratch directory, so a word
        of the command that writes (an output option the probe does not
        remove, -MJ, a side file) makes the compiler fail. In every case the
        entry's directory is compared before and after: a write is noted in
        self.writes and fails the probe."""
        words = (self.args if args is None else args) + extra
        cmd = [self.path] + words
        if src_text is not None:
            p = os.path.join(self.work, name)
            write_text(p, src_text)
            cmd.append(p)
        env = dict(os.environ, TMPDIR=self.work)
        bw = bwrap()
        if bw:
            cmd = SANDBOX(bw) + ["--bind", self.work, self.work, "--chdir", self.dir, "--"] + cmd
        dirs = self.watched(words)
        before = self.snapshot(dirs)
        try:
            r = subprocess.run(cmd, cwd=self.dir, capture_output=True, text=True, errors="replace", env=env,
                               stdin=subprocess.DEVNULL)
        except OSError as e:
            return 127, "", str(e)
        after = self.snapshot(dirs)
        if after != before:
            new = sorted(n for n in set(before) | set(after) if after.get(n) != before.get(n))
            for full in new:
                n = os.path.relpath(full, self.dir)
                if n.startswith(".."):
                    n = full
                k = next((k for k, x in enumerate(words) if n in x or os.path.basename(n) in x), None)
                w = ("no word of the command names it" if k is None else
                     " ".join(words[k - 1:k + 1]) if k and words[k - 1].startswith("-") and words[k] == n else words[k])
                if f"{n} ({w})" not in self.writes:
                    self.writes.append(f"{n} ({w})")
        return r.returncode, r.stdout, r.stderr

    def ident(self):
        rc, out, err = self.run(["--version"], args=[])
        return hashlib.sha256((out if rc == 0 else err).encode("utf-8")).hexdigest()[:12]

    def macros(self):
        rc, out, err = self.run(["-dM", "-E", "-x", "c"], "")
        if rc != 0:
            return None, first_line(err)
        m = {}
        for l in out.split("\n"):
            w = l.split(None, 2)
            if len(w) >= 2 and w[0] == "#define":
                m[w[1]] = w[2] if len(w) > 2 else ""
        return m, None

    def config_file(self):
        """The configuration file Clang reads (`-###`), which the database
        does not hold, or None."""
        rc, out, err = self.run(["-###", "-fsyntax-only", "-x", "c"], "")
        m = re.search(r"(?m)^Configuration file: (.+)$", err + out)
        return m.group(1).strip() if m else None

    def overflow(self, name):
        """(the overflow mode the compiler takes from the command, error):
        GCC's `-Q --help=common` (-fwrapv, -ftrapv), Clang's cc1 line
        (`-###`); `-` for another compiler, which does not say. A GCC or a
        Clang that cannot answer is an error, never `-`."""
        if name == "gcc":
            rc, out, err = self.run(["-Q", "--help=common"])
            st = dict(re.findall(r"(?m)^\s+(-fwrapv|-ftrapv)\s+\[(enabled|disabled)\]", out))
            if rc != 0 or set(st) != {"-fwrapv", "-ftrapv"}:
                return "-", ("gcc -Q --help=common gave no state of -fwrapv and -ftrapv: "
                             + (first_line(err) if rc != 0 else "no such lines"))
            w, t = st["-fwrapv"] == "enabled", st["-ftrapv"] == "enabled"
        elif name == "clang":
            rc, out, err = self.run(["-###", "-fsyntax-only", "-x", "c"], "")
            cc1 = next((l for l in (err + out).split("\n") if '"-cc1"' in l), None)
            if rc != 0 or cc1 is None:
                return "-", "clang -### gave no -cc1 line: " + (first_line(err) if rc != 0 else "no such line")
            w, t = '"-fwrapv"' in cc1, '"-ftrapv"' in cc1
        else:
            return "-", None
        return ("mixed" if w and t else "wrap" if w else "trap" if t else "iso"), None

    def ok(self, text):
        rc, _, err = self.run(["-fsyntax-only", "-x", "c"], text)
        return rc == 0, err

    def unit_text(self):
        rc, out, _ = self.run(["-E"], args=self.with_src)
        return out if rc == 0 else None


class AnswerCompiler:
    """The compiler's answers from a fixture (the level-1 tests only):
    {"macros": {...}, "enum_ok": [n...], "control": "" or a message,
    "optimize": bool, "overflow": iso|wrap|trap|mixed|- , "fields": {field:
    value}, "error": "" or a message}."""

    def __init__(self, ans):
        self.a = ans
        self.path, self.problem, self.writes = "fixture", None, []

    def close(self):
        pass

    def ident(self):
        return "fixture"

    def macros(self):
        if "macros_error" in self.a:
            return None, self.a["macros_error"]
        return dict(self.a.get("macros", {})), None


def enum_typedef(n):
    return f"__extension__ typedef char probe_enum[(sizeof(enum {{ E1 = 1 }}) == {n}) ? 1 : -1];\n"


CONTROL = "__extension__ typedef char probe_ok[1];\n"
OPT_RE = re.compile(r"(?<![A-Za-z0-9_$])(?:optimize|__optimize__)(?![A-Za-z0-9_$])|#\s*pragma\s+GCC\s+push_options\b")


def optimize_mark(text):
    """True when the preprocessed unit (the build's own -E) could turn the
    build's flags off for a function: any `optimize` or `__optimize__`
    identifier token anywhere in the text, literals included (no lexing: a
    digit separator or an odd quote cannot hide one; a string that says
    optimize marks the unit, which only keeps ISO mode), so every attribute
    syntax and `#pragma GCC optimize` and `#pragma clang optimize`; and
    `#pragma GCC push_options`. It fails closed: the whole unit is marked."""
    return bool(OPT_RE.search(text))


def stage1(comp):
    """The stage-1 values of DL_PROBE_HEADER (but unit, probe and digest)
    and an error (or None)."""
    v = {"path": comp.path or "-", "id": "-", "overflow": "-"}
    if comp.problem:
        return dict(v, compiler="other", version="-", byte_order="-", char="signed", std="-"), f"error {comp.problem}"
    v["id"] = comp.ident()
    m, err = comp.macros()
    if m is not None and "__STDC__" not in m:
        m, err = None, ("-dM -E gave no __STDC__: the command did not preprocess to standard output (an output "
                        "word the probe does not remove?)")
    if m is None:
        return dict(v, compiler="other", version="-", byte_order="-", char="signed", std="-"), f"error {err}"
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
    v.update({"compiler": name, "version": ver, "byte_order": bo, "char": ch, "std": std})
    if isinstance(comp, AnswerCompiler):
        if comp.a.get("control"):
            return v, f"error {comp.a['control']}"
        ok = comp.a.get("enum_ok", [4])
        v["enum_size"] = str(ok[0]) if len(ok) == 1 else "-"
        v["optimize"] = "yes" if comp.a.get("optimize") else "no"
        v["overflow"] = comp.a.get("overflow", "-")
        return v, None
    if name == "clang":
        cf = comp.config_file()
        if cf:
            return v, f"error clang reads the configuration file {cf}, which the database does not hold"
    good, err = comp.ok(CONTROL)
    if not good:
        return v, f"error {first_line(err)}"
    sizes = [n for n in (1, 2, 4) if comp.ok(enum_typedef(n))[0]]
    v["enum_size"] = str(sizes[0]) if len(sizes) == 1 else "-"
    v["overflow"], oerr = comp.overflow(name)
    if oerr:
        return v, f"error {oerr}"
    text = comp.unit_text()
    v["optimize"] = "yes" if text is None or optimize_mark(text) else "no"
    if comp.writes:
        return v, f"error the probe wrote in {comp.dir}: {', '.join(comp.writes)}"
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


def compare(u, r, urows, out):
    """The record's machine and language rows against what the compiler
    answered (stage 1): each difference is a failed field."""
    def row(fam):
        return next((x for x in urows if x[1] == fam), None)
    ch = row("char")
    want = ch[2] if ch and ch[2] in ("signed", "unsigned") else None
    if want is None:
        want = "unsigned" if pj_base_unsigned[0] else "signed"
    if r["char"] != want:
        out.append(("char", want, r["char"]))
    en = row("enums")
    we = "1" if en and en[2] == "short" else ("4" if not en or en[2] == "int" else None)
    if we is not None and r.get("enum_size") not in (we, "-") and not (en and en[3] == "machine-unmapped"):
        out.append(("enum_size", we, r.get("enum_size")))
    sd = row("std")
    if sd and sd[3] == "language" and r["std"] != "-" and dl_std_key(sd[2]) != dl_std_key(r["std"]):
        out.append(("std", sd[2], r["std"]))
    ov = row("overflow")
    ws = ov[2] if ov else "iso"
    if ws in ("iso", "wrap", "trap") and r.get("overflow", "-") != "-" and r["overflow"] != ws:
        out.append(("overflow", ws, r["overflow"]))


pj_base_unsigned = [False]


def probe(pj, check, answers, known):
    env = [k for k in PROBE_ENV if os.environ.get(k)]
    if env:
        print(f"FAIL dialect: probe refused: the environment sets {', '.join(env)}, which change what the compiler "
              "does and which the compilation database does not hold; run the probe without them")
        return 1
    if answers and os.environ.get(FIXTURE_ENV) != "1":
        die(f"--answers is the fixture mode of the level-1 tests ({FIXTURE_ENV}=1): the probe runs the compiler")
    db = pj.db()
    if not answers and not bwrap():
        why = ("the probe needs a sandbox: bwrap is not installed or does not work here, so a word of the build's "
               "command could write in the build tree")
        if pj.cc:
            print(f"FAIL dialect: probe refused: {why} (install bwrap, or allow unprivileged user namespaces)")
            return 1
        print(f"WARN dialect: {why}; the probe runs unsandboxed, and compares the entry's directory (recursively) "
              "and the directories the command names before and after each command")
    ans = None
    if answers:
        try:
            ans = json.loads(read_text(answers))
        except (OSError, ValueError) as e:
            die(f"--answers {answers}: {e}")
    old = pj.probes() or {}
    rows, cache, comps = {}, {}, {}
    for e in db:
        u = e["unit"]
        if ans is not None:
            comp = AnswerCompiler(ans.get(u, {}))
        else:
            k2 = dict(known)
            if not e.get("raw"):
                comp = AnswerCompiler({})
                comp.path, comp.problem = "-", "dialect-db.json has no recorded command (raw): record the database again"
            else:
                comp = RealCompiler(e, k2)
        comps[u] = comp
        key = json.dumps([e["directory"], e.get("raw"), comp.path]) if ans is None else u
        if key not in cache:
            cache[key] = stage1(comp)
        v, err = cache[key]
        v = dict(v)
        v.setdefault("enum_size", "-")
        v.setdefault("optimize", "yes")
        v["unit"] = u
        v["probe"] = err or "pending"
        rows[u] = v
    # The record and the machdeps are computed from stage 1 (§3.2); then
    # the compiler is asked whether they are what it does.
    base_text = pj.base()
    pj_base_unsigned[0] = bool(dl_base_info(base_text)["char_is_unsigned"])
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
        failed = []
        compare(u, r, urows, failed)
        if any(x[1] == "enums" and x[3] == "machine-unmapped" for x in urows):
            failed.append(("enum_size", "-", f"{r['enum_size']}: an enumeration layout Frama-C cannot express"))
        exp = machdep_values(machdeps[dg], opts["enums"] is not None)
        f2, err = stage2(comps[u], exp)
        if comps[u].writes and not err:
            err = f"error the probe wrote in {comps[u].dir}: {', '.join(comps[u].writes)}"
        seen = {f for f, _, _ in failed}
        failed += [x for x in f2 if x[0] not in seen and not (x[0] == "char_is_unsigned" and "char" in seen)
                   and not (x[0] == "enum_size" and "enum_size" in seen)]
        r["probe"] = err or ("fail " + " ".join(f for f, _, _ in failed) if failed else "pass")
        for f, a, b in failed:
            src = "machdep" if f in DL_PROBE_FIELDS and f != "enum_size" else "record"
            print(f"dialect: {u}: probe fails {f} ({src} {a}, compiler {b})")
    for c in comps.values():
        c.close()
    for u in sorted(rows):
        r = rows[u]
        r["digest"] = dl_probe_digest(r)
        if r["probe"].startswith("error"):
            print(f"dialect: {u}: probe {r['probe']}")
            rc = 1
        elif r["probe"].startswith("fail"):
            rc = 1
    text = "\t".join(DL_PROBE_HEADER) + "\n" + "".join(
        "\t".join(rows[u][k] for k in DL_PROBE_HEADER) + "\n" for u in sorted(rows))
    if check:
        for u in sorted(rows):
            was, now = old.get(u, {}).get("path", "-"), rows[u]["path"]
            print(f"dialect: {u}: ran {now}")
            if ans is None and u in old and (not os.path.isabs(was) or was != now):
                print(f"dialect: {u}: the committed row names the compiler {was}, the database (or --compiler) "
                      f"gives {now}")
                rc = 1
        try:
            committed = read_text(pj.probe_path)
        except OSError:
            committed = None
        if committed != text:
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
        check, answers, known = False, None, {}
        while a and a[0].startswith("--"):
            if a[0] == "--check":
                check = True
                a.pop(0)
            elif a[0] == "--answers" and len(a) > 1:
                answers = a[1]
                del a[:2]
            elif a[0] == "--compiler" and len(a) > 1 and "=" in a[1]:
                name, _, path = a[1].partition("=")
                if not os.path.isabs(path):
                    die("--compiler NAME=PATH: the path is absolute")
                known[name] = path
                del a[:2]
            else:
                usage()
        if len(a) != 1:
            usage()
        sys.exit(probe(Project(a[0]), check, answers, known))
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
