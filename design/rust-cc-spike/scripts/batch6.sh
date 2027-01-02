#!/bin/sh
# One spike job, review round 1 (finding 4, 5, 6, 7, 14, 17): S1 run (1) on the pristine tree, S3
# with the macros.rs grep, S8's syn parse, S6 with the closure twin, S7's non-generic E1m cases,
# c2 without P1's traits.rs hunk.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch6.txt"
for s in s1c.sh s1-run1.sh s3.sh s8-parse.sh s6.sh s7-e1m.sh p1-nohunk.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch6.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch6.txt"
done
cat "$OUT/batch6.txt"
