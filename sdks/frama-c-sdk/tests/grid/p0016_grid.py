#!/usr/bin/env python3
"""Differential grid of frama-c-patches 0016 against GCC.

design/frama-c-builtin-add-overflow.md §8.7. For each case (OP, A, B, R,
a, b) of the grid, GCC's own __builtin_OP_overflow gives the flag and the
stored value (the oracle: a C program compiled by GCC and run), and a
function c_grid_<n> states them for WP to prove (no -wp-rte: five goals
per case, the call's valid_res, the two assertions, and the terminates
and exits goals Frama-C 34.0 gives a function without a contract, which
rest on the generated contract's `terminates \true` and `exits \false`).

  p0016_grid.py oracle  --machdep M --out DIR   write DIR/oracle.c
  p0016_grid.py emit    --machdep M --out DIR   read DIR/oracle.out (the
                         output of the compiled oracle), write the WP files
                         DIR/grid_*.c and DIR/manifest.json
  p0016_grid.py run     --out DIR --frama-c CMD [--before-each CMD]
                         [--cap CMD] [--provers P] [--resume]
                         run frama-c on each file, one at a time, capped
                         (by default systemd-run, MemoryMax 1536M; the CMD
                         of --cap replaces that prefix, e.g. a `docker run
                         --memory=1536m ...`), 15 minutes each, and print
                         the record. P is -wp-prover's list (alt-ergo,z3).
  p0016_grid.py sample  --out DIR --dest FILE [--planted]
                         the fixed sample of 66 cases (each OP, each R, two
                         cases of part T), from DIR/oracle.out

M is x86_64 or x86_32 (the oracle is then `gcc -m32`). The total number of
cases is printed by `emit`: 29781 under x86_64, 29709 under x86_32 (no
128-bit type).
"""
import argparse
import json
import os
import re
import shlex
import subprocess
import sys
import time

OPS = ["add", "sub", "mul"]
GOALS_PER_CASE = 5

# The operand list O and the result list Rl (O without _Bool).
O = ["_Bool", "char", "signed char", "unsigned char", "short",
     "unsigned short", "int", "unsigned", "long", "unsigned long",
     "long long", "unsigned long long"]
RL = O[1:]

V_TRIPLES = [
    ("int", "int", "int"), ("unsigned", "unsigned", "unsigned"),
    ("int", "unsigned", "int"), ("unsigned", "int", "unsigned"),
    ("long", "long", "long"),
    ("unsigned long", "unsigned long", "unsigned long"),
    ("long", "unsigned long", "long"),
    ("unsigned long", "long", "unsigned long"),
    ("int", "int", "long"), ("unsigned", "unsigned", "int"),
    ("short", "unsigned char", "char"),
    ("long long", "unsigned long long", "unsigned"),
]

X_TRIPLES_128 = [
    ("__int128", "long", "long"), ("long", "long", "unsigned __int128"),
    ("__int128", "__int128", "__int128"),
    ("unsigned __int128", "unsigned __int128", "unsigned __int128"),
]
X_TRIPLES_OTHER = [
    ("enum e", "int", "int"), ("enum e", "int", "unsigned char"),
    ("unsigned:3", "int", "int"), ("unsigned:3", "int", "long"),
    ("long long:40", "long long", "int"), ("long long:40", "long long", "long"),
]

# (signed, width in bits) of each type, per machdep.
def type_info(machdep):
    long_w = 64 if machdep == "x86_64" else 32
    return {
        "_Bool": (False, 1), "char": (True, 8), "signed char": (True, 8),
        "unsigned char": (False, 8), "short": (True, 16),
        "unsigned short": (False, 16), "int": (True, 32),
        "unsigned": (False, 32), "long": (True, long_w),
        "unsigned long": (False, long_w), "long long": (True, 64),
        "unsigned long long": (False, 64), "__int128": (True, 128),
        "unsigned __int128": (False, 128), "unsigned:3": (False, 3),
        "long long:40": (True, 40),
    }


