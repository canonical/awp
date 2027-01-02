#!/bin/sh
# One spike job, on the build of batch21: U1 alone (batch22's u1.sh stopped on `set -e` when the
# P1-P6 suite failed, as it does by design: the P5/P6 goldens differ).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch23.txt"
rc=0; sh "$HERE/u1.sh" > "$OUT/batch23.u1.sh.out" 2>&1 || rc=$?
echo "u1.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch23.txt"
cat "$OUT/batch23.txt"
