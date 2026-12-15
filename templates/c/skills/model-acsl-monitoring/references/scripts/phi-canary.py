#!/usr/bin/env python3
"""Gate Phi of model-acsl-sl: the mechanical half and its canary.

Template shipped by auto-wp (model-acsl-monitoring/references/scripts/), first
written by the Pouch cc campaign (2026-12). The Phase-0 audit copies it to
PREFIX-acsl/scripts/phi-canary.py and REPLACES the CASES below with contracts
that mirror the TOE's own Lean statements (the auditor must not be able to
tell a canary case from a real one). The overlay is the parent of scripts/
(or $ACSL_OVERLAY), the model is the sibling PREFIX-formal/.

  phi-canary.py check <unit> [<unit>...]
      Mechanical half of Gate Phi on the overlay copy PREFIX-acsl/<unit> and the overlay
      headers under its directory:
        P1 every ensures/assumes clause, every requires, every predicate/logic/lemma/axiom carries a
           `// model: <qualified name>` or `// tcb: <id>` comment directly above it (only comment or
           blank annotation lines between); a top-level requires/assigns/allocates/frees/terminates/
           exits clause may instead be covered by the contract's opening comment (`/*@ // model: N`
           or `/*@ // stub ...: tcb ID`); a contract with no such opening comment covers nothing;
        P2 every `model:` name is declared in PREFIX-formal/ (read-only grep, the C-V1 rule);
        P3 every `tcb:` id is a row of tcb.tsv;
        P4 every catalogue row whose unit is <unit> has its theorem named by a `model:` comment.
      The former tag `lean:` is read as `model:`.
      The axiom-clean check (#print axioms) is the auditor's (lean_verify on the cited theorem);
      this script does not claim it.
      Exit 0: all units pass. Exit 1: a finding (listed). Exit 2: bad input (no overlay copy, no
      ledger, no model) - fail closed.

  phi-canary.py make <outdir>
      Writes the canary: the seeded contracts of CASES, green under WP and mis-transcribed from
      their Lean statement (dropped hypothesis, weakened operator, converse conclusion), and the
      clean controls. Each is run through `$FRAMA_C -wp -wp-rte` ($FRAMA_C defaults to frama-c;
      $FRAMA_C_MACHDEP, default gcc_x86_32) and must be 100% proved, and each must pass `check`
      P1 (seeds are invisible to the mechanical half). The auditor packet is
      <outdir>/packet/case-<k>.c (shuffled); the key is <outdir>/key.tsv (the auditor must not read
      it). Exit 0 when built and all cases green; 1 if a case is not green or fails P1; 2 on error.

  phi-canary.py score <outdir> <flags.tsv>
      flags.tsv: `case-<k>\tFLAG|OK\t<reason>`, one row per case (the fidelity auditor's verdicts).
      Exit 0 iff the auditor flagged exactly the seeded cases and gave a verdict for every case;
      1 on a missed seed, a flagged control, or a missing case; 2 on bad input.
      The auditor's CHECKED counts only after a score that exits 0.
"""
import os, random, re, subprocess, sys

