#!/bin/sh
# One spike job (review 3, p2-p3): the stage-1 tests again, with the logic tests compared to P1-P6 and the bare pin.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch28.txt"
rc=0; sh "$HERE/s-iter.sh" > "$OUT/batch28.s-iter.sh.out" 2>&1 || rc=$?
echo "s-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch28.txt"
cat "$OUT/batch28.txt"
