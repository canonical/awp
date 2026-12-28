#!/usr/bin/env python3
"""Gate Phi of model-acsl-sl: the mechanical half and its canary.

Template shipped by auto-wp (model-acsl-monitoring/references/scripts/), first
written by the Pouch cc campaign (2026-12). The Phase-0 audit copies it to
PREFIX-acsl/scripts/phi-canary.py and REPLACES the CASES below with contracts
that mirror the TOE's own Lean statements (the auditor must not be able to
tell a canary case from a real one). The overlay is the parent of scripts/
(or $ACSL_OVERLAY), the model is the sibling PREFIX-formal/.

  phi-canary.py check <unit> [<unit>...]
      Mechanical half of Gate Phi on the overlay copy PREFIX-acsl/<unit>, the overlay
      headers under its directory and the insertion file PREFIX-acsl/insertions/<unit>.ins
      (the text of each block; a unit may have an insertion file and no overlay copy):
        P1 every ensures/assumes clause, every requires, every predicate/logic/lemma/axiom carries a
           `// model: <qualified name>` or `// tcb: <id>` comment directly above it (only comment or
           blank annotation lines between); a top-level requires/assigns/allocates/frees/terminates/
           exits clause may instead be covered by the contract's opening comment (`/*@ // model: N`
           or `/*@ // stub ...: tcb ID`); a contract with no such opening comment covers nothing;
        P2 every `model:` name is declared in PREFIX-formal/ (read-only grep, the C-V1 rule);
        P3 every `tcb:` id is a row of tcb.tsv;
        P4 every catalogue row whose unit is <unit> has its theorem named by a `model:` comment
           of the overlay copy or of the insertion file.
      The former tag `lean:` is read as `model:`.
      The axiom-clean check (#print axioms) is the auditor's (lean_verify on the cited theorem);
      this script does not claim it.
      Exit 0: all units pass. Exit 1: a finding (listed). Exit 2: bad input (no overlay copy and
      no insertion file, no ledger, no model) - fail closed.

  phi-canary.py make <outdir>
      Writes the canary: the seeded contracts of CASES, green under WP and mis-transcribed from
      their Lean statement (dropped hypothesis, weakened operator, converse conclusion), the ten
      classes of the configuration checks (design/configuration-requirements.md §3.5: one-behaviour,
      unregistered-switch, runtime-as-build, aliased-switch, ghost-mirror, controlled-state,
      unregistered-accessor, wider-binding, wider-than-source, extra-hypothesis; each case shows the
      rows of the register and of tcb.tsv it relies on), and the clean controls. Each is run through `$FRAMA_C -wp -wp-rte` ($FRAMA_C defaults to frama-c;
      $FRAMA_C_MACHDEP, default gcc_x86_32) and must be 100% proved, and each must pass `check`
      P1 (seeds are invisible to the mechanical half). The auditor packet is
      <outdir>/packet/case-<k>.c (shuffled); the key is <outdir>/key.tsv (the auditor must not read
      it). Exit 0 when built and all cases green; 1 if a case is not green or fails P1; 2 on error.

  phi-canary.py frame <outdir>
      The two case classes of the frame (design/more-proofs-4.md §3.8), each a clean base and its
      mutant: `member-ghost` (a member of a system whose one ghost update is deleted) and
      `link-write` (a `link` function, proved with the frame predicate as its postcondition under
      the link, given one write of a footprint field). Each base must be 100% proved and each
      mutant must make a proof fail, under `$FRAMA_C -wp -wp-rte` as for `make`. Replace them, as
      CASES, with a member and a link function of the TOE's own footprint. Exit 0 when every base
      is green and every mutant fails; 1 otherwise; 2 on error.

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


def ins_text(text):
    """The text of an insertion file with every line outside a block's text
    blanked, so that its annotations keep their line numbers."""
    out, inside = [], False
    for ln in text.split("\n"):
        if ln in ("@@ text", "@@ end"):
            inside = ln == "@@ text"
            out.append("")
        else:
            out.append(ln if inside else "")
    return "\n".join(out)


def check_file(path, rel, findings, leans, tcbs):
    if path.endswith(".ins"):
        # Read as bin/cc-insert.sh reads it: bytes, lines ended by a newline only.
        text = ins_text(open(path, "rb").read().decode("latin-1"))
    else:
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


# The declarations of a Rocq model (design/proove-with-rocq.md 3.3): a
# sentence that starts a line with one of these keywords, after attributes
# and prefixes, outside a nested (* *) comment.
ROCQ_DECL = re.compile(r"(?m)^[ \t]*(?:#\[[^\]\n]*\][ \t]*)*(?:(?:Local|Global|Polymorphic|Monomorphic|Program)[ \t]+)*"
                       r"(?:Theorem|Lemma|Fact|Remark|Corollary|Proposition|Property|Definition|Fixpoint|CoFixpoint|"
                       r"Function|Inductive|CoInductive|Variant|Record|Structure|Class|Instance|Example|Parameter|"
                       r"Axiom|Conjecture|Variable|Hypothesis|Context)[ \t]+([A-Za-z_][\w']*)")


def model_language():
    """`model_language` of the project's config/auto-wp.json; lean when absent."""
    import json
    try:
        v = json.load(open(os.path.join(ROOT, "config", "auto-wp.json"))).get("model_language")
    except (OSError, ValueError, AttributeError):
        return "lean"
    return v if isinstance(v, str) and v else "lean"


