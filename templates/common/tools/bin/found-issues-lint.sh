#!/usr/bin/env bash
# found-issues-lint.sh — the lint of a findings ledger, PREFIX-found-issues.md
# (config/skills/sl-monitoring-sl/references/found-issues-format.md).
#
#   bin/found-issues-lint.sh FILE [--since <git rev>]
#
# One `INFO strict: <why>` or `INFO lenient: <why>` line (the rule that
# decided), then one line per finding, `FAIL <message>` or `WARN <message>`,
# then `FOUND-ISSUES-LINT PASS` or `FOUND-ISSUES-LINT FAIL`. A message quotes
# `FI-<n>` ids, line numbers and counts only, never a title or other text of
# the file (the file is code-aware). It fails:
#   - a file without the status legend near the top (the check that was
#     block 0 of bin/framac-gen-report.sh --lint, which now calls this one);
#   - a defining heading (`## FI-<n> — ` or `## FI-<n>: `) given twice for one
#     number, or a gap in the numbers;
#   - a finding with no `Status:` line, or one whose first word is not
#     CANDIDATE, CONFIRMED or REFUTED;
#   - an Index whose FI set or statuses differ from the sections;
#   - a follow-up heading (`##` or `###`, starting with `FI-<n>`) for a number
#     with no defining heading;
#   - with --since <rev>: a number defined in the file at <rev> that is gone
#     now, or whose title changed (the set at <rev> must be a subset of the
#     set now; a count is not enough).
# It warns, and fails in a new campaign: a follow-up heading ("fold into
# History"); no `## FI-` heading while the file has sections that are no
# finding, legend, Index or positive result (WITNESSED, REVIEWED-CAREFUL,
# DISCHARGED-by-delegation); no `## Index` once there is an FI. A ledger of
# positive results only passes. A new campaign is a cc campaign
# (config/auto-wp.json) whose skill pin (the oldest commit that holds
# config/skills/cleanroom-sl/SKILL.md, the pin of bin/cc-lint.sh --state)
# holds the format file; in a shallow clone or outside a repository,
# PREFIX-cc7/toe.json with an integer depth_format and the format file
# installed. It is also a fips or rmf campaign, C or Rust (a missing or
# unknown driver is rmf, the default of auto-wp.py), whose manifest names an
# auto-wp version that ships the format (`auto_wp_version` 0.12 or later:
# the highest version of the work tree's manifest and of every commit of
# HEAD's history that changed it at its path), whatever the history says; or, for an older manifest, whose ledger was
# born under the format: the most recent commit that added FILE, following
# only renames from another *-found-issues.md, holds the format file; or no
# commit of HEAD's history holds the format file and it is installed; or no
# commit holds FILE yet and the format file is installed. Under an older
# manifest, a ledger committed before a committed format file keeps the
# warnings, and so does one whose birth is not known (outside a repository,
# or at the boundary of a shallow clone). Retroactive by the birth rule: an
# old ledger never committed; one first committed with or after the format
# file; one committed before a format file installed and never committed;
# one deleted and restored in a later commit; one renamed and rewritten
# below the rename similarity of git in one commit: each fails like a new one.
# A missing FILE passes (no finding yet), unless --since holds it. A --since
# rev that does not resolve while HEAD does (no @{upstream}: a first push, or
# a push without -u) compares with the file's whole history: every number any
# commit defined, under its first title. No commit yet compares nothing. Run
# from the project root. An `INFO strict: <why>` or `INFO lenient: <why>`
# line, before the findings, says which rule decided (a commit id or a
# version, never text of the file).
#
# Trusted inputs: config/ (the manifest config/auto-wp.json, the format file,
# the skill pin) and bin/ are the generator's, and the lint trusts them; a
# campaign that edits them can remove the gate outright. The edits it undoes
# are of the manifest once a commit of HEAD's history holds the higher
# value: a lowered or removed auto_wp_version, and a `driver` set to cc (it
# is cc only if the work tree and every such commit say cc). Out of its
# reach, for a monitor outside the project that knows the generator
# version: a version lowered before config/ is first committed (in a
# repository auto-wp.py found), and a shallow clone (`--depth 1`, say) whose
# boundary is above the commit that lowered it.
#
# Under any driver, cc included, the lint is strict when more than 500
# commits of HEAD's history changed the manifest at its path (MANIFEST_CAP):
# a walk that long could hide the generator's version. A merge that took one
# parent's manifest as it was (an upstream merged into a campaign, with no
# config/) is no change and does not count; a merge that differs from every
# parent, or joins two histories of the manifest, does.
#
# Exit: 0 no FAIL line; 1 a FAIL line; 2 usage error (a bad rev).
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
exec "$PY" - "$@" <<'PYFI'
import json, os, re, subprocess, sys

