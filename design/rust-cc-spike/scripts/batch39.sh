#!/bin/sh
# One spike job (impl review 1 of P15, final): setup.sh with P1-P8 + P14 + P15 as corrected
# (P15 now carries the module's 14 proof files in `tests/why3find.proofs/` and the new
# `bug/603.stderr` golden); P15's tests with the creusot-std proof step in both modes and the
# replay of upstream's whole why3 suite (`s-str-iter.sh all`); U1.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch39.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch39.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/s-str-iter.sh" all > "$OUT/batch39.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh all rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch39.txt"
rc=0; sh "$HERE/u1.sh" > "$OUT/batch39.u1.sh.out" 2>&1 || rc=$?
echo "u1.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch39.txt"
cat "$OUT/batch39.txt"
