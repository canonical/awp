#!/bin/sh
# One spike job (patch P16, third run): setup.sh as batch40; s-static.sh again, with the parsing of
# goals that fail as a whole fixed (batch41: nested proof trees, closure and constant module names).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch42.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch42.txt"
[ "$rc" = 0 ] || exit "$rc"
rc=0; sh "$HERE/s-static.sh" > "$OUT/batch42.s-static.sh.out" 2>&1 || rc=$?
echo "s-static.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch42.txt"
cat "$OUT/batch42.txt"
