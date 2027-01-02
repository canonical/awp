#!/bin/sh
# One spike job (the person's decision on Q-B, 2027-01-01: "Rework P15's hints"):
#   sdk9-d.sh <variant of creusot-std/src/std/str_iter.rs, relative to the tree root>
# On the first SDK's tree (setup-sdk9.sh with the carried patch P15): (1) the labels of every
# sub-goal of the fragile lemmas as carried (sdk9-labels.sh); (2) the variant's str_iter.rs in
# place of patch P15's (hints only: the job checks that the variant differs from the carried file
# in `proof_assert!`s, calls of the proved lemma `Seq::concat_assoc` and comments only), creusot-std's goldens blessed (`cargo test --test
# ui -- --bless creusot-std`), the changed files listed; (3) the 14 proof files regenerated with
# Alt-Ergo, Z3 and CVC5 (the regen set); (4) five fresh replays (every why3find cache removed
# first) under the amd64 set and five under the arm64 set, each with the default jobs and with
# `-j 1`; (5) the labels again, on the variant. Outputs in $OUT/sdk9-d/; the new files (str_iter.rs,
# the blessed .coma files, the proof files) in $OUT/sdk9-d/new/.
SDK9_TAG=d; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
V=$ROOT/${1:?variant}
: > "$OUT/batch.txt"; S=$OUT/batch.txt
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?; echo "setup-sdk9.sh rc=$rc" >> "$S"; [ "$rc" = 0 ] || exit "$rc"
C=$WORK/creusot; PF=$C/tests/why3find.proofs; F=$C/creusot-std/src/std/str_iter.rs
STEMS="join_concat rsplitn_shape produces_trans"
sh "$HERE/sdk9-labels.sh" "$OUT/labels-carried" join_concat rsplitn_shape
for d in impl_IteratorSpec_for_Split_char impl_IteratorSpec_for_RSplitN_char; do
  (cd "$C/tests/creusot-std/verif/creusot_std_rlib/std/str_iter/$d" && ls) >> "$OUT/labels-carried-dirs.txt" 2>&1
done
# hints only: the variant minus its proof_assert! blocks and comments equals the carried file's
strip() { python3 - "$1" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
s = re.sub(r"//[^\n]*", "", s)
out, i = [], 0
def nxt(s, i):   # the next hint: a proof_assert!, or a call of the proved lemma Seq::concat_assoc
    c = [(s.find(t, i), t) for t in ("proof_assert!(", "Seq::concat_assoc(")]
    c = [x for x in c if x[0] >= 0]
    return min(c) if c else (-1, None)
while True:
    j, t = nxt(s, i)
    if j < 0: out.append(s[i:]); break
    out.append(s[i:j]); k = j + len(t); depth = 1
    while depth: depth += {"(": 1, ")": -1}.get(s[k], 0); k += 1
    assert s[k] == ";"; i = k + 1
print(re.sub(r"\s+", " ", "".join(out)))
PY
}
strip "$F" > "$OUT/carried.stripped"; strip "$V" > "$OUT/variant.stripped"
cmp -s "$OUT/carried.stripped" "$OUT/variant.stripped" && echo "hints-only yes" >> "$S" || { echo "hints-only NO" >> "$S"; diff "$OUT/carried.stripped" "$OUT/variant.stripped" > "$OUT/hints-only.diff"; exit 3; }
diff "$F" "$V" > "$OUT/variant.diff"
cp "$V" "$F"
git -C "$C" status --porcelain > "$OUT/status-before-bless.txt"
rc=0; (cd "$C" && cargo test --test ui -- --bless creusot-std) > "$OUT/bless.log" 2>&1 || rc=$?
echo "bless rc=$rc $(grep -a 'Translating creusot-std' "$OUT/bless.log" | tail -1)" >> "$S"
git -C "$C" status --porcelain > "$OUT/status-after-bless.txt"
echo "changed-by-bless: $(diff "$OUT/status-before-bless.txt" "$OUT/status-after-bless.txt" | grep '^>' | tr '\n' ' ')" >> "$S"
git -C "$C" diff --stat -- tests/creusot-std >> "$S"
rc=0; (cd "$C" && cargo test --test ui -- creusot-std) > "$OUT/ui-creusot-std.log" 2>&1 || rc=$?
echo "ui creusot-std after bless rc=$rc $(grep -ao 'creusot-std... [a-z]*' "$OUT/ui-creusot-std.log" | head -1)" >> "$S"
fresh() { find "$C/tests" -maxdepth 2 -type d -name .why3find -exec rm -rf {} + 2>/dev/null; }
rm -f "$PF"/*str_iter*
sh "$HERE/sdk9-provers.sh" regen; fresh
rc=0; (cd "$C" && cargo test --test why3 -- --update --no-cache str_iter) > "$OUT/regen.log" 2>&1 || rc=$?
echo "regen rc=$rc files=$(ls "$PF" | grep -c str_iter) colibri2-or-cvc4=$(cat "$PF"/*str_iter* | grep -ci 'colibri2\|cvc4') $(grep -a 'Goal Coma\|Proved' "$OUT/regen.log" | tr '\n' ' ')" >> "$S"
sh "$HERE/sdk9-provers.sh" restore
for set in amd64 arm64; do
  sh "$HERE/sdk9-provers.sh" $set
  for j in default 1; do
    pass=0
    for i in 1 2 3 4 5; do
      fresh; ja=""; [ "$j" = default ] || ja="-j $j"
      rc=0; (cd "$C" && cargo test --test why3 -- $ja str_iter) > "$OUT/replay-$set-j$j-$i.log" 2>&1 || rc=$?
      [ "$rc" = 0 ] && pass=$((pass+1))
      echo "replay $set j=$j #$i rc=$rc $(grep -a 'Goal Coma' "$OUT/replay-$set-j$j-$i.log" | tr '\n' ' ')" >> "$S"
    done
    echo "SUMMARY replay $set j=$j passed=$pass/5" >> "$S"
  done
  sh "$HERE/sdk9-provers.sh" restore
done
sh "$HERE/sdk9-labels.sh" "$OUT/labels-variant" join_concat rsplitn_shape
mkdir -p "$OUT/new/proofs" "$OUT/new/verif"; cp "$F" "$OUT/new/str_iter.rs"; cp "$PF"/*str_iter* "$OUT/new/proofs/"
(cd "$C/tests/creusot-std/verif/creusot_std_rlib/std" && tar cf - str_iter) | (cd "$OUT/new/verif" && tar xf -)
# cc-derive again (3c rewritten after job 87), under both sets
BASE=$OUT
for set in amd64 arm64; do
  OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" $set
  OUT=$BASE/$set; export OUT; mkdir -p "$OUT"; sh "$HERE/cc-derive.sh" > "$OUT/cc-derive.sh.out" 2>&1
  OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" restore
  grep 'as-expected\|UNEXPECTED' "$BASE/$set/cc-derive/summary.txt" | sed "s/^/$set /" >> "$S"
done
grep 'SUMMARY\|regen rc\|hints-only\|bless\|UNEXPECTED' "$S"
