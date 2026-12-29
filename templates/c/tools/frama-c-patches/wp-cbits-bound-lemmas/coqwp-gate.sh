#!/usr/bin/env bash
# The soundness gate of wp-cbits-bound-lemmas (README, Admission; design/wp-cbits-mask-partition.md §2.1).
#
#   coqwp-gate.sh --tier1 <coqwp dir> <patch dir>   tier 1 only, on the files given (and the
#                                                   patched <coqwp dir>/../why3/frama_c_wp/cbits.mlw);
#                                                   never calls opam or frama-c (fetch-sources.sh)
#   coqwp-gate.sh                                   the installed share of the opam switch, tiers 1 and 2
#
# The axioms of cbits.mlw.patch are read by `zcheck-gen.py --axioms`, as Why3 reads them (any
# other text, before the header or in a hunk, refuses the patch). The patched cbits.mlw next to
# <coqwp dir> (../why3/frama_c_wp/cbits.mlw) must be exactly what those hunks make of the stock
# file, and what GNU patch makes of it: the stock is that file with the patch reversed, its
# sha256 must be the one pinned in cbits.mlw.stock.sha256 (34.0's cbits.mlw, so a line already
# in the tree before the patch is refused), and the three texts are compared byte for byte. Every row of the README and of z-translation.tsv that
# is not `mechanical` is signed by a login of SIGNERS (`zcheck-gen.py --signatures`). Every
# axiom of the patch has exactly one entry, in BACK or in ZFORM, and every entry names an axiom
# of the patch.
#
#  TIER 1 - by reading the files (compiles nothing):
#   Zbits.v: comments removed, every sentence that starts with an upper-case word is one of
#     the commands 34.0's Zbits.v holds (allow-list), its Requires are those of 34.0, its
#     Parameters the three of 34.0 by name and type; no attribute `#[`, no Admitted, admit, Axiom,
#     Conjecture, Abort, Hypothesis, Variable, Context, Declare, Unset, Admit, Load, bypass_check.
#   realised (BACK: axiom -> backing Zbits theorem): the theorem is a
#     `Theorem`/`Lemma` of Zbits.v; the axiom is exactly one `Lemma` of Cbits.v; its proof, with
#     the comments (* ... *) removed, has the shape of the Admission rule 2: optional intro/intros
#     steps, at most one `rewrite Zbits.land_commut.` or `rewrite Zbits.lor_commut.`, one
#     `apply Zbits.<the entry's theorem>`, optionally `; exact <h>` or `; assumption`, then `Qed.`
#     The statement is compared by a person (README, axiom table).
#   proved over Z (ZFORM: axiom -> file of the patch directory): the file exists, holds
#     `Lemma <axiom>_Z`, and none of the words Admitted, admit, Axiom, Parameter, Abort,
#     Conjecture, Hypothesis, Variable, Context, Unset, Admit, Load, bypass_check nor an
#     attribute `#[`; Cbits.v.realization names the file in a
#     comment and has no `Lemma <axiom>`. These are early refusals: the check of the proof and of
#     its statement is Coq's (the SDK test cbits-z-proofs).
#
#  TIER 2 - the full coqwp chain with coqc (no-argument form only): needs the Why3 and Coq
#   versions coqwp was generated against, not those of this switch (Why3 1.8.2, Coq 8.20.1);
#   $WHY3_COQLIB may name a prebuilt realisation library. Informational: when the environment
#   cannot run it, it reports so and does not fail the gate.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)

# realised: axiom -> backing Zbits theorem
declare -A BACK=(
  [land_le_l]=uint_land_range  [land_le_r]=uint_land_range
  [lor_ge_l]=uint_lor_inf  [lor_ge_r]=uint_lor_inf
)
# proved over Z: axiom -> file of the patch directory
declare -A ZFORM=(
  [land_lnot_zero]=land_lnot_zero_Z.v
  [land_lnot_zero_bis]=land_lnot_zero_bis_Z.v
  [land_to_uint32_mask]=land_to_uint32_mask_Z.v
  [land_lor_partition]=land_lor_partition_Z.v
  [land_lor_partition_u32]=land_lor_partition_u32_Z.v
  [land_lor_partition_u64]=land_lor_partition_u64_Z.v
)

