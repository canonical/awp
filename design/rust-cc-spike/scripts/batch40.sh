#!/bin/sh
# One spike job (patch P16, `design/creusot-logging-spec-4.md` phase 2, first run): setup.sh with
# P1-P8 + P14 + P15 + P16; P16's tests and C11 (s-static.sh); U2 and U3 (s-iter, s-const, s-dyn,
# s-char, s-str, s-deref, s7-p4, s-str-iter with its proof replay); U1; S1 run (3) in the modes
# p15 (the earlier stop, a regression check), p16 (C4: the stop must stay E-d's) and p16-diag (C4, C5,
# K2, K3, K5, Q5's list).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch40.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch40.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch40.build-rust-erase.log" 2>&1
rc=0; sh "$HERE/side-p1p6.sh" > "$OUT/batch40.side-p1p6.sh.out" 2>&1 || rc=$?
echo "side-p1p6.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch40.txt"
for s in s-static.sh s-iter.sh s-const.sh s-dyn.sh s-char.sh s-str.sh s-deref.sh s7-p4.sh s-str-iter.sh u1.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch40.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch40.txt"
done
for m in p15 p16 p16-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch40.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch40.txt"
done
cat "$OUT/batch40.txt"
