#!/bin/sh
# One spike job after the tree review (creusot-sdk-tree-review-1.md, PASS; m1, m4, m5, m7): the
# first SDK's tree with patch P15 AS THE FILE (sdk9/0015-…c47abed90c84.patch, applied by
# setup-sdk9.sh), then, per prover set (amd64, arm64; outputs in $OUT/sdk9-e/<set>/):
#   five replays of patch P15, each from a fresh cache (sdk9-replay.sh, m4);
#   cc-derive-1.sh: cc-derive case (1) at level B (m1), s7-p4's caller with its contract (m5) and
#   s1c's goals and P1's output module (m7).
SDK9_TAG=e; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
BASE=$OUT; : > "$BASE/batch.txt"
stamp() { echo "$1 $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$BASE/batch.txt"; }
P15=$ROOT/sdk9/0015-creusot-std-str-iterators.c47abed90c84.patch
rc=0; sh "$HERE/setup-sdk9.sh" "$P15" || rc=$?; stamp "setup-sdk9.sh rc=$rc p15=$(sha256sum "$P15" | cut -d' ' -f1)"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$ROOT/rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$BASE/build-rust-erase.log" 2>&1; stamp "rust-erase rc=$?"
for set in amd64 arm64; do
  for i in 1 2 3 4 5; do
    OUT=$BASE/$set/r$i; export OUT; mkdir -p "$OUT"
    rc=0; sh "$HERE/sdk9-replay.sh" $set > "$OUT/sdk9-replay.sh.out" 2>&1 || rc=$?
    stamp "$set replay #$i rc=$rc $(grep "^replay-$set" "$OUT/replay-$set/summary.txt")"
  done
  OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" $set; stamp "provers $set rc=$?"
  OUT=$BASE/$set; export OUT
  rc=0; sh "$HERE/cc-derive-1.sh" > "$OUT/cc-derive-1.sh.out" 2>&1 || rc=$?; stamp "$set cc-derive-1.sh rc=$rc"
  OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" restore; stamp "provers restore rc=$?"
done
cat "$BASE/batch.txt"; grep -h 'as-expected\|UNEXPECTED\|B2 \|failed=' "$BASE"/*/cc-derive-1/summary.txt
