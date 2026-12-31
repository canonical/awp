#!/bin/sh
# One spike job: P3's tests (the `precondition` traits imported), S1 run (3) with SudoString's
# generated model.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch12.txt"
for s in s-dyn.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch12.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch12.txt"
done
cat "$OUT/batch12.txt"