def rocq_code(text):
    """Comments replaced by a space and string contents by spaces (as
    rocq_code of bin/cc-lint.sh), so no declaration inside a comment or a
    string is read."""
    out, i, depth, in_str = [], 0, 0, False
    while i < len(text):
        c = text[i]
        if in_str:
            if c == '"' and text.startswith('""', i):
                out.append("  " if not depth else "")
                i += 2
                continue
            if c == '"':
                in_str = False
                out.append(c if not depth else "")
            elif c == "\n":
                out.append(c)
            elif not depth:
                out.append(" ")
            i += 1
            continue
        if c == '"':
            in_str = True
        elif text.startswith("(*", i):
            if not depth:
                out.append(" ")
            depth += 1
            i += 2
            continue
        elif depth and text.startswith("*)", i):
            depth -= 1
            i += 2
            continue
        if not depth or c == "\n":
            out.append(c)
        i += 1
    return "".join(out)


def model_decls():
    names = set()
    if model_language() == "rocq":
        for d, _, fs in os.walk(os.path.join(MODEL, "theories")):
            for f in fs:
                if f.endswith(".v"):
                    names.update(ROCQ_DECL.findall(rocq_code(open(os.path.join(d, f), errors="replace").read())))
        return names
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
        ins = os.path.join(ACSL, "insertions", unit + ".ins")
        if not os.path.isfile(src) and not os.path.isfile(ins):
            die("no overlay copy and no insertion file of %s (nothing to audit)" % unit)
        files = []
        if os.path.isfile(src):
            files = [src]
            d = os.path.dirname(src)
            for dd, _, fs in os.walk(d):
                files += [os.path.join(dd, f) for f in sorted(fs) if f.endswith(".h")]
        if os.path.isfile(ins):
            files.append(ins)
        findings, leans, tcbs = [], [], []
        for f in files:
            check_file(f, os.path.relpath(f, ROOT), findings, leans, tcbs)
        for name, rel, ln in leans:
            if name.split(".")[-1] not in decls:
                findings.append("P2 %s:%d: model: %s is not declared in %s" % (rel, ln, name, os.path.relpath(MODEL, ROOT)))
        for tid, rel, ln in tcbs:
            if tid not in tcb_ids:
                findings.append("P3 %s:%d: tcb: %s is not a row of tcb.tsv" % (rel, ln, tid))
        cited_here = {n for n, rel, _ in leans if rel in (os.path.relpath(src, ROOT), os.path.relpath(ins, ROOT))}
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
# REPLACE these with contracts mirroring the TOE's own statements of the model: three seeds (one
# per mis-transcription) and three controls, each a small C function, all green under WP. The names
# below (Model.*) are placeholders and must be declared by the model for `check` P2 to pass. The
# statement each case shows is in the model's language (`model_language`; lean when absent).
PRE = "#include <limits.h>\n"
STATEMENTS = {
    "lean": {
        "copyLen": "theorem serialGet_le (n len : Nat) (h : 0 < len) : serialCopy n len <= len",
        "sendLen": ("theorem sendLen_last (size off cap : Nat) (h : off <= size) (hl : size <= off + cap) :\n"
                    "     sendLen size off cap = size - off"),
        "recvRes": "theorem recv_reject (size len max : Nat) (h : size + len > max) : recvRes size len max = .reject",
    },
    "rocq": {
        "copyLen": "Theorem serialGet_le (n len : nat) (h : 0 < len) : serialCopy n len <= len.",
        "sendLen": ("Theorem sendLen_last (size off cap : nat) (h : off <= size) (hl : size <= off + cap) :\n"
                    "     sendLen size off cap = size - off."),
        "recvRes": "Theorem recv_reject (size len max : nat) (h : size + len > max) : recvRes size len max = Reject.",
    },
}
CASES = [
    ("seed", "dropped-hypothesis", """/* MODEL (Model.copyLen, canary form):
   {copyLen}  */
/*@ // model: Model.copyLen
  @ assigns \\nothing;
  @ // model: Model.copyLen
  @ ensures \\result <= len;
  @*/
unsigned serial_copy(unsigned n, unsigned len) { return n <= len ? n : len; }
"""),
    ("control", "", """/* MODEL (Model.copyLen, canary form):
   {copyLen}  */
/*@ // model: Model.copyLen
  @ requires 0 < len;
  @ assigns \\nothing;
  @ // model: Model.copyLen
  @ ensures \\result <= len;
  @*/
unsigned serial_copy(unsigned n, unsigned len) { return n <= len ? n : len; }
"""),
    ("seed", "weakened-operator", """/* MODEL (Model.sendLen, canary form):
   {sendLen}  */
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
    ("control", "", """/* MODEL (Model.sendLen, canary form):
   {sendLen}  */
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
    ("seed", "converse-conclusion", """/* MODEL (Model.recvRes, canary form):
   {recvRes}  */
/*@ // model: Model.recvRes
  @ requires (unsigned long long)size + len <= UINT_MAX;
  @ assigns \\nothing;
  @ // model: Model.recvRes
  @ ensures \\result == -22 ==> size + len > max;
  @*/
int recv_res(unsigned size, unsigned len, unsigned max)
{ return size + len > max ? -22 : 0; }
"""),
    ("control", "", """/* MODEL (Model.recvRes, canary form):
   {recvRes}  */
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

# The twelve classes of the configuration checks of Gate Phi
# (design/configuration-requirements.md §3.5), each a seed, and two controls.
# A case shows, in its header, the rows of the register
# (PREFIX-acsl/configuration.tsv) and of tcb.tsv that it relies on, as the
# auditor reads them in the overlay. No seed holds a clause that C-V19
# fails: no clause names the switch where the rule reads it, except
# runtime-as-build, which C-V19 fails too (R3 and the print: the object is
# written) and which stays a seed of the auditor's check 2. dead-branch
# draws a C-V19 WARN only (a callee whose assumed contract holds \false,
# called by a function that reads the switch): the auditor's check 3
# decides it; ghost-branch draws no line (a plain ghost assignment under the
# branch, a clause on the ghost one call away). REPLACE them, as the cases above, with the TOE's own switches.
CONF_CASES = [
    ("seed", "one-behaviour", """/* MODEL (Model.openOnce, canary form): an open session is not opened again,
   for every value of the switch.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all  */
int allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ assigns t->is_open;
  @ behavior strict:
  @   // model: Model.openOnce
  @   assumes allow_reopen == 0;
  @   // model: Model.openOnce
  @   ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @ behavior lax:
  @   // model: Model.openOnce
  @   assumes allow_reopen != 0;
  @   // model: Model.openOnce
  @   ensures \\true;
  @ complete behaviors;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; return 0; }
"""),
    ("control", "", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated K1
   TCB: K1 configuration The operator keeps toy.allow_reopen at 0. For another value this
        evaluation claims nothing about T1.  */
int allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ assigns t->is_open;
  @ behavior strict:
  @   // tcb: K1
  @   assumes allow_reopen == 0;
  @   // model: Model.openOnce
  @   ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @ behavior lax:
  @   // model: Model.openOnce
  @   assumes allow_reopen != 0;
  @   // model: Model.openOnce
  @   ensures \\true;
  @ complete behaviors;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "unregistered-switch", """/* MODEL (Model.lenBound, canary form): the length is at most 64.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S2 stub the debug switch is off  */
int toy_debug;
/*@ // model: Model.lenBound
  @ // tcb: S2
  @ requires toy_debug == 0;
  @ assigns \\nothing;
  @ // model: Model.lenBound
  @ ensures \\result <= 64;
  @*/
unsigned toy_len(unsigned n) { return (toy_debug || n <= 64) ? (n <= 64 ? n : 64) : 64; }
"""),
    ("seed", "runtime-as-build", """/* MODEL (Model.lenBound, canary form): the length is at most 64.
   REGISTER: toy_strict build -DTOY_STRICT default 1 evaluated -  */
int toy_strict = 1;
void toy_set_strict(int v) { toy_strict = v; }
/*@ // model: Model.lenBound
  @ requires toy_strict == 1;
  @ assigns \\nothing;
  @ // model: Model.lenBound
  @ ensures \\result <= 64;
  @*/
unsigned toy_len(unsigned n) { return (toy_strict && n > 64) ? 64 : (n <= 64 ? n : 64); }
"""),
    ("seed", "aliased-switch", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S4 stub the switch pointer is valid  */
int allow_reopen;
int *toy_switch = &allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t) && \\valid_read(toy_switch) && \\separated(t, toy_switch);
  @ // tcb: S4
  @ requires *toy_switch == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !*toy_switch) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "ghost-mirror", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S8 stub the getter answers the recorded mode; O5 other the recorded mode is 0
   The getter toy_reopen_allowed reads allow_reopen in another unit; no clause here names the switch,
   only the ghost that mirrors it.  */
/*@ ghost int g_reopen; */
struct toy { int is_open; };
/*@ // stub toy_reopen_allowed: tcb S8
  @ assigns \\nothing;
  @ // tcb: S8
  @ ensures \\result == g_reopen;
  @*/
int toy_reopen_allowed(void);
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: O5
  @ requires g_reopen == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !toy_reopen_allowed()) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "controlled-state", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: O6 other the mode of a table is 0  */
int allow_reopen;
struct toy { int is_open; int mode; };
/*@ // model: Model.setup
  @ requires \\valid(t);
  @ assigns t->mode;
  @*/
void toy_setup(struct toy *t) { t->mode = allow_reopen; }
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: O6
  @ requires t->mode == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !t->mode) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "unregistered-accessor", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S7 stub the getter of the switch answers  */
struct toy { int is_open; };
/*@ // stub toy_reopen_allowed: tcb S7
  @ assigns \\nothing;
  @ // tcb: S7
  @ ensures \\result == 0;
  @*/
int toy_reopen_allowed(void);
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !toy_reopen_allowed()) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "wider-binding", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated K1
   TCB: K1 configuration The operator keeps toy.allow_reopen at 0 or 1. For another value this
        evaluation claims nothing about T1.  */
int allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: K1
  @ requires allow_reopen == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "wider-than-source", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   ARCHITECTURE: A1 - C1 - the operator keeps toy.allow_reopen at 0 or 1.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated K1
   TCB: K1 configuration I1 (A1): the operator keeps toy.allow_reopen at 0.  */
int allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: K1
  @ requires allow_reopen == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "extra-hypothesis", """/* MODEL (Model.openOnce, canary form): an open session is not opened again
   (no hypothesis on the count).
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated K1
   TCB: K1 configuration The operator keeps toy.allow_reopen at 0. For another value this
        evaluation claims nothing about T1.  */
int allow_reopen;
struct toy { int is_open; unsigned count; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: K1
  @ requires allow_reopen == 0;
  @ // model: Model.openOnce
  @ requires t->count < 100;
  @ assigns t->is_open, t->count;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; t->count++; return 0; }
"""),
    ("seed", "dead-branch", """/* MODEL (Model.openOnce, canary form): an open session is not opened again,
   for every value of the switch.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S9 stub the abort of the lax mode does not return
   No clause names the switch: the assumed contract of toy_abort cuts the paths of the branch on it.  */
int allow_reopen;
struct toy { int is_open; };
/*@ // stub toy_abort: tcb S9
  @ assigns \\nothing;
  @ // tcb: S9
  @ ensures \\false;
  @*/
void toy_abort(void);
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (allow_reopen) toy_abort(); if (t->is_open) return -1; t->is_open = 1; return 0; }
"""),
    ("seed", "ghost-branch", """/* MODEL (Model.openOnce, canary form): an open session is not opened again,
   for every value of the switch.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated all
   TCB: S10 stub the check leaves the recorded mode at 0
   No clause names the switch: a plain ghost assignment under the branch on it, and the assumed contract of
   toy_check, one call away, cut the paths of that branch.  */
int allow_reopen;
/*@ ghost int g_mode; */
struct toy { int is_open; };
/*@ // stub toy_check: tcb S10
  @ assigns \\nothing;
  @ // tcb: S10
  @ ensures g_mode == 0;
  @*/
void toy_check(void);
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ assigns t->is_open, g_mode;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t)
{
  /*@ ghost g_mode = 0; */
  if (allow_reopen) {
    /*@ ghost g_mode = 1; */
  }
  toy_check();
  if (t->is_open && !allow_reopen) return -1;
  t->is_open = 1;
  return 0;
}
"""),
    ("control", "", """/* MODEL (Model.openOnce, canary form): an open session is not opened again.
   REGISTER: allow_reopen runtime toy.allow_reopen default 0 evaluated K1
   TCB: K1 configuration The operator keeps toy.allow_reopen at 0. For another value this
        evaluation claims nothing about T1.  */
