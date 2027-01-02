#!/bin/sh
# One spike job (review of 91d3c26): setup.sh with P5 reworded, the P3, P4, P5 and SudoString tests, S1 run (3).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch17.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch17.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch17.build-rust-erase.log" 2>&1
for s in s-dyn.sh s7-p4.sh s-str.sh s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch17.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch17.txt"
done
cat "$OUT/batch17.txt"