tier1_only=0
case "${1:-}" in
  --tier1)
    [ $# -eq 3 ] || { echo "usage: $0 --tier1 <coqwp dir> <patch dir>" >&2; exit 2; }
    CW=$2; PD=$3; tier1_only=1 ;;
  "")
    eval "$(opam env --switch=framac-coq8)" 2>/dev/null || true
    CW="$(frama-c -print-share-path 2>/dev/null)/wp/coqwp"; PD=$HERE ;;
  *) echo "usage: $0 [--tier1 <coqwp dir> <patch dir>]" >&2; exit 2 ;;
esac

echo "== TIER 1 - the axioms of the patch and their proofs =="
back=""; for k in "${!BACK[@]}"; do back+="$k=${BACK[$k]}"$'\n'; done
zform=""; for k in "${!ZFORM[@]}"; do zform+="$k=${ZFORM[$k]}"$'\n'; done
# The axioms the patch adds, read as Why3 reads the patched text (zcheck-gen.py --axioms:
# added text that is not complete `axiom <name>:` declarations, a removed line, an axiom whose
# end is not in its hunk, are refused), and the signatures of the README and of the
# translation table (each `<login> <YYYY-MM-DD>`, the login listed in SIGNERS, the date real and
# not after today; PENDING-PERSON and anything else refused).
if ! names=$(python3 "$PD/zcheck-gen.py" --patch "$PD/cbits.mlw.patch" --axioms 2>&1); then
    printf 'FAIL: cbits.mlw.patch: %s\n' "$names"; echo "TIER 1 FAILED: the axioms of the patch cannot be read."; exit 1
fi
if ! sig=$(python3 "$PD/zcheck-gen.py" --readme "$PD/README.md" --table "$PD/z-translation.tsv" --signatures 2>&1); then
    printf '%s\n' "$sig" | sed 's/^zcheck-gen: /FAIL: /'; echo "TIER 1 FAILED: a row is not signed by a person."; exit 1
fi
echo "  signatures of the README and z-translation.tsv: OK"
# The patched cbits.mlw is exactly what the hunks read make of the stock, and what GNU patch
# makes of it (a text the reader skipped, that patch applies, makes them differ).
MLW="$CW/../why3/frama_c_wp/cbits.mlw"
RB=$(mktemp -d "${TMPDIR:-/tmp}/coqwp-gate.XXXXXX") || exit 1
trap 'rm -rf "$RB"' EXIT
rb_fail() { echo "FAIL: cbits.mlw: $1"; echo "TIER 1 FAILED: the patched cbits.mlw is not what the patch reads."; exit 1; }
[ -f "$MLW" ] || rb_fail "no file $MLW"
cp "$MLW" "$RB/patched"; cp "$MLW" "$RB/stock"
patch -s -f -F0 -R --no-backup-if-mismatch --reject-file="$RB/rej" "$RB/stock" < "$PD/cbits.mlw.patch" >/dev/null 2>&1 \
    || rb_fail "cbits.mlw.patch does not reverse from $MLW without fuzz"
want=$(cut -d' ' -f1 "$PD/cbits.mlw.stock.sha256" 2>/dev/null)
[[ $want =~ ^[0-9a-f]{64}$ ]] || rb_fail "no sha256 in $PD/cbits.mlw.stock.sha256"
[ "$(sha256sum < "$RB/stock" | cut -d' ' -f1)" = "$want" ] \
    || rb_fail "the stock file (the patched one with the patch reversed) is not the pinned 34.0 cbits.mlw (sha256 ${want:0:12}...)"
cp "$RB/stock" "$RB/gnu"
patch -s -f -F0 --no-backup-if-mismatch --reject-file="$RB/rej" "$RB/gnu" < "$PD/cbits.mlw.patch" >/dev/null 2>&1 \
    || rb_fail "cbits.mlw.patch does not apply to the stock file without fuzz"
