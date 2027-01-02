#!/bin/sh
# One spike job: S1 run (3) with the fifth E1, on <T as Parse>::parse (build of batch17).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch19.txt"
rc=0
echo "setup.sh skipped (build of batch17) $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch19.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch19.build-rust-erase.log" 2>&1
for s in s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch19.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch19.txt"
done
cat "$OUT/batch19.txt"