USAGE = "usage: bin/found-issues-lint.sh FILE [--since <git rev>]"
FORMAT = "config/skills/sl-monitoring-sl/references/found-issues-format.md"
PIN_SKILL = "config/skills/cleanroom-sl/SKILL.md"
# The first auto-wp version whose every generated project holds FORMAT: the
# format file came in 567b4b8, an ancestor of 095032b, the one commit of the
# repository that sets VERSION to 0.12.0 (and none sets a later one yet); no
# command of auto-wp.py rewrites the manifest of an existing project.
FORMAT_SINCE = (0, 12)
DEF = re.compile(r"^## FI-([1-9]\d*)(?: —|:) (.*)$")
FOLLOW = re.compile(r"^#{2,3} FI-([1-9]\d*)(?!\d)")
STATUS = re.compile(r"^\s*(?:[-*]\s+)?(?:\*\*)?Status(?:\*\*)?\s*:\s*(?:\*\*)?\s*(.*)$")
WORDS = ("CANDIDATE", "CONFIRMED", "REFUTED")
# The headings of a section that is no finding: the legend, the Index and
# the positive results under their legend status (campaign-close.md).
OTHER_OK = re.compile(r"^## (?:(?:Status )?legend\b|Index\b|WITNESSED\b|REVIEWED-CAREFUL\b|"
                      r"DISCHARGED-by-delegation\b|latent\b)", re.I)
INDEX_ROW = re.compile(r"^\|\s*FI-([1-9]\d*)\s*\|\s*([^|]*?)\s*\|")

def die(msg, code=2):
    print(f"found-issues-lint: {msg}", file=sys.stderr)
    sys.exit(code)

def git(*args):
    try:
        r = subprocess.run(["git", "--no-replace-objects", "--no-optional-locks", *args], capture_output=True,
                           stdin=subprocess.DEVNULL)
    except OSError:
        return None
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else None

def has_legend(text):
    """Block 0 of bin/framac-gen-report.sh --lint, moved: the legend near the
    top says WITNESSED is proven safe and FINDING / FI-* is the defect."""
    head = "\n".join(text.splitlines()[:45]).lower()
    return bool('legend' in head and 'witnessed' in head
                and re.search(r'witnessed[^.\n]*(proven safe|not a bug|discharged proof)', head)
                and re.search(r'(finding|fi-\*|fi-)[^.\n]*(bug|defect)', head))

def parse(text):
    """{defs: {n: [(line, title)]}, follows: [(n, line)], status: {n: (line,
    word or None, has a Status line)}, index: None or (line, [(n, word, line)])}."""
    defs, follows, status, foreign = {}, [], {}, []
    index = None
    cur = None          # the number of the FI section being read
    in_index = False
    fence = False
    for i, l in enumerate(text.split("\n"), 1):
        if re.match(r"^\s*(```|~~~)", l):
            fence = not fence
            continue
        if fence:
            continue
        m = DEF.match(l)
        f = FOLLOW.match(l)
        if m or f or re.match(r"^#{1,2} ", l):
            cur, in_index = None, False
        if m:
            n = int(m.group(1))
            defs.setdefault(n, []).append((i, re.sub(r"\s+", " ", m.group(2)).strip()))
            if n not in status:
                status[n] = (i, None, False)
                cur = n
            continue
        if f:
            follows.append((int(f.group(1)), i))
            continue
        if l.startswith("## ") and not OTHER_OK.match(l):
            foreign.append(i)
        if re.match(r"^## Index\s*$", l):
            in_index = True
            index = (i, [])
            continue
        if in_index:
            r = INDEX_ROW.match(l)
            if r:
                index[1].append((int(r.group(1)), r.group(2).strip(), i))
            continue
        if cur is not None and not status[cur][2]:
            s = STATUS.match(l)
            if s:
                w = re.match(r"[A-Za-z-]+", s.group(1))
                status[cur] = (status[cur][0], w.group(0) if w else "", True)
    return {"defs": defs, "follows": follows, "status": status, "index": index, "foreign": foreign}

