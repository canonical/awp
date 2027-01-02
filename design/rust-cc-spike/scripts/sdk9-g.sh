#!/bin/sh
# One spike job (after jobs 95-97): cc-derive-1.sh with the rewritten case (1) (checks/cc-derive-1.rs,
# -wrong.rs, -ord.rs), under the amd64 and the arm64 sets. No setup: the sdk9 install of job 95
# (P1-P7, P14, patch P15 c47abed90c84). Outputs in $OUT/sdk9-g/<set>/.
SDK9_TAG=g; . "$(dirname "$0")/sdk9-env.sh"
SCR=$(cd "$(dirname "$0")" && pwd)
BASE=$OUT; : > "$BASE/batch.txt"
for set in amd64 arm64; do
  OUT=$BASE; export OUT; sh "$SCR/sdk9-provers.sh" $set; echo "provers $set rc=$?" >> "$BASE/batch.txt"
  OUT=$BASE/$set; export OUT; mkdir -p "$OUT"
  rc=0; sh "$SCR/cc-derive-1.sh" > "$OUT/cc-derive-1.sh.out" 2>&1 || rc=$?; echo "$set cc-derive-1.sh rc=$rc" >> "$BASE/batch.txt"
done
OUT=$BASE; export OUT; sh "$SCR/sdk9-provers.sh" restore; echo "restore rc=$?" >> "$BASE/batch.txt"
cat "$BASE/batch.txt"; for set in amd64 arm64; do sed "s/^/$set /" "$BASE/$set/cc-derive-1/summary.txt"; done
