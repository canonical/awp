#!/bin/sh
# One spike job (review 1 of stage 1): setup.sh with P1-P8 + P14 (P7 with its hard guard, m4), the
# stage-1 tests with the review's additions (s-iter: M3, m3, m5, m7), P14's (s-const: m8), P14
# alone (u1-p14, m9), U1 again (the new P7), and the probe of criterion C1 (probe.sh, M1).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch24.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch24.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch24.build-rust-erase.log" 2>&1
for s in s-iter.sh s-const.sh u1-p14.sh u1.sh probe.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch24.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch24.txt"
done
cat "$OUT/batch24.txt"