def strict(path):
    """(True, why) in a new campaign, else (False, why). cc: a campaign whose
    skill pin (the oldest commit that holds the cleanroom-sl skill, as
    depth_format of bin/cc-lint.sh reads it) holds the format file; in a
    shallow clone or outside a repository, as depth_format does, the
    profile: PREFIX-cc7/toe.json with an integer depth_format, and the format
    file installed. fips and rmf, C or Rust (and a manifest with no usable
    driver, or none: rmf is the default of auto-wp.py): a manifest of an
    auto-wp version that ships the format (FORMAT_SINCE), the highest of
    the work tree's manifest and of every committed one (manifests()),
    whatever the history says; else a ledger born under
    the format (ledger_born_under_format)."""
    try:
        conf = json.load(open("config/auto-wp.json", encoding="utf-8"))
    except (OSError, ValueError):
        conf = None
    conf = conf if isinstance(conf, dict) else {}
    top = git("rev-parse", "--show-toplevel")
    past, capped = manifests(top is not None)
    if capped:
        return True, f"more than {MANIFEST_CAP} commits change the manifest"
    # cc only if the work tree and every committed manifest say cc.
    driver = drv(conf)
    if driver == "cc" and any(drv(c) != "cc" for c in past):
        driver = "rmf"
    if driver != "cc":
        vs = [x for x in [version(conf)] + [version(c) for c in past] if x is not None]
        v = max(vs) if vs else None
        if v is not None and v >= FORMAT_SINCE:
            return True, f"generated by auto-wp {v[0]}.{v[1]}, which ships the found-issues format"
        return ledger_born_under_format(path, top is not None)
    where = None
    if top is None or os.path.realpath(top.strip()) != os.path.realpath("."):
        where = "no repository"
    elif (git("rev-parse", "--is-shallow-repository") or "").strip() != "false":
        where = "shallow repository"
    if where is None:
        pins = [x for x in (git("log", "--diff-filter=A", "--format=%H", "--", PIN_SKILL) or "").split("\n")
                if x.strip()]
        if not pins:
            return False, "no skill pin"
        if git("cat-file", "-e", f"{pins[-1]}:{FORMAT}") is None:
            return False, f"pin {pins[-1][:12]} has no found-issues format"
        return True, f"pin {pins[-1][:12]}"
    m = re.match(r"^(.*)-found-issues\.md$", os.path.basename(path))
    try:
        v = json.load(open(f"{m.group(1)}-cc7/toe.json", encoding="utf-8")).get("depth_format") if m else None
    except (OSError, ValueError, AttributeError):
        v = None
    if isinstance(v, int) and not isinstance(v, bool) and v >= 1 and os.path.isfile(FORMAT):
        return True, f"toe.json; {where}"
    return False, where

MANIFEST_CAP = 500

def version(conf):
    """(major, minor) of the auto_wp_version of a manifest, or None. Nine
    digits at most per part: int() of a longer string can raise."""
    v = conf.get("auto_wp_version") if isinstance(conf, dict) else None
    m = re.match(r"^(\d{1,9})\.(\d{1,9})", v) if isinstance(v, str) else None
    return (int(m.group(1)), int(m.group(2))) if m else None

def drv(conf):
    """The driver of a manifest: cc, fips or rmf (a missing or unknown one is
    rmf, the default of auto-wp.py)."""
    d = conf.get("driver") if isinstance(conf, dict) else None
    return d if d in ("cc", "fips", "rmf") else "rmf"

def manifests(repo):
    """([parsed JSON], capped) of the manifest at every commit of HEAD's
    history that changed its path: --full-history (every side of a merge,
    so a merge that took an older manifest hides no commit) with
    --simplify-merges (a merge that took one parent's manifest as it was,
    such as an upstream with no config/ merged in, is not listed; one that
    differs from every parent, or joins two histories of the manifest, is).
    Its path only: no --follow, which follows copies and would read another
    project's manifest. A commit that deleted it, or holds no JSON, gives
    nothing. capped: more than MANIFEST_CAP such commits (the caller is then
    strict, under any driver). ([], False) outside a repository."""
    if not repo:
        return [], False
    pre = (git("rev-parse", "--show-prefix") or "").strip()
    man = os.path.normpath(pre + "config/auto-wp.json")
    revs = [c for c in (git("log", "--full-history", "--simplify-merges", f"--max-count={MANIFEST_CAP + 1}",
                            "--format=%H", "HEAD", "--", f":(top,literal){man}") or "").split("\n") if c.strip()]
    if len(revs) > MANIFEST_CAP:
        return [], True
    out = []
    for c in revs:
        text = git("show", f"{c}:{man}")
        try:
            if text is not None:
                out.append(json.loads(text))
        except ValueError:
            pass
    return out, False

