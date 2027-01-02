#!/bin/sh
# One spike job (the person's decision of 2027-01-02, "Narrow P1 to PartialEq"): the first SDK's
# tree with the REWORKED P1 (sdk9/0001-…2c993e7822f2.patch, in place of patches/0001) and patch P15
# c47abed90c84; then the checks P1 touches, per prover set (amd64, arm64; $OUT/sdk9-h/<set>/), each
# replay from a fresh cache: patch P15's replay; cc-derive.sh (level A: cases (3b), (3c), (5));
# cc-derive-1.sh (level B, the generic PartialOrd crate now expected E0277, the bare-pin controls,
# s7-p4's caller with its contract, s1c's goals and P1's output module); s7-p4.sh. Once, under the
# amd64 set: U1 with the pristine `ui` run (sdk9-u1.sh) and S1 run (3) (translation only).
SDK9_TAG=h; . "$(dirname "$0")/sdk9-env.sh"
SCR=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$SCR/.." && pwd)
BASE=$OUT; : > "$BASE/batch.txt"
stamp() { echo "$1 $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$BASE/batch.txt"; }
export SDK9_P1=$ROOT/sdk9/0001-derived-comparison-bounds.2c993e7822f2.patch
P15=$ROOT/sdk9/0015-creusot-std-str-iterators.c47abed90c84.patch
rc=0; sh "$SCR/setup-sdk9.sh" "$P15" || rc=$?
stamp "setup-sdk9.sh rc=$rc p1=$(sha256sum "$SDK9_P1" | cut -c1-12) p15=$(sha256sum "$P15" | cut -c1-12)"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$ROOT/rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$BASE/build-rust-erase.log" 2>&1; stamp "rust-erase rc=$?"
for set in amd64 arm64; do
  OUT=$BASE/$set; export OUT; mkdir -p "$OUT"
  rc=0; sh "$SCR/sdk9-replay.sh" $set > "$OUT/sdk9-replay.sh.out" 2>&1 || rc=$?; stamp "$set replay rc=$rc $(grep "^replay-$set\|attempt" "$OUT/replay-$set/summary.txt" | tr '\n' ' ')"
  OUT=$BASE; export OUT; sh "$SCR/sdk9-provers.sh" $set; stamp "provers $set rc=$?"
  OUT=$BASE/$set; export OUT
  for s in cc-derive.sh cc-derive-1.sh s7-p4.sh; do
    rc=0; sh "$SCR/$s" > "$OUT/$s.out" 2>&1 || rc=$?; stamp "$set $s rc=$rc"
  done
  if [ "$set" = amd64 ]; then
    rc=0; sh "$SCR/sdk9-u1.sh" > "$OUT/sdk9-u1.sh.out" 2>&1 || rc=$?; stamp "$set sdk9-u1.sh rc=$rc"
    rc=0; sh "$SCR/s1-run3.sh" p15 > "$OUT/s1-run3.sh.p15.out" 2>&1 || rc=$?; stamp "$set s1-run3.sh p15 rc=$rc"
  fi
  OUT=$BASE; export OUT; sh "$SCR/sdk9-provers.sh" restore; stamp "provers restore rc=$?"
done
cat "$BASE/batch.txt"; for set in amd64 arm64; do grep -h 'as-expected\|UNEXPECTED\|first-error\|failed=' "$BASE/$set"/cc-derive*/summary.txt "$BASE/$set"/s7-p4/summary.txt | sed "s/^/$set /"; done
