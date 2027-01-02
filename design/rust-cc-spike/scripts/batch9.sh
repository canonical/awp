#!/bin/sh
# One spike job: setup.sh with P3 (dyn Fn opaque), P3's tests, then S1 run (3).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch9.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch9.txt"
[ "$rc" = 0 ] || exit "$rc"
for s in s-dyn.sh s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch9.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch9.txt"
done
cat "$OUT/batch9.txt"
