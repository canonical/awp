#!/bin/sh
# One spike job: rebuild awp-rust-erase (the `deep-model-derived` word), then S1 run (3) with the
# generated models in every module (decision of 2026-12-31).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch10.txt"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
rc=0; (cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch10.build-rust-erase.log" 2>&1 || rc=$?
echo "rust-erase rc=$rc" >> "$OUT/batch10.txt"
rc=0; sh "$HERE/s1-run3.sh" > "$OUT/batch10.s1-run3.sh.out" 2>&1 || rc=$?
echo "s1-run3.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch10.txt"
cat "$OUT/batch10.txt"
