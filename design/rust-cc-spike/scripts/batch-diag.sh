#!/bin/sh
# One spike job: the diagnostic S1 run (3) (the person, 2026-12-31, not a decision), on the build
# of batch20 (P1-P6, +awp.6); setup.sh skipped.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch-diag.txt"
rc=0; sh "$HERE/s1-run3.sh" diag > "$OUT/batch-diag.s1-run3.sh.out" 2>&1 || rc=$?
echo "s1-run3.sh diag rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch-diag.txt"
cat "$OUT/batch-diag.txt"
