#!/bin/sh
# One spike job: S1 run (3) with run3-e1.txt's E1s, then c2 without P1's traits.rs hunk.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch8.txt"
for s in s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch8.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch8.txt"
done
cat "$OUT/batch8.txt"
