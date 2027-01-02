#!/bin/sh
# One spike job: cc-derive.sh again (after job 85: its pin variants were misnamed, lib.sh's global
# `v`; and 3c did not compile, `PartialEq` ambiguous with the prelude's glob import), on the sdk9
# install left by job 85 (no setup), under the amd64 and the arm64 sets; then, as the control of
# job 85's s-str-iter differences (pos, neg, diag), sdk9-s-str-iter.sh under the FULL install
# (Colibri2 and CVC4 present): if they are as expected there, the differences are the provers'.
# Outputs in $OUT/sdk9-c/.
SDK9_TAG=c; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd)
BASE=$OUT; : > "$BASE/batch.txt"
for set in amd64 arm64; do
  OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" $set; echo "provers $set rc=$?" >> "$BASE/batch.txt"
  OUT=$BASE/$set; export OUT; mkdir -p "$OUT"
  rc=0; sh "$HERE/cc-derive.sh" > "$OUT/cc-derive.sh.out" 2>&1 || rc=$?; echo "$set cc-derive.sh rc=$rc" >> "$BASE/batch.txt"
done
OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" restore; echo "restore rc=$?" >> "$BASE/batch.txt"
OUT=$BASE/full; export OUT; mkdir -p "$OUT"
rc=0; sh "$HERE/sdk9-s-str-iter.sh" > "$OUT/sdk9-s-str-iter.sh.out" 2>&1 || rc=$?; echo "full sdk9-s-str-iter.sh rc=$rc" >> "$BASE/batch.txt"
grep UNEXPECTED "$OUT/s-str-iter/summary.txt" >> "$BASE/batch.txt"
cat "$BASE/batch.txt" "$BASE"/*/cc-derive/summary.txt