python3 "$PD/zcheck-gen.py" --patch "$PD/cbits.mlw.patch" --rebuild "$RB/stock" > "$RB/read" 2> "$RB/err" \
    || rb_fail "$(cat "$RB/err")"
cmp -s "$RB/read" "$RB/gnu" || rb_fail "GNU patch makes another file than the hunks zcheck-gen.py reads"
cmp -s "$RB/gnu" "$RB/patched" || rb_fail "$MLW is not the stock file with cbits.mlw.patch applied"
echo "  cbits.mlw: the pinned stock file with exactly the hunks read: OK"
python3 - "$CW" "$PD" "$back" "$zform" "$names" <<'PY'
import os, re, sys
cw, pd, back_s, zform_s, names_s = sys.argv[1:6]
def table(s):
    return dict(line.split("=", 1) for line in s.split("\n") if line)
back, zform = table(back_s), table(zform_s)
fails = []
def fail(msg):
    fails.append(msg)
    print("FAIL: " + msg)
def read(path, what):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except (OSError, UnicodeDecodeError) as e:
        fail(f"{what} {path} cannot be read ({e.__class__.__name__})")
        return None

def strip_comments(text):
    """Coq comments nest; a string inside a comment is lexed as a string. None if unbalanced."""
    out, i, depth = [], 0, 0
    while i < len(text):
        if text.startswith("(*", i):
            depth += 1; i += 2; out.append(" ")
        elif depth and text.startswith("*)", i):
            depth -= 1; i += 2
        elif depth and text[i] == '"':
            j = text.find('"', i + 1)
            while j != -1 and text.startswith('""', j):
                j = text.find('"', j + 2)
            if j == -1:
                return None
            i = j + 1
        elif not depth and text.startswith("*)", i):
            return None
        elif not depth and text[i] == '"':
            j = text.find('"', i + 1)
            while j != -1 and text.startswith('""', j):
                j = text.find('"', j + 2)
            if j == -1:
                return None
            out.append(text[i:j + 1])
            i = j + 1
        else:
            if not depth:
                out.append(text[i])
            i += 1
    return None if depth else "".join(out)

patch = read(os.path.join(pd, "cbits.mlw.patch"), "the patch")
zbits = read(os.path.join(cw, "Zbits.v"), "coqwp")
cbits = read(os.path.join(cw, "Cbits.v"), "coqwp")
real = read(os.path.join(pd, "Cbits.v.realization"), "the realisation")
if None in (patch, zbits, cbits, real):
    sys.exit(1)

axioms = names_s.split()
if not axioms:
    fail("cbits.mlw.patch adds no axiom")
for a in sorted(set(axioms)):
    if axioms.count(a) > 1:
        fail(f"axiom {a} is added {axioms.count(a)} times")
for a in axioms:
    n = (a in back) + (a in zform)
    if n != 1:
        fail(f"axiom {a} has {n} entries (exactly one, in BACK or in ZFORM)")
for a in sorted(set(back) | set(zform)):
    if a not in axioms:
        fail(f"the entry {a} names no axiom of cbits.mlw.patch")

zb = strip_comments(zbits)
cb = strip_comments(cbits)
rl = strip_comments(real)
if zb is None or cb is None or rl is None:
    fail("Zbits.v, Cbits.v or Cbits.v.realization has an unbalanced comment")
    sys.exit(1)
