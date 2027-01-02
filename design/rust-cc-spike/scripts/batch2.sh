#!/bin/sh
# One spike job: S1(c) again (the generator fixed), the P3-cfg evidence again (its first run
# stopped on the reproducer's manifest), S2, S3, S4, S6, S7, S9, S10, S11 (the checks that do not need sudo-rs to
# translate). Each step's rc goes to $OUT/batch2.txt; a failing step does not stop the next.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch2.txt"
for s in s1c.sh p3-try.sh s2.sh s3.sh s4.sh s6.sh s7.sh s9.sh s10.sh s11.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch2.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch2.txt"
done
cat "$OUT/batch2.txt"
