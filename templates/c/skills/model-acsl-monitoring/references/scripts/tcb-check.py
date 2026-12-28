#!/usr/bin/env python3
"""tcb-check.py [<overlay-dir>] : the trusted-base check of model-acsl-monitoring.

Template shipped by auto-wp (model-acsl-monitoring/references/scripts/), first
written by the Pouch cc campaign (2026-12); the Phase-0 audit copies it to
PREFIX-acsl/scripts/tcb-check.py.

Reads <overlay-dir>/tcb.tsv (default: the parent of scripts/) and every ACSL annotation of the overlay
sources <overlay-dir>/src/**/*.{c,h} and of the insertion files <overlay-dir>/insertions/**/*.ins
(the text of each block, read as an annotation of a body). Fails (exit 1) on:
  T0 a tcb.tsv row with a bad header, a wrong cell count, an empty/duplicate/spaced id, a `kind`
     outside idealization|stub|frame|concurrency|other|compiler|allocator|toolchain|binding|
     configuration (acceptance of the person-only kinds is bin/cc-lint.sh's C-V12), or a
     `reducibility` outside LOOP-DISCHARGEABLE|HARD|IRREDUCIBLE;
  T1 an ACSL `axiom` with no `// tcb: <id>` comment directly above it (comment lines only between);
  T2 an assumed clause of a stub contract (a contract on a prototype with no body: every `ensures`,
     `exits`, and `requires` of a stub that is not a pure memory precondition) with no
     `// tcb: <id>` comment directly above it - a `// stub ...: tcb <id>` opening comment covers
     only the stub's frame clauses (assigns/allocates/frees) and its requires;
  T3 a cited id (`tcb: <id>` or `stub ...: tcb <id>`) that is not a row of tcb.tsv;
  T4 a tcb.tsv row that names nothing in the overlay (its id is cited by no comment of the overlay).
Exit 0: no finding. Exit 2: the overlay or tcb.tsv is missing (fail closed)."""
import os, re, sys

OV = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else
                     os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ROOT = os.path.dirname(OV)
HEADER = ["id", "kind", "statement", "where_used", "reducibility"]
KINDS = {"idealization", "stub", "frame", "concurrency", "other", "compiler", "allocator", "toolchain", "binding",
         "configuration"}
RED = {"LOOP-DISCHARGEABLE", "HARD", "IRREDUCIBLE"}
CITE = re.compile(r"//\s*tcb\s*:\s*([^\s*]+)|//\s*stub\b[^\n]*?\btcb\s+([^\s*]+)")


def die(m):
    sys.stderr.write("tcb-check: " + m + "\n"); sys.exit(2)


tp = os.path.join(OV, "tcb.tsv")
if not os.path.isfile(tp) or not (os.path.isdir(os.path.join(OV, "src"))
                                  or os.path.isdir(os.path.join(OV, "insertions"))):
    die("missing %s or %s/src (or %s/insertions)" % (tp, OV, OV))
find = []
lines = open(tp).read().split("\n")
if lines and lines[-1] == "":
    lines.pop()
if not lines or lines[0].split("\t") != HEADER:
    find.append("T0 tcb.tsv: header is not %s" % "\\t".join(HEADER))
ids = {}
for n, l in enumerate(lines[1:], 2):
    c = l.split("\t")
    if len(c) != len(HEADER):
        find.append("T0 tcb.tsv:%d: %d cells, want %d" % (n, len(c), len(HEADER))); continue
    if not c[0] or " " in c[0] or c[0] in ids:
        find.append("T0 tcb.tsv:%d: id %r empty, spaced or duplicate" % (n, c[0]))
    if c[1] not in KINDS:
        find.append("T0 tcb.tsv:%d: %s has kind %r (not one of %s)" % (n, c[0], c[1], "|".join(sorted(KINDS))))
    if c[4] not in RED:
        find.append("T0 tcb.tsv:%d: %s has reducibility %r" % (n, c[0], c[4]))
    ids[c[0]] = n

cited = {}
files = sorted(os.path.join(d, f) for d, _, fs in os.walk(os.path.join(OV, "src")) for f in fs
               if f.endswith((".c", ".h")))
files += sorted(os.path.join(d, f) for d, _, fs in os.walk(os.path.join(OV, "insertions")) for f in fs
                if f.endswith(".ins"))


def ins_text(text):
    """The text of an insertion file with every line outside a block's text
    blanked: the annotations keep their line numbers, and none is a stub
    (an insertion is inside a body)."""
    out, inside = [], False
    for ln in text.split("\n"):
        if ln == "@@ text":
            inside = True
            out.append("")
        elif ln == "@@ end":
            inside = False
            out.append("")
        else:
            out.append(ln if inside else "")
    return "\n".join(out)


for f in files:
    rel = os.path.relpath(f, ROOT)
    if f.endswith(".ins"):
        # Read as bin/cc-insert.sh reads it: bytes, lines ended by a newline only.
        text = ins_text(open(f, "rb").read().decode("latin-1"))
    else:
        text = open(f).read()
    for m in re.finditer(r"/\*@(.*?)\*/", text, re.S):
        start = text.count("\n", 0, m.start()) + 1
        after = text[m.end():]
        stub = not f.endswith(".ins") and bool(re.match(r"\s*[A-Za-z_][^;{}]*\([^;{}]*\)\s*;", after))
        body = [re.sub(r"^\s*@", "", x) for x in m.group(1).split("\n")]
        head_ids = []
        pending = []
        for i, ln in enumerate(body):
            for a, b in CITE.findall(ln):
                cid = a or b
                cited.setdefault(cid, []).append("%s:%d" % (rel, start + i))
                if i == 0 and b:
                    head_ids.append(cid)
            s = ln.strip()
            if not s:
                continue
            if s.startswith("//"):
                pending += [a or b for a, b in CITE.findall(s)]
                continue
            kw = re.match(r"([A-Za-z_]+)", s)
            kw = kw.group(1) if kw else ""
            if re.search(r"\baxiom\b", s.split("//")[0]) and not pending:  # anywhere on the line
                find.append("T1 %s:%d: axiom without a tcb: id" % (rel, start + i))
            if stub and kw in ("ensures", "exits") and not pending:
                find.append("T2 %s:%d: assumed `%s` of a stub without a tcb: id" % (rel, start + i, kw))
            if stub and kw in ("requires", "assigns", "allocates", "frees") and not pending and not head_ids:
                find.append("T2 %s:%d: `%s` of a stub, no tcb: id and no stub tcb opening comment" % (rel, start + i, kw))
            if kw in ("requires", "ensures", "assumes", "assigns", "axiom", "exits", "allocates", "frees",
                      "predicate", "logic", "lemma", "behavior"):
                pending = []

for cid, where in sorted(cited.items()):
    if cid not in ids:
        find.append("T3 %s: tcb: %s is not a row of tcb.tsv" % (where[0], cid))
for rid, n in sorted(ids.items(), key=lambda x: x[1]):
    if rid not in cited:
        find.append("T4 tcb.tsv:%d: row %s names nothing in the overlay (no tcb: comment cites it)" % (n, rid))

print("%s tcb-check %s: %d rows, %d cited ids, %d files" % ("PASS" if not find else "FAIL",
      os.path.relpath(OV, ROOT), len(ids), len(cited), len(files)))
for x in find:
    print("  " + x)
sys.exit(1 if find else 0)
