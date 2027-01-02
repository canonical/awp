#!/bin/sh
# One spike job (creusot-sdk-plan.md §7 step 1 (a), (b)): the first SDK's tree (P1-P7, P14, patch
# P15 as carried, dc2ac4ab…; no P8) built and installed in the sdk9 HOME (sdk9-env.sh); patch P15's
# 14 proof files regenerated with Alt-Ergo, Z3 and CVC5 (sdk9-regen.sh); the regenerated files
# replayed in place under the amd64 and the arm64 sets (a first look: step 1 (c) replays them again
# from the new patch file). Outputs in $OUT/sdk9-a/.
SDK9_TAG=a; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd)
: > "$OUT/batch.txt"
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?
echo "setup-sdk9.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/sdk9-regen.sh" > "$OUT/sdk9-regen.sh.out" 2>&1 || rc=$?
echo "sdk9-regen.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch.txt"
for s in amd64 arm64; do
  rc=0; sh "$HERE/sdk9-replay.sh" $s > "$OUT/sdk9-replay.sh.$s.out" 2>&1 || rc=$?
  echo "sdk9-replay.sh $s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch.txt"
done
cat "$OUT/batch.txt" "$OUT/regen/summary.txt"