def bounds(t, machdep):
    if t == "enum e":
        return -5, 300
    signed, w = type_info(machdep)[t]
    if t == "_Bool":
        return 0, 1
    if signed:
        return -(1 << (w - 1)), (1 << (w - 1)) - 1
    return 0, (1 << w) - 1


def v_set(t, machdep):
    lo, hi = bounds(t, machdep)
    out = []
    for v in (lo, lo + 1, -1, 0, 1, hi - 1, hi):
        if lo <= v <= hi and v not in out:
            out.append(v)
    return out


def t_pairs(a, b, machdep):
    alo, ahi = bounds(a, machdep)
    blo, bhi = bounds(b, machdep)
    return [(alo, blo), (alo, bhi), (ahi, blo), (ahi, bhi), (0, 0), (1, 1)]


def cases(machdep):
    """Every case, in file order: (file key, op, A, B, R, a, b, part)."""
    out = []
    for op in OPS:
        for r in RL:
            key = "%s_%s" % (op, r.replace(" ", "_"))
            for a in O:
                for b in O:
                    for (x, y) in t_pairs(a, b, machdep):
                        out.append((key, op, a, b, r, x, y, "T"))
            for (a, b, rr) in V_TRIPLES:
                if rr != r:
                    continue
                for x in v_set(a, machdep):
                    for y in v_set(b, machdep):
                        out.append((key, op, a, b, r, x, y, "V"))
        triples = X_TRIPLES_OTHER + (X_TRIPLES_128 if machdep == "x86_64" else [])
        for (a, b, r) in triples:
            for (x, y) in t_pairs(a, b, machdep):
                out.append(("%s_x" % op, op, a, b, r, x, y, "X"))
    return out


def cval(v):
    """A C expression of an integer type wide enough for v (cast it)."""
    if -(1 << 63) < v < (1 << 63):
        return "%dLL" % v if v >= 0 else "(%dLL)" % v
    if v == -(1 << 63):
        return "(-9223372036854775807LL - 1)"
    if 0 <= v < (1 << 64):
        return "%dULL" % v
    # 128-bit: from two 64-bit halves, in unsigned __int128, then cast.
    neg = v < 0
    u = v + (1 << 128) if neg else v
    hi, lo = u >> 64, u & ((1 << 64) - 1)
    return "(((unsigned __int128)%dULL << 64) | %dULL)" % (hi, lo)


STRUCT = ("struct bf { unsigned u3 : 3; long long ll40 : 40; };\n"
          "enum e { E_LO = -5, E_MID = 0, E_HI = 300 };\n")


def operand_decl(name, t, v):
    """C declarations and the expression of an operand of type t with value v."""
    if t == "unsigned:3":
        return "struct bf %s_s = { (unsigned)%s, 0 };" % (name, cval(v)), "%s_s.u3" % name
    if t == "long long:40":
        return "struct bf %s_s = { 0, (long long)%s };" % (name, cval(v)), "%s_s.ll40" % name
    return "%s %s = (%s)%s;" % (t, name, t, cval(v)), name


