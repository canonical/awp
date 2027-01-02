#!/bin/sh
# One spike job (the slot runs one at a time): the reproducer, S1(b)/(c) with the generated
# DeepModels, then the P3-cfg evidence build. Each step's rc goes to $OUT/batch1.txt; a failing
# step does not stop the next.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch1.txt"
for s in s1-repro.sh s1c.sh p3-try.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch1.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch1.txt"
done
cat "$OUT/batch1.txt"
