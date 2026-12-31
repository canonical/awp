#!/bin/sh
# One spike job: setup.sh with P1-P6, the P6 tests, S1 run (3).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch20.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch20.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch20.build-rust-erase.log" 2>&1
for s in s-char.sh s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch20.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch20.txt"
done
cat "$OUT/batch20.txt"