def oracle_program(cs):
    out = ["#include <stdio.h>", STRUCT,
           "static void pr(int f, int neg, unsigned long long hi, unsigned long long lo)",
           "{ printf(\"%d %d %llu %llu\\n\", f, neg, hi, lo); }"]
    # One function per 500 cases, so that GCC compiles it in little memory.
    for i, (_, op, a, b, r, x, y, _) in enumerate(cs):
        if i % 500 == 0:
            out.append("%sstatic void chunk_%d(void) {" % ("}\n" if i else "", i // 500))
        da, ea = operand_decl("a", a, x)
        db, eb = operand_decl("b", b, y)
        wide = "__int128" in r
        out.append("  { %s %s %s rr; int f = __builtin_%s_overflow(%s, %s, &rr);" % (da, db, r, op, ea, eb))
        if wide:
            out.append("    unsigned __int128 u = (unsigned __int128)rr; int neg = %s;"
                       % ("rr < 0" if r == "__int128" else "0"))
            out.append("    if (neg) u = -u; pr(f, neg, (unsigned long long)(u >> 64), (unsigned long long)u); } /* %d */" % i)
        else:
            out.append("    long long s = (long long)rr; unsigned long long u = (unsigned long long)rr;")
            out.append("    int neg = (%s)-1 < 0 && s < 0;" % r)
            out.append("    pr(f, neg, 0, neg ? (unsigned long long)(-(s + 1)) + 1 : u); } /* %d */" % i)
    out.append("}")
    out.append("int main(void) {")
    out.extend("  chunk_%d();" % k for k in range((len(cs) + 499) // 500))
    out.append("  return 0;\n}")
    return "\n".join(out) + "\n"


def read_oracle(path):
    res = []
    with open(path) as fh:
        for line in fh:
            f, neg, hi, lo = (int(x) for x in line.split())
            v = (hi << 64) | lo
            res.append((f, -v if neg else v))
    return res


def grid_function(n, op, a, b, r, x, y, flag, value):
    da, ea = operand_decl("a", a, x)
    db, eb = operand_decl("b", b, y)
    return ("/* %s %s %s %s: %d, %d */\n"
            "void c_grid_%d(void) {\n  %s %s %s rr;\n"
            "  _Bool f = __builtin_%s_overflow(%s, %s, &rr);\n"
            "  /*@ assert flag: f == %d; */\n  /*@ assert value: rr == %d; */\n}\n"
            % (op, a, b, r, x, y, n, da, db, r, op, ea, eb, flag, value))


def cmd_oracle(args):
    cs = cases(args.machdep)
    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, "oracle.c"), "w") as fh:
        fh.write(oracle_program(cs))
    print("oracle.c: %d cases (%s)" % (len(cs), args.machdep))


def cmd_emit(args):
    cs = cases(args.machdep)
    res = read_oracle(os.path.join(args.out, "oracle.out"))
    if len(res) != len(cs):
        sys.exit("oracle.out has %d lines, %d cases" % (len(res), len(cs)))
    files: dict[str, list[str]] = {}
    for n, (c, (flag, value)) in enumerate(zip(cs, res)):
        key, op, a, b, r, x, y, _ = c
        files.setdefault(key, []).append(grid_function(n, op, a, b, r, x, y, flag, value))
    manifest = {"machdep": args.machdep, "cases": len(cs), "files": {}}
    for key, funs in files.items():
        name = "grid_%s.c" % key
        with open(os.path.join(args.out, name), "w") as fh:
            fh.write("/* frama-c-patches 0016 grid (%s), generated by p0016_grid.py: do not edit. */\n" % args.machdep)
            fh.write(STRUCT)
            fh.write("\n".join(funs))
        manifest["files"][name] = len(funs)
    with open(os.path.join(args.out, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=1)
    print("emit: %d cases, %d goals, %d files (%s)" % (len(cs), GOALS_PER_CASE * len(cs), len(files), args.machdep))
    print("largest file: %d cases" % max(manifest["files"].values()))


def cmd_run(args):
    with open(os.path.join(args.out, "manifest.json")) as fh:
        manifest = json.load(fh)
    total_goals = total_proved = 0
    worst_t = worst_m = 0.0
    bad = []
    for name, ncases in sorted(manifest["files"].items()):
        log = os.path.join(args.out, name + ".log")
        if args.resume and os.path.exists(log + ".done"):
            with open(log + ".done") as fh:
                g, p, t, m = (float(x) for x in fh.read().split())
        else:
            if args.before_each:
                subprocess.run(args.before_each, shell=True, check=True)
            cap = shlex.split(args.cap) + [
                "timeout", "900",
                "/usr/bin/time", "-f", "TIME %e %M", "-o", log + ".time"]
            cmd = cap + shlex.split(args.frama_c) + [
                "-machdep", "gcc_" + manifest["machdep"], "-wp", "-wp-par", "1",
                "-wp-timeout", "10", "-wp-cache", "none",
                "-wp-prover", args.provers, os.path.join(args.out, name)]
            t0 = time.time()
            with open(log, "w") as fh:
                rc = subprocess.run(cmd, stdout=fh, stderr=subprocess.STDOUT).returncode
            wall = time.time() - t0
            with open(log) as fh:
                text = fh.read()
            m_ = re.search(r"Proved goals: +(\d+) / (\d+)", text)
            p, g = (int(m_.group(1)), int(m_.group(2))) if m_ else (0, 0)
            mem = 0.0
            try:
                with open(log + ".time") as fh:
                    tm = re.search(r"TIME ([0-9.]+) (\d+)", fh.read())
                if tm:
                    mem = int(tm.group(2)) / 1024.0
            except OSError:
                pass
            t, m = wall, mem
            if rc != 0:
                bad.append("%s: exit %d" % (name, rc))
            else:
                with open(log + ".done", "w") as fh:
                    fh.write("%d %d %.1f %.1f\n" % (g, p, t, m))
        g, p = int(g), int(p)
        if g != GOALS_PER_CASE * ncases:
            bad.append("%s: %d goals for %d cases" % (name, g, ncases))
        if p != g:
            bad.append("%s: %d / %d proved" % (name, p, g))
        total_goals += g; total_proved += p
        worst_t = max(worst_t, t); worst_m = max(worst_m, m)
        print("%s: %d cases, %d / %d proved, %.0f s, %.0f MiB" % (name, ncases, p, g, t, m), flush=True)
    print("RECORD machdep=gcc_%s cases=%d goals=%d proved=%d files=%d max_wall=%.0fs max_mem=%.0fMiB"
          % (manifest["machdep"], manifest["cases"], total_goals, total_proved,
             len(manifest["files"]), worst_t, worst_m))
    for b in bad:
        print("BAD " + b)
    sys.exit(1 if bad or total_goals != GOALS_PER_CASE * manifest["cases"] else 0)


def cmd_sample(args):
    cs = cases("x86_64")
    res = read_oracle(os.path.join(args.out, "oracle.out"))
    picks = []
    for op in OPS:
        for r in RL:
            for (a, b, k) in (("int", "int", 3), ("long long", "unsigned char", 0)):
                n = next(i for i, c in enumerate(cs)
                         if c[1:5] == (op, a, b, r) and c[7] == "T"
                         and (c[5], c[6]) == t_pairs(a, b, "x86_64")[k])
                picks.append(n)
    lines = ["/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.7):",
             "   the fixed sample of the differential grid, 66 cases (each operator,",
             "   each result type, two cases of part T), gcc_x86_64. The expected",
             "   values are GCC's, from the oracle of",
             "   sdks/frama-c-sdk/tests/grid/p0016_grid.py (generated by its `sample`",
             "   command; no GCC run in the workshop)."]
    if args.planted:
        lines.append("   PLANTED: the stored value of c_grid_%d is off by one; exactly that" % picks[0])
        lines.append("   assertion must stay unproved.")
    lines[-1] += " */"
    out = ["\n".join(lines), STRUCT]
    for i, n in enumerate(picks):
        _, op, a, b, r, x, y, _ = cs[n]
        flag, value = res[n]
        if args.planted and i == 0:
            value += 1
        out.append(grid_function(n, op, a, b, r, x, y, flag, value))
    with open(args.dest, "w") as fh:
        fh.write("\n".join(out))
    print("%s: %d cases" % (args.dest, len(picks)))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    for c in ("oracle", "emit"):
        p = sub.add_parser(c)
        p.add_argument("--machdep", choices=["x86_64", "x86_32"], required=True)
        p.add_argument("--out", required=True)
    p = sub.add_parser("run")
    p.add_argument("--out", required=True)
    p.add_argument("--frama-c", default="frama-c")
    p.add_argument("--before-each", default="")
    p.add_argument("--resume", action="store_true")
    p.add_argument("--cap", default="systemd-run --user --scope -p MemoryMax=1536M"
                   " -p MemorySwapMax=0 -q nice -n 19 ionice -c3")
    p.add_argument("--provers", default="alt-ergo,z3")
    p = sub.add_parser("sample")
    p.add_argument("--out", required=True)
    p.add_argument("--dest", required=True)
    p.add_argument("--planted", action="store_true")
    args = ap.parse_args()
    {"oracle": cmd_oracle, "emit": cmd_emit, "run": cmd_run, "sample": cmd_sample}[args.cmd](args)


if __name__ == "__main__":
    main()