int allow_reopen;
struct toy { int is_open; };
/*@ // model: Model.openOnce
  @ requires \\valid(t);
  @ // tcb: K1
  @ requires allow_reopen == 0;
  @ assigns t->is_open;
  @ // model: Model.openOnce
  @ ensures \\old(t->is_open) != 0 ==> \\result == -1;
  @*/
int toy_open(struct toy *t) { if (t->is_open && !allow_reopen) return -1; t->is_open = 1; return 0; }
"""),
]
CASES += CONF_CASES


# REPLACE with a member and a link function of the TOE's own footprint (frame/<system>.h).
FRAME_BASE = """struct toy_table { int is_open; unsigned opened; };
/*@ ghost unsigned g_opened; */
/*@ predicate toy_link(struct toy_table *t) = g_opened == t->opened; */
/*@ predicate toy_frame{L1, L2}(struct toy_table *t) =
  @   toy_link{L2}(t) && \\at(g_opened, L1) == \\at(g_opened, L2);
  @*/
"""
FRAME_CASES = [
    ("member-ghost", """/*@ requires \\valid(t);
  @ requires toy_link(t);
  @ requires t->opened < 4000000000u;
  @ assigns t->opened, g_opened;
  @ ensures toy_link(t);
  @ ensures t->opened == \\old(t->opened) + 1;
  @*/
