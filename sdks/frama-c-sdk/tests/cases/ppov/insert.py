#!/usr/bin/env python3
"""insert.py Q R ANCHOR TEXTFILE [ANCHOR TEXTFILE ...]: the applier of
bin/cc-insert.sh reduced to what the SDK tests need. Each ANCHOR is a
string whose characters occur once in the code of Q, in order, with white
space allowed between any two (GCC's spacing of an expansion); the text of TEXTFILE is
inserted before it, then a newline and the line marker of the insertion
point (the last marker before it, its line plus the newlines between)."""
import re
import sys

q = open(sys.argv[1], encoding="latin-1").read()
marks = [(m.start(), int(m.group(1)), m.group(2), m.end())
         for m in re.finditer(r'(?m)^# (\d+) ("[^"\n]*")[ 0-9]*$', q)]
pairs = list(zip(sys.argv[3::2], sys.argv[4::2]))
spots = []
for anchor, path in pairs:
    rx = re.compile(r"\s*".join(re.escape(c) for c in anchor if not c.isspace()))
    hits = [m.start() for m in rx.finditer(q)]
    if len(hits) != 1:
        sys.exit(f"insert.py: {anchor!r} occurs {len(hits)} times in Q")
    spots.append((hits[0], open(path).read().rstrip("\n")))
out, last = [], 0
for off, text in sorted(spots):
    before = [m for m in marks if m[0] < off][-1]
    line = before[1] + q.count("\n", before[3] + 1, off)
    out += [q[last:off], text]
    out += [f"\n# {line} {before[2]}\n"] if "\n" in text else [" "]
    last = off
out.append(q[last:])
open(sys.argv[2], "w", encoding="latin-1").write("".join(out))
