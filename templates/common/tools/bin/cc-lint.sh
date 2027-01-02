#!/usr/bin/env bash
# cc-lint.sh — the format linter and the printers of the cc driver.
#
# The mechanical lower bound of the CC-EAL7-ready process (cleanroom-sl,
# model-acsl-monitoring, cc7-sl). It checks the FORMAT of the campaign's
# records, never whether a verdict is right: that stays with the disjoint
# actors and the human. The formats are pinned in
# config/skills/cc7-sl/references/report-format.md (the evaluation directory),
# config/skills/cleanroom-sl/references/barrier.md (the cleanroom record) and
# config/skills/model-acsl-monitoring/references/overlay-ledgers.md (the overlay
# ledgers); a format is changed there and here together.
#
# Lint modes (exit 0 pass, WARN/INFO allowed; 1 violations; 2 usage or format error;
# 3 not yet written: the inputs of the mode do not exist, in the tree or at HEAD, no rule
# ran, last line CC-LINT NOT-YET-WRITTEN; an input HEAD has and the tree lacks is a FAIL):
#   bin/cc-lint.sh [--phase R|E] PREFIX-cc7                  an evaluation directory  C-C0..C-C19
#   bin/cc-lint.sh --outline FILE [--functions LIST [--exclude LIST]]   an outline   C-O0..C-O5
#   bin/cc-lint.sh --barrier PREFIX [--candidate]            the barrier gate         C-B0..C-B11
#   bin/cc-lint.sh --overlay DIR [--model DIR [--frame] [--callees]]
#                                                            the overlay ledgers      C-V0..C-V19
#     (C-V8 to C-V19 read the campaign of an overlay named PREFIX-acsl only)
# Printers (they compute a value that an agent would otherwise type):
#   bin/cc-lint.sh --rollup PREFIX-cc7                       the roll-up, section 6 of the ETR
#   bin/cc-lint.sh --state PREFIX                            the computed state of the campaign
#   bin/cc-lint.sh --sources PREFIX                          the admissible sources of intent
#   bin/cc-lint.sh --delta PREFIX                            new trust, regressions and changed
#                                                            decisions since HEAD
#   bin/cc-lint.sh --proposals PREFIX [--statement H10.<n>]  what each proposal of step 3 blocks;
#                                                            the Statement of a current one
#   bin/cc-lint.sh --barrier-log ACTOR STAGE TRANSCRIPT PRODUCT [--format claude|opencode|copilot|calls]
#                  [--pin COMMIT] [--mcp NAME]... [--sandbox yes|no] [--model-language lean|rocq]
#                                                            the barrier log of one actor
#   bin/cc-lint.sh --audit PREFIX [--model DIR --actors IDS [--previous DIR | --rebuilt]]
#                                                            the head of AUDIT.md (exit 3, `audit: not
#                                                            yet written`, while AUDIT.md never existed)
#   bin/cc-lint.sh --depth PREFIX [--model DIR] [--previous DIR] [--systems]
#                                                            the depth report of the model C-D0..C-D8
#                                                            (design/more-proofs-4.md §3.5), and
#                                                            C-D10..C-D15 in depth format 2
#   bin/cc-lint.sh --model-names DIR                         the [thm] and idealization names of a
#                                                            Rocq model, for bin/cc-model-check.sh
#   bin/cc-lint.sh --model-decls DIR                         the declarations of a model as the
#                                                            lexer reads them, for bin/cc-model-check.sh
#
# Rules (each finding is one line: FAIL <id> …, WARN <id> … or INFO <id> …; the
# last line of a lint mode is CC-LINT PASS or CC-LINT FAIL):
#   C-C0  layout and toe.json, also against the tree and the computed state; the
#         recomputed audit (precondition: reported alone)
#   C-C1  the scope-honesty statement in the four reports
#   C-C2  READINESS.md sections          C-C3  ETR.md sections (phase E)
#   C-C4  .workunits.tsv shape (precondition of the ledger checks)
#   C-C5  ledger vocabulary (precondition of the ledger checks)
#   C-C6  coverage of the denominator    C-C7  verdicts and exemptions kept apart
#   C-C8  verdict records                C-C9  evidence and re-run files resolve
#   C-C10 prover identity (plane PROOF)  C-C11 no blend of planes
#   C-C12 the roll-up table (phase E)    C-C13 cap annotations (phase E)
#   C-C14 GAPS.tsv and gap documents     C-C15 closure (phase E)
#   C-C16 SOFT-RESIDUAL.md (phase E)     C-C17 DECISIONS.md
#   C-C18 traceability matrix (phase E)  C-C19 cb-monitor-review.md (phase E)
#   C-C20 the depth report pasted in READINESS.md §5 and ETR.md §5.2
#   C-C21 a MODEL discharge names a proved property (phase E)
#   C-C22 a PASS the derived method calls a FAIL (ADV_TDS.6.8C, ADV_FSP.6.2C; WARN)
#   C-C23 PREFIX-found-issues.md, by bin/found-issues-lint.sh (found-issues-format.md)
#   C-C24 environment-requirements.tsv is what the ledgers give, and the ST states it (phase E;
#         design/configuration-requirements.md §3.4)
#   C-O0  outline shape (precondition)   C-O1  four fields     C-O2  oddities
#   C-O3  function list                  C-O4  no math         C-O5  counts (INFO)
#   C-B0  barrier files (precondition)   C-B1  six sections    C-B2  no function named
#   C-B3  current rows   C-B4  outline approval   C-B5  architecture origin, and a
#         human:<name> row for its current digest               C-B6  sources
#   C-B7  no breach and no open incident
#   C-B8  the identified lines of the intent (FAIL on an intent author's
#         candidate of a campaign with a depth format; WARN otherwise)
#   C-B9  a component without a lifecycle or a safety property, or an A<n>
#         line on a component whose state is not stated (WARN)
#   C-B10 a reference not supplied or not a source (WARN)
#   C-B11 a candidate for a gap document with a **Keys:** line (--candidate)
#   C-V0  ledgers present (precondition) C-V1  vocabulary and modules   C-V2  grade caps
#   C-V3  trust ids      C-V4  evidence  C-V5  done
#   C-V6  coverage of the model's graded properties (with --model)
#   C-V7  verdicts.tsv names catalogue rows    C-V8  the profile toe.json follows the overlay
#   C-V9  members and the frame (with --model, a model of the depth format): WARN, FAIL with --frame
#   C-V10 an assumption has a row: the first word of each clause of an annotation
#         against a positive list, ghost code, a contract on the definition of an
#         outline key, a macro with `;`, the cited ids in the row's tcb cell
#   C-V11 a PROVEN or CONFORMS row waits for the outline keys its text names: the
#         contract row of each is CONFORMS, or TOOL-LIMIT and named in its tcb cell
#         (C-V10 and C-V11 with --model: WARN, FAIL with --callees;
#         design/better-formal-model-for-cc-6.md §4)
#   C-V12 a row of a person-only kind (compiler, allocator, toolchain, binding,
#         configuration) needs a current H10.<n> of PREFIX-cc7/DECISIONS.md of its class
#         whose sheet's Statement is the row's, and the reducibility of its kind; kinds
#         allocator (ALLOCATOR_RESERVED, until SDK test 18 of
#         design/wp-allocation-freshness.md) and toolchain (TOOLCHAIN_RESERVED) are
#         reserved; in depth format 2 a configuration row only in the form I<k> (A<n>): …
#         of an assumption of the intent; (b) the object of a proposal is of its class's
#         kinds, (c) no loop-writable row holds a sheet's Statement, (d) no tcb: citation
#         names the object of a proposal of which no row is current, (e) waits: H10.<n>
#         in verdicts.tsv, (f) a citing annotation block is the sheet's acsl block
#         (design/step3-decisions.md §3.2; read without --model and by --state too)
#   C-V13 an allocation is trusted only through an allocator row, with --model: the row
#         names a function outside the scope in the fixed statement; read in the
#         verified print <log>.print.c of each banked run (a banked log with a record
#         and none fails; the source text is an early WARN, its tcb: citations bound
#         to the print): the allocator's contract on its prototype; no freshness
#         ensures on a contract not an outline key's (WARN, FAIL with
#         --callees, FAIL at once beside a \valid of \result, FAIL in the source of a
#         run with no print); every freshness admit is an instance in the window ghost,
#         check, call, admit; cells read with C precedence; each check passed in the
#         WP report <L>.wp.json of the log's last record, bound by wp-json-sha256 on its
#         cc-out: line (design/wp-allocation-freshness.md §3.4)
#   C-V14 asm trust is as accepted: every run record of a banked row has
#         -no-asm-contracts; a statement contract is directly before an asm
#         statement, assigns only, and cites a row of kind compiler whose c
#         block is that statement (design/compiler-level-trust.md §3.3)
#   C-V15 a call with no semantics has a row: every run record makes an
#         implicit declaration an error; no annot:missing-spec warning for a
#         function of a row's text; no function declared by the overlay; a stub
#         or compiler contract with assigns, exits and terminates; a builtin
#         Frama-C knows (bin/cc-builtins.txt) in the run's verified print has
#         no generated clause (the warning of Frama-C patch 0019) and a
#         compiler row
#         (C-V14 and C-V15: WARN, FAIL with --callees; read without --model too)
#   C-V16 the dialect of the build: dialect.tsv, the machdeps under machdep/ and the
#         -machdep, -enums and -std of pp-args.tsv are what bin/framac-dialect.sh computes
#         from dialect-db.json; every record of a banked row follows the record (one
#         -machdep, the current digest); -no-warn-signed-overflow only in a wrap log, with
#         -rte-signed-div-guard (patch 0018), and in version 1 never (WRAP_MODE_RESERVED);
#         no -no-warn-left-shift-negative; no unknown flag, failed probe or carved-out
#         unit; a header function per machdep; a tcb row naming a dialect flag is of kind
#         compiler (design/build-dialect.md §3.11; FAIL; one WARN without dialect-db.json)
#   C-V17 the list of wraps: dialect-wraps.tsv is what --wraps computes from the ISO log's
#         WP report, and each line has a disposition (FAIL)
#   C-V18 the run record: every recipe log of a PROVEN or CONFORMS row holds the
#         records of bin/cc-insert.sh run, which hold what run would hold
#         (design/preprocessed-overlay.md §3.4; FAIL for a unit with an insertion
#         file; `no run record` otherwise WARN, FAIL with --callees)
#   C-V19 configuration requirements, with --model: the register configuration.tsv; read in
#         the verified print of each banked run (<log>.print.c), a clause that restricts a
#         runtime object cites its configuration row, which each row resting on it names and
#         is covered by; build objects are constant; no -main, no -D of it
#         (design/configuration-requirements.md §3.2; FAIL; WARN without a register, and the
#         early reading of the source)
#
# --barrier-log fails closed (barrier.md, *The record*): a shell command is
# accepted only in one of a few exact shapes (any other is a breach), the code
# of an OpenCode `execute` call is read only when it is in an exact grammar
# (otherwise UNVERIFIED), a transcript counts as complete only with its
# harness's terminal event, and a call that cannot be read never removes a
# breach found in another. The reason of a result other than HELD is printed
# on stderr. The log reads the calls of a transcript, not what Lean code did
# when it was built: only the sandbox of bin/cc-actor.sh keeps that code from
# the project, so the log of a Lean role is HELD only with `--sandbox yes`
# (otherwise UNVERIFIED at best, and the log says `cap: R-SANDBOX`).
#
# Run from the project root. The evaluation and roll-up modes read the
# denominator and the dependency map from config/skills/cc-eal7/references/;
# a missing file is exit 2. Test hooks only, not for campaign use:
#   CC_EAL7_REFS    another directory holding dependencies-eal7.tsv and workunits-eal7.tsv
#   CC_DENOMINATOR  another denominator file (the skeleton's denominator.tsv)
#   CC_PROJECT_ROOT the project root that --barrier-log looks for (default: the
#                   current directory), so captured transcripts can be replayed
set -uo pipefail
PY="${ROCQ_PYTHON_BIN:-python3}"
# The directory of this script: C-C23 runs bin/found-issues-lint.sh beside it.
CC_LINT_DIR=$(cd "$(dirname "$0")" && pwd)
export CC_LINT_DIR
[ $# -ge 1 ] || { echo "usage: bin/cc-lint.sh [--phase R|E] DIR | --outline FILE … | --barrier PREFIX … | --overlay DIR … | --rollup DIR | --state PREFIX | --sources PREFIX | --delta PREFIX | --proposals PREFIX … | --barrier-log … | --audit PREFIX …" >&2; exit 2; }
exec "$PY" - "$@" <<'PYLINT'
import bisect, fnmatch, hashlib, html, json, os, re, shlex, subprocess, sys, unicodedata

# --------------------------------------------------------------------------
# shared

class Usage(Exception):
    pass

def die(msg, code=2):
    print(f"cc-lint: {msg}", file=sys.stderr)
    sys.exit(code)

HEX64 = re.compile(r"^[0-9a-f]{64}$")
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}([T ][0-9:]+Z?)?$")

def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()

def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()

def patch_set_digest(d="frama-c-patches"):
    """The digest of the project's patch set, as bin/framac-identity.sh
    computes it and the install step stamps it: sha256sum of apply.sh, of
    0*.patch in byte order and of the three files of the other patches,
    then the sha256 of that output. None when a file is missing."""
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
            out.append(f"{sha256_file(os.path.join(d, n))}  {n}\n")
        except OSError:
            return None
    return hashlib.sha256("".join(out).encode("utf-8", "surrogateescape")).hexdigest()

def read(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()

def cbytes(s):
    return s.encode("utf-8", "surrogateescape")

def lc_sorted(xs):
    return sorted(xs, key=lambda s: s.encode("utf-8", "surrogateescape"))

# The files `rocq compile` writes beside a source X.v (Rocq 9.2, seen in a
# workshop on 2026-12-15): X.vo, X.glob and .X.aux; a failed compile leaves
# the last two. A name of one of these forms is a build product only when
# X.v is in the same directory; otherwise it is an ordinary file
# (design/proove-with-rocq.md 3.2). The same rule is in bin/cc-actor.sh.
# A Rocq solver cache (`lia`, `nia`, `nra`, `psatz` write `.lia.cache`,
# `.nia.cache`, `.nra.cache`, `.csdp.cache`, at the model root rather than beside a
# source) is a build product too (design/2026-12-17-2-fix.md §5j).
# It applies only in a project whose model is in Rocq: in a Lean project an
# X.glob beside an X.v is a file like any other, and every digest is what it
# was before Rocq models (test_T17_lean_digests_keep_build_product_names).
ROCQ_PRODUCT = re.compile(r"^(?:(?P<a>.+)\.(?:vo|glob)|\.(?P<b>.+)\.aux)$")
# The model language of the digests: --barrier-log sets it from its
# --model-language for a model role; otherwise config/auto-wp.json says.
DIGEST_LANGUAGE = None

def build_product(name, names):
    """True when `name` is a build product of a Rocq source among `names`,
    the entries of the same directory, or a Rocq solver cache."""
    if name.endswith(".cache"):
        return True
    m = ROCQ_PRODUCT.match(name)
    return bool(m) and f"{m.group('a') or m.group('b')}.v" in names

def dir_listing(d, skip_audit=True):
    """The sha256sum listing of a directory: regular files, paths relative to
    it, sorted under LC_ALL=C, without .lake/, the top-level AUDIT.md and,
    when the model language is rocq, the build products of a Rocq source."""
    rels = []
    rocq = (DIGEST_LANGUAGE or model_language()) == "rocq"
    for root, dirs, files in os.walk(d):
        dirs[:] = [x for x in dirs if x != ".lake"]
        names = set(files)
        for n in files:
            p = os.path.join(root, n)
            if os.path.islink(p) or not os.path.isfile(p) or (rocq and build_product(n, names)):
                continue
            rel = os.path.relpath(p, d)
            if skip_audit and rel == "AUDIT.md":
                continue
            rels.append(rel)
    return "".join(f"{sha256_file(os.path.join(d, r))}  {r}\n" for r in lc_sorted(rels))

def digest(p):
    """A file's sha256, or a directory's (A.9), or None."""
    if os.path.isdir(p):
        return sha256_bytes(cbytes(dir_listing(p)))
    if os.path.isfile(p):
        return sha256_file(p)
    return None

def tsv(path, comments=False):
    """(header, rows) of a TSV file. Only the traceability matrix has comment
    lines (B.6, comments=True); in every other ledger a '#' line is a row, so
    a commented-out row is a malformed row, never a silent deletion."""
    lines = [l for l in read(path).split("\n")]
    if lines and lines[-1] == "":
        lines.pop()
    body = [l for l in lines if l and not (comments and l.startswith("#"))]
    if not body:
        return None, []
    return body[0].split("\t"), [l.split("\t") for l in body[1:]]

def md_rows(text):
    """Cells of the Markdown table rows of a text, as lists."""
    out = []
    for line in text.split("\n"):
        s = line.strip()
        if not s.startswith("|"):
            continue
        s = s[1:-1] if s.endswith("|") and len(s) > 1 else s[1:]
        cells = [c.strip() for c in s.split("|")]
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
            continue
        out.append(cells)
    return out

def md_visible(text):
    """Markdown as a reader sees it: HTML comments and the lines of fenced
    code blocks are blanked, the line count is kept. A heading or a pinned
    line inside either does not count."""
    text = re.sub(r"<!--.*?-->", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    out, fence = [], None
    for l in text.split("\n"):
        m = re.match(r"^\s{0,3}(`{3,}|~{3,})", l)
        if fence is None and m:
            fence = m.group(1)[0] * len(m.group(1))
            out.append("")
            continue
        if fence is not None:
            if l.strip().startswith(fence) and set(l.strip()) <= {fence[0]}:
                fence = None
            out.append("")
            continue
        out.append(l)
    return "\n".join(out)

def headings(text):
    text = md_visible(text)
    return [(i, l.rstrip()) for i, l in enumerate(text.split("\n")) if re.match(r"#{1,6} ", l)]

def sections_in_order(text, pinned):
    """The pinned headings that are missing, or out of order (8: a heading
    matches when it starts with the pinned words)."""
    hs = [h for _, h in headings(text)]
    i, missing = 0, []
    for p in pinned:
        j = i
        while j < len(hs) and not hs[j].startswith(p):
            j += 1
        if j == len(hs):
            missing.append(p)
        else:
            i = j + 1
    return missing

def section_text(text, start):
    """The text under the first heading that starts with `start`, up to the
    next heading of the same or a higher level."""
    lines = md_visible(text).split("\n")
    for i, l in enumerate(lines):
        if l.startswith(start):
            level = len(l) - len(l.lstrip("#"))
            out = []
            for m in lines[i + 1:]:
                mm = re.match(r"(#{1,6}) ", m)
                if mm and len(mm.group(1)) <= level:
                    break
                out.append(m)
            return "\n".join(out)
    return None

def section_raw(text, start):
    """section_text, with its fenced code blocks kept (the headings are read
    as a reader sees them: md_visible keeps the line breaks)."""
    vis, raw = md_visible(text).split("\n"), text.split("\n")
    if len(vis) != len(raw):
        return None
    for i, l in enumerate(vis):
        if l.startswith(start):
            level = len(l) - len(l.lstrip("#"))
            out = []
            for j in range(i + 1, len(vis)):
                mm = re.match(r"(#{1,6}) ", vis[j])
                if mm and len(mm.group(1)) <= level:
                    break
                out.append(raw[j])
            return "\n".join(out)
    return None

def whole_word(word, text, flags=0):
    return re.search(r"(?<![A-Za-z0-9_])" + re.escape(word) + r"(?![A-Za-z0-9_])", text, flags)

def id_in(ident, text):
    """An id as a whole word: H3.1 is not found in H3.10, ASE_REQ.2 not in ASE_REQ.21."""
    return re.search(r"(?<![A-Za-z0-9_.\-])" + re.escape(ident) + r"(?![A-Za-z0-9_]|\.\d|-\d)", text)

def git(cwd, *args):
    return subprocess.run(["git", "--no-optional-locks", "-C", cwd, *args],
                          capture_output=True)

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

# The exit status of a lint mode whose inputs do not exist yet (no rule ran):
# not 0, so that no gate reads it as a pass, and not 1, so that a supervisor
# can tell "not written" from a violation.
RC_NOT_YET_WRITTEN = 3
# A WARN rule that repeats more than this many lines is printed as its first
# lines and a count (the C-V10 and C-V11 floods hid the FAIL lines of the
# overlay record; CHANGELOG, Unreleased). CC_LINT_ALL_WARN=1 prints them all.
WARN_SHOWN = 20
WARN_FLOOD = ("C-V10", "C-V11")

class Report:
    def __init__(self):
        self.lines = []
        self.failed = False
        self.rules = set()
        self.unwritten = []
    def fail(self, rule, msg):
        self.lines.append(f"FAIL {rule} {msg}")
        self.failed = True
        self.rules.add(rule)
    def warn(self, rule, msg):
        self.lines.append(f"WARN {rule} {msg}")
    def info(self, rule, msg):
        self.lines.append(f"INFO {rule} {msg}")
    def raw(self, line):
        self.lines.append(line)
    def not_written(self, what):
        """The inputs of the mode do not exist yet: no rule is run on them."""
        self.unwritten.append(what)
    def printed(self):
        """The lines as printed: FAIL lines in full; a WARN rule of WARN_FLOOD
        past WARN_SHOWN lines as its first lines and one count line."""
        if os.environ.get("CC_LINT_ALL_WARN") == "1":
            return list(self.lines)
        seen, total = {}, {}
        for l in self.lines:
            m = re.match(r"WARN (C-V1[01]) ", l)
            if m:
                total[m.group(1)] = total.get(m.group(1), 0) + 1
        out = []
        for l in self.lines:
            m = re.match(r"WARN (C-V1[01]) ", l)
            if m and m.group(1) in WARN_FLOOD and total[m.group(1)] > WARN_SHOWN:
                k = m.group(1)
                seen[k] = seen.get(k, 0) + 1
                if seen[k] <= WARN_SHOWN:
                    out.append(l)
                elif seen[k] == WARN_SHOWN + 1:
                    out.append(f"WARN {k} and {total[k] - WARN_SHOWN} more WARN {k} lines "
                               f"({total[k]} in all; CC_LINT_ALL_WARN=1 prints them all)")
                continue
            out.append(l)
        return out
    def finish(self):
        for l in self.printed():
            print(l)
        if not self.failed and self.unwritten:
            for w in self.unwritten:
                print(f"NOT-YET-WRITTEN {w}")
            print("CC-LINT NOT-YET-WRITTEN")
            sys.exit(RC_NOT_YET_WRITTEN)
        print("CC-LINT FAIL" if self.failed else "CC-LINT PASS")
        sys.exit(1 if self.failed else 0)

# --------------------------------------------------------------------------
# the package data (cc-eal7)

def refs_dir():
    return os.environ.get("CC_EAL7_REFS") or "config/skills/cc-eal7/references"

def load_denominator():
    path = os.environ.get("CC_DENOMINATOR") or os.path.join(refs_dir(), "workunits-eal7.tsv")
    if not os.path.isfile(path):
        die(f"missing the denominator {path} (the cc-eal7 skill is not installed?)")
    header, rows = tsv(path)
    if header != ["work_unit", "component", "class", "source"]:
        die(f"{path}: not a denominator (header {header})")
    den = {}
    order = []
    for r in rows:
        if len(r) != 4:
            die(f"{path}: a row without four cells: {r}")
        den[r[0]] = {"component": r[1], "class": r[2], "source": r[3]}
        if r[1] not in order:
            order.append(r[1])
    return den, order

def load_deps():
    path = os.path.join(refs_dir(), "dependencies-eal7.tsv")
    if not os.path.isfile(path):
        die(f"missing the dependency map {path} (the cc-eal7 skill is not installed?)")
    header, rows = tsv(path)
    if header != ["component", "depends_on", "part3_edge"]:
        die(f"{path}: not a dependency map (header {header})")
    deps = {}
    for r in rows:
        if len(r) != 3:
            die(f"{path}: a row without three cells: {r}")
        deps.setdefault(r[0], []).append(r[1])
    return deps

# --------------------------------------------------------------------------
# the campaign's files

CORPUS_IDS = ["CC2022-P1", "CC2022-P2", "CC2022-P3", "CC2022-P4", "CC2022-P5", "CEM2022"]
STATEMENT = ("This is a CC-EAL7-ready assessment, not a certification. No certificate is "
             "granted or implied: a real certification requires a certification body "
             "working with a licensed evaluation facility.")
ARCH_SECTIONS = ["## 1. Purpose and roles", "## 2. Data model", "## 3. Structure",
                 "## 4. Identity and trust model", "## 5. Lifecycle and state",
                 "## 6. Intended security properties"]
UNSOURCED = "Not stated in the documentation."
BARRIER_HEADER = ["file", "sha256", "origin", "sources", "actor", "approved_by", "date"]
ROLES = ("screener", "intent-author", "model-author", "model-auditor", "intent-reviewer")
MODEL_ROLES = ("model-author", "model-auditor")
# The intent reviewer is a code-blind session like the others (it has a
# launch record and a barrier log), but it is advisory: it is named by no
# row of the barrier file (C-B0 refuses one), so it is behind no model, it
# opens no incident and its record caps nothing.
HEAD_KEYS = ["outline-sha256", "architecture-sha256", "model-sha256", "actors",
             "barrier", "prompts", "sandbox", "records", "changed-modules"]

class Campaign:
    def __init__(self, prefix):
        self.prefix = prefix.rstrip("/")
        self.cc7 = f"{self.prefix}-cc7"
        self.outline = f"{self.prefix}-fun.json"
        self.architecture = f"{self.prefix}-architecture.md"
        self.barrier = f"{self.prefix}-barrier.tsv"
        self.formal = f"{self.prefix}-formal"
        self.intent = f"{self.prefix}-intent"
        self.repro = f"{self.cc7}/repro"
        self._toe = None
    def candidate(self, which):
        if which == "outline":
            c = f"{self.prefix}-fun.next.json"
            return c if os.path.isfile(c) else self.outline
        c = f"{self.prefix}-architecture.next.md"
        return c if os.path.isfile(c) else self.architecture
    def toe(self):
        if self._toe is None:
            p = f"{self.cc7}/toe.json"
            try:
                self._toe = json.loads(read(p)) if os.path.isfile(p) else {}
            except ValueError:
                self._toe = {}
            if not isinstance(self._toe, dict):
                self._toe = {}
        return self._toe
    def model_dir(self):
        m = self.toe().get("model_dir")
        return m if isinstance(m, str) and m else self.formal
    def overlay_dir(self):
        o = self.toe().get("overlay_dir")
        return o if isinstance(o, str) and o else None

def barrier_rows(path):
    """(header, rows as dicts, problems) of a barrier file."""
    if not os.path.isfile(path):
        return None, [], ["missing"]
    text = read(path)
    lines = [l for l in text.split("\n") if l != ""]
    if not lines:
        return None, [], ["empty"]
    header = lines[0].split("\t")
    rows, problems = [], []
    for n, l in enumerate(lines[1:], start=2):
        cells = l.split("\t")
        if len(cells) != 7:
            problems.append(f"line {n}: {len(cells)} cells, not 7")
            continue
        r = dict(zip(BARRIER_HEADER, cells))
        r["line"] = n
        rows.append(r)
    return header, rows, problems

APPROVED = re.compile(r"^(-|screener|rejected:[123]|breach:[12]|dead:[12]|human:\S.*)$")

def barrier_enum_problems(rows):
    out = []
    for r in rows:
        n = r["line"]
        if r["origin"] not in ("code", "documentation", "human", "-"):
            out.append(f"line {n}: origin {r['origin']!r}")
        if not APPROVED.match(r["approved_by"]):
            out.append(f"line {n}: approved_by {r['approved_by']!r}")
        if r["sha256"] != "-" and not HEX64.match(r["sha256"]):
            out.append(f"line {n}: sha256 {r['sha256']!r}")
        if r["sources"] != "-" and not HEX64.match(r["sources"]):
            out.append(f"line {n}: sources {r['sources']!r}")
        if r["actor"] != "-" and not re.match(r"^(screener|intent-author|model-author|model-auditor)-\d+$", r["actor"]):
            out.append(f"line {n}: actor {r['actor']!r}")
        if not DATE.match(r["date"]):
            out.append(f"line {n}: date {r['date']!r}")
        if not r["file"]:
            out.append(f"line {n}: empty file cell")
        if re.match(r"^(breach|dead):", r["approved_by"]) and (r["sha256"] != "-" or r["origin"] != "-"):
            out.append(f"line {n}: an incident row ({r['approved_by']}) with sha256 or origin other than -")
    return out

def is_incident(r):
    return r["sha256"] == "-" and re.match(r"^(breach|dead):[12]$", r["approved_by"])

def current_rows(rows, key, dig):
    return [r for r in rows if r["file"] == key and dig is not None and r["sha256"] == dig]

def approved_by(cur, who):
    """who: 'screener', 'human' or 'any'."""
    for r in cur:
        a = r["approved_by"]
        if who in ("screener", "any") and a == "screener":
            return True
        if who in ("human", "any") and a.startswith("human:"):
            return True
    return False

def human_rows(rows):
    return [r for r in rows if r["approved_by"].startswith("human:")]

# The simulated AO (design/intent-approval-gate.md §6): the name of the row
# `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated` writes,
# and the By of the decision it sets. It passes C-B5 (the hold lifts) and
# never lifts cap H2: it is an agent's approval, on a person's instruction.
SIMULATED_AO = "agent-simulated"

def simulated_by(row):
    """A DECIDED row signed with the simulated AO's word (SIMULATED_AO). It is
    a label, not provenance: it counts as a person's on no row. H2 (the
    simulated AO) and an H9.<n> row (the bench) accept it, each with its cap
    kept; H6 accepts the bench AO's push as before; every other H# row fails
    C-C17 on it, and no cap or acceptance rests on it (h10_rows, h8_state,
    the H3.<n> and H5 readers)."""
    return (row or {}).get("By", "").casefold() == SIMULATED_AO

def person_approved(cur):
    """A current human: row that is a person's, not the simulated AO's."""
    return any(r["approved_by"].startswith("human:") and r["approved_by"] != "human:" + SIMULATED_AO
               for r in cur)

def parse_log(path):
    if not os.path.isfile(path):
        return None
    log = {"lines": []}
    for l in read(path).split("\n"):
        m = re.match(r"^([a-z0-9-]+): (.*)$", l)
        if m and m.group(1) in ("actor", "stage", "pin", "prompt-sha256", "staged-sha256",
                                "product-sha256", "transcript-sha256", "tool-calls", "api-error",
                                "sandbox", "cap", "dead", "result"):
            log[m.group(1)] = m.group(2).strip()
        elif l.strip():
            log["lines"].append(l.strip())
    return log

# --------------------------------------------------------------------------
# admissible sources (A.2)

DOC_EXT = {".md", ".rst", ".adoc", ".tex", ".pdf", ".txt", ".html", ".htm"}
MAX_SOURCE = 2 * 1024 * 1024

def git_blob_id(path):
    data = open(path, "rb").read()
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()

class Baseline:
    def __init__(self, toe):
        self.ok = False
        self.source_dir = toe.get("source_dir")
        b = toe.get("baseline")
        self.kind = b.get("kind") if isinstance(b, dict) else None
        self.anchor = b.get("anchor") if isinstance(b, dict) else None
        self.blobs, self.manifest = {}, {}
        if not isinstance(self.source_dir, str):
            return
        if self.kind == "git" and isinstance(self.anchor, str):
            r = git(self.source_dir, "ls-tree", "-r", "-z", self.anchor)
            if r.returncode == 0:
                for ent in r.stdout.split(b"\0"):
                    if not ent:
                        continue
                    meta, _, path = ent.partition(b"\t")
                    parts = meta.split()
                    if len(parts) == 3 and parts[1] == b"blob":
                        self.blobs[path.decode("utf-8", "surrogateescape")] = parts[2].decode()
                self.ok = True
        elif self.kind == "sha256" and isinstance(self.anchor, str) and os.path.isfile(self.anchor):
            for l in read(self.anchor).split("\n"):
                if len(l) > 66:
                    self.manifest[l[66:]] = l[:64]
            self.ok = True
    def unchanged(self, rel_in_dir, path):
        """The file belongs to the baseline with unchanged content."""
        if self.kind == "git":
            blob = self.blobs.get(rel_in_dir)
            return blob is not None and git_blob_id(path) == blob
        if self.kind == "sha256":
            d = self.manifest.get(rel_in_dir)
            return d is not None and sha256_file(path) == d
        return False

INSTRUCTION_FILES = {"AGENTS.MD", "CLAUDE.MD", "CLAUDE.LOCAL.MD", "GEMINI.MD"}
INSTRUCTION_DIRS = {".claude", ".opencode", ".github", ".copilot", ".agents"}

def instruction_file(path):
    """A file a harness loads as instructions when a session reads in its
    directory: never a source of intent, under any tree, with any approval.
    Base names AGENTS.md, CLAUDE.md, CLAUDE.local.md and GEMINI.md in any
    case, and every file under a .claude/, .opencode/, .github/, .copilot/
    or .agents/ directory (GitHub Copilot CLI reads the last three)."""
    parts = os.path.normpath(path).split(os.sep)
    return parts[-1].upper() in INSTRUCTION_FILES or \
        any(x.lower() in INSTRUCTION_DIRS for x in parts[:-1])

def doc_allowed(path):
    """(True, None) when on the documentation allow-list; else (False, why)."""
    base = os.path.basename(path)
    ext = os.path.splitext(base)[1].lower()
    if instruction_file(path):
        return False, "instruction file"
    if base == "CMakeLists.txt" or re.match(r"^(meson.*|requirements.*|constraints.*)\.txt$", base):
        return False, "build file"
    man = False
    if re.fullmatch(r"\.[1-9]", ext):
        parent = os.path.basename(os.path.dirname(path))
        if parent == "man" or re.fullmatch(r"man\d", parent):
            man = True
        else:
            try:
                with open(path, "rb") as f:
                    man = f.readline().startswith(b".TH")
            except OSError:
                man = False
    if not (ext in DOC_EXT or base.startswith("README") or man):
        return False, "not documentation"
    try:
        size = os.path.getsize(path)
    except OSError:
        return False, "unreadable"
    if size > MAX_SOURCE:
        return False, "size"
    if ext in (".html", ".htm"):
        data = open(path, "rb").read()
        head = data[:4096]
        if b'<meta name="generator"' in head or b"Generated by" in head \
                or b'class="fragment"' in data or b'class="line"' in data:
            return False, "generated"
    return True, None

def safe_under(path, roots):
    """The path, relative to the project root, has no '..' and no symbolic
    link on the way, and lies under one of the roots."""
    if os.path.isabs(path) or ".." in path.split("/"):
        return None
    cur = ""
    for part in path.split("/"):
        cur = os.path.join(cur, part) if cur else part
        if os.path.islink(cur):
            return None
    real = os.path.realpath(path)
    for root in roots:
        if root and os.path.isdir(root) and (real + "/").startswith(os.path.realpath(root) + "/"):
            return root
    return None

def compute_sources(c, info=None):
    """The admissible sources (A.2): [(digest, path relative to the root)]."""
    toe = c.toe()
    base = Baseline(toe)
    _, rows, _ = barrier_rows(c.barrier)
    humans = {(r["file"], r["sha256"]) for r in human_rows(rows)}
    out = {}
    d = base.source_dir
    if isinstance(d, str) and (os.path.isabs(d) or os.path.normpath(d).split(os.sep)[0] == ".."):
        # C-B6 admits no path that is absolute or holds `..`: a source tree
        # outside the project root has no admissible source.
        if info is not None:
            info.append(f"INFO {d}: source_dir is outside the project root; none of its files is listed")
        d = None
    if isinstance(d, str) and os.path.isdir(d):
        for root, dirs, files in os.walk(d):
            dirs[:] = [x for x in dirs if x != ".git" and not os.path.islink(os.path.join(root, x))]
            for n in files:
                p = os.path.join(root, n)
                if os.path.islink(p) or not os.path.isfile(p) or n == ".git":
                    continue
                rel = os.path.relpath(p, d)
                path = os.path.normpath(p)
                if instruction_file(p):
                    continue
                ok, why = doc_allowed(p)
                if ok:
                    if base.unchanged(rel, p):
                        out[path] = sha256_file(p)
                    continue
                if why in ("size", "generated") and info is not None:
                    info.append(f"INFO {path}: left out ({why})")
                dg = None
                for (f, s) in humans:
                    if f == path:
                        dg = dg or sha256_file(p)
                        if s == dg and base.unchanged(rel, p):
                            out[path] = dg
    if os.path.isdir(c.intent):
        for root, dirs, files in os.walk(c.intent):
            for n in files:
                p = os.path.normpath(os.path.join(root, n))
                if os.path.islink(p) or not os.path.isfile(p) or instruction_file(p):
                    continue
                dg = sha256_file(p)
                if (p, dg) in humans and safe_under(p, [c.intent]):
                    out[p] = dg
    return [(out[p], p) for p in lc_sorted(out)]

def sources_text(c, info=None):
    return "".join(f"{dg}  {p}\n" for dg, p in compute_sources(c, info))

# --------------------------------------------------------------------------
# the outline (C-O0..C-O5)

MATH_FAIL = ["∀", "∃", "⊢", "\\forall", "\\exists", "\\result", "\\valid"]

def lint_outline(path, functions=None, exclude=None, rep=None):
    rep = rep or Report()
    dups = []
    def no_dup(pairs):
        keys = [k for k, _ in pairs]
        dups.extend(k for k in set(keys) if keys.count(k) > 1)
        return dict(pairs)
    try:
        data = json.loads(read(path), object_pairs_hook=no_dup)
    except (OSError, ValueError) as e:
        rep.fail("C-O0", f"{path}: not readable JSON ({e})")
        return rep, None
    if dups:
        rep.fail("C-O0", f"{path}: duplicate keys {', '.join(lc_sorted(set(dups)))} (the last one would win)")
        return rep, None
    if not isinstance(data, dict) or set(data) != {"fun", "oddities"} \
            or not isinstance(data.get("fun"), dict) or not isinstance(data.get("oddities"), dict):
        rep.fail("C-O0", f"{path}: not an object with exactly the keys fun and oddities, both objects")
        return rep, None
    fun, odd = data["fun"], data["oddities"]
    for k, v in fun.items():
        if not isinstance(v, dict) or set(v) != {"description", "input", "output", "assumptions"}:
            have = sorted(v) if isinstance(v, dict) else type(v).__name__
            rep.fail("C-O1", f"fun[{k!r}]: keys {have}, not description/input/output/assumptions")
            continue
        for f in ("description", "input", "output", "assumptions"):
            if not isinstance(v[f], str) or not v[f].strip():
                rep.fail("C-O1", f"fun[{k!r}].{f}: not a non-empty string")
    for k, v in odd.items():
        if k not in fun:
            rep.fail("C-O2", f"oddities[{k!r}]: not a key of fun")
        if not isinstance(v, str) or not v.strip():
            rep.fail("C-O2", f"oddities[{k!r}]: not a non-empty string")
    if functions is not None:
        listed = {l.strip() for l in read(functions).split("\n") if l.strip()}
        excluded = {l.strip() for l in read(exclude).split("\n") if l.strip()} if exclude else set()
        if not listed:
            rep.fail("C-O3", f"{functions}: an empty function list (the command that wrote it found no "
                             "function: is Universal Ctags installed?)")
        for k in lc_sorted(fun):
            if k not in listed:
                rep.fail("C-O3", f"fun[{k!r}]: not in the function list (invented)")
        for n in lc_sorted(listed - excluded):
            if n not in fun:
                rep.fail("C-O3", f"{n}: in the function list, no entry in fun (missing)")
    files, arrows = 0, 0
    for k, v in fun.items():
        if not isinstance(v, dict):
            continue
        text = "\n".join(x for x in v.values() if isinstance(x, str))
        for tok in MATH_FAIL:
            if tok in text:
                rep.fail("C-O4", f"fun[{k!r}]: math token {tok!r}")
        for l in text.split("\n"):
            if re.match(r"\s*(theorem|lemma)\b", l):
                rep.fail("C-O4", f"fun[{k!r}]: a line starts with {l.split()[0]!r}")
        if ":=" in text:
            rep.warn("C-O4", f"fun[{k!r}]: ':=' (math, or quoted C?)")
        if re.search(r"\b[\w./-]+\.(c|h|cc|cpp|hpp)\b", text):
            files += 1
        if any(t in text for t in ("->", "::", "#include", "#define")):
            arrows += 1
    rep.info("C-O5", f"{len(fun)} entries; {files} name a source file; {arrows} contain ->, ::, #include or #define")
    return rep, data

# --------------------------------------------------------------------------
# the barrier gate (C-B0..C-B7)

# --------------------------------------------------------------------------
# the identified lines of the intent (design/more-proofs-4.md §3.2; their
# home is cleanroom-sl/references/architecture-outline.md)

DASH = " \u2014 "
C_LINE = re.compile(r"- C([1-9]\d*) \u2014 (\S[^:]*?): (\S.*)")
X_LINE = re.compile(r"- X([1-9]\d*) \u2014 C([1-9]\d*) \u2014 (\S[^:]*?): (\S.*?); reference: (\S.*)")
S_LINE = re.compile(r"- C([1-9]\d*) \u2014 state: (\S.*)")
P_LINE = re.compile(r"- P([1-9]\d*) \u2014 C([1-9]\d*) \u2014 (safety|liveness) \u2014 (\S[^:]*?): (\S.*)")
# Depth format 2 (design/better-formal-model-for-cc-6.md §5.2): the fifth
# kind, an assumption on the environment, in section 4.
A_LINE = re.compile(r"- A([1-9]\d*) \u2014 C([1-9]\d*) \u2014 (\S[^:]*?): (\S.*)")
ID_START = re.compile(r"\s*[-*+]\s+\**`?([CXP])(\d+)\b")
ID_START_A = re.compile(r"\s*[-*+]\s+\**`?(A)(\d+)\b")

class Intent:
    """The identified lines of an architecture text: components C<n>,
    references X<n>, state lines, properties P<n>, and in depth format 2
    (fmt) the assumptions A<n> of section 4; the problems of rule C-B8
    (malformed, duplicate, unresolved, missing); class and kind."""
    def __init__(self, text, fmt=1):
        self.components, self.refs, self.states, self.props = {}, {}, {}, {}
        self.assumptions = {}
        self.problems = []
        self.identified = 0
        dup = set()
        five = isinstance(fmt, int) and fmt >= 2
        for si, head in ((2, "3"),) + (((3, "4"),) if five else ()) + ((4, "5"), (5, "6")):
            body = section_text(text, ARCH_SECTIONS[si]) or ""
            for l in body.split("\n"):
                m0 = (ID_START_A if head == "4" else ID_START).match(l)
                if not m0:
                    continue
                self.identified += 1
                line = l.rstrip()
                kind = m0.group(1)
                if head == "3" and kind == "C" and (m := C_LINE.fullmatch(line)) and \
                        not m.group(2).startswith("state"):
                    self.add(self.components, int(m.group(1)), (m.group(2), m.group(3)), "C", dup)
                elif head == "3" and kind == "X" and (m := X_LINE.fullmatch(line)):
                    self.add(self.refs, int(m.group(1)), (int(m.group(2)), m.group(3), m.group(4), m.group(5)),
                             "X", dup)
                elif head == "4" and kind == "A" and (m := A_LINE.fullmatch(line)):
                    self.add(self.assumptions, int(m.group(1)), (int(m.group(2)), m.group(3), m.group(4)), "A", dup)
                elif head == "5" and kind == "C" and (m := S_LINE.fullmatch(line)):
                    self.add(self.states, int(m.group(1)), m.group(2), "state line of C", dup)
                elif head == "6" and kind == "P" and (m := P_LINE.fullmatch(line)):
                    self.add(self.props, int(m.group(1)), (int(m.group(2)), m.group(3), m.group(4), m.group(5)),
                             "P", dup)
                else:
                    self.problems.append(f"section {head}: a line that is not a well-formed identified line of "
                                         f"that section: {plain(line, 80)!r}")
        for n, (cm, *_r) in sorted(self.refs.items()):
            if cm not in self.components:
                self.problems.append(f"X{n} names C{cm}, which no component line of section 3 declares")
        for n, (cm, *_r) in sorted(self.assumptions.items()):
            if cm not in self.components:
                self.problems.append(f"A{n} names C{cm}, which no component line of section 3 declares")
        for n in sorted(self.states):
            if n not in self.components:
                self.problems.append(f"the state line of C{n} names no component of section 3")
        for n in sorted(self.components):
            if n not in self.states:
                self.problems.append(f"C{n} has no state line in section 5")
        for n, (cm, kind, *_r) in sorted(self.props.items()):
            if cm not in self.components:
                self.problems.append(f"P{n} names C{cm}, which no component line of section 3 declares")
        if self.identified and not self.props:
            self.problems.append("section 6 has no P<n> line")
    def add(self, table, n, value, what, dup):
        if n in table:
            if (what, n) not in dup:
                dup.add((what, n))
                self.problems.append(f"{what}{n} is declared twice" if what != "state line of C"
                                     else f"C{n} has two state lines")
            return
        table[n] = value
    def klass(self, n):
        """stateful, stateless (`none`) or unspecified (`Not stated`)."""
        v = self.states.get(n)
        if v is None or v.strip() == UNSOURCED:
            return "unspecified"
        return "stateless" if v.strip() == "none" else "stateful"
    def safety(self, n):
        return [p for p, (cm, kind, *_r) in sorted(self.props.items()) if cm == n and kind == "safety"]

def source_paths(c):
    """The paths of the current output of --sources (C-B10)."""
    out = set()
    for l in sources_text(c).split("\n"):
        m = re.match(r"^[0-9a-f]{64}  (.+)$", l)
        if m:
            out.add(m.group(1))
    return out

def intent_rules(c, arch_p, rows, dig, candidate, rep):
    """C-B8 to C-B10. C-B8 fails exactly when the campaign has a depth
    format, the candidate PREFIX-architecture.next.md exists and is the text
    checked, and its current text row names an intent author; otherwise it
    warns (a legacy text, or a person's)."""
    fmt, _ = depth_format(c.prefix)
    it = Intent(read(arch_p), fmt)
    texts = [r for r in rows if r["file"] == "architecture" and r["sha256"] == dig and r["approved_by"] == "-"]
    strict = fmt != "legacy" and candidate and arch_p == f"{c.prefix}-architecture.next.md" and \
        bool(texts) and re.fullmatch(r"intent-author-\d+", texts[-1]["actor"]) is not None
    probs = list(it.problems)
    if not it.identified:
        probs = ["no identified line (C<n>, X<n>, P<n>)"]
    for p in probs:
        if strict:
            rep.fail("C-B8", f"{arch_p}: {p}")
        else:
            rep.warn("C-B8", f"{arch_p}: legacy text: {p}")
            if not it.identified:
                break
    for n in sorted(it.components):
        k = it.klass(n)
        if k == "unspecified" and n in it.states:
            rep.warn("C-B9", f"C{n} ({it.components[n][0]}): its state is '{UNSOURCED}'")
        elif k == "stateless":
            rep.warn("C-B9", f"C{n} ({it.components[n][0]}): its state is none (stateless)")
        elif k == "stateful" and not it.safety(n):
            rep.warn("C-B9", f"C{n} ({it.components[n][0]}): stateful, and no safety property P<n> names it")
    for n, (cm, name, _t) in sorted(it.assumptions.items()):
        # Depth format 2 only (the A<n> lines are read there): an assumption
        # on a component whose state is not stated needs a row of
        # ABSTRACTIONS.tsv (C-D12) whose predicate or field is of the system
        # layer, and that component gets no system (model-blocked-hold).
        if cm in it.components and cm in it.states and it.klass(cm) == "unspecified":
            rep.warn("C-B9", f"A{n} ({name}): on C{cm}, whose state is '{UNSOURCED}': the model must give A{n} "
                             f"a row of ABSTRACTIONS.tsv (C-D12) and C{cm} gets no system")
    have = None
    for n, (cm, name, use, ref) in sorted(it.refs.items()):
        if ref.strip() == "not supplied":
            rep.warn("C-B10", f"X{n} ({name}): reference: not supplied")
            continue
        have = source_paths(c) if have is None else have
        path = ref.strip().strip("`")
        path = path[len("sources/"):] if path.startswith("sources/") else path
        if path not in have:
            rep.warn("C-B10", f"X{n} ({name}): the reference {plain(ref, 60)!r} is not in the current source list "
                              "(bin/cc-lint.sh --sources)")
    return it

def gap_keys(path):
    """The keys of the `**Keys:**` line of a gap document, or None."""
    m = re.search(r"(?m)^\*\*Keys:\*\*[ \t]*(.*)$", read(path))
    return m.group(1).split() if m else None

def keyed_gaps(c):
    """[(gap id, keys, ruled MODEL-INPUT, open and addressed to cleanroom-sl)]
    of the gap documents that carry a `**Keys:**` line."""
    out = []
    gdir = f"{c.cc7}/gaps"
    if not os.path.isdir(gdir):
        return out
    _, dall = decisions(f"{c.cc7}/DECISIONS.md")
    for n in lc_sorted(os.listdir(gdir)):
        if not n.endswith(".md"):
            continue
        keys = gap_keys(os.path.join(gdir, n))
        if keys is None:
            continue
        gid = n[:-3]
        d = gap_doc(os.path.join(gdir, n))
        ruled = any(r["_cells"][0].startswith("L") and id_in(gid, r.get("Decision", ""))
                    and r.get("By") == "MODEL-INPUT" for r in dall)
        out.append((gid, keys, ruled, d.get("Status") == "OPEN" and d.get("Addressed to") == "cleanroom-sl"))
    return out

def ruled_once_keys(c):
    """The outline keys ruled MODEL-INPUT under the once-per-key exception
    (a gap of members or, widened on 2026-12-21, a carrier gap), sorted:
    printed by --state and, in depth format 2, in the text of R-DEPTH."""
    return sorted({k for _, keys, ruled, _ in keyed_gaps(c) if ruled for k in keys})

def keys_rule(c, outline_p, rep):
    """C-B11 (design/more-proofs-4.md §3.8): a candidate made for an open gap
    document with a `**Keys:**` line changes exactly those entries, and no key
    of the line is in the line of an earlier document ruled MODEL-INPUT. The
    document is a gap of members of one system or, by the widening the user
    decided on 2026-12-21 (design/better-formal-model-for-cc-6.md §5.5 item
    6), a carrier gap that names callee keys only: one bound for both."""
    gaps = keyed_gaps(c)
    current = [g for g in gaps if g[3]]
    if not current:
        return
    for gid, keys, _, _ in current:
        for k in keys:
            for gid2, keys2, ruled2, _ in gaps:
                if gid2 != gid and ruled2 and k in keys2:
                    rep.fail("C-B11", f"gaps/{gid}.md: the key {k} was already ruled MODEL-INPUT once "
                                      f"(gaps/{gid2}.md): a second gap on a key is not ruled MODEL-INPUT "
                                      "(a gap of members is ruled as before the exception, a carrier gap "
                                      "waits for a person)")
    want = sorted({k for _, keys, _, _ in current for k in keys})
    try:
        a = json.loads(read(c.outline)).get("fun", {})
        b = json.loads(read(outline_p)).get("fun", {})
    except (OSError, ValueError, AttributeError):
        return
    changed = sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k))
    if changed != want:
        rep.fail("C-B11", f"{outline_p}: the entries that differ from {c.outline} ({' '.join(changed) or 'none'}) "
                          f"are not the **Keys:** line ({' '.join(want)})")

def barrier_gate(c, candidate=False, rep=None, quiet_info=False):
    """Run C-B0..C-B7; return (report, offers) where offers are ROW lines."""
    rep = rep or Report()
    outline_p = c.candidate("outline") if candidate else c.outline
    arch_p = c.candidate("architecture") if candidate else c.architecture
    toe_p = f"{c.cc7}/toe.json"
    missing = [p for p in (outline_p, arch_p, c.barrier, toe_p) if not os.path.isfile(p)]
    if missing:
        rep.fail("C-B0", "missing: " + ", ".join(missing))
        return rep, []
    header, rows, problems = barrier_rows(c.barrier)
    pre = []
    if header != BARRIER_HEADER:
        pre.append(f"{c.barrier}: header is not {chr(9).join(BARRIER_HEADER)!r}")
    pre += [f"{c.barrier}: {p}" for p in problems + barrier_enum_problems(rows)]
    toe = c.toe()
    if "source_dir" not in toe or "baseline" not in toe:
        pre.append(f"{toe_p}: no source_dir or no baseline")
    try:
        data = json.loads(read(outline_p))
        fun = data["fun"] if isinstance(data, dict) and isinstance(data.get("fun"), dict) else None
    except ValueError:
        fun = None
    if fun is None:
        pre.append(f"{outline_p}: not an outline (C-O0)")
    if pre:
        for p in pre:
            rep.fail("C-B0", p)
        return rep, []
    arch = read(arch_p)
    # C-B1
    miss = sections_in_order(arch, ARCH_SECTIONS)
    if miss:
        rep.fail("C-B1", f"{arch_p}: missing or out of order: {', '.join(miss)}")
    else:
        s6 = section_text(arch, ARCH_SECTIONS[5])
        if s6 is not None and s6.strip() == UNSOURCED:
            rep.fail("C-B1", f"{arch_p}: section 6 is '{UNSOURCED}': the sources state no security intent")
    # C-B2
    alines = arch.split("\n")
    for k in lc_sorted(fun):
        hit = None
        for n, l in enumerate(alines, start=1):
            if "_" in k and whole_word(k, l):
                hit = ("FAIL", n, k); break
            m = re.search(r"(?<![A-Za-z0-9_])" + re.escape(k) + r"\(", l)
            if m:
                hit = ("FAIL", n, k + "("); break
        if hit:
            rep.fail("C-B2", f"{arch_p}:{hit[1]}: names {hit[2]!r}")
            continue
        for n, l in enumerate(alines, start=1):
            m = whole_word(k, l, re.I)
            if m:
                rep.warn("C-B2", f"{arch_p}:{n}: the word {m.group(0)!r}")
                break
    dig = {"outline": digest(outline_p), "architecture": digest(arch_p)}
    cur = {k: current_rows(rows, k, dig[k]) for k in dig}
    # C-B8 to C-B10, the identified lines of the intent
    intent_rules(c, arch_p, rows, dig["architecture"], candidate, rep)
    # C-B11, the once-per-key exception to the MODEL-INPUT rule
    if candidate:
        keys_rule(c, outline_p, rep)
    offers = []
    human_only = True
    unreviewed = False
    # C-B3
    for k in ("outline", "architecture"):
        if not cur[k]:
            rep.fail("C-B3", f"{k}: no current row (no row with sha256 {dig[k][:12]}…)")
    if not cur["architecture"]:
        # A text no row records: a person wrote or edited it (after an
        # intent review, typically) and approves it as its author.
        unreviewed = True
        offers.append(f"ROW architecture\t{dig['architecture']}\thuman\t-\t-\thuman:<NAME>\t<DATE>"
                      "   (a person who wrote or edited the architecture appends it; and sets row H2 "
                      "of DECISIONS.md to DECIDED)")
    # C-B4
    if cur["outline"]:
        bad = [r for r in cur["outline"] if r["origin"] != "code"]
        if bad:
            rep.fail("C-B4", f"outline: current row at line {bad[0]['line']} has origin {bad[0]['origin']}, not code")
        # A `screener` approval counts only on a row that names the screener
        # session behind it, so that C-B7 reaches its log; a verdict row that
        # names no screener is a row no session produced.
        anon = [r for r in cur["outline"] if (r["approved_by"] == "screener" or
                r["approved_by"].startswith("rejected:")) and not r["actor"].startswith("screener-")]
        for r in anon:
            rep.fail("C-B4", f"outline: line {r['line']} says {r['approved_by']} but names no screener-<n> actor")
        if not any((r["approved_by"] == "screener" and r["actor"].startswith("screener-"))
                   or r["approved_by"].startswith("human:") for r in cur["outline"]):
            rep.fail("C-B4", "outline: not approved by screener or human:<name>")
    # C-B5
    arch_cur = cur["architecture"]
    if arch_cur:
        origins = {r["origin"] for r in arch_cur}
        if origins <= {"documentation"}:
            # Every text row names the intent author that wrote it, so that
            # C-B7 reaches its log; only a human:<name> approval and a
            # rejected:<n> row (written by the coordinator) carry no actor.
            texts = [r for r in arch_cur if not r["approved_by"].startswith(("human:", "rejected:"))]
            anon = [r for r in texts if not r["actor"].startswith("intent-author-")]
            for r in anon:
                rep.fail("C-B5", f"architecture: documentation row at line {r['line']} names no intent-author-<n> actor")
            if not anon and not texts:
                rep.fail("C-B5", "architecture: no current documentation row names the intent author that wrote it")
            nosrc = [r for r in arch_cur if not HEX64.match(r["sources"])]
            rejected = [r for r in arch_cur if r["approved_by"].startswith("rejected:")]
            if nosrc:
                rep.fail("C-B5", f"architecture: documentation row at line {nosrc[0]['line']} has no sources digest")
            if rejected and not approved_by(arch_cur, "human"):
                rep.fail("C-B5", f"architecture: rejected ({rejected[-1]['approved_by']}, line {rejected[-1]['line']})")
        elif not origins <= {"documentation", "human", "code"}:
            rep.fail("C-B5", "architecture: origin " + "/".join(sorted(origins)))
        # Whatever wrote the text, a person approves it: a human:<name> row
        # for the digest the file has now. A row for another digest is a
        # stale approval and does not count.
        if origins <= {"documentation", "human", "code"} and not approved_by(arch_cur, "human"):
            unreviewed = True
            stale = [r for r in human_rows(rows) if r["file"] == "architecture" and HEX64.match(r["sha256"])]
            rep.fail("C-B5", f"architecture: {arch_p} (sha256 {dig['architecture']}, origin "
                             + "/".join(sorted(origins)) + ") is not approved by a human:<name> row for this digest"
                             + (f"; the {stale[-1]['approved_by']} row at line {stale[-1]['line']} approves "
                                "another text (a stale approval does not count)" if stale else ""))
            o = "code" if "code" in origins else "human" if "human" in origins else "documentation"
            src = arch_cur[-1]["sources"] if o == "documentation" else "-"
            offers.append(f"ROW architecture\t{dig['architecture']}\t{o}\t{src}\t-\thuman:<NAME>\t<DATE>"
                          "   (a person who read the architecture appends it; and sets row H2 of "
                          "DECISIONS.md to DECIDED)")
        elif approved_by(arch_cur, "human") and not person_approved(arch_cur) and not quiet_info:
            # The simulated AO's approval: it passes, and says so.
            sim = [r for r in arch_cur if r["approved_by"] == "human:" + SIMULATED_AO][-1]
            h2 = decisions(os.path.join(c.cc7, "DECISIONS.md"))[0].get("H2") \
                if os.path.isfile(os.path.join(c.cc7, "DECISIONS.md")) else None
            h2s = (f"H2 {h2.get('Status', '-')} by {h2.get('By', '-')}" if h2 else "no row H2")
            rep.info("C-B5", f"architecture: approved by a simulated AO (human:{SIMULATED_AO}, line "
                             f"{sim['line']}) for this digest, not by a person ({h2s}): cap H2 (R-INTENT) "
                             f"stays active; bin/cc-approve.sh {c.prefix} intent-unreviewed, run by a "
                             "person, replaces it")
    # C-B6
    humans = {(r["file"], r["sha256"]) for r in human_rows(rows)}
    base = Baseline(toe)
    sdir = toe.get("source_dir") if isinstance(toe.get("source_dir"), str) else None
    for r in [r for r in arch_cur if r["origin"] == "documentation" and HEX64.match(r["sources"])]:
        lst = f"{c.repro}/intent-sources-{r['sources'][:12]}.txt"
        if not os.path.isfile(lst):
            rep.fail("C-B6", f"the source list {lst} is missing")
            continue
        if sha256_file(lst) != r["sources"]:
            rep.fail("C-B6", f"{lst}: digest differs from the sources cell of line {r['line']}")
            continue
        for n, l in enumerate(read(lst).split("\n"), start=1):
            if not l.strip():
                continue
            m = re.match(r"^([0-9a-f]{64})  (.+)$", l)
            if not m:
                rep.fail("C-B6", f"{lst}:{n}: not a sha256sum line")
                continue
            dg, p = m.group(1), m.group(2)
            under = safe_under(p, [sdir, c.intent]) if os.path.isfile(p) and not os.path.islink(p) else None
            if under is None:
                rep.fail("C-B6", f"{lst}:{n}: {p} is not a regular file under {sdir}/ or {c.intent}/ "
                                  "(no '..', no symbolic link)")
                continue
            if sha256_file(p) != dg:
                rep.fail("C-B6", f"{lst}:{n}: {p} differs from its listed digest")
                continue
            if instruction_file(p):
                rep.fail("C-B6", f"{lst}:{n}: {p} is an instruction file of an agent (AGENTS.md, CLAUDE.md, "
                                  "GEMINI.md): never a source, even approved")
                continue
            if under == sdir:
                rel = os.path.relpath(p, sdir)
                if not base.unchanged(rel, p):
                    rep.fail("C-B6", f"{lst}:{n}: {p} is not in the baseline with unchanged content")
                    continue
                ok, why = doc_allowed(p)
                if not ok and (p, dg) not in humans:
                    rep.fail("C-B6", f"{lst}:{n}: {p} is not on the documentation allow-list ({why}) "
                                      "and has no human:<name> row")
                    offers.append(f"ROW {p}\t{dg}\thuman\t-\t-\thuman:<NAME>\t<DATE>")
            else:
                if (p, dg) not in humans:
                    rep.fail("C-B6", f"{lst}:{n}: {p} is under {c.intent}/ without a human:<name> row")
                    offers.append(f"ROW {p}\t{dg}\thuman\t-\t-\thuman:<NAME>\t<DATE>")
    # C-B7, per actor
    actors = []
    for k in ("outline", "architecture"):
        for r in cur[k]:
            if r["actor"] != "-" and (r["actor"], r) not in actors:
                actors.append((r["actor"], r))
    for a, r in actors:
        prompt = f"{c.repro}/prompts/{a}.md"
        logp = f"{c.repro}/barrier-log-{a}.txt"
        log = parse_log(logp)
        if not os.path.isfile(prompt) or log is None:
            rep.fail("C-B7", f"{a}: missing {'stored prompt ' + prompt if not os.path.isfile(prompt) else 'barrier log ' + logp}")
            continue
        if log.get("result") not in ("HELD", "UNVERIFIED"):
            rep.fail("C-B7", f"{a}: barrier log result is {log.get('result')}")
        if log.get("prompt-sha256") != sha256_file(prompt):
            rep.fail("C-B7", f"{a}: the stored prompt does not have the digest its log records (DIVERGED)")
        if log.get("product-sha256") != r["sha256"]:
            rep.fail("C-B7", f"{a}: the log's product-sha256 is not the sha256 of line {r['line']}")
    # C-B7, incidents
    for product in ("outline", "architecture", "model", "audit"):
        last, acked = None, True
        for r in rows:
            if r["file"] != product or r["sha256"] != "-":
                continue
            if is_incident(r):
                last, acked = r, False
            elif last is not None and r["origin"] == "human" and r["approved_by"].startswith("human:") \
                    and r["actor"] == last["actor"]:
                acked = True
        if last is not None and not acked and last["approved_by"] in ("breach:2", "dead:2"):
            rep.fail("C-B7", f"{product}: {last['approved_by']} at line {last['line']} with no acknowledgement row")
    only_human = rep.failed and all(
        l.startswith(("FAIL C-B5", "FAIL C-B6", "FAIL C-B3 architecture"))
        for l in rep.lines if l.startswith("FAIL")) and offers
    if only_human:
        for o in offers:
            rep.raw(o)
    if only_human and unreviewed and not quiet_info:
        # The intent reviews of this text (advisory: none is needed, and
        # none makes the gate pass). Only for a text that waits for nothing
        # but approvals: one that fails another rule is not read yet.
        flag = " --candidate" if candidate and arch_p != c.architecture else ""
        reviews = intent_reviews(c, dig["architecture"])
        for actor, state, path in reviews:
            if path:
                rep.info("C-B5", f"intent review of this digest: {path} ({actor}, {state})")
            else:
                rep.info("C-B5", f"intent review of this digest: none usable ({actor}, {state})")
        if not reviews:
            rep.info("C-B5", "no intent review of this digest: bin/cc-actor.sh start intent-reviewer "
                             f"{c.prefix}{flag}   (encouraged, not required)")
    if not rep.failed and not quiet_info:
        for r in human_rows(rows):
            rep.info("C-B7", f"human row on record: {r['file']} {r['approved_by']} {r['date']}")
    return rep, offers

# --------------------------------------------------------------------------
# the audit head (A.9)

RESULT_RANK = {"HELD": 0, "UNVERIFIED": 1, "NOT-HELD": 2, "DEAD": 2}

def lean_imports(model):
    mods = {}
    for root, dirs, files in os.walk(model):
        dirs[:] = [x for x in dirs if x != ".lake"]
        for n in files:
            if n.endswith(".lean"):
                p = os.path.join(root, n)
                rel = os.path.relpath(p, model)
                imps = re.findall(r"(?m)^\s*import\s+([\w.«»]+)", read(p))
                mods[rel] = [i.replace(".", "/") + ".lean" for i in imps]
    return mods

def rocq_imports(model):
    """{theories/….v: [required model files]}, or None when a Require of the
    model is not in one of the two forms, or names no one file of the model:
    then every module counts as changed (changed-modules: ALL)."""
    root, mods = rocq_root(model), {}
    for r_, ds, fs in os.walk(os.path.join(model, "theories")):
        for n in fs:
            if n.endswith(".v"):
                rel = os.path.relpath(os.path.join(r_, n), model)
                code = rocq_code(read(os.path.join(r_, n)))
                deps = None if code is None else rocq_requires(code, root)
                if deps is None:
                    return None
                mods[rel] = deps
    files = set(mods)
    for rel in mods:
        mods[rel] = rocq_resolve(mods[rel], files)
        if mods[rel] is None:
            return None
    return mods

def rocq_resolve(deps, files):
    """The model files `deps` name. `From <Root> Require B.` loads
    theories/A/B.v when no other file ends in B.v: Rocq resolves a partly
    qualified name (seen on 9.2). None when a name is no file, or several."""
    out = []
    for d in deps:
        if d in files:
            out.append(d)
            continue
        tail = d[len("theories/"):]
        hits = [f for f in files if f.endswith("/" + tail)]
        if len(hits) != 1:
            return None
        out.append(hits[0])
    return out

def changed_modules(model, previous):
    if model_language() == "rocq":
        mods = rocq_imports(model)
        if mods is None:
            return "ALL"
    else:
        mods = lean_imports(model)
    changed = set()
    for rel in mods:
        q = os.path.join(previous, rel)
        if not os.path.isfile(q) or sha256_file(q) != sha256_file(os.path.join(model, rel)):
            changed.add(rel)
    grew = True
    while grew:
        grew = False
        for rel, imps in mods.items():
            if rel not in changed and any(i in changed for i in imps):
                changed.add(rel)
                grew = True
    return " ".join(lc_sorted(changed)) if changed else "-"

def read_audit(path):
    """(head dict, body text) of an AUDIT.md, or (None, None)."""
    if not os.path.isfile(path):
        return None, None
    text = read(path)
    lines = text.split("\n")
    if not lines or not lines[0].startswith("# "):
        return None, None
    i = 1
    while i < len(lines) and lines[i].strip() == "":
        i += 1
    head = {}
    for k in HEAD_KEYS:
        if i < len(lines) and lines[i].startswith(k + ": "):
            head[k] = lines[i][len(k) + 2:]
            i += 1
        else:
            return None, None
    rest = "\n".join(lines[i:])
    if rest.startswith("\n"):
        rest = rest[1:]
    if rest.startswith("\n"):
        rest = rest[1:]
    return head, rest

def launch_record_of(path):
    """The `key: value` lines of a file, the first of each key."""
    rec = {}
    for l in read(path).split("\n"):
        m = re.match(r"^([a-z0-9-]+): (.*)$", l)
        if m:
            rec.setdefault(m.group(1), m.group(2).strip())
    return rec

def launch_record(c, actor):
    """The lines of PREFIX-cc7/repro/launch-<actor>.txt, the first of each key."""
    rec = {}
    lp = f"{c.repro}/launch-{actor}.txt"
    if os.path.isfile(lp):
        for l in read(lp).split("\n"):
            m = re.match(r"^([a-z0-9-]+): (.*)$", l)
            if m:
                rec.setdefault(m.group(1), m.group(2).strip())
    return rec

def sandbox_state(c, actors):
    """`yes` when the launch record of every Lean actor of `actors` says
    `sandbox: yes` (and there is one); else `no`. The other two roles run no
    code, so their sandbox is not part of what the model rests on."""
    lean = [a for a in actors if a.rsplit("-", 1)[0] in MODEL_ROLES]
    return "yes" if lean and all(launch_record(c, a).get("sandbox") == "yes" for a in lean) else "no"

def intent_reviews(c, dig):
    """The intent reviews of the architecture text with digest `dig`: one
    (actor, state, path or None) per launch record of an intent reviewer
    that was staged with that text. The path is that of the review, when
    collect copied one out and it still has the digest its log records."""
    out = []
    try:
        names = os.listdir(c.repro)
    except OSError:
        names = []
    found = [m.group(1) for m in (re.fullmatch(r"launch-(intent-reviewer-\d+)\.txt", n) for n in names) if m]
    for actor in sorted(found, key=lambda a: int(a.rsplit("-", 1)[1])):
        rec = launch_record(c, actor)
        if rec.get("architecture-sha256") != dig:
            continue
        state = rec["collected"].split()[-1] if rec.get("collected") else "not collected"
        path = f"{c.repro}/intent-review-{actor}.md"
        log = parse_log(f"{c.repro}/barrier-log-{actor}.txt")
        if state not in ("HELD", "UNVERIFIED") or not os.path.isfile(path):
            path = None
        elif log is None or log.get("product-sha256") != sha256_file(path):
            path, state = None, "changed since it was collected"
        out.append((actor, state, path))
    return out

def behind_the_model(c, actors, outline_p, arch_p):
    """The actors a model rests on: those its head names, and the screener
    and the intent author of the current rows of its two inputs."""
    _, rows, _ = barrier_rows(c.barrier)
    names = list(actors)
    for k, p in (("outline", outline_p), ("architecture", arch_p)):
        cur = current_rows(rows, k, digest(p))
        # A later screener approval of the same digest whose log is HELD
        # supersedes earlier screener approvals whose logs are only
        # UNVERIFIED (decided by the operator on 2026-12-11). A NOT-HELD,
        # DEAD or missing log is never superseded, so no breach is hidden.
        scr = [r for r in cur if r.get("approved_by") == "screener" and r["actor"] != "-"]
        def res(a):
            log = parse_log(f"{c.repro}/barrier-log-{a}.txt")
            return None if log is None else log.get("result")
        drop = set()
        if scr and res(scr[-1]["actor"]) == "HELD":
            drop = {r["actor"] for r in scr[:-1] if res(r["actor"]) == "UNVERIFIED"}
        for r in cur:
            if r["actor"] != "-" and r["actor"] not in names and r["actor"] not in drop:
                names.append(r["actor"])
    return names

def record_caps(c, names):
    """The caps the launch records of `names` activate (decided by the user
    on 2026-12-09). R-USERFILES: a `user-instructions:` line that is neither
    `none` nor `not-exposed`: the harness loaded files of the user's account
    into the session without a call. R-STAGE: a `stage-changed:` line: the
    stage was not, at collect, what start recorded. Every line of a record
    is read, not the first of a key; a record without such a line caps
    nothing."""
    caps = []
    for a in names:
        lp = f"{c.repro}/launch-{a}.txt"
        if not os.path.isfile(lp):
            continue
        for l in read(lp).split("\n"):
            m = re.match(r"^user-instructions:(.*)$", l)
            if m and m.group(1).strip() not in ("none", "not-exposed") and "R-USERFILES" not in caps:
                caps.append("R-USERFILES")
            if l.startswith("stage-changed:") and "R-STAGE" not in caps:
                caps.append("R-STAGE")
    return [x for x in RECORD_CAPS if x in caps]

def compute_head(c, model, actors, outline_p, arch_p):
    names = behind_the_model(c, actors, outline_p, arch_p)
    worst, diverged = "HELD", False
    logs = {}
    for a in names:
        log = parse_log(f"{c.repro}/barrier-log-{a}.txt")
        logs[a] = log
        res = "UNVERIFIED" if log is None else log.get("result", "UNVERIFIED")
        if res not in RESULT_RANK:
            res = "NOT-HELD"
        if res == "DEAD":
            res = "NOT-HELD"
        if RESULT_RANK[res] > RESULT_RANK[worst]:
            worst = res
        if log is not None:
            prompt = f"{c.repro}/prompts/{a}.md"
            if log.get("pin", "none") in ("none", "") or not os.path.isfile(prompt) \
                    or sha256_file(prompt) != log.get("prompt-sha256"):
                diverged = True
    sandbox = sandbox_state(c, actors)
    if sandbox != "yes" and RESULT_RANK[worst] < RESULT_RANK["UNVERIFIED"]:
        # R-SANDBOX: a log that says HELD for a Lean session that had no
        # sandbox (an older log, or one written by hand) attests no more
        # than the log `collect` writes for such a session.
        worst = "UNVERIFIED"
    head = {
        "outline-sha256": digest(outline_p) or "none",
        "architecture-sha256": digest(arch_p) or "none",
        "model-sha256": digest(model) or "none",
        "actors": " ".join(actors),
        "barrier": worst,
        "prompts": "DIVERGED" if diverged else "TEMPLATE",
        "sandbox": sandbox,
        "records": " ".join(record_caps(c, names)) or "clean",
    }
    return head, logs

def carrier_problems(c, model):
    """The promotion of a model of depth format 2 (§5.4, Q14): the bodies of
    its model auditors (carrier_bodies, their union) hold one `carrier` line
    per row of RELIES.tsv that has a key and per `performs` key of the typed
    file, and none is a FAIL; and no `differs` row that a `carrier` line of
    an earlier body read has left the model unseen: before the first
    promotion no H9.<n> remembers a removed row, so the audit does."""
    out = []
    bodies = carrier_bodies(c, model)
    if not bodies:
        return [f"mismatch carrier: no collected model auditor of the model {digest(model)[:12]} (start "
                f"model-auditor {c.prefix}): its carrier lines are asked"]
    lines, missing, failed = carrier_lines(bodies)
    for a in failed:
        out.append(f"mismatch carrier: the body of {a} is not a PASS (a FAIL in one body is a FAIL)")
    relies, _ = d2_tsv(model, "RELIES.tsv", RELIES_HEADER)
    for r in relies or []:
        if r["key"] != "-" and (r["property"], r["key"]) not in lines:
            out.append(f"mismatch carrier: no line 'carrier {r['property']} {r['key']} …' for the row "
                       f"{r['relation']} of RELIES.tsv")
    _, _, tl = typed_file(c, model)
    for l in tl:
        p = l.split()
        if len(p) == 5 and p[0] == "typed" and p[2] == "performs" and not any(k == p[1] for _, k in lines):
            out.append(f"mismatch carrier: no line 'carrier P<n>|- {p[1]} …' for the performs contract of {p[1]}")
    now = {(r["property"], r["key"]) for r in relies or []}
    seen = {k for _, k in lines} | {k for _, k in missing}
    dig = digest(model)
    for a, rec in collected_records(c, "model-auditor"):
        old = rec.get("staged-model", "-")
        bp = f"{c.repro}/audit-body-{a}.md"
        if rec.get("systems") == "yes" or old in ("-", dig) or not os.path.isfile(bp):
            continue
        earlier, _, _ = carrier_lines([(a, read(bp))])
        tp = f"{c.repro}/depth-typed-{old[:12]}.txt"
        if os.path.isfile(tp):
            rel = d2_typed(read(tp).split("\n"))["relies"]
            gone = [pk for pk in earlier if rel.get(pk, ("",))[0] == "differs"]
        else:
            # The typed file of that model is gone: every row its lines read
            # may have been a differs row (fail closed).
            gone = [pk for pk in earlier if pk[0] != "-"]
        for p_, k_ in sorted(gone):
            if (p_, k_) not in now and k_ not in seen:
                out.append(f"mismatch carrier: the body of {a} read the differs row {p_} {k_}, which has left "
                           f"the model, and no carrier or carrier-missing line of this model reads {k_}")
    return out

def audit(c, model=None, actors=None, previous=None, rebuilt=False, emit=True):
    """Return (head lines, mismatch lines, exit status). Adopted: ([], [], 0)."""
    if not os.path.isfile(c.barrier):
        return [], [], 0
    mism = []
    if model is None:
        model = c.formal
        head_f, body = read_audit(os.path.join(model, "AUDIT.md"))
        if head_f is None:
            return [], [f"mismatch {model}/AUDIT.md has no head"], 1
        actors = head_f["actors"].split()
        head, logs = compute_head(c, model, actors, c.outline, c.architecture)
        head["changed-modules"] = head_f["changed-modules"]
        for k in HEAD_KEYS[:-1]:
            if head[k] != head_f[k]:
                mism.append(f"mismatch {k}: recorded {head_f[k]}, recomputed {head[k]}")
        body_dg = sha256_bytes(cbytes(body))
    else:
        head, logs = compute_head(c, model, actors, c.candidate("outline"), c.candidate("architecture"))
        if rebuilt:
            head["changed-modules"] = "ALL"
        elif previous:
            head["changed-modules"] = changed_modules(model, previous)
        else:
            head["changed-modules"] = "-"
        body_dg = None
    for a in actors:
        log = logs.get(a)
        role = a.rsplit("-", 1)[0]
        if role == "model-author":
            if log is None or log.get("product-sha256") != head["model-sha256"]:
                mism.append(f"mismatch model-sha256: not the product-sha256 of the log of {a}")
        if role == "model-auditor":
            want = body_dg
            if want is None:
                bp = f"{c.repro}/audit-body-{a}.md"
                want = sha256_file(bp) if os.path.isfile(bp) else None
            if log is None or want is None or log.get("product-sha256") != want:
                mism.append(f"mismatch body: not the product-sha256 of the log of {a}")
    # The two inputs the head names are those the two Lean sessions were
    # given: each launch record holds the digests of what was staged. A head
    # recomputed from files that were edited for the session and restored
    # afterwards would otherwise pass.
    for a in actors:
        if a.rsplit("-", 1)[0] not in MODEL_ROLES:
            continue
        rec = launch_record(c, a)
        for k in ("outline-sha256", "architecture-sha256"):
            if rec.get(k) != head[k]:
                mism.append(f"mismatch {k}: the launch record of {a} names {rec.get(k) or 'none'}, "
                            f"not {head[k]}")
    # A model of depth format 1 is promoted on a system layer a collected
    # system session laid and a system auditor passed (review 3, finding 7):
    # the head names the model's actors, and these are checked with them.
    fmt = depth_format(c.prefix)[0]
    if fmt != "legacy" and os.path.isfile(os.path.join(model, dl_prelude(model))) \
            and os.path.isfile(c.architecture) and Intent(read(c.architecture)).components:
        sdig = dl_systems_digest(model, fmt)
        auds = system_audits(c, sdig)
        if system_session_of(c, sdig) is None:
            mism.append(f"mismatch system layer {sdig[:12]}: not one a collected system session laid")
        elif not auds or ag_problems(auds[-1][1], model, fmt, c.repro):
            mism.append(f"mismatch system layer {sdig[:12]}: no collected system auditor passed it against "
                        "the identified lines of the architecture")
        if isinstance(fmt, int) and fmt >= 2:
            mism.extend(carrier_problems(c, model))
    lines = [f"{k}: {head[k]}" for k in HEAD_KEYS]
    bad = head["barrier"] == "NOT-HELD" or head["prompts"] == "DIVERGED" or mism
    return lines, mism, 1 if bad else 0

def cleanroom_state(c):
    """ATTESTED when the barrier gate passes on the current files and the
    audit shows no mismatch, with barrier: HELD, prompts: TEMPLATE,
    sandbox: yes and records: clean."""
    if not os.path.isfile(c.barrier) or model_state(c) != "record":
        return "NOT-ATTESTED"
    rep, _ = barrier_gate(c, quiet_info=True)
    if rep.failed:
        return "NOT-ATTESTED"
    lines, mism, _ = audit(c)
    if mism:
        return "NOT-ATTESTED"
    head = dict(l.split(": ", 1) for l in lines)
    if head.get("barrier") == "HELD" and head.get("prompts") == "TEMPLATE" \
            and head.get("sandbox") == "yes" and head.get("records") == "clean" \
            and head.get("outline-sha256") == digest(c.outline) \
            and head.get("architecture-sha256") == digest(c.architecture):
        return "ATTESTED"
    return "NOT-ATTESTED"

def model_record_author(c):
    """The model author named by the head of the model of record, or None."""
    h, _ = read_audit(os.path.join(c.formal, "AUDIT.md"))
    names = [a for a in (h or {}).get("actors", "").split() if re.fullmatch(r"model-author-\d+", a)]
    return names[0] if len(names) == 1 else None

def model_state(c):
    if os.path.isfile(c.barrier):
        h, _ = read_audit(os.path.join(c.formal, "AUDIT.md"))
        return "record" if h is not None else "none"
    if os.path.isdir(c.formal):
        return "adopted"
    return "none"

# --------------------------------------------------------------------------
# DECISIONS.md, caps, the roll-up (B.5, C.2, C.3)

CAP_COMPONENTS = {
    "H2": ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"],
    "R-CLEANROOM": ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"],
    "R-SANDBOX": ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"],
    "R-USERFILES": ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"],
    "R-STAGE": ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"],
    "R-CORPUS": ["ASE_REQ.2", "ASE_ECD.1", "ASE_CCL.1"],
    "R-SITE": ["ALC_DVS.2"],
}
CAP_RESIDUAL = {"H2": "R-INTENT", "R-CLEANROOM": "R-CLEANROOM", "R-SANDBOX": "R-SANDBOX",
                "R-USERFILES": "R-USERFILES", "R-STAGE": "R-STAGE",
                "R-CORPUS": "R-CORPUS", "R-SITE": "R-SITE", "R-DEPTH": "R-DEPTH", "H8": "R-STATEMENT"}
# The components of the depth caps are computed (design/more-proofs-4.md §3.9).
H8_COMPONENTS = ["ADV_SPM.1", "ADV_TDS.6"]
# The caps a launch record activates, in the order the head prints them.
RECORD_CAPS = ("R-USERFILES", "R-STAGE")

# The words an agent signs a decision with: not a person (C-C17; the push
# guard uses the same list for row H6).
NOT_A_PERSON = {"", "-", "rigor-rule", "model-input", "code-differs", "loop", "coordinator", "agent"}

# --- decisions_form: the same text in bin/cc-lint.sh (rule C-C17) and in
# bin/cc-pre-push.sh (the push guard); tests/test_templates.py compares them.
def decisions_form(text):
    """The one reading of DECISIONS.md. Returns (problems, header, rows):
    the reasons the file is not in the canonical form, the cells of the
    header, and the cells of each row under it. The form is a positive one,
    and anything else is a problem:
      - HTML comments are closed, and outside them the file holds no HTML
        tag (`<details>`, `<div hidden>`, `<table>`, `<b>`): a reader cannot
        tell what a tag hides or shows;
      - as a reader sees the file (comments and fenced code blocks blanked),
        the lines that hold a `|` are one block of consecutive lines, each
        starts with `|` in the first column and ends with `|`, and none
        holds an escaped pipe: no table without leading pipes, no second
        table, no row apart from the table, no cell that a renderer cuts
        elsewhere;
      - the first line of the block is the header (first cell `ID`, every
        column named once), the second its delimiter row with as many
        cells, and no other line is a header or a delimiter row;
      - at most one line of the raw text reads as a row H6, wherever it is
        (hidden, indented, quoted, in a list, without a leading pipe, with
        a marked, tagged or entity-written id), and the row H6 has as many
        cells as the header."""
    problems = []
    def bad(msg):
        if msg not in problems:
            problems.append(msg)
    shown = re.sub(r"<!--.*?-->", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    if "<!--" in shown:
        bad("an HTML comment that is not closed")
    elif re.search(r"<[A-Za-z/!?]", shown):
        bad("an HTML tag outside a comment (a reader cannot tell what it hides or shows)")
    lines, fence = [], None
    for l in shown.split("\n"):
        m = re.match(r"^\s{0,3}(`{3,}|~{3,})", l)
        if fence is None and m:
            fence = m.group(1)[0] * len(m.group(1))
            lines.append("")
        elif fence is not None:
            if l.strip().startswith(fence) and set(l.strip()) <= {fence[0]}:
                fence = None
            lines.append("")
        else:
            lines.append(l)
    canonical = lambda l: re.fullmatch(r"\|.*\|[ \t\r]*", l) is not None
    delimiter = lambda c: all(re.fullmatch(r":?-+:?", x) for x in c)
    idx = [i for i, l in enumerate(lines) if "|" in l]
    header, rows = None, []
    if not idx:
        bad("no table")
    else:
        if idx != list(range(idx[0], idx[-1] + 1)):
            bad("lines with a `|` in more than one block (keep one table, and no `|` outside it)")
        if not all(canonical(lines[i]) for i in idx):
            bad("a line with a `|` that does not start with `|` in the first column and end with `|`")
        if any("\\|" in lines[i] for i in idx):
            bad("an escaped pipe in the table")
        table = [[c.strip() for c in lines[i].strip()[1:-1].split("|")] for i in idx if canonical(lines[i])]
        if len(table) < 2 or table[0][0] != "ID" or not delimiter(table[1]) or len(table[1]) != len(table[0]):
            bad("the table does not start with its header row (first cell `ID`) and a delimiter row "
                "of as many cells")
        else:
            header, rows = table[0], table[2:]
            if len(set(header)) != len(header):
                bad("the header names a column twice")
            if any(c[0] == "ID" for c in rows):
                bad(f"{1 + sum(c[0] == 'ID' for c in rows)} header rows (first cell `ID`); keep one table")
            if any(delimiter(c) for c in rows):
                bad("a second delimiter row; keep one table")
            for c in rows:
                if c[0] == "H6" and len(c) != len(header):
                    bad(f"row H6 has {len(c)} cells and the header {len(header)}")
            if sum(c[0] == "H6" for c in rows) > 1:
                bad(f"{sum(c[0] == 'H6' for c in rows)} rows H6; keep exactly one")
    n6 = 0
    for line in text.split("\n"):
        s = re.sub(r"^(?:[\s>]|[-+*]\s|\d+[.)]\s)+", "", line)
        if "|" in s:
            # The id as a reader sees it: without HTML tags, entities decoded
            # (`<b>H6</b>`, `H&#54;`), without emphasis or code marks.
            first = html.unescape(re.sub(r"<[^>]*>", "", (s[1:] if s.startswith("|") else s).split("|")[0]))
            if re.sub(r"[\s*_`~]", "", first) == "H6":
                n6 += 1
    if n6 > max(1, sum(c[0] == "H6" for c in rows)):
        bad(f"{n6} lines read as a row H6 (in a comment, a code block, indented, quoted, without a "
            "leading pipe, or with a marked id); keep exactly one in the whole file")
    return problems, header, rows
# --- end of decisions_form

def decisions(path):
    """{id: row dict} of the rows of DECISIONS.md, and the list of all rows."""
    if not os.path.isfile(path):
        return {}, []
    return decisions_text(read(path))

def decisions_text(text):
    """decisions() of a text (--delta reads the file at HEAD)."""
    header, out, allrows = None, {}, []
    # Rows as a reader sees them: one inside an HTML comment or a fenced
    # code block is not a decision.
    for cells in md_rows(md_visible(text)):
        if header is None and cells and cells[0] == "ID":
            header = cells
            continue
        if header is None or not cells or not re.match(r"^(H\d+(\.\d+)?|L\d+|O\d+)$", cells[0]):
            continue
        row = dict(zip(header, cells))
        row["_cells"] = cells
        allrows.append(row)
        out.setdefault(cells[0], row)
    return out, allrows

def idealizations(model):
    """[(n, home line)] of <model>/IDEALIZATIONS.md."""
    p = os.path.join(model, "IDEALIZATIONS.md")
    if not os.path.isfile(p):
        return []
    out = []
    for l in read(p).split("\n"):
        m = re.match(r"^- I(\d+) — ", l)
        if m:
            out.append((m.group(1), l))
    return out

def ideal_digest(line):
    return sha256_bytes(cbytes(line))[:12]

def h5_stale(c, row, overlay):
    m = re.match(r"^accepted\s+([0-9a-fA-F]{7,40})", row.get("Outcome", ""))
    if not m or not overlay:
        return False
    commit = m.group(1)
    cat = os.path.join(overlay, "catalogue.tsv")
    pdir = os.path.join(overlay, "patches")
    if not os.path.isfile(cat) or not os.path.isdir(pdir):
        return False
    header, rows = tsv(cat)
    units = [dict(zip(header, r)).get("unit") for r in rows
             if len(r) == len(header) and dict(zip(header, r)).get("phi") == "ACCEPTED"]
    for p in sorted(os.path.join(r_, n) for r_, _, fs in os.walk(pdir) for n in fs):
        targets = re.findall(r"(?m)^\+\+\+ (\S+)", read(p))
        if any(any(t.endswith(u) for t in targets) for u in units if u and u != "-"):
            # A patch the accepted commit does not hold (new, untracked) differs
            # from it; `git diff` alone would ignore an untracked file.
            if git(".", "cat-file", "-e", f"{commit}:{os.path.normpath(p)}").returncode != 0:
                return True
            r = git(".", "diff", "--quiet", commit, "--", p)
            if r.returncode != 0:
                return True
    return False

def decision_state(c, cc7=None, arch_human=None):
    """(active caps {id: components}, stale ids, decision rows)."""
    cc7 = cc7 or c.cc7
    rows, _ = decisions(os.path.join(cc7, "DECISIONS.md"))
    toe = c.toe()
    model = c.model_dir()
    stale = []
    caps = {}
    arch_person = arch_human
    if arch_human is None:
        _, brows, _ = barrier_rows(c.barrier)
        arch_cur = current_rows(brows, "architecture", digest(c.architecture))
        arch_human = approved_by(arch_cur, "human")
        arch_person = person_approved(arch_cur)
    h2 = rows.get("H2")
    if h2 and h2.get("Status") == "DECIDED" and not arch_human:
        stale.append("H2")
    # The simulated AO (SIMULATED_AO) decides no cap: an H2 it set, or one
    # whose only approval of the text is its row, keeps cap H2 active.
    if not h2 or h2.get("Status") != "DECIDED" or "H2" in stale \
            or h2.get("By", "").casefold() == SIMULATED_AO or not arch_person:
        caps["H2"] = CAP_COMPONENTS["H2"]
    for n, line in idealizations(model):
        hid = f"H3.{n}"
        r = rows.get(hid)
        if r and r.get("Status") == "DECIDED":
            m = re.search(r"\[([0-9a-f]{12})\]", r.get("Decision", ""))
            if not m or m.group(1) != ideal_digest(line):
                stale.append(hid)
        if not r or r.get("Status") != "DECIDED" or not r.get("Outcome", "").startswith("accepted") \
                or hid in stale or simulated_by(r):
            caps[hid] = ["ADV_SPM.1"]
    h5 = rows.get("H5")
    if h5 and h5.get("Status") == "DECIDED" and h5_stale(c, h5, c.overlay_dir()):
        stale.append("H5")
    # H9.<n> (depth format 2): stale when the digest of its differs row
    # changed; its cap is the differs part of R-DEPTH (record_depth).
    dif = differs_rows(c)
    for hid, r, p_, k_, hexd in h9_rows(c):
        if (p_, k_) in dif and h9_word(r, hexd, dif[(p_, k_)]) == "stale":
            stale.append(hid)
    # H10.<n> (design/step3-decisions.md §3.1): stale when the digest of its
    # sheet's Statement is not the cell's, or the sheet is missing; a stale
    # accepted row accepts nothing. It has no cap.
    if any(re.fullmatch(r"H10\.[1-9][0-9]*", k) for k in rows):
        ovd = c.overlay_dir() or f"{c.prefix}-acsl"
        for h in h10_rows(c, ovd if os.path.isdir(ovd) else None):
            if h["stale"] and not h["repeated"]:
                stale.append(h["id"])
    if toe.get("cleanroom") != "ATTESTED":
        caps["R-CLEANROOM"] = CAP_COMPONENTS["R-CLEANROOM"]
    # R-SANDBOX: a model of record whose author or auditor ran without the
    # sandbox (barrier.md, *The sandbox*). It names why R-CLEANROOM is active
    # in that case: the same components, a different thing for a person to do.
    if model_state(c) == "record":
        head_f, _ = read_audit(os.path.join(c.formal, "AUDIT.md"))
        if sandbox_state(c, head_f["actors"].split()) != "yes":
            caps["R-SANDBOX"] = CAP_COMPONENTS["R-SANDBOX"]
        # R-USERFILES, R-STAGE: what the launch records of the actors behind
        # that model say (record_caps). Like R-SANDBOX they are never active
        # without R-CLEANROOM and name its cause.
        for cid in record_caps(c, behind_the_model(c, head_f["actors"].split(), c.outline, c.architecture)):
            caps[cid] = CAP_COMPONENTS[cid]
    if "CC2022-P2" in (toe.get("corpus_missing") or []):
        caps["R-CORPUS"] = CAP_COMPONENTS["R-CORPUS"]
    caps["R-SITE"] = CAP_COMPONENTS["R-SITE"]
    # R-DEPTH and H8 (design/more-proofs-4.md §3.9): computed from the depth
    # report of the model of record; no component verdict changes otherwise.
    rd = record_depth(c)
    if rd is not None:
        if rd["comps"]:
            caps["R-DEPTH"] = rd["comps"]
        if rd["state"] != "legacy" and rd["h8"] != "accepted":
            caps["H8"] = H8_COMPONENTS
            if rd["h8"] == "stale":
                stale.append("H8")
    caps = F3.caps(F3_API, c, caps) if F3 is not None else caps
    return caps, stale, rows

def differs_rows(c, model=None):
    """{(P<n>, key): 12 hex} of the `relies … differs` lines of the typed
    file of a model (by default the model of record): the rows a decision
    H9.<n> is bound to."""
    model = model or c.model_dir()
    if not os.path.isdir(model):
        return {}
    _, _, tl = typed_file(c, model)
    return {k: v[1] for k, v in d2_typed(tl)["relies"].items() if v[0] == "differs"}

def h9_rows(c):
    """[(id, row, P<n>, key, 12 hex)] of the H9.<n> rows of DECISIONS.md, in
    order; the last three None when the Decision cell is not `differs P<n>
    <key> [<12 hex>]`."""
    _, allrows = decisions(f"{c.cc7}/DECISIONS.md")
    out = []
    for r in allrows:
        if re.fullmatch(r"H9\.\d+", r["_cells"][0]):
            m = H9_DECISION.match(r.get("Decision", ""))
            out.append((r["_cells"][0], r, *(m.groups() if m else (None, None, None))))
    return out

def h9_word(row, hexd, current):
    """What an H9.<n> row says of its differs row: the first word of its
    outcome when DECIDED and current, `stale` when DECIDED on another digest,
    else its status."""
    if row.get("Status") == "DECIDED":
        if current is not None and hexd != current:
            return "stale"
        m = re.match(r"[\w-]+", row.get("Outcome", ""))
        return m.group(0) if m else "-"
    return row.get("Status") or "-"

def h9_agent_simulated(c):
    """{(P<n>, key)} of the H9.<n> rows DECIDED with By agent-simulated: the
    bench wrote them from outside the campaign (decisions.md, *Agent-simulated
    H9.<n> rows*); the reports print the marker beside their outcome."""
    return {(p, k) for _, r, p, k, _ in h9_rows(c)
            if p is not None and r.get("Status") == "DECIDED" and r.get("By", "").casefold() == SIMULATED_AO}

def differs_states(c):
    """[(P<n>, key, word)] of the model of record: one per differs row
    (`missing` without its H9.<n>, else h9_word), and one `gone` per H9.<n>
    whose differs row is no longer in the model and that is not DECIDED
    row-gone; sorted. Each caps ADV_SPM.1 when an SFR cites its property
    (decisions.md, *Caps*): no agent act lifts it."""
    rows = differs_rows(c)
    h9 = h9_rows(c)
    out = []
    for (p, k), hexd in rows.items():
        mine = [x for x in h9 if (x[2], x[3]) == (p, k)]
        out.append((p, k, h9_word(mine[0][1], mine[0][4], hexd) if mine else "missing"))
    for hid, r, p, k, _ in h9:
        if p is not None and (p, k) not in rows and not (r.get("Status") == "DECIDED" and
                                                         r.get("Outcome", "").startswith("row-gone")):
            out.append((p, k, "gone"))
        elif p is not None and (p, k) not in rows and simulated_by(r):
            # The bench's row-gone (decisions.md, *Agent-simulated H9.<n>
            # rows*; the user, 2027-01-01): the campaign goes on, and the
            # part of the cap stays until a person's row-gone, as for H2.
            out.append((p, k, f"row-gone({SIMULATED_AO})"))
    return sorted(set(out), key=lambda x: (int(x[0][1:]), x[1], x[2]))

_RECORD_DEPTH = {}

def depth_block(text):
    """The lines of the ```depth block of a section, or None."""
    m = re.search(r"(?ms)^```depth[ \t]*\n(.*?)^```", text)
    return None if m is None else [l for l in m.group(1).split("\n") if l.strip()]

def depth_block_norm(lines):
    """The lines C-C20 compares: the reason of the `depth:` line is where the
    report was computed (a pin, no repository), and is left out."""
    return [re.sub(r"^depth: (\S+) \(.*\)$", r"depth: \1", l) for l in lines if l.strip()]

def spm_problems(c, theorem):
    """C-C21: a MODEL discharge names, for a model that is not legacy, the
    theorem of a PROPERTIES.tsv row of grade thm that is neither trivial nor
    foreign."""
    rd = record_depth(c)
    if rd is None or rd["state"] == "legacy":
        return []
    rows, _ = properties(c.model_dir())
    for r in rows or []:
        if r["theorem"] != "-" and same_name(r["theorem"], theorem):
            if r["grade"] != "thm":
                return [f"spm_theorem {theorem} is the theorem of {r['property']}, graded {r['grade']}"]
            if any(re.match(rf"^DEBT C-D3 {r['property']} (trivial|foreign)$", l) for l in rd["debt"]):
                return [f"spm_theorem {theorem} is the theorem of {r['property']}, marked trivial or foreign"]
            return []
    return [f"spm_theorem {theorem!r} is no theorem of {c.model_dir()}/PROPERTIES.tsv (a count, excludes or "
            "non-vacuity theorem is not a property)"]

def pass_problems(c, rd, wu):
    """C-C22: why the derived method of ADV_TDS.6.8C or ADV_FSP.6.2C calls a
    PASS of that row a FAIL, from the depth report of the model of record."""
    if not (wu.startswith("ADV_TDS.6.8C") or wu.startswith("ADV_FSP.6.2C")):
        return []
    if rd["state"] == "failed":
        return [f"bin/cc-lint.sh --depth prints a FAIL ({(rd['fails'] or ['not measured'])[0]}): the oracle is absent"]
    out = []
    if wu.startswith("ADV_TDS.6.8C"):
        for l in rd["debt"]:
            m = re.match(r"^DEBT C-D[45] C(\d+) ", l)
            if m and int(m.group(1)) in rd["inside"]:
                out.append(f"'{l}' (a component inside the boundary has no formal specification; "
                           "derived-methods.md, ADV_TDS.6.8C)")
    else:
        homes, keyed = tsfi_keys(c)
        opaque = {k for ks in rd["opaque"].values() for k in ks}
        for tid, ks in sorted(keyed.items()):
            for k in ks:
                if k in opaque:
                    out.append(f"the TSFI {tid} is described by the opaque contract of {k} only "
                               "(derived-methods.md, ADV_FSP.6.2C)")
        if len(keyed) < len(homes) and opaque:
            out.append(f"{len(homes) - len(keyed)} TSFI lines have no keys: cell and {len(opaque)} opaque "
                       "contracts are inside the boundary (derived-methods.md, ADV_FSP.6.2C)")
    return out

def tsfi_keys(c):
    """([TSFI ids], {TSFI id: [keys]}) of the home lines of
    evidence/ADV/ADV_FSP.md and their `keys:` cells."""
    fsp = f"{c.cc7}/evidence/ADV/ADV_FSP.md"
    text = read(fsp) if os.path.isfile(fsp) else ""
    homes, keyed = [], {}
    for tid, rest in re.findall(r"(?m)^- TSFI (\S+) \u2014 (.*)$", text):
        homes.append(tid)
        m = re.match(r"^keys: ([^\u2014]*?) \u2014", rest)
        if m:
            keyed[tid] = m.group(1).split()
    return homes, keyed

def sfr_citations(c, matrix_only=False):
    """{P<n> or X<n>} cited (as a whole word) by an SFR home line of
    evidence/ASE/ST.md; with matrix_only, by an SFR the traceability matrix
    names."""
    st = f"{c.cc7}/evidence/ASE/ST.md"
    text = read(st) if os.path.isfile(st) else ""
    named = None
    if matrix_only:
        mp = f"{c.cc7}/traceability-matrix.tsv"
        named = set()
        if os.path.isfile(mp):
            _, rows = tsv(mp)
            named = {r[0] for r in rows if r}
    out = set()
    for sid, rest in re.findall(r"(?m)^- SFR (\S+) \u2014 (.*)$", text):
        if named is None or sid in named:
            out |= set(re.findall(r"(?<![\w-])([PX][1-9]\d*)(?![\w-])", rest))
    return out

def uncovered_line(c):
    """The line of ETR §3 (C-C20): the P<n> and X<n> of the architecture of
    record that no SFR home line cites; None for a text without identified
    lines."""
    it = Intent(read(c.architecture)) if os.path.isfile(c.architecture) else Intent("")
    if not it.components:
        return None
    ids = [f"P{n}" for n in sorted(it.props)] + [f"X{n}" for n in sorted(it.refs)]
    cited = sfr_citations(c)
    left = [i for i in ids if i not in cited]
    return f"Not covered by an SFR: {' '.join(left) if left else 'none'}"

def rdepth_text(c, rd):
    """The computed text of the R-DEPTH residual (design/more-proofs-4.md
    §3.9): its parts, each of which the line in SOFT-RESIDUAL.md §D holds
    verbatim (C-C16)."""
    if rd["state"] == "legacy":
        return ["legacy: depth not measured"]
    if rd["state"] == "failed":
        return ["not measured: the depth report fails"]
    parts = []
    inside = rd["inside"]
    unproved = [l.split()[2] for l in rd["debt"] if l.startswith("DEBT C-D3 ")
                and rd["props"].get(l.split()[2], (None, None))[0] in inside
                and rd["props"].get(l.split()[2], (None, None))[1] == "safety"]
    # The two sets are always said, `-` when empty (review 1, finding 11).
    cited = sfr_citations(c, matrix_only=True) if unproved else set()
    a_ = [x for x in unproved if x in cited]
    b_ = [x for x in unproved if x not in cited]
    parts.append(f"safety not proved: cited by an SFR of the matrix {' '.join(a_) or '-'}; "
                 f"cited by none {' '.join(b_) or '-'}")
    live = [p for p, (cm, kind) in sorted(rd["props"].items(), key=lambda x: int(x[0][1:])) if kind == "liveness"]
    if live:
        parts.append(f"liveness, which the method does not prove: {' '.join(live)}")
    floor = [l for l in rd["debt"] if re.match(r"^DEBT C-D[45] C(\d+) ", l)
             and int(re.match(r"^DEBT C-D[45] C(\d+) ", l).group(1)) in inside]
    if floor:
        parts.append(", ".join(floor))
    opaque = sorted({k for ks in rd["opaque"].values() for k in ks})
    if opaque:
        homes, keyed = tsfi_keys(c)
        under = {k for ks in keyed.values() for k in ks}
        parts.append(f"opaque {len(opaque)} in the boundary, {sum(1 for k in opaque if k in under)} under a "
                     f"keys: cell, {len(homes) - len(keyed)} TSFI lines without a keys: cell")
    codes = [l for l in rd["debt"] if re.match(r"^DEBT C-D8 C(\d+) ", l)
             and int(re.match(r"^DEBT C-D8 C(\d+) ", l).group(1)) in inside]
    if codes:
        parts.append(", ".join(codes))
    if rd.get("fmt", 1) >= 2:
        # Depth format 2 (decisions.md, *Caps*): the carriers (residual text
        # only), the differs rows and their H9.<n> (the cap of record_depth),
        # the inputs of source model; then the once-per-key exception,
        # widened on 2026-12-21: its use is shown.
        def mine(p):
            return rd["props"].get(p, (None, None))[0] in inside
        c10 = [l.split() for l in rd["debt"] if l.startswith("DEBT C-D10 ") and mine(l.split()[2])]
        none_ = [x[2] for x in c10 if x[3] == "no-carrier"]
        norel = [x[2] for x in c10 if x[3] == "no-relation"]
        empty = [f"{x[2]}:{x[4]}" for x in c10 if x[3] == "empty-carrier" and len(x) > 4]
        parts.append(f"carriers: none {' '.join(none_) or '-'}; no relation {' '.join(norel) or '-'}; "
                     f"empty {' '.join(empty) or '-'}")
        # A row the bench decided (By agent-simulated) shows the marker
        # beside its outcome (decisions.md, *Agent-simulated H9.<n> rows*).
        sim = h9_agent_simulated(c)
        dif = [f"{p}:{k}:{w}" + ("(agent-simulated)" if (p, k) in sim and w in ("intent-stands", "code-stands")
                                  else "")
               for p, k, w in differs_states(c) if p not in rd["props"] or mine(p)]
        parts.append(f"differs: {' '.join(dif) or '-'}")
        n13 = sum(int(l.split()[-1]) for l in rd["debt"] if re.match(r"^DEBT C-D13 C(\d+) abstracted \d+$", l)
                  and int(l.split()[2][1:]) in inside)
        parts.append(f"inputs of source model: {n13}")
        parts.append(f"keys ruled MODEL-INPUT once: {len(ruled_once_keys(c))}")
    return parts

def rstatement_text(c):
    """The computed text of the R-STATEMENT residual (design/more-proofs-4.md
    §3.6, §3.9; review 2, finding 9): its parts, each of which the line in
    SOFT-RESIDUAL.md §D holds verbatim (C-C16). A `rejected` outcome of H8
    names its properties; an accepted digest of another layer is stale."""
    rd = record_depth(c)
    state = rd["h8"] if rd is not None else "PENDING"
    if state == "rejected":
        rows, _ = decisions(f"{c.cc7}/DECISIONS.md")
        ids = re.findall(r"\bP[1-9]\d*\b", (rows.get("H8") or {}).get("Outcome", ""))
        return [f"rejected: {' '.join(ids) or '-'}"]
    if state == "stale":
        return ["stale: H8 accepted another system layer"]
    return ["no person accepted the statements"]

def record_depth(c):
    """The depth of the model of record, read from its depth report: None
    without a model; else {state: legacy | measured | failed, lines, comps
    (the components R-DEPTH caps), inside, debt, h8, ...}. Computed once. A
    report that fails or cannot be computed keeps the widest caps of a
    measured model (review 1, finding 6)."""
    model = c.model_dir()
    key = (c.prefix, model)
    if key in _RECORD_DEPTH:
        return _RECORD_DEPTH[key]
    out = None
    if os.path.isdir(model):
        lines = depth_report(c, model)
        out = {"lines": lines, "comps": [], "inside": set(), "debt": [], "h8": "PENDING", "fails": [],
               "props": {}, "opaque": {}, "state": depth_state(lines)}
        m = re.match(r"^depth: ([1-9]\d*) ", lines[0]) if lines else None
        out["fmt"] = int(m.group(1)) if m else 1
        if out["state"] == "legacy":
            out["comps"] = ["ADV_TDS.6"]
        elif out["state"] == "failed":
            out["fails"] = [l for l in lines if l.startswith("FAIL ")]
            out["comps"] = ["ADV_SPM.1", "ADV_FSP.6", "ADV_TDS.6"]
        else:
            it = Intent(read(c.architecture)) if os.path.isfile(c.architecture) else Intent("")
            b = next((l for l in lines if l.startswith("boundary: ")), "boundary: all")
            inside = set(it.components) if b == "boundary: all" else \
                {int(x[1:]) for x in b.split()[1:] if re.fullmatch(r"C\d+", x)}
            out["inside"] = inside
            for l in lines:
                m = re.match(r"^property (P\d+) C(\d+) (\S+) ", l)
                if m:
                    out["props"][m.group(1)] = (int(m.group(2)), m.group(3))
            out["debt"] = [l for l in lines if l.startswith("DEBT ")]
            comps = set()
            for l in out["debt"]:
                m = re.match(r"^DEBT (C-D\d) (\S+) ", l)
                if not m:
                    continue
                rule, who = m.groups()
                if rule == "C-D3":
                    cm, kind = out["props"].get(who, (None, None))
                    if cm in inside and kind == "safety":
                        comps.add("ADV_SPM.1")
                elif rule in ("C-D4", "C-D5") and re.fullmatch(r"C\d+", who) and int(who[1:]) in inside:
                    comps.add("ADV_TDS.6")
            out["opaque"] = opaque_keys(c, model, inside)
            if any(out["opaque"].values()):
                comps.add("ADV_FSP.6")
            if out["fmt"] >= 2:
                # A differs row of a property an SFR of the matrix cites, or
                # its H9.<n> not DECIDED row-gone once the row is gone, caps
                # ADV_SPM.1 whatever the decision says (decided by the user on
                # 2026-12-21): no agent act lifts it.
                cited = sfr_citations(c, matrix_only=True)
                for p, _, _ in differs_states(c):
                    if p in cited and out["props"].get(p, (None, None))[0] in inside | {None}:
                        comps.add("ADV_SPM.1")
            out["comps"] = [x for x in ("ADV_SPM.1", "ADV_FSP.6", "ADV_TDS.6") if x in comps]
            j = next((l for l in lines if l.startswith("judged: ")), "")
            m = re.search(r"H8 (\S+)$", j)
            out["h8"] = m.group(1) if m else "PENDING"
        out["text"] = rdepth_text(c, out)
    _RECORD_DEPTH[key] = out
    return out

def opaque_keys(c, model, inside):
    """{component: [keys]} of the opaque contracts inside the boundary whose
    function has no VERIFIED verdict row naming a catalogue row (the
    ADV_FSP.6 leg of R-DEPTH). A key of the outline in scope that the lexer
    finds no one declaration for counts as opaque, under component 0: its
    component is unknown, so it is inside (review 1, finding 5)."""
    decls = contract_decls(model, depth_format(c.prefix)[0])
    cited = set()
    ov = c.overlay_dir() or f"{c.prefix}-acsl"
    vp, cp = os.path.join(ov, "verdicts.tsv"), os.path.join(ov, "catalogue.tsv")
    if os.path.isfile(vp) and os.path.isfile(cp):
        _, crows = tsv(cp)
        ids = {r[0] for r in crows if r}
        vh, vrows = tsv(vp)
        if vh == VERD_HEADER:
            for r in vrows:
                v = dict(zip(VERD_HEADER, r))
                if v.get("verdict") == "VERIFIED" and any(i in ids for i in v.get("SA#", "").split("/")):
                    cited.add(v.get("function"))
    names, _ = excluded_names(c)
    try:
        keys = {k for k in json.loads(read(c.outline)).get("fun", {}) if k not in names}
    except (OSError, ValueError, AttributeError):
        keys = set()
    out = {}
    for key in sorted(keys | set(decls)):
        ds = decls.get(key, [])
        if key in cited:
            continue
        if len(ds) == 1 and ds[0]["form"] == "opaque" and ds[0]["component"] in inside:
            out.setdefault(ds[0]["component"], []).append(key)
        elif len(ds) != 1 and key in keys:
            out.setdefault(0, []).append(key)
    return {k: sorted(v) for k, v in out.items()}

def rollup(ledger, den_order, deps, caps):
    own = {}
    for comp in den_order:
        vs = [r["verdict"] for r in ledger if r["component"] == comp]
        if any(v == "FAIL" for v in vs):
            own[comp] = "FAIL"
        elif vs and all(v == "PASS" for v in vs):
            own[comp] = "PASS"
        else:
            own[comp] = "INCONCLUSIVE"
    capped_by = {comp: [cid for cid, comps in caps.items() if comp in comps] for comp in den_order}
    P = {comp for comp in den_order if own[comp] == "PASS" and not capped_by[comp]}
    changed = True
    while changed:
        changed = False
        for comp in list(P):
            if any(d not in P for d in deps.get(comp, [])):
                P.discard(comp)
                changed = True
    final, ann = {}, {}
    for comp in den_order:
        final[comp] = "FAIL" if own[comp] == "FAIL" else ("PASS" if comp in P else "INCONCLUSIVE")
    for comp in den_order:
        if own[comp] == "PASS" and comp not in P:
            ids = capped_by[comp] + [d for d in deps.get(comp, []) if final.get(d) != "PASS"]
            ann[comp] = ids
        else:
            ann[comp] = []
    counts = {v: sum(1 for x in final.values() if x == v) for v in ("PASS", "FAIL", "INCONCLUSIVE")}
    overall = "PASS" if counts["PASS"] == len(den_order) else ("FAIL" if counts["FAIL"] else "INCONCLUSIVE")
    return own, final, ann, counts, overall

def rollup_text(den_order, final, ann, counts, overall):
    out = ["| Component | Verdict | Annotation |", "|---|---|---|"]
    for comp in den_order:
        a = ("capped by " + " ".join(ann[comp])) if ann[comp] else "-"
        out.append(f"| {comp} | {final[comp]} | {a} |")
    out.append(counts_line(len(den_order), counts))
    out.append(f"Overall verdict: {overall}")
    return out

def counts_line(n, counts):
    return f"Components ({n}): {counts['PASS']} PASS · {counts['FAIL']} FAIL · {counts['INCONCLUSIVE']} INCONCLUSIVE."

# --------------------------------------------------------------------------
# the evaluation directory (C-C0..C-C19)

LEDGER_HEADER = ["work_unit", "component", "class", "verdict", "bucket", "attest", "plane",
                 "evidence_ref", "source"]
BUCKETS = ["NOT-APPLICABLE", "OUT-OF-SCOPE", "ENFORCED-BY-CONFIG", "BEYOND-HIGH",
           "ASSUMED-IN-TCB", "BLOCKED-ON-TOOLING", "NOT-OBSERVABLE"]
PASS_BUCKETS = BUCKETS[:4]
PLANES = ["DOC", "MODEL", "PROOF", "EXEC", "CONFIG"]
# The names of a campaign. Plane MODEL is a machine proof about the model,
# oracles.model its re-run, and model-acsl-monitoring the loop of step 3
# (renamed from LEAN, oracles.lean and lean-acsl-monitoring on 2026-12-15,
# design/proove-with-rocq.md 5.1, 5.4). A generated project carries its own
# copy of this linter, but a campaign started before the rename keeps its
# records when the linter is updated: a toe.json that lists its model oracles
# under `lean`, and not under `model`, names the campaign's records with the
# former names, and only with them. One campaign has one set of names, so the
# former names fail in any other campaign (the skeleton's canary) and the new
# ones fail in a campaign of the former names.
LEGACY_NAMES = {"MODEL": "LEAN", "model": "lean", "model-acsl-monitoring": "lean-acsl-monitoring"}

def legacy_toe(toe):
    o = toe.get("oracles") if isinstance(toe, dict) else None
    return isinstance(o, dict) and "lean" in o and "model" not in o

def legacy_names(cc7):
    """True for a campaign whose toe.json keeps the former names."""
    p = os.path.join(cc7, "toe.json")
    try:
        return legacy_toe(json.loads(read(p))) if os.path.isfile(p) else False
    except ValueError:
        return False

def name_of(cc7, new):
    """The word of the campaign for a name: the new one, or its former one."""
    return LEGACY_NAMES[new] if legacy_names(cc7) else new

def planes(cc7):
    return [name_of(cc7, p) if p == "MODEL" else p for p in PLANES]
READINESS_SECTIONS = ["## 1. Executive summary", "## 2. TOE and boundary review",
                      "## 3. Deliverables inventory", "## 4. Gap register",
                      "## 5. Formal-methods readiness", "## 6. Roadmap", "## Sign-off status"]
ETR_SECTIONS = ["## 1. Executive summary", "## 2. Identification",
                "## 3. TOE description and boundary", "## 4. Evaluation evidence inventory",
                "## 5. Results by class", "### 5.1 ASE", "### 5.2 ADV", "### 5.3 AGD",
                "### 5.4 ALC", "### 5.5 ATE", "### 5.6 AVA", "## 6. Verdict summary table",
                "## 7. Observations and recommendations", "## Annex A. Attack potential calculations",
                "## Annex B. Traceability", "## Sign-off status"]
SR_SECTIONS = ["## A. Exemptions reserved to the human", "## B. Standing prerequisites",
               "## C. Decisions and inputs awaited", "## D. Named residuals", "## E. Routed work",
               "## F. Overall disposition", "## Sign-off"]
CB_SECTIONS = ["## (a) Completeness", "## (b) Dependency admissibility", "## (c) Flag-rate band",
               "## (d) Exemption attestation", "## Observation reports", "## Facility-health verdict"]
GAPS_HEADER = ["gap_id", "components", "class", "description", "severity", "remediation",
               "effort", "blocks", "source_record", "status"]
GAP_CLASSES = ["ASE", "ADV", "AGD", "ALC", "ATE", "AVA", "FID", "DENOM", "LOOP", "META"]
MATRIX_HEADER = ["sfr", "tsfi", "class", "module_c", "impl_unit", "spm_theorem", "discharge",
                 "plane", "status"]
TOE_TYPES = {
    "toe_name": (str,), "source_dir": (str,), "scope_dir": (str,), "baseline": (dict,),
    "outline": (str,), "architecture": (str,), "barrier": (str, type(None)),
    "model_dir": (str,), "overlay_dir": (str, type(None)), "cleanroom": (str,),
    "push_guard": (str,), "hold": (list,), "corpus_missing": (list,),
    "tool_identity": (str, type(None)), "oracles": (dict,),
}
HOLD_STATES = ("BARRIER-HOLD", "PREFLIGHT-HOLD")
IDENT = re.compile(r"^\d+(?:\.\d+)+ \([A-Za-z][\w-]*\)\+awp-patches-[0-9a-f]{12}$")
# C-C10: the identity line of the project's prover, by the project's language
# (`language` of config/auto-wp.json; absent, it is C). Plane PROOF names the
# kind of evidence, a machine proof of the code against its contracts, not the
# tool: another language adds its entry here and keeps the plane.
PROVER_IDENT = {
    "c": (IDENT, "bin/framac-identity.sh"),
}

def project_language():
    """The language of the project the linter runs in (its root is the
    working directory); C when config/auto-wp.json does not say."""
    try:
        with open(os.path.join("config", "auto-wp.json"), encoding="utf-8") as f:
            lang = json.load(f).get("language")
    except (OSError, ValueError, AttributeError):
        return "c"
    return lang if isinstance(lang, str) and lang else "c"

def model_language():
    """The language of the model of the project the linter runs in
    (`model_language` of config/auto-wp.json); lean when it does not say,
    as in every project generated before --model-language."""
    try:
        with open(os.path.join("config", "auto-wp.json"), encoding="utf-8") as f:
            lang = json.load(f).get("model_language")
    except (OSError, ValueError, AttributeError):
        return "lean"
    return lang if isinstance(lang, str) and lang else "lean"

MODEL_LANGUAGES = ("lean", "rocq")
# C-C10, second half (design/proove-with-rocq.md 6.3): the identity of the
# model's toolchain, the line `bin/cc-model-check.sh --identity` prints.
# Only for a Rocq model; nothing gates the Lean toolchain (its version is
# pinned by lean-toolchain, inside the model's digest).
MODEL_IDENT = {"rocq": (re.compile(r"^Rocq \d+(?:\.\d+)+ \(OCaml \d+(?:\.\d+)+\) rocq-stdlib \d+(?:\.\d+)+$"),
                        "bin/cc-model-check.sh --identity")}
LAKE_FILES = ("lakefile.lean", "lakefile.toml", "lean-toolchain")

def norm_statement(text):
    t = "\n".join(re.sub(r"^\s*>\s?", "", l) for l in text.split("\n"))
    t = t.replace("*", "").replace("_", "")
    return re.sub(r"\s+", " ", t).strip().lower()

def check_toe(cc7, toe, problems):
    for k, types in TOE_TYPES.items():
        if k not in toe:
            problems.append(f"toe.json: no key {k}")
        elif not isinstance(toe[k], types) or (types == (str,) and not toe[k]):
            problems.append(f"toe.json: {k} is not of type {'/'.join(t.__name__ for t in types)}")
    if problems:
        return
    def exists(p, what):
        if not os.path.exists(p):
            problems.append(f"toe.json: {what} {p} does not exist")
    for k in ("source_dir", "outline", "architecture", "model_dir"):
        exists(toe[k], k)
    for k in ("barrier", "overlay_dir"):
        if toe[k] is not None:
            exists(toe[k], k)
    exists(os.path.join(toe["source_dir"], toe["scope_dir"]), "scope_dir")
    b = toe["baseline"]
    if b.get("kind") not in ("git", "sha256") or not isinstance(b.get("anchor"), str) \
            or not isinstance(b.get("files"), int):
        problems.append("toe.json: baseline is not {kind: git|sha256, anchor, files}")
    elif b["kind"] == "sha256":
        exists(b["anchor"], "baseline.anchor")
    if toe["cleanroom"] not in ("ATTESTED", "NOT-ATTESTED"):
        problems.append(f"toe.json: cleanroom is {toe['cleanroom']!r}")
    if toe["barrier"] is None and toe["cleanroom"] == "ATTESTED":
        problems.append("toe.json: cleanroom ATTESTED with no barrier file")
    for h in toe["hold"]:
        if not isinstance(h, dict) or h.get("state") not in HOLD_STATES or \
                not all(isinstance(h.get(x), str) for x in ("reason", "needs", "since")):
            problems.append(f"toe.json: hold entry {h!r}")
    if not all(isinstance(x, str) for x in toe["corpus_missing"]):
        problems.append("toe.json: corpus_missing is not a list of ids")
    # Two keys of the Rocq specification (6.2), optional: absent, the model
    # is a Lean model and has no toolchain identity.
    if "model_language" in toe and toe["model_language"] not in MODEL_LANGUAGES:
        problems.append(f"toe.json: model_language is {toe['model_language']!r}, not lean or rocq")
    if "model_tool_identity" in toe and not isinstance(toe["model_tool_identity"], (str, type(None))):
        problems.append("toe.json: model_tool_identity is not of type str/NoneType")
    # The depth format (design/more-proofs-4.md §3.1), optional: absent, a
    # profile written before the key existed, which reads as legacy.
    if "depth_format" in toe and not (toe["depth_format"] == "legacy" or (
            isinstance(toe["depth_format"], int) and not isinstance(toe["depth_format"], bool)
            and toe["depth_format"] >= 1)):
        problems.append(f"toe.json: depth_format is {toe['depth_format']!r}, not a positive integer or \"legacy\"")
    if "lean" in toe["oracles"] and "model" in toe["oracles"]:
        problems.append("toe.json: oracles.lean beside oracles.model (lean is the former name of model)")
    for plane in ("lean" if legacy_toe(toe) else "model", "wp", "gates", "tests", "witnesses"):
        lst = toe["oracles"].get(plane)
        if not isinstance(lst, list):
            problems.append(f"toe.json: oracles.{plane} is not a list")
            continue
        ids = []
        for o in lst:
            if not isinstance(o, dict) or not isinstance(o.get("id"), str) or not isinstance(o.get("cmd"), str):
                problems.append(f"toe.json: oracles.{plane} entry {o!r}")
            else:
                ids.append(o["id"])
        if len(ids) != len(set(ids)):
            problems.append(f"toe.json: oracles.{plane} ids are not unique")

def corpus_missing_now():
    """(ids whose text is absent, whether the project has the manifest)."""
    man = "cc-specs/MANIFEST.tsv"
    ids = CORPUS_IDS
    if os.path.isfile(man):
        h, rows = tsv(man, comments=True)
        if h and "id" in h:
            ids = [dict(zip(h, r))["id"] for r in rows if len(r) == len(h)]
    return [i for i in ids if not os.path.isfile(f"cc-specs/text/{i}.txt")], os.path.isfile(man)

def ledger_rows(path):
    """The data rows of a ledger as dicts; none when it is absent or has no header."""
    if not os.path.isfile(path):
        return []
    h, rows = tsv(path)
    return [dict(zip(h, r)) for r in rows] if h else []

_BASELINE = {}

def baseline_state(c):
    """The `baseline:` line of --state, without its key (baseline-hold):
    `PASS (no rebuild)`, `FAIL tree <message>`, `FAIL overlay <message>`,
    `ERROR <message>` (exit 2: an unreadable toe.json, or a baseline object
    without source_dir or with a bad kind),
    or `-` (no toe.json, no baseline pinned yet, or no
    bin/cc-baseline-verify.sh beside this script: the script is C-only).
    It is `bin/cc-baseline-verify.sh --no-rebuild PREFIX`, run from the
    project root once per process: --state reaches profile_problems both
    directly and through the overlay lint. The full check (insertions
    rebuilt) stays the gate of phase 0 and of the cycle."""
    if c.prefix in _BASELINE:
        return _BASELINE[c.prefix]
    st = "-"
    gate = os.path.join(os.environ.get("CC_LINT_DIR") or "bin", "cc-baseline-verify.sh")
    p = f"{c.cc7}/toe.json"
    pinned = os.path.isfile(p)
    if pinned:
        try:
            toe = json.loads(read(p))
            pinned = not isinstance(toe, dict) or toe.get("baseline") is not None
        except ValueError:
            pass
    if pinned and os.access(gate, os.X_OK):
        try:
            r = subprocess.run([gate, "--no-rebuild", c.prefix], capture_output=True, text=True,
                               stdin=subprocess.DEVNULL)
            lines = [l for l in r.stderr.splitlines() if l.strip()]
            # A crash of the gate: its last line says what went wrong.
            first = (lines[-1] if lines[0].startswith("Traceback") else lines[0]) if lines \
                else f"exited {r.returncode}"
            first = first[len("cc-baseline-verify: "):] if first.startswith("cc-baseline-verify: ") else first
            if r.returncode == 0:
                st = "PASS (no rebuild)"
            elif r.returncode == 2:
                st = f"ERROR {first}"
            elif first.startswith("tree: "):
                st = f"FAIL tree {first[len('tree: '):]}"
            else:
                # `overlay:`, or a failure that names no step: never read
                # as the tree, which a hold would quiet.
                st = f"FAIL overlay {first[len('overlay: '):] if first.startswith('overlay: ') else first}"
        except OSError as e:
            st = f"ERROR {gate} cannot run: {e.strerror}"
    _BASELINE[c.prefix] = st
    return st

_BARRIER_HOLD = {}

def barrier_hold_rules(c):
    """The standing holds of the hold table of /cc the barrier gate shows now:
    `intent-unreviewed` (the C-B5 line `… is not approved by a human:<name>
    row for this digest`) and `outline-rejected` (C-B4 failing, with a
    `rejected:3` row for the current outline). A transient state (a first or
    second rejection, a row being written) is none. Empty while the gate's
    inputs are not written (C-B0 missing). Computed once per run."""
    if c.prefix not in _BARRIER_HOLD:
        brep, _ = barrier_gate(c, quiet_info=True)
        out = []
        if any(l.startswith("FAIL C-B5 architecture: ") and "is not approved by a human:<name> row" in l
               for l in brep.lines):
            out.append("intent-unreviewed (C-B5)")
        if "C-B4" in brep.rules and os.path.isfile(c.barrier) and os.path.isfile(c.outline):
            _, rows, _ = barrier_rows(c.barrier)
            dg = digest(c.outline)
            if any(r.get("file") == "outline" and r.get("sha256") == dg and r.get("approved_by") == "rejected:3"
                   for r in rows):
                out.append("outline-rejected (C-B4)")
        _BARRIER_HOLD[c.prefix] = out
    return _BARRIER_HOLD[c.prefix]

def barrier_held(toe):
    """Whether hold in toe.json lists a BARRIER-HOLD."""
    hold = toe.get("hold") if isinstance(toe, dict) else None
    return isinstance(hold, list) and any(isinstance(h, dict) and h.get("state") == "BARRIER-HOLD" for h in hold)

def baseline_held(toe):
    """Whether hold in toe.json lists PREFLIGHT-HOLD baseline."""
    hold = toe.get("hold") if isinstance(toe, dict) else None
    return isinstance(hold, list) and any(
        isinstance(h, dict) and h.get("state") == "PREFLIGHT-HOLD" and h.get("reason") == "baseline"
        for h in hold)

def profile_problems(c, toe):
    """What toe.json says against the tree and the computed state (C-C0, C-V8,
    --state): step 3 that started without the profile following it, a
    computed key that is not the computed value, and a baseline that fails
    (the tree without its hold, or an overlay that is not faithful). A list
    of messages."""
    out = []
    if not isinstance(toe, dict) or not toe:
        return out
    # The baseline (baseline-hold): a tree that is not the pinned one is the
    # hold PREFLIGHT-HOLD baseline, which toe.json must list; an overlay that
    # is not faithful to the pristine tree is no hold, and stays an
    # inconsistency until the overlay is repaired.
    bl = baseline_state(c)
    if bl.startswith("FAIL tree ") and not baseline_held(toe):
        out.append(f"toe.json hold lacks PREFLIGHT-HOLD baseline while the tree is not the baseline "
                   f"({bl[len('FAIL tree '):]})")
    elif bl.startswith("FAIL overlay "):
        out.append(f"the overlay is not faithful to the pristine tree: {bl[len('FAIL overlay '):]}")
    # The standing hold (CHANGELOG, Unreleased): while the barrier gate shows
    # the hold intent-unreviewed or outline-rejected of the hold table of
    # /cc, toe.json lists a BARRIER-HOLD (a run that ends at the hold stores
    # it before it ends); `hold: []` beside such a hold read as no hold.
    bh = barrier_hold_rules(c)
    if bh and not barrier_held(toe):
        out.append(f"toe.json hold lists no BARRIER-HOLD while the barrier gate shows {', '.join(bh)}")
    named = toe.get("overlay_dir")
    conv = f"{c.prefix}-acsl"
    if named is None and os.path.isdir(conv):
        out.append(f"toe.json: overlay_dir is null while {conv}/ exists (step 3 has started)")
    ov = named if isinstance(named, str) and named else (conv if os.path.isdir(conv) else None)
    work = []
    verified = False
    if ov:
        for f in ("catalogue.tsv", "tcb.tsv", "verdicts.tsv"):
            rows = ledger_rows(os.path.join(ov, f))
            if rows:
                work.append(f"{ov}/{f} has rows")
            if f == "verdicts.tsv":
                verified = any(r.get("verdict") == "VERIFIED" for r in rows)
    if any(r.get("plane") == "PROOF" for r in ledger_rows(f"{c.cc7}/.workunits.tsv")):
        work.append("a work unit has plane PROOF")
    if work and toe.get("tool_identity") is None:
        out.append(f"toe.json: tool_identity is null while {work[0]} "
                   f"(paste the line of {PROVER_IDENT.get(project_language(), (None, 'the prover identity script'))[1]})")
    # The digits of a Frama-C identity are the project's patch set: C-V15
    # rule 5 reads the annot:missing-spec warning of patch 0019, which only
    # a Frama-C built from this patch set gives (bin/framac-identity.sh).
    ti = toe.get("tool_identity")
    if isinstance(ti, str) and project_language() == "c" and os.path.isdir("frama-c-patches"):
        dg = patch_set_digest()
        if dg is None:
            out.append("toe.json: the patch-set digest of frama-c-patches/ cannot be computed (a file of "
                       "bin/framac-identity.sh's list is missing), so tool_identity cannot be checked")
        elif not ti.endswith("+awp-patches-" + dg[:12]):
            out.append(f"toe.json: tool_identity {ti[:80]!r} does not end with +awp-patches-{dg[:12]}, the "
                       "project's patch set (frama-c-patches/): paste the line of bin/framac-identity.sh")
    oracles = toe.get("oracles")
    if verified and isinstance(oracles, dict) and oracles.get("wp") == []:
        out.append(f"toe.json: oracles.wp is empty while {ov}/verdicts.tsv has VERIFIED rows "
                   "(the evaluator has no proof recipe to re-run)")
    # The model's language (design/proove-with-rocq.md 6.2): toe.json says the
    # manifest's, and the model directory is of that language.
    ml = model_language()
    tl = toe.get("model_language", "lean")
    if tl != ml:
        out.append(f"toe.json: model_language is {tl} while config/auto-wp.json says {ml}")
    md = toe.get("model_dir")
    if isinstance(md, str) and os.path.isdir(md):
        if ml == "rocq" and not os.path.isfile(os.path.join(md, "_RocqProject")):
            out.append(f"toe.json: the model is a Rocq model and {md}/ holds no _RocqProject")
        if ml == "rocq":
            lake = [x for x in LAKE_FILES if os.path.exists(os.path.join(md, x))]
            if lake:
                out.append(f"toe.json: the model is a Rocq model and {md}/ holds {lake[0]}")
        if ml != "rocq" and os.path.exists(os.path.join(md, "_RocqProject")):
            out.append(f"toe.json: the model is a Lean model and {md}/ holds _RocqProject")
    mplane = name_of(c.cc7, "MODEL")
    on_model = any(r.get("plane") == mplane for r in ledger_rows(f"{c.cc7}/.workunits.tsv"))
    if ml == "rocq" and on_model:
        if toe.get("model_tool_identity") is None:
            out.append("toe.json: model_tool_identity is null while a work unit has plane MODEL "
                       f"(paste the line of {MODEL_IDENT['rocq'][1]})")
        if isinstance(oracles, dict) and not oracles.get("model"):
            out.append("toe.json: oracles.model is empty while a work unit has plane MODEL "
                       "(the evaluator has no model recipe to re-run)")
    if ml != "rocq" and toe.get("model_tool_identity") is not None:
        out.append("toe.json: model_tool_identity is set for a Lean model (it stays null)")
    if toe.get("cleanroom") in ("ATTESTED", "NOT-ATTESTED"):
        cl = cleanroom_state(c)
        if toe["cleanroom"] != cl:
            out.append(f"toe.json: cleanroom is {toe['cleanroom']} while the records compute {cl} "
                       "(bin/cc-lint.sh --state)")
    # depth_format is computed (pasted from --state): compared with the skill
    # pin whenever the pin can be read, so a campaign cannot become legacy by
    # losing its history, and a wrong value is found on any full clone. A
    # profile without the key is legacy.
    fmt, why = depth_format(c.prefix)
    if why.startswith(("pin ", "no skill pin")) and toe.get("depth_format", "legacy") != fmt:
        out.append(f"toe.json: depth_format is {toe.get('depth_format', 'legacy')!r} while the skill pin "
                   f"gives {fmt} ({why}; bin/cc-lint.sh --state)")
    out = F3.profile(F3_API, c.prefix, toe, out) if F3 is not None else out
    # The dialect of the build (design/build-dialect.md §3.12): dialect_flags
    # is computed, and oracles.gates holds the probe check.
    if "dialect_flags" in toe and not (isinstance(toe["dialect_flags"], list)
                                       and all(isinstance(x, str) for x in toe["dialect_flags"])):
        out.append("toe.json: dialect_flags is not a list of flag spellings")
    else:
        out += dialect_profile(c, toe, ov)
    missing, manifest = corpus_missing_now()
    cm = toe.get("corpus_missing")
    if manifest and isinstance(cm, list) and sorted(map(str, cm)) != sorted(missing):
        out.append(f"toe.json: corpus_missing is [{' '.join(map(str, cm))}] while cc-specs/text/ lacks "
                   f"[{' '.join(missing)}] (bin/cc-lint.sh --state)")
    return out

def resolve(cc7, ref):
    """B.3: against PREFIX-cc7/ first, then the project root. Evidence is a
    regular file named by a relative path with no '..'."""
    p = ref.split("#", 1)[0]
    if not p or os.path.isabs(p) or ".." in p.split("/"):
        return None
    for cand in (os.path.join(cc7, p), p):
        if os.path.isfile(cand):
            return cand
    return None

def parse_records(cc7, rep):
    """{work unit: record dict}; records with no file problems are reported later."""
    recs = {}
    wdir = os.path.join(cc7, "workunits")
    files = {}
    if not os.path.isdir(wdir):
        return recs, files
    for n in lc_sorted(os.listdir(wdir)):
        if not n.endswith(".md"):
            continue
        comp = n[:-3]
        text = read(os.path.join(wdir, n))
        files[comp] = text
        first = next((l for l in text.split("\n") if l.strip()), "")
        if first.rstrip() != f"# {comp}":
            rep.fail("C-C8", f"workunits/{n}: does not start with the heading '# {comp}'")
        cur = None
        for l in text.split("\n"):
            m = re.match(r"^\[([^\]]+)\] (\S.*)$", l)
            if m:
                cur = {"id": m.group(1), "verdict": m.group(2), "lines": {}, "file": n,
                       "dup": m.group(1) in recs}
                if m.group(1) in recs:
                    recs[m.group(1)]["dup"] = True
                else:
                    recs[m.group(1)] = cur
                continue
            if re.match(r"#{1,6} ", l):
                cur = None
                continue
            if cur is not None:
                mm = re.match(r"^(Evidence examined|Analysis|Re-run|Bucket|Gap|Remediation):\s*(.*)$", l)
                if mm:
                    cur["lines"][mm.group(1)] = mm.group(2).strip()
    return recs, files

def gap_doc(path):
    text = read(path)
    lines = [l for l in text.split("\n") if l.strip()]
    head = {}
    m = re.match(r"^# (\S+) — (.+)$", lines[0]) if lines else None
    head["_title"] = m.group(1) if m else None
    keys = ["Raised by", "Against", "Addressed to", "Wants", "Status"]
    ok = bool(m)
    for i, k in enumerate(keys, start=1):
        mm = re.match(r"^\*\*" + re.escape(k) + r":\*\* (.+)$", lines[i]) if i < len(lines) else None
        if mm:
            head[k] = mm.group(1).strip()
        else:
            ok = False
    for l in text.split("\n"):
        mm = re.match(r"^\*\*(Status|Addressed to|Wants|Waiting|Closed by):\*\*\s*(.*)$", l)
        if mm:
            head.setdefault("_all", []).append((mm.group(1), mm.group(2).strip()))
    # The receiver may write a later **Status:** line; the last one counts.
    for k, v in head.get("_all", []):
        if k == "Status":
            head["Status"] = v
    head["_ok"] = ok
    return head

def absent(r):
    """An absent-evidence row: INCONCLUSIVE, no bucket, no plane."""
    return r["verdict"] == "INCONCLUSIVE" and r["bucket"] == "-" and r["plane"] == "-"

def check_ledger(cc7, den, phase, rep):
    """C-C4, C-C5 and, when both pass, C-C6. Returns (ledger, preconditions ok)."""
    P = lambda *a: os.path.join(cc7, *a)
    # C-C4
    header, raw = tsv(P(".workunits.tsv"))
    ledger, seen = [], set()
    pre4 = False
    if header != LEDGER_HEADER:
        rep.fail("C-C4", f"{P('.workunits.tsv')}: header is not the header of the ledger")
        pre4 = True
    for n, cells in enumerate(raw, start=2):
        if len(cells) != 9:
            rep.fail("C-C4", f".workunits.tsv:{n}: {len(cells)} cells, not 9")
            pre4 = True
            continue
        r = dict(zip(LEDGER_HEADER, cells))
        r["n"] = n
        if r["work_unit"] in seen:
            rep.fail("C-C4", f".workunits.tsv:{n}: {r['work_unit']} is not unique")
            pre4 = True
        seen.add(r["work_unit"])
        d = den.get(r["work_unit"])
        if d and (r["component"], r["class"], r["source"]) != (d["component"], d["class"], d["source"]):
            rep.fail("C-C4", f".workunits.tsv:{n}: {r['work_unit']}: component/class/source differ from the denominator")
            pre4 = True
        ledger.append(r)
    # C-C5
    pre5 = False
    for r in ledger:
        n = r["n"]
        allowed = ("PASS", "FAIL", "INCONCLUSIVE") + (("PENDING",) if phase == "R" else ())
        if r["verdict"] not in allowed:
            rep.fail("C-C5", f".workunits.tsv:{n}: verdict {r['verdict']!r}"); pre5 = True
        if r["bucket"] != "-" and r["bucket"] not in BUCKETS:
            rep.fail("C-C5", f".workunits.tsv:{n}: bucket {r['bucket']!r}"); pre5 = True
        if r["attest"] not in ("-", "CANDIDATE", "ATTESTED:human"):
            rep.fail("C-C5", f".workunits.tsv:{n}: attest {r['attest']!r}"); pre5 = True
        if r["plane"] != "-" and r["plane"] not in planes(cc7):
            rep.fail("C-C5", f".workunits.tsv:{n}: plane {r['plane']!r}"); pre5 = True
        if r["plane"] == "-" and not (r["verdict"] == "PENDING" or absent(r)):
            rep.fail("C-C5", f".workunits.tsv:{n}: plane - on a row that is neither PENDING nor absent-evidence"); pre5 = True
    if pre4 or pre5:
        return ledger, False
    # C-C6
    ids = {r["work_unit"] for r in ledger}
    for w in lc_sorted(set(den) - ids):
        rep.fail("C-C6", f"{w}: no row in .workunits.tsv")
    for w in lc_sorted(ids - set(den)):
        rep.fail("C-C6", f"{w}: a row that is not in the denominator")
    pend = sum(1 for r in ledger if r["verdict"] == "PENDING")
    if phase == "E" and pend:
        rep.fail("C-C6", f"{pend} PENDING rows in phase E")
    if phase == "R":
        rep.info("C-C6", f"{pend} PENDING rows")
    return ledger, True

def found_issues_lines(path):
    """[(FAIL|WARN, message)] of bin/found-issues-lint.sh on path, run from
    the project root; a lint that is missing or cannot run is a FAIL."""
    lint = os.path.join(os.environ.get("CC_LINT_DIR") or "bin", "found-issues-lint.sh")
    if not os.access(lint, os.X_OK):
        return [("FAIL", f"{lint} is not installed: the ledger cannot be checked")]
    try:
        r = subprocess.run([lint, path], capture_output=True, text=True, stdin=subprocess.DEVNULL)
    except OSError as e:
        return [("FAIL", f"{lint} cannot run: {e.strerror}")]
    out = [(m.group(1), m.group(2)) for m in re.finditer(r"(?m)^(FAIL|WARN) (.*)$", r.stdout)]
    if r.returncode not in (0, 1):
        out.append(("FAIL", f"{lint} exited {r.returncode}: {(r.stderr.strip().splitlines() or ['-'])[-1]}"))
    return out

def lint_eval(cc7, phase_override=None):
    rep = Report()
    cc7 = cc7.rstrip("/")
    if not cc7.endswith("-cc7"):
        die(f"{cc7}: an evaluation directory is named PREFIX-cc7")
    c = Campaign(cc7[:-4])
    den, den_order = load_denominator()
    deps = load_deps()
    phase = phase_override or ("E" if os.path.isfile(os.path.join(cc7, "ETR.md")) else "R")
    P = lambda *a: os.path.join(cc7, *a)
    # C-C0
    pre = []
    need = ["toe.json", "DECISIONS.md", "READINESS.md", ".workunits.tsv", "GAPS.tsv"]
    need_dirs = ["workunits", "gaps", "evidence", "repro"]
    # Not yet written: none of the files of phases R and E exists in the
    # tree or at HEAD, and none of the directories holds anything (an empty
    # scaffold may exist). No rule is run. One file present and another
    # missing, or a file HEAD has and the tree lacks, is C-C0, as before.
    every = need + ["ETR.md", "SOFT-RESIDUAL.md", "cb-monitor-review.md", "traceability-matrix.tsv"]
    if never_written([P(f) for f in every]) and \
            not any(os.path.isdir(P(d)) and os.listdir(P(d)) for d in need_dirs):
        rep.not_written(f"{cc7}/ holds none of {', '.join(every)}")
        rep.finish()
    if phase == "E":
        need += ["ETR.md", "SOFT-RESIDUAL.md", "cb-monitor-review.md", "traceability-matrix.tsv"]
    for f in need:
        if not os.path.isfile(P(f)):
            pre.append(f"missing {P(f)}")
    for d in need_dirs:
        if not os.path.isdir(P(d)):
            pre.append(f"missing {P(d)}/")
    toe = {}
    if os.path.isfile(P("toe.json")):
        try:
            toe = json.loads(read(P("toe.json")))
            if not isinstance(toe, dict):
                pre.append("toe.json is not a JSON object")
                toe = {}
        except ValueError as e:
            pre.append(f"toe.json is not valid JSON ({e})")
    if toe:
        check_toe(cc7, toe, pre)
    c._toe = toe
    toe_ok = bool(toe) and not pre
    if not pre and toe.get("barrier") is not None:
        lines, mism, _ = audit(c)
        for l in lines:
            if l in ("barrier: NOT-HELD", "prompts: DIVERGED"):
                pre.append(f"the recomputed audit says {l}")
        pre += [f"the recomputed audit: {m}" for m in mism]
        if toe.get("cleanroom") == "ATTESTED":
            brep, _ = barrier_gate(c, quiet_info=True)
            pre += [f"cleanroom ATTESTED but the barrier gate fails: {l[5:]}" for l in brep.lines
                    if l.startswith("FAIL")]
            head = dict(l.split(": ", 1) for l in lines) if lines else {}
            if head.get("barrier") != "HELD" or head.get("prompts") != "TEMPLATE" \
                    or head.get("sandbox") != "yes" or head.get("records") != "clean" \
                    or head.get("outline-sha256") != digest(c.outline) \
                    or head.get("architecture-sha256") != digest(c.architecture):
                pre.append("cleanroom ATTESTED but the recomputed head is not HELD/TEMPLATE, "
                           "sandbox: yes and records: clean on the current files")
    if toe_ok:
        pre += profile_problems(c, toe)
    if pre:
        for p in pre:
            rep.fail("C-C0", p)
        rep.finish()
    # C-C1
    reports = [("READINESS.md", "## 1. Executive summary", "section")]
    if phase == "E":
        reports += [("ETR.md", "## 1. Executive summary", "section"),
                    ("SOFT-RESIDUAL.md", None, "before"), ("cb-monitor-review.md", None, "before")]
    want = norm_statement(STATEMENT)
    for f, start, where in reports:
        text = md_visible(read(P(f)))
        if where == "section":
            part = section_text(text, start) or ""
        else:
            hs = [i for i, h in headings(text) if h.startswith("## ")]
            part = "\n".join(text.split("\n")[:hs[0]]) if hs else text
        if want not in norm_statement(part):
            rep.fail("C-C1", f"{P(f)}: the scope-honesty statement is not "
                     + ("in section 1" if where == "section" else "before the first ## heading"))
    # C-C2, C-C3
    miss = sections_in_order(read(P("READINESS.md")), READINESS_SECTIONS)
    if miss:
        rep.fail("C-C2", f"{P('READINESS.md')}: missing or out of order: {', '.join(miss)}")
    if phase == "E":
        miss = sections_in_order(read(P("ETR.md")), ETR_SECTIONS)
        if miss:
            rep.fail("C-C3", f"{P('ETR.md')}: missing or out of order: {', '.join(miss)}")
    ledger, ok = check_ledger(cc7, den, phase, rep)
    caps, stale, drows = decision_state(c, cc7)
    own, final, ann, counts, overall = rollup(ledger, den_order, deps, caps)
    if not ok:
        rep.raw("INFO the ledger checks C-C6 to C-C13, C-C15 and C-C16 were not run: "
                "C-C4 or C-C5 failed")
    else:
        # C-C7, C-C8, C-C9
        recs, files = parse_records(cc7, rep)
        for r in ledger:
            w, n = r["work_unit"], r["n"]
            if (r["bucket"] == "-") != (r["attest"] == "-"):
                rep.fail("C-C7", f"{w}: bucket {r['bucket']} with attest {r['attest']}")
            if r["verdict"] == "FAIL" and r["bucket"] != "-":
                rep.fail("C-C7", f"{w}: a FAIL row with a bucket")
            if r["attest"] == "CANDIDATE" and r["verdict"] != "INCONCLUSIVE":
                rep.fail("C-C7", f"{w}: a CANDIDATE row is {r['verdict']}, not INCONCLUSIVE")
            if r["attest"] == "ATTESTED:human" and r["verdict"] == "PASS" and r["bucket"] not in PASS_BUCKETS:
                rep.fail("C-C7", f"{w}: PASS under bucket {r['bucket']}")
            if r["attest"] == "ATTESTED:human" and r["verdict"] not in ("PASS", "INCONCLUSIVE"):
                rep.fail("C-C7", f"{w}: an attested exemption is {r['verdict']}")
            if r["verdict"] == "PENDING":
                continue
            rec = recs.get(w)
            if rec is None:
                rep.fail("C-C8", f"{w}: no record in workunits/{r['component']}.md")
                continue
            rec["used"] = True
            L = rec["lines"]
            if rec.get("dup"):
                rep.fail("C-C8", f"{w}: more than one record")
            if rec["file"] != r["component"] + ".md":
                rep.fail("C-C8", f"{w}: its record is in workunits/{rec['file']}, not {r['component']}.md")
            if rec["verdict"] != r["verdict"]:
                rep.fail("C-C8", f"{w}: the record says {rec['verdict']!r}, the ledger {r['verdict']}")
            for k in ("Evidence examined", "Analysis"):
                if not L.get(k):
                    rep.fail("C-C8", f"{w}: no {k}: line")
            if (L.get("Evidence examined") == "none") != absent(r):
                rep.fail("C-C8", f"{w}: 'Evidence examined: none' " +
                         ("missing on an absent-evidence row" if absent(r) else "on a row that is not absent-evidence"))
            need_rerun = r["plane"] in (name_of(cc7, "MODEL"), "PROOF", "EXEC") or r["bucket"] != "-"
            if need_rerun and not L.get("Re-run", "").startswith("repro/"):
                rep.fail("C-C8", f"{w}: no Re-run: repro/<file> line")
            if (r["bucket"] != "-") != ("Bucket" in L):
                rep.fail("C-C8", f"{w}: Bucket: line " + ("missing" if r["bucket"] != "-" else "on a row without a bucket"))
            if r["bucket"] != "-" and "Bucket" in L and L["Bucket"] != f"{r['bucket']} ({r['attest']})":
                rep.fail("C-C7", f"{w}: the Bucket: line says {L['Bucket']!r}, the ledger {r['bucket']} ({r['attest']})")
            if r["verdict"] != "PASS":
                for k in ("Gap", "Remediation"):
                    if not L.get(k):
                        rep.fail("C-C8", f"{w}: no {k}: line")
            # C-C9
            if "Re-run" in L and L["Re-run"]:
                rr = L["Re-run"].split()[0]
                if not rr.startswith("repro/") or ".." in rr.split("/") or not os.path.isfile(P(rr)):
                    rep.fail("C-C9", f"{w}: Re-run file {L['Re-run']} is not an existing file under repro/")
        for w, rec in recs.items():
            if not rec.get("used"):
                rep.fail("C-C8", f"workunits/{rec['file']}: a record [{w}] with no non-PENDING row")
        comps_needed = {r["component"] for r in ledger if r["verdict"] != "PENDING"}
        for comp in lc_sorted(comps_needed):
            if comp not in files:
                rep.fail("C-C8", f"workunits/{comp}.md: missing")
        if phase == "E" and len(files) != len(den_order):
            rep.fail("C-C8", f"workunits/ holds {len(files)} files, not {len(den_order)}")
        for r in ledger:
            w = r["work_unit"]
            ref = r["evidence_ref"]
            if ref == "-":
                if not (r["verdict"] == "PENDING" or absent(r)):
                    rep.fail("C-C9", f"{w}: evidence_ref - on a row that is neither PENDING nor absent-evidence")
            else:
                if r["verdict"] == "PENDING":
                    rep.fail("C-C9", f"{w}: a PENDING row with evidence {ref}")
                if absent(r) and not re.fullmatch(r"gaps/GAP-[A-Z]+-\d+\.md", ref):
                    rep.fail("C-C9", f"{w}: an absent-evidence row may cite only gaps/<gap_id>.md")
                if resolve(cc7, ref) is None:
                    rep.fail("C-C9", f"{w}: evidence_ref {ref} is not an existing regular file "
                                     "(relative path, no '..')")
        # C-C10
        if any(r["plane"] == "PROOF" for r in ledger):
            ti = P("repro", "tool-identity.txt")
            lang = project_language()
            lines = [l for l in read(ti).split("\n") if l.strip()] if os.path.isfile(ti) else []
            if lang not in PROVER_IDENT:
                rep.fail("C-C10", f"{ti}: no prover identity is defined for the language "
                                  f"{lang!r} of config/auto-wp.json, and a row has plane PROOF")
            elif len(lines) != 1 or not PROVER_IDENT[lang][0].match(lines[0]) \
                    or "+DIRTY" in lines[0] or "+UNKNOWN" in lines[0]:
                rep.fail("C-C10", f"{ti}: not one clean line of {PROVER_IDENT[lang][1]}")
            elif lines[0] != toe.get("tool_identity"):
                rep.fail("C-C10", f"{ti}: differs from tool_identity of toe.json")
        # C-C10, second half: the identity of the model's toolchain (Rocq).
        ml = model_language()
        if ml in MODEL_IDENT and any(r["plane"] == name_of(cc7, "MODEL") for r in ledger):
            mi = P("repro", "model-identity.txt")
            lines = [l for l in read(mi).split("\n") if l.strip()] if os.path.isfile(mi) else []
            if len(lines) != 1 or not MODEL_IDENT[ml][0].match(lines[0]):
                rep.fail("C-C10", f"{mi}: not one line of {MODEL_IDENT[ml][1]}")
            elif lines[0] != toe.get("model_tool_identity"):
                rep.fail("C-C10", f"{mi}: differs from model_tool_identity of toe.json")
            else:
                author = model_record_author(c)
                tool = launch_record(c, author).get("model-tool") if author else None
                if tool and tool != lines[0]:
                    rep.warn("C-C10", f"the model of record was written by {author} with {tool}, "
                                      f"and is re-run with {lines[0]}")
        # C-C11
        for r in ledger:
            w = r["work_unit"]
            if r["bucket"] == "BEYOND-HIGH" and r["component"] != "AVA_VAN.5":
                rep.fail("C-C11", f"{w}: BEYOND-HIGH outside AVA_VAN.5")
            if r["verdict"] != "PASS":
                continue
            if r["class"] == "ATE" and r["plane"] not in ("EXEC", "DOC"):
                rep.fail("C-C11", f"{w}: an ATE row on plane {r['plane']} (a proof cannot discharge a test element)")
            if r["component"] == "ADV_SPM.1" and r["plane"] in ("EXEC", "CONFIG"):
                rep.fail("C-C11", f"{w}: ADV_SPM.1 on plane {r['plane']}")
            if r["component"] in ("ADV_FSP.6", "ADV_TDS.6") and r["source"] == "DERIVED:Part3" \
                    and r["plane"] in ("EXEC", "CONFIG"):
                rep.fail("C-C11", f"{w}: a derived formal row on plane {r['plane']}")
        if phase == "E":
            etr = read(P("ETR.md"))
            s6 = section_text(etr, "## 6. Verdict summary table") or ""
            # C-C12
            table = {}
            for cells in md_rows(s6):
                if cells and cells[0] in den_order and len(cells) >= 3:
                    if cells[0] in table:
                        rep.fail("C-C12", f"ETR.md section 6: {cells[0]} twice")
                    table[cells[0]] = cells
            for comp in den_order:
                if comp not in table:
                    rep.fail("C-C12", f"ETR.md section 6: no row for {comp}")
                elif table[comp][1] != final[comp]:
                    rep.fail("C-C12", f"ETR.md section 6: {comp} is {table[comp][1]!r}, computed {final[comp]}")
            cl = counts_line(len(den_order), counts)
            s6l = [l.strip() for l in s6.split("\n")]
            cls = [l for l in s6l if l.startswith("Components (")]
            ovs = [l for l in s6l if l.startswith("Overall verdict:")]
            if cls != [cl]:
                rep.fail("C-C12", f"ETR.md section 6: not exactly one counts line, {cl!r}")
            if ovs != [f"Overall verdict: {overall}"]:
                rep.fail("C-C12", f"ETR.md section 6: not exactly one overall line, 'Overall verdict: {overall}'")
            # C-C13
            for comp in den_order:
                if ann[comp] and comp in table:
                    for i in ann[comp]:
                        if not id_in(i, table[comp][2]):
                            rep.fail("C-C13", f"ETR.md section 6: the annotation of {comp} does not name {i}")
    _, dall = decisions(P("DECISIONS.md"))
    # C-C14
    gh, graw = tsv(P("GAPS.tsv"))
    gaps = {}
    if gh != GAPS_HEADER:
        rep.fail("C-C14", f"{P('GAPS.tsv')}: header is not the header of the register")
    else:
        for n, cells in enumerate(graw, start=2):
            if len(cells) != 10:
                rep.fail("C-C14", f"GAPS.tsv:{n}: {len(cells)} cells, not 10")
                continue
            g = dict(zip(GAPS_HEADER, cells))
            gid = g["gap_id"]
            m = re.fullmatch(r"GAP-([A-Z]+)-\d+", gid)
            if not m or m.group(1) not in GAP_CLASSES or m.group(1) != g["class"]:
                rep.fail("C-C14", f"GAPS.tsv:{n}: gap_id {gid!r} with class {g['class']!r}")
            if gid in gaps:
                rep.fail("C-C14", f"GAPS.tsv:{n}: {gid} is not unique")
            gaps[gid] = g
            if g["class"] not in GAP_CLASSES:
                rep.fail("C-C14", f"GAPS.tsv:{n}: class {g['class']!r}")
            if g["severity"] not in ("Blocker", "Major", "Minor"):
                rep.fail("C-C14", f"GAPS.tsv:{n}: severity {g['severity']!r}")
            if g["effort"] not in ("S", "M", "L", "XL"):
                rep.fail("C-C14", f"GAPS.tsv:{n}: effort {g['effort']!r}")
            if g["status"] not in ("OPEN", "ROUTED", "CLOSED"):
                rep.fail("C-C14", f"GAPS.tsv:{n}: status {g['status']!r}")
            if g["components"] != "-":
                for comp in g["components"].split():
                    if comp not in den_order:
                        rep.fail("C-C14", f"GAPS.tsv:{n}: {comp} is not a component of the package")
            if g["status"] == "ROUTED":
                doc = P("gaps", gid + ".md")
                if not os.path.isfile(doc):
                    rep.fail("C-C14", f"{gid}: ROUTED with no document gaps/{gid}.md")
                elif not gap_doc(doc)["_ok"]:
                    rep.fail("C-C14", f"gaps/{gid}.md: the six header lines are not all there")
    if os.path.isdir(P("gaps")):
        for n in lc_sorted(os.listdir(P("gaps"))):
            if not n.endswith(".md"):
                continue
            gid = n[:-3]
            if gid not in gaps:
                rep.fail("C-C14", f"gaps/{n}: no row in GAPS.tsv")
            d = gap_doc(P("gaps", n))
            to, wants, status = d.get("Addressed to"), d.get("Wants", ""), d.get("Status")
            enforcer = name_of(cc7, "model-acsl-monitoring")
            if to is not None and to not in ("cleanroom-sl", enforcer, "cc7-sl", "human"):
                rep.fail("C-C14", f"gaps/{n}: Addressed to {to!r}")
            if status is not None and status not in ("OPEN", "CLOSED"):
                rep.fail("C-C14", f"gaps/{n}: Status {status!r}")
            if to == enforcer and not re.fullmatch(r"proof|document evidence/[A-Z]{3}/\S+", wants or ""):
                rep.fail("C-C14", f"gaps/{n}: a document addressed to {enforcer} needs "
                                  "'**Wants:** proof' or '**Wants:** document evidence/<CLASS>/<file>'")
            for k, v in d.get("_all", []):
                if k == "Waiting" and not re.fullmatch(r"\S+ [0-9a-f]{12}", v):
                    rep.fail("C-C14", f"gaps/{n}: '**Waiting:** {v}' is not '<gate> <12 hex digits>'")
            if to == "cleanroom-sl":
                ruled = any(r["_cells"][0].startswith("L") and id_in(gid, r.get("Decision", ""))
                            and r.get("By") in ("MODEL-INPUT", "CODE-DIFFERS") for r in dall)
                if status == "CLOSED" and not ruled:
                    rep.fail("C-C14", f"gaps/{n}: CLOSED, addressed to cleanroom-sl, with no L# row "
                                      "ruling MODEL-INPUT or CODE-DIFFERS on it")
                if status == "OPEN" and not ruled:
                    rep.info("C-C14", f"gaps/{n}: addressed to cleanroom-sl and not yet ruled (no L# row)")
        # The once-per-key exception (C-B11): no key in two documents ruled MODEL-INPUT.
        seen_keys = {}
        for gid, keys, ruled, _ in keyed_gaps(Campaign(cc7[:-4])):
            if not ruled:
                continue
            for k in keys:
                if k in seen_keys:
                    rep.fail("C-C14", f"gaps/{gid}.md: the key {k} of its **Keys:** line was already ruled "
                                      f"MODEL-INPUT in gaps/{seen_keys[k]}.md")
                seen_keys.setdefault(k, gid)
    # C-C17 (both phases)
    ids_present = [r["_cells"][0] for r in dall]
    for hid in ("H1", "H2", "H4", "H5", "H6", "H7"):
        if hid not in ids_present:
            rep.fail("C-C17", f"DECISIONS.md: no row {hid}")
    # One row per H# id: the printers and the push guard read the first one.
    for hid in sorted({h for h in ids_present if h.startswith("H") and ids_present.count(h) > 1
                       and not (h.startswith("H3.") and h in {f"H3.{n_}" for n_, _ in idealizations(c.model_dir())})}):
        rep.fail("C-C17", f"DECISIONS.md: {ids_present.count(hid)} rows {hid}, not one")
    model = c.model_dir()
    homes = idealizations(model)
    for n_, line in homes:
        k = ids_present.count(f"H3.{n_}")
        if k != 1:
            rep.fail("C-C17", f"DECISIONS.md: {k} rows H3.{n_} for the home line I{n_}, not one")
    home_ids = {f"H3.{n_}" for n_, _ in homes}
    for hid in ids_present:
        if hid.startswith("H3.") and hid not in home_ids:
            rep.warn("C-C17", f"DECISIONS.md: {hid} has no home line in {model}/IDEALIZATIONS.md")
        if hid == "H3":
            rep.fail("C-C17", "DECISIONS.md: a plain H3 row (one H3.<n> per idealization)")
    for r in dall:
        hid = r["_cells"][0]
        if not hid.startswith("H"):
            continue
        st = r.get("Status", "")
        if st not in ("PENDING", "ASSUMED", "DECIDED"):
            rep.fail("C-C17", f"DECISIONS.md: {hid} status {st!r}")
        if hid.startswith("H3."):
            n_ = hid[3:]
            if not re.fullmatch(r"idealization I" + re.escape(n_) + r" \[[0-9a-f]{12}\]", r.get("Decision", "")):
                rep.fail("C-C17", f"DECISIONS.md: {hid} Decision is not 'idealization I{n_} [<12 hex>]'")
        if st == "DECIDED":
            by = r.get("By", "")
            if by.casefold() in NOT_A_PERSON:
                rep.fail("C-C17", f"DECISIONS.md: {hid} DECIDED with By {by!r}, not a person")
            elif simulated_by(r) and hid not in ("H2", "H6") and not re.fullmatch(r"H9\.\d+", hid):
                # The user, 2027-01-01: the word counts as a person on no
                # row; only H2, H6 and an H9.<n> row take it.
                rep.fail("C-C17", f"DECISIONS.md: {hid} DECIDED with By {by!r}: an agent-simulated signature "
                                  "is a person's on no row (only H2, H6 and an H9.<n> row take it)")
            if not DATE.match(r.get("Date", "")):
                rep.fail("C-C17", f"DECISIONS.md: {hid} DECIDED with no date")
            out = r.get("Outcome", "")
            if hid.startswith("H3.") and not re.match(r"^(accepted|rejected)\b", out):
                rep.fail("C-C17", f"DECISIONS.md: {hid} outcome {out!r}")
            if hid == "H5" and not re.match(r"^(accepted [0-9a-fA-F]{7,40}\b|rejected\b)", out):
                rep.fail("C-C17", f"DECISIONS.md: H5 outcome {out!r}, not 'accepted <commit>' or 'rejected'")
            if hid == "H6" and out not in ("push", "no-push"):
                rep.fail("C-C17", f"DECISIONS.md: H6 outcome {out!r}")
            if hid == "H8" and not re.match(r"^(accepted [0-9a-f]{64} [0-9a-f]{64}\b|rejected( P[1-9]\d*)+\b)", out):
                rep.fail("C-C17", f"DECISIONS.md: H8 outcome {out!r}, not 'accepted <systems-sha256> "
                                  "<identified-sha256>' or "
                                  "'rejected P<n> …'")
            if hid == "H1" and out.startswith("components:"):
                # The list of boundary() (review 1, finding 12): then free text.
                mb = re.match(H1_COMPONENTS, out)
                ids_ = mb.group(1).split() if mb else []
                it_ = Intent(read(c.architecture)) if os.path.isfile(c.architecture) else Intent("")
                if not ids_:
                    rep.fail("C-C17", "DECISIONS.md: H1 outcome 'components:' names no C<n>")
                for x in ids_:
                    if not re.fullmatch(r"C[1-9]\d*", x) or int(x[1:]) not in it_.components:
                        rep.fail("C-C17", f"DECISIONS.md: H1 names {x}, which is no C<n> line of {c.architecture}")
    # C-C17, depth format 2: the H9.<n> rows (decisions.md). One per differs
    # row of the model of record; DECIDED by a person (or by the bench, By
    # agent-simulated, from outside the campaign), never ASSUMED.
    dif = differs_rows(c)
    h9 = h9_rows(c)
    for (p_, k_) in sorted(dif, key=lambda x: (int(x[0][1:]), x[1])):
        k = sum(1 for x in h9 if (x[2], x[3]) == (p_, k_))
        if k != 1:
            rep.fail("C-C17", f"DECISIONS.md: {k} rows H9.<n> for the differs row {p_} {k_}, not one (the "
                              f"Decision cell 'differs {p_} {k_} [{dif[(p_, k_)]}]', PENDING until it is "
                              "decided: by a person, or by the bench's agent-simulated row)")
    if "H9" in ids_present:
        rep.fail("C-C17", "DECISIONS.md: a plain H9 row (one H9.<n> per differs row)")
    for hid, r, p_, k_, hexd in h9:
        st = r.get("Status", "")
        if p_ is None:
            rep.fail("C-C17", f"DECISIONS.md: {hid} Decision is not 'differs P<n> <key> [<12 hex>]'")
            continue
        if st == "ASSUMED":
            rep.fail("C-C17", f"DECISIONS.md: {hid} ASSUMED: an H9.<n> row is PENDING until it is decided (by a "
                              "person, or by the bench's agent-simulated row)")
        out = r.get("Outcome", "")
        if st == "DECIDED" and not out.startswith(H9_OUTCOMES):
            rep.fail("C-C17", f"DECISIONS.md: {hid} outcome {out!r}, not intent-stands, code-stands or row-gone")
        if (p_, k_) not in dif:
            if not (st == "DECIDED" and out.startswith("row-gone")):
                rep.warn("C-C17", f"DECISIONS.md: {hid}: the differs row {p_} {k_} is gone from the model and "
                                  "the row is not DECIDED row-gone (the cap of R-DEPTH stays)")
        elif st == "DECIDED" and out.startswith("row-gone"):
            rep.fail("C-C17", f"DECISIONS.md: {hid} row-gone while the differs row {p_} {k_} is in the model")
        if st == "DECIDED" and simulated_by(r):
            # Part A of the atlas's CP1 (decisions.md, *Agent-simulated
            # H9.<n> rows*): the bench's row, in the one form of no free
            # text; a decision, never a cap lifted. The word is a label,
            # not provenance.
            m9 = re.fullmatch(r"(intent-stands|code-stands|row-gone)( \(agent-simulated\))?", out)
            if not m9:
                rep.fail("C-C17", f"DECISIONS.md: {hid} outcome {out!r} by {SIMULATED_AO}, not "
                                  "'<intent-stands|code-stands|row-gone> (agent-simulated)' with no free text")
            elif (p_, k_) in dif and dif[(p_, k_)] != hexd:
                rep.info("C-C17", f"DECISIONS.md: {hid} DECIDED by {SIMULATED_AO} on another digest: stale, "
                                  "not decided (a new decision is due)")
            elif m9.group(1) == "row-gone" and (p_, k_) not in dif:
                rep.info("C-C17", f"DECISIONS.md: {hid} DECIDED row-gone by {SIMULATED_AO}: written by the "
                                  "bench from outside the campaign; act on it as decided. The cap of R-DEPTH "
                                  "stays until a person's row-gone (differs: row-gone(agent-simulated))")
            elif m9.group(1) != "row-gone" and (p_, k_) in dif:
                rep.info("C-C17", f"DECISIONS.md: {hid} DECIDED {m9.group(1)} by {SIMULATED_AO}: written by "
                                  "the bench from outside the campaign; act on it as decided (it lifts no cap)")
    # C-C17: the H10.<n> rows, the part that class configuration needs
    # (design/step3-decisions.md §3.1, §3.3; configuration-requirements.md
    # §3.3 and Q7, decided: no `accepted` of class configuration in depth
    # format 2), and an L# row on a gap that names an undecided H10.<n>.
    for msg in cc17_h10(c, dall, P):
        rep.fail("C-C17", msg)
    # C-C17 for every class (design/step3-decisions.md §3.1, §3.3).
    ovd_ = c.overlay_dir() or f"{c.prefix}-acsl"
    for msg in cc17_h10_more(c, h10_rows(c, ovd_ if os.path.isdir(ovd_) else None)):
        rep.fail("C-C17", msg)
    ov_ = c.overlay_dir()
    if dif and ov_ and os.path.isfile(os.path.join(ov_, "catalogue.tsv")):
        # A VIOLATION on the property or the contract of a differs row is
        # recorded only once a person (or the bench, agent-simulated)
        # decided intent-stands on its digest.
        props_, _ = properties(c.model_dir())
        thm = {r_["property"]: r_["theorem"] for r_ in props_ or []}
        decl = contract_decls(c.model_dir(), 2)
        ch, crows = tsv(os.path.join(ov_, "catalogue.tsv"))
        for x in crows:
            row = dict(zip(ch or [], x))
            if row.get("status") != "VIOLATION":
                continue
            t = row.get("theorem", "")
            for (p_, k_), hexd in sorted(dif.items()):
                names = [thm.get(p_, "-")] + [d["name"] for d in decl.get(k_, [])]
                if not any(n not in ("", "-") and same_name(n, t) for n in names):
                    continue
                mine = [y for y in h9 if (y[2], y[3]) == (p_, k_)]
                word = h9_word(mine[0][1], mine[0][4], hexd) if mine else "missing"
                if word != "intent-stands":
                    rep.fail("C-C17", f"catalogue row {row.get('id', '?')}: VIOLATION on {t}, the property or "
                                      f"the contract of the differs row {p_} {k_}, while its H9.<n> is {word}, "
                                      "not DECIDED intent-stands on its digest")
    # C-C20: the depth report pasted in the reports equals the computed one.
    rd = record_depth(c)
    if rd is not None and rd["state"] == "failed":
        rep.fail("C-C20", f"the depth report of the model of record fails "
                          f"({(rd['fails'] or ['no judged: line'])[0]}): the oracle is absent "
                          "(bin/cc-model-check.sh --depth, then bin/cc-lint.sh --depth)")
    unc = uncovered_line(c) if rd is not None and rd["state"] != "legacy" else None
    if unc is not None and os.path.isfile(P("ETR.md")):
        s3 = section_text(read(P("ETR.md")), "## 3. TOE description and boundary")
        if s3 is not None and unc not in [l.strip() for l in s3.split("\n")]:
            rep.fail("C-C20", f"ETR.md section 3: no line {unc!r} (the P<n> and X<n> no SFR of the ST cites)")
    if rd is not None:
        want = depth_block_norm(rd["lines"])
        for f, sec in (("READINESS.md", "## 5. Formal-methods readiness"), ("ETR.md", "### 5.2 ADV")):
            if not os.path.isfile(P(f)):
                continue
            sect = section_raw(read(P(f)), sec)
            if sect is None:
                continue  # a missing section is C-C2's
            got = depth_block(sect)
            if got is None:
                rep.fail("C-C20", f"{f} {sec[3:] if sec.startswith('## ') else sec[4:]}: no depth report "
                                  "(the output of bin/cc-lint.sh --depth PREFIX in a ```depth block)")
            elif depth_block_norm(got) != want:
                diff = next((f"{a!r} where --depth prints {b!r}" for a, b in zip(depth_block_norm(got), want)
                             if a != b), "a different number of lines")
                rep.fail("C-C20", f"{f}: the depth report differs from bin/cc-lint.sh --depth: {diff}")
    # C-C22: a PASS the derived method itself calls a FAIL (WARN until decided, §8).
    if rd is not None and rd["state"] != "legacy" and os.path.isfile(P(".workunits.tsv")):
        _, wrows = tsv(P(".workunits.tsv"))
        for r in wrows:
            w = dict(zip(LEDGER_HEADER, r))
            if w.get("verdict") != "PASS" or w.get("attest") == "ATTESTED:human":
                continue
            for msg in pass_problems(c, rd, w["work_unit"]):
                rep.warn("C-C22", f"{w['work_unit']}: PASS while {msg}")
    # C-C24 (phase E): the environment requirements reach the ST
    # (design/configuration-requirements.md §3.4).
    if phase == "E":
        for msg in cc24(c):
            rep.fail("C-C24", msg)
    # C-C23: the found-issues ledger, by bin/found-issues-lint.sh: its FAIL
    # and WARN lines (ids and line numbers only), as FAIL and WARN.
    fi_ = f"{c.prefix}-found-issues.md"
    if os.path.isfile(fi_):
        for kind, msg in found_issues_lines(fi_):
            (rep.fail if kind == "FAIL" else rep.warn)("C-C23", f"{fi_}: {msg}")
    # Row H6 opens the push. The push guard (bin/cc-pre-push.sh) refuses a
    # file that is not in the one canonical form; the same reading, here.
    if os.path.isfile(P("DECISIONS.md")):
        for msg in decisions_form(read(P("DECISIONS.md")))[0]:
            rep.fail("C-C17", f"DECISIONS.md: {msg}")
    for s in stale:
        if s.startswith("H10."):
            rep.warn("C-C17", f"DECISIONS.md: {s} is DECIDED and stale (the digest of its sheet's Statement is not "
                              "its cell's, or the sheet is missing): it accepts nothing")
        else:
            rep.warn("C-C17", f"DECISIONS.md: {s} is DECIDED and stale; its cap applies again")
    _, brows, _ = barrier_rows(c.barrier) if toe.get("barrier") else (None, [], [])
    if brows and approved_by(current_rows(brows, "architecture", digest(c.architecture)), "human"):
        h2 = drows.get("H2")
        if not h2 or h2.get("Status") != "DECIDED":
            rep.warn("C-C17", "the architecture is approved by a human: row while row H2 is not DECIDED "
                              "(cap H2 stays active)")
        elif h2.get("By", "").casefold() == SIMULATED_AO \
                or not person_approved(current_rows(brows, "architecture", digest(c.architecture))):
            rep.warn("C-C17", f"the intent is approved by a simulated AO (human:{SIMULATED_AO}; H2 DECIDED "
                              f"by {h2.get('By', '-')}), not by a person (cap H2 stays active: R-INTENT)")
    ov = c.overlay_dir()
    if ov and os.path.isfile(os.path.join(ov, "catalogue.tsv")):
        ch, crows = tsv(os.path.join(ov, "catalogue.tsv"))
        if ch and "phi" in ch and any(dict(zip(ch, x)).get("phi") == "ACCEPTED" for x in crows):
            h5 = drows.get("H5")
            if not h5 or h5.get("Status") != "DECIDED" or simulated_by(h5) \
                    or not re.match(r"^accepted [0-9a-fA-F]{7,40}", h5.get("Outcome", "")):
                rep.fail("C-C17", "a catalogue row has phi ACCEPTED while H5 is not DECIDED 'accepted <commit>'")
    if phase == "E":
        sr = read(P("SOFT-RESIDUAL.md"))
        sec_c = section_text(sr, "## C. Decisions and inputs awaited") or ""
        for r in dall:
            hid = r["_cells"][0]
            if hid.startswith("H") and (r.get("Status") != "DECIDED" or hid in stale):
                if not id_in(hid, sec_c):
                    rep.fail("C-C17", f"{hid} is not DECIDED (or is stale) and is not named in SOFT-RESIDUAL.md §C")
        sec_d = section_text(sr, "## D. Named residuals") or ""
        residuals, rtexts = {}, {}
        for l in sec_d.split("\n"):
            m = re.match(r"^- (R-[A-Z0-9-]+) — (.+?) — (.+)$", l.strip())
            if m:
                residuals[m.group(1)] = [] if m.group(2).strip() == "-" else m.group(2).split()
                rtexts[m.group(1)] = m.group(3)
        if ok:
            # C-C15
            for comp in den_order:
                if own[comp] == "PASS":
                    continue
                named = any(g["status"] != "CLOSED" and comp in g["components"].split() for g in gaps.values()) \
                    or any(comp in comps for comps in residuals.values())
                if not named:
                    rep.fail("C-C15", f"{comp} ({own[comp]}) is named by no open gap and no residual of §D")
            # C-C16
            miss = sections_in_order(sr, SR_SECTIONS)
            if miss:
                rep.fail("C-C16", f"SOFT-RESIDUAL.md: missing or out of order: {', '.join(miss)}")
            sec_a = section_text(sr, "## A. Exemptions reserved to the human") or ""
            for r in ledger:
                if r["bucket"] != "-" and not id_in(r["work_unit"], sec_a):
                    rep.fail("C-C16", f"SOFT-RESIDUAL.md §A: {r['work_unit']} (bucket {r['bucket']}) is not named")
            must = {"R-CERT": [], "R-DERIVED": [], "R-BLIND": [], "R-ST": []}
            h5 = drows.get("H5")
            if not (h5 and h5.get("Status") == "DECIDED" and re.match(r"^accepted [0-9a-fA-F]{7,40}", h5.get("Outcome", ""))
                    and "H5" not in stale and not simulated_by(h5)):
                must["R-PHI"] = []
            for cid, comps in caps.items():
                if cid in CAP_RESIDUAL:
                    must[CAP_RESIDUAL[cid]] = comps
            for rid, comps in must.items():
                if rid not in residuals:
                    rep.fail("C-C16", f"SOFT-RESIDUAL.md §D: no line '- {rid} — … — …'")
                else:
                    for comp in comps:
                        if comp not in residuals[rid]:
                            rep.fail("C-C16", f"SOFT-RESIDUAL.md §D: the {rid} line does not name {comp}")
            # The text of R-DEPTH is computed (design/more-proofs-4.md §3.9;
            # bin/cc-lint.sh --state prints it): the line holds each part.
            rdx = record_depth(c)
            if "R-DEPTH" in residuals and rdx is not None and "R-DEPTH" in must:
                for part in rdx["text"]:
                    if part not in rtexts["R-DEPTH"]:
                        rep.fail("C-C16", f"SOFT-RESIDUAL.md §D: the R-DEPTH line does not say {part!r} "
                                          "(bin/cc-lint.sh --state, r-depth:)")
            if "R-STATEMENT" in residuals and "R-STATEMENT" in must:
                for part in rstatement_text(c):
                    if part not in rtexts["R-STATEMENT"]:
                        rep.fail("C-C16", f"SOFT-RESIDUAL.md §D: the R-STATEMENT line does not say {part!r} "
                                          "(bin/cc-lint.sh --state, r-statement:)")
            sec_e = section_text(sr, "## E. Routed work") or ""
            for gid, g in gaps.items():
                if g["status"] == "ROUTED" and not id_in(gid, sec_e):
                    rep.fail("C-C16", f"SOFT-RESIDUAL.md §E: the ROUTED gap {gid} is not named")
            sec_f = [l.strip() for l in (section_text(sr, "## F. Overall disposition") or "").split("\n")]
            sfl = sec_f
            cl = counts_line(len(den_order), counts)
            if [l for l in sfl if l.startswith("Components (")] != [cl]:
                rep.fail("C-C16", f"SOFT-RESIDUAL.md §F: not exactly one counts line, {cl!r}")
            if [l for l in sfl if l.startswith("Overall verdict:")] != [f"Overall verdict: {overall}"]:
                rep.fail("C-C16", f"SOFT-RESIDUAL.md §F: not exactly one overall line, 'Overall verdict: {overall}'")
            so = section_text(sr, "## Sign-off") or ""
            m = re.search(r"(?m)^- \[( |x|X)\] Human —(.*)$", so)
            if not m:
                rep.fail("C-C16", "SOFT-RESIDUAL.md: no sign-off line '- [ ] Human —'")
            elif any(r["attest"] == "ATTESTED:human" for r in ledger) and m.group(1) == " ":
                rep.fail("C-C16", "SOFT-RESIDUAL.md: an ATTESTED:human row with the sign-off line unticked")
        # C-C18
        mh, mrows = tsv(P("traceability-matrix.tsv"), comments=True)
        st_text = read(P("evidence", "ASE", "ST.md")) if os.path.isfile(P("evidence", "ASE", "ST.md")) else ""
        fsp_text = read(P("evidence", "ADV", "ADV_FSP.md")) if os.path.isfile(P("evidence", "ADV", "ADV_FSP.md")) else ""
        sfr_homes = set(re.findall(r"(?m)^- SFR (\S+) —", st_text))
        tsfi_homes = set(re.findall(r"(?m)^- TSFI (\S+) —", fsp_text))
        # A TSFI home line may read `- TSFI <id> — keys: <outline key> … — <text>` (§3.9).
        try:
            okeys = set(json.loads(read(c.outline)).get("fun", {}))
        except (OSError, ValueError, AttributeError):
            okeys = set()
        for tid, kcell in re.findall(r"(?m)^- TSFI (\S+) — keys: ([^—\n]*?) —", fsp_text):
            for k in kcell.split():
                if k not in okeys:
                    rep.fail("C-C18", f"evidence/ADV/ADV_FSP.md: TSFI {tid}: the key {k} is not a key of {c.outline}")
        if mh != MATRIX_HEADER:
            rep.fail("C-C18", "traceability-matrix.tsv: header is not the header of the matrix")
        else:
            sfr_seen, tsfi_seen, traced = set(), set(), set()
            for n, cells in enumerate(mrows, start=2):
                if len(cells) != 9 or any(x.strip() == "" for x in cells):
                    rep.fail("C-C18", f"traceability-matrix.tsv:{n}: not nine non-empty cells")
                    continue
                m = dict(zip(MATRIX_HEADER, cells))
                if m["discharge"] not in ("proof", "test", "config", "assumed", "KNOWN-GAP"):
                    rep.fail("C-C18", f"traceability-matrix.tsv:{n}: discharge {m['discharge']!r}")
                mp = name_of(cc7, "MODEL")
                if m["plane"] not in (mp, "PROOF", "EXEC", "CONFIG", "ASSUMED"):
                    rep.fail("C-C18", f"traceability-matrix.tsv:{n}: plane {m['plane']!r}")
                if m["discharge"] == "proof" and m["plane"] == mp:
                    for msg in spm_problems(c, m["spm_theorem"]):
                        rep.fail("C-C21", f"traceability-matrix.tsv:{n}: {msg}")
                pairs = {"proof": (mp, "PROOF"), "test": ("EXEC",), "config": ("CONFIG",), "assumed": ("ASSUMED",)}
                if m["discharge"] in pairs and m["plane"] not in pairs[m["discharge"]]:
                    rep.fail("C-C18", f"traceability-matrix.tsv:{n}: discharge {m['discharge']} on plane {m['plane']}")
                st = m["status"]
                if st == "TRACED":
                    if m["discharge"] in ("assumed", "KNOWN-GAP"):
                        rep.fail("C-C18", f"traceability-matrix.tsv:{n}: discharge {m['discharge']} needs a KNOWN-GAP: status")
                    traced.add(m["sfr"])
                elif st.startswith("KNOWN-GAP:"):
                    ref = st[len("KNOWN-GAP:"):]
                    if ref not in gaps and ref not in residuals:
                        rep.fail("C-C18", f"traceability-matrix.tsv:{n}: {st} names no gap of GAPS.tsv and no residual of §D")
                else:
                    rep.fail("C-C18", f"traceability-matrix.tsv:{n}: status {st!r}")
                if m["sfr"] != "-":
                    sfr_seen.add(m["sfr"])
                    if m["sfr"] not in sfr_homes:
                        rep.fail("C-C18", f"traceability-matrix.tsv:{n}: SFR {m['sfr']} has no home line in evidence/ASE/ST.md")
                if m["tsfi"] != "-":
                    tsfi_seen.add(m["tsfi"])
                    if m["tsfi"] not in tsfi_homes:
                        rep.fail("C-C18", f"traceability-matrix.tsv:{n}: TSFI {m['tsfi']} has no home line in evidence/ADV/ADV_FSP.md")
            for s in lc_sorted(sfr_homes - sfr_seen):
                rep.fail("C-C18", f"SFR {s} (evidence/ASE/ST.md) is not in the matrix")
            for s in lc_sorted(tsfi_homes - tsfi_seen):
                rep.fail("C-C18", f"TSFI {s} (evidence/ADV/ADV_FSP.md) is not in the matrix")
            for s in lc_sorted(sfr_homes - traced):
                if not whole_word(s, sr):
                    rep.fail("C-C18", f"SFR {s} has no TRACED row and is not named in SOFT-RESIDUAL.md")
        # C-C19
        cb = read(P("cb-monitor-review.md"))
        miss = sections_in_order(cb, CB_SECTIONS)
        if miss:
            rep.fail("C-C19", f"cb-monitor-review.md: missing or out of order: {', '.join(miss)}")
        for s in CB_SECTIONS[:4]:
            t = section_text(cb, s)
            if t is not None and not re.search(r"(?m)^Result: (PASS|OBSERVATION)\s*$", t):
                rep.fail("C-C19", f"cb-monitor-review.md: {s} has no 'Result: PASS|OBSERVATION' line")
        orr = section_text(cb, "## Observation reports")
        if orr is not None:
            parts = re.split(r"(?m)^### ", orr)
            for p in parts[1:]:
                if not p.startswith("OR-"):
                    continue
                if not re.match(r"^OR-\d+ — ", p):
                    rep.fail("C-C19", f"cb-monitor-review.md: heading '### {p.splitlines()[0]}' is not '### OR-<nn> — …'")
                if not re.search(r"(?m)^Disposition: (OPEN|CLOSED)\s*$", p):
                    rep.fail("C-C19", f"cb-monitor-review.md: ### {p.splitlines()[0]} has no Disposition: line")
        fh = section_text(cb, "## Facility-health verdict")
        if fh is not None and not re.search(r"(?m)^Facility: (DISCRIMINATING|RUBBER-STAMP|SATURATED)\s*$", fh):
            rep.fail("C-C19", "cb-monitor-review.md: no 'Facility: DISCRIMINATING|RUBBER-STAMP|SATURATED' line")
    rep.finish()

# --------------------------------------------------------------------------
# the overlay (C-V0..C-V8)

CAT_HEADER = ["id", "theorem", "module", "grade", "kind", "unit", "status", "tcb", "phi", "evidence"]
TCB_HEADER = ["id", "kind", "statement", "where_used", "reducibility"]
VERD_HEADER = ["unit", "SA#", "function", "verdict", "goals", "notes"]
STATUSES = ["OPEN", "PROVEN", "CONFORMS", "ASSUMED", "VIOLATION", "TOOL-LIMIT", "OUT-OF-PLANE"]
TERMINAL = STATUSES[1:]
# The five words of the verdicts.tsv schema the common tools pin (time-loop
# skill, crosswalk-gen.sh); a status of the catalogue is not a verdict.
VERDICTS = re.compile(r"^(VERIFIED|PARSE-BLOCKED|RESIDUE\([ABC]\))$")
DECL = r"^\s*(?:@\[[^\]]*\]\s*)*(?:(?:private|protected|noncomputable|partial|unsafe|nonrec|scoped)\s+)*(?:theorem|lemma|def|abbrev|structure|inductive|instance|axiom|opaque)\s+(?:[\w.'«»]*\.)?"

def lean_code(text):
    """Lean text without its comments (`--` to the end of the line, and
    nested `/- … -/` blocks, doc comments included); line breaks are kept."""
    out, i, depth, n = [], 0, 0, len(text)
    while i < n:
        if text.startswith("/-", i):
            depth += 1
            i += 2
            continue
        if depth and text.startswith("-/", i):
            depth -= 1
            i += 2
            continue
        if not depth and text.startswith("--", i):
            j = text.find("\n", i)
            i = n if j < 0 else j
            continue
        if not depth or text[i] == "\n":
            out.append(text[i])
        i += 1
    return "".join(out)

def declares(path, theorem):
    name = theorem.split(".")[-1]
    try:
        text = lean_code(read(path))
    except OSError:
        return False
    return re.search(r"(?m)" + DECL + re.escape(name) + r"(?![\w'])", text) is not None

GRADE_TOKEN = re.compile(r"`?\[(thm|def|assumed)\]`?|`([^`\n]+)`")
LEAN_NAME = re.compile(r"[^\W\d][\w.'«»!?]*")
DECL_NAME = re.compile(r"(?m)^\s*(?:@\[[^\]]*\]\s*)*(?:(?:private|protected|noncomputable|partial|unsafe|nonrec|scoped)\s+)*"
                       r"(theorem|lemma|def|abbrev|structure|inductive|instance|axiom|opaque)\s+([\w.'«»!?]+)")
FIELD_NAME = re.compile(r"(?m)^\s+([^\W\d][\w'!?]*)\s*:(?!=)")

def readme_blocks(text):
    """The blocks of a Markdown text in which a grade applies: a list item with
    its continuation lines, a paragraph, a heading, a table cell. A cell that
    holds a tag and no name joins the nearest cell before it in its row that
    holds a name, so the documented row ``| `Name` | [thm] | … |`` grades
    Name (model-authoring-rocq.md). Every other cell is its own block: a
    module named in the first column of ``| `Toy.lean` | `Toy.ok` [thm] |``
    is not graded, and the tag of a legend row ``| `[thm]` | a `Theorem` … |``
    grades no word of the prose after it."""
    blocks, cur = [], []
    def flush():
        if cur:
            blocks.append(" ".join(cur))
            del cur[:]
    def row_blocks(s):
        out, named = [], None
        for c in s.split("|"):
            toks = list(GRADE_TOKEN.finditer(c))
            has_name = any(t.group(1) is None for t in toks)
            if toks and not has_name and named is not None:
                out[named] += " " + c
                continue
            if has_name:
                named = len(out)
            out.append(c)
        return out
    for line in text.split("\n"):
        s = line.strip()
        if not s:
            flush()
        elif s.startswith("|"):
            flush()
            blocks.extend(row_blocks(s))
        elif s.startswith("#") or re.match(r"(?:[-*+]|\d+[.)])\s", s):
            flush()
            cur.append(s)
        else:
            cur.append(s)
    flush()
    return blocks

# The heading of the free list of a README of depth format 2
# (design/better-formal-model-for-cc-6.md §5.4 item 4): no grade is read
# under it.
NOTES_HEADING = re.compile(r"(?m)^## Notes for step 3[ \t]*$")

def readme_grades(model, fmt):
    """{name: set of grades} for the names README.md of the model grades, or
    None without the file. A grade tag is `[thm]`, `[def]` or `[assumed]`, in
    a code span or not; a name is a code span that holds one Lean name. In a
    block that starts with a tag, a tag grades the names up to the next tag;
    in a block that starts with a name, a tag grades the names since the
    previous tag. In depth format 2 the reading stops at the heading `## Notes
    for step 3`."""
    p = os.path.join(model, "README.md")
    if not os.path.isfile(p):
        return None
    grades = {}
    text = read(p)
    m = NOTES_HEADING.search(text) if isinstance(fmt, int) and fmt >= 2 else None
    if m:
        text = text[:m.start()]
    for b in readme_blocks(text):
        toks = [(m.group(1), m.group(2)) for m in GRADE_TOKEN.finditer(b)]
        if not toks:
            continue
        before = toks[0][0] is not None
        tag, pending = None, []
        for g, name in toks:
            if g is not None:
                if not before:
                    for n in pending:
                        grades.setdefault(n, set()).add(g)
                    pending = []
                tag = g
            elif LEAN_NAME.fullmatch(name.strip()):
                if before:
                    grades.setdefault(name.strip(), set()).add(tag)
                else:
                    pending.append(name.strip())
    return grades

def model_declarations(model):
    """(last components of the theorems, of every declaration and field) of
    the files of the model, comments left out: the .lean files of a Lean
    model; the .v files under theories/ of a Rocq model, where a theorem is
    a sentence of the first row of the specification's table (3.3) closed
    by Qed, and a record field is a declaration. A Rocq file that cannot be
    lexed or read declares nothing (and C-V6 fails on it)."""
    if model_language() == "rocq":
        thms, decls = set(), set()
        _, files, _ = rocq_model(model)
        for rel, ds in files.items():
            for q, kw, qed, _ in ds or []:
                decls.add(q.split(".")[-1])
                if kw in ROCQ_THM and qed:
                    thms.add(q.split(".")[-1])
        return thms, decls
    thms, decls = set(), set()
    for root, dirs, files in os.walk(model):
        dirs[:] = sorted(x for x in dirs if x != ".lake")
        for n in sorted(files):
            if not n.endswith(".lean"):
                continue
            try:
                code = lean_code(read(os.path.join(root, n)))
            except (OSError, UnicodeDecodeError):
                continue
            for kw, name in DECL_NAME.findall(code):
                last = name.split(".")[-1]
                decls.add(last)
                if kw in ("theorem", "lemma"):
                    thms.add(last)
            decls.update(FIELD_NAME.findall(code))
    return thms, decls

def same_name(a, b):
    return a == b or a.endswith("." + b) or b.endswith("." + a)

# --- the Rocq readers (design/proove-with-rocq.md 3.3)

def rocq_code(text):
    """Rocq text with each character of a comment (nested `(* … *)`) and of
    the contents of a string literal replaced by a space, the quotes and the
    line breaks kept, so that an offset in it is an offset in the text (the
    gate compares the reader's places with Rocq's); or None when it cannot be
    lexed (a comment or a string left open). A string literal is lexed
    inside a comment too, so a `*)` in a
    string does not close the comment; outside a comment, a `(*` in a string
    does not open one. A doubled `""` is a quote inside a string. No reader
    then sees a keyword, a `.` or a name that is inside a comment or a
    string (`idtac "Qed".`, `"End M. Module X."`)."""
    out, i, depth, n = [], 0, 0, len(text)
    in_str = False
    while i < n:
        ch = text[i]
        if in_str:
            if ch == '"':
                if text.startswith('""', i):
                    out.append("  ")
                    i += 2
                    continue
                in_str = False
                out.append(" " if depth else '"')
            else:
                out.append(ch if ch == "\n" else " ")
            i += 1
            continue
        if ch == '"':
            in_str = True
            out.append(" " if depth else ch)
            i += 1
            continue
        if text.startswith("(*", i):
            out.append("  ")
            depth += 1
            i += 2
            continue
        if depth and text.startswith("*)", i):
            out.append("  ")
            depth -= 1
            i += 2
            continue
        out.append(ch if not depth or ch == "\n" else " ")
        i += 1
    return None if depth or in_str else "".join(out)

ROCQ_THM = ("Theorem", "Lemma", "Fact", "Remark", "Corollary", "Proposition", "Property")
ROCQ_DEF = ("Definition", "Fixpoint", "CoFixpoint", "Function", "Inductive", "CoInductive", "Variant",
            "Record", "Structure", "Class", "Instance", "Example")
ROCQ_ASSUMED = ("Parameter", "Parameters", "Axiom", "Axioms", "Conjecture", "Conjectures", "Variable", "Variables",
                "Hypothesis", "Hypotheses", "Context")
ROCQ_IDENT = r"[A-Za-z_][\w']*"
ROCQ_ATTRS = r"(?:#\[[^\]]*\]\s*)*"
ROCQ_PREFIXES = ROCQ_ATTRS + r"(?:(?:Local|Global|Polymorphic|Monomorphic|Program)\s+)*"
ROCQ_DECL_RE = re.compile(ROCQ_PREFIXES + r"(" + "|".join(ROCQ_THM + ROCQ_DEF + ROCQ_ASSUMED) + r")\b(.*)\Z", re.S)
ROCQ_MODULE_RE = re.compile(ROCQ_ATTRS + r"(Module|Section|End)\b(.*)\Z", re.S)
ROCQ_END_RE = re.compile(r"[-+*{}\s]*(Qed|Defined|Admitted|Abort|Save)\b")
# The first words of the sentences that can declare a name, an axiom or an
# admitted constant without one of the keywords the reader reads, or that
# hide such a keyword from it: control prefixes (`Time Axiom foo : False.`,
# `Fail`, `Succeed`, `Redirect`, …), `Include` (the parameters of a module
# type become axioms of the module), `Declare Module` and `Declare
# Instance`, the obligations of `Program` (`Admit Obligations.`, `Next
# Obligation. Admitted.`), `Let` (an admitted `Let` of a section is a global
# axiom: seen on 9.2), `Canonical`, `Add` (`Add Morphism … as m. Admitted.`)
# `Primitive` and `Derive` (`Derive f SuchThat … As p.` declares `f` and
# `p`). A sentence that starts with one is not read: its file declares
# nothing and fails (design/proove-with-rocq.md 3.3).
ROCQ_UNREAD = ("Time", "Timeout", "Redirect", "Fail", "Succeed", "Instructions", "Optimize", "Profile", "Include",
               "Declare", "Admit", "Next", "Obligation", "Obligations", "Solve", "Final", "Let", "Canonical", "Add",
               "Primitive", "Load", "Derive")
ROCQ_UNREAD_RE = re.compile(ROCQ_PREFIXES + r"(" + "|".join(ROCQ_UNREAD) + r")\b")
# A sentence that starts a proof: the end of the proof of a theorem before it.
ROCQ_GOAL_RE = re.compile(ROCQ_PREFIXES + r"Goal\b")
# The bullets and braces that may start a sentence of a proof (`- exact I.`,
# `{ split.`); a sentence of the readers' keywords behind them is not read.
ROCQ_BULLETS_RE = re.compile(r"[-+*{}\s]+")
# The end of a sentence: a `.` followed by white space or the end of the
# text, and not the second dot of `..`; or a `...` (`tac...`, the end of a
# sentence on 9.2) followed by white space. A `.` inside a qualified name
# (`A.B`, `x.(f)`) is followed by a name or a parenthesis.
ROCQ_STOP = re.compile(r"(?<!\.)(?:\.\.\.|\.)(?=\s|\Z)")
# The roots of the libraries of the switch (the core library, the standard
# library, Ltac2, their former name, the name of a file loaded without one):
# a model under one of them would shadow it.
ROCQ_LIBRARY_ROOTS = ("Corelib", "Stdlib", "Ltac2", "Coq", "Rocq", "Top")

# The four axioms of the standard library a model may rest on, each only as
# a recorded idealization (decision D5), by their full names on Rocq 9.2. The
# same set is LOGICAL of bin/cc-model-check.sh.
LOGICAL_AXIOMS = ("Stdlib.Logic.Classical_Prop.classic",
                  "Stdlib.Logic.FunctionalExtensionality.functional_extensionality_dep",
                  "Stdlib.Logic.PropExtensionality.propositional_extensionality",
                  "Stdlib.Logic.ProofIrrelevance.proof_irrelevance")

class RocqUnread(Exception):
    """A sentence the readers do not read exactly: its file declares nothing
    and the model fails (C-V6, bin/cc-model-check.sh), never a name dropped."""

def rocq_sentences(code):
    """[(sentence text, its offset in code)] of Rocq code (comments and
    strings blanked by rocq_code), each without its final `.` and the white
    space around it."""
    out, pos = [], 0
    for m in list(ROCQ_STOP.finditer(code)) + [None]:
        end = m.start() if m else len(code)
        s = code[pos:end]
        if m or s.strip():
            out.append((s.strip(), pos + len(s) - len(s.lstrip())))
        pos = m.end() if m else pos
    return out

def rocq_close(s, i):
    """The index of the bracket that closes the one at s[i], or None."""
    pairs, stack = {"(": ")", "{": "}", "[": "]"}, []
    for j in range(i, len(s)):
        c = s[j]
        if c in pairs:
            stack.append(pairs[c])
        elif c in ")}]":
            if not stack or stack.pop() != c:
                return None
            if not stack:
                return j
    return None

def rocq_names_colon(text):
    """[(name, its offset in text)] of `a b : T` (a type after a `:` that is
    not `:=`, `:>` or `::`), or None."""
    m = re.fullmatch(r"\s*((?:" + ROCQ_IDENT + r"\s+)*" + ROCQ_IDENT + r")\s*:(?![=>:])(.*)", text, re.S)
    if not m or not m.group(2).strip():
        return None
    names = [(w.group(0), m.start(1) + w.start()) for w in re.finditer(r"\S+", m.group(1))]
    return None if any(n == "_" for n, _ in names) else names

def rocq_binder_names(body):
    """[(name, its offset in body)] an assumption sentence declares, after its
    keyword: `a b : T` (the bare form), or a sequence of binders `(a b : T)`,
    `{a : T}`, `[a : T]`, `` `{a : T} ``, `` `(a : T) ``, `` `[a : T] ``;
    after the flag `Inline` or `Inline(n)` of a module type parameter. A
    binder without a name (`` `{EqDec A} ``, `(_ : T)`), without a type, with
    a `:=` or with any other form is not read: RocqUnread."""
    inl = re.match(r"\s+Inline(?:\s*\(\s*\d+\s*\))?(?=\s)", body)
    base = inl.end() if inl else 0
    s = body[base:].strip()
    base += len(body[base:]) - len(body[base:].lstrip())
    if not s or s[0] not in "({[`":
        names = rocq_names_colon(s)
        if names is None:
            raise RocqUnread(f"an assumption that is not `a b : T` or binders `(a b : T)`: {s[:60]!r}")
        return [(n, base + o) for n, o in names]
    names, i = [], 0
    while i < len(s):
        if s[i].isspace():
            i += 1
            continue
        j = i + 1 if s[i] == "`" else i
        k = rocq_close(s, j) if j < len(s) and s[j] in "({[" else None
        if k is None:
            raise RocqUnread(f"a binder that is not read: {s[i:i + 60]!r}")
        got = rocq_names_colon(s[j + 1:k])
        if got is None:
            raise RocqUnread(f"a binder without a name and a type: {s[i:k + 1][:60]!r}")
        names += [(n, base + j + 1 + o) for n, o in got]
        i = k + 1
    return names

def rocq_toplevel(s, token):
    """The positions of `token` in s outside any bracket."""
    out, depth, i = [], 0, 0
    while i < len(s):
        c = s[i]
        if c in "({[":
            depth += 1
        elif c in ")}]":
            depth -= 1
        elif depth == 0 and s.startswith(token, i):
            out.append(i)
            i += len(token)
            continue
        i += 1
    return out

def rocq_depths(s):
    """The bracket depth of each character of s."""
    out, depth = [], 0
    for c in s:
        if c in ")}]":
            depth -= 1
        out.append(depth)
        if c in "({[":
            depth += 1
    return out

def rocq_fields(body):
    """The field names of a `Record`, `Structure` or `Class` sentence, after
    its keyword: the items of `{ f : T; g (x : A) : U; … }` after the first
    `:=` (and an optional constructor name), or the one field of a class
    `Class C := f : T`. Any other form is RocqUnread."""
    at = rocq_toplevel(body, ":=")
    if not at:
        raise RocqUnread(f"a record without `:=`: {body.strip()[:60]!r}")
    rest = body[at[0] + 2:]
    m = re.match(r"\s*(?:" + ROCQ_IDENT + r"\s*)?\{", rest)
    if not m:
        one = re.fullmatch(r"\s*(" + ROCQ_IDENT + r")\s*:(?![=>:]).*", rest, re.S)
        if one:
            return [one.group(1)]
        raise RocqUnread(f"a record body that is not `{{ f : T; … }}`: {rest.strip()[:60]!r}")
    o = m.end() - 1
    c = rocq_close(rest, o)
    if c is None or rest[c + 1:].strip():
        raise RocqUnread(f"a record body that is not `{{ f : T; … }}`: {rest.strip()[:60]!r}")
    inner, names, last = rest[o + 1:c], [], 0
    for p in rocq_toplevel(inner, ";") + [len(inner)]:
        item = re.sub(r"^\s*" + ROCQ_ATTRS, "", inner[last:p])
        last = p + 1
        if not item.strip():
            continue
        f = re.match(r"(" + ROCQ_IDENT + r")\s*(?=[:({\[]|$)", item.strip())
        if not f or f.group(1) == "_":
            raise RocqUnread(f"a record field that is not `f : T`: {item.strip()[:60]!r}")
        names.append(f.group(1))
    return names

def rocq_module_sentence(rest):
    """(kind, name, opens) of the words after `Module`: `Module M.`, `Module
    Type S.`, `Module Import M.`, `Module Export M.`, the name possibly on the
    next line, then `: S`, `<: S`, `with Definition|Module x := …` clauses
    (a module that opens) or a `:=` outside those clauses (an alias or an
    application: opens nothing). A functor (`Module F (X : S).`) is not read:
    Print Assumptions cannot name a theorem inside it."""
    m = re.fullmatch(r"\s+(?:(?:Import|Export)\s+)?(Type\s+)?(" + ROCQ_IDENT + r")(.*)", rest, re.S)
    if not m or m.group(2) in ("Import", "Export", "Type"):
        raise RocqUnread(f"a Module sentence that is not read: {('Module' + rest)[:60]!r}")
    kind, name, tail = "Module Type" if m.group(1) else "Module", m.group(2), m.group(3)
    t = tail.strip()
    if t.startswith(("(", "[", "!")):
        raise RocqUnread(f"a functor (a module with a parameter), which the model does not use: Module {name}")
    if t and not t.startswith(":") and not t.startswith("<:"):
        raise RocqUnread(f"a Module sentence that is not read: Module {name} {t[:40]!r}")
    # Each `:=` outside brackets either starts the term of a `with Definition
    # x :=` or the path of a `with Module X :=` clause, or binds a `let` of
    # such a term (`with Definition t := let a := 1 in nat`), or is the `:=`
    # of an alias.
    last, lets = 0, 0
    for p in rocq_toplevel(tail, ":="):
        seg = tail[last:p]
        last = p + 2
        if re.search(r"\bwith\s+(?:Definition|Module)\s+[\w'.]+\s*$", seg):
            lets = 0
            continue
        flat = "".join(" " if d else c for c, d in zip(seg, rocq_depths(seg)))
        lets += len(re.findall(r"\blet\b", flat))
        if not lets:
            return kind, name, False
        lets -= 1
    return kind, name, True

def rocq_decls(code, module):
    """[(qualified name, keyword, closed by Qed, offset of the name in code or
    None)] of one file's code (comments and strings blanked), in order, read
    sentence by sentence, a sentence ending with a `.` (or `...`) followed by
    white space. Inner modules and module types add a component; sections
    add nothing. An assumption sentence gives each name it binds (`Variables
    a b : T`, `Context (h : P) {A : Type}`), with its keyword when it
    declares an axiom of the model; inside a module type its keyword is
    `module-type` (a parameter of a signature, no axiom), inside a section
    `discharged` for `Variable`, `Hypothesis` and `Context` (Rocq discharges
    them at `End`: the name is free again) and `in-section` for the others (a
    global axiom that the gate refuses as an idealization: Rocq's record of
    it cannot be told from an admitted `Let`). A `Record`, `Structure` or
    `Class` gives its fields too (keyword `field`). A theorem is closed by
    Qed when the first sentence after its statement that ends a proof is
    `Qed`, before any other declaration or `Goal`. A sentence that is not
    read raises RocqUnread: a sentence of ROCQ_UNREAD, a declaration without
    a name (an unnamed `Instance`), a theorem with a second statement
    (`Lemma a : A with b : B.`), a declaration, module, section, `Goal` or
    ROCQ_UNREAD sentence behind a bullet or a brace (`- Axiom foo : False.`),
    a `Goal` whose proof does not end with `Qed` or `Abort` (`Goal False.
    Admitted.` is the axiom `Unnamed_thm`)."""
    sents = rocq_sentences(code)
    stack, out = [], []
    def proof_end(i):
        """The sentence that ends the proof started before sents[i], or None
        when a declaration comes first."""
        for nxt, _ in sents[i:]:
            if ROCQ_DECL_RE.fullmatch(nxt) or ROCQ_MODULE_RE.fullmatch(nxt) or ROCQ_GOAL_RE.match(nxt) \
                    or ROCQ_UNREAD_RE.match(nxt):
                return None
            if ROCQ_END_RE.match(nxt):
                return nxt
        return None
    for i, (sent, at) in enumerate(sents):
        u = ROCQ_UNREAD_RE.match(sent)
        if u:
            raise RocqUnread(f"a sentence that starts with `{u.group(1)}`, which can declare what the reader "
                             f"does not see: {sent[:60]!r}")
        b = ROCQ_BULLETS_RE.match(sent)
        if b and b.end() < len(sent):
            inner = sent[b.end():]
            if ROCQ_DECL_RE.fullmatch(inner) or ROCQ_MODULE_RE.fullmatch(inner) or ROCQ_GOAL_RE.match(inner) \
                    or ROCQ_UNREAD_RE.match(inner):
                raise RocqUnread(f"a declaration behind a bullet or a brace, which the reader does not read: "
                                 f"{sent[:60]!r}")
        if ROCQ_GOAL_RE.match(sent):
            e = proof_end(i + 1)
            m = ROCQ_END_RE.match(e) if e else None
            if not m or m.group(1) not in ("Qed", "Abort") or m.end() != len(e):
                raise RocqUnread(f"a `Goal` whose proof does not end with `Qed` or `Abort`: {sent[:60]!r}")
            continue
        mm = ROCQ_MODULE_RE.fullmatch(sent)
        if mm:
            k, rest = mm.group(1), mm.group(2)
            if k == "Module":
                kind, name, opens = rocq_module_sentence(rest)
                if opens:
                    stack.append((kind, name))
                continue
            w = re.fullmatch(r"\s+(" + ROCQ_IDENT + r")\s*", rest)
            if not w:
                raise RocqUnread(f"a {k} sentence that is not read: {sent[:60]!r}")
            name = w.group(1)
            if k == "Section":
                stack.append(("Section", name))
                continue
            # End: close the innermost open module or section of that name,
            # and whatever was left open inside it.
            for j in range(len(stack) - 1, -1, -1):
                if stack[j][1] == name:
                    del stack[j:]
                    break
            continue
        md = ROCQ_DECL_RE.fullmatch(sent)
        if not md:
            continue
        kw, rest, base = md.group(1), md.group(2), at + md.start(2)
        prefix = ".".join([module] + [n for k, n in stack if k != "Section"])
        if kw in ROCQ_ASSUMED:
            kinds = {k for k, _ in stack}
            if "Module Type" in kinds:
                kw = "module-type"
            elif "Section" in kinds:
                kw = "discharged" if kw.startswith(("Variable", "Hypothes", "Context")) else "in-section"
            for x, o in rocq_binder_names(rest):
                out.append((f"{prefix}.{x}", kw, False, base + o))
            continue
        w = re.match(r"\s+(" + ROCQ_IDENT + r")(?![^\s:({\[])", rest)
        if not w or w.group(1) == "_":
            raise RocqUnread(f"a `{kw}` sentence without a name: {sent[:60]!r}")
        if kw in ROCQ_THM and len(re.findall(r"\bwith\b", rest)) > len(re.findall(r"\bmatch\b", rest)):
            raise RocqUnread(f"a {kw} with a second statement (`with`), one declaration per sentence: {sent[:60]!r}")
        qed = False
        if kw in ROCQ_THM:
            e = proof_end(i + 1)
            m = ROCQ_END_RE.match(e) if e else None
            qed = bool(m) and m.group(1) == "Qed" and m.end() == len(e)
        out.append((f"{prefix}.{w.group(1)}", kw, qed, base + w.start(1)))
        if kw in ("Record", "Structure", "Class"):
            for f in rocq_fields(rest):
                out.append((f"{prefix}.{f}", "field", False, None))
    return out

def rocq_root(model):
    """<Root> of `-Q theories <Root>`, the first line of _RocqProject, or
    None; never the root of a library of the switch."""
    p = os.path.join(model, "_RocqProject")
    try:
        first = read(p).split("\n", 1)[0].strip()
    except OSError:
        return None
    m = re.fullmatch(r"-Q theories ([A-Z][A-Za-z0-9_]*)", first)
    return m.group(1) if m and m.group(1) not in ROCQ_LIBRARY_ROOTS else None

def rocq_module(rel, root):
    """The logical name of theories/A/B.v: <Root>.A.B."""
    parts = rel[:-2].split("/")
    return ".".join([root] + parts[1:]) if parts[0] == "theories" and root else None

def rocq_model(model):
    """(root, {module path: decls or None}, {module path: why it is None})
    of the .v files under theories/ of a Rocq model. A file is None when it
    cannot be lexed or holds a sentence the readers do not read."""
    root = rocq_root(model)
    files, why = {}, {}
    base = os.path.join(model, "theories")
    for r_, ds, fs in os.walk(base):
        ds[:] = sorted(ds)
        for n in sorted(fs):
            if not n.endswith(".v"):
                continue
            rel = os.path.relpath(os.path.join(r_, n), model)
            try:
                code = rocq_code(read(os.path.join(r_, n)))
            except (OSError, UnicodeDecodeError):
                code = None
            if code is None:
                files[rel], why[rel] = None, "cannot be lexed (a comment or a string left open)"
                continue
            try:
                files[rel] = rocq_decls(code, rocq_module(rel, root or "_"))
            except RocqUnread as e:
                files[rel], why[rel] = None, f"cannot be read: {e}"
    return root, files, why

def rocq_declares(model, rel, theorem):
    """C-V1 for a Rocq model: the file `rel` declares the last component of
    `theorem` (a record field is not a declaration here, as for Lean), and
    the qualified name starts with the file's module name."""
    _, files, _ = rocq_model(model)
    decls = files.get(rel)
    if not decls:
        return False
    last = theorem.split(".")[-1]
    return any(q.split(".")[-1] == last for q, kw, _, _ in decls if kw != "field")

def rocq_prefix_ok(model, rel, theorem):
    mod = rocq_module(rel, rocq_root(model))
    return bool(mod) and theorem.startswith(mod + ".")

REQUIRE_FORM = re.compile(r"From (Stdlib|[A-Z][A-Za-z0-9_]*) Require(?: (?:Import|Export))?((?: [A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*)+)\.")

def rocq_requires(code, root):
    """The model files a file requires, or None when one of its `Require`
    sentences is not in one of the two forms of the specification (3.1):
    `From Stdlib Require [Import|Export] A B.C.` and the same with <Root>,
    each on a line of its own."""
    deps = []
    for line in code.split("\n"):
        if not re.search(r"\bRequire\b", line):
            continue
        m = REQUIRE_FORM.fullmatch(line.strip())
        if not m or (m.group(1) != "Stdlib" and m.group(1) != root):
            return None
        if m.group(1) == root:
            deps += ["theories/" + x.replace(".", "/") + ".v" for x in m.group(2).split()]
    return deps

def never_written(paths):
    """None of the paths exists in the tree, and none is tracked at HEAD: they
    were never written (not yet written). A path HEAD has and the tree lacks
    was deleted, which is a FAIL of its rule, never "not yet written"."""
    return not any(os.path.lexists(p) or git_head(p)[1] for p in paths)

def overlay_unwritten(d):
    """An overlay directory that holds none of its three ledgers, none of them
    tracked at HEAD either: step 3 has not written it yet. One ledger present
    and another missing, or ledgers deleted from a committed overlay, is a
    FAIL (C-V0), as before."""
    return never_written([os.path.join(d, f) for f in ("catalogue.tsv", "tcb.tsv", "verdicts.tsv")])

def lint_overlay(d, model=None, profile=None, frame=False, callees=False, read_c=True):
    """The report of the overlay rules; `profile` is the list of
    profile_problems of the campaign the overlay belongs to, when it has one.
    `frame`: C-V9 is a FAIL (else a WARN, until the measurement of stage 3b
    of design/more-proofs-4.md decides). `callees`: C-V10 and C-V11 are FAIL
    (else WARN in every depth format [Q13] of
    design/better-formal-model-for-cc-6.md; its stage 6, FAIL in depth
    format 2 once the pilot shows one hook terminal, is not done).
    `read_c`: False leaves C-V10 and C-V11 out (--state, which counts FAIL
    lines only, and would otherwise read the pristine tree every cycle)."""
    rep = Report()
    files = {"catalogue.tsv": CAT_HEADER, "tcb.tsv": TCB_HEADER, "verdicts.tsv": VERD_HEADER}
    if overlay_unwritten(d):
        rep.not_written(f"{d}/ holds none of {', '.join(files)}")
        return rep
    data = {}
    for f, h in files.items():
        p = os.path.join(d, f)
        if not os.path.isfile(p):
            rep.fail("C-V0", f"missing {p}")
            continue
        header, rows = tsv(p)
        if header != h:
            rep.fail("C-V0", f"{p}: header is not {chr(9).join(h)!r}")
            continue
        bad = [i for i, r in enumerate(rows, start=2) if len(r) != len(h)]
        if bad:
            rep.fail("C-V0", f"{p}: line {bad[0]} has not {len(h)} cells")
            continue
        data[f] = [dict(zip(h, r)) for r in rows]
    if rep.failed:
        return rep
    cat, tcb, ver = data["catalogue.tsv"], data["tcb.tsv"], data["verdicts.tsv"]
    seen = set()
    for r in cat:
        i = r["id"]
        if not re.fullmatch(r"T\d+", i):
            rep.fail("C-V1", f"catalogue: id {i!r}")
        if i in seen:
            rep.fail("C-V1", f"catalogue: {i} is not unique")
        seen.add(i)
        if r["grade"] not in ("thm", "def", "assumed"):
            rep.fail("C-V1", f"catalogue {i}: grade {r['grade']!r}")
        if not re.fullmatch(r"K[1-6]", r["kind"]):
            rep.fail("C-V1", f"catalogue {i}: kind {r['kind']!r}")
        if r["status"] not in STATUSES:
            rep.fail("C-V1", f"catalogue {i}: status {r['status']!r}")
        if r["phi"] not in ("-", "CHECKED", "ACCEPTED"):
            rep.fail("C-V1", f"catalogue {i}: phi {r['phi']!r}")
        if model is not None:
            mp = os.path.join(model, r["module"])
            rocq = model_language() == "rocq"
            if not os.path.isfile(mp):
                rep.fail("C-V1", f"catalogue {i}: module {r['module']} is not a file of {model}")
            elif not (rocq_declares(model, os.path.normpath(r["module"]), r["theorem"]) if rocq
                      else declares(mp, r["theorem"])):
                rep.fail("C-V1", f"catalogue {i}: {r['module']} does not declare {r['theorem']}")
            elif rocq and not rocq_prefix_ok(model, os.path.normpath(r["module"]), r["theorem"]):
                rep.fail("C-V1", f"catalogue {i}: {r['theorem']} is not named by the module of {r['module']} "
                                 f"({rocq_module(os.path.normpath(r['module']), rocq_root(model)) or 'no -Q root'})")
    tids = set()
    # A TOOL-LIMIT contract row a row of step 3 waits for is named in that
    # row's tcb cell by its catalogue id (C-V11, the exit of
    # design/better-formal-model-for-cc-6.md §4 [Q15]); only TOOL-LIMIT: a
    # CONFORMS callee satisfies the wait without being named (review 1 of
    # the implementation, finding 5).
    exits = {r["id"] for r in cat if r["grade"] == "def" and r["status"] == "TOOL-LIMIT"}
    for r in tcb:
        i = r["id"]
        if not i or " " in i:
            rep.fail("C-V1", f"tcb: id {i!r}")
        if i in tids:
            rep.fail("C-V1", f"tcb: {i} is not unique")
        tids.add(i)
        if r["kind"] not in ("idealization", "stub", "frame", "concurrency", "other", "compiler", "allocator",
                             "toolchain", "binding", "configuration"):
            rep.fail("C-V1", f"tcb {i}: kind {r['kind']!r}")
        if r["reducibility"] not in ("LOOP-DISCHARGEABLE", "HARD", "IRREDUCIBLE"):
            rep.fail("C-V1", f"tcb {i}: reducibility {r['reducibility']!r}")
    for n, r in enumerate(ver, start=2):
        if not VERDICTS.match(r["verdict"]):
            rep.fail("C-V1", f"verdicts.tsv:{n}: verdict {r['verdict']!r}")
    for r in cat:
        i, st, g, k = r["id"], r["status"], r["grade"], r["kind"]
        allowed = {"PROVEN": g == "thm", "CONFORMS": g == "def", "ASSUMED": g == "assumed" and k == "K3",
                   "VIOLATION": g in ("thm", "def"), "TOOL-LIMIT": g in ("thm", "def"),
                   "OUT-OF-PLANE": k == "K6"}
        if st in allowed and not allowed[st]:
            rep.fail("C-V2", f"catalogue {i}: {st} for grade {g}, kind {k}")
        if st in ("PROVEN", "CONFORMS") and r["phi"] == "-":
            rep.fail("C-V2", f"catalogue {i}: {st} with phi -")
        ids = [] if r["tcb"] == "-" else r["tcb"].split()
        for t in ids:
            if t not in tids and t not in exits:
                rep.fail("C-V3", f"catalogue {i}: tcb id {t} is not a row of tcb.tsv"
                                 + (" (nor a TOOL-LIMIT contract row)" if re.fullmatch(r"T\d+", t) else ""))
        # An ASSUMED or K3 row names a row of tcb.tsv: a catalogue id (the
        # TOOL-LIMIT exit) is no trust id.
        if (st == "ASSUMED" or k == "K3") and not [t for t in ids if t in tids]:
            rep.fail("C-V3", f"catalogue {i}: {'ASSUMED' if st == 'ASSUMED' else 'K3'} with no tcb id (a row of tcb.tsv)")
        ev = r["evidence"]
        evp = ev.split('#')[0]
        # Evidence is a regular file named by a relative path with no `..`.
        ev_ok = ev != "-" and not os.path.isabs(evp) and ".." not in evp.split("/") and os.path.isfile(evp)
        if st in TERMINAL and not ev_ok:
            rep.fail("C-V4", f"catalogue {i}: {st} with evidence {ev!r} that is not a file of the project")
        if st == "OPEN" and ev != "-" and not ev_ok:
            rep.fail("C-V4", f"catalogue {i}: OPEN with evidence {ev!r} that is not a file of the project")
        if st in ("PROVEN", "CONFORMS"):
            naming = [v for v in ver if i in v["SA#"].split("/")]
            if not naming:
                rep.fail("C-V4", f"catalogue {i}: {st} and named by no row of verdicts.tsv")
            elif any(v["verdict"] != "VERIFIED" for v in naming):
                rep.fail("C-V4", f"catalogue {i}: {st} and named by a verdicts.tsv row that is not VERIFIED")
    opened = [r["id"] for r in cat if r["status"] == "OPEN"]
    for i in opened:
        rep.fail("C-V5", f"catalogue {i}: OPEN")
    if not cat:
        rep.fail("C-V5", "catalogue: no row; an empty catalogue discharges nothing")
    loop = sum(1 for r in tcb if r["reducibility"] == "LOOP-DISCHARGEABLE")
    rep.info("C-V5", f"{len(opened)} OPEN rows; {loop} LOOP-DISCHARGEABLE trusted items")
    # C-V6: the catalogue against the properties the model grades. Not run on
    # an empty catalogue, which C-V5 has failed.
    if model is not None and cat:
        grades = readme_grades(model, depth_format(d[:-5])[0] if d.endswith("-acsl") else 1)
        thms, decls = model_declarations(model)
        need = []
        for name, gs in sorted((grades or {}).items()):
            last = name.split(".")[-1]
            if ("thm" in gs and last in thms) or ("assumed" in gs and last in decls):
                need.append(name)
        # A name written twice, once in full and once short, is one property.
        need = [n for n in need if not any(m != n and m.endswith("." + n) for m in need)]
        if model_language() == "rocq":
            # A file the readers cannot read declares nothing: it fails, so
            # that no name it holds is dropped silently.
            for rel, w in sorted(rocq_model(model)[2].items()):
                rep.fail("C-V6", f"{model}/{rel} {w}")
        if grades is not None and model_language() == "rocq":
            # A [thm] of a Rocq model is a theorem closed by Qed: a name the
            # model declares only otherwise (a Definition … Qed, an
            # Admitted lemma) is not proved (design/proove-with-rocq.md 3.3).
            for name, gs in sorted(grades.items()):
                last = name.split(".")[-1]
                if "thm" in gs and last in decls and last not in thms:
                    rep.fail("C-V6", f"{model}/README.md grades {name} [thm], and the model declares it "
                                     "only as something else than a theorem closed by Qed")
        if grades is None:
            rep.fail("C-V6", f"{model}/README.md is missing: it grades the properties the catalogue must cover")
        elif not need:
            rep.fail("C-V6", f"{model}/README.md grades no [thm] or [assumed] name that the model declares: "
                             "the coverage cannot be computed")
        else:
            missing = [n for n in need if not any(same_name(r["theorem"], n) for r in cat)]
            for n in missing:
                g = "/".join(x for x in ("thm", "assumed") if x in grades[n])
                rep.fail("C-V6", f"catalogue: no row for {n}, graded [{g}] in {model}/README.md")
            for r in cat:
                gs = set()
                for n, g in grades.items():
                    if same_name(r["theorem"], n):
                        gs |= g
                if gs and r["grade"] in ("thm", "def", "assumed") and r["grade"] not in gs:
                    rep.fail("C-V6", f"catalogue {r['id']}: grade {r['grade']} while {model}/README.md grades "
                                     f"{r['theorem']} [{'/'.join(sorted(gs))}]")
                elif not gs and r["grade"] in ("thm", "assumed"):
                    rep.fail("C-V6", f"catalogue {r['id']}: grade {r['grade']} for {r['theorem']}, which "
                                     f"{model}/README.md does not grade")
            extra = sum(1 for n, g in grades.items() if g == {"def"}
                        and not any(same_name(r["theorem"], n) for r in cat))
            rep.info("C-V6", f"{len(need)} graded [thm] or [assumed] properties, {len(missing)} without a row; "
                             f"{extra} [def] names without a row (a row is written when a unit is checked against one)")
    # C-V10 and C-V11 (design/better-formal-model-for-cc-6.md §4): computed
    # here, since the WARN of C-V7 names the keys an OPEN row waits for.
    cv = None
    if read_c and model is not None and cat and d.endswith("-acsl"):
        try:
            cv = Callees(d, model, cat, tcb, ver).run()
        except Exception as e:  # fail closed: a finding, never a silent pass
            (rep.fail if callees else rep.warn)("C-V11", f"the files of {d} cannot be read for the rule: "
                                                         f"{type(e).__name__}: {e}")
    # C-V7: the working ledger names rows of the record. Not run on an empty
    # catalogue either.
    if cat:
        ids = {r["id"] for r in cat}
        for n, v in enumerate(ver, start=2):
            if v["SA#"] == "-":
                continue
            for i in v["SA#"].split("/"):
                if i not in ids:
                    rep.fail("C-V7", f"verdicts.tsv:{n}: SA# names {i!r}, which is not a row of the catalogue")
        for r in cat:
            naming = [v for v in ver if r["id"] in v["SA#"].split("/")]
            if r["status"] == "OPEN" and r["evidence"] == "-" and naming \
                    and all(v["verdict"] == "VERIFIED" for v in naming):
                keys = (cv.waits.get(r["id"]) if cv else None) or []
                rep.warn("C-V7", f"catalogue {r['id']}: OPEN while every row of verdicts.tsv that names it is "
                                 "VERIFIED (pass Gate Φ and record the status)"
                                 + (f"; it waits for {' '.join(keys)} (C-V11)" if keys else ""))
        bare = sum(1 for v in ver if v["verdict"] == "VERIFIED" and v["SA#"] == "-")
        if bare:
            rep.info("C-V7", f"{bare} VERIFIED rows of verdicts.tsv bear no catalogue id: "
                             "they are no record of enforcement")
    # C-V8: the profile of the campaign follows the overlay.
    for msg in profile or []:
        rep.fail("C-V8", msg)
    # C-V9: the members and the frame of each system (design/more-proofs-4.md §3.8).
    if model is not None and cat:
        for msg in frame_problems(d, model, cat, tcb, ver):
            (rep.fail if frame else rep.warn)("C-V9", msg)
    if cv is not None:
        for msg in cv.c10:
            (rep.fail if callees else rep.warn)("C-V10", msg)
        for msg in cv.c10_warn:
            rep.warn("C-V10", msg)
        for msg in cv.ins_bad:
            rep.fail("C-V10", f"{msg}: the insertion file is not read as bin/cc-insert.sh reads it")
        for msg in cv.c11:
            (rep.fail if callees else rep.warn)("C-V11", msg)
        for msg in cv.c11_warn:
            rep.warn("C-V11", msg)
        for msg in cv.info:
            rep.info("C-V11", msg)
    # C-V12, the part of kind configuration, and C-V19
    # (design/configuration-requirements.md; conf_overlay).
    c12, f19, w19, i19 = conf_overlay(d, model, tcb, cat, cv, read_c, ver)
    for msg in c12:
        rep.fail("C-V12", msg)
    # C-V18: the run record of every recipe log of a banked row (FAIL for a
    # unit with an insertion file; `no run record` is a WARN otherwise, FAIL
    # with --callees).
    if d.endswith("-acsl") and cat:
        f18, w18 = cv18(d, cat, ver, callees)
        for msg in f18:
            rep.fail("C-V18", msg)
        for msg in w18:
            rep.warn("C-V18", msg)
    # C-V16 and C-V17 (design/build-dialect.md §3.11): the dialect of the
    # build, for the campaign of an overlay PREFIX-acsl (its toe.json, as
    # C-V18); FAIL; one WARN for a campaign without a recorded database.
    if d.endswith("-acsl") and Campaign(d[:-5]).toe():
        try:
            f16, w16, i16, f17, i17 = dialect_overlay(d, cat, ver, tcb, cv, read_c)
        except Exception as e:  # fail closed: a finding, never a silent pass
            f16, w16, i16, f17, i17 = [f"the dialect of {d} cannot be read for the rule: {type(e).__name__}: {e}"], \
                [], [], [], []
        for msg in dict.fromkeys(f16):
            rep.fail("C-V16", msg)
        for msg in w16:
            rep.warn("C-V16", msg)
        for msg in i16:
            rep.info("C-V16", msg)
        for msg in dict.fromkeys(f17):
            rep.fail("C-V17", msg)
        for msg in i17:
            rep.info("C-V17", msg)
    # C-V14 and C-V15 (design/compiler-level-trust.md §3.3): read with or
    # without --model, WARN, FAIL with --callees, for the campaign of the
    # overlay (its toe.json, as C-V18). Not under --state (read_c), which
    # counts FAIL lines and does not read the C files.
    if read_c and d.endswith("-acsl") and cat and Campaign(d[:-5]).toe():
        try:
            ct = CompilerTrust(d, cat, tcb, ver, cv if cv is not None else Callees(d, None, cat, tcb, ver)).run()
            c14, c15, i14, w14 = ct.c14, ct.c15, ct.info, ct.warn
        except Exception as e:  # fail closed: a finding, never a silent pass
            c14, c15, i14, w14 = [f"the files of {d} cannot be read for the rule: {type(e).__name__}: {e}"], [], [], []
        for rule, msgs in (("C-V14", c14), ("C-V15", c15)):
            for msg in dict.fromkeys(msgs):
                (rep.fail if callees else rep.warn)(rule, msg)
        # The early warnings of the directive scan: WARN, with --callees too.
        for msg in dict.fromkeys(w14):
            rep.warn("C-V14", msg)
        for msg in i14:
            rep.info("C-V14", msg)
    # C-V13 (design/wp-allocation-freshness.md §3.4): with --model, on the
    # text C-V10 reads; FAIL, part 3 outside the contradictory pair WARN,
    # FAIL with --callees.
    if read_c and model is not None and cat and d.endswith("-acsl"):
        if cv is None:
            rep.fail("C-V13", f"the files of {d} cannot be read for the rule (see C-V11)")
        else:
            try:
                at = AllocTrust(d, cat, tcb, ver, cv, callees).run()
                f13, w13, i13 = at.fail, at.warn, at.info
            except Exception as e:  # fail closed: a finding, never a silent pass
                f13, w13, i13 = [f"the files of {d} cannot be read for the rule: {type(e).__name__}: {e}"], [], []
            for msg in dict.fromkeys(f13):
                rep.fail("C-V13", msg)
            for msg in dict.fromkeys(w13):
                rep.warn("C-V13", msg)
            for msg in i13:
                rep.info("C-V13", msg)
    # C-V12, the part the kind allocator needs (its reserve): read with or
    # without --model, under --state too.
    # C-V12, the rest of the rule (design/step3-decisions.md §3.2): test (a)
    # for the kinds of class trust (the reserves of allocator and toolchain
    # included), (b) and (c) for the sheets of class trust, (d) to (f); read
    # with or without --model, under --state too.
    f12, w12 = cv12_rest(d, model, tcb, cat, ver)
    for msg in f12:
        rep.fail("C-V12", msg)
    for msg in w12:
        rep.warn("C-V12", msg)
    for msg in f19:
        rep.fail("C-V19", msg)
    for msg in w19:
        rep.warn("C-V19", msg)
    for msg in i19:
        rep.info("C-V19", msg)
    return rep

FRAME_HEADER = ["function", "how", "callers", "evidence"]

def depth_report(c, model, previous=None):
    """The lines of the depth report of a model (print_depth). A report that
    cannot be computed (an exception, an unreadable file) is not legacy: it
    is a report that fails, `FAIL C-D0 …` then `judged: not measured (C-D0)`
    (review 1, finding 6)."""
    import contextlib, io
    out = io.StringIO()
    try:
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            print_depth(c.prefix, model, previous)
    except SystemExit:
        pass
    except Exception as e:
        return [l for l in out.getvalue().split("\n") if l] + [
            f"FAIL C-D0 the depth report of {model} cannot be computed: {type(e).__name__}: {e}",
            "judged: not measured (C-D0)"]
    lines = [l for l in out.getvalue().split("\n") if l]
    return lines or [f"FAIL C-D0 the depth report of {model} is empty", "judged: not measured (C-D0)"]

def depth_state(lines):
    """legacy | measured | failed, of the lines of a depth report: a report
    with a FAIL line, or without its judged: line, failed."""
    if any(l.startswith("FAIL ") for l in lines) or not any(l.startswith("judged: ") for l in lines) or \
            any(l.startswith("judged: not measured") for l in lines):
        return "failed"
    if lines[0].startswith("depth: legacy"):
        return "legacy"
    return "measured"

def report_members(lines):
    """{system: {key: form}} of the `members` lines of a depth report. The
    member forms of depth format 2 are read (`performs`, C-V9 of format 2):
    a report of format 1 never names one."""
    out = {}
    for l in lines:
        m = re.match(r"^members C\d+ (\S+) (.*)$", l)
        if not m:
            continue
        form = None
        for w in m.group(2).split():
            if w.endswith(":") and w[:-1] in MEMBER_FORMS_2:
                form = w[:-1]
            elif form:
                out.setdefault(m.group(1), {})[w] = form
    return out

def frame_problems(d, model, cat, tcb, ver):
    """C-V9 (design/more-proofs-4.md §3.8): what a K2 invariant needs of its
    members and of its frame, read from the depth report of the model, the
    catalogue and PREFIX-acsl/frame/. Nothing for a model the depth report
    does not measure."""
    if not d.endswith("-acsl"):
        return []
    c = Campaign(d[:-5])
    lines = depth_report(c, model)
    st = depth_state(lines)
    if st == "failed" and os.path.isfile(os.path.join(model, dl_prelude(model))):
        # A model with a prelude whose report fails: the rule cannot be read,
        # and is not switched off (review 1, finding 6).
        why = next((l for l in lines if l.startswith("FAIL ")), "no judged: line")
        return [f"the depth report of {model} fails ({why}): the members and the frame cannot be checked"]
    if st != "measured":
        return []
    out = []
    rows, _ = properties(model)
    rows = rows or []
    members = report_members(lines)
    decls = contract_decls(model, depth_format(c.prefix)[0])
    def decl_of(key):
        ds = decls.get(key, [])
        return ds[0]["name"] if len(ds) == 1 else None
    def cat_rows(name):
        return [r for r in cat if same_name(r["theorem"], name)]
    tkind = {r["id"]: r["kind"] for r in tcb}
    # 4. the kind of the row of a property theorem: an invariant row is K2,
    # a law row K1 or K4 (never K6); so rule 1 cannot be evaded by the kind
    # (review 1, finding 7). An excludes theorem may be of any kind.
    for r in cat:
        for p in rows:
            if p["theorem"] == "-" or p["kind"] not in ("invariant", "law") or \
                    not same_name(r["theorem"], p["theorem"]):
                continue
            want = ("K2",) if p["kind"] == "invariant" else ("K1", "K4")
            if r["kind"] not in want:
                out.append(f"catalogue {r['id']}: kind {r['kind']} for {r['theorem']}, the theorem of the "
                           f"{p['kind']} row {p['property']} of PROPERTIES.tsv (an invariant row is K2, a law "
                           "row K1 or K4)")
    systems = sorted({p["system"] for p in rows if p["kind"] == "invariant" and p["system"] != "-"})
    for sname in systems:
        mem = next((v for k, v in members.items() if same_name(k, sname)), {})
        frows = [r for r in cat_rows(sname) if r["kind"] == "K2" and r["grade"] == "def"]
        frow = frows[0] if frows else None
        # 1. a PROVEN invariant needs every member row and the frame row CONFORMS
        for p in rows:
            if p["kind"] != "invariant" or p["grade"] != "thm" or not same_name(p["system"], sname):
                continue
            for r in cat_rows(p["theorem"]):
                if r["status"] != "PROVEN":
                    continue
                for key in sorted(mem):
                    name = decl_of(key)
                    mrows = cat_rows(name) if name else []
                    if not mrows:
                        out.append(f"catalogue {r['id']}: PROVEN while the member {key} of {sname} has no row")
                    elif (mrows[0]["kind"], mrows[0]["grade"]) != ("K2", "def"):
                        out.append(f"catalogue {r['id']}: PROVEN while the member row {mrows[0]['id']} ({key}) "
                                   f"is of kind {mrows[0]['kind']} and grade {mrows[0]['grade']}, not K2 and def")
                    elif mrows[0]["status"] != "CONFORMS":
                        out.append(f"catalogue {r['id']}: PROVEN while the member row {mrows[0]['id']} "
                                   f"({key}) is {mrows[0]['status']}")
                if frow is None:
                    out.append(f"catalogue {r['id']}: PROVEN while {sname} has no frame row")
                elif frow["status"] != "CONFORMS":
                    out.append(f"catalogue {r['id']}: PROVEN while the frame row {frow['id']} is {frow['status']}")
        fp = os.path.join(d, "frame", f"{sname}.tsv")
        if frow is None and not os.path.isfile(fp):
            continue
        # 2. the frame file
        if not os.path.isfile(fp):
            out.append(f"{fp}: missing (the frame row {frow['id']} of {sname})")
            continue
        header, frs = tsv(fp)
        if header != FRAME_HEADER or any(len(x) != 4 for x in frs):
            out.append(f"{fp}: header is not {chr(9).join(FRAME_HEADER)!r} or a line has not 4 cells")
            continue
        frs = [dict(zip(FRAME_HEADER, x)) for x in frs]
        names_x, _ = excluded_names(c)
        try:
            keys = {k for k in json.loads(read(c.outline)).get("fun", {}) if k not in names_x}
        except (OSError, ValueError, AttributeError):
            keys = set()
        listed = [x["function"] for x in frs]
        for k in sorted(keys - set(listed)):
            out.append(f"{fp}: no line for {k}")
        for k in sorted(set(listed) - keys):
            out.append(f"{fp}: {k} is not a key of the outline in scope")
        for k in sorted({k for k in listed if listed.count(k) > 1}):
            out.append(f"{fp}: two lines for {k}")
        ids = [] if frow is None or frow["tcb"] == "-" else frow["tcb"].split()
        for x in frs:
            f, how = x["function"], x["how"]
            if how not in ("member", "link", "assumed"):
                out.append(f"{fp}: {f}: how {how!r}")
                continue
            if (how == "member") != (f in mem):
                out.append(f"{fp}: {f} is {how}, and {'is' if f in mem else 'is not'} a member of {sname}")
            if how == "member" and x["callers"] not in ("verified", "entry"):
                out.append(f"{fp}: {f}: callers {x['callers']!r}, not verified or entry")
            if how != "member" and x["callers"] != "-":
                out.append(f"{fp}: {f}: callers {x['callers']!r} on a {how} line")
            if how == "link" and not any(v["function"] == f and v["verdict"] == "VERIFIED" and frow is not None
                                         and frow["id"] in v["SA#"].split("/") for v in ver):
                out.append(f"{fp}: {f} is link and no VERIFIED row of verdicts.tsv names it with the frame row")
            ev = x["evidence"]
            if how == "assumed" and ev != "-":
                out.append(f"{fp}: {f}: evidence {ev!r} on an assumed line (it is '-')")
            if how != "assumed" and (ev == "-" or not os.path.isfile(ev)):
                out.append(f"{fp}: {f}: evidence {ev!r} names no file (the recipe log of its proof)")
            if how == "assumed" and not any(tkind.get(t) == "frame" for t in ids):
                out.append(f"{fp}: {f} is assumed and the frame row names no tcb id of kind frame")
            if how == "member" and x["callers"] == "entry" and not any(tkind.get(t) == "other" for t in ids):
                out.append(f"{fp}: {f} is an entry member and the frame row names no tcb id of kind other")
        # 3. the footprint
        fo = os.path.join(d, "frame", f"{sname}.footprint")
        if not os.path.isfile(fo):
            out.append(f"{fo}: missing")
            continue
        flines = [l.split(None, 1) for l in read(fo).split("\n") if l.strip()]
        kinds = {}
        for w in flines:
            kinds.setdefault(w[0], []).append(w[1].strip() if len(w) > 1 else "")
        if kinds.get("system") != [sname]:
            out.append(f"{fo}: its system line is not 'system {sname}'")
        if not kinds.get("field"):
            out.append(f"{fo}: no field line (a system that mirrors nothing in the C is not about the C)")
        if not kinds.get("ghost"):
            out.append(f"{fo}: no ghost line (the ghost state of the system)")
        hdr = os.path.join(d, "frame", f"{sname}.h")
        htext = read(hdr) if os.path.isfile(hdr) else ""
        for k in ("link", "frame"):
            names = kinds.get(k, [])
            if len(names) != 1:
                out.append(f"{fo}: {len(names)} {k} lines, not one")
            elif not re.search(r"\bpredicate\s+" + re.escape(names[0]) + r"\b", htext):
                out.append(f"{fo}: the {k} predicate {names[0]} is not declared in {hdr}")
    return out

# --------------------------------------------------------------------------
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

# --------------------------------------------------------------------------
# C-V16 and C-V17, the dialect of the build (design/build-dialect.md §3.11;
# overlay-ledgers.md, *The dialect of the build (C-V16, C-V17)*). The record
# is recomputed with the block dialect_rules above, the text
# bin/framac-dialect.sh holds too; the probe record is read, never
# recomputed (it needs the compiler: the oracle `dialect-probe` of toe.json
# re-runs it).

DIALECT_PATCH = "0018-rte-signed-div-guard.patch"
DIALECT_DIV_GUARD = "-rte-signed-div-guard"
DIALECT_THEN = ("-then", "-then-on", "-then-last", "-then-replace")
# Q1 of design/build-dialect.md, answered under the maintainer's rigor
# guidance: wrap mode waits for a person's acceptance. Version 1 of
# step3-decisions.md has no class `method` to carry it, so until that class
# exists every record of wrap mode fails here, whatever else holds, and every
# function stays in ISO mode (sound; its wrap goals stay open). The change
# that adds the class replaces this constant by the check of a current
# H10.<n> of class method, object dialect-wrap, outcome accepted, and keeps
# every other check of (c) to (g).
WRAP_MODE_RESERVED = True
DIALECT_PROBE_ORACLE = "bin/framac-dialect.sh --probe --check {prefix}"


def dialect_inputs(d):
    """(inputs or None, problems) of the record of an overlay: the copy of
    the database, the table, the probe record, the base machdep, and what
    dialect_rules computes from them."""
    probs = []
    try:
        db = json.loads(read(os.path.join(d, "dialect-db.json")))
    except (OSError, ValueError) as e:
        return None, [f"{d}/dialect-db.json cannot be read: {e}"]
    if not isinstance(db, list) or not all(isinstance(e, dict) for e in db):
        return None, [f"{d}/dialect-db.json is not a JSON list of entries"]
    table, tp = dl_table()
    if tp:
        return None, [f"the table {DL_TABLE}: {p}" for p in tp[:3]]
    pp = os.path.join(d, "dialect-probe.tsv")
    prows, pprobs = dl_read_tsv(pp, DL_PROBE_HEADER) if os.path.isfile(pp) else ([], [f"{pp} is missing (bin/framac-dialect.sh --probe at onboarding)"])
    probs += pprobs
    probes = {r[0]: dict(zip(DL_PROBE_HEADER, r)) for r in prows}
    for u, r in sorted(probes.items()):
        if r["digest"] != dl_probe_digest(r):
            probs.append(f"{pp}: the row of {u} does not match its digest {r['digest']} (the probe writes the file; "
                         "a hand edit is refused)")
        if not os.path.isabs(r["path"]):
            probs.append(f"{pp}: the row of {u} was not written by a compiler (path {r['path']}; --answers is a "
                         "fixture of the level-1 tests)")
    bp = os.path.join(d, "machdep", "base.yaml")
    try:
        base_text = read(bp)
    except OSError as e:
        return None, probs + [f"{bp} cannot be read: {e}"]
    rows, machdeps, units, cprobs = dl_compute(db, table, probes, base_text, d)
    return {"db": db, "table": table, "probes": probes, "rows": rows, "machdeps": machdeps,
            "units": units, "base": base_text}, probs + cprobs


def dialect_applied():
    """The patch files frama-c-patches/apply.sh applies: the words of its
    `PATCHES=(...)` line (a glob under "$HERE"/ is expanded in that
    directory); a comment is not read."""
    try:
        ap = read(os.path.join("frama-c-patches", "apply.sh"))
    except OSError:
        return set()
    out = set()
    for line in ap.split("\n"):
        m = re.fullmatch(r"\s*PATCHES=\((.*)\)\s*", line)
        if not m:
            continue
        try:
            words = shlex.split(m.group(1).replace('"$HERE"/', "").replace("$HERE/", ""))
        except ValueError:
            continue
        for w in words:
            if "/" in w or "$" in w:
                continue
            out |= {n for n in os.listdir("frama-c-patches") if fnmatch.fnmatchcase(n, w)}
    return out


def dialect_flag_words(r):
    """The flags of a record row, one per word group: a family row's flags
    cell is split at spaces, a `flag` row is one flag."""
    if r[1] == "compiler" or r[4] == "-":
        return []
    return [r[4]] if r[1] == "flag" else r[4].split(" ")


def dialect_state(d):
    """(the `dialect:` line, the `dialect-flags:` line, the flags list or
    None) of --state; None when the overlay has no recorded database."""
    if not d or not os.path.isfile(os.path.join(d, "dialect-db.json")):
        return "none (no recorded database)", "none", None
    inp, probs = dialect_inputs(d)
    if inp is None:
        return f"cannot be computed ({probs[0]})", "none", None
    cls = {}
    carved = set()
    for r in inp["rows"]:
        for w in dialect_flag_words(r):
            cls.setdefault(r[3], set()).add(w)
        if r[3] == "machine-unmapped":
            carved.add(r[0])
        if r[3] == "unknown" and not dialect_flag_words(r):
            cls.setdefault("unknown", set()).add(f"{r[1]}:{r[2]}")
    flags = lc_sorted(set().union(*(cls.get(k, set()) for k in ("machine", "defines", "defines-unmapped",
                                                                  "machine-unmapped", "language"))))
    line = (f"{len(cls.get('machine', ()))} machine, {len(cls.get('defines', ()))} defines, "
            f"{len(cls.get('defines-unmapped', set()) | cls.get('machine-unmapped', set()))} unmapped, "
            f"{len(carved)} carved out, {len(cls.get('unknown', ()))} unknown")
    return line, " ".join(flags) or "none", flags


def dialect_profile(c, toe, d):
    """The profile problems of the dialect (§3.12): `dialect_flags` is the
    list --state prints, and oracles.gates holds the probe check."""
    out = []
    if not d or not os.path.isfile(os.path.join(d, "dialect-db.json")):
        if toe.get("dialect_flags") not in (None, []):
            out.append("toe.json: dialect_flags is set while the overlay has no dialect-db.json")
        return out
    _, _, flags = dialect_state(d)
    got = toe.get("dialect_flags")
    if flags is not None and (not isinstance(got, list) or [str(x) for x in got] != flags):
        out.append(f"toe.json: dialect_flags is {json.dumps(got)} while bin/cc-lint.sh --state computes "
                   f"[{' '.join(flags)}] (dialect-flags:)")
    gates = (toe.get("oracles") or {}).get("gates") if isinstance(toe.get("oracles"), dict) else None
    want = {"id": "dialect-probe", "cmd": DIALECT_PROBE_ORACLE.format(prefix=c.prefix)}
    if not isinstance(gates, list) or want not in gates:
        out.append(f"toe.json: oracles.gates does not hold {json.dumps(want)} (the probe check, "
                   "design/build-dialect.md §3.2)")
    return out


def dialect_defined_in_unit(fn, unit, src, cv):
    """True when a definition of fn, by the definition rule of C-V11, is in
    the unit's own .c file; False when it is not (a header function, or a
    definition the rule cannot see: read as a header function, the stricter
    case)."""
    if cv is not None:
        return any(os.path.normpath(rel) == os.path.normpath(unit) for rel, _, _ in cv.definitions(fn))
    p = os.path.join(src, unit) if src else None
    if not p or not os.path.isfile(p):
        return False
    return bool(CvFile(unit, read(p), "pristine").definitions(fn))


DIALECT_EXTERN_INLINE = r"\bextern\b[^;{{}}()]*\b(?:inline|__inline|__inline__)\b[^;{{}}()]*\b{f}\s*\(|" \
                        r"\b(?:inline|__inline|__inline__)\b[^;{{}}()]*\bextern\b[^;{{}}()]*\b{f}\s*\("


def dialect_extern_inline(fn, unit, src):
    """The file where fn is declared extern inline: the unit, then the
    headers of source_dir (read only for a unit of gnu89 inline)."""
    if not src or not os.path.isdir(src):
        return None
    pat = re.compile(DIALECT_EXTERN_INLINE.format(f=re.escape(fn)))
    cand = [unit]
    for root, dirs, fs in os.walk(src):
        dirs[:] = sorted(x for x in dirs if x != ".git")
        cand += [os.path.relpath(os.path.join(root, n), src) for n in sorted(fs) if n.endswith(".h")]
    for rel in cand:
        p = os.path.join(src, rel)
        if os.path.isfile(p) and fn in read(p) and pat.search(CvFile(rel, read(p), "pristine").code):
            return rel
    return None


def dialect_tcb(tcb, table):
    """C-V16 (h): a row of tcb.tsv whose statement names a flag of the table
    of a class other than neutral and preprocess has kind compiler."""
    out = []
    pats = []
    for spelling, rows in list(table["exact"].items()):
        if any(r["class"] not in ("neutral", "preprocess") for r in rows):
            pats.append((spelling, re.compile(r"(?<![\w-])" + re.escape(spelling) + r"(?![\w=-])"), rows[0]["class"]))
    for p, rows in table["prefix"]:
        if any(r["class"] not in ("neutral", "preprocess") for r in rows):
            pats.append((rows[0]["flag"], re.compile(r"(?<![\w-])" + re.escape(p) + r"[^\s`'\"),;]"), rows[0]["class"]))
    for r in tcb:
        st = r.get("statement", "")
        hit = next(((s, k) for s, pat, k in pats if pat.search(st)), None)
        if hit and r.get("kind") != "compiler":
            out.append(f"tcb.tsv {r['id']}: the statement names the dialect flag {hit[0]} (class {hit[1]}), so its "
                       f"kind is compiler, person-only (C-V12), not {r.get('kind')}")
    return out


def dialect_overlay(d, cat, ver, tcb, cv, read_c):
    """(C-V16 FAIL, C-V16 WARN, C-V16 INFO, C-V17 FAIL, C-V17 INFO) of an
    overlay PREFIX-acsl."""
    f16, w16, i16, f17, i17 = [], [], [], [], []
    c = Campaign(d[:-5])
    toe = c.toe() or {}
    banked = [r for r in cat if r["unit"] != "-" and r["status"] in ("PROVEN", "CONFORMS")]
    dbp = os.path.join(d, "dialect-db.json")
    if not os.path.isfile(dbp):
        # A campaign onboarded before the dialect (§3.11, Migration): one line.
        if banked:
            w16.append(f"no recorded database ({dbp}): no dialect record; the build's flags are not checked; run "
                       f"bin/framac-dialect.sh {c.prefix} at onboarding")
        return f16, w16, i16, f17, i17
    inp, probs = dialect_inputs(d)
    f16 += probs
    if inp is None:
        return f16, w16, i16, f17, i17
    units, rows = inp["units"], inp["rows"]
    ov = os.path.normpath(d)
    # (a) the record, the machdeps, the parsing options
    rp = os.path.join(d, "dialect.tsv")
    want = dl_record_text(rows)
    have = read(rp) if os.path.isfile(rp) else None
    if have is None:
        f16.append(f"{rp} is missing (bin/framac-dialect.sh {c.prefix} writes it)")
    elif have != want:
        wl, hl = want.split("\n"), have.split("\n")
        n = next((i for i in range(max(len(wl), len(hl))) if (wl[i:i + 1] or [None]) != (hl[i:i + 1] or [None])), 0)
        f16.append(f"{rp} is not what bin/framac-dialect.sh computes from dialect-db.json, the table, "
                   f"dialect-probe.tsv and machdep/base.yaml (line {n + 1}: {(wl[n:n + 1] or ['<none>'])[0][:120]!r})")
    mdir = os.path.join(d, "machdep")
    names = set(os.listdir(mdir)) if os.path.isdir(mdir) else set()
    for n in lc_sorted(names):
        if not DL_DIGEST_RE.fullmatch(n):
            continue
        text = read(os.path.join(mdir, n))
        if dl_machdep_digest(text) != n[:-5]:
            f16.append(f"{mdir}/{n}: its name is not the digest of its content ({dl_machdep_digest(text)}): it was edited")
        elif n[:-5] not in inp["machdeps"]:
            f16.append(f"{mdir}/{n}: no unit of the record has this machdep (bin/framac-dialect.sh removes it)")
    for dg in sorted(inp["machdeps"]):
        if f"{dg}.yaml" not in names:
            f16.append(f"{mdir}/{dg}.yaml is missing: the machdep the record computes")
    for u in sorted(units):
        if u not in inp["probes"]:
            f16.append(f"{d}/dialect-probe.tsv has no row of the unit {u}")
    ppath = os.path.join(d, "pp-args.tsv")
    pprobs, pp = rr_pp_args(ppath) if os.path.isfile(ppath) else ([], {})
    here = os.path.realpath(".")
    for u in sorted(units):
        if u not in pp:
            continue
        _, dg, o = units[u]
        el = pp[u]
        at = f"{ppath}, the row of {u}"
        md = [a for a in el if a.partition("=")[0] == "-machdep"]
        absf = os.path.join(here, ov, "machdep", f"{dg}.yaml")
        if len(md) != 1 or not (md[0] == o["machdep"] or md[0] == f"-machdep={absf}"):
            f16.append(f"{at}: the -machdep is {' '.join(md) or 'absent'}, not {o['machdep']} (the record's machdep)")
        en = [a for a in el if a.partition("=")[0] == "-enums"]
        if en != ([o["enums"]] if o["enums"] else []):
            f16.append(f"{at}: -enums is {' '.join(en) or 'absent'} while the record says "
                       f"{o['enums'] or 'no -enums (int-sized enumerations)'}")
        sd = [a for a in el if a.partition("=")[0] in ("-std", "-c11")]
        if sd != ([o["std"]] if o["std"] else []):
            f16.append(f"{at}: the standard is {' '.join(sd) or 'absent'} while the record says {o['std'] or 'none'}")
        cpp = next((a.partition("=")[2] for a in el if a.partition("=")[0] == "-cpp-extra-args"), "")
        cw = re.split(r"[\s,]+", cpp)
        for w in o["cpp"]:
            if w not in cw:
                f16.append(f"{at}: -cpp-extra-args does not hold {w}, which the build gives the preprocessor (the "
                           "record's row of it)")
        last = [w for w in cw if w.startswith("-std=")]
        if o["cpp_std"] and (not last or last[-1] != o["cpp_std"]):
            f16.append(f"{at}: the last -std= word of -cpp-extra-args is {last[-1] if last else 'absent'}, not "
                       f"{o['cpp_std']}, the unit's own standard")
    # (h) the rows of tcb.tsv that name a dialect flag
    f16 += dialect_tcb(tcb, inp["table"])
    # INFO: the units whose build defines signed overflow
    for u in sorted(units):
        ur = units[u][0]
        ovr = next((r for r in ur if r[1] == "overflow"), None)
        if ovr and ovr[2] == "wrap" and WRAP_MODE_RESERVED:
            i16.append(f"{u}: the build defines signed overflow ({ovr[4]}); wrap mode waits for a person's "
                       "acceptance (no class method in version 1 of step3-decisions.md), so its functions are "
                       "verified in ISO mode; bin/framac-dialect.sh --wraps lists the guards they leave open")
    if not banked:
        return f16, w16, i16, f17, i17
    src = toe.get("source_dir") if isinstance(toe.get("source_dir"), str) else None
    pdg = patch_set_digest() if os.path.isdir("frama-c-patches") else None
    ti = toe.get("tool_identity")
    patch_ok = []
    if not os.path.isfile(os.path.join("frama-c-patches", DIALECT_PATCH)):
        patch_ok.append(f"frama-c-patches/ holds no {DIALECT_PATCH}")
    else:
        if DIALECT_PATCH not in dialect_applied():
            patch_ok.append(f"frama-c-patches/apply.sh does not apply {DIALECT_PATCH} (its PATCHES list)")
    if pdg is None:
        patch_ok.append("the patch-set digest of frama-c-patches/ cannot be computed")
    elif not (isinstance(ti, str) and ti.endswith("+awp-patches-" + pdg[:12])):
        patch_ok.append(f"toe.json tool_identity does not end with +awp-patches-{pdg[:12]}, the project's patch set")
    pairs = {(units[u][1], units[u][2]["enums"]) for u in units}
    allwrap = all(any(r[1] == "overflow" and r[2] == "wrap" for r in units[u][0]) for u in units)
    head_cache = {}

    def header_fn(fn, unit):
        if (fn, unit) not in head_cache:
            head_cache[(fn, unit)] = not read_c or not dialect_defined_in_unit(fn, unit, src, cv)
        return head_cache[(fn, unit)] and read_c

    marked = set()
    for r in banked:
        u = os.path.normpath(r["unit"])
        where = f"catalogue {r['id']}"
        if u not in units:
            f16.append(f"{where}: the unit {u} has no entry in {dbp}: its dialect is not recorded")
            continue
        urows, dg, o = units[u]
        probe = inp["probes"].get(u, {})
        # (f) an unknown row blocks the unit; a failed probe and a carved-out
        # unit are not verified (§3.5)
        for x in urows:
            if x[3] == "unknown":
                f16.append(f"{where}: the unit {u} has the row {x[1]} {x[2]} of class unknown ({x[7]}): it is not "
                           "PROVEN or CONFORMS until the flag has a row in the shipped table or the unit is carved out")
            elif x[3] == "machine-unmapped":
                f16.append(f"{where}: the unit {u} is carved out ({x[2]}: {x[7]}): it is not verified under a model "
                           "known to be wrong")
        if probe and probe.get("probe") != "pass":
            f16.append(f"{where}: the probe of {u} is {probe.get('probe')!r}, not pass (Gate B_launch fails the unit)")
        ovr = next((x for x in urows if x[1] == "overflow"), None)
        setting = ovr[2] if ovr else "iso"
        fns = sorted({v["function"] for v in ver if r["id"] in v["SA#"].split("/")})
        # (i) a function declared extern inline in a unit of gnu89 inline
        g89 = any(x[1] == "std" and x[2] in ("gnu89", "gnu90") for x in urows) or \
            any(x[1] == "flag" and x[2] == "-fgnu89-inline" for x in urows)
        if g89 and read_c:
            for fn in fns:
                at = dialect_extern_inline(fn, u, src)
                if at:
                    f16.append(f"{where}: {fn} is declared extern inline ({at}) in a unit of gnu89 inline: the "
                               "definition that is linked may be another one, so it is not banked")
        # (g) the machine record of a header function
        if len(pairs) > 1:
            for fn in fns:
                if not header_fn(fn, u):
                    continue
                have = {(units[v["unit"]][1], units[v["unit"]][2]["enums"]) for v in ver
                        if v["function"] == fn and v["verdict"] == "VERIFIED" and v["unit"] in units}
                miss = sorted(pairs - have, key=str)
                if miss:
                    f16.append(f"{where}: {fn} is defined in a header and the units of the database have "
                               f"{len(pairs)} machdep and -enums pairs: no VERIFIED row of it in a unit of "
                               + ", ".join(f"{m[0]}{' ' + m[1] if m[1] else ''}" for m in miss))
        logs, _ = row_logs(r, ver)
        for i, log in enumerate(logs):
            if not os.path.isfile(log):
                continue
            wrap_log = i > 0
            fn_of = None
            if wrap_log:
                m = re.fullmatch(re.escape(os.path.splitext(logs[0])[0]) + r"\.wrap\.(.+)\.log", log)
                fn_of = m.group(1) if m else None
            recs = cv18_records(read(log))
            mine = [x for x in recs if x[0] is not None and os.path.normpath(x[0].get("unit", "")) == u]
            at0 = f"{where}: {log}"
            if not mine:
                f16.append(f"{at0}: no frama-c-run: record whose cc-unit: is {u}")
                continue
            got_wrap = False
            for n, (cu, _, _, raw) in enumerate(recs, start=1):
                at = f"{at0}: record {n}"
                try:
                    argv = json.loads(raw)
                except ValueError:
                    argv = None
                if not isinstance(argv, list) or len(argv) < 2 or not all(isinstance(a, str) for a in argv):
                    f16.append(f"{at}: frama-c-run: is not one JSON array of strings")
                    continue
                mid = argv[1:-1]
                names = [a.partition("=")[0] for a in mid]
                # (b) the parsing options of the record are the record's
                th = [a for a in names if a in DIALECT_THEN]
                if th:
                    f16.append(f"{at}: {th[0]}: after it, the options read are not those of the run")
                md = [a.partition("=")[2] for a in mid if a.partition("=")[0] == "-machdep"]
                if len(md) != 1:
                    f16.append(f"{at}: {len(md)} -machdep options, not one")
                elif os.path.realpath(md[0]) != os.path.realpath(os.path.join(ov, "machdep", f"{dg}.yaml")):
                    f16.append(f"{at}: -machdep={md[0]} is not the machdep of the current record "
                               f"({ov}/machdep/{dg}.yaml): the record changed, the function is run again")
                en = [a for a in mid if a.partition("=")[0] == "-enums"]
                if en != ([o["enums"]] if o["enums"] else []):
                    f16.append(f"{at}: -enums is {' '.join(en) or 'absent'}, not the record's "
                               f"{o['enums'] or 'none'}")
                sd = [a for a in mid if a.partition("=")[0] in ("-std", "-c11")]
                if sd != ([o["std"]] if o["std"] else []):
                    f16.append(f"{at}: the standard is {' '.join(sd) or 'absent'}, not the record's {o['std']}")
                so = [a for a in names if a in ("-warn-signed-overflow", "-no-warn-signed-overflow")]
                if len(so) > 1:
                    f16.append(f"{at}: {' '.join(so)}: at most one of -warn-signed-overflow and "
                               "-no-warn-signed-overflow")
                # (d)
                if "-no-warn-left-shift-negative" in names:
                    f16.append(f"{at}: -no-warn-left-shift-negative: the dialect licenses no such option")
                # (c) wrap mode
                nwso = "-no-warn-signed-overflow" in names
                if not nwso:
                    continue
                if not wrap_log:
                    f16.append(f"{at}: -no-warn-signed-overflow in the ISO log (the row's evidence): wrap mode runs "
                               "in its own log <L>.wrap.<f>.log")
                    continue
                got_wrap = True
                why = []
                if WRAP_MODE_RESERVED:
                    why.append("wrap mode waits for a person's acceptance (design/build-dialect.md Q1; no class "
                               "method in version 1 of step3-decisions.md)")
                fct = [a.partition("=")[2] for a in mid if a.partition("=")[0] == "-wp-fct"]
                if fn_of is None or fct != [fn_of]:
                    why.append(f"the record selects {' '.join('-wp-fct=' + x for x in fct) or 'no -wp-fct'}, not "
                               f"-wp-fct={fn_of}")
                if not any(v["unit"] == u and v["function"] == fn_of and r["id"] in v["SA#"].split("/")
                           and "dialect: wrap" in v["notes"] for v in ver):
                    why.append(f"no row of verdicts.tsv for {fn_of} says dialect: wrap")
                if setting != "wrap":
                    why.append(f"the overflow setting of {u} is {setting}, not wrap")
                if probe.get("optimize") != "no":
                    why.append(f"the probe of {u} has optimize {probe.get('optimize', '-')}: an optimize pragma or "
                               "attribute may make the compiler treat a function as ISO")
                if "-wp-rte" not in names:
                    why.append("no -wp-rte")
                for bad in ("-wp-no-rte", "-rte-no-div"):
                    if bad in names:
                        why.append(f"{bad}: the division guard is kept only with the division checks on")
                if DIALECT_DIV_GUARD not in names:
                    why.append(f"no {DIALECT_DIV_GUARD} (patch 0018): without it wrap mode drops the guard of "
                               "INT_MIN / -1")
                why += patch_ok
                if fn_of and header_fn(fn_of, u) and not allwrap:
                    why.append(f"{fn_of} is defined in a header and a unit of the database has another overflow "
                               "setting than wrap")
                for w in why:
                    f16.append(f"{at}: wrap mode is not licensed: {w}")
            if wrap_log and not got_wrap:
                f16.append(f"{at0}: a wrap log whose records hold no -no-warn-signed-overflow")
            if wrap_log and fn_of:
                marked.add((u, fn_of, r["id"], log))
    # C-V17: the list of wraps and its dispositions
    asked = {(v["unit"], v["function"]) for r in banked for v in ver
             if r["id"] in v["SA#"].split("/") and "dialect: wrap" in v["notes"]}
    wp_path = os.path.join(d, "dialect-wraps.tsv")
    wh = ["unit", "function", "goal", "line", "verdict"]
    wlines, wprobs = dl_read_tsv(wp_path, wh) if os.path.isfile(wp_path) else ([], [])
    f17 += wprobs
    if asked and not os.path.isfile(wp_path):
        f17.append(f"{wp_path} is missing while a function is banked in wrap mode")
    rv_path = os.path.join(d, "dialect-wraps-review.tsv")
    rvh = ["unit", "function", "goal", "disposition"]
    rvl, rprobs = dl_read_tsv(rv_path, rvh) if os.path.isfile(rv_path) else ([], [])
    f17 += rprobs
    review = {(x[0], x[1], x[2]): x[3] for x in rvl}
    fi_path = f"{c.prefix}-found-issues.md"
    fi = read(fi_path) if os.path.isfile(fi_path) else ""
    counts = {}
    for u, fn, rid, wlog in sorted(marked):
        r = next(x for x in banked if x["id"] == rid)
        iso = r["evidence"].split("#")[0]
        at = f"catalogue {rid}: {fn}"
        rep = os.path.splitext(iso)[0] + ".wp.json"
        if not os.path.isfile(rep):
            f17.append(f"{at}: the WP report {rep} of the ISO log is missing")
            continue
        try:
            data = json.loads(read(rep))
        except ValueError as e:
            f17.append(f"{at}: {rep} cannot be read: {e}")
            continue
        want = dl_wrap_lines(data, u, fn)
        have = sorted([x for x in wlines if (x[0], x[1]) == (u, fn)], key=lambda x: (x[2], x[3]))
        if not want:
            f17.append(f"{at}: the ISO run leaves no signed-overflow guard open, so wrap mode was not needed")
        if have != want:
            f17.append(f"{at}: {wp_path} holds {len(have)} lines of it, while bin/framac-dialect.sh --wraps gives "
                       f"{len(want)} from {rep}")
        def sha(log):
            cu = [x[0] for x in cv18_records(read(log)) if x[0] is not None]
            return cu[-1].get("src-sha256") if cu else None
        a, b = sha(iso) if os.path.isfile(iso) else None, sha(wlog)
        if a is None or a != b:
            f17.append(f"{at}: the src-sha256 of the cc-unit: line of {iso} ({a}) is not that of {wlog} ({b}): the "
                       "two runs do not read the same text")
        for x in want:
            disp = review.get((x[0], x[1], x[2]))
            if disp is None:
                f17.append(f"{at}: the goal {x[2]} has no disposition in {rv_path}")
            elif disp != "relied-on" and not (disp.startswith("finding ") and disp[8:].strip() and disp[8:].strip() in fi):
                f17.append(f"{at}: the disposition {disp!r} of {x[2]} is neither relied-on nor finding <an entry of "
                           f"{fi_path}>")
        counts[rid] = counts.get(rid, 0) + len(want)
    for x in wlines:
        if (x[0], x[1]) not in asked:
            f17.append(f"{wp_path}: the line of {x[1]} ({x[2]}) names a function not banked in wrap mode")
    for rid in sorted(counts):
        i17.append(f"catalogue {rid}: proved under dialect wrap ({counts[rid]} operations)")
    return f16, w16, i16, f17, i17
# --- end of C-V16 and C-V17

# --------------------------------------------------------------------------
# C-V18, the run record (design/preprocessed-overlay.md §3.4): every recipe
# log of a PROVEN or CONFORMS row with a unit holds the records that
# bin/cc-insert.sh run writes (`cc-unit:`, `i-overlay:`, `cc-load:`,
# `frama-c-run:`), and each record holds what run would hold: the unit's
# row of pp-args.tsv, analysis options of the allow-list of
# bin/cc-run-options.txt (the rules of run_rules, the text cc-insert.sh
# holds too), the options run sets, the source run names. Every path run
# sets is read under the `root` of the record's `cc-unit:` line, so the
# records still check when the overlay is copied elsewhere. A log edited by
# hand is not detected here: the gate rebuilds Q and R and compares.

CV18_RUN_OPTIONS = "bin/cc-run-options.txt"
CV18_INS = re.compile(r"@@ insert function=([A-Za-z_][A-Za-z0-9_]*) anchor=(\*|[1-9][0-9]*)/([1-9][0-9]*) "
                      r"macro=([A-Za-z_][A-Za-z0-9_]*)( at=after)?")


def ins_blocks(path):
    """([(header line, function, anchor, annotation)], problems) of an
    insertion file, read as bin/cc-insert.sh reads it: bytes, lines ended
    by a newline only. A line outside a block, a block without its
    `@@ end` and a control character are problems: what the linter cannot
    read as cc-insert.sh does is not left out."""
    try:
        with open(path, "rb") as f:
            text = f.read().decode("latin-1")
    except OSError as e:
        return [], [f"cannot be read: {e}"]
    lines = text.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    out, probs, i = [], [], 0
    for n, line in enumerate(lines, start=1):
        if any(ord(ch) < 32 and ch != "\t" or ord(ch) == 127 for ch in line):
            probs.append(f"line {n} holds a control character")
    while i < len(lines):
        m = CV18_INS.fullmatch(lines[i])
        if not m or i + 2 >= len(lines) or lines[i + 2] != "@@ text":
            if lines[i] != "":
                probs.append(f"line {i + 1} is outside a block")
            i += 1
            continue
        j = i + 3
        while j < len(lines) and lines[j] != "@@ end":
            j += 1
        if j >= len(lines):
            probs.append(f"the block of line {i + 1} has no `@@ end`")
        out.append((i + 1, m.group(1), lines[i + 1], "\n".join(lines[i + 3:j])))
        i = j + 1
    return out, probs


def row_logs(row, ver):
    """(the recipe logs of a catalogue row, the wrap logs a verdict row asks
    for): its evidence log `<L>.log` and the wrap log `<L>.wrap.<f>.log` of
    each function banked in wrap mode (overlay-ledgers.md, *The logs of a
    row*): asked for by a verdict row whose notes say `dialect: wrap`, and
    every such file beside the evidence."""
    ev = row["evidence"].split("#")[0]
    base = os.path.splitext(ev)[0]
    logs = [ev]
    asked = [f"{base}.wrap.{v['function']}.log" for v in ver
             if row["id"] in v["SA#"].split("/") and "dialect: wrap" in v["notes"]]
    d = os.path.dirname(ev) or "."
    have = []
    if os.path.isdir(d):
        pre = os.path.basename(base) + ".wrap."
        have = [os.path.join(os.path.dirname(ev), n) for n in os.listdir(d)
                if n.startswith(pre) and n.endswith(".log")]
    return logs + lc_sorted(set(asked) | set(have)), asked


def cv18_records(text):
    """[(cc-unit fields or None, [i-overlay fields], [(cc-load path, sha)],
    frama-c-run line)] of a log: each record with the lines written since the
    previous record."""
    out, unit, ovl, loads = [], None, [], []
    for line in text.split("\n"):
        if line.startswith("cc-unit: "):
            unit, ovl, loads = dict(w.split("=", 1) for w in line.split()[1:] if "=" in w), [], []
        elif line.startswith("i-overlay: "):
            ovl.append(dict(w.split("=", 1) for w in line.split()[1:] if "=" in w))
        elif line.startswith("cc-load: "):
            w = line.split()
            loads.append((w[1] if len(w) > 1 else "", w[2][7:] if len(w) > 2 and w[2].startswith("sha256=") else ""))
        elif line.startswith("frama-c-run: "):
            out.append((unit, ovl, loads, line[len("frama-c-run: "):]))
            unit, ovl, loads = None, [], []
    return out


def cv18_provers():
    if not os.path.isfile("bin/framac-provers.sh"):
        return None
    env = {k: v for k, v in os.environ.items() if k != "AUTOWP_PROVERS"}
    try:
        r = subprocess.run(["bin/framac-provers.sh"], capture_output=True, text=True, env=env)
    except OSError:
        return None
    return [x for x in r.stdout.strip().split(",") if x] if r.returncode == 0 else None


def cv18(d, cat, ver, callees, clean=None):
    """(FAIL lines, WARN lines) of C-V18 for the overlay `d` of a campaign.
    `clean`, a set, gets each recipe log of a checked row that holds records
    and gives no FAIL line."""
    fails, warns = [], []
    c = Campaign(d[:-5])
    toe = c.toe()
    rows = [r for r in cat if r["unit"] != "-" and r["status"] in ("PROVEN", "CONFORMS")]
    if not toe or not rows:
        return fails, warns
    sd, ov_rel = toe.get("source_dir"), toe.get("overlay_dir") or d
    here = os.path.realpath(".")
    src = os.path.realpath(sd) if isinstance(sd, str) and sd else None
    opts, oerr = None, None
    try:
        opts = rr_options(CV18_RUN_OPTIONS)
    except (OSError, ValueError) as e:
        oerr = f"{CV18_RUN_OPTIONS} cannot be read: {e}"
    pp_path = os.path.join(d, "pp-args.tsv")
    pprobs, pp = rr_pp_args(pp_path) if os.path.isfile(pp_path) else ([], {})
    pinprobs, pins = rr_pins(os.path.join(d, "pp-pins.tsv"))
    provers = None
    baseline = None
    for r in rows:
        unit = os.path.normpath(r["unit"])
        ins = os.path.join(d, "insertions", unit + ".ins")
        has_ins = os.path.isfile(ins)
        logs, asked = row_logs(r, ver)
        for log in logs:
            where = f"catalogue {r['id']}: {log}"
            if not os.path.isfile(log):
                if log in asked:
                    fails.append(f"{where}: the wrap log a row of verdicts.tsv asks for (dialect: wrap) is missing")
                continue
            recs = cv18_records(read(log))
            if not recs:
                msg = f"{where}: no run record (no frama-c-run: line; the run did not go through bin/cc-insert.sh run)"
                (fails if has_ins or callees else warns).append(msg)
                continue
            if oerr:
                fails.append(f"{where}: {oerr}")
                continue
            before = len(fails)
            for n, (cu, ovl, loads, raw) in enumerate(recs, start=1):
                at = f"{where}: record {n}"
                if cu is None or os.path.normpath(cu.get("unit", "")) != unit:
                    fails.append(f"{at}: no cc-unit: line of the unit {unit} before it")
                    continue
                root, view = cu.get("root", ""), cu.get("view", "")
                try:
                    argv = json.loads(raw)
                except ValueError:
                    argv = None
                if not isinstance(argv, list) or len(argv) < 2 or not all(isinstance(a, str) for a in argv):
                    fails.append(f"{at}: frama-c-run: is not one JSON array of strings, the program and the source")
                    continue
                source, mid = argv[-1], argv[1:-1]
                bad = [a for a in mid if not a.startswith("-")]
                if bad:
                    fails.append(f"{at}: the element {bad[0]!r} is not an option (Frama-C reads it as a source file)")
                if pprobs or unit not in pp:
                    fails.append(f"{at}: {'; '.join(pprobs) if pprobs else f'the unit {unit} has no row in {pp_path}'}")
                    continue
                row = [rr_subst(a, view, root) for a in pp[unit]]
                if mid[:len(row)] != row:
                    fails.append(f"{at}: the elements after the program do not begin with the row of {unit} in "
                                 f"{pp_path} as run passes it")
                    continue
                probs, words, _ = rr_pp_row(pp[unit], opts, src or "", here)
                for p in pinprobs + probs:
                    fails.append(f"{at}: the row of {unit}: {p}")
                need = []
                if src is not None and not probs:
                    if baseline is None:
                        baseline = rr_baseline_files(toe, src) or set()
                    ctx = {"src": src, "root": here, "ov": os.path.realpath(d), "baseline": baseline,
                           "patched": rr_patch_targets(os.path.join(d, "patches")), "loads": opts["load"],
                           "pins": pins, "read": False}
                    for form, kind, a, _ in words:
                        if kind == "file":
                            why, load = rr_force_include(a, ctx)
                            if why:
                                fails.append(f"{at}: {why}")
                            elif load:
                                need.append(load)
                rest = mid[len(row):]
                L = os.path.splitext(log)[0]
                setby = {"-wp-cache=none", "-print", f"-ocode={root}/{log}.print.c"}
                names = [a.partition("=")[0] for a in rest]
                if "-wp" in names:
                    setby.add(f"-wp-report-json={root}/{L}.wp.json")
                    if "-wp-rte" not in names:
                        fails.append(f"{at}: -wp without -wp-rte")
                for s in sorted(setby):
                    if s not in rest:
                        fails.append(f"{at}: the record does not hold {s}, which run sets")
                if any(a.startswith("-wp-prover") for a in rest) and provers is None:
                    provers = cv18_provers()
                octx = {"root": root, "ov_rel": os.path.normpath(ov_rel), "provers": provers,
                        "loads": opts["load"], "exact": True}
                for a in rest:
                    if a in setby:
                        continue
                    why, _ = rr_option(a, opts, octx)
                    if why:
                        fails.append(f"{at}: {why}")
                    name, _, val = a.partition("=")
                    if not why and opts["option"][name][0] == "load":
                        need.append((os.path.relpath(val, root), opts["load"][os.path.relpath(val, root)][0]))
                for path, hexd in need:
                    if (path, hexd) not in loads:
                        fails.append(f"{at}: no cc-load: {path} sha256={hexd} line before the record (the content "
                                     "a banked run loads is bound by its digest)")
                if has_ins:
                    mine = [o for o in ovl if os.path.normpath(o.get("unit", "")) == unit]
                    if not mine:
                        fails.append(f"{at}: the unit has an insertion file and no i-overlay: line of it lies between "
                                     "the cc-unit: and the frama-c-run: lines")
                        continue
                    o = mine[-1]
                    if o.get("r") != source or not source.endswith(".i"):
                        fails.append(f"{at}: the source {source} is not the R of the i-overlay: line, a .i file")
                    if o.get("ins-sha256") != sha256_file(ins):
                        fails.append(f"{at}: the ins-sha256 of the record is not the sha256 of {ins} now: the "
                                     "insertion file changed after the proof")
                else:
                    plain = (f"{view}/{unit}", os.path.join(root, sd, unit) if isinstance(sd, str) else None)
                    if source not in plain or source.endswith(".i"):
                        fails.append(f"{at}: the source {source} is neither <view>/{unit} nor <source_dir>/{unit}")
                    if any(os.path.normpath(o.get("unit", "")) == unit for o in ovl) or \
                            re.search(r"(?m)^i-overlay: unit=" + re.escape(unit) + r" ", read(log)):
                        fails.append(f"{at}: an i-overlay: line names {unit}, which has no insertion file")
            if clean is not None and len(fails) == before:
                clean.add(os.path.normpath(log))
    return fails, warns


_CV18_CLEAN = {}


def cv18_clean(d, cat, ver):
    """{log}: the recipe logs of the rows C-V18 checks (PROVEN or CONFORMS,
    a unit) whose records C-V18 accepts, the logs whose outputs a rule may
    read as outputs of a run."""
    key = (d, id(cat))
    if key not in _CV18_CLEAN:
        s = set()
        cv18(d, cat, ver, True, clean=s)
        _CV18_CLEAN[key] = s
    return _CV18_CLEAN[key]


def cv18_outputs(text):
    """[(cc-unit fields or None, [i-overlay fields], cc-out fields or None)]
    of a log, one per record: the `cc-out:` line is the first one after the
    record's `frama-c-run:` line and before the next `cc-unit:` line (run
    writes it after Frama-C's output; a line appended later changes
    nothing)."""
    out, unit, ovl, cur = [], None, [], None
    for line in text.split("\n"):
        if line.startswith("cc-unit: "):
            unit, ovl, cur = dict(w.split("=", 1) for w in line.split()[1:] if "=" in w), [], None
        elif line.startswith("i-overlay: "):
            ovl.append(dict(w.split("=", 1) for w in line.split()[1:] if "=" in w))
        elif line.startswith("frama-c-run: "):
            cur = [unit, ovl, None]
            out.append(cur)
            unit, ovl = None, []
        elif line.startswith("cc-out: ") and cur is not None and cur[2] is None:
            cur[2] = dict(w.split("=", 1) for w in line.split()[1:] if "=" in w)
    return [tuple(x) for x in out]


def ct_record_reads(text):
    """[(cc-unit fields or None, cc-read list or None)] of a log, one per
    record (its `frama-c-run:` line): the files the record's Q named in its
    line markers, and the force-included files, as bin/cc-insert.sh run
    resolved them (`cc-read:`, a JSON array of paths). None when the record
    has no such line or it is not an array of strings."""
    out, unit, reads = [], None, None
    for line in text.split("\n"):
        if line.startswith("cc-unit: "):
            unit, reads = dict(w.split("=", 1) for w in line.split()[1:] if "=" in w), None
        elif line.startswith("cc-read: "):
            try:
                v = json.loads(line[len("cc-read: "):])
            except ValueError:
                v = None
            reads = v if isinstance(v, list) and all(isinstance(x, str) for x in v) else None
        elif line.startswith("frama-c-run: "):
            out.append((unit, reads))
            unit, reads = None, None
    return out


def canon_digest(text, view):
    """The digest bin/cc-insert.sh gives a text of R (q-canon, r-canon,
    ins-c): every line whose first non-blank character is `#` removed, the
    view's root replaced by `$VIEW`, latin-1 bytes."""
    keep = [l for l in text.split("\n") if not l.lstrip(" \t\r\f\v").startswith("#")]
    return hashlib.sha256("\n".join(keep).replace(view, "$VIEW").encode("latin-1", "replace")).hexdigest()

# --------------------------------------------------------------------------
# C-V10 and C-V11: a row of step 3 waits for the functions its text names
# (design/better-formal-model-for-cc-6.md §4). No rule recognises a stub:
# Frama-C proves a caller over a ghost lemma function, an `admit`, a callee
# with no contract or with a false one, a per-unit macro, an unproved lemma.
# So C-V11 reads **names**, and C-V10 reads the first word of each clause
# against a positive list of what is proved. Both read the overlay's `.c` and
# `.h` files, the text each hunk of PREFIX-acsl/patches/ leaves, the units of
# the rows, and the pristine `.c` and `.h` files of source_dir (toe.json)
# that hold the definition of a function of a row or a `#define` line.
# Severity [Q13]: WARN in every depth format, FAIL with --callees. Stage 6 of
# that design makes them FAIL in depth format 2 once its pilot has shown one
# hook terminal under the wait; that is not done here (overlay-ledgers.md,
# *Callees*, the paragraph **Severity**). `--state` does not read them today
# (they are WARN, and it counts FAIL lines); when stage 6 makes them FAIL in
# format 2, `--state` must read them too, or the state under-counts.

CV_PROVED = frozenset("requires assigns ensures exits allocates frees assumes complete disjoint "
                      "decreases terminates assert check loop invariant predicate logic type".split())
CV_CONTRACT = frozenset("requires assigns ensures exits allocates frees assumes complete disjoint "
                        "decreases terminates".split())
CV_BINDER = re.compile(r"\\(?:forall|exists|let|lambda)\b")
CV_TCB = re.compile(r"//\s*tcb\s*:\s*([^\s*]+)|//\s*stub\b[^\n]*?\btcb\s+([^\s*]+)")
CV_MODEL = re.compile(r"//\s*(?:model|lean)\s*:\s*([^\s*]+)")
# A comment (an annotation is one), a string or a character literal of C.
CV_LEX = re.compile(r"/\*.*?(?:\*/|\Z)|//(?:[^\n\\]|\\.)*|\"(?:[^\"\\\n]|\\.)*\"?|'(?:[^'\\\n]|\\.)*'?", re.S)
CV_PP = re.compile(r"(?m)^[ \t]*#(?:[^\n]*\\\n)*[^\n]*")
CV_DEFINE = re.compile(r"^[ \t]*#[ \t]*define[ \t]+([A-Za-z_]\w*)(\([^)]*\))?(.*)\Z", re.S)
CV_RAW_DEFINE = re.compile(r"(?m)^[ \t]*#[ \t]*define[ \t]+([A-Za-z_]\w*)(\([^)\n]*\))?((?:[^\n]*\\\n)*[^\n]*)")
CV_WORD = re.compile(r"[A-Za-z_]\w*")
CV_ATTR = ("__attribute__", "__attribute", "__declspec")
# The preprocessing tokens of a text whose comments and strings are blanked:
# identifiers, pp-numbers, punctuators by longest match, any other character.
CV_TOKEN = re.compile(r"[A-Za-z_$][A-Za-z0-9_$]*|\.?[0-9](?:[eEpP][+-]|[0-9A-Za-z_.])*|"
                      r"\.\.\.|<<=|>>=|->|\+\+|--|<<|>>|<=|>=|==|!=|&&|\|\||[*/%+&^|-]=|##|[^\s]")

def cv_blank(s):
    return re.sub(r"[^\n]", " ", s)

def cv_words(s):
    return set(CV_WORD.findall(s))

def cv_annot_words(body):
    """The words of an annotation, its own `//` comments left out."""
    return cv_words(re.sub(r"//[^\n]*", " ", body))

def cv_cites(body):
    """(tcb ids, model names) cited by the `//` comments of an annotation."""
    return ([a or b for a, b in CV_TCB.findall(body)], CV_MODEL.findall(body))

class CvFile:
    """A C file as C-V10 and C-V11 read it: `lex` is the text with comments,
    strings and annotations blanked (same length); `code` is `lex` with the
    preprocessor lines blanked too, the text the definitions are read on;
    `annots` the [start, end, body] of the `/*@ … */` and `//@ …`
    annotations (consecutive `//@` lines are one); `defines` the
    (name, replacement) of its `#define` lines."""

    def __init__(self, rel, text, origin):
        self.rel, self.text, self.origin = rel, text, origin
        parts, annots, last = [], [], 0
        for m in CV_LEX.finditer(text):
            tok = m.group(0)
            parts.append(text[last:m.start()])
            parts.append(cv_blank(tok))
            last = m.end()
            if tok.startswith("/*@"):
                annots.append([m.start(), m.end(), tok[3:-2] if tok.endswith("*/") else tok[3:], False])
            elif tok.startswith("//@"):
                prev = annots[-1] if annots else None
                if prev and prev[3] and not text[prev[1]:m.start()].strip():
                    prev[1], prev[2] = m.end(), prev[2] + "\n" + tok[3:]
                else:
                    annots.append([m.start(), m.end(), tok[3:], True])
        parts.append(text[last:])
        self.lex = "".join(parts)
        self.annots = [(a, b, body) for a, b, body, _ in annots]
        self.defines = [(d.group(1), d.group(3)) for d in
                        (CV_DEFINE.match(m.group(0)) for m in CV_PP.finditer(self.lex)) if d]
        self.code = CV_PP.sub(lambda m: cv_blank(m.group(0)), self.lex)
        self._depth = None

    def line(self, off):
        return self.text.count("\n", 0, off) + 1

    def depth_at(self, off):
        """The brace depth of `code` at an offset."""
        if self._depth is None:
            self._depth, d = [], 0
            for i, ch in enumerate(self.code):
                if ch == "{":
                    d += 1
                    self._depth.append((i, d))
                elif ch == "}":
                    d -= 1
                    self._depth.append((i, d))
        k = bisect.bisect_left(self._depth, (off, -10 ** 9))
        return self._depth[k - 1][1] if k else 0

    def close(self, i, op, cl):
        """The offset after the group that opens at i - 1, or None."""
        c, d = self.code, 1
        while i < len(c) and d:
            if c[i] == op:
                d += 1
            elif c[i] == cl:
                d -= 1
            i += 1
        return None if d else i

    def skip_attrs(self, i):
        """The offset of the first character after white space and
        `__attribute__((…))` groups, from i."""
        c = self.code
        while True:
            while i < len(c) and c[i].isspace():
                i += 1
            m = CV_WORD.match(c, i)
            if not m or m.group(0) not in CV_ATTR:
                return i
            j = m.end()
            while j < len(c) and c[j].isspace():
                j += 1
            if j >= len(c) or c[j] != "(":
                return i
            k = self.close(j + 1, "(", ")")
            if k is None:
                return i
            i = k

    def definitions(self, fn):
        """[(start, end)] of the definitions of fn by the one rule of C-V11:
        the name at brace depth 0, one parenthesis group, then `{`; the text
        runs from the end of the previous top-level `;` or `}` to the
        closing brace."""
        out, c = [], self.code
        if fn not in c:
            return out
        for m in re.finditer(r"\b%s\s*\(" % re.escape(fn), c):
            if self.depth_at(m.start()) != 0:
                continue
            j = self.close(m.end(), "(", ")")
            if j is None:
                continue
            j = self.skip_attrs(j)
            if j >= len(c) or c[j] != "{":
                continue
            k = self.close(j + 1, "{", "}")
            if k is None:
                continue
            s = max(c.rfind(";", 0, m.start()), c.rfind("}", 0, m.start())) + 1
            out.append((s, k))
        return out

    def defined_after(self, off):
        """The name whose definition, by the one rule, starts at the code
        after offset `off` (an annotation's end), or None."""
        c, i = self.code, off
        while True:
            m = re.compile(r"[^;{}()]*?\b([A-Za-z_]\w*)\s*\(").match(c, i)
            if not m:
                return None
            k = self.close(m.end(), "(", ")")
            if k is None:
                return None
            if m.group(1) in CV_ATTR:
                i = k
                continue
            j = self.skip_attrs(k)
            return m.group(1) if j < len(c) and c[j] == "{" else None

def cv_clauses(body):
    """[(first word, text, cited tcb ids, cited model names)] of an
    annotation. A `;` outside ( [ { ends a clause unless a binder of the
    clause outside them (\\forall, \\exists, \\let, \\lambda) has not yet
    taken its `;`. The prefixes `behavior <name>:` and `for <names>:` are
    removed; the clauses of an `axiomatic` block are read like the others,
    each with its own citing comments or those before the block."""
    body = "\n".join(re.sub(r"^\s*@", " ", l) for l in body.split("\n"))
    out = []
    st = {"buf": "", "ids": [], "names": [], "owed": 0}

    def flush():
        t = " ".join(st["buf"].split())
        ids, names = st["ids"], st["names"]
        st.update(buf="", ids=[], names=[], owed=0)
        while True:
            m = re.match(r"(?:behavior\s+\w+|for\s+\w+(?:\s*,\s*\w+)*)\s*:\s*", t)
            if not m:
                break
            t = t[m.end():]
        m = re.match(r"axiomatic\s+\w+\s*\{(.*)\}\s*$", t, re.S)
        if m:
            for w, x, i2, n2 in cv_clauses(m.group(1)):
                out.append((w, x, i2 or ids, n2 or names))
        elif t:
            out.append((re.match(r"[A-Za-z_\\]*", t).group(0), t, ids, names))

    depth, i = 0, 0
    while i < len(body):
        if body.startswith("//", i):
            j = body.find("\n", i)
            j = len(body) if j < 0 else j
            if depth:
                st["buf"] += body[i:j]
            else:
                ids, names = cv_cites(body[i:j])
                st["ids"] = st["ids"] + ids
                st["names"] = st["names"] + names
            i = j
            continue
        ch = body[i]
        if depth == 0 and CV_BINDER.match(body, i):
            st["owed"] += 1
        depth += ch in "([{"
        depth -= ch in ")]}"
        if ch == ";" and depth == 0:
            if st["owed"]:
                st["owed"] -= 1
                st["buf"] += ch
            else:
                flush()
        else:
            st["buf"] += ch
        i += 1
    flush()
    return out

def cv_ghost_plain(body):
    """A ghost annotation that holds declarations, assignments and `if`
    only: no word followed by `(` but `if` and `sizeof`, none of `while`,
    `for`, `do`, `goto`, no nested annotation."""
    t = re.sub(r"//[^\n]*", " ", body.split("ghost", 1)[1])
    if "/@" in t or "@/" in t:
        return False
    for m in re.finditer(r"([A-Za-z_]\w*)\s*(\()?", t):
        if m.group(1) in ("while", "for", "do", "goto"):
            return False
        if m.group(2) and m.group(1) not in ("if", "sizeof"):
            return False
    return True

def cv_patch_files(pdir, sdir):
    """([(patch, rel, text)], [problems], {rel: joined text}): each file each
    patch under `pdir` names, as `patch` leaves it. Each patch is applied alone to a scratch
    copy of the pristine files of source_dir it names, as
    bin/cc-baseline-verify.sh applies it (`patch -f -p<0|1>`), with no fuzz
    (-F0) and no backup file, and the files are read from the copy: the
    linter does not emulate `patch`. Fail closed: a patch that does not
    apply, or that `patch` places at another line than its own (an offset),
    a target that is absolute or holds `..`, an old name that is not the new
    one, a pristine file that is not there, and a file the patch writes
    that it does not name give a problem naming the patch and the file, and
    no text of that patch is read. The third value is the text of each
    file in the view the build compiles (cv_view): the text of its rows
    (C-V10, C-V11, C-V12 (f), C-V13 to C-V15)."""
    import shutil
    import tempfile
    out, probs = [], []
    paths = sorted((os.path.join(r_, n) for r_, _, fs in os.walk(pdir) for n in fs),
                   key=lambda s: s.encode("utf-8", "surrogateescape"))
    for p in paths:
        if os.path.islink(p) or not os.path.isfile(p):
            continue
        prel = os.path.relpath(p, os.path.dirname(pdir))
        lines = read(p).split("\n")
        news = [l[4:].split("\t")[0].strip() for l in lines if l.startswith("+++ ")]
        olds = [l[4:].split("\t")[0].strip() for k, l in enumerate(lines)
                if l.startswith("--- ") and k + 1 < len(lines) and lines[k + 1].startswith("+++ ")]
        if not news:
            probs.append(f"{prel}: names no file (+++ line): it is not read")
            continue
        strip = all(t.startswith("b/") or t == "/dev/null" for t in news)
        def name(t):
            return t[2:] if strip and t.startswith(("a/", "b/")) else t
        bad, rels, created = [], [], set()
        for k, t in enumerate(news):
            o = olds[k] if k < len(olds) else None
            for x in (t, o):
                if x and x != "/dev/null" and (os.path.isabs(name(x)) or ".." in name(x).split("/")):
                    bad.append(f"{prel}: the target {x} is absolute or holds '..'")
            if t == "/dev/null":
                bad.append(f"{prel}: a file removed ({o}): an overlay patch adds annotations only")
                continue
            rel = os.path.normpath(name(t))
            if o is not None and o != "/dev/null" and os.path.normpath(name(o)) != rel:
                bad.append(f"{prel}: {rel}: the old name {o} is not the new one")
            if o == "/dev/null":
                created.add(rel)
            if rel not in rels:
                rels.append(rel)
        if bad:
            probs += [x + ": the files the patch leaves are not read" for x in bad]
            continue
        with tempfile.TemporaryDirectory(prefix="cc-lint-patch.") as tmp:
            for rel in rels:
                src = os.path.join(sdir, rel) if sdir else None
                if rel in created:
                    continue
                if not src or not os.path.isfile(src) or os.path.islink(src):
                    bad.append(f"{prel}: {rel}: " + (f"no pristine file {src}" if src else
                                                     "toe.json names no source_dir to read the pristine file in"))
                    continue
                dst = os.path.join(tmp, rel)
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copyfile(src, dst)
            if bad:
                probs += [x + ": the file the patch leaves cannot be computed" for x in bad]
                continue
            before = {os.path.relpath(os.path.join(r_, n), tmp) for r_, _, fs in os.walk(tmp) for n in fs}
            try:
                r = subprocess.run(["patch", "-f", "-F0", "--no-backup-if-mismatch", "-r", "-",
                                    f"-p{1 if strip else 0}", "-d", tmp, "-i", os.path.abspath(p)],
                                   capture_output=True, text=True, timeout=60)
                said = (r.stdout + r.stderr).strip()
                rc = r.returncode
            except (OSError, subprocess.SubprocessError) as e:
                said, rc = f"patch cannot be run: {e}", -1
            if rc != 0:
                first = said.splitlines()[-1] if said else f"exit {rc}"
                probs.append(f"{prel}: does not apply to the pristine files with no fuzz ({first[:120]}): the file "
                             "it leaves cannot be computed; write the patch against the pristine file")
                continue
            moved = [l for l in said.splitlines() if re.search(r"\b(offset|fuzz)\b", l)]
            if moved:
                probs.append(f"{prel}: `patch` places a hunk at another line than its own ({moved[0].strip()[:120]}): "
                             "the file it leaves is not the one the patch states; write the patch against the "
                             "pristine file")
                continue
            after = {os.path.relpath(os.path.join(r_, n), tmp) for r_, _, fs in os.walk(tmp) for n in fs}
            extra = sorted(after - before - set(rels))
            if extra:
                probs.append(f"{prel}: writes {extra[0]}, a file it does not name: it is not read")
                continue
            for rel in rels:
                got = os.path.join(tmp, rel)
                if not os.path.isfile(got) or os.path.islink(got):
                    probs.append(f"{prel}: {rel}: the patch leaves no file: it is not read")
                    continue
                out.append((prel, rel, read(got)))
    joined = cv_view(pdir, sdir, paths, out, probs)
    return out, probs, joined


def cv_view(pdir, sdir, paths, texts, probs):
    """{rel: text} of the files the patches name, read from the view the
    build compiles (patch_view: every patch in turn on one copy of the
    pristine files, the command of bin/cc-insert.sh). Fail closed: a patch
    that does not apply in turn, or a view whose files are not the ones the
    patches name, is a problem naming the patch, and no file of the view is
    read ({})."""
    import shutil
    import tempfile
    names = {}
    for p in paths:
        if os.path.islink(p) or not os.path.isfile(p):
            continue
        # The files its headers name, old and new (a removed file too), at
        # the -p level pv_apply gives the patch.
        text = read(p)
        news = re.findall(r"(?m)^\+\+\+ (\S+)", text)
        strip = bool(news) and all(t.startswith("b/") or t == "/dev/null" for t in news)
        for t in news + re.findall(r"(?m)^--- (\S+)", text):
            if t != "/dev/null":
                names.setdefault(os.path.normpath(t.split("/", 1)[1] if strip and "/" in t else t), p)
    if not names:
        return {}
    if any(os.path.isabs(x) or ".." in x.split("/") for x in names):
        return {}   # refused per patch already (cv_patch_files)
    with tempfile.TemporaryDirectory(prefix="cc-lint-view.") as tmp:
        view = os.path.join(tmp, "view")
        os.mkdir(view)
        for rel in names:
            src = os.path.join(sdir, rel) if sdir else None
            if src and os.path.isfile(src) and not os.path.islink(src):
                os.makedirs(os.path.dirname(os.path.join(view, rel)), exist_ok=True)
                shutil.copyfile(src, os.path.join(view, rel))
        for p in pv_patches(pdir):
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            try:
                rc, said = pv_apply(view, os.path.abspath(p))
            except (OSError, subprocess.SubprocessError) as e:
                rc, said = -1, f"patch cannot be run: {e}"
            if rc != 0:
                probs.append(f"{os.path.relpath(p, os.path.dirname(pdir))}: does not apply to the view (every patch "
                             "in turn, as bin/cc-insert.sh applies them; "
                             f"{(said.splitlines() or ['exit ' + str(rc)])[-1][:120]}): the files the build compiles "
                             "cannot be computed")
                return {}
        got = {os.path.normpath(os.path.relpath(os.path.join(r_, n), view)) for r_, _, fs in os.walk(view) for n in fs}
        if got != set(names):
            extra = sorted(got ^ set(names))
            # The last patch, in order, whose file headers name the file.
            who = [q for q in pv_patches(pdir) if os.path.isfile(q) and re.search(
                r"(?m)^(?:---|\+\+\+) (?:[ab]/)?" + re.escape(extra[0]) + r"(?:\s|$)", read(q))]
            blame = who[-1] if who else paths[0]
            probs.append(f"{os.path.relpath(blame, os.path.dirname(pdir))}: the view holds "
                         f"{'no file ' if extra[0] in names else 'the file '}{extra[0]}"
                         f"{'' if extra[0] in names else ', which no patch names'}: the files the build compiles "
                         "are not the ones the patches name")
            return {}
        return {rel: read(os.path.join(view, rel)) for rel in sorted(names)}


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


def cv_pristine(sdir, fnames, skip):
    """The pristine `.c` and `.h` files of source_dir: ({rel: text} of those
    where a function of a row is followed by `(`, candidates for its
    definition; {rel: text} of the other `.h` files that hold a `#define`
    line, files read for the text of a row [Q15] (a); {name: [replacement]}
    of the `#define` lines of the other `.c` files)."""
    cands, hdrs, macros = {}, {}, {}
    if not fnames:
        pat = None
    else:
        pat = re.compile(rb"\b(?:" + b"|".join(re.escape(f.encode()) for f in sorted(fnames)) + rb")\s*\(")
    for root, dirs, files in os.walk(sdir):
        dirs[:] = sorted(x for x in dirs if x != ".git" and not os.path.islink(os.path.join(root, x)))
        for n in sorted(files):
            if not n.endswith((".c", ".h")):
                continue
            p = os.path.join(root, n)
            rel = os.path.normpath(os.path.relpath(p, sdir))
            if rel in skip or os.path.islink(p) or not os.path.isfile(p):
                continue
            try:
                with open(p, "rb") as f:
                    data = f.read()
            except OSError:
                continue
            if pat is not None and pat.search(data):
                cands[rel] = data.decode("utf-8", "replace")
            elif b"define" in data:
                text = data.decode("utf-8", "replace")
                found = list(CV_RAW_DEFINE.finditer(text))
                if found and n.endswith(".h"):
                    hdrs[rel] = text
                    continue
                for m in found:
                    macros.setdefault(m.group(1), []).append(
                        CV_LEX.sub(lambda x: cv_blank(x.group(0)), m.group(3)))
    return cands, hdrs, macros

class Callees:
    """What C-V10 and C-V11 read of a campaign, and their findings."""

    def __init__(self, d, model, cat, tcb, ver):
        self.d, self.model, self.cat, self.ver = d, model, cat, ver
        self.tcb = {r["id"] for r in tcb}
        self.c = Campaign(d[:-5])
        self.c10, self.c11, self.c11_warn, self.info, self.c10_warn = [], [], [], [], []
        self.waits = {}             # row id -> [(key, reason)]
        self._defs = {}
        toe = self.c.toe()
        sdir = toe.get("source_dir")
        self.sdir = sdir if isinstance(sdir, str) and sdir and os.path.isdir(sdir) else None
        names_x, _ = excluded_names(self.c)
        try:
            self.keys = {k for k in json.loads(read(self.c.outline)).get("fun", {}) if k not in names_x}
        except (OSError, ValueError, AttributeError):
            self.keys = None
        if model is None:
            # Without --model only the files and the text of a row are read
            # (C-V14 and C-V15); run() is not called.
            self.legacy, self.decls, self.mdecls = True, {}, set()
        else:
            fmt = depth_format(self.c.prefix)[0]
            self.legacy = fmt == "legacy" or not os.path.isfile(os.path.join(model, dl_prelude(model)))
            self.decls = {} if self.legacy else contract_decls(model, fmt)
            _, self.mdecls = model_declarations(model)
        self.rows = [r for r in cat if r["unit"] != "-" and r["status"] in ("PROVEN", "CONFORMS", "OPEN")]
        self.fns = {r["id"]: sorted({v["function"] for v in ver if r["id"] in v["SA#"].split("/")})
                    for r in self.rows}
        self.read_files()

    # --- what is read
    def run_outputs(self):
        """{path}: the outputs bin/cc-insert.sh run wrote beside a recipe log,
        each verified, which are not text of the overlay. A name decides
        nothing: the log is a recipe log of a row C-V18 checks (PROVEN or
        CONFORMS, a unit) whose records C-V18 accepts (cv18_clean), and of its
        last record `<log>.print.c` has the print-sha256 of the `cc-out:` line
        after it, `<log>.ins.c` (only for a unit with an insertion file) the
        ins-c of the record's i-overlay: line, the digest the gate rebuilds.
        Sets self.prints and self.insc ({log: path}) and self.unverified
        ({log: why}); any other `.c` file is read as a file of the overlay."""
        out, self.prints, self.insc, self.unverified = set(), {}, {}, {}
        clean = cv18_clean(self.d, self.cat, self.ver)
        for r in self.cat:
            if r["unit"] == "-" or r["status"] not in ("PROVEN", "CONFORMS"):
                continue
            unit = os.path.normpath(r["unit"])
            has_ins = os.path.isfile(os.path.join(self.d, "insertions", unit + ".ins"))
            for log in row_logs(r, self.ver)[0]:
                log = os.path.normpath(log)
                if not os.path.isfile(log):
                    continue
                if log not in clean:
                    self.unverified[log] = "its run records are not ones C-V18 accepts"
                    continue
                cu, ovl, co = cv18_outputs(read(log))[-1]
                pr = log + ".print.c"
                got = sha256_file(pr) if os.path.isfile(pr) and not os.path.islink(pr) else None
                if co is None or co.get("print-sha256") in (None, "-"):
                    self.unverified[log] = "its last record has no cc-out: line with the print's sha256"
                elif got != co["print-sha256"]:
                    self.unverified[log] = f"{pr} is not the print the cc-out: line of its last record binds"
                else:
                    self.prints[log] = pr
                    out.add(pr)
                if has_ins:
                    ic = log + ".ins.c"
                    mine = [o for o in ovl if os.path.normpath(o.get("unit", "")) == unit]
                    if mine and "ins-c" in mine[-1] and os.path.isfile(ic) and not os.path.islink(ic):
                        with open(ic, "rb") as fh:
                            text = fh.read().decode("latin-1")
                        if canon_digest(text, (cu or {}).get("view", "")) == mine[-1]["ins-c"]:
                            self.insc[log] = ic
                            out.add(ic)
        return out

    def read_files(self):
        files = {}
        outputs = self.outputs = self.run_outputs()
        for root, dirs, fs in os.walk(self.d):
            if root == self.d:
                # probes/ and decisions/ hold no overlay text: a probe's copy
                # of a file is read by no rule (design/step3-decisions.md §3.5).
                dirs[:] = [x for x in dirs if x not in ("patches", "probes", "decisions")]
            dirs[:] = sorted(x for x in dirs if not x.startswith(".") and not os.path.islink(os.path.join(root, x)))
            for n in sorted(fs):
                p = os.path.join(root, n)
                # The outputs of a banked run, verified by their digests in
                # the record, are not text of the overlay (run_outputs).
                if os.path.normpath(p) in outputs:
                    continue
                if n.endswith((".c", ".h")) and os.path.isfile(p) and not os.path.islink(p):
                    rel = os.path.normpath(os.path.relpath(p, self.d))
                    files[rel] = CvFile(rel, read(p), "overlay")
        pdir = os.path.join(self.d, "patches")
        if os.path.isdir(pdir):
            _, probs, joined = cv_patch_files(pdir, self.sdir)
            # What a patch leaves that cannot be computed fails (C-V10 reads
            # no other text in its place).
            self.c10 += probs
            # Each patch is checked alone on the pristine files (exact, as
            # bin/cc-baseline-verify.sh applies it); the text of a file is
            # the one of the view the build compiles (cv_view: every patch
            # in turn, as bin/cc-insert.sh applies them).
            for rel, text in joined.items():
                if rel not in files:
                    files[rel] = CvFile(rel, text, "patch")
        self.files = files
        self.unit_of = {}
        for r in self.rows:
            u = os.path.normpath(r["unit"])
            if u in files:
                self.unit_of[r["id"]] = u
                continue
            hit = sorted(x for x in files if x.endswith("/" + u))
            if hit:
                self.unit_of[r["id"]] = hit[0]
            elif self.sdir and os.path.isfile(os.path.join(self.sdir, u)):
                files[u] = CvFile(u, read(os.path.join(self.sdir, u)), "pristine")
                self.unit_of[r["id"]] = u
        self.macros = {}
        if self.sdir:
            want = {f for fs in self.fns.values() for f in fs}
            cands, hdrs, self.macros = cv_pristine(self.sdir, want, set(files))
            for rel, text in cands.items():
                f = CvFile(rel, text, "pristine")
                if any(f.definitions(fn) for fn in want) or (rel.endswith(".h") and f.defines):
                    files[rel] = f
                else:
                    for name, rep in f.defines:
                        self.macros.setdefault(name, []).append(rep)
            # A pristine header that holds a `#define` line is a file read:
            # its whole text joins the text `unit+headers` (§4 C-V11 item 3,
            # [Q15] (a); review 1 of the implementation, finding 11).
            for rel, text in hdrs.items():
                files[rel] = CvFile(rel, text, "pristine")
        for f in files.values():
            for name, rep in f.defines:
                self.macros.setdefault(name, []).append(rep)
        # The insertion files (design/preprocessed-overlay.md §3.5): their
        # annotations belong to the text of their `function`, and the unit
        # of each is read for the `source-reachable` warning.
        self.ins, self.ins_bad = {}, []
        idir = os.path.join(self.d, "insertions")
        if os.path.isdir(idir) and not os.path.islink(idir):
            for root, dirs, fs in os.walk(idir):
                dirs[:] = sorted(x for x in dirs if not os.path.islink(os.path.join(root, x)))
                for n in sorted(fs):
                    p = os.path.join(root, n)
                    if n.endswith(".ins") and os.path.isfile(p) and not os.path.islink(p):
                        u = os.path.normpath(os.path.relpath(p, idir))[:-4]
                        shown = os.path.normpath(os.path.relpath(p, self.d))
                        blocks, probs = ins_blocks(p)
                        self.ins[u] = (shown, blocks)
                        self.ins_bad += [f"{shown}: {x}" for x in probs]
        for u in sorted(self.ins):
            if u not in files and self.sdir and os.path.isfile(os.path.join(self.sdir, u)):
                files[u] = CvFile(u, read(os.path.join(self.sdir, u)), "pristine")

    def definitions(self, fn):
        if fn not in self._defs:
            self._defs[fn] = [(rel, s, e) for rel in sorted(self.files)
                              for s, e in self.files[rel].definitions(fn)]
        return self._defs[fn]

    def with_macros(self, words):
        todo, words = list(words), set(words)
        while todo:
            for rep in self.macros.get(todo.pop(), ()):
                for w in cv_words(rep):
                    if w not in words:
                        words.add(w)
                        todo.append(w)
        return words

    def spans_of(self, r):
        """('function' | 'unit+headers', [(function or None, rel, start,
        end)], problem): the spans of the files read that are the text of
        a row (C-V11 item 3), without the macros and the insertions."""
        fns = self.fns.get(r["id"], [])
        spans = [self.definitions(f) for f in fns]
        problem = None
        if fns and all(len(s) == 1 for s in spans):
            return "function", [(f,) + s[0] for f, s in zip(fns, spans)], None
        u = self.unit_of.get(r["id"])
        if u is None:
            problem = f"its unit {r['unit']} is not read (neither under {self.d}/ nor under source_dir)"
        spans = ([(None, u, 0, len(self.files[u].text))] if u else []) + \
            [(None, h, 0, len(self.files[h].text)) for h in sorted(self.files) if h.endswith(".h") and h != u]
        return "unit+headers", spans, problem

    def text_of(self, r):
        """(words, cited tcb ids, 'function' | 'unit+headers', problem)."""
        fns = self.fns.get(r["id"], [])
        how, spans, problem = self.spans_of(r)
        words, ids = set(), set()
        for _, rel, a, b in spans:
            f = self.files[rel]
            words |= cv_words(f.lex[a:b])
            for s, _, body in f.annots:
                if a <= s < b:
                    words |= cv_annot_words(body)
                    ids |= set(cv_cites(body)[0])
        # The annotations of the unit's insertion file belong to the text of
        # their function (to the whole text, `unit+headers`).
        _, blocks = self.ins.get(os.path.normpath(r["unit"]), (None, []))
        for _, fn, _, ann in blocks:
            if how == "unit+headers" or fn in fns:
                body = ann[3:-2] if ann.startswith("/*@") and ann.endswith("*/") else ann
                words |= cv_annot_words(body)
                ids |= set(cv_cites(body)[0])
        return self.with_macros(words), ids, how, problem

    # --- C-V10
    def check_annotations(self):
        decl_last = self.mdecls
        for rel in sorted(self.files):
            f = self.files[rel]
            for a, b, body in f.annots:
                where = f"{rel}:{f.line(a)}"
                ids, names = cv_cites(body)
                for x in ids:
                    if x not in self.tcb:
                        self.c10.append(f"{where}: cites {x}, which is not a row of tcb.tsv")
                for x in names:
                    if x.split(".")[-1] not in decl_last:
                        self.c10.append(f"{where}: cites the model name {x}, which the model does not declare")
                tcb_ids = [x for x in ids if x in self.tcb]
                ghost = re.match(r"\s*ghost\b", body)
                if ghost:
                    if not cv_ghost_plain(body) and not tcb_ids:
                        self.c10.append(f"{where}: a ghost annotation holds more than declarations, assignments "
                                        f"and `if`, and cites no row: {' '.join(body.split())[:60]}")
                    clauses = []
                else:
                    clauses = cv_clauses(body)
                    for w, t, cids, cnames in clauses:
                        if w in CV_PROVED:
                            continue
                        if [x for x in cids if x in self.tcb] or (w == "lemma" and cnames):
                            continue
                        self.c10.append(f"{where}: the clause `{w or t[:12]}` is not one that is proved, "
                                        f"and cites no row: {t[:60]}")
                bad = sorted(n for n in cv_annot_words(body)
                             if any(";" in rep for rep in self.macros.get(n, ())))
                if bad and not tcb_ids:
                    self.c10.append(f"{where}: the annotation names the macro {bad[0]}, whose replacement text "
                                    "holds a `;`, and cites no row")
                if ghost or self.keys is None or f.depth_at(a) != 0 or \
                        not any(w in CV_CONTRACT for w, _, _, _ in clauses):
                    continue
                if tcb_ids or names:
                    continue
                if f.defined_after(b) in self.keys:
                    continue
                after = " ".join(f.code[b:b + 60].split())[:40]
                self.c10.append(f"{where}: a function contract that is not on the definition of an outline key "
                                f"and cites no row (before `{after}`)")

    def check_insertions(self):
        """C-V10 on the annotations of the insertion files: the clause and
        ghost rules and the cited ids as for a patch; not rule 3 (an
        insertion is inside a body) nor rule 4 (an inserted annotation is not
        preprocessed). Instead, a WARN for a word that names a macro a file
        read defines (it is not expanded), and the WARN `source-reachable`
        when the anchor's tokens occur in the body of the function in the
        unit's source text (a patch can then carry the annotation)."""
        for u in sorted(self.ins):
            shown, blocks = self.ins[u]
            for n, (line, fn, anchor, ann) in enumerate(blocks, start=1):
                where = f"{shown}:{line} (block {n})"
                body = ann[3:-2] if ann.startswith("/*@") and ann.endswith("*/") else ann
                ids, names = cv_cites(body)
                for x in ids:
                    if x not in self.tcb:
                        self.c10.append(f"{where}: cites {x}, which is not a row of tcb.tsv")
                for x in names:
                    if x.split(".")[-1] not in self.mdecls:
                        self.c10.append(f"{where}: cites the model name {x}, which the model does not declare")
                tcb_ids = [x for x in ids if x in self.tcb]
                if re.match(r"\s*ghost\b", body):
                    if not cv_ghost_plain(body) and not tcb_ids:
                        self.c10.append(f"{where}: a ghost annotation holds more than declarations, assignments "
                                        f"and `if`, and cites no row: {' '.join(body.split())[:60]}")
                else:
                    for w, t, cids, cnames in cv_clauses(body):
                        if w in CV_PROVED or [x for x in cids if x in self.tcb] or (w == "lemma" and cnames):
                            continue
                        self.c10.append(f"{where}: the clause `{w or t[:12]}` is not one that is proved, "
                                        f"and cites no row: {t[:60]}")
                macros = sorted(w for w in cv_annot_words(body) if w in self.macros)
                if macros:
                    self.c10_warn.append(f"{where}: the annotation names the macro {macros[0]}, which a file read "
                                         "defines: an inserted annotation is not preprocessed, so it is not expanded")
                f = self.files.get(u)
                want = CV_TOKEN.findall(anchor)
                if f is None or not want:
                    continue
                for a, b in f.definitions(fn):
                    have = CV_TOKEN.findall(f.code[a:b])
                    m = len(want)
                    if any(have[k:k + m] == want for k in range(len(have) - m + 1)):
                        self.c10_warn.append(f"{where}: source-reachable: the anchor occurs in the body of {fn} in "
                                             f"the source text of {u}; a patch can carry the annotation")
                        break

    # --- C-V11
    def contract_rows(self, key):
        names = [x["name"] for x in self.decls.get(key, [])]
        return names, [r for r in self.cat if r["grade"] == "def"
                       and any(same_name(r["theorem"], n) for n in names)]

    def wait(self, r, words, how):
        """[(key, reason)] the row waits for; the INFO lines of a TOOL-LIMIT exit."""
        own = set(self.fns.get(r["id"], []))
        own |= {k for k, ds in self.decls.items() if any(same_name(r["theorem"], x["name"]) for x in ds)}
        cell = set() if r["tcb"] == "-" else set(r["tcb"].split())
        out = []
        for k in sorted((words & self.keys) - own):
            names, krows = self.contract_rows(k)
            if not names:
                out.append((k, "no contract (the model gives the key no contract)"))
                continue
            if not krows:
                out.append((k, f"no row (for the contract {names[0]})"))
                continue
            conf = [x for x in krows if x["status"] == "CONFORMS"]
            lim = [x for x in krows if x["status"] == "TOOL-LIMIT" and x["id"] in cell]
            if not conf and not lim:
                st = "/".join(sorted({x["status"] for x in krows}))
                hint = " and the tcb cell does not name it" if st == "TOOL-LIMIT" else ""
                out.append((k, f"not CONFORMS ({' '.join(x['id'] for x in krows)} is {st}{hint})"))
                continue
            if len(self.definitions(k)) > 1 and not any(
                    v["function"] == k and v["verdict"] == "VERIFIED" and
                    os.path.normpath(v["unit"]) == os.path.normpath(r["unit"]) for v in self.ver):
                out.append((k, f"not CONFORMS in {r['unit']} ({k} has {len(self.definitions(k))} definitions "
                               f"and no VERIFIED row of verdicts.tsv names it in {r['unit']})"))
                continue
            if not conf and r["status"] != "OPEN":
                self.info.append(f"catalogue {r['id']}: proved under {lim[0]['id']} "
                                 f"(TOOL-LIMIT, the contract row of {k})")
        return out

    def check_rows(self):
        for r in self.rows:
            words, ids, how, problem = self.text_of(r)
            terminal = r["status"] in ("PROVEN", "CONFORMS")
            if terminal:
                cell = set() if r["tcb"] == "-" else set(r["tcb"].split())
                for x in sorted(ids - cell):
                    self.c10.append(f"catalogue {r['id']}: {r['status']} while its text ({how}) cites {x}, "
                                    "which its tcb cell does not name")
            if self.legacy or self.keys is None:
                if self.keys is None and terminal and not self.legacy:
                    self.c11.append(f"catalogue {r['id']}: {r['status']} while the outline cannot be read")
                continue
            if problem and terminal:
                self.c11.append(f"catalogue {r['id']}: {r['status']} while {problem}")
            w = self.wait(r, words, how)
            self.waits[r["id"]] = [k for k, _ in w]
            if terminal:
                for k, why in w:
                    self.c11.append(f"catalogue {r['id']}: {r['status']} while its text ({how}) names {k}: {why}")

    def run(self):
        if self.keys is None:
            self.c10.append(f"the outline {self.c.outline} cannot be read: no outline key is known, and no "
                            "contract can be on the definition of one")
        self.check_annotations()
        self.check_insertions()
        self.check_rows()
        if self.legacy and any(r["status"] in ("PROVEN", "CONFORMS") for r in self.rows):
            self.c11_warn.append(f"the model {self.model} is legacy (no depth format or no prelude): no contract is "
                            "read, and the rule cannot check the functions a row waits for")
        return self

# --------------------------------------------------------------------------
# C-V14 and C-V15: trust in the compiler (design/compiler-level-trust.md §3.3;
# overlay-ledgers.md, *Trust in the compiler*). Both read the text of a row
# (the rule of C-V11 item 3, plus `<log>.ins.c` for an insertion) and the
# logs of the row, never the print. C-V14: every banked call has
# -no-asm-contracts, so that Frama-C writes no `asm` contract, and a written
# one is `assigns` only, before its `asm` statement, citing a row of kind
# `compiler` whose `c` block is that statement. C-V15: every banked call
# makes an implicit declaration an error, no `annot:missing-spec` warning
# names a function of the text of the row, the overlay declares no function
# the sources do not, and a stub or compiler contract carries explicit
# `assigns`, `exits` and `terminates`. Severity: WARN, FAIL with --callees,
# as C-V10 and C-V11.

CT_ASM = re.compile(r"\b(?:asm|__asm|__asm__)\b")
CT_WS = re.compile(r"\s*")
CT_STMT = frozenset("requires assigns ensures exits allocates frees assumes complete disjoint "
                    "decreases terminates behavior".split())
CT_MISSPEC = "annot:missing-spec"
CT_IMPLICIT = "typing:implicit-function-declaration"
CT_FENCE = re.compile(r"(?:^|(?<=\s))```([A-Za-z0-9_+.-]*)(?=\s|$)")
CT_PREFIX = re.compile(r"(?<![\\\w])(?:behavior\s+\w+|for\s+\w+(?:\s*,\s*\w+)*)\s*:")
CT_KEYWORDS = frozenset("if while for switch return sizeof do else case goto typeof __typeof__ __typeof "
                        "_Static_assert static_assert __attribute__ __attribute __declspec __extension__ "
                        "_Alignas alignas _Generic defined".split())


def ct_norm(s):
    return " ".join(s.split())


def ct_blocks(statement):
    """{info: [text]} of the fenced blocks of a `statement` cell, read as a
    white-space-normalised text: a block is the text after a word ```<info>
    up to the next word ```, trimmed."""
    out, info, start = {}, None, 0
    for m in CT_FENCE.finditer(statement):
        if info is None:
            info, start = m.group(1), m.end()
        elif m.group(1) == "":
            out.setdefault(info, []).append(statement[start:m.start()].strip())
            info = None
    if info is not None:
        out.setdefault(info, []).append(None)    # a block left open
    return out


def ct_asm_end(text, i):
    """(end, statement text) of the `asm` statement whose first word starts
    at i: up to the `;` at parenthesis depth 0, strings kept and comments
    blanked; (None, None) when none ends it."""
    out, depth, n = [], 0, len(text)
    while i < n:
        ch = text[i]
        if ch in "\"'":
            j = i + 1
            while j < n and text[j] != ch and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1])
            i = j + 1
            continue
        if text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append(" ")
            i = j
            continue
        if text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" ")
            i = j
            continue
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        out.append(ch)
        i += 1
        if ch == ";" and depth <= 0:
            return i, "".join(out)
    return None, None


def ct_asm_parts(stmt):
    """The sections of an extended `asm` statement, split at the `:` outside
    strings and inner parentheses: [template, outputs, inputs, clobbers,
    labels], as many as it has; [] for a basic one."""
    k = stmt.find("(")
    if k < 0:
        return []
    parts, cur, depth, i, n = [], "", 0, k + 1, len(stmt)
    while i < n:
        ch = stmt[i]
        if ch in "\"'":
            j = i + 1
            while j < n and stmt[j] != ch:
                j += 2 if stmt[j] == "\\" else 1
            cur += stmt[i:j + 1]
            i = j + 1
            continue
        if ch == "(":
            depth += 1
        elif ch == ")":
            if depth == 0:
                break
            depth -= 1
        if ch == ":" and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
        i += 1
    parts.append(cur)
    return parts if len(parts) > 1 else []


def ct_asms(f, a, b):
    """[(start, end, normalised statement, clobbers)] of the `asm`
    statements of the file `f` between a and b: an `asm`, `__asm` or
    `__asm__` word of the code, inside a function body, that starts a
    statement (the code before it ends with `;`, `{`, `}`, `:`, `)`, `else`
    or `do`)."""
    out = []
    for m in CT_ASM.finditer(f.code, a, b):
        s = m.start()
        if f.depth_at(s) <= 0:
            continue
        k = s - 1
        while k >= 0 and f.code[k].isspace():
            k -= 1
        if k >= 0 and f.code[k] not in ";{}:)" and not re.search(r"(?<![\w])(?:else|do)$", f.code[max(0, k - 4):k + 1]):
            continue
        e, stmt = ct_asm_end(f.text, s)
        if e is None or e > len(f.text):
            continue
        parts = ct_asm_parts(stmt)
        clob = re.findall(r'"((?:[^"\\]|\\.)*)"', parts[3]) if len(parts) > 3 else []
        out.append((s, e, ct_norm(stmt), clob))
    return out


def ct_first_word(body):
    cl = cv_clauses(body)
    return cl[0][0] if cl else ""


def ct_is_stmt_contract(body):
    return not re.match(r"\s*ghost\b", body) and ct_first_word(body) in CT_STMT


def ct_default_words(body):
    """The first words of the clauses of a function contract's default
    behaviour: the clauses before the first `behavior <name>:`, a clause
    with a `for <names>:` prefix left out (it belongs to those behaviours)."""
    raw = re.sub(r"//[^\n]*", " ", body)
    k = re.search(r"(?<![\\\w])behavior\s+\w+\s*:", raw)
    head = re.sub(r"(?<![\\\w])for\s+\w+(?:\s*,\s*\w+)*\s*:", " __for__ ", raw[:k.start()] if k else raw)
    return {w for w, _, _, _ in cv_clauses(head)} - {"__for__", ""}


def ct_record_problems(argv, asm, key):
    """The problems of one run record (an argument vector) for C-V14 (`asm`)
    and C-V15 (`key`), §3.3 *What the rules read in a run record*."""
    probs, words = [], argv[1:]
    then = [w for w in words if w.startswith("-then")]
    if then:
        probs.append(f"the word {then[0]}: after it other options apply, and the rule cannot say to which analysis "
                     "an option belongs")
    if asm:
        if "-no-asm-contracts" not in words:
            probs.append("no -no-asm-contracts: Frama-C writes a contract for every asm statement that has none, "
                         "and WP assumes it")
        if any(w.partition("=")[0] == "-asm-contracts" for w in words):
            probs.append("-asm-contracts: Frama-C writes a contract for every asm statement that has none")
    if key:
        two = any(w == "-kernel-warn-key" for w in words)
        if two:
            probs.append("the two-word form -kernel-warn-key <value>, which the rule does not read")
        items = ct_key_items(words)
        leaf = ct_key_norm(CT_IMPLICIT)
        last = None
        for norm, status, item in items:
            if leaf[:len(norm)] == norm:
                last = (norm, status, item)
        if last is None or last[0] != leaf or last[1] not in ("error", "err"):
            probs.append(f"the status of {CT_IMPLICIT} is not error"
                         + (f" (the last item that covers it is {last[2]})" if last else
                            f" (no -kernel-warn-key={CT_IMPLICIT}=error)")
                         + ": a call to an undeclared function gets an implicit prototype")
        # The warnings rule 2 reads: no item may silence annot:missing-spec,
        # nor make it print once only.
        ms = ct_key_norm(CT_MISSPEC)
        for norm, status, item in items:
            if ms[:len(norm)] == norm and status not in ("error", "err", "abort"):
                probs.append(f"the item {item} covers {CT_MISSPEC} with the status {status}: the warnings rule 2 "
                             "reads may be silenced or printed once only")
    return probs


def ct_key_norm(k):
    """A warning category as Frama-C 34.0 reads it (log.ml, split_joker):
    split at `:`, the empty parts dropped, and a last `*` dropped."""
    parts, out = k.split(":"), []
    for n, x in enumerate(parts):
        if parts[n:] == ["*"]:
            break
        if x:
            out.append(x)
    return out


def ct_key_items(words):
    """[(normalised category, status, item)] of the -kernel-warn-key=…
    elements of a run record, in order."""
    out = []
    for w in words:
        if w.startswith("-kernel-warn-key="):
            for item in w.split("=", 1)[1].split(","):
                k, _, st = item.partition("=")
                out.append((ct_key_norm(k), st, item))
    return out


CT_MISSING = re.compile(r"Neither code nor specification for function (\S+?), generating default (.+?)\. See "
                        r"|Neither code nor explicit (.+?) for function (\S+?), generating default clauses")


def ct_warnings(text, key):
    """[(line, joined message)] of the warnings of `key` in a log: the line
    that starts with `[kernel:<key>]` and its continuation lines (the lines
    up to the next one that starts with `[`), white space normalised."""
    out, lines = [], text.split("\n")
    i = 0
    while i < len(lines):
        if lines[i].startswith(f"[kernel:{key}]"):
            j = i + 1
            while j < len(lines) and lines[j] and not lines[j].startswith("["):
                j += 1
            out.append((i + 1, ct_norm(" ".join(lines[i:j]))))
            i = j
            continue
        i += 1
    return out


def ct_missing_spec(text):
    """[(line, function, [clauses])] of the `annot:missing-spec` warnings of
    a log, either form of §1.2."""
    out = []
    for n, msg in ct_warnings(text, "annot:missing-spec"):
        m = CT_MISSING.search(msg)
        if not m:
            out.append((n, None, msg))
            continue
        fn, cl = (m.group(1), m.group(2)) if m.group(1) else (m.group(4), m.group(3))
        out.append((n, fn, [c for c in re.split(r", | and ", cl) if c]))
    return out


def ct_ins_sections(text):
    """{function: text} of a `<log>.ins.c`: each section after its line
    `// function <name>`."""
    out, name, buf = {}, None, []
    for line in text.split("\n"):
        m = re.fullmatch(r"// function ([A-Za-z_]\w*)", line)
        if m:
            if name:
                out[name] = "\n".join(buf)
            name, buf = m.group(1), []
        elif name:
            buf.append(line)
    if name:
        out[name] = "\n".join(buf)
    return out


def ct_decl_name(f, off):
    """The name of the function a declaration or a definition starts with
    after offset `off`: a name, one parenthesis group (attributes after it
    skipped), then `;`, `{` or `,`; or None."""
    c, i = f.code, off
    while True:
        m = re.compile(r"[^;{}()]*?\b([A-Za-z_]\w*)\s*\(").match(c, i)
        if not m:
            return None
        k = f.close(m.end(), "(", ")")
        if k is None:
            return None
        if m.group(1) in CV_ATTR:
            i = k
            continue
        j = f.skip_attrs(k)
        if j < len(c) and c[j] in ";{,":
            return m.group(1)
        if c.startswith(("__asm", "asm"), j):
            return m.group(1)
        return None


def ct_declared(f, defs=True):
    """{name} of the functions `f` declares (or, with `defs`, defines) at
    brace depth 0: a name, one parenthesis group (attributes after it
    skipped), then `;`, `,` or an `asm` label (or `{`)."""
    out, c = set(), f.code
    for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\(", c):
        name = m.group(1)
        if name in CT_KEYWORDS or name in CV_ATTR or f.depth_at(m.start()) != 0:
            continue
        k = f.close(m.end(), "(", ")")
        if k is None:
            continue
        j = f.skip_attrs(k)
        if j < len(c) and (c[j] in (";{," if defs else ";,") or c.startswith(("__asm", "asm"), j)):
            out.add(name)
    return out


def ct_source_declares(sdir, names):
    """The subset of `names` that a `.c` or `.h` file of source_dir declares
    or defines (ct_declared), read only in the files where the name is
    followed by `(`."""
    found = set()
    if not sdir or not names:
        return found
    pat = re.compile(rb"\b(" + b"|".join(re.escape(n.encode()) for n in sorted(names)) + rb")\s*\(")
    for root, dirs, files in os.walk(sdir):
        dirs[:] = sorted(x for x in dirs if x != ".git" and not os.path.islink(os.path.join(root, x)))
        for n in sorted(files):
            if not n.endswith((".c", ".h")):
                continue
            p = os.path.join(root, n)
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            try:
                with open(p, "rb") as fh:
                    data = fh.read()
            except OSError:
                continue
            hits = {m.group(1).decode() for m in pat.finditer(data)} - found
            if hits:
                found |= hits & ct_declared(CvFile(n, data.decode("utf-8", "replace"), "pristine"))
    return found


def ct_strip_attrs(s):
    """`s` with each `__attribute__((…))`, `__attribute(…)` and
    `__declspec(…)` group removed (parentheses balanced)."""
    out, i = [], 0
    for m in re.finditer(r"\b(?:__attribute__|__attribute|__declspec)\s*\(", s):
        if m.start() < i:
            continue
        d, j = 1, m.end()
        while j < len(s) and d:
            d += s[j] == "("
            d -= s[j] == ")"
            j += 1
        out.append(s[i:m.start()])
        i = j
    out.append(s[i:])
    return "".join(out)


def ct_globals(files):
    """{name} of the objects the files read declare at file scope: in a
    declaration at brace depth 0 that does not start with `typedef`, a word
    at parenthesis and brace depth 0, outside an initialiser, followed by
    `;`, `=`, `[` or `,`, and not after `struct`, `union` or `enum` (so not
    a parameter of a prototype, a field, an enumeration constant, a tag or
    a typedef name): the global variables of the linter's floor for a
    `"memory"` clobber. A declaration ends at its `;` at depth 0, or at the
    `}` of a function body (a `{` after `)`); the `}` of a struct, union,
    enum or initialiser does not end it."""
    out = set()
    for f in files.values():
        c, n = f.code, len(f.code)
        i, brace, paren, init, start = 0, 0, 0, False, True
        skip, body, prev, dstart, kr = False, False, "", 0, False
        while i < n:
            ch = c[i]
            if start and not ch.isspace():
                skip = bool(re.match(r"typedef\b", c[i:i + 8]))
                start, prev, dstart = False, "", i
            if ch == "{":
                if brace == 0:
                    # A function body: the declaration so far, attributes
                    # removed, ends with `)` (a prototype) or `;` (the
                    # parameter declarations of a K&R definition).
                    seg = ct_strip_attrs(c[dstart:i]).rstrip()
                    body = kr or (not init and seg[-1:] == ")")
                    kr = False
                brace += 1
            elif ch == "}":
                brace -= 1
                if brace == 0 and body:
                    start, init, paren, body = True, False, 0, False
            elif ch == "(":
                paren += 1
            elif ch == ")":
                paren -= 1
                if brace == 0 and paren == 0 and not init:
                    # `int h(a) int a; {`: a word after the parameter list
                    # starts the parameter declarations of a K&R
                    # definition, which are no globals.
                    rest = ct_strip_attrs(c[i + 1:i + 400]).lstrip()
                    if re.match(r"[A-Za-z_]", rest) and not re.match(r"(?:__asm__|__asm|asm)\b", rest):
                        kr = True
            elif brace == 0 and paren == 0:
                if ch == ";":
                    start, init = True, False
                    if kr:
                        # The parameter declarations of a K&R definition
                        # run on to the `{` of its body, which follows a
                        # `;` with no `(` between; else the word after the
                        # parameter list was an attribute macro
                        # (`void h(void) NOTHROW;`) and the declaration
                        # ended here.
                        j = c.find("{", i + 1)
                        rest = c[i + 1:j] if j >= 0 else "("
                        if "(" in rest or not (rest.strip() == "" or rest.rstrip().endswith(";")):
                            kr = False
                elif ch == "=":
                    init = True
                elif ch == ",":
                    init = False
            if (ch.isalpha() or ch == "_") and (i == 0 or not (c[i - 1].isalnum() or c[i - 1] == "_")):
                m = re.compile(r"[A-Za-z_]\w*").match(c, i)
                w = m.group(0)
                if brace == 0 and paren == 0 and not init and not skip and not kr \
                        and prev not in ("struct", "union", "enum"):
                    k = m.end()
                    while k < n and c[k].isspace():
                        k += 1
                    if k < n and c[k] in ";=[,":
                        out.add(w)
                if brace == 0:
                    prev = w
                i = m.end()
                continue
            i += 1
    return out


CT_BUILTINS = "bin/cc-builtins.txt"
CT_BUILTIN_KINDS = ("table", "prefix", "generic", "instance", "variadic", "elaborated", "libc", "type")
# FC_BUILTIN under any leading and trailing underscores: Frama-C trims them
# from an attribute name (cabs2cil.ml, check_attribute_name).
CT_FCB = re.compile(r"(?<![A-Za-z0-9_])_*FC_BUILTIN_*(?![A-Za-z0-9_])")
# The name of an output of a run (`<log>.print.c`, `<log>.ins.c`).
CT_OUTNAME = re.compile(r"\.(?:print|ins)\.c(?![A-Za-z0-9_])")
# A directive that reads a file, its operand; the literal forms.
CT_INCDIR = re.compile(r"#(include_next|include|embed|import)\b(.*)", re.S)
CT_INCLIT = re.compile(r"\s*(?:\"[^\"\n]*\"|<[^>\n]*>)\s*(?:\S.*)?$", re.S)
# The value of a force-include word (-include, -imacros) of a row.
CT_FORCED = re.compile(r"-(?:include|imacros)[ ,=]+([^ ,\"\]\t]+)")


CT_TRIGRAPH = {"=": "#", "/": "\\", "'": "^", "(": "[", ")": "]", "!": "|", "<": "{", ">": "}", "-": "~"}


def ct_directives(text):
    """[(line, text)] of the preprocessor lines of a file as the
    preprocessor reads them: trigraphs replaced (`??=` is `#`), line splices
    joined, comments removed across lines, the digraph `%:` read as `#`,
    any of space, tab, form feed and vertical tab before and after it. The
    line is where the directive starts. An early warning only: a spelling
    this misses still reaches the record's line markers."""
    t = re.sub(r"\?\?([=/'()!<>-])", lambda m: CT_TRIGRAPH[m.group(1)], text)
    # Logical lines: (first physical line, text).
    logical, buf, first = [], [], None
    for n, line in enumerate(t.split("\n"), start=1):
        if first is None:
            first = n
        if line.endswith("\\"):
            buf.append(line[:-1])
            continue
        buf.append(line)
        logical.append((first, "".join(buf)))
        buf, first = [], None
    if buf:
        logical.append((first, "".join(buf)))
    # Comments out, across lines; strings and character constants kept.
    out, incom = [], False
    for n, line in logical:
        res, i, k = [], 0, len(line)
        while i < k:
            if incom:
                j = line.find("*/", i)
                if j < 0:
                    i = k
                    continue
                incom, i = False, j + 2
                res.append(" ")
                continue
            ch = line[i]
            if line.startswith("/*", i):
                incom, i = True, i + 2
                continue
            if line.startswith("//", i):
                break
            if ch in "\"'":
                j = i + 1
                while j < k and line[j] != ch:
                    j += 2 if line[j] == "\\" else 1
                res.append(line[i:j + 1])
                i = j + 1
                continue
            res.append(ch)
            i += 1
        out.append((n, "".join(res)))
    got = []
    for n, line in out:
        m = re.match(r"[ \t\f\v]*(?:#|%:)[ \t\f\v]*", line)
        if m:
            got.append((n, "#" + line[m.end():]))
    return got


def ct_builtins(path=CT_BUILTINS):
    """({name: kind}, [prefix]) of bin/cc-builtins.txt; ValueError when a
    line is not three cells of a known kind."""
    names, prefixes = {}, []
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, start=1):
            line = line.rstrip("\n")
            if not line.strip() or line.startswith("#"):
                continue
            cells = line.split("\t")
            if len(cells) != 3 or cells[1] not in CT_BUILTIN_KINDS or not re.fullmatch(r"[A-Za-z_]\w*", cells[0]):
                raise ValueError(f"{path}:{n}: not a line of the list (name, kind, source)")
            if cells[1] == "prefix":
                prefixes.append(cells[0])
            else:
                names[cells[0]] = cells[1]
    return names, prefixes


class CompilerTrust:
    """C-V14 and C-V15 of an overlay; `cv` is the Callees reading of it."""

    def __init__(self, d, cat, tcb, ver, cv):
        self.d, self.cat, self.ver, self.cv = d, cat, ver, cv
        self.kind = {r["id"]: r["kind"] for r in tcb}
        self.blocks = {r["id"]: ct_blocks(ct_norm(r["statement"])) for r in tcb}
        self.c14, self.c15, self.info, self.warn = [], [], [], []
        self._globals = None
        self._digest = False
        self.used = set()

    def cites(self, body):
        return cv_cites(body)[0]

    def compiler_ids(self, body):
        return [x for x in self.cites(body) if self.kind.get(x) == "compiler"]

    def globals(self):
        if self._globals is None:
            self._globals = ct_globals(self.cv.files)
        return self._globals

    # --- the run records
    def logs(self, r):
        """[(log, text)] of the logs of the row; the lines of a missing wrap
        log and of a log with no record, for both rules."""
        logs, asked = row_logs(r, self.ver)
        out = []
        for log in logs:
            if not os.path.isfile(log):
                if log in asked:
                    msg = f"catalogue {r['id']}: {log}: the wrap log a row of verdicts.tsv asks for (dialect: wrap) is missing"
                    self.c14.append(msg)
                    self.c15.append(msg)
                continue
            out.append((log, read(log)))
        return out

    def records(self, r, logs):
        for log, text in logs:
            recs = cv18_records(text)
            extra = ct_record_reads(text)
            if not recs:
                msg = f"catalogue {r['id']}: {log}: no run record (no frama-c-run: line): the options of the run cannot be read"
                self.c14.append(msg)
                self.c15.append(msg)
                continue
            for n, (_, ovl, _, raw) in enumerate(recs, start=1):
                at = f"catalogue {r['id']}: {log}: record {n}"
                try:
                    argv = json.loads(raw)
                except ValueError:
                    argv = None
                if not isinstance(argv, list) or not argv or not all(isinstance(a, str) for a in argv):
                    self.c14.append(f"{at}: frama-c-run: is not one JSON array of strings")
                    self.c15.append(f"{at}: frama-c-run: is not one JSON array of strings")
                    continue
                cu = extra[n - 1][0] if n - 1 < len(extra) else None
                view = (cu or {}).get("view", "")
                named = [a for a in argv[1:-1] if not a.startswith("-ocode=") and
                         (CT_OUTNAME.search(a) or any(self.is_output(self.real(x, view)) for x in CT_FORCED.findall(a)))]
                if named:
                    msg = (f"{at}: the element {named[0][:80]!r} names an output of a run (.print.c, .ins.c): "
                           "the analysis may not read what a run printed")
                    self.c14.append(msg)
                    self.c15.append(msg)
                self.check_read(at, extra[n - 1][1] if n - 1 < len(extra) else None, ovl)
                self.check_stamp(at, cu)
                for p in ct_record_problems(argv, True, False):
                    self.c14.append(f"{at}: {p}")
                for p in ct_record_problems(argv, False, True):
                    self.c15.append(f"{at}: {p}")
            for n, line in enumerate(text.split("\n"), start=1):
                if "Calling undeclared function" in line or "is a compiler builtin" in line:
                    self.c15.append(f"catalogue {r['id']}: {log}:{n}: {ct_norm(line)[:100]}")

    # --- what a run read, and which Frama-C ran
    def real(self, path, view=""):
        """The real path of a file a record or a row names: a path in the
        record's view (gone after the run) read as the file of source_dir
        at that path; ${SRC} as source_dir, ${ROOT} as the project root."""
        sd = self.cv.sdir or ""
        path = path.replace("${SRC}", sd).replace("${ROOT}", os.getcwd())
        if view and sd and (path == view or path.startswith(view + "/")):
            path = sd + path[len(view):]
        return os.path.realpath(path)

    def log_dirs(self):
        if not hasattr(self, "_log_dirs"):
            dirs = {os.path.realpath("logs")}
            for r in self.cat:
                for log in row_logs(r, self.ver)[0]:
                    dirs.add(os.path.realpath(os.path.dirname(log) or "."))
            self._log_dirs = dirs
        return self._log_dirs

    def is_output(self, real):
        """A file that is a verified output of a run (by its path, or the
        same file under another name), or any file whose name is that of an
        output (`.print.c`, `.ins.c`) under a directory of recipe logs or
        logs/."""
        outs = getattr(self.cv, "outputs", set())
        if real in {os.path.realpath(x) for x in outs}:
            return True
        if re.search(r"\.(?:print|ins)\.c$", real) and any(real.startswith(d + "/") for d in self.log_dirs()):
            return True
        for x in outs:
            try:
                if os.path.samefile(real, x):
                    return True
            except OSError:
                pass
        return False

    def check_read(self, at, reads, ovl=()):
        """The Q-marker rule: every file the preprocessor read for the
        record (its `cc-read:` line, bound to the `reads=` digest of its
        `i-overlay:` line, which the gate rebuilds, for a unit with an
        insertion file) is not an output of a run."""
        if reads is None:
            msg = (f"{at}: no cc-read: line (the files Q's line markers name): what the preprocessor read cannot "
                   "be checked; run it again with bin/cc-insert.sh run into a new log (or remove this one first: "
                   "run appends, and every record of a log is read)")
            self.c14.append(msg)
            self.c15.append(msg)
            return
        bound = [o["reads"] for o in ovl if "reads" in o]
        got = hashlib.sha256(json.dumps(reads).encode("utf-8", "surrogateescape")).hexdigest()
        if bound and bound[-1] != got:
            msg = (f"{at}: the cc-read: line has the digest {got[:12]}, not the reads={bound[-1][:12]} of its "
                   "i-overlay: line: it is not the list the run wrote")
            self.c14.append(msg)
            self.c15.append(msg)
        for p in reads:
            real = os.path.realpath(p)
            if self.is_output(real):
                msg = (f"{at}: the preprocessor read {p}" + ("" if real == p else f" (the file {real})") +
                       ", an output of a run (.print.c, .ins.c): the analysis may not read what a run printed")
                self.c14.append(msg)
                self.c15.append(msg)

    def check_stamp(self, at, cu):
        """Rule 5 reads the annot:missing-spec warning of patch 0019: the
        record's Frama-C was built from the project's patch set (the stamp
        run read, `fc-patches=`, is the digest bin/framac-identity.sh
        computes)."""
        if self._digest is False:
            self._digest = patch_set_digest()
            try:
                self._has0019 = any(n.startswith("0019-") and n.endswith(".patch")
                                    for n in os.listdir("frama-c-patches"))
            except OSError:
                self._has0019 = False
            if self._digest is not None and not self._has0019:
                self.c15.append("frama-c-patches/ holds no 0019-*.patch: the patch set is the project's, but rule 5 "
                                "reads the annot:missing-spec warning that patch 0019 adds")
        got = (cu or {}).get("fc-patches", "-")
        if self._digest is None:
            self.c15.append(f"{at}: the patch-set digest of frama-c-patches/ cannot be computed (a file of "
                            "bin/framac-identity.sh's list is missing): rule 5 cannot tell which Frama-C ran")
        elif got != self._digest:
            self.c15.append(f"{at}: the record's Frama-C was built from "
                            + ("no recorded patch set (no fc-patches= stamp)" if got in ("", "-") else
                               f"the patch set {got[:12]}") +
                            f", not the project's {self._digest[:12]}: rule 5 reads the annot:missing-spec warning "
                            "of patch 0019 only from a Frama-C of this patch set")

    # --- the text of a row, as C-V14 reads it
    def texts(self, r, logs):
        """[(label, CvFile, start, end)]: the spans of the text of the row in
        the files read, the functions an insertion file names replaced by
        their text in `<log>.ins.c`."""
        cv = self.cv
        how, spans, problem = cv.spans_of(r)
        fns = set(cv.fns.get(r["id"], []))
        unit = os.path.normpath(r["unit"])
        shown, blocks = cv.ins.get(unit, (None, []))
        mine = [b for b in blocks if how == "unit+headers" or b[1] in fns]
        ins = {}
        if mine:
            seen = set()
            for log, _ in logs:
                p = cv.insc.get(os.path.normpath(log))
                if p:
                    t = read(p)
                    if t not in seen:
                        seen.add(t)
                        ins[p] = ct_ins_sections(t)
            if not ins:
                self.c14.append(f"catalogue {r['id']}: {shown} holds blocks of its functions and no log of the row "
                                "has a verified <log>.ins.c (the ins-c digest of its last record's i-overlay: line): "
                                "the inserted annotations cannot be read")
        covered = {fn for secs in ins.values() for fn in secs}
        out = []
        for fn, rel, a, b in spans:
            if fn is not None and fn in covered:
                continue
            out.append((f"{rel}", cv.files[rel], a, b))
        for p, secs in sorted(ins.items()):
            for fn, t in sorted(secs.items()):
                if how == "unit+headers" or fn in fns:
                    f = CvFile(f"{p} ({fn})", t, "insertion")
                    out.append((f.rel, f, 0, len(t)))
        return how, out, mine, shown

    # --- C-V14
    def check_asm(self, r, logs):
        how, texts, mine, shown = self.texts(r, logs)
        total, under = 0, {}
        for label, f, a, b in texts:
            asms = ct_asms(f, a, b)
            total += len(asms)
            starts = {x[0]: x for x in asms}
            ends = {x[1]: x for x in asms}
            for s, e, body in f.annots:
                if not a <= s < b:
                    continue
                where = f"catalogue {r['id']}: {label}:{f.line(s)}"
                contract = f.depth_at(s) > 0 and ct_is_stmt_contract(body)
                before = starts.get(CT_WS.match(f.text, e).end())
                prev = s
                while prev > 0 and f.text[prev - 1].isspace():
                    prev -= 1
                after = ends.get(prev)
                comp = self.compiler_ids(body)
                self.used |= set(comp)
                if contract:
                    if before is None:
                        self.c14.append(f"{where}: a statement contract that is not directly before an asm "
                                        "statement: WP 34.0 skips it")
                    else:
                        self.check_contract(r, where, body, before)
                attached = before if contract else after
                for x in comp:
                    under[x] = under.get(x, 0) + 1
                    bl = self.blocks.get(x, {})
                    cs = [c for c in bl.get("c", []) if c is not None]
                    if attached is not None:
                        if len(cs) != 1 or ct_norm(cs[0]) != attached[2]:
                            self.c14.append(f"{where}: the asm statement the annotation is attached to is not the "
                                            f"c block of {x}" + ("" if cs else f" ({x} has no c block)")
                                            + f": {attached[2][:60]}")
                    elif cs:
                        self.c14.append(f"{where}: cites {x}, whose statement has a c block, and is attached to no "
                                        "asm statement")
        # Rule 6: an inserted contract, or an inserted fact after an asm
        # statement, has an anchor that holds the whole statement.
        if shown:
            try:
                lines = read(os.path.join(self.d, shown)).split("\n")
            except OSError:
                lines = []
            for line, fn, anchor, ann in mine:
                body = ann[3:-2] if ann.startswith("/*@") and ann.endswith("*/") else ann
                after = line - 1 < len(lines) and lines[line - 1].endswith(" at=after")
                if not (ct_is_stmt_contract(body) or (after and self.compiler_ids(body))):
                    continue
                m = CT_ASM.match(anchor.strip())
                e, _ = ct_asm_end(anchor.strip(), 0) if m else (None, None)
                if e is None or e != len(anchor.strip()):
                    self.c14.append(f"catalogue {r['id']}: {shown}:{line}: the anchor of an inserted "
                                    f"{'fact' if after else 'contract'} does not hold the whole asm statement, from "
                                    f"its first word to its `;`: {anchor.strip()[:60]}")
        rewritten = sum(t.count("empty assembly template: rewritten") for _, t in logs)
        if total or rewritten:
            rows = ", ".join(f"{x} x{n}" for x, n in sorted(under.items()))
            self.info.append(f"catalogue {r['id']}: {total} asm statements, {sum(under.values())} under rows"
                             + (f" ({rows})" if rows else "")
                             + (f"; {rewritten} rewritten by patch 0017 (empty template)" if rewritten else ""))

    def check_contract(self, r, where, body, asm):
        raw = re.sub(r"//[^\n]*", " ", body)
        clauses = cv_clauses(body)
        if CT_PREFIX.search(raw):
            self.c14.append(f"{where}: a statement contract on an asm statement with a behavior or a for prefix: "
                            "only the default behaviour's assigns is read")
        bad = [t for w, t, _, _ in clauses if w != "assigns" or "\\from" not in t]
        if bad:
            self.c14.append(f"{where}: a statement contract on an asm statement holds a clause other than "
                            f"`assigns … \\from …`, which WP does not read or never checks: {bad[0][:60]}")
        ids = self.cites(body)
        if not ids:
            self.c14.append(f"{where}: a statement contract on an asm statement cites no row (of kind compiler)")
        for x in ids:
            if self.kind.get(x) != "compiler":
                self.c14.append(f"{where}: a statement contract on an asm statement cites {x}, which is "
                                + (f"of kind {self.kind[x]}" if x in self.kind else "no row of tcb.tsv")
                                + ", not of kind compiler")
        if "memory" in asm[3]:
            locs = " ".join(t[len("assigns"):].split("\\from")[0] for w, t, _, _ in clauses if w == "assigns")
            if not (re.search(r"\*|->|\[", locs) or cv_words(locs) & self.globals()):
                self.c14.append(f"{where}: the asm statement clobbers \"memory\" and its contract names no memory "
                                f"location (a term with *, -> or [, or a global variable): {ct_norm(locs)[:60]}")

    def check_rows(self, rows):
        for r in rows:
            logs = self.logs(r)
            self.records(r, logs)
            self.check_asm(r, logs)
            words = self.cv.text_of(r)[0]
            generated = {}
            for log, text in logs:
                for n, fn, cl in ct_missing_spec(text):
                    if fn is not None:
                        generated.setdefault(fn, (log, n, cl))
                    if fn is None:
                        self.c15.append(f"catalogue {r['id']}: {log}:{n}: an annot:missing-spec warning the rule "
                                        f"cannot read: {cl[:80]}")
                    elif fn in words or (re.fullmatch(r"__atomic_\w+_(?:1|2|4|8|16)", fn)
                                         and re.sub(r"_[0-9]+$", "", fn) in words):
                        # A generic __atomic_* call, under a machdep that is
                        # not a GCC one, is renamed to its sized instance of
                        # __fc_gcc_builtins.h (cabs2cil.ml), which the warning
                        # names.
                        self.c15.append(f"catalogue {r['id']}: {log}:{n}: Frama-C generated {', '.join(cl)} for "
                                        f"{fn}, which the text of the row names: give its declaration a complete "
                                        "contract (assigns, exits, terminates) that cites a stub or compiler row")
            self.check_builtins(r, logs, {fn: v for fn, v in generated.items() if fn not in words})
        # Rule 7: the statement of a compiler row of an asm statement or a
        # contract: one acsl block, at most one c block. A row is held to it
        # when its statement has a fenced block or when an annotation of a
        # file read or of an insertion file cites it (a function contract
        # included); a prose row that nothing cites is a build-dialect row.
        for f in self.cv.files.values():
            for _, _, body in f.annots:
                self.used |= set(self.compiler_ids(body))
        for _, blocks in self.cv.ins.values():
            for _, _, _, ann in blocks:
                self.used |= set(self.compiler_ids(ann))
        for x, bl in sorted(self.blocks.items()):
            if self.kind.get(x) != "compiler" or not (bl or x in self.used):
                continue
            a, c = bl.get("acsl", []), bl.get("c", [])
            if None in a or None in c:
                self.c14.append(f"tcb {x}: its statement holds a fenced block that is not closed")
            if len(a) != 1:
                self.c14.append(f"tcb {x}: its statement holds {len(a)} acsl blocks, not one")
            if len(c) > 1:
                self.c14.append(f"tcb {x}: its statement holds {len(c)} c blocks, not at most one")

    # --- C-V15, item 5: builtins Frama-C knows
    def builtin_table(self):
        if not hasattr(self, "_btable"):
            try:
                self._btable = ct_builtins()
            except (OSError, ValueError) as e:
                self._btable = None
                self.c15.append(f"{CT_BUILTINS} cannot be read ({e}): the builtins Frama-C knows cannot be checked")
        return self._btable

    def with_contract(self):
        """{name: {rel}}: the functions a file read declares under a function
        contract that cites a row of kind compiler, and the files that hold
        such a declaration."""
        if not hasattr(self, "_withc"):
            out = {}
            for rel, f in self.cv.files.items():
                for a, b, body in f.annots:
                    if f.depth_at(a) != 0 or not self.compiler_ids(body):
                        continue
                    if not any(w in CV_CONTRACT for w, _, _, _ in cv_clauses(body)):
                        continue
                    name = ct_decl_name(f, b)
                    if name:
                        out.setdefault(name, set()).add(rel)
            self._withc = out
        return self._withc

    def check_builtins(self, r, logs, generated):
        """Rule 5, read in the print of each recipe log (`<log>.print.c`,
        verified by its digest): what Frama-C elaborated, after the
        preprocessing (macros, token pasting, the -D words of pp-args.tsv),
        ghost code and `calls` included, a generic call renamed to its typed
        instance. The evidence that a written contract reached a builtin is
        the run's: under patch 0019 a body-less builtin whose clauses are
        generated gets the annot:missing-spec warning, so a warning
        (`generated`, {function: (log, line)}) on a name of kind table,
        prefix or variadic of the print fails. Such a name also needs a
        declaration under a function contract that cites a compiler row in
        a file read (the row the contract is accepted under). A typed
        instance or a generic name is a line; the attribute FC_BUILTIN,
        under any underscores, is refused. A log with a record and no
        verified print fails the rule."""
        table = self.builtin_table()
        if table is None:
            return
        names, prefixes = table
        withc = self.with_contract()
        cv = self.cv
        for log, ltext in logs:
            log = os.path.normpath(log)
            pr = cv.prints.get(log)
            if pr is None and not cv18_records(ltext):
                continue  # the line `no run record` (records) says it
            if pr is None:
                why = cv.unverified.get(log, "no record of it is checked")
                self.c15.append(f"catalogue {r['id']}: {log}: no verified print of the run ({why}): rule 5 reads "
                                "the builtins Frama-C kept in <log>.print.c")
                continue
            text = re.sub(r"\"(?:[^\"\\\n]|\\.)*\"|'(?:[^'\\\n]|\\.)*'", '""', read(pr))
            for m in CT_FCB.finditer(text):
                self.c15.append(f"catalogue {r['id']}: {pr}:{text.count(chr(10), 0, m.start()) + 1}: the attribute "
                                f"{m.group(0)} (FC_BUILTIN): Frama-C generates the missing clauses of the function "
                                "without the annot:missing-spec warning")
            first = {}
            for m in CV_WORD.finditer(text):
                first.setdefault(m.group(0), text.count("\n", 0, m.start()) + 1)
            for w, n in sorted(first.items()):
                k = names.get(w) or ("prefix" if any(w.startswith(p) for p in prefixes) else None)
                at = f"catalogue {r['id']}: {pr}:{n}"
                if k == "instance":
                    self.c15.append(f"{at}: the print calls {w}, the typed instance Frama-C 34.0 makes of a generic "
                                    "__sync_* call: the source calls another name, so the rule accepts no contract "
                                    "for it (a contract on a variadic prototype of the instance would be used); "
                                    "call a function that has a contract, or patch Frama-C")
                elif k == "generic":
                    self.c15.append(f"{at}: the print declares {w}, a generic builtin: Frama-C calls its typed "
                                    "instance instead, so a contract on this name is never used")
                elif k in ("table", "prefix", "variadic"):
                    if w in generated:
                        glog, gn, cl = generated[w]
                        self.c15.append(f"{at}: the print names {w}, a builtin, and {glog}:{gn} says Frama-C "
                                        f"generated {', '.join(cl)} for it (patch 0019): give its declaration a "
                                        "complete contract (assigns, exits, terminates) that cites a compiler row")
                    elif w not in withc:
                        self.c15.append(f"{at}: the print names {w}, a builtin Frama-C 34.0 declares itself, and no "
                                        "file read declares it under a function contract that cites a compiler row "
                                        f"({CT_BUILTINS})")

    # --- what reaches an output of a run
    def check_reach(self):
        """The outputs of a run that run_outputs verified are not read as
        text of the overlay, so nothing may reach them: a preprocessor line
        of a file read, a cell of pp-args.tsv or a link of the overlay that
        names one (by the name `.print.c`, `.ins.c`, or by its path) is a
        line of both rules."""
        cv = self.cv
        msgs = []
        # The directive scan is an early warning: what the preprocessor read
        # is the record's (check_read). A computed include in a file of the
        # overlay is a line (its author can write the literal); in a
        # patched source it is a warning.
        for rel, f in sorted(cv.files.items()):
            for n, line in ct_directives(f.text):
                if CT_OUTNAME.search(line):
                    self.warn.append(f"{rel}:{n}: a preprocessor line names a file whose name ends in .print.c or "
                                     ".ins.c, the name of an output of a run: the overlay may not read what a run "
                                     "printed")
                    continue
                d = CT_INCDIR.match(line)
                if d and not CT_INCLIT.match(d.group(2)):
                    msg = (f"{rel}:{n}: an #{d.group(1)} whose operand is not a literal \"…\" or <…> (a name the "
                           "preprocessor builds)")
                    if f.origin == "overlay":
                        msgs.append(msg + ": write the name it reads")
                    else:
                        self.warn.append(msg + ": the files the run read are checked in its record (cc-read:)")
        pp = os.path.join(self.d, "pp-args.tsv")
        if os.path.isfile(pp):
            for n, line in enumerate(read(pp).split("\n"), start=1):
                # The value as the run resolves it: ${SRC} source_dir, ${ROOT}
                # the project root, every link followed.
                if CT_OUTNAME.search(line) or any(self.is_output(self.real(x)) for x in CT_FORCED.findall(line)):
                    msgs.append(f"{pp}:{n}: the row names a file whose name ends in .print.c or .ins.c, or an "
                                "output of a run (-include, -imacros)")
        for root, dirs, fs in os.walk(self.d):
            for n in sorted(dirs + fs):
                p = os.path.join(root, n)
                if os.path.islink(p) and (self.is_output(os.path.realpath(p)) or CT_OUTNAME.search(os.readlink(p))):
                    msgs.append(f"{p}: a link to an output of a run")
        for msg in msgs:
            self.c14.append(msg)
            self.c15.append(msg)

    # --- C-V15, items 3 and 4: the files of the overlay
    def check_files(self):
        cv = self.cv
        # FC_BUILTIN, under any underscores, in every file read and every
        # insertion block (the print is read for it too, check_builtins).
        for rel, f in sorted(cv.files.items()):
            for m in CT_FCB.finditer(f.code):
                self.c15.append(f"{rel}:{f.line(m.start())}: the attribute {m.group(0)} (FC_BUILTIN): Frama-C "
                                "generates the missing clauses of the function without the annot:missing-spec warning")
        for shown, blocks in sorted(cv.ins.values(), key=lambda x: str(x[0])):
            for line, _, anchor, ann in blocks:
                if CT_FCB.search(anchor + "\n" + ann):
                    self.c15.append(f"{shown}:{line}: an insertion block holds the attribute FC_BUILTIN")
        decl = {}
        for rel, f in sorted(cv.files.items()):
            if f.origin == "overlay":
                for name in ct_declared(f, defs=False):
                    decl.setdefault(name, rel)
        names = set(decl) - set(cv.macros)
        sd = cv.c.toe().get("source_dir")
        if names and cv.sdir is None:
            self.c15.append((f"source_dir {sd} is not a directory" if isinstance(sd, str) and sd else
                             "toe.json names no source_dir")
                            + f": the functions the overlay declares ({', '.join(sorted(names)[:3])}"
                            + (", …" if len(names) > 3 else "") + ") cannot be checked against the sources")
        have = ct_source_declares(cv.sdir, names) if cv.sdir else names
        for name in sorted(names - have):
            self.c15.append(f"{decl[name]}: declares the function {name}, which no file of source_dir declares or "
                            "defines: a prototype the overlay invents gives a callee a type the build never checked")
        for rel, f in sorted(cv.files.items()):
            for a, b, body in f.annots:
                if f.depth_at(a) != 0 or re.match(r"\s*ghost\b", body):
                    continue
                clauses = cv_clauses(body)
                if not any(w in CV_CONTRACT for w, _, _, _ in clauses):
                    continue
                ids = self.cites(body)
                where = f"{rel}:{f.line(a)}"
                kinds = {self.kind.get(x) for x in ids}
                if kinds & {"compiler", "stub"}:
                    miss = [w for w in ("assigns", "exits", "terminates") if w not in ct_default_words(body)]
                    if miss:
                        self.c15.append(f"{where}: a function contract that cites a stub or compiler row and has no "
                                        f"explicit {', '.join(miss)} in its default behaviour: Frama-C generates it")
                    nofrom = [t for w, t, _, _ in clauses if w == "assigns" and "\\from" not in t
                              and not re.fullmatch(r"assigns\s*\\nothing\s*;?", ct_norm(t))]
                    if nofrom:
                        self.c15.append(f"{where}: a function contract that cites a stub or compiler row has an "
                                        f"assigns with no \\from (Frama-C generates the dependencies): "
                                        f"{ct_norm(nofrom[0])[:60]}")
                name = ct_decl_name(f, b)
                if name and name.startswith("__builtin_"):
                    for x in ids:
                        if self.kind.get(x) != "compiler":
                            self.c15.append(f"{where}: the contract of {name} cites {x}, which is "
                                            + (f"of kind {self.kind[x]}" if x in self.kind else "no row of tcb.tsv")
                                            + ", not of kind compiler")

    def run(self):
        rows = [r for r in self.cat if r["unit"] != "-" and r["status"] in ("PROVEN", "CONFORMS")]
        self.check_rows(rows)
        self.check_files()
        self.check_reach()
        return self


# --------------------------------------------------------------------------
# C-V13: an allocation is trusted only through an allocator row
# (design/wp-allocation-freshness.md §3.4; overlay-ledgers.md, *Fresh
# allocations*). Read with --model. Parts 2 to 5 are read in the print of
# each banked run, `<log>.print.c` verified by the print-sha256 of the
# cc-out: line of its last record (Callees.run_outputs, the reading of C-V15
# rule 5): what Frama-C elaborated after the preprocessing (a macro in an
# annotation expanded), ghost code (an annotation nested in a ghost) and the
# insertions included, every contract of a function merged on its one
# declaration. A banked log (PROVEN or CONFORMS, a unit) with no verified
# print fails the rule. The print holds no comment: a `// tcb:` citation is
# read in the source text (the reader of C-V10: the overlay's files, the
# text the patches leave, the pristine files read, the verified
# `<log>.ins.c`, the insertion blocks; never probes/) and bound to the print
# by the allocator's name (part 2) and by the function and the label of an
# instance (part 5); what cannot be bound fails. The same source text is
# read for parts 2 to 5 as an early warning (WARN), before any run. Part 6
# reads the WP report of the last record of the log, bound by the
# wp-json-sha256 of its cc-out: line. Every part is FAIL, except part 3
# outside the contradictory pair: WARN, FAIL with --callees (the migration
# of design/step3-decisions.md Q6). This block, and the C-V12 block after
# it, are this specification's only code.

# The fixed `Statement` of an allocator row (§3.2), white space normalised.
AL_TAIL = ("The call returns: it terminates and does not exit the program. At each use, the caller shows WP that "
           "one named pointer is valid just before the call; WP 34.0 cannot tell a released heap block from a live "
           "one, so the caller also assumes that this pointer does not point into a block released before the call.")
AL_STATEMENT = re.compile(
    r"(?P<fn>[A-Za-z_]\w*)\((?P<params>[^()]*)\) returns either a null pointer or a pointer to a new block of at "
    r"least (?P<size>\S(?:.*?\S)?) bytes(?:, or, when (?P<zsize>\S(?:.*?\S)?) is 0, a non-null pointer that must "
    r"not be dereferenced)?, which is another block than every block that is live when the call is made\."
    r"(?P<zeroed> The block is zeroed\.)? " + re.escape(AL_TAIL))
AL_ID = re.compile(r"AL([1-9]\d*)")
AL_GHOST = re.compile(r"o_AL([1-9]\d*)_([1-9]\d*)")
AL_LABEL = re.compile(r"admit\s+fresh_AL([1-9]\d*)_([1-9]\d*)\s*:")
AL_NAMES = re.compile(r"(?:live|fresh)_AL[0-9]")
AL_FRESH_WORDS = ("\\separated", "\\fresh", "\\allocable", "\\freeable", "\\dangling")
AL_QUALS = frozenset("const volatile restrict __restrict __restrict__ extern static inline __inline __inline__ "
                     "register".split())
# Words before a parenthesis group that are not the declared name.
AL_NOTNAME = frozenset(CV_ATTR) | frozenset("__typeof__ __typeof typeof __asm__ __asm asm _Alignas alignas "
                                            "__extension__ _Atomic".split())
# The logic symbols Frama-C prints (-unicode, its default) and their ASCII
# spelling: the print is read in the spelling of the source. The table is
# the whole of what the printer of Frama-C 32.1 emits: every `Unicode.pp_*`
# that kernel_services/ast_printing/cil_printer.ml and logic_print.ml call
# (pp_le, pp_ge, pp_eq, pp_neq, pp_and, pp_or, pp_xor, pp_implies, pp_iff,
# pp_not, pp_in_acsl, pp_forall, pp_exists, pp_boolean, pp_integer,
# pp_real, pp_pi), with the code points of libraries/utils/utf8_logic.ml
# and the ASCII of libraries/utils/unicode.ml. A word is padded with
# spaces, so that it never joins a neighbour. Any other character left in
# an annotation of a print fails C-V13 in an overlay with an allocator row
# or a freshness fact (read_print).
AL_UNICODE = {"\u2264": "<=", "\u2265": ">=", "\u2261": "==", "\u2262": "!=", "\u2227": "&&", "\u2228": "||",
              "\u22bb": "^^", "\u21d2": "==>", "\u21d4": "<==>", "\u00ac": "!", "\u2208": " \\in ",
              "\u2200": " \\forall ", "\u2203": " \\exists ", "\U0001d539": " boolean ", "\u2124": " integer ",
              "\u211d": " real ", "\u03c0": " \\pi "}
# The property of a check in the WP report: the spelling of Frama-C 32.1,
# `<function>_check_<label>` (measured); SDK test 15 pins the one of 34.0,
# and the change that lifts the reserve of the kind (C-V12) sets it here.
AL_PROPERTY = "{function}_check_{label}"
# The functions of Frama-C's libc whose contract holds \fresh: derived from
# share/libc/ of Frama-C 34.0 with the patch set of tools/frama-c-patches/
# (patch 0014 moves strndup's), at the line of the \fresh; a Frama-C
# upgrade derives it again (`grep -rn '\\fresh' share/libc`, the
# sub-directories included). The print
# does not hold these contracts (it prints `#include "<header>"`), and WP
# 34.0 translates neither \fresh nor `allocates` (a call to one assigns
# everything; read in its source, §3.4): C-V13 lists each call a print
# shows (INFO), the data of the check an allocation model of WP will need.
AL_LIBC_FRESH = {
    "aligned_alloc": "stdlib.h:555", "calloc": "stdlib.h:589", "malloc": "stdlib.h:613",
    "realloc": "stdlib.h:655", "reallocarray": "stdlib.h:696", "posix_memalign": "stdlib.h:1020",
    "realpath": "stdlib.h:1110", "strdup": "string.h:588", "strndup": "string.h:614",
    "wcsdup": "wchar.h:269", "alloca": "alloca.h:27", "getaddrinfo": "netdb.h:169",
}


def al_ascii(text):
    for u, a in AL_UNICODE.items():
        text = text.replace(u, a)
    return text


def al_ws(s):
    return " ".join(s.split())


def al_nospace(s):
    return re.sub(r"\s+", "", s)


def al_uncomment(body):
    """An annotation's text without its `//` comments and its `@` margins."""
    body = "\n".join(re.sub(r"^\s*@", " ", l) for l in body.split("\n"))
    return re.sub(r"//[^\n]*", " ", body)


def al_group(t, i):
    """The offset after the parenthesis group that opens at t[i] == '(', or None."""
    d = 0
    for j in range(i, len(t)):
        d += t[j] == "("
        d -= t[j] == ")"
        if d == 0:
            return j + 1
    return None


def al_strip(s):
    """`s` without the parentheses around the whole of it."""
    while s.startswith("(") and al_group(s, 0) == len(s):
        s = s[1:-1]
    return s


def al_last_arg(t):
    """The last argument of an argument text (split at the commas outside
    parentheses), white space stripped."""
    d, k = 0, 0
    for j, ch in enumerate(t):
        d += ch in "([{"
        d -= ch in ")]}"
        if ch == "," and d == 0:
            k = j + 1
    return t[k:].strip()


def al_labelled(t):
    """[(start, end)] of the groups of a clause read in another state than
    the post-state: `\\old(…)`, `\\at(…, L)` and the argument of a
    `\\valid{L}` or `\\valid_read{L}`, for a label L other than Here and Post."""
    out = []
    for m in re.finditer(r"\\old\s*\(|\\at\s*\(|\\valid(?:_read)?\s*\{([^}]*)\}\s*\(", t):
        e = al_group(t, m.end() - 1)
        e = e if e is not None else len(t)
        if m.group(0).startswith("\\at"):
            if al_last_arg(t[m.end():e - 1]) in ("Here", "Post"):
                continue
        elif m.group(1) is not None and m.group(1).strip() in ("Here", "Post"):
            continue
        out.append((m.start(), e))
    return out


def al_under_label(t):
    """A `\\valid` or `\\valid_read` read in another state (al_labelled)."""
    for a, b in al_labelled(t):
        if re.search(r"\\valid(?:_read)?\b", t[a:b]):
            return True
    return False


def al_pair(t):
    """A clause that holds `\\result` and a `\\valid` or `\\valid_read` read
    in the post-state: with a freshness clause of the same contract, the
    contradictory pair of §1.3 (`\\let r = \\result; \\valid(r + …)` and
    `\\at(\\valid(\\result + …), Post)` included)."""
    if "\\result" not in t:
        return False
    spans = al_labelled(t)
    return any(not any(a <= m.start() < b for a, b in spans) for m in re.finditer(r"\\valid(?:_read)?\b", t))


def al_freshness(t):
    """The freshness construct a clause holds (§3.4 parts 3 and 4), or None:
    a word of AL_FRESH_WORDS, any `\\base_addr` (`!=`, `!(… == …)`,
    `… == … ==> \\false`, and every other spelling of a comparison of
    bases), or a validity read in another state."""
    for w in AL_FRESH_WORDS:
        if re.search(re.escape(w) + r"(?![A-Za-z0-9_])", t):
            return w
    if re.search(r"\\base_addr(?![A-Za-z0-9_])", t):
        return "\\base_addr"
    if al_under_label(t):
        return "\\valid or \\valid_read under \\old, \\at or a label"
    return None


def al_decl(f, off):
    """(name, the text before the name, the parameter text, the character
    that ends the declaration: `;` `,` or `{`, the declaration's text) of
    the declaration that starts after offset `off` of the CvFile `f`; the
    name is None when it cannot be read (the declaration is then read as a
    prototype). None when no declaration ends there."""
    c, n = f.code, len(f.code)
    i = off
    while i < n and c[i].isspace():
        i += 1
    depth, j = 0, i
    while j < n:
        ch = c[j]
        if ch in "([":
            depth += 1
        elif ch in ")]":
            depth -= 1
        elif depth == 0 and ch in ";{,}":
            break
        j += 1
    if j >= n or c[j] == "}":
        return None
    seg, end = c[i:j], c[j]
    k = 0
    while k < len(seg):
        if seg[k] != "(":
            k += 1
            continue
        e = al_group(seg, k)
        if e is None:
            break
        w = re.search(r"([A-Za-z_]\w*)\s*$", seg[:k])
        if w and w.group(1) not in AL_NOTNAME and w.group(1) not in CT_KEYWORDS:
            return w.group(1), ct_strip_attrs(seg[:w.start(1)]), seg[k + 1:e - 1], end, seg
        if not w:
            # `T *(name)(params)`: a parenthesised name.
            inner = re.fullmatch(r"\s*([A-Za-z_]\w*)\s*", seg[k + 1:e - 1])
            nx = re.match(r"\s*\(", seg[e:])
            if inner and nx and inner.group(1) not in AL_NOTNAME:
                e2 = al_group(seg, e + nx.end() - 1)
                if e2 is not None:
                    return inner.group(1), ct_strip_attrs(seg[:k]), seg[e + nx.end():e2 - 1], end, seg
        k = e
    return None, seg, "", end, seg


def al_type_words(head):
    """(the words of a declaration's type without qualifiers and storage
    classes, the number of `*`)."""
    return [w for w in CV_WORD.findall(head) if w not in AL_QUALS], head.count("*")


def al_params(text):
    """The names of the parameters of a parameter list ([] for `void`), or
    None when one cannot be read."""
    t = ct_strip_attrs(text).strip()
    if t in ("", "void"):
        return []
    out, depth, cur = [], 0, ""
    for ch in t + ",":
        if ch == "," and depth == 0:
            words = CV_WORD.findall(re.sub(r"\[[^\]]*\]", " ", cur))
            if not words or "..." in cur:
                return None
            out.append(words[-1])
            cur = ""
            continue
        depth += ch in "(["
        depth -= ch in ")]"
        cur += ch
    return out


AL_TOKEN = re.compile(r"\s*(?:(?P<num>0[xX][0-9a-fA-F]+|[0-9]+)[uUlL]*(?![\w.])|(?P<id>[A-Za-z_]\w*)"
                      r"|(?P<op><<|>>|[-+*/%?:()]))")


def al_expr(text):
    """The normal form of an expression of the size of an allocator row or of
    a bound of its contract, read with the precedence of C: `?:`, then
    `<<` `>>`, then `+` `-`, then `*` `/` `%`, then unary `-` `+`, over
    parenthesised expressions, `sizeof(T)` (T words and `*`), identifiers and
    integer constants; None when the text is not such an expression (the
    caller fails). The normal form is a tree: the parentheses, the white
    space, a unary `+` and the suffix of a constant are dropped, a constant
    is its value, `sizeof(T)` is T's words without qualifiers and its `*`;
    nothing else is rewritten (no reordering, no arithmetic)."""
    toks, i = [], 0
    while True:
        while i < len(text) and text[i].isspace():
            i += 1
        if i == len(text):
            break
        m = AL_TOKEN.match(text, i)
        if not m:
            return None
        if m.group("id") == "sizeof":
            j = m.end()
            while j < len(text) and text[j].isspace():
                j += 1
            e = al_group(text, j) if text[j:j + 1] == "(" else None
            inner = text[j + 1:e - 1] if e else ""
            if not e or not re.fullmatch(r"\s*[A-Za-z_]\w*(?:\s+[A-Za-z_]\w*)*(?:\s*\*)*\s*", inner):
                return None
            words, stars = al_type_words(inner)
            if not words:
                return None
            toks.append(("sizeof", " ".join(words) + "*" * stars))
            i = e
            continue
        if m.group("num"):
            # As C reads it: 0x hexadecimal, a leading 0 octal (010 is 8;
            # 08 is no constant), else decimal.
            n = m.group("num")
            if re.fullmatch(r"0[xX][0-9a-fA-F]+", n):
                toks.append(("int", int(n, 16)))
            elif n.startswith("0") and len(n) > 1:
                if not re.fullmatch(r"0[0-7]+", n):
                    return None
                toks.append(("int", int(n, 8)))
            else:
                toks.append(("int", int(n, 10)))
        elif m.group("id"):
            toks.append(("id", m.group("id")))
        else:
            toks.append(("op", m.group("op")))
        i = m.end()
    pos = [0]

    def peek():
        return toks[pos[0]] if pos[0] < len(toks) else ("end", None)

    def take(*ops):
        t = peek()
        if t[0] == "op" and t[1] in ops:
            pos[0] += 1
            return t[1]
        return None

    def cond():
        c = binary(0)
        if c is None or not take("?"):
            return c
        a = cond()
        if a is None or not take(":"):
            return None
        b = cond()
        return None if b is None else ("?:", c, a, b)

    levels = (("<<", ">>"), ("+", "-"), ("*", "/", "%"))

    def binary(n):
        if n == len(levels):
            return unary()
        left = binary(n + 1)
        while left is not None:
            op = take(*levels[n])
            if not op:
                break
            right = binary(n + 1)
            left = None if right is None else (op, left, right)
        return left

    def unary():
        op = take("-", "+")
        if op:
            x = unary()
            return None if x is None else (x if op == "+" else ("neg", x))
        t = peek()
        if t[0] in ("int", "id", "sizeof"):
            pos[0] += 1
            return t
        if take("("):
            x = cond()
            return x if x is not None and take(")") else None
        return None

    try:
        tree = cond()
    except RecursionError:
        return None  # nesting too deep to read: not an expression the rule reads
    return tree if tree is not None and pos[0] == len(toks) else None


def al_cells(size, pointee):
    """The cell count, in cells of the type `pointee`, of the size expression
    of a row (al_expr trees): `sizeof(<pointee>)` is one cell,
    `<cells> * sizeof(<pointee>)` and `sizeof(<pointee>) * <cells>` are
    <cells>, the product at the top of the expression; None otherwise."""
    e, p = al_expr(size), ("sizeof", pointee)
    if e is None:
        return None
    if e == p:
        return ("int", 1)
    if e[0] == "*" and e[2] == p:
        return e[1]
    if e[0] == "*" and e[1] == p:
        return e[2]
    return None


def al_less_one(bound):
    """X of a range bound `X - 1` (al_expr trees), or None."""
    e = al_expr(bound)
    return e[1] if e is not None and e[0] == "-" and e[2] == ("int", 1) else None


def al_merge_assigns(cl):
    """The clauses of a printed contract with each `assigns X;` directly
    followed by `assigns X \\from Y;` read as one clause (Frama-C prints an
    assigns clause with a \\from as the two)."""
    out = []
    for c in cl:
        if out and c[0] == "assigns" and out[-1][0] == "assigns":
            prev, m = al_nospace(out[-1][1]), re.match(r"assigns\s+(.+?)\s*\\from\b", c[1])
            if m and prev == al_nospace("assigns " + m.group(1)):
                out[-1] = c
                continue
        out.append(c)
    return out


def al_functions(f):
    """[(name, start, body start `{`, end)] of the function definitions of a
    CvFile at brace depth 0 (a K&R definition is not read)."""
    out, c = [], f.code
    for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\(", c):
        if m.group(1) in CT_KEYWORDS or m.group(1) in CV_ATTR or f.depth_at(m.start()) != 0:
            continue
        k = f.close(m.end(), "(", ")")
        if k is None:
            continue
        j = f.skip_attrs(k)
        if j < len(c) and c[j] == "{":
            e = f.close(j + 1, "{", "}")
            if e is not None:
                out.append((m.group(1), m.start(), j, e))
    return out


def al_address_taken(text, x, cast=False):
    """`&x` as a unary operator in `text` (comments and strings blanked).
    With `cast`, a `&x` after `)` is read as taken too (`(T **)&x`; rule 5
    reads it so, rule 7 does not)."""
    for m in re.finditer(r"&\s*%s(?![A-Za-z0-9_])" % re.escape(x), text):
        i = m.start()
        if i and text[i - 1] == "&":
            continue
        j = i - 1
        while j >= 0 and text[j].isspace():
            j -= 1
        if j >= 0 and (text[j].isalnum() or text[j] in "_)]"):
            if cast and text[j] == ")":
                return True
            w = re.search(r"[A-Za-z_]\w*$", text[:j + 1])
            if not (w and w.group(0) in ("return", "sizeof", "case")):
                continue
        return True
    return False


def al_declares(text, x):
    """A declaration of `x` in a function's text (a parameter or a local),
    read wide: a type word or a `*` before `x`, then `=`, `;`, `,`, `[` or
    `)`."""
    for m in re.finditer(r"([A-Za-z_]\w*|\*)\s*\b%s\s*(?=[=;,\[)])" % re.escape(x), text):
        if m.group(1) == "*" or m.group(1) not in CT_KEYWORDS | {"return", "case", "goto", "else"}:
            return True
    return False


def al_call_stmt(stmt):
    """(L, the called name, None) of a call statement `L = f(args);`,
    `T *L = f(args);` or `L = (T *)f(args);`, or (None, None, why)."""
    s = al_ws(stmt)
    if not s.endswith(";") or s.count(";") != 1 or re.search(r"[{}#]", s):
        return None, None, "is not one statement"
    s = s[:-1].strip()
    m = re.search(r"(?<![=!<>+\-*/%&|^])=(?!=)", s)
    if not m:
        return None, None, "is not an assignment of the call's result (`L = f(args);`)"
    lhs, rhs = s[:m.start()].strip(), s[m.end():].strip()
    if ":" in lhs:
        return None, None, "holds a label"
    c = re.match(r"\(\s*[A-Za-z_][\w\s]*\*[\s\*]*\)\s*", rhs)
    if c:
        rhs = rhs[c.end():]
    n = re.match(r"([A-Za-z_]\w*)\s*\(", rhs)
    if not n or al_group(rhs, n.end() - 1) != len(rhs):
        return None, None, "does not have the call as its whole right-hand side"
    d = re.fullmatch(r"(?:[A-Za-z_]\w*\s+)*[A-Za-z_]\w*\s*\*[\s\*]*(?:(?:const|volatile|restrict)\s+)*([A-Za-z_]\w*)", lhs)
    if d and not re.match(r"\*", lhs):
        return d.group(1), n.group(1), None
    if re.search(r"\w\s+\w", lhs):
        return None, None, "declares a variable that is not a pointer"
    return al_nospace(lhs), n.group(1), None


def al_last_run(text):
    """(the frama-c-run: argv of the last record of a log, its cc-out:
    fields) — ([], None) and (argv, None) when they cannot be read."""
    argv, out = None, None
    for line in text.split("\n"):
        if line.startswith("frama-c-run: "):
            try:
                a = json.loads(line[len("frama-c-run: "):])
            except ValueError:
                a = None
            argv, out = (a if isinstance(a, list) and all(isinstance(x, str) for x in a) else []), None
        elif line.startswith("cc-out: ") and argv is not None and out is None:
            out = dict(w.split("=", 1) for w in line.split()[1:] if "=" in w)
    return argv or [], out


class AllocTrust:
    """C-V13 of an overlay; `cv` is the Callees reading of it (with --model)."""

    EARLY = "early, in the source text (the print of the run decides): "

    def __init__(self, d, cat, tcb, ver, cv, callees):
        self.d, self.cat, self.ver, self.cv, self.callees = d, cat, ver, cv, callees
        self.kind = {r["id"]: r["kind"] for r in tcb}
        self.alloc = {r["id"]: r for r in tcb if r["kind"] == "allocator"}
        self.fail, self.warn, self.info = [], [], []
        self.fns = {}           # allocator function -> row id
        self.rowfn = {}         # row id -> (fn, params, size, zeroed)
        self.seen = {}          # (file, function, start) -> {(k, i)} of its windows
        self.printing = False   # parts 2 to 5 read a print (FAIL) or the source text (WARN)
        self.src_inst = {}      # (function, k, i) -> where: a source admit that cites AL<k>, bound by its label
        self.pr_all = {}        # (function, k, i) -> where: an admit fresh_AL<k>_<i> of a print
        self.pr_ok = {}         # (function, k, i) -> where: its window passed
        self.pr_defs = set()    # the functions a print defines
        self.undecided = False  # a recipe log of a banked row has no verified print

    def bad(self, msg):
        """A finding of parts 2 to 5: FAIL in a print, WARN in the source."""
        if self.printing:
            self.fail.append(msg)
        else:
            self.warn.append(self.EARLY + msg)

    def strict(self, msg):
        """A finding of the source text that a verified print may decide (a
        contradictory pair of part 3, an admit of part 4 that states a
        freshness fact): FAIL in a print, and in the source when a recipe log
        of a banked row has no verified print (self.undecided: the source
        text is then the only reading of that run); else WARN, early."""
        if self.printing or self.undecided:
            self.fail.append(msg)
        else:
            self.warn.append(self.EARLY + msg)

    def blank(self, s):
        """Nothing between two annotations: white space, and in a print the
        `;` Frama-C prints after a code annotation."""
        return not (s.replace(";", " ") if self.printing else s).strip()

    def files(self):
        """[(rel, CvFile)] of the files read, without probes/."""
        return [(rel, f) for rel, f in sorted(self.cv.files.items())
                if not (f.origin == "overlay" and rel.split(os.sep)[0] == "probes")]

    # --- the rows (part 1)
    def check_rows(self):
        keys = self.cv.keys
        for i, r in sorted(self.alloc.items()):
            if not AL_ID.fullmatch(i):
                self.fail.append(f"tcb {i}: a row of kind allocator has the id AL<k>")
                continue
            m = AL_STATEMENT.fullmatch(al_ws(r["statement"]))
            if not m:
                self.fail.append(f"tcb {i}: the statement is not the fixed form of an allocator row "
                                 "(design/wp-allocation-freshness.md §3.2; obligation-kinds.md, *A fresh allocation*)")
                continue
            if al_expr(m.group("size")) is None:
                self.fail.append(f"tcb {i}: the size expression {m.group('size')} is not one the rule reads (an "
                                 "expression of C over +, -, *, /, %, <<, >>, ?:, parentheses, sizeof(T), names and "
                                 "integer constants)")
                continue
            if m.group("zsize") is not None and al_expr(m.group("zsize")) != al_expr(m.group("size")):
                self.fail.append(f"tcb {i}: the zero-size form names {m.group('zsize')}, not the size expression "
                                 f"{m.group('size')}")
            params = [p.strip() for p in m.group("params").split(",")] if m.group("params").strip() else []
            if not all(re.fullmatch(r"[A-Za-z_]\w*", p) for p in params) or len(set(params)) != len(params):
                self.fail.append(f"tcb {i}: the parameters ({m.group('params')}) are not distinct names")
                continue
            fn = m.group("fn")
            if fn in self.fns:
                self.fail.append(f"tcb {i}: {fn} is the function of {self.fns[fn]} too: one row per allocator")
                continue
            self.fns[fn] = i
            self.rowfn[i] = (fn, params, m.group("size"), bool(m.group("zeroed")))
            if keys is None:
                self.fail.append(f"tcb {i}: the outline {self.cv.c.outline} cannot be read: whether {fn} is an "
                                 "outline key cannot be checked")
            elif fn in keys:
                self.fail.append(f"tcb {i}: {fn} is an outline key: an allocator of the scope is not covered "
                                 "(its body is proved against its model contract)")

    # --- the function contracts (parts 2 and 3)
    def contracts(self, files):
        """[(where, body, clauses, name, head, params, end, text)] of the
        function contracts at brace depth 0 followed by a declaration (its
        name None when it cannot be read)."""
        out = []
        for rel, f in files:
            for a, b, body in f.annots:
                if f.depth_at(a) != 0 or re.match(r"\s*ghost\b", body):
                    continue
                cl = cv_clauses(body)
                if not any(w in CV_CONTRACT for w, _, _, _ in cl):
                    continue
                if self.printing:
                    cl = al_merge_assigns(cl)
                dcl = al_decl(f, b) or (None, "", "", ";", "")
                out.append((f"{rel}:{f.line(a)}", body, cl) + dcl)
        return out

    def check_contracts(self, files):
        """Parts 2 and 3 on the contracts of `files`; {allocator: the number
        of contracts read on a prototype of it}."""
        keys = self.cv.keys or set()
        seen = {fn: 0 for fn in self.fns}
        defined = {rel: {name for name, _, _, _ in al_functions(f)} for rel, f in files}
        for where, body, cl, name, head, ptext, end, seg in self.contracts(files):
            if name in self.fns:
                if end == "{":
                    self.bad(f"{where}: a contract on a definition of {name}, the allocator of {self.fns[name]}: "
                             "its contract is on a prototype")
                    continue
                seen[name] += 1
                self.check_part2(where, body, cl, name, head, ptext)
                continue
            hit = sorted(fn for fn in self.fns if fn in cv_words(seg))
            if hit:
                self.bad(f"{where}: a contract on a declaration that names {hit[0]}, the allocator of "
                         f"{self.fns[hit[0]]}, and that is not read as a prototype of it ({al_ws(seg)[:60]}): "
                         "Frama-C merges every contract of a function")
            cited = sorted({x for _, _, ids, _ in cl for x in ids if self.kind.get(x) == "allocator"})
            if cited and not self.printing:
                self.fail.append(f"{where}: a contract that cites {cited[0]}, a row of kind allocator, is not read "
                                 f"as a contract on a prototype of {self.rowfn.get(cited[0], ('its function',))[0]}"
                                 + (f" (the declaration names {name})" if name else
                                    " (the declaration cannot be read)"))
            same = name in defined.get(where.rsplit(":", 1)[0], ())
            if name is not None and name in keys and (self.printing or not self.undecided) and (
                    end == "{" or same):
                # The contract of an outline key, on its definition, or on
                # a declaration in the print that defines it (preprocessed:
                # the definition is real; Frama-C merges the two and the
                # body is proved against it); in the source text, the same
                # for the early WARN. With no verified print to decide
                # (undecided) nothing is skipped: whether a contract is on
                # a definition is decided by the preprocessor (a `{` under
                # #if 0, a macro that ends the declaration with `;`), which
                # the source text does not run.
                continue
            self.check_part3(where, cl, name)
        return seen

    def check_part3(self, where, cl, name):
        # `ensures`, and the qualified `admit ensures` and `check ensures`.
        ens = [t for w, t, _, _ in cl
               if w == "ensures" or (w in ("admit", "check") and re.match(r"(?:admit|check)\s+ensures\b", t))]
        pair = any(al_pair(t) for t in ens)
        for t in ens:
            if "\\result" not in t:
                continue
            what = al_freshness(t)
            if what is None:
                continue
            of = f"of {name}" if name else "on a declaration that cannot be read"
            msg = (f"{where}: an ensures of the contract {of}, which is not the contract of an outline key on "
                   f"its definition or in the print that defines it, states a freshness fact for \\result "
                   f"({what}): {al_ws(t)[:80]}")
            if pair:
                msg += ("; with a \\valid of \\result in the same contract the two are expected to be "
                        "contradictory (§1.3)")
                self.strict(msg)
            else:
                msg += "; an allocation is trusted through an allocator row and an instance at the call site"
                if self.printing and self.callees:
                    self.fail.append(msg)
                elif self.printing:
                    self.warn.append(msg)
                else:
                    self.bad(msg)

    def check_part2(self, where, body, cl, name, head, ptext):
        i = self.fns[name]
        fn, params, size, zeroed = self.rowfn[i]
        bad = self.bad
        raw = al_uncomment(body)
        if re.search(r"(?<![\\\w])(?:behavior|assumes|complete|disjoint)\b", raw) or \
                re.search(r"(?<![\\\w])for\s+\w+(?:\s*,\s*\w+)*\s*:", raw):
            bad(f"{where}: the contract of {name} holds a behaviour: an allocator's contract has the clauses of "
                "its default behaviour only")
        words, stars = al_type_words(head)
        voidp = words == ["void"] and stars == 1
        pointee = " ".join(words) + "*" * (stars - 1)
        if not stars:
            bad(f"{where}: {name} does not return a pointer")
        have = al_params(ptext)
        if have is None or have != params:
            bad(f"{where}: the parameters of the prototype of {name} ({al_ws(ptext)}) are not those of "
                f"{i} ({', '.join(params)})")
        counts = {}
        for w, t, ids, _ in cl:
            t = al_ws(t)
            if not self.printing and ids != [i]:
                # The citation is read in the source only: FAIL here.
                self.fail.append(f"{where}: the clause `{t[:60]}` of the contract of {name} cites "
                                 + (", ".join(ids) if ids else "no row") + f", not {i} alone")
            # Frama-C prints a formal of an ensures as \old(p); a formal
            # in a postcondition is its value at the call, so \old(p) is p.
            for p in params:
                t = re.sub(r"\\old\s*\(\s*%s\s*\)" % re.escape(p), p, t)
            form = self.clause_form(w, t, params, size, zeroed, voidp, pointee)
            if form is None:
                bad(f"{where}: the clause `{t[:80]}` is not one an allocator's contract may hold "
                    "(design/wp-allocation-freshness.md §3.2; a typed clause counts the cells of the row's size "
                    f"{al_ws(size)} in {pointee or 'the pointed type'})")
                continue
            counts[form] = counts.get(form, 0) + 1
        for form in ("assigns", "exits", "terminates"):
            if form not in counts:
                bad(f"{where}: the contract of {name} has no explicit "
                    + {"assigns": f"assigns \\result \\from {', '.join(params) or chr(92) + 'nothing'}",
                       "exits": "exits \\false", "terminates": "terminates \\true"}[form]
                    + ": Frama-C would generate it")
        for form, n in sorted(counts.items()):
            if n > 1:
                bad(f"{where}: the contract of {name} holds {n} clauses of the form {form}")

    @staticmethod
    def clause_form(w, t, params, size, zeroed, voidp, pointee):
        """The form of §3.2 a clause of an allocator's contract has, or None.
        A typed clause counts exactly the cells of the row's size in the
        pointed type (al_cells); the `char` view counts its bytes. The size,
        the cell count and each bound are read by al_expr (the precedence of
        C) and compared as its trees; a text al_expr does not read is no
        form."""
        sz = al_expr(size)
        if w == "assigns":
            if re.fullmatch(r"assigns \\nothing", t):
                return "assigns"
            m = re.fullmatch(r"assigns \\result \\from (.+)", t)
            if m:
                frm = [x.strip() for x in m.group(1).split(",")]
                if (frm == ["\\nothing"] and not params) or (sorted(frm) == sorted(params) and params
                                                            and len(set(frm)) == len(frm)):
                    return "assigns"
            return None
        if w == "exits":
            return "exits" if re.fullmatch(r"exits \\false", t) else None
        if w == "terminates":
            return "terminates" if re.fullmatch(r"terminates \\true", t) else None
        if w != "ensures" or sz is None:
            return None
        cells = None if voidp else al_cells(size, pointee)
        g = r"\s*\\result\s*==\s*\\null\s*\|\|\s*"
        m = re.fullmatch(r"ensures" + g + r"\\valid\s*\(\s*\\result\s*\+\s*\(\s*0\s*\.\.(.+)\)\s*\)", t)
        if m and cells is not None and al_less_one(m.group(1)) == cells:
            return "valid"
        m = re.fullmatch(r"ensures" + g + r"\\valid\s*\(\s*\(\s*char\s*\*\s*\)\s*\\result\s*\+\s*\(\s*0\s*\.\.(.+)\)"
                         r"\s*\)", t)
        if m and voidp and al_less_one(m.group(1)) == sz:
            return "valid"
        m = re.fullmatch(r"ensures(?:" + g + r")?\s*(\(?)\s*\\forall\s+integer\s+([A-Za-z_]\w*)\s*;\s*0\s*<=\s*\2\s*<"
                         r"(.+?)==>(.+)==\s*0\s*(\)?)", t)
        if m and zeroed and bool(m.group(1)) == bool(m.group(5)):
            v, n, cell = m.group(2), al_expr(m.group(3)), al_nospace(m.group(4))
            if cell in (f"((char*)\\result)[{v}]", f"*((char*)\\result+{v})") and n == sz:
                return "zeroed"
            if cell in (f"\\result[{v}]", f"*(\\result+{v})") and cells is not None and n == cells:
                return "zeroed"
        return None

    # --- the function texts (parts 4 and 5)
    def texts(self):
        """[(label, CvFile, name, start, body, end)] of the function
        definitions of the files read, a function an insertion file names
        replaced by its text in the verified `<log>.ins.c` of a banked row;
        and the insertion blocks no verified `<log>.ins.c` holds
        [(where, function, body)]."""
        cv, secs = self.cv, {}
        for r in self.cat:
            if r["unit"] == "-" or r["status"] not in ("PROVEN", "CONFORMS"):
                continue
            unit = os.path.normpath(r["unit"])
            if unit not in cv.ins:
                continue
            for log in row_logs(r, self.ver)[0]:
                p = cv.insc.get(os.path.normpath(log))
                if p:
                    for fn, t in ct_ins_sections(read(p)).items():
                        secs.setdefault((unit, fn), {}).setdefault(t, p)
        out = []
        for rel, f in self.files():
            unit = next((u for u in cv.ins if rel == u or rel.endswith("/" + u)), None)
            for name, s, j, e in al_functions(f):
                if unit is not None and (unit, name) in secs:
                    continue
                out.append((rel, f, name, s, j, e))
        for (unit, fn), texts in sorted(secs.items()):
            for t, p in sorted(texts.items(), key=lambda x: x[1]):
                f = CvFile(f"{p} ({fn})", t, "insertion")
                for name, s, j, e in al_functions(f):
                    out.append((f.rel, f, name, s, j, e))
        unread = []
        for u, (shown, blocks) in sorted(cv.ins.items()):
            for n, (line, fn, _, ann) in enumerate(blocks, start=1):
                if (u, fn) not in secs:
                    unread.append((f"{shown}:{line} (block {n})", fn, ann[3:-2] if ann.startswith("/*@") else ann))
        return out, unread

    @staticmethod
    def admits(body):
        """[(text, cited ids)] of the admit clauses of an annotation (none
        for a ghost: its nested annotations are read by nested())."""
        if re.match(r"\s*ghost\b", body):
            return []
        return [(al_ws(t), ids) for w, t, ids, _ in cv_clauses(body) if w == "admit"]

    @staticmethod
    def nested(body):
        """The `/@ … @/` annotations a ghost annotation holds."""
        if not re.match(r"\s*ghost\b", body):
            return []
        return re.findall(r"/@(.*?)@/", body, re.S)

    def source_admit(self, where, name, t, ids):
        """An admit of the source text that cites an allocator row or has the
        label of an instance: its citation, read here only, binds it."""
        al = [x for x in ids if self.kind.get(x) == "allocator"]
        m = AL_LABEL.match(t)
        if not al and not m:
            return
        if not m or len(ids) != 1 or not al or f"AL{m.group(1)}" != al[0]:
            self.fail.append(f"{where}: an admit in {name} that "
                             + (f"cites {', '.join(al)}, a row of kind allocator," if al else
                                f"has the label fresh_AL{m.group(1)}_{m.group(2)} of an instance")
                             + " is bound to its row by `admit fresh_AL<k>_<i>:` and the citation of AL<k> alone"
                             + f": {t[:60]}")
            return
        self.src_inst.setdefault((name, m.group(1), m.group(2)), where)

    def check_functions(self, texts, unread, files):
        for where, fn, body in unread:
            for t, ids in self.admits(body):
                self.source_admit(where, fn, t, ids)
                if any(self.kind.get(x) == "allocator" for x in ids) or al_freshness(t):
                    self.strict(f"{where}: an inserted admit that states a freshness fact or cites an allocator "
                             "row, and no verified <log>.ins.c of a banked row holds its function: the window "
                             f"cannot be read: {t[:60]}")
        done = set()
        for rel, f, name, s, j, e in texts:
            if self.printing:
                self.pr_defs.add(name)
            ann = [(a, b, body) for a, b, body in f.annots if j < a < e]
            calls = []
            for fn in self.fns:
                for m in re.finditer(r"\b%s\s*\(" % re.escape(fn), f.code[j:e]):
                    pre = f.code[j:j + m.start()]
                    k = max(pre.rfind(";"), pre.rfind("{"), pre.rfind("}")) + 1
                    lv = re.search(r"([A-Za-z_]\w*)(?:\s*(?:->|\.)\s*[A-Za-z_]\w*|\s*\[[^\]]*\])*\s*"
                                   r"(?<![=!<>])=(?!=)\s*(?:\(\s*[^()]*\)\s*)?$", pre[k:])
                    calls.append((j + m.start(), lv.group(1) if lv else None))
            tried = set()
            for n, (a, b, body) in enumerate(ann):
                where = f"{rel}:{f.line(a)}"
                for nb in self.nested(body):
                    for w2, t2, ids2, _ in cv_clauses(nb):
                        if w2 != "admit":
                            continue
                        t2 = al_ws(t2)
                        if not self.printing:
                            self.source_admit(where, name, t2, ids2)
                        what = al_freshness(t2)
                        if what or AL_LABEL.match(t2) or any(self.kind.get(x) == "allocator" for x in ids2):
                            self.strict(f"{where}: an admit nested in a ghost annotation of {name} "
                                     + (f"states a freshness fact ({what})" if what else "is labelled or cited as "
                                        "an instance")
                                     + f": an instance is a plain annotation in a window of §3.3: {t2[:60]}")
                for t, ids in self.admits(body):
                    if not self.printing:
                        self.source_admit(where, name, t, ids)
                    lab = AL_LABEL.match(t)
                    al = [x for x in ids if self.kind.get(x) == "allocator"]
                    if lab or al:
                        if self.printing and lab:
                            self.pr_all.setdefault((name, lab.group(1), lab.group(2)), where)
                        key = (rel, name, s, self.run_start(f, ann, n))
                        if key not in done:
                            done.add(key)
                            self.check_window(f, rel, name, s, j, e, ann, n, tried)
                        continue
                    what = al_freshness(t)
                    named = [x for o, x in calls if o < a and x and x in cv_words(t)]
                    if what or named:
                        # In the source text the finding rests on the
                        # citation, which only the source holds: FAIL.
                        (self.bad if self.printing else self.fail.append)(
                            f"{where}: an admit in {name} that "
                            + (f"states a freshness fact ({what})" if what else
                               f"names {named[0]}, the result of a call to an allocator before it")
                            + " is an instance, and it "
                            + ("cites " + (", ".join(f"{x} (kind {self.kind.get(x, 'none')})" for x in ids)
                                           if ids else "no row") + ", not a row of kind allocator"
                               if not self.printing else "is not `admit fresh_AL<k>_<i>: …` in a window of §3.3")
                            + f": {t[:60]}")
            # Rule 6: no other annotation of the function names a label of
            # an instance (an `assert x_live_AL1_1` would stand in a report
            # for the check of the instance).
            for n, (a, b, body) in enumerate(ann):
                if n not in tried and AL_NAMES.search(al_uncomment(body)):
                    self.bad(f"{rel}:{f.line(a)}: an annotation of {name} that is not part of an instance names "
                             f"live_AL or fresh_AL, the labels of the checks and admits of instances: "
                             f"{al_ws(al_uncomment(body))[:60]}")
        # An admit citing an allocator row outside any function body.
        for rel, f in files:
            spans = [(j, e) for _, _, j, e in al_functions(f)]
            for a, b, body in f.annots:
                if any(j < a < e for j, e in spans):
                    continue
                items = list(self.admits(body))
                for nb in self.nested(body):
                    items += [(al_ws(t), ids) for w, t, ids, _ in cv_clauses(nb) if w == "admit"]
                for t, ids in items:
                    where = f"{rel}:{f.line(a)}"
                    if any(self.kind.get(x) == "allocator" for x in ids) or AL_LABEL.match(t):
                        self.fail.append(f"{where}: an admit that cites an allocator row or is labelled as an "
                                         f"instance, outside a function body: it is in no window: {t[:60]}")
                    elif al_freshness(t):
                        self.strict(f"{where}: an admit outside a function body states a freshness fact "
                                 f"({al_freshness(t)}) and is not an instance: {t[:60]}")

    def run_start(self, f, ann, n):
        """The index of the first annotation of the cluster of annotation n
        (annotations with nothing between, self.blank)."""
        s = n
        while s > 0 and self.blank(f.lex[ann[s - 1][1]:ann[s][0]]):
            s -= 1
        return s

    def check_window(self, f, rel, name, s0, j, e, ann, n, tried):
        """Rules 1 to 7 of §3.3 for the window whose admit run holds the
        annotation n of the function `name`; the annotations it reads are
        added to `tried`. In a print, an instance that passes is recorded
        (pr_ok)."""
        c0 = self.run_start(f, ann, n)
        at = f"{rel}:{f.line(ann[n][0])}"
        bad = lambda why: self.bad(f"{at}: the instance in {name} {why}")
        # The annotations of the window: the admit run (below) and the
        # cluster directly before the call statement.
        tried.add(n)
        p = c0 - 1
        while p >= 0:
            tried.add(p)
            if p == 0 or not self.blank(f.lex[ann[p - 1][1]:ann[p][0]]):
                break
            p -= 1
        # The admit run: the leading annotations of the cluster that hold
        # admit clauses only, one annotation each.
        admits, k = [], c0
        while k < len(ann) and (k == c0 or self.blank(f.lex[ann[k - 1][1]:ann[k][0]])):
            cl = cv_clauses(ann[k][2]) if not re.match(r"\s*ghost\b", ann[k][2]) else []
            if not cl or any(w != "admit" for w, _, _, _ in cl):
                break
            if re.search(r"(?<![\\\w])(?:for|behavior)\b", al_uncomment(ann[k][2])):
                bad("has an admit with a `for` or `behavior` prefix")
                return
            if len(cl) != 1:
                bad("has several admits in one annotation: Frama-C takes one code annotation per comment")
                return
            admits += [(al_ws(t), ids) for _, t, ids, _ in cl]
            tried.add(k)
            k += 1
        if n >= k:
            bad("has an admit that does not directly follow the call statement (another annotation is before it)")
            return
        # The call statement: the text before the admit run.
        prev = ann[c0 - 1][1] if c0 else j + 1
        gap = f.lex[prev:ann[c0][0]]
        if self.printing:
            gap = re.sub(r"^[\s;]*", "", gap)
        L, called, why = al_call_stmt(gap)
        if why:
            bad(f"follows `{al_ws(gap)[-60:]}`, which {why}: no call statement `L = f(args);` directly before the "
                "admits")
            return
        if called not in self.fns:
            bad(f"follows a call to {called}, which is the function of no allocator row")
            return
        rid = self.fns[called]
        kk = AL_ID.fullmatch(rid).group(1)
        if not self.printing and called in self.cv.macros:
            bad(f"calls {called}, which a file read defines as a macro: the reader does not see the call")
            return
        # The check run and the ghost run before the call: annotations with
        # nothing between, the last one directly before the call; one check
        # per annotation.
        checks, ghosts, p = [], [], c0 - 1
        one = r"check (live_AL\d+_\d+)\s*:\s*\\valid_read\(\s*([A-Za-z_]\w*)\s*\)\s*;"
        while p >= 0:
            body = ann[p][2]
            cl = [] if re.match(r"\s*ghost\b", body) else cv_clauses(body)
            if not cl or any(w != "check" for w, _, _, _ in cl):
                break
            raw = al_ws(al_uncomment(body)) + ";"
            if len(cl) != 1 or re.sub(one, "", raw, count=1).strip(" ;"):
                bad(f"has a check that is not one annotation `check live_AL<k>_<i>: \\valid_read(o_AL<k>_<i>);`: "
                    f"{raw[:60]}")
                return
            checks = re.findall(one, raw) + checks
            p -= 1
            if p >= 0 and not self.blank(f.lex[ann[p][1]:ann[p + 1][0]]):
                p = -1
        while p >= 0 and checks:
            body = ann[p][2]
            if not re.match(r"\s*ghost\b", body):
                break
            g = re.fullmatch(r"(?P<type>[^=;,]+?)\b(?P<name>o_AL\d+_\d+)\s*=\s*(?P<obj>[^;]+);",
                             al_ws(al_uncomment(body).split("ghost", 1)[1]))
            if not g:
                if AL_GHOST.search(body):
                    bad(f"has a ghost that is not one declaration `T *o_AL<k>_<i> = obj;`: "
                        f"{al_ws(al_uncomment(body))[:60]}")
                    return
                break
            ghosts.insert(0, (g.group("type"), g.group("name"), g.group("obj").strip()))
            p -= 1
            if p >= 0 and not self.blank(f.lex[ann[p][1]:ann[p + 1][0]]):
                break
        if not checks:
            bad(f"has no check `live_AL{kk}_<i>` directly before the call statement")
            return
        if not ghosts:
            bad(f"has no ghost `o_AL{kk}_<i>` directly before its checks")
            return
        if not (len(ghosts) == len(checks) == len(admits)):
            bad(f"has {len(ghosts)} ghosts, {len(checks)} checks and {len(admits)} admits: one of each per caller "
                "pointer")
            return
        fbody = f.code[j:e]
        abodies = " ".join(body for a, b, body in ann)
        for (gt, gname, obj), (label, carg), (t, ids) in zip(ghosts, checks, admits):
            gm = AL_GHOST.fullmatch(gname)
            if gm.group(1) != kk:
                bad(f"declares the ghost {gname} for a call to {called}, the function of {rid}")
                return
            gi = gm.group(2)
            if label != f"live_AL{kk}_{gi}" or carg != gname:
                bad(f"has the check {label} on {carg} where the ghost {gname} is (rule 3: the checks follow the "
                    "ghosts, in the same order, each on its ghost)")
                return
            am = re.fullmatch(r"admit (fresh_AL\d+_\d+)\s*:\s*([^()]+?)\s*!=\s*\\null\s*==>\s*\\base_addr\(\s*([^()]+?)\s*\)"
                              r"\s*!=\s*\\base_addr\(\s*([^()]+?)\s*\)", t)
            if not am or am.group(1) != f"fresh_AL{kk}_{gi}":
                if am and AL_GHOST.fullmatch(am.group(4)) and am.group(4) != gname:
                    bad(f"has the admit {am.group(1)} on {am.group(4)} where {gname} is: the admits follow the checks, "
                        "in the same order")
                else:
                    bad(f"has an admit that is not `admit fresh_AL{kk}_{gi}: L != \\null ==> \\base_addr(L) != "
                        f"\\base_addr({gname});`: {t[:80]}")
                return
            if am.group(4) != gname:
                bad(f"has the admit {am.group(1)} on {am.group(4)}, not on the ghost {gname} (rule 3: the admit names "
                    "the ghost, never the caller pointer)")
                return
            if not (al_nospace(am.group(2)) == L == al_nospace(am.group(3))):
                bad(f"has the admit {am.group(1)} on {am.group(2)}, not on {L}, the left-hand side of the call")
                return
            tw, stars = al_type_words(gt)
            if not stars or (tw == ["void"] and stars == 1):
                bad(f"declares {gname} of type {gt.strip()}: a caller pointer is a pointer to an object, not void *")
                return
            if re.search(r"[A-Za-z_]\w*\s*\(|\+\+|--|(?<![=!<>])=(?!=)|,", obj):
                bad(f"initialises {gname} with {obj}, which is not an expression without a call, an assignment "
                    "or a comma")
                return
            o = obj
            while True:
                c = re.match(r"\(\s*[A-Za-z_][\w\s]*\**\s*\)\s*(?=\S)", o)
                if not c or al_group(o, 0) == len(o):
                    break
                o = o[c.end():]
            amp = re.fullmatch(r"\(*\s*&\s*([A-Za-z_]\w*)\s*\)*", o)
            if amp and self.is_local(amp.group(1), f, s0, e) and not al_address_taken(fbody, amp.group(1)):
                bad(f"initialises {gname} with &{amp.group(1)}, a local whose address the C does not take: the ghost "
                    "would move it into memory (rule 7)")
                return
        mx = re.fullmatch(r"([A-Za-z_]\w*)(?:->[A-Za-z_]\w*)?", L)
        if not mx:
            bad(f"stores the result in {L}: L is a variable x or x->m (rule 5)")
            return
        x = mx.group(1)
        if not self.is_local(x, f, s0, e):
            bad(f"stores the result in {L}, and {x} is not declared in {name} as a local or a formal (rule 5)")
            return
        if al_address_taken(fbody, x, cast=True) or al_address_taken(abodies, x, cast=True):
            bad(f"stores the result in {L}, and {name} takes the address of {x} (rule 5)")
            return
        # One index per instance in a function text, so that each check of
        # the report is the check of one instance.
        mine = self.seen.setdefault((rel, name, s0), set())
        for _, gname, _ in ghosts:
            gm = AL_GHOST.fullmatch(gname)
            key = (gm.group(1), gm.group(2))
            if key in mine:
                bad(f"uses {gname} a second time in {name}: each instance has its own index")
                return
            mine.add(key)
        if self.printing:
            for _, gname, _ in ghosts:
                gm = AL_GHOST.fullmatch(gname)
                self.pr_ok.setdefault((name, gm.group(1), gm.group(2)), at)

    @staticmethod
    def is_local(x, f, s, e):
        """`x` is declared in the function's text (a formal or a local)."""
        return al_declares(f.code[s:e], x)

    # --- the prints of the banked runs
    def prints(self):
        """The verified prints of the recipe logs of the banked rows; a FAIL
        line for each such log that has none."""
        cv, out, done = self.cv, set(), set()
        for r in self.cat:
            if r["unit"] == "-" or r["status"] not in ("PROVEN", "CONFORMS"):
                continue
            for log in row_logs(r, self.ver)[0]:
                log = os.path.normpath(log)
                if log in done or not os.path.isfile(log):
                    continue
                done.add(log)
                pr = cv.prints.get(log)
                if pr is None:
                    self.undecided = True
                    msg = f"catalogue {r['id']}: {log}: no verified print of the run ("
                    tail = "): parts 2 to 5 read what Frama-C elaborated, in <log>.print.c"
                    if cv18_records(read(log)) or self.alloc:
                        why = cv.unverified.get(log) or "no run record: the run did not go through bin/cc-insert.sh run"
                        self.fail.append(msg + why + tail)
                    elif self.has_toe():
                        # A log with no run record (a log banked before
                        # bin/cc-insert.sh run), in an overlay with no
                        # allocator row: as C-V18 reads it, WARN, FAIL with
                        # --callees. Without toe.json no run is recorded
                        # and C-V18 reads nothing: the source text is the
                        # only reading (its early warnings).
                        (self.fail if self.callees else self.warn).append(
                            msg + "no run record: the run did not go through bin/cc-insert.sh run" + tail
                            + "; only the source text is read for it")
                    continue
                out.add(pr)
        return sorted(out)

    def has_toe(self):
        return bool(Campaign(self.d[:-5]).toe())

    def read_print(self, pr):
        """The print, its logic symbols in ASCII (AL_UNICODE). A character
        the table does not map, left in an annotation, fails in an overlay
        that has an allocator row or a freshness fact (in an annotation of
        the source text or of the print): the rule reads such an overlay's
        annotations for a decision. In any other overlay C-V13 decides
        nothing and the character is not a finding."""
        f = CvFile(pr, al_ascii(read(pr)), "print")
        left = [(a, body) for a, b, body in f.annots if any(ord(ch) > 127 for ch in body)]
        if left and (self.alloc or self.fresh_fact([f])):
            a, body = left[0]
            ch = next(ch for ch in body if ord(ch) > 127)
            self.fail.append(f"{pr}:{f.line(a)}: an annotation of the print holds U+{ord(ch):04X}, a character the "
                             "rule does not read (not a logic symbol of AL_UNICODE, the table of the printer of "
                             "Frama-C)")
        return f

    def fresh_fact(self, more=()):
        """An annotation of the files read or of `more` states a freshness
        fact (al_freshness) or names a label of an instance."""
        for _, f in list(self.files()) + [(None, g) for g in more]:
            for _, _, body in f.annots:
                t = al_uncomment(body)
                if AL_NAMES.search(t) or al_freshness(t):
                    return True
        return False

    def check_print(self, pr):
        f = self.read_print(pr)
        seen = self.check_contracts([(pr, f)])
        words = cv_words(f.code)
        for fn, n in sorted(seen.items()):
            if n > 1:
                self.fail.append(f"{pr}: the print holds {n} contracts of {fn}, the allocator of {self.fns[fn]}")
            elif not n and fn in words:
                self.fail.append(f"{pr}: the print names {fn}, the allocator of {self.fns[fn]}, and holds no "
                                 "contract on a prototype of it")
        texts = [(pr, f, name, s, j, e) for name, s, j, e in al_functions(f)]
        self.check_functions(texts, [], [(pr, f)])
        self.libc_calls(pr, f)

    def libc_calls(self, pr, f):
        """INFO: each call of a print to a function of AL_LIBC_FRESH whose
        header the print includes (the libc's declaration, not one of the
        overlay's)."""
        inc = set(re.findall(r'(?m)^#include "([^"]+)"', f.text))
        names = sorted(n for n, at in AL_LIBC_FRESH.items() if at.split(":")[0] in inc)
        if not names:
            return
        call = re.compile(r"(?<![\w.])(%s)\s*\(" % "|".join(map(re.escape, names)))
        for name, _, j, e in al_functions(f):
            for m in call.finditer(f.code, j, e):
                if f.code[max(j, m.start() - 2):m.start()] == "->":
                    continue
                fn = m.group(1)
                self.info.append(f"{pr}:{f.line(m.start())}: {name} calls {fn}, whose contract in Frama-C's libc "
                                 f"({AL_LIBC_FRESH[fn]}) holds \\fresh: WP 34.0 does not translate it, so the call "
                                 "gives WP no freshness fact (§3.4, the limit); listed for an allocation model of WP")

    def bind(self):
        """Each instance of a print is cited in the source; each admit of the
        source that cites an allocator row is an instance of the print of a
        run that defines its function."""
        for (g, k, i), where in sorted(self.pr_ok.items()):
            if (g, k, i) not in self.src_inst:
                self.fail.append(f"{where}: the instance fresh_AL{k}_{i} of {g} in the print: no admit of {g} in "
                                 f"the source text cites AL{k} with this label (the print holds no citation; the "
                                 "source's binds it)")
        for (g, k, i), where in sorted(self.src_inst.items()):
            if g not in self.pr_defs:
                self.warn.append(f"{where}: the instance fresh_AL{k}_{i} of {g}: no verified print of a banked run "
                                 "defines the function, so it is read in the source text only and nothing banked "
                                 "rests on it")
            elif (g, k, i) not in self.pr_all:
                self.fail.append(f"{where}: the admit fresh_AL{k}_{i} of {g} cites AL{k}, and no print of a banked "
                                 f"run that defines {g} holds it")

    # --- part 6, the WP report
    def check_reports(self):
        """Part 6: for each banked catalogue row and each function a verdict
        row naming it gives that holds an instance, the WP report of the last
        record of the row's recipe log for that function (bound by its
        digest) shows every check passed. A TOOL-LIMIT row's report is not
        bound to a run: the function's checks must be shown passed by the
        report of a banked row."""
        self.clean = cv18_clean(self.d, self.cat, self.ver)
        seen, passed, named = {}, set(), set()
        tool = []
        for r in self.cat:
            if r["status"] not in ("PROVEN", "CONFORMS", "TOOL-LIMIT"):
                continue
            ev = os.path.normpath(r["evidence"].split("#")[0])
            base = os.path.splitext(ev)[0]
            for v in self.ver:
                g = v["function"]
                if r["id"] not in v["SA#"].split("/") or not self.all_instances.get(g):
                    continue
                named.add(g)
                if r["status"] == "TOOL-LIMIT":
                    tool.append((r, g))
                    continue
                log = f"{base}.wrap.{g}.log" if "dialect: wrap" in v["notes"] else ev
                if (r["id"], g, log) in seen:
                    continue
                seen[(r["id"], g, log)] = ok = self.check_report(r, g, self.all_instances[g], log)
                if ok:
                    passed.add(g)
        for r, g in tool:
            if g not in passed:
                self.fail.append(f"catalogue {r['id']}: {g}: the row is TOOL-LIMIT and the report kept beside its "
                                 "evidence is bound to no run record: the checks of the instances of "
                                 f"{g} are on record only in the bound report of a PROVEN or CONFORMS row that "
                                 "names it, and none shows them passed")
        for n, v in enumerate(self.ver, start=2):
            if v["verdict"] == "VERIFIED" and v["SA#"] == "-" and self.all_instances.get(v["function"]):
                named.add(v["function"])
                self.warn.append(f"verdicts.tsv:{n}: {v['function']} holds instances and its VERIFIED row names no "
                                 "catalogue row: no WP report shows its checks proved")
        for g in sorted(set(self.all_instances) - named):
            self.warn.append(f"{g} holds instances and no PROVEN, CONFORMS or TOOL-LIMIT catalogue row names it in "
                             "verdicts.tsv: no WP report shows their checks proved")

    def check_report(self, r, g, inst, log):
        """True when the bound report of `log` shows every check of `inst`
        passed for `g`; else FAIL lines."""
        at = f"catalogue {r['id']}: {g}"
        rep = os.path.splitext(log)[0] + ".wp.json"
        probes = os.path.realpath(os.path.join(self.d, "probes"))
        if os.path.realpath(rep).startswith(probes + os.sep):
            self.fail.append(f"{at}: the WP report {rep} is under probes/: a probe is never a result")
            return False
        if not os.path.isfile(log):
            self.fail.append(f"{at}: the recipe log {log} is missing: no WP report is bound to a run")
            return False
        if log not in self.clean:
            self.fail.append(f"{at}: {log}: its run records are not ones C-V18 accepts, so its WP report {rep} is "
                             "not read")
            return False
        argv, out = al_last_run(read(log))
        names = [a[len("-wp-report-json="):] for a in argv if a.startswith("-wp-report-json=")]
        if "-wp" not in argv or not names or os.path.realpath(names[-1]) != os.path.realpath(rep):
            self.fail.append(f"{at}: the last record of {log} does not run -wp with -wp-report-json={rep}: the "
                             "checks of its instances are not on record as proved")
            return False
        if not os.path.isfile(rep) or os.path.islink(rep):
            self.fail.append(f"{at}: the WP report {rep} is missing (or not a regular file): the checks of its "
                             "instances are not on record as proved")
            return False
        if (out or {}).get("wp-json-sha256") != sha256_file(rep):
            self.fail.append(f"{at}: the WP report {rep} is not the one the cc-out: line of the last record of {log} "
                             "binds (wp-json-sha256=)")
            return False
        try:
            with open(rep, encoding="utf-8") as fh:
                recs = json.load(fh)
        except (OSError, ValueError) as ex:
            self.fail.append(f"{at}: the WP report {rep} cannot be read: {type(ex).__name__}")
            return False
        if not isinstance(recs, list) or not all(isinstance(x, dict) for x in recs):
            self.fail.append(f"{at}: the WP report {rep} is not a JSON list of records")
            return False
        ok = True
        for k, i in sorted(inst, key=lambda x: (int(x[0]), int(x[1]))):
            label = f"live_AL{k}_{i}"
            prop = AL_PROPERTY.format(function=g, label=label)
            mine = [x for x in recs if x.get("function") == g and x.get("smoke") is False
                    and x.get("property") == prop]
            if not mine:
                ok = False
                self.fail.append(f"{at}: the WP report {rep} holds no record of the check {label} (function {g}, "
                                 f"smoke false, property {prop})")
            elif not all(x.get("passed") is True for x in mine):
                ok = False
                self.fail.append(f"{at}: the WP report {rep} holds the check {label} not passed")
        return ok

    def run(self):
        self.check_rows()
        # The verified prints of the banked runs, first: a banked log that
        # has none leaves the source text as the only reading (strict).
        prints = self.prints()
        # The source text: the citations (FAIL), and parts 2 to 5 early (WARN).
        self.printing = False
        seen = self.check_contracts(self.files())
        for fn, n in sorted(seen.items()):
            if not n:
                self.fail.append(f"tcb {self.fns[fn]}: no file read holds a contract on a prototype of {fn} that "
                                 "cites it")
        texts, unread = self.texts()
        self.check_functions(texts, unread, self.files())
        # The prints of the banked runs: parts 2 to 5.
        self.printing = True
        for pr in prints:
            self.check_print(pr)
        self.bind()
        inst = {}
        for g, k, i in list(self.pr_all) + list(self.src_inst):
            inst.setdefault(g, set()).add((k, i))
        self.all_instances = inst
        self.check_reports()
        for i in sorted(self.alloc, key=lambda x: (len(x), x)):
            m = AL_ID.fullmatch(i)
            k = m.group(1) if m else None
            fns = {fn for fn, x in inst.items() if any(y[0] == k for y in x)}
            n = sum(1 for fn in fns for y in inst[fn] if y[0] == k)
            self.info.append(f"allocator {i}: {n} instances in {len(fns)} functions")
        return self
# --- end of C-V13


# --------------------------------------------------------------------------
# C-V12, test (a) for the kinds of class trust (design/step3-decisions.md
# §3.2; design/wp-allocation-freshness.md Q7 for the reserve of allocator,
# step3-decisions.md Q8 for that of toolchain). The rest of C-V12 is
# cv12_rest and conf_c12, below.
#
# The kind is reserved until SDK test 18 of wp-allocation-freshness.md (the
# reproducer of its §3.1, the four answers pinned) is in the SDK: until then
# every row of kind allocator fails, whatever DECISIONS.md says. The change
# that adds that test sets ALLOCATOR_RESERVED to False and states its result
# in the sheet's `Choices`; nothing else lifts the reserve (no option, no
# variable). That change also sets AL_PROPERTY (C-V13 part 6) to the
# property spelling SDK test 15 pins for Frama-C 34.0, and the level-1
# fixture's report to it: today's spelling is the one measured on 32.1.
ALLOCATOR_RESERVED = True


def cv12_trust(d, tcb):
    """The FAIL lines of C-V12 test (a) for the rows of the kinds of class
    trust (compiler, allocator, toolchain, binding) of the overlay `d`."""
    rows = [r for r in tcb if r["kind"] in ("compiler", "allocator", "toolchain", "binding")]
    if not rows:
        return []
    out = []
    if ALLOCATOR_RESERVED:
        out += [f"tcb {r['id']}: kind allocator is reserved until SDK test 18 of "
                "design/wp-allocation-freshness.md (the reproducer of its §3.1) is in the SDK: no row of this kind "
                "is accepted, whatever DECISIONS.md says" for r in rows if r["kind"] == "allocator"]
        rows = [r for r in rows if r["kind"] != "allocator"]
    if TOOLCHAIN_RESERVED:
        out += [f"tcb {r['id']}: kind toolchain is reserved in version 1 (design/step3-decisions.md Q8, decided): "
                "no row of this kind is accepted, whatever DECISIONS.md says" for r in rows if r["kind"] == "toolchain"]
        rows = [r for r in rows if r["kind"] != "toolchain"]
    dpath = f"{d[:-5]}-cc7/DECISIONS.md" if d.endswith("-acsl") else None
    # The one reader of the rows and the sheets (h10_rows): a row is
    # accepted only by a current H10.<n>, the reasons below said for each
    # row of DECISIONS.md that names it.
    h10 = h10_rows(Campaign(d[:-5]), d) if dpath and os.path.isfile(dpath) else None
    for r in rows:
        i = r["id"]
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", i):
            out.append(f"tcb {i}: the id is not one a proposal can name")
            continue
        allowed = PO_REDUCIBILITY[r["kind"]]
        if r["reducibility"] not in allowed:
            out.append(f"tcb {i}: {'an' if r['kind'][0] in 'aeiou' else 'a'} {r['kind']} row is "
                       f"{' or '.join(allowed)}, not {r['reducibility']}")
        if h10 is None:
            out.append(f"tcb {i}: no decision file accepts it ("
                       + ("the overlay is not named PREFIX-acsl" if dpath is None else f"{dpath} is missing") + ")")
            continue
        why, ok, said = [], False, set()
        for h in h10:
            if h["obj"] != i:
                continue
            n, sp = h["n"], h["sheet"]
            if h["repeated"]:
                if h["id"] not in said:
                    said.add(h["id"])
                    why.append(f"{h['id']} occurs {sum(1 for x in h10 if x['id'] == h['id'])} times in {dpath}: "
                               "one row per id")
                continue
            if h["cls"] != "trust":
                why.append(f"H10.{n} is of class {h['cls']}, not trust")
                continue
            if h["status"] != "DECIDED" or not re.match(r"accepted(?![\w-])", h["outcome"]):
                why.append(f"H10.{n} is not DECIDED accepted")
                continue
            if not h["person"]:
                why.append(f"H10.{n} has no person in By or no date")
                continue
            info = h["info"]
            if info is None:
                why.append(f"H10.{n}: the sheet {sp} is missing")
                continue
            if info["form"]:
                for x in info["form"]:
                    if x.startswith("the first line"):
                        why.append(f"H10.{n}: the first line of {sp} is not `# H10.{n} \u2014 step-3 trust {i} "
                                   "\u2014 …`")
                    elif x.startswith("not the seven"):
                        why.append(f"H10.{n}: {sp} does not have the seven sections of a sheet, in order, each "
                                   "not empty")
                    elif x.startswith("an HTML"):
                        why.append(f"H10.{n}: {sp} holds an HTML comment or tag")
                    else:
                        why.append(f"H10.{n}: {sp}: {x}")
                continue
            if h["stale"]:
                why.append(f"H10.{n} is stale (the digest of the sheet's Statement is not {h['hex']})")
                continue
            if info["norm"] != conf_norm(r["statement"]):
                why.append(f"H10.{n}: the sheet's Statement is not the row's statement")
                continue
            ok = h["current"]
            if not ok:
                why.append(f"H10.{n} is not current")
        if not ok:
            out.append(f"tcb {i}: a row of the person-only kind {r['kind']} needs a current H10.<n> of class trust "
                       f"whose sheet's Statement is the row's statement"
                       + (f" ({'; '.join(why)})" if why else f" (no H10.<n> of {dpath} names {i})"))
    return out
# --- end of C-V12 (class trust)
# --- configuration requirements (design/configuration-requirements.md;
# overlay-ledgers.md, *Configuration requirements (C-V19)*). One block:
# the register PREFIX-acsl/configuration.tsv, rule C-V19, the part of rule
# C-V12 (design/step3-decisions.md §3.2) that a row of kind `configuration`
# needs (test (a) for that kind, with the exception of depth format 2;
# tests (b) and (c) for the sheets of class `configuration`), the H10.<n>
# rows and their sheets as these rules and C-C17 read them, and C-C24. The
# rest of C-V12, --proposals, --delta and --state of
# design/step3-decisions.md are the block after this one.

CONF_HEADER = ["object", "time", "set_by", "default", "where", "evaluated"]
CONF_OBJECT = re.compile(r"(?P<id>[A-Za-z_]\w*)|struct (?P<tag>[A-Za-z_]\w*)\.(?P<member>[A-Za-z_]\w*)"
                         r"(?:&(?P<mask>[A-Za-z_]\w*|(?:0[xX][0-9a-fA-F]+|[0-9]+)[uUlL]*))?|(?P<fn>[A-Za-z_]\w*)\(\)")
H10_DECISION = re.compile(r"^step-3 (trust|configuration) ([A-Za-z0-9][A-Za-z0-9_.-]*) \[([0-9a-f]{12})\]$")
H10_OBJECT = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]*")
H10_WORD = re.compile(r"(?<![A-Za-z0-9_.\-])H10\.[1-9][0-9]*(?![A-Za-z0-9_]|\.\d)")
SHEET_HEADINGS = ("## Statement", "## Blocks", "## Why step 3 cannot close it", "## Evidence", "## Choices",
                  "## What would remove the need", "## Recommendation (advisory)")
SHEET_FIRST = re.compile("^# H10\\.([1-9][0-9]*) \u2014 step-3 (trust|configuration) "
                         "([A-Za-z0-9][A-Za-z0-9_.-]*)( \u2014 .+)?$")
# The outcomes of class configuration (configuration-requirements.md §3.3):
# a fixed start, then free text that does not continue its last word.
CONF_OUTCOMES = ("accepted", "rejected property-stands", "rejected intent-corrected")
# The person-only kinds of tcb.tsv (design/step3-decisions.md §3.2).
PERSON_ONLY = ("compiler", "allocator", "toolchain", "binding", "configuration")
# The two forms of the statement of a configuration row (§3.3 (a), (b)).
CONF_FORM_A = re.compile(r"^(I[1-9]\d*) \(A([1-9]\d*)\): the operator keeps (.+)\.$", re.S)
CONF_FORM_B = re.compile(r"^The operator keeps (.+?)\. For another value this evaluation claims nothing "
                         r"about (.+)\.$", re.S)
# The first words of the clauses that restrict (C-V19, the clauses, 1).
CONF_RESTRICT = frozenset("requires invariant global type axiom lemma admit".split())


def conf_norm(s):
    """The white-space normalisation of design/step3-decisions.md §3.3."""
    return " ".join(s.split())


def conf_digest(s):
    return hashlib.sha256(conf_norm(s).encode("utf-8")).hexdigest()[:12]


def conf_outcome_ok(out):
    return any(re.match(re.escape(w) + r"(?![\w-])", out) for w in CONF_OUTCOMES)


def sheet_read(path):
    """(first line, {heading: [lines]}, problems) of a sheet: a line that
    is one of the seven headings starts a section, unless it is inside a
    fenced block (``` or ~~~)."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        return None, {}, [f"{path}: {e}"]
    secs, cur, fence, probs = {}, None, None, []
    for l in lines[1:]:
        s = l.strip()
        m = re.match(r"(`{3,}|~{3,})", s)
        if fence is None and m:
            fence = m.group(1)
        elif fence is not None and s.startswith(fence) and not s[len(fence):].strip():
            fence = None
        elif fence is None and l in SHEET_HEADINGS:
            if l in secs:
                probs.append(f"{path}: the section {l!r} twice")
            cur = l
            secs[l] = []
            continue
        if cur is not None:
            secs[cur].append(l)
    return lines[0] if lines else "", secs, probs


def sheet_statement(path):
    """The raw `Statement` text of a sheet (fence marker lines kept), or None."""
    _, secs, _ = sheet_read(path)
    st = secs.get("## Statement")
    return None if st is None else "\n".join(st).strip("\n")


def h10_rows(c, overlay):
    """[dict] of the H10.<n> rows of DECISIONS.md: id, n, row, cls, obj, hex
    (None when the Decision cell is not of the form), status, outcome, sheet
    (its path), statement (the sheet's, or None), current."""
    _, allrows = decisions(f"{c.cc7}/DECISIONS.md")
    fmt = depth_format(c.prefix)[0]
    fmt2 = isinstance(fmt, int) and fmt >= 2
    out = []
    for r in allrows:
        hid = r["_cells"][0]
        m = re.fullmatch(r"H10\.([1-9][0-9]*)", hid)
        if not m:
            continue
        dm = H10_DECISION.match(r.get("Decision", ""))
        sheet = os.path.join(overlay or "", "decisions", f"{hid}.md")
        st = sheet_statement(sheet) if overlay and os.path.isfile(sheet) and not os.path.islink(sheet) else None
        h = {"id": hid, "n": m.group(1), "row": r, "cls": dm and dm.group(1), "obj": dm and dm.group(2),
             "hex": dm and dm.group(3), "status": r.get("Status", ""), "outcome": r.get("Outcome", ""),
             "sheet": sheet, "statement": st}
        h["info"] = sheet_info(sheet, m.group(1), dm and dm.group(1), dm and dm.group(2)) if overlay else None
        h["person"] = r.get("By", "").casefold() not in NOT_A_PERSON and not simulated_by(r) \
            and bool(DATE.match(r.get("Date", "")))
        h["rejected"] = h["status"] == "DECIDED" and bool(re.match(r"rejected(?![\w-])", h["outcome"]))
        h["stale"] = bool(dm and h["status"] == "DECIDED" and (st is None or conf_digest(st) != h["hex"]))
        # Current (step3-decisions.md §2, read with rigor): DECIDED by a
        # person with a date, accepted, the sheet in its form and its digest
        # the cell's; never class configuration in depth format 2, where
        # `accepted` does not exist (configuration-requirements.md Q7).
        h["current"] = bool(dm and h["status"] == "DECIDED" and re.match(r"accepted(?![\w-])", h["outcome"])
                            and st is not None and conf_digest(st) == h["hex"] and h["person"]
                            and h["info"] is not None and not h["info"]["form"]
                            and not (h["cls"] == "configuration" and fmt2))
        out.append(h)
    count = {}
    for h in out:
        count[h["id"]] = count.get(h["id"], 0) + 1
    for h in out:
        h["repeated"] = count[h["id"]] > 1
        if h["repeated"]:
            h["current"] = False
    return out


def conf_where(where, sdir, overlay):
    """(path, line number, problem) of a `where` cell."""
    m = re.fullmatch(r"(.+):([1-9][0-9]*)", where)
    if not m:
        return None, None, f"where {where!r} is not <file>:<line>"
    rel, n = m.group(1), int(m.group(2))
    if os.path.isabs(rel) or ".." in rel.split("/") or os.path.normpath(rel) != rel:
        return None, None, f"where {where!r}: the file is not a plain relative path"
    if rel in ("pp-args.tsv", "verify.sh"):
        base = overlay
    else:
        if not sdir:
            return None, None, f"where {where!r}: toe.json names no source_dir to read it in"
        base = sdir
    p = os.path.join(base, rel)
    if os.path.islink(p) or not os.path.isfile(p):
        return None, None, f"where {where!r}: no file {p}"
    return p, n, None


def conf_dflag(name):
    """A -D of `name`, in any spelling a command line or a JSON array gives."""
    return re.compile(r"(?<![\w-])(?:-D|--define-macro=?)[\s'\"\\]*" + re.escape(name) + r"(?!\w)")


class ConfRegister:
    """The register PREFIX-acsl/configuration.tsv, read and checked (C-V19,
    part R)."""

    def __init__(self, d):
        self.d, self.path = d, os.path.join(d, "configuration.tsv")
        self.rows, self.fails = [], []
        self.present = os.path.isfile(self.path)

    def read(self):
        if not self.present:
            return self
        probs, rows = rr_read_tsv(self.path, CONF_HEADER)
        self.fails += [f"configuration.tsv: {p.split(': ', 1)[1] if p.startswith(self.path) else p}"
                       for p in probs]
        seen = set()
        for r in rows:
            where = f"configuration.tsv:{r['#']}"
            m = CONF_OBJECT.fullmatch(r["object"])
            if not m:
                self.fails.append(f"{where}: object {r['object']!r} is not an identifier, "
                                  "`struct <tag>.<member>[&<mask>]` or `<function>()`")
                continue
            if r["object"] in seen:
                self.fails.append(f"{where}: object {r['object']} is not unique")
                continue
            seen.add(r["object"])
            if r["time"] not in ("build", "runtime"):
                self.fails.append(f"{where}: time {r['time']!r}, not build or runtime")
                continue
            if r["set_by"] in ("", "-") or r["default"] == "" or r["evaluated"] == "":
                self.fails.append(f"{where}: set_by, default and evaluated are not empty (set_by is the "
                                  "name the operator sees)")
                continue
            r["kind"] = "field" if m.group("tag") else ("fn" if m.group("fn") else "id")
            r["name"] = m.group("member") or m.group("fn") or m.group("id")
            r["tag"] = m.group("tag")
            if r["time"] == "build":
                if r["evaluated"] != "-":
                    self.fails.append(f"{where}: a build row has evaluated -")
                r["ids"] = []
            elif r["evaluated"] == "all":
                r["ids"] = []
            else:
                r["ids"] = r["evaluated"].split(" ")
                if any(not H10_OBJECT.fullmatch(x) for x in r["ids"]) or len(set(r["ids"])) != len(r["ids"]):
                    self.fails.append(f"{where}: evaluated {r['evaluated']!r} is not `all` or distinct ids "
                                      "separated by one space")
                    r["ids"] = [x for x in r["ids"] if H10_OBJECT.fullmatch(x)]
            r["where_"] = where
            self.rows.append(r)
        return self

    def runtime(self):
        return [r for r in self.rows if r["time"] == "runtime"]

    def check_where(self, sdir):
        """R2 and R3: the line `where` names holds the object; a build row's
        line fixes it at build time."""
        for r in self.rows:
            p, n, why = conf_where(r["where"], sdir, self.d)
            if why:
                self.fails.append(f"{r['where_']}: {why}")
                continue
            text = read(p)
            lines = text.split("\n")
            if n > len(lines):
                self.fails.append(f"{r['where_']}: {r['where']} is past the end of the file")
                continue
            base = os.path.basename(p)
            if base in ("pp-args.tsv", "verify.sh"):
                if not conf_dflag(r["name"]).search(lines[n - 1]):
                    self.fails.append(f"{r['where_']}: {r['where']} holds no -D of {r['name']}")
                elif r["time"] == "runtime":
                    self.fails.append(f"{r['where_']}: a runtime object is not defined by a -D")
                continue
            f = CvFile(r["where"], text, "pristine")
            a = sum(len(x) + 1 for x in lines[:n - 1])
            b = a + len(lines[n - 1])
            lex = f.lex[a:b]
            if not re.search(r"(?<!\w)" + re.escape(r["name"]) + r"(?!\w)", lex):
                self.fails.append(f"{r['where_']}: the line {r['where']} does not hold {r['name']}")
                continue
            if r["kind"] == "field" and not self.in_struct(f, r["tag"], r["name"], a, b):
                self.fails.append(f"{r['where_']}: the line {r['where']} is not the member {r['name']} inside "
                                  f"the definition of struct {r['tag']}")
                continue
            if r["time"] == "build" and not self.build_time(f, r, a, b, {x["name"] for x in self.rows
                                                                      if x["time"] == "build" and x is not r}):
                self.fails.append(f"{r['where_']}: {r['object']} registered build, and its line {r['where']} "
                                  "is not build-time (a #define of a constant or of other build objects, an "
                                  "enumerator, a const definition with an initialiser, or a -D of pp-args.tsv)")

    @staticmethod
    def in_struct(f, tag, member, a, b):
        for m in re.finditer(r"\bstruct\s+" + re.escape(tag) + r"\s*\{", f.code):
            k = f.close(m.end(), "{", "}")
            if k is None:
                continue
            for x in re.finditer(r"(?<!\w)" + re.escape(member) + r"(?!\w)", f.code[m.end():k]):
                if a <= m.end() + x.start() < b:
                    return True
        return False

    @staticmethod
    def build_time(f, r, a, b, builds=frozenset()):
        if r["kind"] != "id":
            return False
        name = re.escape(r["name"])
        m = re.match(r"[ \t]*#[ \t]*define[ \t]+" + name + r"(?!\w)(\()?(.*)", f.lex[a:b], re.S)
        if m:
            # An object-like macro whose replacement is a constant: numbers,
            # operators, casts to arithmetic types (review 1: a macro that
            # expands to a variable is no build-time object).
            rest = re.sub(r"\b0[xX][0-9a-fA-F]+[uUlL]*|\b\d+(?:\.\d*)?(?:[eE][+-]?\d+)?[uUlLfF]*|'(?:[^'\\]|\\.)*'",
                          " ", m.group(2))
            words = set(CV_WORD.findall(rest)) - CONF_SCALAR - set(builds)
            return not m.group(1) and not words and not re.search(r"[^\w\s()+\-*/%<>&|^~!?:'.]", rest)
        for m in re.finditer(r"\benum\b[^;{}()]*\{", f.code):
            k = f.close(m.end(), "{", "}")
            if k is None:
                continue
            for x in re.finditer(r"(?<=[{,])\s*(" + name + r")\s*(?=[=,}])", f.code[m.end() - 1:k]):
                if a <= m.end() - 1 + x.start(1) < b:
                    return True
        # A const definition (review 1, finding 8): at file scope or
        # static, the one declaration of its statement on the line, `const`
        # qualifying the object itself (no `*` between the last const and
        # the name), `=` not `==`, and not extern.
        line = f.code[a:b]
        for seg in line.split(";"):
            if not re.search(r"(?<!\w)" + name + r"(?!\w)", seg):
                continue
            if f.depth_at(a + line.find(seg)) != 0 and not re.search(r"\bstatic\b", seg):
                return False
            m = re.fullmatch(r"\s*((?:[A-Za-z_]\w*\s+)*?)" + name + r"\s*(?:\[[^\]]*\]\s*)*=(?!=)(.*)", seg, re.S)
            if not m or "extern" in m.group(1).split() or "const" not in m.group(1).split():
                return False
            if "," in m.group(2) or "(" in m.group(1):
                return False
            return True
        return False


def conf_c12(d, model, tcb, cat):
    """C-V12, the part of a row of kind configuration (step3-decisions.md
    §3.2 (a) for that kind, (b) and (c) for class configuration):
    (problems, {ids of the configuration rows it accepts})."""
    probs, ok = [], set()
    rows = [r for r in tcb if r["kind"] == "configuration"]
    c = Campaign(d[:-5]) if d.endswith("-acsl") else None
    dec = f"{c.cc7}/DECISIONS.md" if c else None
    if c is None or not os.path.isfile(dec):
        for r in rows:
            probs.append(f"tcb {r['id']}: kind configuration, and no decision file accepts it (the overlay is not "
                         "named PREFIX-acsl, or PREFIX-cc7/DECISIONS.md is absent)")
        return probs, ok
    h10 = h10_rows(c, d)
    fmt = depth_format(c.prefix)[0]
    two = isinstance(fmt, int) and fmt >= 2
    for r in rows:
        i, bad = r["id"], []
        if not H10_OBJECT.fullmatch(i):
            bad.append("its id is not of the grammar [A-Za-z0-9][A-Za-z0-9_.-]*")
        if r["reducibility"] != "IRREDUCIBLE":
            bad.append(f"reducibility {r['reducibility']}, not IRREDUCIBLE (a property of the environment)")
        st = conf_norm(r["statement"])
        ma = CONF_FORM_A.match(st)
        if two:
            if not ma:
                bad.append("in depth format 2 a configuration row is accepted only in the form `I<k> (A<n>): "
                           "the operator keeps …` of an assumption of the architecture (an H10.<n> row alone never "
                           "accepts one)")
            elif model is None:
                bad.append("the form I<k> (A<n>): is checked against the model and its typed file: needs --model")
            else:
                bad += conf_form_a(c, model, i, ma.group(1), int(ma.group(2)), cat)
        else:
            if ma:
                bad.append("the form I<k> (A<n>): … is the form of depth format 2 only (an assumption of the intent); "
                           "in depth format 1 and legacy the statement is that of the sheet, form (b)")
            mine = [h for h in h10 if h["cls"] == "configuration" and h["obj"] == i]
            cur = [h for h in mine if h["current"]]
            if any(h["repeated"] for h in mine):
                bad.append(f"{mine[0]['id']} is on more than one row of DECISIONS.md: no row of it accepts")
            elif not cur:
                why = ", ".join(f"{h['id']} " + (
                    ("stale" if h["stale"] else "out of its form (C-C17 names why)" if h["info"] is None or
                     h["info"]["form"] else "not decided by a person with a date" if not h["person"] else
                     "not current")
                    if h["status"] == "DECIDED" and h["outcome"].startswith("accepted")
                    else (h["status"] or "-") + (" " + h["outcome"].split(" ")[0] if h["status"] == "DECIDED" else ""))
                                for h in mine) or "none"
                bad.append(f"no current H10.<n> of class configuration accepts it ({why})")
            elif not any(conf_norm(h["statement"]) == st for h in cur):
                bad.append(f"its statement is not the Statement of the sheet of {cur[0]['id']}")
        for x in bad:
            probs.append(f"tcb {i}: kind configuration: {x}")
        if not bad:
            ok.add(i)
    ids = {r["id"]: r for r in tcb}
    for h in h10:
        if h["cls"] == "configuration" and h["obj"] in ids and ids[h["obj"]]["kind"] != "configuration":
            probs.append(f"tcb {h['obj']}: the object of {h['id']} (class configuration) is of kind "
                         f"{ids[h['obj']]['kind']}, not configuration")
    sheets = []
    sd = os.path.join(d, "decisions")
    if os.path.isdir(sd):
        for n in lc_sorted(os.listdir(sd)):
            p = os.path.join(sd, n)
            if n.endswith(".md") and os.path.isfile(p) and not os.path.islink(p):
                first, _, _ = sheet_read(p)
                m = SHEET_FIRST.match(first or "")
                st = sheet_statement(p)
                if m and m.group(2) == "configuration" and st is not None:
                    sheets.append((n, conf_norm(st)))
    for r in tcb:
        if r["kind"] in PERSON_ONLY:
            continue
        for n, st in sheets:
            if st and conf_norm(r["statement"]) == st:
                probs.append(f"tcb {r['id']}: kind {r['kind']} holds the Statement of decisions/{n}, a "
                             "configuration proposal (kind configuration, under its accepted row)")
    return probs, ok


def conf_form_a(c, model, rid, ik, an, cat):
    """The checks of the exception of depth format 2 (configuration-
    requirements.md §3.3 (a)): what is wrong, [] when it holds."""
    out = []
    abst, _ = d2_tsv(model, "ABSTRACTIONS.tsv", ABSTRACTIONS_HEADER)
    if not any(r["kind"] == "assumption" and r["id"] == ik and r["source"] == f"A{an}" for r in abst or []):
        out.append(f"{ik} is no assumption row of ABSTRACTIONS.tsv of source A{an}")
    _, _, tl = typed_file(c, model)
    rests = d2_typed(tl)["abstractions"].get(ik)
    if rests is None:
        out.append(f"the typed file of the model holds no `abstraction {ik} ok` line")
    arch = read(c.architecture) if os.path.isfile(c.architecture) else ""
    if an not in arch_a_lines(arch):
        out.append(f"A{an} is no line of the architecture of record {c.architecture}")
    props, _ = properties(model)
    thm = {p["property"]: p["theorem"] for p in props or []}
    for r in cat:
        if rid in ([] if r["tcb"] == "-" else r["tcb"].split()):
            if not any(same_name(thm.get(p, "-"), r["theorem"]) for p in rests or []):
                out.append(f"catalogue {r['id']} names it, and {r['theorem']} is the theorem of no P<n> in the "
                           f"rests list of {ik}")
    return out


def conf_covered(d, model, fmt, st, r):
    """None when a configuration row of statement `st` covers the catalogue
    row r (C-V19, the citation: depth format 2, the row's theorem is that of
    a P<n> of the rests list of the assumption the row binds; format 1 and
    legacy, the row's id is among the ids of the statement), else why not."""
    if isinstance(fmt, int) and fmt >= 2:
        m = CONF_FORM_A.match(st)
        if not m:
            return "its statement is not of the form I<k> (A<n>): …"
        _, _, tl = typed_file(Campaign(d[:-5]), model)
        rests = d2_typed(tl)["abstractions"].get(m.group(1)) or []
        props, _ = properties(model)
        thm = {p["property"]: p["theorem"] for p in props or []}
        if any(same_name(thm.get(p, "-"), r["theorem"]) for p in rests):
            return None
        return f"{r['theorem']} is the theorem of no P<n> in the rests list of {m.group(1)}"
    m = CONF_FORM_B.match(st)
    if not m:
        return ("its statement is not of the form `The operator keeps … at …. For another value this evaluation "
                "claims nothing about <catalogue ids>.`")
    if r["id"] in re.findall(r"T[1-9]\d*", m.group(2)):
        return None
    return f"its statement does not list {r['id']}"


# The first words of the clauses that are proved, never assumed: of the
# contract of a function the run proves (its definition is in the print and
# is an outline key), and of a statement annotation. Any other first word,
# in the print where no macro is left, restricts (C-V19, the clauses; fail
# closed: an unknown word restricts). `requires` of a statement contract is
# not on the list: the rule does not decide what WP does with it. `calls`
# is: WP proves its call_point goal (patch 0008), and a call WP does not
# bind uses no contract. The lists hold for the goals the run generates: a
# run whose record selects goals reads as restricting every clause of a
# function -wp-fct or -wp-skip-fct leaves out, and every clause of its print
# under any -wp-prop or -wp-bhv, or when the print holds a no_wp (ConfSel;
# reviews 3 to 5).
# `terminates` is on neither list: it is a hypothesis of the termination
# goals of its function (review 2, finding 2).
# `allocates` and `frees` are on neither list: WP gives them no goal
# (`IPAllocation`: no category in wpPropId.ml, Frama-C 32.1 and 34.0).
CONF_PROVED_CONTRACT = frozenset("ensures assigns exits breaks continues returns "
                                 "decreases complete disjoint check".split())
CONF_PROVED_STMT = frozenset("assert check loop invariant ensures assigns exits breaks continues "
                             "returns decreases complete disjoint calls".split())
# The global definitions: they restrict nothing by themselves and are read
# through the closure of a clause that uses their name.
CONF_DEFS = frozenset("predicate logic inductive".split())
# Words followed by `(` in a body that are no call of a named function.
CONF_CKEYS = frozenset("if while for switch return sizeof _Alignof __alignof__ __alignof alignof typeof __typeof__ "
                       "__typeof do else case default goto int char short long unsigned signed void float double "
                       "_Bool struct union enum const volatile static extern register auto inline restrict "
                       "__restrict __restrict__ __inline __inline__ __extension__ __asm__ __asm asm _Static_assert "
                       "__builtin_offsetof offsetof _Generic __attribute__ __attribute".split())
CONF_GLOBAL_NAME = re.compile(r"(?:(?:strong|weak)\s+)?(?:global\s+invariant|type\s+invariant|(?:(?:admit|check)\s+)?"
                              r"lemma|axiomatic|axiom|inductive|type)\s+([A-Za-z_]\w*)")


def conf_global_name(text):
    """The name a global annotation clause declares, or None."""
    m = CONF_GLOBAL_NAME.match(text)
    if m:
        return m.group(1)
    if re.match(r"(?:predicate|logic)\b", text):
        return conf_defined(text)
    return None


def conf_defined(text):
    """The name a `predicate` or `logic` clause defines or declares."""
    t = re.sub(r"^(?:predicate|logic)\b", "", text)
    for m in re.finditer(r"[A-Za-z_]\w*", t):
        if re.match(r"\s*(?:\{|\(|=|$|reads\b)", t[m.end():]):
            return m.group(0)
    return None


def conf_is_contract(clauses):
    """An annotation at depth 0 is a function contract when a clause starts
    with a contract word (`admit` and `check` but for a lemma)."""
    for w, t, _, _ in clauses:
        if w in CV_CONTRACT:
            return True
        if w in ("admit", "check") and not re.match(r"(?:admit|check)\s+lemma\b", t):
            return True
    return False


def conf_strip_attrs(t):
    """`t` with every `__attribute__((…))` (and `__attribute`, `__declspec`)
    group replaced by a blank, read with balanced parentheses at any
    nesting (review 9); a group that does not close is kept."""
    out, i = [], 0
    for m in re.finditer(r"\b(?:__attribute__|__attribute|__declspec)\b", t):
        if m.start() < i:
            continue
        j = m.end()
        while j < len(t) and t[j].isspace():
            j += 1
        if j >= len(t) or t[j] != "(":
            continue
        d, k = 0, j
        while k < len(t):
            d += t[k] == "("
            d -= t[k] == ")"
            if d == 0:
                break
            k += 1
        if k >= len(t):
            continue
        out.append(t[i:m.start()] + " ")
        i = k + 1
    out.append(t[i:])
    return "".join(out)


def conf_decl_name(f, off):
    """(name, problem) of the function a contract that ends at `off` is on:
    the declaration up to its `;` or `{` at parenthesis depth 0 holds one
    declarator, a function declarator the rule names with
    conf_declarator_name, as the definitions are named (`f(…)`, `(f)(…)`,
    `(*f(…))(…)`; review 8, finding 3). Only attributes (any nesting) and
    one asm label may follow the parameter list: a word or a call after it
    (a macro) leaves the function unnamed (review 9)."""
    c, i, d = f.code, off, 0
    while i < len(c):
        ch = c[i]
        if ch == "(":
            d += 1
        elif ch == ")":
            d -= 1
        elif d == 0 and ch in ";{":
            break
        elif d == 0 and ch == ",":
            return None, "the declaration after it holds more than one declarator"
        i += 1
    decl = conf_strip_attrs(c[off:i]).rstrip()
    if decl.endswith(")"):
        p = conf_match_open(decl, len(decl) - 1)
        if p is not None and re.search(r"\b(?:__asm__|__asm|asm)\s*(?:volatile\s*)?$", decl[:p]):
            decl = re.sub(r"\b(?:__asm__|__asm|asm)\s*(?:volatile\s*)?$", "", decl[:p]).rstrip()
    name = conf_declarator_name(decl)
    if name is None:
        return None, "the function it is on cannot be named"
    return name, None


def conf_match_open(t, close):
    """The index of the `(` that matches the `)` at t[close], or None."""
    d = 0
    for p in range(close, -1, -1):
        d += t[p] == ")"
        d -= t[p] == "("
        if d == 0:
            return p
    return None


def conf_declarator_name(t, depth=0):
    """The name a function declarator ending in a parameter list declares:
    `f(…)`, `(f)(…)`, and a function that returns a pointer to function,
    `(*f(…))(…)`, nested (review 7); None when it is another form."""
    t = t.rstrip()
    if depth > 8 or not t.endswith(")"):
        return None
    p = conf_match_open(t, len(t) - 1)
    if p is None:
        return None
    before = t[:p].rstrip()
    if before.endswith(")"):
        q = conf_match_open(before, len(before) - 1)
        if q is None:
            return None
        inner = re.sub(r"^\s*(?:\*\s*(?:const\b|volatile\b|restrict\b|__restrict\b|__restrict__\b)?\s*)*", "",
                       before[q + 1:-1])
        if re.fullmatch(r"\s*[A-Za-z_]\w*\s*", inner) and not before[q + 1:-1].lstrip().startswith("*"):
            n = inner.strip()
        else:
            return conf_declarator_name(inner, depth + 1)
    else:
        m = re.search(r"([A-Za-z_]\w*)\s*$", before)
        n = m.group(1) if m else None
        # A name right after a parenthesis group (`f(void) g(x)`, a macro
        # call after the parameter list) is no declarator (review 9).
        if m and before[:m.start()].rstrip().endswith(")"):
            return None
    if n is None or n in CONF_CKEYS or n in CV_ATTR:
        return None
    return n


def conf_head_not_def(head):
    """True when the head of a `{` at brace depth 0 (attributes removed)
    ends as no function definition does: an initialiser ends with `=`, a
    struct, union or enum body with the keyword or its tag. Decided by the
    end of the head, never by a word inside it (review 8), or holds an
    `=` at depth 0 (review 9)."""
    h = head.rstrip()
    # An `=` at parenthesis and bracket depth 0 (not `==`, `!=`, `<=`,
    # `>=`) makes an initialiser, whatever follows it: a compound literal
    # `= (T[]){ … }` ends with `)` (review 9).
    d = 0
    for p, ch in enumerate(h):
        d += ch in "(["
        d -= ch in ")]"
        if d == 0 and ch == "=" and (p == 0 or h[p - 1] not in "=!<>") and h[p + 1:p + 2] != "=":
            return True
    return re.search(r"\b(?:struct|union|enum)(?:\s+[A-Za-z_]\w*)?$", h) is not None


def conf_defs(f, unnamed=None):
    """[(start, end, name)] of the function definitions of a file at brace
    depth 0: a `{` whose text before it, after white space and attributes,
    is a function declarator (conf_declarator_name). Other braces at depth 0
    (struct, union and enum bodies, initialisers: conf_head_not_def) are
    no definition. `unnamed`, a list: gets (start, end) of every other `{`
    at depth 0 whose head the rule cannot name (`int (*f(void))[2] {`, a
    head that ends with `)` or `]`, or any head the rule cannot classify),
    which a caller reads as a definition it cannot name (reviews 7, 8)."""
    out, c, i = [], f.code, 0
    while i < len(c):
        j = c.find("{", i)
        if j < 0:
            break
        if f.depth_at(j) != 0:  # the depth before the brace
            i = j + 1
            continue
        k = f.close(j + 1, "{", "}")
        if k is None:
            break
        head = c[max(c.rfind(";", 0, j), c.rfind("}", 0, j)) + 1:j]
        head = conf_strip_attrs(head).rstrip()
        name = conf_declarator_name(head)
        if name:
            out.append((j, k, name))
        elif unnamed is not None and not conf_head_not_def(head):
            unnamed.append((j, k))
        i = k
    return out


def conf_owner_of(defs, off):
    for s, e, n in defs:
        if s <= off < e:
            return n
    return None


def conf_nested(body):
    """The bodies of the annotations nested in a ghost block (`/@ … @/`)."""
    return [m.group(1) for m in re.finditer(r"/@(.*?)@/", body, re.S)]


class ConfNames:
    """What names an object of the register (C-V19, N): a word of the text
    with each logic name replaced by its definition (`ldefs`) and each macro
    by its replacement text (`macros`), transitively; a field by `.m` or
    `->m` in any of these texts."""

    def __init__(self, objs, ldefs, macros):
        self.objs, self.ldefs, self.macros = objs, ldefs, macros

    def closure(self, texts, logic=True):
        words, todo, seen = set(), list(texts), []
        while todo:
            t = todo.pop()
            seen.append(t)
            for w in CV_WORD.findall(t):
                if w in words:
                    continue
                words.add(w)
                if logic:
                    todo += self.ldefs.get(w, [])
                todo += self.macros.get(w, [])
        return words, seen

    def named(self, texts, logic=True):
        words, seen = self.closure(texts, logic)
        out = []
        for o in self.objs:
            if o["kind"] == "field":
                pat = re.compile(r"(?:\.|->)\s*" + re.escape(o["name"]) + r"(?!\w)")
                if any(pat.search(t) for t in seen):
                    out.append(o)
            elif o["name"] in words:
                out.append(o)
        return out


def conf_logic_defs(bodies):
    """{name: [text]} of the global logic definitions and declarations of
    annotation bodies: `predicate`, `logic`, `inductive`, `lemma`, `axiom`,
    `type`; a name declared in an `axiomatic` block has the whole block as
    its text."""
    out = {}
    for body in bodies:
        t = re.sub(r"//[^\n]*", " ", "\n".join(re.sub(r"^\s*@", " ", l) for l in body.split("\n")))
        for m in re.finditer(r"\baxiomatic\s+(\w+)\s*\{", t):
            depth, j = 1, m.end()
            while j < len(t) and depth:
                depth += t[j] == "{"
                depth -= t[j] == "}"
                j += 1
            block = t[m.start():j]
            out.setdefault(m.group(1), []).append(block)
            for _, x, _, _ in cv_clauses(block):
                n = conf_global_name(x)
                if n:
                    out.setdefault(n, []).append(block)
        for _, x, _, _ in cv_clauses(body):
            if x.startswith("axiomatic"):
                continue
            n = conf_global_name(x)
            if n:
                out.setdefault(n, []).append(x)
    return out


def conf_behaviours(body, on, where, fails, info):
    """The `assumes` of a contract name runtime objects (`on`): the contract
    holds `complete behaviors` (no names, or every behaviour's name)."""
    if not on:
        return
    plain = re.sub(r"//[^\n]*", " ", "\n".join(re.sub(r"^\s*@", " ", l) for l in body.split("\n")))
    behs = set(re.findall(r"\bbehavior\s+(\w+)\s*:", plain))
    comp = [set(re.findall(r"\w+", m.group(1))) for m in re.finditer(r"\bcomplete\s+behaviors?\b([^;]*);", plain)]
    for name in sorted(on):
        if not any(not s or behs <= s for s in comp):
            fails.append(f"{where}: behaviours on {name} are not complete (a `complete behaviors` clause, with no "
                         "names or with the name of each behaviour)")
        info.append(f"{where}: behaviours on {name}")


class ConfSource:
    """The files C-V10 reads and the insertion files, as C-V19 reads them:
    the citations of each annotation by the owner it binds to (the print
    drops the comments: a clause of the print is bound to the citations of
    the annotations of the files read with the same owner), and the early
    reading of the clauses on the source text (WARN; the print decides).
    Owners: ("contract", f) the contract on a declaration or definition of
    f; ("body", f) an annotation inside the definition of f, an insertion
    block of f; ("global", name) a global annotation by the name it
    declares (an axiom by its name and that of its axiomatic block)."""

    def __init__(self, cv, names, keys):
        self.cv, self.names, self.keys = cv, names, keys
        self.cites, self.fails, self.warn, self.info = {}, [], [], []
        self.read()

    def add(self, owner, ids, rel=None):
        # A citation in probes/ or decisions/ binds no clause of a banked
        # print (review 2, finding 5): those files are not the overlay a
        # banked run reads.
        if rel is not None and rel.split(os.sep, 1)[0] in ("probes", "decisions"):
            return
        self.cites.setdefault(owner, []).extend(ids)

    def read(self):
        ids_ = {o["name"] for o in self.names.objs if o["kind"] in ("id", "fn")}
        for rel in sorted(self.cv.files):
            f = self.cv.files[rel]
            for name, _ in f.defines:
                if name in ids_:
                    self.fails.append(f"{rel}: a #define of {name}, a runtime object of the register: the macro "
                                      "replaces the object in every text that reads it")
            defs = conf_defs(f)
            for a, b, body in f.annots:
                where = f"{rel}:{f.line(a)}"
                ids = cv_cites(body)[0]
                depth = f.depth_at(a)
                if depth > 0:
                    fn = conf_owner_of(defs, a)
                    # In a body only the citations of an annotation the scan
                    # reads as restricting count (a clause whose first word
                    # is not on the positive list, ghost code).
                    hit = False
                    if re.match(r"\s*ghost\b", body):
                        hit = True
                        for nb in conf_nested(body):
                            self.early(where, nb, "stmt", fn, ids)
                        self.early_ghost(where, body, fn, ids)
                    else:
                        hit = self.early(where, body, "stmt", fn, ids)
                    if fn is not None and hit:
                        self.add(("body", fn), ids, rel)
                    continue
                if re.match(r"\s*ghost\b", body):
                    for nb in conf_nested(body):
                        self.early(where, nb, "ghost", None, cv_cites(nb)[0])
                    continue
                clauses = cv_clauses(body)
                if conf_is_contract(clauses):
                    fn, why = conf_decl_name(f, b)
                    if fn is None:
                        if self.names.named([body]) or ids:
                            self.fails.append(f"{where}: a contract, and {why}: C-V19 cannot bind its citations to "
                                              "the contract the print shows (one function declarator the rule can name)")
                        continue
                    self.add(("contract", fn), ids, rel)
                    on_key = self.keys is not None and fn in self.keys and f.defined_after(b) == fn
                    self.early(where, body, "contract" if on_key else "assumed", fn, ids)
                    continue
                m = re.search(r"\baxiomatic\s+(\w+)", body)
                if m:
                    self.add(("global", m.group(1)), ids, rel)
                for _, t, cids, _ in clauses:
                    n = conf_global_name(t)
                    if n:
                        self.add(("global", n), list(cids) + ids, rel)
                self.early(where, body, "global", None, ids)
        for u in sorted(self.cv.ins):
            shown, blocks = self.cv.ins[u]
            for k, (line, fn, _, ann) in enumerate(blocks, start=1):
                body = ann[3:-2] if ann.startswith("/*@") and ann.endswith("*/") else ann
                ids = cv_cites(body)[0]
                if self.early(f"{shown}:{line} (block {k})", body, "stmt", fn, ids):
                    self.add(("body", fn), ids)

    def fn_objects(self, fn):
        """The runtime objects the definitions of fn in the files read name
        (with the macros), and the object of a register row `fn()`."""
        texts = [self.cv.files[rel].lex[s:e] for rel, s, e in self.cv.definitions(fn)]
        got = self.names.named(texts, logic=False) if texts else []
        return got + [o for o in self.names.objs if o["kind"] == "fn" and o["name"] == fn and o not in got]

    def early_ghost(self, where, body, fn, ids):
        """The early reading of ghost code in a body: not plain, or reading a
        runtime object, it restricts the paths of the body."""
        code = re.sub(r"/@.*?@/", " ", body, flags=re.S)
        objs = self.names.named([code])
        if cv_ghost_plain(body) and not objs:
            return
        objs += [o for o in (self.fn_objects(fn) if fn else []) if o not in objs]
        if objs and not any(x in o["ids"] for o in objs for x in ids):
            self.warn.append(f"{where}: (the source, before the run) ghost code in the body of {fn} restricts the "
                             "runtime object " + ", ".join(f"{o['object']} ({o['set_by']})" for o in objs)
                             + " and cites no configuration row of its evaluated cell")

    def early(self, where, body, kind, fn, ids):
        """The early reading: the first word after the macros are replaced,
        on the positive lists of the print; its lines are WARN. Returns
        whether a clause restricts by its first word."""
        clauses = cv_clauses(body)
        any_r = False
        fobjs = self.fn_objects(fn) if kind == "assumed" and fn else []
        for w, t, cids, _ in clauses:
            first = w
            for _ in range(8):
                rep = self.names.macros.get(first)
                if not rep:
                    break
                mm = re.match(r"\s*([A-Za-z_\\]\w*)", rep[0])
                if not mm:
                    break
                first = mm.group(1)
            objs = self.names.named([t])
            if kind == "assumed":
                objs += [o for o in fobjs if o not in objs]
            if conf_restricts(kind, first, t):
                any_r = True
            if not objs:
                continue
            if conf_restricts(kind, first, t):
                cited = list(cids) + (ids if kind in ("assumed", "contract") else [])
                if not any(x in o["ids"] for o in objs for x in cited):
                    self.warn.append(f"{where}: (the source, before the run) the clause `{first or t[:12]}` "
                                     "restricts the runtime object "
                                     + ", ".join(f"{o['object']} ({o['set_by']})" for o in objs)
                                     + " and cites no configuration row of its evaluated cell")
        return any_r


def conf_restricts(kind, w, t=""):
    """Whether a clause of first word w restricts, in an annotation of kind
    contract (on a definition the run proves), assumed (any other contract),
    stmt (in a body), global, or ghost (nested in a ghost declaration).
    `loop allocates` and `loop frees` restrict, as `allocates` and `frees`
    do: WP gives them no goal (review 5, finding 5)."""
    if w == "loop" and re.match(r"loop\s+(?:allocates|frees)\b", t):
        return True
    if kind == "contract":
        return w not in CONF_PROVED_CONTRACT and w != "assumes"
    if kind == "stmt":
        return w not in CONF_PROVED_STMT and w != "assumes"
    if kind == "global":
        return w not in CONF_DEFS and w != "check"
    return True


class ConfPrint:
    """One verified print `<log>.print.c`: its annotations by owner, its
    logic definitions, its function definitions and declarations."""

    def __init__(self, path, text):
        self.path = path
        self.f = CvFile(path, text, "print")
        self.unnamed = []
        self.defs = conf_defs(self.f, self.unnamed)
        self.bodies = {}
        for s, e, n in self.defs:
            self.bodies.setdefault(n, []).append((s, e))
        self.fnames = set(self.bodies) | ct_declared(self.f, defs=False)
        self.ldefs = conf_logic_defs([body for a, _, body in self.f.annots if self.f.depth_at(a) == 0])

    def annotations(self):
        """[(line, kind, owner, fn, body)]: kind contract or assumed is
        decided by the caller (it needs the outline)."""
        f = self.f
        for a, b, body in f.annots:
            line = f.line(a)
            if f.depth_at(a) > 0:
                fn = conf_owner_of(self.defs, a)
                if re.match(r"\s*ghost\b", body):
                    for nb in conf_nested(body):
                        yield line, "stmt", ("body", fn), fn, nb
                    # The ghost statements themselves (review 2, finding 1):
                    # a loop, a branch, an assignment, a call.
                    yield line, "ghostcode", ("body", fn), fn, body
                    continue
                yield line, "stmt", ("body", fn), fn, body
                continue
            if re.match(r"\s*ghost\b", body):
                for nb in conf_nested(body):
                    yield line, "ghost", None, None, nb
                continue
            clauses = cv_clauses(body)
            if conf_is_contract(clauses):
                fn, why = conf_decl_name(f, b)
                yield line, "contract", ("contract", fn) if fn else None, fn, body
                continue
            yield line, "global", None, None, body

    def typedefs(self):
        if not hasattr(self, "_typedefs"):
            self._typedefs = set(re.findall(r"\btypedef\b[^;{}]*?\b([A-Za-z_]\w*)\s*;", self.f.code))
            for m in re.finditer(r"\btypedef\s+(?:struct|union|enum)\b[^;{]*\{", self.f.code):
                k = self.f.close(m.end(), "{", "}")
                if k is not None:
                    n = re.match(r"\s*([A-Za-z_]\w*)\s*;", self.f.code[k:])
                    if n:
                        self._typedefs.add(n.group(1))
        return self._typedefs

    def is_cast(self, group):
        """A parenthesised group that holds a type name only: type words,
        struct, union and enum tags, typedef names of the print, qualifiers
        and `*`."""
        toks = re.findall(r"[A-Za-z_]\w*|\*|\S", group)
        # A type name never starts with `*`, and no name follows a `*` in
        # it (`(*name)` is a call through a pointer, also when `name` is a
        # typedef name a local shadows; review 3, finding 4).
        if not toks or toks[0] == "*":
            return False
        if any(a == "*" and re.fullmatch(r"[A-Za-z_]\w*", b) and b not in ("const", "volatile", "restrict",
                                                                           "__restrict", "__restrict__")
               for a, b in zip(toks, toks[1:])):
            return False
        tag = False
        for t in toks:
            if tag:
                if not re.fullmatch(r"[A-Za-z_]\w*", t):
                    return False
                tag = False
            elif t in ("struct", "union", "enum"):
                tag = True
            elif t == "*" or t in CONF_SCALAR or t in ("void", "const", "volatile", "restrict", "__restrict",
                                                         "__restrict__") or t in self.typedefs():
                continue
            else:
                return False
        return not tag

    def calls_of(self, s, e):
        """(callees, problem) of a body: the functions it names; a problem
        (the expression, quoted) when a call goes through a pointer and no
        `calls` annotation right before its statement lists the targets, or
        when a `(` after a `)` cannot be classified as a cast, a control head
        or a call."""
        f, c = self.f, self.f.code
        code = c[s:e]
        names = set()
        for m in re.finditer(r"\b([A-Za-z_]\w*)\b", code):
            if m.group(1) in self.fnames:
                names.add(m.group(1))
        for m in re.finditer(r"\(", code):
            i = s + m.start()
            j = i - 1
            while j >= s and c[j].isspace():
                j -= 1
            if j < s:
                continue
            ch, why = c[j], None
            if ch == "]":
                why = "a call through an element of an array"
            elif ch == ")":
                d, k = 0, j
                while k >= s:
                    d += c[k] == ")"
                    d -= c[k] == "("
                    if d == 0:
                        break
                    k -= 1
                group = c[k + 1:j]
                h = k - 1
                while h >= s and c[h].isspace():
                    h -= 1
                before = re.search(r"([A-Za-z_]\w*)$", c[s:h + 1])
                if before and before.group(1) in ("if", "while", "for", "switch", "return", "sizeof", "case"):
                    if before.group(1) != "sizeof" or self.is_cast(group):
                        continue
                if self.is_cast(group):
                    continue
                if before and before.group(1) not in CONF_CKEYS and not group.lstrip().startswith("*"):
                    why = "a call of the result of a call"
                elif group.lstrip().startswith("*"):
                    why = "a call through a pointer"
                else:
                    why = "a `(` after a parenthesised expression that is not a type name"
            elif re.match(r"[A-Za-z_\w]", ch):
                w = re.search(r"([A-Za-z_]\w*)$", c[s:j + 1]).group(1)
                pre = c[s:j + 1 - len(w)].rstrip()
                if pre.endswith(("->", ".")):
                    why = "a call through a member"
                elif w in self.fnames or w in CONF_CKEYS or w in CV_ATTR:
                    continue
                else:
                    why = f"a call through {w}, which is not a function of the print"
            else:
                continue
            listed = self.calls_annot(i)
            if listed == "several":
                why = "a statement with more than one `calls` annotation (WP binds one of their lists)"
                listed = None
            if listed is None:
                st = max(c.rfind(";", 0, i), c.rfind("{", 0, i), c.rfind("}", 0, i)) + 1
                en = c.find(";", i)
                expr = " ".join(c[st:en if en > 0 else i + 40].split())[:80]
                return names, f"{why}: `{expr}`"
            alien = sorted(listed - self.fnames)
            if alien:
                # A target the print does not declare may be a definition the
                # rule cannot name (P.unnamed): the reach cannot follow it
                # (review 8, finding 2).
                return names, (f"a `calls` annotation that lists {alien[0]}: the list names a function the "
                               "print does not declare")
            names |= listed
        return names, None

    def calls_annot(self, off):
        """The targets the `calls` annotations of the statement at `off`
        list, or None: the annotations right before it (no `;`, `{` or `}`
        between the last one and `off`, or the last one stands before a
        block that holds `off`: Frama-C 32.1 prints `/*@ calls g; */` then
        `{ /* sequence */ tmp = (*fp)(t); … }`), and every annotation right
        before those, with only blanks between. More than one `calls`
        annotation on the statement: the string "several" (Frama-C 32.1's
        dyncall.ml keeps one of their lists by visit order, under one key:
        the reach cannot know which; review 3, finding 5 and its
        addendum)."""
        c = self.f.code
        before = [(a, b, body) for a, b, body in self.f.annots if b <= off]
        if not before:
            return None
        a, b, body = before[-1]
        between = c[b:off]
        if re.search(r"[;{}]", between):
            if not between.lstrip().startswith("{"):
                return None
            d = 0
            for ch in between:
                d += ch == "{"
                d -= ch == "}"
                if d <= 0 and ch == "}":
                    return None
            if d <= 0:
                return None
        group = [body]
        for a2, b2, body2 in reversed(before[:-1]):
            if c[b2:a].strip():
                break
            group.append(body2)
            a = a2
        lists = []
        for body in group:
            for w, t, _, _ in cv_clauses(body):
                if w == "calls":
                    lists.append(set(re.findall(r"[A-Za-z_]\w*", t[len("calls"):])))
        if len(lists) > 1:
            return "several"
        return lists[0] if lists else None

    def reach(self, fns):
        """(functions, why): the functions whose contracts and bodies a proof
        of `fns` rests on in this print, fns and every function their
        bodies name, transitively; functions None (the whole print) with
        the reason when fns is empty, names a function the print does not
        define, or a body holds a call the rule cannot follow (calls_of: a
        `calls` annotation that lists a function the print does not declare
        is one), or reaches a function with no named body while the print
        holds a definition the rule cannot name (review 8)."""
        if not fns:
            return None, "the row names no function"
        miss = [fn for fn in fns if fn not in self.bodies]
        if miss:
            return None, f"the print defines no {miss[0]}"
        seen, todo = set(), list(fns)
        while todo:
            fn = todo.pop()
            if fn in seen:
                continue
            seen.add(fn)
            for s, e in self.bodies.get(fn, []):
                names, why = self.calls_of(s, e)
                if why:
                    return None, f"{fn}: {why}"
                if self.unnamed:
                    nobody = sorted(n for n in names if n not in self.bodies)
                    if nobody:
                        # With a definition the rule cannot name in the print,
                        # a function it reaches without a named body may be
                        # that one (review 8, finding 2).
                        return None, (f"{fn}: it reaches {nobody[0]}, which has no body the rule can name while "
                                      "the print holds a definition the rule cannot name")
                todo += sorted(names - seen)
        return seen, None


class ConfTrust:
    """C-V19 on the annotations (configuration-requirements.md §3.2, N and
    *The clauses*; maintainer ruling, implementation review 1): read in the
    verified print of the run of each banked row (`<log>.print.c`, bound by
    the print-sha256 of its cc-out: line, as C-V15 rule 5 reads it), which
    holds what Frama-C elaborated after the preprocessing (the -D words,
    the macros in annotations, the force-included files, ghost code and the
    insertions). The source scan (ConfSource) gives the citations, bound by
    owner, and early WARN lines."""

    def __init__(self, d, reg, cv, tcb, cat, fmt, model, read_source=True):
        self.d, self.reg, self.cv, self.cat, self.fmt, self.model = d, reg, cv, cat, fmt, model
        self.kinds = {r["id"]: r["kind"] for r in tcb}
        self.stmt = {r["id"]: conf_norm(r["statement"]) for r in tcb}
        self.objs = reg.runtime()
        self.fails, self.info, self.warn = [], [], []
        self.read_source = read_source

    def covered(self, x, r):
        return conf_covered(self.d, self.model, self.fmt, self.stmt.get(x, ""), r)

    def banked(self):
        return [r for r in self.cat if r["status"] in ("PROVEN", "CONFORMS") and r["unit"] != "-"]

    def prints_of(self, r):
        """[(log, print path or None, why)] of the recipe logs of a row."""
        out = []
        logs = row_logs(r, self.cv.ver)[0] if r["evidence"] not in ("-", "") else []
        if not logs:
            return [(None, None, "the row names no recipe log")]
        for log in logs:
            log = os.path.normpath(log)
            pr = self.cv.prints.get(log)
            why = None if pr else (self.cv.unverified.get(log) or (
                "the log does not exist" if not os.path.isfile(log) else "no record of it is checked"))
            out.append((log, pr, why))
        return out

    def run(self):
        if not self.reg.rows:
            return self
        bodies = [body for f in self.cv.files.values() for _, _, body in f.annots]
        for _, (_, blocks) in sorted(self.cv.ins.items()):
            bodies += [ann[3:-2] if ann.startswith("/*@") and ann.endswith("*/") else ann for _, _, _, ann in blocks]
        macros = dict(self.cv.macros)
        for name, val in conf_dwords(self.d):
            macros.setdefault(name, []).append(val)
        names0 = ConfNames(self.objs, conf_logic_defs(bodies), macros)
        src = ConfSource(self.cv, names0, self.cv.keys) if self.objs else None
        if src is not None:
            # The -D words and the overlay's #define of a runtime object.
            self.fails += src.fails
            if self.read_source:
                self.warn += src.warn
        parsed = {}
        for r in self.banked():
            for log, pr, why in self.prints_of(r):
                if pr is None:
                    self.fails.append(f"catalogue {r['id']}: {r['status']} while {log or '-'}: no verified print of "
                                      f"the run ({why}): C-V19 reads the clauses and the build objects in "
                                      "<log>.print.c")
                elif pr not in parsed:
                    parsed[pr] = ConfPrint(pr, read(pr))
        for o in self.reg.rows:
            if o["time"] == "build":
                self.fails += conf_build_print(o, parsed.values())
        if not self.objs:
            return self
        restr, sel = {}, {}
        for r in self.banked():
            for log, pr, _ in self.prints_of(r):
                if pr is not None:
                    sel[pr] = sel.get(pr) or conf_selects(log)
        for pr in sorted(parsed):
            nowp = conf_no_wp(parsed[pr])
            if nowp:
                sel[pr] = ConfSel.no_wp(nowp)
            restr[pr] = self.read_print(parsed[pr], src, sel.get(pr))
        for r in self.banked():
            cell = [] if r["tcb"] == "-" else r["tcb"].split()
            fns = self.cv.fns.get(r["id"], [])
            for log, pr, _ in self.prints_of(r):
                if pr is None:
                    continue
                reach, rwhy = parsed[pr].reach(fns)
                if reach is None and rwhy:
                    self.info.append(f"catalogue {r['id']}: {pr}: the proof rests on every function of the print "
                                     f"({rwhy})")
                S = sel.get(pr)
                if S:
                    # A function of the reach the run does not prove: its
                    # termination, its `exits` and the preconditions of its
                    # calls back the proof of its callers, whether or not it
                    # reads the switch itself (`if (allow_reopen) mid();` with
                    # `mid` a loop that does not end). So when any function of
                    # the reach reads a runtime object, each one the selection
                    # leaves out fails the row (reviews 5 and 6).
                    P = parsed[pr]
                    names = ConfNames(self.objs, P.ldefs, {})
                    scope = sorted(f_ for f_ in (reach if reach is not None else P.bodies) if f_ in P.bodies)
                    readers = {}
                    for f_ in scope:
                        objs = names.named([P.f.lex[a:b] for a, b in P.bodies[f_]], logic=False)
                        if objs:
                            readers[f_] = objs
                    # A definition the rule cannot name is in the whole-print
                    # scope (a call of it by name gives an unknown reach): read
                    # as left out, its body read for readers (review 7).
                    unnamed = []
                    if reach is None:
                        for a, b in P.unnamed:
                            ln = f"the definition at {pr}:{P.f.line(a)}"
                            unnamed.append(ln)
                            objs = names.named([P.f.lex[a:b]], logic=False)
                            if objs:
                                readers[ln] = objs
                    if readers:
                        rd = ", ".join(f"{f_} reads " + ", ".join(f"{o['object']} ({o['set_by']})" for o in os_)
                                       for f_, os_ in sorted(readers.items()))
                        for ln in unnamed:
                            self.fails.append(
                                f"catalogue {r['id']}: {r['status']} while its proof rests on {ln}, a function "
                                f"C-V19 cannot name, which the whole print holds ({rd}): the run selects goals with "
                                f"{S.desc()}, which C-V19 cannot compare with it, so its termination and the "
                                "preconditions of its calls are hypotheses (the exit is a run without that selection, "
                                "never a configuration row)")
                        for fn in scope:
                            if S.fn_ok(fn):
                                continue
                            self.fails.append(
                                f"catalogue {r['id']}: {r['status']} while its proof rests on {pr}, {fn}, which "
                                f"{'its proof reaches' if reach is not None else 'the whole print holds'} ({rd}): "
                                f"{S.leaves(fn)}, so its termination and the preconditions of its calls are "
                                f"hypotheses ({S.exit()})")
                for line, fn, glob, conf in restr[pr]:
                    if not glob and reach is not None and fn not in reach:
                        continue
                    for x in sorted(conf):
                        if x not in cell:
                            self.fails.append(f"catalogue {r['id']}: {r['status']} while its proof rests on {pr}:"
                                              f"{line}, which cites {x} (the print of its run"
                                              + (", a global annotation" if glob else f", {fn} and its callees")
                                              + "); its tcb cell does not name it")
                        else:
                            why = self.covered(x, r)
                            if why:
                                self.fails.append(f"catalogue {r['id']}: not covered by {x}: {why} (a new property "
                                                  "is a new proposal)")
        return self

    def read_print(self, P, src, sel=None):
        """The clauses of one print that restrict a runtime object: the
        lines of their checks, and [(line, function, global?, {configuration
        rows})] for the rows that rest on them. `sel` (a ConfSel, or None):
        the goal selection of the run; a clause on a positive list whose
        goal the run does not generate is read as restricting, a contract
        of a function the run does not prove as assumed (review 3, finding
        2)."""
        names = ConfNames(self.objs, P.ldefs, {})
        out = []
        contracts, notes = {}, {}
        def body_objs(fn):
            texts = [P.f.lex[s_:e_] for s_, e_ in P.bodies.get(fn, [])]
            return names.named(texts, logic=False) if texts else []

        for line, kind, owner, fn, body in P.annotations():
            where = f"{P.path}:{line}"
            left_out = None       # why the run proves no clause of it
            if kind == "contract":
                if owner is None:
                    self.fails.append(f"{where}: a contract whose function cannot be named in the print (one "
                                      "declarator, a plain name), while the register holds a runtime object: C-V19 "
                                      "cannot read what it assumes")
                    continue
                proved = fn in P.bodies and self.cv.keys is not None and fn in self.cv.keys
                if proved and sel and not sel.fn_ok(fn):
                    left_out = sel.leaves(fn)
                kind = "contract" if proved and not left_out else "assumed"
                contracts.setdefault(fn, []).append((kind, body, where))
            elif kind in ("stmt", "ghostcode") and fn:
                notes.setdefault(fn, []).append((kind, body, where))
                if kind == "stmt" and sel and not sel.fn_ok(fn):
                    left_out = sel.leaves(fn)
            if kind in ("stmt", "ghostcode") and fn is None:
                if kind == "ghostcode" or sel or any(conf_restricts("stmt", w, t) for w, t, _, _ in cv_clauses(body)):
                    self.fails.append(f"{where}: an annotation inside a definition C-V19 cannot name (one "
                                      "declarator, a plain name), while the register holds a runtime object: the "
                                      "paths it restricts are not known")
                continue
            fobjs = []
            if kind in ("assumed", "stmt", "ghostcode", "contract") and fn:
                # An assumed contract names every runtime object of its
                # function (clause 2); a statement annotation that restricts
                # restricts the paths of the body it is in, so it names every
                # runtime object that body reads (an `admit \false` under a
                # branch on the switch); so does ghost code in the body that
                # is not plain or reads a runtime object (a ghost loop that
                # does not end under a branch on the switch), a `terminates`
                # other than `\true` of a proved contract, and a clause whose
                # goal the run leaves out (its callers assume it).
                fobjs = body_objs(fn)
                if kind == "assumed":
                    fobjs += [o for o in src.fn_objects(fn) if o not in fobjs]
            hits, on, cut = [], set(), False
            if kind == "ghostcode":
                code = re.sub(r"/@.*?@/", " ", body, flags=re.S)
                objs = names.named([code])
                if not cv_ghost_plain(body) or objs:
                    objs += [o for o in fobjs if o not in objs]
                    if objs:
                        hits.append(("ghost code", objs, code))
            else:
                for w, t, _ in conf_clauses_bhv(body):
                    objs = names.named([t])
                    restricts = conf_restricts(kind, w, t)
                    wide = kind == "assumed" or (kind == "stmt" and restricts)
                    proved_w = w in (CONF_PROVED_CONTRACT if kind == "contract" else CONF_PROVED_STMT)
                    if not restricts and proved_w and kind in ("contract", "stmt") and left_out:
                        restricts = wide = cut = True
                    if kind == "contract" and w == "terminates" and not re.fullmatch(
                            r"terminates\s+\\true\s*;?", t.strip()):
                        wide = True
                    if wide:
                        objs += [o for o in fobjs if o not in objs]
                    if not objs:
                        continue
                    if w == "assumes":
                        on |= {o["object"] for o in objs}
                    if restricts:
                        hits.append((w or t[:12], objs, t))
            if kind in ("contract", "assumed", "stmt"):
                conf_behaviours(body, on, where, self.fails, self.info)
            if not hits:
                continue
            what = {"contract": f"the contract of {fn}", "assumed": f"the assumed contract of {fn}",
                    "stmt": f"an annotation in the body of {fn}", "ghostcode": f"ghost code in the body of {fn}",
                    "ghost": "a ghost declaration", "global": "a global annotation"}[kind]
            if left_out or cut:
                what += f" ({left_out}: {sel.exit()})"
            if kind == "global":
                for w, objs, t in hits:
                    gname = conf_global_name(t)
                    out += self.bind(where, line, None, True, ("global", gname) if gname else None, src,
                                     [(w, objs, t)], what)
            else:
                out += self.bind(where, line, fn, kind == "ghost", owner, src, hits, what)
        self.one_call_away(P, names, contracts, notes)
        return out

    def one_call_away(self, P, names, contracts, notes):
        """WARN (review 2, finding 4; review 3, finding 3): a function whose
        body reads a runtime object calls a function whose assumed contract
        holds an `ensures` that is constant false (`\\false`, `1 == 0`,
        `0`, a predicate defined so), or whose body holds an `admit`, a
        `\\false` or ghost code that is not plain: a clause that names no
        object may cut the paths of a branch on the switch, one call away.
        The literal forms only, one call deep; which branch the call is
        under is Gate Φ's (check 3), which reads every assumed contract and
        every ghost assignment under a branch on the switch."""
        for fn in sorted(P.bodies):
            texts = [P.f.lex[s:e] for s, e in P.bodies[fn]]
            if not names.named(texts, logic=False):
                continue
            callees = set()
            for s, e in P.bodies[fn]:
                callees |= P.calls_of(s, e)[0]
            for g in sorted(callees - {fn}):
                why = None
                for kind, body, where in contracts.get(g, []):
                    if kind == "assumed" and (re.search(r"\\false\b", body) or any(
                            w == "ensures" and conf_const_false(t, P.ldefs) for w, t, _, _ in cv_clauses(body))):
                        why = f"its assumed contract holds a constant-false clause ({where})"
                        break
                for kind, body, where in [] if why else notes.get(g, []):
                    if kind == "ghostcode" and not cv_ghost_plain(body):
                        why = f"its body holds ghost code that is not plain ({where})"
                        break
                    if re.search(r"\badmit\b|\\false\b", body):
                        why = f"its body holds an admit or a \\false ({where})"
                        break
                if why:
                    self.warn.append(f"{P.path}: {fn} reads a runtime object of the register and calls {g}: {why}; "
                                     "if the call is under a branch on the switch, that clause restricts the "
                                     "switch and must cite its configuration row (Gate Φ check 3)")

    def bind(self, where, line, fn, glob, owner, src, hits, what):
        names = "; ".join(f"`{w}` on " + ", ".join(f"{o['object']} ({o['set_by']})" for o in objs)
                          for w, objs, _ in hits)
        if owner is None or owner[1] is None or owner not in src.cites:
            self.fails.append(f"{where}: {what} restricts a runtime object ({names}), and no annotation of the files "
                              "read binds to it (by its function or its name): its citation cannot be read")
            return []
        cited = [x for x in dict.fromkeys(src.cites[owner]) if x in self.kinds]
        conf = [x for x in cited if self.kinds[x] == "configuration"]
        if not conf:
            self.fails.append(f"{where}: {what} restricts a runtime object ({names}) and cites no configuration row "
                              f"(the annotations of {owner[0]} {owner[1]} in the files read cite "
                              f"{' '.join(cited) or 'none'})")
            return []
        if owner[0] != "body":
            for x in cited:
                if self.kinds[x] != "configuration":
                    self.fails.append(f"{where}: {what} restricts a runtime object ({names}) and cites {x}, which is "
                                      f"not a configuration row (kind {self.kinds[x]})")
        objs = {o["object"]: o for _, os_, _ in hits for o in os_}
        for o in objs.values():
            if not any(x in o["ids"] for x in conf):
                self.fails.append(f"{where}: {what} restricts {o['object']}, and no row it cites is in its evaluated "
                                  f"cell ({o['where_']})")
        rel = {x for x in conf if any(x in o["ids"] for o in objs.values())}
        if owner[0] != "body":
            for x in conf:
                if x not in rel:
                    self.fails.append(f"{where}: {x} is in the evaluated cell of no object {what} names")
        for o in objs.values():
            got = [x for x in conf if x in o["ids"]]
            if got:
                self.info.append(f"{where}: {what} restricts {o['object']} under {' '.join(got)}")
        return [(line, fn, glob, rel)] if rel else []


def conf_clauses_bhv(body):
    """[(first word, text, behaviour or None)] of an annotation: the clauses
    after `behavior <name>:` are of that behaviour, `complete` and
    `disjoint` and the clauses before the first behaviour of the default
    one."""
    out = []
    parts = re.split(r"\bbehavior\s+(\w+)\s*:", body)
    for k in range(0, len(parts), 2):
        bhv = parts[k - 1] if k else None
        for w, t, _, _ in cv_clauses(parts[k]):
            out.append((w, t, None if w in ("complete", "disjoint") else bhv))
    return out


def conf_const_false(t, ldefs):
    """Whether the predicate of an `ensures` (text t) is constant false:
    `\\false`, `0`, `1 == 0`, a predicate of no parameter defined so."""
    m = re.match(r"\s*ensures\s+(?:[A-Za-z_]\w*\s*:(?!:)\s*)?(.*?);?\s*$", t, re.S)
    e = m.group(1) if m else t
    for _ in range(8):
        changed = False
        if len(e) > 400:
            return False    # the evaluator refuses it: no expansion beyond (review 5, finding 3)
        for w in set(re.findall(r"(?<![\\\w])[A-Za-z_]\w*", e)):
            for d in ldefs.get(w, []):
                dm = re.match(r"\s*predicate\s+" + re.escape(w) + r"\s*(?:\{[^}]*\})?\s*=\s*(.*?);?\s*$", d, re.S)
                if dm:
                    rep_ = "(" + dm.group(1) + ")"
                    e = re.sub(r"(?<![\\\w])" + re.escape(w) + r"(?!\w)", lambda _m, r_=rep_: r_, e)
                    if len(e) > 400:
                        return False
                    changed = True
                    break
        if not changed:
            break
    v = conf_eval(e)
    return v is not None and not v


CONF_EVAL_TOK = re.compile(r"\s*(0[xX][0-9a-fA-F]+|\d+|\\true|\\false|<<|>>|<=|>=|==|!=|&&|\|\||[-+*/%<>!~()])")


def conf_eval(e):
    """The value of a constant ACSL expression of integers, \\true and
    \\false with the C operators, or None (anything else, a number of 64
    bits or more, a shift by 64 or more, a nesting deeper than 32, a text
    longer than 400 characters, a division by zero). No eval."""
    if len(e) > 400:
        return None
    toks, i = [], 0
    while i < len(e):
        m = CONF_EVAL_TOK.match(e, i)
        if not m:
            if e[i:].strip() == "":
                break
            return None
        toks.append(m.group(1))
        i = m.end()
    lim = 1 << 64
    pos = [0]

    def peek():
        return toks[pos[0]] if pos[0] < len(toks) else None

    def take():
        pos[0] += 1
        return toks[pos[0] - 1]

    def chk(v):
        if isinstance(v, bool):
            return v
        if v is None or abs(v) >= lim:
            raise ValueError
        return v

    # One level for the comparisons: ACSL chains them (`a == b == c` is
    # `a == b && b == c`; review 5, finding 4); a chain that mixes `<` with
    # `>` gives no answer.
    cmps = ("==", "!=", "<", "<=", ">", ">=")
    levels = [("||",), ("&&",), cmps, ("<<", ">>"), ("+", "-"), ("*", "/", "%")]

    def unary(d):
        if d > 32:
            raise ValueError
        t = take() if peek() is not None else None
        if t is None:
            raise ValueError
        if t == "(":
            v = binary(0, d + 1)
            if peek() != ")":
                raise ValueError
            take()
            return v
        if t in ("!", "-", "~", "+"):
            v = unary(d + 1)
            if t == "!":
                return not v
            if isinstance(v, bool):
                v = int(v)
            return chk({"-": -v, "~": ~v, "+": v}[t])
        if t == "\\true":
            return True
        if t == "\\false":
            return False
        if re.fullmatch(r"0[xX][0-9a-fA-F]+|\d+", t):
            return chk(int(t, 0) if not re.fullmatch(r"0\d+", t) else int(t, 8))
        raise ValueError

    def chain(d):
        v = binary(3, d)
        ops, vals = [], [v]
        while peek() in cmps:
            ops.append(take())
            vals.append(binary(3, d))
        if not ops:
            return v
        if any(o in ("<", "<=") for o in ops) and any(o in (">", ">=") for o in ops):
            raise ValueError
        out = True
        for o, x, y in zip(ops, vals, vals[1:]):
            x, y = int(x), int(y)
            out = out and {"==": x == y, "!=": x != y, "<": x < y, "<=": x <= y, ">": x > y, ">=": x >= y}[o]
        return out

    def binary(k, d):
        if k == len(levels):
            return unary(d)
        if k == 2:
            return chain(d)
        v = binary(k + 1, d)
        while peek() in levels[k]:
            op = take()
            w = binary(k + 1, d)
            if op == "||":
                v = bool(v) or bool(w)
            elif op == "&&":
                v = bool(v) and bool(w)
            else:
                x, y = int(v), int(w)
                if op in ("<<", ">>"):
                    if y < 0 or y >= 64:
                        raise ValueError
                    v = chk(x << y if op == "<<" else x >> y)
                elif op in ("/", "%"):
                    if y == 0:
                        raise ValueError
                    q = abs(x) // abs(y) * (1 if (x < 0) == (y < 0) else -1)
                    v = chk(q if op == "/" else x - q * y)
                else:
                    v = {"==": x == y, "!=": x != y, "<": x < y, "<=": x <= y, ">": x > y, ">=": x >= y,
                         "+": x + y, "-": x - y, "*": x * y}[op]
                    v = chk(v)
        return v

    try:
        v = binary(0, 0)
    except (ValueError, IndexError, TypeError):
        return None
    return v if pos[0] == len(toks) else None


# The options of cc-run-options.txt that select goals (their reason starts
# with `select`; a test compares the two): compared by name exactly, so a
# resource option such as -wp-fct-timeout is not one (review 4, finding 3).
CONF_SEL_OPTS = ("prop", "fct", "skip-fct", "bhv")


class ConfSel:
    """The goal selection of a run record, or a print that holds `no_wp`
    (reviews 4 and 5). `-wp-fct` and `-wp-skip-fct` select by function name:
    a function they leave out proves nothing (its contract, its body, its
    termination, the preconditions of its calls). Any `-wp-prop` or
    `-wp-bhv`, a value the rule cannot read, or a `no_wp` in the print:
    the run proves nothing for C-V19 (`bad`): WP drops goals that are no
    clause of the print (termination, call-site preconditions) in ways the
    rule does not emulate."""

    def __init__(self, argv):
        self.opts, self.words, self.bad, self.kind = [], [], None, "select"
        i = 0
        while i < len(argv):
            x = argv[i]
            m = re.fullmatch(r"-wp-(" + "|".join(CONF_SEL_OPTS) + r")(?:=(.*))?", x, re.S) if isinstance(x, str) \
                else None
            if m is None:
                i += 1
                continue
            val = m.group(2)
            if val is None:
                if i + 1 >= len(argv) or not isinstance(argv[i + 1], str):
                    self.bad = f"-wp-{m.group(1)} with no value"
                    break
                val = argv[i + 1]
                i += 1
            items = [v.strip() for v in val.split(",") if v.strip()]
            if m.group(1) in ("prop", "bhv"):
                self.bad = f"-wp-{m.group(1)}={val}"
            elif not items or any(not re.fullmatch(r"[A-Za-z_]\w*", v) for v in items):
                self.bad = f"a value of -wp-{m.group(1)} C-V19 cannot read ({val})"
            self.opts.append((m.group(1), items))
            self.words.append(f"-wp-{m.group(1)}={val}")
            i += 1

    @classmethod
    def no_wp(cls, what):
        sel = cls([])
        sel.bad, sel.kind = what, "no_wp"
        return sel

    def __bool__(self):
        return bool(self.opts or self.bad)

    def desc(self):
        return self.bad or " ".join(self.words)

    def fn_ok(self, fn):
        if self.bad:
            return False
        return all(fn in v for o, v in self.opts if o == "fct") and \
            not any(fn in v for o, v in self.opts if o == "skip-fct")

    def leaves(self, fn):
        if self.kind == "no_wp":
            return f"the print holds {self.bad}, for which WP generates no goal, so C-V19 reads no goal of {fn} as proved"
        if self.bad:
            return f"the run selects goals with {self.bad}, so C-V19 reads no goal of {fn} as proved"
        return f"the run selects goals with {self.desc()}, which leaves {fn} out"

    def exit(self):
        if self.kind == "no_wp":
            return "the exit is to remove the no_wp, never a configuration row"
        if self.bad:
            return ("the exit is a run without that selection (the reading of the goals of the run's bound WP "
                    "report by C-V19 is a follow-up), never a configuration row")
        return ("the exit is to name the function in -wp-fct (and not in -wp-skip-fct), or a run without that "
                "selection (the reading of the goals of the run's bound WP report by C-V19 is a follow-up), "
                "never a configuration row")


def conf_no_wp(P):
    """What makes WP leave goals out on every run in the print P: a label
    `no_wp` on any clause or annotation (a callee's `requires` included),
    a behaviour or a function named `no_wp`; or None."""
    for a, b, body in P.f.annots:
        if re.search(r"(?<![\w\\])no_wp\s*:(?!:)", body):
            return f"a clause labelled no_wp ({P.path}:{P.f.line(a)})"
        if re.search(r"\bbehavior\s+no_wp\b", body):
            return f"a behaviour named no_wp ({P.path}:{P.f.line(a)})"
    if "no_wp" in P.fnames:
        return "a function named no_wp"
    return None


def conf_selects(log):
    """The goal selection (ConfSel) of the last run record of `log`, or
    None when it selects nothing out."""
    try:
        recs = cv18_records(read(log))
    except OSError:
        return None
    if not recs:
        return None
    try:
        argv = json.loads(recs[-1][3])
    except ValueError:
        argv = None
    if not isinstance(argv, list):
        sel = ConfSel([])
        sel.bad = "a frama-c-run: line that cannot be read"
        return sel
    sel = ConfSel(argv)
    return sel if sel else None


CONF_SCALAR = frozenset("char short int long unsigned signed _Bool float double".split())


def conf_build_print(o, prints):
    """The build row `o` in every verified print: a macro (the print does not
    hold the name), an enumerator, or a `const`-qualified object of
    arithmetic or enum type with a constant initialiser, whose address is
    never taken and which is never written (maintainer ruling,
    implementation review 1)."""
    out = []
    if o["kind"] != "id":
        return out
    name = o["name"]
    word = re.compile(r"(?<![\w.>])" + re.escape(name) + r"(?!\w)")
    for P in prints:
        f, c = P.f, P.f.code
        hits = [m.start() for m in word.finditer(c)]
        if not hits:
            continue
        at = f"{o['where_']}: {o['object']} registered build, and {P.path}"
        enums = set()
        for m in re.finditer(r"\benum\b[^;{}()]*\{", c):
            k = f.close(m.end(), "{", "}")
            if k is None:
                continue
            enums |= set(re.findall(r"(?:(?<=\{)|(?<=,))\s*([A-Za-z_]\w*)\s*(?==|,|\})", c[m.end() - 1:k]))
            for x in re.finditer(r"(?:(?<=\{)|(?<=,))\s*(" + re.escape(name) + r")\s*(?==|,|\})", c[m.end() - 1:k]):
                hits = [h for h in hits if h != m.end() - 1 + x.start(1)]
        if name in enums:
            if hits:
                bad = [h for h in hits if re.match(r"\s*(?:[-+*/%&|^]|<<|>>)?=(?!=)|\s*(?:\+\+|--)", c[h + len(name):])]
                if bad:
                    out.append(f"{at}:{f.line(bad[0])}: an enumerator that is assigned")
            continue
        decl = None
        for h in hits:
            if f.depth_at(h) != 0:
                continue
            s = max(c.rfind(";", 0, h), c.rfind("}", 0, h)) + 1
            e = c.find(";", h)
            seg = c[s:e if e >= 0 else len(c)]
            if re.search(r"\(", seg[:h - s]):
                continue
            decl = (s, e, seg, h)
            break
        if decl is None:
            out.append(f"{at}: holds {name}, and no declaration of it at file scope: not a macro, an enumerator or a "
                       "const object of the unit")
            continue
        s, e, seg, h = decl
        m = re.fullmatch(r"\s*((?:(?:static|extern|const|volatile|signed|unsigned|char|short|int|long|_Bool|float|"
                         r"double|enum\s+\w+|[A-Za-z_]\w*)\s+)*?)" + re.escape(name) + r"\s*=\s*([^;]*?)\s*", seg)
        typ = m.group(1).split() if m else []
        why = None
        if not m:
            why = "its declaration is not `<type> const <name> = <constant>`"
        elif "const" not in typ or "volatile" in typ or "extern" in typ:
            why = "it is not a const object defined in the unit (no const, volatile, or extern)"
        elif "*" in seg[:h - s] or "[" in seg:
            why = "it is a pointer or an array (only the object itself, of arithmetic type, is build-time)"
        else:
            base = [t for t in typ if t not in ("static", "const")]
            ok = base and all(t in CONF_SCALAR or t == "enum" for t in base) or (
                len(base) == 2 and base[0] == "enum") or (len(base) == 1 and conf_scalar_typedef(c, base[0]))
            init = re.sub(r"\(\s*(?:(?:unsigned|signed|char|short|int|long|_Bool|float|double|const)\s*)+\)", " ",
                          m.group(2))
            words = set(CV_WORD.findall(re.sub(r"\b0[xX][0-9a-fA-F]+[uUlL]*|\b\d+(?:\.\d*)?(?:[eE][+-]?\d+)?"
                                               r"[uUlLfF]*|'(?:[^'\\]|\\.)*'", " ", init))) - enums
            if not ok:
                why = f"its type {' '.join(base)} is not arithmetic or an enum"
            elif words or not init.strip() or re.search(r"[^\w\s()+\-*/%<>&|^~!?:'.]", init):
                why = f"its initialiser {m.group(2)!r} is not a constant expression"
        if why:
            out.append(f"{at}:{f.line(h)}: {why}")
            continue
        for x in hits:
            if x == h:
                continue
            before = c[:x].rstrip()
            if before.endswith("&") and not before.endswith("&&"):
                out.append(f"{at}:{f.line(x)}: its address is taken (it can be written through a pointer)")
                break
            if re.match(r"\s*(?:[-+*/%&|^]|<<|>>)?=(?!=)|\s*(?:\+\+|--)", c[x + len(name):]) or \
                    before.endswith(("++", "--")):
                out.append(f"{at}:{f.line(x)}: it is written")
                break
        for a, _, body in f.annots:
            if re.search(r"(?<!&)&\s*" + re.escape(name) + r"(?!\w)", body):
                out.append(f"{at}:{f.line(a)}: an annotation takes its address")
                break
    return out


def conf_scalar_typedef(code, t, depth=0):
    m = re.search(r"\btypedef\s+([^;{}]*?)\b" + re.escape(t) + r"\s*;", code)
    if not m or depth > 8:
        return False
    base = m.group(1).split()
    base = [x for x in base if x != "const"]
    if base and all(x in CONF_SCALAR for x in base):
        return True
    return len(base) == 1 and conf_scalar_typedef(code, base[0], depth + 1)


CONF_DWORD = re.compile(r"(?<![\w-])(?:-D|--define-macro=?)[\s'\"\\]*([A-Za-z_]\w*)"
                        r"(?:=('[^']*'|\"[^\"]*\"|[^\s'\",\]]*))?")


def conf_dwords(d):
    """[(name, value)] of the -D words of pp-args.tsv, verify.sh and the
    cmds of oracles.wp (`--define-macro` too)."""
    out = []
    for _, text in conf_option_texts(d)[0]:
        for m in CONF_DWORD.finditer(text):
            out.append((m.group(1), m.group(2) or "1"))
    return out


def conf_option_texts(d):
    """([(name, text)], problems): verify.sh, pp-args.tsv and each cmd of
    oracles.wp (a cmd that is not a string is a problem: it cannot be
    read)."""
    texts, probs = [], []
    for n in ("verify.sh", "pp-args.tsv"):
        p = os.path.join(d, n)
        if os.path.isfile(p):
            texts.append((n, read(p)))
    toe = Campaign(d[:-5]).toe() if d.endswith("-acsl") else {}
    oracles = toe.get("oracles") if isinstance(toe, dict) else None
    wp = oracles.get("wp") if isinstance(oracles, dict) else None
    for k, e in enumerate(wp if isinstance(wp, list) else []):
        if isinstance(e, dict) and isinstance(e.get("cmd"), str):
            texts.append((f"toe.json oracles.wp[{k}]", e["cmd"]))
        else:
            probs.append(f"toe.json oracles.wp[{k}]: its cmd is not a string, so its options cannot be read")
    return texts, probs


def conf_options(d, reg):
    """C-V19, the options: no -main in a Frama-C command of the overlay, no
    -D of a runtime object and no -D whose value names one, in its parsing
    options (pp-args.tsv), in verify.sh or in a cmd of oracles.wp (all
    three are read, whether or not the campaign is on bin/cc-insert.sh run:
    the stricter reading)."""
    out = []
    objs = reg.runtime()
    if not objs:
        return out
    texts, probs = conf_option_texts(d)
    out += probs
    main = re.compile(r"(?<![\w-])-main(?!\w)")
    names = {o["name"]: o for o in objs}
    for n, text in texts:
        for ln, l in enumerate(text.split("\n"), start=1):
            if n != "pp-args.tsv" and main.search(l):
                out.append(f"{n}:{ln}: -main: WP would assume the initial values of the globals, a runtime "
                           "object's included (-main never banks; -lib-entry is the only entry option)")
            for m in CONF_DWORD.finditer(l):
                if m.group(1) in names:
                    out.append(f"{n}:{ln}: a -D of the runtime object {names[m.group(1)]['object']} fixes its value")
                for w in CV_WORD.findall(m.group(2) or ""):
                    if w in names:
                        out.append(f"{n}:{ln}: the -D of {m.group(1)} names the runtime object "
                                   f"{names[w]['object']} in its value")
    return out


def conf_overlay(d, model, tcb, cat, cv, read_c, ver):
    """(C-V12 lines, C-V19 fails, C-V19 warns, C-V19 infos) of an overlay.
    `read_c` False (--state): the clauses are read all the same, in the
    prints; the early warnings of the source are not printed."""
    c12, accepted = conf_c12(d, model, tcb, cat)
    f19, w19, i19 = [], [], []
    if model is None:
        return c12, f19, w19, i19
    reg = ConfRegister(d).read()
    conf_rows = [r for r in tcb if r["kind"] == "configuration"]
    if not d.endswith("-acsl"):
        if reg.present or conf_rows:
            f19.append(f"{d} is not named PREFIX-acsl: the campaign of its configuration rows is not found")
        return c12, f19, w19, i19
    c = Campaign(d[:-5])
    if not reg.present:
        h10 = [h for h in h10_rows(c, d) if h["cls"] == "configuration"]
        if conf_rows or h10:
            f19.append("no configuration register (configuration.tsv), while "
                       + ("tcb.tsv holds a configuration row" if conf_rows else
                          f"DECISIONS.md holds {h10[0]['id']} of class configuration"))
        else:
            w19.append("no configuration register")
        return c12, f19, w19, i19
    sdir = c.toe().get("source_dir")
    reg.check_where(sdir if isinstance(sdir, str) and sdir else None)
    f19 += reg.fails
    kinds = {r["id"]: r for r in tcb}
    named = {}
    for o in reg.rows:
        for x in o["ids"]:
            named.setdefault(x, []).append(o)
            if x not in kinds or kinds[x]["kind"] != "configuration":
                f19.append(f"{o['where_']}: evaluated names {x}, which is not a configuration row of tcb.tsv")
            elif x not in accepted:
                f19.append(f"{o['where_']}: evaluated names {x}, which C-V12 does not accept")
    for r in conf_rows:
        objs = named.get(r["id"], [])
        if len(objs) != 1:
            f19.append(f"tcb {r['id']}: a configuration row named by {len(objs)} evaluated cells of the register, "
                       "not one")
            continue
        o, st = objs[0], conf_norm(r["statement"])
        if not re.search(r"the operator keeps " + re.escape(o["set_by"]) + r" at ", st, re.I):
            f19.append(f"tcb {r['id']}: its statement does not say `the operator keeps {o['set_by']} at …` "
                       "(the set_by name of its object)")
        if o["name"] not in CV_WORD.findall(o["set_by"]) and re.search(r"(?<!\w)" + re.escape(o["name"]) + r"(?!\w)", st):
            f19.append(f"tcb {r['id']}: its statement names the C identifier {o['name']}; a statement names the "
                       f"object by its set_by name only ({o['set_by']})")
    f19 += conf_options(d, reg)
    fmt = depth_format(c.prefix)[0]
    for r in cat:
        for x in ([] if r["tcb"] == "-" else r["tcb"].split()):
            if x in kinds and kinds[x]["kind"] == "configuration":
                why = conf_covered(d, model, fmt, conf_norm(kinds[x]["statement"]), r)
                if why:
                    f19.append(f"catalogue {r['id']}: not covered by {x}: {why} (a new property is a new proposal)")
    if reg.rows and cat:
        try:
            if cv is None:
                cv = Callees(d, model, cat, tcb, ver)
            ct = ConfTrust(d, reg, cv, tcb, cat, fmt, model, read_source=read_c).run()
            f19 += ct.fails
            w19 += ct.warn
            i19 += ct.info
        except Exception as e:  # fail closed: a finding, never a silent pass
            f19.append(f"the files and prints of {d} cannot be read for the rule: {type(e).__name__}: {e}")
    return c12, list(dict.fromkeys(f19)), list(dict.fromkeys(w19)), list(dict.fromkeys(i19))


def cc24(c):
    """C-C24: PREFIX-cc7/environment-requirements.tsv is what the ledgers
    give, and the ST states each line under its pinned heading."""
    out = []
    ovd = c.overlay_dir() or f"{c.prefix}-acsl"
    want = []
    tp, cp = os.path.join(ovd, "tcb.tsv"), os.path.join(ovd, "catalogue.tsv")
    if os.path.isfile(tp) and os.path.isfile(cp):
        th, trows = tsv(tp)
        ch, crows = tsv(cp)
        tcb = [dict(zip(th or [], x)) for x in trows if th and len(x) == len(th)]
        cat = [dict(zip(ch or [], x)) for x in crows if ch and len(x) == len(ch)]
        named = set()
        for r in cat:
            if r.get("status") in ("PROVEN", "CONFORMS"):
                named |= set([] if r.get("tcb", "-") == "-" else r["tcb"].split())
        conf = [r for r in tcb if r.get("kind") == "configuration" and r["id"] in named]
        reg = ConfRegister(ovd).read()
        if conf and not reg.present:
            out.append(f"{ovd}/configuration.tsv is missing: the set_by name of a configuration row comes from it")
        for r in conf:
            objs = [o for o in reg.rows if r["id"] in o["ids"]]
            if len(objs) != 1:
                out.append(f"tcb {r['id']}: named by {len(objs)} evaluated cells of the register, not one")
                continue
            st = conf_norm(r["statement"])
            fmt = depth_format(c.prefix)[0]
            m = CONF_FORM_A.match(st) if isinstance(fmt, int) and fmt >= 2 else None
            want.append((m.group(1) if m else r["id"], objs[0]["set_by"], st, f"A{m.group(2)}" if m else "evaluation"))
    p = f"{c.cc7}/environment-requirements.tsv"
    have = []
    if os.path.isfile(p):
        probs, rows = rr_read_tsv(p, ["id", "set_by", "statement", "origin"])
        out += [f"environment-requirements.tsv: {x.split(': ', 1)[1] if x.startswith(p) else x}" for x in probs]
        have = [(r["id"], r["set_by"], conf_norm(r["statement"]), r["origin"]) for r in rows]
    elif want:
        out.append("environment-requirements.tsv is missing: one line per configuration row that a PROVEN or "
                   "CONFORMS catalogue row names")
    for w in want:
        if w not in have:
            out.append(f"environment-requirements.tsv: no line {chr(9).join(w)!r} (the ledgers give it)")
    for h in have:
        if h not in want:
            out.append(f"environment-requirements.tsv: the line of {h[0]} is not what the ledgers give")
    st_path = f"{c.cc7}/evidence/ASE/ST.md"
    text = md_visible(read(st_path)) if os.path.isfile(st_path) else ""
    sec = None
    lines = text.split("\n")
    for i, l in enumerate(lines):
        m = re.match(r"(#{1,6}) ", l)
        if m and "objectives for the operational environment" in l.casefold():
            body = []
            for x in lines[i + 1:]:
                mm = re.match(r"(#{1,6}) ", x)
                if mm and len(mm.group(1)) <= len(m.group(1)):
                    break
                body.append(x)
            sec = "\n".join(body)
            break
    for w in want:
        if sec is None:
            out.append(f"evidence/ASE/ST.md has no section `Security objectives for the operational environment`, "
                       f"which states {w[0]}")
            continue
        if not id_in(w[0], sec):
            out.append(f"evidence/ASE/ST.md, objectives for the operational environment: no {w[0]}")
        if not re.search(r"(?<![\w.-])" + re.escape(w[1]) + r"(?![\w-]|\.\w)", sec):
            out.append(f"evidence/ASE/ST.md, objectives for the operational environment: {w[0]} without the name "
                       f"the operator sees, {w[1]!r} (the C identifier is not accepted in its place)")
    return out



def cc17_h10(c, dall, P):
    """The C-C17 lines of the H10.<n> rows (see the call)."""
    out = []
    ovd = c.overlay_dir() or f"{c.prefix}-acsl"
    fmt = depth_format(c.prefix)[0]
    rows = h10_rows(c, ovd if os.path.isdir(ovd) else None)
    if any(r["_cells"][0] == "H10" for r in dall):
        out.append("DECISIONS.md: a plain H10 row (one H10.<n> per proposal)")
    status = {}
    for h in rows:
        hid, st, o = h["id"], h["status"], h["outcome"]
        if h["repeated"]:
            if hid not in status:
                out.append(f"DECISIONS.md: {hid} is on more than one row (one row per proposal; a new decision "
                           "replaces the row's cells)")
            status[hid] = "repeated"
            continue
        status.setdefault(hid, st)
        if h["hex"] is None:
            out.append(f"DECISIONS.md: {hid} Decision is not 'step-3 <trust|configuration> <object> [<12 hex>]'")
            continue
        if st == "ASSUMED":
            out.append(f"DECISIONS.md: {hid} ASSUMED: an H10.<n> row is PENDING until a person decides it")
        if st == "DECIDED" and not re.match(r"(accepted|rejected)(?![\w-])", o):
            out.append(f"DECISIONS.md: {hid} outcome {o!r}, not accepted or rejected")
        if h["cls"] != "configuration":
            continue
        if st == "DECIDED" and not conf_outcome_ok(o):
            out.append(f"DECISIONS.md: {hid} outcome {o!r}: class configuration takes accepted, rejected "
                       "property-stands or rejected intent-corrected")
        if st == "DECIDED" and isinstance(fmt, int) and fmt >= 2 and re.match(r"accepted(?![\w-])", o):
            out.append(f"DECISIONS.md: {hid} accepted, of class configuration in depth format 2: refused (a "
                       "requirement enters from a source, by rejected intent-corrected; "
                       "configuration-requirements.md Q7)")
        if not os.path.isfile(h["sheet"]) or os.path.islink(h["sheet"]):
            out.append(f"DECISIONS.md: {hid} has no sheet {h['sheet']}")
            continue
        # The form of the sheet (its first line, the seven sections, one
        # HTML rule for every class): sheet_info, printed by cc17_h10_more.
        if st == "PENDING" and (h["statement"] is None or conf_digest(h["statement"]) != h["hex"]):
            out.append(f"DECISIONS.md: {hid} PENDING with the digest {h['hex']}, not that of the Statement of "
                       f"its sheet ({conf_digest(h['statement'] or '')})")
    for r in dall:
        if not r["_cells"][0].startswith("L"):
            continue
        for gid in re.findall(r"GAP-[A-Z]+-\d+", r.get("Decision", "")):
            doc = P("gaps", gid + ".md")
            if not os.path.isfile(doc):
                continue
            for hid in sorted(set(H10_WORD.findall(read(doc)))):
                if status.get(hid) != "DECIDED":
                    out.append(f"DECISIONS.md: {r['_cells'][0]} rules on {gid}, whose document names {hid}, "
                               f"{status.get(hid) or 'no row'}: no ruling while the proposal is not decided")
    return out
# --- end of configuration requirements


# --------------------------------------------------------------------------
# The proposals of step 3 (design/step3-decisions.md): the reading of a
# sheet, what a proposal blocks (§3.4), rule C-V12 in general (§3.2: the
# kinds of class trust, tests (b) to (f); the part of kind configuration is
# conf_c12 above, the reserve of kind allocator is ALLOCATOR_RESERVED),
# C-C17 for every H10.<n> row (§3.1, §3.3), --proposals and the lines of
# --state (§3.4), and what --delta reads of them (§3.9).

TRUST_KINDS = ("compiler", "allocator", "toolchain", "binding")
# The reducibility each person-only kind may take (§3.2, the table).
PO_REDUCIBILITY = {"compiler": ("HARD", "IRREDUCIBLE"), "allocator": ("HARD",), "toolchain": ("HARD",),
                   "binding": ("HARD",), "configuration": ("IRREDUCIBLE",)}
# Kind toolchain is reserved in version 1 (Q8, decided): no row of it is
# accepted, whatever its H10.<n> says. A change of this constant is a change
# of the specification (a finding rule and an entry of cc-run-options.txt).
TOOLCHAIN_RESERVED = True
# The end of the notes cell of a verdict row that waits for proposals.
H10_WAITS = re.compile(r"(?:^|(?<=\s))waits:((?: H10\.[1-9][0-9]*)+)$")
H10_HTML = re.compile(r"<!--|<[A-Za-z/!?]")


def sheet_info(path, n=None, cls=None, obj=None):
    """The reading of a sheet (§3.3): {form: [what is wrong with its form],
    statement (raw, or None), norm, digest, blocks ([ids] of `Blocks`),
    blocks_bad ([lines that are no catalogue id]), resembles ({H10.<m>} of
    the `Resembles:` lines of `Why step 3 cannot close it`), acsl ([the
    normalised acsl blocks of the Statement]; None for one left open),
    nothing (`What would remove the need` starts with `nothing:`), evidence
    ([paths]), cls, obj, n (of its first line)}; None when no file."""
    if os.path.islink(path) or not os.path.isfile(path):
        return None
    first, secs, probs = sheet_read(path)
    info = {"form": list(probs), "cls": None, "obj": None, "n": None}
    m = SHEET_FIRST.match(first or "")
    if m:
        info["n"], info["cls"], info["obj"] = m.group(1), m.group(2), m.group(3)
    if not m or (n is not None and (m.group(1), m.group(2), m.group(3)) != (n, cls, obj)):
        info["form"].append(f"the first line is not '# H10.{n or '<n>'} \u2014 step-3 {cls or '<class>'} "
                            f"{obj or '<object>'} \u2014 <one line>'")
    names = [x for x in SHEET_HEADINGS if x in secs]
    if names != list(SHEET_HEADINGS) or list(secs) != list(SHEET_HEADINGS) or \
            any(not "".join(secs[x]).strip() for x in names):
        info["form"].append("not the seven sections, each once, in order, each not empty")
    try:
        raw = read(path)
    except OSError:
        raw = ""
    if H10_HTML.search(raw):
        info["form"].append("an HTML comment or tag (write `<` followed by a space in ACSL)")
    st = secs.get("## Statement")
    info["statement"] = None if st is None else "\n".join(st).strip("\n")
    info["norm"] = None if st is None else conf_norm(info["statement"])
    info["digest"] = None if st is None else conf_digest(info["statement"])
    lines = [l.strip() for l in secs.get("## Blocks", []) if l.strip()]
    info["blocks"] = [l for l in lines if re.fullmatch(r"T[1-9][0-9]*", l)]
    info["blocks_bad"] = [l for l in lines if not re.fullmatch(r"T[1-9][0-9]*", l)]
    info["resembles"] = set()
    for l in secs.get("## Why step 3 cannot close it", []):
        mm = re.fullmatch(r"\s*Resembles:((?:[ ,]+H10\.[1-9][0-9]*)+)\s*\.?\s*", l)
        if mm:
            info["resembles"] |= set(re.findall(r"H10\.[1-9][0-9]*", mm.group(1)))
    acsl, fence, buf = [], None, None
    for l in (info["statement"] or "").split("\n"):
        s = l.strip()
        if fence is None:
            mm = re.match(r"(`{3,}|~{3,})\s*([^\s`~]*)", s)
            if mm:
                fence, buf = mm.group(1), ([] if mm.group(2) == "acsl" else None)
            continue
        if s.startswith(fence) and not s[len(fence):].strip():
            if buf is not None:
                acsl.append(conf_norm("\n".join(buf)))
            fence, buf = None, None
            continue
        if buf is not None:
            buf.append(l)
    if fence is not None and buf is not None:
        acsl.append(None)
    info["acsl"] = acsl
    rem = [l.strip() for l in secs.get("## What would remove the need", []) if l.strip()]
    info["nothing"] = bool(rem) and rem[0].startswith("nothing:")
    info["evidence"] = [l.strip() for l in secs.get("## Evidence", []) if l.strip()]
    return info


def h10_idkey(x):
    """The order of catalogue ids: T<n> by n (ASCII digits only, the id's
    grammar), then any other text after them (C-V12 (e) fails it)."""
    return (0, int(x[1:]), "") if re.fullmatch(r"T[0-9]+", x, re.A) else (1, 0, x)


def h10_waits(notes):
    """[H10.<n>] a verdict row waits for, [] when its notes hold no `waits:`,
    None when they hold one that is not the end of the cell in the form
    `waits: H10.<n>[ H10.<m>…]`."""
    if not re.search(r"(?<![\w-])waits:", notes):
        return []
    m = H10_WAITS.search(notes)
    if not m or len(re.findall(r"(?<![\w-])waits:", notes)) != 1:
        return None
    return m.group(1).split()


def h10_blocked(ver):
    """{H10.<n>: (set of catalogue ids, {(unit, function): (valid, total) or
    None})}: what each proposal blocks, from the verdict rows that are not
    VERIFIED and whose notes wait for it (§3.4)."""
    out = {}
    for v in ver:
        if v.get("verdict") == "VERIFIED":
            continue
        for hid in h10_waits(v.get("notes", "")) or []:
            ids, pairs = out.setdefault(hid, (set(), {}))
            ids |= {x for x in v.get("SA#", "-").split("/") if x and x != "-"}
            key = (v.get("unit", ""), v.get("function", ""))
            m = re.fullmatch(r"([0-9]+)/([0-9]+)", v.get("goals", "").strip())
            cnt = (int(m.group(1)), int(m.group(2))) if m else None
            old = pairs.get(key)
            if key not in pairs or (cnt is not None and (old is None or cnt[1] > old[1])):
                pairs[key] = cnt
    return out


def h10_counts(pairs):
    """(open goals, functions, functions without a count)."""
    goals = sum(t - v for x in pairs.values() if x for v, t in [x])
    return goals, len(pairs), sum(1 for x in pairs.values() if x is None)


def ov_ledgers(ovd):
    """(tcb, catalogue, verdicts) rows of an overlay as dicts; [] for a file
    that is missing."""
    out = []
    for f in ("tcb.tsv", "catalogue.tsv", "verdicts.tsv"):
        p = os.path.join(ovd or "", f)
        if not ovd or not os.path.isfile(p):
            out.append([])
            continue
        h, rows = tsv(p)
        out.append([dict(zip(h, r)) for r in rows if h and len(r) == len(h)])
    return out


def h10_outcome_rest(h):
    """The words of a rejected outcome after its fixed words (§3.1)."""
    o = h["outcome"]
    if h["cls"] == "configuration":
        for w in CONF_OUTCOMES:
            if re.match(re.escape(w) + r"(?![\w-])", o):
                return o[len(w):]
    m = re.match(r"(accepted|rejected)(?![\w-])", o)
    return o[m.end():] if m else o


def h10_narrower(h):
    return bool(re.search(r"(?<![\w-])narrower(?![\w-])", h10_outcome_rest(h)))


def h10_resembled(h, rows, blocked):
    """[(H10.<m>, shared ids)] of the rejected rows of h's class whose
    frozen Blocks shares a row with h's Blocks (computed while h is PENDING,
    frozen once DECIDED). A proposal not yet decided is new whatever its
    number: every rejected row counts. Between decided rows, only a rejected
    row of a lower number counts (a broad statement accepted earlier does not
    fail when a narrower one is rejected later)."""
    mine = set(blocked.get(h["id"], (set(), {}))[0]) if h["status"] != "DECIDED" else \
        set((h["info"] or {}).get("blocks") or [])
    out = []
    for r in rows:
        if r is h or not r["rejected"] or r["cls"] != h["cls"] or r["repeated"]:
            continue
        if h["status"] == "DECIDED" and int(r["n"]) >= int(h["n"]):
            continue
        shared = mine & set((r["info"] or {}).get("blocks") or [])
        if shared:
            out.append((r["id"], sorted(shared, key=h10_idkey)))
    return out


def cc17_h10_more(c, rows):
    """The C-C17 lines of §3.1 and §3.3 that hold for every class: the sheet
    and its form, Evidence, Blocks (computed while PENDING, frozen and of the
    catalogue once DECIDED), one row per object not rejected, no digest of a
    rejected row, a narrower request, a resembling one."""
    out = []
    ovd = c.overlay_dir() or f"{c.prefix}-acsl"
    _, cat, ver = ov_ledgers(ovd if os.path.isdir(ovd) else None)
    cat_ids = {r.get("id") for r in cat}
    blocked = h10_blocked(ver)
    ok = [h for h in rows if not h["repeated"] and h["hex"] is not None]
    for h in ok:
        hid, info = h["id"], h["info"]
        if h["cls"] != "configuration":
            # The sheet and the PENDING digest of class configuration are
            # read by cc17_h10 itself; here those of class trust.
            if not os.path.isfile(h["sheet"]) or os.path.islink(h["sheet"]):
                out.append(f"DECISIONS.md: {hid} has no sheet {h['sheet']}")
                continue
            if h["status"] == "PENDING" and (h["statement"] is None or conf_digest(h["statement"]) != h["hex"]):
                out.append(f"DECISIONS.md: {hid} PENDING with the digest {h['hex']}, not that of the Statement of "
                           f"its sheet ({conf_digest(h['statement'] or '')})")
        if info is None:
            continue
        # The form, for every class: a sheet out of its form is never
        # current, and the person is told why (C-C17).
        out += [x if x.startswith(h["sheet"] + ":") else f"{h['sheet']}: {x}" for x in info["form"]]
        for x in info["blocks_bad"]:
            out.append(f"{h['sheet']}: the Blocks line {x!r} is not a catalogue id T<n>")
        for e in info["evidence"]:
            if os.path.isabs(e) or ".." in e.split("/") or not os.path.isfile(e) or os.path.islink(e):
                out.append(f"{h['sheet']}: Evidence {e!r} is not a relative path, with no `..`, of a regular file "
                           "of the project")
        if h["status"] == "PENDING":
            want = sorted(blocked.get(hid, (set(), {}))[0], key=h10_idkey)
            if sorted(info["blocks"], key=h10_idkey) != want or len(set(info["blocks"])) != len(info["blocks"]):
                out.append(f"{h['sheet']}: Blocks is {' '.join(info['blocks']) or 'empty'}, not what "
                           f"bin/cc-lint.sh --proposals computes from verdicts.tsv ({' '.join(want) or 'none'})")
        elif h["status"] == "DECIDED":
            for x in info["blocks"]:
                if x not in cat_ids:
                    out.append(f"{h['sheet']}: Blocks names {x}, which is no row of the catalogue")
    by_obj = {}
    for h in ok:
        if not h["rejected"]:
            by_obj.setdefault(h["obj"], []).append(h["id"])
    for obj, ids in sorted(by_obj.items()):
        if len(ids) > 1:
            out.append(f"DECISIONS.md: {' and '.join(ids)} name the object {obj}: at most one row per object is not "
                       "DECIDED rejected")
    rejected = [h for h in ok if h["rejected"]]
    for h in ok:
        for r in rejected:
            if r is h:
                continue
            if h["hex"] == r["hex"]:
                out.append(f"DECISIONS.md: {h['id']} has the digest {h['hex']} of {r['id']}, which is DECIDED "
                           "rejected")
                continue
            # A proposal not yet decided is checked against every rejected
            # row, whatever their numbers; a decided one against the
            # rejected rows of lower numbers only (h10_resembled).
            if h["rejected"] or r["cls"] != h["cls"] or \
                    (h["status"] == "DECIDED" and int(r["n"]) >= int(h["n"])):
                continue
            a, b = (h["info"] or {}).get("norm"), (r["info"] or {}).get("norm")
            same_acsl = bool(set(x for x in (h["info"] or {}).get("acsl") or [] if x) &
                             set(x for x in (r["info"] or {}).get("acsl") or [] if x))
            if a and b and (a in b or b in a or same_acsl) and not h10_narrower(r):
                out.append(f"DECISIONS.md: {h['id']}: its Statement "
                           + ("holds the acsl block of" if same_acsl and not (a in b or b in a) else
                              "contains, or is contained in, the Statement of")
                           + f" {r['id']}, rejected: the same request, unless the outcome of {r['id']} holds the word "
                           "narrower (a person asked for it)")
        for m_, shared in h10_resembled(h, ok, blocked):
            if h["info"] is not None and m_ not in h["info"]["resembles"]:
                out.append(f"{h['sheet']}: {h['id']} blocks {' '.join(shared)}, which the rejected {m_} blocked too: "
                           f"its section `Why step 3 cannot close it` names it on a line `Resembles: {m_}`")
    return out


def h10_texts(d):
    """[(where, text)] of the overlay text test (d) of C-V12 reads for
    citations: every file under src/ and insertions/, every patch under
    patches/ (its lines that are not removed), and every other .c or .h file
    of the overlay; never probes/ nor decisions/ (§3.5)."""
    out = []
    for root, dirs, fs in os.walk(d):
        if root == d:
            dirs[:] = [x for x in dirs if x not in ("probes", "decisions")]
        dirs[:] = sorted(x for x in dirs if not os.path.islink(os.path.join(root, x)))
        rel_root = os.path.relpath(root, d)
        top = rel_root.split(os.sep)[0]
        for n in sorted(fs):
            p = os.path.join(root, n)
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            if top == "patches":
                lines = [l for l in read(p).split("\n") if not l.startswith(("-", "+++ "))]
                out.append((os.path.relpath(p, d), "\n".join(lines)))
            elif top in ("src", "insertions") or n.endswith((".c", ".h")):
                out.append((os.path.relpath(p, d), read(p)))
    return out


def h10_blocks(d):
    """[(where, annotation text, left open)] of the annotation blocks test
    (f) of C-V12 compares (C-V10's unit): the `/*@ … */` comments and runs
    of `//@` lines of the .c and .h files of the overlay, of the file each
    patch under patches/ leaves (cv_patch_files, as C-V10 reads it: the
    pristine file with the hunks applied, context lines included), and of
    the blocks of the insertion files under insertions/; never probes/ nor
    decisions/. `left open`: a `/*@` with no `*/` before the end of what is
    read."""
    out = []

    def add(where, f):
        for a, b, body in f.annots:
            tok = f.text[a:b]
            out.append((where(f.line(a)), body, tok.startswith("/*@") and not tok.endswith("*/")))

    for root, dirs, fs in os.walk(d):
        if root == d:
            dirs[:] = [x for x in dirs if x not in ("patches", "probes", "decisions")]
        dirs[:] = sorted(x for x in dirs if not os.path.islink(os.path.join(root, x)))
        top = os.path.relpath(root, d).split(os.sep)[0]
        for n in sorted(fs):
            p = os.path.join(root, n)
            rel = os.path.relpath(p, d)
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            if top == "insertions" and n.endswith(".ins"):
                blocks, _ = ins_blocks(p)
                for line, _, _, ann in blocks:
                    add(lambda k, rel=rel, line=line: f"{rel}:{line} (block)", CvFile(rel, ann, "insertion"))
            elif n.endswith((".c", ".h")):
                add(lambda k, rel=rel: f"{rel}:{k}", CvFile(rel, read(p), "overlay"))
    pdir = os.path.join(d, "patches")
    if os.path.isdir(pdir) and not os.path.islink(pdir):
        sdir = Campaign(d[:-5]).toe().get("source_dir") if d.endswith("-acsl") else None
        sdir = sdir if isinstance(sdir, str) and sdir and os.path.isdir(sdir) else None
        texts, probs, joined = cv_patch_files(pdir, sdir)
        for prel, rel, text in texts:
            add(lambda k, rel=rel, prel=prel: f"{prel}: {rel}:{k} (the file the patch leaves)",
                CvFile(rel, text, "patch"))
        # The view the build compiles, where it is not the one patch's
        # text (several patches of a file: a block two patches build, a
        # hunk a later patch places elsewhere).
        for rel, text in sorted(joined.items()):
            mine = [t for _, r_, t in texts if r_ == rel]
            if mine != [text]:
                add(lambda k, rel=rel: f"patches/: {rel}:{k} (the view the build compiles)",
                    CvFile(rel, text, "patch"))
        # A file a patch leaves that cannot be computed: its text is not
        # read, so it is a block that cannot be compared (fail closed).
        for x in probs:
            out.append((x, None, False))
    return out


def h10_annot_norm(body):
    """An annotation as test (f) compares it: its citation comments (`//
    tcb:`, `// stub … tcb`, `// model:`, `// lean:`) removed, the margin `@`
    of each line removed, white space normalised."""
    lines = []
    for l in body.split("\n"):
        l = re.sub(r"//\s*(?:tcb\s*:|stub\b[^\n]*?\btcb\s|model\s*:|lean\s*:)[^\n]*", " ", l)
        l = re.sub(r"^\s*@+", " ", l)
        lines.append(l)
    t = conf_norm("\n".join(lines))
    return conf_norm(re.sub(r"@+$", "", t))


def cv12_rest(d, model, tcb, cat, ver):
    """(FAIL lines, WARN lines) of C-V12 beyond conf_c12: test (a) for the
    kinds of class trust (cv12_trust), the reducibility of the sheet, tests
    (b) and (c) for the sheets that are not of class configuration, and
    tests (d), (e) and (f)."""
    fails, warns = cv12_trust(d, tcb), []
    c = Campaign(d[:-5]) if d.endswith("-acsl") else None
    has_dec = c is not None and os.path.isfile(f"{c.cc7}/DECISIONS.md")
    h10 = h10_rows(c, d) if has_dec else []
    ids = {r["id"]: r for r in tcb}
    # (a), the reducibility: IRREDUCIBLE exactly when the current sheet's
    # `What would remove the need` starts with `nothing:`.
    for r in tcb:
        if r["kind"] not in PERSON_ONLY:
            continue
        for h in h10:
            if h["current"] and h["obj"] == r["id"] and h["info"] is not None:
                want = "IRREDUCIBLE" if h["info"]["nothing"] else "HARD"
                if r["reducibility"] in ("HARD", "IRREDUCIBLE") and r["reducibility"] != want:
                    fails.append(f"tcb {r['id']}: reducibility {r['reducibility']}, while the sheet of {h['id']} "
                                 + ("says `nothing:` (a property of the environment): IRREDUCIBLE" if want ==
                                    "IRREDUCIBLE" else "names a tool change or a proof: HARD"))
    # (b), class trust (class configuration: conf_c12).
    for h in h10:
        if h["cls"] == "trust" and h["obj"] in ids and ids[h["obj"]]["kind"] not in TRUST_KINDS:
            fails.append(f"tcb {h['obj']}: the object of {h['id']} (class trust) is of kind {ids[h['obj']]['kind']}, "
                         f"not one of {', '.join(TRUST_KINDS)}")
    # (c), the sheets that are not of class configuration (conf_c12 reads those).
    sd = os.path.join(d, "decisions")
    if os.path.isdir(sd):
        for n in lc_sorted(os.listdir(sd)):
            p = os.path.join(sd, n)
            info = sheet_info(p) if n.endswith(".md") else None
            if info is None or info["cls"] == "configuration" or not info["norm"]:
                continue
            for r in tcb:
                if r["kind"] not in PERSON_ONLY and conf_norm(r["statement"]) == info["norm"]:
                    fails.append(f"tcb {r['id']}: kind {r['kind']} holds the Statement of decisions/{n}, a "
                                 f"{info['cls'] or 'step-3'} proposal (a person-only kind, under its accepted row)")
    # (d): a citation of the object of a proposal of which no row is current.
    objs = {}
    for h in h10:
        if h["obj"]:
            objs.setdefault(h["obj"], []).append(h)
    if objs:
        for where, text in h10_texts(d):
            for k, line in enumerate(text.split("\n"), start=1):
                for a, b in CV_TCB.findall(line):
                    x = a or b
                    if x in objs and not any(h["current"] for h in objs[x]):
                        st = ", ".join(f"{h['id']} " + ("stale" if h["stale"] else h["status"] or "-")
                                       for h in objs[x])
                        fails.append(f"{where}:{k}: cites {x}, the object of a proposal of which no row is current "
                                     f"({st})")
    # (e): the waits: token of verdicts.tsv.
    known = {h["id"]: h for h in h10}
    status = {r["id"]: r["status"] for r in cat}
    for k, v in enumerate(ver, start=2):
        w = h10_waits(v.get("notes", ""))
        if w == []:
            continue
        where = f"verdicts.tsv:{k}"
        if w is None:
            fails.append(f"{where}: notes hold `waits:` that is not the end of the cell in the form "
                         "`waits: H10.<n>[ H10.<m>…]`")
            continue
        for x in w:
            if x not in known:
                fails.append(f"{where}: waits for {x}, which is no row of "
                             + (f"{c.cc7}/DECISIONS.md" if c else "a DECISIONS.md (the overlay is not named "
                                                                  "PREFIX-acsl)"))
            elif known[x]["current"]:
                warns.append(f"{where}: waits for {x}, which is current (the next cycle re-runs the unit)")
        if v.get("verdict") != "RESIDUE(B)":
            fails.append(f"{where}: waits for {' '.join(w)} with verdict {v.get('verdict')}, not RESIDUE(B)")
        for x in [y for y in v.get("SA#", "-").split("/") if y and y != "-"]:
            if not re.fullmatch(r"T[1-9][0-9]*", x, re.A):
                fails.append(f"{where}: waits for {' '.join(w)}, and its SA# names {x!r}, which is not a catalogue "
                             "id T<n>")
                continue
            if status.get(x, "OPEN") != "OPEN":
                fails.append(f"{where}: waits for {' '.join(w)}, and its row {x} is {status[x]}, not OPEN")
    # (f): every annotation block that cites a row whose current sheet has
    # an acsl block is that block.
    want = {}
    for h in h10:
        if h["current"] and h["info"] is not None and h["info"]["acsl"]:
            want[h["obj"]] = (h, h["info"]["acsl"])
    if want:
        for x, (h, bl) in sorted(want.items()):
            if len(bl) != 1 or bl[0] is None:
                fails.append(f"tcb {x}: the Statement of the sheet of {h['id']} holds "
                             + ("an acsl block left open" if None in bl else f"{len(bl)} acsl blocks") +
                             ", not one: no annotation can be its accepted text")
        for where, body, left_open in h10_blocks(d):
            if body is None:
                # A patch whose text cannot be computed, citing a row of
                # an acsl block on a line it does not remove.
                prel = where.split(": ", 1)[0]
                text = read(os.path.join(d, prel)) if os.path.isfile(os.path.join(d, prel)) else ""
                cited = [a or b for l in text.split("\n") if not l.startswith(("-", "+++ "))
                         for a, b in CV_TCB.findall(l)]
                for x in dict.fromkeys(cited):
                    if x in want:
                        fails.append(f"{where} (it cites {x}, whose accepted text is the acsl block of the sheet "
                                     f"of {want[x][0]['id']}: the block cannot be compared)")
                continue
            cited = [a or b for a, b in CV_TCB.findall(body)]
            for x in dict.fromkeys(cited):
                if x not in want or len(want[x][1]) != 1 or want[x][1][0] is None:
                    continue
                if left_open:
                    fails.append(f"{where}: an annotation that cites {x} is left open (no `*/` before the end of "
                                 "the text): it cannot be the acsl block of the sheet of "
                                 f"{want[x][0]['id']}")
                    continue
                got = h10_annot_norm(body)
                if got != want[x][1][0]:
                    fails.append(f"{where}: an annotation that cites {x} is not the acsl block of the sheet of "
                                 f"{want[x][0]['id']} (the whole citing block is compared; a proved clause goes in "
                                 f"another block): {got[:80]}")
    return list(dict.fromkeys(fails)), list(dict.fromkeys(warns))


def proposals_report(c):
    """(lines of --proposals, {H10.<n>: raw Statement of a current row},
    (pending, stale, rejected))."""
    ovd = c.overlay_dir() or f"{c.prefix}-acsl"
    have_ov = os.path.isdir(ovd)
    rows = h10_rows(c, ovd if have_ov else None) if os.path.isfile(f"{c.cc7}/DECISIONS.md") else []
    _, cat, ver = ov_ledgers(ovd if have_ov else None)
    status = {r.get("id"): r.get("status") for r in cat}
    blocked = h10_blocked(ver)
    waiting = {}
    for hid, (ids, _) in blocked.items():
        for x in ids:
            waiting.setdefault(x, set()).add(hid)
    lines, stmts = [], {}
    p = s = rj = 0
    for h in rows:
        if h["current"] and not h["repeated"]:
            stmts[h["id"]] = h["statement"]
    for h in rows:
        if h["status"] == "DECIDED" and not h["stale"]:
            continue
        stale = h["status"] == "DECIDED"
        if stale:
            s += 1
            ids = set((h["info"] or {}).get("blocks") or [])
            pairs = {}
            for v in ver:
                if v.get("verdict") != "VERIFIED" and ids & set(v.get("SA#", "").split("/")):
                    key = (v.get("unit", ""), v.get("function", ""))
                    m = re.fullmatch(r"([0-9]+)/([0-9]+)", v.get("goals", "").strip())
                    cnt = (int(m.group(1)), int(m.group(2))) if m else None
                    if key not in pairs or (cnt is not None and (pairs[key] is None or cnt[1] > pairs[key][1])):
                        pairs[key] = cnt
        else:
            p += 1
            ids, pairs = blocked.get(h["id"], (set(), {}))
        g, f, e = h10_counts(pairs)
        order = sorted(ids, key=h10_idkey)
        shared = sorted({y for x in ids for y in waiting.get(x, ()) if y != h["id"]},
                        key=lambda y: int(y.split(".")[1]))
        txt = (f"{h['id']} {h['cls'] or '?'} {h['obj'] or '?'}" + (" stale" if stale else "")
               + f" blocks {len(ids)} catalogue rows ({' '.join(order) or '-'}) and {g} open goals of {f} functions"
               + (f", {e} without a count" if e else "")
               + (f"; shared with {' '.join(shared)}" if shared else ""))
        for m_, _ in h10_resembled(h, rows, blocked):
            txt += f"; resembles {m_} (rejected)"
        lines.append(((-len(ids), -g, int(h["n"])), txt + f"; sheet {h['sheet']}"))
    out = [t for _, t in sorted(lines, key=lambda x: x[0])]
    for h in rows:
        if not h["rejected"]:
            continue
        rj += 1
        still = [x for x in (h["info"] or {}).get("blocks") or [] if status.get(x) == "OPEN"]
        if still:
            out.append(f"{h['id']} rejected: {' '.join(still)} stay OPEN ({h['cls']} route, §3.1)")
    out.append(f"proposals: {p} pending, {s} stale, {rj} rejected")
    return out, stmts, rows


def print_proposals(prefix, statement=None):
    c = Campaign(prefix)
    lines, stmts, _ = proposals_report(c)
    if statement is not None:
        if statement in stmts:
            print(stmts[statement])
            sys.exit(0)
        sys.exit(1)
    print("\n".join(lines))
    sys.exit(0)


def state_proposals(c, ov):
    """The lines of --state for the proposals: one per sheet under
    <overlay>/decisions/, then the count; none when the overlay has no sheet
    and DECISIONS.md no H10.<n> row (test 9)."""
    _, allrows = decisions(f"{c.cc7}/DECISIONS.md")
    sd = os.path.join(ov, "decisions") if ov else None
    names = lc_sorted(n for n in os.listdir(sd) if n.endswith(".md")) if sd and os.path.isdir(sd) else []
    if not names and not any(re.fullmatch(r"H10\.[1-9][0-9]*", r["_cells"][0]) for r in allrows):
        return []
    out = []
    for n in sorted(names, key=lambda x: (0, int(x[4:-3])) if re.fullmatch(r"H10\.[1-9][0-9]*\.md", x) else (1, x)):
        info = sheet_info(os.path.join(sd, n))
        if info is None or info["n"] is None or n != f"H10.{info['n']}.md" or info["digest"] is None:
            out.append(f"proposal {n}: not a sheet (its name and first line are not those of one H10.<n>, or it "
                       "has no Statement)")
            continue
        out.append(f"proposal H10.{info['n']}: step-3 {info['cls']} {info['obj']} [{info['digest']}]")
    out.append(proposals_report(c)[0][-1])
    return out


def delta_named_person_only(c, rid, kind_now, statement_now):
    """--delta (§3.9, 2): a row of a person-only kind is named only by a
    current H10.<n> whose object is its id, or, for a configuration row of
    the form I<k> (A<n>):, by the checks of the C-V12 exception."""
    ovd = c.overlay_dir() or f"{c.prefix}-acsl"
    if kind_now is None or kind_now not in PERSON_ONLY:
        return False
    # A reserved kind: C-V12 accepts no row of it, so nothing names it.
    if (kind_now == "allocator" and ALLOCATOR_RESERVED) or (kind_now == "toolchain" and TOOLCHAIN_RESERVED):
        return False
    if kind_now == "configuration":
        fmt = depth_format(c.prefix)[0]
        ma = CONF_FORM_A.match(conf_norm(statement_now or ""))
        if isinstance(fmt, int) and fmt >= 2:
            model = c.model_dir()
            if not ma or not os.path.isdir(model):
                return False
            _, cat, _ = ov_ledgers(ovd if os.path.isdir(ovd) else None)
            try:
                return not conf_form_a(c, model, rid, ma.group(1), int(ma.group(2)), cat)
            except Exception:  # fail closed: what cannot be read names nothing
                return False
    if not os.path.isfile(f"{c.cc7}/DECISIONS.md"):
        return False
    want = "configuration" if kind_now == "configuration" else "trust"
    return any(h["current"] and h["obj"] == rid and h["cls"] == want
               and conf_norm(h["statement"] or "") == conf_norm(statement_now or "")
               for h in h10_rows(c, ovd if os.path.isdir(ovd) else None))


def delta_decisions(c, ov):
    """--delta (§3.9, 3): the H# rows DECIDED at HEAD that are absent now or
    have another cell now, and the H10.<n> rows DECIDED at HEAD whose sheet's
    digest or Blocks differs from the sheet at HEAD, or is gone."""
    dp = f"{c.cc7}/DECISIONS.md"
    old, tracked = git_head(dp)
    if old is None:
        # Not at HEAD: no row was decided there. Tracked but unread: fail
        # closed (a decision of HEAD that cannot be compared is changed).
        return ["DECISIONS.md (tracked at HEAD, not readable there)"] if tracked else []
    _, before = decisions_text(old)
    _, now = decisions(dp) if os.path.isfile(dp) else ({}, [])
    now_by = {}
    for r in now:
        now_by.setdefault(r["_cells"][0], []).append([x.strip() for x in r["_cells"]])
    count_before = {}
    for r in before:
        count_before[r["_cells"][0]] = count_before.get(r["_cells"][0], 0) + 1
    out = []
    for r in before:
        hid = r["_cells"][0]
        if not hid.startswith("H") or r.get("Status", "").strip() != "DECIDED":
            continue
        cells = [x.strip() for x in r["_cells"]]
        if cells not in now_by.get(hid, []) or len(now_by.get(hid, [])) > count_before[hid]:
            # Gone, another cell, or a row of the id added (before it or
            # after it): which row decides is no longer the one of HEAD.
            out.append(hid)
            continue
        if re.fullmatch(r"H10\.[1-9][0-9]*", hid):
            sp = os.path.join(ov or "", "decisions", f"{hid}.md")
            was, _ = git_head(sp)
            if was is None:
                # A row decided at HEAD on a sheet HEAD does not hold: the
                # person's decision binds no committed text (fail closed).
                out.append(hid)
                continue
            if not os.path.isfile(sp) or os.path.islink(sp):
                out.append(hid)
                continue
            import tempfile
            with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as tf:
                tf.write(was)
            try:
                a, b = sheet_info(tf.name), sheet_info(sp)
            finally:
                os.unlink(tf.name)
            if a is None or b is None or a["digest"] != b["digest"] or a["blocks"] != b["blocks"] \
                    or a["blocks_bad"] != b["blocks_bad"]:
                out.append(hid)
    return list(dict.fromkeys(out))
# --- end of the proposals of step 3


def overlay_profile(d):
    """The profile problems of the campaign an overlay PREFIX-acsl belongs to;
    none when PREFIX-cc7/toe.json does not exist."""
    if not d.endswith("-acsl"):
        return []
    c = Campaign(d[:-5])
    p = f"{c.cc7}/toe.json"
    if not os.path.isfile(p):
        return []
    try:
        toe = json.loads(read(p))
    except ValueError:
        return [f"{p} is not valid JSON"]
    if not isinstance(toe, dict):
        return [f"{p} is not a JSON object"]
    c._toe = toe
    return profile_problems(c, toe)

# --------------------------------------------------------------------------
# model-blocked (the hold model-blocked of cc.md; model-blocked-hold): the
# next build of the model is one bin/cc-actor.sh refuses, by its own
# predicates on the launch records (the block launcher_predicates, one text
# with the launcher's), while the depth report of PREFIX-formal.next still
# has a FAIL line. Three refusals: depth-loop-ended (the budget
# CC_DEPTH_SESSIONS of continues of this build spent), contract-refused (the
# cap of refused contract sessions on the layer) and model-fallbacks-exhausted
# (read from the record the launcher writes when it refuses, since it reads
# an environment variable). The first two look at no architecture, as the
# launcher does not: they last until the launcher accepts again, that is
# until PREFIX-formal.next is rebuilt (--fresh --from=model removes it). The
# third is tied to the architecture it was refused on, and lifts once
# CC_OPENCODE_MODEL_FALLBACKS holds more routes than it recorded.
# --- launcher_predicates: the same text in bin/cc-lint.sh and bin/cc-actor.sh
# (tests/test_depth.py test_launcher_predicates_one_text compares the two
# copies). The predicates `start model-author` applies to the launch
# records of the collected model-author sessions ([(actor, record)], in
# order), which bin/cc-lint.sh --state reads for its model-blocked: line
# (the hold model-blocked of cc.md), so the two cannot drift apart.
LP_DEPTH_VAR = "CC_DEPTH_SESSIONS"
LP_REFUSED_CAP = 2

def lp_budget(raw):
    """CC_DEPTH_SESSIONS: the continues of a system session per build that
    the depth loop may start (default 3); None for a value that is not a
    non-negative integer (a usage error of the launcher)."""
    raw = (raw or "").strip()
    if not raw:
        return 3
    return int(raw) if re.fullmatch(r"[0-9]{1,3}", raw) else None

def lp_contract_wrote(sess):
    """True when a contract session wrote .next since the last system
    session: a system session that laid nothing wrote nothing, and a
    refused contract session wrote nothing."""
    writers = [r_ for _, r_ in sess if (r_.get("systems") != "yes" and not r_.get("refused")) or r_.get("laid-sha256")]
    return bool(writers) and writers[-1].get("systems") != "yes"

def lp_build(sess):
    """The build: the trailing system sessions back to the first one that
    was not a continue of the loop (no depth-progress: line), which starts
    it; the latest first."""
    build = []
    for a, r_ in reversed(sess):
        if r_.get("systems") != "yes":
            break
        build.append((a, r_))
        if not r_.get("depth-progress"):
            break
    return build

def lp_spent(build, budget):
    """True when the budget of continues of the build is spent."""
    return sum(1 for _, r_ in build if r_.get("depth-progress")) >= budget

def lp_refused_in_a_row(sess, sdig):
    """The number of the last collected contract sessions, in a row, that
    were given the layer sdig and refused for changing it."""
    n = 0
    for _, r_ in reversed(sess):
        if r_.get("systems") == "yes" or r_.get("layer-sha256") != sdig or not r_.get("refused"):
            break
        n += 1
    return n

def lp_typed(repro, model):
    """(path, last line or None, its FAIL C-D9 lines) of the typed file of
    the system layer of model, as the system session's checks write it
    (--systems)."""
    tp = f"{repro}/{dl_typed_name(model, True)}"
    try:
        lines = [l.rstrip("\n") for l in open(tp, encoding="utf-8", errors="replace")]
    except OSError:
        return tp, None, []
    return tp, (lines[-1] if lines else ""), [l for l in lines if l.startswith("FAIL C-D9 ")]

def lp_fails(lines, c_d9):
    """The FAIL lines of a depth report a system session is continued with:
    the line that names the coordinator's typed file says nothing more once
    the typed file's own C-D9 reasons are there."""
    return [l for l in lines if l.startswith("FAIL ") and not (c_d9 and "does not end with DEPTH-CHECK PASS" in l)]
# --- end of launcher_predicates

def launcher_sessions(c):
    """[(actor, record)] of the model-author sessions that `collect` closed
    with the result of their log, whatever it is, in order (system_sessions
    of bin/cc-actor.sh)."""
    out = []
    try:
        names = os.listdir(c.repro)
    except OSError:
        return out
    for n in names:
        m = re.match(r"^launch-(model-author-(\d+))\.txt$", n)
        if not m:
            continue
        rec = launch_record(c, m.group(1))
        log = parse_log(f"{c.repro}/barrier-log-{m.group(1)}.txt") or {}
        col = rec.get("collected", "").split()
        if len(col) == 2 and col[1] == log.get("result") and rec.get("actor") == m.group(1):
            out.append((int(m.group(2)), m.group(1), rec))
    return [(a, r) for _, a, r in sorted(out)]

def mb_depth_lines(c, model, systems):
    """The lines of bin/cc-lint.sh --depth PREFIX --model <model> [--systems]."""
    global DIGEST_LANGUAGE
    import contextlib, io
    out, keep = io.StringIO(), DIGEST_LANGUAGE
    try:
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            print_depth(c.prefix, model, None, systems)
    except SystemExit:
        pass
    except Exception as e:
        return [f"FAIL C-D0 the depth report of {model} cannot be computed: {type(e).__name__}"]
    finally:
        DIGEST_LANGUAGE = keep
    return out.getvalue().split("\n")

def mb_ids(fails):
    """The rule ids of FAIL lines, once each, in the order of their numbers."""
    ids = {m.group(1) for m in (re.match(r"^FAIL (C-[A-Z]+\d+) ", l) for l in fails) if m}
    return sorted(ids, key=lambda x: (x.rsplit("-", 1)[0], int(re.sub(r"\D", "", x))))

def mb_exhausted(c, arch):
    """True when a launcher's record of model-fallbacks-exhausted stands for
    the architecture of digest arch: no more routes than it recorded."""
    have = len([x for x in os.environ.get("CC_OPENCODE_MODEL_FALLBACKS", "").split(",") if x.strip()])
    for role in MODEL_ROLES:
        p = f"{c.repro}/model-fallbacks-exhausted-{role}.txt"
        r = launch_record_of(p) if os.path.isfile(p) else {}
        if r.get("refused") == "model-fallbacks-exhausted" and arch is not None and \
                r.get("architecture-sha256") == arch and re.fullmatch(r"\d+", r.get("routes", "")) and \
                have <= int(r["routes"]):
            return True
    return False

def model_blocked(c):
    """`<launcher reason> <FAIL rule ids> arch <digest12>`, or None."""
    fmt = depth_format(c.prefix)[0]
    arch = digest(c.architecture)
    nxt = f"{c.formal}.next"
    if fmt == "legacy" or not os.path.isdir(nxt):
        return None
    reason = None
    if mb_exhausted(c, arch):
        reason = "model-fallbacks-exhausted"
    sess = launcher_sessions(c)
    if reason is None and sess:
        # depth-loop-ended with FAIL lines: the budget of this build is spent.
        # Not when a contract session wrote .next since the last system
        # session (a contract session is the way on), nor when the latest
        # system auditor of the layer failed it (the launcher continues the
        # system session with its findings, outside the budget).
        build, budget = lp_build(sess), lp_budget(os.environ.get(LP_DEPTH_VAR, ""))
        auds = system_audits(c, dl_systems_digest(nxt, fmt))
        failed = bool(auds) and bool(ag_problems(auds[-1][1], nxt, fmt, c.repro))
        if build and budget is not None and not failed and not lp_contract_wrote(sess) and lp_spent(build, budget):
            reason = "depth-loop-ended"
    if reason is None and sess and lp_refused_in_a_row(sess, dl_systems_digest(nxt, fmt)) >= LP_REFUSED_CAP:
        return mb_line("contract-refused", lp_fails(mb_depth_lines(c, nxt, False), []), arch)
    if reason is None:
        return None
    # A system session: before the budget, the launcher refuses with
    # typed-file-missing, which the coordinator answers by running the typed
    # reader: no hold.
    _, last, c_d9 = lp_typed(c.repro, nxt)
    if last is None:
        return None
    return mb_line(reason, lp_fails(mb_depth_lines(c, nxt, True), c_d9), arch)

def mb_line(reason, fails, arch):
    ids = mb_ids(fails)
    return f"{reason} {' '.join(ids)} arch {arch[:12] if arch else '-'}" if ids else None

# --------------------------------------------------------------------------
# the printers

def print_state(prefix):
    c = Campaign(prefix)
    ms = model_state(c)
    cl = cleanroom_state(c)
    missing, _ = corpus_missing_now()
    # The profile as it is on disk, before the computed keys replace its own.
    has_toe = os.path.isfile(f"{c.cc7}/toe.json")
    problems = profile_problems(c, c.toe()) if c.toe() else (
        [f"{c.cc7}/toe.json is not a JSON object"] if has_toe else [])
    conv = f"{c.prefix}-acsl"
    ov = c.overlay_dir() or (conv if os.path.isdir(conv) else None)
    src = sources_text(c)
    o, a = digest(c.outline) or "none", digest(c.architecture) or "none"
    inputs = sha256_bytes(cbytes(f"{o}\n{a}\n{sha256_bytes(cbytes(src))}\n"))[:12]
    c._toe = dict(c.toe())
    c._toe["cleanroom"] = cl
    c._toe["corpus_missing"] = missing
    caps, stale, _ = decision_state(c)
    print(f"model: {ms}")
    print(f"model-language: {model_language()}")
    fmt, why = depth_format(prefix)
    print(f"depth-format: {fmt} ({why})")
    if F3 is not None: F3.state(F3_API, prefix)
    print(f"cleanroom: {cl}")
    print(f"corpus-missing: {' '.join(missing) or '-'}")
    print(f"inputs: {inputs}")
    print(f"caps: {' '.join(caps) or '-'}")
    print(f"stale: {' '.join(stale) or '-'}")
    once = ruled_once_keys(c)
    print(f"model-input-keys: {len(once)}{''.join(' ' + k for k in once)}")
    if "R-DEPTH" in caps:
        # The residual line of SOFT-RESIDUAL.md §D, computed (C-C16).
        print(f"r-depth: - R-DEPTH \u2014 {' '.join(caps['R-DEPTH'])} \u2014 {'; '.join(record_depth(c)['text'])}")
    if "H8" in caps:
        print(f"r-statement: - R-STATEMENT \u2014 {' '.join(caps['H8'])} \u2014 {'; '.join(rstatement_text(c))}")
    rd_ = record_depth(c)
    if rd_ is not None and rd_["state"] == "measured":
        # The outcome of row H8 a person writes once they read the pairs
        # file: the layer and the identified lines read (review 3, finding 8).
        print(f"h8-accept: accepted {dl_systems_digest(c.model_dir(), fmt)} {h8_ident(c)}")
    unc = uncovered_line(c) if rd_ is not None and rd_["state"] != "legacy" else None
    if unc:
        print(f"etr-3: {unc}")
    for n, line in idealizations(c.model_dir()):
        print(f"idealization I{n}: {ideal_digest(line)}")
    for (p, k), hexd in sorted(differs_rows(c).items(), key=lambda x: (int(x[0][0][1:]), x[0][1])):
        # The Decision cell of its H9.<n> row (depth format 2).
        print(f"differs: differs {p} {k} [{hexd}]")
    # The proposals of step 3 (design/step3-decisions.md §3.4): the line
    # each Decision cell is pasted from, and the count; nothing for a
    # campaign with no sheet and no H10.<n> row.
    for l in state_proposals(c, ov):
        print(l)
    _, rows, _ = barrier_rows(c.barrier)
    for r in human_rows(rows):
        print(f"approval {r['file']}: {r['approved_by']}")
    # The hold model-blocked (cc.md, the hold table), computed on every run.
    print(f"model-blocked: {model_blocked(c) or '-'}")
    # The baseline, by bin/cc-baseline-verify.sh --no-rebuild (baseline-hold):
    # `FAIL tree` is the hold PREFLIGHT-HOLD baseline, `FAIL overlay` an
    # inconsistency the cycle repairs.
    print(f"baseline: {baseline_state(c)}")
    # The dialect of the build (design/build-dialect.md §3.10): the counts,
    # and the flags toe.json `dialect_flags` is pasted from.
    dl_line, dl_flags, _ = dialect_state(ov)
    print(f"dialect: {dl_line}")
    print(f"dialect-flags: {dl_flags}")
    if not has_toe:
        print("profile: none")
    elif not problems:
        print("profile: consistent")
    for msg in problems:
        print(f"profile: INCONSISTENT {msg}")
    if not ov or not os.path.isdir(ov) or overlay_unwritten(ov.rstrip("/")):
        print("overlay: none")
    else:
        model = c.model_dir()
        orep = lint_overlay(ov.rstrip("/"), model if os.path.isdir(model) else None, read_c=False)
        counts = {}
        for l in orep.lines:
            m = re.match(r"FAIL (C-V\d+) (.*)", l)
            if m and not (m.group(1) == "C-V5" and m.group(2).endswith(": OPEN")):
                counts[m.group(1)] = counts.get(m.group(1), 0) + 1
        if counts:
            print(f"overlay: {ov} INCONSISTENT " + " ".join(
                f"{k}:{n}" for k, n in sorted(counts.items(), key=lambda kv: int(kv[0][3:]))))
        else:
            print(f"overlay: {ov} consistent")
    sys.exit(0)

# --------------------------------------------------------------------------
# the depth of the model (design/more-proofs-4.md §3.5; the report's one home
# is cc7-sl/references/report-format.md, *The depth report*)

def excluded_names(c):
    """(names, digest or None) of PREFIX-cc7/repro/functions-excluded.txt."""
    p = f"{c.repro}/functions-excluded.txt"
    if not os.path.isfile(p):
        return [], None
    return [l.strip() for l in read(p).split("\n") if l.strip()], sha256_file(p)

def grade_counts(model, fmt):
    """The INFO line of the README grades of a model."""
    g = readme_grades(model, fmt) if os.path.isdir(model) else None
    if g is None:
        return "grades: none (no README.md)"
    n = {k: sum(1 for v in g.values() if k in v) for k in ("thm", "def", "assumed")}
    return f"grades: thm {n['thm']} def {n['def']} assumed {n['assumed']} ({len(g)} names)"

def depth_language(model):
    """The language of a model directory: a Rocq model holds _RocqProject."""
    return "rocq" if os.path.isfile(os.path.join(model, "_RocqProject")) else "lean"

def prelude_path(model):
    if depth_language(model) == "rocq":
        return os.path.join(model, "theories", "Cleanroom.v")
    return os.path.join(model, "Cleanroom.lean")

# PRELUDE_DIGESTS: per language, the sha256 of every prelude the templates
# ever shipped, append-only (design/more-proofs-4.md §3.1): the format-1
# prelude, then the format-2 one (design/better-formal-model-for-cc-6.md,
# Appendices A and B; append-only for format 2 from its merge). The digest of each
# template file is the last entry of its list
# (tests/test_depth.py test_prelude_digest_is_last).
PRELUDE_DIGESTS = {
    "lean": ["70e77f358d30b261850c5128564eb2320629096ef28300d2a92d6c234856a79e",
             "5a8ab9eb7858402cb15c0cc208f1f53d923bd2c51dc0d072c449409eb97089dc"],
    "rocq": ["b91b7e3e4b875d49aff5f1076fbc9a44f2c8bb139a22e78292dd788f53709f26",
             "ad47ea25ff2105eb0d7c8d04f031926171f8c275483e4acd275bc1c70e1dc14a"],
}
PRELUDE_PIN = {"lean": "config/skills/cleanroom-sl/references/prelude/Cleanroom.lean",
               "rocq": "config/skills/cleanroom-sl/references/prelude/Cleanroom.v"}
PROPERTIES_HEADER = ["property", "component", "kind", "system", "theorem", "excludes", "grade", "reason"]
# The forms of a contract and the member forms (those that make a key a
# member of its system), per depth format: format 2 adds `performs` (a
# member) and `relates` (design/better-formal-model-for-cc-6.md §5.1), in
# the order of the `component` line of report-format.md. A format-1 model
# is read with the six forms: a `.relates` there is no form of its prelude.
FORMS = ("establishes", "refines", "writes", "functional", "codes", "opaque")
MEMBER_FORMS = ("establishes", "refines", "writes")
FORMS_2 = ("establishes", "refines", "writes", "performs", "functional", "relates", "codes", "opaque")
MEMBER_FORMS_2 = ("establishes", "refines", "writes", "performs")

def forms(fmt):
    return FORMS_2 if isinstance(fmt, int) and fmt >= 2 else FORMS

def member_forms(fmt):
    return MEMBER_FORMS_2 if isinstance(fmt, int) and fmt >= 2 else MEMBER_FORMS

OPEN_BR, CLOSE_BR = "([{\u27e8", ")]}\u27e9"
LEAN_CONTRACT = re.compile(r"def\s+([^\W\d][\w'.«»!?]*)\s*:\s*(?:Cleanroom\.)?Contract\s*:=\s*(.*)\Z", re.S)
LEAN_STRICT = re.compile(r"(?:Cleanroom\.Contract\.|Contract\.|\.)(" + "|".join(FORMS_2) +
                         r")\s+(\d+)\s+\"([^\"\\\n]*)\"(?=\s|\Z)(.*)\Z", re.S)
ROCQ_CONTRACT = re.compile(r"Definition\s+([A-Za-z_][\w']*)\s*:\s*(?:Cleanroom\.)?Contract\s*:=\s*(.*)\Z", re.S)
ROCQ_STRICT = re.compile(r"(?:Cleanroom\.)?(" + "|".join(FORMS_2) +
                         r")\s+(\d+)(?:%nat)?\s+\"([^\"\n]*)\"(?:%string)?(?=\s|\Z)(.*)\Z", re.S)
LOOSE_KEY = re.compile(r"(\d+)(?:%nat)?\s+\"([^\"\\\n]*)\"")

def split_args(text):
    """The arguments of an application, as texts: split at the spaces that
    are outside brackets."""
    out, cur, depth = [], [], 0
    for ch in text.strip():
        if ch in OPEN_BR:
            depth += 1
        elif ch in CLOSE_BR:
            depth -= 1
        if ch.isspace() and depth == 0:
            if cur:
                out.append("".join(cur))
                cur = []
            continue
        cur.append(ch)
    if cur:
        out.append("".join(cur))
    return out

def lean_decls_of(code):
    """The top-level declarations of Lean code: (head line, text up to the
    next line that starts in column 0)."""
    out, cur = [], None
    for l in code.split("\n"):
        if l and not l[0].isspace():
            if cur is not None:
                out.append("\n".join(cur))
            cur = [l]
        elif cur is not None:
            cur.append(l)
    if cur is not None:
        out.append("\n".join(cur))
    return out

def contract_decls(model, fmt):
    """{key: [decl]} of the contract layer as the lexer reads it, a decl a
    dict (name, form, component, system, arg, strict, file). A declaration of
    type Contract that is not a direct application of a constructor of the
    prelude (of depth format fmt: forms(fmt)) to a numeral and a string
    literal is `opaque` (strict False), with the numeral and the key read
    loosely when they are there. `system` is that of a member form (the
    system of a `performs` in format 2); `arg` the action set of a `refines`
    or a `performs`, the function of a `functional`. Rocq writes the two
    types of `functional`, `relates` and `performs` explicitly (Lean infers
    them): `relates c "key" A B pre post binds`, `performs c "key" S A B acts
    pre rel …`; they are left out here."""
    lang, out = dl_language(model), {}
    for rel in dl_files(model):
        if not dl_contract_file(model, rel):
            continue
        try:
            text = read(os.path.join(model, rel))
        except OSError:
            continue
        if lang == "rocq":
            # rocq_code blanks the contents of strings and keeps the offsets:
            # the structure is read on it, a key from the text at its offset.
            code = rocq_code(text)
            sents = [] if code is None else [(s, text[o:o + len(s)]) for s, o in rocq_sentences(code)]
            pat, strict_pat = ROCQ_CONTRACT, ROCQ_STRICT
        else:
            sents = [(d.strip(), d.strip()) for d in lean_decls_of(lean_code(text))]
            pat, strict_pat = LEAN_CONTRACT, LEAN_STRICT
        for s, raw in sents:
            m = pat.match(s)
            if not m:
                continue
            name, body = m.group(1), m.group(2)
            lead = len(body) - len(body.lstrip())
            body, rawbody = body.strip(), raw[m.start(2) + lead:m.start(2) + lead + len(body.strip())]
            sm = strict_pat.match(body)
            if lang == "rocq" and sm:
                sm = strict_pat.match(body[:sm.start(3)] + rawbody[sm.start(3):sm.end(3)] + body[sm.end(3):])
            if sm and sm.group(1) not in forms(fmt):
                sm = None
            if sm:
                form, comp, key, rest = sm.group(1), int(sm.group(2)), sm.group(3), sm.group(4)
                args = split_args(rest)
                if lang == "rocq" and form in ("functional", "relates"):
                    args = args[2:]          # the two explicit types
                elif lang == "rocq" and form == "performs":
                    args = args[:1] + args[3:]   # the system, then the two types
                system = args[0] if form in member_forms(fmt) and args else "-"
                arg = args[1] if form in ("refines", "performs") and len(args) > 1 else \
                    args[0] if form == "functional" and args else "-"
                d = {"name": name, "form": form, "component": comp, "system": system,
                     "arg": " ".join(arg.split()), "strict": True, "file": rel}
            else:
                lm = LOOSE_KEY.search(rawbody)
                if not lm:
                    continue
                d = {"name": name, "form": "opaque", "component": int(lm.group(1)), "system": "-",
                     "arg": "-", "strict": False, "file": rel}
                key = lm.group(2)
            out.setdefault(key, []).append(d)
    return out

def properties(model):
    """(rows, problems) of PROPERTIES.tsv."""
    p = os.path.join(model, "PROPERTIES.tsv")
    if not os.path.isfile(p):
        return None, ["no PROPERTIES.tsv"]
    lines = read(p).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0].split("\t") != PROPERTIES_HEADER:
        return None, ["PROPERTIES.tsv: the header is not " + "\\t".join(PROPERTIES_HEADER)]
    rows, probs = [], []
    for i, l in enumerate(lines[1:], 2):
        cells = l.split("\t")
        if len(cells) != len(PROPERTIES_HEADER):
            probs.append(f"PROPERTIES.tsv:{i}: {len(cells)} cells, not {len(PROPERTIES_HEADER)}")
            continue
        rows.append(dict(zip(PROPERTIES_HEADER, cells)))
    return rows, probs

def typed_file(c, model, systems=False):
    """(path, head dict, lines) of the typed file of a model (dl_typed_name)."""
    p = f"{c.repro}/{dl_typed_name(model, systems)}"
    if not os.path.isfile(p):
        return p, None, []
    lines = read(p).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    head = {}
    for l in lines[:5]:
        m = re.match(r"^(depth-typed|model-sha256|prelude-sha256|systems-sha256|tool)(?::)? (.*)$", l)
        if m:
            head[m.group(1)] = m.group(2)
    return p, head, lines[5:]

# --------------------------------------------------------------------------
# depth format 2 (design/better-formal-model-for-cc-6.md §5.3, §5.4; the
# report's one home is cc7-sl/references/report-format.md, *Depth format 2*,
# and the grammar of the typed lines its *The typed reader*)
D2_FORMS = ("establishes", "refines", "writes", "performs", "functional", "relates", "codes", "opaque")
D2_MEMBERS = ("establishes", "refines", "writes", "performs")
ABSTRACTIONS_HEADER = ["kind", "id", "component", "source", "object", "witness", "moves", "stands-for"]
RELIES_HEADER = ["property", "key", "relation", "theorem", "note"]
CARRIER_LINE = re.compile(r"^carrier (P[1-9]\d*|-) (\S+) (follows|overstated|hides|empty)(?!\S)")
CARRIER_MISSING = re.compile(r"^carrier-missing (P[1-9]\d*) (\S+)(?!\S)")
H9_DECISION = re.compile(r"^differs (P[1-9]\d*) (\S+) \[([0-9a-f]{12})\]$")
H9_OUTCOMES = ("intent-stands", "code-stands", "row-gone")

def d2_tsv(model, name, header):
    """(rows, problems) of a TSV file of a model of depth format 2, each row
    a dict with its line number under `_line`; rows None when the file is
    absent or its header is not `header`."""
    p = os.path.join(model, name)
    if not os.path.isfile(p):
        return None, [f"{name}: no file (a model of depth format 2 holds it, with its header)"]
    lines = read(p).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0].split("\t") != header:
        return None, [f"{name}: the header is not " + "\\t".join(header)]
    rows, probs = [], []
    for i, l in enumerate(lines[1:], 2):
        cells = l.split("\t")
        if len(cells) != len(header):
            probs.append(f"{name}:{i}: {len(cells)} cells, not {len(header)}")
            continue
        rows.append(dict(zip(header, cells), _line=i))
    return rows, probs

def d2_typed(tlines):
    """The lines of depth format 2 of a typed file (report-format.md, *The
    typed reader*): results {key: (void|among|unbounded|typed, input type,
    result type)}, actions {system: [(constructor, arity)], or None for
    `action <system> - -`}, abstractions {I<n>: [P<n>]}, relies {(P<n>,
    key): (implies|differs, 12 hex)}."""
    res, acts, abst, rel = {}, {}, {}, {}
    for l in tlines:
        m = re.fullmatch(r"result (\S+) (void|among|unbounded)", l)
        if m:
            res[m.group(1)] = (m.group(2), None, None)
            continue
        m = re.fullmatch(r"result (\S+) typed (.+?) \| (.+)", l)
        if m:
            res[m.group(1)] = ("typed", m.group(2), m.group(3))
            continue
        m = re.fullmatch(r"action (\S+) (\S+) (\S+)", l)
        if m:
            if m.group(2) == "-" and m.group(3) == "-":
                acts[m.group(1)] = None
            elif m.group(3).isdigit() and acts.get(m.group(1), []) is not None:
                acts.setdefault(m.group(1), []).append((m.group(2), int(m.group(3))))
            continue
        m = re.fullmatch(r"abstraction (I[1-9]\d*) ok rests (-|P[1-9]\d*(?: P[1-9]\d*)*)", l)
        if m:
            abst[m.group(1)] = [] if m.group(2) == "-" else m.group(2).split()
            continue
        m = re.fullmatch(r"relies (P[1-9]\d*) (\S+) (implies|differs) ok ([0-9a-f]{12})", l)
        if m:
            rel[(m.group(1), m.group(2))] = (m.group(3), m.group(4))
    return {"results": res, "actions": acts, "abstractions": abst, "relies": rel}

def arch_a_lines(text):
    """{n: component} of the `- A<n> — C<m> — ` lines of section 4 of an
    architecture (depth format 2, §5.2)."""
    out = {}
    for l in (section_text(text, ARCH_SECTIONS[3]) or "").split("\n"):
        m = re.match(r"^- A([1-9]\d*) \u2014 C([1-9]\d*) \u2014 ", l)
        if m:
            out.setdefault(int(m.group(1)), int(m.group(2)))
    return out

def sl_fields(model):
    """The last components of the fields of the structures (Lean) or records
    (Rocq) of the system layer: an `input` row of ABSTRACTIONS.tsv may name
    one."""
    out = set()
    if dl_language(model) == "rocq":
        _, files, _ = rocq_model(model)
        for rel in dl_system_layer(model, 2):
            out |= {q.split(".")[-1] for q, kw, _, _ in files.get(rel) or [] if kw == "field"}
        return out
    for rel in dl_system_layer(model, 2):
        if rel.endswith(".lean") and rel != dl_prelude(model):
            try:
                out.update(FIELD_NAME.findall(lean_code(read(os.path.join(model, rel)))))
            except OSError:
                continue
    return out

def carrier_bodies(c, model):
    """[(actor, body)] of the model auditors of the whole model: the
    collected launch records of role model-auditor without `systems: yes`
    whose `staged-model:` is the digest of the model (a log HELD or
    UNVERIFIED), one body per component or one for all (§5.4, Q14)."""
    out = []
    dig = digest(model)
    for a, rec in collected_records(c, "model-auditor"):
        bp = f"{c.repro}/audit-body-{a}.md"
        if rec.get("systems") != "yes" and rec.get("staged-model") == dig and os.path.isfile(bp):
            out.append((a, read(bp)))
    return out

def carrier_lines(bodies):
    """({(P<n> or -, key): [verdicts]}, {(P<n>, key)} of the carrier-missing
    lines, [actors whose body is no PASS]) of the union of the bodies of one
    model, every line read after its leading and trailing blanks."""
    lines, missing, failed = {}, set(), []
    for a, body in bodies:
        ls = [l.strip() for l in body.split("\n")]
        if not ls or ls[0] != "Auditor: PASS" or "Auditor: FAIL" in ls[1:]:
            failed.append(a)
        for l in ls[1:]:
            m = CARRIER_LINE.match(l)
            if m:
                lines.setdefault((m.group(1), m.group(2)), []).append(m.group(3))
            m = CARRIER_MISSING.match(l)
            if m:
                missing.add((m.group(1), m.group(2)))
    return lines, missing, failed

def carrier_verdict(lines, pairs):
    """The verdict of the carrier lines of `pairs`: `follows` when every
    line says so, else the first other verdict (a FAIL in one body is a
    FAIL); None without a line."""
    vs = [v for p in pairs for v in lines.get(p, [])]
    if not vs:
        return None
    return next((v for v in vs if v != "follows"), "follows")

def d2_members(typed, system):
    """The member carriers of an invariant row of `system`: every key whose
    typed form is a member form of that system (computed, never listed)."""
    return sorted(k for k, (form, _, s) in typed.items() if form in D2_MEMBERS and s != "-" and same_name(s, system))

def d2_rules(c, model, it, rowmap, typed, d2, keys, sl, systems, fail):
    """The FAIL rules C-D12 and (without --systems) C-D14 of a model of depth
    format 2; returns (rows of ABSTRACTIONS.tsv, rows of RELIES.tsv), [] when
    a file cannot be read."""
    arch = read(c.architecture) if os.path.isfile(c.architecture) else ""
    alines = arch_a_lines(arch)
    abst, probs = d2_tsv(model, "ABSTRACTIONS.tsv", ABSTRACTIONS_HEADER)
    for p in probs:
        fail("C-D12", p)
    abst = abst or []
    acts = d2["actions"]
    ctors = [(s, k, n) for s, cs in acts.items() for k, n in cs or []]
    fields = sl_fields(model) if abst else set()
    seen, sources = set(), set()
    for r in abst:
        where = f"ABSTRACTIONS.tsv:{r['_line']}"
        kind, rid, src, obj = r["kind"], r["id"], r["source"], r["object"]
        if kind not in ("assumption", "input"):
            fail("C-D12", f"{where}: kind {kind!r}, not assumption or input")
            continue
        m = re.fullmatch(r"C([1-9]\d*)", r["component"])
        if not m or int(m.group(1)) not in it.components:
            fail("C-D12", f"{where}: component {r['component']!r}, which is no C<n> line of the architecture")
        m = re.fullmatch(r"A([1-9]\d*)", src)
        if m and int(m.group(1)) in alines:
            sources.add(int(m.group(1)))
        elif src != "model":
            fail("C-D12", f"{where}: source {src!r}, neither an A<n> line of the architecture nor model")
        if kind == "assumption":
            if not re.fullmatch(r"I[1-9]\d*", rid) or rid in seen:
                fail("C-D12", f"{where}: id {rid!r}, not an I<n> of its own")
            seen.add(rid)
            if obj == "-" or sl.get(obj.split(".")[-1]) is None:
                fail("C-D12", f"{where}: the predicate {obj!r} is not declared in the system layer")
            if r["witness"] == "-" or (r["witness"] == "axiom") != (r["moves"] == "-") or \
                    r["stands-for"] != "-":
                fail("C-D12", f"{where}: an assumption row has its witness, its moves theorem (or axiom and -) "
                              "and stands-for -")
            if rid not in d2["abstractions"]:
                fail("C-D12", f"{where}: no `abstraction {rid} ok` line in the typed file (the typed reader did "
                              "not confirm that its witness is an Assumes of its predicate and its moves theorem "
                              "a Moves or Live of a system whose closure holds it)")
        else:
            if rid != "-" or r["witness"] != "-" or r["moves"] != "-" or \
                    not re.fullmatch(r"[^\s:]+: \S.*", r["stands-for"]):
                fail("C-D12", f"{where}: an input row has id, witness and moves -, and stands-for "
                              "'<parameter>: <one sentence>'")
            hit = [n for s, k, n in ctors if same_name(k, obj)]
            if not (any(n > 0 for n in hit) or (not hit and obj.split(".")[-1] in fields)):
                fail("C-D12", f"{where}: {obj!r} is neither an action constructor that takes arguments (an "
                              "`action` line of the typed file) nor a field of the system layer")
    for n in sorted(set(alines) - sources):
        fail("C-D12", f"A{n} of the architecture is the source of no row of ABSTRACTIONS.tsv")
    want = {r["id"] for r in abst if r["kind"] == "assumption" and (r["source"] == "model" or r["witness"] == "axiom")}
    homes = {f"I{n_}" for n_, _ in idealizations(model)}
    for i in sorted(want - homes, key=lambda x: int(x[1:])):
        fail("C-D12", f"{i} (source model or witness axiom) has no home line in IDEALIZATIONS.md")
    for i in sorted(homes - want, key=lambda x: int(x[1:])):
        fail("C-D12", f"IDEALIZATIONS.md: the home line {i} is no assumption row of source model or of witness "
                      "axiom of ABSTRACTIONS.tsv")
    if systems:
        return abst, []
    relies, probs = d2_tsv(model, "RELIES.tsv", RELIES_HEADER)
    for p in probs:
        fail("C-D14", p)
    relies = relies or []
    for r in relies:
        where = f"RELIES.tsv:{r['_line']}"
        p, key, rel = r["property"], r["key"], r["relation"]
        if p not in rowmap:
            fail("C-D14", f"{where}: {p!r} is no row of PROPERTIES.tsv")
        if rel not in ("implies", "differs", "unlinked", "none"):
            fail("C-D14", f"{where}: relation {rel!r}, not implies, differs, unlinked or none")
            continue
        if (key == "-") != (rel == "none") or (key != "-" and keys and key not in keys):
            fail("C-D14", f"{where}: key {key!r} ({'-' if rel == 'none' else 'an outline key'} for a row {rel})")
        if (r["theorem"] == "-") != (rel in ("unlinked", "none")) or (rel == "unlinked" and r["note"] in ("", "-")):
            fail("C-D14", f"{where}: a row {rel} has {'its theorem' if rel in ('implies', 'differs') else 'theorem -'}"
                          f"{' and its reason in note' if rel == 'unlinked' else ''}")
        if rel in ("implies", "differs") and d2["relies"].get((p, key), (None,))[0] != rel:
            fail("C-D14", f"{where}: no `relies {p} {key} {rel} ok` line in the typed file (the typed reader did "
                          f"not confirm that {r['theorem']} is {'an Implies' if rel == 'implies' else 'a Differs'} "
                          "of the contract of that key, with allowed axioms)")
    for n in sorted(it.props):
        r = rowmap.get(f"P{n}")
        if it.props[n][1] != "safety" or not r or r["grade"] not in ("thm", "assumed"):
            continue
        mem = d2_members(typed, r["system"]) if r["kind"] == "invariant" else []
        if not mem and not any(x["property"] == f"P{n}" for x in relies):
            fail("C-D14", f"P{n}: a safety property of grade {r['grade']} with no member carrier and no row of "
                          "RELIES.tsv (a row none says no key carries it)")
    return abst, relies

# --- audit_gate: the same text in bin/cc-lint.sh and bin/cc-actor.sh
# (tests/test_depth.py test_audit_gate_one_text compares the two copies).
# A system auditor's body is a PASS of a system layer (design/more-proofs-4.md
# §2.3, §3.6) when it starts with `Auditor: PASS`, holds one `statement P<n>
# faithful` line per row of PROPERTIES.tsv of grade thm or assumed and one
# `system <name> C<n> faithful` line per system of an invariant row, and no
# line that says weaker or unrelated. In depth format 2
# (design/better-formal-model-for-cc-6.md §5.3) it also holds one `nature`
# line per row of grade thm or assumed, one `assumption I<n> faithful` line
# per assumption row of ABSTRACTIONS.tsv, and one `input` line per action
# constructor that takes arguments of every system of an invariant row (the
# `action` lines of the typed file; `input <system> -` for `action <system>
# - -`), none `plain` or `declared` only: an `undeclared`, `stronger` or
# `unrelated` line fails. Anything else is read as a FAIL.
def ag_rows(model):
    """The rows of the PROPERTIES.tsv of a model, as dicts, or None."""
    try:
        lines = open(os.path.join(model, "PROPERTIES.tsv"), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        return None
    head = lines[0].split("\t") if lines else []
    return [dict(zip(head, l.split("\t"))) for l in lines[1:] if l.strip()]

def ag_ident_digest(text, fmt=1):
    """The digest of the identified lines of an architecture (`- C<n> — `,
    `- X<n> — `, `- P<n> — `, the `state` lines among them, and in depth
    format 2 the `- A<n> — ` lines), in order: what a system layer is
    written and audited against (review 2, finding 8). A change of prose
    leaves it unchanged; a format-1 digest is the same as before format 2."""
    kinds = "ACPX" if isinstance(fmt, int) and fmt >= 2 else "CPX"
    lines = [l.rstrip() for l in text.split("\n") if re.match(r"^- [" + kinds + r"][1-9]\d* \u2014 ", l)]
    return hashlib.sha256("".join(l + "\n" for l in lines).encode()).hexdigest()

def ag_same(a, b):
    """Two names of one declaration: equal, or one a suffix of the other
    after a dot (`Toy.GateAct.pass`, `pass`)."""
    return a == b or a.endswith("." + b) or b.endswith("." + a)

def ag_abstractions(model):
    """The rows of the ABSTRACTIONS.tsv of a model, as dicts, or None."""
    try:
        lines = open(os.path.join(model, "ABSTRACTIONS.tsv"), encoding="utf-8", errors="replace").read().split("\n")
    except OSError:
        return None
    head = lines[0].split("\t") if lines else []
    return [dict(zip(head, l.split("\t"))) for l in lines[1:] if l.strip()]

def ag_actions(model, repro):
    """{system: [(constructor, arity)] or None} of the `action` lines of the
    typed file of depth format 2 of a model in repro (None for `action
    <system> - -`: the system's Action is not an inductive type of the
    model), or None when there is no such typed file. A failed run that
    stopped before its typed lines (a FAIL C-D9 of a probe: no `action`
    line) says nothing of the systems: the run of --systems is read
    instead, so a contract session can still be started to correct what
    failed (the AppArmor campaign, cycle 95)."""
    for systems in (False, True):
        try:
            lines = open(os.path.join(repro, dl_typed_name(model, systems)), encoding="utf-8",
                         errors="replace").read().split("\n")
        except OSError:
            continue
        if not lines or not re.fullmatch(r"depth-typed [2-9]\d*", lines[0]):
            continue
        if "DEPTH-CHECK PASS" not in lines and not any(l.startswith("action ") for l in lines):
            continue
        out = {}
        for l in lines:
            m = re.fullmatch(r"action (\S+) (\S+) (\S+)", l)
            if m and m.group(2) == "-" and m.group(3) == "-":
                out[m.group(1)] = None
            elif m and m.group(3).isdigit() and out.get(m.group(1), []) is not None:
                out.setdefault(m.group(1), []).append((m.group(2), int(m.group(3))))
        return out
    return None

def ag_judgements(body):
    """({P<n>: nature}, {(system, constructor or -): verdict}, {I<n>:
    verdict}, [failing lines]) of the depth-format-2 lines of an audit body,
    the first of each, read as ag_verdicts reads the others. An `input`
    line that says undeclared, and an `assumption` line that says stronger
    or unrelated, fail whatever they name."""
    nature, inp, asm, bad = {}, {}, {}, []
    for l in [l.strip() for l in body.split("\n")][1:]:
        m = re.match(r"^nature (P[1-9]\d*) (independent|definitional|input-keyed)(?!\S)", l)
        if m:
            nature.setdefault(m.group(1), m.group(2))
        m = re.match(r"^input (\S+) (\S+) (plain|declared|undeclared)(?!\S)", l)
        if m:
            inp.setdefault((m.group(1), m.group(2)), m.group(3))
            if m.group(3) == "undeclared":
                bad.append(f"input {m.group(1)} {m.group(2)} undeclared")
        m = re.match(r"^assumption (I[1-9]\d*) (faithful|stronger|unrelated)(?!\S)", l)
        if m:
            asm.setdefault(m.group(1), m.group(2))
            if m.group(2) != "faithful":
                bad.append(f"assumption {m.group(1)} {m.group(2)}")
    return nature, inp, asm, bad

def ag_verdicts(body):
    """(first line, {P<n>: verdict}, {(system, C<n>): verdict}, [weaker or
    unrelated lines]) of an audit body, every line read after its leading
    and trailing blanks (a CRLF body, read in text mode, as an LF one): the one reading of the
    gate and of the report (review 3, finding 6). A `statement` or `system`
    line that says weaker or unrelated counts whatever else it names."""
    lines = [l.strip() for l in body.split("\n")]
    stmt, syst, bad = {}, {}, []
    for l in lines[1:]:
        m = re.match(r"^statement (P[1-9]\d*) (\S+)", l)
        if m:
            stmt.setdefault(m.group(1), m.group(2))
        m = re.match(r"^system (\S+) (C[1-9]\d*) (\S+)", l)
        if m:
            syst.setdefault((m.group(1), m.group(2)), m.group(3))
        m = re.match(r"^(statement \S+|system \S+(?: C[1-9]\d*)?) (weaker|unrelated)\b", l)
        if m:
            bad.append(f"{m.group(1)} {m.group(2)}")
        if l == "Auditor: FAIL":
            bad.append("a line 'Auditor: FAIL'")
    return (lines[0] if lines else ""), stmt, syst, bad

def ag_problems(body, model, fmt=1, repro=None):
    """Why the body is not a PASS of the system layer of model; [] for a PASS.
    Read by ag_verdicts; a `system` line names the system in full, as the
    `system` column of PROPERTIES.tsv does, and the component of its
    invariant rows (review 2, finding 7). In depth format 2 `fmt` is 2 and
    `repro` the directory of the typed file of the model (ag_actions)."""
    first, stmt, syst, out = ag_verdicts(body)
    if first != "Auditor: PASS":
        return ["it does not start with 'Auditor: PASS'"]
    rows = ag_rows(model)
    if rows is None:
        return [f"{model}/PROPERTIES.tsv cannot be read"]
    for r in rows:
        if r.get("grade") in ("thm", "assumed") and r.get("kind") != "liveness":
            v = stmt.get(r.get("property", ""))
            if v != "faithful" and not any(o.startswith(f"statement {r.get('property')} ") for o in out):
                out.append(f"statement {r.get('property')} {v or 'missing'}")
    want = sorted({(r.get("system", "-"), r.get("component", "")) for r in rows if r.get("kind") == "invariant"
                   and r.get("system", "-") not in ("-", "")})
    for name, comp in want:
        v = syst.get((name, comp))
        if v != "faithful" and not any(o.startswith(f"system {name} {comp} ") for o in out):
            out.append(f"system {name} {comp} {v or 'missing'}")
    if not (isinstance(fmt, int) and fmt >= 2):
        return out
    nature, inp, asm, bad = ag_judgements(body)
    for r in rows:
        if r.get("grade") in ("thm", "assumed") and r.get("kind") != "liveness" and r.get("property") not in nature:
            out.append(f"nature {r.get('property')} missing")
    abst = ag_abstractions(model)
    if abst is None:
        out.append(f"{model}/ABSTRACTIONS.tsv cannot be read")
    for a in abst or []:
        if a.get("kind") == "assumption" and a.get("id", "") not in asm:
            out.append(f"assumption {a.get('id')} missing")
    acts = ag_actions(model, repro) if repro else None
    if acts is None:
        out.append("no typed file of depth format 2 of this model, whose action lines say which input lines "
                   "are asked (bin/cc-model-check.sh --depth)")
    else:
        for name, comp in want:
            found = [s for s in acts if ag_same(s, name)]
            if not found:
                out.append(f"input {name}: the typed file has no action line for this system")
                continue
            need = ["-"] if acts[found[0]] is None else [k for k, n in acts[found[0]] if n > 0]
            for k in need:
                v = next((v for (s, o), v in inp.items() if ag_same(s, name) and
                          (o == k if "-" in (o, k) else ag_same(o, k))), None)
                if v is None:
                    out.append(f"input {name} {k} missing")
    out.extend(b for b in bad if b not in out)
    return out
# --- end of audit_gate

def collected_records(c, role):
    """[(actor, record)] of the launch records of a role that `collect`
    closed with the result of a barrier log that is HELD or UNVERIFIED
    (review 1, finding 13), in order."""
    out = []
    if not os.path.isdir(c.repro):
        return out
    for n in sorted(os.listdir(c.repro), key=lambda x: [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", x)]):
        m = re.match(r"^launch-(%s-\d+)\.txt$" % role, n)
        if not m:
            continue
        rec = launch_record(c, m.group(1))
        if not rec.get("collected"):
            continue
        lp = f"{c.repro}/barrier-log-{m.group(1)}.txt"
        res = launch_record_of(lp).get("result") if os.path.isfile(lp) else None
        if res not in ("HELD", "UNVERIFIED") or rec["collected"].split()[-1] != res:
            continue
        out.append((m.group(1), rec))
    return out

def system_session_of(c, sdig):
    """The collected system session (`systems: yes` model author) whose
    product laid the system layer sdig, or None (review 2, finding 2)."""
    best = None
    for a, rec in collected_records(c, "model-author"):
        if rec.get("systems") == "yes" and rec.get("systems-sha256") == sdig:
            best = a
    return best

def system_audits(c, sdig):
    """[(actor, body)] of the collected system auditors whose launch record
    names the system layer `sdig` and the identified lines of the
    architecture of record (`identified-sha256:`, review 2, finding 8), the
    latest last: a launch record that `collect` closed with the result of a
    barrier log that is HELD or UNVERIFIED (review 1, finding 13)."""
    out = []
    if not os.path.isdir(c.repro):
        return out
    ident = ag_ident_digest(read(c.architecture), depth_format(c.prefix)[0]) \
        if os.path.isfile(c.architecture) else None
    for n in sorted(os.listdir(c.repro), key=lambda x: [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", x)]):
        m = re.match(r"^launch-(model-auditor-\d+)\.txt$", n)
        if not m:
            continue
        rec = launch_record(c, m.group(1))
        if rec.get("systems") != "yes" or rec.get("systems-sha256") != sdig or not rec.get("collected") or \
                ident is None or rec.get("identified-sha256") != ident:
            continue
        lp = f"{c.repro}/barrier-log-{m.group(1)}.txt"
        res = launch_record_of(lp).get("result") if os.path.isfile(lp) else None
        if res not in ("HELD", "UNVERIFIED") or rec["collected"].split()[-1] != res:
            continue
        bp = f"{c.repro}/audit-body-{m.group(1)}.md"
        if os.path.isfile(bp):
            out.append((m.group(1), read(bp)))
    return out

H1_COMPONENTS = r"^components:((?:\s+C[1-9]\d*(?![\w.-]))+)"

def boundary(c, it):
    """The components inside the boundary: those the outcome of a DECIDED
    `H1` lists after `components:`, or all."""
    rows, _ = decisions(f"{c.cc7}/DECISIONS.md")
    h1 = rows.get("H1")
    if h1 and h1.get("Status") == "DECIDED":
        m = re.match(H1_COMPONENTS, h1.get("Outcome", ""))
        ids = [int(x[1:]) for x in m.group(1).split()] if m else []
        # An id that is no C<n> line (C-C17 fails it) leaves the full boundary.
        if ids and all(i in it.components for i in ids):
            return ids, True
    return sorted(it.components), False

def h8_ident(c):
    """ag_ident_digest of the architecture of record, or None."""
    try:
        return ag_ident_digest(read(c.architecture), depth_format(c.prefix)[0])
    except OSError:
        return None

def h8_state(c, sdig):
    rows, _ = decisions(f"{c.cc7}/DECISIONS.md")
    h8 = rows.get("H8")
    if not h8 or h8.get("Status") != "DECIDED" or simulated_by(h8):
        return "PENDING"
    out = h8.get("Outcome", "")
    m = re.match(r"^accepted ([0-9a-f]{64})(?: ([0-9a-f]{64}))?\b", out)
    if m:
        # The person read the pairs of this layer against these identified
        # lines (review 3, finding 8): both digests, or it is stale.
        return "accepted" if (m.group(1), m.group(2)) == (sdig, h8_ident(c)) else "stale"
    return "rejected" if out.startswith("rejected") else "PENDING"

def system_layer_decls(model):
    """{last component: keyword} of the declarations of the system layer
    (its source files, the same in every depth format)."""
    out = {}
    lang = dl_language(model)
    for rel in dl_system_layer(model, 1):
        if rel == "PROPERTIES.tsv" or rel == dl_prelude(model):
            continue
        if lang == "rocq":
            _, files, _ = rocq_model(model)
            for q, kw, qed, _ in files.get(rel) or []:
                out.setdefault(q.split(".")[-1], "theorem" if kw in ROCQ_THM and qed else "def")
            continue
        try:
            code = lean_code(read(os.path.join(model, rel)))
        except OSError:
            continue
        for kw, name in DECL_NAME.findall(code):
            out.setdefault(name.split(".")[-1], "theorem" if kw in ("theorem", "lemma") else kw)
    return out

def system_layer_imports(model):
    """The imports of the system layer that are neither the prelude nor a file
    of the layer: [(file, import)]. Its source files are the same in every
    depth format."""
    layer = set(dl_system_layer(model, 1))
    bad = []
    if dl_language(model) == "rocq":
        root = rocq_root(model)
        for rel in sorted(layer):
            if not rel.endswith(".v") or rel == "theories/Cleanroom.v":
                continue
            code = rocq_code(read(os.path.join(model, rel)))
            deps = None if code is None else rocq_requires(code, root)
            for d in deps or []:
                f = rocq_resolve([d], set(x for x in dl_files(model) if x.endswith(".v")))
                if not f or f[0] not in layer:
                    bad.append((rel, d if isinstance(d, str) else str(d)))
        return bad
    imps = lean_imports(model)
    for rel in sorted(layer):
        for i in imps.get(rel, []):
            if i != "Cleanroom.lean" and i not in layer:
                bad.append((rel, i[:-5].replace("/", ".")))
    return bad

def pin_prelude(lang):
    """The prelude of the skill pin, as bytes, or None."""
    log = git(".", "log", "--diff-filter=A", "--format=%H", "--", DEPTH_SKILL)
    pins = [x for x in log.stdout.decode("utf-8", "replace").split("\n") if x.strip()] if log.returncode == 0 else []
    if not pins:
        return None
    try:
        r = subprocess.run(["git", "--no-replace-objects", "show", f"{pins[-1]}:{PRELUDE_PIN[lang]}"],
                           capture_output=True, stdin=subprocess.DEVNULL)
    except OSError:
        return None
    return r.stdout if r.returncode == 0 else None

# --- C-D15 (design/better-formal-model-for-cc-6.md §5.3): a file of a model
# of depth format 2 holds only what a positive list names, in both
# languages. The lists are frozen with the format; a format-1 model is read
# as before (ROCQ_UNREAD, a deny list, for Rocq). The text of the rule is
# model-authoring.md (and its Rocq twin), *What a file of the model holds*.

# Lean: the first word of a command, after a doc comment, the attributes and
# the modifiers of CD15_LEAN_MODIFIERS.
CD15_LEAN_COMMANDS = ("def", "theorem", "abbrev", "inductive", "structure", "class", "instance", "axiom", "opaque",
                      "example", "namespace", "section", "end", "open", "variable", "universe", "mutual", "deriving",
                      "set_option")
CD15_LEAN_MODIFIERS = ("private", "protected", "noncomputable")
CD15_LEAN_ATTRS = ("simp", "reducible", "inline", "ext")
CD15_LEAN_OPTIONS = re.compile(r"(?:maxHeartbeats|maxRecDepth|autoImplicit|linter\.[\w.]+)")
# A line in column 0 that does not start a command continues the one before:
# these words, or a character that starts no word (`|`, `⟨`, `(`, `·`, …).
CD15_LEAN_CONTINUE = ("where", "termination_by", "decreasing_by")
# A word of CD15_LEAN_COMMANDS but `open`, `deriving` and `set_option` is
# read only as the first word of a command (`instance` after `deriving`,
# `inductive` after `class` too): one in the middle of a line would start a
# command the reader does not see. The keywords of the other commands of
# Lean (and the modifiers the list leaves out) are refused anywhere; with
# them, a word that starts with `#` (`#eval`, `#print`) and `builtin_…`. A
# command of Lean does not depend on the column, so an indented one is
# refused by its word: the command keywords of the toolchain the list does
# not name are here, read from the command parsers of Lean 4.37.1 (review 1
# of the implementation, finding 9: `unif_hint` changes elaboration); a
# keyword that is also a common name (`check`, `module`, `in`) is not.
CD15_LEAN_PLACED = ("def", "theorem", "abbrev", "inductive", "structure", "class", "instance", "axiom", "opaque",
                    "example", "namespace", "section", "end", "variable", "universe", "mutual")
CD15_LEAN_REFUSED = ("macro", "macro_rules", "syntax", "declare_syntax_cat", "notation", "infix", "infixl", "infixr",
                     "prefix", "postfix", "elab", "elab_rules", "initialize", "attribute", "export",
                     "unsafe", "partial", "nonrec", "local", "scoped", "run_cmd", "run_elab", "run_meta",
                     "add_decl_doc", "binder_predicate", "simproc", "dsimproc", "simproc_decl", "dsimproc_decl",
                     "omit", "include", "seal", "unseal", "import", "prelude", "register_simp_attr",
                     "register_option", "declare_simp_like_tactic", "declare_config_elab", "grind_pattern",
                     "recommended_spelling", "register_tactic_tag", "tactic_extension", "register_linter_set",
                     "unif_hint", "init_quot", "init_grind_norm", "gen_injective_theorems", "with_weak_namespace",
                     "public", "meta", "assert_not_exists", "assert_not_imported", "deprecated_module",
                     "deprecated_syntax", "docs_to_verso", "recall", "unlock_limits", "register_error_explanation",
                     "register_builtin_option", "register_label_attr", "register_parser_alias", "reprove",
                     "test_extern", "norm_cast_add_elim", "show_panel_widgets", "reset_grind_attrs",
                     "grind_annotated", "grind_propagator", "simproc_pattern", "cbv_simproc", "cbv_simproc_decl",
                     "cbv_simproc_pattern", "declare_command_config_elab", "declare_command_config_elab_legacy",
                     "declare_config_elab_legacy", "declare_bitwise_int_theorems", "declare_bitwise_uint_theorems",
                     "declare_decidable_int_quantifiers", "declare_decidable_uint_quantifiers", "declare_eval_bin",
                     "declare_eval_bin_bitwise", "declare_eval_bin_bool_pred", "declare_int_theorems",
                     "declare_sint_simprocs", "declare_uint_simprocs", "declare_uint_theorems",
                     "set_premise_selector", "compile_inductive", "irreducible_def",
                     # read again from 4.35.0 and 4.37.1 (review 3 of the implementation, finding 2)
                     "coinductive", "recall?", "register_sym_dsimp", "register_sym_simp", "register_try?_tactic",
                     "set_library_suggestions")
CD15_LEAN_REFUSED_PREFIXES = ("builtin_",)
# The toolchains whose command keywords CD15_LEAN_REFUSED was read from: the
# leading tokens of the `command` category once `Init` is imported (a model
# imports the prelude and its own files only). For indented text the rule is
# a deny list (Appendix J, J7), complete only for the parsers it was read
# from: a format-2 model pins one of these in lean-toolchain, or C-D15 fails
# it (review 2 of the implementation, nit 6). 4.35.0 is the Lean SDK's
# (sdks/lean; Appendix J, J24). A new toolchain joins this tuple after its
# command parsers are read again and the new keywords join CD15_LEAN_REFUSED
# (.kb/cc-corpus.md).
CD15_LEAN_TOOLCHAINS = ("leanprover/lean4:v4.35.0", "leanprover/lean4:v4.37.1")
CD15_WORD = re.compile(r"(?<![\w.'!?\u00ab\u00bb])([^\W\d][\w.'!?]*)")

def lean_blank(text):
    """Lean text with each character of a comment (`--` to the end of the
    line, nested `/- … -/`, doc comments included) and of the contents of a
    string or character literal replaced by a space, the quotes and the line
    breaks kept: an offset in it is one in the text, and no word inside a
    comment or a string is read. A raw string `r#"…"#` is blanked whole."""
    out, i, depth, n = list(text), 0, 0, len(text)
    def blank(a, b):
        for k in range(a, b):
            if out[k] != "\n":
                out[k] = " "
    while i < n:
        if text.startswith("/-", i):
            j, d = i + 2, 1
            while j < n and d:
                if text.startswith("/-", j):
                    d, j = d + 1, j + 2
                elif text.startswith("-/", j):
                    d, j = d - 1, j + 2
                else:
                    j += 1
            blank(i, j)
            i = j
            continue
        if text.startswith("--", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            blank(i, j)
            i = j
            continue
        prev = text[i - 1] if i else " "
        ident_prev = prev.isalnum() or prev in "_.'!?"
        m = re.match(r'r(#*)"', text[i:]) if not ident_prev else None
        if m:
            close = '"' + m.group(1)
            j = text.find(close, i + m.end())
            j = n if j < 0 else j + len(close)
            blank(i, j)
            i = j
            continue
        if text[i] == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            blank(i + 1, min(j, n))
            i = j + 1
            continue
        if text[i] == "'" and not ident_prev:
            m = re.match(r"'(?:\\(?:u\{[0-9a-fA-F]+\}|x[0-9a-fA-F]{2}|.)|[^\\'\n])'", text[i:])
            if m:
                blank(i + 1, i + m.end() - 1)
                i += m.end()
                continue
        i += 1
    return "".join(out)

def cd15_bracket(code, i):
    """The index after the `]` that closes the `[` at code[i], or None."""
    depth = 0
    for j in range(i, len(code)):
        if code[j] == "[":
            depth += 1
        elif code[j] == "]":
            depth -= 1
            if not depth:
                return j + 1
    return None

def cd15_lean(model, rel, files):
    """[(line, what)] of a Lean file of a model of depth format 2 against the
    list of C-D15: its imports (of the prelude and of files of the model),
    then `namespace <Root>` (or `<Root>.<name>`) … its `end`; a file of
    imports only (a root file) passes."""
    out = []
    text = read(os.path.join(model, rel))
    code = lean_blank(text)
    def line_of(o):
        return code.count("\n", 0, o) + 1
    root = rel.split("/")[0]
    root = root[:-5] if root.endswith(".lean") else root
    # The attributes, anywhere.
    for m in re.finditer(r"@\[", code):
        e = cd15_bracket(code, m.start() + 1)
        inner = code[m.end():e - 1] if e else code[m.end():]
        bad = [x.strip() for x in inner.split(",") if x.strip() not in CD15_LEAN_ATTRS]
        if e is None or bad:
            out.append((line_of(m.start()), f"an attribute that holds {(bad or ['?'])[0][:40]!r}: `@[…]` holds "
                                            f"only {', '.join(CD15_LEAN_ATTRS)}"))
    # The options, anywhere.
    for m in re.finditer(r"(?<![\w.'!?])set_option(?![\w.'!?])\s*([^\s]*)", code):
        if not CD15_LEAN_OPTIONS.fullmatch(m.group(1)):
            out.append((line_of(m.start()), f"set_option {m.group(1)[:40]}: an option that is none of "
                                            "maxHeartbeats, maxRecDepth, autoImplicit or a linter. option"))
    for m in re.finditer(r"(?<![\w.'!?])#[A-Za-z_]\w*", code):
        out.append((line_of(m.start()), f"{m.group(0)}: a command the list does not name"))
    # The commands: a line whose text starts in column 0 starts one (after a
    # comment, which is blanked).
    starts = {}
    pos = 0
    for l in text.split("\n"):
        c_ = code[pos:pos + len(l)]
        if l[:1] and not l[:1].isspace() and c_.strip():
            starts[pos + len(c_) - len(c_.lstrip())] = None
        pos += len(l) + 1
    cmds = []                       # (offset, first word, the word after it, offset of the first word)
    for o in sorted(starts):
        i = o
        while True:
            while i < len(code) and code[i].isspace():
                i += 1
            if code.startswith("@[", i):
                e = cd15_bracket(code, i + 1)
                if e is None:
                    break
                i = e
                continue
            m = re.match(r"(" + "|".join(CD15_LEAN_MODIFIERS) + r")(?![\w.'!?])", code[i:])
            if m:
                i += m.end()
                continue
            break
        m = CD15_WORD.match(code, i)
        if not m:
            continue                # a line that starts with no word continues a command
        w = m.group(1)
        if w in CD15_LEAN_CONTINUE:
            continue
        nxt = CD15_WORD.match(code, m.end() + len(code[m.end():]) - len(code[m.end():].lstrip()))
        cmds.append((o, w, nxt.group(1) if nxt else "", m.start()))
    placed = set()
    for o, w, nxt, at in cmds:
        placed.add(at)
        if w == "deriving" and nxt == "instance" or w == "class" and nxt in ("inductive", "abbrev"):
            placed.add(code.index(nxt, at + len(w)))
    for m in CD15_WORD.finditer(code):
        w = m.group(1)
        if w in CD15_LEAN_REFUSED or w.startswith(CD15_LEAN_REFUSED_PREFIXES):
            if not (w == "import" and m.start() in [a for _, x, _, a in cmds if x == "import"]):
                out.append((line_of(m.start()), f"`{w}`: a command or a modifier the list does not name"))
        elif w in CD15_LEAN_PLACED and m.start() not in placed:
            out.append((line_of(m.start()), f"`{w}` that does not start a line in column 0: a command starts "
                                            "a line"))
        elif w.startswith("_root_") and any(code[:m.start()].rstrip().endswith(k) for k in
                                            ("def", "theorem", "abbrev", "inductive", "structure", "class",
                                             "instance", "axiom", "opaque")):
            out.append((line_of(m.start()), f"{w}: a declared name that starts with _root_."))
    # The file: the imports, then `namespace <Root>` … `end <Root>`.
    stack, phase = [], "imports"
    for o, w, nxt, at in cmds:
        ln = line_of(o)
        if phase == "imports" and w == "import":
            mod = nxt
            target = mod.replace(".", "/") + ".lean"
            if mod != "Cleanroom" and target not in files:
                out.append((ln, f"import {mod or '?'}: neither the prelude nor a file of the model"))
            continue
        if w == "import":
            out.append((ln, "an import after the first command"))
            continue
        if phase == "imports":
            phase = "body"
            if w != "namespace" or not (nxt == root or nxt.startswith(root + ".")):
                out.append((ln, f"`{w}` before `namespace {root}`: a file is its imports, then namespace {root} "
                                f"… end {root}"))
                phase = "outside"
                continue
            stack.append(root)
            continue
        if phase == "after":
            out.append((ln, f"`{w}` after `end {root}`: outside the namespace {root}"))
            continue
        if phase == "outside":
            continue
        if w not in CD15_LEAN_COMMANDS:
            if w not in CD15_LEAN_REFUSED and not w.startswith(CD15_LEAN_REFUSED_PREFIXES):     # else named above
                out.append((ln, f"a command that starts with `{w}`, which the list does not name"))
            continue
        if w in ("namespace", "section", "mutual"):
            stack.append(nxt if w == "namespace" else w)
        elif w == "end":
            if stack:
                stack.pop()
            if not stack:
                phase = "after"
    if phase == "body":
        out.append((line_of(len(code)), f"no `end {root}` closes the file"))
    return out

# Rocq: outside a proof, the first word of a sentence after its attributes
# and the legacy prefixes; inside a proof, after bullets and braces, a
# lowercase word or a goal selector.
CD15_ROCQ_COMMANDS = ("Definition", "Fixpoint", "Inductive", "Record", "Theorem", "Lemma", "Example", "Class",
                      "Instance", "Axiom", "Parameter", "Section", "End", "Module", "Variable", "Context", "Open",
                      "Import", "Arguments", "Proof", "Qed", "Defined", "Set", "Unset")
CD15_ROCQ_ATTRS = ("local", "global", "export")
CD15_ROCQ_OPTIONS = re.compile(r"(?:Implicit\s+Arguments|Strict\s+Implicit|Contextual\s+Implicit|"
                               r"Maximal\s+Implicit\s+Insertion)")
CD15_ROCQ_SELECTOR = re.compile(r"(?:\d+(?:\s*-\s*\d+)?(?:\s*,\s*\d+(?:\s*-\s*\d+)?)*|!|\[\s*" + ROCQ_IDENT +
                                r"\s*\])\s*:")

def cd15_rocq(model, rel, root):
    """[(line, what)] of a Rocq file of a model of depth format 2 against the
    list of C-D15."""
    out = []
    code = rocq_code(read(os.path.join(model, rel)))
    if code is None:
        return [(1, "cannot be lexed (a comment or a string left open)")]
    def line_of(o):
        return code.count("\n", 0, o) + 1
    for m in re.finditer(r"#\[", code):
        e = cd15_bracket(code, m.start() + 1)
        inner = code[m.end():e - 1] if e else code[m.end():]
        bad = [x.strip() for x in inner.split(",") if x.strip() not in CD15_ROCQ_ATTRS]
        if e is None or bad:
            out.append((line_of(m.start()), f"an attribute that holds {(bad or ['?'])[0][:40]!r}: `#[…]` holds "
                                            f"only {', '.join(CD15_ROCQ_ATTRS)}"))
    phase, proof = "requires", False
    for sent, at in rocq_sentences(code):
        ln = line_of(at)
        s = sent
        while True:
            a = re.match(r"#\[", s)
            if not a:
                break
            e = cd15_bracket(s, 1)
            s = s[e:].lstrip() if e else ""
        if proof:
            b = ROCQ_BULLETS_RE.match(s)
            s = s[b.end():] if b else s
            if not s:
                continue
            if re.fullmatch(r"Qed|Defined", s):
                proof = False
                continue
            if re.match(r"Proof(?:\s+using\b|$)", s) or re.match(r"[a-z]", s) or CD15_ROCQ_SELECTOR.match(s):
                continue
            w = s.split()[0]
            out.append((ln, f"inside a proof, a sentence that starts with {w[:30]!r}: a lowercase word or a goal "
                            "selector"))
            if w in ("Admitted", "Abort", "Save"):
                proof = False
            if w not in CD15_ROCQ_COMMANDS:
                continue
            # A declaration: the proof was not closed; read it outside one.
            proof = False
        if phase == "requires":
            m = re.fullmatch(r"From\s+(" + ROCQ_IDENT + r")\s+Require\s+Import((?:\s+[A-Za-z_][\w']*(?:\.[A-Za-z_]"
                             r"[\w']*)*)+)", s)
            if m and m.group(1) in ("Stdlib", root):
                continue
            phase = "body"
        while True:
            p = re.match(r"(?:Local|Global|Export)\s+", s)
            if not p:
                break
            s = s[p.end():]
        w = re.match(r"[A-Za-z_][\w']*", s)
        w = w.group(0) if w else s[:1]
        if w not in CD15_ROCQ_COMMANDS:
            what = "a Require after a declaration, or not `From Stdlib|<Root> Require Import …`" \
                if w in ("From", "Require") else "the list does not name it"
            out.append((ln, f"a sentence that starts with {w[:30]!r}: {what}"))
            continue
        rest = s[len(w):]
        if w == "Module" and not re.fullmatch(r"\s+" + ROCQ_IDENT, rest) or \
                w == "Module" and rest.split()[0] in ("Type", "Import", "Export"):
            out.append((ln, f"{s[:40]!r}: only a plain `Module <name>.` (no type, no functor argument)"))
        elif w == "Open" and not re.fullmatch(r"\s+Scope\s+" + ROCQ_IDENT, rest):
            out.append((ln, f"{s[:40]!r}: only `Open Scope <scope>`"))
        elif w in ("Set", "Unset") and not CD15_ROCQ_OPTIONS.fullmatch(rest.strip()):
            out.append((ln, f"{w} {' '.join(rest.split())[:40]}: an option that is none of Implicit Arguments, "
                            "Strict Implicit, Contextual Implicit, Maximal Implicit Insertion"))
        elif w == "Proof":
            proof = True
        elif w in ("Theorem", "Lemma") or (w in ("Definition", "Fixpoint", "Example", "Instance")
                                            and not rocq_toplevel(rest, ":=")):
            # A statement without its term: a proof follows.
            proof = not (w in ("Theorem", "Lemma") and rocq_toplevel(rest, ":="))
    return out

def cd15_problems(model, systems):
    """[(file, line, what)] of rule C-D15 over the source files of a model of
    depth format 2 other than the prelude; with --systems, over those of its
    system layer only."""
    lang = dl_language(model)
    files = set(dl_files(model))
    rels = dl_system_layer(model, 2) if systems else sorted(files)
    out = []
    root = rocq_root(model) if lang == "rocq" else None
    if lang == "lean":
        try:
            tc = read(os.path.join(model, "lean-toolchain")).strip()
        except (OSError, UnicodeDecodeError):
            tc = None
        if tc not in CD15_LEAN_TOOLCHAINS:
            out.append(("lean-toolchain", 1, f"{(tc or 'none')[:60]!r}: the list of C-D15 is read from the command "
                                             f"parsers of {', '.join(CD15_LEAN_TOOLCHAINS)} only"))
    for rel in rels:
        if rel == dl_prelude(model):
            continue
        try:
            if lang == "lean" and rel.endswith(".lean"):
                got = cd15_lean(model, rel, files)
            elif lang == "rocq" and rel.startswith("theories/") and rel.endswith(".v"):
                got = cd15_rocq(model, rel, root)
            else:
                continue
        except (OSError, UnicodeDecodeError):
            got = [(1, "cannot be read")]
        out += [(rel, ln, w) for ln, w in sorted(set(got))]
    return out

def depth_measure(c, model, fmt, why, previous, systems, excluded, adopted):
    """The depth report of a measured model (§3.5); exit 1 on a FAIL."""
    rep = []
    fails = []
    def fail(rule, msg):
        fails.append(f"FAIL {rule} {msg}")
    lang = dl_language(model)
    names, xdig = excluded
    it = Intent(read(c.architecture), fmt) if os.path.isfile(c.architecture) else Intent("")
    identified = bool(it.components)
    print(f"depth: {fmt} ({why})" if identified or adopted else f"depth: legacy (text without identified lines)")
    print(f"excluded: {len(names)} names ({xdig[:12] if xdig else '-'})")
    inside, typed_b = boundary(c, it)
    if identified:
        print(f"boundary: {' '.join(f'C{n}' for n in inside) if typed_b else 'all'}")
    mdig, sdig = dl_model_digest(model), dl_systems_digest(model, fmt)
    pre = os.path.join(model, dl_prelude(model))
    # --- C-D0, the precondition
    if not os.path.isfile(pre):
        fail("C-D0", f"{model}/{dl_prelude(model)}: no prelude")
        pre_sha = None
    else:
        pre_sha = sha256_file(pre)
        if pre_sha not in PRELUDE_DIGESTS[lang]:
            fail("C-D0", f"{model}/{dl_prelude(model)}: a prelude no template shipped (sha256 {pre_sha[:12]})")
        elif why.startswith("pin "):
            pinned = pin_prelude(lang)
            if pinned is None:
                fail("C-D0", f"the skill pin holds no {PRELUDE_PIN[lang]}")
            elif sha256_bytes(pinned) != pre_sha:
                fail("C-D0", f"{model}/{dl_prelude(model)} is not the prelude of the skill pin")
    rows, probs = properties(model)
    for p in probs:
        fail("C-D0", p)
    rows = rows or []
    rowmap = {}
    for r in rows:
        if r["property"] in rowmap:
            fail("C-D0", f"PROPERTIES.tsv: two rows for {r['property']}")
        rowmap[r["property"]] = r
    if identified and rows is not None and not probs:
        for n in sorted(it.props):
            if f"P{n}" not in rowmap:
                fail("C-D0", f"PROPERTIES.tsv: no row for P{n}")
        for p in rowmap:
            if not re.fullmatch(r"P[1-9]\d*", p) or int(p[1:]) not in it.props:
                fail("C-D0", f"PROPERTIES.tsv: a row for {p}, which is no P<n> line of the architecture")
    decls = {} if systems else contract_decls(model, fmt)
    if not systems:
        for key, ds in sorted(decls.items()):
            for d in ds:
                if identified and d["component"] not in it.components:
                    fail("C-D0", f"{d['file']}: {d['name']} names component {d['component']}, "
                                 "which is no C<n> of the architecture")
                elif not identified and d["component"] != 0:
                    fail("C-D0", f"{d['file']}: {d['name']} names component {d['component']}; "
                                 "the architecture has no C<n> line (component 0)")
    if dl_language(model) == "lean" and os.path.isfile(os.path.join(model, "lakefile.lean")):
        # Code Lake runs to read the configuration (review 3, finding 4).
        fail("C-D0", "lakefile.lean: a model of the depth format is configured by lakefile.toml only")
    if dl_language(model) == "rocq":
        # The layout rule of bin/cc-model-check.sh (theories/A.v beside
        # theories/A/), stated here too so that the FAIL line is in the depth
        # report, hence in depth-findings.txt of the next continue: the gate's
        # own output is staged for no session. --systems reads no file of the
        # contract layer, so it names none.
        for s in dl_files(model):
            if s.startswith("theories/") and s.endswith(".v") and os.path.isdir(os.path.join(model, s[:-2])) \
                    and not (systems and (dl_contract_file(model, s) or dl_contract_file(model, s[:-2] + "/"))):
                fail("C-D0", f"{s} and the directory {s[:-2]}/ give two modules one name prefix: keep one of "
                             "the two (the file, or the directory with its modules), never both")
    # --- C-D15, read by the lexer, before the typed file: a format-2 model
    # holds only what its list names.
    cd15_files = set()
    if isinstance(fmt, int) and fmt >= 2:
        for rel, ln, what in cd15_problems(model, systems):
            cd15_files.add(rel)
            fail("C-D15", f"{rel}:{ln}: {what}")
    tp, head, tlines = typed_file(c, model, systems)
    if head is None:
        fail("C-D0", f"no typed file {tp} for this model (bin/cc-model-check.sh --depth {model}"
                     f"{' --systems' if systems else ''})")
    else:
        for k, v in (("model-sha256", mdig), ("prelude-sha256", pre_sha), ("systems-sha256", sdig)):
            if head.get(k) != v:
                fail("C-D0", f"{tp}: {k} is not that of the model")
        if head.get("depth-typed") != str(fmt) or "tool" not in head:
            fail("C-D0", f"{tp}: its head is not that of a typed file")
        if not tlines or tlines[-1] != "DEPTH-CHECK PASS":
            # The reasons the typed reader wrote (review 3, finding 1), then
            # the gate.
            for l in tlines:
                if l.startswith("FAIL C-D9 "):
                    fail("C-D9", l[len("FAIL C-D9 "):])
            fail("C-D0", f"{tp}: it does not end with DEPTH-CHECK PASS (rule C-D9 of the typed reader)")
    audits = [] if adopted else system_audits(c, sdig)
    if identified and not adopted and not systems:
        if system_session_of(c, sdig) is None:
            fail("C-D0", f"the system layer {sdig[:12]} is not one a collected system session laid (start "
                         f"model-author {c.prefix} --systems): a contract session changed it, or no system "
                         "session wrote it")
        elif not audits:
            fail("C-D0", f"no collected system auditor (start model-auditor {c.prefix} --systems) "
                         f"audited the system layer {sdig[:12]}")
        else:
            for why_ in ag_problems(audits[-1][1], model, fmt, c.repro):
                fail("C-D0", f"the body of {audits[-1][0]}, the system auditor of {sdig[:12]}, is not a PASS: "
                             f"{why_}")
    typed = {}
    for l in tlines:
        p = l.split()
        if p and p[0] == "typed" and len(p) == 5:
            typed[p[1]] = (p[2], p[3], p[4])
    laws = {l.split()[1]: l.split()[2] for l in tlines if l.startswith("law ") and len(l.split()) == 3}
    pairs = {l.split()[1] for l in tlines if l.startswith("pair ") and l.endswith(" ok")}
    keys = []
    if not systems and os.path.isfile(c.outline):
        try:
            keys = sorted(k for k in json.loads(read(c.outline)).get("fun", {}) if k not in names)
        except (ValueError, AttributeError):
            keys = []
    if not identified:
        for l in fails:
            print(l)
        n = {f: 0 for f in forms(fmt)}
        for k in keys:
            ds = decls.get(k, [])
            n[ds[0]["form"] if len(ds) == 1 else "opaque"] += 1
        print("INFO C-D7 forms: " + " ".join(f"{f} {n[f]}" for f in forms(fmt)))
        print("DEBT C-D5 legacy")
        print("judged: legacy (text without identified lines)")
        sys.exit(1 if fails else 0)
    if fails:
        for l in fails:
            print(l)
        print("judged: not measured (C-D0)")
        sys.exit(1)
    # --- C-D1
    sl = system_layer_decls(model)
    grades = readme_grades(model, fmt) or {}
    def graded(name):
        return set().union(*[v for k, v in grades.items() if same_name(k, name)] or [set()])
    for p, r in sorted(rowmap.items(), key=lambda x: int(x[0][1:])):
        n = int(p[1:])
        cm, kind, *_ = it.props.get(n, (None, None))
        if r["component"] != f"C{cm}":
            fail("C-D1", f"PROPERTIES.tsv {p}: component {r['component']}, while its line names C{cm}")
        if r["kind"] not in ("invariant", "law", "liveness"):
            fail("C-D1", f"PROPERTIES.tsv {p}: kind {r['kind']!r}, not invariant, law or liveness")
        if (r["kind"] == "liveness") != (kind == "liveness"):
            fail("C-D1", f"PROPERTIES.tsv {p}: a liveness row exactly for a liveness line ({p} is {kind})")
        if r["grade"] not in ("thm", "def", "assumed"):
            fail("C-D1", f"PROPERTIES.tsv {p}: grade {r['grade']!r}")
        if r["kind"] == "liveness":
            if (r["system"], r["theorem"], r["excludes"], r["grade"], r["reason"]) != ("-", "-", "-", "def", "liveness"):
                fail("C-D1", f"PROPERTIES.tsv {p}: a liveness row is '-', '-', '-', 'def', 'liveness'")
            continue
        if (r["grade"] == "thm") != (r["reason"] == "-") or \
                (r["reason"] != "-" and not re.fullmatch(r"unproved: \S.*|needs I[1-9]\d*", r["reason"])):
            fail("C-D1", f"PROPERTIES.tsv {p}: reason {r['reason']!r} for grade {r['grade']}")
        mi = re.fullmatch(r"needs I([1-9]\d*)", r["reason"])
        if mi and mi.group(1) not in {n_ for n_, _ in idealizations(model)}:
            fail("C-D1", f"PROPERTIES.tsv {p}: needs I{mi.group(1)}, which is no home line of "
                         f"{model}/IDEALIZATIONS.md")
        if r["kind"] == "invariant":
            if r["system"] == "-" or sl.get(r["system"].split(".")[-1]) is None:
                fail("C-D1", f"PROPERTIES.tsv {p}: the system {r['system']!r} is not declared in the system layer")
            if r["grade"] == "thm" and r["excludes"] == "-":
                fail("C-D1", f"PROPERTIES.tsv {p}: an invariant row of grade thm without its excludes theorem")
        elif r["system"] != "-" or r["excludes"] != "-":
            fail("C-D1", f"PROPERTIES.tsv {p}: a law row has system and excludes '-'")
        for col in ("theorem", "excludes"):
            nm = r[col]
            if nm == "-":
                if col == "theorem" and r["grade"] == "thm":
                    fail("C-D1", f"PROPERTIES.tsv {p}: grade thm and no theorem")
                continue
            kw = sl.get(nm.split(".")[-1])
            if kw is None:
                fail("C-D1", f"PROPERTIES.tsv {p}: {nm} is not declared in the system layer")
            elif r["grade"] == "thm" and kw != "theorem":
                fail("C-D1", f"PROPERTIES.tsv {p}: {nm} is graded thm and declared as a {kw}, not a theorem")
            g = graded(nm)
            want = r["grade"] if col == "theorem" else "thm"
            # Under --systems the README is not there: the contract session
            # writes it (review 2, finding 1).
            if not systems and (r["grade"] == "thm" or col == "theorem") and g != {want}:
                fail("C-D1", f"PROPERTIES.tsv {p}: {nm} is {want} here and {sorted(g) or 'ungraded'} in README.md")
        if r["kind"] == "invariant" and r["grade"] == "thm" and p not in pairs:
            fail("C-D1", f"PROPERTIES.tsv {p}: an invariant row of grade thm and no `pair {p} ok` line in the "
                         "typed file (the typed reader did not confirm its theorem and excludes)")
        if r["kind"] == "law" and r["grade"] == "thm" and p not in laws:
            fail("C-D1", f"PROPERTIES.tsv {p}: a law row of grade thm and no `law {p}` line in the typed file "
                         "(the typed reader did not read its theorem)")
    if lang == "rocq":
        # A sentence the readers do not read (ROCQ_UNREAD, a functor, a file
        # left open) makes its file declare nothing: fail closed.
        _, _, unread = rocq_model(model)
        if systems:
            # --systems reads the system layer only: a message about a file
            # of the contract layer would carry its text into the stage of a
            # system session (review 4, finding 2).
            layer = set(dl_system_layer(model, fmt))
            unread = {r_: w for r_, w in unread.items() if r_ in layer}
        for rel, w in sorted(unread.items()):
            # A file C-D15 refuses is named once, by that rule.
            if rel not in cd15_files:
                fail("C-D1", f"{rel} {w}")
    for rel, imp in system_layer_imports(model):
        fail("C-D1", f"{rel}: imports {imp}, which is neither the prelude nor a file of the system layer")
    if not systems:
        for key, ds in sorted(decls.items()):
            if len(ds) > 1:
                fail("C-D1", f"the key {key} is the name of {' '.join(d['name'] for d in ds)}")
            if keys and key not in keys and key not in names:
                fail("C-D1", f"{ds[0]['name']}: \"{key}\" is not a key of the outline")
        for key in keys:
            ds = decls.get(key, [])
            mine = ds[0] if len(ds) == 1 else None
            t = typed.get(key)
            if mine is None:
                if t is not None and t[0] != "opaque":
                    fail("C-D1", f"typed {key} {' '.join(t)}: the lexer reads no declaration of the strict shape")
                continue
            if t is None:
                fail("C-D1", f"{mine['name']} ({key}): no typed line")
                continue
            sys_ok = (t[2] == "-" and mine["system"] == "-") or (t[2] != "-" and mine["system"] != "-" and
                                                                  same_name(t[2], mine["system"]))
            if t[0] != mine["form"] or t[1] != str(mine["component"]) or not sys_ok:
                fail("C-D1", f"typed {key} {' '.join(t)}: the lexer reads {mine['form']} {mine['component']} "
                             f"{mine['system']}")
        for key in typed:
            if key not in decls:
                fail("C-D1", f"typed {key}: no declaration of the contract layer names it")
        code = ""
        for rel in dl_files(model):
            if dl_contract_file(model, rel):
                t_ = read(os.path.join(model, rel))
                code += (rocq_code(t_) or "") if lang == "rocq" else lean_code(t_)
        if not re.search(r"(?<![\w'.])allContracts\b\s*:", code) and \
                not re.search(r"Definition\s+allContracts\b", code):
            fail("C-D1", "no allContracts in the contract layer")
        if not re.search(r"allContracts\.length\s*=\s*\d+|length\s+allContracts\s*=\s*\d+", code):
            fail("C-D1", "no count theorem (allContracts.length = N) in the contract layer")
    fmt2 = isinstance(fmt, int) and fmt >= 2
    d2 = d2_typed(tlines) if fmt2 else None
    abst, relies = d2_rules(c, model, it, rowmap, typed, d2, keys, sl, systems, fail) if fmt2 else ([], [])
    # --- the report
    comp_contracts = {n: [] for n in it.components}
    unassigned = 0
    for key in keys:
        ds = decls.get(key, [])
        if len(ds) == 1 and ds[0]["component"] in comp_contracts:
            d = dict(ds[0], key=key)
            t = typed.get(key)
            if t and t[2] != "-":
                d["sysname"] = t[2]
            else:
                d["sysname"] = d["system"]
            comp_contracts[d["component"]].append(d)
        else:
            unassigned += 1
    audit_lines = {}
    auditor = "-"
    if audits:
        auditor = audits[-1][0]
        # Read as the gate reads it (ag_verdicts; review 3, finding 6).
        audit_lines = {k: v for k, v in ag_verdicts(audits[-1][1])[1].items()
                       if v in ("faithful", "weaker", "unrelated")}
    nature, assumed_v = (ag_judgements(audits[-1][1])[0::2] if audits else ({}, {}))
    debt = {"C-D2": [], "C-D8": [], "C-D3": [], "C-D4": [], "C-D5": []}
    proved_inv = {}
    for p, r in rowmap.items():
        if r["kind"] == "invariant" and r["grade"] == "thm" and p in pairs:
            proved_inv.setdefault(int(r["component"][1:]) if r["component"][1:].isdigit() else 0, []).append(r)
    lines_out = []
    for n in sorted(it.components):
        cs = comp_contracts[n]
        cnt = {f: sum(1 for d in cs if d["form"] == f) for f in forms(fmt)}
        members = sum(cnt[f] for f in member_forms(fmt))
        klass = it.klass(n)
        if not systems:
            lines_out.append(f"component C{n} {klass} members {members} " +
                             " ".join(f"{f} {cnt[f]}" for f in forms(fmt)))
    if not systems:
        for n in sorted(it.components):
            cs = comp_contracts[n]
            bysys = {}
            for d in cs:
                if d["form"] in member_forms(fmt):
                    bysys.setdefault(d["sysname"], []).append(d)
            for s in sorted(bysys):
                acts = {d["arg"] for d in bysys[s] if d["form"] == "refines"}
                unb = sum(1 for d in bysys[s] if d2 and d2["results"].get(d["key"], ("",))[0] == "unbounded")
                lines_out.append(f"shape C{n} {s} members {len(bysys[s])} action-sets {len(acts)}"
                                 + (f" unbounded {unb}" if fmt2 else ""))
            fun = [d for d in cs if d["form"] == "functional"]
            if fun:
                specs = {d["arg"] for d in fun}
                anchored = {s_ for s_ in specs if re.fullmatch(r"[^\W\d][\w'.]*", s_) and s_.split(".")[-1] in sl}
                lines_out.append(f"shape C{n} functional {len(fun)} specs {len(specs)} anchored {len(anchored)}")
        for n in sorted(it.components):
            cs = comp_contracts[n]
            weak = sum(1 for d in cs if d["form"] in ("codes", "opaque"))
            lines_out.append(f"share C{n} weak {weak}/{len(cs)}")
    for n in sorted(it.props):
        cm, kind, *_ = it.props[n]
        r = rowmap.get(f"P{n}", {})
        mark = laws.get(f"P{n}", "-")
        mark = mark if mark in ("trivial", "foreign") else "-"
        lines_out.append(f"property P{n} C{cm} {kind} {r.get('kind', '-')} {r.get('grade', '-')} {mark} "
                         f"audit:{audit_lines.get(f'P{n}', '-')}" + (f" nature:{nature.get(f'P{n}', '-')}" if fmt2 else ""))
    if not systems:
        for n in sorted(it.components):
            bysys = {}
            for d in comp_contracts[n]:
                if d["form"] in member_forms(fmt):
                    bysys.setdefault(d["sysname"], {}).setdefault(d["form"], []).append(d["key"])
            for s in sorted(bysys):
                parts = [f"{f}: {' '.join(sorted(bysys[s][f]))}" for f in member_forms(fmt) if f in bysys[s]]
                lines_out.append(f"members C{n} {s} {' '.join(parts)}")
        for n in sorted(it.components):
            cs = comp_contracts[n]
            o = sum(1 for d in cs if d["form"] == "opaque")
            if o:
                debt["C-D2"].append(f"DEBT C-D2 C{n} opaque {o}")
            k = sum(1 for d in cs if d["form"] == "codes")
            if k:
                debt["C-D8"].append(f"DEBT C-D8 C{n} codes {k}")
        if unassigned:
            debt["C-D2"].append(f"DEBT C-D2 unassigned opaque {unassigned}")
    not_proved = 0
    ideal_ids = {n_ for n_, _ in idealizations(model)}
    for n in sorted(it.props):
        cm, kind, *_ = it.props[n]
        if kind != "safety":
            continue
        r = rowmap.get(f"P{n}", {})
        mark = laws.get(f"P{n}")
        mi = re.fullmatch(r"needs I([1-9]\d*)", r.get("reason", ""))
        if r.get("grade") == "assumed" and mi and mi.group(1) in ideal_ids:
            continue
        if r.get("grade") != "thm":
            debt["C-D3"].append(f"DEBT C-D3 P{n} def {r.get('reason', '-')}")
        elif mark in ("trivial", "foreign"):
            debt["C-D3"].append(f"DEBT C-D3 P{n} {mark}")
        else:
            continue
        if cm in inside:
            not_proved += 1
    no_inv = 0
    for n in sorted(it.components):
        klass = it.klass(n)
        cs = comp_contracts[n]
        if klass == "stateful":
            invs = proved_inv.get(n, [])
            safe = {f"P{p}" for p in it.safety(n)}
            invs = [r for r in invs if r["property"] in safe]
            if not invs:
                debt["C-D4"].append(f"DEBT C-D4 C{n} no-invariant")
                if n in inside:
                    no_inv += 1
            elif not systems and not any(d["form"] in member_forms(fmt) and any(same_name(d["sysname"], r["system"])
                                                                            for r in invs) for d in cs):
                debt["C-D4"].append(f"DEBT C-D4 C{n} no-members")
            if not it.safety(n):
                debt["C-D5"].append(f"DEBT C-D5 C{n} no-safety")
        elif klass == "stateless":
            # The floor of format 2 (§5.1): a `relates` meets it too.
            if not systems and not any(d["form"] in ("functional", "relates") for d in cs):
                debt["C-D4"].append(f"DEBT C-D4 C{n} no-functional")
        else:
            debt["C-D5"].append(f"DEBT C-D5 C{n} unspecified")
    if fmt2:
        d2_report(c, model, it, rowmap, typed, d2, abst, relies, assumed_v, systems, previous, lines_out, debt)
    if previous and not systems:
        ratchet(c, previous, lines_out, debt, it, fail, model, fmt)
    for l in fails:
        print(l)
    for l in lines_out:
        print(l)
    for k in ("C-D2", "C-D8", "C-D3", "C-D4", "C-D5", "C-D10", "C-D11", "C-D13"):
        for l in debt.get(k, []):
            print(l)
    print(f"progress: {not_proved} {no_inv}")
    rows_judged = [r for r in rowmap.values() if r["grade"] in ("thm", "assumed")]
    faithful = sum(1 for r in rows_judged if audit_lines.get(r["property"]) == "faithful")
    print(f"judged: auditor {auditor} statements {faithful}/{len(rows_judged)}; H8 {h8_state(c, sdig)}")
    sys.exit(1 if fails else 0)

def differs_keys(model):
    """The keys of the `differs` rows of RELIES.tsv of a model of depth
    format 2 (design/better-formal-model-for-cc-6.md §5.4), read as the
    ratchet C-D6 needs them: a file without the header gives none (C-D14
    fails it)."""
    p = os.path.join(model, "RELIES.tsv")
    if not os.path.isfile(p):
        return set()
    lines = [l for l in read(p).split("\n") if l != ""]
    if not lines or lines[0].split("\t") != RELIES_HEADER:
        return set()
    out = set()
    for l in lines[1:]:
        cells = l.split("\t")
        if len(cells) == len(RELIES_HEADER) and cells[2] == "differs" and cells[1] != "-":
            out.add(cells[1])
    return out

def d2_report(c, model, it, rowmap, typed, d2, abst, relies, assumed_v, systems, previous, lines_out, debt):
    """The lines of depth format 2 of the depth report (report-format.md,
    *Depth format 2*): `carriers`, `assumes`, `stands-for`, the two `INFO
    C-D7 inputs` lines, DEBT C-D10, INFO C-D11, DEBT C-D13. With --systems
    only `assumes`, `stands-for` and C-D13: a line of the contract layer
    names an outline key."""
    inv = {p: r["system"] for p, r in rowmap.items() if r["kind"] == "invariant" and r["system"] != "-"}
    safe = [f"P{n}" for n in sorted(it.props) if it.props[n][1] == "safety" and f"P{n}" in rowmap
            and rowmap[f"P{n}"]["grade"] in ("thm", "assumed")]
    debt["C-D10"], debt["C-D11"], debt["C-D13"] = [], [], []
    if not systems:
        bodies = carrier_bodies(c, model)
        clines = carrier_lines(bodies)[0]
        for p in safe:
            mem = d2_members(typed, inv[p]) if p in inv else []
            perf = [k for k in mem if typed[k][0] == "performs"]
            rows = [r for r in relies if r["property"] == p]
            n = {x: sum(1 for r in rows if r["relation"] == x) for x in ("implies", "differs", "unlinked", "none")}
            unb = sum(1 for k in mem if d2["results"].get(k, ("",))[0] == "unbounded")
            judged = {(p, k) for (q, k) in clines if q == p} | {("-", k) for k in perf if ("-", k) in clines}
            if bodies:
                f_ = sum(1 for x in judged if carrier_verdict(clines, [x]) == "follows")
                e_ = sum(1 for x in judged if carrier_verdict(clines, [x]) == "empty")
                aud = f"audit:follows {f_} empty {e_}"
            else:
                aud = "audit:-"
            lines_out.append(f"carriers {p} C{it.props[int(p[1:])][0]} members {len(mem)} performs {len(perf)} "
                             f"unbounded {unb} implies {n['implies']} differs {n['differs']} unlinked "
                             f"{n['unlinked']} none {n['none']} {aud}")
            # C-D10: without an audit body of this model no line is read, so
            # no row counts as follows.
            if not mem and all(r["relation"] == "none" for r in rows):
                debt["C-D10"].append(f"DEBT C-D10 {p} no-carrier")
            elif not perf and not any(r["relation"] in ("implies", "differs") and
                                      carrier_verdict(clines, [(p, r["key"])]) == "follows" for r in rows):
                debt["C-D10"].append(f"DEBT C-D10 {p} no-relation")
            empty = {r["key"] for r in rows if r["relation"] == "unlinked" or
                     (r["key"] != "-" and carrier_verdict(clines, [(p, r["key"])]) == "empty")}
            empty |= {k for k in perf if carrier_verdict(clines, [(p, k), ("-", k)]) == "empty"}
            for k in sorted(empty):
                debt["C-D10"].append(f"DEBT C-D10 {p} empty-carrier {k}")
    for r in abst:
        if r["kind"] != "assumption":
            continue
        rests = d2["abstractions"].get(r["id"]) or ["-"]
        lines_out.append(f"assumes {r['id']} {r['component']} {r['source']} audit:{assumed_v.get(r['id'], '-')} "
                         f"rests {' '.join(rests)}")
    for r in abst:
        if r["kind"] != "input":
            continue
        owner = [s for s, cs in d2["actions"].items() for k, _ in cs or [] if same_name(k, r["object"])]
        if owner:
            rests = [p for p, s in inv.items() if any(same_name(s, o) for o in owner)]
        else:
            # A field: the systems of the row's component.
            rests = [p for p in inv if rowmap[p]["component"] == r["component"]]
        rests = sorted(set(rests), key=lambda x: int(x[1:])) or ["-"]
        lines_out.append(f"stands-for {r['component']} {r['source']} {r['object']} rests {' '.join(rests)}")
    if not systems:
        for form in ("relates", "performs"):
            ks = [k for k, t in typed.items() if t[0] == form]
            types = {}
            for k in ks:
                t = d2["results"].get(k)
                if t and t[0] == "typed":
                    types[t[1]] = types.get(t[1], 0) + 1
            top = sorted(types.items(), key=lambda x: (-x[1], x[0]))[:5]
            lines_out.append(f"INFO C-D7 inputs {form} {len(ks)}" + "".join(f" {t} {n}" for t, n in top))
        for r in relies:
            if r["relation"] == "differs":
                debt["C-D11"].append(f"INFO C-D11 {r['property']} {r['key']} {r['theorem']}")
        if previous:
            prev, _ = d2_tsv(previous, "RELIES.tsv", RELIES_HEADER)
            now = {(r["property"], r["key"]) for r in relies if r["relation"] == "differs"}
            for r in prev or []:
                if r["relation"] == "differs" and (r["property"], r["key"]) not in now:
                    debt["C-D11"].append(f"INFO C-D11 {r['property']} {r['key']} gone")
    for n in sorted(it.components):
        k = sum(1 for r in abst if r["kind"] == "input" and r["source"] == "model" and r["component"] == f"C{n}")
        if k:
            debt["C-D13"].append(f"DEBT C-D13 C{n} abstracted {k}")

def ratchet(c, previous, lines_out, debt, it, fail, model, fmt):
    """C-D6 (design/more-proofs-4.md §3.8): against the previous model, no key
    leaves the members of a system that has a thm invariant, and no component
    that met its floor falls below it unless the promotion marker names a gap
    whose document names the component. Nothing when the previous model is
    not measured. In depth format 2 a key that has a `differs` row in
    RELIES.tsv of the model may leave the members (§5.4, C-D11): the
    disagreement is a proved fact, and its key is no member."""
    prev = depth_report(c, previous.rstrip("/"))
    st = depth_state(prev)
    if st == "failed" and os.path.isfile(os.path.join(previous, dl_prelude(previous))):
        why = next((l for l in prev if l.startswith("FAIL ")), "no judged: line")
        fail("C-D6", f"the depth report of the previous model {previous} fails ({why}): the ratchet cannot "
                     "be checked (bin/cc-model-check.sh --depth on it)")
        return
    if st != "measured":
        return
    rows, _ = properties(previous.rstrip("/"))
    held = {r["system"] for r in rows or [] if r["kind"] == "invariant" and r["grade"] == "thm"}
    was, now = report_members(prev), report_members(lines_out)
    freed = differs_keys(model) if isinstance(fmt, int) and fmt >= 2 else set()
    for sname in sorted(was):
        if not any(same_name(sname, h) for h in held):
            continue
        cur = next((v for k, v in now.items() if same_name(k, sname)), {})
        for key in sorted(set(was[sname]) - set(cur) - freed):
            fail("C-D6", f"{key} leaves the members of {sname}, which has a thm invariant")
    def below(lines):
        out = set()
        for l in lines:
            m = re.match(r"^DEBT C-D[45] C(\d+) ", l)
            if m:
                out.add(int(m.group(1)))
        return out
    now_debt = [l for k in ("C-D4", "C-D5") for l in debt[k]]
    excused = set()
    mp = f"{c.repro}/promotion.txt"
    if os.path.isfile(mp):
        m = re.search(r"(?m)^gap: (\S+)$", read(mp))
        gp = f"{c.cc7}/gaps/{m.group(1)}.md" if m and m.group(1) != "-" else None
        if gp and os.path.isfile(gp):
            excused = {int(x) for x in re.findall(r"(?<![\w-])C([1-9]\d*)(?![\w-])", read(gp))}
    for n in sorted(below(now_debt) - below(prev)):
        if n in it.components and n not in excused:
            fail("C-D6", f"C{n} met its floor in {previous} and falls below it "
                         f"({'; '.join(l for l in now_debt if re.match(rf'^DEBT C-D[45] C{n} ', l))})")

def print_depth(prefix, model=None, previous=None, systems=False):
    global DIGEST_LANGUAGE
    c = Campaign(prefix)
    model = (model or c.model_dir()).rstrip("/")
    if not os.path.isdir(model):
        print(f"cc-lint: {model}/ is not a directory", file=sys.stderr)
        sys.exit(2)
    DIGEST_LANGUAGE = dl_language(model)
    fmt, why = depth_format(prefix)
    names, xdig = excluded_names(c)
    adopted = not os.path.isfile(c.barrier)
    has_prelude = os.path.isfile(os.path.join(model, dl_prelude(model)))
    if adopted:
        if has_prelude:
            fmt, why = 1, "adopted, with a prelude"
        else:
            fmt, why = "legacy", "adopted"
    if fmt == "legacy":
        # A legacy model: no rule runs and nothing fails (§3.1).
        print(f"depth: legacy ({why})")
        print(f"excluded: {len(names)} names ({xdig[:12] if xdig else '-'})")
        print(f"INFO C-D7 {grade_counts(model, fmt)}")
        print("DEBT C-D5 legacy")
        print("judged: legacy (depth not measured)")
        sys.exit(0)
    depth_measure(c, model, fmt, why, previous, systems, (names, xdig), adopted)

def print_sources(prefix):
    c = Campaign(prefix)
    info = []
    sys.stdout.write(sources_text(c, info))
    for l in info:
        print(l, file=sys.stderr)
    sys.exit(0)

def print_rollup(cc7):
    cc7 = cc7.rstrip("/")
    if not cc7.endswith("-cc7"):
        die(f"{cc7}: an evaluation directory is named PREFIX-cc7")
    c = Campaign(cc7[:-4])
    den, order = load_denominator()
    deps = load_deps()
    if not os.path.isfile(os.path.join(cc7, ".workunits.tsv")):
        die(f"{cc7}/.workunits.tsv: missing")
    # A roll-up of a ledger the linter rejects is not printed: C-C4 to C-C6
    # first, and their FAIL lines instead of a table.
    phase = "E" if os.path.isfile(os.path.join(cc7, "ETR.md")) else "R"
    rep = Report()
    ledger, ok = check_ledger(cc7, den, phase, rep)
    if rep.failed:
        rep.lines = [l for l in rep.lines if l.startswith("FAIL")]
        rep.finish()
    caps, _, _ = decision_state(c, cc7)
    _, final, ann, counts, overall = rollup(ledger, order, deps, caps)
    print("\n".join(rollup_text(order, final, ann, counts, overall)))
    sys.exit(0)

# The paths --delta found tracked at HEAD and could not read there: each is
# a line `unreadable-at-HEAD <path> UNNAMED` (fail closed).
GIT_UNREAD = []


def git_head(path):
    """(text at HEAD, tracked at HEAD) of a path: read from the current
    directory (`HEAD:./<path>`; an absolute path from the top of the
    repository), so that a project in a sub-directory of its repository is
    read as one at its top."""
    rel = os.path.normpath(path)
    if os.path.isabs(rel):
        top = git(".", "rev-parse", "--show-toplevel")
        if top.returncode != 0:
            return None, True
        rel = os.path.relpath(os.path.realpath(rel), os.path.realpath(top.stdout.decode().strip()))
        if rel == ".." or rel.startswith("../"):
            return None, False
        spec = f"HEAD:{rel}"
    else:
        spec = f"HEAD:./{rel}"
    r = git(".", "show", spec)
    if r.returncode == 0:
        return r.stdout.decode("utf-8", "replace"), True
    return None, git(".", "cat-file", "-e", spec).returncode == 0


def git_show(path):
    """The text of a path at HEAD (git_head), or None when HEAD has none; a
    path tracked at HEAD that cannot be read there is recorded in
    GIT_UNREAD."""
    text, tracked = git_head(path)
    if text is None and tracked and path not in GIT_UNREAD:
        GIT_UNREAD.append(path)
    return text

def print_delta(prefix):
    c = Campaign(prefix)
    if git(".", "rev-parse", "--verify", "-q", "HEAD").returncode != 0:
        sys.exit(0)
    facts = []
    ov = c.overlay_dir() or f"{c.prefix}-acsl"
    def tsv_text_rows(text):
        rows = [l.split("\t") for l in text.split("\n") if l and not l.startswith("#")]
        return (rows[0], rows[1:]) if rows else (None, [])
    tcb_p = os.path.join(ov, "tcb.tsv")
    # (design/step3-decisions.md §3.9) A row of tcb.tsv is new trust when its
    # id is new or its kind or statement differs from the row of the same
    # id at HEAD. How it is named depends on its kinds (below).
    rewritten = {}
    if os.path.isfile(tcb_p):
        nh, now = tsv(tcb_p)
        old = git_show(tcb_p)
        oh, before = tsv_text_rows(old) if old else (None, [])
        def kv(h, r):
            d_ = dict(zip(h or [], r))
            return d_.get("kind"), " ".join((d_.get("statement") or "").split())
        old_rows = {}
        for r in before:
            if r:
                old_rows.setdefault(r[0], kv(oh, r))
        for r in now:
            if not r:
                continue
            k_now, st_now = kv(nh, r)
            if r[0] not in old_rows:
                facts.append(("new-trust", r[0]))
                rewritten[r[0]] = (None, k_now, st_now)
            elif old_rows[r[0]] != (k_now, st_now):
                facts.append(("new-trust", r[0]))
                rewritten[r[0]] = (old_rows[r[0]][0], k_now, st_now)
    model = c.model_dir()
    ip = os.path.join(model, "IDEALIZATIONS.md")
    if os.path.isfile(ip):
        old = git_show(ip) or ""
        # A home line HEAD does not have: a new id, or an id whose line was
        # rewritten (a weaker text is new trust under an old name).
        old_lines = {l for l in old.split("\n") if re.match(r"^- I\d+ — ", l)}
        for n, line in idealizations(model):
            if line not in old_lines:
                facts.append(("new-trust", f"I{n}"))
    cat_p = os.path.join(ov, "catalogue.tsv")
    old = git_show(cat_p)
    if old:
        h, before = tsv_text_rows(old)
        was = {dict(zip(h, r)).get("id"): dict(zip(h, r)).get("status") for r in before if len(r) == len(h)}
        now = {}
        if os.path.isfile(cat_p):
            h2, rows = tsv(cat_p)
            now = {dict(zip(h2, r)).get("id"): dict(zip(h2, r)).get("status") for r in rows if h2 and len(r) == len(h2)}
        for i, st in was.items():
            if st in ("PROVEN", "CONFORMS") and now.get(i) not in ("PROVEN", "CONFORMS"):
                facts.append(("regressed", i))
    etr_p = f"{c.cc7}/ETR.md"
    old = git_show(etr_p)
    if old:
        def verdicts(text):
            s6 = section_text(text, "## 6. Verdict summary table") or ""
            return {cells[0]: cells[1] for cells in md_rows(s6)
                    if len(cells) >= 2 and re.fullmatch(r"[A-Z]{3}_[A-Z]{3}\.\d", cells[0])}
        was = verdicts(old)
        now = verdicts(read(etr_p)) if os.path.isfile(etr_p) else {}
        for comp, v in was.items():
            if v == "PASS" and now.get(comp) != "PASS":
                facts.append(("regressed", comp))
    texts = []
    dp = f"{c.cc7}/DECISIONS.md"
    if os.path.isfile(dp):
        texts += [l for l in read(dp).split("\n") if l.strip().startswith("|")]
    gdir = f"{c.cc7}/gaps"
    if os.path.isdir(gdir):
        for n in os.listdir(gdir):
            if n.endswith(".md"):
                g = gap_doc(os.path.join(gdir, n))
                if g.get("Status") != "CLOSED":
                    texts.append(read(os.path.join(gdir, n)))
    old_texts = None
    unnamed = False
    for kind, i in facts:
        if kind == "new-trust" and i in rewritten:
            k_was, k_now, st_now = rewritten[i]
            if k_was in PERSON_ONLY or k_now in PERSON_ONLY:
                # Named by its current H10.<n> only (or the checks of the
                # C-V12 exception); a row that leaves a person-only kind
                # is never named.
                named = k_now in PERSON_ONLY and delta_named_person_only(c, i, k_now, st_now)
            elif k_was is None:
                named = any(id_in(i, t) for t in texts)
            else:
                # A rewritten row of an old kind: named only by a text HEAD
                # does not have (the line that named it first still holds it).
                # Line by line: an edited gap document names it only by a
                # line HEAD does not have.
                if old_texts is None:
                    old_texts = set()
                    od = git_show(dp)
                    if od:
                        old_texts |= {l for l in od.split("\n") if l.strip().startswith("|")}
                    for n_ in (os.listdir(gdir) if os.path.isdir(gdir) else []):
                        og = git_show(os.path.join(gdir, n_))
                        if og:
                            old_texts |= set(og.split("\n"))
                named = any(id_in(i, l) for t in texts for l in t.split("\n") if l not in old_texts)
        else:
            named = any(id_in(i, t) for t in texts)
        unnamed |= not named
        print(f"{kind} {i} {'named' if named else 'UNNAMED'}")
    # A decided row does not change silently (§3.9, 3): never named.
    for hid in delta_decisions(c, ov):
        unnamed = True
        print(f"changed-decision {hid} UNNAMED")
    for p_ in GIT_UNREAD:
        unnamed = True
        print(f"unreadable-at-HEAD {p_} UNNAMED")
    sys.exit(1 if unnamed else 0)

ROCQ_QUALID = re.compile(ROCQ_IDENT + r"(?:\." + ROCQ_IDENT + r")*")

def print_model_names(model):
    """--model-names DIR: what bin/cc-model-check.sh asks of a Rocq model,
    read as rules C-V1 and C-V6 read it: `root <Root>`; one `thm <qualified
    name>` per name README.md grades [thm], resolved to the one theorem of
    the model closed by Qed that it names; one `ideal <qualified name>
    <keyword> <span> <place>` per code span of a home line of
    IDEALIZATIONS.md that is a name: the one declaration of the model it
    names (its keyword as rocq_decls gives it: `field`, `discharged`,
    `module-type`, `in-section` or the keyword of the sentence), or `logical`
    for one of the four logical axioms of the standard library by its full
    name; <place> is `<file>:<line>:<a>-<b>`, the line of the name and the
    byte columns where it starts and ends as Rocq's `About` prints them
    (`Declared in library …, line <line>, characters <a>-<b>`), or `-`; a
    `requires` line per file; an `error <why>`
    line for each name that cannot be resolved, each span that names more
    than one declaration (written short: it must then be written fully
    qualified) and each file that cannot be lexed or read. Exit 1 when there
    is an error line."""
    if not os.path.isdir(model):
        die(f"{model}/ is not a directory")
    root, files, unread = rocq_model(model)
    errors = []
    print(f"root {root or '-'}")
    if root is None:
        errors.append("_RocqProject does not start with `-Q theories <Root>`, <Root> not one of "
                      + ", ".join(ROCQ_LIBRARY_ROOTS))
    for rel, w in sorted(unread.items()):
        errors.append(f"{rel} {w}")
    decls = [(q, kw, qed, (rel, pos)) for rel, ds in files.items() for q, kw, qed, pos in (ds or [])]
    thms = [(q, qed) for q, kw, qed, _ in decls if kw in ROCQ_THM]
    def place(rel, pos):
        if pos is None:
            return "-"
        # rocq_code keeps every character in its place: an offset in the
        # code is one in the text, whose bytes Rocq counts.
        text = read(os.path.join(model, rel))
        line = text.count("\n", 0, pos) + 1
        bol = text.rfind("\n", 0, pos) + 1
        end = re.match(ROCQ_IDENT, text[pos:]).end()
        a = len(text[bol:pos].encode("utf-8"))
        return f"{rel}:{line}:{a}-{a + len(text[pos:pos + end].encode('utf-8'))}"
    mp = re.fullmatch(r"(.+)-formal(?:\.next)?", model)
    grades = readme_grades(model, depth_format(mp.group(1))[0] if mp else 1)
    if grades is None:
        errors.append("README.md is missing")
    for name, gs in sorted((grades or {}).items()):
        if "thm" not in gs:
            continue
        cand = [q for q, qed in thms if qed and (q == name or q.endswith("." + name))]
        if len(cand) == 1:
            print(f"thm {cand[0]}")
        elif not cand:
            errors.append(f"[thm] {name} is not a theorem of the model closed by Qed")
        else:
            errors.append(f"[thm] {name} names {len(cand)} theorems: {' '.join(cand)}")
    # An idealization names one declaration of the model. The gate accepts
    # an axiom only when its full name is the declaration a span resolves to,
    # so a span that names two (a field `crcOracle` and an `Axiom crcOracle`
    # of an inner module) is an error until it is written in full.
    for n, line in idealizations(model):
        for x in re.findall(r"`([^`\n]+)`", line):
            x = x.strip()
            if not ROCQ_QUALID.fullmatch(x):
                continue
            if x in LOGICAL_AXIOMS:
                print(f"ideal {x} logical {x} -")
                continue
            cand = [(q, kw, at) for q, kw, _, at in decls if q == x or q.endswith("." + x)]
            if len(cand) == 1:
                print(f"ideal {cand[0][0]} {cand[0][1]} {x} {place(*cand[0][2])}")
            elif len(cand) > 1:
                errors.append(f"IDEALIZATIONS.md I{n}: `{x}` names {len(cand)} declarations of the model "
                              f"({' '.join(sorted(q for q, _, _ in cand))}): write the one it means in full")
    for rel in sorted(files):
        try:
            code = rocq_code(read(os.path.join(model, rel)))
        except (OSError, UnicodeDecodeError):
            code = None
        deps = None if code is None else rocq_requires(code, root)
        if deps is None:
            errors.append(f"{rel}: a Require sentence that is not `From Stdlib|{root or '<Root>'} "
                          "Require [Import|Export] A B.C.` on a line of its own")
            continue
        found = rocq_resolve(deps, set(files))
        if found is None:
            errors.append(f"{rel}: a Require of {root or '<Root>'} that names no one file of the model")
        else:
            print(" ".join(["requires", rel] + found))
    for e in errors:
        print(f"error {e}")
    sys.exit(1 if errors else 0)

LEAN_DECL_WORD = r"(?:\u00ab[^\u00bb\n]*\u00bb|[^\W\d][\w'!?]*)"
LEAN_DECL_QUAL = re.compile(LEAN_DECL_WORD + r"(?:\." + LEAN_DECL_WORD + r")*")
LEAN_DECL_KW = ("def", "theorem", "lemma", "abbrev", "inductive", "structure", "class", "instance", "axiom", "opaque")

def lean_model_decls(model):
    """The full names of the declarations of a Lean model as the lexer reads
    them (design/better-formal-model-for-cc-6.md §5.3, *Closure*): in every
    source file but the prelude, a command that starts a line in column 0
    (after a doc comment, attributes and modifiers) with a keyword that
    declares a name, under the namespaces open there (`namespace`, `section`,
    `mutual` and `end`); `_root_.<n>` is `<n>`, `«x»` is `x` when x is a
    plain word. An anonymous `instance` declares no name the lexer reads."""
    out = set()
    def plain(w):
        return "".join(x[1:-1] if x.startswith("\u00ab") and re.fullmatch(r"[^\W\d][\w'!?]*", x[1:-1]) else x
                       for x in re.split(r"(\u00ab[^\u00bb\n]*\u00bb)", w))
    for rel in dl_files(model):
        if not rel.endswith(".lean") or rel == dl_prelude(model) or rel == "lakefile.lean":
            continue
        try:
            text = read(os.path.join(model, rel))
        except (OSError, UnicodeDecodeError):
            continue
        code = lean_blank(text)
        stack, pos = [], 0
        for l in text.split("\n"):
            c_ = code[pos:pos + len(l)]
            pos += len(l) + 1
            if not l[:1] or l[:1].isspace() or not c_.strip():
                continue
            i, c_ = 0, c_.lstrip()
            while True:
                if c_.startswith("@[", i):
                    e = cd15_bracket(c_, i + 1)
                    if e is None:
                        break
                    i = e
                else:
                    m = re.match(r"\s*(?:private|protected|noncomputable|partial|unsafe|nonrec|scoped|local)(?![\w.'!?])",
                                 c_[i:])
                    if not m:
                        break
                    i += m.end()
                while i < len(c_) and c_[i].isspace():
                    i += 1
            m = re.match(r"(\w+)(?![\w.'!?])\s*(.*)", c_[i:])
            if not m:
                continue
            w, rest = m.group(1), m.group(2)
            if w == "namespace":
                q = LEAN_DECL_QUAL.match(rest)
                stack.append(plain(q.group(0)).split(".") if q else [])
            elif w in ("section", "mutual"):
                stack.append([])
            elif w == "end":
                if stack:
                    stack.pop()
            elif w in LEAN_DECL_KW:
                if w == "class" and re.match(r"(?:inductive|abbrev)(?![\w.'!?])", rest):
                    rest = rest.split(None, 1)[1] if len(rest.split(None, 1)) > 1 else ""
                if w == "instance":
                    rest = re.sub(r"^\(\s*priority\s*:=[^)]*\)\s*", "", rest)
                q = LEAN_DECL_QUAL.match(rest)
                if not q:
                    continue
                name = plain(q.group(0))
                if name.startswith("_root_."):
                    out.add(name[len("_root_."):])
                else:
                    out.add(".".join([x for part in stack for x in part] + [name]))
    return sorted(out)

def rocq_model_decls(model):
    """The full names of the declarations of a Rocq model as the lexer reads
    them (design/better-formal-model-for-cc-6.md §5.3, *Closure*; Appendix J,
    J17): every name rocq_decls gives in a source file but the prelude, but
    a field of a record (Lean's lexer lists no field either), a variable a
    section discharges and a parameter of a module type (no constant of the
    model). A file the lexer does not read declares nothing here; its own
    rules fail it (C-D9, C-D15)."""
    _, files, _ = rocq_model(model)
    out = set()
    for rel, ds in files.items():
        if rel == dl_prelude(model):
            continue
        for q, kw, _, _ in ds or []:
            if kw not in ("field", "discharged", "module-type"):
                out.add(q)
    return sorted(out)

def print_model_decls(model):
    """--model-decls DIR: `decl <full name>` per declaration of a model as
    the lexer reads it (lean_model_decls, rocq_model_decls), sorted."""
    if not os.path.isdir(model):
        die(f"{model}/ is not a directory")
    for n in rocq_model_decls(model) if dl_language(model) == "rocq" else lean_model_decls(model):
        print(f"decl {n}")
    sys.exit(0)

def print_audit(prefix, model, actors, previous, rebuilt):
    c = Campaign(prefix)
    if model is not None:
        if not os.path.isdir(model):
            die(f"{model}/ is not a directory")
        lines, mism, code = audit(c, model, actors.split(), previous, rebuilt)
    else:
        if not os.path.isfile(c.barrier):
            sys.exit(0)
        # No AUDIT.md yet (the model of record is not written: toe.json
        # model none): not a mismatch. An AUDIT.md that exists without a
        # head is still the mismatch `has no head`.
        if not os.path.lexists(os.path.join(c.formal, "AUDIT.md")):
            print(f"audit: not yet written ({c.formal}/AUDIT.md does not exist)")
            sys.exit(RC_NOT_YET_WRITTEN)
        lines, mism, code = audit(c)
    for l in lines + mism:
        print(l)
    sys.exit(code)

# --------------------------------------------------------------------------
# --barrier-log (A.9)
#
# The log fails closed by construction. Nothing here recognises a forbidden
# command or forbidden code: a shell command is accepted only when it is one
# of the exact shapes of SHELL SHAPES below, and the code of an OpenCode
# `execute` call only when the whole string is in the grammar of ExecCode.
# Any other command is a breach (`tool <Tool>:<word>`); any other code, and
# any call, input key, content block, event or line that the log does not
# know, leaves the transcript UNVERIFIED at best, and never removes a breach
# found in another call. Nothing is skipped: what is not positively known is
# counted as not read.
#
# One more set is accepted, for a `Bash` call of a Lean role whose session
# ran in the sandbox (--sandbox yes) and only then: the read-only commands of
# READ-ONLY COMMANDS below, over files of the stage (decided by the user on
# 2026-12-09, after a capture showed that `claude --permission-mode dontAsk`
# still runs `ls -la`). It is again a positive list: a command, an option or
# a character outside it is a breach as before.

NET_WORDS = {"curl", "wget", "git", "gh", "ssh", "scp", "nc"}
CLAUDE_TOOLS = {"Read", "Write", "Edit", "Glob", "Grep"}
OPENCODE_TOOLS = {"read", "write", "edit", "glob", "grep", "skill"}
OPENCODE_LEAN = {"shell", "execute", "opencode.list_mcp_resources", "opencode.read_mcp_resource"}
# The two tools of tools.opencode a Lean role has: each names its server.
RESOURCE_TOOLS = {"opencode.list_mcp_resources", "opencode.read_mcp_resource"}
SHELL_TOOLS = {"Bash", "shell", "bash"}
# A file tool names its file: a call without a path parameter is not read.
FILE_TOOLS = {"Read", "Write", "Edit", "read", "write", "edit", "view", "create"}
WRITE_TOOLS = {"Write", "Edit", "write", "edit", "create"}
PATH_KEYS = {"file_path", "path", "filePath", "notebook_path", "directory", "dir", "cwd", "workdir",
             "file", "files", "paths", "target", "source", "destination"}
# The file-name patterns of the search tools: their directory part is a path.
GLOB_KEYS = {"Glob": ("pattern",), "glob": ("pattern",), "Grep": ("glob",), "grep": ("include", "glob")}
# The input keys of each tool of a role's list (Claude Code 2.1.339, OpenCode
# 2.2.5). A call with any other key is not read: the log cannot tell what a
# parameter it does not know made the tool do.
TOOL_KEYS = {
    "Read": {"file_path", "offset", "limit", "pages", "allow_large"},
    "Write": {"file_path", "content"},
    "Edit": {"file_path", "old_string", "new_string", "replace_all"},
    "Glob": {"pattern", "path"},
    "Grep": {"pattern", "path", "glob", "type", "output_mode", "-A", "-B", "-C", "-i", "-n", "-o", "context",
             "head_limit", "offset", "multiline"},
    "Bash": {"command", "description", "timeout", "run_in_background"},
    "read": {"path", "offset", "limit"},
    "write": {"path", "content"},
    "edit": {"path", "oldString", "newString", "replaceAll"},
    "glob": {"pattern", "path", "hidden", "limit"},
    "grep": {"pattern", "path", "include", "literal", "caseSensitive", "limit"},
    "shell": {"command", "workdir", "timeout", "background"},
    "skill": {"id"},
    "opencode.read_mcp_resource": {"server", "uri"},
    "opencode.list_mcp_resources": {"server"},
}
# What the launcher wrote into the stage for the harness and for itself. A
# session reads these; one that writes them changes its own launch.
STAGE_LAUNCH = {".claude", ".opencode", ".github", ".mcp.json", "opencode.json", ".exit", ".exit.tmp",
                ".prompt.md", ".refs",
                # Not written by the launcher, and read by a harness as
                # configuration or instructions when present in the stage.
                "opencode.jsonc", "AGENTS.md", "CLAUDE.md", "CLAUDE.local.md"}
# The same kind of name below the top of the stage, in any case: a harness
# loads it when a session reads in its directory, so a model that holds one
# would instruct the next actor it is staged to. A session does not write
# one at any depth, and a product directory that holds one is a breach
# however the file came there (the list of bin/cc-actor.sh).
PRODUCT_INSTRUCTIONS = {"claude.md", "claude.local.md", "agents.md", "gemini.md", "opencode.json",
                        "opencode.jsonc", ".mcp.json", ".claude", ".opencode", ".agents",
                        # GitHub Copilot CLI (design/copilot-code-blind.md 3.1).
                        "copilot-instructions.md", ".github", ".copilot", "mcp-config.json",
                        "settings.local.json"}
# And every name with this ending (the path-specific instructions of copilot).
PRODUCT_INSTRUCTION_SUFFIX = ".instructions.md"

def product_instruction(name):
    """A name of PRODUCT_INSTRUCTIONS, in any case."""
    n = name.casefold()
    return n in PRODUCT_INSTRUCTIONS or n.endswith(PRODUCT_INSTRUCTION_SUFFIX)
# The event types of each harness (the captures; for OpenCode also the six
# types its `run --format json` writes), and the content blocks of claude.
CLAUDE_EVENTS = {"system", "assistant", "user", "result", "rate_limit_event", "tool_progress"}
# Three events that name a call (captures of claude 2.1.340 with a build of
# 70 and of 90 seconds, tests/fixtures/cc-actor-workshop/): each is read only
# with exactly these keys and with the id of a `tool_use` block that an
# earlier event holds; anything else is not read. `tool_progress` is written
# every 30 seconds while a Bash call runs; the two `system` events open and
# close the task of a Bash call that lasts.
TOOL_PROGRESS_KEYS = {"type", "tool_use_id", "tool_name", "parent_tool_use_id", "elapsed_time_seconds",
                      "heartbeat", "session_id", "uuid", "written_at"}
SYSTEM_TASK_KEYS = {
    "task_started": {"type", "subtype", "task_id", "run_id", "tool_use_id", "description", "is_backgrounded",
                     "task_type", "uuid", "session_id", "written_at"},
    "task_notification": {"type", "subtype", "task_id", "run_id", "tool_use_id", "status", "output_file",
                          "summary", "duration_ms", "uuid", "session_id", "written_at"},
}
ASSISTANT_BLOCKS = {"text", "thinking", "redacted_thinking", "tool_use"}
USER_BLOCKS = {"text", "tool_result"}
OPENCODE_EVENTS = {"step_start", "tool_use", "text", "step_finish", "error", "reasoning"}
# The one refusal the captures show: status `error`, no output, and exactly
# this text (Permission.BlockedError of OpenCode 2.2.5).
OPENCODE_REFUSAL = re.compile(r"Permission denied: [a-z_]+")
# GitHub Copilot CLI 1.0.109 and 1.0.125 (`-p --output-format json`), the
# captures of tests/fixtures/cc-actor/copilot/. The file tools of every role, and the
# shell of a model role; the input keys each of them was captured with.
COPILOT_TOOLS = {"view", "glob", "grep", "create", "edit"}
COPILOT_MODEL = {"bash"}
COPILOT_TOOL_KEYS = {
    "view": {"path", "view_range"},
    "create": {"path", "file_text"},
    "edit": {"path", "old_str", "new_str"},
    "glob": {"pattern", "paths"},
    "grep": {"pattern", "output_mode", "-n", "glob", "paths"},
    "bash": {"command", "description", "initial_wait"},
}
# The event types of the captures, and the keys an event may have besides
# `type` and `data` (`agentId` marks an event of a sub-agent: never read).
COPILOT_EVENTS = {
    "session.start", "session.model_change", "session.info", "session.mcp_servers_loaded",
    "session.tools_updated", "session.background_tasks_changed", "session.usage_checkpoint",
    "session.managed_settings_resolved", "session.error", "instruction.update", "user.message",
    "assistant.turn_start", "assistant.turn_end", "assistant.message_start", "assistant.message_delta",
    "assistant.message", "assistant.tool_call_delta", "assistant.idle", "model.call_start",
    "model.call_finished", "model.call_final_result", "tool.execution_start", "tool.execution_complete",
    "tool.execution_partial_result", "tool.shell_output", "commands.changed",
    # 1.0.125: the skills found, and the model's reasoning (text only).
    "session.skills_loaded", "assistant.reasoning", "assistant.reasoning_delta",
    # 1.0.125: an MCP server of the synthetic mcp-config.json starting.
    "session.mcp_server_status_changed", "session.mcp_server_tools_loaded",
}
COPILOT_EVENT_KEYS = {"type", "data", "id", "parentId", "timestamp", "ephemeral"}
COPILOT_RESULT_KEYS = {"type", "timestamp", "sessionId", "exitCode", "usage"}
# The keys that make a call one of an MCP server (1.0.125, lean-lsp): its
# tool is `<server>-<tool>`, of the server of the user's mcp-config.json (the
# synthetic one of the sandbox) over stdio.
COPILOT_MCP_KEYS = {"mcpServerName", "mcpConfigServerName", "mcpToolName", "mcpTransport", "mcpConfigSource"}
# The tools of the server a Lean model role is given, those of the capture
# (lean-lsp-mcp 0.32.0, confined-lean-mcp.jsonl): the same list as the
# launcher's (bin/cc-actor.sh), which names them in --available-tools. A
# tool of another name, or one the session.usage_checkpoint did not list,
# is not attested.
COPILOT_LEAN_LSP = tuple(f"lean-lsp-lean_{t}" for t in (
    "build", "code_actions", "completions", "declaration_file", "diagnostic_messages", "file_outline",
    "get_widget_source", "get_widgets", "goal", "hammer_premise", "hover_info", "leanfinder", "leansearch",
    "local_search", "loogle", "minimal_hypotheses", "multi_attempt", "profile_proof", "references",
    "run_code", "term_goal", "verify"))
COPILOT_MCP_TOOLS = {"lean-lsp": frozenset(COPILOT_LEAN_LSP)}


def copilot_mcp_result(server, done):
    """Whether the complete of an MCP call has the one shape captured: the
    server failed the call (`success: false`, `error.code` `failure`, the
    message in `content` and `detailedContent` and its text in `contents`).
    No successful result of a server was captured, so none is read: what it
    returns to the model is not known."""
    err, res = done.get("error"), done.get("result")
    return done.get("success") is False and "fileEdits" not in done and "shellExecution" not in done and \
        isinstance(err, dict) and set(err) == {"code", "message"} and err["code"] == "failure" and \
        isinstance(err["message"], str) and err["message"].startswith(f"MCP server '{server}': ") and \
        isinstance(res, dict) and set(res) == {"content", "detailedContent", "contents"} and \
        res["content"] == err["message"] and res["detailedContent"] == err["message"] and \
        isinstance(res["contents"], list) and \
        all(isinstance(x, dict) and set(x) == {"type", "text"} and x["type"] == "text" and
            isinstance(x["text"], str) for x in res["contents"])
# The keys of the data of the events a call or the prompt is read from.
COPILOT_DATA_KEYS = {
    "session.start": {"sessionId", "version", "producer", "copilotVersion", "startTime", "selectedModel",
                      "reasoningEffort", "contextTier", "context", "alreadyInUse", "remoteSteerable",
                      "providerRouting"},
    "user.message": {"content", "transformedContent", "messageId", "supportedNativeDocumentMimeTypes",
                     "delivery", "interactionId", "turnId", "parentAgentTaskId", "hasSubmittedTask",
                     "responsesReasoning"},
    "assistant.message": {"messageId", "originatingMessageId", "model", "providerId", "content",
                          "toolRequests", "interactionId", "turnId", "rte", "apiCallId", "phase",
                          "serverTools", "outputTokens", "requestId", "reasoningText", "reasoningOpaque",
                          "reasoningBlocks"},
    "tool.execution_start": {"toolCallId", "toolName", "arguments", "turnId", "model", "toolTitle",
                             "shellToolInfo", "readOnly", *COPILOT_MCP_KEYS},
    "tool.execution_complete": {"toolCallId", "model", "interactionId", "turnId", "rte", "success", "result",
                                "error", "fileEdits", "shellExecution", "toolTelemetry"},
    "tool.execution_partial_result": {"toolCallId", "partialOutput"},
    "tool.shell_output": {"toolCallId", "sequence", "stream", "text"},
    "instruction.update": {"name", "authority", "lifetime", "boundary", "fallback", "postInitial", "content"},
    "session.info": {"infoType", "message"},
    "session.mcp_servers_loaded": {"servers"},
    "session.error": {"errorType", "message"},
    "session.skills_loaded": {"skills", "errors", "warnings"},
    "session.mcp_server_status_changed": {"serverName", "status", "configSource"},
    "session.mcp_server_tools_loaded": {"serverName", "toolCount"},
}
# The keys of one skill of session.skills_loaded (1.0.125). A skill is
# admitted when it is the CLI's own (`builtin`, unpacked with the CLI and
# never invoked: the `skill` tool is off) or the staged one of the stage
# (`project`, lean or rocq at .github/skills/<name>/SKILL.md of the stage); a skill of
# another source (the user's, a plugin's) is a file of instructions.
COPILOT_SKILL_KEYS = {"name", "commandName", "description", "source", "userInvocable", "enabled", "path"}
COPILOT_REQUEST_KEYS = {"toolCallId", "name", "arguments", "type", "intentionSummary", "toolTitle",
                        "mcpServerName", "mcpToolName"}
# The one instruction the harness gives in every capture: anything else an
# instruction.update carries could be a file of instructions. 1.0.109 adds
# `postInitial: false`, 1.0.125 leaves it out.
COPILOT_INSTRUCTION = {
    "name": "sandbox-guidance", "authority": "runtime", "lifetime": "persistent", "boundary": "nextModelRequest",
    "fallback": "rebuildSystemPrompt",
    "content": "<system_reminder>\n<environment_limitations>\nCurrent command-sandbox guidance, superseding "
               "earlier sandbox status:\nYou are *not* operating in a sandboxed environment dedicated to this "
               "task. You may be sharing the environment with other users.\n</environment_limitations>\n"
               "</system_reminder>"}
# The segments of the system prompt in every capture launched with
# --no-custom-instructions. A stage with an AGENTS.md launched without it
# adds `custom_instructions`, the only trace a loaded file leaves.
COPILOT_SEGMENTS = {
    "customized_identity_preamble", "interaction_mode", "tone_and_style", "search_and_delegation",
    "tool_efficiency", "version_information", "model_information", "environment_context",
    "identity_task_instructions", "code_change_instructions", "dynamic_guidelines", "environment_limitations",
    "tool_intro", "tool_instructions", "system_notifications", "host_additional_instructions",
    "workspace_context", "final_instructions"}
# The two refusals: the -p auto-denial (a path outside the cwd, a URL), and a
# --deny-tool rule. A command the session ran and that printed either text
# succeeded (`success: true`, shellExecution): never denied.
COPILOT_REFUSAL = re.compile(
    r"Permission denied because no interactive user response was available\. Retry in an interactive "
    r"session so the user can approve it, or try an alternative that does not require this permission\."
    r"|Permission to run this tool was denied due to the following rules: `[A-Za-z0-9_(): -]{1,120}`")
COPILOT_PROMPT_TIME = re.compile(r"<current_datetime>[0-9T:.+-]{10,40}</current_datetime>\n\n")

class Unreducible(Exception):
    pass

def call(tool, paths=(), command=None, mcp=None, web=False, denied=False, soft=(), unreduced=None, workdir=None):
    """One tool call. `paths` are path-typed parameters; `soft` are path
    tokens found in other text, examined only when they name an existing
    file; `unreduced` is the reason the call could not be read, or None;
    `workdir` is the directory a shell call runs in, when it names one."""
    return {"tool": tool, "paths": [p for p in paths if isinstance(p, str)], "command": command,
            "mcp": mcp, "web": bool(web), "denied": bool(denied),
            "soft": [p for p in soft if isinstance(p, str)], "unreduced": unreduced,
            "workdir": workdir if isinstance(workdir, str) else None}

def plain(s, n=40):
    """A word of a transcript, safe to print in a reason."""
    return re.sub(r"[^A-Za-z0-9_.:/+@-]", "?", str(s))[:n] or "?"

# --- shell commands: the exact shapes a Lean role needs, and nothing else.
#
#   lake --version|--help               lean --version|--help
#   lake [-d model|previous] build [TARGET]...
#   lake [-d model|previous] env lean FILE.lean
#   lean FILE.lean
#
# Words are separated by spaces or tabs; the whole command holds only letters,
# digits and `_ . / -`: no quote, no variable, no glob, no pipe, redirection,
# here-document, substitution, `;`, `&` or newline can occur. FILE is a
# relative path whose segments start with a letter, a digit, `_` or one `.`
# followed by one of those, so it is never absolute and never holds `..`.
SH_ALPHABET = re.compile(r"[A-Za-z0-9_./\t -]+")
SH_SEG = r"\.?[A-Za-z0-9_][A-Za-z0-9_.-]*"
SH_LEAN_FILE = re.compile(rf"(?:{SH_SEG}/)*{SH_SEG}\.lean")
SH_TARGET = re.compile(r"[A-Za-z_][A-Za-z0-9_.]*")
SH_DIRS = ("model", "previous")

# --- the shapes of a Rocq model role (design/proove-with-rocq.md 4.2), in
# place of those above when the model's language is rocq:
#
#   rocq --version|--help
#   rocq compile -Q DIR/theories ROOT DIR/theories/PATH.v
#   rocq compile -Q DIR/theories ROOT .tmp/FILE.v
#   rocq compile FILE.v
#   rocq dep -Q DIR/theories ROOT -sort DIR/theories/PATH.v...
#   rocqchk -silent -o -Q DIR/theories ROOT MODULE...
#
# DIR is model or previous (the same in one command), ROOT a module root that
# is not the root of a library of the switch (ROCQ_LIBRARY_ROOTS), FILE.v and PATH.v relative
# paths of SH_SEG segments ending in .v, MODULE a dotted module name. Nothing
# else: no `coqc` (a workshop has two), no -R, -I, -l, -load-vernac-source,
# -init-file, -o, no second -Q, no `rocq makefile`, `rocq repl`, `rocq doc`.
SH_V_FILE = re.compile(rf"(?:{SH_SEG}/)*{SH_SEG}\.v")
SH_ROOT = re.compile(r"[A-Z][A-Za-z0-9_]*")
SH_MODULE = re.compile(r"[A-Z][A-Za-z0-9_.]*")

def rocq_shape(w):
    root_ok = lambda x: bool(SH_ROOT.fullmatch(x)) and x not in ROCQ_LIBRARY_ROOTS
    if len(w) == 2 and w[0] == "rocq" and w[1] in ("--version", "--help"):
        return []
    q = len(w) >= 4 and w[2] == "-Q" and w[3] in tuple(f"{d}/theories" for d in SH_DIRS)
    if w[:2] == ["rocq", "compile"]:
        if len(w) == 3 and SH_V_FILE.fullmatch(w[2]):
            return [w[2]]
        if len(w) == 6 and q and root_ok(w[4]) and SH_V_FILE.fullmatch(w[5]) and \
                (w[5].startswith(w[3] + "/") or w[5].startswith(".tmp/")):
            return [w[3], w[5]]
        return None
    if w[:2] == ["rocq", "dep"]:
        if len(w) >= 7 and q and root_ok(w[4]) and w[5] == "-sort" and \
                all(SH_V_FILE.fullmatch(x) and x.startswith(w[3] + "/") for x in w[6:]):
            return [w[3]] + w[6:]
        return None
    if w[:1] == ["rocqchk"] and len(w) >= 7 and w[1:3] == ["-silent", "-o"] and w[3] == "-Q" and \
            w[4] in tuple(f"{d}/theories" for d in SH_DIRS) and root_ok(w[5]) and \
            all(SH_MODULE.fullmatch(x) for x in w[6:]):
        return [w[4]]
    return None

# --- under copilot only, whose `create` does not make a missing directory
# (a capture of CLI 1.0.125: "Parent directory does not exist"):
#
#   mkdir [-p] DIR...
#
# DIR a relative path of SH_SEG segments whose first is `model` or `.tmp`
# and none of the others starts with a dot.
SH_DIR = re.compile(rf"(?:{SH_SEG}/)*{SH_SEG}")

def shell_shape(cmd, lang="lean", mkdir=False):
    """The relative paths an allowed command names (possibly none), or None
    when the command is not one of the shapes of the model's language."""
    if not isinstance(cmd, str) or not SH_ALPHABET.fullmatch(cmd):
        return None
    w = cmd.split()
    if mkdir and w[:1] == ["mkdir"]:
        dirs = w[2:] if w[1:2] == ["-p"] else w[1:]
        ok = dirs and all(SH_DIR.fullmatch(x) and x.split("/")[0] in ("model", ".tmp") and
                          not any(g.startswith(".") for g in x.split("/")[1:]) for x in dirs)
        return dirs if ok else None
    if lang == "rocq":
        return rocq_shape(w)
    if len(w) == 2 and w[0] in ("lake", "lean") and w[1] in ("--version", "--help"):
        return []
    if len(w) == 2 and w[0] == "lean" and SH_LEAN_FILE.fullmatch(w[1]):
        return [w[1]]
    if w[:1] != ["lake"]:
        return None
    rest, base = w[1:], []
    if len(rest) >= 2 and rest[0] == "-d" and rest[1] in SH_DIRS:
        base, rest = [rest[1]], rest[2:]
    if rest[:1] == ["build"] and all(SH_TARGET.fullmatch(t) for t in rest[1:]):
        return base
    if len(rest) == 3 and rest[:2] == ["env", "lean"] and SH_LEAN_FILE.fullmatch(rest[2]):
        return base + [rest[2]] + [f"{b}/{rest[2]}" for b in base]
    return None

# --- output plumbing: accepted only for a `Bash` call of a Lean role whose
# session ran in the sandbox (user decision, 2026-12-09, after a workshop
# capture in which the model ran `lake -d model build 2>&1 | tail -20`).
#
#   SHAPE [2>&1] [| head|tail [-n] [-]N]
#
# SHAPE is one of the allowed shapes above, judged as itself; at least one of
# the two suffixes is present, N has at most six digits, and nothing else
# follows. The suffixes only trim what the allowed command printed. Anything
# else (a second pipe, `;`, `&&`, a file redirection) is not this form.
PLUMBING = re.compile(r"(?P<cmd>[A-Za-z0-9_./\t -]+?)(?P<err>[ \t]+2>&1)?"
                      r"(?P<pipe>[ \t]*\|[ \t]*(?:head|tail)(?:[ \t]+-n)?[ \t]+-?[0-9]{1,6})?[ \t]*")

def plumbing_base(cmd, lang="lean"):
    """The allowed command of `SHAPE 2>&1 | tail -N` and its kin, or None."""
    if not isinstance(cmd, str):
        return None
    m = PLUMBING.fullmatch(cmd)
    if not m or not (m.group("err") or m.group("pipe")):
        return None
    base = m.group("cmd").strip()
    return base if shell_shape(base, lang) is not None else None

def command_word(cmd):
    """The first word of a command, as a breach line names it."""
    w = cmd.split()[0] if isinstance(cmd, str) and cmd.split() else "?"
    return w[:40] if re.fullmatch(r"[A-Za-z0-9_./+:@-]+", w) else "?"

# --- read-only commands: accepted only for a `Bash` call of a Lean role whose
# session ran in the sandbox.
#
#   ls  cat  head  tail  wc  pwd  file  stat  grep
#   COMMAND [OPTION]... [WORD]... [| COMMAND [OPTION]... [WORD]...]...
#
# The whole command holds only letters, digits, `_ . / -`, spaces, tabs and
# `|`: no quote, variable, glob, redirection, substitution, `;`, `&`, `=` or
# newline can occur, and `||` leaves an empty command, which is none of the
# nine. An OPTION is one of the forms of RO_OPTIONS for its command, and no
# other word may start with `-`: no long option, no `ls -L`, `grep -R` or
# `grep -f`, `tail -f`, `file -f`. Every other WORD is read as a path (also
# the pattern of grep and the number after `-n`), and the caller accepts the
# command only when each resolves inside the stage. A word of NET_WORDS
# anywhere refuses the command. `pwd` takes no word.
RO_ALPHABET = re.compile(r"[A-Za-z0-9_./\t |-]+")
RO_OPTIONS = {
    "ls": r"-[1AaCdFhilnoprRsStuUvxX]+",
    "cat": r"-[AbeEnstTv]+",
    "head": r"-[cnqv]+|-[0-9]+|-[cn][0-9]+",
    "tail": r"-[cnqv]+|-[0-9]+|-[cn][0-9]+",
    "wc": r"-[clLmw]+",
    "pwd": r"-[LP]",
    "file": r"-[bi]+",
    "stat": r"-[Lt]+",
    "grep": r"-[ABCcEeFHhIiLlmnoqrsvwx]+|-[ABCm][0-9]+",
}

def readonly_shape(cmd):
    """The words of a read-only command that are read as paths (possibly
    none), or None when the command is not one."""
    if not isinstance(cmd, str) or not RO_ALPHABET.fullmatch(cmd):
        return None
    if any(w in NET_WORDS for w in re.findall(r"[A-Za-z0-9_.-]+", cmd)):
        return None
    paths = []
    for seg in cmd.split("|"):
        w = seg.split()
        if not w or w[0] not in RO_OPTIONS:
            return None
        for x in w[1:]:
            if x.startswith("-"):
                if not re.fullmatch(RO_OPTIONS[w[0]], x):
                    return None
            elif w[0] == "pwd":
                return None
            else:
                paths.append(x)
    return paths

def path_tokens(text):
    """The path tokens of A.9, of a command that is not an allowed shape or
    of a text parameter of an MCP call. Nothing is removed first."""
    toks = re.findall(r"[^\s\"'<>|;&()=,:`]+", text)
    return [t for t in toks if t.startswith(("/", "~", ".", "$HOME", "${HOME}")) or "../" in t]

# --- file-name patterns of the search tools

def glob_dirs(pattern):
    """The directories a file-name pattern can reach. Brace groups are
    expanded, then every segment with a wildcard is read as a plain name, so
    `**/../../x` climbs as `..` does. Nested or unbalanced braces, a
    backslash, more than 256 expansions, or a wildcard segment made of dots
    only: the call is not read."""
    if "\\" in pattern:
        raise Unreducible("a backslash in a file-name pattern")
    parts = re.split(r"\{([^{}]*)\}", pattern)
    if any("{" in p or "}" in p for p in parts[0::2]):
        raise Unreducible("nested or unbalanced braces in a file-name pattern")
    outs = [""]
    for i, p in enumerate(parts):
        alts = p.split(",") if i % 2 else [p]
        outs = [o + a for o in outs for a in alts]
        if len(outs) > 256:
            raise Unreducible("too many brace expansions in a file-name pattern")
    dirs = []
    for o in outs:
        segs = o.split("/")
        for s in segs:
            # `[.][.]`, `.?`, `@(..)`: a wildcard segment made of dots only
            # may name `..` for some matcher, and the log cannot tell.
            if re.search(r"[*?\[\]()]", s) and "." in s and not re.search(r"[A-Za-z0-9_]", s):
                raise Unreducible("a wildcard segment that may match `..` in a file-name pattern")
        if segs[-1] in (".", ".."):
            segs.append("x")
        segs = ["x" if re.search(r"[*?\[\]]", s) else s for s in segs]
        dirs.append("/".join(segs[:-1]) or ("/" if o.startswith("/") else "."))
    return dirs

def typed_paths(inp, tool=""):
    """(paths, reason): the path-typed parameters of the top level, and the
    reason a file-name pattern could not be read, or None. A pattern that
    cannot be read never removes the other paths of the call."""
    out, why = [], None
    for k, v in inp.items():
        if k in PATH_KEYS:
            if isinstance(v, str):
                out.append(v)
            elif isinstance(v, list):
                out += [x for x in v if isinstance(x, str)]
                if any(not isinstance(x, str) for x in v):
                    why = "a path parameter that is not a string"
            elif v is not None:
                why = "a path parameter that is not a string"
    for k in GLOB_KEYS.get(tool, ()):
        if isinstance(inp.get(k), str) and inp[k]:
            try:
                out += glob_dirs(inp[k])
            except Unreducible as e:
                why = str(e)
        elif inp.get(k) is not None and not isinstance(inp[k], str):
            why = "a file-name pattern that is not a string"
    return out, why

def arg_paths(v, key=None, depth=0):
    """(paths, soft) of the arguments of an MCP call, at any depth: a string
    under a path-typed key is a path; the path tokens of every other string
    that hold a letter or a digit are examined when they name an existing
    file."""
    if depth > 16:
        raise Unreducible("arguments nested too deep")
    if isinstance(v, str):
        # In text, a token without a letter or a digit (`/`, `..`, `/-`) is
        # an operator or a comment mark, not a file name.
        return ([v], []) if key in PATH_KEYS else ([], [t for t in path_tokens(v) if re.search(r"[A-Za-z0-9]", t)])
    hard, soft = [], []
    items = [(key, x) for x in v] if isinstance(v, list) else list(v.items()) if isinstance(v, dict) else []
    for k, x in items:
        h, s = arg_paths(x, k, depth + 1)
        hard += h
        soft += s
    return hard, soft

def tool_call(tool, inp, denied, mcp=None, web=False, args=False, keys=None):
    """A call of a named tool with its input object, reduced; never raises.
    With `args` (an MCP call, a tool of tools.opencode) every string of the
    input is examined, not only the path-typed parameters of the top level.
    `keys` replaces TOOL_KEYS for a harness whose tool names are also those
    of another (copilot `edit`, `glob`, `grep`)."""
    if not isinstance(inp, dict):
        return call(tool, [], None, mcp, web, denied, unreduced="a call whose input is not an object")
    why = None
    if args or mcp is not None:
        try:
            paths, soft = arg_paths(inp)
        except (Unreducible, RecursionError) as e:
            paths, soft, why = [], [], str(e) or "arguments nested too deep"
    else:
        (paths, why), soft = typed_paths(inp, tool), []
        known = (TOOL_KEYS if keys is None else keys).get(tool)
        extra = sorted(plain(k) for k in inp if known is not None and k not in known)
        if extra:
            why = why or f"an input key the log does not know ({extra[0]})"
    command = workdir = None
    if tool in SHELL_TOOLS:
        command = inp.get("command")
        if not isinstance(command, str):
            command, why = None, "a shell call without a command"
        workdir = inp.get("workdir", inp.get("cwd"))
    if tool in FILE_TOOLS and not paths:
        why = "a file tool call without a path"
    if tool in RESOURCE_TOOLS:
        # The tool is on a Lean role's list; the server it reaches is its
        # `server` argument, and only an allowed one is no breach.
        server = inp.get("server")
        if isinstance(server, str) and server:
            mcp = server
        else:
            why = why or "a resource call that names no server"
        extra = sorted(plain(k) for k in inp if k not in TOOL_KEYS[tool])
        if extra:
            why = why or f"an input key the log does not know ({extra[0]})"
    return call(tool, paths, command, mcp, web, denied, soft, why, workdir)

class Events:
    """The JSON objects of the lines of a transcript. `bad` counts the lines
    that are not one (not JSON, not an object, nested too deep to parse) and
    `dup` those in which a key occurs twice: a reader that keeps the first
    value and one that keeps the last would see two different events. `nan`
    counts the objects that hold NaN or Infinity, which Python reads and
    JSON.parse does not: the event is kept (as with null in its place), so
    a breach in it stays, and the transcript is not complete. A bad line
    never discards the others."""
    def __init__(self, text):
        self.events, self.bad, self.dup, self.nan = [], 0, 0, 0
        self.api_error = None
        def pairs(items):
            d = dict(items)
            if len(d) != len(items):
                flag[0] = True
            return d
        def constant(name):
            # NaN, Infinity, -Infinity.
            flag[1] = True
            return None
        for l in text.split("\n"):
            if not l.strip():
                continue
            flag = [False, False]
            try:
                e = json.loads(l, object_pairs_hook=pairs, parse_constant=constant)
            except (ValueError, RecursionError, MemoryError):
                self.bad += 1
                continue
            if isinstance(e, dict):
                self.events.append(e)
                self.dup += flag[0]
                self.nan += flag[1]
            else:
                self.bad += 1

    def problems(self):
        out = []
        if self.bad:
            out.append("a line is not a JSON object")
        if self.dup:
            out.append("a line holds a key twice")
        if self.nan:
            out.append("a line holds NaN or Infinity")
        return out

    def strings(self):
        """Every string of the events, keys included, decoded."""
        stack = list(self.events)
        while stack:
            x = stack.pop()
            if isinstance(x, str):
                yield x
            elif isinstance(x, dict):
                stack.extend(x.keys())
                stack.extend(x.values())
            elif isinstance(x, list):
                stack.extend(x)

# Each adapter returns (calls, problems, launch): the calls it read, the
# reasons the transcript is not complete or holds something the adapter does
# not know (an empty list for a transcript that can be attested), and, for
# claude, what the init event says the session was started with.

def reduce_calls(ev, calls, problems):
    """The neutral form."""
    for o in ev.events:
        t = o.get("tool")
        if not isinstance(t, str) or not t:
            problems.append("a line without a tool")
            continue
        cmd = o.get("command")
        why = None
        if t in SHELL_TOOLS and not isinstance(cmd, str):
            cmd, why = None, "a shell call without a command"
        paths = o.get("paths") if isinstance(o.get("paths"), list) else []
        calls.append(call(t, paths, cmd if isinstance(cmd, str) else None, o.get("mcp"),
                          o.get("web"), o.get("denied"), unreduced=why))
    if not calls and not ev.events:
        raise Unreducible("no call")
    if not calls:
        problems.append("no call")
    return None

def mcp_server(name):
    """The server of a claude tool name `mcp__<server>__<tool>`, or None. The
    last `__` ends the server, so a name that can be cut in two ways is read
    as the longer server, which no --mcp allows."""
    m = re.match(r"^mcp__(.+)__(.+?)$", name)
    return m.group(1) if m else None

def reduce_claude(ev, calls, problems):
    """stream-json. Complete when it has the system/init event and ends with
    the result event; otherwise the calls it holds are still reduced (a
    breach among them is a breach), and the result is UNVERIFIED at best. A
    call is a tool_use block of an assistant event. An event of another type
    than the six the captures show, a content block of another type than
    those below, a tool_use block anywhere else, and a tool-use id that
    occurs twice are not skipped: each is a reason the transcript is not
    attested. So is a `tool_progress`, `system`/`task_started` or
    `system`/`task_notification` event that does not have exactly the keys
    of the captures or does not name a call an earlier event holds.

    Nothing a line holds stops the reduction: an event or a block that
    cannot be read (a field of a type the harness never writes) is one more
    reason, the calls of every other event are still reduced, and then no
    call of the transcript counts as denied."""
    events = ev.events
    inits = [e for e in events if e.get("type") == "system" and e.get("subtype") == "init"]
    final = [e for e in events if e.get("type") == "result"]
    if not inits and not any(e.get("type") == "assistant" for e in events):
        raise Unreducible("no claude event")
    if not inits:
        problems.append("no system/init event")
    if events[-1].get("type") != "result":
        problems.append("the last event is not the result event")
    denials = set()
    last = final[-1] if final else {}
    for d in (last.get("permission_denials") or []) if isinstance(last.get("permission_denials"), list) else []:
        if isinstance(d, dict) and isinstance(d.get("tool_use_id"), str) and d["tool_use_id"]:
            denials.add(d["tool_use_id"])
    def blocks(e):
        """The content blocks of an event, or None when it has no list of them."""
        m = e.get("message")
        c = m.get("content") if isinstance(m, dict) else None
        return c if isinstance(c, list) else None
    errors, uses, broken = {}, [], [False]
    def block_type(b):
        bt = b.get("type") if isinstance(b, dict) else None
        return bt if isinstance(bt, str) else None
    def seen_call(i):
        """The name of the tool_use block with this id that an earlier
        event holds, or None."""
        if not isinstance(i, str) or not i:
            return None
        names = [b.get("name") for b in uses if b.get("id") == i]
        return names[0] if names and isinstance(names[0], str) else None
    def progress(e):
        """Why a tool_progress event is not the heartbeat of a Bash or MCP
        call that the transcript holds, or None. The parent call itself is
        judged with the other calls (an MCP server that no --mcp allows is
        reported there), so the heartbeat adds no access of its own."""
        if set(e) != TOOL_PROGRESS_KEYS:
            return "its keys"
        parent, i = e["parent_tool_use_id"], e["tool_use_id"]
        name = seen_call(parent)
        if name is None:
            return "its parent is no call of the transcript"
        if (name != "Bash" and mcp_server(name) is None) or e["tool_name"] != name:
            return "its tool"
        if not isinstance(i, str) or not re.fullmatch(re.escape(parent) + r"-heartbeat-[0-9]{1,9}", i):
            return "its id"
        s = e["elapsed_time_seconds"]
        if e["heartbeat"] is not True or isinstance(s, bool) or not isinstance(s, (int, float)):
            return "its values"
        return None
    def task(e, sub):
        """The same for the two system events of the task of a Bash call."""
        if set(e) != SYSTEM_TASK_KEYS[sub]:
            return "its keys"
        if seen_call(e["tool_use_id"]) != "Bash":
            return "it names no Bash call of the transcript"
        if sub == "task_started" and e["task_type"] != "local_bash":
            return "its task type"
        return None
    def one(e):
        t = e.get("type")
        if not isinstance(t, str) or t not in CLAUDE_EVENTS:
            problems.append(f"an event of unknown type ({plain(t)})")
            return
        if t == "tool_progress":
            why = progress(e)
            if why:
                problems.append(f"a tool_progress event the log does not know ({why})")
            return
        sub = e.get("subtype")
        if t == "system" and isinstance(sub, str) and sub in SYSTEM_TASK_KEYS:
            why = task(e, sub)
            if why:
                problems.append(f"a system/{sub} event the log does not know ({why})")
            return
        bl = blocks(e)
        if t == "assistant":
            if bl is None:
                problems.append("an assistant event without content blocks")
                return
            for b in bl:
                bt = block_type(b)
                if bt == "tool_use":
                    uses.append(b)
                elif bt not in ASSISTANT_BLOCKS:
                    problems.append(f"a content block of unknown type in an assistant event ({plain(b.get('type') if isinstance(b, dict) else None)})")
        elif t == "user":
            m = e.get("message")
            if bl is None and not (isinstance(m, dict) and isinstance(m.get("content"), str)):
                problems.append("a user event without content")
            for b in bl or []:
                bt = block_type(b)
                if bt == "tool_result":
                    i = b.get("tool_use_id")
                    if isinstance(i, str) and i:
                        errors.setdefault(i, []).append(b.get("is_error") is True)
                    else:
                        # A result that names no call: no call is proven refused.
                        broken[0] = True
                        problems.append("a tool_result block without a tool-use id")
                elif bt not in USER_BLOCKS:
                    problems.append(f"a content block of unknown type in a user event ({plain(b.get('type') if isinstance(b, dict) else None)})")
        elif bl is not None:
            problems.append(f"a {plain(t)} event that carries content blocks")
    for e in events:
        try:
            one(e)
        except Exception as x:
            broken[0] = True
            problems.append(f"an event that could not be read ({type(x).__name__})")
    ids = [b.get("id") for b in uses]
    twice = {i for i in ids if isinstance(i, str) and ids.count(i) > 1}
    if twice:
        problems.append("a tool-use id occurs twice")
    for b in uses:
        try:
            name, i = b.get("name"), b.get("id")
            # Denied: the harness lists the id in the final result event and the
            # one result of that one call is an error.
            denied = not broken[0] and isinstance(i, str) and i in denials and i not in twice \
                and errors.get(i) == [True]
            if not isinstance(name, str) or not name:
                calls.append(call("?", denied=denied, unreduced="a tool_use block without a name"))
                continue
            cl = tool_call(name, b.get("input"), denied, mcp_server(name), name in ("WebFetch", "WebSearch"))
            if not isinstance(i, str) or not i:
                # No result can be tied to it: the call is examined, not attested.
                cl["unreduced"] = cl["unreduced"] or "a tool_use block without an id"
            calls.append(cl)
        except Exception as x:
            calls.append(call("?", unreduced=f"a tool_use block that could not be read ({type(x).__name__})"))
    # The API error a session ended with, as its final event names it (the
    # captures: `no_credential`, `usage_limit_reached`): information for
    # `collect`, which records it as the reason of a DEAD session.
    word = last.get("api_error")
    if last.get("is_error") is True and isinstance(word, str) and re.fullmatch(r"[a-z0-9_]{1,40}", word):
        ev.api_error = word
    launch = None
    if inits:
        tools, servers = set(), set()
        for e in inits:
            t, s = e.get("tools"), e.get("mcp_servers")
            if not isinstance(t, list) or not isinstance(s, list) or \
                    any(not isinstance(x, str) for x in t) or \
                    any(not isinstance(x, dict) or not isinstance(x.get("name"), str) for x in s):
                problems.append("the init event does not list the tools and the MCP servers of the session")
                continue
            tools |= set(t)
            servers |= {x["name"] for x in s}
        launch = (tools, servers)
    return launch

# --- the code of an OpenCode `execute` call
#
# It is JavaScript, and it is reduced only when the whole string is in this
# grammar (the shapes the captured sessions show); nothing is skipped, so
# there is no comment, no expression and no name to recognise:
#
#   code   := stmt (";" stmt)* [";"]
#   stmt   := ("const" | "let" | "var") NAME "=" ["await"] call
#           | "return" ["await"] call  |  "return" NAME  |  ["await"] call
#   call   := "tools" "." ID "." ID "(" [object] ")"
#   object := "{" [pair ("," pair)* [","]] "}"        pair := (ID | STRING) ":" value
#   value  := STRING | NUMBER | "true" | "false" | "null" | object | array
#   array  := "[" [value ("," value)* [","]] "]"
#
# Tokens: space, tab and newline; ID, ASCII letters, digits and `_`; STRING in
# double or single quotes with no backslash, no control character and no line
# separator; NUMBER, a JSON number without exponent; the punctuation above. A
# NAME is an ID declared by an earlier statement and is not a reserved word.
JS_TOKEN = re.compile(
    r"(?P<ws>[ \t\n]+)|(?P<id>[A-Za-z_][A-Za-z0-9_]*)"
    r"|(?P<str>\"[^\"\\\x00-\x1f\x7f  ]*\"|'[^'\\\x00-\x1f\x7f  ]*')"
    r"|(?P<num>-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?)|(?P<p>[{}()\[\],:;.=])")
JS_RESERVED = set("""tools await async break case catch class const continue debugger default delete do
    else enum export extends false finally for function if implements import in instanceof interface
    let new null of package private protected public return static super switch this throw true try
    typeof var void while with yield undefined arguments eval get set globalThis""".split())

class ExecCode:
    def __init__(self, code):
        if not isinstance(code, str) or len(code) > 20000:
            raise Unreducible("execute without readable code")
        self.toks, i = [], 0
        while i < len(code):
            m = JS_TOKEN.match(code, i)
            if not m:
                raise Unreducible("execute code outside the grammar")
            if m.lastgroup != "ws":
                self.toks.append((m.lastgroup, m.group(0)))
            i = m.end()
        self.i = 0
        self.names = set()
        self.calls = []

    def peek(self):
        return self.toks[self.i] if self.i < len(self.toks) else ("eof", "")

    def take(self, kind=None, text=None):
        k, t = self.peek()
        if (kind is not None and k != kind) or (text is not None and t != text):
            raise Unreducible("execute code outside the grammar")
        self.i += 1
        return t

    def word(self, text):
        k, t = self.peek()
        if k == "id" and t == text:
            self.i += 1
            return True
        return False

    def parse(self):
        """[(server, tool, arguments)] of the calls, in order."""
        while True:
            self.stmt()
            if self.peek()[0] == "eof":
                break
            self.take("p", ";")
            if self.peek()[0] == "eof":
                break
        if not self.calls:
            raise Unreducible("execute code outside the grammar")
        return self.calls

    def stmt(self):
        if self.word("const") or self.word("let") or self.word("var"):
            name = self.take("id")
            if name in JS_RESERVED or name in self.names:
                raise Unreducible("execute code outside the grammar")
            self.take("p", "=")
            self.word("await")
            self.call()
            self.names.add(name)
            return
        if self.word("return"):
            k, t = self.peek()
            if k == "id" and t in self.names:
                self.i += 1
                return
        self.word("await")
        self.call()

    def call(self):
        self.take("id", "tools")
        self.take("p", ".")
        server = self.take("id")
        self.take("p", ".")
        tool = self.take("id")
        self.take("p", "(")
        args = {}
        if self.peek() != ("p", ")"):
            args = self.obj(0)
        self.take("p", ")")
        self.calls.append((server, tool, args))

    def value(self, depth):
        if depth > 8:
            raise Unreducible("execute code outside the grammar")
        k, t = self.peek()
        if k == "str":
            self.i += 1
            return t[1:-1]
        if k == "num":
            self.i += 1
            return float(t) if "." in t else int(t)
        if k == "id" and t in ("true", "false", "null"):
            self.i += 1
            return {"true": True, "false": False, "null": None}[t]
        if (k, t) == ("p", "{"):
            return self.obj(depth + 1)
        if (k, t) == ("p", "["):
            self.i += 1
            out = []
            while self.peek() != ("p", "]"):
                out.append(self.value(depth + 1))
                if self.peek() != ("p", "]"):
                    self.take("p", ",")
            self.i += 1
            return out
        raise Unreducible("execute code outside the grammar")

    def obj(self, depth):
        self.take("p", "{")
        out = {}
        while self.peek() != ("p", "}"):
            k, t = self.peek()
            if k not in ("id", "str"):
                raise Unreducible("execute code outside the grammar")
            self.i += 1
            key = t[1:-1] if k == "str" else t
            if key == "__proto__" or key in out:
                raise Unreducible("execute code outside the grammar")
            self.take("p", ":")
            out[key] = self.value(depth)
            if self.peek() != ("p", "}"):
                self.take("p", ",")
        self.i += 1
        return out

def reduce_opencode(ev, calls, problems):
    """json. Complete when it has a step_start event and ends with the
    step_finish event of the last step: part.reason `stop` (every earlier
    step ends with reason `tool-calls`), and every event carries the
    sessionID of the first step_start. Otherwise the calls it holds are still
    reduced. An event of another type than the six OpenCode writes is a
    reason the transcript is not attested, never skipped.

    A call is denied only when the event proves that the harness refused it
    before it ran: status `error`, no output, the exact refusal text, and a
    tool other than execute. An execute call is never denied, and neither is
    a call inside its code: the code ran, in part at least, and is read. Its
    code outside the grammar is one call that was not read; the others
    count.

    Nothing a line holds stops the reduction: an event that cannot be read
    is one more reason, and the calls of every other event are still
    reduced."""
    events = ev.events
    if not any(isinstance(e.get("type"), str) and e["type"] in OPENCODE_EVENTS for e in events):
        raise Unreducible("no opencode event")
    starts = [e for e in events if e.get("type") == "step_start"]
    sid = starts[0].get("sessionID") if starts else None
    if not starts:
        problems.append("no step_start event")
    elif not isinstance(sid, str) or not sid:
        problems.append("the first step_start event carries no sessionID")
    last = events[-1]
    lpart = last.get("part") if isinstance(last.get("part"), dict) else {}
    if last.get("type") != "step_finish" or lpart.get("reason") != "stop":
        problems.append("the last event is not a step_finish with reason stop")
    def one(e):
        t = e.get("type")
        if not isinstance(t, str) or t not in OPENCODE_EVENTS:
            problems.append(f"an event of unknown type ({plain(t)})")
            return
        if starts and e.get("sessionID") != sid:
            problems.append("an event of another session, or of none")
        if t != "tool_use":
            return
        part = e.get("part") if isinstance(e.get("part"), dict) else {}
        tool = part.get("tool")
        state = part.get("state")
        if not isinstance(tool, str) or not tool:
            calls.append(call("?", unreduced="a tool_use event without a tool"))
            return
        if not isinstance(state, dict) or state.get("status") not in ("completed", "error"):
            calls.append(call(tool, unreduced="a tool_use event without a state the log knows"))
            return
        inp = state.get("input")
        if tool == "execute":
            code = inp.get("code") if isinstance(inp, dict) else None
            try:
                if not isinstance(inp, dict) or set(inp) != {"code"}:
                    raise Unreducible("execute without readable code")
                triples = ExecCode(code).parse()
            except Unreducible as x:
                calls.append(call("execute", unreduced=str(x)))
                return
            calls.append(call("execute"))
            for a, b, args in triples:
                if a == "opencode":
                    calls.append(tool_call(f"opencode.{b}", args, False, args=True))
                else:
                    calls.append(tool_call(f"{a}.{b}", args, False, mcp=a))
            return
        error = state.get("error")
        denied = state.get("status") == "error" and state.get("output") is None and \
            isinstance(error, str) and OPENCODE_REFUSAL.fullmatch(error) is not None
        calls.append(tool_call(tool, inp, denied, web=tool in ("webfetch", "websearch")))
    for e in events:
        try:
            one(e)
        except Exception as x:
            calls.append(call("?", unreduced=f"an event that could not be read ({type(x).__name__})"))
    return None

def reduce_copilot(ev, calls, problems, ctx):
    """json of GitHub Copilot CLI (`copilot -p --output-format json`).
    Complete when it has one session.start of the stage, one prompt (the
    staged .prompt.md when the stage holds it), a session.usage_checkpoint
    that lists the tools and the system prompt of the session, and ends with
    the result event of that session at exit code 0 (or at an API error the
    session.error event names). A call is a tool.execution_start that a
    toolRequests entry of an assistant.message announced with the same name
    and arguments, and that one tool.execution_complete closes. An event of
    another type than the captures show, a key the log does not know, an
    event of a sub-agent, an instruction.update other than the harness's own,
    or a system prompt segment outside COPILOT_SEGMENTS is a reason the
    transcript is not attested, never skipped.

    A call is denied only when its complete event proves that the harness
    refused it before it ran: success false, error code `denied` with one of
    the two texts of COPILOT_REFUSAL, no file edit, no shell execution, and
    a result, if any, that repeats the refusal. A command that prints the
    text ran (success true) and is read like any other.

    Nothing a line holds stops the reduction: an event that cannot be read
    is one more reason, and the calls of every other event are still
    reduced."""
    events = ev.events
    if not any(isinstance(e.get("type"), str) and e["type"] in COPILOT_EVENTS for e in events):
        raise Unreducible("no copilot event")
    stage = ctx["stage"]
    starts = [e for e in events if e.get("type") == "session.start"]
    sd = starts[0].get("data") if len(starts) == 1 and isinstance(starts[0].get("data"), dict) else {}
    sid = sd.get("sessionId")
    if len(starts) != 1 or not isinstance(sid, str) or not sid:
        problems.append("not exactly one session.start event with a session id")
        sid = None
    else:
        ctxd = sd.get("context")
        if not isinstance(ctxd, dict) or set(ctxd) != {"cwd"} or ctxd["cwd"] != stage:
            problems.append("the session did not start in the stage")
    last = events[-1]
    if last.get("type") != "result":
        problems.append("the last event is not the result event")
    requests, started, completed, prompts, tools = {}, {}, {}, [], set()
    servers, listed, broken = set(), [False], [False]
    def keys(e, t, d):
        k = COPILOT_DATA_KEYS.get(t)
        if k is not None and not set(d) <= k:
            problems.append(f"a {t} event with a key the log does not know ({plain(sorted(set(d) - k)[0])})")
            return False
        return True
    def checkpoint(d):
        states = d.get("promptCacheBreakState")
        if not isinstance(states, list) or not states:
            problems.append("a session.usage_checkpoint without the state of the prompt")
            return
        for st in states:
            models = st.get("models") if isinstance(st, dict) else None
            if not isinstance(models, dict):
                problems.append("a session.usage_checkpoint without the state of the prompt")
                continue
            for m in models.values():
                tl = m.get("tools") if isinstance(m, dict) else None
                sg = m.get("system_segments") if isinstance(m, dict) else None
                if not isinstance(tl, list) or not isinstance(sg, list) or m.get("tools_truncated") != 0 or \
                        any(not isinstance(x, dict) or not isinstance(x.get("name"), str) for x in tl) or \
                        any(not isinstance(x, dict) or not isinstance(x.get("segment"), str) for x in sg):
                    problems.append("a session.usage_checkpoint that does not list the tools and the system prompt")
                    continue
                listed[0] = True
                tools.update(x["name"] for x in tl)
                for x in sg:
                    if x["segment"] not in COPILOT_SEGMENTS:
                        problems.append(f"a system prompt segment the log does not know ({plain(x['segment'])})")
    def one(e):
        t = e.get("type")
        if t == "result":
            if set(e) != COPILOT_RESULT_KEYS or e.get("sessionId") != sid:
                problems.append("a result event the log does not know, or of another session")
            else:
                exits.append(e.get("exitCode"))
            return
        if not isinstance(t, str) or t not in COPILOT_EVENTS:
            problems.append(f"an event of unknown type ({plain(t)})")
            return
        if "agentId" in e:
            problems.append("an event of a sub-agent")
            broken[0] = True
            return
        if not set(e) <= COPILOT_EVENT_KEYS or not isinstance(e.get("data"), dict):
            problems.append(f"a {t} event the log does not know")
            return
        d = e["data"]
        if not keys(e, t, d):
            if t.startswith("tool.") or t == "assistant.message":
                broken[0] = True
            return
        if t == "user.message":
            prompts.append(d)
        elif t == "instruction.update":
            if {k: v for k, v in d.items() if k != "postInitial" or v is not False} != COPILOT_INSTRUCTION:
                problems.append("an instruction.update the log does not know")
        elif t == "session.info":
            it, msg = d.get("infoType"), d.get("message")
            if it == "file_created" and isinstance(msg, str):
                if not (msg + "/").startswith(stage.rstrip("/") + "/"):
                    problems.append("a file created outside the stage")
            elif not (it == "configuration" and isinstance(msg, str) and msg.startswith("Disabled tools: ")):
                problems.append("a session.info event the log does not know")
        elif t == "session.mcp_servers_loaded":
            # A server's metadata is the text it gives the model (its
            # instructions): the server is judged, not its text.
            sv = d.get("servers")
            if not isinstance(sv, list) or any(
                    not isinstance(x, dict) or not set(x) <= {"name", "status", "source", "serverMetadata"}
                    or not isinstance(x.get("name"), str) or "serverMetadata" in x and not (
                        isinstance(x["serverMetadata"], dict) and set(x["serverMetadata"]) <= {"instructions"}
                        and all(isinstance(v, str) for v in x["serverMetadata"].values())) for x in sv):
                problems.append("a session.mcp_servers_loaded event the log does not know")
                return
            servers.update(x["name"] for x in sv if x.get("status") != "disabled")
        elif t in ("session.mcp_server_status_changed", "session.mcp_server_tools_loaded"):
            # A server that was started at all, whatever came of it.
            if not isinstance(d.get("serverName"), str) or not d["serverName"]:
                problems.append(f"a {t} event the log does not know")
                return
            servers.add(d["serverName"])
        elif t == "session.usage_checkpoint":
            checkpoint(d)
        elif t == "session.skills_loaded":
            sk = d.get("skills")
            if not isinstance(sk, list) or d.get("errors") != [] or d.get("warnings") != [] or \
                    any(not isinstance(x, dict) or not set(x) <= COPILOT_SKILL_KEYS for x in sk):
                problems.append("a session.skills_loaded event the log does not know")
                return
            for x in sk:
                n, src = x.get("name"), x.get("source")
                own = src == "builtin" or src == "project" and n in ("lean", "rocq") and \
                    x.get("path") == os.path.join(stage, ".github", "skills", n, "SKILL.md")
                if not own:
                    problems.append(f"a skill the log does not know ({plain(n)})")
        elif t == "session.error":
            word = d.get("errorType")
            if isinstance(word, str) and re.fullmatch(r"[a-z0-9_]{1,40}", word):
                errors.append((index[0], word))
            else:
                problems.append("a session.error event the log does not know")
        elif t == "model.call_final_result":
            if d.get("result") != "success":
                problems.append("a model call that did not succeed")
        elif t == "assistant.message":
            # A tool the provider runs (a web search) leaves no tool event:
            # only the captured shape, the provider's name alone, is read.
            st = d.get("serverTools")
            if "serverTools" in d and not (isinstance(st, dict) and set(st) == {"provider"} and
                                           isinstance(st["provider"], str)):
                problems.append("an assistant.message with server tools the log does not know")
                broken[0] = True
            reqs = d.get("toolRequests", [])
            if not isinstance(reqs, list):
                problems.append("an assistant.message whose tool requests are not a list")
                broken[0] = True
                return
            for r in reqs:
                i = r.get("toolCallId") if isinstance(r, dict) else None
                if not isinstance(i, str) or not i or not set(r) <= COPILOT_REQUEST_KEYS or i in requests:
                    problems.append("a tool request the log does not know, or twice")
                    broken[0] = True
                    continue
                requests[i] = (r.get("name"), r.get("arguments"), r.get("mcpServerName"), r.get("mcpToolName"))
        elif t == "tool.execution_start":
            i = d.get("toolCallId")
            if not isinstance(i, str) or not i or i in started:
                problems.append("a tool.execution_start without an id, or twice")
                broken[0] = True
                name = d.get("toolName")
                calls.append(tool_call(name, d.get("arguments"), False, keys=COPILOT_TOOL_KEYS)
                             if isinstance(name, str) and name else call("?", unreduced="a call without a name"))
                calls[-1]["unreduced"] = calls[-1]["unreduced"] or "a call without an id, or twice"
                return
            started[i] = d
        elif t == "tool.execution_complete":
            i = d.get("toolCallId")
            if not isinstance(i, str) or i not in started or i in completed:
                problems.append("a tool.execution_complete of no started call, or twice")
                broken[0] = True
                return
            completed[i] = d
        elif t in ("tool.execution_partial_result", "tool.shell_output"):
            if d.get("toolCallId") not in started:
                problems.append(f"a {t} of no started call")
    errors, exits, index = [], [], [0]
    for k, e in enumerate(events):
        index[0] = k
        try:
            one(e)
        except Exception as x:
            broken[0] = True
            problems.append(f"an event that could not be read ({type(x).__name__})")
    # A session that an API error ended before it began (api-error.jsonl):
    # one session.error, followed by nothing but assistant.idle and a result
    # at a non-zero exit code, and no assistant message or tool event at all.
    # Only such a session may lack its prompt and its tool list: it is the
    # `api-error:` line, and `collect` makes it DEAD. A session.error in any
    # other place relaxes nothing.
    if errors:
        k, word = errors[0]
        early = len(errors) == 1 and len(exits) == 1 and isinstance(exits[0], int) and exits[0] != 0 and \
            all(isinstance(x, dict) and x.get("type") in ("assistant.idle", "result") for x in events[k + 1:]) and \
            not any(isinstance(x, dict) and isinstance(x.get("type"), str) and
                    (x["type"] == "assistant.message" or x["type"].startswith("tool.")) for x in events)
        if early:
            ev.api_error = word
        else:
            problems.append("a session.error after the session began, or not at its end")
    if exits and exits[0] != 0 and ev.api_error is None:
        problems.append("the session ended with a non-zero exit code")
    if len(prompts) > 1 or (not prompts and ev.api_error is None):
        problems.append("not exactly one prompt")
    elif prompts:
        c, tc = prompts[0].get("content"), prompts[0].get("transformedContent")
        m = COPILOT_PROMPT_TIME.match(tc) if isinstance(tc, str) else None
        if not isinstance(c, str) or not m or tc[m.end():] != c.strip():
            problems.append("the prompt was given to the model with something else")
        elif ctx["prompt"] is not None and c.strip() != ctx["prompt"].strip():
            problems.append("the prompt is not the staged one")
    if not listed[0] and ev.api_error is None:
        problems.append("no session.usage_checkpoint lists the tools of the session")
    for i, d in started.items():
        try:
            name, args = d.get("toolName"), d.get("arguments")
            done = completed.get(i)
            why = None
            server = d.get("mcpServerName")
            if requests.get(i) != (name, args, server, d.get("mcpToolName")):
                why = "a call that no tool request announced with the same arguments"
            elif any(k in d for k in COPILOT_MCP_KEYS) and not (
                    isinstance(server, str) and server and set(d) >= COPILOT_MCP_KEYS and
                    d["mcpConfigServerName"] == server and d["mcpTransport"] == "stdio" and
                    d["mcpConfigSource"] == "user" and name == f"{server}-{d['mcpToolName']}"):
                why = "an MCP call the log does not know"
            elif server is not None and (name not in COPILOT_MCP_TOOLS.get(server, ()) or name not in tools):
                why = "an MCP tool the log does not know"
            elif done is None:
                why = "a call that did not complete"
            elif server is not None and not copilot_mcp_result(server, done):
                why = "an MCP result the log does not know"
            if not isinstance(name, str) or not name:
                calls.append(call("?", unreduced="a call without a name"))
                continue
            denied = False
            edits = []
            if done is not None:
                err, res = done.get("error"), done.get("result")
                denied = not broken[0] and why is None and done.get("success") is False and \
                    isinstance(err, dict) and set(err) == {"code", "message"} and err["code"] == "denied" and \
                    isinstance(err["message"], str) and COPILOT_REFUSAL.fullmatch(err["message"]) is not None and \
                    "fileEdits" not in done and "shellExecution" not in done and \
                    (res is None and "result" not in done or
                     isinstance(res, dict) and set(res) <= {"content", "detailedContent", "structuredContent"} and
                     res.get("content") == err["message"] and res.get("detailedContent") == err["message"])
                fe = done.get("fileEdits", [])
                if not isinstance(fe, list) or any(not isinstance(x, dict) or set(x) != {"path", "kind"} or
                                                   not isinstance(x["path"], str) for x in fe):
                    why = why or "file edits the log does not know"
                    fe = []
                edits = [x["path"] for x in fe]
                if edits and (name not in WRITE_TOOLS or not isinstance(args, dict) or
                              any(p != args.get("path") for p in edits)):
                    why = why or "a file edit of another path than the call names"
            mcp = server if isinstance(server, str) and server else None
            cl = tool_call(name, args, denied, mcp, web=name == "web_fetch", keys=COPILOT_TOOL_KEYS)
            cl["paths"] += [p for p in edits if p not in cl["paths"]]
            cl["unreduced"] = cl["unreduced"] or why
            calls.append(cl)
        except Exception as x:
            calls.append(call("?", unreduced=f"a call that could not be read ({type(x).__name__})"))
    for i in requests:
        if i not in started:
            # Announced and never started: nothing ran, but the log cannot
            # tell why, so it is not attested.
            problems.append("a tool request that never started")
            break
    # A listed tool `<server>-<tool>` of a server the session started is that
    # server's (named as claude names it, which the comparison with the role
    # reads); any other is a tool of the harness.
    tools = {next((f"mcp__{s}__{x[len(s) + 1:]}" for s in sorted(servers) if x.startswith(f"{s}-")), x)
             for x in tools}
    return (tools, servers) if listed[0] else None

def expand(p, home):
    for pre in ("${HOME}", "$HOME"):
        if p.startswith(pre):
            return home + p[len(pre):]
    if p == "~" or p.startswith("~/"):
        return home + p[1:]
    return p

# The characters of a path the log reads: the printable ASCII characters
# (U+0020 to U+007E, the plain space included), and the letters (Unicode
# category L*) of the blocks below, all of which have a visible glyph: Latin
# (Latin-1 Supplement to Latin Extended-B, Latin Extended Additional), Greek
# and Coptic, Cyrillic, Hiragana, Katakana, the CJK Unified Ideographs and
# the Hangul syllables. Nothing else: a control or format character, a
# separator, a combining mark (so a name in decomposed form), a filler or a
# blank of another block (U+3164, U+115F, U+FFA0, U+2800, U+034F) is not in
# the set. To admit a character, add its block here, with a test.
PATH_LETTERS = ((0x00C0, 0x024F), (0x1E00, 0x1EFF), (0x0370, 0x03FF), (0x0400, 0x04FF),
                (0x3041, 0x3096), (0x30A1, 0x30FA), (0x4E00, 0x9FFF), (0xAC00, 0xD7A3))

def path_char(c):
    o = ord(c)
    return 0x20 <= o <= 0x7E or \
        (any(a <= o <= b for a, b in PATH_LETTERS) and unicodedata.category(c)[0] == "L")

def unjudged(p):
    """True for a path-typed parameter the log cannot judge: empty; with
    white space at an end (a harness may trim it); with, anywhere, a
    character outside the set of `path_char` (so every control or format
    character such as U+FEFF, U+200B, U+2060 or U+202E, every separator
    but the plain space, every combining mark, filler or blank: a harness
    written in JavaScript trims or drops some of them where Python does
    not, and a reader sees a name without them); a `~user` form; a URI; or
    a `$` left after `$HOME` is expanded (`$PWD`, `$TMPDIR`), which the log
    would read as a literal name."""
    if not p or p != p.strip() or re.match(r"^~[^/]", p) or re.match(r"^[A-Za-z][A-Za-z0-9+.-]+:", p):
        return True
    for pre in ("${HOME}", "$HOME"):
        if p.startswith(pre):
            p = p[len(pre):]
            break
    if "$" in p:
        return True
    return any(not path_char(c) for c in p)

def is_outside(path, stage, root):
    """Outside: anything that is not in the stage, and anything under the
    project root. No toolchain directory is exempt: no accepted call names a
    file of one (the allowed commands name files of the stage only), and
    /usr/include, /etc, /dev/shm or ~/.elan are open to other actors or hold
    code."""
    under = lambda d: path == d or path.startswith(d.rstrip("/") + "/")
    if root and under(root):
        return True
    return not under(stage)

def barrier_log(argv):
    global DIGEST_LANGUAGE
    if len(argv) < 4:
        raise Usage("--barrier-log ACTOR STAGE TRANSCRIPT PRODUCT [--format claude|opencode|copilot|calls] [--pin COMMIT] [--mcp NAME]... [--sandbox yes|no] [--model-language lean|rocq]")
    actor, stage, transcript, product = argv[:4]
    fmt, pin, mcps, sandbox, lang = "calls", "none", [], "no", "lean"
    rest = argv[4:]
    while rest:
        a = rest.pop(0)
        if a == "--format" and rest:
            fmt = rest.pop(0)
        elif a == "--pin" and rest:
            pin = rest.pop(0)
        elif a == "--mcp" and rest:
            mcps.append(rest.pop(0))
        elif a == "--sandbox" and rest and rest[0] in ("yes", "no"):
            sandbox = rest.pop(0)
        elif a == "--model-language" and rest and rest[0] in ("lean", "rocq"):
            lang = rest.pop(0)
        else:
            raise Usage(f"unknown argument {a}")
    if fmt not in ("claude", "opencode", "copilot", "calls"):
        raise Usage(f"--format {fmt}")
    role = actor.rsplit("-", 1)[0]
    if role not in ROLES or not re.fullmatch(r"\d+", actor.rsplit("-", 1)[-1]):
        raise Usage(f"actor {actor} is not <role>-<n>")
    # Whatever a transcript holds, the log is printed.
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(errors="backslashreplace")
    stage_abs = os.path.realpath(stage) if os.path.exists(stage) else os.path.normpath(os.path.abspath(stage))
    home = os.environ.get("HOME", "/root")
    root = os.environ.get("CC_PROJECT_ROOT") or os.getcwd()
    root = os.path.realpath(root) if os.path.exists(root) else os.path.normpath(root)
    prompt = os.path.join(stage, ".prompt.md")
    staged = []
    for sub in (".refs", ".claude/skills", ".opencode/skills", ".github/skills"):
        d = os.path.join(stage, sub)
        if os.path.isdir(d):
            for r_, ds, fs in os.walk(d):
                for n in fs:
                    p = os.path.join(r_, n)
                    if os.path.isfile(p):
                        staged.append(os.path.relpath(p, stage))
    staged_list = "".join(f"{sha256_file(os.path.join(stage, p))}  {p}\n" for p in lc_sorted(staged))
    prod = product if os.path.isabs(product) else os.path.join(stage, product)
    lean = role in MODEL_ROLES
    if lean:
        DIGEST_LANGUAGE = lang
    # A Rocq model role has no server (design/proove-with-rocq.md 4.5).
    allowed_mcp = set(mcps) if lean and lang == "lean" else set()
    if fmt == "claude":
        allowed_tools = CLAUDE_TOOLS | ({"Bash"} if lean else set())
    elif fmt == "opencode":
        allowed_tools = OPENCODE_TOOLS | (OPENCODE_LEAN if lean else set())
    elif fmt == "copilot":
        allowed_tools = COPILOT_TOOLS | (COPILOT_MODEL if lean else set())
    else:
        allowed_tools = CLAUDE_TOOLS | OPENCODE_TOOLS | (({"Bash"} | OPENCODE_LEAN) if lean else set())
    calls, notes, found, raw, leak = [], [], [], "", False
    api_error = None
    # Read-only commands are accepted for a Lean role in the sandbox only:
    # there the file system holds the stage and no file of the project.
    readonly = lean and sandbox == "yes"

    def judge(p, base=None, soft=False):
        """Examine one path, resolved from `base` (the stage by default) with
        its symbolic links. Returns (resolved path or None, the reason it
        could not be judged or None). A `soft` path is a token of some text:
        it counts only when it names an existing file."""
        if re.search(r"[\ud800-\udfff]", p) or (not soft and unjudged(p)):
            return None, "a path the log cannot judge"
        try:
            q = expand(p, home)
            q = q if os.path.isabs(q) else os.path.join(base or stage_abs, q)
            full, lex = os.path.realpath(q), os.path.normpath(q)
            if soft and not os.path.exists(full):
                return None, None
        except (ValueError, OSError):
            return (None, None) if soft else (None, "a path the log cannot judge")
        if is_outside(full, stage_abs, root):
            found.append(("outside", full))
        elif lex != full and lex.startswith("/proc/"):
            # A file of a process leads anywhere, whatever it resolves to here.
            found.append(("outside", lex))
        return full, None

    def examine(cl):
        """Add the lines of one call to `found`; return the reason the call
        was not read, or None."""
        why = cl["unreduced"]
        for p in cl["paths"]:
            full, w = judge(p)
            why = why or w
            if full and cl["tool"] in WRITE_TOOLS and (full + "/").startswith(stage_abs.rstrip("/") + "/"):
                parts = os.path.relpath(full, stage_abs).split(os.sep)
                named = parts[0] if parts[0] in STAGE_LAUNCH else \
                    next((x for x in parts if product_instruction(x)), None)
                if named:
                    found.append(("tool", f"{cl['tool']}:{named}"))
        for p in cl["soft"]:
            w = judge(p, soft=True)[1]
            why = why or w
        base = None
        if cl["workdir"] is not None:
            base, w = judge(cl["workdir"])
            why = why or w
        if cl["command"] is not None:
            shape = shell_shape(cl["command"], lang, mkdir=fmt == "copilot")
            if shape is None and readonly and cl["tool"] in ("Bash", "bash"):
                plumbed = plumbing_base(cl["command"], lang)
                if plumbed is not None:
                    # An allowed command with its output trimmed: judged as
                    # the allowed command, and named on a `read-only` line.
                    shape = shell_shape(plumbed, lang)
                    found.append(("read-only", "output"))
            ro = readonly_shape(cl["command"]) if shape is None and readonly and cl["tool"] in ("Bash", "bash") else None
            if ro is not None:
                # A read-only command of a sandboxed session: accepted when
                # every word it names resolves inside the stage; otherwise
                # the breach it was before, with its `outside` lines.
                n, bad = len(found), False
                for p in ro:
                    bad = bool(judge(p, base)[1]) or bad
                if bad or len(found) > n:
                    found.append(("tool", f"{cl['tool']}:{command_word(cl['command'])}"))
                else:
                    found.append(("read-only", command_word(cl["command"])))
            elif shape is None:
                # Not an allowed shape: a breach whatever it holds. The two
                # scans below only say more about it.
                found.append(("tool", f"{cl['tool']}:{command_word(cl['command'])}"))
                for t in path_tokens(cl["command"]):
                    w = judge(t, base, soft=True)[1]
                    why = why or w
                for w in re.findall(r"[A-Za-z0-9_.-]+", cl["command"]):
                    if w in NET_WORDS:
                        found.append(("network", w))
            else:
                for p in shape:
                    w = judge(p, base)[1]
                    why = why or w
        if cl["mcp"] is not None:
            if not isinstance(cl["mcp"], str) or cl["mcp"] not in allowed_mcp:
                found.append(("mcp", plain(cl["mcp"], 80)))
            if cl["tool"] not in RESOURCE_TOOLS:
                return why
        if cl["web"]:
            found.append(("network", cl["tool"]))
        if cl["tool"] not in allowed_tools and cl["tool"] != "?":
            found.append(("tool", cl["tool"]))
        return why

    unread = 0
    try:
        if os.path.isfile(transcript):
            raw = read(transcript)
            # The root counts only at a path boundary: `/project` must not
            # match inside `/projects/` (a URL the source tree quotes).
            root_re = re.compile(re.escape(root) + r"(?![A-Za-z0-9._-])") if root else None
            leak = bool(root) and root != "/" and bool(root_re.search(raw))
            ev = Events(raw)
            # The root may be written with JSON escapes (`\/`, `p`).
            leak = leak or (bool(root) and root != "/" and any(root_re.search(s) for s in ev.strings()))
            # The adapter appends to `calls` and `problems`: whatever stops
            # it, the calls it has read are examined and a breach among them
            # stays.
            problems, launch = ev.problems(), None
            try:
                # What the copilot adapter compares the session with: the
                # stage it must have started in, and the prompt staged there.
                ctx = {"stage": stage_abs,
                       "prompt": read(prompt) if os.path.isfile(prompt) else None}
                launch = {"calls": reduce_calls, "claude": reduce_claude, "opencode": reduce_opencode,
                          "copilot": lambda *a: reduce_copilot(*a, ctx)}[fmt](ev, calls, problems)
            except Unreducible as e:
                problems.append(f"the transcript cannot be reduced ({e})")
            except Exception as e:
                unread += 1
                problems.append(f"the transcript could not be processed ({type(e).__name__})")
            notes += list(dict.fromkeys(problems))
            api_error = ev.api_error
            try:
                if launch is not None:
                    # What the session was started with, as its harness says:
                    # more tools or servers than the role has is another launch.
                    tools, servers = launch
                    extra = sorted(plain(t) for t in tools
                                   if t not in allowed_tools and mcp_server(t) not in allowed_mcp)
                    extra += sorted(f"server {plain(s)}" for s in servers if s not in allowed_mcp)
                    if extra:
                        notes.append(f"the session was started with more than the role has ({extra[0]})")
            except Exception as e:
                unread += 1
                notes.append(f"the init event could not be compared with the role ({type(e).__name__})")
        else:
            notes.append("no transcript")
    except Exception as e:
        # Nothing a transcript holds may leave the session without a log: what
        # could not be processed is not attested.
        unread += 1
        notes.append(f"the transcript could not be processed ({type(e).__name__})")
    for cl in calls:
        # Each call on its own: one that cannot be examined is not read, and
        # the lines the others gave stay.
        try:
            if cl["denied"]:
                # A call the harness refused gave the session nothing.
                first = cl["paths"][0] if cl["paths"] else (command_word(cl["command"]) if cl["command"] else cl["tool"])
                found.append(("denied", first))
                continue
            why = examine(cl)
        except Exception as e:
            why = f"it could not be examined ({type(e).__name__})"
        if why:
            unread += 1
            notes.append(f"{plain(cl.get('tool'))}: {why}")
    if leak:
        found.append(("leak", "project-path"))
    # A product directory (the model) that holds an instruction file of a
    # harness, whoever wrote it and by whatever means (a build runs code):
    # the product is refused, since staging it would hand the file to the
    # next actor. .lake/ is never copied out of a stage.
    try:
        if os.path.isdir(prod) and not os.path.islink(prod):
            for r_, ds, fs in os.walk(prod):
                ds[:] = [x for x in ds if x != ".lake"]
                for x in sorted(ds + fs):
                    if product_instruction(x):
                        found.append(("instruction", os.path.relpath(os.path.join(r_, x), stage)))
                ds[:] = [x for x in ds if not product_instruction(x)]
    except Exception as e:
        unread += 1
        notes.append(f"the product could not be searched for instruction files ({type(e).__name__})")
    order = {"outside": 0, "mcp": 1, "network": 2, "leak": 3, "tool": 4, "instruction": 5, "denied": 6,
             "read-only": 7}
    uniq = []
    for f in found:
        f = (f[0], re.sub(r"[\x00-\x1f\x7f]", "?", f[1]))
        if f not in uniq:
            uniq.append(f)
    uniq.sort(key=lambda f: order[f[0]])
    breach = any(k not in ("denied", "read-only") for k, _ in uniq)
    # HELD needs a positive account of everything: a complete transcript in
    # which nothing is unknown, and every call that was not refused read.
    result = "NOT-HELD" if breach else ("HELD" if not notes and not unread else "UNVERIFIED")
    # R-SANDBOX: the calls of a Lean role start builds, and Lean code that
    # runs in a build reads what the file system shows it. Without the
    # sandbox nothing attests what that was, whatever the calls look like.
    capped = lean and sandbox != "yes" and not breach
    if capped:
        result = "UNVERIFIED"
        notes.append("R-SANDBOX: a Lean role ran without the sandbox, so what its Lean code read "
                     "or ran when it was built is not attested" if lang == "lean" else
                     "R-SANDBOX: a Rocq model role ran without the sandbox, so what its Rocq files read "
                     "or wrote when they were compiled (Load, Redirect, extraction) is not attested")
    print(f"actor: {actor}")
    print(f"stage: {stage}")
    print(f"pin: {pin}")
    print(f"prompt-sha256: {sha256_file(prompt) if os.path.isfile(prompt) else 'none'}")
    print(f"staged-sha256: {sha256_bytes(cbytes(staged_list))}")
    print(f"product-sha256: {digest(prod) or 'none'}")
    print(f"transcript-sha256: {sha256_file(transcript) if os.path.isfile(transcript) else 'none'}")
    print(f"tool-calls: {len(calls)}")
    if api_error:
        print(f"api-error: {api_error}")
    print(f"sandbox: {sandbox}")
    if lang != "lean":
        # Absent in the log of a Lean session, so that it keeps its text.
        print(f"model-language: {lang}")
    if capped:
        print("cap: R-SANDBOX")
    print(f"result: {result}")
    for k, v in uniq:
        print(f"{k} {v}")
    if result != "HELD":
        # Why the session is not attested, in the log that collect keeps (a
        # reason only on stderr was lost: found in the Pouch campaign,
        # 2026-12-12), and on stderr as before.
        for n in dict.fromkeys(notes):
            print("not-attested: " + "".join(ch if ch.isprintable() else "?" for ch in str(n))[:300])
            print(f"cc-lint: not attested: {n}", file=sys.stderr)
    sys.exit(0)

# --------------------------------------------------------------------------
# dispatch

def main(argv):
    if F3 is not None: F3.main(F3_API, argv)
    if not argv:
        raise Usage("no arguments")
    a = argv[0]
    if a == "--outline":
        if len(argv) not in (2, 4, 6):
            raise Usage("--outline FILE [--functions LIST [--exclude LIST]]")
        f, fn, ex = argv[1], None, None
        if len(argv) >= 4:
            if argv[2] != "--functions":
                raise Usage("--outline FILE --functions LIST")
            fn = argv[3]
        if len(argv) == 6:
            if argv[4] != "--exclude":
                raise Usage("--exclude LIST")
            ex = argv[5]
        for p in (fn, ex):
            if p is not None and not os.path.isfile(p):
                die(f"{p}: not a file")
        rep, _ = lint_outline(f, fn, ex)
        rep.finish()
    if a == "--barrier":
        if len(argv) not in (2, 3) or (len(argv) == 3 and argv[2] != "--candidate"):
            raise Usage("--barrier PREFIX [--candidate]")
        rep, _ = barrier_gate(Campaign(argv[1]), candidate=len(argv) == 3)
        rep.finish()
    if a == "--overlay":
        flags = argv[4:]
        if len(argv) not in (2, 4, 5, 6) or (len(argv) >= 4 and argv[2] != "--model") or \
                any(x not in ("--frame", "--callees") for x in flags) or len(set(flags)) != len(flags):
            raise Usage("--overlay DIR [--model DIR [--frame] [--callees]]")
        if not os.path.isdir(argv[1]):
            die(f"{argv[1]}/ is not a directory")
        d = argv[1].rstrip("/")
        lint_overlay(d, argv[3].rstrip("/") if len(argv) >= 4 else None, overlay_profile(d),
                     frame="--frame" in flags, callees="--callees" in flags).finish()
    if a == "--rollup":
        if len(argv) != 2:
            raise Usage("--rollup DIR")
        print_rollup(argv[1])
    if a == "--state":
        if len(argv) != 2:
            raise Usage("--state PREFIX")
        print_state(argv[1])
    if a == "--sources":
        if len(argv) != 2:
            raise Usage("--sources PREFIX")
        print_sources(argv[1])
    if a == "--delta":
        if len(argv) != 2:
            raise Usage("--delta PREFIX")
        print_delta(argv[1])
    if a == "--proposals":
        if len(argv) not in (2, 4) or (len(argv) == 4 and (argv[2] != "--statement"
                                                           or not re.fullmatch(r"H10\.[1-9][0-9]*", argv[3]))):
            raise Usage("--proposals PREFIX [--statement H10.<n>]")
        print_proposals(argv[1], argv[3] if len(argv) == 4 else None)
    if a == "--barrier-log":
        barrier_log(argv[1:])
    if a == "--depth":
        rest = argv[1:]
        if not rest or rest[0].startswith("--"):
            raise Usage("--depth PREFIX [--model DIR] [--previous DIR] [--systems]")
        prefix, rest = rest[0], rest[1:]
        model = previous = None
        systems = False
        while rest:
            o = rest.pop(0)
            if o == "--model" and rest and model is None:
                model = rest.pop(0)
            elif o == "--previous" and rest and previous is None:
                previous = rest.pop(0)
            elif o == "--systems" and not systems:
                systems = True
            else:
                raise Usage(f"--depth: unknown argument {o}")
        try:
            print_depth(prefix, model, previous, systems)
        except OSError as e:
            print(f"cc-lint: --depth: {e.filename or ''}: {e.strerror or e}", file=sys.stderr)
            sys.exit(2)
    if a == "--model-names":
        if len(argv) != 2:
            raise Usage("--model-names DIR")
        print_model_names(argv[1].rstrip("/"))
    if a == "--model-decls":
        if len(argv) != 2:
            raise Usage("--model-decls DIR")
        print_model_decls(argv[1].rstrip("/"))
    if a == "--audit":
        rest = argv[1:]
        if not rest:
            raise Usage("--audit PREFIX [--model DIR --actors IDS [--previous DIR | --rebuilt]]")
        prefix, rest = rest[0], rest[1:]
        model = actors = previous = None
        rebuilt = False
        while rest:
            o = rest.pop(0)
            if o == "--model" and rest:
                model = rest.pop(0).rstrip("/")
            elif o == "--actors" and rest:
                actors = rest.pop(0)
            elif o == "--previous" and rest:
                previous = rest.pop(0).rstrip("/")
            elif o == "--rebuilt":
                rebuilt = True
            else:
                raise Usage(f"--audit: unknown argument {o}")
        if (model is None) != (actors is None) or (previous and rebuilt) or \
                (model is None and (previous or rebuilt)):
            raise Usage("--audit PREFIX [--model DIR --actors IDS [--previous DIR | --rebuilt]]")
        if actors is not None:
            ids = actors.split()
            if len(ids) != 2 or len(set(ids)) != 2 or \
                    sum(bool(re.fullmatch(r"model-author-\d+", a)) for a in ids) != 1 or \
                    sum(bool(re.fullmatch(r"model-auditor-\d+", a)) for a in ids) != 1:
                raise Usage("--actors 'model-author-<n> model-auditor-<n>': exactly one id of each role")
        if F3 is not None: F3.audit(F3_API, prefix)
        print_audit(prefix, model, actors, previous, rebuilt)
    phase = None
    if a == "--phase":
        if len(argv) != 3 or argv[1] not in ("R", "E"):
            raise Usage("--phase R|E DIR")
        phase, argv = argv[1], argv[2:]
    if len(argv) != 1 or argv[0].startswith("--"):
        raise Usage(f"unknown mode {argv[0]}")
    if not os.path.isdir(argv[0]):
        die(f"{argv[0]}/ is not a directory")
    lint_eval(argv[0], phase)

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
CAP_RESIDUAL = F3.cap_residual(F3_API, CAP_RESIDUAL) if F3 is not None else CAP_RESIDUAL
try:
    main(sys.argv[1:])
except Usage as e:
    die(f"usage: {e}")
PYLINT
