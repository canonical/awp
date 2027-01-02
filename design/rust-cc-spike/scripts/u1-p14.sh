#!/bin/sh
# P14 alone (review 1, m9): a side build of P1-P6 + P14 (no stage-1 patch) in
# $WORK/creusot-p1p6p14; upstream's ui suite on it, compared test by test with the P1-P6 side build
# (run first if absent); and P14's test crate with it. Expected: the ui suite identical to P1-P6's,
# and P14's crate as with the full stage-1 build.
. "$(dirname "$0")/lib.sh"
begin u1-p14
S=$OUT/u1-p14/summary.txt
WT=$WORK/creusot-p1p6p14
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$OUT/u1-p14/build.log" 2>&1
  for p in "$HERE"/patches/000[1-6]-*.patch "$HERE"/patches/0014-*.patch; do git -C "$WT" apply "$p" >> "$OUT/u1-p14/build.log" 2>&1; done
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/u1-p14/build.log" 2>&1 || true
fi
echo "side-p1p6p14 creusot-rustc=$([ -x "$WT/target/release/creusot-rustc" ] && echo built || echo missing)" >> "$S"
for t in p1p6:$WORK/creusot-p1p6 p1p6p14:$WT; do
  n=${t%%:*}; dir=${t#*:}
  rc=0; (cd "$dir" && cargo test --test ui -- --quiet) > "$OUT/u1-p14/ui-$n.log" 2>&1 || rc=$?
  echo "ui-$n rc=$rc $(grep -ao '[0-9]* failures\? out of [0-9]* tests' "$OUT/u1-p14/ui-$n.log" || true)" >> "$S"
done
python3 "$HERE/scripts/uicmp.py" "$OUT/u1-p14/ui-p1p6.log" "$OUT/u1-p14/ui-p1p6p14.log" > "$OUT/u1-p14/ui-diff.txt" || true
sed 's/^/ui-diff /' "$OUT/u1-p14/ui-diff.txt" >> "$S"
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/u1-p14/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
crate p14-alone "$HERE/checks/s-const-p14.rs"; run p14-alone --creusot-rustc "$WT/target/release/creusot-rustc"
echo "p14-alone failed=[$(g p14-alone)] unbound=$(grep -rc 'ERROR_UNBOUND' "$WORK/u1-p14/p14-alone/verif" 2>/dev/null | awk -F: '{n+=$2} END {print n+0}') syntax-error=$(grep -c 'syntax error' "$OUT/u1-p14/p14-alone.log")" >> "$S"
cat "$S"
