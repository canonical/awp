#!/bin/sh
# One spike job (P15, phase 2 of the str-iterator enhancement, `creusot-str-iterator-spec-3.md`):
# setup.sh with P1-P8 + P14 + P15; P15's tests with the creusot-std proof step in `update` mode
# (s-str-iter.sh; correction, impl review 1 m1: the script then looked for proof files in the wrong
# directory, and the patch carried none until batch39); the stage-1 tests
# (s-iter, with the stage-1 N10 change), P14's (s-const), U1, U2 (s-dyn, s-char, s-str, s-deref,
# s7-p4); S1 run (3) with the stage-1 rows (C5) and the DIAGNOSTIC variant with the k5 rows (C6).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch29.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch29.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch29.build-rust-erase.log" 2>&1
rc=0; sh "$HERE/s-str-iter.sh" update > "$OUT/batch29.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh update rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch29.txt"
for s in s-iter.sh s-const.sh u1.sh s-dyn.sh s-char.sh s-str.sh s-deref.sh s7-p4.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch29.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch29.txt"
done
for m in p15 p15-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch29.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch29.txt"
done
cat "$OUT/batch29.txt"
