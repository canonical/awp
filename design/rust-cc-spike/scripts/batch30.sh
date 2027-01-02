#!/bin/sh
# One spike job (P15, the proof fixes after batch29): setup.sh with P1-P8 + P14 + P15 (P15 with the
# hints its laws and `rsplitn_shape` needed), and P15's tests with the creusot-std proof step in
# `update` mode (s-str-iter.sh).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch30.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch30.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/s-str-iter.sh" update > "$OUT/batch30.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh update rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch30.txt"
cat "$OUT/batch30.txt"
