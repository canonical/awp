#!/bin/sh
# One spike job: S1(c) c3 (c2 without `Q`, after c2's ICE), S7 again (its trait fixture fixed),
# S10 again (the key reader now takes impls from the whole index).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch3.txt"
for s in s1c-noq.sh s7.sh s10.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch3.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch3.txt"
done
cat "$OUT/batch3.txt"