LEDGER = re.compile(r"(?:^|/)[^/]*-found-issues\.md$")
RENAME_CAP = 50

def birth(full):
    """(commit, path at that commit) of the birth of the current life of
    the ledger whose path from the top of the work tree is `full`: the most
    recent commit of HEAD's history that added it, then, while that commit
    renamed another ledger (`*-found-issues.md`) to it, the most recent add
    of that one before it. Renames only: no copy detection, and no rename
    from a file that is no ledger (a new ledger that resembles an old file is
    still new). A deleted and re-created ledger is born again. None when no
    commit holds it."""
    rev, cur, found = "HEAD", full, None
    for _ in range(RENAME_CAP):
        c = (git("log", "--topo-order", "--diff-filter=A", "--max-count=1", "--format=%H", rev, "--",
                 f":(top,literal){cur}") or "").strip()
        if not c:
            return found
        found = (c, cur)
        ren = (git("diff-tree", "-r", "-z", "-M", "--diff-filter=R", "--name-status", "--no-commit-id", c)
               or "").split("\0")
        old = None
        for i in range(0, len(ren) - 2, 3):
            if ren[i].startswith("R") and ren[i + 2] == cur and LEDGER.search(ren[i + 1]):
                old = ren[i + 1]
        if old is None:
            return found
        rev, cur = f"{c}^", old
    return found

def ledger_born_under_format(path, repo):
    """strict() of fips and rmf: the ledger was born under the format. Its
    birth (birth()) holds the format file; or it holds no format file, no
    commit of HEAD's history ever added one (the format is not tracked) and
    it is installed; or no commit holds the ledger yet and the format file
    is installed. Not new where the birth is not known: outside a
    repository, or a birth at the boundary of a shallow clone (the commit
    that seems to add it may only be the first one fetched). Old ledgers
    that count as new by this rule: one that no commit holds; one first
    committed with, or after, the format file; one committed before a
    format file that is installed and that no commit holds; one deleted and
    restored in a later commit; one renamed and rewritten (below the rename
    similarity of git) in one commit."""
    if not repo:
        return False, "no repository"
    pre = (git("rev-parse", "--show-prefix") or "").strip()
    full = os.path.normpath(pre + os.path.relpath(os.path.abspath(path), os.getcwd()))
    fmt = os.path.normpath(pre + FORMAT)
    installed = os.path.isfile(FORMAT)
    b = birth(full)
    if b is None:
        if installed:
            return True, "a ledger no commit holds yet, format installed"
        return False, "a ledger no commit holds yet, no format installed"
    c = b[0]
    if (git("rev-parse", "--is-shallow-repository") or "").strip() != "false":
        sh = git("rev-parse", "--git-path", "shallow")
        try:
            bound = set(open(sh.strip(), encoding="utf-8").read().split()) if sh else set()
        except OSError:
            bound = None
        if bound is None or c in bound:
            return False, f"shallow repository: birth {c[:12]} unknown"
    if git("cat-file", "-e", f"{c}:{fmt}") is not None:
        return True, f"ledger born at {c[:12]} under the found-issues format"
    tracked = (git("log", "--diff-filter=A", "--max-count=1", "--format=%H", "HEAD", "--",
                   f":(top,literal){fmt}") or "").strip()
    if not tracked and installed:
        return True, f"ledger born at {c[:12]}; the format is installed and no commit holds it"
    return False, f"ledger born at {c[:12]}, before the found-issues format"

HISTORY_CAP = 500

def history(path, since, out):
    """[(n, title, where)] of the FI numbers the file defined before: at
    <since> when it is a commit. When it is not, but HEAD is (no upstream
    yet, or a push without -u), every number any commit of the file's
    history defined, under its first title, since nothing else says what was
    pushed; the last HISTORY_CAP commits. No commit yet: nothing, with an
    INFO line."""
    rel = os.path.relpath(os.path.abspath(path), os.getcwd())
    if git("rev-parse", "--verify", "--quiet", f"{since}^{{commit}}") is not None:
        old = git("show", f"{since}:./{rel}")
        if old is None:
            return []
        return [(n, v[0][1], since) for n, v in sorted(parse(old)["defs"].items())]
    if git("rev-parse", "--verify", "--quiet", "HEAD^{commit}") is None:
        out.append(f"INFO --since {since}: no commit yet: no history to compare")
        return []
    if "@{" not in since:
        die(f"--since {since}: not a commit")
    revs = [x for x in (git("log", f"--max-count={HISTORY_CAP}", "--format=%H", "HEAD", "--", f"./{rel}") or "")
            .split("\n") if x.strip()]
    out.append(f"INFO --since {since}: no such commit: compared with the {len(revs)} commits of the file's history")
    first = {}
    for r in reversed(revs):
        old = git("show", f"{r}:./{rel}")
        if old is None:
            continue
        for n, v in parse(old)["defs"].items():
            first.setdefault(n, (v[0][1], r[:12]))
    return [(n, t, at) for n, (t, at) in sorted(first.items())]