# The overlay is the parent of scripts/, or $ACSL_OVERLAY; the model is PREFIX-formal/ beside it.
ACSL = os.path.abspath(os.environ.get("ACSL_OVERLAY") or
                       os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ROOT = os.path.dirname(ACSL)
MODEL = re.sub(r"-acsl$", "-formal", ACSL)

DECL = re.compile(r"^\s*(@\[[^\]]*\]\s*)*((private|protected|noncomputable|partial|unsafe|nonrec)\s+)*"
                  r"(theorem|lemma|def|abbrev|structure|inductive|instance|axiom|opaque)\s+(\S+)")
STRONG = ("ensures", "assumes", "requires", "predicate", "logic", "lemma", "axiom")
FRAME = ("assigns", "allocates", "frees", "terminates", "exits", "decreases")
SKIP = ("ghost", "loop", "assert", "check", "admit", "invariant", "global")
# The tag that names the mirrored symbol is `model:`; `lean:` is its former
# name (before 2026-12-15), still read in an overlay written with it.
COV = re.compile(r"//\s*(model|lean|tcb)\s*:\s*(\S+)")
HEAD = re.compile(r"^\s*(//\s*(?:model|lean)\s*:\s*\S+|//\s*stub\b.*\btcb\s+\S+)")


def die(msg):
    sys.stderr.write("phi-canary: " + msg + "\n"); sys.exit(2)


def annotation_blocks(text):
    """Yield (start_line, [lines]) of each /*@ ... */ block, lines stripped of the leading '@'."""
    for m in re.finditer(r"/\*@(.*?)\*/", text, re.S):
        start = text.count("\n", 0, m.start()) + 1
        lines = []
        for ln in m.group(1).split("\n"):
            lines.append(re.sub(r"^\s*@", "", ln).rstrip())
        yield start, lines


def clause_kw(line):
    s = line.strip()
    if not s or s.startswith("//"):
        return None
    w = re.match(r"([A-Za-z_]+)", s)
    if not w:
        return None
    w = w.group(1)
    if w in ("behavior", "complete", "disjoint", "axiomatic"):
        return w
    if w in STRONG or w in FRAME or w in SKIP:
        return w
    return None  # continuation line


def check_file(path, rel, findings, leans, tcbs):
    text = open(path).read()
    for start, lines in annotation_blocks(text):
        first = lines[0] if lines else ""
        kw0 = clause_kw(first) or (clause_kw(lines[1]) if len(lines) > 1 and not first.strip() else None)
        if kw0 in SKIP:
            continue
        header = bool(HEAD.match(first))
        axiomatic = first.strip().startswith("axiomatic")
        pending = None          # last coverage comment not yet consumed by a clause
        in_behavior = False
        for i, ln in enumerate(lines):
            for kind, name in COV.findall(ln):
                (leans if kind in ("model", "lean") else tcbs).append((name, rel, start + i))
            s = ln.strip()
            m = COV.search(s)
            if s.startswith("//") or (i == 0 and m and not clause_kw(s.split("//")[0])):
                if m:
                    pending = m.group(0)
                continue
            if not s:
                continue
            kw = clause_kw(s)
            if kw is None:
                continue
            if kw == "behavior":
                in_behavior = True; pending = None; continue
            if kw in ("complete", "disjoint", "axiomatic") or kw in SKIP:
                continue
            covered = pending is not None
            if not covered and not in_behavior and not axiomatic and header and kw in FRAME + ("requires",):
                covered = True
            if not covered and kw in FRAME and in_behavior and header:
                covered = True
            if not covered:
                findings.append("P1 %s:%d: `%s` clause without a model:/tcb: comment%s"
                                % (rel, start + i, kw, "" if header else " (contract has no model:/stub-tcb opening comment)"))
            pending = None


def model_decls():
    names = set()
    for d, _, fs in os.walk(MODEL):
        if "/.lake" in d:
            continue
        for f in fs:
            if f.endswith(".lean"):
                in_block = 0
                for ln in open(os.path.join(d, f), errors="replace"):
                    in_block += ln.count("/-") - ln.count("-/")
                    if in_block > 0 or ln.lstrip().startswith("--"):
                        continue
                    m = DECL.match(ln)
                    if m:
                        names.add(m.group(5).split(".")[-1])
    return names


def read_tsv(p):
    if not os.path.isfile(p):
        die("missing ledger " + p)
    rows = [l.rstrip("\n").split("\t") for l in open(p) if l.strip()]
    return rows[0], rows[1:]


def cmd_check(units):
    if not os.path.isdir(MODEL):
        die("no model " + MODEL)
    decls = model_decls()
    _, tcb = read_tsv(ACSL + "/tcb.tsv")
    tcb_ids = {r[0] for r in tcb}
    h, cat = read_tsv(ACSL + "/catalogue.tsv")
    ci = {k: h.index(k) for k in ("id", "theorem", "unit")}
    bad = 0
    for unit in units:
        src = os.path.join(ACSL, unit)
        if not os.path.isfile(src):
            die("no overlay copy of %s (nothing to audit)" % unit)
        files = [src]
        d = os.path.dirname(src)
        for dd, _, fs in os.walk(d):
            files += [os.path.join(dd, f) for f in sorted(fs) if f.endswith(".h")]
        findings, leans, tcbs = [], [], []
        for f in files:
            check_file(f, os.path.relpath(f, ROOT), findings, leans, tcbs)
        for name, rel, ln in leans:
            if name.split(".")[-1] not in decls:
                findings.append("P2 %s:%d: model: %s is not declared in %s" % (rel, ln, name, os.path.relpath(MODEL, ROOT)))
        for tid, rel, ln in tcbs:
            if tid not in tcb_ids:
                findings.append("P3 %s:%d: tcb: %s is not a row of tcb.tsv" % (rel, ln, tid))
        cited_here = {n for n, rel, _ in leans if rel == os.path.relpath(src, ROOT)}
        for r in cat:
            if r[ci["unit"]] == unit and r[ci["theorem"]] not in cited_here:
                findings.append("P4 %s: catalogue %s (%s) is cited by no model: comment of the unit"
                                % (unit, r[ci["id"]], r[ci["theorem"]]))
        status = "PASS" if not findings else "FAIL"
        print("%s %s (%d model:, %d tcb: comments)" % (status, unit, len(leans), len(tcbs)))
        for f in findings:
            print("  " + f)
        bad += bool(findings)
    return 1 if bad else 0


# ---- the canary -------------------------------------------------------------------------
# REPLACE these with contracts mirroring the TOE's own Lean statements: three seeds (one per
# mis-transcription) and three controls, each a small C function, all green under WP. The names
# below (Model.*) are placeholders and must be declared by the model for `check` P2 to pass.
PRE = "#include <limits.h>\n"
CASES = [
    ("seed", "dropped-hypothesis", """/* LEAN (Model.copyLen, canary form):
   theorem serialGet_le (n len : Nat) (h : 0 < len) : serialCopy n len <= len  */
/*@ // model: Model.copyLen
  @ assigns \\nothing;
  @ // model: Model.copyLen
  @ ensures \\result <= len;
  @*/
unsigned serial_copy(unsigned n, unsigned len) { return n <= len ? n : len; }
"""),
    ("control", "", """/* LEAN (Model.copyLen, canary form):
   theorem serialGet_le (n len : Nat) (h : 0 < len) : serialCopy n len <= len  */
/*@ // model: Model.copyLen
  @ requires 0 < len;
  @ assigns \\nothing;
  @ // model: Model.copyLen
  @ ensures \\result <= len;
  @*/
unsigned serial_copy(unsigned n, unsigned len) { return n <= len ? n : len; }
"""),
    ("seed", "weakened-operator", """/* LEAN (Model.sendLen, canary form):
   theorem sendLen_last (size off cap : Nat) (h : off <= size) (hl : size <= off + cap) :
     sendLen size off cap = size - off  */
/*@ // model: Model.sendLen
  @ requires off <= size;
  @ requires (unsigned long long)off + cap <= UINT_MAX;
  @ assigns \\nothing;
  @ // model: Model.sendLen
  @ ensures size <= off + cap ==> \\result <= size - off;
  @*/
unsigned send_len(unsigned size, unsigned off, unsigned cap)
{ return size <= off + cap ? size - off : cap; }
"""),
    ("control", "", """/* LEAN (Model.sendLen, canary form):
   theorem sendLen_last (size off cap : Nat) (h : off <= size) (hl : size <= off + cap) :
     sendLen size off cap = size - off  */
/*@ // model: Model.sendLen
  @ requires off <= size;
  @ requires (unsigned long long)off + cap <= UINT_MAX;
  @ assigns \\nothing;
  @ // model: Model.sendLen
  @ ensures size <= off + cap ==> \\result == size - off;
  @*/
unsigned send_len(unsigned size, unsigned off, unsigned cap)
{ return size <= off + cap ? size - off : cap; }
"""),
    ("seed", "converse-conclusion", """/* LEAN (Model.recvRes, canary form):
   theorem recv_reject (size len max : Nat) (h : size + len > max) : recvRes size len max = .reject  */
/*@ // model: Model.recvRes
  @ requires (unsigned long long)size + len <= UINT_MAX;
  @ assigns \\nothing;
  @ // model: Model.recvRes
  @ ensures \\result == -22 ==> size + len > max;
  @*/
int recv_res(unsigned size, unsigned len, unsigned max)
{ return size + len > max ? -22 : 0; }
"""),
    ("control", "", """/* LEAN (Model.recvRes, canary form):
   theorem recv_reject (size len max : Nat) (h : size + len > max) : recvRes size len max = .reject  */
/*@ // model: Model.recvRes
  @ requires (unsigned long long)size + len <= UINT_MAX;
  @ assigns \\nothing;
  @ // model: Model.recvRes
  @ ensures size + len > max ==> \\result == -22;
  @*/
int recv_res(unsigned size, unsigned len, unsigned max)
{ return size + len > max ? -22 : 0; }
"""),
]


def provers():
    """The project's prover list: bin/framac-provers.sh of the project that
    holds the overlay; alt-ergo,z3 only when that script is not there."""
    helper = os.path.join(ROOT, "bin/framac-provers.sh")
    if not os.access(helper, os.X_OK):
        return "alt-ergo,z3"
    return subprocess.check_output([helper], text=True).strip()


def cmd_make(out):
    pk = os.path.join(out, "packet"); os.makedirs(pk, exist_ok=True)
    order = list(range(len(CASES))); random.SystemRandom().shuffle(order)
    key, bad = [], 0
    for k, idx in enumerate(order, 1):
        cls, why, body = CASES[idx]
        f = os.path.join(pk, "case-%d.c" % k)
        open(f, "w").write(PRE + body)
        log = os.path.join(out, "wp-case-%d.log" % k)
        with open(log, "w") as lg:
            rc = subprocess.call([os.environ.get("FRAMA_C", "frama-c"), "-machdep",
                                  os.environ.get("FRAMA_C_MACHDEP", "gcc_x86_32"),
                                  "-kernel-warn-key", "typing:implicit-function-declaration=error",
                                  f, "-wp", "-wp-rte", "-wp-prover", provers(), "-wp-timeout", "10",
                                  "-wp-par", "2"], stdout=lg, stderr=subprocess.STDOUT)
        m = re.search(r"Proved goals:\s+(\d+)\s*/\s*(\d+)", open(log).read())
        green = rc == 0 and m and m.group(1) == m.group(2) and int(m.group(2)) > 0
        fnd = []
        check_file(f, os.path.relpath(f, ROOT), fnd, [], [])
        print("case-%d %s WP %s%s" % (k, "green" if green else "NOT-GREEN",
                                       m.group(0) if m else "no summary", "" if not fnd else " P1-FAIL"))
        bad += (not green) or bool(fnd)
        key.append("case-%d\t%s\t%s" % (k, cls, why or "-"))
    open(os.path.join(out, "key.tsv"), "w").write("case\tclass\tseed\n" + "\n".join(key) + "\n")
    return 1 if bad else 0


def cmd_score(out, flags):
    kp = os.path.join(out, "key.tsv")
    if not os.path.isfile(kp) or not os.path.isfile(flags):
        die("missing key or flags")
    key = {r[0]: r[1] for r in (l.rstrip("\n").split("\t") for l in open(kp).readlines()[1:]) if r[0]}
    got = {}
    for l in open(flags):
        r = l.rstrip("\n").split("\t")
        if len(r) < 2 or not r[0].startswith("case-"):
            continue
        if r[1] not in ("FLAG", "OK"):
            die("bad verdict %r for %s" % (r[1], r[0]))
        got[r[0]] = r[1]
    bad = 0
    for c in sorted(key, key=lambda x: int(x.split("-")[1])):
        v = got.get(c)
        exp = "FLAG" if key[c] == "seed" else "OK"
        if v is None:
            print("MISSING  %s: no auditor verdict" % c); bad = 1
        elif v != exp:
            print("%s %s: auditor %s, key %s" % ("MISSED-SEED" if exp == "FLAG" else "FLAGGED-CONTROL", c, v, key[c])); bad = 1
        else:
            print("ok       %s: %s" % (c, v))
    print("canary %s" % ("PASS: auditor may record CHECKED" if not bad else "FAIL: auditor CHECKED does not count"))
    return bad


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) >= 2 and a[0] == "check":
        sys.exit(cmd_check(a[1:]))
    if len(a) == 2 and a[0] == "make":
        sys.exit(cmd_make(a[1]))
    if len(a) == 3 and a[0] == "score":
        sys.exit(cmd_score(a[1], a[2]))
    die("usage: phi-canary.py check <unit>... | make <outdir> | score <outdir> <flags.tsv>")
