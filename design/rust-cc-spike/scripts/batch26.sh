#!/bin/sh
# One spike job (review 2 of stage 1): as batch25, with P7 admitting no logic definer (n3) and the tests n3, n4.
# m4, and rule 3's module condition, m7), the stage-1 tests (s-iter), P14's (s-const), U1, the C1
# probe on the spec's eight rows (probe.sh), S1 run (3) with the corrected stage-1 rows, and the
# DIAGNOSTIC variant with them and the k9 rows.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch26.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch26.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch26.build-rust-erase.log" 2>&1
for s in s-iter.sh s-const.sh u1.sh probe.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch26.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch26.txt"
done
for m in stage1 stage1-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch26.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch26.txt"
done
rc=0; sh "$HERE/coma-n1.sh" > "$OUT/batch26.coma-n1.sh.out" 2>&1 || rc=$?
echo "coma-n1.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch26.txt"
cat "$OUT/batch26.txt"
