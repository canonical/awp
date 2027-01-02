#!/bin/sh
# One spike job (P15, after batch32): setup.sh with P1-P8 + P14 + P15 (the final patch, as batch30 and
# batch31), and P15's tests (the literal rsplitn tests with step-by-step index hints) with the creusot-std proof step
# (s-str-iter.sh, proving).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch33.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch33.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/s-str-iter.sh" > "$OUT/batch33.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch33.txt"
cat "$OUT/batch33.txt"
