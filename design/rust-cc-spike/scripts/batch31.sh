#!/bin/sh
# One spike job (P15, the final run on the final patch, after batch29 and batch30):
# setup.sh with P1-P8 + P14 + P15; P15's tests with the creusot-std proof step replayed
# (s-str-iter.sh: no proof file is written, the default strategy proves all 14 files); the stage-1 tests
# (s-iter, with the stage-1 N10 change), P14's (s-const), U1, U2 (s-dyn, s-char, s-str, s-deref,
# s7-p4); S1 run (3) with the stage-1 rows (C5) and the DIAGNOSTIC variant with the k5 rows (C6).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch31.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch31.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch31.build-rust-erase.log" 2>&1
rc=0; sh "$HERE/s-str-iter.sh" > "$OUT/batch31.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch31.txt"
for s in s-iter.sh s-const.sh u1.sh s-dyn.sh s-char.sh s-str.sh s-deref.sh s7-p4.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch31.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch31.txt"
done
for m in p15 p15-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch31.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch31.txt"
done
cat "$OUT/batch31.txt"