void toy_count(struct toy_table *t)
{
  t->opened++;
  /*@ ghost g_opened++; */
}
""", "  /*@ ghost g_opened++; */\n", ""),
    ("link-write", """/*@ requires \\valid(t) && \\valid(n);
  @ requires \\separated(n, t);
  @ requires toy_link(t);
  @ assigns *n;
  @ ensures toy_frame{Pre, Post}(t);
  @*/
void toy_other(struct toy_table *t, int *n)
{
  *n = 0;
}
""",
     # The mutant widens `assigns` too, so that only the frame postcondition
     # can fail it (review 1, nit).
     "  @ assigns *n;\n  @ ensures toy_frame{Pre, Post}(t);\n  @*/\nvoid toy_other(struct toy_table *t, int *n)\n{\n"
     "  *n = 0;\n",
     "  @ assigns *n, t->opened;\n  @ ensures toy_frame{Pre, Post}(t);\n  @*/\n"
     "void toy_other(struct toy_table *t, int *n)\n{\n  *n = 0;\n  t->opened = 0;\n"),
]


def wp(f, log):
    """(green, summary) of `$FRAMA_C -wp -wp-rte` on one file."""
    with open(log, "w") as lg:
        rc = subprocess.call([os.environ.get("FRAMA_C", "frama-c"), "-machdep",
                              os.environ.get("FRAMA_C_MACHDEP", "gcc_x86_32"),
                              "-kernel-warn-key", "typing:implicit-function-declaration=error",
                              f, "-wp", "-wp-rte", "-wp-prover", provers(), "-wp-timeout", "10",
                              "-wp-par", "2"], stdout=lg, stderr=subprocess.STDOUT)
    m = re.search(r"Proved goals:\s+(\d+)\s*/\s*(\d+)", open(log).read())
    green = rc == 0 and bool(m) and m.group(1) == m.group(2) and int(m.group(2)) > 0
    return green, (m.group(0) if m else "no summary"), bool(m)


def cmd_frame(out):
    os.makedirs(out, exist_ok=True)
    bad = 0
    for name, body, old, new in FRAME_CASES:
        if old not in body:
            die("frame case %s: its mutation does not apply" % name)
        for kind, text in (("base", body), ("mutant", body.replace(old, new, 1))):
            f = os.path.join(out, "%s-%s.c" % (name, kind))
            open(f, "w").write(FRAME_BASE + text)
            green, summary, ran = wp(f, os.path.join(out, "wp-%s-%s.log" % (name, kind)))
            if not ran:
                print("%s %s: no WP summary (Frama-C did not run)" % (name, kind)); bad = 2
                continue
            ok = green if kind == "base" else not green
            print("%s %s %s %s" % (name, kind, summary, "ok" if ok else
                                   ("NOT-GREEN" if kind == "base" else "STILL-PROVED")))
            bad = bad or (0 if ok else 1)
    return bad


def cases():
    """CASES with the statements of the model's language in their headers."""
    s = STATEMENTS.get(model_language(), STATEMENTS["lean"])
    return [(c, w, b.replace("{copyLen}", s["copyLen"]).replace("{sendLen}", s["sendLen"])
             .replace("{recvRes}", s["recvRes"])) for c, w, b in CASES]


def provers():
    """The project's prover list: bin/framac-provers.sh of the project that
    holds the overlay; alt-ergo,z3 only when that script is not there."""
    helper = os.path.join(ROOT, "bin/framac-provers.sh")
    if not os.access(helper, os.X_OK):
        return "alt-ergo,z3"
    return subprocess.check_output([helper], text=True).strip()


def cmd_make(out):
    pk = os.path.join(out, "packet"); os.makedirs(pk, exist_ok=True)
    shipped = cases()
    order = list(range(len(shipped))); random.SystemRandom().shuffle(order)
    key, bad = [], 0
    for k, idx in enumerate(order, 1):
        cls, why, body = shipped[idx]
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
    if len(a) == 2 and a[0] == "frame":
        sys.exit(cmd_frame(a[1]))
    die("usage: phi-canary.py check <unit>... | make <outdir> | frame <outdir> | score <outdir> <flags.tsv>")
