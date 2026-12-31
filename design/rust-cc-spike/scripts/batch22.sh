#!/bin/sh
# One spike job, on the build of batch21 (setup.sh skipped): the stage-1 tests again (with T1b), U1 (the upstream ui suite with P1-P6
# and with stage 1 + P14, and the proof of the tests whose translation differs), then the
# DIAGNOSTIC S1 run (3) with the stage-1 lists plus the 9 later rounds (criterion S1.5, C4).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch22.txt"
rc=0; sh "$HERE/s-iter.sh" > "$OUT/batch22.s-iter.sh.out" 2>&1 || rc=$?
echo "s-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch22.txt"
rc=0; sh "$HERE/u1.sh" > "$OUT/batch22.u1.sh.out" 2>&1 || rc=$?
echo "u1.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch22.txt"
rc=0; sh "$HERE/s1-run3.sh" stage1-diag > "$OUT/batch22.s1-run3.sh.out" 2>&1 || rc=$?
echo "s1-run3.sh stage1-diag rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch22.txt"
cat "$OUT/batch22.txt"
