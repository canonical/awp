#!/usr/bin/env bash
# cc-baseline-verify.sh — the one anchor of the pristine tree of a cc campaign.
#
#   bin/cc-baseline-verify.sh --pin PREFIX DIR   print the `baseline` object of PREFIX-cc7/toe.json
#   bin/cc-baseline-verify.sh [--no-rebuild] PREFIX
#                                                check the tree and the overlay against it
#
# Run from the project root. It pins and checks the same object, so the two
# cannot disagree, and it never writes under DIR/.
#
# --pin. Kind `git` when DIR/.git exists (a directory or a file): the anchor is
# `git -C DIR rev-parse HEAD`, `files` the number of paths of
# `git -C DIR ls-tree -r --name-only <anchor>`, and the commit of each
# submodule goes to PREFIX-cc7/repro/baseline-submodules.txt. Kind `sha256`
# otherwise: PREFIX-cc7/repro/baseline.sha256 lists every regular file under
# DIR/ in the format of sha256sum, paths relative to DIR/, sorted under
# LC_ALL=C; `files` is its line count and `anchor` its path. A baseline is
# pinned once: when PREFIX-cc7/toe.json already has one, exit 1 (`--fresh`
# does not re-pin; a changed source tree is a new prefix).
#
# Check. 1. The tree is the baseline: kind git, the HEAD of source_dir is the
# anchor, no tracked file differs from it, no submodule is off its recorded
# commit; kind sha256, every file of the manifest exists with its digest. A
# file the baseline does not list (a build product) is not an error here.
# 2. The overlay only adds annotations: each patch of <overlay_dir>/patches/
# is applied to a scratch copy of the pristine files it names, the ACSL is
# removed (`/*@ … */` blocks and `//@ …` lines, whitespace normalised, the
# rule of bin/framac-monitor-check.sh), and the result must equal the
# pristine files. Skipped while overlay_dir is null or has no patches/.
# Every regular file under patches/, at any depth and whatever its name, is
# a patch: a file that names no target (a README) fails the check. A patch is
# a unified diff with paths relative to source_dir, with git's a/ and b/
# prefixes or none; a target that is absolute or holds `..` is refused before
# anything is written, and so is an added `//@` line that ends in a
# backslash or the trigraph `??/` (in C the comment would continue over the
# next line, which is code).
#
# The text a patch leaves is also read for an annotation inside a
# preprocessor directive: an annotation (`/*@ … */` or `//@`) that the
# pristine file does not have, on a logical line (backslash continuations
# joined) that starts with `#`, fails. Frama-C's preprocessing drops it, so
# the overlay would say what Frama-C never reads.
#
# 3. The insertions (design/preprocessed-overlay.md §3.4). Every regular file
# under <overlay_dir>/insertions/ is an insertion file of the unit its path
# names (`.ins` removed); a file that does not parse as one, or a link,
# fails. bin/cc-insert.sh lint checks pp-args.tsv, pp-pins.tsv and, without a
# compiler, I1, I2, the order of the blocks (I6) and I7; it prints the INFO
# lines a person reads (an include path outside both trees, a pinned
# force-include, a row with -no-frama-c-stdlib). When the unit has a
# preprocessing context (a row of pp-args.tsv, its directories, a frama-c),
# bin/cc-insert.sh digest rebuilds the view, Q and R in a work directory of
# the gate's own, the applier's rules and I5 hold, and every `i-overlay:` line
# of every recipe log of each PROVEN or CONFORMS row of the unit (its
# evidence log and its wrap logs <L>.wrap.<f>.log) has the rebuilt q-canon,
# r-canon and insertions, and the rebuilt ins-c (the digest of the text
# <log>.ins.c holds) and reads (the digest of the files Q's line markers
# name, the record's cc-read: line) when the line has them; a record with
# fc-patches= has reads= (one without it fails). Without the
# context: `overlay: <n> insertion files NOT REBUILT (no preprocessing context)` and exit 1, unless --no-rebuild
# (exit 0, the pass line says `<i> insertions unchecked`). The gate builds
# nothing that Frama-C reads: bin/cc-insert.sh does.
# 4. For every PROVEN or CONFORMS row, with or without insertions, the WP
# report <L>.wp.json of each of its recipe logs, when it exists, counts no
# cached result for any goal and is the report of the log's last record:
# that record's frama-c-run: line holds -wp-report-json=<the report> and its
# cc-out: line the report's sha256 (wp-json-sha256=, written by
# bin/cc-insert.sh run); a last record that runs WP has its report; and
# every cc-unit: line of its recipe logs
# has the fc-patches stamp of the project's patch set (the digest
# bin/framac-identity.sh computes over frama-c-patches/).
#
# A failure names its step: the word after `cc-baseline-verify:` is `tree:`
# for step 1 (DIR/ is not the pinned tree: the hold PREFLIGHT-HOLD baseline of
# the /cc command) and `overlay:` for steps 2 to 4 (the overlay is not
# faithful to the pristine tree: an inconsistency of the records, repaired by
# the cycle, never a hold); the patch or catalogue row stays in the text.
# bin/cc-lint.sh --state reads that word for its `baseline:` line.
#
# Exit: 0 all hold, and the check prints one line on stdout that says what
# it verified (`baseline: PASS <kind> <anchor> files <n>; overlay: <n>
# patches add ACSL only` or `overlay: no patches`, with `; <i> insertions add
# ACSL only` when insertions/ exists, or `overlay: no patches; <i> insertions
# add ACSL only`), so a pass is never an empty output; the INFO lines come
# before it; 1 the first difference on stderr (or, for --pin, an existing
# baseline); 2 usage error or unreadable toe.json.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
usage() { echo "usage: bin/cc-baseline-verify.sh --pin PREFIX DIR | [--no-rebuild] PREFIX" >&2; exit 2; }
case "${1:-}" in
    --pin) [ $# -eq 3 ] || usage ;;
    --no-rebuild) [ $# -eq 2 ] || usage
                  case "$2" in ""|-*) usage ;; esac ;;
    ""|-*) usage ;;
    *) [ $# -eq 1 ] || usage ;;
esac
HERE=$(cd "$(dirname "$0")" && pwd)

exec "$PY" - "$HERE" "$@" <<'PYBASE'
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

HERE = sys.argv.pop(1)

def err(msg, code=1):
    print(f"cc-baseline-verify: {msg}", file=sys.stderr)
    sys.exit(code)

def overlay_from(r, what):
    """A failure of bin/cc-insert.sh, which the gate ran on the overlay: its
    first line becomes the gate's `overlay:` line, the others follow."""
    lines = [l for l in (r.stderr or "").splitlines() if l.strip()]
    print(f"cc-baseline-verify: overlay: {lines[0] if lines else what}", file=sys.stderr)
    for l in lines[1:]:
        print(l, file=sys.stderr)
    sys.exit(1)

def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()

def git(d, *args):
    return subprocess.run(["git", "--no-optional-locks", "-C", d, *args],
                          capture_output=True, text=True)

def load_toe(prefix, required):
    p = f"{prefix}-cc7/toe.json"
    if not os.path.exists(p):
        if required:
            err(f"cannot read {p}", 2)
        return None
    try:
        with open(p, encoding="utf-8") as f:
            toe = json.load(f)
    except (OSError, ValueError) as e:
        err(f"cannot read {p}: {e}", 2)
    if not isinstance(toe, dict):
        err(f"{p} is not a JSON object", 2)
    return toe

def files_under(d):
    out = []
    for root, dirs, files in os.walk(d):
        dirs.sort()
        for n in files:
            p = os.path.join(root, n)
            if os.path.isfile(p) and not os.path.islink(p):
                out.append(os.path.relpath(p, d))
    return sorted(out, key=lambda s: s.encode())

def pin(prefix, d):
    toe = load_toe(prefix, False)
    if toe is not None and toe.get("baseline"):
        err(f"{prefix}-cc7/toe.json already has a baseline; a pinned baseline is final "
            "(a changed source tree is a new prefix)")
    if not os.path.isdir(d):
        err(f"{d}/ is not a directory", 2)
    repro = f"{prefix}-cc7/repro"
    for done in ("baseline.sha256", "baseline-submodules.txt"):
        if os.path.exists(os.path.join(repro, done)):
            err(f"{repro}/{done} exists: the baseline was pinned already "
                "(record it in toe.json; a changed source tree is a new prefix)")
    os.makedirs(repro, exist_ok=True)
    if os.path.lexists(os.path.join(d, ".git")):
        r = git(d, "rev-parse", "HEAD")
        if r.returncode != 0:
            err(f"git -C {d} rev-parse HEAD failed: {r.stderr.strip()}")
        anchor = r.stdout.strip()
        r = git(d, "ls-tree", "-r", "--name-only", anchor)
        files = len([l for l in r.stdout.splitlines() if l])
        r = git(d, "ls-tree", "-r", anchor)
        subs = []
        for line in r.stdout.splitlines():
            meta, _, path = line.partition("\t")
            parts = meta.split()
            if len(parts) == 3 and parts[1] == "commit":
                subs.append(f"{parts[2]} {path}")
        with open(f"{repro}/baseline-submodules.txt", "w") as f:
            f.write("".join(s + "\n" for s in subs))
        base = {"kind": "git", "anchor": anchor, "files": files}
    else:
        manifest = f"{repro}/baseline.sha256"
        rels = files_under(d)
        with open(manifest, "w") as f:
            for rel in rels:
                f.write(f"{sha256(os.path.join(d, rel))}  {rel}\n")
        base = {"kind": "sha256", "anchor": manifest, "files": len(rels)}
    print(json.dumps(base))

def strip_acsl(text):
    text = re.sub(r"/\*@.*?\*/", "", text, flags=re.S)
    text = re.sub(r"//@[^\n]*", "", text)
    return norm(text)

def norm(text):
    out = []
    for line in text.splitlines():
        s = re.sub(r"\s+", " ", line).strip()
        if s:
            out.append(s)
    return out

ANNOT = re.compile(r"/\*@.*?\*/|//@[^\n]*", re.S)

def directive_annotations(text):
    """{annotation text: count} of the annotations that lie on a logical
    line (backslash continuations joined) starting with `#`."""
    starts, lines, pos = [], text.split("\n"), 0
    logical, first = [], 0
    for i, line in enumerate(lines):
        starts.append(pos)
        pos += len(line) + 1
        logical.append(first)
        first = first if line.endswith("\\") else i + 1
    out = {}
    import bisect
    for m in ANNOT.finditer(text):
        ln = bisect.bisect_right(starts, m.start()) - 1
        if lines[logical[ln]].lstrip().startswith("#"):
            key = " ".join(m.group(0).split())
            out[key] = out.get(key, 0) + 1
    return out

def check(prefix, rebuild=True):
    toe = load_toe(prefix, True)
    base = toe.get("baseline")
    d = toe.get("source_dir")
    if not isinstance(base, dict) or not isinstance(d, str):
        err(f"{prefix}-cc7/toe.json has no baseline or no source_dir", 2)
    kind, anchor = base.get("kind"), base.get("anchor")
    if not os.path.isdir(d):
        err(f"tree: source_dir {d}/ is missing")
    if kind == "git":
        r = git(d, "rev-parse", "HEAD")
        head = r.stdout.strip()
        if head != anchor:
            err(f"tree: {d}: HEAD is {head or '<none>'}, the baseline is {anchor}")
        r = git(d, "status", "--porcelain", "--untracked-files=no", "--ignore-submodules=all")
        if r.returncode != 0:
            err(f"tree: git status failed in {d}: {r.stderr.strip()}")
        if r.stdout.strip():
            err(f"tree: {d}: a tracked file differs from the baseline: {r.stdout.splitlines()[0].strip()}")
        subs = f"{prefix}-cc7/repro/baseline-submodules.txt"
        if os.path.exists(subs):
            for line in open(subs):
                commit, _, path = line.rstrip("\n").partition(" ")
                if not commit:
                    continue
                sub = os.path.join(d, path)
                if not os.path.lexists(os.path.join(sub, ".git")):
                    # An uninitialised submodule: an empty directory with no
                    # `.git`. `git -C` there would climb to the parent
                    # repository and read its HEAD, so it is checked as what
                    # it is: still empty, nothing written into it.
                    if not os.path.isdir(sub) or os.listdir(sub):
                        err(f"tree: {d}/{path}: the uninitialised submodule is not an empty directory")
                    continue
                r = git(os.path.join(d, path), "rev-parse", "HEAD")
                if r.stdout.strip() != commit:
                    err(f"tree: {d}/{path}: the submodule is at {r.stdout.strip() or '<none>'}, "
                        f"the baseline records {commit}")
                r = git(os.path.join(d, path), "status", "--porcelain", "--untracked-files=no")
                if r.stdout.strip():
                    err(f"tree: {d}/{path}: a tracked file of the submodule differs from the baseline")
    elif kind == "sha256":
        if not isinstance(anchor, str) or not os.path.isfile(anchor):
            err(f"tree: the baseline manifest {anchor} is missing")
        for line in open(anchor, encoding="utf-8"):
            line = line.rstrip("\n")
            if not line:
                continue
            digest, rel = line[:64], line[66:]
            p = os.path.join(d, rel)
            if not os.path.isfile(p):
                err(f"tree: {p}: listed by the baseline, missing")
            if sha256(p) != digest:
                err(f"tree: {p}: differs from the baseline")
    else:
        err(f"{prefix}-cc7/toe.json: baseline.kind is {kind!r}, not git or sha256", 2)
    what = f"baseline: PASS {kind} {anchor} files {base.get('files', '-')}"
    ov = toe.get("overlay_dir")
    parts = []
    if ov and os.path.isdir(os.path.join(ov, "patches")):
        parts.append(check_patches(d, os.path.join(ov, "patches")))
    else:
        parts.append("no patches")
    infos, inserted = [], None
    if ov and (os.path.lexists(os.path.join(ov, "insertions")) or os.path.lexists(os.path.join(ov, "pp-args.tsv"))
               or os.path.lexists(os.path.join(ov, "pp-pins.tsv"))):
        infos, inserted = check_insertions(prefix, ov, rebuild)
    if ov:
        infos += check_reports(ov)
    for line in infos:
        print(line)
    if inserted is not None:
        parts[-1] += f"; {inserted}"
    print(f"{what}; overlay: {parts[0]}")

def check_patches(d, pdir):
    # Every regular file of patches/ is a patch, whatever its name: a file
    # named 0001.txt that changes C is still applied by whoever reads the
    # directory.
    # At any depth: patches/sub/x.patch is applied by whoever walks the tree.
    patches = []
    for r_, dirs, files in os.walk(pdir):
        for n in files:
            p = os.path.join(r_, n)
            if os.path.islink(p) or not os.path.isfile(p):
                err(f"overlay: {p}: not a regular file; patches/ holds patches only")
            patches.append(p)
        for n in dirs:
            if os.path.islink(os.path.join(r_, n)):
                err(f"overlay: {os.path.join(r_, n)}: a symbolic link; patches/ holds patches only")
    for path in sorted(patches, key=lambda s: s.encode()):
        check_patch(d, path)
    return f"{len(patches)} patch{'' if len(patches) == 1 else 'es'} add ACSL only"

def tsv_rows(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        lines = [l.rstrip("\n") for l in f if l.strip()]
    if not lines:
        return []
    h = lines[0].split("\t")
    return [dict(zip(h, l.split("\t"))) for l in lines[1:] if len(l.split("\t")) == len(h)]

def banked_rows(ov):
    """(PROVEN and CONFORMS rows of the catalogue, rows of verdicts.tsv)."""
    cp, vp = os.path.join(ov, "catalogue.tsv"), os.path.join(ov, "verdicts.tsv")
    if not os.path.isfile(cp):
        return [], []
    cat = [r for r in tsv_rows(cp) if r.get("status") in ("PROVEN", "CONFORMS")]
    return cat, tsv_rows(vp) if os.path.isfile(vp) else []

def row_logs(row, ver):
    """The recipe logs of a catalogue row that exist: its evidence log and,
    beside it, the wrap log <L>.wrap.<f>.log of each function (overlay-ledgers.md,
    *The logs of a row*)."""
    ev = row.get("evidence", "-").split("#")[0]
    if ev in ("", "-") or os.path.isabs(ev) or ".." in ev.split("/"):
        return []
    base = os.path.splitext(ev)[0]
    out = [ev] if os.path.isfile(ev) else []
    d = os.path.dirname(ev) or "."
    if os.path.isdir(d):
        pre = os.path.basename(base) + ".wrap."
        out += sorted(os.path.join(os.path.dirname(ev), n) for n in os.listdir(d)
                      if n.startswith(pre) and n.endswith(".log") and os.path.isfile(os.path.join(d, n)))
    return out

def record_fields(line):
    return dict(w.split("=", 1) for w in line.split()[1:] if "=" in w)

def check_insertions(prefix, ov, rebuild):
    """(INFO lines, the insertion part of the pass line or None)."""
    ins = os.path.join(HERE, "cc-insert.sh")
    r = subprocess.run([ins, "lint", prefix] + (["--read-pins"] if rebuild else []), capture_output=True, text=True)
    if r.returncode != 0:
        overlay_from(r, f"{ins} lint exited {r.returncode}")
    infos, units = [], []
    for line in r.stdout.splitlines():
        w = line.split()
        if line.startswith("INFO "):
            infos.append(line)
        elif len(w) == 4 and w[0] == "insertion":
            units.append((w[1], int(w[2]), w[3] == "context"))
    if not os.path.isdir(os.path.join(ov, "insertions")):
        return infos, None
    total = sum(n for _, n, _ in units)
    cat, ver = banked_rows(ov)
    blind, lacking = 0, 0
    with tempfile.TemporaryDirectory(prefix="cc-baseline-rebuild.") as work:
        for unit, n, ctx in units:
            if not ctx or not rebuild:
                blind += 1
                lacking += not ctx
                continue
            r = subprocess.run([ins, "digest", prefix, unit, "--work", work], capture_output=True, text=True)
            if r.returncode == 3:
                blind += 1
                lacking += 1
                continue
            if r.returncode != 0:
                overlay_from(r, f"{ins} digest {unit} exited {r.returncode}")
            got = record_fields(r.stdout.strip().splitlines()[-1])
            for row in cat:
                if os.path.normpath(row.get("unit", "-")) != unit:
                    continue
                for log in row_logs(row, ver):
                    cu = {}
                    for line in open(log, encoding="utf-8", errors="replace"):
                        if line.startswith("cc-unit: "):
                            cu = record_fields(line)
                        if not line.startswith("i-overlay: "):
                            continue
                        rec = record_fields(line)
                        if rec.get("unit") != unit:
                            continue
                        # A record written with the stamp is written with
                        # reads= too: one without it is not run's.
                        if "fc-patches" in cu and "reads" not in rec:
                            err(f"overlay: catalogue {row['id']}: {log}: an i-overlay: line with no reads= in a record that "
                                "has fc-patches=: the files the run read are not bound")
                        # ins-c: the digest of <log>.ins.c, which C-V14 and
                        # C-V15 read as the text of R; a record written before
                        # it existed has none, and the linter then reads that
                        # file as a file of the overlay.
                        # reads: the digest of the record's cc-read: line,
                        # the files Q's line markers name (C-V14, C-V15).
                        for k in ("q-canon", "r-canon", "insertions") + tuple(
                                x for x in ("ins-c", "reads") if x in rec):
                            if rec.get(k) != got.get(k):
                                err(f"overlay: catalogue {row['id']}: {log}: the record's {k} {rec.get(k)} is not the rebuilt "
                                    f"{got.get(k)}: the proof read another text than the overlay and the build give today")
    word = "insertion" if total == 1 else "insertions"
    if blind:
        line = (f"overlay: {blind} insertion file{'' if blind == 1 else 's'} NOT REBUILT "
                f"({'no preprocessing context' if lacking == blind else '--no-rebuild'})")
        if rebuild:
            err(line)
        infos.append(line)
        return infos, f"{total} {word} unchecked"
    return infos, f"{total} {word} add ACSL only"

def cached_count(goal):
    n = 0
    if isinstance(goal, dict):
        for k, v in goal.items():
            if k == "cached" and isinstance(v, (int, float)) and not isinstance(v, bool):
                n += v
            elif k == "cached" and v not in (None, 0, False):
                n += 1
            else:
                n += cached_count(v)
    elif isinstance(goal, list):
        n += sum(cached_count(x) for x in goal)
    return n

def patch_digest():
    """The digest of the project's patch set, as bin/framac-identity.sh
    computes it (sha256sum of apply.sh, 0*.patch in byte order and the three
    files of the other patches, then sha256 of that output); None when a
    file is missing."""
    d = "frama-c-patches"
    try:
        names = ["apply.sh"] + sorted((n for n in os.listdir(d) if n.startswith("0") and n.endswith(".patch")),
                                      key=lambda n: n.encode("utf-8", "surrogateescape"))
    except OSError:
        return None
    names += ["cabs2cil-c23-auto/cabs2cil-c23-auto.patch", "wp-cbits-bound-lemmas/cbits.mlw.patch",
              "wp-cbits-bound-lemmas/Cbits.v.realization"]
    out = []
    for n in names:
        try:
            out.append(f"{sha256(os.path.join(d, n))}  {n}\n")
        except OSError:
            return None
    return hashlib.sha256("".join(out).encode("utf-8", "surrogateescape")).hexdigest()

def check_reports(ov):
    """No banked report counts a cached result (Q9 of
    design/preprocessed-overlay.md: -wp-cache=none in the record, and this);
    a log whose record runs WP has its report. Returns the INFO lines of the
    tools the records name: the resolved frama-c and gcc with their sha256,
    as the cc-unit: lines hold them (none for logs without a record)."""
    cat, ver = banked_rows(ov)
    tools = {}
    project = patch_digest()
    for row in cat:
        for log in row_logs(row, ver):
            wp = False
            last_argv, last_out = None, None
            try:
                lines = open(log, encoding="utf-8", errors="replace").read().splitlines()
            except OSError:
                lines = []
            for line in lines:
                if line.startswith("cc-unit: "):
                    f = record_fields(line)
                    key = (f.get("frama-c", "-"), f.get("gcc", "-"))
                    tools[key] = tools.get(key, 0) + 1
                    # The run's Frama-C holds the project's patch set: the
                    # stamp run read is this digest (C-V15 rule 5 reads the
                    # annot:missing-spec warning of patch 0019).
                    got = f.get("fc-patches", "-")
                    if project is None:
                        err(f"overlay: catalogue {row['id']}: {log}: the patch-set digest of frama-c-patches/ cannot be "
                            "computed (a file of bin/framac-identity.sh's list is missing)")
                    elif got != project:
                        err(f"overlay: catalogue {row['id']}: {log}: a record's Frama-C was built from "
                            f"{'no recorded patch set' if got == '-' else 'the patch set ' + got[:12]}, not the "
                            f"project's {project[:12]}: run it again with the Frama-C of this project")
                elif line.startswith("frama-c-run: "):
                    try:
                        argv = json.loads(line[len("frama-c-run: "):])
                    except ValueError:
                        argv = []
                    wp |= isinstance(argv, list) and "-wp" in argv
                    last_argv, last_out = argv if isinstance(argv, list) else [], None
                elif line.startswith("cc-out: ") and last_argv is not None and last_out is None:
                    last_out = record_fields(line)
            rep = os.path.splitext(log)[0] + ".wp.json"
            if not os.path.isfile(rep) or os.path.islink(rep):
                if wp:
                    err(f"overlay: catalogue {row['id']}: {log} holds a record that runs WP and its report {rep} is missing")
                continue
            try:
                data = json.load(open(rep, encoding="utf-8"))
            except (OSError, ValueError) as e:
                err(f"overlay: catalogue {row['id']}: {rep} cannot be read: {e}")
            n = cached_count(data)
            if n:
                err(f"overlay: catalogue {row['id']}: {rep} counts {n} cached result{'' if n == 1 else 's'}: a banked run "
                    "proves every goal again")
            # The report is the last record's: written by that run (its
            # option names this file) and not changed since (the digest run
            # wrote after it).
            named = [a[len("-wp-report-json="):] for a in (last_argv or []) if a.startswith("-wp-report-json=")]
            if "-wp" not in (last_argv or []) or not named or \
                    os.path.realpath(named[-1]) != os.path.realpath(rep):
                err(f"overlay: catalogue {row['id']}: {rep} is not the report of the last record of {log} (its frama-c-run: "
                    "line does not run -wp with -wp-report-json= naming it): run the unit again")
            if (last_out or {}).get("wp-json-sha256") != sha256(rep):
                err(f"overlay: catalogue {row['id']}: {rep} is not the report the cc-out: line of the last record of {log} "
                    "binds (wp-json-sha256=): run the unit again")
    root = os.path.realpath(".")
    def where(fc):
        p = os.path.realpath(fc.rsplit(":", 1)[0]) if ":" in fc else ""
        return " UNDER THE PROJECT ROOT" if p == root or p.startswith(root + "/") else ""
    return [f"INFO tools: frama-c={fc}{where(fc)} gcc={gcc} ({n} record{'' if n == 1 else 's'})"
            for (fc, gcc), n in sorted(tools.items())]

def check_patch(d, patch):
    text = open(patch, encoding="utf-8", errors="replace").read()
    targets = re.findall(r"(?m)^\+\+\+ (\S+)", text)
    if not targets:
        err(f"overlay: {patch}: names no file (+++ line)")
    # Refused before anything is written: a target that leaves the tree.
    for t in targets + re.findall(r"(?m)^--- (\S+)", text):
        if t == "/dev/null":
            continue
        if os.path.isabs(t) or ".." in t.split("/"):
            err(f"overlay: {patch}: the target {t} is absolute or holds '..'")
    # A line comment that ends in a backslash (or its trigraph) continues
    # over the next line in C: the annotation would swallow or hide code.
    for line in text.split("\n"):
        if line.startswith("+") and not line.startswith("+++") and \
                re.search(r"//@.*(\\|\?\?/)[ \t\r]*$", line):
            err(f"overlay: {patch}: an added //@ line ends in a line continuation: {line[1:].strip()[:60]}")
    strip = 1 if all(t.startswith("b/") or t == "/dev/null" for t in targets) else 0
    rels = [t[2:] if strip else t for t in targets if t != "/dev/null"]
    with tempfile.TemporaryDirectory(prefix="cc-baseline.") as tmp:
        for rel in rels:
            src = os.path.join(d, rel)
            dst = os.path.join(tmp, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if os.path.isfile(src):
                shutil.copy2(src, dst)
        r = subprocess.run(["patch", "-s", "-f", f"-p{strip}", "-d", tmp, "-i",
                            os.path.abspath(patch)], capture_output=True, text=True)
        if r.returncode != 0:
            err(f"overlay: {patch} does not apply to the pristine files: "
                f"{(r.stdout + r.stderr).strip().splitlines()[:1]}")
        for rel in rels:
            src = os.path.join(d, rel)
            raw = open(src, encoding="utf-8", errors="replace").read() if os.path.isfile(src) else ""
            pristine = norm(raw) if os.path.isfile(src) else []
            got = os.path.join(tmp, rel)
            if os.path.isfile(got):
                before = directive_annotations(raw)
                for a in directive_annotations(open(got, encoding="utf-8", errors="replace").read()):
                    if before.get(a, 0):
                        before[a] -= 1
                        continue
                    err(f"overlay: {patch}: {rel}: an annotation inside a preprocessor directive ({a[:60]}): "
                        "Frama-C's preprocessing drops it, so the overlay says what Frama-C never reads")
            stripped = strip_acsl(open(got, encoding="utf-8", errors="replace").read()) \
                if os.path.isfile(got) else []
            if stripped != pristine:
                first = next((i for i, (a, b) in enumerate(zip(stripped, pristine)) if a != b),
                             min(len(stripped), len(pristine)))
                err(f"overlay: {patch}: {rel} with its ACSL removed differs from the pristine file "
                    f"(first difference at normalised line {first + 1}): the overlay changes C")

args = sys.argv[1:]
if args[0] == "--pin":
    pin(args[1], args[2].rstrip("/") or args[2])
elif args[0] == "--no-rebuild":
    check(args[1], rebuild=False)
else:
    check(args[0])
PYBASE
