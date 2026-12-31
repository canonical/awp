#!/bin/sh
# One spike job: rebuild awp-rust-erase (the `deref-ghost` word), then S1 run (3) with E9 on the
# eight `deref`/`deref_mut` sites and E1 `trusted` on `analyze` (decision of 2026-12-31, review
# round 1 findings 18 and 19).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch7.txt"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
rc=0; (cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch7.build-rust-erase.log" 2>&1 || rc=$?
echo "rust-erase rc=$rc" >> "$OUT/batch7.txt"
rc=0; sh "$HERE/s1-run3.sh" > "$OUT/batch7.s1-run3.sh.out" 2>&1 || rc=$?
echo "s1-run3.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch7.txt"
cat "$OUT/batch7.txt"
