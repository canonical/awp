#!/bin/sh
# One spike job (review 1 of stage 1, the fixes): setup.sh with P1-P8 + P14 (P7 with its hard guard,
# m4, and rule 3's module condition, m7), the stage-1 tests (s-iter), P14's (s-const), U1, the C1
# probe on the spec's eight rows (probe.sh), S1 run (3) with the corrected stage-1 rows, and the
# DIAGNOSTIC variant with them and the k9 rows.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch25.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch25.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch25.build-rust-erase.log" 2>&1
for s in s-iter.sh s-const.sh u1.sh probe.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch25.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch25.txt"
done
for m in stage1 stage1-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch25.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch25.txt"
done
cat "$OUT/batch25.txt"
