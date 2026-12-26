#!/usr/bin/env bash
# cc-baseline-verify.sh — the one anchor of the pristine tree of a cc campaign.
#
#   bin/cc-baseline-verify.sh --pin PREFIX DIR   print the `baseline` object of PREFIX-cc7/toe.json
#   bin/cc-baseline-verify.sh PREFIX             check the tree and the overlay against it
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
# Exit: 0 both hold, and the check prints one line on stdout that says what
# it verified (`baseline: PASS <kind> <anchor> files <n>; overlay: <n>
# patches add ACSL only` or `overlay: no patches`), so a pass is never an
# empty output; 1 the first difference on stderr (or, for --pin, an
# existing baseline); 2 usage error or unreadable toe.json.
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
usage() { echo "usage: bin/cc-baseline-verify.sh --pin PREFIX DIR | PREFIX" >&2; exit 2; }
case "${1:-}" in
    --pin) [ $# -eq 3 ] || usage ;;
    ""|-*) usage ;;
    *) [ $# -eq 1 ] || usage ;;
esac

exec "$PY" - "$@" <<'PYBASE'
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

def err(msg, code=1):
    print(f"cc-baseline-verify: {msg}", file=sys.stderr)
    sys.exit(code)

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

def check(prefix):
    toe = load_toe(prefix, True)
    base = toe.get("baseline")
    d = toe.get("source_dir")
    if not isinstance(base, dict) or not isinstance(d, str):
        err(f"{prefix}-cc7/toe.json has no baseline or no source_dir", 2)
    kind, anchor = base.get("kind"), base.get("anchor")
    if not os.path.isdir(d):
        err(f"source_dir {d}/ is missing")
    if kind == "git":
        r = git(d, "rev-parse", "HEAD")
        head = r.stdout.strip()
        if head != anchor:
            err(f"{d}: HEAD is {head or '<none>'}, the baseline is {anchor}")
        r = git(d, "status", "--porcelain", "--untracked-files=no", "--ignore-submodules=all")
        if r.returncode != 0:
            err(f"git status failed in {d}: {r.stderr.strip()}")
        if r.stdout.strip():
            err(f"{d}: a tracked file differs from the baseline: {r.stdout.splitlines()[0].strip()}")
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
                        err(f"{d}/{path}: the uninitialised submodule is not an empty directory")
                    continue
                r = git(os.path.join(d, path), "rev-parse", "HEAD")
                if r.stdout.strip() != commit:
                    err(f"{d}/{path}: the submodule is at {r.stdout.strip() or '<none>'}, "
                        f"the baseline records {commit}")
                r = git(os.path.join(d, path), "status", "--porcelain", "--untracked-files=no")
                if r.stdout.strip():
                    err(f"{d}/{path}: a tracked file of the submodule differs from the baseline")
    elif kind == "sha256":
        if not isinstance(anchor, str) or not os.path.isfile(anchor):
            err(f"the baseline manifest {anchor} is missing")
        for line in open(anchor, encoding="utf-8"):
            line = line.rstrip("\n")
            if not line:
                continue
            digest, rel = line[:64], line[66:]
            p = os.path.join(d, rel)
            if not os.path.isfile(p):
                err(f"{p}: listed by the baseline, missing")
            if sha256(p) != digest:
                err(f"{p}: differs from the baseline")
    else:
        err(f"{prefix}-cc7/toe.json: baseline.kind is {kind!r}, not git or sha256", 2)
    what = f"baseline: PASS {kind} {anchor} files {base.get('files', '-')}"
    ov = toe.get("overlay_dir")
    if not ov or not os.path.isdir(os.path.join(ov, "patches")):
        print(f"{what}; overlay: no patches")
        return
    pdir = os.path.join(ov, "patches")
    # Every regular file of patches/ is a patch, whatever its name: a file
    # named 0001.txt that changes C is still applied by whoever reads the
    # directory.
    # At any depth: patches/sub/x.patch is applied by whoever walks the tree.
    patches = []
    for r_, dirs, files in os.walk(pdir):
        for n in files:
            p = os.path.join(r_, n)
            if os.path.islink(p) or not os.path.isfile(p):
                err(f"{p}: not a regular file; patches/ holds patches only")
            patches.append(p)
        for n in dirs:
            if os.path.islink(os.path.join(r_, n)):
                err(f"{os.path.join(r_, n)}: a symbolic link; patches/ holds patches only")
    for path in sorted(patches, key=lambda s: s.encode()):
        check_patch(d, path)
    print(f"{what}; overlay: {len(patches)} patch{'' if len(patches) == 1 else 'es'} add ACSL only")

def check_patch(d, patch):
    text = open(patch, encoding="utf-8", errors="replace").read()
    targets = re.findall(r"(?m)^\+\+\+ (\S+)", text)
    if not targets:
        err(f"{patch}: names no file (+++ line)")
    # Refused before anything is written: a target that leaves the tree.
    for t in targets + re.findall(r"(?m)^--- (\S+)", text):
        if t == "/dev/null":
            continue
        if os.path.isabs(t) or ".." in t.split("/"):
            err(f"{patch}: the target {t} is absolute or holds '..'")
    # A line comment that ends in a backslash (or its trigraph) continues
    # over the next line in C: the annotation would swallow or hide code.
    for line in text.split("\n"):
        if line.startswith("+") and not line.startswith("+++") and \
                re.search(r"//@.*(\\|\?\?/)[ \t\r]*$", line):
            err(f"{patch}: an added //@ line ends in a line continuation: {line[1:].strip()[:60]}")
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
            err(f"{patch} does not apply to the pristine files: "
                f"{(r.stdout + r.stderr).strip().splitlines()[:1]}")
        for rel in rels:
            src = os.path.join(d, rel)
            pristine = norm(open(src, encoding="utf-8", errors="replace").read()) \
                if os.path.isfile(src) else []
            got = os.path.join(tmp, rel)
            stripped = strip_acsl(open(got, encoding="utf-8", errors="replace").read()) \
                if os.path.isfile(got) else []
            if stripped != pristine:
                first = next((i for i, (a, b) in enumerate(zip(stripped, pristine)) if a != b),
                             min(len(stripped), len(pristine)))
                err(f"{patch}: {rel} with its ACSL removed differs from the pristine file "
                    f"(first difference at normalised line {first + 1}): the overlay changes C")

args = sys.argv[1:]
if args[0] == "--pin":
    pin(args[1], args[2].rstrip("/") or args[2])
else:
    check(args[0])
PYBASE
