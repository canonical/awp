#!/bin/sh
# One spike job (review 2): the stage-1 tests again on batch26's build, with the logic-cycle tests'
# expectation widened to a Why3 refusal of the file (the same output as P1-P6).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch27.txt"
rc=0; sh "$HERE/s-iter.sh" > "$OUT/batch27.s-iter.sh.out" 2>&1 || rc=$?
echo "s-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch27.txt"
cat "$OUT/batch27.txt"
