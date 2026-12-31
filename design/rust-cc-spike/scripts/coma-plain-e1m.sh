#!/bin/sh
# The E1m reproducer on a plain d58c6ef13 build (no awp patch), to tell whether the bad .coma is ours.
. "$(dirname "$0")/lib.sh"
mkdir -p "$OUT/coma-error"; CHECK=coma-error
crate repro-e1m-plain "$HERE/checks/s-const-opaque-e1m.rs"; run repro-e1m-plain --creusot-rustc "$WORK/creusot-plain/target/release/creusot-rustc"
echo "repro-e1m-plain unbound=$(grep -rc 'ERROR_UNBOUND' "$WORK/coma-error/repro-e1m-plain/verif" 2>/dev/null | awk -F: '{n+=$2} END {print n+0}') syntax-error=$(grep -c 'syntax error' "$OUT/coma-error/repro-e1m-plain.log")" >> "$OUT/coma-error/summary.txt"
tail -2 "$OUT/coma-error/summary.txt"