def main(argv):
    since = None
    if len(argv) == 3 and argv[1] == "--since" and argv[2]:
        since = argv[2]
    elif len(argv) != 1 or argv[0].startswith("-"):
        die(USAGE)
    path = argv[0]
    if not os.path.isfile(path):
        # No ledger yet (no finding so far): nothing to check, so Gate ND
        # passes before the first finding; a ledger the history holds and
        # the work tree lost is a clobber.
        info = []
        if since is not None and history(path, since, info):
            print(f"FAIL {path}: removed since {since}")
            print("FOUND-ISSUES-LINT FAIL")
            sys.exit(1)
        for l in info:
            print(l)
        print(f"INFO {path}: no such file: nothing to check")
        print("FOUND-ISSUES-LINT PASS")
        sys.exit(0)
    with open(path, encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    out = []
    def fail(msg):
        out.append(f"FAIL {msg}")
    new, why = strict(path)
    out.append(f"INFO {'strict' if new else 'lenient'}: {why}")
    def soft(msg):
        out.append(f"{'FAIL' if new else 'WARN'} {msg}")
    if not has_legend(text):
        fail("no status legend in the first 45 lines (WITNESSED is proven safe, not a bug; FINDING / FI-* is "
             "the defect: campaign-close.md, found-issues-format.md)")
    p = parse(text)
    defs, status = p["defs"], p["status"]
    for n in sorted(defs):
        if len(defs[n]) > 1:
            fail(f"FI-{n}: defined twice (lines {', '.join(str(i) for i, _ in defs[n])})")
    if defs:
        for n in range(1, max(defs) + 1):
            if n not in defs:
                fail(f"FI-{n}: no defining heading, while FI-{max(defs)} is defined (a gap in the numbers)")
    for n in sorted(status):
        line, word, seen = status[n]
        if not seen:
            fail(f"FI-{n} (line {line}): no Status: line")
        elif word not in WORDS:
            fail(f"FI-{n} (line {line}): the Status: line does not start with CANDIDATE, CONFIRMED or REFUTED")
    for n, line in p["follows"]:
        if n not in defs:
            fail(f"line {line}: a follow-up heading for FI-{n}, which no defining heading names")
        else:
            soft(f"line {line}: follow-up section of FI-{n}; fold into History")
    if p["index"] is None and defs:
        soft("no ## Index section (found-issues-format.md)")
    elif p["index"] is not None:
        iline, rows = p["index"]
        seen = {}
        for n, word, line in rows:
            if n in seen:
                fail(f"Index (line {line}): FI-{n} has two rows")
                continue
            seen[n] = word
            if n not in status:
                fail(f"Index (line {line}): FI-{n} has no section")
            elif status[n][1] in WORDS and word != status[n][1]:
                fail(f"Index (line {line}): FI-{n} is {word if word in WORDS else 'not a status'} in the Index and "
                     f"{status[n][1]} in its section")
        for n in sorted(set(status) - set(seen)):
            fail(f"Index (line {iline}): FI-{n} has no row")
    if p["foreign"]:
        # The run-5 case: sections that are neither a finding, nor the legend,
        # the Index or a positive result. A ledger of positive results only is
        # of the format.
        soft(f"{'no ## FI- heading, and ' if not defs else ''}{len(p['foreign'])} sections that are no finding, "
             f"legend, Index or positive result (line {p['foreign'][0]} first; found-issues-format.md)")
    if since is not None:
        for n, title, at in history(path, since, out):
            if n not in defs:
                fail(f"FI-{n}: defined at {at} and gone (a number is never dropped or renumbered)")
            elif title != defs[n][0][1]:
                fail(f"FI-{n} (line {defs[n][0][0]}): its title differs from that at {at}")
    for l in out:
        print(l)
    bad = any(l.startswith("FAIL ") for l in out)
    print(f"FOUND-ISSUES-LINT {'FAIL' if bad else 'PASS'}")
    sys.exit(1 if bad else 0)

main(sys.argv[1:])
PYFI