# Zbits.v of 34.0 declares three Parameters, the values of undefined shifts, of inhabited
# types (Zbits.v:1213, 1235, 2140); they assume no fact and are allowed, by name and type.
# Any other Parameter, and every other way to assume a fact, is refused.
ALLOWED_PARAMS = {"lsl_undef": "Z -> Z -> Z", "lsr_undef": "Z -> Z -> Z", "zbit_test_undef": "Z -> Z -> bool"}
seen = []
bad_n = 0
for m in re.finditer(r"\bParameters?\b([^.]*)\.", zb):
    pm = re.fullmatch(r"\s*([A-Za-z_][A-Za-z0-9_']*)\s*:\s*(.*?)\s*", m.group(1), re.S)
    if m.group(0).startswith("Parameters") or not pm or ALLOWED_PARAMS.get(pm.group(1)) != " ".join(pm.group(2).split()) \
            or pm.group(1) in seen:
        fail(f"Zbits.v: a Parameter other than {', '.join(ALLOWED_PARAMS)} (by name and type): {' '.join(m.group(0).split())[:80]}")
        bad_n += 1
    else:
        seen.append(pm.group(1))
bad = re.findall(r"\b(Admitted|admit|Axiom|Axioms|Conjecture|Abort|Hypothesis|Hypotheses|Variable|Variables|Context|Declare|Unset|Admit|Load|bypass_check)\b", zb)
if "#[" in zb:
    bad.append("#[")
# The commands of 34.0's Zbits.v (comments removed, a sentence ends at `.` before a blank):
# a sentence that starts with an upper-case word must start with one of these. Tactics start
# lower-case, but for the two upper-case tactics of Zbits.v itself.
HEADS = {"Qed", "Proof", "Theorem", "Lemma", "Remark", "Definition", "Ltac", "Parameter",
         "Zbit_bitwise", "Zbit_ext", "Local Open", "Local Ltac", "Program Definition",
         "Next Obligation", "Hint Rewrite", "Require Import"}
REQUIRES = {"ZArith", "FunctionalExtensionality", "Qedlib", "Bits", "Psatz"}
for sent in re.split(r"\.(?=\s|$)", zb):
    words = re.sub(r"^(?:[-+*{}]\s*)+", "", sent.strip()).split()
    if not words or not words[0][0].isupper():
        continue
    if words[0] not in HEADS and " ".join(words[:2]) not in HEADS:
        bad.append(f"the command {' '.join(words[:2])!r}")
    elif words[0] == "Require" and (len(words) != 3 or words[2] not in REQUIRES):
        bad.append(f"the Require {' '.join(words)[:60]!r}")
if bad:
    fail(f"Zbits.v holds {', '.join(sorted(set(bad)))}")
elif not bad_n:
    print(f"  Zbits.v admit-free ({len(seen)} allowed Parameters): OK")

IDS = r"[A-Za-z_][A-Za-z0-9_']*"
SHAPE = re.compile(
    rf"(?:intros?(?:\s+{IDS})*\s*\.\s+)*"
    r"(?:rewrite\s+Zbits\.(?:land_commut|lor_commut)\s*\.\s+)?"
    rf"apply\s+Zbits\.(?P<thm>{IDS})(?:\s*;\s*(?:exact\s+{IDS}|assumption))?\s*\.\s*\Z")
