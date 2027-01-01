#!/bin/sh
# One spike job (impl review 1 of P15, m1 and m2): setup.sh with P1-P8 + P14 + P15 as committed
# (`e57861ca…`, without proof files); P15's tests, the creusot-std proof step in both modes: the
# replay is expected to fail here (no proof file carried yet), the proving mode (`--update
# --no-cache`) writes the module's files in `tests/why3find.proofs/`, kept in the evidence so that
# they can be carried in the patch.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch38.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch38.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/s-str-iter.sh" > "$OUT/batch38.s-str-iter.sh.out" 2>&1 || rc=$?
echo "s-str-iter.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch38.txt"
cat "$OUT/batch38.txt"
