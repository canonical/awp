#!/bin/sh
# One spike job: the per-impl deref tests, then S1 run (3) with the fn-pointer E1 and the deref contracts (build of batch17).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch18.txt"
rc=0
echo "setup.sh skipped (build of batch17) $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch18.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch18.build-rust-erase.log" 2>&1
for s in s-deref.sh s1-run3.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch18.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch18.txt"
done
cat "$OUT/batch18.txt"