n_back = n_z = 0
for a in axioms:
    if a in back:
        thm = back[a]
        lemmas = re.findall(rf"\bLemma\s+{re.escape(a)}\s*:", cb)
        if len(lemmas) != 1:
            fail(f"{a}: Cbits.v has {len(lemmas)} `Lemma {a}`, not one")
            continue
        m = re.search(rf"\bLemma\s+{re.escape(a)}\s*:(?P<stmt>.*?)\.\s+Proof\s*\.(?P<body>.*?)\bQed\s*\.", cb, re.S)
        if not m:
            fail(f"{a}: no `Proof. ... Qed.` after its Lemma")
            continue
        body = m.group("body")
        if re.search(r"\b(Admitted|admit|Axiom|Abort|Defined|Proof)\b", m.group("stmt") + body):
            fail(f"{a}: the proof is not closed (Admitted/admit/Axiom/Abort)")
            continue
        s = SHAPE.match(body.strip() + " ") if body.strip() else None
        if not s:
            fail(f"{a}: the proof is not intro/intros, at most one commutativity rewrite, one apply Zbits.{thm}: {' '.join(body.split())[:160]}")
            continue
        if s.group("thm") != thm:
            fail(f"{a}: the proof applies Zbits.{s.group('thm')}, the entry is Zbits.{thm}")
            continue
        if not re.search(rf"^(Theorem|Lemma)\s+{re.escape(thm)}\b", zb, re.M):
            fail(f"{a}: the backing theorem Zbits.{thm} is absent from Zbits.v")
            continue
        n_back += 1
        print(f"  {a}  realised: apply Zbits.{thm} (shape, present, admit-free): OK")
    elif a in zform:
        f = zform[a]
        if f != f"{a}_Z.v":
            fail(f"{a}: the ZFORM file is {f}, not {a}_Z.v")
            continue
        if not os.path.isfile(os.path.join(pd, f)):
            fail(f"{a}: no file {f} in the patch directory")
            continue
        text = read(os.path.join(pd, f), "the proof over Z")
        if text is None:
            continue
        if not re.search(rf"\bLemma\s+{re.escape(a)}_Z\b", text):
            fail(f"{a}: {f} holds no `Lemma {a}_Z`")
            continue
        words = sorted(set(re.findall(r"\b(Admitted|admit|Axiom|Parameter|Abort|Conjecture|Hypothesis|Variable|Context|Unset|Admit|Load|bypass_check)\b", text)) | ({"#["} if "#[" in text else set()))
        if words:
            fail(f"{a}: {f} holds {', '.join(words)}")
            continue
        if f not in real:
            fail(f"{a}: Cbits.v.realization does not name {f}")
            continue
        if re.search(rf"\bLemma\s+{re.escape(a)}\b", rl):
            fail(f"{a}: proved over Z, yet Cbits.v.realization has a `Lemma {a}` no tool checks")
            continue
        n_z += 1
        print(f"  {a}  proved over Z: {f} (present, no admit; Coq checks it in cbits-z-proofs): OK")
if fails:
    print(f"TIER 1 FAILED: {len(fails)} finding(s).")
    sys.exit(1)
print(f"TIER 1 GREEN: {len(axioms)} cbits axioms: {n_back} realised (one apply of an admit-free Zbits theorem), {n_z} proved over Z.")
PY
rc=$?
[ $rc -eq 0 ] || exit 1
[ $tier1_only = 1 ] && exit 0

echo "== TIER 2 - full-chain coqc (CI-only) =="
W3="${WHY3_COQLIB:-$HOME/.opam/framac-coq8/lib/why3/coq}"
incompat=""
grep -q 'Map\.set_def\b' "$CW/Qedlib.v" 2>/dev/null && incompat="Qedlib references old why3 API Map.set_def (why3 >=1.6 renamed it set'def)"
grep -qE '\<omega\>' "$CW/Qedlib.v" 2>/dev/null && incompat="${incompat:+$incompat; }coqwp uses Coq-8.4-era 'omega' (removed in Coq 8.12+)"
if [ -n "$incompat" ] && [ -z "${WHY3_COQLIB:-}" ]; then
  echo "GATE-ENV-INCOMPLETE (TIER 2 only): $incompat"
  echo "  -> run TIER 2 in a CI image with the why3+Coq versions coqwp targets,"
  echo "     or pass \$WHY3_COQLIB pointing at a prebuilt complete realization lib."
  echo "  TIER 1 (above) is GREEN."
  exit 0
fi
WORK=$(mktemp -d); cp "$CW"/*.v "$WORK"/ 2>/dev/null
ok=1
for f in Qed Qedlib Bits Zbits Cint Cbits; do
  coqc -w none -R "$W3" Why3 -R "$WORK" "" "$WORK/$f.v" >"$WORK/$f.log" 2>&1 \
    || { echo "TIER 2 FAIL compiling $f.v:"; tail -3 "$WORK/$f.log"; ok=0; break; }
done
rm -rf "$WORK"
[ $ok = 1 ] && echo "TIER 2 GREEN: the coqwp realisation chain compiles."
exit $(( ok == 1 ? 0 : 1 ))
