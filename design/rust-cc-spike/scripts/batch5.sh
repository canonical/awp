#!/bin/sh
# One spike job: setup.sh again (P1 now matches the comparison traits by diagnostic item), then
# batch4's checks on the rebuilt SDK.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch5.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch5.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/batch4.sh" > "$OUT/batch5.batch4.out" 2>&1 || rc=$?
echo "batch4.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch5.txt"
cat "$OUT/batch5.txt"
